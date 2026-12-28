#!/usr/bin/env python3
"""Os sítios das cenas curtas, no ponto dos soldados: 640x224, cores lisas, luz de cima à esquerda.
Cada sítio são duas folhas: o fundo e o que passa à frente. Escreve imagens/lugares/NOME.png e NOME_f.png."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
W, H = 640, 224
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
pal = lambda s: [hx(c) for c in s.split()]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) + .5


def ruido(sem, px, py=None):
    py = py or px; g = np.random.default_rng(sem).random((int(H / py) + 3, int(W / px) + 3)); u, v = xx / px, yy / py; i, j = u.astype(int), v.astype(int); a, b = u - i, v - j; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b)
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b


def linha1(sem, passo, n=3):
    r = np.random.default_rng(sem); t = np.zeros(W); a = 1.; s = 0
    for k in range(n):
        g = r.random(int(W / passo) + 3); u = np.arange(W) / passo; i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); t += a * (g[i] * (1 - f) + g[i + 1] * f); s += a; a *= .5; passo = max(2, passo / 2.3)
    return t / s


class Folha:
    def __init__(s): s.a = np.zeros((H, W, 4), np.uint8)
    def por(s, m, c): s.a[m] = tuple(c) + (255,)
    def poli(s, pts, c=None):
        im = Image.new('1', (W * 3, H * 3)); ImageDraw.Draw(im).polygon([(x * 3, y * 3) for x, y in pts], fill=1); m = np.array(im)[1::3, 1::3]
        if c is not None: s.por(m, c)
        return m
    def ret(s, x, y, w, h, c): s.por((xx > x) & (xx < x + w) & (yy > y) & (yy < y + h), c)
    def disco(s, x, y, r, c=None, ry=None):
        m = ((xx - x) / r)**2 + ((yy - y) / (ry or r))**2 <= 1
        if c is not None: s.por(m, c)
        return m
    def fio(s, x0, y0, x1, y1, r, c):
        dx, dy = x1 - x0, y1 - y0; t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1); s.por((xx - x0 - t * dx)**2 + (yy - y0 - t * dy)**2 <= r * r, c)
    def risca(s, m, c=(0x13, 0x16, 0x21)):
        b = np.zeros_like(m); b[1:] |= m[:-1]; b[:-1] |= m[1:]; b[:, 1:] |= m[:, :-1]; b[:, :-1] |= m[:, 1:]; s.por(b & ~m, c)
    def guarda(s, nome):
        d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'lugares'); os.makedirs(d, exist_ok=True); Image.fromarray(s.a).save(os.path.join(d, nome + '.png'))


# ---------- peças ----------
def ceu(f, cores, ate=150, onda=9, sem=1):
    C = pal(cores); v = (yy + (ruido(sem, 90, 26) - .5) * onda * 2) / ate * len(C)
    for i, c in enumerate(C): f.por(v >= i, c)
    f.por(v < 0, C[0])


def estrelas(f, n=90, ate=110, sem=2, c='e8f0ff'):
    r = np.random.default_rng(sem)
    for _ in range(n):
        x, y = r.integers(2, W - 2), r.integers(2, ate); f.a[y, x, :3] = hx(c) if r.random() > .5 else tuple(int(k * .6) for k in hx(c))
        if r.random() > .93: f.a[y - 1:y + 2, x, :3] = hx(c); f.a[y, x - 1:x + 2, :3] = hx(c)


def nuvem(f, x, y, l, cores, sem=0):
    C = pal(cores); r = np.random.default_rng(sem + 40); B = [(x + (i / 7 - .5) * l, y - math.sin(i / 7 * math.pi) * l * .11 * (r.random() + .5), l * (.07 + .07 * math.sin(i / 7 * math.pi)) * (.8 + r.random() * .5)) for i in range(8)]
    base = yy < y + l * .035; m = np.zeros((H, W), bool)
    for a, b, q in B: m |= f.disco(a, b, q)
    m &= base; f.por(m, C[0]); 
    for k, (dx, dy) in ((1, (-.12, -.16)), (2, (-.22, -.30))):
        n = np.zeros((H, W), bool)
        for a, b, q in B: n |= f.disco(a + dx * q, b + dy * q, q * (.95 - .15 * k))
        f.por(n & m, C[k])


def serra(f, picos, base, cores, neve=None, sem=0, ate=None):
    """picos: (x, altura, meia largura). Cores: luz, meio, sombra."""
    C = pal(cores); r = np.random.default_rng(sem + 7); ate = ate or H
    for x, a, w in picos:
        n = 7; esq = [(x - w * (k / n) - (r.random() - .5) * w * .10 * (0 < k < n), base - a * (1 - k / n) + (r.random() - .5) * a * .07 * (0 < k < n)) for k in range(n + 1)]; di = [(x + w * (k / n) + (r.random() - .5) * w * .10 * (0 < k < n), base - a * (1 - k / n) + (r.random() - .5) * a * .07 * (0 < k < n)) for k in range(n + 1)]
        meio = [(x + (r.random() - .35) * w * .30 * (k > 0) + w * .12 * k / n, base - a * (1 - k / n)) for k in range(n + 1)]
        m = f.poli(esq + [(x - w, ate), (x + w, ate)] + di[::-1], C[1]); d = f.poli(meio + [(x + w * .1, ate), (x + w, ate)] + di[::-1], C[2]); u = ruido(sem + int(x), 11, 17); f.por(m & ~d & (u > .62) & (yy < base), C[0]); f.por(d & (u > .70) & (yy < base), C[1])
        if neve:
            N = pal(neve); lim = base - a * .60 + (linha1(sem + int(x) + 3, 13) - .5)[None, :] * a * .42; f.por(m & (yy < lim), N[0]); f.por(d & (yy < lim), N[1])


def colinas(f, y, amp, cores, sem=0, passo=120, risco=None):
    C = pal(cores); h = y + (linha1(sem, passo) - .5) * amp * 2; m = yy > h[None, :]; f.por(m, C[1]); f.por(m & (yy < h[None, :] + 2.2), C[0]); u = ruido(sem + 1, 26, 7); f.por(m & (u > .66) & (yy > h[None, :] + 5), C[2]); 
    if len(C) > 3: f.por(m & (ruido(sem + 2, 9, 3) > .80) & (yy > h[None, :] + 3), C[3])
    return h


def pinheiro(f, x, y, a, cores, neve=None):
    C = pal(cores); f.ret(x - a * .03 - .5, y - a * .15, max(2, a * .06), a * .16, C[2]); n = 4
    for k in range(n):
        yb = y - a * .10 - a * .20 * k; w = a * (.27 - .05 * k); t = yb - a * .36; Z = [(x - w, yb), (x - w * .5, yb - a * .02), (x - w * .3, yb + a * .035), (x, yb), (x + w * .35, yb + a * .035), (x + w * .5, yb - a * .02), (x + w, yb), (x, t)]; m = f.poli(Z, C[1]); f.por(m & (xx > x + (yy - t) * .06), C[2]); f.por(m & (xx < x - (yy - t) * w / (yb - t) * .55), C[0])
        if neve: f.por(m & (yy < t + a * .13 + 3 * np.sin(xx * 1.1)), pal(neve)[0]); f.por(m & (yy < t + a * .13 + 3 * np.sin(xx * 1.1)) & (xx > x + 1), pal(neve)[1])


def arvore(f, x, y, a, cores, tronco='6b4a30 4a3024', sem=0):
    C, T = pal(cores), pal(tronco); r = np.random.default_rng(sem + int(x)); f.poli([(x - a * .05, y), (x - a * .03, y - a * .5), (x + a * .04, y - a * .5), (x + a * .07, y)], T[0]); f.poli([(x + a * .01, y), (x + a * .01, y - a * .5), (x + a * .04, y - a * .5), (x + a * .07, y)], T[1])
    B = [(x + (r.random() - .5) * a * .62, y - a * (.52 + r.random() * .34), a * (.13 + r.random() * .09)) for _ in range(11)] + [(x, y - a * .70, a * .24)]; m = np.zeros((H, W), bool)
    for p, q, z in B: m |= f.disco(p, q, z)
    f.por(m, C[2]); 
    for k, (d, e) in ((1, (.12, .86)), (0, (.34, .5))):
        n = np.zeros((H, W), bool)
        for p, q, z in B: n |= f.disco(p - z * d, q - z * d * 1.2, z * e)
        f.por(n & m, C[k])
    f.por(m & (ruido(sem + 9, 3) > .86), C[1]); f.risca(m, tuple(int(k * .45) for k in C[2]))


def casa(f, x, y, l, a, par='d8c8a4 b09a78 7c6850', tel='b05a3c 8a4030 5c2a26', luz=None, fumo=False, viga='5a3a26', t=None):
    P, T = pal(par), pal(tel); t = t or a * .85; f.ret(x, y - a, l, a, P[0]); f.ret(x + l * .72, y - a, l * .28, a, P[1]); f.ret(x, y - 2, l, 2, P[2])
    for k in (0, .33, .70, 1): f.ret(x + k * (l - 2), y - a, 2, a, hx(viga))
    f.ret(x, y - a * .52, l, 1.6, hx(viga)); f.poli([(x - 5, y - a + 2), (x + l + 5, y - a + 2), (x + l - l * .16, y - a - t), (x + l * .16, y - a - t)], T[1]); m = f.poli([(x - 5, y - a + 2), (x + l + 5, y - a + 2), (x + l - l * .16, y - a - t), (x + l * .16, y - a - t)])
    f.por(m & ((yy - y).astype(int) % 5 == 0), T[2]); f.por(m & (yy < y - a - t + 2.4), T[0]); f.por(m & (((xx + (yy.astype(int) // 5) * 4).astype(int) % 9) == 0) & ((yy - y).astype(int) % 5 != 0), T[0]); f.por(m & (yy > y - a - 1), T[2])
    c = hx(luz) if luz else hx('2a2430'); f.ret(x + l * .10, y - a * .42, l * .16, a * .42, hx('4a2e20')); 
    for q in (.42, .80): f.ret(x + l * q - 1, y - a * .42 - 1, l * .14 + 2, a * .26 + 2, hx(viga)); f.ret(x + l * q, y - a * .42, l * .14, a * .26, c)
    if fumo: f.ret(x + l * .66, y - a - t - 6, 7, 12, hx('6a5c58')); f.ret(x + l * .66, y - a - t - 7, 7, 2, hx('8a7a74'))


def ervas(f, y0, n, cores, sem=0, alt=6):
    r = np.random.default_rng(sem + 3); C = pal(cores)
    for _ in range(n):
        x, y = r.integers(2, W - 4), r.integers(y0, H - 1); c = C[r.integers(len(C))]
        for k in range(r.integers(2, 5)): h = r.integers(2, alt); f.ret(x + k * 1.6, y - h, 1.05, h, c)


def pedras(f, y0, n, cores, sem=0, tam=6):
    r = np.random.default_rng(sem + 5); C = pal(cores)
    for _ in range(n):
        x, y, q = r.integers(6, W - 8), r.integers(y0, H - 2), 2 + r.random() * tam; m = f.disco(x, y, q, C[1], q * .62); f.por(m & (xx < x + q * .1) & (yy < y), C[0]); f.por(m & (yy > y + q * .22), C[2]); f.risca(m, tuple(int(k * .5) for k in C[2]))


def mastro(f, x, y, a, ang, cor, rasgada=True, pau='6b4a30'):
    q = math.radians(ang); X, Y = x + math.sin(q) * a, y - math.cos(q) * a; f.fio(x, y, X, Y, 1.4, hx(pau)); C = pal(cor); s = 1 if ang >= 0 else -1
    P = [(X, Y), (X + 26, Y + 3), (X + 20, Y + 9), (X + 27, Y + 16), (X + 14, Y + 14), (X + 9, Y + 23), (X - math.sin(q) * 21, Y + math.cos(q) * 21)] if rasgada else [(X, Y), (X + 28, Y + 2), (X + 28, Y + 20), (X - math.sin(q) * 20, Y + 20)]
    m = f.poli(P, C[1]); f.por(m & (((xx - X) * .5 + yy * .2).astype(int) % 5 == 0), C[2]); f.por(m & (yy < Y + 5), C[0]); f.risca(m)


# ---------- os sítios ----------
def forja():
    f = Folha(); C = pal('0e0c14 171320 221b2a 2e2433 3c2d3a'); n = ruido(1, 40, 30) * .6 + ruido(2, 14, 11) * .4; d = np.hypot((xx - 330) / 300, (yy - 130) / 130)
    for i, c in enumerate(C): f.por(n * .9 + (1 - d) * .55 > i * .22, c)
    for x, l, a in ((40, 46, 224), (150, 30, 90), (470, 36, 100), (560, 60, 224)):   # colunas de rocha
        m = (abs(xx - x - (ruido(int(x), 20) - .5) * 26) < l * (.62 + .2 * np.cos((yy - 90) / 60))) & ((yy < a) | (a > 200)); f.por(m, C[3]); f.por(m & (ruido(int(x) + 1, 9, 22) > .55), C[4]); f.por(m & (xx > x + l * .22), C[1]); f.por(m & (ruido(int(x) + 1, 9, 22) > .66) & (xx < x), hx('5a3c40'))
    F = pal('5a1a14 a82c14 e85a1c ffa030 ffdc6a')         # a queda de lava ao fundo
    m = abs(xx - 330 - 5 * np.sin(yy * .05)) < 17 + (yy > 118) * (yy - 118) * 2.2; m &= (yy > 20) & (yy < 152); r = ruido(5, 7, 34)
    for i, c in enumerate(F): f.por(m & (abs(xx - 330 - 5 * np.sin(yy * .05)) < (17 + np.maximum(0, yy - 118) * 2.2) * (1 - i * .19)) & (r > i * .13), c)
    for y0, k in ((148, 0), (156, 1)): f.por((yy > y0 + 3 * np.sin(xx * .05)) & (abs(xx - 330) < 250), F[1 + k])
    lv = (yy > 152) & (abs(xx - 330) < 246 - (yy - 152) * .4); q = ruido(8, 30, 5); f.por(lv & (q > .45), F[2]); f.por(lv & (q > .60), F[3]); f.por(lv & (q > .74), F[4]); f.por(lv & (q < .24), hx('3a1418'))
    m = yy > 178 + (linha1(3, 60) - .5) * 9; f.por(m, C[3]); f.por(m & (yy < 181 + (linha1(3, 60) - .5) * 9), hx('c2552a')); g = ruido(9, 22, 9); f.por(m & (g > .6), C[4]); f.por(m & (g < .3), C[2])
    for x in (118, 200, 452, 520):         # correntes
        for y in range(0, 60 + x % 40, 7): f.a[y:y + 5, x:x + 3, :3] = hx('4a4450'); f.a[y:y + 5, x, :3] = hx('7a6460')
    x, y = 176, 206; f.poli([(x - 28, y - 20), (x + 24, y - 20), (x + 14, y - 11), (x + 8, y - 8), (x + 12, y), (x - 14, y), (x - 8, y - 8), (x - 16, y - 12)], hx('48566a')); f.ret(x - 28, y - 21, 52, 3, hx('bcc5cf')); f.ret(x - 14, y - 1, 26, 9, hx('5a3a26'))
    p = Folha()
    for x, l in ((-6, 70), (596, 80)): m = (abs(xx - x) < l * (.7 + .3 * np.cos(yy / 34)) + (ruido(77, 14) - .5) * 14); p.por(m, hx('0b0910')); p.por(m & (ruido(78, 8, 15) > .68), hx('1a1420'))
    return f, p


def neve():
    f = Folha(); ceu(f, '0c1430 121e44 1a2c58 24406e 356088 5488a4 86b4c0', 150); estrelas(f, 120, 100)
    for i, (y, c) in enumerate(((40, '2f8f86'), (47, '57c2a0'), (55, '3a7f98'))): h = y + 16 * np.sin(xx * .011 + i) + 8 * np.sin(xx * .027 + i * 2); m = (yy > h) & (yy < h + 9 + 7 * np.sin(xx * .02 + i)) & (ruido(30 + i, 5, 60) > .34); f.por(m, hx(c))
    serra(f, [(90, 92, 120), (250, 78, 110), (420, 104, 140), (590, 86, 120)], 160, '3c5478 2c4064 1e2e4e', 'c4d8e8 7e9cbc', 1); serra(f, [(10, 70, 90), (180, 56, 90), (330, 60, 80), (520, 74, 110)], 176, '34486a 263a58 18284a', 'e4f0f8 9cb8d0', 2)
    for x, a in ((30, 62), (58, 50), (92, 70), (130, 44), (500, 60), (534, 74), (572, 52), (610, 66)): pinheiro(f, x, 184, a, '2c5a5c 1e4248 142c38', 'e4f0f8 9cb8d0')
    colinas(f, 178, 5, 'f4faff d0e0ec a8c0d6 e8f2fa', 5, 90)
    for x in range(226, 420, 13):          # a ponte
        f.ret(x, 170 + 7 * math.sin((x - 226) / 194 * math.pi), 11, 4, hx('7e5230')); f.ret(x, 170 + 7 * math.sin((x - 226) / 194 * math.pi), 11, 1.2, hx('e4f0f8'))
    p = Folha(); m = yy > 210 + (linha1(9, 50) - .5) * 14; p.por(m, hx('eaf4fc')); p.por(m & (ruido(10, 24, 6) > .6), hx('c4d8e8')); pinheiro(p, 14, 226, 120, '1e4248 142c38 0c1c28', 'e4f0f8 9cb8d0'); pinheiro(p, 626, 228, 104, '1e4248 142c38 0c1c28', 'e4f0f8 9cb8d0'); return f, p


def labirinto():
    f = Folha(); ceu(f, '3c3a70 6a4a84 a45c84 d87c74 f0a870 fad08c', 140); m = f.disco(470, 96, 26, hx('ffe8b0')); f.disco(470, 96, 21, hx('fff6d8')); nuvem(f, 150, 52, 170, '9c5c84 d08088 f0b090', 1); nuvem(f, 380, 36, 130, '9c5c84 d08088 f0b090', 2)
    colinas(f, 132, 12, 'a86c78 8a5870 744a66', 3, 100); P = 'e0c69c c0a07c 8e7060 5e4a4c'.split(); C = [hx(c) for c in P]
    for x, y, l, a in ((0, 164, 150, 52), (130, 170, 90, 62), (300, 168, 170, 56), (440, 172, 80, 68), (520, 166, 130, 54)):     # muros
        m = (xx > x) & (xx < x + l) & (yy > y - a) & (yy < y + 14); f.por(m, C[1]); li = ((yy - y).astype(int) // 9); f.por(m & ((yy - y).astype(int) % 9 == 0), C[2]); f.por(m & (((xx - x).astype(int) + (li % 2) * 9) % 18 == 0), C[2]); u = ruido(int(x) + 4, 18, 9); f.por(m & (u > .64) & ((yy - y).astype(int) % 9 != 0), C[0]); f.ret(x - 3, y - a - 5, l + 6, 7, C[0]); f.ret(x - 3, y - a + 1, l + 6, 2, C[2]); f.por((xx > x + l - 7) & (xx < x + l) & (yy > y - a + 3) & (yy < y + 14), C[3])
        f.por(m & (ruido(int(x) + 8, 12, 16) > .74) & (yy < y - a * .4), hx('6a7c4a')); 
    f.poli([(224, 184), (224, 122), (240, 108), (262, 104), (284, 110), (298, 124), (298, 184)], hx('2a1e30')); f.poli([(216, 184), (216, 118), (238, 98), (262, 94), (288, 100), (306, 120), (306, 184), (298, 184), (298, 124), (284, 110), (262, 104), (240, 108), (224, 122), (224, 184)], C[0])
    m = yy > 180 + (linha1(6, 70) - .5) * 6; f.por(m, hx('b08a68')); u = ruido(7, 30, 6); f.por(m & (u > .6), hx('c8a47c')); f.por(m & (u < .32), hx('94705a')); pedras(f, 186, 26, 'e0c69c b89878 7c6058', 1, 7); ervas(f, 184, 60, '7c8c4c 5c7044', 1)
    for x, a in ((60, 96), (380, 40), (606, 88)):         # colunas
        f.ret(x - 9, 194 - a, 18, a, C[0]); f.ret(x + 2, 194 - a, 7, a, C[2]); 
        for q in (-5, -1, 3): f.ret(x + q, 194 - a, 1.2, a, C[1])
        f.ret(x - 13, 192, 26, 6, C[1]); 
        if a > 50: f.ret(x - 14, 190 - a, 28, 6, C[0]); f.ret(x - 14, 195 - a, 28, 2, C[3])
    p = Folha(); arvore(p, 20, 232, 120, '8c9a5c 66794a 445638'); m = yy > 214 + (linha1(12, 40) - .5) * 10; p.por(m, hx('5e4a4c')); ervas(p, 208, 70, '4c5c3c 38482f', 4, 11); return f, p


def deserto():
    f = Folha(); ceu(f, '4a5a94 7a78a4 b48ca0 e4a88c f6cc8c fce8b0', 146); f.disco(500, 88, 24, hx('fff4d0'))
    for x, a, w in ((330, 84, 108), (210, 46, 58), (440, 38, 48)): f.poli([(x - w, 154), (x, 154 - a), (x + w, 154)], hx('d8a86c')); m = f.poli([(x + w * .12, 154), (x, 154 - a), (x + w, 154)], hx('a87458')); f.por(m & ((yy).astype(int) % 6 == 0), hx('94644e')); m = f.poli([(x - w, 154), (x, 154 - a), (x + w * .12, 154)]); f.por(m & ((yy).astype(int) % 6 == 0), hx('c8945e'))
    h = colinas(f, 152, 7, 'f8dc98 e8bc78 d0a066', 4, 150); h2 = 170 + 14 * np.sin(np.arange(W) * .012 + 1); m = yy > h2[None, :]; f.por(m, hx('f0c884')); f.por(m & (yy > (h2 + 8 + 12 * np.sin(np.arange(W) * .012 + 2.1))[None, :]), hx('dcac6c')); u = ruido(8, 46, 3); f.por(m & (u > .68), hx('fae0a4'))
    for x, y in ((116, 188), (560, 190)):      # estátuas meio enterradas
        C = pal('ecc890 c89c68 946c50 5c4038'); f.poli([(x - 24, y), (x - 26, y - 40), (x - 18, y - 74), (x + 2, y - 82), (x + 20, y - 72), (x + 27, y - 40), (x + 24, y)], C[1]); f.poli([(x + 4, y), (x + 6, y - 80), (x + 20, y - 72), (x + 27, y - 40), (x + 24, y)], C[2]); f.poli([(x - 13, y - 22), (x - 14, y - 58), (x, y - 66), (x + 13, y - 58), (x + 12, y - 22), (x, y - 14)], C[0]); f.poli([(x + 2, y - 15), (x + 2, y - 65), (x + 13, y - 58), (x + 12, y - 22)], C[1]); f.ret(x - 9, y - 48, 6, 3, C[3]); f.ret(x + 4, y - 48, 6, 3, C[3]); f.ret(x - 2, y - 44, 3, 10, C[2]); f.ret(x - 6, y - 28, 11, 2, C[3])
        for q in range(6): f.ret(x - 25, y - 60 + q * 10, 10, 2, C[3]); f.ret(x + 15, y - 60 + q * 10, 11, 2, C[3])
    f.poli([(262, 190), (270, 140), (396, 140), (404, 190)], hx('c89c68')); f.ret(262, 134, 142, 8, hx('ecc890')); f.ret(262, 141, 142, 2, hx('946c50')); f.poli([(304, 190), (308, 152), (358, 152), (362, 190)], hx('241820')); 
    for q in range(8): f.ret(276 + q * 3, 150 + q % 3 * 8, 6, 3, hx('946c50')); f.ret(370 + q % 4 * 6, 148 + q * 4, 4, 3, hx('946c50'))
    m = yy > 188 + 4 * np.sin(xx * .03); f.por(m, hx('e8bc78')); f.por(m & (ruido(12, 40, 4) > .62), hx('f6d494')); f.por(m & (ruido(13, 40, 4) > .72), hx('cc985e')); pedras(f, 194, 10, 'ecc890 c89c68 946c50', 5, 5)
    p = Folha(); m = yy > 212 + 8 * np.sin(xx * .014 + 3); p.por(m, hx('b47c50')); p.por(m & (ruido(15, 40, 4) > .6), hx('c89060')); return f, p


def templo():
    f = Folha(); ceu(f, '6a8cb0 8cacc4 b0c8d0 d4dcd4 f0e8d0', 150); serra(f, [(120, 96, 80), (240, 70, 70), (430, 104, 90), (560, 80, 90)], 160, '9cb4c0 84a0b0 7090a4', None, 5)
    for y, q in ((118, .56), (138, .50)): f.por((ruido(int(y), 80, 9) > q) & (abs(yy - y) < 9), hx('e4ecec'))
    colinas(f, 156, 6, '8cac84 6c9074 547864', 3)
    def telhado(x, y, l, a, c='3c6474 2c4c60 1c3448'): C = pal(c); P = [(x - l, y + 4), (x - l - 8, y - 4), (x - l * .62, y - a * .5), (x - l * .5, y - a), (x + l * .5, y - a), (x + l * .62, y - a * .5), (x + l + 8, y - 4), (x + l, y + 4)]; m = f.poli(P, C[1]); f.por(m & ((xx - x).astype(int) % 6 == 0), C[2]); f.por(m & (yy < y - a + 2), hx('ecc04c')); f.por(m & (yy > y + 1), C[2]); f.risca(m)
    f.ret(236, 176, 172, 12, hx('b8b4a4')); f.ret(236, 176, 172, 2, hx('dcd8c8')); f.ret(248, 168, 148, 9, hx('a09c90'))
    f.ret(258, 128, 128, 42, hx('e8dcc0')); 
    for x in (258, 288, 318, 348, 380): f.ret(x, 124, 7, 46, hx('b8382c')); f.ret(x + 4, 124, 3, 46, hx('84241e'))
    f.ret(304, 136, 40, 34, hx('2a1c24')); telhado(322, 128, 84, 26); f.ret(286, 84, 72, 20, hx('e8dcc0')); [f.ret(x, 82, 5, 24, hx('b8382c')) for x in (286, 318, 353)]; telhado(322, 86, 56, 24)
    m = yy > 184 + (linha1(6, 80) - .5) * 5; f.por(m, hx('a8a894')); u = ruido(9, 34, 7); f.por(m & (u > .6), hx('c0bca4')); f.por(m & (u < .3), hx('8c907e'))
    for x in range(240, 420, 22): f.fio(x, 186, x - (330 - x) * .5, 224, .7, hx('8c907e'))
    for x in (176, 470):                 # os pedestais
        f.ret(x - 28, 178, 56, 16, hx('b8b4a4')); f.ret(x - 28, 178, 56, 3, hx('dcd8c8')); f.ret(x + 10, 181, 18, 13, hx('8c887c')); f.ret(x - 33, 193, 66, 7, hx('a09c90')); f.ret(x - 33, 193, 66, 1.5, hx('dcd8c8'))
    for x, a in ((60, 104), (566, 112)): arvore(f, x, 190, a, 'fcd4dc f0a4b8 c47090', '6b4a40 4a302c')
    ervas(f, 186, 40, '7c9c6c 5c8058', 2); p = Folha(); arvore(p, 616, 236, 150, 'f8c0cc e08ca4 a85878', '4a302c 34201f'); m = yy > 216 + (linha1(15, 40) - .5) * 8; p.por(m, hx('4c6854')); ervas(p, 210, 60, '5c8058 3c5848', 6, 10); return f, p


def falesia():
    f = Folha(); ceu(f, '4c84c4 6ca4d8 94c4e4 bcdcec e4f0ec', 150); 
    for i, (x, y, l) in enumerate(((90, 40, 150), (330, 28, 120), (560, 54, 170), (430, 96, 120), (200, 100, 130))): nuvem(f, x, y, l, 'b4cce0 e0ecf4 ffffff', i)
    f.por(yy > 146, hx('5c90b0')); f.por((yy > 146) & (ruido(5, 34, 2) > .7), hx('9cc4d8')); f.por((yy > 146) & (yy < 148), hx('cce4ec'))
    x = 470; C = pal('d4ccb8 b4aa98 88807c'); f.poli([(400, 150), (420, 132), (530, 130), (556, 150)], hx('6c8c5c'))     # castelo longe
    for q, a, l in ((-34, 34, 12), (-12, 46, 14), (10, 38, 24), (36, 30, 12)): f.ret(x + q, 134 - a, l, a, C[0]); f.ret(x + q + l * .6, 134 - a, l * .4, a, C[1]); [f.ret(x + q + k * 4, 131 - a, 2.4, 3, C[0]) for k in range(int(l / 4))]
    f.poli([(x - 15, 88), (x - 5, 70), (x + 5, 88)], hx('4370cc')); f.ret(x - 24, 112, 60, 22, C[1])
    R = pal('ecdcc0 ccb898 a08c78 746460'); m = xx < 330 + (linha1(2, 18)[None, :] * 0) + (ruido(3, 60, 26) - .5) * 60 - (yy - 60) * .35; m &= yy > 76 + (linha1(4, 60) - .5)[None, :] * 14; f.por(m, R[1]); u = ruido(6, 14, 34); f.por(m & (u > .60), R[0]); f.por(m & (u < .36), R[2]); f.por(m & (u < .22), R[3]); g = 76 + (linha1(4, 60) - .5) * 14; f.por(m & (yy < (g + 9 + 5 * np.sin(np.arange(W) * .5))[None, :]), hx('7ca45c')); f.por(m & (yy < (g + 3)[None, :]), hx('a4c874'))
    m = (yy > 184 + (linha1(7, 70) - .5) * 8); f.por(m, hx('7ca45c')); f.por(m & (ruido(8, 30, 6) > .62), hx('94b868')); f.por(m & (ruido(8, 30, 6) < .3), hx('648c50')); f.por(m & (yy < 187 + (linha1(7, 70) - .5) * 8), hx('b4d480')); pedras(f, 190, 14, 'ecdcc0 b8a48c 84746c', 2, 7); ervas(f, 186, 110, 'b4d480 5c8048 e8e07c', 3)
    x, y = 420, 190                       # o ninho
    r = np.random.default_rng(4)
    for k in range(70): a = r.random() * math.pi; f.fio(x + math.cos(a) * 40, y - 2 + r.random() * 8 - 4, x - math.cos(a + r.random()) * 30, y - 6 + r.random() * 10, .9, [hx('8a6238'), hx('b48a50'), hx('5c3e28')][k % 3])
    p = Folha(); m = yy > 214 + (linha1(17, 40) - .5) * 10; p.por(m, hx('4c7044')); ervas(p, 208, 110, '4c7044 385a38 648c50', 8, 12); return f, p


def oficina():
    f = Folha(); ceu(f, '5c6c98 8c84a4 c49ca0 ecbc98 fce0b0', 140); nuvem(f, 480, 44, 150, 'b48c9c dcb0a4 fcdcb8', 3)
    r = np.random.default_rng(6)
    for i in range(17):                 # a cidade do outro lado do canal
        x = i * 40 - 12 + r.integers(-5, 5); a = 40 + r.integers(0, 34); c = [('d49a7c b07864 7c5450', 'a8543c 84402f 5a2a26'), ('dcc09c b8987c 84685c', '8a5040 6a3a34 48282a'), ('b8a4a0 948084 6a5c66', '94503c 743c32 502a28')][i % 3]; casa(f, x, 158, 34, a, c[0], c[1], 'ffd88c' if i % 4 == 0 else None, t=10)
    f.ret(300, 40, 20, 118, hx('dcc09c')); f.ret(312, 40, 8, 118, hx('b8987c')); f.poli([(297, 41), (323, 41), (310, 12)], hx('4c8c84')); f.poli([(310, 41), (323, 41), (310, 12)], hx('34686c')); f.disco(310, 60, 7, hx('f8ecd0')); f.fio(310, 60, 310, 55, .7, hx('2a2430')); f.fio(310, 60, 314, 62, .7, hx('2a2430'))
    m = yy > 156; f.por(m, hx('4c8490')); u = ruido(7, 40, 2.4); f.por(m & (u > .58), hx('74a8a8')); f.por(m & (u > .76), hx('f0cca0')); f.por(m & (u < .28), hx('386878')); 
    x, y = 520, 170; f.poli([(x - 60, y - 12), (x + 50, y - 12), (x + 62, y - 20), (x + 48, y + 2), (x - 44, y + 2)], hx('241c28')); f.ret(x - 60, y - 13, 108, 2, hx('c9983a')); f.fio(x - 10, y - 12, x - 10, y - 52, 1, hx('5a3a26'))
    m = yy > 182; f.por(m, hx('b8a48c')); f.por(m & ((yy).astype(int) % 11 == 0), hx('94806c')); f.por(m & (((xx + (yy.astype(int) // 11) * 13).astype(int) % 26) == 0), hx('94806c')); f.por(m & (ruido(9, 26, 11) > .66), hx('ccb89c')); f.ret(0, 180, W, 3, hx('dccab0')); f.ret(0, 183, W, 1.5, hx('74645c'))
    f.ret(30, 98, 130, 88, hx('6a4a34')); f.ret(34, 102, 122, 84, hx('34242a'))           # a oficina aberta
    f.poli([(16, 102), (174, 102), (158, 76), (32, 76)], hx('94503c')); m = f.poli([(16, 102), (174, 102), (158, 76), (32, 76)]); f.por(m & (yy.astype(int) % 5 == 0), hx('6a3a34')); f.por(m & (yy < 79), hx('c0745a'))
    f.disco(74, 170, 24, hx('5c3a34')); f.disco(74, 172, 16, hx('e85a1c')); f.disco(74, 174, 11, hx('ffa030')); f.disco(74, 176, 6, hx('ffe28a')); f.ret(48, 178, 54, 8, hx('5c3a34'))
    for x, a in ((112, 14), (130, 20), (146, 12)): f.poli([(x - a * .6, 120), (x + a * .6, 120), (x + a * .45, 120 - a), (x - a * .45, 120 - a)], hx('c98f2c')); f.ret(x - a * .7, 119, a * 1.4, 3, hx('ecc04c')); f.fio(x, 120 - a, x, 100, .6, hx('8a7a64'))
    p = Folha(); p.ret(0, 0, 16, H, hx('241820')); p.ret(16, 0, 3, H, hx('4a302c')); p.ret(0, 0, W, 9, hx('241820')); p.ret(0, 9, W, 2, hx('4a302c')); 
    for x, l in ((560, 30), (596, 40)): p.ret(x, 224 - l, l, l, hx('4a302c')); p.ret(x + 2, 226 - l, l - 4, l, hx('6a4a34')); p.fio(x + 2, 226 - l, x + l - 2, 224, 1.4, hx('4a302c'))
    return f, p


def torre():
    f = Folha(); ceu(f, '0c0c28 14143c 201f54 302e6c 4a4688 7468a0', 160); estrelas(f, 170, 140, 5); f.disco(510, 52, 25, hx('f0ecd8')); f.disco(503, 47, 23, hx('fffbe8')); [f.disco(x, y, q, hx('dcd4c0')) for x, y, q in ((514, 58, 4), (498, 42, 3), (506, 66, 2.4))]; nuvem(f, 420, 74, 150, '302e6c 4a4688 7468a0', 3); nuvem(f, 90, 92, 150, '302e6c 4a4688 7468a0', 6)
    serra(f, [(60, 60, 90), (200, 50, 90), (560, 66, 110), (440, 46, 80)], 172, '38366c 2a2858 1c1c44', None, 8); colinas(f, 166, 5, '4c5c74 34445c 263448', 4)
    C = pal('a49cb4 7c7494 544e74 34305a'); x, y = 322, 184     # a torre torta
    P = [(x - 32, y), (x - 26, y - 60), (x - 34, y - 100), (x - 22, y - 142), (x + 26, y - 146), (x + 30, y - 100), (x + 22, y - 60), (x + 30, y)]; m = f.poli(P, C[1]); f.por(m & (xx > x + 6), C[2]); f.por(m & (xx < x - 15), C[0]); u = ruido(3, 9, 6); f.por(m & (yy.astype(int) % 8 == 0) & (u > .4), C[3]); f.risca(m)
    m = f.poli([(x - 34, y - 140), (x + 36, y - 146), (x + 14, y - 178), (x - 6, y - 184)], hx('4a2c74')); f.por(m & (xx > x + 4), hx('341c58')); f.por(m & (xx < x - 12), hx('7450a4')); f.risca(m); m = f.poli([(x + 24, y - 96), (x + 50, y - 98), (x + 50, y - 72), (x + 26, y - 70)], C[1]); f.por(m & (xx > x + 40), C[2]); f.risca(m); m = f.poli([(x + 20, y - 96), (x + 55, y - 98), (x + 38, y - 122)], hx('4a2c74')); f.risca(m)
    for a, b in ((-12, -124), (6, -84), (-10, -48), (34, -88)): f.ret(x + a, y + b, 7, 11, hx('ffd070')); f.ret(x + a + 1, y + b + 1, 3, 5, hx('fff4c0')); f.ret(x + a - 1, y + b - 1, 9, 1.4, C[3])
    f.ret(x - 9, y - 22, 18, 22, hx('2a1c30'))
    for a, b, q in ((120, 96, 16), (190, 60, 10), (232, 112, 9), (452, 108, 14), (500, 128, 9), (400, 58, 8)): m = f.poli([(a - q, b), (a - q * .5, b - q * .45), (a + q * .6, b - q * .5), (a + q, b), (a + q * .3, b + q), (a - q * .3, b + q * .8)], C[1]); f.por(m & (yy > b + q * .2), C[2]); f.por(m & (yy < b - q * .2), hx('5c8c74')); f.risca(m)
    m = yy > 184 + (linha1(6, 70) - .5) * 8; f.por(m, hx('34546c')); u = ruido(8, 28, 6); f.por(m & (u > .6), hx('44687c')); f.por(m & (u < .3), hx('284258')); ervas(f, 186, 90, '5c8c8c 284258', 3); f.poli([(312, 184), (332, 184), (380, 224), (290, 224)], hx('6c6884')); pedras(f, 188, 14, 'a49cb4 7c7494 544e74', 3, 6)
    p = Folha(); m = yy > 214 + (linha1(18, 40) - .5) * 10; p.por(m, hx('141c38')); ervas(p, 206, 110, '1c2848 141c38', 5, 14); pinheiro(p, 28, 228, 130, '1c3048 142440 0c1430'); return f, p


def campo():
    f = Folha(); ceu(f, '2c3044 40445c 5c5c70 847880 b09488 d4ac8c', 146); 
    for i, (x, y, l) in enumerate(((80, 34, 220), (300, 26, 240), (540, 40, 230), (200, 66, 180), (440, 74, 200))): nuvem(f, x, y, l, '34384c 4c5064 686878', i + 9)
    colinas(f, 138, 10, '6c6c6c 54585c 444a52', 2, 120); f.disco(150, 126, 30); 
    for x, a in ((40, 34), (70, 28), (592, 38), (622, 30)): arvore(f, x, 148, a, '5c6458 444e4a 30383c', '3a302e 28221f', 3)
    m = yy > 150 + (linha1(6, 90) - .5) * 10; f.por(m, hx('6c6650')); u = ruido(8, 34, 7); f.por(m & (u > .6), hx('80785c')); f.por(m & (u < .34), hx('565442')); f.por(m & (ruido(9, 60, 8) > .74), hx('4a4038')); q = (ruido(10, 44, 6) > .78) & (yy > 170); f.por(q, hx('7c8490')); f.por(q & (ruido(11, 12, 2) > .6), hx('a8acb0'))
    ervas(f, 160, 150, '8c8460 565442 484a3c', 3)
    r = np.random.default_rng(12)
    for k in range(34):                # lanças e espadas espetadas
        x, y, a = r.integers(10, 630), r.integers(160, 206), r.random() * 50 - 25; l = 20 + r.random() * 18; q = math.radians(a); f.fio(x, y, x + math.sin(q) * l, y - math.cos(q) * l, 1, hx('5a4434'))
        if k % 3: f.fio(x + math.sin(q) * (l - 1), y - math.cos(q) * (l - 1), x + math.sin(q) * (l + 5), y - math.cos(q) * (l + 5), 1.5, hx('bcc5cf'))
    for k in range(22): x, y = r.integers(10, 630), r.integers(168, 214); m = f.disco(x, y, 6, hx('818d9b'), 3.6); f.por(m & (yy > y), hx('48566a')); f.disco(x, y, 2, hx('c98f2c'), 1.4); f.risca(m)
    p = Folha(); m = yy > 212 + (linha1(21, 40) - .5) * 10; p.por(m, hx('2c2c2c')); ervas(p, 204, 130, '38382f 2c2c2c 484a3c', 7, 14); p.fio(40, 224, 62, 150, 1.8, hx('2a2220')); p.fio(600, 224, 586, 160, 1.8, hx('2a2220')); p.disco(120, 216, 18, hx('343a44'), 11); p.disco(120, 215, 5, hx('6a5a34'), 3.5); return f, p


def aldeia():
    f = Folha(); ceu(f, '6c98c4 90b8d4 b8d4dc dce4d4 f8ecc4', 140); nuvem(f, 130, 42, 150, 'b8ccd8 e4ecec ffffff', 1); nuvem(f, 470, 34, 170, 'b8ccd8 e4ecec ffffff', 5)
    colinas(f, 116, 14, '9cb88c 84a47c 74946c', 3, 160); h = colinas(f, 138, 9, 'b4c874 94b060 7c9854', 4, 130)
    for x, y, l, c in ((20, 146, 110, 'e8cc6c d0ac50'), (150, 142, 70, '94b060 6c8c4c'), (430, 142, 100, 'e8cc6c d0ac50'), (550, 146, 80, 'b4c874 7c9854')): C = pal(c); m = f.poli([(x, y + 16), (x + 14, y), (x + l + 10, y), (x + l + 24, y + 16)], C[0]); f.por(m & ((xx - (yy - y) * (x + l / 2 - xx) * -.006).astype(int) % 6 < 2), C[1])
    m = yy > 162 + (linha1(6, 90) - .5) * 5; f.por(m, hx('8cb05c')); u = ruido(8, 30, 6); f.por(m & (u > .6), hx('a4c46c')); f.por(m & (u < .3), hx('74984e'))
    for x, l, a, lz in ((70, 66, 34, None), (176, 58, 30, None), (392, 74, 38, None), (506, 60, 32, None)): casa(f, x, 178, l, a, luz=lz, fumo=True)
    x, y = 300, 176; f.poli([(x - 16, y), (x - 12, y - 58), (x + 12, y - 58), (x + 16, y)], hx('d8c8a4')); f.poli([(x + 3, y), (x + 3, y - 58), (x + 12, y - 58), (x + 16, y)], hx('b09a78')); f.poli([(x - 15, y - 57), (x + 15, y - 57), (x, y - 76)], hx('8a4030')); f.ret(x - 5, y - 16, 10, 16, hx('4a2e20')); f.ret(x - 3, y - 40, 6, 8, hx('2a2430')); X, Y = x - 2, y - 56      # o moinho
    for k in range(4): a = math.radians(24 + k * 90); f.fio(X, Y, X + math.cos(a) * 38, Y + math.sin(a) * 38, 1.1, hx('5a3a26')); q = a + .13; m = f.poli([(X + math.cos(a) * 9, Y + math.sin(a) * 9), (X + math.cos(a) * 38, Y + math.sin(a) * 38), (X + math.cos(a) * 38 - math.sin(a) * 8, Y + math.sin(a) * 38 + math.cos(a) * 8), (X + math.cos(a) * 9 - math.sin(a) * 8, Y + math.sin(a) * 9 + math.cos(a) * 8)], hx('f0e8d0')); f.risca(m, hx('8a7a64'))
    f.disco(X, Y, 3, hx('5a3a26')); t = 186 + 5 * np.sin(np.arange(W) * .014); m = (yy > t[None, :]) & (yy < (t + 20)[None, :]); f.por(m, hx('d0b080')); u = ruido(12, 28, 5); f.por(m & (u > .62), hx('e4c898')); f.por(m & (u < .3), hx('b4946c')); 
    arvore(f, 26, 184, 74, 'b4c874 84a850 547c40'); arvore(f, 604, 182, 82, 'b4c874 84a850 547c40'); ervas(f, 166, 90, 'c4d87c 5c8444 f0e88c', 3)
    for x in range(330, 390, 9): f.ret(x, 176, 2, 9, hx('7e5230')); 
    f.ret(328, 178, 62, 1.6, hx('a8763f')); f.ret(328, 182, 62, 1.6, hx('a8763f'))
    p = Folha(); m = yy > 214 + (linha1(24, 40) - .5) * 9; p.por(m, hx('4c7038')); ervas(p, 206, 140, '4c7038 3c5c34 74984e e8dc74', 9, 13); return f, p


def estrada():
    f = Folha(); ceu(f, '4c5c98 7c78a8 b890a4 e8ac94 f8d098 fef0c4', 150); f.disco(330, 126, 26, hx('ffe8a8')); f.disco(330, 126, 20, hx('fffbe0')); nuvem(f, 120, 56, 180, 'a07c9c d09ca0 f8c8a4', 4); nuvem(f, 520, 46, 200, 'a07c9c d09ca0 f8c8a4', 7)
    serra(f, [(60, 60, 110), (210, 44, 90), (470, 56, 110), (600, 70, 100)], 146, 'b08ca0 94789c 7c688c', None, 4); colinas(f, 138, 10, 'c8a878 a88c70 8c7864', 3, 130); colinas(f, 154, 8, 'b8b868 94985c 747c50', 8, 110)
    m = yy > 170 + (linha1(6, 100) - .5) * 6; f.por(m, hx('84904e')); u = ruido(8, 30, 6); f.por(m & (u > .6), hx('a0a85c')); f.por(m & (u < .3), hx('6c7a46'))
    for a, b in ((0, 0), (1, 1)): m = f.poli([(322, 146), (332, 146), (352, 164), (330, 180), (430, 224), (210, 224), (300, 184), (326, 164)] if a == 0 else [(326, 150), (330, 150), (344, 164), (322, 181), (390, 224), (300, 224), (306, 186), (334, 165)], hx('c8a474') if a == 0 else hx('e0c08c'))
    x, y = 452, 188; f.ret(x, y - 46, 4, 46, hx('6b4a30')); f.ret(x + 2, y - 46, 2, 46, hx('4a3024'))
    for k, (s, t) in enumerate(((1, -44), (-1, -32))): m = f.poli([(x + 2 - s * 6, y + t), (x + 2 + s * 24, y + t), (x + 2 + s * 30, y + t + 4.5), (x + 2 + s * 24, y + t + 9), (x + 2 - s * 6, y + t + 9)], hx('a8763f')); f.por(m & (yy > y + t + 6), hx('7e5230')); f.risca(m); f.ret(x + 2 + (s * 13 - 8 if s > 0 else -20), y + t + 4, 14, 1.2, hx('4a3024'))
    arvore(f, 90, 190, 96, 'd8b45c a88c44 746438'); arvore(f, 570, 186, 78, 'd8b45c a88c44 746438'); pedras(f, 178, 16, 'dcc8a8 a89480 746864', 3, 5); ervas(f, 174, 130, 'c8c46c 5c6c3c e8d880', 3)
    p = Folha(); m = yy > 214 + (linha1(27, 40) - .5) * 10; p.por(m, hx('4c5434')); ervas(p, 204, 140, '4c5434 3c442c 747c48', 9, 14); return f, p


def fogueira():
    f = Folha(); ceu(f, '080c20 0c1430 121e40 1a2a50 263a60', 170); estrelas(f, 200, 130, 9); serra(f, [(80, 50, 120), (280, 40, 110), (500, 54, 130)], 160, '20304c 182640 101c34', None, 3)
    for x, a in ((20, 84), (50, 100), (86, 76), (120, 92), (156, 62), (470, 70), (506, 94), (540, 78), (578, 104), (616, 86)): pinheiro(f, x, 178, a, '1c3a44 142c38 0c1e2a')
    g = np.hypot((xx - 320) / 190, (yy - 196) / 60); m = yy > 172 + (linha1(6, 90) - .5) * 6; C = pal('1a2430 26303a 3c3c38 5c4c38 846040')
    for i, c in enumerate(C): f.por(m & (g + (ruido(8, 24, 6) - .5) * .5 < 1.5 - i * .32) if i else m, c)
    for x, s, lz in ((196, 1, 1), (452, -1, 1)):         # tendas
        P = [(x - 44, 188), (x, 134), (x + 44, 188)]; m = f.poli(P, hx('8c7458')); f.poli([(x, 134), (x + s * 44, 188), (x + s * 10, 188)], hx('c89c68')); f.poli([(x, 134), (x - s * 44, 188), (x - s * 12, 188)], hx('54464a')); f.poli([(x, 142), (x - 8, 188), (x + 9, 188)], hx('2a1c20')); f.risca(m)
    for k in range(9): a = k / 9 * math.tau; x, y = 320 + math.cos(a) * 17, 200 + math.sin(a) * 6; f.disco(x, y, 4.2, hx('7c7468'), 3); f.por(f.disco(x, y, 4.2, None, 3) & (yy < y - .5), hx('b0a088'))
    f.fio(308, 202, 332, 196, 2.4, hx('5a3a26')); f.fio(308, 196, 332, 202, 2.4, hx('7e5230')); ervas(f, 180, 50, '34443c 26303a', 3)
    p = Folha(); m = yy > 214 + (linha1(28, 40) - .5) * 9; p.por(m, hx('0c121c')); ervas(p, 205, 130, '0c121c 141c26', 9, 13); return f, p


def penumbra():
    f = Folha(); ceu(f, '0c1220 121c2c 1a2a3c 24394a 304a58 3c5a62', 170); f.disco(486, 60, 30, hx('9cb4b0')); f.disco(486, 60, 26, hx('dce4cc')); [f.disco(x, y, q, hx('bcc8b0')) for x, y, q in ((478, 52, 5), (494, 66, 4), (484, 72, 3))]; nuvem(f, 440, 74, 170, '1a2a3c 24394a 304a58', 3); nuvem(f, 120, 58, 200, '1a2a3c 24394a 304a58', 7)
    def torta(x, y, a, s, c, folha=None):
        P = [(x, y), (x + s * a * .05, y - a * .25), (x - s * a * .06, y - a * .5), (x + s * a * .06, y - a * .74), (x - s * a * .02, y - a)]; C = pal(c)
        for q in range(len(P) - 1): f.fio(*P[q], *P[q + 1], a * (.055 - q * .011), C[0]); f.fio(P[q][0] - a * .015, P[q][1], P[q + 1][0] - a * .012, P[q + 1][1], a * (.026 - q * .005), C[1])
        for (i, d, l) in ((1, 1, .34), (2, -1, .38), (2, 1, .22), (3, 1, .30), (3, -1, .22)): X, Y = P[i]; q1 = (X + d * a * l * .55, Y - a * l * .32); q2 = (X + d * a * l, Y - a * l * (.42 if i % 2 else .8)); f.fio(X, Y, *q1, a * .020, C[0]); f.fio(*q1, *q2, a * .012, C[0]); f.fio(*q2, q2[0] + d * a * .07, q2[1] - a * .09, .8, C[0])
        f.poli([(x - a * .13, y + 3), (x - a * .03, y - a * .13), (x + a * .03, y - a * .13), (x + a * .14, y + 3)], C[0])
    for k, x in enumerate(range(-10, 660, 38)): torta(x + (k * 17) % 13, 160, 78 + (k * 23) % 34, 1 if k % 2 else -1, '1c2c38 24384a')
    for y, q in ((132, .50), (150, .44)): f.por((ruido(int(y), 90, 8) > q) & (abs(yy - y) < 7), hx('4a6870'))
    m = yy > 162 + (linha1(6, 90) - .5) * 9; f.por(m, hx('26383a')); u = ruido(8, 30, 6); f.por(m & (u > .6), hx('304846')); f.por(m & (u < .32), hx('1c2a2e')); f.poli([(290, 164), (312, 164), (330, 184), (300, 200), (372, 224), (220, 224), (262, 196), (300, 180)], hx('4a4a44')); f.poli([(296, 164), (306, 164), (318, 184), (286, 200), (330, 224), (250, 224), (270, 198), (308, 181)], hx('5e5a50'))
    for x, y, h, t_ in ((386, 184, 22, 0), (416, 190, 26, 1), (448, 184, 20, 0), (478, 192, 24, 1), (404, 206, 26, 0)):      # campas
        m = f.poli([(x - 9, y), (x - 9, y - h * .7), (x - 5, y - h), (x + 5, y - h), (x + 9, y - h * .7), (x + 9, y)], hx('6c7478')) if not t_ else (f.poli([(x - 3, y), (x - 3, y - h), (x + 3, y - h), (x + 3, y)], hx('6c7478')) | f.poli([(x - 10, y - h * .72), (x - 10, y - h * .5), (x + 10, y - h * .5), (x + 10, y - h * .72)], hx('6c7478'))); f.por(m & (xx > x + 2), hx('485258')); f.por(m & (xx < x - 5), hx('8c9698')); f.risca(m); f.por(m & (ruido(int(x), 5) > .74), hx('3c5a4c'))
    for x in range(372, 500, 11): f.ret(x, 166, 1.6, 15, hx('10161e')); f.poli([(x - 1.4, 167), (x + .8, 162), (x + 3, 167)], hx('10161e'))
    f.ret(370, 170, 132, 1.4, hx('10161e')); torta(80, 192, 152, 1, '121820 24323e'); torta(566, 190, 164, -1, '121820 24323e'); torta(214, 182, 118, -1, '141c26 26343f')
    for x, y in ((248, 100), (348, 132), (150, 96)):   # lanternas
        for q, c in ((26, (.10)), (16, .16), (9, .30)): m = f.disco(x, y + 6, q); f.a[m, :3] = (f.a[m, :3] * (1 - c) + np.array([255, 200, 100]) * c).astype(np.uint8)
        f.fio(x, y - 12, x, y, .8, hx('10161e')); m = f.poli([(x - 5, y), (x + 5, y), (x + 4, y + 12), (x - 4, y + 12)], hx('ffd766')); f.ret(x - 6, y - 1, 12, 2, hx('5a4020')); f.ret(x - 5, y + 11, 10, 2, hx('5a4020')); f.ret(x - 1.5, y + 3, 3, 6, hx('fffbe0')); f.risca(m)
    f.ret(347, 120, 3, 66, hx('10161e')); ervas(f, 172, 110, '304846 1c2a2e 3c5a54', 5); 
    for x, y, q in ((180, 200, 8), (196, 204, 6), (520, 202, 7)): m = f.disco(x, y, q, hx('c8662c'), q * .8); f.por(m & (xx > x + q * .3), hx('8c401c')); f.por(m & (abs(xx - x + q * .3) < 1), hx('8c401c')); f.ret(x - 1, y - q, 2, 3, hx('3c5a3c')); f.risca(m)
    p = Folha(); m = yy > 212 + (linha1(24, 40) - .5) * 10; p.por(m, hx('0c1218')); ervas(p, 202, 140, '0c1218 141e24', 9, 14); g = Folha.poli; 
    for x, s in ((8, 1), (634, -1)): p.poli([(x - 22, 224), (x - 8, 120), (x - 14, 0), (x + 14, 0), (x + 10, 120), (x + 24, 224)], hx('0a0e14')); p.poli([(x, 70), (x + s * 40, 34), (x + s * 74, 40), (x + s * 42, 44), (x + s * 6, 96)], hx('0a0e14'))
    return f, p


def cogumelos():
    f = Folha(); ceu(f, '3c2c64 54407c 74589c 9c7cb8 c4a4cc e4c8dc', 150); nuvem(f, 480, 44, 190, '74589c 9c7cb8 c4a4cc', 4); nuvem(f, 140, 34, 160, '74589c 9c7cb8 c4a4cc', 8); colinas(f, 132, 12, '9c80b4 806498 6a5088', 4, 130)
    def cog(x, y, a, w, cc, pintas='f8ecff', cara=False):
        C = pal(cc); f.poli([(x - w * .20, y), (x - w * .11, y - a * .4), (x - w * .13, y - a * .72), (x + w * .13, y - a * .72), (x + w * .13, y - a * .4), (x + w * .24, y)], hx('e4d4dc')); f.poli([(x + w * .06, y), (x + w * .03, y - a * .4), (x + w * .04, y - a * .72), (x + w * .13, y - a * .72), (x + w * .13, y - a * .4), (x + w * .24, y)], hx('b8a0b8'))
        Y = y - a * .66; h = a * .36; f.por(f.disco(x, Y, w * .52, None, a * .07), hx('6c4c7c')); 
        for q in range(-6, 7): f.fio(x + q * w * .02, Y - 1, x + q * w * .078, Y + a * .052 * (1 - (q / 7)**2), .5, hx('4a3060'))
        m = f.disco(x, Y, w * .54, None, h) & (yy < Y + a * .012); f.por(m, C[1]); f.por(m & ((xx - x + w * .1)**2 / (w * .5)**2 + (yy - Y + h * .12)**2 / h**2 > 1), C[0]); f.por(m & f.disco(x - w * .16, Y - h * .42, w * .26, None, h * .42), C[2]); f.por(m & f.disco(x - w * .22, Y - h * .56, w * .12, None, h * .20), C[3]); r = np.random.default_rng(int(x * 7 + a))
        for _ in range(int(5 + w * .06)): u, v = (r.random() - .5) * w * .9, r.random() * h * .86; q = w * (.028 + r.random() * .036); f.por(f.disco(x + u, Y - v, q, None, q * .8) & m, hx(pintas))
        f.risca(m)
    R, B, V = '7c2454 b43c70 dc6c98 f8b0c8', '2c3480 4458b8 7090e0 b0ccf8', '4c2474 7440a4 a06ccc d4a8ec'
    for x, a, w, c in ((36, 104, 74, V), (112, 70, 52, B), (186, 124, 92, R), (268, 60, 44, V), (384, 84, 60, B), (452, 140, 108, V), (536, 78, 58, R), (604, 118, 84, B)): cog(x, 162, a, w, c)
    for y, q in ((146, .52),): f.por((ruido(int(y), 80, 7) > q) & (abs(yy - y) < 6), hx('c4a4cc'))
    m = yy > 164 + (linha1(6, 90) - .5) * 8; f.por(m, hx('6c5488')); u = ruido(8, 30, 6); f.por(m & (u > .6), hx('84689c')); f.por(m & (u < .3), hx('584474')); f.por(m & (yy < 167 + (linha1(6, 90) - .5) * 8), hx('9c80b4'))
    for x, y, a, w, c in ((76, 196, 34, 26, R), (98, 202, 22, 18, R), (330, 186, 26, 20, B), (346, 190, 18, 14, B), (560, 200, 40, 30, V), (586, 206, 24, 20, V), (500, 192, 20, 16, R)): cog(x, y, a, w, c)
    x, y = 262, 190; cog(x, y, 62, 60, R); f.ret(x - 6, y - 17, 12, 17, hx('6a4430')); f.disco(x, y - 17, 6, hx('6a4430')); f.disco(x + 3, y - 9, 1, hx('ffd766')); f.disco(x - 1, y - 29, 3.4, hx('5a3a26')); f.disco(x - 1, y - 29, 2.3, hx('ffe28a')); f.ret(x + 12, y - 66, 6, 11, hx('7c6c74')); f.ret(x + 11, y - 67, 8, 2, hx('a090a0'))
    ervas(f, 170, 120, '9c80b4 584474 70c0b0', 4); pedras(f, 180, 12, 'a898b8 80709c 5c4c78', 6, 5)
    p = Folha(); m = yy > 213 + (linha1(28, 40) - .5) * 9; p.por(m, hx('3c2c58')); ervas(p, 204, 130, '3c2c58 503c70 5ca094', 9, 13); return f, p


def coral():
    f = Folha(); ceu(f, '3c78b4 5c9ccc 88c0dc b4dce4 e4ecd8 fce4c4', 140); f.disco(120, 60, 20, hx('fffbe0')); nuvem(f, 430, 40, 180, 'b4d0e0 e0ecf0 ffffff', 6); nuvem(f, 230, 70, 100, 'b4d0e0 e0ecf0 ffffff', 9)
    f.por(yy > 126, hx('3c94a8')); f.por((yy > 126) & (ruido(5, 40, 2.4) > .62), hx('70c4c4')); f.por((yy > 150), hx('5cbcb8')); f.por((yy > 150) & (ruido(6, 34, 2.6) > .60), hx('a4e4d4')); f.por((yy > 126) & (yy < 128), hx('b4e4e4'))
    def ramos(x, y, a, c):
        C = pal(c); r = np.random.default_rng(int(x)); L_ = []
        def rr(X, Y, g, l, w, n):
            u, v = X + math.sin(g) * l, Y - math.cos(g) * l; L_.append((X, Y, u, v, w)); 
            if n: rr(u, v, g - .45 - r.random() * .3, l * .8, w * .78, n - 1); rr(u, v, g + .4 + r.random() * .35, l * .76, w * .78, n - 1)
        rr(x, y, 0, a * .27, a * .055, 3); m = np.zeros((H, W), bool)
        for q in L_: b = f.a.copy(); f.fio(*q, C[1]); m |= (f.a != b).any(2)
        for X, Y, u, v, w in L_: f.fio(X - w * .4, Y, u - w * .4, v, w * .35, C[2]); f.fio(X + w * .5, Y, u + w * .5, v, w * .32, C[0]); f.disco(u, v, w * 1.1, C[3])
    for x, y, a, c in ((560, 160, 70, '3c3c94 6464cc 94a0f0 d0dcff'), (60, 158, 54, 'a04a1c e07a34 f8ac5c ffdca0')): ramos(x, y, a, c)
    m = yy > 168 + 9 * np.sin(xx * .011 + 1) + (linha1(6, 60) - .5) * 5; f.por(m, hx('f0c4b0')); u = ruido(8, 34, 5); f.por(m & (u > .6), hx('fcdcc4')); f.por(m & (u < .3), hx('dca494')); f.por(m & (yy < 171 + 9 * np.sin(xx * .011 + 1) + (linha1(6, 60) - .5) * 5), hx('fff4e0'))
    for x, y, a, c in ((150, 196, 104, '8c2c4c d4506c f4889c ffc4c8'), (500, 200, 118, 'a04a1c e07a34 f8ac5c ffdca0'), (584, 206, 70, '8c2c4c d4506c f4889c ffc4c8'), (30, 208, 80, '3c3c94 6464cc 94a0f0 d0dcff')): ramos(x, y, a, c)
    x, y = 326, 198                     # a concha
    m = f.poli([(x - 46, y), (x - 52, y - 24), (x - 34, y - 52), (x, y - 62), (x + 34, y - 52), (x + 52, y - 24), (x + 46, y)], hx('f4d4c4'))
    for q in range(-5, 6): f.fio(x, y + 4, x + q * 10.5, y - 58 + abs(q) * 5.2, .9, hx('d08c84')); f.fio(x + 1.6, y + 4, x + q * 10.5 + 2, y - 56 + abs(q) * 5.2, .7, hx('fff0e4'))
    f.por(m & (yy > y - 12), hx('a45c64')); f.risca(m); f.poli([(x - 48, y), (x - 40, y - 8), (x + 40, y - 8), (x + 48, y), (x + 34, y + 12), (x - 34, y + 12)], hx('e8b4a4')); f.disco(x + 6, y - 8, 6, hx('f4f0f8')); f.disco(x + 4, y - 10, 2, hx('ffffff')); pedras(f, 184, 14, 'fff0e4 e8b4a4 b07c78', 4, 5)
    p = Folha(); m = yy > 214 + (linha1(30, 40) - .5) * 9; p.por(m, hx('c08c80')); p.por(m & (ruido(31, 20, 5) > .6), hx('d8a898')); return f, p


def salao():
    """A sala do trono: colunas, vitrais e um tapete comprido."""
    f = Folha(); f.por(yy >= 0, hx('3c3448')); u = ruido(3, 34, 12); f.por(u > .62, hx('463c54')); f.por(u < .28, hx('342c40'))
    for y in range(10, 160, 16):
        f.ret(0, y, W, 1, hx('2c2438'))
        for x in range((y // 16 % 2) * 18, W, 36): f.ret(x, y, 1, 16, hx('2c2438'))
    for x, c in ((92, '3c6cb0 6ca0dc c8e4fc'), (204, 'a03c44 dc6c5c fcc8a0'), (436, '3c8460 6cbc84 d0f4c4'), (548, '8c5ca8 b88cd0 ecd0fc')):     # vitrais
        C = pal(c); m = f.poli([(x - 21, 128), (x - 21, 58), (x - 12, 38), (x, 28), (x + 12, 38), (x + 21, 58), (x + 21, 128)], hx('1c1624')); m = f.poli([(x - 17, 124), (x - 17, 60), (x - 9, 43), (x, 34), (x + 9, 43), (x + 17, 60), (x + 17, 124)], C[1]); v = ((xx - x + 200) // 9 + (yy // 11)).astype(int) % 3
        for k in range(3): f.por(m & (v == k), C[k])
        f.por(m & (((xx - x + 200) % 9 < 1) | (yy % 11 < 1)), hx('1c1624')); f.disco(x, 72, 9, hx('f4cc5c')); f.disco(x, 72, 6, C[0]); f.risca(m, hx('6c5c74'))
        b = f.poli([(x - 17, 124), (x + 17, 124), (x + 66, 224), (x + 10, 224)]); f.a[b, :3] = (f.a[b, :3] * .86 + np.array(C[2]) * .14).astype(np.uint8)
    f.por(yy > 160, hx('5c5060')); f.por((yy > 160) & (((xx + yy * .9) // 26).astype(int) + ((yy - 160) // 13).astype(int) & 1 == 0), hx('6c6070')); f.por((yy > 160) & (yy < 162), hx('887c8c'))
    f.poli([(276, 160), (364, 160), (430, 224), (210, 224)], hx('8c2430')); f.poli([(284, 160), (356, 160), (416, 224), (224, 224)], hx('b03440')); 
    for a, b in (((279, 160), (215, 224)), ((361, 160), (425, 224))): f.fio(*a, *b, 1.1, hx('e4b44c'))
    for q, (w, y) in enumerate(((66, 168), (56, 160), (46, 152))): f.ret(320 - w, y, w * 2, 9, hx(['6c6070', '7c7080', '8c8090'][q])); f.ret(320 - w, y, w * 2, 2, hx('b0a4b0'))
    m = f.poli([(292, 152), (292, 82), (302, 68), (320, 56), (338, 68), (348, 82), (348, 152)], hx('a8742c')); f.por(m & (xx > 334), hx('7c4c20')); f.poli([(299, 128), (299, 86), (308, 76), (320, 68), (332, 76), (341, 86), (341, 128)], hx('8c2430')); f.risca(m); f.disco(320, 60, 5, hx('fce08c'))      # o trono
    for x in (288, 340): f.ret(x, 116, 12, 36, hx('c89038')); f.ret(x + 8, 116, 4, 36, hx('8c5824')); f.disco(x + 6, 114, 6, hx('fce08c'))
    f.ret(298, 128, 44, 10, hx('c8505c'))
    for x in (22, 148, 262, 378, 492, 610):              # colunas e estandartes
        f.ret(x - 11, 0, 22, 162, hx('80748c')); f.ret(x - 11, 0, 5, 162, hx('a498ac')); f.ret(x + 5, 0, 6, 162, hx('584c64')); f.ret(x - 15, 152, 30, 12, hx('94889c')); f.ret(x - 15, 162, 30, 2, hx('443a50')); f.ret(x - 15, 12, 30, 8, hx('94889c'))
    for x, c in ((148, '2c4c94 4c78c8'), (492, '2c4c94 4c78c8')): C = pal(c); m = f.poli([(x - 9, 24), (x + 9, 24), (x + 9, 86), (x, 76), (x - 9, 86)], C[1]); f.por(m & (xx > x + 3), C[0]); f.disco(x, 46, 5, hx('f4cc5c')); f.risca(m)
    p = Folha(); [p.ret(x, 0, 30, H, hx('1c1626')) or p.ret(x + (24 if x < 300 else 0), 0, 6, H, hx('302840')) for x in (-6, 618)]; return f, p


def mercado():
    """Um cais com tendas, caixotes e navios ao fundo."""
    f = Folha(); ceu(f, '4c78b0 7ca8cc b0d0d8 e8dcc0 fcd8a8', 130); nuvem(f, 150, 46, 170, 'c0ccd4 e8ece4 fffcf0', 3); nuvem(f, 470, 34, 210, 'c0ccd4 e8ece4 fffcf0', 5); f.por(yy > 118, hx('3c80a0')); f.por((yy > 118) & (ruido(5, 40, 2.4) > .60), hx('6cb0c0'))
    for x, s, c in ((90, 1., 'e4dcc4'), (300, .8, 'dc9c7c'), (560, 1.1, 'e4dcc4')):         # navios
        m = f.poli([(x - 46 * s, 116), (x + 48 * s, 116), (x + 36 * s, 134), (x - 34 * s, 134)], hx('6c4630')); f.ret(x - 44 * s, 118, 88 * s, 3, hx('94643c')); f.risca(m)
        for d, h in ((-16, 74), (18, 60)): f.fio(x + d * s, 116, x + d * s, 116 - h * s, 1.2, hx('4c3424')); m = f.poli([(x + d * s - 13 * s, 116 - h * s * .9), (x + d * s + 13 * s, 116 - h * s * .9), (x + d * s + 17 * s, 116 - h * s * .3), (x + d * s - 9 * s, 116 - h * s * .3)], hx(c)); f.por(m & (xx > x + d * s + 7 * s), hx('b0947c')); f.risca(m)
    f.por(yy > 146, hx('94785c')); 
    for y in range(146, 224, 11):
        f.ret(0, y, W, 1.4, hx('5c4434'))
        for x in range((y * 7) % 60, W, 92): f.ret(x, y, 1.4, 11, hx('5c4434'))
    f.por((yy > 146) & (ruido(9, 60, 4) > .64), hx('a88c6c')); f.ret(0, 145, W, 2.4, hx('c4a884'))
    def tenda(x, l, c):
        C = pal(c); [f.ret(x + d, 104, 3, 78, hx('6c4630')) for d in (-l / 2, l / 2 - 3)]; f.ret(x - l / 2 + 4, 116, l - 8, 48, hx('4c3828')); m = f.ret(x - l / 2 - 2, 152, l + 4, 30, hx('8c603c')); f.ret(x - l / 2 - 2, 152, l + 4, 4, hx('bc8c58')); f.ret(x - l / 2 - 2, 180, l + 4, 2, hx('4c3424'))
        for k in range(8): X = x - l / 2 - 8 + k * (l + 16) / 8; w = (l + 16) / 8; m = f.poli([(X + 5 - k, 84), (X + w + 4 - k, 84), (X + w, 112), (X + w / 2, 118), (X, 112)], C[k % 2]); 
        f.fio(x - l / 2 - 8, 112, x + l / 2 + 8, 112, .6, hx('4c2c24'))
    tenda(170, 96, 'c84444 f4e4c4'); tenda(420, 104, '3c7c74 f4e4c4')
    for x0, cs in ((130, 'e08c2c f0b048'), (152, '8cb044 b4d468'), (176, 'c83c3c ec6c58'), (198, '7c4c94 a878bc'), (376, 'e4d4ac fcf4d8'), (400, 'c87c3c e4a45c'), (426, 'c83c3c ec6c58'), (450, 'e4c04c fce488')):
        C = pal(cs)
        for k in range(9): f.disco(x0 + (k % 5) * 4, 151 - (k // 5) * 4, 2.8, C[k % 2])
    for x, y, q in ((60, 188, 24), (84, 190, 18), (68, 165, 17), (292, 182, 18), (520, 186, 26), (548, 190, 18), (526, 161, 18)):
        m = (xx > x - q / 2) & (xx < x + q / 2) & (yy > y - q) & (yy < y); f.por(m, hx('a87c4c')); f.por(m & (xx > x + q * .28), hx('80583a')); f.por(m & (yy < y - q + 3), hx('cca46c')); f.fio(x - q / 2 + 2, y - 2, x + q / 2 - 3, y - q + 4, 1, hx('6c4630')); f.risca(m)
    for x, y in ((232, 188), (250, 192), (600, 192)): m = f.disco(x, y - 12, 9, hx('94643c'), 13); f.por(m & (xx > x + 3), hx('6c4630')); f.ret(x - 9, y - 18, 18, 2, hx('4c4850')); f.ret(x - 9, y - 8, 18, 2, hx('4c4850')); f.risca(m)
    p = Folha(); m = yy > 215; p.por(m, hx('2c1e1c')); p.ret(0, 214, W, 2, hx('5c4030')); [p.ret(x, 176, 9, 48, hx('2c1e1c')) or p.ret(x - 2, 172, 13, 5, hx('3c2a24')) for x in (24, 610)]
    for q in range(400): t = q / 399; X = 30 + t * 582; p.disco(X, 182 + 26 * (1 - (2 * t - 1)**2), 1.6, hx('4c3828'))
    return f, p


def biblioteca():
    """Dentro da torre: livros até ao teto e a porta do fundo."""
    f = Folha(); f.por(yy >= 0, hx('2c2438')); f.por(ruido(3, 30, 14) > .6, hx('342c44')); r = np.random.default_rng(5)
    for X in (12, 138, 408, 532):
        f.ret(X - 5, 4, 112, 164, hx('4c3024')); f.ret(X - 5, 4, 4, 164, hx('7c5234')); f.ret(X, 8, 102, 156, hx('1c1420'))
        for y in range(34, 168, 26):
            x = X + 1
            while x < X + 97:
                w = r.integers(3, 8); h = r.integers(14, 23)
                if r.random() < .9: c = hx(['8c3438', '3c5c8c', '4c7c54', 'a87c3c', '6c4c84', 'b0a080', '3c4454'][r.integers(7)]); f.ret(x, y - h, w, h, c); f.ret(x, y - h, 1, h, tuple(min(255, int(k * 1.35)) for k in c)); f.ret(x + 1, y - h + 4, w - 1, 2, hx('e4c06c'))
                x += w + 1
            f.ret(X - 2, y, 106, 4, hx('7c5234')); f.ret(X - 2, y + 3, 106, 1, hx('3c241c'))
    m = f.poli([(286, 164), (286, 70), (298, 48), (320, 38), (342, 48), (354, 70), (354, 164)], hx('6c6478')); f.risca(m); f.poli([(294, 164), (294, 74), (304, 55), (320, 47), (336, 55), (346, 74), (346, 164)], hx('141020')); m = f.poli([(296, 164), (296, 76), (306, 58), (320, 50), (334, 58), (344, 76), (344, 164)], hx('5c3a2c'))       # a porta
    for x in range(304, 344, 9): f.por(m & (abs(xx - x) < .8), hx('3c241c'))
    for y in (84, 134): f.por(m & (abs(yy - y) < 3), hx('4c4c58')); 
    f.disco(337, 112, 3, hx('e4c06c')); f.por(m & (xx > 319) & (xx < 321), hx('b478f0')); f.por((yy > 161) & (yy < 164) & (xx > 296) & (xx < 344), hx('b478f0'))
    f.por(yy > 164, hx('54402f')); 
    for y in range(164, 224, 10): f.ret(0, y, W, 1.2, hx('34261e'))
    f.por((yy > 164) & (ruido(9, 60, 4) > .62), hx('665040')); f.ret(0, 164, W, 2, hx('80664c')); f.por(f.disco(320, 200, 92, None, 15), hx('54306c')); f.por(f.disco(320, 200, 84, None, 12.5), hx('70448c')); f.por(f.disco(320, 200, 60, None, 8), hx('54306c'))
    for x, y in ((262, 118), (380, 118), (128, 60), (524, 60)):       # velas
        for q, c in ((30, .10), (17, .16), (9, .26)): m = f.disco(x, y - 6, q); f.a[m, :3] = (f.a[m, :3] * (1 - c) + np.array([255, 200, 110]) * c).astype(np.uint8)
        f.ret(x - 6, y + 6, 12, 2, hx('a87c3c')); f.ret(x - 2, y - 2, 4, 8, hx('f0e4c4')); f.disco(x, y - 5, 2, hx('ffb03c'), 3.4); f.disco(x, y - 4, 1, hx('fff4c0'), 2)
    for x, n in ((232, 5), (250, 3), (404, 6)):
        for k in range(n): c = hx(['8c3438', '3c5c8c', 'a87c3c', '4c7c54'][(k + x) % 4]); f.ret(x - 11 + (k * 5) % 4, 184 - k * 5, 21, 4.6, c); f.ret(x - 11 + (k * 5) % 4, 183 - k * 5, 21, 1.2, hx('f0e4c4'))
    p = Folha(); p.por(yy > 216, hx('140e18')); [p.ret(x, 0, 24, H, hx('140e18')) for x in (-4, 620)]; return f, p


def adereco(nome):
    """Coisas soltas que entram em cena: 72x56, com o chão em y=52."""
    f = Folha()
    if nome == 'mula':
        for x, k in ((20, 0), (44, 0), (25, 1), (50, 1)): f.ret(x, 34, 4, 17, hx(['4c3830', '7c6050'][k])); f.ret(x - .5, 49, 5, 3, hx('241c20'))
        m = f.disco(36, 30, 20, hx('8c7060'), 10); m |= f.poli([(48, 32), (52, 20), (60, 10), (66, 14), (58, 32)], hx('8c7060')); f.por(m & (yy > 33), hx('64493e')); m |= f.poli([(56, 8), (68, 14), (71, 20), (66, 23), (56, 18)], hx('9c8070')); f.ret(66, 18, 5, 4, hx('d4c0ac')); [f.poli([(x, 11), (x - 2, 0), (x + 4, 9)], hx('7c6050')) for x in (56, 60)]; f.disco(63, 14, 1, hx('16101a')); f.fio(16, 26, 11, 40, 1.2, hx('4c3830'))
        for x, y, w, h, c in ((22, 16, 14, 18, 'c89c58'), (36, 18, 12, 16, 'a84c3c'), (26, 8, 18, 10, '4c7c84')): f.ret(x, y, w, h, hx(c)); f.ret(x, y, w, 2, hx('f0dcb0')); f.ret(x + w / 2 - 1, y, 2, h, hx('4c3424'))
        f.risca(f.a[..., 3] > 0)
    else:
        f.ret(14, 28, 44, 5, hx('c89c64')); f.ret(14, 32, 44, 2, hx('80583a')); [f.ret(x, 33, 3, 18, hx('80583a')) for x in (18, 51)]; f.ret(28, 24, 14, 4, hx('f4ecd4')); f.ret(47, 20, 3, 8, hx('8c3438'))
        for x, s in ((3, 1), (66, -1)): f.ret(x - 1 if s > 0 else x + 1, 22, 3, 29, hx('6c4630')); f.ret(x - 1 if s > 0 else x - 7, 37, 10, 3, hx('94643c')); f.ret(x + 7 if s > 0 else x - 7, 38, 2.5, 13, hx('6c4630'))
        f.risca(f.a[..., 3] > 0)
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'lugares'); Image.fromarray(f.a[:56, :72]).save(os.path.join(d, 'x_%s.png' % nome))


GENTE = dict(
    rei=dict(r='6c1c30 a8304c d85c6c', manto='c89838 f0cc5c', cab='d8d0c4', pele=0, coroa=1, barba='d8d0c4', saia=1),
    rainha=dict(r='2c4c3c 44785c 6ca884', manto=None, cab='5c2c24', pele=0, coroa=1, saia=1),
    lavadeira=dict(r='5c6c88 8c9cb4 bcc8d4', manto=None, cab='7c4c30', pele=0, lenco='d4c8b4', saia=1, cesto=1),
    bastardo=dict(r='2c3c5c 44608c 6c8cb4', manto='4c2c34 7c4048', cab='7c4c30', pele=0, espada=1),
    mercador=dict(r='7c5c2c a88444 d0b06c', manto=None, cab='2c2024', pele=1, chapeu='8c3c34 b45c4c', barba='2c2024', mochila=1),
    aprendiz=dict(r='3c2c5c 5c4488 8468b4', manto=None, cab='b46434', pele=0, bico='3c2c5c 5c4488', saia=1, livro=1),
    diplomata=dict(r='1c4c50 2c7474 58a49c', manto=None, cab='3c3038', pele=2, pena='1c3438 2c5054', gola=1, saia=1, papel=1),
    noivo=dict(r='7c2430 b03844 dc6c6c', manto='e0c890 f8ecc4', cab='3c2820', pele=0),
    noiva=dict(r='a8b0bc dce0e4 ffffff', manto=None, cab='d4a850', pele=0, veu=1, saia=1, flores=1))
PELE = ['b87c5c e4ac84', '8c5c40 b88058', '6c4434 94644c']


def pessoa(nome):
    """Uma figura das cenas, virada para a direita: parada e dois passos. Três quadros de 72x64, pés em y=60."""
    o = GENTE[nome]; todos = []
    for q in range(3):
        f = Folha(); A, B, C = pal(o['r']); s, S = pal(PELE[o['pele']]); d = [0, 4, -4][q]; b = -(q > 0); X = 36
        if o.get('manto'): M = pal(o['manto']); f.poli([(X - 5, 31 + b), (X - 8 - abs(d) * .5, 56 + b), (X + 2, 57 + b), (X + 3, 31 + b)], M[0]); f.poli([(X - 5, 31 + b), (X - 8 - abs(d) * .5, 56 + b), (X - 5, 57 + b), (X - 1, 31 + b)], M[1])
        if o.get('mochila'): f.ret(X - 15, 27 + b, 11, 18, hx('6c4c34')); f.ret(X - 15, 27 + b, 11, 3, hx('9c7450')); f.ret(X - 16, 22 + b, 13, 6, hx('4c7c84')); f.fio(X - 13, 46 + b, X - 13, 50 + b, 1, hx('c8a060'))
        f.ret(X - 4 - d, 48, 4, 10, A); f.ret(X + 1 + d, 48, 4, 10, B); f.ret(X - 4 - d, 57, 6, 3, hx('2c1e1c')); f.ret(X + 1 + d, 57, 6, 3, hx('4c342c'))
        if o.get('saia'): f.poli([(X - 5, 42 + b), (X + 5, 42 + b), (X + 8 + abs(d) * .4, 57), (X - 8 - abs(d) * .4, 57)], B); f.poli([(X - 5, 42 + b), (X - 1, 42 + b), (X - 3, 57), (X - 8 - abs(d) * .4, 57)], A); f.poli([(X + 2, 42 + b), (X + 4, 42 + b), (X + 6, 57), (X + 3, 57)], C); f.ret(X - 8 - abs(d) * .4, 55, 16 + abs(d) * .8, 2, hx('e4c06c') if nome in ('rei', 'rainha') else A)
        f.poli([(X - 6, 29 + b), (X + 6, 29 + b), (X + 6, 46 + b), (X - 6, 46 + b)], B); f.ret(X - 6, 29 + b, 4, 17, A); f.ret(X + 3, 31 + b, 2, 12, C); f.ret(X - 6, 42 + b, 12, 2.4, hx('4c3020')); f.ret(X + 1, 42 + b, 3, 2.4, hx('f0cc5c'))
        if o.get('gola'): f.ret(X - 5, 28 + b, 11, 3, hx('f4ecd8'))
        f.fio(X - 1, 32 + b, X + 3 - d * .7, 43 + b, 2.3, A); f.disco(X + 3.5 - d * .7, 44 + b, 2, S)
        h = 20 + b; f.por(f.disco(X + 1, h, 8.6), S); f.por(f.disco(X + 1, h, 8.6) & (xx < X - 3), s); f.disco(X + 10, h + 2, 2, S)      # cabeça e nariz
        m = f.disco(X, h - 2, 9.4) & ((yy < h - 3) | (xx < X - 3)); K = hx(o['cab']); f.por(m, K); f.por(m & (yy < h - 7) & (xx < X + 3), tuple(min(255, int(k * 1.3)) for k in K))
        f.ret(X + 5, h - 1, 2, 3, hx('16121c'))
        if o.get('barba'): f.poli([(X - 1, h + 4), (X + 9, h + 4), (X + 7, h + 12), (X + 2, h + 11)], hx(o['barba'])); f.ret(X + 5, h + 5, 3, 1, hx('7c4038'))
        else: f.ret(X + 5, h + 5, 3, 1, hx('8c4c44'))
        if o.get('coroa'): f.poli([(X - 8, h - 7), (X - 9, h - 15), (X - 4, h - 11), (X, h - 17), (X + 4, h - 11), (X + 9, h - 15), (X + 8, h - 7)], hx('f0cc5c')); f.ret(X - 8, h - 8, 16, 2, hx('a87c30')); f.ret(X - 1, h - 11, 2, 2, hx('c83c4c'))
        if o.get('lenco'): f.por(f.disco(X, h - 3, 9.8) & ((yy < h - 4) | (xx < X - 4)), hx(o['lenco'])); f.poli([(X - 9, h), (X - 14, h + 7), (X - 6, h + 5)], hx(o['lenco']))
        if o.get('chapeu'): c = pal(o['chapeu']); f.disco(X + 1, h - 7, 14, c[0], 2.6); f.por(f.disco(X, h - 8, 8, None, 8) & (yy < h - 7), c[1]); f.ret(X - 8, h - 10, 16, 2, hx('f0cc5c'))
        if o.get('bico'): c = pal(o['bico']); f.disco(X + 1, h - 6, 13, c[0], 2.6); f.poli([(X - 8, h - 7), (X + 9, h - 7), (X + 2, h - 14), (X - 7, h - 20), (X - 4, h - 13)], c[1]); f.ret(X - 6, h - 9, 13, 2, hx('f0cc5c'))
        if o.get('pena'): c = pal(o['pena']); f.poli([(X - 11, h - 5), (X - 8, h - 13), (X + 5, h - 14), (X + 13, h - 6)], c[1]); f.ret(X - 10, h - 7, 22, 2, c[0]); f.poli([(X - 6, h - 10), (X - 18, h - 15), (X - 17, h - 9), (X - 7, h - 7)], hx('f4ecd8'))
        if o.get('veu'): f.poli([(X - 2, h - 11), (X - 11, h - 5), (X - 14, h + 24), (X - 5, h + 20), (X - 4, h - 2)], hx('f4f4f8')); f.poli([(X - 11, h - 5), (X - 14, h + 24), (X - 11, h + 23), (X - 8, h - 5)], hx('c4ccd8'))
        if o.get('cesto'): f.poli([(X + 3, 39 + b), (X + 19, 39 + b), (X + 16, 47 + b), (X + 6, 47 + b)], hx('b08448')); f.ret(X + 3, 38 + b, 16, 2, hx('d8b070')); [f.disco(X + x, 36 + b, 3.4, hx(c)) for x, c in ((7, 'f4f0e4'), (12, 'c0d0e0'), (16, 'f4f0e4'))]
        if o.get('livro'): f.ret(X + 3, 37 + b, 9, 8, hx('8c3438')); f.ret(X + 4, 36 + b, 8, 2, hx('f4ecd4'))
        if o.get('papel'): f.ret(X + 4, 38 + b, 10, 4, hx('f4ecd4')); f.ret(X + 8, 38 + b, 2, 4, hx('b43c44'))
        if o.get('flores'): [f.disco(X + x, y + b, 2.4, hx(c)) for x, y, c in ((7, 38, 'dc5c7c'), (11, 37, 'fcdc6c'), (9, 41, 'f4a0b4'))]; f.fio(X + 8, 42 + b, X + 6, 46 + b, .8, hx('4c8c54'))
        if o.get('espada'): f.fio(X - 3, 42 + b, X - 13, 55 + b, 1.2, hx('54484c')); f.fio(X - 1, 40 + b, X - 4, 43 + b, 1.1, hx('e4c06c'))
        f.risca(f.a[..., 3] > 0); todos.append(f.a[:64, :72])
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'lugares'); Image.fromarray(np.concatenate(todos, 1)).save(os.path.join(d, 'g_%s.png' % nome))


L = dict(salao=salao, mercado=mercado, biblioteca=biblioteca, penumbra=penumbra, cogumelos=cogumelos, coral=coral, forja=forja, neve=neve, labirinto=labirinto, deserto=deserto, templo=templo, falesia=falesia, oficina=oficina, torre=torre, campo=campo, aldeia=aldeia, estrada=estrada, fogueira=fogueira)
if __name__ == '__main__':
    for n in (sys.argv[1:] or L): f, p = L[n](); f.guarda(n); p.guarda(n + '_f')
    adereco('mula'); adereco('mesa'); [pessoa(n) for n in GENTE]
