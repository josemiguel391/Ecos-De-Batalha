#!/usr/bin/env python3
"""Os sons das cenas curtas e as vozes dos monstros, todos feitos por síntese. Escreve sons/c_*.wav (ambientes em ciclo) e sons/x_*.wav (soltos)."""
import os, sys, wave
import numpy as np
SR = 32000; D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sons'); R = np.random.default_rng(12)
T = lambda s: np.arange(int(s * SR)) / SR


def guarda(nome, x, pico):
    x = x - x.mean(); x = np.tanh(x / (np.abs(x).max() + 1e-9) * 1.25) / np.tanh(1.25) * pico
    if nome[0] == 'x': x[:96] *= np.linspace(0, 1, 96); x[-480:] *= np.linspace(1, 0, 480)
    with wave.open(os.path.join(D, nome + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())


def banda(n, f0, f1, larg=.35, cor=0.0, x=None):
    """Ruído (ou x) numa banda. Feito em círculo: o fim cola ao princípio."""
    F = np.fft.rfft(R.standard_normal(n) if x is None else x); f = np.fft.rfftfreq(n, 1 / SR) + 1e-3; l = np.log2(f)
    g = 1 / (1 + np.exp(-(l - np.log2(f0)) / larg * 4)) / (1 + np.exp((l - np.log2(f1)) / larg * 4)); y = np.fft.irfft(F * g * f ** cor, n); return y / (y.std() + 1e-9)


def lento(n, ciclos):
    """Uma onda lenta de 0 a 1 que também fecha o círculo."""
    t = np.arange(n) / n * 2 * np.pi; y = sum(np.sin(t * k + R.random() * 6.28) / k ** .5 for k in range(1, ciclos + 1)); return (y - y.min()) / (y.max() - y.min())


def poe(x, y, s, v=1.0, roda=True):
    i = (np.arange(len(y)) + int(s * SR)); 
    if roda: np.add.at(x, i % len(x), y * v)
    else: m = i < len(x); x[i[m]] += y[m] * v


def env(n, a, d): t = np.arange(n) / SR; return np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)


def passaro(f, seg=.14, sobe=1.3, v=9):
    t = T(seg); g = f * (1 + (sobe - 1) * t / seg + .06 * np.sin(2 * np.pi * v * 3 * t)); return np.sin(2 * np.pi * np.cumsum(g) / SR) * np.sin(np.pi * t / seg) ** 1.5


def ciclos():
    n = SR * 9; O = {}
    vento = lambda a, b: banda(n, 90, a) * (.25 + lento(n, 5)) + banda(n, 300, b) * (lento(n, 7) ** 2) * .7
    O['vento'] = vento(420, 1100), .30
    x = vento(300, 700) * .5 + banda(n, 1800, 7000) * lento(n, 9) ** 2 * .35; O['deserto'] = x, .26
    x = vento(500, 2200) * .9; t = np.arange(n) / SR; x += np.sin(2 * np.pi * (620 + 50 * lento(n, 4)) * t) * lento(n, 6) ** 4 * .5; O['neve'] = x, .30
    x = banda(n, 900, 9000) * .8 + banda(n, 150, 600) * .35
    for _ in range(420): k = int(SR * .012); poe(x, np.sin(2 * np.pi * R.uniform(1500, 4200) * T(.012)[:k]) * np.exp(-np.arange(k) / 70), R.random() * 9, R.uniform(.5, 2.2))
    O['chuva'] = x, .30
    x = banda(n, 60, 260) * (.4 + .6 * lento(n, 30)) * .8
    for _ in range(150): k = int(SR * R.uniform(.004, .03)); poe(x, R.standard_normal(k) * np.exp(-np.arange(k) / (k * .25)), R.random() * 9, R.uniform(.6, 4))
    O['fogo'] = x, .34
    x = banda(n, 35, 130) * (.7 + .3 * lento(n, 8)) + banda(n, 130, 500) * lento(n, 24) ** 2 * .6
    for _ in range(26): k = int(SR * .16); t = np.arange(k) / SR; poe(x, np.sin(2 * np.pi * (90 + 420 * t) * t) * env(k, .02, .05), R.random() * 9, R.uniform(.6, 1.8))
    O['forja'] = x, .36
    onda = lento(n, 3) ** 1.6; x = banda(n, 200, 1600) * (.12 + onda) + banda(n, 1500, 7000) * onda ** 3 * .5 + banda(n, 50, 200) * .4
    for s in (1.1, 4.6, 7.4):                      # gaivotas e madeira a ranger
        for k in range(3): poe(x, passaro(1500 - k * 120, .28, .72, 5), s + k * .36, .8)
    O['mar'] = x, .30
    x = banda(n, 200, 900) * .12 * (.4 + lento(n, 5))
    for s in np.sort(R.random(16) * 9):
        f = R.uniform(2300, 4300)
        for k in range(R.integers(2, 6)): poe(x, passaro(f * R.uniform(.92, 1.08), R.uniform(.06, .15), R.uniform(.8, 1.3)), s + k * .15, R.uniform(.25, .8))
    O['campo'] = x, .20
    x = banda(n, 100, 420) * .22 * (.3 + lento(n, 4))
    for f, v in ((4100, .16), (3650, .10)):
        for s in np.arange(0, 9, .75 if f > 4000 else .9): 
            for k in range(3): m = T(.045); poe(x, np.sin(2 * np.pi * f * m) * np.sin(np.pi * m / .045), s + k * .062 + (.3 if f < 4000 else 0), v)
    for s in (2.2, 2.75, 6.9): m = T(.42); poe(x, np.sin(2 * np.pi * (345 + 18 * np.sin(np.pi * m / .42)) * m) * np.sin(np.pi * m / .42) ** 1.2, s, .5)
    O['noite'] = x, .24
    t = np.arange(n) / SR; x = banda(n, 50, 240) * .5 + banda(n, 500, 1500) * .06; x += sum(np.sin(2 * np.pi * round(f * 9) / 9 * t) * lento(n, 4) * a for f, a in ((110, .25), (165, .16), (220, .09))); O['sala'] = x, .16
    x = banda(n, 80, 300) * .2
    for k, f in enumerate((523.25, 659.25, 783.99, 987.77, 1174.7, 783.99, 1318.5, 659.25, 880.0, 1046.5)): m = T(2.4); poe(x, (np.sin(2 * np.pi * f * m) + .35 * np.sin(2 * np.pi * f * 2.76 * m)) * env(len(m), .012, .6), k * .9 + R.uniform(-.1, .1), .45)
    O['encanto'] = x, .20
    for k, (x, p) in O.items(): guarda('c_' + k, x, p)


