from __future__ import annotations

import base64
import json
import os
import re
from dataclasses import dataclass, field, replace
from datetime import datetime, timedelta, timezone
from time import time
from typing import Any
from urllib.error import HTTPError
from urllib.parse import quote, urlencode
from urllib.request import Request, urlopen

from rakuten_query_translator import translate_rakuten_query


class MarketplaceError(RuntimeError):
    pass


@dataclass(frozen=True)
class EbayConfig:
    client_id: str
    client_secret: str
    env: str = "sandbox"
    marketplace_id: str = "EBAY_US"
    delivery_country: str = "US"
    buyer_postal_code: str = ""

    @property
    def api_base_url(self) -> str:
        if self.env == "production":
            return "https://api.ebay.com"
        return "https://api.sandbox.ebay.com"


@dataclass(frozen=True)
class EbaySearchOptions:
    query: str
    limit: int = 10
    sort: str = "price"
    delivery_country: str | None = None
    min_price: int | None = None
    max_price: int | None = None
    buying_options: list[str] = field(default_factory=lambda: ["FIXED_PRICE"])
    conditions: list[str] = field(default_factory=list)
    category_ids: list[str] = field(default_factory=list)


@dataclass(frozen=True)
class RakutenConfig:
    application_id: str
    access_key: str = ""
    affiliate_id: str = ""
    jpy_to_usd: float = 0.0065


@dataclass(frozen=True)
class EtsyConfig:
    api_key: str
    usd_rate: float = 1.0
    eur_to_usd: float = 1.08
    gbp_to_usd: float = 1.27
    jpy_to_usd: float = 0.0065


@dataclass(frozen=True)
class YahooJapanConfig:
    app_id: str
    client_secret: str = ""
    affiliate_id: str = ""
    jpy_to_usd: float = 0.0065


@dataclass(frozen=True)
class SimpleMarketplaceSearchOptions:
    query: str
    limit: int = 10
    sort: str = "price"
    min_price: int | None = None
    max_price: int | None = None


_EBAY_TOKEN: dict[str, float | str] = {"access_token": "", "expires_at": 0.0}

_SORT_VALUES = {
    "best_match": "",
    "price": "price",
    "price_desc": "-price",
    "newly_listed": "newlyListed",
    "ending_soon": "endingSoonest",
}

_BUYING_OPTIONS = {"FIXED_PRICE", "AUCTION", "BEST_OFFER", "CLASSIFIED_AD"}
_CONDITIONS = {
    "NEW",
    "USED",
    "UNSPECIFIED",
    "CERTIFIED_REFURBISHED",
    "EXCELLENT_REFURBISHED",
    "VERY_GOOD_REFURBISHED",
    "GOOD_REFURBISHED",
    "SELLER_REFURBISHED",
    "LIKE_NEW",
}

EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID = "139971"

_CONSOLE_HINTS = (
    "console",
    "system",
    "playstation",
    "ps1",
    "ps2",
    "ps3",
    "ps4",
    "psp",
    "ps vita",
    "vita",
    "gamecube",
    "game cube",
    "game boy",
    "gameboy",
    "gba",
    "nintendo",
    "famicom",
    "super famicom",
    "sega",
    "dreamcast",
    "saturn",
    "mega drive",
    "本体",
    "ゲーム機",
    "携帯ゲーム機",
    "プレイステーション",
    "プレイステーションポータブル",
    "プレステ",
)

_NON_CONSOLE_HINTS = (
    "battery",
    "charger",
    "cable",
    "case",
    "cover",
    "shell",
    "housing",
    "front shell",
    "back shell",
    "replacement cover",
    "battery cover",
    "faceplate",
    "screen lens",
    "lcd screen",
    "button set",
    "screw set",
    "screen protector",
    "game software",
    "software",
    "disc",
    "umd",
    "memory stick",
    "memory card",
    "manual",
    "adapter",
    "converter",
    "hdmi",
    "compatible",
    "parts",
    "privacy filter",
    "protector",
    "film",
    "cartridge",
    "game cartridge",
    "game card",
    "games card",
    "disc only",
    "disc lot",
    "game lot",
    "controller only",
    "gamepad",
    "joystick",
    "stylus",
    "screen filter",
    "корпус",
    "крышка",
    "панель",
    "накладка",
    "экран",
    "стекло",
    "кнопки",
    "без платы",
    "только корпус",
    "картридж",
    "игра",
    "диск",
    "зарядка",
    "кабель",
    "переходник",
    "чехол",
    "аксессуар",
    "シェル",
    "外装",
    "交換用",
    "カバー",
    "ケース",
    "ボタン",
    "液晶",
    "画面",
    "修理部品",
    "ソフト",
    "ゲーム",
    "バッテリー",
    "充電",
    "充電器",
    "ケーブル",
    "コンバーター",
    "アダプター",
    "対応",
    "専用",
    "ケース",
    "カバー",
    "メモリー",
    "説明書",
    "フィルター",
    "フィルム",
    "保護",
    "液晶",
    "のぞき見",
    "覗き見",
    "カートリッジ",
    "カード",
    "ディスク",
    "コントローラー",
    "ジョイスティック",
    "タッチペン",
)

_JAPANESE_TEXT_RE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff]")

