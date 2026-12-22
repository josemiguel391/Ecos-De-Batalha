"""Faz crescer as cidades do mundo: ruas, muralhas, distritos e casas, presas às estradas, à costa e aos rios.

crescer() trabalha num quadrado à volta de cada povoação. As contas são em passos do jogo.
Devolve as peças (id de scripts/regras/pecas.gd, x, y, ordem) a contar da povoação; "ordem" é a dimensão a partir da qual
cada peça aparece: 100 = a cidade como nasce, mais = o que cresce fora das muralhas quando prospera."""
import numpy as np, cv2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

Q = 5                                     # passos por quadradinho
DIST = ['mercado', 'templo', 'quartel', 'forja', 'celeiro', 'porto', 'estaleiro', 'nobre']
RAIO = {'mercado': (52, 44), 'templo': (50, 38), 'quartel': (50, 42), 'forja': (44, 34), 'celeiro': (44, 32), 'porto': (50, 30), 'estaleiro': (48, 32), 'nobre': (48, 36)}
MEIA_L, MEIA_W = [8.5, 11, 14, 9.5], [7, 7.6, 8, 8.5]
POR_POVO, MARCOS, DOCAS, AQUEDUTO = 57, 57 * 8, 57 * 8 + 14, 57 * 8 + 14 + 32

def pid(p, q, v=0, d=0): return (p - 1) * POR_POVO + {'casa': v * 8 + d, 'muro': 32 + d, 'torre': 40, 'porta': 41 + d}.get(q, 0) if q in ('casa', 'muro', 'torre', 'porta') else (p - 1) * POR_POVO + 49 + DIST.index(q)
def dir8(a): return int(round(a / (np.pi / 8))) % 8

