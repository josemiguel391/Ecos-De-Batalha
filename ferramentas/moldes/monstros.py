"""Os monstros. Pintam-se pequenos (104x80) e aumentam-se ao dobro, para os píxeis ficarem grandes.
Regras: nada de contorno preto; a sombra puxa para o azul ou para o roxo; uma só cor viva em cada um; coisas penduradas."""
import numpy as np, cv2, math
W, H = 104, 80
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32) + .5
CHAO = 74.0


def hx(s): return [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in s.split()]


R = {k: hx(v) for k, v in dict(
    lobo='10131f 1c2536 2c3a4a 42525c 61706e 8b978a', lobo_c='0c0e18 141a28 1e2835 2c3943 3e4c52 566460',
    osso='2a2430 54484c 8a7c70 b8ab90 dcd2b0 f2ecd0', garra='2c1420 4e1c26 7c2c28 a84a34 cc7448 e8a868',
    lona='1c1420 32202a 4c3030 6c4638 8c6444 ac8454', ferro='0e1018 1e222c 343a44 525a60 7a8280 a4aaa0',
    brasa='5a1420 a02c1c dc5420 f88c2c fcc452 fff4b4', gelo='0c3c54 14708c 28a8b8 5cd8d4 a8f4e4 f0fffa',
    verde='1c4430 2c7c3c 54b840 98e44c d0fc74 f8ffd0', rosa='3c0c3c 6c1458 a82474 dc3c8c f878b0 ffd0e4',
    chapeu='1c1030 341a48 552a5c 7c4068 a86074 d08c88', carne='1a1430 30244a 52405e 7c6474 a88c8c d0b8a4', vazio='07060f 0c0a18 120f22 1a152e 241c3a 30264a',
    basalto='0c0c18 191a28 292a38 3e3d48 5a5658 7e766e', basalto_c='08080f 10111c 1a1b28 272834 393a42 504e52',
    neve='14243c 28425a 4a6c80 7c9ca4 b0c8c4 e4f0e4', pele='101c30 1c3444 2c5058 44706c 6a9482 98b89a', pinho='0a1c24 10302e 1a4836 2c6440 4a844c 74a45c',
    couro='150c1c 2a1624 44222a 643630 84503c a87450', couro_c='0e0814 1c0f1c 2e1822 442628 5c3a30 76503c', pedra='20202e 38384a 5a5a66 84827e b0aa98 d8d2b8',
    casca='080e1c 0e1e2e 163440 205054 347468 5c9c80', casca_c='060a14 0a1420 10242e 18383e 24504e 387064', ouro='3c2018 6c3c1c a46c24 d49c34 f0cc5c fcf0a4',
    jade='101c2c 1c3440 305450 4c7a68 78a284 aeca9e', jade_c='0a121e 12222e 1e3a3c 30564c 4a7460 6a9274', musgo='10181e 1a2a22 2c4426 48622c 6e8638 a4ac54', flor='5c1c44 98305c d45c80 f090a4 fcc4c4 fff0e8',
    pena='121628 222c44 384a60 56707e 84989a b8c0b0', pena_c='0c0e1c 161c30 243044 36485a 4e6470 6c8084', carmim='1e0818 40101e 6c1a28 9c3030 c85840 e89868',
    bico='3c1c1c 70381c a8641e d8962c f4c850 fff09c').items()}
ORD = list(R); PAL = np.zeros((len(ORD), 6, 3), np.uint8)
for i, k in enumerate(ORD): PAL[i] = R[k]


def hs(i, j, s):
    n = (i.astype(np.int64) * 374761393 + j.astype(np.int64) * 668265263 + int(s) * 2147483647) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff).astype(np.float32) / 65535


def h1(i, s): return float(hs(np.array([i]), np.array([s * 7 + 3]), s)[0])


def ruido(u, v, s):
    a, b = np.floor(u), np.floor(v); fu, fv = u - a, v - b; fu = fu * fu * (3 - 2 * fu); fv = fv * fv * (3 - 2 * fv); a = a.astype(int); b = b.astype(int)
    return (hs(a, b, s) * (1 - fu) + hs(a + 1, b, s) * fu) * (1 - fv) + (hs(a, b + 1, s) * (1 - fu) + hs(a + 1, b + 1, s) * fu) * fv


def rot(p, o, g, d=(0, 0), e=1.0):
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g)); r = []
    for q in p:
        x, y = (q[0] - o[0]) * e, (q[1] - o[1]) * e
        r.append((o[0] + x * c - y * s + d[0], o[1] + x * s + y * c + d[1]) + tuple(q[2:]))
    return r


def curva(p, n=6, fecha=True):
    p = [np.array(q[:2], float) for q in p]; r = []; N = len(p)
    for i in range(N if fecha else N - 1):
        a, b, c, d = (p[(i + k) % N] for k in (-1, 0, 1, 2)) if fecha else (p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, N - 1)])
        for k in range(n):
            t = k / n; r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not fecha: r.append(p[-1])
    return [tuple(q) for q in r]


def poli(p):
    m = np.zeros((H * 4, W * 4), np.uint8); cv2.fillPoly(m, [np.round(np.array([q[:2] for q in p]) * 4).astype(np.int32)], 255)
    return cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA) > 127


def bolha(p): return poli(curva(p))
def elipse(x, y, a, b, g=0):
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g)); u = (XX - x) * c + (YY - y) * s; v = -(XX - x) * s + (YY - y) * c
    return (u / a) ** 2 + (v / b) ** 2 <= 1


def osso(p):
    """Uma linha com grossura: [(x, y, raio), ...]"""
    m = np.zeros((H, W), bool)
    for a, b in zip(p[:-1], p[1:]):
        dx, dy = b[0] - a[0], b[1] - a[1]; l = dx * dx + dy * dy + 1e-6; t = np.clip(((XX - a[0]) * dx + (YY - a[1]) * dy) / l, 0, 1)
        m |= np.hypot(XX - a[0] - t * dx, YY - a[1] - t * dy) <= a[2] + (b[2] - a[2]) * t
    return m


def sd(m):
    m = m.astype(np.uint8); return cv2.distanceTransform(m, 2, 5) - cv2.distanceTransform(1 - m, 2, 5) if m.any() else np.full((H, W), -99., np.float32)


def rasga(m, q, s, o=(0, 0), e=(3, 3)):
    """Come e acrescenta às beiras, para nada ficar liso."""
    return sd(m) + (ruido((XX - o[0]) / e[0], (YY - o[1]) / e[1], s) - .5) * 2 * q > .15


def joelho(a, b, l1, l2, lado):
    d = math.hypot(b[0] - a[0], b[1] - a[1]); d = min(max(d, abs(l1 - l2) + .1), l1 + l2 - .1); g = math.atan2(b[1] - a[1], b[0] - a[0]); k = math.acos(max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))) * lado
    return a[0] + math.cos(g + k) * l1, a[1] + math.sin(g + k) * l1


