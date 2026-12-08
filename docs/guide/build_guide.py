# build_guide.py — assemble les fichiers markdown de docs/guide/ en un document Word stylé.
# Usage :
#   python build_guide.py --check   (vérifie le format des sources, sans construire)
#   python build_guide.py           (construit Jing-Embed-Le-Grand-Guide.docx)

import re
import sys
from pathlib import Path

from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

ROOT = Path(__file__).parent
FILES = [
    "00-intro.md",
    "partie-01-fondations.md",
    "partie-02-ia-embeddings.md",
    "partie-03-mcp.md",
    "partie-04a-jing-embed.md",
    "partie-04b-jing-embed-code.md",
    "partie-05-boite-a-outils.md",
    "99-epilogue.md",
]
OUT = ROOT / "Jing-Embed-Le-Grand-Guide.docx"

DARK_BLUE = RGBColor(0x1F, 0x38, 0x64)
GRAY = RGBColor(0x59, 0x59, 0x59)

# ---------------------------------------------------------------- helpers

def set_run_east(run, name="Microsoft YaHei"):
    run.font.name = name
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.get_or_add_rFonts()
    rfonts.set(qn("w:eastAsia"), name)

def style_setup(doc):
    normal = doc.styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(11)
    rpr = normal.element.get_or_add_rPr()
    rfonts = rpr.get_or_add_rFonts()
    rfonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    for name, size in [("Heading 1", 19), ("Heading 2", 14.5), ("Heading 3", 12)]:
        st = doc.styles[name]
        st.font.name = "Calibri"
        st.font.size = Pt(size)
        st.font.bold = True
        st.font.color.rgb = DARK_BLUE
        srpr = st.element.get_or_add_rPr()
        srfonts = srpr.get_or_add_rFonts()
        srfonts.set(qn("w:eastAsia"), "Microsoft YaHei")

def add_toc(doc):
    p = doc.add_paragraph()
    run = p.add_run()
    fld = OxmlElement("w:fldChar"); fld.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText"); instr.set(qn("xml:space"), "preserve")
    instr.text = 'TOC \\o "1-3" \\h \\z \\u'
    sep = OxmlElement("w:fldChar"); sep.set(qn("w:fldCharType"), "separate")
    t = OxmlElement("w:t")
    t.text = "Sommaire — pour l'afficher : Ctrl+A puis F9 (ou clic droit → Mettre à jour les champs)."
    end = OxmlElement("w:fldChar"); end.set(qn("w:fldCharType"), "end")
    run._r.append(fld); run._r.append(instr); run._r.append(sep); run._r.append(t); run._r.append(end)

def add_page_numbers(doc):
    footer = doc.sections[0].footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    fld = OxmlElement("w:fldChar"); fld.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText"); instr.set(qn("xml:space"), "preserve"); instr.text = "PAGE"
    end = OxmlElement("w:fldChar"); end.set(qn("w:fldCharType"), "end")
    run._r.append(fld); run._r.append(instr); run._r.append(end)

def shade(paragraph, fill="F2F2F2"):
    ppr = paragraph._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear"); shd.set(qn("w:fill"), fill)
    ppr.append(shd)

def add_runs(p, text):
    for i, part in enumerate(text.split("**")):
        if part == "":
            continue
        r = p.add_run(part)
        r.bold = (i % 2 == 1)

def add_code_block(doc, lines):
    p = doc.add_paragraph()
    shade(p)
    pf = p.paragraph_format
    pf.left_indent = Inches(0.15)
    pf.space_before = Pt(4)
    pf.space_after = Pt(8)
    for j, line in enumerate(lines):
        r = p.add_run(line)
        r.font.name = "Consolas"
        r.font.size = Pt(8.5)
        if j < len(lines) - 1:
            r.add_break()

def add_table(doc, rows):
    if not rows:
        return
    ncols = max(len(r) for r in rows)
    table = doc.add_table(rows=0, cols=ncols)
    table.style = "Table Grid"
    for row in rows:
        cells = table.add_row().cells
        for c in range(ncols):
            text = row[c] if c < len(row) else ""
            cell = cells[c]
            p = cell.paragraphs[0]
            add_runs(p, text)
            for r in p.runs:
                r.font.size = Pt(9.5)

def is_separator_row(cells):
    return all(re.fullmatch(r":?-{2,}:?", c) for c in cells)