def crescer(sem, povo, tipo, n_casas, nucleo, terra, agua, estradas, cais, quer, muros):
    """terra(X,Y) -> passos até à água; agua(X,Y) -> rio (>0 molhado); estradas: listas de pontos já relativos; nucleo: (meio y, raio x, raio y)"""
    rg = np.random.default_rng(sem); R = int(150 + 24 * np.sqrt(n_casas) + 26 * len(quer)); R = R // Q * Q; n = 2 * R // Q
    yy, xx = np.mgrid[0:n, 0:n]; X, Y = (xx + .5) * Q - R, (yy + .5) * Q - R
    ct, rio = terra(X, Y), agua(X, Y); molha = 78 if povo == 8 else -9              # os corsários fazem casas sobre a água
    seco = (ct > -molha) & (rio < -9)
    C = lambda x, y: (int((x + R) // Q), int((y + R) // Q))
    def dentro(x, y): i, j = C(x, y); return 0 <= i < n and 0 <= j < n
    my, nx, ny = nucleo; nuc = (X / (nx + 6)) ** 2 + ((Y - my) / (ny + 6)) ** 2 < 1
    # estradas que entram na cidade
    via = np.zeros((n, n), np.uint8); ruas = []
    def riscar(p, larg, m=via): cv2.polylines(m, [np.round((np.array(p) + R) / Q * 16).astype(np.int32)], False, 1, max(1, int(larg / Q)), cv2.LINE_8, 4)
    def cortar(p):                       # pontos de 10 em 10, só o que cai aqui dentro
        p = np.array(p, float); out = []
        for a, b in zip(p[:-1], p[1:]):
            k = max(1, int(np.hypot(*(b - a)) / 10)); out += [a + (b - a) * i / k for i in range(k)]
        out.append(p[-1]); return out
    princ = np.zeros((n, n), np.uint8)
    for e in estradas:
        b = []
        for q in cortar(e) + [None]:
            if q is not None and abs(q[0]) < R - 12 and abs(q[1]) < R - 12: b.append(q)
            else:
                if len(b) > 2: ruas.append((np.array(b), 17)); riscar(b, 26); riscar(b, 26, princ)
                b = []
    # quanto custa chegar da praça a cada sítio
    ruido = cv2.resize(rg.random((n // 20 + 2, n // 20 + 2)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC)
    custo = np.where(seco, .65 + 1.0 * ruido, 1e4); custo[(princ > 0)] = .66; custo[nuc & (princ == 0)] = 1.3; custo[(ct < 34) & seco] *= .8
    idx = np.arange(n * n).reshape(n, n); I, J, V = [], [], []
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = idx[:n - dy, max(0, -dx):n - max(0, dx)].ravel(); b = idx[dy:, max(0, dx):n + min(0, dx)].ravel(); v = (custo.flat[a] + custo.flat[b]) / 2 * np.hypot(dy, dx) * Q; I += [a, b]; J += [b, a]; V += [v, v]
    i0, j0 = C(0, 24); D = dijkstra(coo_matrix((np.concatenate(V), (np.concatenate(I), np.concatenate(J)))).tocsr(), indices=j0 * n + i0).reshape(n, n)
    area = n_casas * {'cidade': 1230, 'vila': 1420, 'aldeia': 3400}[tipo] + np.pi * nx * ny + sum(np.pi * RAIO[q][0] * RAIO[q][1] * 1.25 for q in quer if q not in ('celeiro', 'porto', 'estaleiro'))
    ok = seco & (D < 5e3); ord_ = np.sort(D[ok]); lim = ord_[min(len(ord_) - 1, int(area / Q / Q))]
    zona = ((D < lim) | nuc).astype(np.uint8); zona = cv2.morphologyEx(zona, cv2.MORPH_CLOSE, np.ones((9, 9))); zona = (cv2.GaussianBlur(zona.astype(np.float32), (0, 0), 4) > .5).astype(np.uint8)
    lab = cv2.connectedComponents(zona)[1]; zona = (lab == lab[min(n - 1, j0), i0]).astype(np.uint8); cs, _ = cv2.findContours(zona, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cs = max(cs, key=len)[:, 0, :]
    zona[:] = 0; cv2.fillPoly(zona, [cs.astype(np.int32)], 1); zona = zona.astype(bool); ordem = D / lim * 100
    oc = np.zeros((n, n), np.uint8); oc[nuc] = 1; pecas = []
    def ret(x, y, l, w, a, m, v=1): u = np.array([(l, w), (l, -w), (-l, -w), (-l, w)]); c, s = np.cos(a), np.sin(a); q = np.stack([x + u[:, 0] * c - u[:, 1] * s, y + u[:, 0] * s + u[:, 1] * c], 1); cv2.fillPoly(m, [np.round((q + R) / Q - .5).astype(np.int32)], v)
    def cabe(x, y, l, w, a, mk):
        if not (dentro(x - l, y - l) and dentro(x + l, y + l)): return False
        i, j = C(x, y); k = int(max(l, w) * 1.5 / Q) + 2; t = np.zeros((2 * k + 1, 2 * k + 1), np.uint8); u = np.array([(l, w), (l, -w), (-l, -w), (-l, w)]); c, s = np.cos(a), np.sin(a)
        if i - k < 0 or j - k < 0 or i + k >= n or j + k >= n: return False
        q = np.stack([u[:, 0] * c - u[:, 1] * s, u[:, 0] * s + u[:, 1] * c], 1) / Q + k; cv2.fillPoly(t, [np.round(q).astype(np.int32)], 1); return not (t & mk[j - k:j + k + 1, i - k:i + k + 1]).any()
    # ---- muralhas, com portas onde passam as estradas ----
    portas = []
    def cintura(cs, portas, torres=4):
        c = cs[::2].astype(float) * Q - R; k = 9; c = np.stack([np.convolve(np.concatenate([c[-k:, i], c[:, i], c[:k, i]]), np.ones(2 * k + 1) / (2 * k + 1), 'valid') for i in (0, 1)], 1)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.vstack([c, c[:1]]), axis=0).T))]); m = max(8, int(round(s[-1] / 29.0))); t = np.linspace(0, s[-1], m, endpoint=False); cc = np.vstack([c, c[:1]]); P = np.stack([np.interp(t, s, cc[:, i]) for i in (0, 1)], 1)
        faixa = np.zeros((n, n), np.uint8); cv2.polylines(faixa, [np.round((P + R) / Q * 16).astype(np.int32)], True, 1, 1, cv2.LINE_8, 4)
        for r, larg in ruas:             # onde a estrada atravessa a muralha
            for q in r:
                i, j = C(*q)
                if 0 <= i < n and 0 <= j < n and faixa[max(0, j - 1):j + 2, max(0, i - 1):i + 2].any() and all(np.hypot(*(q - o)) > 90 for o in portas): portas.append(q)
        feitos = []
        for g in portas:
            k = np.hypot(*(P - g).T).argmin(); d = P[(k + 1) % m] - P[k - 1]; a = np.arctan2(d[1], d[0]); pecas.append((pid(povo, 'porta', 0, dir8(a)), g[0], g[1], 0)); ret(g[0], g[1], 30, 12, a, oc); feitos.append(g)
        for k in range(m):
            a0, b0 = P[k], P[(k + 1) % m]; x, y = (a0 + b0) / 2; i, j = C(x, y)
            if not (0 <= i < n and 0 <= j < n) or not seco[j, i] or (povo == 8 and ct[j, i] < 6) or any(np.hypot(x - g[0], y - g[1]) < 36 for g in portas): continue
            if via[max(0, j - 1):j + 2, max(0, i - 1):i + 2].any(): continue
            a = np.arctan2(b0[1] - a0[1], b0[0] - a0[0]); pecas.append((pid(povo, 'muro', 0, dir8(a)), x, y, 0)); ret(x, y, 17, 8, a, oc)
            if k % torres == 0 and all(np.hypot(*(a0 - g)) > 55 for g in feitos): pecas.append((pid(povo, 'torre'), a0[0], a0[1], 0)); ret(a0[0], a0[1], 14, 14, 0, oc); feitos.append(a0)
    if muros:
        cintura(cs, portas)
        for v in range(1, int(muros)):                             # a muralha dobrada e triplicada do lado de terra
            m2 = cv2.dilate(zona.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(2 * 34 * v / Q) + 1,) * 2)); c2 = max(cv2.findContours(m2, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0, :]
            faixa_ = (m2 > 0) & ~zona; cintura(c2, [], 3 + 2 * v); fosso = faixa_
        if int(muros) > 1: oc[fosso & (via == 0)] = 1; pecas.append((AQUEDUTO, nx * -.1, my - ny - 46, 0)); ret(0, my - ny - 46, 84, 9, 0, oc)
    elif povo == 8 and tipo != 'aldeia':                       # os corsários não têm muralha: só umas atalaias à beira
        for k in range(0, len(cs), max(1, len(cs) // 6)):
            x, y = cs[k] * Q - R * 1.0
            if seco[min(n - 1, cs[k][1]), min(n - 1, cs[k][0])] and not via[cs[k][1] - 2:cs[k][1] + 3, cs[k][0] - 2:cs[k][0] + 3].any(): pecas.append((pid(povo, 'torre'), x, y, 0)); ret(x, y, 14, 14, 0, oc)
    # ---- distritos ----
    lotes = {}; livre_d = oc | via; pertoc = np.hypot(X - cais[0], Y - cais[1]) if cais else None; lp = portas or [np.array((0, R * .6))]
    dporta = np.min([np.hypot(X - g[0], Y - g[1]) for g in lp], axis=0)
    for q in sorted(quer, key=['porto', 'estaleiro', 'mercado', 'templo', 'nobre', 'quartel', 'forja', 'celeiro'].index):
        rx, ry = RAIO[q]; nota = {'mercado': np.abs(ordem - 14), 'templo': np.abs(ordem - 34), 'nobre': np.abs(ordem - 42) - Y * .05, 'quartel': np.abs(ordem - 70) + dporta * .15, 'forja': np.abs(ordem - 88) + ruido * 20, 'celeiro': np.abs(ordem - 122) + ruido * 24}.get(q)
        if nota is None: nota = np.where((ct > 20) & (ct < 95), np.abs(ct - 40) * .3 + pertoc * .35 + ordem * .12, 1e6)
        limpo = cv2.dilate(livre_d, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(2 * rx / Q) + 1, int(2 * ry / Q) + 1))) > 0
        if q not in ('porto', 'estaleiro'): seg = cv2.erode(seco.astype(np.uint8), np.ones((int(1.5 * ry / Q), int(1.5 * rx / Q)))) > 0
        else: seg = ct > 20
        if q not in ('porto', 'estaleiro', 'celeiro'): seg &= cv2.erode(zona.astype(np.uint8), np.ones((int(ry / Q), int(rx / Q)))) > 0
        if (limpo | ~seg | (nota > 1e5)).all() and q in ('templo', 'quartel', 'forja', 'mercado'): seg = cv2.erode(seco.astype(np.uint8), np.ones((int(1.4 * ry / Q), int(1.4 * rx / Q)))) > 0; nota = np.abs(ordem - 104) + ruido * 10      # não cabe lá dentro: fica fora de portas
        nota = np.where(limpo | ~seg, 1e9, nota); nota[:15] = nota[-15:] = 1e9; nota[:, :15] = nota[:, -15:] = 1e9; k = np.unravel_index(nota.argmin(), nota.shape)
        if nota[k] > 1e5: continue
        x, y = X[k], Y[k]; lotes[q] = (x, y); m = ((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 < 1; oc[m] = 1; livre_d[m] = 1
    # ---- ruas: ramos que saem das estradas e uns dos outros ----
    for x, y in lotes.values(): riscar([(x - 6, y + 30), (x + 6, y + 30)], 8)
    pts = [(r, 17) for r, _ in ruas] or [(np.array(cortar([(0, 10), (0, 60 + R * .3)])), 17)]
    if not ruas: ruas.append(pts[0]); riscar(pts[0][0], 26)
    falhas = 0; alc = (ordem < 150) & seco
    while falhas < 260 and len(ruas) < 90:
        r, _ = ruas[int(rg.integers(len(ruas)))]; k = int(rg.integers(1, len(r) - 1)) if len(r) > 2 else 0; p = r[k].copy(); d = r[min(len(r) - 1, k + 1)] - r[max(0, k - 1)]; a = np.arctan2(d[1], d[0]) + (np.pi / 2 if rg.random() < .5 else -np.pi / 2) + rg.normal(0, .28); novo = [p.copy()]; maxl = rg.uniform(70, 330)
        while len(novo) * 10 < maxl:
            a += rg.normal(0, .10); q = novo[-1] + np.array([np.cos(a), np.sin(a)]) * 10
            if not dentro(*q): break
            i, j = C(*q); w = 5 if len(novo) > 4 else 0
            if not alc[j, i] or oc[j, i] or (ordem[j, i] > 100 and rg.random() < .12): break
            if w and via[max(0, j - w):j + w + 1, max(0, i - w):i + w + 1].any():
                if via[max(0, j - 3):j + 4, max(0, i - 3):i + 4].any(): novo.append(q)
                m2 = via.copy(); break
            novo.append(q)
        if len(novo) >= 7:
            m2 = np.zeros_like(via); riscar(novo[5:], 10, m2)
            if not (cv2.dilate(m2, np.ones((5, 5))) & via).sum() > 14: ruas.append((np.array(novo), 9)); riscar(novo, 14); falhas = 0; continue
        falhas += 1
    # ---- casas: encostadas às ruas, viradas para elas ----
    mk = oc | via; casas = []; tot = int(n_casas * 1.6)
    def tentar(x, y, a, perto):
        i, j = C(x, y)
        if not (0 <= i < n and 0 <= j < n) or not seco[j, i] or ordem[j, i] > 158: return 0
        o = ordem[j, i]; fora = not zona[j, i]
        if fora and rg.random() < .35: return 0
        v = int(rg.choice(4, p=[.36, .30, .16, .18] if o < 45 else [.46, .32, .17, .05])); l, w = MEIA_L[v], MEIA_W[v]; d = dir8(a); aq = d * np.pi / 8
        if not cabe(x, y, l, w, aq, mk): return 0
        if povo != 8 and ct[j, i] < 14: return 0
        ret(x, y, l, w, aq, mk); casas.append((pid(povo, 'casa', v, d), x, y, min(250, max(1, int(o + (22 if fora and o < 100 else 0)))))); return l
    for r, larg in ruas:
        for lado in (-1, 1):
            s = rg.uniform(0, 14); k = 0
            while s < len(r) * 10 - 10:
                k = int(s // 10); d = r[min(len(r) - 1, k + 1)] - r[max(0, k - 1)]; a = np.arctan2(d[1], d[0]); f = larg / 2 + 10.5; p = r[k] + d / (np.hypot(*d) + 1e-6) * (s - k * 10); l = tentar(p[0] - np.sin(a) * f * lado, p[1] + np.cos(a) * f * lado, a, 1); s += 2 * l + rg.uniform(1, 5) if l else 5
    cand = np.argwhere(zona & (mk == 0)); rg.shuffle(cand); ang = [(p, np.arctan2(*(r[min(len(r) - 1, k + 1)] - r[k - 1])[::-1])) for r, _ in ruas for k, p in enumerate(r) if k % 3 == 1]; ap = np.array([p for p, _ in ang]); aa = [a for _, a in ang]
    if tipo != 'aldeia':
        for j, i in cand[:5000]:
            if mk[j, i]: continue
            x, y = X[j, i], Y[j, i]; tentar(x, y, aa[int(((ap - (x, y)) ** 2).sum(1).argmin())], 0)
    else:
        for j, i in cand[:1500]:
            if not mk[j, i] and D[j, i] < 230 and len(casas) < tot: x, y = X[j, i], Y[j, i]; tentar(x, y, aa[int(((ap - (x, y)) ** 2).sum(1).argmin())], 0)
    casas.sort(key=lambda c: c[3]); dn = [c for c in casas if c[3] <= 100]
    if len(casas) > n_casas:                                    # a ordem 100 tem de calhar no número de casas pedido
        k100 = casas[n_casas - 1][3]; casas = [(a, b, c, min(250, max(1, int(o * 100 / max(1, k100))))) for a, b, c, o in casas]
    pecas += casas
    # árvores nos quintais
    livre = np.argwhere((mk == 0) & seco & (ordem < 130) & (ct > 26)); rg.shuffle(livre); arv = []
    for j, i in livre[:4000]:
        if len(arv) > n_casas * .35: break
        if not mk[max(0, j - 2):j + 3, max(0, i - 2):i + 3].any() and zona[j, i]: arv.append((X[j, i], Y[j, i])); mk[max(0, j - 3):j + 4, max(0, i - 3):i + 4] = 1
    # cais: pontões que entram na água a partir do porto
    if cais:
        o = np.array(lotes.get('porto', (0, 0))); beira = np.argwhere((np.abs(ct + 4) < 5) & (np.hypot(X - o[0], Y - o[1]) < 230)); gyx = np.gradient(ct); postos = []; rg.shuffle(beira)
        beira = sorted(beira.tolist(), key=lambda k: np.hypot(X[k[0], k[1]] - o[0], Y[k[0], k[1]] - o[1]) + pertoc[k[0], k[1]] * .4)
        for j, i in beira:
            if len(postos) >= {'cidade': 4, 'vila': 3, 'aldeia': 1}[tipo]: break
            x, y = X[j, i], Y[j, i]; g = -np.array([gyx[1][j, i], gyx[0][j, i]]); g /= np.hypot(*g) + 1e-6
            if any(np.hypot(x - a, y - b) < 62 for a, b in postos): continue
            f = [np.array((x, y)) + g * q for q in (62, 100)]
            if not all(dentro(*p) and ct[C(*p)[1], C(*p)[0]] < -30 for p in f): continue
            postos.append((x, y)); d = dir8(np.arctan2(g[1], g[0]))
            for q in ((12, 44, 76) if tipo != 'aldeia' else (12, 44)): pecas.append((DOCAS + d, x + g[0] * q, y + g[1] * q, 0))
    else: postos = []
    def partir(r):                       # das estradas só interessa o que passa dentro das muralhas; o resto já vem pintado no chão
        if tipo == 'aldeia': return []
        out, b = [], []
        for q in list(r) + [None]:
            if q is not None and zona[C(*q)[1], C(*q)[0]]: b.append(q)
            else:
                if len(b) > 2: out.append(np.array(b))
                b = []
        return out
    return {'pecas': pecas, 'ruas': [(cv2.approxPolyDP(r.astype(np.float32).reshape(-1, 1, 2), 3, False).reshape(-1, 2), l, int(min(255, np.median([ordem[C(*q)[1], C(*q)[0]] for q in r])))) for r, l in [(a, l) for r, l in ruas for a in (partir(r) if l > 12 else [r])]],
            'chao': cv2.approxPolyDP(cs.reshape(-1, 1, 2), 1.5, True).reshape(-1, 2) * Q - R, 'lotes': lotes, 'arv': arv, 'zona': (zona, R), 'cheio': (mk > 0) & ~(via > 0), 'casas100': len(dn), 'portas': portas, 'docas': postos}
