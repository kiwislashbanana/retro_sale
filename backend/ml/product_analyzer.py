from ml.image_classifier import predict_product_image
from ml.predict_text_model import RISK_LEVELS, predict_product_text
from translation_service import TranslationService


FINAL_COMMENTS = {
    "working_console": "Товар выглядит как рабочая консоль. Риск покупки низкий.",
    "shell_only": (
        "Похоже, продается корпус, аксессуар, набор игр или отдельные детали. "
        "Перед покупкой стоит проверить комплектацию."
    ),
    "damaged": "Товар выглядит поврежденным или неисправным. Риск покупки высокий.",
    "suspicious": (
        "Объявление выглядит недостаточно достоверным. "
        "Перед покупкой стоит дополнительно проверить состояние товара."
    ),
}


def _merge_status(text_status: str, image_status: str) -> str:
    if text_status == "damaged" or image_status == "damaged":
        return "damaged"
    if text_status == "shell_only" or image_status == "shell_only":
        return "shell_only"
    if text_status == "suspicious":
        return "suspicious"
    return "working_console"


def _skipped_image_analysis() -> dict:
    return {
        "image_status": "not_checked",
        "image_confidence": 0.0,
        "image_comment": "Фото не проверялось для демонстрационного источника.",
    }


def analyze_product(product: dict) -> dict:
    title = product.get("title", "")
    description = product.get("description", "")
    reviews = product.get("reviews") or []

    title_en = TranslationService.translate_to_english(title, source_language="auto")
    description_en = TranslationService.translate_to_english(
        description,
        source_language="auto",
    )
    reviews_en = TranslationService.translate_list_to_english(
        reviews,
        source_language="auto",
    )

    text_analysis = predict_product_text(
        title=title_en,
        description=description_en,
        reviews=reviews_en,
    )
    image_analysis = (
        _skipped_image_analysis()
        if product.get("skip_image_analysis")
        else predict_product_image(product.get("image_url"))
    )

    final_status = _merge_status(
        text_analysis["text_status"],
        image_analysis["image_status"],
    )
    confidence = text_analysis["text_confidence"]
    if image_analysis["image_status"] in ("shell_only", "damaged"):
        confidence = max(confidence, image_analysis.get("image_confidence") or 0.75)

    return {
        "status": final_status,
        "risk_level": RISK_LEVELS.get(final_status, "high"),
        "confidence": round(float(confidence), 2),
        "text_analysis": text_analysis,
        "image_analysis": image_analysis,
        "final_comment": FINAL_COMMENTS.get(
            final_status,
            "Товар проверен по описанию и фото.",
        ),
    }
