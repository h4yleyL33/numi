"""Buat PDF tugas deployment dari isi yang sama dengan Google Docs."""
from pathlib import Path
import json
from xml.sax.saxutils import escape
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import BaseDocTemplate, PageTemplate, Frame, NextPageTemplate, Paragraph, Spacer, Image, PageBreak
from reportlab.lib.utils import ImageReader

ROOT = Path(__file__).resolve().parent
# ROOT = repository/docs/05-deployment.
OUT = ROOT.parents[1] / 'output/pdf'
OUT.mkdir(parents=True, exist_ok=True)
NAME = '240003_240009_247001_240007_240045_Deployment Diagram.pdf'
pdfmetrics.registerFont(TTFont('Arial', 'C:/Windows/Fonts/arial.ttf'))
pdfmetrics.registerFont(TTFont('ArialBold', 'C:/Windows/Fonts/arialbd.ttf'))
styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name='BodyNumi', fontName='Arial', fontSize=11,
    leading=15, spaceAfter=10, textColor=colors.HexColor('#202020')))
styles.add(ParagraphStyle(name='TitleNumi', fontName='ArialBold', fontSize=24,
    leading=29, spaceAfter=14))
styles.add(ParagraphStyle(name='HeadNumi', fontName='ArialBold', fontSize=18,
    leading=23, spaceAfter=12))
styles.add(ParagraphStyle(name='CaptionNumi', fontName='Arial', fontSize=9,
    leading=12, spaceAfter=10, textColor=colors.HexColor('#444444')))

def paragraph(text, style='BodyNumi'):
    return Paragraph(escape(text).replace('\n', '<br/>'), styles[style])

def footer(canvas, doc):
    canvas.setFont('Arial', 9)
    canvas.setFillColor(colors.HexColor('#666666'))
    canvas.drawString(36, 20, 'Numi | Deployment | 19 November 2026')
    canvas.drawRightString(canvas._pagesize[0]-36, 20, str(doc.page))

story = []
for idx, page in enumerate(json.loads((ROOT/'deployment-content.json').read_text(encoding='utf-8'))):
    if idx:
        story.append(NextPageTemplate('portrait' if idx == 3 else 'landscape'))
        story.append(PageBreak())
    story.append(paragraph(page['title'], 'TitleNumi' if idx == 0 else 'HeadNumi'))
    if page.get('subtitle'):
        story.append(paragraph(page['subtitle'], 'CaptionNumi'))
    if page.get('image'):
        img = ROOT/page['image']
        w,h = ImageReader(str(img)).getSize()
        # Diagram utama lebar; alur vertikal memakai tinggi halaman secara efisien.
        maxw,maxh = (760, 392) if idx == 1 else (510, 610)
        scale = min(maxw/w, maxh/h)
        story.append(Image(str(img), width=w*scale, height=h*scale))
        story.append(Spacer(1,6))
        story.append(paragraph(page['caption'], 'CaptionNumi'))
    for text in page['body']:
        story.append(paragraph(text))
doc = BaseDocTemplate(str(OUT/NAME), pagesize=landscape(A4),
    rightMargin=36, leftMargin=36, topMargin=30, bottomMargin=36,
    title='Deployment Diagram Numi', author='Tim Numi',
    subject='Tugas Rekayasa Perangkat Lunak Pertemuan 12')
templates = []
for name, size in [('landscape', landscape(A4)), ('portrait', A4)]:
    width, height = size
    frame = Frame(36, 36, width-72, height-66, id=name)
    templates.append(PageTemplate(id=name, frames=[frame], onPage=footer, pagesize=size))
doc.addPageTemplates(templates)
doc.build(story)
print(OUT/NAME)
