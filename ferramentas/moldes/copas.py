#!/usr/bin/env python3
"""As árvores da Outra Margem: cogumelos gigantes, copas azuis com luzes, cristais, árvores da Penumbra e corais.
Escreve imagens/copas_6.png a copas_10.png.
Três desenhos de 42x62 por folha; o pé fica em (21, 52)."""
import math, os
import numpy as np
from PIL import Image, ImageDraw
L, A = 42, 62
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
yy, xx = np.mgrid[0:A, 0:L].astype(np.float32) + .5


class T:
    def __init__(s): s.a = np.zeros((A, L, 4), np.uint8)
    def poli(s, p): im = Image.new('1', (L * 4, A * 4)); ImageDraw.Draw(im).polygon([(x * 4, y * 4) for x, y in p], fill=1); return np.array(im)[2::4, 2::4]
    def disco(s, x, y, r, ry=None): return ((xx - x) / r)**2 + ((yy - y) / (ry or r))**2 <= 1
    def por(s, m, c): s.a[m] = hx(c) + (255,)
    def fim(s, cor='131621'):
        m = s.a[..., 3] > 0; b = np.zeros_like(m); b[1:] |= m[:-1]; b[:-1] |= m[1:]; b[:, 1:] |= m[:, :-1]; b[:, :-1] |= m[:, 1:]; s.a[b & ~m] = hx(cor) + (255,); return s.a


def cogumelo(k):
    t = T(); C = [('5a2c74 7c44a0 a468c8 d0a0e8', 'f4e4ff'), ('2c3c84 4060b4 6c90dc a8c8f8', 'e8f8ff'), ('84305c b04c80 dc78a8 f8b4d0', 'fff0f8')][k]; c = C[0].split(); h = [40, 21, 33][k]; w = [17.5, 11, 13][k]
    pe = t.poli([(21 - w * .24, 52), (21 - w * .15, 52 - h * .6), (21 + w * .15, 52 - h * .6), (21 + w * .27, 52)]); t.por(pe, 'd8c8d8'); t.por(pe & (xx > 21.4), 'a090ac'); t.por(pe & (yy < 52 - h * .5), '7c6c8c')
    y = 52 - h * .55; m = (t.disco(21, y, w, h * .52)) & (yy < y + 1.6); t.por(m, c[1]); t.por(m & (xx > 21 + w * .35), c[0]); t.por(m & t.disco(21 - w * .28, y - h * .2, w * .52, h * .22), c[2]); t.por(m & t.disco(21 - w * .38, y - h * .28, w * .24, h * .10), c[3])
    t.por(t.disco(21, y + 1.2, w * .9, 1.7) & (yy > y + .4), c[0])
    for a, b, r in ((-.5, -.5, 1.3), (.25, -.75, 1.5), (.62, -.25, 1.1), (-.05, -.2, 1.2)): t.por(t.disco(21 + a * w, y + b * h * .5, r) & m, C[1])
    if k != 1: x2 = 31 if k == 0 else 11; pe = t.poli([(x2 - 1, 53), (x2 - .6, 47), (x2 + .8, 47), (x2 + 1.2, 53)]); t.por(pe, 'c8b8c8'); m = t.disco(x2, 47.5, 4.4, 4) & (yy < 48.5); t.por(m, c[1]); t.por(m & (xx > x2 + 1.4), c[0]); t.por(m & t.disco(x2 - 1.4, 45.6, 1.4), c[2])
    return t.fim()


