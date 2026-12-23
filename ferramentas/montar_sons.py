#!/usr/bin/env python3
"""Monta os sons do corpo a corpo a partir de gravações livres (CC0), em camadas:
um ataque seco, um corpo mais pesado e uma cauda curta. Escreve em sons/.

    python3 ferramentas/montar_sons.py PASTA_DAS_GRAVACOES PASTA_DAS_ARMAS

PASTA_DAS_GRAVACOES: sounds/lavender-cc0-sounds de github.com/Robj1925/free-sfx-library (CC0)
PASTA_DAS_ARMAS: samples de github.com/PanderMusubi/sound-effects-library-weapons (CC0, Still North Media)
"""
import subprocess, sys, os, wave
import numpy as np

SR = 44100
G, ARMAS = sys.argv[1], sys.argv[2]
AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sons')
R = np.random.default_rng(11)


def ler(nome, tom=1.0):
    p = nome if os.path.isabs(nome) else os.path.join(G, nome)
    d = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(int(SR / tom)), '-f', 'f32le', '-'], capture_output=True).stdout
    x = np.frombuffer(d, np.float32).astype(np.float64)
    assert len(x) > 100, p
    # corta o silêncio do princípio e do fim
    e = np.convolve(np.abs(x), np.ones(88) / 88, 'same')
    t = np.where(e > e.max() * 0.03)[0]
    x = x[max(0, t[0] - 60):t[-1] + 400]
    return x / (np.abs(x).max() + 1e-9)


def banda(x, de=0, ate=20000):
    S = np.fft.rfft(x, len(x) + 2048)
    f = np.fft.rfftfreq(len(x) + 2048, 1 / SR)
    g = 1 / (1 + (np.maximum(f, 1) / ate) ** 6)
    if de:
        g *= 1 - 1 / (1 + (f / de) ** 6)
    return np.fft.irfft(S * g)[:len(x)]


def cauda(x, seg):
    t = np.arange(len(x)) / SR
    return x * np.exp(-t / seg)


def junta(*camadas):
    n = max(len(x) + int(d * SR) for x, v, d in camadas)
    o = np.zeros(n)
    for x, v, d in camadas:
        i = int(d * SR)
        o[i:i + len(x)] += x * v
    return o


