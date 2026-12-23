"""Uma peça de música: notas, acordes, arpejos, ritmos, coro, sala e mistura."""
import re, numpy as np, soundfile as sf
from scipy.signal import fftconvolve, butter, sosfilt
import banda as b
from banda import SR, midi

QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "5": (0, 7), "sus4": (0, 5, 7), "sus2": (0, 2, 7), "dim": (0, 3, 6), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "m7b5": (0, 3, 6, 10), "6": (0, 4, 7, 9), "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14)}


def acorde(n):
    """"Bb/D" -> (classe do baixo, [classes])"""
    c, _, bx = n.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", c)
    r = midi(m[1] + "4") % 12
    return (midi(bx + "4") % 12 if bx else r), [(r + q) % 12 for q in QUAL[m[2]]]


def prog(t):
    """"Dm:4 Bb:2" -> [(início, duração, baixo, classes)]"""
    out, p = [], 0.0
    for x in t.replace("|", " ").split():
        n, _, d = x.partition(":")
        d = float(d or 4)
        out.append((p, d) + acorde(n))
        p += d
    return out


def sala(seg=2.8, brilho=5200, semente=3):
    r = np.random.default_rng(semente)
    n = int(seg * SR)
    t = np.arange(n) / SR
    out = []
    for c in range(2):
        x = r.standard_normal(n)
        # os agudos morrem primeiro, como numa sala de pedra
        y = np.zeros(n)
        for fa, fb, q in ((120, 500, 1.0), (500, 1800, .86), (1800, brilho, .55)):
            y += sosfilt(butter(2, (fa, fb), "bandpass", fs=SR, output="sos"), x) * np.exp(-6.9 * t / (seg * q))
        y *= np.clip(t / 0.018, 0, 1)
        for d, g in ((.013, .5), (.021, .4), (.034, .33), (.047, .25)):
            y[int((d + c * .0023) * SR)] += g * 6
        out.append(np.concatenate([np.zeros(int(.022 * SR)), y]))
    ir = np.stack(out, 1)
    return (ir / np.sqrt((ir ** 2).sum(0))).astype(np.float32)


FORM = {"a": ((680, 90, 1.0), (1100, 110, .55), (2550, 160, .16), (3300, 220, .08)), "u": ((330, 70, 1.0), (720, 90, .30), (2400, 170, .04)), "o": ((480, 80, 1.0), (850, 95, .5), (2500, 170, .08))}