def voz(seg, tom, formas, rouco=.4, grunhe=0.0, sopro=.15, a=.05, d=None, tremer=0.0):
    """Uma garganta: serra desafinada mais ruído, a passar por formantes. tom e formas: [(instante 0-1, valor)]."""
    n = int(seg * SR); u = np.linspace(0, 1, n); f = np.interp(u, *zip(*tom)); j = banda(n, 3, 28); f = f * (1 + rouco * .05 * j) * (1 + tremer * np.sin(2 * np.pi * 6 * u * seg)); ph = np.cumsum(f) / SR
    s = (2 * (ph % 1) - 1) + .6 * (2 * ((ph * .503) % 1) - 1) * rouco; s += banda(n, 200, 6000) * (sopro + rouco * .25)
    if grunhe: s *= 1 - grunhe * .5 * (1 + np.sin(2 * np.pi * np.cumsum(np.full(n, 27.) * (1 + .3 * j * .2)) / SR))
    y = np.zeros(n); B = 512; jan = np.hanning(B); fr = np.fft.rfftfreq(B, 1 / SR)
    for i in range(0, n - B, B // 4):
        g = np.zeros(len(fr)); q = (i + B / 2) / n
        for linha, larg, forca in formas: c = np.interp(q, *zip(*linha)); g += forca * np.exp(-((fr - c) / larg) ** 2)
        y[i:i + B] += np.fft.irfft(np.fft.rfft(s[i:i + B] * jan) * (g + .015), B) * jan
    return y * np.minimum(u * seg / a, 1) * np.minimum((1 - u) * seg / (d or seg * .3), 1)


def eco(x, atraso=.11, vezes=4, perde=.38, mais=.7):
    y = np.concatenate([x, np.zeros(int(mais * SR))]); 
    for k in range(1, vezes + 1): i = int(atraso * k * (1 + .13 * (k % 2)) * SR); z = banda(len(x), 60, 3000 / k, x=x) * x.std() * perde ** k; m = min(len(z), len(y) - i); y[i:i + m] += z[:m]
    return y


def pancada(seg, f0, f1, ruim=.5, corta=900):
    n = int(seg * SR); t = np.arange(n) / SR; f = f1 + (f0 - f1) * np.exp(-t * 26); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (seg * .28)) + banda(n, 60, corta) * np.exp(-t / (seg * .12)) * ruim


