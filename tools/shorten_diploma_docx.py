from __future__ import annotations

import sys
from pathlib import Path

from docx import Document


REPEATED_PREFIX = "Дополнительный аспект раздела"
ECONOMICS_HEADING = "4. ЭКОНОМИЧЕСКАЯ ЧАСТЬ"
SAFETY_HEADING = "5. ОХРАНА ТРУДА И ТЕХНИКА БЕЗОПАСНОСТИ"


def remove_paragraph(paragraph) -> None:
    element = paragraph._element
    parent = element.getparent()
    if parent is not None:
        parent.remove(element)


def protected_section(paragraph_text: str, current: str | None) -> str | None:
    text = paragraph_text.strip()
    if text == ECONOMICS_HEADING:
        return "economics"
    if text == SAFETY_HEADING:
        return "safety"
    if text == "ЗАКЛЮЧЕНИЕ":
        return None
    return current


def shorten_document(input_path: Path, output_path: Path) -> dict[str, int]:
    document = Document(str(input_path))
    section: str | None = None
    removed_repeated = 0

    for paragraph in list(document.paragraphs):
        section = protected_section(paragraph.text, section)
        if section in {"economics", "safety"}:
            continue
        if paragraph.text.strip().startswith(REPEATED_PREFIX):
            remove_paragraph(paragraph)
            removed_repeated += 1

    output_path.parent.mkdir(parents=True, exist_ok=True)
    document.save(str(output_path))
    return {
        "paragraphs": len(document.paragraphs),
        "removed_repeated_paragraphs": removed_repeated,
        "tables": len(document.tables),
    }


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python tools/shorten_diploma_docx.py input.docx output.docx")
    result = shorten_document(Path(sys.argv[1]), Path(sys.argv[2]))
    print(result)


if __name__ == "__main__":
    main()
