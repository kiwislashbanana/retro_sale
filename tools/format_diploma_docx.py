from __future__ import annotations

import re
import sys
from pathlib import Path

from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_LINE_SPACING
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Mm, Pt


MAIN_HEADING_RE = re.compile(r"^(?:\d+\.?\s+)?[А-ЯЁA-Z0-9 ,\-–:()]+$")
SUBHEADING_RE = re.compile(r"^\d+\.\d+(?:\.\d+)?\s+\S+")
TOC_STYLE_NAMES = {"toc 1", "toc 2", "toc 3", "toc 4", "toc heading"}
STRUCTURAL_TITLES = {
    "СОДЕРЖАНИЕ",
    "ВВЕДЕНИЕ",
    "ЗАКЛЮЧЕНИЕ",
    "СПИСОК ИСПОЛЬЗОВАННЫХ ИСТОЧНИКОВ",
    "СПИСОК ЛИТЕРАТУРЫ",
    "ПРИЛОЖЕНИЯ",
}


def set_run_font(run, size: int = 12, bold: bool | None = None) -> None:
    run.font.name = "Times New Roman"
    run.font.size = Pt(size)
    if bold is not None:
        run.font.bold = bold
    r_pr = run._element.get_or_add_rPr()
    r_fonts = r_pr.rFonts
    if r_fonts is None:
        r_fonts = OxmlElement("w:rFonts")
        r_pr.append(r_fonts)
    for attr in ("w:ascii", "w:hAnsi", "w:eastAsia", "w:cs"):
        r_fonts.set(qn(attr), "Times New Roman")


def set_style_font(style, size: int = 12, bold: bool = False) -> None:
    style.font.name = "Times New Roman"
    style.font.size = Pt(size)
    style.font.bold = bold
    r_pr = style._element.get_or_add_rPr()
    r_fonts = r_pr.rFonts
    if r_fonts is None:
        r_fonts = OxmlElement("w:rFonts")
        r_pr.append(r_fonts)
    for attr in ("w:ascii", "w:hAnsi", "w:eastAsia", "w:cs"):
        r_fonts.set(qn(attr), "Times New Roman")


def paragraph_has_page_break(paragraph) -> bool:
    return bool(paragraph._p.xpath(".//w:br[@w:type='page']"))


def paragraph_has_drawing(paragraph) -> bool:
    return bool(paragraph._p.xpath(".//w:drawing|.//w:pict"))


def remove_paragraph(paragraph) -> None:
    element = paragraph._element
    parent = element.getparent()
    if parent is not None:
        parent.remove(element)


def clean_empty_paragraphs(document: Document) -> int:
    removed = 0
    previous_empty = False
    for paragraph in list(document.paragraphs):
        text_empty = not paragraph.text.strip()
        if not text_empty:
            previous_empty = False
            continue
        if paragraph_has_page_break(paragraph) or paragraph_has_drawing(paragraph):
            previous_empty = False
            continue
        remove_paragraph(paragraph)
        removed += 1
        previous_empty = True
    return removed


def normalize_text_spacing(document: Document) -> int:
    changed = 0
    for paragraph in document.paragraphs:
        original = paragraph.text
        if not original:
            continue
        compact = re.sub(r"[ \t]{2,}", " ", original).strip()
        compact = re.sub(r"\s+([,.;:])", r"\1", compact)
        if compact == original:
            continue
        runs = paragraph.runs
        for run in runs:
            run.text = ""
        if runs:
            runs[0].text = compact
        else:
            paragraph.add_run(compact)
        changed += 1
    return changed


def paragraph_kind(paragraph) -> str:
    text = paragraph.text.strip()
    style_name = paragraph.style.name.lower()
    if not text:
        return "empty"
    if text.upper() in STRUCTURAL_TITLES or style_name == "toc heading":
        return "main_heading"
    if style_name in TOC_STYLE_NAMES or style_name.startswith("toc"):
        return "toc"
    if SUBHEADING_RE.match(text):
        return "subheading"
    upper_letters = sum(1 for char in text if char.isalpha() and char.upper() == char)
    letters = sum(1 for char in text if char.isalpha())
    mostly_upper = bool(letters) and upper_letters / letters > 0.75
    if MAIN_HEADING_RE.match(text.rstrip(".")) and (
        mostly_upper or re.match(r"^\d+\.?\s+[А-ЯЁA-Z]", text)
    ):
        return "main_heading"
    if (
        len(text) <= 100
        and not re.search(r"[.!?]$", text)
        and "\t" not in text
        and " — " not in text
        and not text.lower().startswith(("рисунок", "таблица", "где "))
    ):
        return "subheading"
    return "body"