def grava(nome, x, pico=0.9, forca=1.5):
    x = x - x.mean()
    x = x / (np.abs(x).max() + 1e-9)
    x = np.tanh(x * forca) / np.tanh(forca) * pico      # aperta um pouco: mais corpo sem estalar
    k = min(200, len(x) // 4)
    x[:20] *= np.linspace(0, 1, 20)
    x[-k:] *= np.linspace(1, 0, k)
    with wave.open(os.path.join(AQUI, nome + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32000).astype('<i2').tobytes())


# ---- espadas a sério: a gravação tem vários embates seguidos; separa-se cada um
bruto = ler(os.path.join(ARMAS, 'axe-norse-sword-blade-on-blade.ogg'))
env = np.sqrt(np.convolve(bruto ** 2, np.ones(660) / 660, 'same'))
picos, i = [], 0
while i < len(env):
    j = i + int(np.argmax(env[i:i + int(0.22 * SR)]))
    if env[j] > env.max() * 0.22 and (not picos or j - picos[-1] > 0.28 * SR):
        picos.append(j)
    i += int(0.22 * SR)
embates = []
for k, p in enumerate(picos):
    fim = picos[k + 1] - int(0.03 * SR) if k + 1 < len(picos) else len(bruto)
    x = bruto[max(0, p - int(0.02 * SR)):min(fim, p + int(0.6 * SR))]
    embates.append(x / np.abs(x).max())
print('embates de lâmina na gravação:', len(embates))

RPG, IMP, KR, C1, C2 = '80-CC0-RPG-SFX/', 'kenney_impactsounds/Audio/', 'kenney_rpgaudio/Audio/', '80-CC0-creature-SFX/', '80-CC0-creature-sfx-2/'
if not os.path.isdir(os.path.join(G, IMP)): IMP = 'kenney_impactsounds/'
if not os.path.isdir(os.path.join(G, KR)): KR = 'kenney_rpgaudio/'
MAD, QUE, SIL = '100-CC0-wood-metal-SFX/', '75-cc0-breaking-falling-hit-sfx/bfh1_', 'Micro Pack - Organic Wooshes/'

finas = [RPG + 'blade_01.ogg', RPG + 'blade_02.ogg', RPG + 'blade_03.ogg', RPG + 'metal_01.ogg', RPG + 'metal_03.ogg', QUE + 'metal_hit_03.ogg', MAD + 'metal_hit_05.ogg']
laminas = []
for k in range(12):
    e = embates[k % len(embates)]
    tom = [1.0, 0.92, 1.08][k // max(1, len(embates)) % 3]
    if tom != 1.0:
        e = np.interp(np.arange(0, len(e), tom), np.arange(len(e)), e)
    x = junta((cauda(banda(e, 250, 9000), 0.16), 1.0, 0.0), (cauda(ler(finas[k % len(finas)]), 0.06), 0.32, 0.004), (banda(ler(IMP + 'impactPlate_light_00%d.ogg' % (k % 5)), 60, 1400), 0.55, 0.0))
    laminas.append(x)
    grava('lamina_%d' % (k + 1), x, 0.85)

escudos = []
for k in range(7):
    x = junta((ler(MAD + 'wood_hit_0%d.ogg' % (k + 1)), 0.75, 0.0), (ler(IMP + 'impactWood_heavy_00%d.ogg' % (k % 5)), 0.8, 0.002), (cauda(banda(ler(MAD + 'metal_hit_0%d.ogg' % (1 + k % 5)), 300, 5000), 0.05), 0.28, 0.006), (ler(IMP + 'impactPlate_medium_00%d.ogg' % (k % 5)), 0.45, 0.0))
    escudos.append(x)
    grava('escudo_%d' % (k + 1), x, 0.9)

carnes = []
for k in range(6):
    corte = ler(KR + ['knifeSlice.ogg', 'knifeSlice2.ogg', 'chop.ogg'][k % 3], [1.0, 0.85][k // 3])
    x = junta((ler(IMP + 'impactPunch_medium_00%d.ogg' % (k % 5)), 0.9, 0.02), (cauda(banda(corte, 200, 6000), 0.09), 0.5, 0.0), (ler(KR + 'cloth%d.ogg' % (1 + k % 4)), 0.25, 0.03))
    carnes.append(x)
    grava('carne_%d' % (k + 1), x, 0.85)

vozes = [C1 + 'hurt_03.ogg', C1 + 'hurt_04.ogg', C1 + 'hurt_05.ogg', C1 + 'grunt_02.ogg', C1 + 'grunt_03.ogg', C1 + 'grunt_05.ogg', C2 + 'die_02.ogg', C2 + 'die_03.ogg', C2 + 'grunt_06.ogg', C2 + 'grunt_09.ogg']
gritos = []
for k, v in enumerate(vozes):
    x = banda(ler(v, 0.94 if k % 2 else 1.0), 90, 5200)
    gritos.append(x)
    grava('grito_%d' % (k + 1), x, 0.75, 1.3)

silvos = []
for k, v in enumerate(['Swish 1.wav', 'Swish 2.wav', 'Swish 4.wav', 'Swish 5.wav', 'Slash.wav', 'Classic Swish 2.wav']):
    x = ler(SIL + v)[:int(0.35 * SR)]
    silvos.append(x)
    grava('silvo_%d' % (k + 1), x, 0.7)

for k in range(5):
    x = junta((ler(IMP + 'impactPunch_heavy_00%d.ogg' % k), 0.9, 0.0), (cauda(banda(ler(QUE + ['falling_04', 'metal_falling_02', 'metal_falling_01', 'falling_05', 'falling_01'][k] + '.ogg'), 120, 6000), 0.3), 0.42, 0.03), (ler(KR + 'cloth%d.ogg' % (1 + k % 4)), 0.4, 0.02))
    grava('tomba_%d' % (k + 1), x, 0.8)

grava('estrondo_ferro', junta(*[(escudos[k % 7], R.uniform(0.4, 1.0), R.uniform(0, 0.16)) for k in range(14)], *[(laminas[k % 12], R.uniform(0.25, 0.7), R.uniform(0.02, 0.3)) for k in range(12)], *[(gritos[k % 10], R.uniform(0.2, 0.5), R.uniform(0.05, 0.4)) for k in range(6)], (ler(IMP + 'impactPlate_heavy_004.ogg', 0.7), 1.0, 0.0)), 0.95, 2.4)

# ---- a refrega: doze segundos de luta ao longe, que se repetem sem se notar a costura
N = 12 * SR
o = np.zeros(N)


def solta(x, v):
    i = int(R.integers(0, N))
    idx = (np.arange(len(x)) + i) % N
    np.add.at(o, idx, x * v)


for _ in range(150): solta(banda(laminas[R.integers(12)], 200, 5200), R.uniform(0.08, 0.5) ** 1.3)
for _ in range(120): solta(escudos[R.integers(7)], R.uniform(0.08, 0.45))
for _ in range(60): solta(carnes[R.integers(6)], R.uniform(0.1, 0.4))
for _ in range(46): solta(banda(gritos[R.integers(10)], 120, 2600), R.uniform(0.05, 0.22))
for _ in range(70): solta(silvos[R.integers(6)], R.uniform(0.04, 0.16))
# sala aberta: um eco curto e largo
eco = R.standard_normal(int(0.5 * SR)) * np.exp(-np.arange(int(0.5 * SR)) / SR / 0.12)
S = np.fft.rfft(o) * np.fft.rfft(np.pad(eco, (0, N - len(eco))))
rev = np.fft.irfft(S, N)
o = o + rev / np.abs(rev).max() * np.abs(o).max() * 0.35
o = np.tanh(o / np.sqrt((o ** 2).mean()) * 0.32) * 0.8
with wave.open(os.path.join(AQUI, 'refrega.wav'), 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((o * 32000).astype('<i2').tobytes())
