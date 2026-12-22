#!/usr/bin/env python3
"""Constrói as imagens grandes do mapa (a capital e as serras) a partir dos programas em C desta pasta.
Precisa de gcc e do Pillow. Correr: python3 ferramentas/gerar_imagens.py"""
import os, subprocess, sys, tempfile
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__))
fora = os.path.join(aqui, '..', 'imagens')

def pam(p):
    b = open(p, 'rb').read(); cab, dados = b.split(b'ENDHDR\n', 1)
    d = dict(l.split(b' ', 1) for l in cab.split(b'\n') if b' ' in l)
    return Image.frombytes('RGBA', (int(d[b'WIDTH']), int(d[b'HEIGHT'])), dados)

def fazer(prog, nomes, *args):
    with tempfile.TemporaryDirectory() as t:
        exe = os.path.join(t, prog + '.exe')
        subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', exe, os.path.join(aqui, prog + '.c'), '-lm'], check=True)
        subprocess.run([exe] + [os.path.join(t, n) for n in nomes] + list(args), check=True)
        for n in nomes:
            pam(os.path.join(t, n)).save(os.path.join(fora, n + '.png'))

quais = sys.argv[1:] or ['capital', 'serras']
if 'capital' in quais:
    fazer('capital', ['capital', 'capital_luzes'])
if 'serras' in quais:
    fazer('serras', ['serra_0', 'serra_1', 'serra_2', 'serra_3'])
