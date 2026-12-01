from pathlib import Path

import pymupdf
from pypdf import PdfReader
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
PDF = ROOT / "output" / "pdf" / "Ficha_Subnetting_Mision24.pdf"
PNG = ROOT / "tmp" / "pdfs" / "ficha-page-1.png"
PREVIEW = ROOT / "tmp" / "pdfs" / "ficha-preview.png"

reader = PdfReader(str(PDF))
if len(reader.pages) != 1:
    raise SystemExit(f"La ficha debe tener 1 página y tiene {len(reader.pages)}")
text = reader.pages[0].extract_text() or ""
for phrase in ["PROBLEMA Y PUNTO DE DOLOR", "RESULTADO DE APRENDIZAJE", "INSTRUCCIONES DE USO"]:
    if phrase not in text:
        raise SystemExit(f"Falta contenido obligatorio: {phrase}")

PNG.parent.mkdir(parents=True, exist_ok=True)
document = pymupdf.open(str(PDF))
page = document[0]
pixmap = page.get_pixmap(matrix=pymupdf.Matrix(1.7, 1.7), alpha=False)
pixmap.save(str(PNG))
with Image.open(PNG) as rendered:
    rendered.thumbnail((253, 358), Image.Resampling.LANCZOS)
    rendered.save(PREVIEW)
print(f"PDF_OK pages=1 words={len(text.split())} render={PNG} preview={PREVIEW}")
