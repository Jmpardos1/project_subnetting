from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "output" / "pdf" / "Ficha_Subnetting_Mision24.pdf"
FONT_DIR = Path("C:/Windows/Fonts")


def register_fonts() -> tuple[str, str]:
    regular = FONT_DIR / "segoeui.ttf"
    bold = FONT_DIR / "segoeuib.ttf"
    if regular.exists() and bold.exists():
        pdfmetrics.registerFont(TTFont("FichaRegular", str(regular)))
        pdfmetrics.registerFont(TTFont("FichaBold", str(bold)))
        return "FichaRegular", "FichaBold"
    return "Helvetica", "Helvetica-Bold"


REGULAR, BOLD = register_fonts()
INK = colors.HexColor("#172118")
GREEN = colors.HexColor("#0B1A11")
PHOSPHOR = colors.HexColor("#72F19B")
AMBER = colors.HexColor("#D6A84B")
PAPER = colors.HexColor("#F2F0DD")
MUTED = colors.HexColor("#53655A")


body = ParagraphStyle(
    "Body",
    fontName=REGULAR,
    fontSize=9.2,
    leading=11.8,
    textColor=INK,
    alignment=TA_LEFT,
    spaceAfter=4,
)
section = ParagraphStyle(
    "Section",
    parent=body,
    fontName=BOLD,
    fontSize=11,
    leading=13.2,
    textColor=colors.HexColor("#28643E"),
    spaceBefore=3,
    spaceAfter=4,
)
small = ParagraphStyle(
    "Small",
    parent=body,
    fontSize=8.1,
    leading=10,
    textColor=MUTED,
)


def p(text: str, style=body) -> Paragraph:
    return Paragraph(text, style)


def build_column_left():
    return [
        p("PROBLEMA Y PUNTO DE DOLOR", section),
        p(
            "Subnetting suele aprenderse memorizando tablas y fórmulas aisladas. La dificultad real aparece al diseñar: calcular el tamaño correcto, alinear la red, reservar gateway, evitar solapamientos y decidir si una solicitud es viable. Un resultado incorrecto rara vez revela qué concepto falló."
        ),
        Spacer(1, 3),
        p("LA SOLUCIÓN", section),
        p(
            "El estudiante trabaja como analista de TI. Cada misión inicia con una entrevista animada: cliente y analista levantan contexto, capacidad y restricciones. Después, el jugador consulta la carpeta y la calculadora, distribuye subredes y emite un dictamen de <b>Aprobado</b> o <b>Rechazado</b>."
        ),
        p(
            "El primer caso enseña desde cero IPv4, prefijo, capacidad, red, gateway y broadcast. Los botones [i], el manual, la calculadora y las pistas siguen disponibles después del tutorial. El revisor acepta cualquier solución válida y explica la causa de cada error."
        ),
        p(
            "La campaña contiene una misión tutorial y cuatro misiones: FLSM, VLSM, capacidad, enlace /30 y VLAN con capa 3."
        ),
    ]


def build_column_right():
    return [
        p("RESULTADO DE APRENDIZAJE", section),
        p(
            "Después de jugar, el estudiante podrá:<br/>"
            "• dimensionar y alinear subredes FLSM/VLSM;<br/>"
            "• identificar red, broadcast, rango usable y gateway;<br/>"
            "• evitar solapamientos y salidas del bloque;<br/>"
            "• justificar cuándo una solicitud se rechaza;<br/>"
            "• reservar un /30 para un enlace punto a punto;<br/>"
            "• relacionar VLAN, subred y comunicación de capa 3."
        ),
        Spacer(1, 3),
        p("INSTRUCCIONES DE USO", section),
        p(
            "1. Abrir el juego en un navegador moderno.<br/>"
            "2. Escuchar el encargo y revisar <b>CARPETA</b>.<br/>"
            "3. Usar <b>CALC.</b> para comprender el tamaño.<br/>"
            "4. Arrastrar las fichas a la regla o escribir red, prefijo y gateway.<br/>"
            "5. Elegir <b>APROBADO</b> o <b>RECHAZADO</b> y pulsar <b>ENTREGAR</b>.<br/>"
            "6. Leer las observaciones, corregir y volver a entregar."
        ),
        Spacer(1, 4),
        p(
            "No requiere cuenta ni instalación. El progreso se guarda únicamente en el navegador del estudiante.",
            small,
        ),
    ]