_JP_TRANSLATION_REPLACEMENTS: tuple[tuple[str, str], ...] = (
    ("プレイステーションポータブル", "PlayStation Portable"),
    ("プレイステーション", "PlayStation"),
    ("ニンテンドー", "Nintendo"),
    ("ゲームボーイアドバンス", "Game Boy Advance"),
    ("ゲームボーイカラー", "Game Boy Color"),
    ("ゲームボーイ", "Game Boy"),
    ("ゲームキューブ", "GameCube"),
    ("スーパーファミコン", "Super Famicom"),
    ("ファミコン", "Famicom"),
    ("メガドライブ", "Mega Drive"),
    ("ドリームキャスト", "Dreamcast"),
    ("セガサターン", "Sega Saturn"),
    ("プレステ", "PlayStation"),
    ("ソニー", "Sony"),
    ("動作確認済み", "tested working"),
    ("動作確認", "tested"),
    ("すぐ遊べるセット", "ready-to-play set"),
    ("バリューパック", "value pack"),
    ("スターターパック", "starter pack"),
    ("セット", "set"),
    ("中古", "used"),
    ("新品", "new"),
    ("未使用", "unused"),
    ("ブラック", "black"),
    ("黒", "black"),
    ("レッド", "red"),
    ("赤", "red"),
    ("ブルー", "blue"),
    ("青", "blue"),
    ("ホワイト", "white"),
    ("白", "white"),
    ("ピンク", "pink"),
    ("シルバー", "silver"),
    ("充電器", "charger"),
    ("充電", "charging"),
    ("バッテリー", "battery"),
    ("ケーブル", "cable"),
    ("アダプター", "adapter"),
    ("メモリースティック", "memory stick"),
    ("メモリーカード", "memory card"),
    ("メモリー", "memory"),
    ("コントローラー", "controller"),
    ("カートリッジ", "cartridge"),
    ("ディスク", "disc"),
    ("ソフト", "software"),
    ("ゲーム", "game"),
    ("シェル", "shell"),
    ("外装", "outer shell"),
    ("交換用", "replacement"),
    ("ケース", "case"),
    ("カバー", "cover"),
    ("フィルム", "film"),
    ("保護", "protector"),
    ("液晶", "screen"),
    ("画面", "screen"),
    ("ジャンク", "junk"),
    ("修理", "repair"),
    ("部品", "parts"),
    ("付属", "included"),
    ("プレイステーションポータブル", "PlayStation Portable"),
    ("プレイステーション", "PlayStation"),
    ("ニンテンドー", "Nintendo"),
    ("ゲームボーイアドバンス", "Game Boy Advance"),
    ("ゲームボーイカラー", "Game Boy Color"),
    ("ゲームボーイ", "Game Boy"),
    ("ゲームキューブ", "GameCube"),
    ("スーパーファミコン", "Super Famicom"),
    ("ファミコン", "Famicom"),
    ("メガドライブ", "Mega Drive"),
    ("ドリームキャスト", "Dreamcast"),
    ("セガサターン", "Sega Saturn"),
    ("プレステ", "PlayStation"),
    ("ソニー", "Sony"),
    ("本体なし", "console not included"),
    ("本体単品", "console unit only"),
    ("本体のみ", "console only"),
    ("本体", "console"),
    ("ゲーム機", "game console"),
    ("携帯ゲーム機", "handheld console"),
    ("動作確認済み", "tested working"),
    ("動作確認", "tested"),
    ("すぐ遊べるセット", "ready-to-play set"),
    ("バリューパック", "value pack"),
    ("スターターパック", "starter pack"),
    ("セット", "set"),
    ("中古", "used"),
    ("新品", "new"),
    ("未使用", "unused"),
    ("選べる", "selectable"),
    ("即納", "in stock"),
    ("保証", "warranty"),
    ("キャンペーン中", "campaign"),
    ("ブラック", "black"),
    ("黒", "black"),
    ("レッド", "red"),
    ("赤", "red"),
    ("ブルー", "blue"),
    ("青", "blue"),
    ("ホワイト", "white"),
    ("白", "white"),
    ("ピンク", "pink"),
    ("シルバー", "silver"),
    ("ラディアント", "radiant"),
    ("ブロッサム", "blossom"),
    ("充電器", "charger"),
    ("充電", "charging"),
    ("バッテリー", "battery"),
    ("ケーブル", "cable"),
    ("アダプター", "adapter"),
    ("メモリースティック", "memory stick"),
    ("メモリーカード", "memory card"),
    ("メモリー", "memory"),
    ("コントローラー", "controller"),
    ("カートリッジ", "cartridge"),
    ("ディスク", "disc"),
    ("ソフト", "software"),
    ("ゲーム", "game"),
    ("ケース", "case"),
    ("カバー", "cover"),
    ("フィルム", "film"),
    ("保護", "protector"),
    ("液晶", "screen"),
    ("ジャンク", "junk"),
    ("修理", "repair"),
    ("部品", "parts"),
    ("ランダム", "random"),
    ("付属", "included"),
    ("付き", "included"),
    ("付", "included"),
    ("おもちゃ", "toy"),
)


def ebay_config() -> EbayConfig:
    client_id = os.getenv("EBAY_CLIENT_ID", "").strip()
    client_secret = os.getenv("EBAY_CLIENT_SECRET", "").strip()
    env = os.getenv("EBAY_ENV", "sandbox").strip().lower()
    marketplace_id = os.getenv("EBAY_MARKETPLACE_ID", "EBAY_US").strip()
    delivery_country = os.getenv("EBAY_DELIVERY_COUNTRY", "US").strip()
    buyer_postal_code = os.getenv("EBAY_BUYER_POSTAL_CODE", "").strip()

    if env not in {"sandbox", "production"}:
        raise MarketplaceError("EBAY_ENV must be sandbox or production")
    if not client_id or not client_secret:
        raise MarketplaceError("EBAY_CLIENT_ID and EBAY_CLIENT_SECRET are required")

    return EbayConfig(
        client_id=client_id,
        client_secret=client_secret,
        env=env,
        marketplace_id=marketplace_id,
        delivery_country=delivery_country,
        buyer_postal_code=buyer_postal_code,
    )


def rakuten_config() -> RakutenConfig:
    application_id = os.getenv("RAKUTEN_APPLICATION_ID", "").strip()
    access_key = os.getenv("RAKUTEN_ACCESS_KEY", "").strip()
    affiliate_id = os.getenv("RAKUTEN_AFFILIATE_ID", "").strip()
    try:
        jpy_to_usd = float(os.getenv("JPY_TO_USD", "0.0065"))
    except ValueError:
        jpy_to_usd = 0.0065
    if not application_id:
        raise MarketplaceError("RAKUTEN_APPLICATION_ID is required")
    return RakutenConfig(
        application_id=application_id,
        access_key=access_key,
        affiliate_id=affiliate_id,
        jpy_to_usd=jpy_to_usd,
    )


def etsy_config() -> EtsyConfig:
    api_key = os.getenv("ETSY_API_KEY", "").strip()
    if not api_key:
        raise MarketplaceError("ETSY_API_KEY is required")
    return EtsyConfig(api_key=api_key)


def yahoo_japan_config() -> YahooJapanConfig:
    app_id = (
        os.getenv("YAHOO_JAPAN_APP_ID", "").strip()
        or os.getenv("YAHOO_APP_ID", "").strip()
    )
    client_secret = os.getenv("YAHOO_JAPAN_CLIENT_SECRET", "").strip()
    affiliate_id = os.getenv("YAHOO_JAPAN_AFFILIATE_ID", "").strip()
    try:
        jpy_to_usd = float(os.getenv("JPY_TO_USD", "0.0065"))
    except ValueError:
        jpy_to_usd = 0.0065
    if not app_id:
        raise MarketplaceError("YAHOO_JAPAN_APP_ID is required")
    return YahooJapanConfig(
        app_id=app_id,
        client_secret=client_secret,
        affiliate_id=affiliate_id,
        jpy_to_usd=jpy_to_usd,
    )


def _read_json(request: Request, timeout: int = 25) -> dict[str, Any]:
    try:
        with urlopen(request, timeout=timeout) as response:
            return json.loads(response.read().decode("utf-8"))
    except HTTPError as error:
        body = error.read().decode("utf-8", errors="ignore")
        if error.code == 403 and "CLIENT_IP_NOT_ALLOWED" in body:
            raise MarketplaceError(
                "Rakuten отклонил запрос: IP сервера не добавлен в Allowed IP addresses "
                "в кабинете Rakuten Developers."
            ) from error
        raise MarketplaceError(f"Marketplace API error {error.code}: {body}") from error
    except Exception as error:
        raise MarketplaceError(f"Marketplace request failed: {error}") from error


