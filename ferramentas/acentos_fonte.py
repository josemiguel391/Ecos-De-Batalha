#!/usr/bin/env python3
"""Acrescenta à fonte Gotfridus (OFL) os acentos que lhe faltam para português: á à â é ê í ó ô ú (e maiúsculas).

Os acentos são desenhados em degraus de pixel, como o resto da letra. Pela licença OFL, uma versão alterada
não pode usar o nome "Gotfridus", por isso a fonte resultante chama-se "Ecos Gotica".

    python3 ferramentas/acentos_fonte.py Gotfridus.ttf fontes/EcosGotica.ttf
"""
import sys

from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.ttLib import TTFont

origem, destino = sys.argv[1], sys.argv[2]
f = TTFont(origem)
glyf = f["glyf"]
hmtx = f["hmtx"]
cmap_tabs = [t for t in f["cmap"].tables if t.isUnicode()]


def caixa(pen, x0, y0, x1, y1):
    # sentido dos ponteiros do relógio (contorno exterior em TrueType)
    pen.moveTo((x0, y0))
    pen.lineTo((x0, y1))
    pen.lineTo((x1, y1))
    pen.lineTo((x1, y0))
    pen.closePath()


def acento(pen, tipo, cx, y):
    p = 100
    if tipo == "acute":
        caixa(pen, cx - p, y, cx + p, y + p)
        caixa(pen, cx, y + p, cx + 2 * p, y + 2 * p)
    elif tipo == "grave":
        caixa(pen, cx - p, y, cx + p, y + p)
        caixa(pen, cx - 2 * p, y + p, cx, y + 2 * p)
    elif tipo == "circumflex":
        caixa(pen, cx - 3 * p, y, cx - p, y + p)
        caixa(pen, cx - p, y + p, cx + p, y + 2 * p)
        caixa(pen, cx + p, y, cx + 3 * p, y + p)


def novo(nome_base, tipo, codigo, nome):
    base = glyf[nome_base]
    rec = RecordingPen()
    base.draw(rec, glyf)
    pen = TTGlyphPen(glyf)
    rec.replay(pen)
    adv, lsb = hmtx[nome_base]
    base.recalcBounds(glyf)
    cx = round((base.xMin + base.xMax) / 2 / 100) * 100
    topo = 1700
    acento(pen, tipo, cx, topo)
    g = pen.glyph()
    glyf[nome] = g
    hmtx[nome] = (adv, lsb)
    for t in cmap_tabs:
        t.cmap[codigo] = nome


letras = {"a": "aA", "e": "eE", "i": "iI", "o": "oO", "u": "uU"}
acentos = {"acute": "́", "grave": "̀", "circumflex": "̂"}
import unicodedata

for minuscula, par in letras.items():
    for tipo, comb in acentos.items():
        for letra in par:
            ch = unicodedata.normalize("NFC", letra + comb)
            if len(ch) != 1 or ord(ch) in f.getBestCmap():
                continue
            base = letra if letra != "I" else "I"
            novo(base, tipo, ord(ch), "uni%04X" % ord(ch))

f.setGlyphOrder(f.getGlyphOrder())
for rec in f["name"].names:
    s = rec.toUnicode()
    if "Gotfridus" in s:
        rec.string = s.replace("Gotfridus", "Ecos Gotica")
f.save(destino)
print("acentos acrescentados; guardado em", destino)
