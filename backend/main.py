from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
import hashlib
import os
from pathlib import Path
import re
import secrets
import smtplib
import shutil
from typing import Any
from uuid import uuid4
from email.message import EmailMessage

from fastapi import Depends, FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from env_loader import load_local_env
from database import get_connection, init_postgres, log_event
from auth import create_access_token, hash_password, verify_access_token, verify_password
from exchange_rates import SUPPORTED_CURRENCIES, latest_exchange_rates
from firebase_push import send_push
from marketplace_services import (
    EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID,
    EbaySearchOptions,
    MarketplaceError,
    SimpleMarketplaceSearchOptions,
    ebay_access_token,
    ebay_config,
    ebay_item_to_product,
    ebay_search_advanced,
    etsy_config,
    etsy_item_to_product,
    etsy_search,
    rakuten_config,
    rakuten_item_to_product,
    rakuten_search,
    retrostock_item_to_product,
    retrostock_search,
    yahoo_japan_config,
    yahoo_japan_item_to_product,
    yahoo_japan_search,
)
from ml.product_analyzer import analyze_product
from mongo_database import (
    get_mongo_db,
    init_mongo,
    next_alert_id,
    next_product_id,
    next_order_id,
    product_by_id,
    products_by_ids,
    serialize_document,
)


load_local_env()


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_postgres()
    init_mongo()
    yield


app = FastAPI(lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

UPLOAD_DIR = Path(os.getenv("UPLOAD_DIR", "uploads"))
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=UPLOAD_DIR), name="uploads")
bearer_scheme = HTTPBearer(auto_error=False)


def public_base_url() -> str:
    return os.getenv("PUBLIC_BASE_URL", "http://10.0.2.2:8000").rstrip("/")

class UserRegister(BaseModel):
    name: str = Field(min_length=2, max_length=80)
    email: str
    password: str
    country: str = Field(default="US", min_length=2, max_length=2)
    delivery_country: str | None = Field(default=None, min_length=2, max_length=2)


class UserLogin(BaseModel):
    email: str
    password: str


class UserRegisterVerify(BaseModel):
    email: str
    code: str = Field(min_length=4, max_length=12)


class ProductCreate(BaseModel):
    title: str
    price: int
    oldPrice: int
    store: str
    image: str
    category: str
    condition: str
    rating: float = 0
    deliveryDays: int = 0
    deliveryDate: str | None = None
    verified: bool = False
    tags: list[str] = Field(default_factory=list)


class ProductUpdate(BaseModel):
    title: str | None = None
    price: int | None = Field(default=None, ge=1)
    oldPrice: int | None = Field(default=None, ge=1)
    store: str | None = None
    image: str | None = None
    category: str | None = None
    condition: str | None = None
    rating: float | None = Field(default=None, ge=0, le=5)
    deliveryDays: int | None = Field(default=None, ge=0)
    deliveryDate: str | None = None
    verified: bool | None = None
    tags: list[str] | None = None


class CartItemRequest(BaseModel):
    product_id: int
    quantity: int = Field(default=1, ge=1)


class FavoriteItemRequest(BaseModel):
    product_id: int


class OrderCreateRequest(BaseModel):
    product_ids: list[int] | None = None


class AlertRequest(BaseModel):
    product_id: int | None = None
    query: str | None = Field(default=None, min_length=1)
    target_price: int | None = Field(default=None, ge=1)
    enabled: bool = True


class AlertUpdateRequest(BaseModel):
    target_price: int | None = Field(default=None, ge=1)
    enabled: bool | None = None


class PushTokenRequest(BaseModel):
    token: str = Field(min_length=20)
    platform: str = "android"


class UserSettingsRequest(BaseModel):
    currency: str = "USD"


class ProductAnalyzeRequest(BaseModel):
    title: str
    price: float
    store: str
    image_url: str | None = None
    description: str
    reviews: list[str] = Field(default_factory=list)


class ProductCompareRequest(BaseModel):
    query: str = Field(min_length=1)
    sync_marketplaces: bool = True
    marketplace_limit: int = Field(default=10, ge=1, le=30)
    product_filter: str = "working"
    force_refresh: bool = False
    cache_minutes: int = Field(default=20, ge=1, le=120)
    delivery_country: str | None = Field(default=None, min_length=2, max_length=2)


class MarketplaceSearchRequest(BaseModel):
    query: str = Field(min_length=1)
    limit: int = Field(default=10, ge=1, le=50)
    sort: str = "best_match"
    min_price: int | None = Field(default=None, ge=1)
    max_price: int | None = Field(default=None, ge=1)
    buying_options: list[str] = Field(default_factory=lambda: ["FIXED_PRICE"])
    conditions: list[str] = Field(default_factory=list)
    category_ids: list[str] = Field(
        default_factory=lambda: [EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID]
    )


def parse_tag_list(tags: str) -> list[str]:
    return [tag.strip() for tag in tags.split(",") if tag.strip()]


def parse_review_list(reviews: str) -> list[str]:
    return [review.strip() for review in reviews.splitlines() if review.strip()]


MOJIBAKE_RE = re.compile(r"[ÃÂÐÑ�]")
JAPANESE_TEXT_RE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff]")


def repair_public_text(value: Any, fallback: str = "") -> str:
    text = str(value or "").strip()
    if not text:
        return fallback

    for _ in range(2):
        if not MOJIBAKE_RE.search(text):
            break
        try:
            fixed = text.encode("latin1").decode("utf-8")
        except UnicodeError:
            break
        if fixed == text:
            break
        text = fixed

    text = text.replace("\ufffd", " ")
    text = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    if JAPANESE_TEXT_RE.search(text):
        text = JAPANESE_TEXT_RE.sub(" ", text)
        text = re.sub(r"\s+", " ", text).strip()
    return text or fallback


def clean_product_public_text(product: dict[str, Any]) -> dict[str, Any]:
    cleaned = dict(product)
    for key in ("title", "description", "category", "condition", "store"):
        if key in cleaned:
            cleaned[key] = repair_public_text(cleaned.get(key), str(cleaned.get(key) or ""))
    if isinstance(cleaned.get("tags"), list):
        cleaned["tags"] = [
            tag
            for tag in (repair_public_text(tag) for tag in cleaned["tags"])
            if tag
        ]
    analysis = cleaned.get("analysis")
    if isinstance(analysis, dict):
        cleaned["analysis"] = {
            **analysis,
            "final_comment": repair_public_text(analysis.get("final_comment", "")),
            "text_comment": repair_public_text(analysis.get("text_comment", "")),
        }
    return cleaned


def save_upload(upload: UploadFile) -> str:
    suffix = Path(upload.filename or "product.jpg").suffix.lower()
    if suffix not in {".jpg", ".jpeg", ".png", ".webp"}:
        suffix = ".jpg"
    filename = f"{uuid4().hex}{suffix}"
    target = UPLOAD_DIR / filename
    with target.open("wb") as file:
        shutil.copyfileobj(upload.file, file)
    return f"{public_base_url()}/uploads/{filename}"


def ensure_user_exists(user_id: int):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT id FROM users WHERE id = %s", (user_id,))
    user = cursor.fetchone()
    cursor.close()
    conn.close()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")


def user_delivery_country(user_id: int, fallback: str = "US") -> str:
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT delivery_country, country FROM users WHERE id = %s", (user_id,))
    row = cursor.fetchone()
    cursor.close()
    conn.close()
    if not row:
        return fallback
    delivery_country, country = row
    return normalize_country(delivery_country or country, fallback)


def normalize_country(value: str | None, fallback: str = "US") -> str:
    country = (value or fallback).strip().upper()
    if len(country) != 2 or not country.isalpha():
        raise HTTPException(status_code=400, detail="Country must be a 2-letter code")
    return country


def normalize_email(value: str) -> str:
    return value.strip().lower()


def validate_email(value: str) -> str:
    email = normalize_email(value)
    if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
        raise HTTPException(status_code=400, detail="Enter a valid email address")
    return email


def validate_password(value: str) -> None:
    if len(value.encode("utf-8")) > 72:
        raise HTTPException(
            status_code=400,
            detail="Password is too long. Max 72 bytes.",
        )
    if len(value) < 8:
        raise HTTPException(
            status_code=400,
            detail="Password must contain at least 8 characters",
        )
    if not re.search(r"[A-Za-zА-Яа-я]", value) or not re.search(r"\d", value):
        raise HTTPException(
            status_code=400,
            detail="Password must contain letters and numbers",
        )


def validate_name(value: str) -> str:
    name = re.sub(r"\s+", " ", value.strip())
    if len(name) < 2:
        raise HTTPException(status_code=400, detail="Enter your name")
    if len(name) > 80:
        raise HTTPException(status_code=400, detail="Name is too long")
    if not re.fullmatch(r"[A-Za-zА-Яа-яЁёІіӘәҒғҚқҢңӨөҰұҮүҺһ\s'-]+", name):
        raise HTTPException(status_code=400, detail="Name contains unsupported characters")
    return name