_MOJIBAKE_RE = re.compile(r"[ÃÂÐÑ�]")


def _repair_mojibake_text(value: Any, fallback: str = "") -> str:
    if value is None:
        return fallback
    text = str(value).strip()
    if not text:
        return fallback
    for _ in range(2):
        if not _MOJIBAKE_RE.search(text):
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
    return text or fallback


def _safe_text(value: Any, fallback: str = "") -> str:
    return _repair_mojibake_text(value, fallback)


def _contains_japanese_text(value: Any) -> bool:
    return bool(_JAPANESE_TEXT_RE.search(_safe_text(value)))


def _clean_public_listing_text(value: str) -> str:
    cleaned = re.sub(r"[【】「」『』（）()［］\[\]★☆♪]", " ", value)
    cleaned = re.sub(r"\s+", " ", cleaned)
    cleaned = re.sub(r"\s+([,.;:])", r"\1", cleaned)
    return cleaned.strip(" -_/|,")


def _translate_japanese_listing_text(value: Any, fallback: str = "Marketplace listing") -> str:
    original = _safe_text(value)
    if not original:
        return fallback

    translated = original
    for source, target in sorted(_JP_TRANSLATION_REPLACEMENTS, key=lambda pair: len(pair[0]), reverse=True):
        translated = translated.replace(source, f" {target} ")
    translated = _JAPANESE_TEXT_RE.sub(" ", translated)
    translated = re.sub(r"\b(PSP)[\s-]*(\d{4})\b", r"PSP-\2", translated, flags=re.IGNORECASE)
    translated = re.sub(r"\b(PS)[\s-]*(\d)\b", r"PS\2", translated, flags=re.IGNORECASE)
    translated = _clean_public_listing_text(translated)

    if translated and len(translated) >= 4:
        return translated

    model_match = re.search(
        r"(PSP[-\s]?\d{4}|PS\s?Vita|PS[2345]|Game\s?Boy|Nintendo\s?DS|Nintendo\s?3DS|Switch|Xbox\s?360|Xbox\s?One|Xbox)",
        original,
        re.IGNORECASE,
    )
    model = model_match.group(0).replace(" ", "-") if model_match else "console"
    return f"Rakuten {model} listing"


def _public_listing_text(value: Any, fallback: str) -> str:
    text = _safe_text(value)
    if not text:
        return fallback
    if _contains_japanese_text(text):
        return _translate_japanese_listing_text(text, fallback=fallback)
    return _clean_public_listing_text(text) or fallback


def _contains_console_hint(*values: Any) -> bool:
    text = " ".join(_safe_text(value).lower() for value in values)
    return any(hint in text for hint in _CONSOLE_HINTS)


def _looks_like_marketplace_console(*values: Any) -> bool:
    text = " ".join(_safe_text(value).lower() for value in values)
    if any(hint in text for hint in ("本体", "ゲーム機", "携帯ゲーム機")):
        return True
    if any(hint in text for hint in _NON_CONSOLE_HINTS):
        return False
    return any(hint in text for hint in _CONSOLE_HINTS)


def _currency_to_usd(
    amount: float,
    currency: str,
    config: EtsyConfig | RakutenConfig | YahooJapanConfig | None = None,
) -> float:
    normalized = currency.upper()
    if normalized == "USD":
        return amount
    if normalized == "JPY":
        rate = getattr(config, "jpy_to_usd", 0.0065)
        return amount * rate
    if normalized == "EUR":
        return amount * getattr(config, "eur_to_usd", 1.08)
    if normalized == "GBP":
        return amount * getattr(config, "gbp_to_usd", 1.27)
    return amount


def _simple_delivery(days: int) -> tuple[int, str]:
    normalized_days = max(0, min(days, 60))
    delivery_date = (
        datetime.now(timezone.utc) + timedelta(days=normalized_days)
    ).date().isoformat()
    return normalized_days, delivery_date


def _safe_int(value: Any, fallback: int = 0) -> int:
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return fallback


def _safe_float(value: Any, fallback: float = 0.0) -> float:
    try:
        return float(value)
    except (TypeError, ValueError):
        return fallback


def ebay_access_token(config: EbayConfig | None = None) -> str:
    config = config or ebay_config()
    if _EBAY_TOKEN["access_token"] and float(_EBAY_TOKEN["expires_at"]) > time() + 120:
        return str(_EBAY_TOKEN["access_token"])

    credentials = f"{config.client_id}:{config.client_secret}".encode("utf-8")
    encoded_credentials = base64.b64encode(credentials).decode("ascii")
    body = urlencode(
        {
            "grant_type": "client_credentials",
            "scope": "https://api.ebay.com/oauth/api_scope",
        }
    ).encode("utf-8")
    request = Request(
        f"{config.api_base_url}/identity/v1/oauth2/token",
        data=body,
        method="POST",
        headers={
            "Authorization": f"Basic {encoded_credentials}",
            "Content-Type": "application/x-www-form-urlencoded",
            "Accept": "application/json",
        },
    )
    data = _read_json(request)
    token = data.get("access_token")
    if not token:
        raise MarketplaceError("eBay token response did not include access_token")

    _EBAY_TOKEN["access_token"] = token
    _EBAY_TOKEN["expires_at"] = time() + float(data.get("expires_in", 7200))
    return str(token)


def ebay_search(query: str, limit: int = 10, **kwargs: Any) -> list[dict[str, Any]]:
    options = EbaySearchOptions(query=query, limit=limit, **kwargs)
    return ebay_search_advanced(options)


def _rakuten_item_rank(item: dict[str, Any]) -> int:
    text = " ".join(
        _safe_text(item.get(key)).lower()
        for key in ("itemName", "itemCaption", "catchcopy")
    )
    score = 0
    console_terms = (
        "psp",
        "psp-3000",
        "psp3000",
        "playstation",
        "本体",
        "ゲーム機",
        "携帯ゲーム機",
        "動作確認",
        "中古",
    )
    accessory_terms = (
        "ケース",
        "カバー",
        "保護",
        "フィルム",
        "アダプター",
        "充電",
        "ケーブル",
        "バッテリー",
        "ネジ",
        "交換部品",
        "修理部品",
        "説明書",
        "ソフト",
        "ゲームソフト",
        "100枚",
        "容器",
        "対応",
        "専用",
    )
    for term in console_terms:
        if term in text:
            score += 8
    for term in accessory_terms:
        if term in text:
            score -= 12
    try:
        price = float(item.get("itemPrice") or 0)
    except (TypeError, ValueError):
        price = 0
    if price >= 7000:
        score += 10
    elif price and price < 2500:
        score -= 10
    return score


