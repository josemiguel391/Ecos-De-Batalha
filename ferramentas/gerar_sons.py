#!/usr/bin/env python3
"""Gera todos os sons do jogo por síntese (ruído filtrado e ondas simples) e guarda-os em sons/*.wav.

Não usa gravações de ninguém. Para trocar um som por um ficheiro teu, basta pôr um .wav com o mesmo nome
na pasta sons/ (e não voltar a correr isto, senão é substituído).

    python3 ferramentas/gerar_sons.py        (precisa de numpy e scipy)
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 22050
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sons")
rng = np.random.default_rng(1411)


def t(dur):
    return np.arange(int(SR * dur)) / SR


def ruido(dur):
    return rng.standard_normal(int(SR * dur))


def filtro(x, tipo, freq, ordem=2):
    sos = signal.butter(ordem, freq, btype=tipo, fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def env(n, ataque, queda, forma=1.0):
    """Sobe em 'ataque' segundos e cai exponencialmente com constante 'queda'."""
    x = np.arange(n) / SR
    e = np.exp(-x / queda) ** forma
    a = int(SR * ataque)
    if a > 0:
        e[:a] *= np.linspace(0.0, 1.0, a)
    return e


def norm(x, pico=0.8):
    m = np.max(np.abs(x))
    return x if m == 0 else x * (pico / m)


def pontas(x, ms=6):
    n = int(SR * ms / 1000)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def em_ciclo(x, cruz=0.4):
    """Torna um som repetível sem estalo: cruza o fim com o princípio."""
    n = int(SR * cruz)
    corpo = x[:-n].copy()
    k = np.linspace(0, 1, n)
    corpo[:n] = corpo[:n] * k + x[-n:] * (1 - k)
    return corpo


def por(base, som, quando, ganho=1.0):
    i = int(SR * quando)
    j = min(len(base), i + len(som))
    if i < len(base):
        base[i:j] += som[: j - i] * ganho


def guardar(nome, x, pico=0.8):
    x = norm(np.asarray(x, dtype=np.float64), pico)
    dados = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(PASTA, nome + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(dados.tobytes())
    print(f"{nome:16s} {len(x) / SR:5.2f} s")


# ---------- peças ----------

def clangor(freq=1500.0, dur=0.5):
    """Ferro contra ferro: parciais desafinadas a morrer depressa, mais um estalido."""
    x = t(dur)
    s = np.zeros_like(x)
    for razao, amp, q in [(1.0, 1.0, 0.09), (1.47, 0.7, 0.07), (2.09, 0.55, 0.05), (2.83, 0.4, 0.04), (3.61, 0.3, 0.03), (5.2, 0.2, 0.02)]:
        f = freq * razao * (1 + rng.uniform(-0.03, 0.03))
        s += amp * np.sin(2 * np.pi * f * x + rng.uniform(0, 6.28)) * np.exp(-x / (q * rng.uniform(0.8, 1.3)))
    estalo = filtro(ruido(dur), "bandpass", [1800, 5500]) * np.exp(-x / 0.01) * 0.5
    return pontas(filtro(s + estalo, "lowpass", 6500), 2)


def pancada(dur=0.35, grave=120.0):
    """Escudo de madeira: pancada surda."""
    x = t(dur)
    corpo = np.sin(2 * np.pi * grave * x * (1 + 0.6 * np.exp(-x / 0.02))) * np.exp(-x / 0.07)
    tabua = filtro(ruido(dur), "bandpass", [300, 1400]) * np.exp(-x / 0.035)
    return pontas(corpo + 0.8 * tabua, 2)


def tambor(dur=0.9, grave=62.0):
    x = t(dur)
    corpo = np.sin(2 * np.pi * grave * x * (1 + 0.9 * np.exp(-x / 0.03))) * np.exp(-x / 0.22)
    pele = filtro(ruido(dur), "lowpass", 900) * np.exp(-x / 0.03) * 0.6
    return pontas(corpo + pele, 2)


def corneta(freq, dur, brilho=1300.0):
    """Trompa de guerra: onda rica em harmónicos, abafada, com um arranque de sopro."""
    x = t(dur)
    sobe = 1 - 0.06 * np.exp(-x / 0.05)
    vibra = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * x) * np.clip(x / 0.4, 0, 1)
    fase = 2 * np.pi * np.cumsum(freq * sobe * vibra) / SR
    s = np.zeros_like(x)
    for h in range(1, 14):
        s += np.sin(h * fase) / h ** 0.9
    s = filtro(s, "lowpass", brilho, 3)
    sopro = filtro(ruido(dur), "bandpass", [500, 2500]) * 0.05
    e = np.clip(x / 0.07, 0, 1) * np.clip((dur - x) / 0.18, 0, 1)
    return (s + sopro) * e


def assobio(dur=0.5, de=5200.0, ate=1400.0):
    """Uma flecha a passar."""
    x = t(dur)
    r = ruido(dur)
    out = np.zeros_like(x)
    blocos = 24
    n = len(x) // blocos
    for b in range(blocos):
        f = de + (ate - de) * b / blocos
        seg = filtro(r, "bandpass", [f * 0.8, f * 1.25])[b * n:(b + 1) * n]
        out[b * n:b * n + len(seg)] = seg
    return out * np.sin(np.pi * np.clip(x / dur, 0, 1)) ** 2


def corda(dur=0.16):
    """A corda do arco."""
    x = t(dur)
    return (np.sin(2 * np.pi * 190 * x) + 0.5 * np.sin(2 * np.pi * 390 * x)) * np.exp(-x / 0.03) + filtro(ruido(dur), "bandpass", [800, 3000]) * np.exp(-x / 0.01) * 0.6


def espetar(dur=0.12):
    x = t(dur)
    return filtro(ruido(dur), "bandpass", [600, 2600]) * np.exp(-x / 0.015) + np.sin(2 * np.pi * 150 * x) * np.exp(-x / 0.03) * 0.7


def passo(dur=0.14, grave=True):
    x = t(dur)
    r = filtro(ruido(dur), "lowpass", 700 if grave else 1500) * np.exp(-x / 0.03)
    return r + np.sin(2 * np.pi * 75 * x) * np.exp(-x / 0.03) * 0.5


def casco(dur=0.12):
    x = t(dur)
    return np.sin(2 * np.pi * 95 * x * (1 + np.exp(-x / 0.01))) * np.exp(-x / 0.035) + filtro(ruido(dur), "bandpass", [400, 1800]) * np.exp(-x / 0.012) * 0.7


def vozes(dur, graves=1.0):
    """Um magote de homens a gritar: ruído passado por 'vogais', a ondular."""
    r = ruido(dur)
    x = t(dur)
    s = np.zeros_like(x)
    for f, l, amp in [(520, 180, 1.0), (980, 220, 0.7), (2300, 500, 0.25)]:
        f *= graves
        s += amp * filtro(r, "bandpass", [f - l / 2, f + l / 2])
    ondula = 0.6 + 0.4 * filtro(ruido(dur), "lowpass", 3.0) / 0.05
    return s * np.clip(ondula, 0.1, 1.6)


# ---------- sons ----------

def fazer():
    os.makedirs(PASTA, exist_ok=True)

    for i, f in enumerate([1250, 1620, 1980, 2400]):
        guardar(f"clangor_{i + 1}", clangor(f, 0.45), 0.7)
    guardar("pancada_1", pancada(0.35, 120))
    guardar("pancada_2", pancada(0.3, 160))
    guardar("tambor", tambor())

    # refrega: o barulho de fundo de uma luta (ferro, escudos e vozes), em ciclo
    dur = 7.0
    base = vozes(dur, 0.9) * 0.22
    for _ in range(46):
        quando = rng.uniform(0, dur - 0.6)
        if rng.random() < 0.6:
            por(base, clangor(rng.uniform(1100, 2600), 0.4), quando, rng.uniform(0.15, 0.5))
        else:
            por(base, pancada(0.3, rng.uniform(100, 180)), quando, rng.uniform(0.3, 0.7))
    guardar("refrega", em_ciclo(base, 0.6), 0.75)

    # salva de flechas: cordas a soltar-se e o assobio a afastar-se
    dur = 1.5
    base = np.zeros(int(SR * dur))
    for _ in range(14):
        q = rng.uniform(0.0, 0.22)
        por(base, corda(), q, rng.uniform(0.4, 1.0))
        por(base, assobio(rng.uniform(0.5, 1.0), rng.uniform(4200, 6000), rng.uniform(1200, 2000)), q + 0.03, rng.uniform(0.2, 0.5))
    guardar("salva", pontas(base, 10), 0.7)

    dur = 0.9
    base = np.zeros(int(SR * dur))
    for _ in range(16):
        por(base, espetar(), rng.uniform(0.0, 0.5), rng.uniform(0.3, 1.0))
    guardar("flechas_caem", pontas(base, 6), 0.6)

    # cascos a galope (três batidas e pausa) e passos de marcha, em ciclo
    dur = 2.4
    base = np.zeros(int(SR * dur))
    for cavalo in range(5):
        ini = rng.uniform(0, 0.4)
        ritmo = rng.uniform(0.36, 0.44)
        k = ini
        while k < dur - 0.2:
            for d in (0.0, 0.09, 0.17):
                por(base, casco(), k + d, rng.uniform(0.4, 1.0))
            k += ritmo
    guardar("cascos", em_ciclo(filtro(base, "lowpass", 2600), 0.3), 0.75)

    dur = 2.4
    base = np.zeros(int(SR * dur))
    for homem in range(28):
        ini = rng.uniform(0, 0.6)
        k = ini
        while k < dur - 0.2:
            por(base, passo(grave=rng.random() < 0.6), k + rng.uniform(-0.02, 0.02), rng.uniform(0.2, 0.7))
            k += 0.6
    tilintar = filtro(ruido(dur), "bandpass", [2500, 5000]) * 0.03 * (0.5 + 0.5 * np.sin(2 * np.pi * (1 / 0.6) * t(dur)) ** 2)
    guardar("marcha", em_ciclo(base + tilintar, 0.3), 0.6)

    # trompas
    sol, re, sol2, si_b = 196.0, 293.66, 392.0, 233.08
    ini = np.concatenate([corneta(sol, 0.55), corneta(re, 0.55), corneta(sol2, 1.3)])
    guardar("trompa_inicio", ini, 0.7)
    guardar("trompa_carga", np.concatenate([corneta(re, 0.22), corneta(sol2, 0.75, 1700)]), 0.7)
    guardar("trompa_longe", filtro(np.concatenate([corneta(sol, 0.9, 900), corneta(si_b, 1.4, 900)]), "lowpass", 1100), 0.5)

    # carga: trompa curta por cima do estrondo dos cascos
    dur = 1.6
    base = np.zeros(int(SR * dur))
    for _ in range(40):
        por(base, casco(), rng.uniform(0, 1.2), rng.uniform(0.4, 1.0))
    base = filtro(base, "lowpass", 2200) * np.clip(1.3 - t(dur) / 1.2, 0, 1)
    por(base, vozes(1.0, 1.1) * env(int(SR * 1.0), 0.08, 0.4), 0.05, 0.5)
    por(base, pancada(0.4, 90), 0.75, 2.2)
    por(base, clangor(1500, 0.4), 0.78, 0.9)
    guardar("carga", pontas(base, 10), 0.8)

    # gente a fugir: um grito que desce e se desfaz
    dur = 1.8
    x = t(dur)
    g = vozes(dur, 1.25) * env(len(x), 0.12, 0.7) + vozes(dur, 0.8) * env(len(x), 0.3, 0.9) * 0.6
    guardar("fuga", pontas(g, 20), 0.6)
    # e um brado de quem ganha terreno
    dur = 1.3
    x = t(dur)
    guardar("brado", pontas(vozes(dur, 1.0) * np.sin(np.pi * np.clip(x / dur, 0, 1)) ** 1.2, 20), 0.6)

    # ambiente: vento nas árvores, grilos e um ou outro pássaro ao fim da tarde, em ciclo
    dur = 24.0
    x = t(dur)
    sopro = filtro(ruido(dur), "lowpass", 5.0 / 10) / 0.05
    vento = filtro(ruido(dur), "bandpass", [180, 900]) * (0.55 + 0.45 * np.clip(sopro, -1, 1))
    folhas = filtro(ruido(dur), "bandpass", [2500, 6000]) * 0.12 * (0.5 + 0.5 * np.clip(filtro(ruido(dur), "lowpass", 0.3) / 0.03, -1, 1))
    base = vento * 0.5 + folhas
    for grilo in range(3):
        f = rng.uniform(3900, 4700)
        ritmo = rng.uniform(13, 17)
        liga = (np.sin(2 * np.pi * rng.uniform(0.25, 0.5) * x + rng.uniform(0, 6)) > 0.1).astype(float)
        liga = filtro(liga, "lowpass", 4.0)
        base += np.sin(2 * np.pi * f * x) * (np.sin(2 * np.pi * ritmo * x) > 0.4) * liga * 0.035
    for passaro in range(5):
        quando = rng.uniform(1.0, dur - 2.0)
        notas = rng.integers(2, 5)
        for k in range(notas):
            d = rng.uniform(0.07, 0.14)
            xx = t(d)
            f0 = rng.uniform(2200, 3400)
            pio = np.sin(2 * np.pi * (f0 + rng.uniform(-600, 900) * xx / d) * xx) * np.sin(np.pi * xx / d) ** 2
            por(base, pio, quando + k * rng.uniform(0.12, 0.2), rng.uniform(0.03, 0.07))
    guardar("ambiente", em_ciclo(base, 1.5), 0.5)

    # fim da batalha
    do, mi, sol3, do2 = 261.63, 329.63, 392.0, 523.25
    vit = np.zeros(int(SR * 3.4))
    por(vit, corneta(do, 0.4), 0.0)
    por(vit, corneta(mi, 0.4), 0.38)
    por(vit, corneta(sol3, 0.4), 0.76)
    por(vit, corneta(do2, 1.9, 1600), 1.14)
    por(vit, corneta(mi * 2, 1.9, 1600), 1.14, 0.6)
    por(vit, corneta(sol3, 1.9, 1400), 1.14, 0.7)
    for q in (0.0, 0.38, 0.76, 1.14, 1.9):
        por(vit, tambor(), q, 1.6)
    guardar("vitoria", vit, 0.75)
    la, fa, re2, mi_b = 220.0, 174.61, 146.83, 155.56
    der = np.zeros(int(SR * 4.0))
    por(der, corneta(la, 0.9, 900), 0.0)
    por(der, corneta(fa, 0.9, 900), 0.85)
    por(der, corneta(re2, 2.1, 800), 1.7)
    por(der, corneta(re2 * 1.189, 2.1, 800), 1.7, 0.6)
    for q in (0.0, 1.7, 2.6):
        por(der, tambor(1.2, 50), q, 1.8)
    guardar("derrota", der, 0.75)

    # interface
    x = t(0.06)
    guardar("clique", (np.sin(2 * np.pi * 900 * x) + filtro(ruido(0.06), "highpass", 2000) * 0.5) * np.exp(-x / 0.012), 0.35)
    x = t(0.22)
    guardar("ordem", pancada(0.22, 140) * 0.8 + np.sin(2 * np.pi * 520 * x) * np.exp(-x / 0.05) * 0.25, 0.5)


if __name__ == "__main__":
    fazer()