def user_response(
    user_id: int,
    email: str,
    name: str | None = None,
    country: str | None = None,
    delivery_country: str | None = None,
):
    return {
        "id": user_id,
        "email": email,
        "name": name or "",
        "country": country or "US",
        "delivery_country": delivery_country or country or "US",
    }


def verification_code_hash(email: str, code: str) -> str:
    secret = os.getenv("EMAIL_CODE_SECRET", "retro-finder-dev-secret")
    payload = f"{normalize_email(email)}:{code.strip()}:{secret}".encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


def send_registration_email(email: str, code: str) -> bool:
    host = os.getenv("SMTP_HOST", "").strip()
    username = os.getenv("SMTP_USERNAME", "").strip()
    password = os.getenv("SMTP_PASSWORD", "").strip()
    sender = os.getenv("SMTP_FROM", username or "noreply@retro-finder.local").strip()
    if not host or not username or not password:
        return False

    port = int(os.getenv("SMTP_PORT", "587"))
    use_ssl = os.getenv("SMTP_SSL", "false").strip().lower() in {"1", "true", "yes"}
    message = EmailMessage()
    message["Subject"] = "Код подтверждения Retro Finder"
    message["From"] = sender
    message["To"] = email
    message.set_content(
        "\n".join(
            [
                "Ваш код подтверждения Retro Finder:",
                "",
                code,
                "",
                "Код действует 10 минут. Если вы не регистрировались, просто игнорируйте письмо.",
            ]
        )
    )

    if use_ssl:
        with smtplib.SMTP_SSL(host, port, timeout=15) as smtp:
            smtp.login(username, password)
            smtp.send_message(message)
    else:
        with smtplib.SMTP(host, port, timeout=15) as smtp:
            smtp.starttls()
            smtp.login(username, password)
            smtp.send_message(message)
    return True


def current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> dict[str, Any]:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(status_code=401, detail="Session is required")
    try:
        payload = verify_access_token(credentials.credentials)
    except ValueError as error:
        raise HTTPException(status_code=401, detail="Session expired") from error
    user_id = int(payload["sub"])
    ensure_user_exists(user_id)
    return {"id": user_id, "email": payload.get("email", "")}


def ensure_session_user(path_user_id: int, user: dict[str, Any]) -> None:
    if user["id"] != path_user_id:
        raise HTTPException(status_code=403, detail="This session cannot access this user")


def build_cart_response(cart: dict[str, Any] | None):
    items = [] if cart is None else cart.get("items", [])
    product_ids = [item["product_id"] for item in items]
    products = {product["id"]: product for product in products_by_ids(product_ids)}

    response_items = []
    total = 0
    for item in items:
        product = products.get(item["product_id"])
        if not product:
            continue
        quantity = item["quantity"]
        subtotal = product["price"] * quantity
        total += subtotal
        response_items.append(
            {
                "product": product,
                "quantity": quantity,
                "subtotal": subtotal,
            }
        )

    return {"items": response_items, "total": total}


def build_alert_response(alert: dict[str, Any]):
    product = alert_product(alert)
    if product:
        product = apply_delivery_estimate(
            product,
            alert.get("delivery_country") or "US",
        )
    current_price = product.get("price") if product else None
    target_price = alert.get("target_price")
    last_seen_price = alert.get("last_seen_price")
    triggered = False
    if alert.get("enabled") and product:
        if target_price is not None and current_price is not None:
            triggered = current_price <= target_price
        elif last_seen_price is not None and current_price is not None:
            triggered = current_price < last_seen_price

    if product and current_price is not None:
        update: dict[str, Any] = {
            "last_seen_price": current_price,
            "last_checked_at": datetime.now(timezone.utc),
        }
        if triggered:
            update["last_triggered_price"] = current_price
        get_mongo_db().alerts.update_one({"_id": alert["_id"]}, {"$set": update})

    return {
        **serialize_document(alert),
        "product": product,
        "current_price": current_price,
        "triggered": triggered,
    }


def alert_product(alert: dict[str, Any]) -> dict[str, Any] | None:
    product_id = alert.get("product_id")
    if product_id:
        return product_by_id(product_id)

    query = normalize_sync_query(alert.get("query", ""))
    if not query:
        return None

    products = matching_products_for_query(query)
    return products[0] if products else None


def matching_products_for_query(query: str) -> list[dict[str, Any]]:
    escaped = re.escape(query)
    db_query = {
        "$or": [
            {"sync_query": query},
            {"sync_query_display": {"$regex": escaped, "$options": "i"}},
            {"title": {"$regex": escaped, "$options": "i"}},
            {"category": {"$regex": escaped, "$options": "i"}},
            {"store": {"$regex": escaped, "$options": "i"}},
            {"tags": {"$regex": escaped, "$options": "i"}},
        ]
    }
    return [
        serialize_document(product)
        for product in get_mongo_db().products.find(db_query).sort("price", 1)
    ]


def refresh_query_alert(alert: dict[str, Any]) -> None:
    if not alert.get("enabled") or not alert.get("query"):
        return
    sync_all_marketplaces(
        str(alert["query"]),
        10,
        delivery_country=alert.get("delivery_country") or "US",
    )


def alert_should_notify(alert: dict[str, Any], current_price: int) -> bool:
    target_price = alert.get("target_price")
    last_seen_price = alert.get("last_seen_price")
    last_notified_price = alert.get("last_notified_price")

    if last_notified_price is not None and current_price >= last_notified_price:
        return False
    if target_price is not None:
        return current_price <= target_price
    if last_seen_price is not None:
        return current_price < last_seen_price
    return False


def product_matches_alert(alert: dict[str, Any], product: dict[str, Any]) -> bool:
    product_id = alert.get("product_id")
    if product_id:
        return product_id == product.get("id")

    query = normalize_sync_query(str(alert.get("query") or ""))
    if not query:
        return False
    if normalize_sync_query(str(product.get("sync_query") or "")) == query:
        return True
    return product_matches_user_query(product, query)


def format_price_for_currency(amount_usd: int | float, currency: str | None) -> str:
    target = (currency or "USD").strip().upper()
    if target not in SUPPORTED_CURRENCIES:
        target = "USD"
    try:
        rates = latest_exchange_rates("USD")["rates"]
    except Exception:
        rates = {
            "USD": 1.0,
            "EUR": 0.92,
            "KZT": 520.0,
            "RUB": 90.0,
            "JPY": 155.0,
            "GBP": 0.78,
        }
    symbols = {"USD": "$", "EUR": "€", "KZT": "₸", "RUB": "₽", "JPY": "¥", "GBP": "£"}
    value = float(amount_usd) * float(rates.get(target, 1.0))
    digits = 0 if target in {"KZT", "RUB", "JPY"} else 2
    formatted = f"{value:.{digits}f}"
    symbol = symbols.get(target, target)
    if target in {"USD", "EUR", "JPY", "GBP"}:
        return f"{symbol}{formatted}"
    return f"{formatted} {symbol}"


def notify_price_drop_alerts(product: dict[str, Any] | None, previous_price: int | None = None):
    if not product:
        return {"sent": 0, "failed": 0, "matched_alerts": 0}

    current_price = product.get("price")
    if current_price is None:
        return {"sent": 0, "failed": 0, "matched_alerts": 0}
    if previous_price is not None and current_price >= previous_price:
        return {"sent": 0, "failed": 0, "matched_alerts": 0}

    db = get_mongo_db()
    now = datetime.now(timezone.utc)
    candidates = list(
        db.alerts.find(
            {
                "enabled": True,
                "$or": [
                    {"product_id": product["id"]},
                    {"query": {"$exists": True, "$gt": ""}},
                ],
            }
        )
    )
    alerts = [
        alert
        for alert in candidates
        if product_matches_alert(alert, product)
        and alert_should_notify(alert, int(current_price))
    ]
    if not alerts:
        return {"sent": 0, "failed": 0, "matched_alerts": 0}

    sent = 0
    failed = 0
    for alert in alerts:
        settings = db.user_settings.find_one({"user_id": alert["user_id"]}) or {}
        formatted_price = format_price_for_currency(
            current_price,
            settings.get("currency"),
        )
        token_docs = list(
            db.push_tokens.find({"user_id": alert["user_id"], "enabled": True})
        )
        tokens = [doc["token"] for doc in token_docs if doc.get("token")]
        result = send_push(
            tokens,
            "Цена снизилась",
            f"{product['title']} теперь {formatted_price} в {product['store']}",
            {
                "type": "price_drop",
                "product_id": product["id"],
                "price": current_price,
                "store": product.get("store", ""),
            },
        )
        sent += int(result.get("sent", 0))
        failed += int(result.get("failed", 0))
        invalid_tokens = result.get("invalid_tokens") or []
        if invalid_tokens:
            db.push_tokens.update_many(
                {"token": {"$in": invalid_tokens}},
                {"$set": {"enabled": False, "updated_at": now}},
            )

        if int(result.get("sent", 0)) <= 0:
            db.alerts.update_one(
                {"_id": alert["_id"]},
                {
                    "$set": {
                        "last_push_error": result.get("reason") or result.get("last_error") or "push_not_sent",
                        "last_checked_at": now,
                        "updated_at": now,
                    }
                },
            )
            continue

        db.alerts.update_one(
            {"_id": alert["_id"]},
            {
                "$set": {
                    "last_notified_price": current_price,
                    "last_seen_price": current_price,
                    "last_triggered_price": current_price,
                    "last_checked_at": now,
                    "last_notified_at": now,
                    "updated_at": now,
                    "last_push_error": None,
                }
            },
        )

    return {"sent": sent, "failed": failed, "matched_alerts": len(alerts)}


