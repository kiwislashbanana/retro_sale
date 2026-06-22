from pathlib import Path
from typing import Any

import joblib


BASE_DIR = Path(__file__).resolve().parent
MODEL_PATH = BASE_DIR / "model" / "text_model.pkl"
VECTORIZER_PATH = BASE_DIR / "model" / "vectorizer.pkl"

RISK_LEVELS = {
    "working_console": "low",
    "shell_only": "medium",
    "damaged": "high",
    "suspicious": "high",
}

TEXT_COMMENTS = {
    "working_console": "Описание похоже на полноценную рабочую консоль.",
    "shell_only": (
        "В описании есть признаки аксессуара, корпуса, набора игр или "
        "отдельных деталей, а не полноценной консоли."
    ),
    "damaged": "В описании есть признаки неисправности, повреждения или продажи на запчасти.",
    "suspicious": "Описание выглядит рискованным: состояние не подтверждено или есть неопределенность.",
}

NOT_CONSOLE_PATTERNS = (
    "100 games in 1",
    "100 games in one",
    "100 in 1",
    "500 games",
    "620 games",
    "1000 games",
    "built in games",
    "built-in games",
    "game collection",
    "games collection",
    "multi game",
    "multigame",
    "multi cart",
    "multicart",
    "cartridge",
    "cartridge only",
    "game cartridge",
    "games cartridge",
    "game card",
    "games card",
    "disc only",
    "game disc",
    "disc lot",
    "disc set",
    "game lot",
    "games lot",
    "games bundle",
    "umd movie",
    "manual only",
    "box only",
    "controller only",
    "gamepad only",
    "stylus",
    "touch pen",
    "screen glass",
    "protective case",
    "shell only",
    "outer shell",
    "front shell",
    "back shell",
    "housing shell",
    "replacement cover",
    "battery cover",
    "cover plate",
    "faceplate cover",
    "screen lens",
    "lcd screen",
    "button rubber",
    "screw set",
    "no motherboard",
    "console shell only",
    "body shell",
    "pick and choose",
    "sd card with games",
    "roms",
    "no console included",
    "console not included",
    "accessory",
    "accessories",
    "battery",
    "battery pack",
    "charger",
    "charging cable",
    "cable",
    "adapter",
    "converter",
    "hdmi converter",
    "hdmi adapter",
    "screen protector",
    "privacy filter",
    "protective film",
    "case only",
    "cover only",
    "replacement shell",
    "shell",
    "housing",
    "faceplate",
    "button set",
    "analog stick",
    "joystick cap",
    "key ring",
    "keychain",
    "strap",
    "ring",
    "memory card",
    "memory stick",
    "umd",
    "psp software",
    "game software",
    "for psp",
    "compatible with psp",
    "for nintendo ds",
    "for nintendo 3ds",
    "for playstation",
    "for playstation portable",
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
    "картридж",
    "только игра",
    "диск с игрой",
    "лот игр",
    "карта памяти",
    "без консоли",
    "только геймпад",
    "чехол",
    "защитная пленка",
    "ソフト",
    "ゲーム",
    "バッテリー",
    "充電",
    "充電器",
    "ケーブル",
    "コンバーター",
    "アダプター",
    "フィルム",
    "フィルター",
    "保護",
    "液晶",
    "専用",
    "対応",
    "二重かん",
    "ストラップ",
    "キーホルダー",
    "カートリッジ",
    "ディスク",
    "カード",
    "コントローラー",
    "タッチペン",
)

COMPLETE_CONSOLE_HINTS = (
    " console",
    "console ",
    " system",
    "system ",
    " handheld",
    "handheld ",
    "psp-3000 console",
    "psp 3000 console",
    "psp-3000",
    "psp 3000",
    "psp-2000",
    "psp 2000",
    "ps vita",
    "playstation vita",
    "playstation 2",
    "ps2 console",
    "game boy advance",
    "nintendo ds lite",
    "nintendo 3ds",
    "本体",
    "ゲーム機",
    "携帯ゲーム機",
    "プレイステーションポータブル",
    "プレステ",
)

HARD_NOT_CONSOLE_PATTERNS = (
    "no console included",
    "console not included",
    "not a console",
    "case only",
    "cover only",
    "disc only",
    "cartridge only",
    "game cartridge",
    "game card",
    "games card",
    "game disc",
    "disc lot",
    "disc set",
    "controller only",
    "gamepad only",
    "manual only",
    "box only",
    "game only",
    "replacement shell",
    "shell",
    "shell only",
    "outer shell",
    "front shell",
    "back shell",
    "housing shell",
    "replacement cover",
    "battery cover",
    "cover plate",
    "faceplate",
    "screen lens",
    "lcd screen",
    "button rubber",
    "screw set",
    "no motherboard",
    "console shell only",
    "body shell",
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
    "battery",
    "battery pack",
    "charger",
    "charging cable",
    "cable",
    "converter",
    "hdmi adapter",
    "memory card",
    "memory stick",
    "software",
    "ac adapter",
    "power adapter",
    "картридж",
    "только игра",
    "диск с игрой",
    "карта памяти",
    "без консоли",
    "アダプター",
    "バッテリー",
    "充電器",
    "充電",
    "ケーブル",
    "ソフト",
    "メモリー",
    "保護",
    "専用ac",
    "カートリッジ",
    "ディスク",
    "カード",
    "コントローラー",
    "タッチペン",
)

