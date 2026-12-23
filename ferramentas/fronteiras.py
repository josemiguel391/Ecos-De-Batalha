#!/usr/bin/env python3
"""Faz imagens/fronteiras.png: por cada quadrado de caminhos.png, a povoação a que se chega mais depressa a pé.
Correr depois de mundo.py. Precisa de numpy e Pillow."""
import heapq, os, re
import numpy as np
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__)); raiz = os.path.join(aqui, '..')
g = np.array(Image.open(os.path.join(raiz, 'imagens', 'caminhos.png')).convert('RGB')); H, W = g.shape[:2]
custo, mar = g[..., 0] / 20.0, (g[..., 2] & 1) > 0
costa = np.array(Image.open(os.path.join(raiz, 'imagens', 'mundo.png')).convert('RGB'))[2::5, 2::5, 0].astype(int)[:H, :W] - 128
s = open(os.path.join(raiz, 'scripts', 'regras', 'geografia.gd')).read(); s = s[s.index('const POVOACOES'):]; s = s[:s.index('\n]')]
P = [(t, float(x), float(y)) for t, x, y in re.findall(r'"tipo": "(\w+)".*?"x": ([\d.]+), "y": ([\d.]+)', s)]
r = np.random.default_rng(3); ruido = np.array(Image.fromarray(r.random((H // 6 + 2, W // 6 + 2)).astype(np.float32)).resize((W, H), Image.BICUBIC))
terra = costa > -2
anda = np.where(custo > 0, np.clip(custo, 1, 6), 9.0) * (0.6 + 0.9 * ruido) # a serra custa muito, mas também é de alguém
d = np.full((H, W), 1e9); dono = np.full((H, W), 255, np.uint8); fila = []
for i, (t, x, y) in enumerate(P):
    a, b = int(y / 40), int(x / 40); v = {'cidade': -9.0, 'vila': -4.0, 'aldeia': 0.0}[t]; d[a, b] = v; dono[a, b] = i; heapq.heappush(fila, (v, a, b))
while fila:
    v, a, b = heapq.heappop(fila)
    if v > d[a, b]: continue
    for da, db, k in ((0, 1, 1), (1, 0, 1), (0, -1, 1), (-1, 0, 1), (1, 1, 1.41), (1, -1, 1.41), (-1, 1, 1.41), (-1, -1, 1.41)):
        c, e = a + da, b + db
        if 0 <= c < H and 0 <= e < W and terra[c, e]:
            n = v + k * anda[c, e]
            if n < d[c, e]: d[c, e] = n; dono[c, e] = dono[a, b]; heapq.heappush(fila, (n, c, e))
Image.fromarray(dono).convert('RGB').save(os.path.join(raiz, 'imagens', 'fronteiras.png')); print(len(P), 'povoações;', int((dono < 255).sum()), 'quadrados com dono;', int((terra & (dono == 255)).sum()), 'sem dono')