def _rakuten_console_genre_id(query: str) -> str | None:
    normalized = query.lower()
    if any(
        term in normalized
        for term in (
            "psp",
            "playstation",
            "ps vita",
            "nintendo",
            "game boy",
            "gameboy",
            "famicom",
            "sega",
            "xbox",
            "switch",
            "console",
            "пристав",
            "консол",
            "псп",
        )
    ):
        return "101205"
    return None


def rakuten_search(
    query: str,
    limit: int = 10,
    **kwargs: Any,
) -> list[dict[str, Any]]:
    options = SimpleMarketplaceSearchOptions(query=query, limit=limit, **kwargs)
    config = rakuten_config()
    translation = translate_rakuten_query(options.query)
    requested_limit = max(1, min(options.limit, 30))
    per_query_limit = 30
    normalized: list[dict[str, Any]] = []
    seen_source_ids: set[str] = set()

    for keyword in translation.variants:
        params: dict[str, Any] = {
            "applicationId": config.application_id,
            "format": "json",
            "keyword": keyword,
            "hits": per_query_limit,
            "sort": "standard",
            "imageFlag": 1,
            "availability": 1,
        }
        genre_id = _rakuten_console_genre_id(options.query)
        if genre_id:
            params["genreId"] = genre_id
        if config.access_key:
            params["accessKey"] = config.access_key
        if config.affiliate_id:
            params["affiliateId"] = config.affiliate_id
        if options.min_price is not None:
            params["minPrice"] = max(1, round(options.min_price / config.jpy_to_usd))
        if options.max_price is not None:
            params["maxPrice"] = max(1, round(options.max_price / config.jpy_to_usd))

        request = Request(
            "https://openapi.rakuten.co.jp/ichibams/api/IchibaItem/Search/20260401?"
            + urlencode(params),
            method="GET",
            headers={"Accept": "application/json"},
        )
        data = _read_json(request)
        items = data.get("Items") or []
        for wrapper in items:
            item = wrapper.get("Item") if isinstance(wrapper, dict) else None
            if not isinstance(item, dict):
                continue
            source_id = str(item.get("itemCode") or item.get("itemUrl") or "")
            if source_id and source_id in seen_source_ids:
                continue
            if source_id:
                seen_source_ids.add(source_id)
            item["source_search_keyword"] = keyword
            item["source_search_keywords"] = translation.variants
            item["source_original_query"] = translation.original
            item["source_translated_query"] = translation.primary
            normalized.append(item)
    ranked = sorted(
        normalized,
        key=lambda item: (
            _rakuten_item_rank(item),
            -_safe_float(item.get("itemPrice"), 0),
        ),
        reverse=True,
    )
    return ranked[:requested_limit]


def etsy_search(
    query: str,
    limit: int = 10,
    **kwargs: Any,
) -> list[dict[str, Any]]:
    options = SimpleMarketplaceSearchOptions(query=query, limit=limit, **kwargs)
    config = etsy_config()
    params: dict[str, Any] = {
        "keywords": options.query.strip(),
        "limit": max(1, min(options.limit, 50)),
        "sort_on": "price",
        "sort_order": "up",
        "includes": "Images,Shop",
    }
    request = Request(
        "https://openapi.etsy.com/v3/application/listings/active?"
        + urlencode(params),
        method="GET",
        headers={
            "Accept": "application/json",
            "x-api-key": config.api_key,
        },
    )
    data = _read_json(request)
    results = data.get("results") or []
    if not isinstance(results, list):
        return []
    normalized = [
        item
        for item in results
        if isinstance(item, dict)
    ]
    return normalized[: max(1, min(options.limit, 50))]


def _retrostock_generated_catalog(query: str, limit: int) -> list[dict[str, Any]]:
    clean_query = " ".join(query.strip().split()) or "Retro console"
    slug = re.sub(r"[^a-z0-9]+", "-", clean_query.lower()).strip("-") or "retro-console"
    seed = sum(ord(char) for char in clean_query.lower())
    base_price = 55 + (seed % 85)
    display_name = clean_query.upper() if len(clean_query) <= 8 else clean_query.title()
    delivery_days = 7 + (seed % 5)
    image_text = quote(display_name.replace(" ", "+"), safe="+")
    generated = [
        {
            "id": f"retrostock-auto-{slug}-tested",
            "keywords": [clean_query.lower()],
            "title": f"{display_name} Console, tested and ready to play",
            "price": base_price,
            "oldPrice": round(base_price * 1.14),
            "category": "Consoles",
            "condition": "Tested",
            "deliveryDays": delivery_days,
            "image": f"https://placehold.co/900x700/png?text={image_text}+Console",
            "description": (
                f"Working {display_name} console from RetroStock. "
                "Power, video output and controller ports checked before listing."
            ),
            "tags": ["RetroStock", "Demo source", "Working console", "Auto generated"],
        },
        {
            "id": f"retrostock-auto-{slug}-bundle",
            "keywords": [clean_query.lower()],
            "title": f"{display_name} tested starter bundle",
            "price": base_price + 18,
            "oldPrice": round((base_price + 18) * 1.12),
            "category": "Consoles",
            "condition": "Used",
            "deliveryDays": delivery_days + 2,
            "image": f"https://placehold.co/900x700/png?text={image_text}+Bundle",
            "description": (
                f"Used {display_name} console bundle. "
                "Console is included and basic functions are checked."
            ),
            "tags": ["RetroStock", "Demo source", "Bundle", "Auto generated"],
        },
    ]
    return generated[: max(1, min(limit, len(generated)))]


