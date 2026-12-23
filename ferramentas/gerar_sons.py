#!/usr/bin/env python3
"""Gera todos os sons do jogo por síntese e guarda-os em sons/*.wav. Não usa gravações de ninguém.
Os sons do corpo a corpo (lamina, escudo, carne, grito, refrega) são trocados a seguir por montar_sons.py, feitos de gravações CC0.

Três ideias evitam que soe a brinquedo:
  - o ferro não tem uma nota: cada golpe são dezenas de parciais desafinadas, um estalo e o raspar da lâmina;
  - as vozes têm garganta: um impulso glotal que treme, passado pelas ressonâncias de uma boca. Uma multidão são muitas vozes;
  - tudo se passa ao ar livre: cada som leva um pouco de eco do campo.

Para trocar um som por um ficheiro teu, põe um .wav com o mesmo nome na pasta sons/ (e não voltes a correr isto).
    python3 ferramentas/gerar_sons.py [nomes...]        (precisa de numpy e scipy)
"""
import os, sys, wave
import numpy as np
from scipy import signal

SR = 44100
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sons")
rng = np.random.default_rng(1411)
U = rng.uniform
TAU = 2 * np.pi


def t(d): return np.arange(int(SR * d)) / SR
def ruido(d): return rng.standard_normal(int(SR * d))
def filtro(x, tipo, f, ordem=2): return signal.sosfilt(signal.butter(ordem, f, btype=tipo, fs=SR, output="sos"), x)
def norm(x, p=0.8): m = np.max(np.abs(x)); return x if m == 0 else x * (p / m)


def pontas(x, a=2, b=12):
    x = x.copy(); n = max(1, int(SR * a / 1000)); m = max(1, int(SR * b / 1000)); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m); return x


def por(base, som, q, g=1.0):
    i = int(SR * q)
    if 0 <= i < len(base): j = min(len(base), i + len(som)); base[i:j] += som[:j - i] * g


def em_ciclo(x, cruz=0.5):
    n = int(SR * cruz); c = x[:-n].copy(); k = np.sqrt(np.linspace(0, 1, n)); c[:n] = c[:n] * k + x[-n:] * k[::-1]; return c


def _ir(cauda, brilho):
    n = int(SR * cauda * 2.2); x = np.arange(n) / SR; r = np.random.default_rng(7); h = r.standard_normal(n) * np.exp(-x / (cauda * 0.45)); h = signal.sosfilt(signal.butter(1, brilho, fs=SR, output="sos"), h)
    h /= np.sqrt(np.sum(h ** 2)); h *= 0.5
    for d, g in ((0.017, .5), (0.031, -.4), (0.047, .33), (0.074, .25)): h[int(d * SR)] += g
    return h


IRS = {}
def campo(x, molhado=0.22, cauda=0.7, brilho=2600, resto=None):
    """O eco do sítio."""
    k = (cauda, brilho)
    if k not in IRS: IRS[k] = _ir(*k)
    e = signal.fftconvolve(x, IRS[k]); y = np.zeros(len(x) + int(SR * (cauda if resto is None else resto))); y[:len(x)] += x; m = min(len(y), len(e)); y[:m] += e[:m] * molhado; return y


def apertar(x, k=1.6): return np.tanh(norm(x, 1.0) * k) / np.tanh(k)


