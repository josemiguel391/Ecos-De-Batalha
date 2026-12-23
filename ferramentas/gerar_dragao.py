#!/usr/bin/env python3
"""Fotografa o dragão (dragao.c) e escreve imagens/fera.png e a lista FERA em scripts/regras/pecas_cidade.gd.
Ordem: 5 direções (leste, sudeste, sul, nordeste, norte) x 8 partes da batida de asas; depois pousado (2), a cuspir (2), morto e a dormir."""
import os, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__))
LISTA = [(q, d) for d in (0, 2, 4, 14, 12) for q in range(8)] + [(8, 1), (9, 1), (10, 1), (11, 1), (12, 0), (13, 1)]

def pam(p):
    cab, dados = open(p, 'rb').read().split(b'ENDHDR\n', 1); d = dict(l.split(b' ', 1) for l in cab.split(b'\n') if b' ' in l)
    return Image.frombytes('RGBA', (int(d[b'WIDTH']), int(d[b'HEIGHT'])), dados)

with tempfile.TemporaryDirectory() as t:
    exe = os.path.join(t, 'd'); subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', exe, os.path.join(aqui, 'dragao.c'), '-lm'], check=True)
    def uma(a):
        o = os.path.join(t, '%d_%d' % a); x, y = map(int, subprocess.run([exe, str(a[0]), str(a[1]), o], check=True, capture_output=True, text=True).stdout.split())
        im = pam(o); b = im.getbbox(); return im.crop(b), x - b[0], y - b[1]
    with ThreadPoolExecutor(2) as e: R = list(e.map(uma, LISTA))
x = y = alt = 0; sitio = {}
for i in sorted(range(len(R)), key=lambda i: -R[i][0].height):
    w, h = R[i][0].size
    if x + w + 1 > 2048: x = 0; y += alt + 1; alt = 0
    sitio[i] = (x, y, w, h); x += w + 1; alt = max(alt, h)
at = Image.new('RGBA', (2048, y + alt))
for i, r in enumerate(R): at.paste(r[0], sitio[i][:2])
at.save(os.path.join(aqui, '..', 'imagens', 'fera.png')); print('fera', at.size)
g = os.path.join(aqui, '..', 'scripts', 'regras', 'pecas_cidade.gd'); s = re.sub(r'\nconst FERA := \[.*?\n\]\n', '', open(g).read(), flags=re.S)
s += '\nconst FERA := [\n' + ''.join('\t[%d, %d, %d, %d, %d, %d],\n' % (*sitio[i], R[i][1], R[i][2]) for i in range(len(R))) + ']\n'
open(g, 'w').write(s)