def azul(k):
    t = T(); r = np.random.default_rng(20 + k); c = '18444c 246468 348a84 60b8a4 a8e8c8'.split(); h = [25, 29, 21][k]
    p = t.poli([(19, 52), (20, 38), (22.4, 38), (23.6, 52)]); t.por(p, '4c3c58'); t.por(p & (xx > 21.4), '30243c')
    B = [(21 + (r.random() - .5) * 13, 52 - h * (.52 + r.random() * .36), 3.6 + r.random() * 2) for _ in range(9)] + [(21, 52 - h * .68, 6.5)]; m = np.zeros((A, L), bool)
    for x, y, q in B: m |= t.disco(x, y, q)
    t.por(m, c[1])
    for i, (d, e) in ((2, (.15, .78)), (3, (.36, .42))):
        n = np.zeros((A, L), bool)
        for x, y, q in B: n |= t.disco(x - q * d, y - q * d * 1.2, q * e)
        t.por(n & m, c[i])
    t.por(m & (yy > 52 - h * .48) & (xx > 21), c[0])
    ys, xs = np.nonzero(m)
    for i in r.integers(0, len(ys), 7): t.a[ys[i], xs[i], :3] = hx(['f8f0a0', 'd0fff0', 'ffd8f8'][i % 3])
    return t.fim()


def cristal(k):
    t = T(); c = [('2c3c8c 4c6cd0 7ca4f4 c4e0ff ffffff'), ('5c2c8c 8850c8 b888f0 e4c8ff ffffff'), ('1c6474 30a0a8 6cd4d0 c0f8ec ffffff')][k].split()
    for x, h, w, i in sorted([(21, [27, 21, 24][k], 4.2, .06), (15, 14, 3.2, -.32), (27.5, 17, 3.4, .30), (18, 9, 2.6, -.1), (25, 8, 2.4, .2)], key=lambda q: -q[1]):
        y = 52 + (h < 12); X, Y = x + i * h, y - h; b = (x + i * h * .6, y - h * .68); p = t.poli([(x - w * .8, y), (b[0] - w, b[1]), (X, Y), (b[0] + w, b[1]), (x + w * .8, y)]); e = np.zeros_like(p); e[:, 1:] |= p[:, :-1]; e[:, :-1] |= p[:, 1:]; t.por(e & ~p & (t.a[..., 3] > 0), c[0])
        t.por(p, c[2]); t.por(p & t.poli([(x + w * .15, y + 1), (b[0] + w * .2, b[1]), (X, Y), (b[0] + w + 1, b[1]), (x + w, y + 1)]), c[1]); t.por(p & t.poli([(x - w * .5, y), (b[0] - w * .6, b[1]), (X, Y), (b[0] - w * .1, b[1]), (x - w * .1, y)]), c[3])
    return t.fim()


def penumbra(k):
    """Troncos torcidos, quase sem folhas; um tem uma lanterna e outro tem olhos."""
    t = T(); P = '241e2c 3a3044 54465c'.split(); r = np.random.default_rng(40 + k)
    def ramo(p, l0, l1):
        for (a, b), (c, d), q in zip(p, p[1:], range(9)): f0, f1 = l0 + (l1 - l0) * q / len(p), l0 + (l1 - l0) * (q + 1) / len(p); m = t.poli([(a - f0, b), (c - f1, d), (c + f1, d), (a + f0, b)]) | t.disco(c, d, f1); t.por(m, P[1]); t.por(m & (xx > (a + c) / 2 + f0 * .2), P[0]); t.por(m & (xx < (a + c) / 2 - f0 * .4), P[2])
    e = [1, -1, 1][k]
    ramo([(21, 53), (20 + e, 44), (22 - e * 2, 36), (20 + e * 2, 28), (21 - e, 20)], 3.4, 1.2); ramo([(21, 38), (21 + e * 6, 32), (21 + e * 9, 24), (21 + e * 14, 21)], 2, .7); ramo([(21, 31), (21 - e * 6, 25), (21 - e * 8, 17), (21 - e * 13, 13)], 1.8, .7); ramo([(20, 24), (22 + e * 4, 15), (22 + e * 3, 9)], 1.3, .6)
    t.por(t.poli([(16, 53), (18.6, 47), (19.5, 53)]), P[1]); t.por(t.poli([(23, 53), (23.4, 47), (27, 53)]), P[0])
    F = '142c34 1e4448 2c5c5a'.split()
    for _ in range([9, 5, 12][k]):
        x, y, q = 21 + (r.random() - .5) * 30, 10 + r.random() * 15, 2 + r.random() * 3; m = t.disco(x, y, q * 1.4, q); t.por(m, F[1]); t.por(m & (yy > y + q * .2), F[0]); t.por(m & (yy < y - q * .3) & (xx < x), F[2])
    if k == 1: x, y = 21 - 14, 24; t.por(t.poli([(x - .5, 20), (x + .6, 20), (x + .6, 24), (x - .5, 24)]), '8a7a64'); t.por(t.disco(x, y + 3.5, 3.4, 4), 'c98f2c'); t.por(t.disco(x, y + 3.5, 2.2, 2.8), 'ffd766'); t.por(t.disco(x, y + 3.8, 1, 1.4), 'fffbe0')
    if k == 2: t.por(t.disco(20.8, 40, 2.2, 3), '0c0a12'); t.a[39, 19, :3] = hx('ff5a3c'); t.a[39, 21, :3] = hx('ff5a3c')
    return t.fim()