def guardar(nome, x, pico=0.8, sr=SR):
    if sr != SR: x = signal.resample_poly(x, sr, SR)
    d = (np.clip(norm(np.asarray(x, float), pico), -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(PASTA, nome + ".wav"), "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(sr); f.writeframes(d.tobytes())
    print(f"{nome:16s} {len(x) / sr:5.2f} s")


# ---------- ferro, madeira e couro ----------

def modos(d, n, lo, hi, q0, q1, queda=0.6):
    """Muitas parciais sem relação umas com as outras. Quanto mais aguda, mais depressa morre."""
    x = t(d); s = np.zeros_like(x)
    for _ in range(n):
        f = np.exp(U(np.log(lo), np.log(hi))); q = U(q0, q1) * (lo / f) ** 0.35; s += U(0.3, 1) * (lo / f) ** queda * np.sin(TAU * f * x + U(0, 6.28)) * np.exp(-x / q)
    return s / np.sqrt(n)


def lamina(d=0.5, peso=1.0):
    """Lâmina contra lâmina: estalo, ferro a vibrar todo desafinado, o raspar e o peso do braço."""
    x = t(d); estalo = filtro(ruido(d), "highpass", 1500) * np.exp(-x / 0.0025) * 1.3
    ferro = modos(d, 46, 1700 / peso, 11500, 0.03, 0.085, 0.35) * (1 - np.exp(-x / 0.0006))
    corpo = modos(d, 9, 260 / peso, 900, 0.018, 0.04) * 1.1
    f = U(2600, 4200); raspa = filtro(ruido(d), "bandpass", [f, f * 2.1]) * np.exp(-((x - U(0.03, 0.07)) / U(0.018, 0.04)) ** 2) * U(0.12, 0.4)
    tremor = 1 + 0.5 * filtro(ruido(d), "lowpass", 90) * 6
    return pontas(apertar(estalo + ferro * 1.1 * np.clip(tremor, 0.2, 2) + corpo + raspa, 1.9), 0.3)


def escudo(d=0.42, g=1.0):
    """Golpe num escudo de tábua: seco, grave, com o couro a segurar."""
    x = t(d); s = modos(d, 16, 190 / g, 1150 / g, 0.028, 0.06, 0.45) * 2.0 + np.sin(TAU * (112 / g) * x * (1 + 0.5 * np.exp(-x / 0.015))) * np.exp(-x / 0.045) * 0.42
    s += filtro(ruido(d), "bandpass", [350, 2400]) * np.exp(-x / 0.008) * 0.9
    return pontas(apertar(s, 1.7), 0.3)


def carne(d=0.3):
    """Golpe em malha e couro: abafado, com um punhado de anéis de ferro."""
    x = t(d); s = filtro(ruido(d), "lowpass", 900) * np.exp(-x / 0.022) * 1.2 + np.sin(TAU * 118 * x) * np.exp(-x / 0.035) * 0.45
    for _ in range(14): por(s, filtro(ruido(0.02), "bandpass", [2400, 6500]) * np.exp(-t(0.02) / 0.003), U(0, 0.07), U(0.03, 0.14))
    return pontas(apertar(s, 1.5), 0.3)


def malha(d, dens=60, g=1.0):
    """Ferragens e malha a chocalhar."""
    s = np.zeros(int(SR * d))
    for _ in range(int(dens * d)): e = U(0.008, 0.03); por(s, filtro(ruido(e), "bandpass", [U(1800, 3200), U(4500, 8000)]) * np.exp(-t(e) / (e * .25)), U(0, d - .04), U(0.1, 1) ** 2 * g)
    return s


def timbale(d=1.5, f0=54, forca=1.0):
    x = t(d); s = np.zeros_like(x); desce = 1 + 0.55 * np.exp(-x / 0.022)
    for r, a, q in ((1, 1, .34), (1.59, .55, .19), (2.14, .4, .13), (2.65, .25, .1), (3.16, .18, .07)): s += a * np.sin(TAU * np.cumsum(f0 * r * desce) / SR) * np.exp(-x / q)
    s += filtro(ruido(d), "lowpass", 700) * np.exp(-x / 0.014) * 1.3 * forca + filtro(ruido(d), "bandpass", [900, 2600]) * np.exp(-x / 0.004) * 0.5
    return pontas(apertar(s, 1.5), 0.3)


# ---------- vozes ----------

VOGAIS = {"a": (760, 1240, 2550, 3500), "o": (480, 880, 2450, 3300), "e": (560, 1750, 2500, 3500), "u": (350, 700, 2300, 3200), "r": (430, 1150, 1700, 3200)}


def voz(d, f0, vogais="a", grito=0.6, sobe=0.12, tam=1.0):
    """Um homem a gritar. "grito": quão rouca e aberta sai a voz."""
    x = t(d); n = len(x); u = x / d
    alt = f0 * (1 + sobe * np.sin(np.pi * np.clip(u * 1.25, 0, 1)) - 0.16 * np.clip((u - .6) / .4, 0, 1) ** 1.5) * (1 + 0.012 * np.clip(filtro(ruido(d), "lowpass", 14) * 26, -2, 2))
    fase = np.cumsum(alt) / SR % 1.0
    fonte = np.where(fase < 0.62, np.sin(np.pi * fase / 0.62) ** 2, -1.6 * np.exp(-(fase - 0.62) / 0.045)); fonte = np.diff(fonte, prepend=0) * 9
    rouco = 1 - grito * 0.45 * (0.5 + 0.5 * np.sin(TAU * np.cumsum(alt * 0.5) / SR + 2 * filtro(ruido(d), "lowpass", 40) * 8))
    fonte = fonte * rouco + ruido(d) * (0.05 + 0.16 * grito) * (0.35 + 0.65 * (fase < 0.6))
    s = np.zeros(n); k = len(vogais)
    for i, v in enumerate(vogais):
        peso = np.clip(1 - np.abs(u * (k - 1) - i), 0, 1) if k > 1 else 1.0
        for f, l, a in zip(VOGAIS[v], (95, 120, 170, 260), (1, .75, .42, .25)):
            f = f / tam * (1 + 0.12 * grito); b, a_ = signal.iirpeak(f, f / (l * (1.2 + grito)), fs=SR); s += signal.lfilter(b, a_, fonte) * a * peso
    e = np.clip(x / U(0.025, 0.06), 0, 1) * np.clip((d - x) / (d * 0.42), 0, 1) ** 1.2
    return apertar(filtro(s * e, "highpass", 110), 1.0 + grito)


def multidao(d, n, vog=("a", "oa", "ra", "e", "ea"), f=(105, 215), dur=(0.35, 1.1), grito=(0.35, 0.95), solta=0.25):
    """Muita gente. Só uma parte está perto; os outros são um mar de vozes."""
    s = np.zeros(int(SR * d)); banco = [voz(U(*dur), U(*f), vog[int(rng.integers(len(vog)))], U(*grito), U(0.02, 0.3), U(0.92, 1.12)) for _ in range(min(n, 34))]
    for k in range(n):
        v = banco[k % len(banco)]; longe = U(0, 1); w = filtro(v, "lowpass", 900 + 3600 * (1 - longe), 1); por(s, w, U(0, max(0.01, d - len(v) / SR)), (0.18 + (1 - longe) ** 2 * 0.8) * (1 if rng.random() < solta else 0.5))
    return s


# ---------- trompas ----------

def trompa(freq, d, forca=1.0, coro=3, escorrega=0.10):
    """Corno de guerra: os lábios zumbem, a nota agarra com atraso e o brilho cresce com o sopro."""
    x = t(d); s = np.zeros_like(x)
    for c in range(coro):
        at = U(0.04, 0.09); sopro = np.clip(x / at, 0, 1) ** 1.4 * np.clip((d - x) / min(0.28, d * .4), 0, 1) ** 1.3 * (1 + 0.05 * np.clip(filtro(ruido(d), "lowpass", 7) * 30, -1.5, 1.5))
        f = freq * U(0.994, 1.006) * (1 - escorrega * np.exp(-x / 0.045)) * (1 + 0.0035 * np.sin(TAU * U(4.6, 5.6) * x + U(0, 6)) * np.clip((x - .3) / .4, 0, 1)); fase = TAU * np.cumsum(f) / SR; y = np.zeros_like(x)
        for h in range(1, 26):
            if freq * h > 9000: break
            corte = (3.0 + 7.5 * forca * sopro); y += np.sin(h * fase + U(0, .6)) * np.exp(-h / corte) * (0.55 if h == 1 else 1.0)
        zumbe = 1 + 0.22 * forca * filtro(ruido(d), "lowpass", 60) * 7; por(s, y * sopro * np.clip(zumbe, .3, 1.8), U(0, 0.025))
    s += filtro(ruido(d), "bandpass", [700, 3200]) * np.exp(-x / 0.05) * 0.5
    return filtro(apertar(s, 1.3), "highpass", 80)


def frase(notas, forca=1.0, coro=3):
    tot = sum(d for _, d in notas) + 0.3; s = np.zeros(int(SR * tot)); q = 0.0
    for f, d in notas:
        if f: por(s, trompa(f, d + 0.06, forca, coro), q)
        q += d
    return s


# ---------- setas, cascos, passos, fogo ----------

def seta_sai():
    x = t(0.16); return np.sin(TAU * U(120, 190) * x * (1 + .5 * np.exp(-x / .008))) * np.exp(-x / .024) + filtro(ruido(.16), "bandpass", [500, 2600]) * np.exp(-x / .007) * .9


def assobio(d, de, ate, larg=0.35):
    x = t(d); f = de * (ate / de) ** (x / d); r = ruido(d); out = np.zeros_like(x); N = 1024; jan = np.hanning(N)
    for i in range(0, len(x) - N, N // 2): c = f[i + N // 2]; out[i:i + N] += filtro(r[i:i + N], "bandpass", [c * (1 - larg), c * (1 + larg)]) * jan
    return out * np.sin(np.pi * x / d) ** 1.6


def espeta():
    x = t(0.16); return filtro(ruido(.16), "bandpass", [280, 1900]) * np.exp(-x / .010) + np.sin(TAU * U(95, 170) * x) * np.exp(-x / .028) * .9 + np.sin(TAU * U(38, 60) * x * 6) * np.exp(-x / .03) * .15


def casco():
    x = t(0.16); return np.sin(TAU * U(88, 135) * x * (1 + 1.2 * np.exp(-x / .007))) * np.exp(-x / .028) * .9 + filtro(ruido(.16), "bandpass", [160, U(900, 1700)]) * np.exp(-x / .013) * .9 + filtro(ruido(.16), "bandpass", [900, 3200]) * np.exp(-((x - .03) / .02) ** 2) * .13


def bota():
    x = t(0.2); return filtro(ruido(.2), "bandpass", [130, U(600, 1100)]) * np.exp(-x / .024) + np.sin(TAU * U(85, 120) * x) * np.exp(-x / .025) * .3 + filtro(ruido(.2), "bandpass", [700, 2500]) * np.exp(-((x - .045) / .025) ** 2) * .12


# ---------- os sons ----------

def f_golpes():
    for i in range(8): guardar(f"lamina_{i + 1}", campo(lamina(U(.35, .6), U(.8, 1.5)), .16, .5, 3200, .3), .72)
    for i in range(4): guardar(f"escudo_{i + 1}", campo(escudo(.42, U(.8, 1.25)), .18, .5, 1800, .25), .8)
    for i in range(3): guardar(f"carne_{i + 1}", campo(carne(), .14, .4, 1500, .2), .75)
    for i in range(6): guardar(f"grito_{i + 1}", campo(voz(U(.3, .62), U(115, 200), ["a", "ra", "ea", "o", "ae", "oa"][i], U(.5, 1), U(.05, .35), U(.92, 1.1)), .25, .7, 2400, .4), .6)
    s = timbale(1.0, 46, 1.2); por(s, escudo(.5, 1.5), .0, 1.2); por(s, modos(.6, 14, 70, 420, .05, .14), 0, .9); guardar("estrondo", campo(s, .35, 1.1, 1500, .7), .9)


def f_refrega():
    """O barulho de fundo de uma luta: perto e longe, ferro, tábuas, botas. Sem vozes (essas estão em "gritaria")."""
    d = 13.0; s = np.zeros(int(SR * d)); L = [lamina(U(.3, .55), U(.8, 1.7)) for _ in range(20)]; E = [escudo(.4, U(.75, 1.35)) for _ in range(12)]; C = [carne() for _ in range(8)]
    for _ in range(330):
        longe = U(0, 1); B = L if rng.random() < .40 else (E if rng.random() < .62 else C); x = B[int(rng.integers(len(B)))]; por(s, filtro(x, "lowpass", 700 + 6500 * (1 - longe) ** 2, 1), U(0, d - .6), (.10 + .55 * (1 - longe) ** 2.4) * U(.5, 1.1))
    for _ in range(160): por(s, bota(), U(0, d - .3), U(.05, .22))
    s += malha(d, 70, .07); guardar("refrega", em_ciclo(campo(s, .38, 1.0, 1800)[:len(s)], .9), .8, 32000)


def f_gritaria():
    d = 12.0; s = multidao(d, 300, dur=(.35, 1.2)) + multidao(d, 60, ("o", "u", "ou"), (85, 130), (.8, 1.8), (.1, .4), 0) * .5
    onda = 1 + .35 * np.clip(filtro(ruido(d), "lowpass", .7) * 90, -1.3, 1.3); guardar("gritaria", em_ciclo(campo(s * onda, .55, 1.3, 1700)[:len(s)], 1.0), .75, 32000)


def f_tiro():
    for i in range(2):
        s = np.zeros(int(SR * 1.7))
        for _ in range(26): q = abs(rng.normal(.10, .07)); por(s, seta_sai(), q, U(.3, 1)); por(s, assobio(U(.5, .95), U(2600, 4200), U(700, 1300)), q + .02, U(.25, .8))
        guardar(f"salva_{i + 1}", campo(s, .16, .6, 2400, .3), .7)
    s = np.zeros(int(SR * 1.1))
    for _ in range(26): por(s, espeta(), U(0, .65) ** 1.1, U(.25, 1))
    for _ in range(4): por(s, escudo(.3, .8), U(.05, .6), U(.2, .5))
    guardar("flechas_caem", campo(s, .2, .5, 1800, .3), .7)
    s = assobio(1.3, 500, 210, .5) * 1.4; por(s, modos(.5, 12, 80, 500, .05, .12), 0, .8); guardar("trabuco", campo(s, .3, .9, 1500, .5), .8)


def f_andar():
    d = 5.4; s = np.zeros(int(SR * d))
    for _ in range(11):
        k = U(0, .45); r = U(.40, .47); g = U(.35, 1)
        while k < d - .3:
            for j, a in ((0, .7), (.075, .8), (.15, 1), ): por(s, casco(), k + j + U(-.008, .008), g * a)
            k += r * U(.97, 1.03)
    guardar("cascos", em_ciclo(campo(s + malha(d, 45, .10), .22, .6, 1500)[:len(s)], .5), .8, 32000)
    d = 5.32; s = np.zeros(int(SR * d)); B = [bota() for _ in range(24)]
    for _ in range(44):
        k = U(0, .1) + (0 if rng.random() < .75 else U(0, .56)); g = U(.15, .7)
        while k < d - .3: por(s, B[int(rng.integers(24))], k + U(-.028, .028), g); k += .56
    x = t(d); s += malha(d, 90, .16) * (.45 + .55 * np.abs(np.sin(np.pi * x / .56)) ** 2); guardar("marcha", em_ciclo(campo(s, .25, .7, 1600)[:len(s)], .28 * 2), .65, 32000)


def f_trompas():
    G, D, A, C, F = 98.0, 146.83, 110.0, 130.81, 174.61
    s = frase([(G, .42), (D, .42), (G * 2, 1.35)], 1.0, 4); por(s, timbale(), 0, .8); por(s, timbale(), .84, 1.1); guardar("trompa_inicio", campo(s, .45, 1.6, 2200, 1.3), .8)
    s = frase([(D, .16), (D, .16), (G * 2, .75)], 1.15, 4); guardar("trompa_carga", campo(s, .4, 1.4, 2400, 1.0), .8)
    guardar("trompa_longe", campo(filtro(frase([(G, 1.0), (F * .75, 1.5)], .7, 3), "lowpass", 1100), .9, 2.0, 1300, 1.4), .6)
    guardar("tambor", campo(timbale(1.5, 50, 1.2), .3, 1.1, 1500, .8), .9)


def f_gente():
    s = np.zeros(int(SR * 2.3))
    for _ in range(120): por(s, casco(), U(0, 1.3), U(.3, 1))
    s *= np.clip(1.35 - t(2.3) / 1.4, 0, 1); por(s, multidao(1.5, 46, ("a", "ra", "ea"), (125, 235), (.5, 1.1), (.7, 1)), .0, 1.1)
    for k in range(9): por(s, [lamina(.5, 1.5), escudo(.5, 1.4), carne()][k % 3], .72 + U(0, .22), U(.8, 1.4))
    por(s, timbale(.9, 44), .74, 1.6); guardar("carga", campo(s, .3, 1.0, 2000, .5), .9)
    s = multidao(1.9, 46, ("a", "ra", "oa"), (120, 225), (.7, 1.4), (.6, 1)); guardar("brado", campo(s * np.clip(t(1.9) / .15, 0, 1), .4, 1.2, 2200, .8), .75)
    s = multidao(2.4, 34, ("ae", "ao", "eo", "a"), (150, 265), (.4, .9), (.4, .9)) * np.exp(-t(2.4) / 1.3)
    for _ in range(60): por(s, bota(), U(0, 2.1), U(.1, .4) )
    guardar("fuga", campo(s, .4, 1.1, 1900, .6), .65)


def f_fim():
    C, E_, G, c = 130.81, 164.81, 196.0, 261.63
    s = np.zeros(int(SR * 6.0)); por(s, frase([(C, .36), (E_, .36), (G, .36), (c, 2.2)], 1.05, 3), 0); por(s, trompa(E_ * 2, 2.1, .9, 2), 1.08, .55); por(s, trompa(G, 2.1, .9, 2), 1.08, .7); por(s, trompa(C, 2.3, .8, 2), 1.08, .8)
    for q, g in ((0, .8), (.36, .8), (.72, .8), (1.08, 1.5), (1.6, .8), (2.12, 1.2)): por(s, timbale(), q, g)
    por(s, multidao(3.4, 170, ("a", "ea", "oa", "e"), (120, 240), (.6, 1.5), (.35, .9)) * np.sin(np.pi * np.clip(t(3.4) / 3.4, 0, 1)) ** .7, 1.2, 1.3); guardar("vitoria", campo(s, .4, 1.7, 2300, 1.0), .85)
    s = np.zeros(int(SR * 5.6)); por(s, frase([(110, .9), (87.3, .9), (73.4, 2.4)], .55, 3), 0); por(s, trompa(87.3, 2.4, .45, 2), 1.8, .6)
    for q in (0, .9, 1.8, 2.7, 3.6): por(s, timbale(1.6, 42), q, 1.3 if q < 3 else .8)
    guardar("derrota", campo(filtro(s, "lowpass", 1900), .7, 2.2, 1400, 1.4), .8)


def f_dragao():
    def rugido(d, f0, sobe):
        x = t(d); u = x / d; alt = f0 * (1 + sobe * np.sin(np.pi * u ** .7)); fase = np.cumsum(alt) / SR; s = np.zeros_like(x)
        for h in range(1, 40): s += np.sin(TAU * h * fase + 1.3 * filtro(ruido(d), "lowpass", 30) * 9) / h ** .55
        ronca = np.clip(.55 + .6 * np.sin(TAU * np.cumsum(27 + 9 * u) / SR + 3 * filtro(ruido(d), "lowpass", 12) * 14), .05, 1.4); r = (s * .5 + ruido(d) * 1.4) * ronca; o = np.zeros_like(x)
        for f, l, a in ((260, 150, 1), (620, 260, .9), (1150, 420, .6), (2500, 900, .3)):
            f1 = f * (1 + .5 * np.sin(np.pi * u)); N = 2048; jan = np.hanning(N)
            for i in range(0, len(x) - N, N // 2): c = f1[i + N // 2]; o[i:i + N] += filtro(r[i:i + N], "bandpass", [max(60, c - l / 2), c + l / 2]) * jan * a
        return o * np.clip(x / .12, 0, 1) * np.clip((d - x) / (d * .5), 0, 1) ** 1.3
    s = rugido(2.6, 52, .5); por(s, rugido(2.2, 118, .9), .1, .45); guardar("rugido", campo(apertar(s, 2.2), .5, 1.9, 1900, 1.4), .95)
    d = 2.6; x = t(d); s = filtro(np.cumsum(ruido(d)), "bandpass", [40, 900]); s = s / np.max(np.abs(s)) + filtro(ruido(d), "bandpass", [600, 5000]) * .16 * (1 + filtro(ruido(d), "lowpass", 20) * 12)
    for _ in range(70): por(s, filtro(ruido(.02), "highpass", 1200) * np.exp(-t(.02) / .002), U(.1, d - .1), U(.05, .4))
    guardar("fogo", campo(s * np.clip(x / .08, 0, 1) * np.clip((d - x) / 1.2, 0, 1), .25, .9, 1600, .5), .85)
    d = .7; x = t(d); guardar("asas", campo(filtro(ruido(d), "lowpass", 420) * np.sin(np.pi * x / d) ** 2.2 + assobio(d, 900, 260, .5) * .4, .2, .6, 900, .3), .8)


def f_interface():
    x = t(.09); guardar("clique", filtro(ruido(.09), "bandpass", [250, 1500]) * np.exp(-x / .006) + np.sin(TAU * 165 * x) * np.exp(-x / .014) * .8, .32)
    guardar("ordem", campo(timbale(.4, 92, .8) * np.exp(-t(.4) / .1) + malha(.4, 60, .16), .2, .5, 1600, .2), .5)
    x = t(.5); s = np.zeros(int(SR * .5))
    for q, a, b in ((.0, 900, 4200), (.12, 600, 3000), (.23, 900, 5200)): e = U(.12, .2); por(s, filtro(ruido(e), "bandpass", [a, b]) * np.sin(np.pi * t(e) / e) ** 1.5 * np.clip(1 + filtro(ruido(e), "lowpass", 90) * 7, .1, 2.5), q, U(.5, 1))
    guardar("pagina", pontas(s, 4, 40), .32)
    s = filtro(ruido(.4), "lowpass", 600) * np.exp(-t(.4) / .02) + np.sin(TAU * 95 * t(.4)) * np.exp(-t(.4) / .05)
    for _ in range(16): por(s, filtro(ruido(.012), "bandpass", [1200, 4000]) * np.exp(-t(.012) / .002), .02 + U(0, .16), U(.08, .4))
    guardar("lacre", campo(s, .12, .3, 1500, .15), .55)
    s = np.zeros(int(SR * 1.8)); por(s, timbale(1.2, 62, .6), 0, .7); por(s, frase([(146.83, .2), (196, .8)], .55, 2), .02, .8); guardar("feito", campo(s, .5, 1.3, 1500, .8), .5)


def f_ambiente():
    """Campo ao fim da tarde: vento a ir e vir, folhas, e pássaros ao longe."""
    r = np.random.default_rng(2611); d = 48.0; n = int(SR * d); raj = filtro(r.standard_normal(n), "lowpass", .12, 1); raj = (raj - raj.min()) / (np.ptp(raj)); raj = .25 + .75 * raj ** 1.5
    v = filtro(filtro(np.cumsum(r.standard_normal(n)), "highpass", 25., 1), "lowpass", 320.); fo = filtro(r.standard_normal(n), "bandpass", [500, 1600]); base = v / np.max(np.abs(v)) * raj * .8 + fo / np.max(np.abs(fo)) * np.clip(raj - .45, 0, 1) * .35; q = 2.0
    while q < d - 3:
        f0 = r.uniform(1900, 2900); e = np.zeros(int(SR * 1.6))
        for k in range(int(r.integers(3, 7))): D = r.uniform(.06, .11); xx = t(D); f = f0 * (1 + .12 * np.sin(TAU * r.uniform(25, 40) * xx)) * (1 + r.uniform(-.15, .2) * xx / D); por(e, np.sin(TAU * np.cumsum(f) / SR) * np.sin(np.pi * xx / D) ** 2, k * r.uniform(.11, .17), 1)
        por(base, campo(filtro(e, "lowpass", 3200), .9, 1.2, 1800, .6), q, r.uniform(.018, .04)); q += r.uniform(4, 9)
    guardar("ambiente", em_ciclo(base, 2.5), .45, 22050)


if __name__ == "__main__":
    os.makedirs(PASTA, exist_ok=True); quais = sys.argv[1:]
    for nome, f in list(globals().items()):
        if nome.startswith("f_") and (not quais or nome[2:] in quais): f()