def coro(m, dur, vogal, rng, vozes=7, solta=.9):
    """Um naipe de vozes, feito por soma de harmónicos com a forma de uma vogal. Fica sempre lá atrás."""
    n = int((dur + solta) * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    f0 = b.hz(m)
    for v in range(vozes):
        det = rng.normal(0, .09)
        vib = .16 * np.sin(2 * np.pi * rng.uniform(4.6, 5.7) * t + rng.uniform(0, 6)) * np.clip((t - .35) / .8, 0, 1)
        lento = np.interp(t, np.linspace(0, t[-1], 9), rng.normal(0, .06, 9))
        f = f0 * 2 ** ((det + vib + lento) / 12)
        fase = 2 * np.pi * np.cumsum(f) / SR
        y = np.zeros(n)
        for k in range(1, int(min(34, 4300 / f0)) + 1):
            fk = f0 * k
            g = sum(a / (1 + ((fk - fc) / bw) ** 2) for fc, bw, a in FORM[vogal]) + .012
            y += g / k ** .35 * np.sin(k * fase + rng.uniform(0, 6.28))
        am = 1 + np.interp(t, np.linspace(0, t[-1], 14), rng.normal(0, .12, 14))
        p = rng.uniform(.15, .85)
        at = rng.uniform(.18, .4)
        y *= am * np.clip(t / at, 0, 1) ** 1.4
        out[:, 0] += y * np.cos(p * np.pi / 2)
        out[:, 1] += y * np.sin(p * np.pi / 2)
    s = int(solta * SR)
    out[-s:] *= (np.cos(np.linspace(0, np.pi / 2, s)) ** 2)[:, None]
    return (out * .075 / (np.sqrt((out ** 2).mean()) + 1e-9)).astype(np.float32)


class Peca:
    def __init__(s, nome, bpm, tempos, semente=1, sala_s=2.8, humano=.009):
        s.nome, s.q, s.tempos = nome, 60.0 / bpm, tempos
        s.n = int(round(tempos * s.q * SR))
        s.cauda = int(7 * SR)
        s.buses = {k: (np.zeros((s.n + s.cauda, 2), np.float32), np.zeros((s.n + s.cauda, 2), np.float32)) for k in ("mel", "resto")}
        s.bus = "resto"
        s.rng = np.random.default_rng(semente)
        s.sala_s, s.humano = sala_s, humano
        s.notas = []                     # (tempo, duração, midi, força) para as contas

    def por(s, y, seg, ganho, pan, rev):
        i = max(0, int(seg * SR))
        seco, molhado = s.buses[s.bus]
        k = min(len(y), len(seco) - i)
        if k <= 0:
            return
        g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)], np.float32) * 1.414 * ganho
        z = y[:k] * g
        seco[i:i + k] += z * (1 - .35 * rev)
        molhado[i:i + k] += z * rev

    def tocar(s, inst, t, d, m, vel=.7, pan=0., rev=.35, ganho=1., ataque=0., solta=None, humano=None):
        h = s.humano if humano is None else humano
        seg = max(0, t * s.q + s.rng.normal(0, h))
        y = b.nota(inst, m, max(.05, d * s.q), vel, ataque, solta)
        s.por(y, seg, ganho * (.35 + .75 * vel) , pan, rev)
        s.notas.append((t, d, m, vel * ganho))

    def mel(s, inst, txt, t0=0., vel=.7, pan=0., rev=.4, ganho=1., oit=0, ataque=.03, ligado=1.04, cresc=None, solta=.28, atraso=0.):
        """Uma melodia: "D4:1 A4:2 r:1". As notas compridas e as mais altas cantam um bocadinho mais."""
        ns = []
        p = 0.
        for x in txt.replace("|", " ").split():
            n, _, d = x.partition(":")
            d = float(d or 1)
            if n != "r":
                ns.append((p, d, midi(n) + 12 * oit))
            p += d
        if not ns:
            return p
        lo, hi = min(q[2] for q in ns), max(q[2] for q in ns)
        s.bus = "mel"
        for i, (q, d, m) in enumerate(ns):
            v = vel * (.88 + .14 * (m - lo) / max(1, hi - lo) + .05 * min(1, d / 2))
            if cresc:
                v *= cresc[0] + (cresc[1] - cresc[0]) * q / p
            s.tocar(inst, t0 + q + atraso, d * ligado, m, min(1, v), pan, rev, ganho, ataque, solta)
        s.bus = "resto"
        return p

    def vozes(s, pr, lo, hi, k):
        """Abre os acordes em k vozes entre lo e hi, mexendo cada voz o menos possível."""
        out, ant = [], None
        for t, d, bx, cl in pr:
            cand = [m for m in range(lo, hi + 1) if m % 12 in cl]
            import itertools
            melhor, bs = None, 1e9
            for c in itertools.combinations(cand, min(k, len(cand))):
                if min(np.diff(c), default=3) < 3:
                    continue
                falta = len(set(cl[:3]) - set(m % 12 for m in c))
                e = falta * 9 + (sum(abs(x - y) for x, y in zip(c, ant)) if ant else abs(np.mean(c) - (lo + hi) / 2) * 2) + .12 * abs(np.mean(c) - (lo + hi) / 2) * k
                if e < bs:
                    melhor, bs = c, e
            ant = melhor or ant
            out.append((t, d, ant))
        return out

    def cama(s, insts, pr, t0=0., lo=50, hi=72, vel=.45, ganho=.6, rev=.5, ataque=.35, cresc=None):
        """Acordes sustentados; insts é [(instrumento, pan), ...], do grave para o agudo."""
        vz = s.vozes(pr, lo, hi, len(insts))
        fim = pr[-1][0] + pr[-1][1]
        for i, (inst, pan) in enumerate(insts):
            # notas repetidas de acorde para acorde ficam presas
            j = 0
            while j < len(vz):
                t, d, c = vz[j]
                m = c[min(i, len(c) - 1)]
                k = j + 1
                while k < len(vz) and vz[k][2][min(i, len(vz[k][2]) - 1)] == m and d < 9:
                    d += vz[k][1]
                    k += 1
                g = 1. if not cresc else cresc[0] + (cresc[1] - cresc[0]) * t / fim
                s.tocar(inst, t0 + t, d * 1.03, m, vel, pan, rev, ganho * g, ataque, .5)
                j = k

    def coro(s, pr, t0=0., lo=50, hi=70, k=3, vogal="a", ganho=.5, rev=.75):
        for t, d, c in s.vozes(pr, lo, hi, k):
            for m in c:
                s.por(coro(m, d * s.q, vogal, s.rng), (t0 + t) * s.q, ganho / k ** .5, 0, rev)
                s.notas.append((t0 + t, d, m, ganho * .4))

    def corom(s, txt, t0=0., vogal="a", ganho=.5, rev=.75, oit=0):
        p = 0.
        for x in txt.replace("|", " ").split():
            n, _, d = x.partition(":")
            d = float(d or 1)
            if n != "r":
                s.por(coro(midi(n) + 12 * oit, d * s.q, vogal, s.rng, solta=.35), (t0 + p) * s.q, ganho, 0, rev)
            p += d

    def arpejo(s, inst, pr, padrao, passo=.5, t0=0., lo=45, vel=.5, pan=0., rev=.4, ganho=.7, solta=1.6, dura=None):
        """padrao: índices sobre as notas do acorde, a subir a partir de lo ("0 2 4 5 4 2", "-" é pausa)."""
        pt = padrao.split()
        for t, d, bx, cl in pr:
            ns = [m for m in range(lo, lo + 40) if m % 12 in cl]
            b0 = next(m for m in range(lo - 5, lo + 7) if m % 12 == bx)
            ns = [b0] + [m for m in ns if m > b0 + 2]
            i = 0
            while i * passo < d - 1e-6:
                x = pt[int(round((t / passo + i))) % len(pt)]
                if x != "-":
                    v = vel * (1.12 if i == 0 else 1) * s.rng.uniform(.88, 1.06)
                    s.tocar(inst, t0 + t + i * passo, (dura or passo * 1.6), ns[int(x)], min(1, v), pan, rev, ganho, 0, solta)
                i += 1

    def baixo(s, inst, pr, padrao="x", passo=None, t0=0., lo=33, vel=.6, ganho=.8, rev=.2, curto=1.0, solta=None, ataque=0.):
        """"x" fundamental, "5" quinta, "8" oitava, "." pausa. Sem passo, uma nota por acorde."""
        for t, d, bx, cl in pr:
            m = next(q for q in range(lo, lo + 12) if q % 12 == bx)
            if passo is None:
                s.tocar(inst, t0 + t, d * curto, m, vel, 0, rev, ganho, ataque, solta)
                continue
            i = 0
            while i * passo < d - 1e-6:
                x = padrao[int(round(t / passo + i)) % len(padrao)]
                if x != ".":
                    s.tocar(inst, t0 + t + i * passo, passo * curto, m + {"x": 0, "5": 7, "8": 12, "4": 5}[x], vel * (1.1 if i == 0 else .95), 0, rev, ganho, ataque, solta)
                i += 1

    def ritmo(s, perc, padrao, passo, t0, t1, vel=.7, pan=0., rev=.3, ganho=.6, cresc=None):
        """padrao: "X" forte, "x" médio, "o" fraco, "." nada."""
        padrao = padrao.replace(" ", "").replace("|", "")
        i = 0
        while t0 + i * passo < t1 - 1e-6:
            c = padrao[i % len(padrao)]
            if c != ".":
                v = vel * {"X": 1., "x": .72, "o": .42}[c] * s.rng.uniform(.9, 1.05)
                g = 1. if not cresc else cresc[0] + (cresc[1] - cresc[0]) * (i * passo) / (t1 - t0)
                y = b.batida(perc, v, s.rng)
                s.por(y, max(0, (t0 + i * passo) * s.q + s.rng.normal(0, s.humano * .6)), ganho * v * g, pan, rev)
            i += 1

    def timpano(s, txt, t0=0., vel=.7, ganho=.8, rev=.45):
        p = 0.
        for x in txt.replace("|", " ").split():
            n, _, d = x.partition(":")
            if n != "r":
                s.por(b.timpano(midi(n), vel, s.rng), (t0 + p) * s.q, ganho * vel, .1, rev)
            p += float(d or 1)

    def rolo(s, perc, t1, vel=.6, ganho=.5, rev=.4, pan=0.):
        """Um prato a crescer que rebenta em t1."""
        y = b.batida(perc, vel, s.rng)
        k = int(np.argmax(np.convolve(np.abs(y).max(1)[::50], np.ones(60), "same"))) * 50
        s.por(y, t1 * s.q - k / SR, ganho, pan, rev)

    def fechar(s, folga=3.5, volta=True):
        """Junta a sala, dá a volta à cauda (para repetir sem se notar), equilibra e limita."""
        # a melodia nunca fica por baixo do acompanhamento: mede-se janela a janela e sobe-se o que falta
        peso = butter(2, (300, 5000), "bandpass", fs=SR, output="sos")
        jan = np.hanning(int(5 * SR))
        jan /= jan.sum()
        def forca(x):
            return 10 * np.log10(fftconvolve((sosfilt(peso, x, axis=0) ** 2).mean(1), jan, "same").clip(1e-10))
        fm, fr = forca(s.buses["mel"][0]), forca(s.buses["resto"][0])
        g = np.where(fm > -75, np.clip(folga - (fm - fr), -3., 8.), 0.)
        g = 10 ** (fftconvolve(np.pad(g, len(jan) // 2, mode="edge"), jan, "valid")[:len(g)] / 20)[:, None]
        seco = s.buses["mel"][0] * g + s.buses["resto"][0]
        molhado = s.buses["mel"][1] * g + s.buses["resto"][1]
        ir = sala(s.sala_s)
        m = np.stack([fftconvolve(molhado[:, c], ir[:, c])[:len(seco)] for c in range(2)], 1)
        m = sosfilt(butter(2, 170, "highpass", fs=SR, output="sos"), m, axis=0)
        x = seco + m * .62
        x = sosfilt(butter(2, 28, "highpass", fs=SR, output="sos"), x, axis=0)
        if volta:
            y = x[:s.n].copy()
            y[:s.cauda] += x[s.n:s.n + s.cauda]
        else:
            y = x
        return y


def mestre(y, alvo=-19., teto=.89):
    import pyloudnorm
    l = pyloudnorm.Meter(SR).integrated_loudness(y)
    y = y * 10 ** ((alvo - l) / 20)
    # compressão leve e limite suave
    env = np.sqrt(fftconvolve((y ** 2).mean(1), np.ones(4410) / 4410, "same").clip(1e-9))
    lim = 10 ** ((alvo + 7) / 20)
    g = np.where(env > lim, (lim / env) ** .4, 1.)
    y = y * fftconvolve(np.pad(g, 2205, mode="edge"), np.ones(4411) / 4411, "valid")[:len(y), None]
    p = np.abs(y).max()
    if p > teto:
        k = .6
        a = np.abs(y)
        y = np.where(a > k, np.sign(y) * (k + (teto - k) * np.tanh((a - k) / (teto - k))), y)
    return y.astype(np.float32)