def coral(k):
    t = T(); c = ['8c2c4c d4506c f4889c ffc4c8'.split(), 'a04a1c e07a34 f8ac5c ffdca0'.split(), '3c3c94 6464cc 94a0f0 d0dcff'.split()][k]; r = np.random.default_rng(60 + k)
    if k == 0:
        def ramo(x, y, a, l, w, n):
            X, Y = x + math.sin(a) * l, y - math.cos(a) * l; d = math.hypot(X - x, Y - y); u = np.clip(((xx - x) * (X - x) + (yy - y) * (Y - y)) / d**2, 0, 1); m = (xx - x - u * (X - x))**2 + (yy - y - u * (Y - y))**2 <= w * w; t.por(m, c[1]); t.por(m & (xx > x + u * (X - x) + w * .3), c[0]); t.por(m & (xx < x + u * (X - x) - w * .4), c[2]); 
            if n: ramo(X, Y, a - .5 - r.random() * .3, l * .78, w * .8, n - 1); ramo(X, Y, a + .45 + r.random() * .3, l * .74, w * .8, n - 1)
            else: t.por(t.disco(X, Y, w * 1.1), c[3])
        ramo(21, 52, 0, 11, 2.7, 3)
    elif k == 1:
        for x, h, w in sorted([(21, 30, 4), (14, 19, 3.4), (28, 22, 3.6), (18, 12, 3), (25, 11, 3), (33, 12, 2.6), (10, 10, 2.6)], key=lambda q: -q[1]): m = (abs(xx - x - np.sin((52 - yy) * .16) * 1.6) < w * (.78 + .22 * (52 - yy) / h)) & (yy > 52 - h) & (yy < 53); b = np.zeros_like(m); b[:, 1:] |= m[:, :-1]; b[:, :-1] |= m[:, 1:]; b[1:] |= m[:-1]; b[:-1] |= m[1:]; t.por(b & ~m & (t.a[..., 3] > 0), c[0]); t.por(m, c[1]); t.por(m & (xx > x + w * .35), c[0]); t.por(m & (xx < x - w * .3), c[2]); X = x + math.sin(h * .16) * 1.6; t.por(t.disco(X, 52 - h, w, w * .5), c[3]); t.por(t.disco(X, 52 - h, w * .6, w * .28), '5a2414')
    else:
        for a in np.linspace(-1.15, 1.15, 9): 
            for q in range(26): f = q / 25; x, y = 21 + math.sin(a) * f * 19 + math.sin(f * 5 + a * 3) * 1.4, 50 - math.cos(a * .8) * f * 30; m = t.disco(x, y, 2.3 - f * .8); t.por(m, c[1] if f < .8 else c[3]); t.por(m & (xx > x + .5), c[0] if f < .8 else c[2])
        t.por(t.disco(21, 50, 7, 4), c[0]); t.por(t.disco(20, 49, 5, 2.4), c[1])
    return t.fim()


if __name__ == '__main__':
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens')
    for n, f in ((6, cogumelo), (7, azul), (8, cristal), (9, penumbra), (10, coral)): Image.fromarray(np.concatenate([f(k) for k in range(3)], 1)).save(os.path.join(d, 'copas_%d.png' % n))