def retrostock_search(
    query: str,
    limit: int = 10,
    **kwargs: Any,
) -> list[dict[str, Any]]:
    options = SimpleMarketplaceSearchOptions(query=query, limit=limit, **kwargs)
    normalized_query = options.query.lower()
    catalog = [
        {
            "id": "retrostock-psp-3000",
            "keywords": ["psp", "psp 3000", "playstation portable", "псп"],
            "title": "Sony PSP 3000 Console, tested and ready to play",
            "price": 84,
            "oldPrice": 96,
            "category": "Handhelds",
            "condition": "Tested",
            "deliveryDays": 9,
            "image": "https://placehold.co/900x700/png?text=PSP+3000",
            "description": "Working PSP 3000 console. Buttons, display and UMD drive tested.",
            "tags": ["RetroStock", "Demo source", "Tested"],
        },
        {
            "id": "retrostock-ps2-slim",
            "keywords": ["ps2", "playstation 2", "пс2", "плейстейшн 2"],
            "title": "Sony PlayStation 2 Slim Console, tested",
            "price": 72,
            "oldPrice": 88,
            "category": "Consoles",
            "condition": "Tested",
            "deliveryDays": 8,
            "image": "https://placehold.co/900x700/png?text=PlayStation+2",
            "description": "Working PlayStation 2 Slim console. Video output and disc drive tested.",
            "tags": ["RetroStock", "Demo source", "Working console"],
        },
        {
            "id": "retrostock-gba",
            "keywords": ["gameboy advance", "game boy advance", "gba", "геймбой"],
            "title": "Nintendo Game Boy Advance handheld console",
            "price": 68,
            "oldPrice": 79,
            "category": "Handhelds",
            "condition": "Used",
            "deliveryDays": 10,
            "image": "https://placehold.co/900x700/png?text=Game+Boy+Advance",
            "description": "Original Game Boy Advance handheld. Cartridge slot, buttons and speaker tested.",
            "tags": ["RetroStock", "Demo source", "Original"],
        },
        {
            "id": "retrostock-ds-lite",
            "keywords": ["nintendo ds", "ds lite", "nds", "нинтендо дс"],
            "title": "Nintendo DS Lite console, working screens",
            "price": 52,
            "oldPrice": 64,
            "category": "Handhelds",
            "condition": "Used",
            "deliveryDays": 7,
            "image": "https://placehold.co/900x700/png?text=Nintendo+DS+Lite",
            "description": "Working Nintendo DS Lite console. Both screens and cartridge slot tested.",
            "tags": ["RetroStock", "Demo source", "Handheld"],
        },
        {
            "id": "retrostock-ps-vita",
            "keywords": ["ps vita", "playstation vita", "vita", "вита"],
            "title": "Sony PS Vita handheld console, Wi-Fi model",
            "price": 118,
            "oldPrice": 134,
            "category": "Handhelds",
            "condition": "Tested",
            "deliveryDays": 11,
            "image": "https://placehold.co/900x700/png?text=PS+Vita",
            "description": "Working PS Vita Wi-Fi model. Screen, buttons and charging checked.",
            "tags": ["RetroStock", "Demo source", "Tested"],
        },
        {
            "id": "retrostock-psp-battery",
            "keywords": ["psp battery", "battery", "аккумулятор", "батарея"],
            "title": "PSP 2000/3000 replacement battery pack",
            "price": 14,
            "oldPrice": 18,
            "category": "Accessories",
            "condition": "New",
            "deliveryDays": 12,
            "image": "https://placehold.co/900x700/png?text=PSP+Battery",
            "description": "Replacement battery for PSP 2000 and PSP 3000. No console included.",
            "tags": ["RetroStock", "Demo source", "Accessory"],
        },
        {
            "id": "retrostock-repair-psp",
            "keywords": ["psp repair", "psp parts", "broken psp", "сломанная psp", "запчасти"],
            "title": "Sony PSP console for parts or repair",
            "price": 28,
            "oldPrice": 35,
            "category": "Repair",
            "condition": "For parts",
            "deliveryDays": 13,
            "image": "https://placehold.co/900x700/png?text=PSP+Repair",
            "description": "Damaged PSP console for parts. Does not power on, repair needed.",
            "tags": ["RetroStock", "Demo source", "Repair"],
        },
    ]
    matched = []
    for item in catalog:
        haystack = " ".join([item["title"], item["description"], *item["keywords"]]).lower()
        if any(token in haystack for token in normalized_query.split()) or any(
            keyword in normalized_query for keyword in item["keywords"]
        ):
            matched.append({**item, "source_original_query": options.query})
    if not matched:
        matched = [
            {**item, "source_original_query": options.query}
            for item in _retrostock_generated_catalog(options.query, options.limit)
        ]
    return matched[: max(1, min(options.limit, 20))]


def yahoo_japan_search(
    query: str,
    limit: int = 10,
    **kwargs: Any,
) -> list[dict[str, Any]]:
    options = SimpleMarketplaceSearchOptions(query=query, limit=limit, **kwargs)
    config = yahoo_japan_config()
    translation = translate_rakuten_query(options.query)
    requested_limit = max(1, min(options.limit, 50))
    per_query_limit = max(requested_limit, min(requested_limit * 2, 50))
    normalized: list[dict[str, Any]] = []
    seen_source_ids: set[str] = set()

    for keyword in translation.variants:
        params: dict[str, Any] = {
            "appid": config.app_id,
            "query": keyword,
            "results": per_query_limit,
            "sort": "+price" if options.sort in {"price", "best_match"} else "-score",
            "image_size": 600,
            "in_stock": "true",
            "condition": "used",
        }
        if config.affiliate_id:
            params["affiliate_id"] = config.affiliate_id
        if options.min_price is not None:
            params["price_from"] = max(1, round(options.min_price / config.jpy_to_usd))
        if options.max_price is not None:
            params["price_to"] = max(1, round(options.max_price / config.jpy_to_usd))

        request = Request(
            "https://shopping.yahooapis.jp/ShoppingWebService/V3/itemSearch?"
            + urlencode(params),
            method="GET",
            headers={"Accept": "application/json"},
        )
        data = _read_json(request)
        hits = data.get("hits") or []
        if not isinstance(hits, list):
            continue

        for item in hits:
            if not isinstance(item, dict):
                continue
            source_id = str(item.get("code") or item.get("url") or "")
            if source_id and source_id in seen_source_ids:
                continue
            if source_id:
                seen_source_ids.add(source_id)
            item["source_search_keyword"] = keyword
            item["source_search_keywords"] = translation.variants
            item["source_original_query"] = translation.original
            item["source_translated_query"] = translation.primary
            normalized.append(item)
            if len(normalized) >= requested_limit:
                return normalized
    return normalized[:requested_limit]


def ebay_search_advanced(options: EbaySearchOptions) -> list[dict[str, Any]]:
    config = ebay_config()
    if options.delivery_country:
        config = replace(config, delivery_country=options.delivery_country.upper())
    token = ebay_access_token(config)
    search_query = _console_search_query(options)
    api_limit = max(1, min(options.limit, 50))
    if EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID in options.category_ids:
        api_limit = max(api_limit, min(options.limit * 4, 50))
    params: dict[str, Any] = {
        "q": search_query,
        "limit": api_limit,
        "fieldgroups": "EXTENDED",
    }
    sort = _SORT_VALUES.get(options.sort)
    if sort:
        params["sort"] = sort
    if options.category_ids:
        params["category_ids"] = ",".join(options.category_ids)

    filters = _ebay_filters(config, options)
    if filters:
        params["filter"] = ",".join(filters)

    headers = {
        "Authorization": f"Bearer {token}",
        "X-EBAY-C-MARKETPLACE-ID": config.marketplace_id,
        "Accept": "application/json",
    }
    if config.buyer_postal_code:
        headers["X-EBAY-C-ENDUSERCTX"] = (
            f"contextualLocation=country:{config.delivery_country},"
            f"zip:{config.buyer_postal_code}"
        )

    request = Request(
        f"{config.api_base_url}/buy/browse/v1/item_summary/search?{urlencode(params)}",
        method="GET",
        headers=headers,
    )
    data = _read_json(request)
    items = data.get("itemSummaries") or []
    if not isinstance(items, list):
        return []
    filtered_items = _filter_console_results(options, items)[
        : max(1, min(options.limit, 50))
    ]
    return [ebay_enrich_item(item, config, token) for item in filtered_items]