def soltos():
    P = {}
    F = lambda *q: list(q); k = lambda v: [(0, v), (1, v)]
    P['golem'] = eco(voz(1.7, F((0, 38), (.4, 52), (1, 30)), F((k(170), 90, 1.), (k(420), 120, .6), (k(1100), 300, .15)), .9, .8, .3, .15) + np.pad(banda(int(1.2 * SR), 200, 1800) * np.repeat(R.random(60) ** 4, int(1.2 * SR) // 60)[:int(1.2 * SR)] * .5, (0, int(1.7 * SR) - int(1.2 * SR))), .09, 3), .62
    P['troll'] = eco(voz(1.5, F((0, 62), (.25, 88), (1, 48)), F(([(0, 320), (.35, 560), (1, 300)], 130, 1.), ([(0, 800), (.35, 1000), (1, 750)], 200, .5), (k(2200), 500, .1)), .7, .5, .25, .08), .12, 3), .62
    P['minotauro'] = eco(voz(1.6, F((0, 92), (.18, 150), (.6, 138), (1, 70)), F(([(0, 300), (.25, 620), (1, 340)], 150, 1.), ([(0, 760), (.3, 1050), (1, 800)], 220, .6), (k(2500), 600, .12)), .55, .35, .3, .06), .12, 3), .64
    t = T(1.1); P['escorpiao'] = banda(len(t), 2600, 9000) * (.3 + .7 * (np.sin(2 * np.pi * 31 * t + 3 * np.sin(5 * t)) > .1)) * np.minimum(t / .05, 1) * np.minimum((1.1 - t) / .4, 1) + np.repeat((R.random(110) > .72) * R.random(110), len(t) // 110 + 1)[:len(t)] * banda(len(t), 1200, 4000) * .8, .40
    P['leao'] = eco(voz(2.0, F((0, 74), (.22, 128), (.55, 112), (1, 50)), F(([(0, 380), (.28, 760), (1, 330)], 170, 1.), ([(0, 950), (.28, 1350), (1, 850)], 240, .65), (k(2900), 700, .16)), .85, .55, .35, .07), .15, 5, .45, 1.), .66
    P['grifo'] = eco(voz(1.0, F((0, 900), (.12, 1650), (.5, 1420), (1, 760)), F((k(1700), 500, 1.), (k(3200), 700, .8), (k(5200), 900, .3)), .8, .25, .3, .02), .17, 4, .4), .50
    P['lobo'] = eco(voz(3.1, F((0, 190), (.16, 415), (.42, 470), (.72, 440), (1, 250)), F(([(0, 420), (.2, 640), (1, 420)], 140, 1.), (k(1050), 220, .35), (k(2300), 500, .06)), .18, 0, .10, .2, 1.1, .012), .23, 6, .5, 1.6), .56
    a = voz(.75, F((0, 150), (.6, 240), (1, 260)), F((k(600), 200, 1.), (k(1500), 300, .5)), .2, 0, .5, .1, .05); m = int(.55 * SR); b = banda(m, 700, 7000) * env(m, .008, .11) * 1.6; P['cogumelo'] = np.concatenate([a / a.std() * .35, np.zeros(int(.16 * SR)), b, np.zeros(int(.2 * SR))]), .50
    h = [voz(.42, F((0, 420), (.3, 640), (1, 520)), F((k(900), 250, 1.), (k(2100), 400, .7)), .7, .1, .4, .03, .08), voz(.5, F((0, 260), (.3, 210), (1, 165)), F((k(520), 170, 1.), (k(1200), 250, .6)), .8, .5, .3, .03, .15)]
    P['mula'] = np.concatenate([h[0], h[1], h[0] * .8, h[1] * .7]), .42
    n = int(1.7 * SR); u = np.linspace(0, 1, n); f = 95 + 70 * np.sin(u * 5) + 40 * u; s = np.zeros(n); ph = np.cumsum(f) / SR; imp = np.diff(np.floor(ph), prepend=0) > 0; s[imp] = R.uniform(.5, 1, imp.sum()); y = sum(banda(n, c * .9, c * 1.12, x=s) * v for c, v in ((640, 1.), (1350, .7), (2500, .35))) * np.sin(np.pi * u) ** .5; z = np.zeros(n + int(.6 * SR)); z[:n] = y; p = pancada(.5, 110, 55); poe(z, p, 1.65, 3.5, False); P['porta'] = z, .46
    n = int(2.6 * SR); t = T(2.6)[:n]; P['magia'] = sum(np.sin(2 * np.pi * f * (1 + .004 * np.sin(6.28 * v * t)) * t) * np.minimum(t / .5, 1) * np.exp(-np.maximum(t - .8, 0) / .55) * a for f, v, a in ((220, 3, 1.), (277.2, 4.1, .8), (329.6, 5.2, .8), (440, 6, .5), (1108, 7, .25), (1661, 8, .18))) + banda(n, 1500, 8000) * np.minimum(t / 1., 1) * np.exp(-np.maximum(t - 1, 0) / .4) * .4, .44
    P['pesado'] = pancada(.5, 95, 38, .7, 500), .60
    P['passo'] = pancada(.12, 150, 90, 1.2, 1500), .20
    x = np.zeros(int(.9 * SR))
    for q in range(9): f = R.uniform(3200, 5600); m = T(.25); poe(x, (np.sin(2 * np.pi * f * m) + .6 * np.sin(2 * np.pi * f * 1.47 * m)) * np.exp(-m / .045), q * .045 + R.random() * .05, R.uniform(.4, 1), False)
    P['moedas'] = x, .34
    t = T(3.2); P['sino'] = sum(np.sin(2 * np.pi * 262 * q * t) * np.exp(-t / d) * a for q, d, a in ((.5, 1.4, .6), (1, 1.0, 1.), (1.19, .8, .6), (1.5, .6, .4), (2, .5, .5), (2.74, .3, .3))) * np.minimum(t / .003, 1), .42
    P['estala'] = np.concatenate([banda(int(.3 * SR), 500, 7000) * env(int(.3 * SR), .003, .05), np.zeros(int(.1 * SR))]), .45
    for k_, (x, p) in P.items(): guarda('x_' + k_, x, p)


if __name__ == '__main__': ciclos(); soltos()