STRONG_NOT_CONSOLE_PATTERNS = (
    "100 games in 1",
    "100 games in one",
    "100 in 1",
    "500 games",
    "620 games",
    "1000 games",
    "built in games",
    "built-in games",
    "multi game",
    "multigame",
    "multi cart",
    "multicart",
    "no console included",
    "console not included",
    "not a console",
    "cartridge only",
    "game cartridge",
    "game card",
    "games card",
    "disc only",
    "game disc",
    "disc lot",
    "disc set",
    "game lot",
    "games lot",
    "manual only",
    "box only",
    "controller only",
    "gamepad only",
    "replacement shell",
    "shell",
    "shell only",
    "outer shell",
    "front shell",
    "back shell",
    "housing shell",
    "replacement cover",
    "battery cover",
    "cover plate",
    "faceplate",
    "screen lens",
    "lcd screen",
    "button rubber",
    "screw set",
    "no motherboard",
    "console shell only",
    "body shell",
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
    "только игра",
    "диск с игрой",
    "без консоли",
    "カートリッジ",
    "ディスク",
    "カード",
)

DAMAGED_HINTS = (
    "broken",
    "damaged",
    "defective",
    "for parts",
    "repair",
    "no power",
    "untested",
    "junk",
    "сломана",
    "сломан",
    "неисправ",
    "ремонт",
    "запчаст",
    "ジャンク",
)


def _load_model() -> tuple[Any, Any]:
    if not MODEL_PATH.exists() or not VECTORIZER_PATH.exists():
        raise FileNotFoundError(
            "Text classifier files were not found. Run: python ml/train_text_model.py"
        )

    model = joblib.load(MODEL_PATH)
    vectorizer = joblib.load(VECTORIZER_PATH)
    return model, vectorizer


def _combine_text(title: str, description: str, reviews: list[str]) -> str:
    review_text = " ".join(review for review in reviews if review)
    return f"{title or ''} {description or ''} {review_text}".strip()


def _rule_based_prediction(combined_text: str) -> dict | None:
    normalized = combined_text.lower()
    has_complete_console_hint = any(hint in normalized for hint in COMPLETE_CONSOLE_HINTS)
    has_hard_not_console_hint = any(pattern in normalized for pattern in HARD_NOT_CONSOLE_PATTERNS)
    has_not_console_hint = any(pattern in normalized for pattern in NOT_CONSOLE_PATTERNS)
    has_strong_not_console_hint = any(
        pattern in normalized for pattern in STRONG_NOT_CONSOLE_PATTERNS
    )
    has_damage_hint = any(hint in normalized for hint in DAMAGED_HINTS)

    if (
        has_strong_not_console_hint
        or (has_not_console_hint and not has_complete_console_hint)
        or (has_hard_not_console_hint and not has_complete_console_hint)
    ):
        return {
            "text_status": "shell_only",
            "text_risk_level": RISK_LEVELS["shell_only"],
            "text_confidence": 0.98,
            "text_comment": (
                "В описании есть признаки аксессуара, набора игр, дисков или деталей, "
                "а не полноценной консоли."
            ),
        }

    if has_complete_console_hint and not has_hard_not_console_hint and not has_damage_hint:
        return {
            "text_status": "working_console",
            "text_risk_level": RISK_LEVELS["working_console"],
            "text_confidence": 0.86,
            "text_comment": TEXT_COMMENTS["working_console"],
        }

    return None


def predict_product_text(title: str, description: str, reviews: list[str]) -> dict:
    combined_text = _combine_text(title, description, reviews)
    rule_prediction = _rule_based_prediction(combined_text)
    if rule_prediction:
        return rule_prediction

    model, vectorizer = _load_model()

    text_vector = vectorizer.transform([combined_text])
    prediction = model.predict(text_vector)[0]

    confidence = 0.0
    if hasattr(model, "predict_proba"):
        probabilities = model.predict_proba(text_vector)[0]
        confidence = float(max(probabilities))

    return {
        "text_status": prediction,
        "text_risk_level": RISK_LEVELS.get(prediction, "high"),
        "text_confidence": round(confidence, 2),
        "text_comment": TEXT_COMMENTS.get(prediction, "Описание объявления проверено."),
    }
