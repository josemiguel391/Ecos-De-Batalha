#!/usr/bin/env python3
"""As criaturas grandes, no mesmo desenho dos soldados: o mesmo tamanho de ponto, contorno escuro de um ponto,
quatro ou cinco cores lisas por material, luz de cima à esquerda e cabeças grandes. Escreve imagens/colossos.png.

Cada criatura é um boneco de peças recortadas (polígonos) presas a ossos; roda-se o osso e volta-se a recortar,
por isso os pontos ficam sempre limpos. Poses: 0-1 parado, 2-5 andar, 6-9 golpe, 10 dor, 11 morto."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw

L, A, PE = 208, 160, (92, 148)
CONTORNO = (0x13, 0x16, 0x21)
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
# do risco à luz: 0 risco, 1 sombra, 2 cor, 3 luz, 4 brilho
RAMPAS = {k: [hx(c) for c in v.split()] for k, v in dict(
    azul='16294a 2c5583 3f7dab 63a5c6 9ad0de', azul2='121f3a 1f3c62 2c5583 3f7dab 63a5c6',
    crina='5a1616 9c2c1c d2512a ee8340 ffbf6a', osso='4a3a30 9a8262 d6c49a f2e8c8 fffbe8',
    pelo='2a1a18 4d3324 74502f 9a7042 c09a62', pelo2='1c1218 33221e 4d3324 74502f 9a7042',
    pele='3a1a1c 66302a 8f4a34 b36a48 d2936a', pele2='261218 452224 66302a 8f4a34 b36a48',
    gente='5a2c20 b4764e e8b88a f6d2a8 ffe8cc', couro='24161a 47291f 6e432a 95643a b98a54', pano='3e1220 741d2a a8303a cc5046 e88a6c',
    ferro='1c2230 48566a 818d9b bcc5cf eef2f8', ouro='4a2a12 8c5a1c c98f2c ecc04c fff0a0',
    pedra='20222e 41444f 666a72 8f9290 b8b8a8', pedra2='181a26 2e303c 41444f 666a72 8f9290',
    musgo='1c2e22 34522c 53773a 7a9c4a a8c466', brasa='6a1408 c2360e f4781c ffc040 fff4b0',
    quitina='1e1430 3c2450 5e3a74 8656a0 b884c8', quitina2='160f26 2a1a3c 3c2450 5e3a74 8656a0',
    jade='0e3436 1e5e58 34907a 62bc98 a6e2be', jade2='0a2428 164644 1e5e58 34907a 62bc98',
    fogo='54121c 962420 cc4426 ec7a34 ffb85a', leao='4a2a18 8a5626 c08a3a e2b45a f8dc92',
    leao2='301c16 5e3a1e 8a5626 c08a3a e2b45a', pena='39415c 7f8aa6 bcc6d8 e4eaf2 ffffff',
    pena2='262c44 565f7e 7f8aa6 bcc6d8 e4eaf2', anil='1a2450 2c449a 4370cc 78a2ea b4d0fa',
    bico='5a2c10 a8621a e09a2c f8c850 fff0a8', madeira='2a1a14 543420 7e5230 a8763f cea062',
    gelo='2a5470 5c9cc0 9cd4ea d0f2fa ffffff', preto='0c0d14 131621 20222e 33363f 52565e',
    veneno='1e4a1c 3c8a24 78cc30 b8f050 f0ffb0').items()}
NOMES = list(RAMPAS)
TAB = np.array([RAMPAS[n] for n in NOMES], np.uint8)


def curva(pts):
    """Fecha uma linha macia pelos pontos; um ponto com terceiro valor é uma quina."""
    n = len(pts); out = []
    for i in range(n):
        p0, p1, p2, p3 = (pts[(i + k) % n] for k in (-1, 0, 1, 2))
        q1, q2 = len(p1) > 2, len(p2) > 2
        t1 = (0, 0) if q1 else ((p2[0] - p0[0]) / 2, (p2[1] - p0[1]) / 2)
        t2 = (0, 0) if q2 else ((p3[0] - p1[0]) / 2, (p3[1] - p1[1]) / 2)
        for k in range(6):
            t = k / 6; a = 2 * t**3 - 3 * t * t + 1; b = t**3 - 2 * t * t + t; c = -2 * t**3 + 3 * t * t; d = t**3 - t * t
            out.append((a * p1[0] + b * t1[0] + c * p2[0] + d * t2[0], a * p1[1] + b * t1[1] + c * p2[1] + d * t2[1]))
    return out


def anda(m, dx, dy):
    o = np.zeros_like(m); h, w = m.shape
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = m[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return o


def borda(m): return (anda(m, 1, 0) | anda(m, -1, 0) | anda(m, 0, 1) | anda(m, 0, -1)) & ~m


class Osso:
    """Um sítio e um ângulo: as peças desenham-se à volta dele."""
    def __init__(s, x, y, ang=0., esp=1): s.x, s.y, s.a, s.c, s.s = x, y, ang, math.cos(math.radians(ang)), math.sin(math.radians(ang))
    def p(s, q): return (s.x + q[0] * s.c - q[1] * s.s, s.y + q[0] * s.s + q[1] * s.c) + tuple(q[2:])
    def filho(s, x, y, ang=0.): q = s.p((x, y)); return Osso(q[0], q[1], s.a + ang)


class Tela:
    def __init__(s, geral=None):
        s.ram = np.zeros((A, L), np.int16); s.tom = np.zeros((A, L), np.int16); s.tem = np.zeros((A, L), bool); s.luz = np.zeros((A, L), bool); s.g = geral or Osso(0, 0)
        yy, xx = np.mgrid[0:A, 0:L]; s.xx, s.yy = xx, yy

    def mascara(s, pts, macio=True):
        q = [s.g.p(p) for p in pts]; q = curva(q) if macio else [p[:2] for p in q]
        im = Image.new('1', (L * 4, A * 4)); ImageDraw.Draw(im).polygon([(x * 4, y * 4) for x, y in q], fill=1)
        return np.array(im)[2::4, 2::4]

    def disco(s, x, y, r, ry=None):
        x, y, *_ = s.g.p((x, y)); ry = ry or r
        return ((s.xx + .5 - x) / r)**2 + ((s.yy + .5 - y) / ry)**2 <= 1

    def fio(s, pts, r):
        m = np.zeros((A, L), bool); q = [s.g.p(p) for p in pts]
        for (x0, y0, *_), (x1, y1, *_) in zip(q, q[1:]):
            dx, dy = x1 - x0, y1 - y0; n = dx * dx + dy * dy + 1e-6; t = np.clip(((s.xx + .5 - x0) * dx + (s.yy + .5 - y0) * dy) / n, 0, 1)
            m |= (s.xx + .5 - x0 - t * dx)**2 + (s.yy + .5 - y0 - t * dy)**2 <= r * r
        return m

    def por(s, m, ramp, tom=2, sombra=(4, 3), luz=(2, 2), risco=True, cai=2, brilho=0):
        """Assenta uma peça: sombra lisa em baixo à direita, luz em cima à esquerda, risco escuro onde tapa outra."""
        r = NOMES.index(ramp)
        if risco:
            b = borda(m) & s.tem & ~s.luz; s.tom[b] = 0
        if cai:
            c = anda(m, 1, cai) & s.tem & ~m & ~s.luz; s.tom[c] = np.maximum(s.tom[c] - 1, 0)
        t = np.full((A, L), tom, np.int16)
        if sombra: t[m & ~anda(m, -sombra[0], -sombra[1])] = tom - 1
        if luz:
            k = m & ~anda(m, luz[0], luz[1]); t[k] = np.maximum(t[k], tom + 1)
            if brilho: t[m & ~anda(m, 1, 1) & anda(m, -brilho, -brilho)] = tom + 2
        s.ram[m] = r; s.tom[m] = np.clip(t[m], 0, 4); s.tem |= m; s.luz &= ~m
        return m

    def tinge(s, m, ramp=None, tom=None, soma=0, em=None, acesa=False):
        """Pinta por cima, sem contorno (olhos, riscos, pintas), só onde já há boneco."""
        m = m & (s.tem if em is None else em)
        if ramp: s.ram[m] = NOMES.index(ramp)
        s.tom[m] = np.clip((s.tom[m] if tom is None else tom) + soma, 0, 4)
        if acesa: s.luz |= m

    def ponto(s, o, x, y, ramp, tom, w=1, h=1, acesa=False):
        px, py, *_ = s.g.p(o.p((x, y))); px, py = round(px), round(py)
        m = np.zeros((A, L), bool); m[max(0, py):max(0, py + h), max(0, px):max(0, px + w)] = True
        s.ram[m] = NOMES.index(ramp); s.tom[m] = tom; s.tem |= m
        if acesa: s.luz |= m

    def pecas(s, o, pts, ramp, macio=True, **k): return s.por(s.mascara([o.p(p) for p in pts], macio), ramp, **k)

    def imagem(s):
        # deita fora pontos soltos
        viz = sum(anda(s.tem, a, b).astype(int) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b); s.tem &= viz >= 2
        im = np.zeros((A, L, 4), np.uint8); im[..., :3] = TAB[s.ram, np.clip(s.tom, 0, 4)]; im[s.tem, 3] = 255
        b = borda(s.tem); im[b] = CONTORNO + (255,)
        im[~(s.tem | b)] = 0
        return im


def dobra(a, b, l1, l2, para=1):
    """Onde fica o joelho (ou o cotovelo) entre dois pontos."""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(1e-3, math.hypot(dx, dy)); k = min(d, l1 + l2 - .5)
    b = (a[0] + dx / d * k, a[1] + dy / d * k); u = (l1 * l1 - l2 * l2 + k * k) / (2 * k); h = math.sqrt(max(0, l1 * l1 - u * u))
    return (a[0] + dx / d * u + para * dy / d * h, a[1] + dy / d * u - para * dx / d * h), b


def membro(t, a, b, r1, r2, meio=None):
    """Um braço ou perna: grosso de um lado, fino do outro, com o músculo a meio."""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(1e-3, math.hypot(dx, dy)); nx, ny = -dy / d, dx / d; meio = meio or (r1 + r2) / 2
    P = [(a[0] + nx * r1, a[1] + ny * r1), (a[0] + dx * .4 + nx * meio, a[1] + dy * .4 + ny * meio), (b[0] + nx * r2, b[1] + ny * r2),
         (b[0] - nx * r2, b[1] - ny * r2), (a[0] + dx * .4 - nx * meio, a[1] + dy * .4 - ny * meio), (a[0] - nx * r1, a[1] - ny * r1)]
    return t.mascara(P, False) | t.disco(*a, r1) | t.disco(*b, r2)


# pés de cada lado (x, levantado), corpo (sobe, inclina) por pose
PASSO = [((-8, 0), (8, 0), 0), ((-8, 0), (8, 0), 1), ((15, 0), (-13, 0), 1), ((3, 0), (0, 7), 0), ((-14, 0), (15, 0), 1), ((0, 7), (3, 0), 0),
         ((-14, 0), (6, 0), 0), ((-14, 0), (7, 0), -1), ((-15, 0), (16, 0), 5), ((-13, 0), (14, 0), 3), ((-14, 0), (3, 0), 2), ((-6, 0), (8, 6), 0)]
CORPO = [0, 1, 4, 2, 4, 2, -12, -16, 16, 9, -15, 0]


def arma_em(o, mao, ang): return Osso(mao[0], mao[1], ang)


def humano(t, pose, d):
    """O esqueleto dos três que andam de pé. d traz as medidas e as funções que vestem cada parte."""
    (xp, lp), (xl, ll), desce = PASSO[pose]; chao = PE[1]; hy = chao - d['anca'] + desce; hx0 = PE[0] + (4 if pose == 8 else 0)
    o = Osso(hx0, hy, CORPO[pose] * d.get('verga', 1)); ab = d['abre']
    pe_l = (PE[0] + 4 + xl * d['passo'], chao - d['tornozelo'] - ll); pe_p = (PE[0] - 4 + xp * d['passo'], chao - d['tornozelo'] - lp)
    omb_p = o.p(d['ombro']); omb_l = o.p(d['ombro2'])
    M = d['maos'][pose]; mp = (omb_p[0] + M[0], omb_p[1] + M[1]); ml = (omb_l[0] + M[3], omb_l[1] + M[4])
    cp, mp = dobra(omb_p, mp, *d['braco'], -1 if M[0] > -8 or M[1] > 0 else 1); cl, ml = dobra(omb_l, ml, *d['braco'], -1)
    f = d['f']
    f['braco'](t, omb_l, cl, ml, True, pose); 
    for q, longe, hh in ((pe_l, True, (hx0 + ab * .7, hy)), (pe_p, False, (hx0 - ab * .7, hy))):
        j, q2 = dobra(hh, q, *d['perna'], -1); f['perna'](t, hh, j, q2, longe)
        if longe: f['tronco'](t, o, pose)
    f['cinta'](t, o, pose)
    c = o.filho(*d['pescoco'], -CORPO[pose] * d.get('verga', 1) * .7 + d['olha'][pose]); 
    if not d.get('cabeca_atras'): f['cabeca'](t, c, pose)
    if f.get('arma') and pose != 11 or f.get('arma') and pose == 11: f['arma'](t, Osso(mp[0], mp[1], M[2]))
    f['braco'](t, omb_p, cp, mp, False, pose)


OLHA = [0, 1, 0, 2, 0, 2, -8, -10, 8, 4, -14, 0]


# ---------- o troll da neve ----------
def troll(t, pose):
    P = lambda longe: 'azul2' if longe else 'azul'

    def perna(t, a, j, b, longe):
        r = P(longe); t.por(membro(t, a, j, 10, 7.5, 10), r); t.por(membro(t, j, b, 7.5, 5.5, 8), r, cai=0, risco=False)
        o = Osso(b[0], b[1]); t.pecas(o, [(-7, -3), (4, -4), (13, 2), (17, 6), (15, 9, 1), (-8, 9, 1), (-9, 3)], r)
        for x in (6, 10, 14): t.ponto(o, x, 6, 'osso', 2 if longe else 3, 3, 3)
        u = lambda k: (j[0] + (b[0] - j[0]) * k, j[1] + (b[1] - j[1]) * k)
        t.por(membro(t, u(.35), u(.95), 8.2, 6.8), 'couro', sombra=(4, 2), luz=(1, 1), cai=1, tom=1 if longe else 2)
        for k in (.45, .75): t.tinge(t.fio([(u(k)[0] - 9, u(k)[1] + 2), (u(k)[0] + 9, u(k)[1] - 1)], .7), 'couro', 1 if longe else 3)

    def braco(t, a, j, b, longe, pose):
        r = P(longe); t.por(membro(t, a, j, 10.5, 7, 9.5), r); t.por(membro(t, j, b, 7.4, 7.5, 9.5), r, risco=False, cai=0)
        u = lambda k: (j[0] + (b[0] - j[0]) * k, j[1] + (b[1] - j[1]) * k)
        t.por(membro(t, u(.45), u(.78), 9.6, 8.8), 'couro', sombra=(4, 2), luz=(1, 1), cai=0, tom=1 if longe else 2)
        for k in (.52, .7): t.tinge(t.fio([(u(k)[0] - 9, u(k)[1]), (u(k)[0] + 9, u(k)[1])], .7), 'couro', 1 if longe else 3)
        mao = t.por(t.disco(b[0], b[1], 8.5, 8), r, sombra=(3, 3), luz=(2, 2)); 
        for x in (-2, 2, 6): t.tinge(t.fio([(b[0] + x, b[1] + 1), (b[0] + x - 1, b[1] + 7)], .6), r, 1, em=mao)
        if not longe:   # ombreira de pele com dentes
            o = Osso(a[0], a[1]); t.pecas(o, [(-15, 5, 1), (-14, -6), (-5, -13), (6, -12), (13, -4), (14, 4, 1), (9, 2, 1), (7, 8, 1), (3, 3, 1), (-1, 9, 1), (-5, 3, 1), (-9, 9, 1), (-11, 3, 1)], 'pelo', luz=(2, 2), sombra=(3, 3), brilho=6)

    def tronco(t, o, pose):
        t.pecas(o, [(-12, 5), (-18, -10), (-24, -28), (-19, -46), (-4, -54), (12, -52), (24, -42), (23, -27), (16, -12), (13, 5)], 'azul', sombra=(8, 5), luz=(3, 3), brilho=5)
        barr = t.mascara([o.p(p) for p in [(6, -46), (20, -40), (20, -26), (13, -8), (5, -2), (3, -14), (8, -28)]]); t.tinge(barr, soma=1)
        t.tinge(t.fio([o.p((6, -32)), o.p((13, -29)), o.p((21, -32))], .7), 'azul', 1); t.tinge(t.fio([o.p((11, -20)), o.p((17, -21))], .7), 'azul', 1); t.tinge(t.fio([o.p((9, -12)), o.p((15, -13))], .7), 'azul', 1)
        for x, y in ((-14, -22), (-17, -30), (-11, -33), (-13, -14), (-8, -44)): t.tinge(t.disco(*o.p((x, y)), 1.3), soma=-1)

    def cinta(t, o, pose):
        t.pecas(o, [(-15, -3), (0, 1), (15, -4), (17, 6), (16, 20, 1), (11, 15, 1), (7, 22, 1), (2, 16, 1), (-3, 22, 1), (-8, 15, 1), (-14, 19, 1), (-16, 6)], 'pelo', sombra=(6, 4), luz=(1, 1))
        t.por(t.fio([o.p((-14, -3)), o.p((0, 1)), o.p((14, -4))], 2.6), 'couro', sombra=(0, 2), luz=(0, 1), cai=1)
        c = o.p((8, 0)); t.por(t.disco(c[0], c[1], 4.6, 4.2), 'osso', sombra=(2, 1), luz=(1, 1)); k = Osso(*c); t.ponto(k, -3, -1, 'preto', 1, 2, 2); t.ponto(k, 1, -1, 'preto', 1, 2, 2); t.ponto(k, -1, 3, 'preto', 1, 2, 1)

    def cabeca(t, c, pose):
        # orelha, crista, crânio, nariz, presas
        t.pecas(c, [(-2, -12, 1), (-14, -21), (-27, -24, 1), (-19, -14), (-10, -4), (-2, -3, 1)], 'azul', sombra=(3, 3), luz=(1, 1)); t.tinge(t.mascara([c.p(p) for p in [(-5, -10, 1), (-20, -20, 1), (-9, -6, 1)]]), 'azul', 1)
        t.por(t.fio([c.p((-14, -15)), c.p((-14, -11))], 1.1), 'ouro', luz=None, sombra=None, tom=3)
        t.pecas(c, [(14, -22, 1), (17, -35, 1), (10, -31, 1), (8, -42, 1), (2, -34, 1), (-4, -43, 1), (-6, -33, 1), (-15, -37, 1), (-12, -27, 1), (-21, -26, 1), (-14, -19, 1), (-10, -12, 1), (4, -16, 1)], 'crina', macio=False, sombra=(3, 3), luz=(2, 1), brilho=4)
        t.pecas(c, [(-10, -2), (-11, -14), (-5, -23), (7, -25), (17, -21), (22, -14), (22, -4), (20, 7), (13, 13), (1, 12), (-8, 6)], 'azul', sombra=(5, 5), luz=(3, 3), brilho=4)
        t.pecas(c, [(4, 3), (13, 1), (22, 0), (25, 4), (23, 11), (14, 15), (3, 12)], 'azul', sombra=(3, 3), luz=(1, 1), risco=False)            # queixo
        t.tinge(t.fio([c.p((6, 3)), c.p((14, 4)), c.p((23, 2))], .8), 'azul', 0)
        t.pecas(c, [(15, -16), (22, -14), (30, -6), (35, 3), (33, 8), (28, 7), (24, 1), (17, -3)], 'azul', sombra=(3, 2), luz=(2, 2), brilho=3)      # nariz
        t.tinge(t.disco(*c.p((30, 6)), 1.2), 'azul', 0)
        for x, y in ((-3, -10), (-6, -4), (0, -4), (3, 8), (-2, 4)): t.tinge(t.disco(*c.p((x, y)), 1.1), soma=-1)
        t.pecas(c, [(7, 8, 1), (13, 9, 1), (18, 3), (20, -8, 1), (13, -2), (8, 2)], 'osso', sombra=(2, 2), luz=(1, 1))
        t.tinge(t.mascara([c.p(p) for p in [(5, -15, 1), (20, -11, 1), (19, -6, 1), (7, -8, 1)]], False), 'azul', 0)
        if pose == 11: t.ponto(c, 10, -10, 'azul', 1, 6, 1)
        else: t.ponto(c, 11, -11, 'ouro', 4, 5, 3, True); t.ponto(c, 14, -11, 'pano', 1, 2, 3, True)
        t.tinge(t.fio([c.p((4, -17)), c.p((19, -12))], 1.2), 'crina', 2)

    def arma(t, o):
        t.pecas(o, [(-14, -2.5, 1), (10, -3), (30, -7), (46, -10), (53, -5), (53, 5), (46, 10), (30, 7), (10, 3), (-14, 2.5, 1)], 'madeira', sombra=(3, 4), luz=(2, 2), brilho=5)
        for a, b in (((16, -1), (30, -2)), ((26, 3), (40, 4)), ((36, -4), (48, -4))): t.tinge(t.fio([o.p(a), o.p(b)], .6), 'madeira', 1)
        t.por(t.mascara([o.p(p) for p in [(29, -7.5), (33, -8.2), (33, 8.2), (29, 7.5)]], False), 'ferro', sombra=(2, 3), luz=(1, 1))
        for x, y, u, v in ((38, -8, 36, -17), (48, -8, 52, -16), (40, 8, 38, 17), (50, 7, 56, 14), (52, 0, 62, 0)): t.pecas(o, [(x - 3, y, 1), (u, v, 1), (x + 3, y, 1)] if abs(y) > 1 else [(x, -3, 1), (u, v, 1), (x, 3, 1)], 'gelo', macio=False, sombra=(1, 1), luz=(1, 1))

    #        mão perto x,y  arma  mão longe x,y
    M = [(-3, 45, 164, 13, 40), (-3, 46, 163, 13, 41), (6, 44, 166, 2, 42), (0, 45, 164, 10, 40), (-9, 43, 160, 18, 36), (-4, 44, 163, 10, 40),
         (-20, -10, -128, 26, 20), (-12, -26, -140, 26, 8), (32, 26, 28, 26, 28), (24, 34, 40, 22, 32), (-14, 34, -120, 22, -10), (0, 44, 80, 20, 34)]
    humano(t, pose, dict(anca=40, tornozelo=9, abre=10, passo=1, perna=(17, 16), braco=(25, 24), ombro=(-6, -38), ombro2=(14, -40), pescoco=(17, -42), maos=M, olha=OLHA,
                         f=dict(perna=perna, braco=braco, tronco=tronco, cinta=cinta, cabeca=cabeca, arma=arma)))


def bloco(t, a, b, w1, w2, q=4, s1=0, s2=0):
    """Um calhau talhado, de um ponto ao outro."""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(1e-3, math.hypot(dx, dy)); o = Osso(a[0], a[1], math.degrees(math.atan2(dy, dx)))
    return t.mascara([o.p(p) for p in [(-s1, -w1 + q), (-s1 + q, -w1), (d + s2 - q, -w2), (d + s2, -w2 + q), (d + s2, w2 - q), (d + s2 - q, w2), (-s1 + q, w1), (-s1, w1 - q)]], False)


# ---------- o golem da forja ----------
def golem(t, pose):
    P = lambda longe: 'pedra2' if longe else 'pedra'
    aceso = pose != 11

    def fenda(pts, r=.8):
        m = t.fio(pts, r)
        if aceso: t.tinge(m, 'brasa', 2, acesa=True); t.tinge(t.fio(pts[:1] + pts[1:], r * .4), 'brasa', 3, acesa=True)
        else: t.tinge(m, 'preto', 1)

    def racha(o, *pts):
        t.tinge(t.fio([o.p(p) for p in pts], .55), tom=0)

    def perna(t, a, j, b, longe):
        r = P(longe); t.por(bloco(t, a, j, 10, 9, 3, 4, 2), r, sombra=(5, 3)); m = bloco(t, j, (b[0], b[1] + 2), 9.5, 13, 4, 3, 2); t.por(m, r, sombra=(5, 3), luz=(2, 2), brilho=5)
        fenda([(j[0] - 6, j[1] + 1), (j[0] + 6, j[1])])
        o = Osso(b[0], b[1]); t.pecas(o, [(-12, 0), (-9, -4), (10, -4), (17, 1), (18, 8), (-13, 8)], r, macio=False, sombra=(5, 3)); racha(o, (5, 2), (5, 8)); racha(o, (11, 2), (11, 8))

    def braco(t, a, j, b, longe, pose):
        r = P(longe); t.por(bloco(t, a, j, 9, 8, 3, 2, 2), r, sombra=(5, 3)); fenda([(j[0] - 5, j[1] - 1), (j[0] + 6, j[1] + 1)])
        m = bloco(t, j, b, 10, 15, 5, 3, 2); t.por(m, r, sombra=(6, 4), luz=(2, 2), brilho=6)
        o = Osso(j[0], j[1], math.degrees(math.atan2(b[1] - j[1], b[0] - j[0]))); d = math.hypot(b[0] - j[0], b[1] - j[1])
        racha(o, (d * .3, -9), (d * .45, -2), (d * .8, -3)); racha(o, (d * .45, -2), (d * .55, 8))
        k = o.filho(d + 5, 0); t.pecas(k, [(-6, -13), (6, -13), (12, -8), (13, 7), (7, 13), (-6, 13)], r, macio=False, sombra=(4, 4), luz=(2, 2), brilho=5)
        for y in (-6, 0, 6): racha(k, (3, y), (12, y))
        if not longe:
            o = Osso(a[0], a[1])
            for q in ([(-12, -10), (-19, -30), (-14, -29), (-4, -12)], [(-5, -12), (-5, -36), (0, -33), (5, -12)]): t.pecas(o, q, 'pedra', macio=False, sombra=(3, 1), luz=(2, 1))
            t.pecas(o, [(-17, 6), (-18, -6), (-11, -15), (5, -17), (15, -9), (17, 5), (9, 11), (-9, 12)], 'pedra', macio=False, sombra=(6, 5), luz=(3, 3), brilho=6)
            t.pecas(o, [(-18, -4, 1), (-12, -16, 1), (5, -18, 1), (14, -10, 1), (10, -5, 1), (7, -9, 1), (3, -4, 1), (-1, -10, 1), (-5, -3, 1), (-9, -9, 1), (-13, -1, 1)], 'musgo', macio=False, sombra=(2, 2), luz=(1, 1), cai=1)
            racha(o, (2, 0), (5, 5), (3, 10))

    def tronco(t, o, pose):
        t.pecas(o, [(-14, 6), (-25, -10), (-30, -32), (-22, -50), (-4, -58), (18, -55), (30, -42), (29, -22), (20, -4), (13, 6)], 'pedra', macio=False, sombra=(9, 6), luz=(3, 3), brilho=7)
        t.tinge(t.mascara([o.p(p) for p in [(-4, -58), (18, -55), (10, -44), (-8, -46)]], False), soma=1); t.tinge(t.mascara([o.p(p) for p in [(20, -4), (29, -22), (22, -14), (10, 0)]], False), soma=-1)
        racha(o, (-8, -46), (10, -44), (18, -55)); racha(o, (-8, -46), (-12, -30), (-24, -20)); racha(o, (24, -34), (29, -30)); racha(o, (-4, -8), (4, -2))
        # a fornalha no peito
        q = [(3, -22), (6, -33), (16, -36), (25, -31), (26, -20), (18, -12), (8, -13)]; t.pecas(o, q, 'ferro', macio=False, sombra=(2, 2), luz=(1, 1), tom=1)
        d = [(6, -22), (8, -31), (16, -33), (23, -29), (23, -21), (17, -15), (10, -16)]; m = t.mascara([o.p(p) for p in d], False)
        if aceso: t.tinge(m, 'brasa', 2, acesa=True); c = o.p((15, -23)); t.tinge(t.disco(c[0], c[1], 6, 6), 'brasa', 3, acesa=True); t.tinge(t.disco(c[0], c[1] + 1, 3, 3), 'brasa', 4, acesa=True)
        else: t.tinge(m, 'preto', 2)
        for x in (11, 15.5, 20): t.tinge(t.fio([o.p((x, -33)), o.p((x, -14))], .8), 'ferro', 0)
        fenda([o.p((3, -14)), o.p((-4, -10)), o.p((-7, -2))]); fenda([o.p((5, -34)), o.p((-1, -40))])

    def cinta(t, o, pose):
        t.pecas(o, [(-15, -3), (14, -4), (16, 6), (8, 11), (-8, 11), (-16, 6)], 'pedra', macio=False, sombra=(6, 4), luz=(2, 2)); fenda([o.p((-13, -3)), o.p((13, -4))], .9)

    def cabeca(t, c, pose):
        t.pecas(c, [(-13, 6), (-14, -10), (-7, -17), (12, -17), (20, -10), (21, 4), (15, 11), (-6, 11)], 'pedra', macio=False, sombra=(5, 4), luz=(2, 2), brilho=5)
        t.pecas(c, [(-3, 2), (22, 1), (22, 7), (15, 12), (0, 12)], 'pedra', macio=False, sombra=(4, 3), luz=(1, 1), cai=1)
        t.tinge(t.mascara([c.p(p) for p in [(2, -8), (22, -8), (21, -1), (3, -1)]], False), 'preto', 1)
        if aceso:
            for x in (6, 14): t.ponto(c, x, -6, 'brasa', 3, 5, 3, True); t.ponto(c, x + 1, -5, 'brasa', 4, 3, 1, True)
            for x in (5, 9, 13, 17): t.ponto(c, x, 5, 'brasa', 2, 2, 3, True)
        t.pecas(c, [(-12, -9), (-6, -18), (13, -18), (25, -10), (24, -6), (4, -8)], 'pedra', macio=False, sombra=(3, 2), luz=(1, 2), brilho=4)
        t.pecas(c, [(-13, -10, 1), (-7, -19, 1), (9, -19, 1), (11, -14, 1), (6, -15, 1), (3, -11, 1), (-1, -15, 1), (-5, -10, 1), (-8, -13, 1)], 'musgo', macio=False, sombra=(2, 1), luz=(1, 1), cai=1)

    M = [(-6, 44, 0, 14, 40), (-6, 45, 0, 14, 41), (8, 42, 0, 0, 42), (0, 44, 0, 10, 40), (-14, 41, 0, 20, 36), (-4, 43, 0, 12, 40),
         (-10, -20, 0, 14, -18), (0, -32, 0, 16, -30), (36, 26, 0, 32, 28), (26, 34, 0, 24, 34), (-16, 32, 0, 24, 6), (-4, 40, 0, 24, 26)]
    humano(t, pose, dict(anca=38, tornozelo=8, abre=9, passo=.95, perna=(17, 16), braco=(21, 24), ombro=(-16, -42), ombro2=(20, -44), pescoco=(11, -56), maos=M, olha=OLHA, verga=.8,
                         f=dict(perna=perna, braco=braco, tronco=tronco, cinta=cinta, cabeca=cabeca)))


# ---------- o minotauro ----------
def minotauro(t, pose):
    P = lambda longe: 'pele2' if longe else 'pele'

    def perna(t, a, j, b, longe):
        r = 'pelo2' if longe else 'pelo'; tz = (b[0] - 7, b[1] - 9)
        t.por(membro(t, a, j, 12, 8, 12.5), r, sombra=(5, 4), luz=(2, 2)); t.por(membro(t, j, tz, 8, 5.5, 7), r, cai=0, risco=False); t.por(membro(t, tz, b, 5.5, 5, 5), r, cai=0, risco=False)
        o = Osso(j[0], j[1]); t.pecas(o, [(-9, -2, 1), (7, -3, 1), (8, 4, 1), (4, 3, 1), (2, 9, 1), (-2, 4, 1), (-5, 9, 1), (-9, 4, 1)], r, sombra=(3, 2), luz=(1, 1), risco=False, cai=1)
        o = Osso(b[0], b[1]); t.pecas(o, [(-7, 0, 1), (5, -1, 1), (11, 9, 1), (-9, 9, 1)], 'preto', macio=False, tom=1 if longe else 2, sombra=(3, 2), luz=(1, 1)); t.tinge(t.fio([o.p((3, 2)), o.p((5, 8))], .5), 'preto', 0)

    def braco(t, a, j, b, longe, pose):
        r = P(longe); t.por(membro(t, a, j, 11, 7.5, 10.5), r, sombra=(5, 4)); t.por(membro(t, j, b, 7.8, 6.8, 9.6), r, risco=False, cai=0)
        u = lambda k: (j[0] + (b[0] - j[0]) * k, j[1] + (b[1] - j[1]) * k)
        t.por(bloco(t, u(.4), u(.78), 9, 8, 1), 'ouro', sombra=(4, 3), luz=(2, 1), cai=1, tom=1 if longe else 2)
        for k in (.45, .74): t.tinge(t.fio([(u(k)[0] - 8, u(k)[1]), (u(k)[0] + 8, u(k)[1])], .6), 'ouro', 0 if longe else 1)
        mao = t.por(t.disco(b[0], b[1], 8, 7.5), r, sombra=(3, 3), luz=(2, 2))
        for x in (-2, 2, 5): t.tinge(t.fio([(b[0] + x, b[1] + 1), (b[0] + x - 1, b[1] + 6)], .6), r, 1, em=mao)
        if not longe:
            o = Osso(a[0], a[1])
            for q in ([(-11, -9), (-15, -23), (-4, -12)], [(-3, -12), (0, -27), (6, -12)], [(7, -10), (15, -21), (13, -5)]): t.pecas(o, q, 'osso', macio=False, sombra=(2, 1), luz=(1, 1))
            t.pecas(o, [(-15, 6, 1), (-15, -5), (-8, -13), (5, -13), (14, -6), (15, 6, 1)], 'ferro', sombra=(5, 4), luz=(2, 2), brilho=5); t.pecas(o, [(-15, 3, 1), (15, 3, 1), (14, 9, 1), (-14, 9, 1)], 'ouro', macio=False, sombra=(3, 2), luz=(0, 1), cai=1)
            for x in (-9, 0, 9): t.ponto(o, x, 5, 'ouro', 4, 2, 2)

    def tronco(t, o, pose):
        t.pecas(o, [(-11, 5), (-16, -12), (-25, -30), (-19, -48), (-3, -55), (14, -52), (25, -42), (25, -27), (16, -12), (12, 5)], 'pele', sombra=(8, 5), luz=(3, 3), brilho=5)
        t.tinge(t.fio([o.p((4, -27)), o.p((14, -23)), o.p((24, -29))], .8), 'pele', 0); t.tinge(t.fio([o.p((14, -23)), o.p((13, -4))], .6), 'pele', 1)
        for y in (-16, -9): t.tinge(t.fio([o.p((6, y)), o.p((19, y - 1))], .6), 'pele', 1)
        t.por(t.fio([o.p((-16, -42)), o.p((2, -24)), o.p((16, -6))], 2.4), 'couro', sombra=(1, 1), luz=(1, 1), cai=1)

    def cinta(t, o, pose):
        t.pecas(o, [(2, 2, 1), (15, 0, 1), (18, 24, 1), (11, 28, 1), (4, 24, 1)], 'pano', macio=False, sombra=(4, 2), luz=(2, 1)); t.tinge(t.fio([o.p((4, 21)), o.p((11, 25)), o.p((18, 21))], .9), 'ouro', 3)
        t.por(t.fio([o.p((-13, -2)), o.p((0, 2)), o.p((13, -3))], 3.4), 'couro', sombra=(0, 2), luz=(0, 1), cai=2); c = o.p((9, 0)); t.por(t.disco(c[0], c[1], 5, 4.6), 'ouro', sombra=(2, 2), luz=(1, 1), brilho=3)

    def cabeca(t, c, pose):
        t.pecas(c, [(9, -14, 1), (20, -22), (24, -34), (19, -46, 1), (15, -35), (10, -27), (2, -21, 1)], 'osso', tom=1, sombra=(3, 2), luz=(1, 1))
        # juba
        t.pecas(c, [(-4, -22), (-17, -17), (-24, -4, 1), (-20, -4, 1), (-25, 8, 1), (-19, 7, 1), (-20, 19, 1), (-13, 14, 1), (-9, 24, 1), (-4, 16, 1), (2, 23, 1), (5, 14, 1), (12, 17, 1), (12, 4)], 'pelo', sombra=(6, 5), luz=(3, 3), brilho=5)
        for a, b in (((-16, -8), (-19, 1)), ((-10, -2), (-13, 9)), ((-4, 6), (-6, 15))): t.tinge(t.fio([c.p(a), c.p(b)], .7), 'pelo', 1)
        t.pecas(c, [(-9, 4), (-10, -10), (-3, -20), (9, -21), (18, -14), (29, -6), (36, 1), (36, 10), (29, 14), (17, 12), (6, 13), (-4, 11)], 'pele', sombra=(5, 5), luz=(3, 3), brilho=5)
        t.pecas(c, [(23, -6), (31, -5), (38, 2), (37, 11), (30, 15), (22, 12), (20, 3)], 'pele', tom=3, sombra=(3, 4), luz=(1, 1), risco=False)
        t.tinge(t.disco(*c.p((33, 3)), 2.2, 1.6), 'pele', 0); t.tinge(t.fio([c.p((21, 10)), c.p((28, 11)), c.p((36, 9))], .7), 'pele', 0)
        t.por(t.fio([c.p((36, 5)), c.p((40, 9)), c.p((38, 14)), c.p((34, 13))], 1.2), 'ouro', tom=3, sombra=None, luz=None, risco=False)
        t.pecas(c, [(-4, -10, 1), (-14, -13), (-22, -8, 1), (-14, -4), (-5, -4, 1)], 'pele', sombra=(2, 2), luz=(1, 1)); t.tinge(t.fio([c.p((-8, -7)), c.p((-16, -9))], .8), 'pele', 0)
        t.tinge(t.mascara([c.p(p) for p in [(5, -13, 1), (18, -8, 1), (17, -3, 1), (7, -6, 1)]], False), 'pele', 0)
        if pose == 11: t.ponto(c, 9, -8, 'pele', 1, 6, 1)
        else: t.ponto(c, 10, -9, 'ouro', 4, 5, 3, True); t.ponto(c, 13, -9, 'pano', 1, 2, 3, True)
        t.pecas(c, [(-7, -14, 1), (-8, -22), (4, -25), (13, -19, 1), (11, -13, 1), (8, -16, 1), (5, -10, 1), (2, -15, 1), (-2, -9, 1), (-4, -14, 1)], 'pelo', sombra=(3, 2), luz=(2, 2), brilho=3)
        t.pecas(c, [(-9, -14, 1), (-19, -20), (-23, -33), (-14, -49, 1), (-14, -35), (-9, -27), (1, -20, 1)], 'osso', sombra=(3, 3), luz=(2, 2), brilho=4)
        t.tinge(t.fio([c.p((-14, -18)), c.p((-7, -26))], .7), 'osso', 1); t.tinge(t.fio([c.p((-19, -24)), c.p((-11, -30))], .7), 'osso', 1)

    def arma(t, o):
        t.por(bloco(t, o.p((-20, 0)), o.p((50, 0)), 2.6, 2.6, 1), 'madeira', sombra=(1, 2), luz=(1, 1))
        for k in (1, -1):
            t.pecas(o, [(33, 3 * k, 1), (28, 14 * k, 1), (24, 22 * k, 1), (36, 25 * k), (50, 22 * k, 1), (46, 13 * k, 1), (42, 3 * k, 1)], 'ferro', sombra=(3, 3), luz=(2, 2))
            t.tinge(t.fio([o.p((25, 21 * k)), o.p((37, 24 * k)), o.p((49, 21 * k))], 1), 'ferro', 4)
        t.por(bloco(t, o.p((31, 0)), o.p((44, 0)), 4.6, 4.6, 1), 'ouro', sombra=(2, 2), luz=(1, 1)); t.pecas(o, [(49, -3, 1), (60, 0, 1), (49, 3, 1)], 'ferro', macio=False, sombra=(1, 1), luz=(1, 1)); t.por(t.disco(*o.p((-20, 0)), 3.4), 'ouro', sombra=(1, 1), luz=(1, 1))

    M = [(4, 42, 24, 15, 38), (4, 43, 25, 15, 39), (10, 41, 20, 2, 42), (5, 42, 24, 12, 40), (-3, 42, 27, 18, 36), (2, 42, 25, 12, 40),
         (-18, -8, -128, 26, 18), (-10, -24, -140, 26, 6), (33, 24, 22, 28, 26), (25, 32, 34, 24, 32), (-14, 34, -112, 22, -10), (6, 42, 70, 20, 34)]
    humano(t, pose, dict(anca=42, tornozelo=9, abre=7, passo=1, perna=(20, 15), braco=(24, 22), ombro=(-8, -40), ombro2=(16, -42), pescoco=(13, -48), maos=M, olha=OLHA, verga=.9,
                         f=dict(perna=perna, braco=braco, tronco=tronco, cinta=cinta, cabeca=cabeca, arma=arma)))


# ---------- o escorpião da areia ----------
def escorpiao(t, pose):
    CH = PE[1]; anda_ = pose in (2, 3, 4, 5); baixo = [0, 1, 0, -1, 0, -1, -3, -5, 3, 2, 3, 12][pose]; av = [0, 0, 0, 0, 0, 0, -5, -8, 7, 4, -7, 0][pose]
    X = lambda x: x + av - 2
    Y = lambda y: y + baixo + 16

    def pata(i, longe):
        bx = X(61 + i * 12); by = Y(108 if not longe else 102); f = (i + (1 if longe else 0)) % 2
        dx, up = 0, 0
        if anda_: k = (pose - 2 + 2 * f) % 4; dx = [7, 0, -7, 0][k]; up = [0, 0, 0, 7][k]
        ab = [-26, -11, 8, 22][i] * (1.05 if longe else 1); pe = (bx + ab + dx, CH - 1 - up - (5 if longe else 0)); 
        if pose == 11: pe = (bx + ab * 1.2, CH - (14 if longe else 2))
        jo = (bx + ab * .62 + dx * .4, by - 14 - (4 if longe else 0) + (8 if pose == 11 else 0)); r = 'quitina2' if longe else 'quitina'
        t.por(membro(t, (bx, by), jo, 5, 4.4), r, sombra=(2, 2), luz=(1, 1)); m = t.mascara([(jo[0] - 4.6, jo[1] - 1), (jo[0] + 4.6, jo[1] - 1), (pe[0] + 1.4, pe[1] + 1), (pe[0] - 1.4, pe[1] + 1)], False)
        t.por(m, r, sombra=(2, 0), luz=(1, 0)); t.por(t.disco(jo[0], jo[1], 4), 'ouro', sombra=(2, 2), luz=(1, 1), tom=1 if longe else 2)

    def pinca(longe):
        ab = [5, 6, 5, 5, 5, 5, 15, 18, 2, 4, 12, 3][pose]; M = {6: (2, -16), 7: (-2, -22), 8: (14, 2), 9: (8, 0), 10: (-4, -10), 11: (2, 18)}.get(pose, (0, [0, 1, 0, -1, 0, -1][pose % 6]))
        r = 'quitina2' if longe else 'quitina'; a = (X(116), Y(104 if not longe else 96)); b = (X(140) + M[0] * .5, Y(112 if not longe else 92) + M[1] * .3); c = (X(149) + M[0], Y(101 if not longe else 80) + M[1])
        if longe: c = (c[0] - 5, c[1])
        t.por(membro(t, a, b, 6, 5.5), r, sombra=(3, 2), luz=(1, 1)); t.por(membro(t, b, c, 5.5, 6), r, sombra=(3, 2), luz=(1, 1)); o = Osso(c[0], c[1], -18 if not longe else -24)
        k = o.filho(12, 5, ab); t.pecas(k, [(-6, -3), (6, -4), (17, -5), (26, -3, 1), (17, 5), (4, 8), (-6, 6)], 'fogo', sombra=(3, 3), luz=(1, 1), tom=1 if longe else 2)
        for x in (8, 13, 18): t.ponto(k, x, -5, 'osso', 2 if longe else 3, 2, 3)
        k = o.filho(2, -1, -ab * .6); t.pecas(k, [(-8, 4), (-8, -8), (3, -16), (18, -15), (32, -7), (37, 1, 1), (26, 0), (16, 0), (8, 6), (-2, 9)], 'fogo', sombra=(4, 4), luz=(2, 2), brilho=5, tom=1 if longe else 2)
        for x in (-1, 6, 12): t.tinge(t.disco(*k.p((x, -7 + abs(x - 6) * .2)), 1.2), soma=-1)
        for x in (15, 21, 27): t.ponto(k, x, -1, 'osso', 2 if longe else 3, 2, 3)

    # cauda
    def cauda():
        i0, k = {6: (-132, 27), 7: (-146, 27), 8: (-50, 11), 9: (-88, 22), 10: (-128, 34), 11: (178, 5)}.get(pose, (-122 + [0, 2, 0, 1, 0, 1][pose % 6], 25)); x, y = X(40), Y(96) - 2; an = i0; T = []
        for q in range(6): T.append((x, y, 10.5 - q * .7, an)); x += math.cos(math.radians(an)) * 14.5; y += math.sin(math.radians(an)) * 14.5; an += k
        for q, (a, b, rr, g) in enumerate(T):
            o = Osso(a, b, g); t.pecas(o, [(-8, -rr + 2), (0, -rr), (9, -rr + 1), (11, 0), (9, rr - 1), (0, rr), (-8, rr - 2)], 'quitina', sombra=(4, 3), luz=(2, 2), brilho=4)
            t.tinge(t.fio([o.p((7, -rr + 2)), o.p((9, 0)), o.p((7, rr - 2))], .9), 'ouro', 2)
        o = Osso(x, y, an - k * .3); t.pecas(o, [(-6, -6), (3, -10), (12, -7), (16, 0), (12, 8), (2, 9), (-6, 5)], 'fogo', sombra=(4, 3), luz=(2, 2), brilho=4)
        t.pecas(o, [(11, -6, 1), (22, -5), (31, 5), (33, 14, 1), (24, 9), (12, 7, 1)], 'osso', sombra=(2, 2), luz=(1, 1)); q = o.p((33, 15)); 
        if pose != 11: t.ponto(Osso(q[0], q[1]), -1, 0, 'veneno', 3, 3, 3, True); t.ponto(Osso(q[0], q[1]), 0, 4, 'veneno', 2, 1, 2, True)

    for i in range(4): pata(i, True)
    pinca(True)
    for x, w, h in ((46, 15, 13), (56, 17, 16), (68, 18, 18), (80, 18, 19)):
        o = Osso(X(x), Y(100)); t.pecas(o, [(-w, 4), (-w + 3, -h * .7), (0, -h), (w - 2, -h * .75), (w, 2), (w - 4, h * .62), (-w + 4, h * .62)], 'quitina', sombra=(4, 7), luz=(2, 2), brilho=6)
        t.tinge(t.fio([o.p((w - 5, -h * .7)), o.p((w - 2, 0)), o.p((w - 6, h * .5))], 1), 'ouro', 2)
        for a, b in ((-3, -h * .45), (2, 0), (-5, 4)): t.tinge(t.disco(*o.p((a, b)), 1.2), soma=-1)
    cauda()
    o = Osso(X(103), Y(100)); t.pecas(o, [(-20, 6), (-19, -12), (-6, -22), (10, -19), (21, -8), (22, 4), (14, 13), (-10, 13)], 'quitina', sombra=(6, 7), luz=(3, 3), brilho=7)
    t.pecas(o, [(-14, -12), (-6, -20), (7, -17), (3, -8), (-9, -6)], 'ouro', sombra=(3, 3), luz=(1, 1), cai=1); c = o.p((-4, -13)); t.por(t.disco(c[0], c[1], 3.6), 'anil', sombra=(1, 1), luz=(1, 1), brilho=2, cai=0)
    for x, y, w in ((9, -10, 4), (15, -6, 3), (10, -4, 2), (5, -9, 2)):
        t.ponto(o, x - 1, y - 1, 'preto', 1, w + 2, 5 if w > 2 else 4)
        if pose != 11: t.ponto(o, x, y, 'veneno', 3, w, 3 if w > 2 else 2, True)
    t.pecas(o, [(14, 5, 1), (23, 3), (28, 9), (22, 14, 1), (21, 9)], 'osso', sombra=(2, 1), luz=(1, 1))
    for i in range(4): pata(i, False)
    pinca(False)


# ---------- os de quatro patas ----------
QP = [(0, 0, 0, 0), (0, 0, 0, 0), (12, -10, -10, 12), (2, 2, 0, 0), (-10, 12, 12, -10), (0, 0, 2, 2)]           # frente perto, frente longe, trás perto, trás longe
QL = [(0, 0, 0, 0), (0, 0, 0, 0), (0, 0, 0, 0), (0, 8, 8, 0), (0, 0, 0, 0), (8, 0, 0, 8)]


def quatro(t, pose, d):
    CH = PE[1]; f = d['f']; ang = [0, 0, 1, 0, -1, 0, -14, -20, 9, 5, -8, 0][pose]; by = [0, 1, 1, 0, 1, 0, 0, -1, 4, 2, 2, d['cai']][pose]; bx = [0, 0, 0, 0, 0, 0, -4, -4, 8, 5, -5, 0][pose]
    o = Osso(d['x'] + bx, d['y'] + by, ang); p = QP[pose] if pose < 6 else {6: (12, 4, 0, 0), 7: (20, 10, 0, 0), 8: (20, 12, -8, -4), 9: (14, 8, -5, -2), 10: (-6, 0, -4, 2), 11: (24, 30, -12, -4)}[pose]
    l = QL[pose] if pose < 6 else {6: (12, 4, 0, 0), 7: (34, 24, 0, 0), 8: (0, 0, 0, 0), 9: (0, 0, 0, 0), 10: (0, 5, 0, 0), 11: (0, 0, 0, 0)}[pose]
    fr = o.p(d['ombro']); tr = o.p(d['anca'])
    f['rabo'](t, o, pose)
    if 'asa' in f: f['asa'](t, o, pose, True)
    f['tras'](t, (tr[0] + 8, tr[1]), (d['x'] + d['anca'][0] + 11 + p[3], CH - l[3] - 2), True, pose); f['frente'](t, (fr[0] + 8, fr[1]), (d['x'] + d['ombro'][0] + 14 + p[1], CH - l[1] - 2), True, pose)
    f['corpo'](t, o, pose)
    f['tras'](t, tr, (d['x'] + d['anca'][0] + 2 + p[2], CH - l[2]), False, pose)
    c = o.filho(*d['pescoco'], -ang * .8 + [0, 1, 0, 1, 0, 1, -6, -8, 6, 3, -10, 14][pose]); 
    if d.get('frente_antes'): f['frente'](t, fr, (d['x'] + d['ombro'][0] + 3 + p[0], CH - l[0]), False, pose)
    f['cabeca'](t, c, pose)
    if not d.get('frente_antes'): f['frente'](t, fr, (d['x'] + d['ombro'][0] + 3 + p[0], CH - l[0]), False, pose)
    if 'asa' in f: f['asa'](t, o, pose, False)


def pata_felina(t, b, r, longe, garra='ouro', w=1.):
    o = Osso(b[0], b[1]); m = t.pecas(o, [(-7 * w, 1, 1), (-7 * w, -6), (0, -10), (8 * w, -8), (14 * w, -3), (14 * w, 1, 1)], r, sombra=(3, 2), luz=(1, 1), risco=False, cai=0)
    for x in (3, 8, 12): t.ponto(o, x * w - 1, -2, garra, 1 if longe else 3, 3, 3)
    for x in (2, 7): t.tinge(t.fio([o.p((x * w, -6)), o.p((x * w + 1, -2))], .5), r, 1, em=m)


# ---------- o leão de jade ----------
def leao(t, pose):
    P = lambda longe: 'jade2' if longe else 'jade'

    def pulseira(a, b, longe, w):
        t.por(bloco(t, a, b, w, w, 1), 'ouro', sombra=(3, 1), luz=(1, 1), cai=1, tom=1 if longe else 2)

    def frente(t, a, b, longe, pose):
        r = P(longe); pu = (b[0] - 1, b[1] - 8); j, pu2 = dobra(a, pu, 19, 18, -1); t.por(membro(t, a, j, 13, 9, 12), r, sombra=(5, 4), luz=(2, 2)); t.por(membro(t, j, pu, 9, 8, 8.5), r, risco=False, cai=0)
        k = lambda q: (j[0] + (pu[0] - j[0]) * q, j[1] + (pu[1] - j[1]) * q); pulseira(k(.55), k(.85), longe, 9.5); pata_felina(t, b, r, longe, w=1.15)
        if not longe: t.tinge(t.fio([(a[0] - 5, a[1] - 3), (a[0] - 1, a[1] - 7), (a[0] + 5, a[1] - 4), (a[0] + 4, a[1] + 2), (a[0], a[1] + 1)], .8), r, 1)

    def tras(t, a, b, longe, pose):
        r = P(longe); cal = (b[0] - 8, b[1] - 15); j, _ = dobra(a, cal, 17, 16, -1); j = (max(j[0], a[0] + 4), j[1])
        t.por(membro(t, a, j, 15, 9, 14), r, sombra=(5, 5), luz=(2, 2), brilho=5); t.por(membro(t, j, cal, 9, 6.5, 8), r, risco=False, cai=0); t.por(membro(t, cal, (b[0], b[1] - 7), 6.5, 7), r, risco=False, cai=0)
        pulseira((cal[0] + 1, cal[1] + 1), (cal[0] + 5, cal[1] + 6), longe, 8); pata_felina(t, b, r, longe, w=1.1)
        if not longe: t.tinge(t.fio([(a[0] - 5, a[1] + 1), (a[0] - 3, a[1] - 5), (a[0] + 4, a[1] - 5), (a[0] + 6, a[1] + 1), (a[0] + 1, a[1] + 3)], .8), r, 1)

    def corpo(t, o, pose):
        t.pecas(o, [(-36, 6), (-38, -8), (-30, -19), (-10, -20), (10, -25), (28, -22), (34, -4), (27, 12), (8, 16), (-14, 13), (-27, 14)], 'jade', sombra=(5, 8), luz=(3, 3), brilho=6)
        for x in range(-28, 24, 9):
            y = -20 - max(0, x) * .16; t.pecas(o, [(x - 5, y + 4, 1), (x - 5, y - 6, 1), (x + 1, y - 10, 1), (x + 5, y + 3, 1)], 'fogo', sombra=(2, 2), luz=(1, 1))
        for x, y in ((-12, -8), (-2, -6), (8, -8), (-7, 0), (3, 1)): t.tinge(t.fio([o.p((x - 3, y)), o.p((x - 1, y + 3)), o.p((x + 2, y + 3)), o.p((x + 4, y))], .6), 'jade', 1)
        t.por(t.fio([o.p((-2, -24)), o.p((-3, -8)), o.p((-1, 14))], 0.1), 'jade', risco=False, cai=0, sombra=None, luz=None)

    def rabo(t, o, pose):
        w = [0, 3, 6, 0, -6, 0, 8, 12, -10, -6, 8, 30][pose]; k = o.filho(-36, -6, w)
        for q in ([(2, 4, 1), (-14, -2), (-26, -18), (-24, -38, 1), (-14, -26), (-6, -20)], [(4, 2, 1), (-8, -12), (-14, -32), (-6, -52, 1), (0, -34), (6, -20)], [(6, 2, 1), (0, -12), (2, -28), (12, -38, 1), (12, -22), (12, -8)]):
            t.pecas(k, q, 'fogo', sombra=(3, 3), luz=(2, 2), brilho=4)

    def cabeca(t, c, pose):
        boca = [2, 3, 2, 3, 2, 3, 9, 12, 4, 3, 6, 1][pose]
        for i, a in enumerate(range(60, 331, 27)):
            x, y = 6 + math.cos(math.radians(a)) * 24, -4 + math.sin(math.radians(a)) * 23; q = c.p((x, y)); t.por(t.disco(q[0], q[1], 8.6), 'fogo', sombra=(4, 4), luz=(2, 2), brilho=4)
            t.tinge(t.fio([(q[0] - 3, q[1] + 2), (q[0] - 2, q[1] - 2), (q[0] + 2, q[1] - 2), (q[0] + 2, q[1] + 1)], .7), 'fogo', 1)
        # queixo, boca, dentes, focinho
        k = c.filho(4, 9, boca); t.pecas(k, [(-8, -4), (24, -4), (28, 2), (24, 9), (6, 12), (-7, 7)], 'jade', sombra=(3, 3), luz=(1, 1)); 
        for x in (-2, 6, 14): t.pecas(k, [(x - 5, 7), (x + 6, 7), (x + 4, 17, 1), (x - 4, 15, 1)], 'fogo', sombra=(2, 3), luz=(1, 1))
        t.tinge(t.mascara([c.p((0, 6)), k.p((-2, 0)), k.p((25, -1)), c.p((31, 5))], False), 'pano', 1, em=np.ones_like(t.tem)); t.tem |= t.mascara([c.p((0, 6)), k.p((-2, 0)), k.p((25, -1)), c.p((31, 5))], False)
        for x in (6, 12, 18, 23): t.ponto(k, x, -5, 'osso', 3, 3, 4)
        t.pecas(c, [(-10, 7), (-14, -6), (-9, -19), (5, -24), (19, -21), (24, -12), (32, -7), (34, 2), (30, 8), (12, 7), (2, 9)], 'jade', sombra=(4, 5), luz=(3, 3), brilho=6)
        for x in (4, 10, 16, 22, 28): t.ponto(c, x, 6, 'osso', 4, 3, 6 if x in (4, 28) else 4)
        t.pecas(c, [(24, -10), (32, -11), (37, -6), (35, 0), (27, 0), (22, -4)], 'ouro', sombra=(3, 3), luz=(1, 1), brilho=3); t.tinge(t.disco(*c.p((32, -3)), 1.5), 'ouro', 0)
        t.tinge(t.disco(*c.p((13, -8)), 7.4, 6.4), 'jade', 0); 
        if pose == 11: t.tinge(t.fio([c.p((8, -7)), c.p((18, -7))], .8), 'jade', 2)
        else: t.tinge(t.disco(*c.p((13.5, -7.5)), 5.6, 4.6), 'ouro', 4, acesa=True); t.ponto(c, 14, -10, 'preto', 1, 3, 5, True)
        t.pecas(c, [(3, -13, 1), (7, -21), (15, -20), (24, -14), (25, -9, 1), (14, -13)], 'fogo', sombra=(2, 2), luz=(1, 1), brilho=3)
        t.pecas(c, [(-10, -12, 1), (-19, -24, 1), (-6, -22, 1)], 'jade', macio=False, sombra=(2, 2), luz=(1, 1))
        t.tinge(t.fio([c.p((-6, 0)), c.p((-5, -5)), c.p((0, -5)), c.p((1, 0)), c.p((-3, 1))], .7), 'jade', 1)
        q = c.p((0, 27)); 
        if pose != 11: t.por(t.disco(q[0], q[1], 6), 'ouro', sombra=(2, 2), luz=(1, 1), brilho=3); t.tinge(t.fio([(q[0] - 3, q[1] + 2), (q[0] + 3, q[1] + 2)], .7), 'ouro', 0)

    quatro(t, pose, dict(x=84, y=106, cai=27, ombro=(20, 0), anca=(-25, 1), pescoco=(33, -24), frente_antes=True, f=dict(frente=frente, tras=tras, corpo=corpo, rabo=rabo, cabeca=cabeca)))


# ---------- o grifo ----------
def grifo(t, pose):
    def frente(t, a, b, longe, pose):
        r = 'pena2' if longe else 'pena'; pu = (b[0] - 1, b[1] - 6); j, _ = dobra(a, pu, 19, 20, -1); t.por(membro(t, a, j, 11, 8, 10.5), r, sombra=(4, 4), luz=(2, 2)); o = Osso(j[0], j[1])
        t.por(membro(t, j, pu, 4.4, 3.6), 'bico', sombra=(2, 2), luz=(1, 1), tom=1 if longe else 2)
        t.pecas(o, [(-8, -5, 1), (7, -6, 1), (8, 2, 1), (5, 8, 1), (2, 3, 1), (-1, 10, 1), (-4, 3, 1), (-7, 8, 1)], r, sombra=(3, 2), luz=(1, 1), risco=False)
        o = Osso(b[0], b[1])
        for q in ([(-3, -8), (-11, -3), (-13, 1, 1), (-5, -1)], [(-3, -8), (5, -8), (15, -3), (17, 1, 1), (8, 0), (0, -1)]): t.pecas(o, q, 'bico', sombra=(2, 2), luz=(1, 1), tom=1 if longe else 2, risco=False)
        for x in (-14, 4, 10, 16): t.ponto(o, x, -1, 'preto', 2, 2, 2)

    def tras(t, a, b, longe, pose):
        r = 'leao2' if longe else 'leao'; cal = (b[0] - 9, b[1] - 15); j, _ = dobra(a, cal, 17, 16, -1); j = (max(j[0], a[0] + 4), j[1])
        t.por(membro(t, a, j, 14, 8, 13), r, sombra=(5, 5), luz=(2, 2), brilho=5); t.por(membro(t, j, cal, 8, 5, 6.5), r, risco=False, cai=0); t.por(membro(t, cal, (b[0], b[1] - 6), 5, 6), r, risco=False, cai=0); pata_felina(t, b, r, longe, 'osso')

    def corpo(t, o, pose):
        t.pecas(o, [(-36, 4), (-37, -8), (-29, -17), (-10, -17), (8, -20), (22, -18), (24, 0), (16, 12), (-4, 11), (-16, 8), (-27, 11)], 'leao', sombra=(4, 7), luz=(3, 3), brilho=6)
        for x, y in ((-20, -4), (-14, 2), (-24, 3)): t.tinge(t.fio([o.p((x, y)), o.p((x + 3, y + 3))], .7), 'leao', 1)
        t.pecas(o, [(-6, -12, 1), (0, -22), (18, -34), (34, -34), (37, -16), (32, 4), (22, 15), (12, 14, 1), (12, 7, 1), (4, 12, 1), (5, 3, 1), (-4, 6, 1), (-1, -3, 1), (-9, -2, 1)], 'pena', sombra=(5, 7), luz=(3, 3), brilho=5)
        for x, y in ((12, -14), (20, -18), (28, -20), (16, -5), (24, -8), (31, -10), (20, 4), (27, 2)): t.tinge(t.fio([o.p((x - 3, y - 1)), o.p((x - 1, y + 2)), o.p((x + 2, y + 2)), o.p((x + 4, y - 1))], .6), 'pena', 1)

    def rabo(t, o, pose):
        w = [0, 4, 8, 0, -8, 0, 12, 18, -14, -8, 10, 30][pose]; k = o.filho(-35, -6, w); t.por(t.fio([k.p((2, 2)), k.p((-10, 4)), k.p((-19, -4)), k.p((-20, -16)), k.p((-14, -26))], 2.8), 'leao', sombra=(2, 1), luz=(1, 1))
        t.pecas(k, [(-18, -22, 1), (-22, -32), (-14, -46, 1), (-7, -34), (-10, -22, 1)], 'pelo', sombra=(3, 3), luz=(2, 2))

    def asa(t, o, pose, longe):
        ab = [30, 33, 38, 24, 38, 24, 12, 2, 58, 46, 16, 72][pose] + (-10 if longe else 0); k = o.filho(8 if not longe else 16, -18 if not longe else -22, -ab)
        a, b, r = ('pena2', 'anil', 1) if longe else ('pena', 'anil', 2); cot = k.p((-14, -30)); pun = k.p((-6, -58) if not longe else (-2, -54)); base = k.p((0, 0))
        PN = [(-6, -56, -112, 34), (-8, -54, -128, 40), (-10, -48, -142, 42), (-12, -42, -154, 41), (-14, -34, -165, 38), (-13, -26, -176, 34), (-10, -18, -187, 29), (-6, -10, -197, 23)]
        for i, (x, y, g, c) in enumerate(PN):
            q = k.filho(x, y, g); t.pecas(q, [(-4, -4.5), (c * .75, -5.5), (c, 0, 1), (c * .75, 5.5), (-4, 4.5)], b if i % 2 == 0 else a, sombra=(2, 3), luz=(1, 1), tom=r); t.tinge(t.fio([q.p((4, 0)), q.p((c - 6, 0))], .5), None, None, soma=-1)
        for i, (x, y, g, c) in enumerate(PN):
            q = k.filho(x, y, g); t.pecas(q, [(-4, -5), (c * .38, -5.5), (c * .52, 0), (c * .38, 5.5), (-4, 5)], a, sombra=(2, 3), luz=(1, 1), tom=r)
        t.por(membro(t, base, cot, 9, 7, 8) | membro(t, cot, pun, 7, 5, 6.5), a, sombra=(4, 4), luz=(2, 2), brilho=4, tom=r)
        if not longe:
            for x, y in ((-6, -10), (-11, -20), (-14, -30), (-11, -40), (-8, -50)): t.tinge(t.fio([k.p((x - 3, y - 1)), k.p((x, y + 2)), k.p((x + 4, y))], .6), a, 1)

    def cabeca(t, c, pose):
        bico = [0, 1, 0, 0, 0, 0, 10, 16, 5, 3, 9, 2][pose]
        for q in ([(-8, -14, 1), (-24, -27, 1), (-4, -21, 1)], [(-10, -8, 1), (-29, -15, 1), (-9, -15, 1)], [(-10, -2, 1), (-26, -3, 1), (-10, -9, 1)], [(-2, -18, 1), (-12, -36, 1), (4, -21, 1)]): t.pecas(c, q, 'anil', macio=False, sombra=(1, 2), luz=(1, 1))
        t.pecas(c, [(-14, 18, 1), (-14, 4), (-13, -10), (-4, -21), (9, -22), (18, -14), (19, -2), (13, 8), (11, 20, 1)], 'pena', sombra=(5, 5), luz=(3, 3), brilho=6)
        k = c.filho(14, 0, bico); t.pecas(k, [(-4, -2), (12, -1), (16, 3, 1), (8, 6), (-3, 5)], 'bico', sombra=(2, 2), luz=(1, 1), tom=1)
        t.pecas(c, [(11, -13), (22, -14), (33, -7), (36, 4), (33, 11, 1), (29, 3), (20, 0), (11, 1)], 'bico', sombra=(3, 3), luz=(2, 2), brilho=4); t.tinge(t.disco(*c.p((21, -8)), 1.4), 'bico', 0); t.tinge(t.fio([c.p((12, 1)), c.p((22, 0))], .6), 'bico', 0)
        t.tinge(t.mascara([c.p(p) for p in [(-1, -12, 1), (12, -8, 1), (11, -3, 1), (2, -5, 1)]], False), 'pena', 0)
        if pose == 11: t.ponto(c, 4, -7, 'pena', 1, 6, 1)
        else: t.ponto(c, 4, -8, 'ouro', 3, 6, 4, True); t.ponto(c, 7, -8, 'preto', 1, 2, 4, True)
        t.tinge(t.fio([c.p((-3, -13)), c.p((13, -8))], 1.3), 'anil', 2)
        for x, y in ((-6, -2), (-8, 7), (0, 5), (-4, 13), (4, 13)): t.tinge(t.fio([c.p((x - 3, y - 1)), c.p((x - 1, y + 2)), c.p((x + 2, y + 2)), c.p((x + 4, y - 1))], .6), 'pena', 1)

    quatro(t, pose, dict(x=94, y=108, cai=26, ombro=(18, 0), anca=(-25, 0), pescoco=(29, -38), frente_antes=True, f=dict(frente=frente, tras=tras, corpo=corpo, rabo=rabo, cabeca=cabeca, asa=asa)))


# ---------- gente do tamanho dos soldados: os magos e o artilheiro ----------
def pessoa(t, x, y, veste, chapeu, barba, mao, vara=None, orbe='anil', sobe=0, fecha=False, bafo=0):
    """x, y: onde assentam os pés. mao: (x, y) a contar do ombro. vara: o ângulo do cajado."""
    o = Osso(x, y - sobe)
    if vara is not None:
        m = o.p((3 + mao[0], -21 + mao[1])); v = Osso(m[0], m[1], vara); t.por(t.fio([v.p((-17, 0)), v.p((23, 0))], 1.4), 'madeira', sombra=(0, 1), luz=(0, 1))
        t.pecas(v, [(20, -4, 1), (24, -5), (29, -5, 1), (27, 0), (29, 5, 1), (24, 5), (20, 4, 1)], 'ouro', sombra=(1, 1), luz=(1, 1)); q = v.p((29, 0))
        t.por(t.disco(q[0], q[1], 4), orbe, sombra=(2, 2), luz=(1, 1), brilho=2, cai=0)
    t.pecas(o, [(-6, -25, 1), (6, -25, 1), (8, -12), (11, 0, 1), (4, 1, 1), (1, -1, 1), (-4, 1, 1), (-10, 0, 1), (-8, -12)], veste, sombra=(4, 2), luz=(2, 1))
    t.tinge(t.fio([o.p((1, -12)), o.p((2, -1))], .5), veste, 1); t.tinge(t.fio([o.p((-9, -2)), o.p((10, -2))], .9), 'ouro', 2); t.tinge(t.fio([o.p((-7, -13)), o.p((7, -13))], 1), 'couro', 2)
    c = Osso(o.x, o.y + bafo)
    t.pecas(c, [(-8, -29), (-8, -39), (-3, -44), (5, -44), (9, -39), (10, -33), (6, -26), (-4, -25)], 'gente', tom=2, sombra=(3, 2), luz=(1, 1)); 
    if barba: t.pecas(c, [(-9, -36, 1), (-3, -32), (3, -30), (10, -32, 1), (9, -22), (5, -14, 1), (0, -20), (-7, -24)], barba, sombra=(3, 3), luz=(1, 1), cai=1)
    if fecha: t.ponto(c, 4, -36, 'preto', 1, 4, 1)
    else: t.ponto(c, 5, -37, 'preto', 1, 3, 3)
    t.ponto(c, 9, -35, 'gente', 3, 2, 2)
    chapeu(c)
    m = o.p((3 + mao[0], -21 + mao[1])); t.por(membro(t, o.p((-2, -21)), m, 4, 3.4), veste, sombra=(2, 2), luz=(1, 1)); t.por(t.disco(m[0], m[1], 2.8), 'gente', tom=2, sombra=(1, 1), luz=(1, 1))


def magos(t, pose):
    CH = PE[1]; andar = pose in (2, 3, 4, 5); alto = {6: 6, 7: 10, 8: 10, 9: 5}.get(pose, 0); inc = {10: -8}.get(pose, 0)

    def bico(ramp, fita, torto=1):
        def f(c):
            t.pecas(c, [(-7, -40, 1), (-5, -50), (-9 * torto, -60), (-17 * torto, -65, 1), (-6 * torto, -67), (3, -60), (7, -50), (9, -40, 1)], ramp, sombra=(3, 3), luz=(2, 1), brilho=4)
            t.pecas(c, [(-14, -40), (-8, -44), (9, -44), (15, -41), (8, -38), (-8, -38)], ramp, sombra=(3, 2), luz=(1, 1), cai=1); t.tinge(t.fio([c.p((-6, -45)), c.p((8, -45))], 1.1), fita, 3)
        return f

    def capuz(ramp):
        def f(c):
            t.pecas(c, [(-10, -25, 1), (-12, -36), (-8, -47), (2, -52, 1), (9, -45), (10, -40, 1), (3, -40), (0, -33), (1, -25, 1)], ramp, sombra=(3, 3), luz=(2, 2), brilho=3)
        return f
    if pose == 11:
        for x, v, o in ((-32, 'anil', 0), (2, 'fogo', 5), (34, 'quitina', 1)):
            k = Osso(PE[0] + x, CH - o); t.pecas(k, [(-20, 0, 1), (-18, -9), (-6, -12), (8, -10), (14, -4), (13, 1, 1)], v, sombra=(4, 4), luz=(2, 2)); t.por(t.disco(*k.p((17, -5)), 7, 6), 'gente', tom=2, sombra=(2, 2), luz=(1, 1)); t.por(t.fio([k.p((-22, 2)), k.p((18, 3))], 1.4), 'madeira', sombra=(0, 1), luz=(0, 1))
        return
    if alto and not andar:       # a roda de luz no chão
        for r, tm in ((60, 1), (58, 3)):
            m = ((t.xx + .5 - PE[0]) / r)**2 + ((t.yy + .5 - CH + 4) / (r * .19))**2; t.por((m <= 1) & (m >= (1 - 3.4 / r)**2) if tm == 3 else (m <= 1.04) & (m >= .86), 'anil', tom=tm, sombra=None, luz=None, risco=False, cai=0)
    g = lambda i: {2: 2, 3: 0, 4: 2, 5: 0}.get(pose, 0) * (1 if i % 2 == 0 else -1) + (2 if andar else 0)
    b = [0, 1, 0, 1, 0, 1, 0, 0, 0, 0, 1, 0][pose]; erg = lambda a, b2: b2 if alto else a
    pessoa(t, PE[0] + 4, CH - 13 - max(0, g(0)), 'fogo', bico('fogo', 'ouro'), 'pelo', erg((8, 4), (9, -13)), erg(-88, -76), 'brasa', alto * .8, bool(alto), b)
    pessoa(t, PE[0] - 30, CH - max(0, g(1)), 'anil', bico('anil', 'pena'), 'pena', erg((8, 4), (7, -14)), erg(-90, -98), 'gelo', alto, bool(alto), 1 - b)
    pessoa(t, PE[0] + 36, CH - max(0, g(2)), 'quitina', capuz('quitina'), None, erg((8, 4), (11, -12)), erg(-86, -62), 'veneno', alto * .9, bool(alto), b)
    if pose in (7, 8):           # a bola que os três sustentam
        r = 9 if pose == 7 else 13; x, y = PE[0] + 6, CH - 114
        for k, tm in ((r + 3, 1), (r, 2), (r * .66, 3), (r * .36, 4)): t.por(t.disco(x, y, k), 'anil', tom=tm, sombra=None, luz=None, risco=False, cai=0)
        for a in range(0, 360, 45): 
            q = math.radians(a + pose * 20); t.por(t.fio([(x + math.cos(q) * (r + 4), y + math.sin(q) * (r + 4)), (x + math.cos(q) * (r + 9), y + math.sin(q) * (r + 9))], .9), 'anil', tom=4, sombra=None, luz=None, risco=False, cai=0)


# ---------- o canhão de fogo ----------
def canhao(t, pose):
    CH = PE[1]; rec = {8: -11, 9: -6, 10: -3}.get(pose, 0); gira = {2: 0, 3: 15, 4: 30, 5: 45}.get(pose, 0); par = pose == 11; x0 = PE[0] + 14 + rec
    ang = {8: -20, 9: -14, 11: 16}.get(pose, -9)

    def roda(x, y, r, longe):
        k = 1 if longe else 2; m = t.disco(x, y, r); t.por(m, 'madeira', tom=k, sombra=(3, 3), luz=(2, 2)); dentro = t.disco(x, y, r - 4.5); t.ram[dentro] = NOMES.index('preto'); t.tom[dentro] = 1
        for a in range(0, 180, 45):
            q = math.radians(a + gira * 1.5); t.por(t.fio([(x - math.cos(q) * (r - 3), y - math.sin(q) * (r - 3)), (x + math.cos(q) * (r - 3), y + math.sin(q) * (r - 3))], 1.7), 'madeira', tom=k, sombra=(1, 1), luz=(1, 1), risco=False, cai=0)
        t.por(t.disco(x, y, 4.6), 'ferro', tom=k, sombra=(2, 2), luz=(1, 1)); aro = t.disco(x, y, r) & ~t.disco(x, y, r - 1.6); t.ram[aro] = NOMES.index('ferro'); t.tom[aro] = k

    def oculos(c):
        t.pecas(c, [(-10, -38, 1), (-9, -47), (0, -50), (8, -47), (10, -40, 1)], 'couro', sombra=(3, 3), luz=(2, 1), brilho=3); t.tinge(t.fio([c.p((-9, -40)), c.p((9, -41))], 1.2), 'couro', 0)
        q = c.p((6, -39)); t.por(t.disco(q[0], q[1], 3.8), 'ouro', sombra=(1, 1), luz=(1, 1)); t.tinge(t.disco(q[0], q[1], 2.2), 'gelo', 2)
    mao = {6: (11, -3), 7: (17, 0), 8: (-9, -7), 9: (-6, 0), 10: (-6, -10)}.get(pose, (13, 6) if pose in (2, 3, 4, 5) else (7, 6)); vb = {2: 1, 4: 1, 1: 1}.get(pose, 0)
    roda(x0 + 8, CH - 21, 17, True)
    # a peça: bronze com cabeça de dragão na boca
    o = Osso(x0, CH - (34 if not par else 20), ang)
    t.pecas(o, [(-26, 4, 1), (12, 4, 1), (8, 12, 1), (-22, 22, 1), (-40, 32, 1), (-44, 27, 1)], 'madeira', macio=False, sombra=(3, 4), luz=(2, 1))
    t.por(t.disco(*o.p((-34, 0)), 5), 'ouro', sombra=(2, 2), luz=(1, 1)); t.pecas(o, [(-30, -10), (-20, -13), (6, -11), (30, -8, 1), (30, 8, 1), (6, 11), (-20, 13), (-30, 10)], 'ouro', tom=2, sombra=(3, 7), luz=(2, 3), brilho=5)
    for x in (-18, -4, 10): t.por(t.mascara([o.p(p) for p in [(x - 2.5, -13 + abs(x) * .06), (x + 2.5, -13 + abs(x) * .06), (x + 2.5, 13 - abs(x) * .06), (x - 2.5, 13 - abs(x) * .06)]], False), 'ferro', tom=1, sombra=(1, 5), luz=(1, 2), cai=1)
    c = o.filho(30, 0)
    t.pecas(c, [(-2, -8, 1), (-14, -22, 1), (4, -13, 1)], 'osso', sombra=(2, 1), luz=(1, 1)); t.pecas(c, [(-4, 5), (4, 9), (24, 12, 1), (27, 7, 1), (10, 3)], 'fogo', sombra=(2, 2), luz=(1, 1))
    t.por(t.mascara([c.p(p) for p in [(4, -2), (24, -5), (25, 8), (6, 6)]], False), 'preto', tom=1, sombra=None, luz=None, risco=False, cai=0)
    t.pecas(c, [(-5, 4), (-6, -9), (4, -14), (14, -12), (28, -13), (32, -7), (28, -3), (14, -2), (8, 3)], 'fogo', sombra=(3, 3), luz=(2, 2), brilho=4)
    for x in (13, 18, 23): t.ponto(c, x, -3, 'osso', 4, 2, 4); t.ponto(c, x + 1, 5, 'osso', 3, 2, 3)
    t.ponto(c, 6, -10, 'ouro', 4, 4, 3, True); t.ponto(c, 8, -10, 'preto', 1, 2, 3, True); t.tinge(t.fio([c.p((3, -13)), c.p((12, -10))], .9), 'fogo', 0)
    if pose in (6, 7, 8) and not par:
        q = c.p((14, 1)); t.por(t.disco(q[0], q[1], {6: 4, 7: 6, 8: 7}[pose], {6: 3, 7: 4, 8: 6}[pose]), 'brasa', tom=2, sombra=None, luz=None, risco=False, cai=0); t.tinge(t.disco(q[0], q[1], 3, 2), 'brasa', 4, acesa=True)
    if pose == 8:
        for a, b2, r, tm in ((28, 0, 13, 1), (42, -3, 15, 1), (60, 2, 10, 1), (30, 0, 10, 2), (44, -2, 11, 2), (60, 1, 6, 2), (32, 0, 7, 3), (45, -1, 7, 3), (35, 0, 4, 4)): q = c.p((a, b2)); t.por(t.disco(q[0], q[1], r, r * .8), 'brasa', tom=tm, sombra=None, luz=None, risco=False, cai=0)
    if pose == 9:
        for a, b2, r in ((30, -4, 8), (42, -10, 10), (56, -16, 7), (40, 0, 6)): q = c.p((a, b2)); t.por(t.disco(q[0], q[1], r), 'pedra', tom=3, sombra=(3, 3), luz=(2, 2), risco=False, cai=0)
    if not par: roda(x0 - 2, CH - 17, 18, False)
    else: roda(x0 - 6, CH - 14, 18, False)
    if par:
        k = Osso(PE[0] - 50, CH); t.pecas(k, [(-20, 0, 1), (-18, -9), (-6, -12), (8, -10), (14, -4), (13, 1, 1)], 'couro', sombra=(4, 4), luz=(2, 2)); t.por(t.disco(*k.p((17, -5)), 7, 6), 'gente', tom=2, sombra=(2, 2), luz=(1, 1)); return
    pessoa(t, PE[0] - 38 + (rec * .5 if pose != 8 else -8), CH - vb, 'couro', oculos, 'crina', mao, None, bafo=vb)
    m = (PE[0] - 38 + (rec * .5 if pose != 8 else -8) + 3 + mao[0], CH - 21 + mao[1] - vb)
    if pose not in (2, 3, 4, 5):   # o morrão aceso
        t.por(t.fio([m, (m[0] + 15, m[1] - 13)], 1.2), 'madeira', sombra=(0, 1), luz=(0, 1)); 
        for r, tm in ((3.4, 2), (1.9, 4)): t.por(t.disco(m[0] + 16, m[1] - 15, r), 'brasa', tom=tm, sombra=None, luz=None, cai=0, risco=False)


CRIATURAS = {'golem': golem, 'troll': troll, 'minotauro': minotauro, 'escorpiao': escorpiao, 'leao': leao, 'grifo': grifo, 'canhao': canhao, 'magos': magos}
LISTA = ['golem', 'troll', 'minotauro', 'escorpiao', 'leao', 'grifo', 'canhao', 'magos']


def fazer(nome, pose):
    # morto: o boneco inteiro deitado de costas
    t = Tela(Osso(6, PE[1] + PE[0] - 34, -90) if pose == 11 and nome in ('golem', 'troll', 'minotauro') else None)
    CRIATURAS[nome](t, pose)
    return t.imagem()


def folha():
    im = np.zeros((A * len(LISTA), L * 12, 4), np.uint8)
    for j, n in enumerate(LISTA):
        for p in range(12): im[j * A:(j + 1) * A, p * L:(p + 1) * L] = fazer(n, p)
    Image.fromarray(im).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'colossos.png'))


if __name__ == '__main__': folha()
