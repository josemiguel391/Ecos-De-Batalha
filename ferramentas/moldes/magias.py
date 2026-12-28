#!/usr/bin/env python3
"""Os efeitos dos feitiços e do canhão, no ponto dos soldados. Escreve imagens/magia.png: cinco linhas de dez células de 192x160.
0 explosão, 1 geada, 2 bola de fogo (4) e pedra do meteoro (4), 3 a roda no chão (8, a branco para se tingir), 4 fumo e brasas depois do meteoro."""
import math, os
import numpy as np
from PIL import Image, ImageDraw
C, R = 192, 160
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
FOGO = [hx(c) for c in '2a1418 5a1a14 a82c14 e85a1c ffa030 ffdc6a fffbe0'.split()]
FUMO = [hx(c) for c in '1e1c22 34303a 524c54 746c6e'.split()]
GELO = [hx(c) for c in '1c4a6c 3c84ac 74bcdc b0e4f4 e8fbff ffffff'.split()]
rg = np.random.default_rng(7)
yy, xx = np.mgrid[0:R, 0:C].astype(np.float32) + .5


def ruido(semente, passo):
    g = np.random.default_rng(semente).random((R // passo + 3, C // passo + 3)); u, v = xx / passo, yy / passo; i, j = u.astype(int), v.astype(int); a, b = u - i, v - j; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b)
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b


def por(im, m, cor): im[m] = cor + (255,)


def contorno(im, cor=(0x13, 0x16, 0x21)):
    a = im[..., 3] > 0; b = np.zeros_like(a); b[1:] |= a[:-1]; b[:-1] |= a[1:]; b[:, 1:] |= a[:, :-1]; b[:, :-1] |= a[:, 1:]; im[b & ~a] = cor + (255,)


def explosao(k):
    im = np.zeros((R, C, 4), np.uint8); f = k / 9; cx, cy = C / 2, R * .62 - 18 * f; r = 18 + 66 * (1 - (1 - f)**2.6)
    n = ruido(3, 18) * .6 + ruido(4 + k // 2, 7) * .4; d = np.hypot((xx - cx), (yy - cy) * 1.12) / r + (n - .5) * .75
    a = np.arctan2(yy - cy, xx - cx); d += .10 * np.sin(a * 7 + 2)
    frio = f * 1.05
    niveis = [1.0, .90, .76, .60, .44, .28, .14]
    for i, q in enumerate(niveis):
        lim = q - frio * (.10 + i * .16)
        if lim > 0: por(im, d < lim, FOGO[i])
    if f > .3:                      # o meio arrefece e fica fumo, com buracos
        q = (f - .3) / .7; m = (im[..., 3] > 0) & (n + .25 * (yy - cy) / r > 1.05 - q * .75)
        for i, c in enumerate(FUMO[1:]): por(im, m & (n * .7 + .3 * ruido(9, 5) - (yy - cy) / r * .25 > .28 + i * .16), c)
        furo = ruido(21, 9) * .6 + ruido(22, 5) * .4 < max(0, q - .35) * .95; im[furo] = 0
    if k < 7:
        for i in range(26):
            an = i * 2.399 + .3; v = 34 + 52 * ((i * 7) % 5) / 4; x, y = cx + math.cos(an) * v * (f * 1.6 + .25), cy + math.sin(an) * v * .8 * (f * 1.6 + .25) + 26 * f * f; z = 3 if k < 4 else 2
            por(im, (abs(xx - x) < z / 2 + .1) & (abs(yy - y) < z / 2 + .1), FOGO[5 - min(3, k // 2)])
    if k < 6: contorno(im)
    return im


# as lascas de gelo: sítio, altura, largura, inclinação
LASCAS = sorted([(math.cos(a) * q * 78 + C / 2, math.sin(a) * q * 30 + R - 38, h, w, math.cos(a) * q * .42) for a, q, h, w in
                 [(i * 2.399, math.sqrt((i + .4) / 34), 20 + (i * 13) % 37 + (20 if i < 6 else 0), 4.5 + (i * 5) % 5) for i in range(34)]], key=lambda q: q[1])


def geada(k):
    im = np.zeros((R, C, 4), np.uint8); chao = Image.new('1', (C * 4, R * 4)); ImageDraw.Draw(chao).ellipse([(C / 2 - 90) * 4, (R - 72) * 4, (C / 2 + 90) * 4, (R - 4) * 4], fill=1); m = np.array(chao)[2::4, 2::4]
    cresce = min(1, (k + 1) / 3); vai = max(0, (k - 6) / 3); n = ruido(5, 9) * .7 + ruido(6, 4) * .3; e = np.hypot((xx - C / 2) / 90, (yy - R + 38) / 34)
    g = m & (e + (n - .5) * .35 < cresce * .98) & (n > vai * .8); por(im, g, GELO[2]); por(im, g & (n > .52), GELO[3]); por(im, g & (abs(n - .47) < .018), GELO[4])
    for i, (x, y, h, w, inc) in enumerate(LASCAS):
        t = min(1, max(0, (k + 1 - (i % 4) * .5) / 2.5)); 
        if vai > 0 and (i * 7) % 5 < vai * 5: 
            for q in range(4): bx, by = x + (q - 1.5) * 6 * (1 + vai), y - h * .4 - 8 * vai + q % 2 * 6 + 20 * vai * vai; por(im, (abs(xx - bx) < 1.6) & (abs(yy - by) < 1.6), GELO[3 + q % 3])
            continue
        hh = h * t * (1.12 if k == 2 else 1); 
        if hh < 4: continue
        tx, ty = x + inc * hh, y - hh
        def tri(pts): z = Image.new('1', (C * 4, R * 4)); ImageDraw.Draw(z).polygon([(a * 4, b * 4) for a, b in pts], fill=1); return np.array(z)[2::4, 2::4]
        corpo = tri([(x - w, y), (x - w * .9 + inc * hh * .55, y - hh * .6), (tx, ty), (x + w * .9 + inc * hh * .55, y - hh * .6), (x + w, y), (x, y + 2.5)])
        b = np.zeros_like(corpo); b[1:] |= corpo[:-1]; b[:-1] |= corpo[1:]; b[:, 1:] |= corpo[:, :-1]; b[:, :-1] |= corpo[:, 1:]; por(im, b & ~corpo, GELO[0]); por(im, corpo, GELO[3])
        por(im, corpo & tri([(x + w * .1, y + 3), (x + w * .15 + inc * hh * .55, y - hh * .6), (tx, ty), (x + w * 1.2 + inc * hh * .55, y - hh * .6), (x + w * 1.2, y + 3)]), GELO[1]); por(im, corpo & tri([(x - w * .55, y), (x - w * .5 + inc * hh * .55, y - hh * .6), (tx, ty), (x - w * .15 + inc * hh * .55, y - hh * .6), (x - w * .15, y)]), GELO[4])
    return im


def bola(k, pedra):
    """Virada para a direita: a cauda fica para trás."""
    im = np.zeros((R, C, 4), np.uint8); cx, cy, r = C * .66, R / 2, 15 if pedra else 9; n = ruido(30 + k, 10) * .6 + ruido(40 + k, 5) * .4
    u = (cx - xx) / (C * .6 if pedra else C * .34); larg = r * (1.35 if pedra else 1.3) * np.clip(1 - u, 0, 1)**.8; d = np.where(u > 0, abs(yy - cy + 3 * np.sin(u * 9 + k * 1.6) * u) / np.maximum(larg, .01), np.hypot(xx - cx, yy - cy) / (r * 1.35)); d = d + (n - .5) * 1.0 * np.clip(u + .25, .15, 1) + np.clip(u, 0, 1) * .35
    for i, q in enumerate([1.0, .86, .70, .52, .34, .18]): por(im, d < q, FOGO[1 + i] if i < 6 else FOGO[6])
    if pedra:
        m = np.hypot(xx - cx - 1, yy - cy) + (ruido(8, 6) - .5) * 5 < r; por(im, m, (0x2c, 0x20, 0x24)); por(im, m & (np.hypot(xx - cx + 4, yy - cy + 5) < r * .8), (0x52, 0x3c, 0x3a)); por(im, m & (np.hypot(xx - cx + 6, yy - cy + 7) < r * .4), (0x86, 0x64, 0x54)); por(im, m & (abs(ruido(12, 8) - .5) < .05), FOGO[4]); por(im, m & (xx - cx > r * .55), FOGO[4]); por(im, m & (xx - cx > r * .78), FOGO[5])
    else:
        for i, q in enumerate([1.0, .7, .4]): por(im, np.hypot(xx - cx, yy - cy) < r * q, FOGO[4 + i])
    contorno(im); return im


def roda(k):
    im = np.zeros((R, C, 4), np.uint8); d = Image.new('L', (C * 4, C * 4)); p = ImageDraw.Draw(d); m = C * 2; g = k * 45 / 8
    for r, w in ((92, 14), (77, 5), (46, 5)): p.ellipse([m - r * 4, m - r * 4, m + r * 4, m + r * 4], outline=255, width=w)
    for i in range(8):
        a = math.radians(i * 45 + g); P = lambda q, e: (m + math.cos(a + e) * q * 4, m + math.sin(a + e) * q * 4)
        p.line([P(78, -.10), P(90, 0), P(78, .10)] if i % 2 else [P(78, 0), P(91, 0)], fill=255, width=9)
        if i % 2 == 0: b = math.radians(i * 45 + g + 135); p.line([P(76, 0), (m + math.cos(b) * 304, m + math.sin(b) * 304)], fill=255, width=6)
    p.ellipse([m - 24, m - 24, m + 24, m + 24], fill=255)
    a = np.array(d.resize((C, C), Image.BOX).resize((C, 72), Image.BOX)); o = np.zeros((R, C), np.uint8); o[R - 76:R - 4] = a
    im[o > 60] = (150, 150, 150, 255); im[o > 105] = (220, 220, 220, 255); im[o > 160] = (255, 255, 255, 255); return im


def brasas(k):
    im = np.zeros((R, C, 4), np.uint8); f = k / 9; n = ruido(50, 12) * .55 + ruido(51, 5) * .45; e = np.hypot((xx - C / 2) / 88, (yy - R + 40) / 32) + (n - .5) * .5
    por(im, e < .95, (0x1c, 0x16, 0x18)); por(im, e < .78, (0x30, 0x22, 0x20)); q = ruido(52, 7); lim = .13 * (1 - f)
    por(im, (e < .85) & (abs(q - .5) < lim), FOGO[3]); por(im, (e < .75) & (abs(q - .5) < lim * .5), FOGO[5]); return im


if __name__ == '__main__':
    im = np.zeros((R * 5, C * 10, 4), np.uint8)
    for k in range(10):
        for j, c in enumerate((explosao(k), geada(k), bola(k % 4, k >= 4) if k < 8 else None, roda(k) if k < 8 else None, brasas(k))):
            if c is not None: im[j * R:(j + 1) * R, k * C:(k + 1) * C] = c
    Image.fromarray(im).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'magia.png'))