def format_paragraph(paragraph) -> None:
    kind = paragraph_kind(paragraph)
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(0)
    fmt.space_after = Pt(0)
    fmt.line_spacing_rule = WD_LINE_SPACING.ONE_POINT_FIVE

    if kind == "toc":
        paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
        fmt.first_line_indent = None
        fmt.left_indent = None
        fmt.line_spacing_rule = WD_LINE_SPACING.SINGLE
    elif kind == "main_heading":
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        fmt.first_line_indent = None
        fmt.keep_with_next = True
        fmt.space_before = Pt(12)
        fmt.space_after = Pt(6)
    elif kind == "subheading":
        paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
        fmt.first_line_indent = None
        fmt.keep_with_next = True
        fmt.space_before = Pt(6)
        fmt.space_after = Pt(3)
    else:
        paragraph.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        fmt.first_line_indent = Cm(1.5)

    for run in paragraph.runs:
        set_run_font(run, bold=True if kind in {"main_heading", "subheading"} else None)


def format_tables(document: Document) -> None:
    for table in document.tables:
        for row in table.rows:
            for cell in row.cells:
                for paragraph in cell.paragraphs:
                    paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
                    paragraph.paragraph_format.first_line_indent = None
                    paragraph.paragraph_format.line_spacing_rule = WD_LINE_SPACING.SINGLE
                    paragraph.paragraph_format.space_before = Pt(0)
                    paragraph.paragraph_format.space_after = Pt(0)
                    for run in paragraph.runs:
                        set_run_font(run, size=12)


def configure_sections(document: Document) -> None:
    for section in document.sections:
        section.orientation = WD_ORIENT.PORTRAIT
        section.page_width = Mm(210)
        section.page_height = Mm(297)
        section.left_margin = Mm(30)
        section.right_margin = Mm(10)
        section.top_margin = Mm(20)
        section.bottom_margin = Mm(25)


def add_page_number(paragraph) -> None:
    paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    run = paragraph.add_run()
    fld_char_1 = OxmlElement("w:fldChar")
    fld_char_1.set(qn("w:fldCharType"), "begin")
    instr_text = OxmlElement("w:instrText")
    instr_text.set(qn("xml:space"), "preserve")
    instr_text.text = "PAGE"
    fld_char_2 = OxmlElement("w:fldChar")
    fld_char_2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char_1)
    run._r.append(instr_text)
    run._r.append(fld_char_2)
    set_run_font(run, size=12)


def ensure_footer_page_numbers(document: Document) -> None:
    for section in document.sections:
        footer = section.footer
        paragraph = footer.paragraphs[0] if footer.paragraphs else footer.add_paragraph()
        if paragraph.text.strip():
            continue
        add_page_number(paragraph)


def format_document(input_path: Path, output_path: Path) -> dict[str, int]:
    document = Document(str(input_path))
    configure_sections(document)

    for style_name in ("Normal", "Body Text", "Default Paragraph Font"):
        if style_name in document.styles:
            set_style_font(document.styles[style_name], size=12)

    removed_empty = clean_empty_paragraphs(document)
    compacted = normalize_text_spacing(document)

    for paragraph in document.paragraphs:
        format_paragraph(paragraph)
    format_tables(document)
    ensure_footer_page_numbers(document)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    document.save(str(output_path))
    return {
        "paragraphs": len(document.paragraphs),
        "removed_empty_paragraphs": removed_empty,
        "compacted_paragraphs": compacted,
        "tables": len(document.tables),
    }


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python tools/format_diploma_docx.py input.docx output.docx")
    input_path = Path(sys.argv[1])
    output_path = Path(sys.argv[2])
    result = format_document(input_path, output_path)
    print(result)


if __name__ == "__main__":
    main()