def build_favorites_response(user_id: int):
    favorites = get_mongo_db().favorites.find_one({"user_id": user_id})
    product_ids = [] if favorites is None else favorites.get("product_ids", [])
    return {"items": products_by_ids(product_ids)}


def build_analysis_payload(product: dict[str, Any]) -> dict[str, Any]:
    tags = ", ".join(product.get("tags") or [])
    marketplace_description = (
        product.get("description")
        or product.get("shortDescription")
        or product.get("source_description")
        or ""
    )
    return {
        "title": product.get("title", ""),
        "price": product.get("price", 0),
        "store": product.get("store", ""),
        "image_url": product.get("image"),
        "description": (
            f"{product.get('title', '')}. "
            f"{marketplace_description}. "
            f"Category: {product.get('category', '')}. "
            f"Condition: {product.get('condition', '')}. "
            f"Tags: {tags}."
        ),
        "reviews": product.get("reviews")
        or ([marketplace_description] if marketplace_description else [])
        or product.get("tags")
        or [],
        "skip_image_analysis": bool(product.get("skip_image_analysis")),
    }


def ensure_delivery_date(product: dict[str, Any]) -> dict[str, Any]:
    if product.get("deliveryDate") or product.get("delivery_date"):
        return product
    days = int(product.get("deliveryDays") or 0)
    product["deliveryDate"] = (
        datetime.now(timezone.utc) + timedelta(days=max(0, days))
    ).date().isoformat()
    return product


COUNTRY_REGIONS = {
    "KZ": "cis",
    "RU": "cis",
    "BY": "cis",
    "AM": "cis",
    "KG": "cis",
    "US": "north_america",
    "CA": "north_america",
    "GB": "europe",
    "DE": "europe",
    "FR": "europe",
    "IT": "europe",
    "ES": "europe",
    "NL": "europe",
    "PL": "europe",
    "JP": "asia",
    "CN": "asia",
    "KR": "asia",
    "TW": "asia",
}

DELIVERY_ROUTE_DAYS = {
    ("JP", "KZ"): (12, 21),
    ("JP", "RU"): (10, 18),
    ("JP", "US"): (7, 14),
    ("JP", "GB"): (10, 18),
    ("JP", "DE"): (10, 18),
    ("US", "KZ"): (14, 24),
    ("US", "RU"): (14, 25),
    ("US", "GB"): (7, 14),
    ("US", "DE"): (8, 15),
    ("DE", "KZ"): (8, 16),
    ("DE", "RU"): (7, 14),
    ("DE", "GB"): (4, 8),
    ("GB", "KZ"): (9, 17),
    ("GB", "RU"): (8, 16),
}


def product_origin_country(product: dict[str, Any]) -> str:
    location = product.get("location") or {}
    if isinstance(location, dict):
        country = str(location.get("country") or "").strip().upper()
        if len(country) == 2:
            return country

    marketplace = str(product.get("marketplace") or product.get("store") or "").lower()
    if "rakuten" in marketplace or "yahoo" in marketplace:
        return "JP"
    if "retrostock" in marketplace:
        return "DE"
    if "etsy" in marketplace or "ebay" in marketplace:
        return "US"
    return "US"


def route_delivery_days(origin: str, destination: str) -> tuple[int, int, str]:
    origin = normalize_country(origin, "US")
    destination = normalize_country(destination, "US")
    if origin == destination:
        return 2, 5, "Domestic estimate"
    if (origin, destination) in DELIVERY_ROUTE_DAYS:
        return (*DELIVERY_ROUTE_DAYS[(origin, destination)], "Route estimate")
    origin_region = COUNTRY_REGIONS.get(origin)
    destination_region = COUNTRY_REGIONS.get(destination)
    if origin_region and origin_region == destination_region:
        return 5, 10, "Regional estimate"
    if origin_region == "asia" and destination_region == "cis":
        return 12, 22, "International estimate"
    if origin_region == "north_america" and destination_region == "cis":
        return 14, 25, "International estimate"
    if origin_region == "europe" and destination_region == "cis":
        return 8, 17, "International estimate"
    return 12, 24, "International estimate"


def apply_delivery_estimate(
    product: dict[str, Any],
    destination_country: str | None = None,
) -> dict[str, Any]:
    destination = normalize_country(destination_country, "US")
    origin = product_origin_country(product)
    min_days, max_days, method = route_delivery_days(origin, destination)
    source_days = int(product.get("deliveryDays") or 0)
    source_date = product.get("deliveryDate") or product.get("delivery_date")

    if product.get("marketplace") == "ebay" and source_days > 0 and source_date:
        max_days = max(1, min(source_days, 60))
        min_days = max(1, max_days - 3)
        method = "Marketplace estimate"

    product["deliveryMinDays"] = min_days
    product["deliveryMaxDays"] = max_days
    product["deliveryDays"] = max_days
    product["deliveryDate"] = (
        datetime.now(timezone.utc) + timedelta(days=max_days)
    ).date().isoformat()
    product["deliveryCountry"] = destination
    product["originCountry"] = origin
    product["deliveryMethod"] = method
    product["deliveryCalculatedAt"] = datetime.now(timezone.utc).isoformat()
    return product


def product_offer(
    product: dict[str, Any],
    is_cheapest: bool = False,
    delivery_country: str | None = None,
) -> dict[str, Any]:
    clean_product = clean_product_public_text(ensure_delivery_date(serialize_document(product)))
    clean_product = apply_delivery_estimate(clean_product, delivery_country)
    analysis = clean_product.get("analysis")
    if not analysis:
        analysis = analyze_product(build_analysis_payload(clean_product))

    return {
        "product": clean_product,
        "marketplace": clean_product.get("store"),
        "price": clean_product.get("price"),
        "analysis": analysis,
        "is_cheapest": is_cheapest,
    }


def ebay_options_from_request(request: MarketplaceSearchRequest) -> EbaySearchOptions:
    return EbaySearchOptions(
        query=request.query.strip(),
        limit=request.limit,
        sort=request.sort,
        min_price=request.min_price,
        max_price=request.max_price,
        buying_options=request.buying_options,
        conditions=request.conditions,
        category_ids=request.category_ids,
    )


def normalize_sync_query(query: str) -> str:
    return " ".join(query.strip().lower().split())


QUERY_GENERIC_TERMS = {
    "a",
    "an",
    "and",
    "for",
    "in",
    "of",
    "the",
    "with",
    "retro",
    "used",
    "new",
    "original",
    "official",
}

QUERY_NON_CONSOLE_TERMS = {
    "accessory",
    "accessories",
    "adapter",
    "battery",
    "cable",
    "case",
    "charger",
    "controller",
    "converter",
    "cover",
    "disc",
    "game",
    "games",
    "hdmi",
    "memory",
    "parts",
    "protector",
    "shell",
    "software",
    "umd",
    "батарея",
    "зарядка",
    "кабель",
    "корпус",
    "игра",
    "игры",
    "диск",
    "геймпад",
    "контроллер",
}

QUERY_NON_CONSOLE_PHRASES = (
    "battery pack",
    "charging cable",
    "game software",
    "hdmi adapter",
    "hdmi converter",
    "memory card",
    "memory stick",
    "screen protector",
    "バッテリー",
    "充電",
    "ケーブル",
    "ソフト",
    "ゲーム",
    "フィルム",
    "フィルター",
)

QUERY_NON_CONSOLE_TERMS.update(
    {
        "адаптер",
        "аккумулятор",
        "батарея",
        "геймпад",
        "диск",
        "зарядка",
        "игра",
        "игры",
        "кабель",
        "корпус",
        "памяти",
        "пленка",
        "чехол",
        "шнур",
    }
)

