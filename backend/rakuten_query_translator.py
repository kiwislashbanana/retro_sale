from __future__ import annotations

import re
from dataclasses import dataclass


@dataclass(frozen=True)
class RakutenQueryTranslation:
    original: str
    primary: str
    variants: list[str]
    detected_terms: list[str]


_GENERIC_WORDS = {
    "a",
    "an",
    "and",
    "buy",
    "cheap",
    "console",
    "for",
    "game",
    "gaming",
    "in",
    "new",
    "of",
    "old",
    "original",
    "retro",
    "sale",
    "system",
    "the",
    "used",
    "video",
    "with",
    "дешево",
    "игровая",
    "игровой",
    "консоль",
    "купить",
    "новая",
    "оригинал",
    "оригинальная",
    "приставка",
    "ретро",
    "старая",
}

_TERM_RULES: tuple[tuple[str, str, str], ...] = (
    (r"\b(psp\s*2000|psp-?2000|псп\s*2000)\b", "PSP 2000", "psp_2000"),
    (r"\b(psp\s*3000|psp-?3000|псп\s*3000)\b", "PSP 3000", "psp_3000"),
    (r"\b(playstation\s*portable|psp|psp\s*1000|псп|пи\s*эс\s*пи)\b", "PSP", "psp"),
    (r"\b(ps\s*vita|playstation\s*vita|vita|вита|пс\s*вита)\b", "PS Vita", "ps_vita"),
    (r"\b(playstation\s*1|ps1|ps\s*one|psx|плейстейшн\s*1|пс\s*1)\b", "PS1", "ps1"),
    (r"\b(playstation\s*2|ps2|ps\s*2|плейстейшн\s*2|пс\s*2)\b", "PS2", "ps2"),
    (r"\b(playstation\s*3|ps3|ps\s*3|плейстейшн\s*3|пс\s*3)\b", "PS3", "ps3"),
    (r"\b(playstation\s*4|ps4|ps\s*4|плейстейшн\s*4|пс\s*4)\b", "PS4", "ps4"),
    (r"\b(game\s*boy\s*advance|gba|гейм\s*бой\s*адванс)\b", "ゲームボーイアドバンス", "gba"),
    (r"\b(game\s*boy\s*color|gbc|гейм\s*бой\s*колор)\b", "ゲームボーイカラー", "gbc"),
    (r"\b(game\s*boy|gameboy|гейм\s*бой)\b", "ゲームボーイ", "game_boy"),
    (r"\b(game\s*cube|gamecube|гейм\s*куб)\b", "ゲームキューブ", "gamecube"),
    (r"\b(nintendo\s*64|n64|нинтендо\s*64)\b", "ニンテンドー64", "n64"),
    (r"\b(nintendo\s*ds|nds|ds lite|дс|нинтендо\s*дс)\b", "ニンテンドーDS", "nintendo_ds"),
    (r"\b(nintendo\s*3ds|3ds|new\s*3ds|нинтендо\s*3дс)\b", "ニンテンドー3DS", "nintendo_3ds"),
    (r"\b(nintendo\s*wii\s*u|wii\s*u|ви\s*ю)\b", "Wii U", "wii_u"),
    (r"\b(nintendo\s*wii|wii|нинтендо\s*wii|ви)\b", "Wii", "wii"),
    (r"\b(nintendo\s*switch\s*lite|switch\s*lite|свитч\s*лайт)\b", "Switch Lite", "switch_lite"),
    (r"\b(nintendo\s*switch|switch|свитч|нинтендо\s*свитч)\b", "Nintendo Switch", "switch"),
    (r"\b(famicom|фамиком)\b", "ファミコン", "famicom"),
    (r"\b(super\s*famicom|sfc|супер\s*фамиком)\b", "スーパーファミコン", "super_famicom"),
    (r"\b(sega\s*mega\s*drive|mega\s*drive|genesis|мега\s*драйв)\b", "メガドライブ", "mega_drive"),
    (r"\b(sega\s*dreamcast|dreamcast|др?имкаст)\b", "ドリームキャスト", "dreamcast"),
    (r"\b(sega\s*saturn|saturn|сатурн)\b", "セガサターン", "saturn"),
    (r"\b(xbox\s*360|иксбокс\s*360)\b", "Xbox 360", "xbox_360"),
    (r"\b(xbox\s*one|иксбокс\s*one|иксбокс\s*ван)\b", "Xbox One", "xbox_one"),
    (r"\b(original\s*xbox|xbox\s*classic|xbox|иксбокс)\b", "Xbox", "xbox"),
    (r"\b(console|system|приставка|консоль|本体)\b", "本体", "console"),
    (r"\b(bundle|комплект|набор)\b", "セット", "bundle"),
    (r"\b(controller|gamepad|джойстик|геймпад)\b", "コントローラー", "controller"),
    (r"\b(battery|battery\s*pack|аккумулятор|батарея)\b", "バッテリー", "battery"),
    (r"\b(charger|charging|зарядка|зарядное)\b", "充電器", "charger"),
    (r"\b(cable|cord|кабель|шнур)\b", "ケーブル", "cable"),
    (r"\b(adapter|adaptor|адаптер)\b", "アダプター", "adapter"),
    (r"\b(memory\s*card|memory\s*stick|карта\s*памяти|флешка)\b", "メモリーカード", "memory_card"),
    (r"\b(case|cover|shell|housing|корпус|чехол|крышка)\b", "ケース", "case"),
    (r"\b(screen\s*protector|protector|film|пленка|защитная\s*пленка)\b", "保護フィルム", "protector"),
    (r"\b(game|games|software|disc|umd|игра|игры|диск)\b", "ソフト", "software"),
    (r"\b(working|tested|рабочая|рабочий|проверенная|проверенный)\b", "動作確認済み", "working"),
    (r"\b(broken|damaged|repair|parts|сломанная|неисправная|ремонт|запчасти)\b", "ジャンク", "junk"),
)