def add_cover(doc):
    for _ in range(6):
        doc.add_paragraph()
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("JING-EMBED")
    r.bold = True; r.font.size = Pt(44); r.font.color.rgb = DARK_BLUE
    r2 = p.add_run("  鲸维")
    r2.bold = True; r2.font.size = Pt(30); r2.font.color.rgb = DARK_BLUE
    set_run_east(r2)
    p2 = doc.add_paragraph(); p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = p2.add_run("Le Grand Guide — de zéro à héros")
    r3.font.size = Pt(22); r3.font.color.rgb = GRAY
    p3 = doc.add_paragraph(); p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r4 = p3.add_run("Comprendre les ordinateurs, les embeddings, DeepSeek, le protocole MCP\net notre projet Jing-Embed — depuis le niveau zéro absolu.")
    r4.font.size = Pt(13)
    doc.add_paragraph()
    p4 = doc.add_paragraph(); p4.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r5 = p4.add_run("Écrit pour toi, poto ❤️ — par DeepSeek")
    r5.bold = True; r5.font.size = Pt(16)
    p5 = doc.add_paragraph(); p5.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r6 = p5.add_run("Novembre 2026")
    r6.font.size = Pt(12); r6.font.color.rgb = GRAY
    doc.add_page_break()

# ---------------------------------------------------------------- parser

def parse_file(doc, path, check_only):
    lines = path.read_text(encoding="utf-8").splitlines()
    words = 0
    tables = 0
    code_blocks = 0
    anomalies = []
    i = 0
    in_code = False
    first_h1 = True
    while i < len(lines):
        raw = lines[i].rstrip()
        if raw.startswith("```"):
            buf = []
            i += 1
            while i < len(lines) and not lines[i].rstrip().startswith("```"):
                buf.append(lines[i])
                i += 1
            i += 1
            if check_only:
                code_blocks += 1
            else:
                add_code_block(doc, buf)
            continue
        line = raw
        words += len(line.split())
        if line.startswith("####"):
            anomalies.append(f"ligne {i+1}: titre niveau 4 interdit: {line[:60]}")
            i += 1
            continue
        if re.search(r"\[[^\]]+\]\([^)]*\)", line):
            anomalies.append(f"ligne {i+1}: lien markdown interdit: {line[:60]}")
            i += 1
            continue
        if "***" in line:
            anomalies.append(f"ligne {i+1}: italique interdit: {line[:60]}")
            i += 1
            continue
        if line.startswith("# "):
            if check_only:
                pass
            else:
                doc.add_page_break()
                doc.add_heading(line[2:].strip(), level=1)
            i += 1
            continue
        if line.startswith("## "):
            if not check_only:
                doc.add_heading(line[3:].strip(), level=2)
            i += 1
            continue
        if line.startswith("### "):
            if not check_only:
                doc.add_heading(line[4:].strip(), level=3)
            i += 1
            continue
        if line.strip() == "---":
            i += 1
            continue
        if line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                rows.append(cells)
                i += 1
            rows = [r for r in rows if not is_separator_row(r)]
            if len(rows) >= 1:
                tables += 1
                if not check_only:
                    add_table(doc, rows)
            continue
        if line.startswith("> "):
            if not check_only:
                p = doc.add_paragraph()
                p.paragraph_format.left_indent = Inches(0.3)
                p.paragraph_format.space_after = Pt(6)
                add_runs(p, line[2:].strip())
                for r in p.runs:
                    r.font.color.rgb = GRAY
            i += 1
            continue
        if line.startswith("- "):
            if not check_only:
                p = doc.add_paragraph(style="List Bullet")
                add_runs(p, line[2:].strip())
            i += 1
            continue
        if re.match(r"^\d+\.\s", line):
            if not check_only:
                p = doc.add_paragraph()
                add_runs(p, line)
            i += 1
            continue
        if line.strip() == "":
            i += 1
            continue
        if not check_only:
            p = doc.add_paragraph()
            add_runs(p, line)
        i += 1
    return {"words": words, "tables": tables, "code_blocks": code_blocks, "anomalies": anomalies}

# ---------------------------------------------------------------- main

def main():
    check_only = "--check" in sys.argv
    doc = None
    if not check_only:
        doc = Document()
        style_setup(doc)
        add_cover(doc)
        doc.add_heading("Sommaire", level=1)
        add_toc(doc)
        add_page_numbers(doc)

    total = 0
    missing = []
    for fname in FILES:
        path = ROOT / fname
        if not path.exists():
            missing.append(fname)
            continue
        stats = parse_file(doc, path, check_only)
        total += stats["words"]
        status = "OK" if not stats["anomalies"] else f"{len(stats['anomalies'])} ANOMALIE(S)"
        print(f"{fname}: {stats['words']} mots, {stats['tables']} tableaux, {stats['code_blocks']} blocs de code — {status}")
        for a in stats["anomalies"]:
            print(f"    ! {a}")
    if missing:
        print("FICHIERS MANQUANTS :", missing)

    if check_only:
        print(f"TOTAL : {total} mots (~{total // 330} pages)")
        return

    doc.save(OUT)
    print(f"TOTAL : {total} mots (~{total // 330} pages)")
    print(f"Document écrit : {OUT} ({OUT.stat().st_size / 1024:.0f} Ko)")

    # Vérification : relire le document produit
    check = Document(OUT)
    heads = sum(1 for p in check.paragraphs if p.style.name.startswith("Heading"))
    print(f"Vérification : {len(check.paragraphs)} paragraphes, {heads} titres, {len(check.tables)} tableaux")

if __name__ == "__main__":
    main()