QUERY_TOKEN_ALIASES = {
    "adapter": ["adapter", "アダプター"],
    "battery": ["battery", "バッテリー", "電池"],
    "cable": ["cable", "ケーブル"],
    "case": ["case", "ケース"],
    "charger": ["charger", "充電", "充電器"],
    "charging": ["charging", "充電"],
    "converter": ["converter", "コンバーター"],
    "cover": ["cover", "カバー"],
    "film": ["film", "フィルム"],
    "filter": ["filter", "フィルター"],
    "game": ["game", "ゲーム", "ソフト"],
    "games": ["games", "ゲーム", "ソフト"],
    "memory": ["memory", "メモリー"],
    "protector": ["protector", "保護"],
    "software": ["software", "ソフト"],
}

QUERY_TOKEN_ALIASES.update(
    {
        "адаптер": ["adapter", "アダプター"],
        "аккумулятор": ["battery", "バッテリー", "電池"],
        "батарея": ["battery", "バッテリー", "電池"],
        "геймбой": ["gameboy", "game boy", "ゲームボーイ"],
        "игра": ["game", "ゲーム", "ソフト"],
        "игры": ["games", "ゲーム", "ソフト"],
        "иксбокс": ["xbox", "Xbox"],
        "кабель": ["cable", "ケーブル"],
        "корпус": ["case", "shell", "housing", "ケース"],
        "памяти": ["memory", "メモリー", "メモリーカード"],
        "плейстейшн": ["playstation", "PlayStation"],
        "пленка": ["film", "フィルム", "保護フィルム"],
        "пс": ["ps", "playstation", "PlayStation"],
        "псп": ["psp", "PSP"],
        "свитч": ["switch", "Nintendo Switch"],
        "чехол": ["case", "cover", "ケース", "カバー"],
        "шнур": ["cord", "cable", "ケーブル"],
        "зарядка": ["charger", "充電", "充電器"],
    }
)


def query_tokens(query: str) -> list[str]:
    tokens = re.findall(
        r"[a-z0-9]+|[\u0400-\u04ff0-9]+|[\u3040-\u30ff\u3400-\u9fff]+",
        query.lower(),
    )
    return [
        token
        for token in tokens
        if token not in QUERY_GENERIC_TERMS and (len(token) > 1 or token.isdigit())
    ]


def query_allows_non_console(query: str) -> bool:
    normalized = query.lower()
    if any(phrase in normalized for phrase in QUERY_NON_CONSOLE_PHRASES):
        return True
    return any(token in QUERY_NON_CONSOLE_TERMS for token in query_tokens(query))


def normalize_product_filter(value: str | None) -> str:
    normalized = (value or "working").strip().lower()
    if normalized in {"working", "consoles", "console"}:
        return "working"
    if normalized in {"all", "accessories", "including_accessories"}:
        return "all"
    if normalized in {"parts", "repair", "damaged"}:
        return "parts"
    return "working"


def analysis_matches_filter(analysis: dict[str, Any], product_filter: str) -> bool:
    status = analysis.get("status")
    if product_filter == "all":
        return True
    if product_filter == "parts":
        return status in {"damaged", "suspicious", "shell_only"}
    return status == "working_console"


def rakuten_console_bundle_override(product: dict[str, Any], analysis: dict[str, Any]) -> dict[str, Any]:
    if product.get("marketplace") != "rakuten" or analysis.get("status") != "shell_only":
        return analysis
    text = " ".join(
        [
            str(product.get("title") or ""),
            str(product.get("description") or ""),
            " ".join(str(tag) for tag in product.get("tags") or []),
        ]
    )
    blockers = ("ケース", "カバー", "アダプター", "ネジ", "交換部品", "修理部品", "保護", "フィルム")
    if "本体" not in text or any(blocker in text for blocker in blockers):
        return analysis
    if int(product.get("price") or 0) < 40:
        return analysis
    updated = dict(analysis)
    updated["status"] = "working_console"
    updated["risk_level"] = "low"
    updated["confidence"] = max(float(updated.get("confidence") or 0), 0.82)
    updated["final_comment"] = "Объявление похоже на рабочую консоль с комплектом поставки."
    return updated


def product_matches_user_query(product: dict[str, Any], query: str) -> bool:
    tokens = query_tokens(query)
    if not tokens:
        return True

    product_text = " ".join(
        [
            str(product.get("title") or ""),
            str(product.get("description") or ""),
            str(product.get("category") or ""),
            str(product.get("condition") or ""),
            " ".join(str(tag) for tag in product.get("tags") or []),
        ]
    ).lower()

    matched = 0
    for token in tokens:
        aliases = QUERY_TOKEN_ALIASES.get(token, [token])
        if any(alias.lower() in product_text for alias in aliases):
            matched += 1
    required = len(tokens) if len(tokens) <= 2 else max(2, len(tokens) - 1)
    return matched >= required


def remove_stale_marketplace_products(
    marketplace: str,
    sync_query: str,
    current_source_ids: set[str],
) -> int:
    if not sync_query:
        return 0
    db = get_mongo_db()
    stale = list(
        db.products.find(
            {
                "marketplace": marketplace,
                "sync_query": sync_query,
                "source_id": {"$nin": list(current_source_ids)},
            },
            {"id": 1},
        )
    )
    stale_ids = [product["id"] for product in stale]
    if not stale_ids:
        return 0

    db.products.delete_many({"id": {"$in": stale_ids}, "marketplace": marketplace})
    db.alerts.update_many(
        {"product_id": {"$in": stale_ids}},
        {"$unset": {"product_id": ""}},
    )
    db.favorites.update_many({}, {"$pull": {"product_ids": {"$in": stale_ids}}})
    db.carts.update_many({}, {"$pull": {"items": {"product_id": {"$in": stale_ids}}}})
    return len(stale_ids)


