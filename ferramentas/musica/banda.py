"""A banda: lê instrumentos gravados (VCSL e VSCO 2 CE, domínio público CC0), afina-os e toca notas.

As gravações não vêm no repositório (são gigas). Para refazer a música:
    git clone --depth 1 https://github.com/sgossner/VCSL
    git clone --depth 1 https://github.com/sgossner/VSCO-2-CE
    AMOSTRAS=/pasta/onde/estao python3 ferramentas/musica/tocar.py
"""
import os, re, glob, pickle, functools
import numpy as np, soundfile as sf
from numba import njit
from scipy.signal import resample_poly, butter, sosfilt

SR = 44100
A = os.environ.get("AMOSTRAS", "/home/claude/amostras")
V, S = A + "/VCSL/", A + "/VSCO-2-CE/"
ED, ZI, ST, ME = "Aerophones/Edge-blown Aerophones/", "Chordophones/Zithers/", "Idiophones/Struck Idiophones/", "Membranophones/Struck Membranophones/"

# nome: (pasta, filtro, tipo) — tipo "s" sustentado (pode prolongar-se), "d" dedilhado (morre sozinho)
MELO = {
    "harpa": (V + "Chordophones/Composite Chordophones/Folk Harp", "", "d"),
    "viola": (V + "Chordophones/Composite Chordophones/Strumstick/Finger", "", "d"),
    "tranh": (V + ZI + "Dan Tranh/Normal", "", "d"),
    "tranhv": (V + ZI + "Dan Tranh/Vibrato", "", "d"),
    "salterio": (V + ZI + "Psaltery, Bowed and Plucked/LongBow", "", "s"),
    "salteriop": (V + ZI + "Psaltery, Bowed and Plucked/Pluck", "", "d"),
    "cravo": (V + ZI + "Harpsichord, Italian/Sustains/stop1", "", "d"),
    "flautac": (V + ED + "Baroque Alto Recorder/SusVib", "", "s"),
    "flautas": (V + ED + "Baroque Soprano Recorder/Sustain", "", "s"),
    "flautat": (V + ED + "Baroque Tenor Recorder/SusVib", "", "s"),
    "flautab": (V + ED + "Baroque Bass Recorder/SusVib", "", "s"),
    "ocarina": (V + ED + "Ocarina, Typical/Sustains/SusVib", "", "s"),
    "orgao": (V + ED + "Pipe Organ/Quiet", "", "s"),
    "harmonica": (V + "Aerophones/Free Aerophones/Harmonica-Hohner-Super64/Sustains/Vib", "", "s"),
    "sino": (V + ST + "Tubular Bells 1", "", "d"),
    "sinetas": (V + ST + "Hand Chimes", "", "d"),
    "copos": (V + "Idiophones/Friction Idiophones/Wine Glasses/Sustains/Slow", "", "s"),
    "vibra": (V + ST + "Vibraphone/Bowed", "", "s"),
    "balafon": (V + ST + "Balafon/Traditional Mallet", "", "d"),
    "trompa": (S + "Brass/F Horn/sus", "", "s"),
    "trompac": (S + "Brass/F Horn/stac", "", "d"),
    "trompete": (S + "Brass/Trumpet/sus", "", "s"),
    "trombone": (S + "Brass/Tenor Trombone/sus", "", "s"),
    "trombonec": (S + "Brass/Tenor Trombone/stac", "", "d"),
    "tuba": (S + "Brass/Tuba/sus", "", "s"),
    "celos": (S + "Strings/Cello Section/susvib", "", "s"),
    "celosc": (S + "Strings/Cello Section/spic", "", "d"),
    "celosp": (S + "Strings/Cello Section/pizzT", "", "d"),
    "celost": (S + "Strings/Cello Section/trem", "", "s"),
    "violas": (S + "Strings/Viola Section/susvib", "", "s"),
    "violasc": (S + "Strings/Viola Section/spic", "", "d"),
    "violinos": (S + "Strings/Violin Section/susVib", "", "s"),
    "violinosc": (S + "Strings/Violin Section/Spic", "", "d"),
    "violinosp": (S + "Strings/Violin Section/Pizz", "", "d"),
    "violinost": (S + "Strings/Violin Section/Trem", "", "s"),
    "rabeca": (S + "Strings/Solo Violin/Arco Vib", "", "s"),
    "baixo": (S + "Strings/Solo Contrabass/SusVib", "", "s"),
    "baixop": (S + "Strings/Solo Contrabass/Pizz", "", "d"),
    "flauta": (S + "Woodwinds/Flute/susvib", "", "s"),
    "oboe": (S + "Woodwinds/Oboe/Vib", "", "s"),
    "fagote": (S + "Woodwinds/Bassoon/vib", "", "s"),
    "clarinete": (S + "Woodwinds/Clarinet/susLong", "", "s"),
}
PERC = {
    "darbuka1": (V + ME + "Darbuka", "Darbuka_1"), "darbuka2": (V + ME + "Darbuka", "Darbuka_2"), "darbuka3": (V + ME + "Darbuka", "Darbuka_3"),
    "adufe": (V + ME + "Frame Drum", "HDrumL_Hit_"), "adufem": (V + ME + "Frame Drum", "HitMuted"),
    "bombo": (V + ME + "Bass Drum 2", ""), "tom1": (V + ME + "Tom 1/Mallet", ""), "tom2": (V + ME + "Tom 2/Mallet", ""),
    "caixa": (V + ME + "Snare Drum, Rope Tension/Low", ""), "bigorna": (V + ST + "Anvil", ""), "pandeireta": (V + ST + "Tambourine 1", ""),
    "chocalho": (V + ST + "Shaker, Small", ""), "prato": (V + ST + "Suspended Cymbal 1", "(?i)roll|cresc|swell"), "pratoh": (V + ST + "Suspended Cymbal 1", "(?i)hit|crash"),
    "pratos": (V + ST + "Clash Cymbals 1", ""), "madeira": (V + ST + "Woodblock", ""), "crotalos": (V + ST + "Finger Cymbals", ""), "gongo": (V + ST + "Gong 1", ""),
    "nepal": (V + ST + "Hand Bells, Nepalese", ""),
    "taiko": (S + "VSCO 1 Percussion/drums/other/ethnic/giant/mallet", ""), "taikop": (S + "VSCO 1 Percussion/drums/other/ethnic/giant/sticks", ""), "taikom": (S + "VSCO 1 Percussion/drums/other/ethnic/giant/hand", ""),
}
SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(n):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", n)
    return SEMI[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


@njit(cache=True, fastmath=True)
def _yin(x, tmin, tmax, w):
    d = np.zeros(tmax + 1)
    for t in range(1, tmax + 1):
        s = 0.0
        for i in range(w):
            q = x[i] - x[i + t]
            s += q * q
        d[t] = s
    c = 0.0
    r = np.ones(tmax + 1)
    for t in range(1, tmax + 1):
        c += d[t]
        r[t] = d[t] * t / c if c > 0 else 1.0
    return r


def altura(x):
    """A frequência de uma nota gravada (YIN), ou None."""
    n = len(x)
    out = []
    for frac in (0.12, 0.25, 0.4):
        i = int(min(n * frac, SR * 0.9))
        y = x[i:i + 5200].astype(np.float64)
        if len(y) < 5200 or np.abs(y).max() < 1e-4:
            continue
        r = _yin(y, 18, 1400, 3700)
        t = 18
        lim = max(0.12, r[18:].min() * 1.6)
        while t < 1400 and r[t] > lim:
            t += 1
        while t < 1399 and r[t + 1] < r[t]:
            t += 1
        if t >= 1398:
            continue
        a, b, c = r[t - 1], r[t], r[t + 1]
        dd = a - 2 * b + c
        out.append(SR / (t + (0.5 * (a - c) / dd if dd else 0)))
    return float(np.median(out)) if out else None


def ler(f):
    x, sr = sf.read(f, dtype="float32", always_2d=True)
    if sr != SR:
        g = np.gcd(sr, SR)
        x = resample_poly(x, SR // g, sr // g, axis=0).astype(np.float32)
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    x = x[:, :2]
    m = np.abs(x).max(axis=1)
    p = m.max()
    if p < 1e-5:
        return None
    ini = int(np.argmax(m > p * 0.035))
    ini = max(0, ini - int(0.004 * SR))
    fim = len(m) - int(np.argmax(m[::-1] > p * 0.0015))
    return x[ini:fim]


CACHE = {}


def instrumento(nome):
    """[(midi verdadeiro, camada, dados, nível)] de um instrumento."""
    if nome in CACHE:
        return CACHE[nome]
    fc = "/tmp/banda_%s.pkl" % nome
    if os.path.exists(fc):
        CACHE[nome] = pickle.load(open(fc, "rb"))
        return CACHE[nome]
    pasta, filtro, tipo = MELO[nome]
    itens = []
    for f in sorted(glob.glob(glob.escape(pasta) + "/*.wav")):
        b = os.path.basename(f)
        if filtro and not re.search(filtro, b):
            continue
        m = re.search(r"(?:^|_|-| )([A-Ga-g][#b]?-?\d)(?=_|\.|-| )", b)
        if not m:
            continue
        if re.search(r"(?i)rr[2-9]|_[2-9]\.wav$", b) and not re.search(r"(?i)_v\d\.wav|vl\d\.wav", b):
            continue
        n = midi(m[1][0].upper() + m[1][1:])
        x = ler(f)
        if x is None or len(x) < 1500:
            continue
        v = 1.0
        q = re.search(r"(?i)_(ppp|pp|p|mp|mf|f|ff|fff)(?=_|\.)", b)
        if q:
            v = {"ppp": .1, "pp": .2, "p": .35, "mp": .5, "mf": .62, "f": .8, "ff": .95, "fff": 1}[q[1].lower()]
        q = re.search(r"(?i)_vl?(\d)", b)
        if q:
            v = int(q[1])
        itens.append([n, v, x, altura(x.mean(axis=1)), b])
    if not itens:
        raise SystemExit("sem amostras: " + nome + " " + pasta)
    # os nomes das notas usam oitavas diferentes de coleção para coleção: vê-se pela altura medida
    dif = [12 * np.log2(i[3] / hz(i[0])) for i in itens if i[3]]
    oit = 12 * round(float(np.median(dif)) / 12) if dif and nome not in ("sino",) else (12 if nome == "sino" else 0)
    vmax = max(i[1] for i in itens)
    out = []
    for n, v, x, fz, b in itens:
        certo = n + oit
        fino = 0.0
        if fz and nome not in ("sino", "vibra", "balafon"):
            c = 12 * np.log2(fz / hz(certo))
            c -= 12 * round(c / 12)
            if abs(c) < 0.75:
                fino = c
        corpo = x[int(.05 * SR):int(1.2 * SR)] if tipo == "s" else x[:int(.35 * SR)]
        niv = float(np.sqrt((corpo ** 2).mean())) + 1e-6
        out.append((certo + fino, v / vmax, x, niv))
    CACHE[nome] = out
    pickle.dump(out, open(fc, "wb"))
    print("%-10s %3d amostras, oitava %+d, de %.0f a %.0f" % (nome, len(out), oit, min(o[0] for o in out), max(o[0] for o in out)))
    return out


@njit(cache=True, fastmath=True)
def _ler_a(x, pos0, passo, n):
    out = np.zeros((n, 2), np.float32)
    m = len(x) - 3
    p = pos0
    for i in range(n):
        k = int(p)
        if k >= m:
            break
        f = p - k
        for c in range(2):
            a, b, d, e = (x[k - 1, c] if k > 0 else x[k, c]), x[k, c], x[k + 1, c], x[k + 2, c]
            out[i, c] = b + 0.5 * f * (d - a + f * (2 * a - 5 * b + 4 * d - e + f * (3 * (b - d) + e - a)))
        p += passo
    return out


def prolongar(x, n):
    """Uma nota sustentada que tem de durar mais do que a gravação: repete-se o meio, com passagens suaves."""
    if len(x) >= n:
        return x
    a, b = int(len(x) * 0.32), int(len(x) * 0.80)
    cf = min(int(0.30 * SR), (b - a) // 3)
    out = x[:b].copy()
    w = np.linspace(0, 1, cf, dtype=np.float32)[:, None]
    meio = x[a:b]
    while len(out) < n:
        out = np.concatenate([out[:-cf], out[-cf:] * np.cos(w * np.pi / 2) + meio[:cf] * np.sin(w * np.pi / 2), meio[cf:]])
    return out


def nota(nome, m, dur, vel, ataque=0.0, solta=None, tom=0.0):
    """Uma nota: instrumento, altura (midi), segundos, força 0..1. Devolve estéreo."""
    am = instrumento(nome)
    tipo = MELO[nome][2]
    melhor = min(am, key=lambda q: abs(q[0] - m) * 1.0 + abs(q[1] - vel) * 3.0 + (3 if abs(q[0] - m) > 5 else 0))
    f0, _, x, niv = melhor
    passo = 2 ** ((m + tom - f0) / 12)
    solta = solta if solta is not None else (0.22 if tipo == "s" else 0.6)
    n = int((dur + solta) * SR)
    if tipo == "s":
        x = prolongar(x, int(n * passo) + 8)
    y = _ler_a(x, 0.0, passo, n)
    env = np.ones(n, np.float32)
    if ataque > 0:
        k = min(n, int(ataque * SR))
        env[:k] = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    k = min(n, int(solta * SR))
    env[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return y * env[:, None] * (0.09 / niv)


PC = {}


def batida(nome, vel, rng):
    if nome not in PC:
        pasta, filtro = PERC[nome]
        l = []
        for f in sorted(glob.glob(glob.escape(pasta) + "/*.wav")):
            if filtro and not re.search(filtro, os.path.basename(f)):
                continue
            x = ler(f)
            if x is not None:
                l.append((float(np.abs(x).max()), x[:int(9 * SR)]))
        if not l:
            raise SystemExit("sem batidas: " + nome + str(os.listdir(pasta)[:9]))
        l.sort(key=lambda q: q[0])
        PC[nome] = l
    l = PC[nome]
    c = int(np.clip(vel, 0, .999) * len(l))
    k = int(np.clip(c + rng.integers(-1, 2), 0, len(l) - 1))
    p, x = l[k]
    return x * (0.35 / p)


TP = []


def timpano(m, vel, rng):
    """Os tímpanos gravados, afinados pela altura que se mede neles."""
    if not TP:
        for f in sorted(glob.glob(glob.escape(V + ME + "Timpani 1/Hit") + "/*.wav")):
            x = ler(f)
            y = x.mean(axis=1)[int(.08 * SR):int(1.2 * SR)]
            e = np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 18))
            q = np.fft.rfftfreq(1 << 18, 1 / SR)
            k = (q > 60) & (q < 260)
            fz = q[k][np.argmax(e[k])]
            v = int(re.search(r"_v(\d)", f)[1])
            TP.append((69 + 12 * np.log2(fz / 440), v, x, float(np.abs(x).max())))
    q = min(TP, key=lambda a: abs(a[0] - m) + 2.2 * abs(a[1] - (2 + 2 * vel)) + rng.uniform(0, .4))
    return _ler_a(q[2], 0., 2 ** ((m - q[0]) / 12), int(3.5 * SR)) * (.4 / q[3])