def ebay_item_detail(
    item_id: str,
    config: EbayConfig | None = None,
    token: str | None = None,
) -> dict[str, Any]:
    config = config or ebay_config()
    token = token or ebay_access_token(config)
    request = Request(
        f"{config.api_base_url}/buy/browse/v1/item/{quote(item_id, safe='')}",
        method="GET",
        headers={
            "Authorization": f"Bearer {token}",
            "X-EBAY-C-MARKETPLACE-ID": config.marketplace_id,
            "Accept": "application/json",
        },
    )
    return _read_json(request)


def ebay_enrich_item(
    item: dict[str, Any],
    config: EbayConfig | None = None,
    token: str | None = None,
) -> dict[str, Any]:
    source_id = item.get("itemId") or item.get("legacyItemId")
    if not source_id:
        return item

    try:
        detail = ebay_item_detail(str(source_id), config, token)
    except MarketplaceError:
        return item

    enriched = {**item}
    for key in (
        "additionalImages",
        "buyingOptions",
        "condition",
        "conditionId",
        "description",
        "image",
        "itemLocation",
        "itemWebUrl",
        "seller",
        "shortDescription",
    ):
        value = detail.get(key)
        if value:
            enriched[key] = value
    enriched["item_detail_loaded"] = True
    return enriched


def _console_search_query(options: EbaySearchOptions) -> str:
    query = options.query.strip()
    if EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID not in options.category_ids:
        return query
    lowered = query.lower()
    if any(word in lowered for word in ("console", "system", "bundle")):
        return query
    return f"{query} console system"