def sync_marketplace_products(
    marketplace: str,
    raw_items: list[dict[str, Any]],
    query: str,
    mapper,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    db = get_mongo_db()
    now = datetime.now(timezone.utc)
    imported = []
    skipped_irrelevant = 0
    skipped = 0
    sync_query = normalize_sync_query(query)
    current_source_ids: set[str] = set()
    filter_mode = normalize_product_filter(product_filter)
    allow_non_console = query_allows_non_console(query) or filter_mode != "working"

    for item in raw_items:
        product = clean_product_public_text(mapper(item))
        if not product_matches_user_query(product, query):
            skipped_irrelevant += 1
            continue
        analysis = analyze_product(build_analysis_payload(product))
        analysis = rakuten_console_bundle_override(product, analysis)
        product["analysis"] = analysis
        if analysis.get("status") == "shell_only" and not allow_non_console:
            skipped += 1
            continue
        if not analysis_matches_filter(analysis, filter_mode):
            skipped += 1
            continue
        source_id = product.get("source_id")
        if source_id:
            current_source_ids.add(str(source_id))
        product["sync_query"] = sync_query
        product["sync_query_display"] = query.strip()
        product["last_seen_at"] = now
        if source_id:
            existing = db.products.find_one(
                {"marketplace": marketplace, "source_id": source_id}
            )
            if existing:
                previous_price = existing.get("price")
                db.products.update_one(
                    {"id": existing["id"]},
                    {"$set": {**product, "updated_at": now}},
                )
                saved = product_by_id(existing["id"])
                notify_price_drop_alerts(saved, previous_price=previous_price)
                imported.append(saved)
                continue

        product_doc = {
            **product,
            "id": next_product_id(),
            "created_at": now,
            "updated_at": now,
        }
        db.products.insert_one(product_doc)
        imported.append(serialize_document(product_doc))

    removed = (
        remove_stale_marketplace_products(marketplace, sync_query, current_source_ids)
        if replace_stale
        else 0
    )
    return {
        "items": imported,
        "removed": removed,
        "skipped_non_console": skipped,
        "skipped_irrelevant": skipped_irrelevant,
        "sync_query": sync_query,
    }


def sync_ebay_products(
    raw_items: list[dict[str, Any]],
    query: str,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    return sync_marketplace_products(
        "ebay",
        raw_items,
        query,
        ebay_item_to_product,
        replace_stale=replace_stale,
        product_filter=product_filter,
    )


def sync_rakuten_products(
    raw_items: list[dict[str, Any]],
    query: str,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    return sync_marketplace_products(
        "rakuten",
        raw_items,
        query,
        rakuten_item_to_product,
        replace_stale=replace_stale,
        product_filter=product_filter,
    )


def sync_etsy_products(
    raw_items: list[dict[str, Any]],
    query: str,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    return sync_marketplace_products(
        "etsy",
        raw_items,
        query,
        etsy_item_to_product,
        replace_stale=replace_stale,
        product_filter=product_filter,
    )


def sync_yahoo_japan_products(
    raw_items: list[dict[str, Any]],
    query: str,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    return sync_marketplace_products(
        "yahoo_japan",
        raw_items,
        query,
        yahoo_japan_item_to_product,
        replace_stale=replace_stale,
        product_filter=product_filter,
    )


def sync_retrostock_products(
    raw_items: list[dict[str, Any]],
    query: str,
    replace_stale: bool = True,
    product_filter: str = "working",
) -> dict[str, Any]:
    return sync_marketplace_products(
        "retrostock",
        raw_items,
        query,
        retrostock_item_to_product,
        replace_stale=replace_stale,
        product_filter=product_filter,
    )


def sync_all_marketplaces(
    query: str,
    limit: int,
    product_filter: str = "working",
    delivery_country: str | None = None,
) -> dict[str, Any]:
    errors: dict[str, str] = {}
    results: dict[str, Any] = {}
    destination = normalize_country(delivery_country, "US")
    ebay_category_ids = (
        []
        if query_allows_non_console(query) or normalize_product_filter(product_filter) != "working"
        else [EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID]
    )

    marketplace_jobs = [
        (
            "ebay",
            lambda: ebay_search_advanced(
                EbaySearchOptions(
                    query=query,
                    limit=limit,
                    sort="best_match",
                    delivery_country=destination,
                    buying_options=["FIXED_PRICE"],
                    conditions=[
                        "USED",
                        "SELLER_REFURBISHED",
                        "CERTIFIED_REFURBISHED",
                    ],
                    category_ids=ebay_category_ids,
                )
            ),
            sync_ebay_products,
        ),
        (
            "rakuten",
            lambda: rakuten_search(query, limit=limit, sort="price"),
            sync_rakuten_products,
        ),
        (
            "retrostock",
            lambda: retrostock_search(query, limit=limit, sort="price"),
            sync_retrostock_products,
        ),
    ]

    if os.getenv("YAHOO_JAPAN_ENABLED", "false").strip().lower() in {"1", "true", "yes"}:
        marketplace_jobs.append(
            (
                "yahoo_japan",
                lambda: yahoo_japan_search(query, limit=limit, sort="price"),
                sync_yahoo_japan_products,
            )
        )

    if os.getenv("ETSY_ENABLED", "false").strip().lower() in {"1", "true", "yes"}:
        marketplace_jobs.append(
            (
                "etsy",
                lambda: etsy_search(query, limit=limit, sort="price"),
                sync_etsy_products,
            )
        )

    for marketplace, search, sync in marketplace_jobs:
        try:
            raw_items = search()
            results[marketplace] = sync(raw_items, query, product_filter=product_filter)
        except MarketplaceError as error:
            errors[marketplace] = str(error)

    return {"results": results, "errors": errors}


def marketplace_summary(results: dict[str, Any], errors: dict[str, str]) -> dict[str, Any]:
    sources = []
    for name, result in results.items():
        sources.append(
            {
                "name": name,
                "saved": len(result.get("items") or []),
                "removed_stale": result.get("removed", 0),
                "skipped_non_console": result.get("skipped_non_console", 0),
                "skipped_irrelevant": result.get("skipped_irrelevant", 0),
            }
        )
    return {
        "sources": sources,
        "errors": errors,
        "active_sources": len(results),
        "failed_sources": len(errors),
    }


def cache_key(query: str, product_filter: str, delivery_country: str | None = None) -> str:
    destination = normalize_country(delivery_country, "US")
    return f"{normalize_sync_query(query)}::{normalize_product_filter(product_filter)}::{destination}"


def cached_marketplace_sync(
    query: str,
    product_filter: str,
    cache_minutes: int,
    delivery_country: str | None = None,
) -> dict[str, Any] | None:
    cached = get_mongo_db().marketplace_search_cache.find_one(
        {"cache_key": cache_key(query, product_filter, delivery_country)}
    )
    if not cached:
        return None
    synced_at = cached.get("synced_at")
    if not synced_at:
        return None
    if synced_at.tzinfo is None:
        synced_at = synced_at.replace(tzinfo=timezone.utc)
    if datetime.now(timezone.utc) - synced_at > timedelta(minutes=cache_minutes):
        return None
    return serialize_document(cached)


def save_marketplace_sync_cache(
    query: str,
    product_filter: str,
    summary: dict[str, Any],
    limit: int,
    delivery_country: str | None = None,
) -> None:
    now = datetime.now(timezone.utc)
    key = cache_key(query, product_filter, delivery_country)
    destination = normalize_country(delivery_country, "US")
    get_mongo_db().marketplace_search_cache.update_one(
        {"cache_key": key},
        {
            "$set": {
                "cache_key": key,
                "query": query.strip(),
                "sync_query": normalize_sync_query(query),
                "product_filter": normalize_product_filter(product_filter),
                "delivery_country": destination,
                "marketplace_limit": limit,
                "summary": summary,
                "synced_at": now,
                "updated_at": now,
            },
            "$setOnInsert": {"created_at": now},
        },
        upsert=True,
    )


def log_marketplace_search(
    query: str,
    product_filter: str,
    summary: dict[str, Any] | None,
    offer_count: int,
    cache_hit: bool,
) -> None:
    get_mongo_db().marketplace_search_logs.insert_one(
        {
            "query": query.strip(),
            "sync_query": normalize_sync_query(query),
            "product_filter": normalize_product_filter(product_filter),
            "summary": summary or {},
            "offer_count": offer_count,
            "cache_hit": cache_hit,
            "created_at": datetime.now(timezone.utc),
        }
    )


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/exchange-rates/latest")
def exchange_rates_latest(base: str = "USD"):
    try:
        return latest_exchange_rates(base)
    except Exception as error:
        fallback = {
            "USD": 1.0,
            "EUR": 0.92,
            "KZT": 520.0,
            "RUB": 90.0,
            "JPY": 155.0,
            "GBP": 0.78,
        }
        normalized_base = base.strip().upper()
        if normalized_base not in SUPPORTED_CURRENCIES:
            normalized_base = "USD"
        base_to_usd = 1 / fallback[normalized_base]
        rates = {
            currency: round(base_to_usd * rate, 6)
            for currency, rate in fallback.items()
        }
        rates[normalized_base] = 1.0
        return {
            "base": normalized_base,
            "date": None,
            "rates": rates,
            "provider": "Fallback",
            "updated_at": datetime.now(timezone.utc).isoformat(),
            "warning": str(error),
        }


@app.get("/users/{user_id}/dashboard")
def user_dashboard(user_id: int, user: dict[str, Any] = Depends(current_user)):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    db = get_mongo_db()
    favorites = db.favorites.find_one({"user_id": user_id}) or {}
    favorite_count = len(favorites.get("product_ids") or [])
    alert_count = db.alerts.count_documents({"user_id": user_id, "enabled": True})
    search_count = db.marketplace_search_logs.count_documents({})
    recent_searches = [
        serialize_document(log)
        for log in db.marketplace_search_logs.find().sort("created_at", -1).limit(5)
    ]
    best_offer = db.products.find_one(sort=[("price", 1)])
    return {
        "favorite_count": favorite_count,
        "active_alert_count": alert_count,
        "search_count": search_count,
        "best_offer": serialize_document(best_offer),
        "recent_searches": recent_searches,
    }


@app.patch("/users/{user_id}/settings")
def update_user_settings(
    user_id: int,
    settings: UserSettingsRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    currency = settings.currency.strip().upper()
    if currency not in SUPPORTED_CURRENCIES:
        raise HTTPException(status_code=400, detail="Unsupported currency")
    now = datetime.now(timezone.utc)
    get_mongo_db().user_settings.update_one(
        {"user_id": user_id},
        {
            "$set": {"currency": currency, "updated_at": now},
            "$setOnInsert": {"created_at": now},
        },
        upsert=True,
    )
    return {"user_id": user_id, "currency": currency}


@app.post("/register")
def register(user: UserRegister):
    validate_password(user.password)
    name = validate_name(user.name)
    email = validate_email(user.email)
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("SELECT id FROM users WHERE email = %s", (email,))
    existing_user = cursor.fetchone()
    cursor.close()
    conn.close()
    if existing_user:
        raise HTTPException(status_code=400, detail="User already exists")

    country = normalize_country(user.country)
    delivery_country = normalize_country(user.delivery_country, country)
    code = f"{secrets.randbelow(900000) + 100000}"
    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(minutes=10)
    sent = send_registration_email(email, code)
    get_mongo_db().email_verifications.update_one(
        {"email": email, "purpose": "registration"},
        {
            "$set": {
                "email": email,
                "purpose": "registration",
                "code_hash": verification_code_hash(email, code),
                "password_hash": hash_password(user.password),
                "name": name,
                "country": country,
                "delivery_country": delivery_country,
                "attempts": 0,
                "expires_at": expires_at,
                "updated_at": now,
            },
            "$setOnInsert": {"created_at": now},
        },
        upsert=True,
    )
    log_event("registration_code_sent", None, {"email": email, "email_sent": sent})
    response = {
        "message": "Verification code sent",
        "email": email,
        "requires_verification": True,
        "email_sent": sent,
        "expires_at": expires_at.isoformat(),
    }
    if not sent or os.getenv("EMAIL_DEV_CODE", "false").strip().lower() in {"1", "true", "yes"}:
        response["dev_code"] = code
    return response


@app.post("/register/verify")
def verify_register(data: UserRegisterVerify):
    email = normalize_email(data.email)
    now = datetime.now(timezone.utc)
    db = get_mongo_db()
    pending = db.email_verifications.find_one({"email": email, "purpose": "registration"})
    if not pending:
        raise HTTPException(status_code=400, detail="Verification code was not requested")
    expires_at = pending.get("expires_at")
    if expires_at and expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=timezone.utc)
    if not expires_at or expires_at < now:
        raise HTTPException(status_code=400, detail="Verification code expired")
    if int(pending.get("attempts") or 0) >= 5:
        raise HTTPException(status_code=429, detail="Too many code attempts")
    if pending.get("code_hash") != verification_code_hash(email, data.code):
        db.email_verifications.update_one(
            {"_id": pending["_id"]},
            {"$inc": {"attempts": 1}, "$set": {"updated_at": now}},
        )
        raise HTTPException(status_code=400, detail="Invalid verification code")

    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT id FROM users WHERE email = %s", (email,))
    existing_user = cursor.fetchone()
    if existing_user:
        cursor.close()
        conn.close()
        db.email_verifications.delete_one({"_id": pending["_id"]})
        raise HTTPException(status_code=400, detail="User already exists")

    cursor.execute(
        """
        INSERT INTO users (email, password_hash, name, country, delivery_country)
        VALUES (%s, %s, %s, %s, %s)
        """,
        (
            email,
            pending["password_hash"],
            pending.get("name", ""),
            pending.get("country", "US"),
            pending.get("delivery_country", pending.get("country", "US")),
        ),
    )
    cursor.execute(
        "SELECT id, email, name, country, delivery_country FROM users WHERE email = %s",
        (email,),
    )
    user_id, saved_email, saved_name, saved_country, saved_delivery_country = cursor.fetchone()
    conn.commit()
    cursor.close()
    conn.close()
    db.email_verifications.delete_one({"_id": pending["_id"]})

    log_event("user_registered", user_id, {"email": email, "verified_email": True})

    token = create_access_token(user_id, saved_email)
    return {
        "message": "User registered successfully",
        **token,
        "user": user_response(user_id, saved_email, saved_name, saved_country, saved_delivery_country),
    }


@app.post("/login")
def login(user: UserLogin):
    if len(user.password.encode("utf-8")) > 72:
        raise HTTPException(
            status_code=400,
            detail="Password is too long. Max 72 bytes."
        )

    conn = get_connection()
    cursor = conn.cursor()

    email_to_check = normalize_email(user.email)
    cursor.execute(
        "SELECT id, email, password_hash, name, country, delivery_country FROM users WHERE email = %s",
        (email_to_check,),
    )

    db_user = cursor.fetchone()

    cursor.close()
    conn.close()

    if not db_user:
        raise HTTPException(status_code=401, detail="Invalid email or password")

    user_id, email, password_hash, name, country, delivery_country = db_user

    if not verify_password(user.password, password_hash):
        log_event("login_failed", None, {"email": email_to_check})
        raise HTTPException(status_code=401, detail="Invalid email or password")

    log_event("user_logged_in", user_id, {"email": email})

    token = create_access_token(user_id, email)
    return {
        "message": "Login successful",
        **token,
        "user": user_response(user_id, email, name, country, delivery_country),
    }


@app.post("/users/{user_id}/push-token")
def save_push_token(
    user_id: int,
    request: PushTokenRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    now = datetime.now(timezone.utc)
    token = request.token.strip()
    get_mongo_db().push_tokens.update_one(
        {"token": token},
        {
            "$setOnInsert": {"created_at": now},
            "$set": {
                "user_id": user_id,
                "platform": request.platform,
                "enabled": True,
                "updated_at": now,
            },
        },
        upsert=True,
    )
    log_event("push_token_saved", user_id, {"platform": request.platform})
    return {"message": "Push token saved"}


@app.get("/products")
def list_products(
    q: str | None = None,
    category: str | None = None,
    verified: bool | None = None,
    delivery_country: str | None = None,
):
    query: dict[str, Any] = {}
    if q:
        query["$or"] = [
            {"title": {"$regex": q, "$options": "i"}},
            {"store": {"$regex": q, "$options": "i"}},
            {"tags": {"$regex": q, "$options": "i"}},
        ]
    if category and category != "All":
        query["category"] = category
    if verified is not None:
        query["verified"] = verified

    products = get_mongo_db().products.find(query).sort("id", 1)
    return [
        apply_delivery_estimate(
            ensure_delivery_date(serialize_document(product)),
            delivery_country,
        )
        for product in products
    ]


@app.post("/products", status_code=201)
def create_product(product: ProductCreate):
    now = datetime.now(timezone.utc)
    product_doc = {
        **product.dict(),
        "id": next_product_id(),
        "created_at": now,
        "updated_at": now,
    }
    ensure_delivery_date(product_doc)
    get_mongo_db().products.insert_one(product_doc)
    log_event("product_created", None, {"product_id": product_doc["id"]})
    return apply_delivery_estimate(serialize_document(product_doc))


@app.patch("/products/{product_id}")
def update_product(product_id: int, product: ProductUpdate):
    logged_changes = product.dict(exclude_none=True)
    if not logged_changes:
        raise HTTPException(status_code=400, detail="No product changes supplied")

    previous = product_by_id(product_id)
    changes = dict(logged_changes)
    if "deliveryDays" in changes and "deliveryDate" not in changes:
        changes["deliveryDate"] = (
            datetime.now(timezone.utc)
            + timedelta(days=max(0, int(changes["deliveryDays"])))
        ).date().isoformat()
    changes["updated_at"] = datetime.now(timezone.utc)
    result = get_mongo_db().products.update_one(
        {"id": product_id},
        {"$set": changes},
    )
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Product not found")

    saved = product_by_id(product_id)
    push_result = notify_price_drop_alerts(
        saved,
        previous_price=previous.get("price") if previous else None,
    )
    log_event("product_updated", None, {"product_id": product_id, **logged_changes})
    if push_result["matched_alerts"]:
        log_event(
            "price_drop_push_sent",
            None,
            {"product_id": product_id, **push_result},
        )
    return apply_delivery_estimate(saved)


@app.post("/products/compare")
def compare_products(request: ProductCompareRequest):
    search_text = request.query.strip()
    if not search_text:
        return {"query": request.query, "offers": [], "cheapest": None}

    product_filter = normalize_product_filter(request.product_filter)
    delivery_country = normalize_country(request.delivery_country, "US")
    marketplace_errors: dict[str, str] = {}
    marketplace_sync_summary: dict[str, Any] | None = None
    cache_hit = False
    if request.sync_marketplaces:
        cached = None if request.force_refresh else cached_marketplace_sync(
            search_text,
            product_filter,
            request.cache_minutes,
            delivery_country,
        )
        if cached:
            cache_hit = True
            marketplace_sync_summary = cached.get("summary") or {}
            marketplace_errors = marketplace_sync_summary.get("errors") or {}
        else:
            sync_result = sync_all_marketplaces(
                search_text,
                request.marketplace_limit,
                product_filter=product_filter,
                delivery_country=delivery_country,
            )
            marketplace_errors = sync_result["errors"]
            marketplace_sync_summary = marketplace_summary(
                sync_result["results"],
                marketplace_errors,
            )
            save_marketplace_sync_cache(
                search_text,
                product_filter,
                marketplace_sync_summary,
                request.marketplace_limit,
                delivery_country,
            )

    escaped = re.escape(search_text)
    sync_query = normalize_sync_query(search_text)
    search_query = {
        "$or": [
            {"sync_query": sync_query},
            {"sync_query_display": {"$regex": escaped, "$options": "i"}},
            {"title": {"$regex": escaped, "$options": "i"}},
            {"category": {"$regex": escaped, "$options": "i"}},
            {"store": {"$regex": escaped, "$options": "i"}},
            {"tags": {"$regex": escaped, "$options": "i"}},
        ]
    }

    products = [
        serialize_document(product)
        for product in get_mongo_db().products.find(search_query).sort("price", 1)
    ]
    offers = [
        offer
        for product in products
        for offer in [product_offer(product, delivery_country=delivery_country)]
        if analysis_matches_filter(offer["analysis"], product_filter)
    ]
    offers.sort(key=lambda offer: offer.get("price") or 0)

    if offers:
        offers[0]["is_cheapest"] = True

    response = {
        "query": search_text,
        "product_filter": product_filter,
        "delivery_country": delivery_country,
        "offers": offers,
        "cheapest": offers[0] if offers else None,
        "marketplace_summary": marketplace_sync_summary,
        "cache_hit": cache_hit,
        "marketplace_errors": marketplace_errors,
        "marketplace_error": "; ".join(
            f"{name}: {message}" for name, message in marketplace_errors.items()
        )
        or None,
    }
    log_marketplace_search(
        search_text,
        product_filter,
        marketplace_sync_summary,
        len(offers),
        cache_hit,
    )
    return response


@app.post("/marketplaces/ebay/search")
def search_ebay_marketplace(request: MarketplaceSearchRequest):
    try:
        items = ebay_search_advanced(ebay_options_from_request(request))
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "ebay",
        "environment": ebay_config().env,
        "query": request.query.strip(),
        "count": len(items),
        "items": [ebay_item_to_product(item) for item in items],
    }


@app.post("/marketplaces/ebay/import", status_code=201)
def import_ebay_marketplace(request: MarketplaceSearchRequest):
    try:
        items = ebay_search_advanced(ebay_options_from_request(request))
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error

    sync_result = sync_ebay_products(items, request.query)
    imported = sync_result["items"]

    log_event(
        "marketplace_imported",
        None,
        {"marketplace": "ebay", "query": request.query, "count": len(imported)},
    )
    return {
        "marketplace": "ebay",
        "environment": ebay_config().env,
        "query": request.query.strip(),
        "imported": imported,
        "count": len(imported),
        "removed_stale": sync_result["removed"],
    }


@app.get("/marketplaces/ebay/status")
def ebay_marketplace_status():
    try:
        config = ebay_config()
        ebay_access_token(config)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "ebay",
        "environment": config.env,
        "marketplace_id": config.marketplace_id,
        "configured": True,
        "token_ok": True,
    }


@app.post("/marketplaces/rakuten/search")
def search_rakuten_marketplace(request: MarketplaceSearchRequest):
    try:
        items = rakuten_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "rakuten",
        "query": request.query.strip(),
        "count": len(items),
        "items": [rakuten_item_to_product(item) for item in items],
    }


@app.post("/marketplaces/rakuten/import", status_code=201)
def import_rakuten_marketplace(request: MarketplaceSearchRequest):
    try:
        items = rakuten_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error

    sync_result = sync_rakuten_products(items, request.query)
    imported = sync_result["items"]
    log_event(
        "marketplace_imported",
        None,
        {"marketplace": "rakuten", "query": request.query, "count": len(imported)},
    )
    return {
        "marketplace": "rakuten",
        "query": request.query.strip(),
        "imported": imported,
        "count": len(imported),
        "removed_stale": sync_result["removed"],
    }


@app.get("/marketplaces/rakuten/status")
def rakuten_marketplace_status():
    try:
        config = rakuten_config()
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "rakuten",
        "configured": True,
        "application_id_present": bool(config.application_id),
        "access_key_present": bool(config.access_key),
    }


@app.post("/marketplaces/yahoo-japan/search")
def search_yahoo_japan_marketplace(request: MarketplaceSearchRequest):
    try:
        items = yahoo_japan_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "yahoo_japan",
        "query": request.query.strip(),
        "count": len(items),
        "items": [yahoo_japan_item_to_product(item) for item in items],
    }


@app.post("/marketplaces/yahoo-japan/import", status_code=201)
def import_yahoo_japan_marketplace(request: MarketplaceSearchRequest):
    try:
        items = yahoo_japan_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error

    sync_result = sync_yahoo_japan_products(items, request.query)
    imported = sync_result["items"]
    log_event(
        "marketplace_imported",
        None,
        {"marketplace": "yahoo_japan", "query": request.query, "count": len(imported)},
    )
    return {
        "marketplace": "yahoo_japan",
        "query": request.query.strip(),
        "imported": imported,
        "count": len(imported),
        "removed_stale": sync_result["removed"],
    }


@app.get("/marketplaces/yahoo-japan/status")
def yahoo_japan_marketplace_status():
    try:
        config = yahoo_japan_config()
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "yahoo_japan",
        "configured": True,
        "app_id_present": bool(config.app_id),
        "affiliate_id_present": bool(config.affiliate_id),
    }