_MODEL_ONLY_ALIASES = {
    "psp": "PSP",
    "psp_2000": "PSP 2000",
    "psp_3000": "PSP 3000",
    "ps_vita": "PS Vita",
    "ps1": "PS1",
    "ps2": "PS2",
    "ps3": "PS3",
    "ps4": "PS4",
    "gamecube": "ゲームキューブ",
    "game_boy": "ゲームボーイ",
    "gba": "ゲームボーイアドバンス",
    "gbc": "ゲームボーイカラー",
    "n64": "ニンテンドー64",
    "nintendo_ds": "ニンテンドーDS",
    "nintendo_3ds": "ニンテンドー3DS",
    "wii": "Wii",
    "wii_u": "Wii U",
    "switch": "Nintendo Switch",
    "switch_lite": "Switch Lite",
    "famicom": "ファミコン",
    "super_famicom": "スーパーファミコン",
    "mega_drive": "メガドライブ",
    "dreamcast": "ドリームキャスト",
    "saturn": "セガサターン",
    "xbox": "Xbox",
    "xbox_360": "Xbox 360",
    "xbox_one": "Xbox One",
}

_ACCESSORY_TERM_IDS = {
    "adapter",
    "battery",
    "cable",
    "case",
    "charger",
    "controller",
    "memory_card",
    "protector",
    "software",
}


def _normalize(query: str) -> str:
    normalized = query.casefold().replace("ё", "е")
    normalized = re.sub(r"[-_/]+", " ", normalized)
    return re.sub(r"\s+", " ", normalized).strip()


def _remaining_tokens(text: str) -> list[str]:
    tokens = re.findall(r"[a-z0-9]+|[а-я0-9]+", text)
    return [token for token in tokens if token not in _GENERIC_WORDS and len(token) > 1]


def _append_unique(values: list[str], value: str) -> None:
    cleaned = re.sub(r"\s+", " ", value).strip()
    if cleaned and cleaned not in values:
        values.append(cleaned)


def translate_rakuten_query(query: str, max_variants: int = 5) -> RakutenQueryTranslation:
    original = query.strip()
    normalized = _normalize(original)
    if not normalized:
        return RakutenQueryTranslation(original=query, primary=query, variants=[query], detected_terms=[])

    translated_terms: list[str] = []
    detected_terms: list[str] = []
    consumed = normalized

    for pattern, translated, term_id in _TERM_RULES:
        if re.search(pattern, consumed):
            _append_unique(translated_terms, translated)
            _append_unique(detected_terms, term_id)
            consumed = re.sub(pattern, " ", consumed)

    for token in _remaining_tokens(consumed):
        if token.isdigit():
            _append_unique(translated_terms, token)

    has_model = any(term in _MODEL_ONLY_ALIASES for term in detected_terms)
    has_accessory = any(term in _ACCESSORY_TERM_IDS for term in detected_terms)
    if has_model and not has_accessory and "console" not in detected_terms and "junk" not in detected_terms:
        _append_unique(translated_terms, "本体")

    model_terms = [term for term in detected_terms if term in _MODEL_ONLY_ALIASES]
    variants: list[str] = []
    if model_terms:
        model = _MODEL_ONLY_ALIASES[model_terms[-1]]
        if "junk" in detected_terms:
            _append_unique(variants, f"{model} ジャンク")
        elif has_accessory:
            accessory_terms = [
                value
                for value, term_id in ((translated, term_id) for _, translated, term_id in _TERM_RULES)
                if term_id in detected_terms and term_id in _ACCESSORY_TERM_IDS
            ]
            for accessory in accessory_terms:
                _append_unique(variants, f"{model} {accessory}")
        else:
            _append_unique(variants, f"{model} 本体")
            _append_unique(variants, model)

    primary = " ".join(translated_terms) if translated_terms else original
    _append_unique(variants, primary)

    _append_unique(variants, original)
    return RakutenQueryTranslation(
        original=original,
        primary=variants[0],
        variants=variants[:max(1, max_variants)],
        detected_terms=detected_terms,
    )