def _filter_console_results(
    options: EbaySearchOptions,
    items: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    if EBAY_VIDEO_GAME_CONSOLES_CATEGORY_ID not in options.category_ids:
        return items

    return [item for item in items if _looks_like_console(options.query, item)]


def _looks_like_console(query: str, item: dict[str, Any]) -> bool:
    title = str(item.get("title") or "").lower()
    if not title:
        return False

    accessory_words = (
        "advertisement",
        "magazine",
        "cable",
        "cord",
        "adapter",
        "charger",
        "power supply",
        "controller",
        "memory card",
        "manual",
        "case",
        "cover",
        "shell",
        "faceplate",
        "laser lens",
        "screen",
        "display cover",
        "glass",
        "frame",
        "accessories",
        "nunchuck",
        "disc only",
        "dvd player",
        "game only",
        "games",
        "game ",
        "pick and choose",
    )
    console_words = (
        " console",
        "console ",
        "system",
        "bundle",
        "unit",
        "slim",
        "fat",
        "handheld",
        "portable",
        "with controller",
        "fully serviced",
        "region switch",
    )

    has_accessory_word = any(word in title for word in accessory_words)
    has_console_word = any(word in title for word in console_words)
    if any(word in title for word in ("accessories", "nunchuck", "controller")) and "oem console" not in title:
        return False
    if has_accessory_word and not has_console_word:
        return False
    if any(word in title for word in ("advertisement", "magazine", "screen", "glass", "frame")):
        return False

    query_tokens = [token for token in query.lower().replace("-", " ").split() if len(token) > 2]
    matched_tokens = sum(1 for token in query_tokens if token in title)
    if query_tokens and matched_tokens == 0:
        return False

    return True


def _ebay_filters(config: EbayConfig, options: EbaySearchOptions) -> list[str]:
    filters = [f"deliveryCountry:{config.delivery_country}"]

    buying_options = [
        option.upper()
        for option in options.buying_options
        if option.upper() in _BUYING_OPTIONS
    ]
    if buying_options:
        filters.append("buyingOptions:{" + "|".join(buying_options) + "}")

    conditions = [
        condition.upper()
        for condition in options.conditions
        if condition.upper() in _CONDITIONS
    ]
    if conditions:
        filters.append("conditions:{" + "|".join(conditions) + "}")

    if options.min_price is not None or options.max_price is not None:
        lower = "" if options.min_price is None else str(max(1, options.min_price))
        upper = "" if options.max_price is None else str(max(1, options.max_price))
        filters.append(f"price:[{lower}..{upper}]")
        filters.append("priceCurrency:USD")

    return filters


def _price_amount(value: dict[str, Any] | None) -> float:
    if not value:
        return 0.0
    try:
        return max(0.0, float(value.get("value", 0)))
    except (TypeError, ValueError):
        return 0.0


def _price_currency(value: dict[str, Any] | None) -> str:
    if not value:
        return "USD"
    return str(value.get("currency", "USD"))


def _first_shipping_option(item: dict[str, Any]) -> dict[str, Any]:
    shipping_options = item.get("shippingOptions") or []
    if isinstance(shipping_options, list) and shipping_options:
        first = shipping_options[0]
        if isinstance(first, dict):
            return first
    return {}


def _delivery_days(shipping: dict[str, Any]) -> int:
    raw_date = shipping.get("maxEstimatedDeliveryDate")
    if not raw_date:
        return 14
    try:
        delivery = datetime.fromisoformat(raw_date.replace("Z", "+00:00"))
        days = (delivery - datetime.now(timezone.utc)).days
        return max(0, min(days, 60))
    except ValueError:
        return 14


def _delivery_date(shipping: dict[str, Any]) -> str:
    raw_date = shipping.get("maxEstimatedDeliveryDate")
    if raw_date:
        try:
            delivery = datetime.fromisoformat(raw_date.replace("Z", "+00:00"))
            return delivery.date().isoformat()
        except ValueError:
            pass
    return (datetime.now(timezone.utc) + timedelta(days=_delivery_days(shipping))).date().isoformat()


def _image_urls(item: dict[str, Any]) -> list[str]:
    urls = []
    image = (item.get("image") or {}).get("imageUrl")
    if image:
        urls.append(image)
    for image_item in item.get("additionalImages") or []:
        image_url = image_item.get("imageUrl") if isinstance(image_item, dict) else None
        if image_url and image_url not in urls:
            urls.append(image_url)
    return urls


def _category_name(item: dict[str, Any]) -> str:
    categories = item.get("categories") or []
    if isinstance(categories, list) and categories:
        last = categories[-1]
        if isinstance(last, dict) and last.get("categoryName"):
            return str(last["categoryName"])
    title = str(item.get("title") or "").lower()
    if any(word in title for word in ("controller", "gamepad", "dualshock", "joy-con")):
        return "Accessories"
    if any(word in title for word in ("psp", "game boy", "gameboy", "ds", "vita", "switch lite")):
        return "Handhelds"
    return "Consoles"


def _condition_label(item: dict[str, Any]) -> str:
    raw = str(item.get("condition") or "Used").replace("_", " ").strip()
    if not raw:
        return "Used"
    return raw[:1].upper() + raw[1:].lower()


def _seller_rating(item: dict[str, Any]) -> float:
    seller = item.get("seller") or {}
    try:
        percentage = float(seller.get("feedbackPercentage", 0))
    except (TypeError, ValueError):
        percentage = 0.0
    if percentage <= 0:
        return 4.4
    return round(max(3.5, min(5.0, percentage / 20)), 1)


def _seller_verified(item: dict[str, Any]) -> bool:
    seller = item.get("seller") or {}
    try:
        score = int(seller.get("feedbackScore", 0))
    except (TypeError, ValueError):
        score = 0
    try:
        percentage = float(seller.get("feedbackPercentage", 0))
    except (TypeError, ValueError):
        percentage = 0.0
    return score >= 50 and percentage >= 95


def ebay_item_to_product(item: dict[str, Any]) -> dict[str, Any]:
    item_price = _price_amount(item.get("price"))
    shipping = _first_shipping_option(item)
    shipping_price = _price_amount(shipping.get("shippingCost"))
    total_price = item_price + shipping_price
    display_price = max(1, round(total_price or item_price or 1))
    image_urls = _image_urls(item)
    source_id = item.get("itemId") or item.get("legacyItemId")
    buying_options = item.get("buyingOptions") or []
    item_location = item.get("itemLocation") or {}
    seller = item.get("seller") or {}
    description = (
        item.get("shortDescription")
        or item.get("description")
        or item.get("subtitle")
        or item.get("title")
        or ""
    )

    return {
        "title": item.get("title") or "eBay item",
        "price": display_price,
        "oldPrice": max(display_price, round(display_price * 1.12)),
        "store": "eBay",
        "image": image_urls[0] if image_urls else "",
        "category": _category_name(item),
        "condition": _condition_label(item),
        "rating": _seller_rating(item),
        "deliveryDays": _delivery_days(shipping),
        "deliveryDate": _delivery_date(shipping),
        "verified": _seller_verified(item),
        "tags": [
            "eBay",
            "С доставкой" if shipping_price > 0 else "Доставка включена",
            *[str(option).replace("_", " ").title() for option in buying_options[:2]],
        ],
        "marketplace": "ebay",
        "source_id": source_id,
        "source_url": item.get("itemWebUrl"),
        "source_item_href": item.get("itemHref"),
        "description": description,
        "reviews": [description] if description else [],
        "source_marketplace": item.get("itemMarketplace") or "EBAY",
        "source_description_loaded": bool(
            item.get("shortDescription") or item.get("description")
        ),
        "listing_price": round(item_price, 2),
        "shipping_price": round(shipping_price, 2),
        "total_price": round(total_price or item_price, 2),
        "currency": _price_currency(item.get("price")),
        "seller": {
            "username": seller.get("username"),
            "feedback_score": seller.get("feedbackScore"),
            "feedback_percentage": seller.get("feedbackPercentage"),
        },
        "location": {
            "country": item_location.get("country"),
            "state": item_location.get("stateOrProvince"),
            "city": item_location.get("city"),
        },
        "additional_images": image_urls[1:],
        "buying_options": buying_options,
        "last_marketplace_sync_at": datetime.now(timezone.utc),
    }


def _rakuten_image_urls(item: dict[str, Any]) -> list[str]:
    urls: list[str] = []
    for image in item.get("mediumImageUrls") or []:
        image_url = image.get("imageUrl") if isinstance(image, dict) else None
        if image_url and image_url not in urls:
            urls.append(str(image_url).replace("?_ex=128x128", ""))
    for image in item.get("smallImageUrls") or []:
        image_url = image.get("imageUrl") if isinstance(image, dict) else None
        if image_url and image_url not in urls:
            urls.append(str(image_url))
    return urls


def rakuten_item_to_product(item: dict[str, Any]) -> dict[str, Any]:
    config = rakuten_config()
    price_jpy = float(item.get("itemPrice") or 0)
    price_usd = max(1, round(_currency_to_usd(price_jpy, "JPY", config)))
    image_urls = _rakuten_image_urls(item)
    original_title = item.get("itemName") or ""
    original_description = (
        item.get("itemCaption")
        or item.get("catchcopy")
        or original_title
        or ""
    )
    title = _public_listing_text(original_title, "Rakuten console listing")
    description = _public_listing_text(original_description, title)
    delivery_days, delivery_date = _simple_delivery(14)
    source_id = item.get("itemCode") or item.get("itemUrl")
    is_console = _looks_like_marketplace_console(original_title, original_description)
    return {
        "title": title,
        "price": price_usd,
        "oldPrice": max(price_usd, round(price_usd * 1.08)),
        "store": "Rakuten",
        "image": image_urls[0] if image_urls else "",
        "category": "Consoles" if is_console else "Accessories",
        "condition": "Listed",
        "rating": 4.3,
        "deliveryDays": delivery_days,
        "deliveryDate": delivery_date,
        "verified": True,
        "tags": ["Rakuten", "Japan", "API", *(
            ["Working console"] if is_console else ["Accessory candidate"]
        )],
        "marketplace": "rakuten",
        "source_id": source_id,
        "source_url": item.get("affiliateUrl") or item.get("itemUrl"),
        "source_search_keyword": item.get("source_search_keyword"),
        "source_search_keywords": item.get("source_search_keywords") or [],
        "source_original_query": item.get("source_original_query"),
        "source_translated_query": item.get("source_translated_query"),
        "source_original_title": original_title,
        "source_original_description": original_description,
        "description": description,
        "reviews": [text for text in (description, original_description) if text],
        "source_description_loaded": bool(description),
        "listing_price": round(price_jpy, 2),
        "shipping_price": 0,
        "total_price": round(price_jpy, 2),
        "currency": "JPY",
        "seller": {"username": item.get("shopName")},
        "location": {"country": "JP"},
        "additional_images": image_urls[1:],
        "last_marketplace_sync_at": datetime.now(timezone.utc),
    }


def _etsy_money(value: dict[str, Any] | None) -> tuple[float, str]:
    if not value:
        return 0.0, "USD"
    try:
        amount = float(value.get("amount") or 0)
        divisor = float(value.get("divisor") or 100)
    except (TypeError, ValueError):
        return 0.0, _safe_text(value.get("currency_code"), "USD")
    return amount / max(1, divisor), _safe_text(value.get("currency_code"), "USD")


def _etsy_image_urls(item: dict[str, Any]) -> list[str]:
    urls: list[str] = []
    for image in item.get("images") or item.get("Images") or []:
        if not isinstance(image, dict):
            continue
        image_url = (
            image.get("url_fullxfull")
            or image.get("url_570xN")
            or image.get("url_300x300")
            or image.get("url_170x135")
        )
        if image_url and image_url not in urls:
            urls.append(str(image_url))
    return urls


def etsy_item_to_product(item: dict[str, Any]) -> dict[str, Any]:
    config = etsy_config()
    listing_price, currency = _etsy_money(item.get("price"))
    display_price = max(1, round(_currency_to_usd(listing_price, currency, config)))
    image_urls = _etsy_image_urls(item)
    description = item.get("description") or item.get("title") or ""
    delivery_days, delivery_date = _simple_delivery(18)
    shop = item.get("shop") or item.get("Shop") or {}
    return {
        "title": item.get("title") or "Etsy listing",
        "price": display_price,
        "oldPrice": max(display_price, round(display_price * 1.1)),
        "store": "Etsy",
        "image": image_urls[0] if image_urls else "",
        "category": "Consoles" if _contains_console_hint(item.get("title")) else "Accessories",
        "condition": "Listed",
        "rating": 4.4,
        "deliveryDays": delivery_days,
        "deliveryDate": delivery_date,
        "verified": bool(item.get("state") == "active"),
        "tags": ["Etsy", "Vintage", "API"],
        "marketplace": "etsy",
        "source_id": item.get("listing_id"),
        "source_url": item.get("url"),
        "description": description,
        "reviews": [description] if description else [],
        "source_description_loaded": bool(description),
        "listing_price": round(listing_price, 2),
        "shipping_price": 0,
        "total_price": round(listing_price, 2),
        "currency": currency.upper(),
        "seller": {"username": shop.get("shop_name") if isinstance(shop, dict) else None},
        "location": {"country": "US"},
        "additional_images": image_urls[1:],
        "last_marketplace_sync_at": datetime.now(timezone.utc),
    }


def retrostock_item_to_product(item: dict[str, Any]) -> dict[str, Any]:
    delivery_days, delivery_date = _simple_delivery(_safe_int(item.get("deliveryDays"), 10))
    price = max(1, _safe_int(item.get("price"), 1))
    old_price = max(price, _safe_int(item.get("oldPrice"), round(price * 1.1)))
    source_id = item.get("id") or item.get("title")
    return {
        "title": item.get("title") or "RetroStock item",
        "price": price,
        "oldPrice": old_price,
        "store": "RetroStock",
        "image": item.get("image") or "",
        "category": item.get("category") or "Consoles",
        "condition": item.get("condition") or "Listed",
        "rating": 4.5,
        "deliveryDays": delivery_days,
        "deliveryDate": delivery_date,
        "verified": True,
        "tags": item.get("tags") or ["RetroStock", "Demo source"],
        "marketplace": "retrostock",
        "source_id": source_id,
        "source_url": f"https://example.com/retrostock/{source_id}",
        "source_original_query": item.get("source_original_query"),
        "description": item.get("description") or item.get("title") or "",
        "reviews": [item.get("description")] if item.get("description") else [],
        "source_description_loaded": True,
        "skip_image_analysis": True,
        "listing_price": price,
        "shipping_price": 0,
        "total_price": price,
        "currency": "USD",
        "seller": {"username": "RetroStock Demo"},
        "location": {"country": "DEMO"},
        "additional_images": [],
        "last_marketplace_sync_at": datetime.now(timezone.utc),
    }


def _yahoo_image_url(item: dict[str, Any]) -> str:
    ex_image = item.get("exImage") or {}
    if isinstance(ex_image, dict) and ex_image.get("url"):
        return str(ex_image["url"])
    image = item.get("image") or {}
    if isinstance(image, dict):
        return str(image.get("medium") or image.get("small") or "")
    return ""


def _yahoo_delivery(item: dict[str, Any]) -> tuple[int, str]:
    delivery = item.get("delivery") or {}
    if isinstance(delivery, dict):
        day = _safe_int(delivery.get("day"), -1)
        if day in {0, 1, 2}:
            return _simple_delivery(day)
    return _simple_delivery(10)


def _yahoo_rating(item: dict[str, Any]) -> float:
    review = item.get("review") or {}
    seller = item.get("seller") or {}
    rating = 0.0
    if isinstance(review, dict):
        rating = _safe_float(review.get("rate"), 0.0)
    if rating <= 0 and isinstance(seller, dict):
        seller_review = seller.get("review") or {}
        if isinstance(seller_review, dict):
            rating = _safe_float(seller_review.get("rate"), 0.0)
    return round(max(3.8, min(5.0, rating or 4.4)), 1)


def yahoo_japan_item_to_product(item: dict[str, Any]) -> dict[str, Any]:
    config = yahoo_japan_config()
    price_jpy = _safe_float(item.get("price"), 0.0)
    price_usd = max(1, round(_currency_to_usd(price_jpy, "JPY", config)))
    delivery_days, delivery_date = _yahoo_delivery(item)
    description = (
        item.get("description")
        or item.get("headLine")
        or item.get("name")
        or ""
    )
    condition = "Used" if item.get("condition") == "used" else "Listed"
    seller = item.get("seller") or {}
    genre = item.get("genreCategory") or {}
    source_id = item.get("code") or item.get("url")

    return {
        "title": item.get("name") or "Yahoo! JAPAN item",
        "price": price_usd,
        "oldPrice": max(price_usd, round(price_usd * 1.08)),
        "store": "Yahoo! JAPAN",
        "image": _yahoo_image_url(item),
        "category": (
            str(genre.get("name"))
            if isinstance(genre, dict) and genre.get("name")
            else ("Consoles" if _contains_console_hint(item.get("name")) else "Accessories")
        ),
        "condition": condition,
        "rating": _yahoo_rating(item),
        "deliveryDays": delivery_days,
        "deliveryDate": delivery_date,
        "verified": bool(isinstance(seller, dict) and seller.get("isBestSeller")),
        "tags": ["Yahoo! JAPAN", "Japan", "API"],
        "marketplace": "yahoo_japan",
        "source_id": source_id,
        "source_url": item.get("url"),
        "source_search_keyword": item.get("source_search_keyword"),
        "source_search_keywords": item.get("source_search_keywords") or [],
        "source_original_query": item.get("source_original_query"),
        "source_translated_query": item.get("source_translated_query"),
        "description": description,
        "reviews": [description] if description else [],
        "source_description_loaded": bool(description),
        "listing_price": round(price_jpy, 2),
        "shipping_price": 0,
        "total_price": round(price_jpy, 2),
        "currency": "JPY",
        "seller": {
            "username": seller.get("name") if isinstance(seller, dict) else None,
            "seller_id": seller.get("sellerId") if isinstance(seller, dict) else None,
        },
        "location": {"country": "JP"},
        "additional_images": [],
        "last_marketplace_sync_at": datetime.now(timezone.utc),
    }