class Tela:
    def __init__(s): s.r = np.zeros((H, W), int); s.k = np.zeros((H, W), np.float32); s.a = np.zeros((H, W), bool); s.luz = np.zeros((H, W), bool)

    def poe(s, m, ramp, k=2.6, v=1.0, tex=None, o=(0, 0), seed=1, g=0.0, sombra=1.5, r=5.0, amp=1.0, luz=False):
        """Pinta uma peça com volume. k: tom médio; v: força do volume; tex: pelo, casca, pedra, musgo, pano."""
        m = m.astype(bool)
        if not m.any(): return
        if sombra:
            an = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~m & s.a & ~s.luz; s.k[an] = np.maximum(0, s.k[an] - sombra)
        d = np.minimum(cv2.distanceTransform(m.astype(np.uint8), 2, 5) / r, 1); z = np.sqrt(np.maximum(0, 1 - (1 - d) ** 2)) * r; z = cv2.GaussianBlur(z, (0, 0), .9)
        gx = cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=3) / 8; gy = cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=3) / 8; n = np.sqrt(gx * gx + gy * gy + 1)
        t = k + v * ((gx * .55 + gy * .85) / n * 2.6 + (.55 / n - .4) * .8)
        c, q = math.cos(math.radians(g)), math.sin(math.radians(g)); U = (XX - o[0]) * c + (YY - o[1]) * q; V = -(XX - o[0]) * q + (YY - o[1]) * c
        if tex == 'pelo': t = t + ((ruido(U / 1.5, V / 5.5, seed) - .5) * 2.6 + (hs(np.floor(U), np.floor(V / 3), seed + 5) > .86) * 1.0 - (hs(np.floor(U), np.floor(V / 4), seed + 9) > .84) * 1.1) * amp
        elif tex == 'pano': t = t + ((hs(np.floor(U / 1.01), np.zeros_like(U), seed) - .5) * 1.7 + (ruido(U / 1.2, V / 9, seed + 3) - .5) * 1.8) * amp
        elif tex == 'pedra':
            t = t + (ruido(U / 5, V / 4, seed) - .5) * 1.8 * amp; w = ruido(U / 6, V / 6, seed + 4); t = t - (np.abs(w - .5) < .035) * 1.9 * amp
        elif tex == 'musgo': t = t + ((ruido(U / 2.4, V / 2.0, seed) - .5) * 3.4 + (hs(np.floor(U), np.floor(V), seed + 2) - .5) * 1.7) * amp
        elif tex == 'casca': t = t + ((ruido(U / 3.5, V / 1.6, seed) - .5) * 2.0) * amp
        elif tex == 'pele': t = t + (ruido(U / 6, V / 3.2, seed) - .5) * 1.9 * amp
        s.r[m] = ORD.index(ramp); s.k[m] = t[m]; s.a |= m; s.luz[m] = luz

    def pinta(s, m, ramp, k, luz=False, so=False):
        m = m & s.a if so else m; s.r[m] = ORD.index(ramp); s.k[m] = k; s.a |= m; s.luz[m] = luz

    def px(s, x, y, ramp, k, luz=False, so=False):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < W and 0 <= y < H and (s.a[y, x] or not so): s.r[y, x] = ORD.index(ramp); s.k[y, x] = k; s.a[y, x] = True; s.luz[y, x] = luz

    def risco(s, p, ramp, k, luz=False, so=False, seed=0, falha=0.0):
        n = 0
        for a, b in zip(p[:-1], p[1:]):
            q = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1))
            for i in range(q + 1):
                n += 1
                if falha and h1(n, seed + 11) < falha: continue
                s.px(a[0] + (b[0] - a[0]) * i / q, a[1] + (b[1] - a[1]) * i / q, ramp, k, luz, so)

    def fios(s, p, ramp, c, k=1.6, seed=1, vento=0.0, cheio=.72, passo=1.0, desce=1.0):
        """Coisas penduradas ao longo de uma linha: pelo, franjas, raízes."""
        p = curva(p, 5, False); L = [0.]
        for a, b in zip(p[:-1], p[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        n = int(L[-1] / passo)
        for i in range(n + 1):
            d = i * passo; j = max(0, min(len(p) - 2, int(np.searchsorted(L, d) - 1))); f = (d - L[j]) / max(L[j + 1] - L[j], 1e-6); x = p[j][0] + (p[j + 1][0] - p[j][0]) * f; y = p[j][1] + (p[j + 1][1] - p[j][1]) * f
            if h1(i, seed) > cheio: continue
            l = c[0] + (c[1] - c[0]) * h1(i, seed + 1) ** 1.7; kk = k + (h1(i, seed + 2) - .5) * 2.2; gr = h1(i, seed + 3) > .7
            for q in range(int(l) + 1):
                xx = x + vento * (q / 8.0) ** 1.3 * (1 + .3 * h1(i, seed + 4)); s.px(xx, y + q * desce, ramp, kk - q / max(l, 1) * .8)
                if gr and q < l * .45: s.px(xx + 1, y + q * desce, ramp, kk - .6)

    def tufos(s, p, ramp, c, k=2.6, seed=1, g=-60, passo=2.6, larg=1.6):
        """Pontas de pelo espetadas ao longo de uma linha; g é para onde apontam."""
        p = curva(p, 5, False); L = [0.]
        for a, b in zip(p[:-1], p[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        for i in range(int(L[-1] / passo) + 1):
            d = i * passo; j = max(0, min(len(p) - 2, int(np.searchsorted(L, d) - 1))); f = (d - L[j]) / max(L[j + 1] - L[j], 1e-6); x = p[j][0] + (p[j + 1][0] - p[j][0]) * f; y = p[j][1] + (p[j + 1][1] - p[j][1]) * f
            q = math.radians(g + (h1(i, seed) - .5) * 46); l = c[0] + (c[1] - c[0]) * h1(i, seed + 1)
            s.poe(osso([(x, y, larg), (x + math.cos(q) * l, y + math.sin(q) * l, .35)]), ramp, k + (h1(i, seed + 2) - .5) * 1.3, .6, sombra=0)

    def fim(s, brilha=None):
        """As beiras de baixo e da direita ficam no tom mais escuro; as de cima apanham luz aos bocados."""
        a = s.a; P = np.pad(a, 1); dr = ~P[1:-1, 2:]; bx = ~P[2:, 1:-1]; ci = ~P[:-2, 1:-1]; es = ~P[1:-1, :-2]; k = s.k.copy(); viv = a & ~s.luz
        k[viv & (dr | bx)] -= 1.5; m = viv & (ci | es) & ~(dr | bx); k[m] += np.where(hs(XX[m], YY[m], 77) > .45, .7, -.7)
        k = np.clip(np.round(k), 0, 5).astype(int); o = np.zeros((H, W, 4), np.uint8); o[..., :3] = PAL[s.r, k]; o[..., 3] = a * 255
        return o


# ---------- os bonecos ----------
def passo_(k):
    """Onde vão os dois pés em cada quadro do andar."""
    t = [(7, 0), (1, 0), (-6, 0), (0, 4)]; return t[k % 4], t[(k + 2) % 4]


P0 = dict(anda=None, bob=0, inc=0, ab=0, br=0, gol=0, bri=1.0, vento=0.0, esp=0)
def poses(ch):
    """0-1 parado, 2-5 anda, 6-9 ataca, 10 apanha, 11 morto, 12-15 ataque especial."""
    r = [dict(P0), dict(P0, bob=1, vento=.6)] + [dict(P0, anda=k, bob=[0, 1, 0, 1][k], vento=[-1, -1.4, -1, -.6][k]) for k in range(4)]
    r += [dict(P0, gol=1, inc=-6, vento=.6), dict(P0, gol=2, inc=-12, vento=1.0), dict(P0, gol=3, inc=12, vento=-2.4), dict(P0, gol=4, inc=7, vento=-1.0), dict(P0, inc=-14, vento=1.6, bri=.4), dict(P0, bri=0, morto=1)]
    return r + [dict(P0, esp=k, vento=[.4, 1, -2, -.6][k - 1]) for k in (1, 2, 3, 4)]


def lobo(p):
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; inc = p['inc'] + {0: 0, 1: 12, 2: -18, 3: -20, 4: -4}[e]; w = p['vento']
    an = (36., 47. + b + {0: 0, 1: 5, 2: 7, 3: 7, 4: 1}[e]); f1, f2 = ((3, 0), (-5, 0)) if p['anda'] is None else passo_(p['anda'])
    if g == 3: f1 = (9, 0)
    T = lambda q, ex=0: rot(q, an, inc + ex)
    peit = T([(50, 27)])[0]; pesc = T([(58, 20)])[0]
    # rabo
    t.poe(osso([(an[0] - 3, an[1], 2.6), (an[0] - 12, an[1] + 6 + w, 3.2), (an[0] - 19 - w, an[1] + 14, 1.0)]), 'lobo_c', 2.4, 1, 'pelo', an, 3); t.fios([(an[0] - 6, an[1] + 4), (an[0] - 18 - w, an[1] + 14)], 'lobo_c', (2, 6), 1.4, 5, w)
    def perna(f, r, hx_):
        h_ = (an[0] + hx_, an[1] + 1); pe = (an[0] + f[0] + 4, CHAO - f[1]); calc = (pe[0] - 5, pe[1] - 8); j = joelho(h_, calc, 12, 11, -1)
        t.poe(osso([(h_[0], h_[1], 4.6), (j[0], j[1], 2.7)]), r, 2.5, 1, 'pelo', h_, 8); t.poe(osso([(j[0], j[1], 2.4), (calc[0], calc[1], 1.5), (pe[0] - 1, pe[1] - 1.5, 1.4)]), r, 2.3, .8, sombra=.6)
        t.poe(osso([(pe[0] - 1, pe[1] - 1.2, 1.5), (pe[0] + 4, pe[1] - 1, 1.1)]), r, 2.2, .6, sombra=0); t.fios([(j[0] - 3, j[1]), (j[0] + 2, j[1] + 2)], r, (2, 5), 1.4, 9, w * .5)
        for q in (2, 4, 6): t.px(pe[0] + q, pe[1] - 1, 'garra', 3)
    def braco(om, mao, r, sd_):
        c = joelho(om, mao, 17, 18, 1); t.poe(osso([(om[0], om[1], 4.2), (c[0], c[1], 2.2)]), r, 2.5, 1, 'pelo', om, sd_)
        t.poe(osso([(c[0], c[1], 2.1), (mao[0], mao[1], 1.7)]), r, 2.5, .9, 'pelo', c, sd_ + 1, sombra=.8); t.fios([(c[0] - 1, c[1] + 1), ((c[0] + mao[0]) / 2, (c[1] + mao[1]) / 2 + 1)], r, (3, 9), 1.5, sd_, w, .8)
        a = math.atan2(mao[1] - c[1], mao[0] - c[0])
        t.poe(osso([(mao[0], mao[1], 2.1), (mao[0] + math.cos(a) * 2.5, mao[1] + math.sin(a) * 2.5, 1.7)]), r, 2.2, .8, sombra=0)
        for i, q in enumerate((-.75, -.2, .35, .85)): z = (mao[0] + math.cos(a + q) * 3.4, mao[1] + math.sin(a + q) * 3.4); t.risco([z, (z[0] + math.cos(a + q * .5) * (5.5 - (i in (0, 3))), z[1] + math.sin(a + q * .5) * (5.5 - (i in (0, 3))))], 'garra', [3, 4, 3, 2][i])
    m1, m2 = {0: ((60, 62), (47, 63)), 1: ((52, 48), (38, 52)), 2: ((60, 6), (50, 3)), 3: ((84, 50), (78, 58)), 4: ((78, 62), (66, 66))}[g]
    if e: m1, m2 = {1: ((62, 66), (50, 67)), 2: ((66, 62), (24, 62)), 3: ((70, 58), (18, 58)), 4: ((58, 60), (44, 62))}[e]
    if p['anda'] is not None: s_ = [6, 1, -5, 0][p['anda']]; m1 = (60 - s_, 62); m2 = (48 + s_, 62)
    om = T([(47, 27)])[0]; om2 = T([(54, 26)])[0]
    braco(om2, m1, 'lobo_c', 21); perna(f2, 'lobo_c', 3)
    # corpo: um arco de costelas e pelo, com a cintura muito fina
    corpo = T([(33, 50), (31, 42), (34, 32), (39, 22), (47, 16), (56, 17), (60, 24), (57, 33), (49, 37), (43, 42), (41, 50)])
    t.tufos(T([(33, 38), (38, 24), (47, 16), (55, 16)]), 'lobo', (4, 8), 2.5, 31, -125 + inc, 2.7, 1.9)
    t.poe(rasga(bolha(corpo), 1.2, 4, an), 'lobo', 2.7, 1.2, 'pelo', an, 12, inc + 20, r=9)
    for q in range(4): c0 = T([(46 - q * 1.2, 32 + q * 3), (52 - q * 2.2, 33.5 + q * 2.6)]); t.risco(c0, 'lobo', .6, so=True); t.risco([(x, y - 1) for x, y in c0], 'lobo', 3.9, so=True, seed=q, falha=.3)
    t.fios(T([(44, 36), (52, 35), (57, 31)]), 'lobo_c', (2, 7), 2.0, 41, w)
    perna(f1, 'lobo', -1)
    t.poe(rasga(bolha([(an[0] - 6, an[1] - 4), (an[0] + 5, an[1] - 5), (an[0] + 6, an[1] + 2), (an[0] - 7, an[1] + 3)]), .6, 5, an), 'lona', 2.4, .8, 'pano', an, 6); t.fios([(an[0] - 7, an[1] + 2), (an[0] + 6, an[1] + 2)], 'lona', (3, 12), 2.2, 51, w, .85)
    # cabeça: um focinho comprido demais
    cg = inc + {0: 6, 1: 14, 2: 4, 3: 8, 4: 10}[g] + {0: 0, 1: 10, 2: -34, 3: -40, 4: 0}[e]; cb = T([(59, 19)])[0]; C = lambda q: rot([(x + 59, y + 19) for x, y in q], (59, 19), cg, (cb[0] - 59, cb[1] - 19)); ab = 9 if g == 3 or e in (2, 3) else 5 if g == 2 else 2
    for ex, r in ((3, 'lobo_c'), (-2, 'lobo')): t.poe(poli(C([(ex - 3, -4), (ex - 7, -17), (ex + 3, -6)])), r, 2.6, .9)
    if ab > 3: t.poe(poli(C([(5, 1), (22, 1), (20, ab * .7), (5, 5)])), 'vazio', 1, 0)
    t.poe(poli(C([(1, 3), (8, 3 + ab * .5), (20, 1 + ab), (21, 2.4 + ab), (9, 6 + ab * .6), (0, 7)])), 'lobo_c', 2.5, .8, sombra=.5)
    t.poe(rasga(bolha(C([(-6, 2), (-5, -5), (2, -7), (9, -4), (22, -2.6), (24, .4), (20, 2), (8, 3), (0, 6)])), .4, 7, cb), 'lobo', 3.0, 1, 'pele', cb, 14, cg, r=5)
    t.poe(poli(C([(9, -3), (23, -2.4), (24, .6), (19, 2), (10, 2)])), 'osso', 2.9, 1, 'pele', cb, 4, cg, sombra=0, r=3)
    for q in range(5): a_, b_ = C([(10 + q * 2.6, 2), (10.4 + q * 2.6, 4.2 if q % 2 else 5)]); t.risco([a_, b_], 'osso', 4.6)
    if ab > 3:
        for q in range(4): a_, b_ = C([(11 + q * 2.6, 1.5 + ab * .75), (11 + q * 2.6, -1 + ab * .75)]); t.risco([a_, b_], 'osso', 4.2)
    n_ = C([(23, -2), (24, -1)]); t.risco(n_, 'vazio', 0)
    ol = C([(4.4, -2.2), (6, -1.6)]); t.risco([C([(2, -2.5)])[0], C([(8, -.8)])[0]], 'vazio', 0, so=True)
    if p['bri'] > .1: t.risco(ol, 'brasa', 4.6, True); t.px(ol[0][0] - 1, ol[0][1], 'brasa', 2, True)
    t.tufos(C([(-6, 3), (-2, 7), (3, 8)]), 'lobo', (4, 8), 2.4, 35, 100, 2.2, 1.6)
    # a lanterna, ao pescoço
    la = T([(58, 31)])[0]; la = (la[0] + 2 - w, la[1] + 4)
    t.risco([T([(57, 25)])[0], la], 'ferro', 3); t.poe(poli([(la[0] - 3, la[1]), (la[0] + 3, la[1]), (la[0] + 2.4, la[1] + 7), (la[0] - 2.4, la[1] + 7)]), 'ferro', 2, 1)
    t.risco([(la[0] - 2, la[1] - 1), (la[0] + 1, la[1] - 1)], 'ferro', 4)
    if p['bri'] > .1:
        for q in range(1, 6): t.risco([(la[0] - 2, la[1] + q), (la[0] + 1, la[1] + q)], 'brasa', 5 if q in (2, 3) else 4, True)
    braco(om, m2, 'lobo', 25)
    return t.fim()


def cogumelo(p):
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; inc = p['inc'] * .7
    aba = {0: 0, 1: -4, 2: 6, 3: 2, 4: 0}[e]; alt = {0: 0, 1: 7, 2: -5, 3: -3, 4: 0}[e]; cx, cy = 47 + inc * .3, 34. + b + alt; o = (47, 60)
    f1, f2 = ((4, 0), (-5, 0)) if p['anda'] is None else passo_(p['anda'])
    T = lambda q: rot(q, o, inc)
    # raízes a fazer de pernas
    for i, (dx, f, r) in enumerate([(-7, f2, 'carne'), (9, f1, 'carne'), (1, (f2[0] * .6, f2[1]), 'carne'), (-2, (f1[0] * .6, f1[1]), 'carne')]):
        q = (47 + dx * .5, 54 + b); pe = (47 + dx * 1.5 + f[0], CHAO - f[1]); md = ((q[0] + pe[0]) / 2 + dx * .5, (q[1] + pe[1]) / 2 - 2)
        t.poe(osso([(q[0], q[1], 3), (md[0], md[1], 1.7), (pe[0], pe[1] - 1, 1.1), (pe[0] + (3 if dx > 0 else -3), pe[1], .8)]), r, 1.6 + i * .35, .9, 'casca', q, 60 + i)
        t.risco([(pe[0], pe[1] - 1), (pe[0] - 4, pe[1])], r, 1.5); t.risco([(pe[0], pe[1] - 1), (pe[0] + 4, pe[1])], r, 1.8)
    def braco(om, mao, s_, k, lado=1):
        c = joelho(om, mao, 15, 16, lado); t.poe(osso([(om[0], om[1], 2.6), (c[0], c[1], 1.5), (mao[0], mao[1], 1.6)]), 'carne', k, .9, 'casca', om, s_); t.fios([(c[0], c[1]), mao], 'carne', (1, 5), 1.4, s_, w, .5)
        a = math.atan2(mao[1] - c[1], mao[0] - c[0])
        for q in (-.8, -.25, .3, .8): t.risco([mao, (mao[0] + math.cos(a + q) * 5, mao[1] + math.sin(a + q) * 5), (mao[0] + math.cos(a + q * .5) * 8, mao[1] + math.sin(a + q * .5) * 8)], 'carne', k + .3)
    m1, m2 = {0: ((69, 58), (24, 62)), 1: ((66, 42), (28, 48)), 2: ((70, 24), (34, 26)), 3: ((88, 50), (76, 56)), 4: ((80, 62), (64, 62))}[g]
    if e: m1, m2 = {1: ((62, 66), (32, 66)), 2: ((84, 40), (10, 40)), 3: ((88, 34), (8, 34)), 4: ((72, 58), (24, 58))}[e]
    if p['anda'] is not None: s_ = [4, 0, -4, 0][p['anda']]; m1 = (69 + s_, 58); m2 = (25 + s_, 62)
    braco(T([(56, 44 + b)])[0], m1, 71, 1.9)
    # o corpo é quase só escuro
    t.poe(rasga(bolha(T([(38, 36), (36, 48), (41, 57), (48, 60), (55, 57), (59, 47), (57, 36)])), .8, 61, o), 'carne', 1.7, 1.1, 'pano', o, 62, inc, r=8)
    t.poe(bolha(T([(44, 38), (42, 47), (48, 54), (56, 52), (59, 44), (57, 37)])), 'vazio', 1.4, .8, sombra=0, r=6)
    if p['bri'] > .1:
        for x, y, r_ in ((55, 45, 1.6), (49, 43.5, 1.1), (52, 49.5, .8)): q = T([(x, y + b)])[0]; t.pinta(elipse(q[0], q[1], r_ + .6, r_ + .3), 'verde', 2, True); t.pinta(elipse(q[0], q[1], r_, r_), 'verde', 4 if p['bri'] > .5 else 2, True)
    # as lâminas por baixo do chapéu, penduradas como um véu
    ch = lambda q: rot([(cx + x, cy + y) for x, y in q], (cx, cy), inc * .8)
    t.poe(bolha(ch([(-26 - aba, 2), (0, 6), (27 + aba, 2), (20, 8), (0, 10), (-20, 8)])), 'carne', 1.3, .5, 'pano', (cx, cy), 63, r=4)
    lon = (4, 13) if e != 2 else (2, 6)
    t.fios(ch([(-25 - aba, 4), (-12, 8), (-7, 8)]), 'carne', lon, 2.4, 64, w * 1.3, .8); t.fios(ch([(14, 8), (26 + aba, 3)]), 'carne', lon, 2.2, 65, w * 1.3, .8); t.fios(ch([(-7, 8), (14, 8)]), 'carne', (1, 5), 2.0, 66, w, .6)
    chap = ch([(-29 - aba, 5), (-25 - aba, -6), (-14, -17 - aba * .6), (-1, -23 - aba), (12, -19 - aba * .6), (24 + aba, -7), (29 + aba, 4), (20, 3), (8, 5), (-6, 4), (-18, 6)])
    t.poe(rasga(bolha(chap), 1.0, 67, (cx, cy), (4, 3)), 'chapeu', 2.7, 1.3, 'pele', (cx, cy), 68, inc, r=13, amp=1.2)
    for i, (x, y, a_, b_) in enumerate([(-15, -9, 4.2, 2.8), (-2, -16, 3.4, 2.4), (9, -8, 3.8, 3.2), (20, -4, 2.2, 1.8), (-23, -1, 2.2, 1.6), (-6, -4, 2.2, 1.6), (1, -9, 1.2, 1)]):
        q = ch([(x * (1 + aba * .02), y - aba * .3)])[0]; mk = rasga(elipse(q[0], q[1], a_, b_, -10), .7, 70 + i, q, (2, 2)); t.poe(mk, 'osso', 2.8, .9, 'pele', q, 71 + i, sombra=1.2, r=3); 
    # os pequenos que lhe crescem em cima
    for x, y, l, a_ in ((-19, -11, 6, 3.2), (-23, -8, 4, 2.2), (15, -16, 5, 2.6)):
        q = ch([(x, y), (x - 1, y - l)]); t.risco(q, 'osso', 2.5); t.risco([(q[0][0] + 1, q[0][1]), (q[1][0] + 1, q[1][1])], 'osso', 1.5); t.poe(elipse(q[1][0] + .5, q[1][1], a_, a_ * .62) & (YY < q[1][1] + 1.2), 'garra', 3.2, 1, sombra=0)
    t.fios(ch([(-28 - aba, 5), (-18, 6)]), 'chapeu', (1, 5), 1.2, 74, w, .5); t.fios(ch([(20, 4), (28 + aba, 5)]), 'chapeu', (1, 5), 1.0, 75, w, .5)
    braco(T([(38, 46 + b)])[0], m2, 72, 2.7, 1 if g in (2, 3, 4) or e in (2, 3) else 1)
    if g == 3 or e == 3:
        for i in range(30 if e else 14):
            a = h1(i, 80) * 6.28 if e else -1.0 + 1.6 * h1(i, 80); d = 12 + 26 * h1(i, 81); q = (cx + math.cos(a) * d * 1.5, cy - 8 + math.sin(a) * d * .8) if e else (72 + math.cos(a) * d * .8, 52 + math.sin(a) * d * .6)
            t.px(q[0], q[1], 'verde', 4 if i % 3 else 2.4, True)
            if i % 4 == 0: t.px(q[0] + 1, q[1], 'verde', 3, True)
    return t.fim()


def golem(p):
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; inc = p['inc'] + {0: 0, 1: -6, 2: -14, 3: 22, 4: 16}[e]; an = (44., 50. + b)
    f1, f2 = ((6, 0), (-7, 0)) if p['anda'] is None else passo_(p['anda']); T = lambda q: rot(q, an, inc); viva = p['bri'] > .1
    def pedra(q, r, k, s_, rasg=.7): t.poe(rasga(poli(q), rasg, s_, q[0], (3, 3)), r, k, 1.15, 'pedra', q[0], s_, r=5)
    def fogo(q, k=3): 
        if viva: t.risco(q, 'brasa', k, True, True)
    def junta(q, r_): 
        t.pinta(elipse(q[0], q[1], r_, r_), 'brasa' if viva else 'basalto_c', 2 if viva else 1, viva)
        if viva: t.pinta(elipse(q[0], q[1], r_ * .5, r_ * .5), 'brasa', 4, True)
    def perna(f, r, hx_, s_):
        h_ = (an[0] + hx_, an[1] + 1); pe = (an[0] + hx_ + f[0], CHAO - f[1]); j = joelho(h_, (pe[0], pe[1] - 4), 10, 10, -1); junta(h_, 2.4); junta(j, 1.8)
        c = ((h_[0] + j[0]) / 2, (h_[1] + j[1]) / 2); pedra([(c[0] - 4, c[1] - 4), (c[0] + 3, c[1] - 5), (c[0] + 5, c[1] + 2), (c[0] + 1, c[1] + 5), (c[0] - 4, c[1] + 3)], r, 2.6, s_)
        c = ((pe[0] + j[0]) / 2, (pe[1] + j[1]) / 2); pedra([(c[0] - 3, c[1] - 4), (c[0] + 3, c[1] - 4), (c[0] + 4, c[1] + 3), (c[0] - 3, c[1] + 4)], r, 2.5, s_ + 1); pedra([(pe[0] - 5, pe[1]), (pe[0] - 4, pe[1] - 5), (pe[0] + 3, pe[1] - 5), (pe[0] + 7, pe[1] - 2), (pe[0] + 7, pe[1])], r, 2.4, s_ + 2, .3)
    def braco(om, mao, r, s_):
        c = joelho(om, mao, 18, 17, 1); junta(om, 2.6); junta(c, 2.0); a = math.degrees(math.atan2(c[1] - om[1], c[0] - om[0])); P = lambda q, o_, a_: rot([(o_[0] + x, o_[1] + y) for x, y in q], o_, a_)
        for f_, l, h_ in ((.32, 5, 4.4), (.74, 3.4, 3.2)): o_ = (om[0] + (c[0] - om[0]) * f_, om[1] + (c[1] - om[1]) * f_); pedra(P([(-l, -h_ + 1), (l - 1, -h_), (l, h_ - 1), (-l + 1, h_)], o_, a), r, 2.8, s_)
        a = math.degrees(math.atan2(mao[1] - c[1], mao[0] - c[0]))
        o_ = (c[0] + (mao[0] - c[0]) * .42, c[1] + (mao[1] - c[1]) * .42); pedra(P([(-4, -3), (4, -4.6), (5, 4), (-4, 3)], o_, a), r, 2.7, s_ + 1)
        junta((c[0] + (mao[0] - c[0]) * .72, c[1] + (mao[1] - c[1]) * .72), 1.6); pedra(P([(-4, -5), (2, -7), (7, -5), (8, 1), (7, 6), (-1, 7), (-5, 3)], mao, a), r, 2.9, s_ + 2)
        q = P([(1, -4), (3, -1), (2, 2), (5, 4)], mao, a); fogo(q, 3)
    m1, m2 = {0: ((67, 60), (28, 62)), 1: ((62, 38), (22, 42)), 2: ((56, 7), (34, 6)), 3: ((85, 60), (74, 64)), 4: ((80, 66), (68, 67))}[g]
    if e: m1, m2 = {1: ((66, 32), (26, 34)), 2: ((60, 5), (40, 4)), 3: ((84, 68), (70, 69)), 4: ((82, 68), (68, 69))}[e]
    if p['anda'] is not None: s_ = [5, 0, -5, 0][p['anda']]; m1 = (66 - s_, 60); m2 = (29 + s_, 62)
    om1, om2 = T([(58, 25), (33, 26)]); braco(om1, m1, 'basalto_c', 101); perna(f2, 'basalto_c', -5, 107); perna(f1, 'basalto', 5, 111)
    # o peito: uma fornalha com as paredes rachadas
    for q in range(3): c = T([(44 - q * .5, 48 - q * 4)])[0]; pedra([(c[0] - 5 + q, c[1] - 2), (c[0] + 5 - q * .5, c[1] - 2), (c[0] + 4, c[1] + 2), (c[0] - 4, c[1] + 2)], 'basalto_c', 2.3, 120 + q, .3)
    pt = T([(27, 22), (32, 13), (44, 10), (57, 12), (64, 21), (61, 32), (52, 40), (39, 40), (30, 33)]); pedra(pt, 'basalto', 2.8, 124, 1.2)
    boca = T([(41, 24), (47, 20), (56, 21), (58, 28), (52, 35), (44, 34)])
    if viva:
        m = rasga(poli(boca), .8, 126, an, (2, 2)); t.pinta(m, 'brasa', 1, True); m = rasga(poli(rot(boca, T([(50, 28)])[0], 0, (0, 1), .72)), .8, 127, (w, 0), (2, 2)); t.pinta(m, 'brasa', 3, True); m = rasga(poli(rot(boca, T([(50, 28)])[0], 0, (0, 2), .4)), .6, 128, (w, 0), (2, 2)); t.pinta(m, 'brasa', 5, True)
    else: t.poe(poli(boca), 'vazio', 1, .3)
    for x in (45, 50, 55): t.risco(T([(x, 19), (x + .5, 36)]), 'basalto_c', 1.2); t.risco(T([(x + 1, 20), (x + 1.5, 35)]), 'basalto', 3)
    for q in ([(32, 17), (35, 21), (33, 26), (37, 31)], [(38, 13), (41, 17), (39, 21)], [(59, 15), (61, 20)], [(37, 31), (40, 37)]): fogo(T(q), 3 if q[0][0] < 40 else 2)
    # as chaminés e a cabeça
    for x, l, s_ in ((33, 10, 130), (38, 6, 131)): pedra(T([(x - 3, 15), (x - 2, 14 - l), (x + 2, 13 - l), (x + 3, 14)]), 'basalto_c', 2.6, s_, .5); fogo(T([(x - 1.4, 14 - l), (x + 1.4, 13.6 - l)]), 3)
    cb = T([(56, 11)])[0]; cg = inc * .6 + (8 if g >= 3 else 0); C = lambda q: rot([(cb[0] + x, cb[1] + y) for x, y in q], cb, cg); pedra(C([(-5, 3), (-6, -4), (-1, -8), (6, -7), (9, -2), (8, 3), (2, 5)]), 'basalto', 3.0, 134, .7)
    pedra(C([(1, 3), (9, 2), (8, 6), (2, 7)]), 'basalto_c', 2.6, 135, .3); t.risco(C([(1, -2), (8, -2.4)]), 'vazio', 0, so=True); fogo(C([(3, -2), (7, -2.2)]), 5)
    if e in (2, 3) or g == 3: fogo(C([(2, 2.6), (8, 2)]), 4)
    if viva:
        for i in range(7): a = T([(35, 3)])[0]; t.px(a[0] + (h1(i, 140) - .5) * 9 - w * i * .6 + b, a[1] - 1 - i * 1.1 + b * 2, 'brasa', 4 - i * .5, True)
    braco(om2, m2, 'basalto', 104)
    if e == 3 or g == 3:
        for i in range(16): t.px(74 + (h1(i, 141) - .5) * 34, 73 - h1(i, 142) * 14, 'brasa', 3 + h1(i, 143) * 2, True)
    return t.fim()


def troll(p):
    """Um monte de pelo e gelo, com pinheiros às costas e um tronco na mão."""
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; inc = p['inc'] * .8 + {0: 0, 1: 14, 2: -10, 3: 12, 4: 6}[e]; an = (42., 56. + b)
    f1, f2 = ((4, 0), (-6, 0)) if p['anda'] is None else passo_(p['anda']); T = lambda q: rot(q, an, inc)
    def perna(f, hx_, r, s_):
        pe = (an[0] + hx_ + f[0], CHAO - f[1]); t.poe(osso([(an[0] + hx_, an[1] + 2, 6), (pe[0], pe[1] - 6, 4.4), (pe[0] + 1, pe[1] - 2.4, 4)]), r, 2.4, 1, 'pelo', pe, s_); t.fios([(pe[0] - 5, pe[1] - 9), (pe[0] + 5, pe[1] - 9)], r, (3, 7), 2.0, s_, 0, .7)
        t.poe(osso([(pe[0] - 2, pe[1] - 1.8, 2), (pe[0] + 7, pe[1] - 1.4, 1.6)]), 'pele', 2.4, .8, sombra=.5)
        for q in (4, 6, 8): t.px(pe[0] + q, pe[1] - 1, 'osso', 3)
    def braco(om, mao, r, s_):
        c = joelho(om, mao, 20, 19, 1); t.poe(osso([(om[0], om[1], 6), (c[0], c[1], 4.2)]), r, 2.6, 1, 'pelo', om, s_); t.poe(osso([(c[0], c[1], 4.4), (mao[0], mao[1], 3.6)]), r, 2.7, 1, 'pelo', c, s_ + 1, sombra=.8)
        t.fios([(om[0] - 4, om[1] + 4), (c[0] - 3, c[1] + 3), (mao[0] - 2, mao[1] + 1)], r, (3, 11), 2.0, s_, w, .85); t.poe(elipse(mao[0], mao[1], 3.6, 3.4), 'pele', 2.6, 1, sombra=.8)
        a = math.atan2(mao[1] - c[1], mao[0] - c[0])
        for q in (-.7, -.1, .5): t.poe(osso([(mao[0] + math.cos(a + q) * 2, mao[1] + math.sin(a + q) * 2, 1.4), (mao[0] + math.cos(a + q) * 6, mao[1] + math.sin(a + q) * 6, 1.0)]), 'pele', 2.6 - q, .8, sombra=0)
    m1, m2 = {0: ((74, 58), (30, 66)), 1: ((60, 22), (28, 50)), 2: ((46, 8), (26, 44)), 3: ((70, 60), (34, 60)), 4: ((69, 64), (32, 64))}[g]; tr = {0: -62, 1: -120, 2: -158, 3: 14, 4: 24}[g]
    if e: m1, m2 = {1: ((72, 68), (58, 70)), 2: ((62, 8), (44, 8)), 3: ((86, 34), (74, 30)), 4: ((80, 54), (62, 58))}[e]
    if p['anda'] is not None: s_ = [4, 0, -4, 0][p['anda']]; m1 = (73 - s_, 57); m2 = (30 + s_, 66)
    om1, om2 = T([(60, 34), (32, 36)])
    if not e:
        # o tronco arrancado
        P = lambda q: rot([(m1[0] + x, m1[1] + y) for x, y in q], m1, tr); t.poe(rasga(poli(P([(-8, -2), (16, -4), (30, -5), (33, 0), (29, 5), (15, 3.4), (-8, 2)])), .8, 201, m1), 'couro', 2.8, 1.1, 'casca', m1, 202, tr)
        for x, y, x2, y2 in ((14, -3, 19, -10), (22, 4, 27, 9), (30, -3, 36, -7), (31, 2, 37, 3), (30, 4, 34, 9)): t.risco(P([(x, y), (x2, y2)]), 'couro', 2.4); t.risco(P([(x + 1, y), (x2, y2)]), 'couro', 1.4)
        t.risco(P([(8, -3), (28, -5)]), 'neve', 4.4, so=True, seed=5, falha=.35)
    braco(om1, m1, 'neve', 211); perna(f2, -7, 'neve', 212)
    t.poe(rasga(bolha(T([(23, 50), (20, 38), (25, 23), (37, 13), (51, 12), (62, 20), (68, 32), (66, 46), (58, 58), (44, 62), (30, 60)])), 1.6, 213, an, (3, 4)), 'neve', 2.9, 1.3, 'pelo', an, 214, inc, r=13, amp=1.1)
    # neve velha às costas e dois pinheiros que lá nasceram
    t.poe(rasga(bolha(T([(21, 36), (26, 21), (38, 11), (51, 10), (48, 15), (38, 18), (30, 27), (26, 38)])), 1.2, 215, an, (3, 3)), 'neve', 4.4, .7, sombra=.7, r=4); t.fios(T([(26, 37), (30, 28), (38, 19), (48, 16)]), 'neve', (1, 6), 4.6, 216, 0, .7)
    for x, y, h_, s_ in ((30, 21, 15, 220), (39, 14, 11, 221)):
        q = T([(x, y)])[0]; t.risco([q, (q[0] + w * .3, q[1] - h_)], 'couro', 2)
        for i in range(4): yy = q[1] - 2 - i * h_ / 4.6; l = 5.5 - i * 1.25; xx = q[0] + w * .3 * i / 4; t.poe(poli([(xx - l, yy), (xx, yy - h_ / 2.6), (xx + l, yy), (xx, yy + 1.2)]), 'pinho', 2.7, 1.1, 'musgo', q, s_ + i, sombra=.6); t.risco([(xx - l * .6, yy - 1.6), (xx - 1, yy - h_ / 3.6)], 'neve', 4.6, so=True, seed=i, falha=.4)
    # a cara, metida para dentro do pelo
    cg = inc * .5; cb = T([(63, 30)])[0]; C = lambda q: rot([(cb[0] + x, cb[1] + y) for x, y in q], cb, cg); ab = 5 if g in (2, 3) or e in (2, 3) else 0
    t.poe(rasga(bolha(C([(-8, -7), (0, -10), (8, -6), (9, 4), (4, 12 + ab), (-5, 11 + ab), (-10, 3)])), .7, 230, cb), 'vazio', 1.6, .6, sombra=1, r=5)
    t.poe(bolha(C([(-6, 5 + ab), (2, 6 + ab), (10, 4 + ab), (10, 10 + ab), (3, 14 + ab), (-6, 12 + ab)])), 'pele', 2.8, 1.1, 'pele', cb, 231, r=4); t.poe(bolha(C([(1, -4), (6, -4), (11, 2), (8, 4), (2, 3)])), 'pele', 3.0, 1.1, sombra=.8, r=3)
    if ab: t.pinta(poli(C([(-5, 4), (9, 4), (9, 5 + ab), (-5, 6 + ab)])), 'vazio', 0)
    for x, h_ in ((-4, 7), (8, 8)): t.poe(poli(C([(x - 1.5, 7 + ab), (x + 1.6, 7 + ab), (x + (1.6 if x > 0 else -1), 7 + ab - h_)])), 'osso', 3.8, 1, sombra=.6)
    if p['bri'] > .1:
        for x, y, r_ in ((-3, -3, 1.9), (3, -5, 1.2)): q = C([(x, y)])[0]; t.pinta(elipse(q[0], q[1], r_ + .7, r_ + .5), 'gelo', 1, True); t.pinta(elipse(q[0], q[1], r_, r_ * .8), 'gelo', 4, True); t.px(q[0], q[1], 'gelo', 5, True)
    t.fios(C([(-10, -8), (0, -12), (9, -8)]), 'neve', (3, 7), 3.4, 232, w, .7); t.fios(T([(24, 58), (40, 62), (58, 57)]), 'neve', (3, 9), 2.0, 233, w, .85); perna(f1, 8, 'neve', 234)
    for i, x in enumerate((27, 36, 47, 55)): q = T([(x, 58 + (i % 2))])[0]; t.risco([q, (q[0], q[1] + 5 + i % 2 * 3)], 'gelo', 4, True); t.px(q[0] + 1, q[1] + 1, 'gelo', 2, True)
    if e in (1, 2, 3):
        o_ = {1: (72, 71), 2: (54, 4), 3: (94, 24)}[e]; t.poe(rasga(poli([(o_[0] - 9, o_[1] + 1), (o_[0] - 6, o_[1] - 6), (o_[0] + 3, o_[1] - 7), (o_[0] + 9, o_[1] - 2), (o_[0] + 7, o_[1] + 5), (o_[0] - 4, o_[1] + 6)]), .8, 240, o_), 'pedra', 2.8, 1.2, 'pedra', o_, 241); t.risco([(o_[0] - 5, o_[1] - 5), (o_[0] + 4, o_[1] - 6)], 'neve', 5, so=True, seed=3, falha=.3)
    braco(om2, m2, 'neve', 217)
    return t.fim()


def minotauro(p):
    """Um crânio de touro num corpo de guedelhas, com as correntes ainda presas."""
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; inc = p['inc'] + {0: 0, 1: 10, 2: 38, 3: 40, 4: 4}[e]; an = (38., 48. + b + (3 if e in (2, 3) else 0))
    f1, f2 = ((4, 0), (-6, 0)) if p['anda'] is None else passo_(p['anda'])
    if e == 2: f1, f2 = (14, 2), (-15, 5)
    if e == 3: f1, f2 = (-11, 4), (12, 0)
    T = lambda q: rot(q, an, inc)
    def perna(f, hx_, r, s_):
        h_ = (an[0] + hx_, an[1]); pe = (h_[0] + f[0], CHAO - f[1]); cal = (pe[0] - 4, pe[1] - 9); j = joelho(h_, cal, 11, 10, -1); t.poe(osso([(h_[0], h_[1], 5.4), (j[0], j[1], 3.2)]), r, 2.5, 1, 'pelo', h_, s_); t.poe(osso([(j[0], j[1], 2.6), (cal[0], cal[1], 1.6), (pe[0], pe[1] - 3, 1.7)]), r, 2.3, .9, sombra=.7)
        t.fios([(j[0] - 3, j[1]), (j[0] + 3, j[1] + 1)], r, (3, 8), 1.8, s_, w, .85); t.poe(poli([(pe[0] - 2.4, pe[1] - 4), (pe[0] + 2, pe[1] - 4), (pe[0] + 4.4, pe[1]), (pe[0] - 2.6, pe[1])]), 'osso', 1.8, 1, sombra=.4)
    def braco(om, mao, r, s_):
        c = joelho(om, mao, 17, 17, 1); t.poe(osso([(om[0], om[1], 5.4), (c[0], c[1], 3.2)]), r, 2.6, 1.1, 'pelo', om, s_); t.poe(osso([(c[0], c[1], 3.2), (mao[0], mao[1], 2.6)]), r, 2.6, 1, 'pele', c, s_ + 1, sombra=.8); t.fios([(om[0] - 3, om[1] + 4), (c[0] - 2, c[1] + 2)], r, (3, 9), 1.8, s_, w, .85)
        a = math.degrees(math.atan2(mao[1] - c[1], mao[0] - c[0])); f_ = (c[0] + (mao[0] - c[0]) * .7, c[1] + (mao[1] - c[1]) * .7); t.poe(poli(rot([(f_[0] - 2, f_[1] - 3.6), (f_[0] + 2, f_[1] - 3.6), (f_[0] + 2, f_[1] + 3.6), (f_[0] - 2, f_[1] + 3.6)], f_, a)), 'ferro', 2.8, 1.2)
        for q in range(5): t.risco([(f_[0] - 1 + w * q * .4, f_[1] + 4 + q * 2.6), (f_[0] - (q % 2) + w * q * .4, f_[1] + 5.2 + q * 2.6)], 'ferro', 3.6 if q % 2 else 2)
        t.poe(elipse(mao[0], mao[1], 3, 2.8), r, 2.4, 1, sombra=.6)
    m1, m2 = {0: ((66, 56), (28, 60)), 1: ((67, 38), (24, 46)), 2: ((57, 13), (30, 40)), 3: ((71, 58), (62, 56)), 4: ((70, 63), (58, 64))}[g]; mc = {0: 74, 1: -66, 2: -164, 3: 20, 4: 40}[g]
    if e: m1, m2 = {1: ((64, 60), (26, 56)), 2: ((46, 66), (26, 58)), 3: ((56, 68), (30, 62)), 4: ((66, 56), (28, 58))}[e]
    if p['anda'] is not None: s_ = [5, 0, -5, 0][p['anda']]; m1 = (65 - s_, 56); m2 = (29 + s_, 60)
    om1, om2 = T([(55, 27), (36, 25)])
    def coluna(o_, a):
        P = lambda q: rot([(o_[0] + x, o_[1] + y) for x, y in q], o_, a); t.poe(rasga(poli(P([(-7, -2.6), (24, -3.6), (24, 3.6), (-7, 2.6)])), .4, 251, o_), 'pedra', 3.2, 1.3, 'pedra', o_, 252, a, r=3)
        for y in (-1.4, 1.2): t.risco(P([(-5, y), (22, y)]), 'pedra', 1.6, so=True, seed=4, falha=.15)
        t.poe(rasga(poli(P([(22, -6), (27, -7), (31, -4), (29, 0), (32, 4), (27, 6.6), (22, 6)])), .8, 253, o_, (2, 2)), 'pedra', 3.4, 1.2, 'pedra', o_, 254, a, r=4)
    if not e: coluna(m1, mc)
    braco(om1, m1, 'couro_c', 261); perna(f2, -4, 'couro_c', 262)
    # rabo, cintura e trapos
    q = (an[0] - 5, an[1] - 1); t.risco(curva([q, (q[0] - 8, q[1] + 3), (q[0] - 12 - w, q[1] + 13), (q[0] - 10 - w * 2, q[1] + 18)], 5, False), 'couro_c', 2); t.fios([(q[0] - 12 - w * 1.6, q[1] + 15), (q[0] - 8 - w * 1.6, q[1] + 16)], 'couro_c', (4, 7), 1.6, 263, w, 1)
    t.poe(rasga(bolha(T([(33, 50), (31, 41), (28, 32), (30, 20), (39, 12), (50, 11), (59, 17), (61, 28), (54, 37), (46, 43), (44, 50)])), 1.2, 264, an), 'couro', 2.7, 1.3, 'pelo', an, 265, inc, r=10)
    perna(f1, 4, 'couro', 266)
    t.poe(rasga(poli([(an[0] - 7, an[1] - 4), (an[0] + 7, an[1] - 5), (an[0] + 8, an[1] + 1), (an[0] - 7, an[1] + 2)]), .4, 267, an), 'ferro', 2.2, 1); t.fios([(an[0] - 6, an[1] + 1), (an[0] + 7, an[1] + 1)], 'carmim', (6, 17), 2.8, 268, w, .8)
    # a juba, a cair por todo o lado
    t.poe(rasga(bolha(T([(36, 13), (46, 5), (58, 8), (65, 18), (64, 30), (55, 34), (46, 30), (38, 24)])), 1.6, 269, an, (2.4, 3)), 'couro_c', 2.9, 1.2, 'pelo', an, 270, inc, r=8, amp=1.2); t.fios(T([(38, 24), (48, 31), (58, 34), (65, 28)]), 'couro_c', (4, 13), 2.4, 271, w, .9); t.tufos(T([(32, 22), (38, 12), (47, 5)]), 'couro_c', (4, 8), 2.6, 272, -130 + inc, 2.6, 1.8)
    # o crânio
    cb = T([(62, 18)])[0]; cg = inc * .55 + {0: 24, 1: 34, 2: 4, 3: 30, 4: 34}[g] + {0: 0, 1: 22, 2: 18, 3: 14, 4: -26}[e]; C = lambda q: rot([(cb[0] + x, cb[1] + y) for x, y in q], cb, cg)
    def corno(q, k): 
        z = curva(C(q), 5, False); n = len(z) - 1
        for i in range(n): f_ = i / n; t.poe(osso([(z[i][0], z[i][1], 2.5 * (1 - f_) + .5), (z[i + 1][0], z[i + 1][1], 2.5 * (1 - f_ - 1 / n) + .5)]), 'osso', k - 1.6 * (1 - f_) - (i % 4 == 0) * .8, .9, sombra=0 if i else 1)
    corno([(-1, -5), (3, -13), (12, -17), (20, -14)], 3.6)
    t.poe(rasga(bolha(C([(-7, -4), (0, -8), (8, -5), (17, -2), (21, 2), (19, 6), (10, 6), (2, 7), (-5, 4)])), .3, 280, cb), 'osso', 3.3, 1.2, 'pele', cb, 281, cg, r=5); t.poe(poli(C([(2, 7), (18, 7), (17, 10), (4, 11)])), 'osso', 2.2, 1, sombra=.8)
    t.pinta(poli(C([(3, -3), (8, -2), (8, 2), (4, 2)])), 'vazio', 0, so=True); t.risco(C([(17, 0), (19, 2)]), 'vazio', 0, so=True); t.risco(C([(9, 0), (14, 1.4)]), 'osso', 1.6, so=True, seed=2, falha=.3)
    for x in range(8, 19, 2): t.risco(C([(x, 6), (x, 8)]), 'vazio', 1, so=True)
    if p['bri'] > .1:
        q = C([(6, -.4)])[0]; t.px(q[0], q[1], 'carmim', 5, True); t.px(q[0] + 1, q[1], 'carmim', 4, True); t.px(q[0], q[1] + 1, 'carmim', 3, True)
        if e or g in (1, 2):
            for i in range(6): q = C([(21 + i * 1.6, 3 - i * .6)])[0]; t.px(q[0], q[1] - (i % 2) * 2, 'carmim', 4 - i * .4, True)
    corno([(-3, -4), (-5, -12), (2, -20), (11, -21)], 4.2)
    t.fios(C([(-6, -5), (0, -8), (4, -6)]), 'couro_c', (3, 6), 2.4, 282, w, .8)
    braco(om2, m2, 'couro', 283)
    return t.fim()


def escorpiao(p):
    """Carapaça preta com ouro dos sacerdotes; o veneno é a única coisa que brilha."""
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; dy = {0: 0, 1: 9, 2: 22, 3: -4, 4: 0}[e] + b * .6; em = {0: 0, 1: 6, 2: 0, 3: -20, 4: -4}[e] + {0: 0, 1: -4, 2: -8, 3: 5, 4: 3}[g]; an = (40., 56. + dy); T = lambda q: rot([(x, y + dy) for x, y in q], an, em); viva = p['bri'] > .1
    mor = p.get('morto')
    def perna(i, frente):
        r = 'casca' if frente else 'casca_c'; bx = 27 + i * 9 + (0 if frente else 3); o_ = T([(bx, 58)])[0]; k = p['anda']; mexe = 0 if k is None else [3, 0, -3, 0][(k + i * 2 + (not frente) * 2) % 4]; sobe = 0 if k is None else [0, 0, 0, 3][(k + i * 2 + (not frente) * 2) % 4]; ab_ = (i - 1.5) * 11 + (-2 if i < 2 else 2)
        pe = (bx + ab_ + mexe + (2 if frente else 0), CHAO - sobe + (0 if frente else -3)); j = (o_[0] + ab_ * .62, o_[1] - 15 + abs(i - 1.5) * 2 + (0 if frente else -2))
        if mor: pe = (bx + ab_ * .6, 46 - i % 2 * 3); j = (bx + ab_ * .9, 52)
        t.poe(osso([(o_[0], o_[1], 2.4), (j[0], j[1], 1.9)]), r, 3.2, 1, sombra=1.4, r=2); t.poe(osso([(j[0], j[1], 1.8), (j[0] + (pe[0] - j[0]) * .55, j[1] + (pe[1] - j[1]) * .5, 1.5), (pe[0], pe[1], .5)]), r, 2.8, 1, sombra=1.2, r=2)
        if frente: t.risco([(j[0] - 1, j[1] - 1), (j[0] + 1, j[1] - 1)], 'ouro', 4)
    def garra(q0, mao, a, ab, r, s_):
        c = joelho(q0, mao, 12, 12, -1); t.poe(osso([(q0[0], q0[1], 2.4), (c[0], c[1], 2.2), (mao[0], mao[1], 2.4)]), r, 2.6, 1, 'casca', q0, s_); P = lambda q: rot([(mao[0] + x, mao[1] + y) for x, y in q], mao, a)
        t.poe(rasga(bolha(P([(-4, -5), (3, -10), (12, -9 - ab * .3), (21, -3 - ab * .9), (24, 1 - ab * .5), (16, -2 - ab * .4), (9, 0), (8, 6), (1, 7), (-5, 3)])), .3, s_, mao), r, 3.0, 1.2, 'casca', mao, s_ + 1, a, r=4); t.poe(poli(P([(5, 1), (13, 3 + ab * .4), (21, ab * .8), (13, 7 + ab * .6), (3, 7)])), r, 2.4, 1, sombra=.8)
        t.risco(P([(1, -6), (8, -7), (15, -6 - ab * .4)]), 'ouro', 3.6, so=True, seed=s_, falha=.15)
        for x in (9, 12, 15): t.px(*P([(x, -1 - ab * .5 * (x - 7) / 8)])[0], 'osso', 4)
    for i in range(4): perna(i, False)
    ga = {0: ((76, 54), (70, 62), -4, 5), 1: ((74, 42), (66, 52), -24, 9), 2: ((72, 34), (64, 46), -36, 10), 3: ((79, 54), (76, 63), 8, 0), 4: ((77, 58), (72, 65), 8, 2)}[g]
    if e: ga = {1: ((68, 66), (60, 70), 20, 2), 2: ((70, 82), (60, 84), 0, 0), 3: ((76, 30), (66, 38), -50, 9), 4: ((72, 56), (64, 64), -10, 5)}[e]
    if mor: ga = ((74, 66), (66, 70), 30, 5)
    garra(T([(60, 54)])[0], ga[0], ga[2], ga[3], 'casca_c', 301)
    # a cauda: anéis cada vez mais finos
    ca = {0: [(24, 52), (14, 44), (10, 31), (16, 18), (29, 11), (42, 14)], 1: [(24, 52), (13, 46), (6, 34), (8, 20), (18, 10), (30, 8)], 2: [(24, 52), (12, 47), (4, 36), (3, 22), (10, 10), (21, 5)], 3: [(24, 50), (17, 38), (20, 23), (34, 14), (52, 17), (68, 30)], 4: [(24, 51), (16, 40), (17, 26), (29, 16), (45, 16), (58, 24)]}[g]
    if e == 1: ca = [(24, 52), (14, 46), (12, 34), (18, 22), (30, 17), (42, 22)]
    if mor: ca = [(24, 60), (14, 66), (6, 70), (2, 72), (10, 73), (18, 72)]
    ca = curva(T(ca) if not mor else ca, 3, False); n = len(ca)
    for i in range(n - 1):
        f_ = i / n; r_ = 5.2 - 2.4 * f_; t.poe(osso([(ca[i][0], ca[i][1], r_), (ca[i + 1][0], ca[i + 1][1], r_ - .6)]), 'casca', 2.7 - (i % 2) * .5, 1.2, 'casca', ca[i], 303 + i, sombra=1.2, r=3)
        if i % 3 == 1: a = math.atan2(ca[i + 1][1] - ca[i][1], ca[i + 1][0] - ca[i][0]) + 1.57; t.risco([(ca[i][0] - math.cos(a) * r_, ca[i][1] - math.sin(a) * r_), (ca[i][0] + math.cos(a) * r_, ca[i][1] + math.sin(a) * r_)], 'ouro', 3.4, so=True)
    u, v = ca[-1], ca[-3]; a = math.atan2(u[1] - v[1], u[0] - v[0]); z = (u[0] + math.cos(a) * 3, u[1] + math.sin(a) * 3)
    t.pinta(elipse(z[0], z[1], 5, 4.4), 'rosa', 2, viva); t.pinta(elipse(z[0] - .6, z[1] - .6, 3.6, 3), 'rosa', 3 if viva else 1, viva)
    if viva: t.pinta(elipse(z[0] - 1.2, z[1] - 1.4, 1.5, 1.2), 'rosa', 5, True)
    fe = [z, (z[0] + math.cos(a + .5) * 6, z[1] + math.sin(a + .5) * 6), (z[0] + math.cos(a + 1.1) * 11, z[1] + math.sin(a + 1.1) * 11)]; t.poe(osso([(fe[0][0], fe[0][1], 1.8), (fe[1][0], fe[1][1], 1.3), (fe[2][0], fe[2][1], .4)]) & ~elipse(z[0], z[1], 4.4, 3.8), 'osso', 3.4, 1, sombra=.5)
    if viva:
        for i in range(3): t.px(fe[2][0], fe[2][1] + 2 + i * 3 + b, 'rosa', 4 - i, True)
    # o corpo em placas
    t.poe(rasga(bolha(T([(20, 59), (21, 53), (30, 49), (44, 47), (57, 48), (66, 53), (66, 58), (56, 62), (38, 63), (26, 62)])), .5, 310, an), 'casca_c', 2.4, 1, r=8)
    for i in range(6):
        x = 24 + i * 7; h_ = [5, 7, 8.5, 9.4, 9, 6][i]; t.poe(rasga(bolha(T([(x - 4, 60), (x - 3, 60 - h_), (x + 4, 58.6 - h_), (x + 8, 60 - h_ * .7), (x + 7, 61)])), .4, 311 + i, an), 'casca', 2.8, 1.3, 'casca', (x, 50 + dy), 312 + i, em, sombra=1.6, r=5); t.risco(T([(x - 1, 61.4 - h_), (x + 4, 60.8 - h_)]), 'casca', 5, so=True)
        t.risco(T([(x + 1, 63 - h_), (x + 3, 67 - h_), (x + 1.6, 71 - h_)]), 'ouro', 3.6 if i % 2 else 3, so=True); t.px(*T([(x + 5, 65 - h_)])[0], 'ouro', 2.4, so=True)
    # a cabeça, em cunha, com olhos a mais
    t.poe(rasga(bolha(T([(57, 60), (57, 50), (62, 45), (69, 47), (76, 55), (74, 60), (66, 62)])), .4, 321, an), 'casca', 3.0, 1.3, 'casca', an, 322, em, sombra=1.8, r=5); t.risco(T([(60, 48), (66, 47), (72, 52)]), 'ouro', 3.8, so=True, seed=2, falha=.15)
    for i, (x, y) in enumerate(((69, 51), (66, 50), (72, 54), (68, 54), (65, 53))):
        q = T([(x, y)])[0]; t.px(q[0], q[1], 'rosa' if viva else 'vazio', 5 if i == 0 else 4 if i < 3 else 2, viva)
        if viva and i == 0: t.px(q[0] - 1, q[1], 'rosa', 4, True)
    t.fios(T([(67, 60), (75, 58)]), 'casca_c', (3, 6), 2.6, 320, w, 1)
    for i in range(4): perna(i, True)
    garra(T([(58, 58)])[0], ga[1], ga[2] + 6, ga[3], 'casca', 305)
    if e in (1, 2, 3):
        for i in range(46): x = 44 + (h1(i, 330) - .5) * (60 if e < 3 else 78); y = 74 - h1(i, 331) ** 2 * (16 if e < 3 else 40); t.px(x, y, 'ouro', 2 + h1(i, 332) * 3)
        if e < 3: m = bolha([(12, 76), (20, 69), (34, 66), (54, 65), (72, 68), (84, 76)]); t.poe(rasga(m, 1.2, 333, (0, 0)), 'ouro', 3.4, 1, 'pele', (0, 0), 334, sombra=1); t.a[75:] = False
    return t.fim()


def leao(p, pedra_=False):
    """Uma estátua que o musgo foi comendo. A boca acende-se."""
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; viva = p['bri'] > .1 and not pedra_; an = (30., 50. + b); em = {0: 0, 1: -6, 2: -15, 3: 7, 4: 3}[g] + {0: 0, 1: -7, 2: 2, 3: 2, 4: 0}[e]; T = lambda q: rot([(x, y + b) for x, y in q], an, em); k = p['anda']
    boca = {0: 1.5, 1: 4, 2: 7, 3: 9, 4: 3}[g] + {0: 0, 1: 1, 2: 11, 3: 12, 4: 3}[e]
    def perna(x, y, r, s_, fz, tr_):
        o_ = T([(x, y)])[0]; q = (0, 0) if k is None else [(6, 0), (0, 0), (-6, 0), (0, 4)][(k + fz) % 4]; pe = (x + q[0] + (2 if tr_ else 3), CHAO - q[1])
        if not tr_ and g in (2, 3): pe = {(2, 0): (82, 40), (2, 2): (74, 46), (3, 0): (84, 72), (3, 2): (76, 74)}[(g, fz)]
        j = joelho(o_, (pe[0], pe[1] - 4), 12, 11, -1 if tr_ else 1); t.poe(rasga(osso([(o_[0], o_[1], 6.2 if tr_ else 5), (j[0], j[1], 4)]), .6, s_, o_), r, 2.6, 1.1, 'pedra', o_, s_, r=4); t.poe(rasga(osso([(j[0], j[1], 3.8), (pe[0], pe[1] - 4, 3.6)]), .4, s_ + 1, j), r, 2.7, 1.1, 'pedra', j, s_ + 1, sombra=.8, r=3)
        t.poe(poli([(pe[0] - 4, pe[1]), (pe[0] - 4, pe[1] - 5), (pe[0] + 4, pe[1] - 6), (pe[0] + 8, pe[1] - 3), (pe[0] + 8, pe[1])]), r, 2.9, 1.1, 'pedra', pe, s_ + 2, sombra=1, r=3)
        for x_ in (4, 6): t.risco([(pe[0] + x_, pe[1] - 3), (pe[0] + x_, pe[1] - 1)], r, .4, so=True)
        t.fios([(j[0] - 4, j[1] - 2), (j[0] + 3, j[1] - 1)], 'musgo', (1, 5), 2.6, s_ + 3, 0, .55)
    perna(29, 54, 'jade_c', 401, 2, True); perna(56, 53, 'jade_c', 405, 0, False)
    # cauda de folhas
    ca = curva(T([(20, 46), (10, 42), (6, 31), (12 + w, 22), (8 + w * 2, 14)]), 4, False); t.risco(ca, 'jade_c', 3); t.risco([(x + 1, y) for x, y in ca], 'jade_c', 2)
    t.poe(rasga(bolha(T([(5 + w * 2, 24), (2 + w * 2, 15), (8 + w * 2, 7), (14 + w * 2, 12), (15 + w, 22), (10 + w, 27)])), 1.5, 409, an, (2, 2)), 'musgo', 2.9, 1.2, 'musgo', (w * 2, 0), 410, r=5)
    t.poe(rasga(bolha(T([(20, 57), (17, 46), (24, 38), (38, 38), (52, 34), (64, 38), (66, 50), (58, 59), (42, 58), (30, 60)])), .7, 411, an), 'jade', 2.8, 1.3, 'pedra', an, 412, em, r=9, amp=1.1)
    for x, y in ((24, 47), (33, 50)): t.risco(curva(T([(x, y), (x + 4, y - 4), (x + 8, y - 1), (x + 5, y + 3), (x + 2, y + 1)]), 4, False), 'jade', 1, so=True, seed=7, falha=.12)
    t.poe(rasga(bolha(T([(19, 45), (24, 36), (38, 35), (50, 31), (50, 38), (38, 41), (27, 43)])), 1.4, 413, an, (2, 2)), 'musgo', 2.8, 1.1, 'musgo', an, 414, sombra=.8, r=4); t.fios(T([(20, 45), (32, 42), (48, 39)]), 'musgo', (2, 9), 2.2, 415, w * .6, .6)
    perna(28, 54, 'jade', 416, 0, True)
    # a juba é um arbusto
    cb = T([(66, 32)])[0]
    if e: cb = (cb[0] + {1: -3, 2: 3, 3: 3, 4: 0}[e], cb[1] + {1: -1, 2: 1, 3: 1, 4: 0}[e])
    J = lambda q: [(cb[0] + x, cb[1] + y) for x, y in q]; inch = 1.1 if e in (2, 3) else 1.0
    t.poe(rasga(bolha(rot(J([(-20, -4), (-16, -17), (-4, -23), (8, -20), (14, -8), (12, 8), (4, 20), (-9, 21), (-19, 11)]), cb, em * .5, (0, 0), inch)), 2.2, 417, cb, (2.4, 2.4)), 'musgo', 2.7, 1.5, 'musgo', cb, 418, r=10, amp=1.1); t.fios(J([(-18, 11), (-8, 20), (4, 20), (12, 9)]), 'musgo', (3, 11), 2.0, 419, w, .8)
    for i, (x, y) in enumerate(((-13, -10), (-4, -19), (7, -17), (-16, 4), (-8, 14), (3, 17), (-9, -3))):
        q = J([(x, y)])[0]
        for dx, dy, kk in ((0, 0, 5), (-1, 0, 3), (1, 0, 3), (0, -1, 4), (0, 1, 2)): t.px(q[0] + dx, q[1] + dy, 'flor', kk)
    # a cabeça de perfil: testa partida, sobrancelha pesada, focinho quadrado
    C = lambda q: rot(J(q), cb, em * .6 + {0: 4, 1: -14, 2: -4, 3: -4, 4: 0}[e])
    for x, y in ((-9, -12), (-2, -14)): t.poe(poli(C([(x - 3, y + 3), (x - 2, y - 6), (x + 3, y - 3), (x + 4, y + 3)])), 'jade_c' if x < -5 else 'jade', 2.8, 1.1, sombra=1.2)
    t.pinta(rasga(bolha(C([(0, 1), (17, 0), (18, 3 + boca), (10, 6 + boca), (-2, 5 + boca * .8)])), .3, 425, cb), 'rosa' if viva else 'vazio', 1 if viva else 0, viva)
    if viva: t.pinta(bolha(C([(1, 3), (15, 2), (15, 2 + boca * .8), (3, 3 + boca * .8)])), 'rosa', 2.6, True); t.pinta(bolha(C([(1, 3), (9, 3), (8, 2 + boca * .6), (2, 2 + boca * .6)])), 'rosa', 4 if boca > 5 else 3, True)
    mx = [(-9, 0), (0, 3 + boca * .75), (9, 4 + boca), (17, 1 + boca), (19, 5 + boca), (14, 10 + boca), (3, 10 + boca * .9), (-7, 8 + boca * .4)]
    t.poe(rasga(poli(C(mx)), .4, 422, cb), 'jade', 2.6, 1.2, 'pedra', cb, 423, r=4)
    t.poe(rasga(poli(C([(-11, -1), (-9, -10), (-1, -13), (6, -11), (9, -7), (17, -8), (21, -5), (20, 1), (17, 4), (8, 3), (1, 5), (-7, 5)])), .4, 420, cb), 'jade', 3.1, 1.4, 'pedra', cb, 421, r=5)
    for x, h_ in ((17, 5), (10, 3), (6, 2.4)): t.poe(poli(C([(x - 1.4, 2.4), (x + 1.4, 2.4), (x, 3 + h_)])), 'osso', 4, .8, sombra=.5)
    for x, h_ in ((15, 5), (8, 3)): t.poe(poli(C([(x - 1.3, 4.6 + boca), (x + 1.3, 4.6 + boca), (x + .4, 4 + boca - min(h_, 1 + boca * .6))])), 'osso', 3.8, .8, sombra=.5)
    t.poe(bolha(C([(15, -9), (19, -10), (22, -7), (21, -4), (17, -4)])), 'jade_c', 2.2, 1.1, sombra=1); t.risco(C([(11, -1), (16, 0)]), 'jade', .6, so=True); t.risco(C([(10, 1), (15, 2)]), 'jade', 1, so=True, seed=4, falha=.3)
    t.pinta(poli(C([(1, -6), (8, -5), (8, -2), (3, -2)])), 'vazio', 0, so=True)
    t.poe(rasga(osso([(z[0], z[1], r_) for z, r_ in zip(C([(-2, -7), (3, -9.5), (9, -6.5)]), (1.6, 2.4, 1.3))]), .3, 426, cb), 'jade', 4, 1.1, 'pedra', cb, 427, sombra=1.4, r=2)
    if viva:
        q = C([(5, -4)])[0]; t.px(q[0], q[1], 'rosa', 5, True); t.px(q[0] + 1, q[1], 'rosa', 4, True); t.px(q[0] - 1, q[1], 'rosa', 2, True)
        t.risco(C([(-8, -9), (-6, -5), (-8, -2), (-5, 1)]), 'rosa', 3, True, True)
    t.fios(C([(-4, 9 + boca * .6), (4, 10 + boca * .9), (14, 9 + boca)]), 'musgo', (2, 8), 2.2, 428, w, .7)
    perna(53, 54, 'jade', 424, 2, False)
    if e in (2, 3):
        for i in range(16): d = 6 + h1(i, 430) * 16; a = (h1(i, 431) - .5) * 1.4; q = C([(16 + math.cos(a) * d * 1.2, 4 + math.sin(a) * d)])[0]; t.px(q[0], q[1], ['flor', 'rosa'][i % 2], 4, True)
    if pedra_: t.r[t.r == ORD.index('musgo')] = ORD.index('jade'); t.r[t.r == ORD.index('flor')] = ORD.index('pedra')
    return t.fim()


def grifo(p):
    """Magro, corcunda e com as asas em farrapos."""
    t = Tela(); e = p['esp']; g = p['gol']; b = p['bob']; w = p['vento']; voa = {0: 0, 1: 0, 2: -8, 3: -3, 4: 0}[e]; an = (36., 46. + b + voa); em = {0: 0, 1: -8, 2: -20, 3: 12, 4: 6}[g] + {0: 0, 1: 6, 2: -14, 3: 26, 4: -4}[e]; T = lambda q: rot([(x, y + b + voa) for x, y in q], an, em); k = p['anda']; viva = p['bri'] > .1
    def perna(x, y, r, s_, fz, tr_):
        o_ = T([(x, y)])[0]; q = (0, 0) if k is None else [(6, 0), (0, 0), (-6, 0), (0, 4)][(k + fz) % 4]; pe = (x + q[0] + (-2 if tr_ else 5), CHAO - q[1])
        if voa: pe = (o_[0] + (-10 if tr_ else 9) + fz, o_[1] + 19)
        if not tr_ and g in (2, 3): pe = {(2, 0): (76, 30), (2, 2): (70, 36), (3, 0): (82, 60), (3, 2): (76, 66)}[(g, fz)]
        if tr_: j = joelho(o_, (pe[0] - 3, pe[1] - 9), 11, 10, -1); t.poe(osso([(o_[0], o_[1], 4.6), (j[0], j[1], 2.4)]), r, 2.6, 1, 'pelo', o_, s_); t.poe(osso([(j[0], j[1], 1.9), (pe[0] - 3, pe[1] - 9, 1.2), (pe[0], pe[1] - 1, 1.2), (pe[0] + 4, pe[1] - .6, .9)]), r, 2.4, .9, sombra=.6)
        else:
            j = joelho(o_, (pe[0], pe[1] - 2), 14, 14, 1); t.poe(osso([(o_[0], o_[1], 3.8), (j[0], j[1], 1.8)]), r, 2.6, 1, 'pelo', o_, s_); t.fios([(o_[0] - 2, o_[1] + 3), (j[0] - 1, j[1])], r, (3, 7), 2, s_, w, .85); t.poe(osso([(j[0], j[1], 1.4), (pe[0], pe[1] - 2, 1.0)]), 'bico', 2.2, .9, sombra=.6)
            for q_ in ((5, 1), (4, -1), (-3, 1)): t.risco([(pe[0], pe[1] - 2), (pe[0] + q_[0], pe[1] - 1 + (q_[1] < 0) * -1)], 'bico', 2.6); t.px(pe[0] + q_[0] + (1 if q_[0] > 0 else -1), pe[1] - .5, 'vazio', 1)
    def asa(o_, a, abre, r, s_, k_):
        """Um braço de osso e uma cortina de penas."""
        P = lambda q: rot([(o_[0] + x, o_[1] + y) for x, y in q], o_, a); c, m = P([(-9, -13 * abre - 2)])[0], P([(-27, -20 * abre + 2)])[0]
        lin = curva([o_, c, ((c[0] + m[0]) / 2, (c[1] + m[1]) / 2 - 1), m], 4, False); n = len(lin)
        for i in range(n):
            f_ = i / (n - 1); l = 8 + 15 * math.sin(min(1, f_ * 1.15) * 2.2) * (.7 + .5 * h1(i, s_)); g_ = math.radians(a + 100 + 48 * f_ * (.5 + .6 * abre)); q = lin[i]; z = (q[0] + math.cos(g_) * l + w * f_ * 2, q[1] + math.sin(g_) * l)
            t.poe(osso([(q[0], q[1], 1.9), ((q[0] + z[0]) / 2, (q[1] + z[1]) / 2, 1.8), (z[0], z[1], .4)]), r if i % 3 else ('carmim' if r == 'pena' else r), k_ + (h1(i, s_ + 1) - .5) * 1.2 - f_ * .3, .9, sombra=.9, r=2)
            if h1(i, s_ + 2) > .45: t.risco([z, (z[0] + w, z[1] + 3 + 5 * h1(i, s_ + 3))], r, 1.4)
        t.poe(osso([(o_[0], o_[1], 3.4), (c[0], c[1], 2.4), (m[0], m[1], 1.2)]), r, k_ + .6, 1.1, 'pelo', o_, s_ + 4, a, sombra=.8, r=3); t.tufos([o_, c, m], r, (2, 5), k_ + .4, s_ + 5, a - 110, 3, 1.3)
    A, ag = {0: (.55, 0), 1: (1.1, 14), 2: (1.35, 26), 3: (.8, -10), 4: (.7, -4)}[g]
    if e: A, ag = {1: (1.3, 24), 2: (.2, -26), 3: (1.4, 12), 4: (1.2, 6)}[e]
    if k is not None: A = .55 + [0, .05, 0, -.05][k]
    o1, o2 = T([(46, 32), (40, 32)]); asa(o1, ag + em * .6 + 8, A, 'pena_c', 501, 2.2)
    perna(26, 48, 'pena_c', 510, 2, True); perna(50, 44, 'pena_c', 514, 0, False)
    q = T([(22, 45)])[0]; ca = curva([q, (q[0] - 9, q[1] + 2), (q[0] - 15 - w, q[1] + 10), (q[0] - 19 - w, q[1] + 8)], 5, False); t.risco(ca, 'pena_c', 2.6); t.risco([(x, y + 1) for x, y in ca], 'pena_c', 1.4); t.fios([(ca[-1][0] - 2, ca[-1][1] - 1), (ca[-1][0] + 3, ca[-1][1])], 'carmim', (4, 8), 2.8, 518, w, 1)
    t.poe(rasga(bolha(T([(20, 49), (21, 41), (30, 37), (42, 28), (54, 29), (58, 38), (52, 46), (40, 47), (30, 53)])), .9, 520, an), 'pena', 2.6, 1.3, 'pelo', an, 521, em + 30, r=8)
    for i in range(4): c0 = T([(36 + i * 4, 40 - i), (34 + i * 4.4, 46 - i * .6)]); t.risco(c0, 'pena', .6, so=True)
    t.fios(T([(38, 47), (48, 47), (57, 39)]), 'pena_c', (3, 9), 2.0, 522, w, .85); perna(25, 49, 'pena', 523, 0, True)
    # pescoço de abutre e a cabeça
    cb = {0: (70, 27), 1: (62, 17), 2: (58, 11), 3: (80, 40), 4: (76, 36)}[g]
    if e: cb = {1: (68, 34), 2: (72, 19), 3: (80, 62), 4: (70, 26)}[e]
    cb = (cb[0], cb[1] + b); ps = T([(53, 32)])[0]; md = ((cb[0] + ps[0]) / 2 + 1, min(cb[1], ps[1]) - 5 if g not in (3, 4) and e != 3 else (cb[1] + ps[1]) / 2 - 5); z = curva([ps, md, (cb[0] - 3, cb[1] - 1)], 5, False)
    for i in range(len(z) - 1): f_ = i / len(z); t.poe(osso([(z[i][0], z[i][1], 5 - 2.2 * f_), (z[i + 1][0], z[i + 1][1], 4.8 - 2.2 * f_)]), 'pena', 2.6 + (i % 3 == 0) * .5, 1.1, 'pelo', z[i], 530, sombra=0 if i else 1.2, r=3)
    t.tufos(z, 'pena', (4, 8), 2.8, 531, -150, 2.4, 1.6); t.fios([(ps[0] - 4, ps[1] + 4), (ps[0] + 5, ps[1] + 2)], 'pena', (4, 10), 2.8, 532, w, .95)
    cg = {0: 12, 1: 0, 2: -12, 3: 34, 4: 26}[g] + {0: 0, 1: 8, 2: 24, 3: 52, 4: -26}[e]; C = lambda q: rot([(cb[0] + x, cb[1] + y) for x, y in q], cb, cg); ab = 7 if g == 3 or e in (3, 4) else 3 if g == 2 else 0
    if ab: t.poe(poli(C([(3, 2), (12, 2 + ab * .7), (13, 5 + ab * .7), (2, 5)])), 'bico', 2, 1); t.pinta(poli(C([(3, 1), (11, 1), (10, 2 + ab * .5), (4, 3)])), 'carmim', 3.4, viva)
    t.poe(rasga(bolha(C([(-6, 0), (-4, -5), (2, -6), (6, -3), (6, 3), (0, 5), (-5, 4)])), .4, 533, cb), 'pena', 3.2, 1.1, 'pele', cb, 534, r=4); t.poe(bolha(C([(4, -4), (11, -4), (17, 1), (17, 8), (13, 3), (5, 3)])), 'bico', 3.2, 1.2, sombra=1, r=3); t.risco(C([(6, 1), (13, 1)]), 'bico', .6, so=True)
    t.tufos(C([(-5, -2), (-2, -5)]), 'carmim', (6, 10), 3, 535, -160 + cg, 2, 1.3)
    t.pinta(elipse(*C([(2, -1.6)])[0], 2, 1.7), 'vazio', 0, so=True)
    if viva: q = C([(2.4, -1.6)])[0]; t.px(q[0], q[1], 'bico', 5, True); t.px(q[0] - 1, q[1], 'bico', 4, True)
    perna(47, 45, 'pena', 536, 2, False); asa(o2, ag + em * .6, A, 'pena', 540, 2.8)
    return t.fim()


FEZ = {'golem': golem, 'troll': troll, 'minotauro': minotauro, 'escorpiao': escorpiao, 'leao': leao, 'grifo': grifo, 'lobo': lobo, 'cogumelo': cogumelo}


def pinta(ch, k):
    """Um quadro pronto, em 104x80."""
    if ch == 'estatua': return leao(dict(P0, bri=0), True)
    p = poses(ch)[k]; f = FEZ[ch](p)
    if k != 11: return f
    # caído: deitado de costas, encostado ao chão
    if ch in ('escorpiao',): g = f[::-1].copy()
    else:
        c = cv2.getRotationMatrix2D((46, 46), {'leao': 8, 'golem': 78, 'cogumelo': 64, 'troll': 70}.get(ch, 82), 1.0); g = cv2.warpAffine(f, c, (W, H), flags=cv2.INTER_NEAREST) if ch != 'leao' else f
        if ch == 'leao':
            g = np.zeros_like(f)
            for y in range(H):
                yy = int(74 - (74 - y) * 1.75)
                if 0 <= yy < H: g[y] = f[yy]
    ys, xs = np.nonzero(g[..., 3]); dy = 74 - ys.max(); dx = int(46 - (xs.min() + xs.max()) / 2); o = np.zeros_like(g)
    for y in range(H):
        if 0 <= y - dy < H: l_ = np.zeros((W * 3, 4), np.uint8); l_[W + dx:W * 2 + dx] = g[y - dy]; o[y] = l_[W:W * 2]
    m = o[..., 3] > 0; o[m, :3] = (o[m, :3] * .82).astype(np.uint8)
    return o
