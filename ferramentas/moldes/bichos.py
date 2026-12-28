#!/usr/bin/env python3
"""As criaturas grandes, no mesmo desenho dos soldados: o mesmo tamanho de ponto, contorno escuro de um ponto,
quatro ou cinco cores lisas por material, luz de cima à esquerda e cabeças grandes. Escreve imagens/colossos.png.

Cada criatura é um boneco de peças recortadas (polígonos) presas a ossos; roda-se o osso e volta-se a recortar,
por isso os pontos ficam sempre limpos. Poses: 0-1 parado, 2-5 andar, 6-9 golpe, 10 dor, 11 morto."""
import math, os, sys
import monstros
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
    gelo='2a5470 5c9cc0 9cd4ea d0f2fa ffffff',
    lobo='14161f 2a2f3e 454c5e 667086 929db0', lobo2='0e1018 1c202c 2a2f3e 454c5e 667086', chapeu='3a1450 6a2c88 9c4cb8 c880dc f0c0f8', talo='5a4458 9c8496 d0bcc4 ece0dc fff8f0', talo2='3c2c40 6c586c 9c8496 d0bcc4 ece0dc',
    preto='0c0d14 131621 20222e 33363f 52565e',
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

def bloco(t, a, b, w1, w2, q=4, s1=0, s2=0):
    """Um calhau talhado, de um ponto ao outro."""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(1e-3, math.hypot(dx, dy)); o = Osso(a[0], a[1], math.degrees(math.atan2(dy, dx)))
    return t.mascara([o.p(p) for p in [(-s1, -w1 + q), (-s1 + q, -w1), (d + s2 - q, -w2), (d + s2, -w2 + q), (d + s2, w2 - q), (d + s2 - q, w2), (-s1 + q, w1), (-s1, w1 - q)]], False)


# ---------- o golem da forja ----------

# ---------- o minotauro ----------

# ---------- o escorpião da areia ----------

# ---------- os de quatro patas ----------
QP = [(0, 0, 0, 0), (0, 0, 0, 0), (12, -10, -10, 12), (2, 2, 0, 0), (-10, 12, 12, -10), (0, 0, 2, 2)]           # frente perto, frente longe, trás perto, trás longe
QL = [(0, 0, 0, 0), (0, 0, 0, 0), (0, 0, 0, 0), (0, 8, 8, 0), (0, 0, 0, 0), (8, 0, 0, 8)]


# ---------- o leão de jade ----------

# ---------- o grifo ----------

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


# ---------- o lobisomem da Penumbra ----------

# ---------- o cogumelo que anda ----------


LISTA = ['golem', 'troll', 'minotauro', 'escorpiao', 'leao', 'grifo', 'canhao', 'magos', 'lobo', 'cogumelo', 'estatua']
FEITOS = {'canhao': canhao, 'magos': magos}
QUADROS = 16


def fazer(nome, pose):
    """Os monstros vêm de monstros.py, pintados pequenos e aumentados ao dobro. O canhão e os magos são do tamanho de gente."""
    if nome not in FEITOS: return np.repeat(np.repeat(monstros.pinta(nome, pose), 2, 0), 2, 1)
    t = Tela(None); FEITOS[nome](t, pose if pose < 12 else 0)
    return t.imagem()


def folha():
    im = np.zeros((A * len(LISTA), L * QUADROS, 4), np.uint8)
    for j, n in enumerate(LISTA):
        for p in range(QUADROS): im[j * A:(j + 1) * A, p * L:(p + 1) * L] = fazer(n, p)
    Image.fromarray(im).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'imagens', 'colossos.png'))


if __name__ == '__main__': folha()