@app.get("/marketplaces/search-logs")
def marketplace_search_logs(limit: int = 20):
    safe_limit = max(1, min(limit, 100))
    logs = get_mongo_db().marketplace_search_logs.find().sort("created_at", -1).limit(safe_limit)
    return [serialize_document(log) for log in logs]


@app.post("/marketplaces/etsy/search")
def search_etsy_marketplace(request: MarketplaceSearchRequest):
    try:
        items = etsy_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "etsy",
        "query": request.query.strip(),
        "count": len(items),
        "items": [etsy_item_to_product(item) for item in items],
    }


@app.post("/marketplaces/etsy/import", status_code=201)
def import_etsy_marketplace(request: MarketplaceSearchRequest):
    try:
        items = etsy_search(request.query, limit=request.limit, sort=request.sort)
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error

    sync_result = sync_etsy_products(items, request.query)
    imported = sync_result["items"]
    log_event(
        "marketplace_imported",
        None,
        {"marketplace": "etsy", "query": request.query, "count": len(imported)},
    )
    return {
        "marketplace": "etsy",
        "query": request.query.strip(),
        "imported": imported,
        "count": len(imported),
        "removed_stale": sync_result["removed"],
    }


@app.get("/marketplaces/etsy/status")
def etsy_marketplace_status():
    try:
        config = etsy_config()
    except MarketplaceError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error
    return {
        "marketplace": "etsy",
        "configured": True,
        "api_key_present": bool(config.api_key),
    }


