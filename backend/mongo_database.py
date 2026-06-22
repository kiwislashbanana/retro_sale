import os
from datetime import datetime, timezone
from typing import Any

from pymongo import ASCENDING, MongoClient, ReturnDocument


def get_mongo_client():
    return MongoClient(os.getenv("MONGO_URL", "mongodb://localhost:27017"))


def get_mongo_db():
    client = get_mongo_client()
    return client[os.getenv("MONGO_DB", "retro_app")]


SEED_PRODUCTS: list[dict[str, Any]] = []


def init_mongo():
    db = get_mongo_db()
    db.products.create_index([("id", ASCENDING)], unique=True)
    db.carts.create_index([("user_id", ASCENDING)], unique=True)
    db.favorites.create_index([("user_id", ASCENDING)], unique=True)
    db.orders.create_index([("user_id", ASCENDING), ("created_at", ASCENDING)])
    try:
        db.alerts.drop_index("user_id_1_product_id_1")
    except Exception:
        pass
    db.push_tokens.create_index([("token", ASCENDING)], unique=True)
    db.push_tokens.create_index([("user_id", ASCENDING)])
    db.marketplace_search_cache.create_index([("cache_key", ASCENDING)], unique=True)
    db.marketplace_search_cache.create_index([("synced_at", ASCENDING)])
    db.marketplace_search_logs.create_index([("created_at", ASCENDING)])
    db.marketplace_search_logs.create_index([("sync_query", ASCENDING)])

    now = datetime.now(timezone.utc)
    db.products.delete_many(
        {
            "marketplace": {"$exists": False},
            "source_url": {"$exists": False},
            "store": {"$in": ["AliExpress", "RetroHub", "PixelMarket", "Marketplace"]},
        }
    )
    for product in SEED_PRODUCTS:
        db.products.update_one(
            {"id": product["id"]},
            {
                "$setOnInsert": {"created_at": now},
                "$set": {**product, "updated_at": now},
            },
            upsert=True,
        )

    max_product = db.products.find_one(sort=[("id", -1)])
    max_product_id = 0 if max_product is None else max_product["id"]
    db.counters.update_one(
        {"_id": "products"},
        {"$max": {"seq": max_product_id}},
        upsert=True,
    )

    max_alert = db.alerts.find_one(sort=[("id", -1)])
    max_alert_id = 0 if max_alert is None else max_alert.get("id", 0)
    db.counters.update_one(
        {"_id": "alerts"},
        {"$max": {"seq": max_alert_id}},
        upsert=True,
    )
    for alert in db.alerts.find({"id": {"$exists": False}}):
        counter = db.counters.find_one_and_update(
            {"_id": "alerts"},
            {"$inc": {"seq": 1}},
            upsert=True,
            return_document=ReturnDocument.AFTER,
        )
        db.alerts.update_one(
            {"_id": alert["_id"]},
            {"$set": {"id": counter["seq"]}},
        )
    for alert in db.alerts.find({"id": None}):
        counter = db.counters.find_one_and_update(
            {"_id": "alerts"},
            {"$inc": {"seq": 1}},
            upsert=True,
            return_document=ReturnDocument.AFTER,
        )
        db.alerts.update_one(
            {"_id": alert["_id"]},
            {"$set": {"id": counter["seq"]}},
        )

    db.alerts.create_index([("id", ASCENDING)], unique=True)
    db.alerts.create_index(
        [("user_id", ASCENDING), ("product_id", ASCENDING)],
        unique=True,
        partialFilterExpression={"product_id": {"$type": "int"}},
    )
    db.alerts.create_index(
        [("user_id", ASCENDING), ("query", ASCENDING)],
        unique=True,
        partialFilterExpression={"query": {"$exists": True, "$gt": ""}},
    )


def serialize_document(document: dict[str, Any] | None):
    if document is None:
        return None
    result = dict(document)
    result.pop("_id", None)
    return result


def product_by_id(product_id: int):
    return serialize_document(get_mongo_db().products.find_one({"id": product_id}))


def products_by_ids(product_ids: list[int]):
    products = get_mongo_db().products.find({"id": {"$in": product_ids}})
    by_id = {product["id"]: serialize_document(product) for product in products}
    return [by_id[product_id] for product_id in product_ids if product_id in by_id]


def next_product_id():
    counters = get_mongo_db().counters
    counter = counters.find_one_and_update(
        {"_id": "products"},
        {"$inc": {"seq": 1}},
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )
    return counter["seq"]


def next_order_id():
    counter = get_mongo_db().counters.find_one_and_update(
        {"_id": "orders"},
        {"$inc": {"seq": 1}},
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )
    return counter["seq"]


def next_alert_id():
    counter = get_mongo_db().counters.find_one_and_update(
        {"_id": "alerts"},
        {"$inc": {"seq": 1}},
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )
    return counter["seq"]
