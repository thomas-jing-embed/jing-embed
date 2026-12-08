# build_guide_avance.py — assemble les parties avancées (volume 2) en un document Word stylé.
# Réutilise l'assembleur build_guide.py (parseur, styles, sommaire, pagination) : seul le
# contenu change — couverture, liste des fichiers et fichier de sortie.
# Usage :
#   python build_guide_avance.py --check   (vérifie le format des sources, sans construire)
#   python build_guide_avance.py           (construit Jing-Embed-Guide-Avance.docx)

import sys
from pathlib import Path

from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Pt

sys.path.insert(0, str(Path(__file__).parent))
import build_guide as bg

bg.FILES = [
    "00-avant-propos-avance.md",
    "partie-06-transformer-bge-m3.md",
    "partie-07-onnx-ort.md",
    "partie-08-mcp-specification.md",
    "partie-09-jvm-ingenieur.md",
    "partie-10-performance-scalabilite.md",
    "partie-11-securite-defensive.md",
    "partie-12-methodologie-benchmark.md",
    "partie-13-excellence-fonctionnelle.md",
]
bg.OUT = bg.ROOT / "Jing-Embed-Guide-Avance.docx"


def add_cover_avance(doc):
    for _ in range(6):
        doc.add_paragraph()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("JING-EMBED")
    r.bold = True
    r.font.size = Pt(44)
    r.font.color.rgb = bg.DARK_BLUE
    r2 = p.add_run("  鲸维")
    r2.bold = True
    r2.font.size = Pt(30)
    r2.font.color.rgb = bg.DARK_BLUE
    bg.set_run_east(r2)
    p2 = doc.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = p2.add_run("Le Guide Avancé — de héros à expert mondial")
    r3.font.size = Pt(22)
    r3.font.color.rgb = bg.GRAY
    p3 = doc.add_paragraph()
    p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r4 = p3.add_run(
        "L'intérieur des transformeurs et de bge-m3, ONNX Runtime en profondeur,\n"
        "MCP au niveau spécification, la JVM pour l'ingénieur, la performance\n"
        "et la scalabilité, la sécurité défensive et la science du benchmark —\n"
        "tout ce qu'il faut pour lire un papier de recherche et construire\n"
        "un serveur de classe mondiale. Volume 2, suite du Grand Guide."
    )
    r4.font.size = Pt(13)
    doc.add_paragraph()
    p4 = doc.add_paragraph()
    p4.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r5 = p4.add_run("Écrit pour toi, poto ❤️ — par DeepSeek")
    r5.bold = True
    r5.font.size = Pt(16)
    p5 = doc.add_paragraph()
    p5.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r6 = p5.add_run("Novembre 2026")
    r6.font.size = Pt(12)
    r6.font.color.rgb = bg.GRAY
    doc.add_page_break()


bg.add_cover = add_cover_avance

if __name__ == "__main__":
    bg.main()