@app.post("/admin/products/analyze", status_code=201)
def create_analyzed_product(
    title: str = Form(...),
    price: int = Form(...),
    oldPrice: int = Form(...),
    store: str = Form(...),
    category: str = Form(...),
    condition: str = Form(...),
    description: str = Form(""),
    reviews: str = Form(""),
    tags: str = Form(""),
    rating: float = Form(4.5),
    deliveryDays: int = Form(7),
    deliveryDate: str = Form(""),
    verified: bool = Form(True),
    image: UploadFile = File(...),
):
    image_url = save_upload(image)
    review_list = parse_review_list(reviews)
    analysis = analyze_product(
        {
            "title": title,
            "price": price,
            "store": store,
            "image_url": image_url,
            "description": description,
            "reviews": review_list,
        }
    )
    status = analysis["status"]
    risk = analysis["risk_level"]
    now = datetime.now(timezone.utc)
    product_doc = {
        "id": next_product_id(),
        "title": title,
        "price": price,
        "oldPrice": oldPrice,
        "store": store,
        "image": image_url,
        "category": category,
        "condition": condition,
        "rating": rating,
        "deliveryDays": deliveryDays,
        "deliveryDate": deliveryDate
        or (now + timedelta(days=max(0, deliveryDays))).date().isoformat(),
        "verified": verified,
        "tags": [*parse_tag_list(tags), status, f"risk_{risk}"],
        "analysis": analysis,
        "created_at": now,
        "updated_at": now,
    }
    get_mongo_db().products.insert_one(product_doc)
    log_event(
        "admin_product_created",
        None,
        {"product_id": product_doc["id"], "status": status, "risk_level": risk},
    )
    return {"product": serialize_document(product_doc), "analysis": analysis}


@app.get("/products/{product_id}")
def get_product(product_id: int):
    product = product_by_id(product_id)
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")
    return ensure_delivery_date(product)


@app.get("/cart/{user_id}")
def get_cart(user_id: int, user: dict[str, Any] = Depends(current_user)):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    cart = get_mongo_db().carts.find_one({"user_id": user_id})
    return build_cart_response(cart)


