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

CIDADES = ['korvath', 'skjoldheim', 'helara', 'nefaris', 'shenhai', 'vila_0', 'vila_1', 'vila_2', 'mirtos', 'kharun', 'kiyomi', 'serenna', 'fiorino', 'caveira', 'enseada'] + ['aldeia_%d' % i for i in range(9)]
PAISAGEM = ['arvore_mae', 'colosso', 'dragao', 'farol', 'circulo', 'vulcao', 'picos', 'mesas'] + ['copas_%d' % i for i in range(1, 6)]
modelos = {}

def compilar(prog, t):
    exe = os.path.join(t, prog + '.exe')
    subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', exe, os.path.join(aqui, prog + '.c'), '-lm'], check=True)
    return exe

def gravar_png(pasta, nome):
    im = pam(os.path.join(pasta, nome)); im.save(os.path.join(fora, nome + '.png')); return im

with tempfile.TemporaryDirectory() as t:
    exe = compilar('capital', t)
    a, l = os.path.join(t, 'capital'), os.path.join(t, 'capital_luzes')
    modelos['capital'] = subprocess.run([exe, a, l], check=True, capture_output=True, text=True).stdout.split()
    gravar_png(t, 'capital'); gravar_png(t, 'capital_luzes')
    for prog, nomes in (('cidades', CIDADES), ('monumentos', PAISAGEM)):
        exe = compilar(prog, t)
        for n in nomes:
            a, l = os.path.join(t, n), os.path.join(t, n + '_luzes')
            modelos[n] = subprocess.run([exe, n, a, l], check=True, capture_output=True, text=True).stdout.split()
            gravar_png(t, n)
            if pam(l).getbbox():
                gravar_png(t, n + '_luzes'); modelos[n].append('luzes')
            print(n)
    modelos['capital'].append('luzes')
    # os navios: uma folha por tipo, 16 direções em coluna e um reino por linha
    from PIL import ImageColor
    CORES = [('1a3a62','2f6db3','8cbcec'),('5f1d1a','b53a30','ee9478'),('24505e','4f97ab','c4ecf4'),('3f4a80','aeb4dc','f2f0ff'),('6b4519','d69c2c','ffd766'),('1c5f4c','35a274','8fe0b4'),('262a6e','4a52b8','a9b8ff'),('6a1f4c','c2487f','f6b9d8'),('0f0d14','2a2632','5a5464'),('3e3222','7a6644','d9c08c')]
    FLOR = [0x7a3658, 0xb0557c, 0xdc83a2, 0xf4b0c2, 0xffe0e4]
    exe = compilar('navios', t); import numpy as np
    for n in ('barca', 'dracar', 'gale', 'nau', 'brulote'):
        folha = Image.new('RGBA', (16 * 112, 10 * 112))
        for d in range(16):
            a = os.path.join(t, 'n'); subprocess.run([exe, n, str(d), a, a + 'l'], check=True); im = np.array(pam(a))[8:120, 4:116]
            rgb = im[:, :, 0].astype(int) << 16 | im[:, :, 1].astype(int) << 8 | im[:, :, 2]
            for r, (e, c, cl) in enumerate(CORES):
                e, c, cl = [np.array(ImageColor.getrgb('#' + v)) for v in (e, c, cl)]; tons = [e * .8, e * .45 + c * .55, c, c * .45 + cl * .55, cl]; o = im.copy()
                for k, f in enumerate(FLOR): o[rgb == f, :3] = np.clip(tons[k], 0, 255)
                folha.paste(Image.fromarray(o), (d * 112, r * 112))
        folha.save(os.path.join(fora, 'navio_%s.png' % n))
    exe = compilar('serras', t)
    nomes = ['serra_%d' % i for i in range(12)]
    subprocess.run([exe] + [os.path.join(t, n) for n in nomes], check=True)
    for n in nomes:
        gravar_png(t, n)
FORMAS = [((133, 159), (125, 85)), ((103, 127), (95, 65)), ((158, 173), (150, 95)), ((73, 98), (65, 50)), ((158, 181), (150, 95)), ((103, 123), (95, 65))]
for i, (pe, raio) in enumerate(FORMAS + [FORMAS[2], FORMAS[0], FORMAS[3]] * 2):
    modelos['serra_%d' % i] = [pe[0], pe[1], 0, 0, raio[0], raio[1]]

# o jogo precisa de saber onde cada imagem assenta e quanto chão ocupa
with open(os.path.join(aqui, '..', 'scripts', 'regras', 'modelos.gd'), 'w') as f:
    f.write('class_name Modelos\nextends RefCounted\n## Onde assenta cada imagem do mapa ("pe", em pixels) e o chão que ocupa ("meio" e "raio", em passos, a contar do pé).\n## Gerado por ferramentas/gerar_imagens.py: não mexer à mão.\n\nconst M := {\n')
    for n, m in modelos.items():
        v = [float(x) for x in m[:6]]
        f.write('\t"%s": {"pe": Vector2(%g, %g), "meio": Vector2(%g, %g), "raio": Vector2(%g, %g), "luzes": %s},\n' % (n, *v, 'true' if 'luzes' in m else 'false'))
    f.write('}\n')