def draw_page(canvas, doc):
    width, height = A4
    canvas.saveState()
    canvas.setFillColor(GREEN)
    canvas.rect(0, height - 49 * mm, width, 49 * mm, stroke=0, fill=1)
    canvas.setFillColor(PHOSPHOR)
    canvas.setFont(BOLD, 23)
    canvas.drawString(17 * mm, height - 22 * mm, "SUBNETTING: MISIÓN /24")
    canvas.setFillColor(AMBER)
    canvas.setFont(BOLD, 9)
    canvas.drawString(17 * mm, height - 31 * mm, "JUEGO EDUCATIVO INTERACTIVO  /  GODOT 4.3")
    canvas.setFillColor(colors.HexColor("#D6DFD5"))
    canvas.setFont(REGULAR, 8.2)
    canvas.drawString(17 * mm, height - 39 * mm, "Aprender subnetting tomando decisiones reales, no memorizando respuestas.")
    canvas.setStrokeColor(AMBER)
    canvas.setLineWidth(1.2)
    canvas.line(17 * mm, height - 43 * mm, width - 17 * mm, height - 43 * mm)

    # Learning loop at the bottom of the page.
    canvas.setFillColor(colors.HexColor("#E4E5D2"))
    canvas.roundRect(15 * mm, 25 * mm, width - 30 * mm, 88 * mm, 2 * mm, stroke=0, fill=1)
    canvas.setFillColor(colors.HexColor("#28643E"))
    canvas.setFont(BOLD, 9)
    canvas.drawString(20 * mm, 103 * mm, "FLUJO DE APRENDIZAJE")
    steps = [
        ("1", "ENTREVISTA", "Cliente y analista levantan requisitos"),
        ("2", "CALCULA", "Comprende tamaño y rango"),
        ("3", "DISEÑA", "Distribuye el bloque visualmente"),
        ("4", "JUSTIFICA", "Aprueba, rechaza y corrige"),
    ]
    card_width = (width - 40 * mm) / 4
    for index, (number, title, caption) in enumerate(steps):
        x = 20 * mm + index * card_width
        canvas.setFillColor(GREEN)
        canvas.circle(x + 4 * mm, 84 * mm, 4 * mm, stroke=0, fill=1)
        canvas.setFillColor(PHOSPHOR)
        canvas.setFont(BOLD, 7)
        canvas.drawCentredString(x + 4 * mm, 82.2 * mm, number)
        canvas.setFillColor(INK)
        canvas.setFont(BOLD, 8)
        canvas.drawString(x + 10 * mm, 85 * mm, title)
        canvas.setFillColor(MUTED)
        canvas.setFont(REGULAR, 6.7)
        words = caption.split()
        midpoint = max(1, len(words) // 2)
        canvas.drawString(x + 10 * mm, 77 * mm, " ".join(words[:midpoint]))
        canvas.drawString(x + 10 * mm, 71.5 * mm, " ".join(words[midpoint:]))
    canvas.setStrokeColor(colors.HexColor("#A8AD96"))
    canvas.setLineWidth(0.6)
    canvas.line(20 * mm, 58 * mm, width - 20 * mm, 58 * mm)
    metrics = [("4+1", "MISIONES"), ("11", "PASOS GUIADOS"), ("19", "PRUEBAS"), ("0", "CUENTAS")]
    metric_width = (width - 40 * mm) / 4
    for index, (value, label) in enumerate(metrics):
        center = 20 * mm + metric_width * (index + 0.5)
        canvas.setFillColor(colors.HexColor("#28643E"))
        canvas.setFont(BOLD, 17)
        canvas.drawCentredString(center, 43 * mm, value)
        canvas.setFillColor(MUTED)
        canvas.setFont(BOLD, 6.8)
        canvas.drawCentredString(center, 35 * mm, label)
    canvas.setFillColor(GREEN)
    canvas.rect(0, 0, width, 11 * mm, stroke=0, fill=1)
    canvas.setFillColor(PHOSPHOR)
    canvas.setFont(BOLD, 7)
    canvas.drawString(17 * mm, 4.3 * mm, "ENTREGA LISTA  •  TUTORIAL + 4 MISIONES  •  CINEMÁTICAS  •  ACCESO SIN CUENTA")
    canvas.restoreState()


def main():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc = SimpleDocTemplate(
        str(OUTPUT),
        pagesize=A4,
        leftMargin=15 * mm,
        rightMargin=15 * mm,
        topMargin=55 * mm,
        bottomMargin=16 * mm,
        title="Subnetting: Misión /24 - Ficha de la solución",
        author="Equipo de laboratorio",
    )
    columns = Table(
        [[build_column_left(), build_column_right()]],
        colWidths=[86 * mm, 86 * mm],
        hAlign="CENTER",
        style=TableStyle(
            [
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("LEFTPADDING", (0, 0), (0, 0), 0),
                ("RIGHTPADDING", (0, 0), (0, 0), 6 * mm),
                ("LEFTPADDING", (1, 0), (1, 0), 6 * mm),
                ("RIGHTPADDING", (1, 0), (1, 0), 0),
                ("LINEBEFORE", (1, 0), (1, 0), 0.7, colors.HexColor("#9AA58F")),
                ("BACKGROUND", (0, 0), (-1, -1), PAPER),
            ]
        ),
    )
    doc.build([columns], onFirstPage=draw_page)
    print(OUTPUT)


if __name__ == "__main__":
    main()