@app.post("/cart/{user_id}/items")
def add_to_cart(
    user_id: int,
    item: CartItemRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    if not product_by_id(item.product_id):
        raise HTTPException(status_code=404, detail="Product not found")

    db = get_mongo_db()
    now = datetime.now(timezone.utc)
    cart = db.carts.find_one({"user_id": user_id, "items.product_id": item.product_id})

    if cart:
        db.carts.update_one(
            {"user_id": user_id, "items.product_id": item.product_id},
            {
                "$inc": {"items.$.quantity": item.quantity},
                "$set": {"updated_at": now},
            },
        )
    else:
        db.carts.update_one(
            {"user_id": user_id},
            {
                "$setOnInsert": {"created_at": now},
                "$set": {"updated_at": now},
                "$push": {
                    "items": {
                        "product_id": item.product_id,
                        "quantity": item.quantity,
                        "added_at": now,
                    }
                },
            },
            upsert=True,
        )

    log_event("cart_item_added", user_id, item.dict())
    return build_cart_response(db.carts.find_one({"user_id": user_id}))


@app.delete("/cart/{user_id}/items/{product_id}")
def remove_from_cart(
    user_id: int,
    product_id: int,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    now = datetime.now(timezone.utc)
    db = get_mongo_db()
    db.carts.update_one(
        {"user_id": user_id},
        {"$pull": {"items": {"product_id": product_id}}, "$set": {"updated_at": now}},
    )
    log_event("cart_item_removed", user_id, {"product_id": product_id})
    return build_cart_response(db.carts.find_one({"user_id": user_id}))


@app.get("/favorites/{user_id}")
def get_favorites(user_id: int, user: dict[str, Any] = Depends(current_user)):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    return build_favorites_response(user_id)


@app.post("/favorites/{user_id}/items")
def add_to_favorites(
    user_id: int,
    item: FavoriteItemRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    if not product_by_id(item.product_id):
        raise HTTPException(status_code=404, detail="Product not found")

    now = datetime.now(timezone.utc)
    db = get_mongo_db()
    db.favorites.update_one(
        {"user_id": user_id},
        {
            "$setOnInsert": {"created_at": now},
            "$set": {"updated_at": now},
            "$addToSet": {"product_ids": item.product_id},
        },
        upsert=True,
    )
    log_event("favorite_added", user_id, item.dict())
    return build_favorites_response(user_id)


@app.delete("/favorites/{user_id}/items/{product_id}")
def remove_from_favorites(
    user_id: int,
    product_id: int,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    now = datetime.now(timezone.utc)
    db = get_mongo_db()
    db.favorites.update_one(
        {"user_id": user_id},
        {"$pull": {"product_ids": product_id}, "$set": {"updated_at": now}},
    )
    log_event("favorite_removed", user_id, {"product_id": product_id})
    return build_favorites_response(user_id)


@app.get("/orders/{user_id}")
def get_orders(user_id: int, user: dict[str, Any] = Depends(current_user)):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    orders = get_mongo_db().orders.find({"user_id": user_id}).sort("created_at", -1)
    return [serialize_document(order) for order in orders]


@app.post("/orders/{user_id}", status_code=201)
def create_order(
    user_id: int,
    order: OrderCreateRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    db = get_mongo_db()

    if order.product_ids is None:
        cart = db.carts.find_one({"user_id": user_id})
        cart_response = build_cart_response(cart)
        items = cart_response["items"]
    else:
        products = products_by_ids(order.product_ids)
        items = [
            {"product": product, "quantity": 1, "subtotal": product["price"]}
            for product in products
        ]

    if not items:
        raise HTTPException(status_code=400, detail="Order has no valid products")

    total = sum(item["subtotal"] for item in items)
    now = datetime.now(timezone.utc)
    order_doc = {
        "id": next_order_id(),
        "user_id": user_id,
        "items": items,
        "total": total,
        "status": "confirmed",
        "created_at": now,
        "updated_at": now,
    }
    db.orders.insert_one(order_doc)
    if order.product_ids is None:
        db.carts.delete_one({"user_id": user_id})
    log_event(
        "order_created",
        user_id,
        {
            "order_id": order_doc["id"],
            "total": total,
            "product_ids": [item["product"]["id"] for item in items],
        },
    )
    return serialize_document(order_doc)


@app.get("/alerts/{user_id}")
def get_alerts(user_id: int, user: dict[str, Any] = Depends(current_user)):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    alerts = get_mongo_db().alerts.find({"user_id": user_id}).sort("created_at", -1)
    alert_list = list(alerts)
    for alert in alert_list:
        refresh_query_alert(alert)
    refreshed_alerts = get_mongo_db().alerts.find({"user_id": user_id}).sort("created_at", -1)
    return [build_alert_response(alert) for alert in refreshed_alerts]


@app.post("/system/alerts/refresh")
def refresh_all_query_alerts(max_queries: int = 3):
    db = get_mongo_db()
    alerts = list(db.alerts.find({"enabled": True, "query": {"$exists": True, "$gt": ""}}))
    refreshed_queries: set[str] = set()
    checked_alerts = 0
    triggered_alerts = 0
    errors: dict[str, str] = {}

    for alert in alerts:
        query = normalize_sync_query(str(alert.get("query") or ""))
        if not query:
            continue
        if len(refreshed_queries) >= max(1, min(max_queries, 20)):
            break
        refresh_key = f"{query}:{alert.get('delivery_country') or 'US'}"
        if refresh_key not in refreshed_queries:
            try:
                delivery_country = alert.get("delivery_country") or "US"
                cached = cached_marketplace_sync(query, "working", 20, delivery_country)
                if cached:
                    summary = cached.get("summary") or {}
                else:
                    sync_result = sync_all_marketplaces(
                        query,
                        5,
                        product_filter="working",
                        delivery_country=delivery_country,
                    )
                    summary = marketplace_summary(sync_result["results"], sync_result["errors"])
                    save_marketplace_sync_cache(
                        query,
                        "working",
                        summary,
                        5,
                        delivery_country,
                    )
                    if sync_result["errors"]:
                        errors[query] = "; ".join(sync_result["errors"].values())
            except Exception as error:
                errors[query] = str(error)
            refreshed_queries.add(refresh_key)
        product = alert_product(alert)
        current_price = product.get("price") if product else None
        previous_seen_price = alert.get("last_seen_price")
        target_price = alert.get("target_price")
        if (
            product
            and current_price is not None
            and (
                (target_price is not None and current_price <= target_price)
                or (
                    previous_seen_price is not None
                    and current_price < previous_seen_price
                )
            )
        ):
            notify_price_drop_alerts(product, previous_price=previous_seen_price)
        response = build_alert_response(alert)
        checked_alerts += 1
        if response.get("triggered"):
            triggered_alerts += 1

    return {
        "queries_refreshed": len(refreshed_queries),
        "alerts_checked": checked_alerts,
        "triggered_alerts": triggered_alerts,
        "errors": errors,
    }


@app.post("/alerts/{user_id}", status_code=201)
def save_alert(
    user_id: int,
    alert: AlertRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    query = normalize_sync_query(alert.query or "")
    if alert.product_id is None and not query:
        raise HTTPException(status_code=400, detail="Console name is required")
    if alert.product_id is not None and not product_by_id(alert.product_id):
        raise HTTPException(status_code=404, detail="Product not found")

    now = datetime.now(timezone.utc)
    db = get_mongo_db()
    delivery_country = user_delivery_country(user_id)
    if query:
        refresh_query_alert(
            {
                "query": alert.query,
                "enabled": True,
                "delivery_country": delivery_country,
            }
        )
        products = matching_products_for_query(query)
        product_id = None
        last_seen_price = products[0]["price"] if products else None
    else:
        product_id = alert.product_id
        product = product_by_id(product_id) if product_id is not None else None
        last_seen_price = product.get("price") if product else None

    identity = {"user_id": user_id, "query": query} if query else {"user_id": user_id, "product_id": product_id}
    alert_fields: dict[str, Any] = {
        "query": query,
        "query_display": (alert.query or "").strip(),
        "delivery_country": delivery_country,
        "target_price": alert.target_price,
        "last_seen_price": last_seen_price,
        "enabled": alert.enabled,
        "updated_at": now,
    }
    if product_id is not None:
        alert_fields["product_id"] = product_id
    else:
        alert_fields["product_id"] = None
    db.alerts.update_one(
        identity,
        {
            "$setOnInsert": {"id": next_alert_id(), "created_at": now},
            "$set": alert_fields,
        },
        upsert=True,
    )
    saved = db.alerts.find_one(identity)
    log_event("alert_saved", user_id, alert.dict())
    return build_alert_response(saved)


@app.patch("/alerts/{user_id}/{alert_id}")
def update_alert(
    user_id: int,
    alert_id: int,
    update: AlertUpdateRequest,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    logged_changes = update.dict(exclude_none=True)
    if not logged_changes:
        raise HTTPException(status_code=400, detail="No alert changes supplied")
    changes = dict(logged_changes)
    changes["updated_at"] = datetime.now(timezone.utc)
    db = get_mongo_db()
    lookup = {"user_id": user_id, "id": alert_id}
    result = db.alerts.update_one(lookup, {"$set": changes})
    if result.matched_count == 0:
        lookup = {"user_id": user_id, "product_id": alert_id}
        result = db.alerts.update_one(lookup, {"$set": changes})
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Alert not found")
    alert = db.alerts.find_one(lookup)
    log_event("alert_updated", user_id, {"alert_id": alert_id, **logged_changes})
    return build_alert_response(alert)


@app.delete("/alerts/{user_id}/{alert_id}")
def remove_alert(
    user_id: int,
    alert_id: int,
    user: dict[str, Any] = Depends(current_user),
):
    ensure_session_user(user_id, user)
    ensure_user_exists(user_id)
    result = get_mongo_db().alerts.delete_one({"user_id": user_id, "id": alert_id})
    if result.deleted_count == 0:
        get_mongo_db().alerts.delete_one({"user_id": user_id, "product_id": alert_id})
    log_event("alert_removed", user_id, {"alert_id": alert_id})
    return {"message": "Alert removed"}


@app.post("/analyze-product")
def analyze_product_endpoint(product: ProductAnalyzeRequest):
    result = analyze_product(product.dict())
    log_event("product_analyzed", None, {"title": product.title, "status": result.get("status")})
    return result
