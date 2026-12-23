#!/usr/bin/env python3
"""As músicas do jogo. O motivo é o mesmo em todas: quatro notas de um sino, D A G F (tónica, quinta, quarta, terceira).

Cada civilização toca-o à sua maneira. Uso: python3 tocar.py [nome ...]   (sem nomes, faz todas)
"""
import sys, os, subprocess, tempfile, numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peca import Peca, prog, mestre, SR

SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "musica")

A1 = "D4:1 A4:2 G4:.5 F4:.5 | F4:1.5 G4:.5 D4:2 | C4:1 A4:2 Bb4:.5 A4:.5 | G4:3 E4:.5 F4:.5 | G4:1 D5:2 C5:.5 Bb4:.5 | A4:1.5 G4:.5 F4:2 | D4:1 F4:1 G4:1 E4:1 | D4:4"
AC = "Dm:4 Bb:4 F/A:4 C:4 Gm:4 Dm/A:4 Bb:2 C:2 Dm:4"
B1 = "A4:1.5 Bb4:.5 C5:2 | C5:1 G4:2 A4:.5 Bb4:.5 | A4:1.5 D5:.5 F5:2 | E5:1 C5:2 D5:.5 E5:.5 | F5:1.5 E5:.5 D5:2 | C5:1.5 Bb4:.5 A4:2 | Bb4:1 A4:.5 G4:.5 Bb4:1 D5:1 | D5:2 C#5:2"
BC = "F:4 C/E:4 Dm:4 Am:4 Bb:4 F/A:4 Gm:4 Asus4:2 A:2"
CORDAS = [("celos", .35), ("violas", .2), ("violinos", -.3), ("violinos", -.45)]
CORDASG = [("baixo", .3), ("celos", .35), ("violas", .15), ("violinos", -.35)]


def desl(pr, t):
    return [(a + t, b, c, d) for a, b, c, d in pr]


def tema():
    """Tema principal: o sino sozinho, a flauta, as cordas, e no fim toda a gente. Acaba antes da última nota: a canção está partida."""
    s = Peca("tema", 76, 160, 11, sala_s=3.4)
    a, bb = prog(AC), prog(BC)
    # entrada: o sino
    s.mel("sino", "D4:2 A4:2 G4:2 F4:2 | D4:8", 0, .5, 0, .8, 1.0, ataque=0, solta=5)
    s.arpejo("harpa", prog("Dm:4 Dm:4 Bb:4 C:4"), "0 2 3 4 5 4 3 2", .5, 0, 50, .36, -.25, .6, .6)
    s.cama([("celos", .3), ("violas", -.1)], prog("D5:16"), 0, 38, 60, .3, .45, .7, 1.6)
    # A: flauta e harpa
    t = 16
    s.mel("flauta", A1, t, .62, -.12, .55, 1.0, 1, .05)
    s.arpejo("harpa", a, "0 2 3 4 5 4 3 2", .5, t, 45, .42, .3, .5, .62)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], a, t, 45, 67, .36, .42, .6, .7)
    # A': rabeca, com as violas a responder e o baixo a andar
    t = 48
    s.mel("rabeca", A1, t, .68, -.1, .5, .95, 1, .05, cresc=(.9, 1.1))
    s.mel("clarinete", "F4:4 D4:4 F4:4 E4:4 D4:4 F4:4 D4:2 E4:2 D4:4", t, .5, .3, .5, .5, 0, .25)
    s.arpejo("harpa", a, "0 3 4 5 6 5 4 3", .5, t, 45, .45, .35, .45, .6)
    s.cama(CORDAS, a, t, 43, 72, .42, .5, .55, .5)
    s.baixo("baixo", a, t0=t, lo=33, vel=.5, ganho=.6, ataque=.15)
    s.timpano("D3:8 r:8 D3:8 r:4 D3:2 D3:2", t, .3, .5)
    # B: as trompas abrem
    t = 80
    s.mel("trompa", B1, t, .72, .25, .6, 1.0, 0, .05, cresc=(.85, 1.15))
    s.mel("violinos", "r:2 A5:1 G5:1 | E5:4 | r:2 A5:1 F5:1 | A5:2 G5:2 | r:2 Bb5:1 A5:1 | F5:4 | G5:2 D5:2 | E5:4", t, .5, -.35, .55, .55, 0, .2, cresc=(.7, 1.2))
    s.cama(CORDASG, bb, t, 41, 69, .5, .6, .5, .35, cresc=(.8, 1.15))
    s.arpejo("harpa", bb, "0 2 3 4 5 6 5 4", .5, t, 48, .5, .3, .45, .55)
    s.arpejo("violasc", bb, "0 2 3 2", .5, t + 16, 50, .42, .25, .3, .45, .3)
    s.coro(bb[4:], t, 55, 72, 3, "a", .34)
    s.ritmo("taiko", "X......o X......o X......o X...x.x.", .5, t, t + 32, .5, 0, .45, .5, (.6, 1.2))
    s.rolo("prato", t + 32, .6, .55)
    s.timpano("r:28 A2:1 A2:1 A2:1 A2:1", t, .6, .7)
    # A'': toda a gente
    t = 112
    s.mel("trompete", A1, t, .72, .12, .5, .72, 1, .03)
    s.mel("violinos", A1, t, .85, -.35, .5, 1.0, 1, .04)
    s.mel("trompa", "D4:1 F4:2 E4:.5 D4:.5 | D4:2 F4:2 | F4:1 C4:2 D4:.5 F4:.5 | E4:2 G4:2 | Bb3:1 G4:2 F4:1 | F4:2 D4:2 | Bb3:1 D4:1 E4:1 C4:1 | D4:4", t, .75, .4, .6, .75)
    s.cama([("trombone", .3), ("trombone", .1), ("violas", -.1)], a, t, 41, 62, .6, .55, .5, .1)
    s.baixo("tuba", a, t0=t, lo=33, vel=.6, ganho=.5, ataque=.05)
    s.baixo("baixo", a, t0=t, lo=33, vel=.7, ganho=.7, ataque=.05)
    s.arpejo("celosc", a, "0 0 2 0 3 0 2 0", .5, t, 38, .62, .35, .3, .6, .25)
    s.arpejo("violinosc", a, "3 5 4 5 6 5 4 5", .5, t, 50, .5, -.2, .35, .4, .25)
    s.coro(a, t, 53, 74, 4, "a", .55)
    s.ritmo("taiko", "X..x..x.X..x..xx", .5, t, t + 30, .72, 0, .4, .6)
    s.ritmo("pratoh", "X" + "." * 31, .5, t, t + 28, .5, -.2, .5, .5)
    s.timpano("D3:4 Bb2:4 A2:4 C3:4 G2:4 A2:4 Bb2:2 C3:2 D3:1 D3:1 D3:2", t, .75, .8)
    s.mel("sino", "D4:16 | G4:4 A4:4 D4:8", t, .6, 0, .7, .8, ataque=0, solta=5)
    # fim: o sino outra vez, e falta-lhe a última nota
    t = 144
    s.mel("sino", "D4:2 A4:2 G4:8", t, .45, 0, .8, 1.0, ataque=0, solta=6)
    s.arpejo("harpa", prog("Dm:4 Bb:4 Gm:4 A:4"), "0 2 3 4 5 4 3 2", .5, t, 50, .34, -.25, .6, .55)
    s.cama([("celos", .3), ("violas", -.1), ("violinos", -.3)], prog("Dm:4 Bb:4 Gm:4 Asus4:4"), t, 45, 67, .3, .42, .7, .5, cresc=(1, .5))
    return s


def estrada():
    """A andar pelo mapa: o tema a meia voz, com espaço."""
    s = Peca("estrada", 66, 128, 21, sala_s=3.0)
    a, bb = prog(AC), prog(BC)
    s.arpejo("harpa", a, "0 - 2 - 4 - 3 -", .5, 0, 45, .36, .25, .55, .65)
    s.mel("clarinete", "r:16 | r:8 F4:1 A4:2 G4:1 | D4:4 | r:2 F4:1 G4:1 | D4:4", 0, .48, -.2, .6, .7, 0, .2)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.3)], a, 0, 45, 67, .3, .5, .65, 1.2)
    t = 32
    s.mel("ocarina", A1, t, .55, -.12, .6, .7, 1, .05)
    s.arpejo("harpa", a, "0 - 3 4 - 5 4 3", .5, t, 45, .4, .3, .5, .6)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], a, t, 45, 67, .34, .5, .6, .9)
    s.baixo("baixop", a, t0=t, lo=33, vel=.45, ganho=.6)
    t = 64
    s.mel("oboe", B1, t, .55, .15, .55, .75, 0, .06)
    s.arpejo("harpa", bb, "0 2 3 4 5 4 3 2", .5, t, 48, .4, .3, .5, .55)
    s.cama(CORDAS, bb, t, 45, 71, .4, .5, .55, .7)
    s.baixo("baixo", bb, t0=t, lo=33, vel=.4, ganho=.5, ataque=.2)
    t = 96
    s.mel("rabeca", A1, t, .55, -.15, .55, .7, 1, .06)
    s.mel("flautat", "r:2 F4:2 | r:2 D4:2 | r:2 C5:2 | r:2 G4:2 | r:2 Bb4:2 | r:2 D5:2 | Bb4:2 C5:2 | A4:4", t, .5, .3, .6, .6, 0, .12)
    s.arpejo("harpa", a, "0 - 3 4 - 5 4 3", .5, t, 45, .38, .3, .5, .55)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], a, t, 45, 67, .34, .5, .6, .9, cresc=(1, .7))
    s.mel("sino", "D4:32", t, .3, 0, .85, .6, ataque=0, solta=5)
    return s


def korvath():
    """Domínio de Korvath: o vulcão. Ré frígio, trombones, bigorna, tambores enormes."""
    s = Peca("korvath", 84, 96, 31, sala_s=3.2)
    m1 = "D3:1.5 A3:.5 G3:1 F3:1 | Eb3:3 D3:1 | D3:1.5 A3:.5 Bb3:1 A3:1 | G3:2 F3:1 G3:1 | A3:1.5 D4:.5 C4:1 Bb3:1 | A3:2 F3:2 | Eb3:2 G3:1 Eb3:1 | D3:4"
    c1 = prog("Dm:4 Eb:4 Dm:4 Gm:4 Dm:4 Dm:4 Eb:4 D5:4")
    m2 = "F4:2 D4:2 | Eb4:3 F4:1 | G4:2 F4:1 Eb4:1 | D4:4 | Bb4:2 A4:1 G4:1 | F4:2 D4:2 | Eb4:2 G4:1 Eb4:1 | D4:4"
    c2 = prog("Bb:4 Eb:4 Cm:4 Dm:4 Gm:4 Bb:4 Eb:4 D5:4")
    ost = "0 0 0 1 0 0 2 0"
    for t, c in ((0, c1), (32, c2), (64, c1)):
        s.arpejo("celosc", c, "0 0 2 0 0 1 0 2", .5, t, 38, .58, .3, .3, .75, .25)
        s.ritmo("taiko", "X..x..o.X.x...oo", .5, t, t + 32, .72, 0, .45, .75)
        s.ritmo("bigorna", "..o...X...o...x.", .5, t + (16 if t == 0 else 0), t + 32, .5, .35, .55, .28)
        s.baixo("baixo", c, t0=t, lo=26, vel=.6, ganho=.6, ataque=.1)
    s.mel("trombone", m1, 0, .62, .15, .5, 1.0, 0, .04)
    s.cama([("celost", .3), ("violas", -.2)], c1, 0, 45, 65, .4, .4, .6, .6)
    s.coro(c2, 32, 48, 67, 3, "o", .8, .8)
    s.mel("trompa", m2, 32, .7, .3, .6, 1.0, 0, .05)
    s.cama([("celos", .35), ("violas", .1), ("violinost", -.35)], c2, 32, 45, 72, .45, .5, .55, .4)
    s.mel("trombone", m1, 64, .85, .15, .5, 1.0, 0, .03)
    s.mel("trompete", m1, 64, .7, -.1, .5, .6, 1, .03)
    s.mel("violinos", m1, 64, .7, -.4, .5, .6, 2, .05)
    s.coro(c1, 64, 50, 70, 4, "a", .6, .8)
    s.baixo("tuba", c1, t0=64, lo=26, vel=.65, ganho=.5)
    s.ritmo("pratoh", "X" + "." * 31, .5, 64, 96, .55, 0, .55, .5)
    s.rolo("prato", 64, .7, .6)
    s.ritmo("gongo", "X" + "." * 63, .5, 0, 96, .5, 0, .6, .5)
    return s


def skjold():
    """Confederação de Skjold: gelo e fiordes. Seis por oito, saltério de arco, quintas vazias, adufe."""
    s = Peca("skjold", 156, 192, 41, sala_s=3.6)
    m1 = "E5:3 B5:2 A5:1 | G5:2 F#5:1 E5:3 | D5:3 A5:2 B5:1 | G5:3 F#5:2 D5:1 | E5:3 B5:2 A5:1 | G5:2 A5:1 B5:3 | D6:2 B5:1 A5:2 F#5:1 | E5:6"
    c1 = prog("Em:6 Em:6 D:6 G:3 D:3 Em:6 G:6 D:6 E5:6")
    m2 = "G4:3 B4:3 | A4:2 G4:1 F#4:3 | E4:3 G4:3 | F#4:6 | G4:3 B4:3 | D5:2 B4:1 A4:3 | C5:2 B4:1 A4:2 G4:1 | B4:6"
    c2 = prog("G:6 D:6 Em:6 Bm:6 G:6 D:6 Am:6 Bm:6")
    s.cama([("celos", .3), ("violas", -.2)], prog("E5:48"), 0, 40, 60, .35, .5, .7, 2)
    s.mel("rabeca", m1, 0, .6, -.1, .6, 1.0, 0, .06)
    s.ritmo("adufe", "X..x.o", 1, 24, 48, .5, .2, .45, .5)
    t = 48
    s.mel("salterio", m1, t, .6, -.25, .6, .55, 0, .03)
    s.mel("violinos", m1, t, .6, -.4, .5, .7, 0, .05)
    s.arpejo("harpa", c1, "0 2 3 4 3 2", 1, t, 40, .45, .35, .5, .65)
    s.cama(CORDAS, c1, t, 40, 69, .42, .5, .55, .6)
    s.ritmo("adufe", "X..x.oX.ox.x", 1, t, t + 48, .6, .2, .45, .5)
    s.baixo("baixo", c1, t0=t, lo=28, vel=.5, ganho=.55, ataque=.15)
    t = 96
    s.mel("trompa", m2, t, .7, .25, .65, 1.0, 0, .06)
    s.coro(c2, t, 52, 71, 4, "o", .7, .85)
    s.cama(CORDASG, c2, t, 40, 67, .5, .55, .55, .5)
    s.ritmo("taiko", "X.....x..X.x", 1, t, t + 48, .6, 0, .5, .6)
    s.arpejo("harpa", c2, "0 2 3 4 3 2", 1, t, 43, .45, .35, .5, .55)
    t = 144
    s.mel("violinos", m1, t, .8, -.35, .5, .95, 0, .04)
    s.mel("rabeca", m1, t, .7, -.05, .5, .6, 0, .05)
    s.mel("trompa", "E4:6 | B3:3 E4:3 | F#4:6 | G4:3 F#4:3 | E4:6 | D4:3 G4:3 | A4:3 F#4:3 | E4:6", t, .7, .35, .6, .8, 0, .06)
    s.cama([("trombone", .2), ("celos", .35), ("violas", 0)], c1, t, 40, 64, .55, .5, .5, .2)
    s.coro(c1, t, 52, 71, 3, "a", .45, .85)
    s.ritmo("taiko", "X..x.oX.ox.x", 1, t, t + 48, .7, 0, .45, .6)
    s.ritmo("adufe", "x.ox.o", 1, t, t + 48, .6, .25, .4, .45)
    s.baixo("baixo", c1, t0=t, lo=28, vel=.65, ganho=.6, ataque=.08)
    return s


def helara():
    """Liga de Helara: mar e colunas. Sete por oito, a três, dois e dois, com a lira e as flautas."""
    s = Peca("helara", 216, 224, 51, sala_s=2.4)
    m1 = "A4:3 E5:2 D5:2 | C5:3 B4:2 A4:2 | A4:3 E5:2 F5:2 | E5:3 D5:4 | D5:3 G5:2 F5:2 | E5:3 D5:2 C5:2 | B4:3 C5:2 B4:2 | A4:7"
    c1 = prog("Am:7 F:7 F:7 C:3 G:4 G:7 C:7 E:7 Am:7")
    m2 = "A5:3 G5:2 E5:2 | G5:3 F5:2 D5:2 | F5:3 E5:2 C5:2 | D5:7 | A4:3 D5:2 E5:2 | F5:3 E5:2 D5:2 | E5:3 D5:2 B4:2 | A4:7"
    c2 = prog("Am:7 G:7 F:7 G:7 Dm:7 Dm:7 E:7 Am:7")
    for t, c in ((0, c1), (56, c1), (112, c2), (168, c1)):
        s.arpejo("harpa", c, "0 3 4 2 4 3 5", 1, t, 45, .52, .25, .4, .8, 1.2)
        s.baixo("baixop", c, "x..5.8.", 1, t, 33, .5, .7)
    for t0 in (56, 112, 168):
        s.ritmo("darbuka1", "X..o...", 1, t0, t0 + 56, .5, .15, .3, .4)
        s.ritmo("darbuka3", "...x.xo", 1, t0, t0 + 56, .5, .2, .3, .3)
        s.ritmo("crotalos", "o...o..", 1, t0, t0 + 56, .3, -.4, .5, .12)
    s.mel("flautat", m1, 0, .55, -.15, .45, .85, 0, .03)
    s.mel("oboe", m1, 56, .62, .05, .45, .85, 0, .04)
    s.mel("violinosp", "A4:3 C5:2 B4:2 | A4:3 F4:2 F4:2 | A4:3 C5:2 C5:2 | G4:3 B4:4 | B4:3 D5:2 B4:2 | C5:3 G4:2 G4:2 | G#4:3 A4:2 G#4:2 | A4:7", 56, .5, -.35, .4, .6, ataque=0)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.3)], c1, 56, 48, 69, .35, .45, .5, .5)
    s.mel("flauta", m2, 112, .66, -.2, .45, .85, 0, .04)
    s.mel("flautac", m2, 112, .5, .2, .45, .4, 0, .03)
    s.cama(CORDAS, c2, 112, 45, 72, .42, .55, .5, .4)
    s.mel("violinos", m1, 168, .72, -.3, .45, .85, 0, .03)
    s.mel("oboe", "E4:3 A4:2 G4:2 | A4:3 G4:2 F4:2 | F4:3 A4:2 A4:2 | G4:3 B4:4 | B4:3 B4:2 D5:2 | C5:3 G4:2 E4:2 | G#4:3 A4:2 G#4:2 | A4:7", 168, .6, .25, .45, .6, 0, .04)
    s.cama([("celos", .35), ("violas", .1), ("trompa", .3)], c1, 168, 45, 67, .42, .5, .5, .3)
    s.baixo("baixo", c1, t0=168, lo=33, vel=.5, ganho=.45, ataque=.08)
    return s


def rio():
    """Dinastia do Rio Dourado: areia e caravanas. Ré hijaz, darbuka no maqsum, clarinete e cordas em uníssono."""
    s = Peca("rio", 96, 128, 61, sala_s=2.4)
    m1 = "D4:1 A4:1.5 G4:.5 F#4:1 | G4:.5 F#4:.5 Eb4:1 D4:2 | D4:1 A4:1.5 Bb4:.5 A4:1 | G4:.5 A4:.5 G4:.5 F#4:.5 G4:2 | Bb4:1.5 A4:.5 G4:1 A4:1 | C5:1 Bb4:.5 A4:.5 G4:1 F#4:1 | Eb4:1 G4:1 F#4:1 Eb4:1 | D4:4"
    c1 = prog("D5:4 D5:4 D:4 Gm:4 Gm:4 Cm:2 D:2 Eb:2 D:2 D5:4")
    m2 = "A4:2 Bb4:1 C5:1 | D5:3 C5:1 | Bb4:1 C5:.5 Bb4:.5 A4:2 | G4:4 | G4:1 A4:1 Bb4:1 C5:1 | D5:1.5 Eb5:.5 D5:1 C5:1 | Bb4:1 A4:1 G4:1 F#4:1 | D4:4"
    c2 = prog("D:4 Gm:4 Gm:2 D:2 Gm:4 Cm:4 Gm:4 Gm:2 D:2 D5:4")
    maq = ("X...X...", ".xx..x.o", "..o...oo")
    s.cama([("celos", .3), ("violas", -.2)], prog("D5:32"), 0, 38, 58, .35, .5, .6, 1.5)
    s.mel("clarinete", m1, 0, .6, -.05, .5, 1.0, 0, .05)
    for t in (16, 32, 48, 64, 80, 96, 112):
        s.ritmo("darbuka1", "X...X...", .5, t, t + 16, .62, .1, .3, .55)
        s.ritmo("darbuka2", ".x.x..x.", .5, t, t + 16, .55, .15, .3, .42)
        if t >= 32:
            s.ritmo("darbuka3", "..oo.o.oo.oo.ooo", .25, t, t + 16, .4, .25, .3, .25)
            s.ritmo("pandeireta", "..o...o.", .5, t, t + 16, .4, -.4, .35, .25)
    t = 32
    s.mel("violinos", m1, t, .68, -.35, .45, .85, 0, .03)
    s.mel("violas", m1, t, .6, .2, .45, .6, 0, .03, atraso=.02)
    s.mel("clarinete", m1, t, .55, .05, .45, .5, 0, .04, atraso=.03)
    s.arpejo("harpa", c1, "0 2 3 2 4 3 2 3", .5, t, 38, .5, .35, .4, .7)
    s.baixo("baixop", c1, "x..x5.x.", .5, t, 26, .55, .7)
    t = 64
    s.mel("oboe", m2, t, .66, .1, .5, .9, 0, .05)
    s.mel("violinos", "r:3 D5:1 | r:3 G5:1 | r:4 | r:1 D5:1 Bb4:1 G4:1 | r:4 | r:4 | r:4 | r:1 D5:.5 Eb5:.5 D5:.5 C5:.5 Bb4:.5 A4:.5", t, .6, -.35, .5, .7, 0, .04)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], c2, t, 45, 67, .4, .5, .5, .5)
    s.arpejo("harpa", c2, "0 2 3 4 3 2 3 2", .5, t, 43, .5, .35, .4, .65)
    s.baixo("baixop", c2, "x..x5.x.", .5, t, 26, .55, .7)
    t = 96
    s.mel("violinos", m1, t, .85, -.35, .45, 1.0, 1, .03)
    s.mel("rabeca", m1, t, .7, 0, .45, .6, 0, .03, atraso=.02)
    s.mel("celos", m1, t, .7, .3, .45, .7, 0, .03)
    s.mel("trompa", "D4:4 D4:4 A3:4 Bb3:4 D4:4 Eb4:2 D4:2 Eb4:2 D4:2 D4:4", t, .6, .4, .6, .6, 0, .1)
    s.arpejo("harpa", c1, "0 2 3 2 4 3 2 3", .5, t, 38, .55, .35, .4, .7)
    s.baixo("baixo", c1, "x..x5.x.", .5, t, 26, .6, .5)
    s.ritmo("taiko", "X.......X.......", .5, t, t + 32, .55, 0, .4, .5)
    s.ritmo("crotalos", "o...o...", .5, t, t + 32, .3, -.4, .5, .14)
    return s


def harmonia():
    """Corte da Harmonia Eterna: nevoeiro e lanternas. Cinco notas, muito espaço."""
    s = Peca("harmonia", 63, 112, 71, sala_s=3.8, humano=.016)
    m1 = "D4:1 A4:2 G4:1 | F4:1 G4:1 D4:2 | C4:1 D4:1 F4:2 | G4:1 A4:3 | C5:1.5 A4:.5 G4:1 A4:1 | D5:2 C5:1 A4:1 | G4:1 F4:1 D4:1 C4:1 | D4:4"
    c1 = prog("Dm:4 Dm:4 F:4 C:1 F:3 F:4 Dm:4 Bb:2 F/C:2 Dm:4")
    m2 = "A4:3 C5:1 | D5:4 | F5:1 D5:1 C5:2 | A4:4 | G4:2 A4:1 C5:1 | D5:2 A4:2 | F4:1 G4:1 A4:1 C5:1 | D5:4"
    c2 = prog("F:4 Dm:4 Bb:4 F:4 C:4 Dm:4 Bb:4 Dm:4")
    s.ritmo("nepal", "X" + "." * 31, .5, 0, 112, .4, -.2, .8, .3)
    s.ritmo("gongo", "o" + "." * 63, .5, 0, 112, .3, .1, .7, .4)
    s.mel("tranhv", m1, 0, .62, .1, .5, 1.0, 1, 0, solta=2.2)
    s.cama([("celos", .3), ("violas", -.1), ("violinos", -.3)], c1, 0, 50, 70, .28, .4, .7, 1.4)
    t = 32
    s.mel("flautat", m2, t, .6, -.15, .65, .9, 0, .1)
    s.arpejo("tranh", c2, "0 2 4 5 - 4 - 2", .5, t, 50, .45, .3, .5, .7, 2.0)
    s.cama([("celos", .3), ("violas", .1), ("violinos", -.35)], c2, t, 48, 70, .33, .5, .65, 1.1)
    s.ritmo("taikom", "X.......o...o...", .5, t, t + 32, .4, 0, .6, .5)
    t = 64
    s.mel("violinos", m1, t, .6, -.3, .55, .8, 1, .08)
    s.mel("tranh", m1, t, .6, .2, .5, .8, 1, 0, solta=2.0)
    s.mel("celos", "D3:4 F3:2 D3:2 F3:4 E3:1 F3:3 A3:4 F3:4 D3:2 C3:2 D3:4", t, .5, .35, .5, .7, 0, .3)
    s.arpejo("harpa", c1, "0 2 3 4 5 4 3 2", .5, t, 50, .4, .4, .55, .5)
    s.cama([("violas", .1), ("violas", -.1)], c1, t, 53, 70, .33, .5, .6, .9)
    s.coro(c1, t, 57, 74, 2, "u", .4, .9)
    s.ritmo("taikom", "X.......o...o.o.", .5, t, t + 32, .5, 0, .6, .55)
    s.mel("tranhv", "D4:2 A4:2 G4:2 F4:2 | D4:8", 96, .5, .1, .6, .9, 1, 0, solta=2.5)
    s.cama([("celos", .3), ("violas", -.1), ("violinos", -.3)], prog("Dm:8 Dm:8"), 96, 50, 70, .28, .4, .7, 1.4, cresc=(1, .6))
    s.mel("flautab", "r:8 A3:2 G3:2 D3:4", 96, .45, -.2, .7, .7, 1, .15)
    return s


def aldermar():
    """Reino de Aldermar: vinhas e feiras. Três por quatro, flautas, cordas dedilhadas, pandeireta."""
    s = Peca("aldermar", 132, 192, 81, sala_s=2.2)
    m1 = "G4:1 D5:1.5 C5:.5 | B4:1 A4:1 G4:1 | A4:1 B4:1 C5:1 | D5:3 | E5:1 D5:1 C5:1 | B4:1.5 C5:.5 D5:1 | C5:1 B4:1 A4:1 | G4:3"
    m1b = "G4:1 D5:1.5 C5:.5 | B4:1 A4:1 G4:1 | A4:1 B4:1 C5:1 | D5:2 G5:1 | E5:1 D5:1 C5:1 | B4:1 D5:1 B4:1 | A4:1.5 B4:.5 F#4:1 | G4:3"
    c1 = prog("G:3 Em:3 Am:3 G/B:3 C:3 G:3 D7:3 G:3")
    m2 = "D5:1 G5:1.5 F5:.5 | E5:1 D5:1 C5:1 | D5:1 E5:1 F5:1 | E5:3 | C5:1 E5:1 D5:1 | B4:1 D5:1 G4:1 | A4:1 B4:1 F#4:1 | G4:3"
    c2 = prog("G:3 C:3 F:3 C:3 Am:3 G:3 D7:3 G:3")
    cc1, cc2 = c1 + desl(c1, 24), c2 + desl(c2, 24)
    for t, c in ((0, cc1), (48, cc1), (96, cc2), (144, cc1)):
        s.arpejo("viola", c, "0 3 4 2 4 3", .5, t, 50, .5, .35, .35, .6, 1.0)
        s.baixo("baixop", c, "x..", 1, t, 31, .55, .8)
    s.mel("flautac", m1 + " | " + m1b, 0, .58, -.15, .4, .8, 1, .02)
    s.mel("flautas", m1 + " | " + m1b, 48, .55, -.25, .4, .6, 1, .02)
    s.mel("flautat", "B4:1 G4:2 | G4:2 E4:1 | F4:1 G4:1 A4:1 | B4:3 | G4:2 E4:1 | G4:2 B4:1 | A4:1 G4:1 F#4:1 | D4:3 | B4:1 G4:2 | G4:2 E4:1 | F4:1 G4:1 A4:1 | B4:3 | G4:2 E4:1 | G4:2 G4:1 | F#4:2 D4:1 | D4:3", 48, .52, .2, .4, .6, 0, .03)
    for t in (48, 96, 144):
        s.ritmo("pandeireta", "X.xoxo", .5, t, t + 48, .5, -.35, .3, .28)
        s.ritmo("adufe", "X...x.", .5, t, t + 48, .5, .2, .3, .42)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], cc1, 48, 50, 71, .35, .42, .45, .3)
    s.mel("oboe", m2, 96, .6, .1, .4, .8, 0, .03)
    s.mel("violinos", m2, 120, .65, -.3, .4, .85, 0, .03)
    s.mel("trompa", "B3:3 | C4:3 | A3:2 C4:1 | G4:3 | E4:3 | D4:3 | F#4:2 D4:1 | D4:3", 120, .55, .35, .5, .6, 0, .08)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.35)], cc2, 96, 50, 71, .4, .5, .45, .3)
    s.mel("violinos", m1 + " | " + m1b, 144, .75, -.35, .4, .9, 1, .02)
    s.mel("flautac", m1 + " | " + m1b, 144, .55, -.05, .4, .5, 1, .02)
    s.mel("trompa", "D4:3 | E4:3 | C4:3 | D4:3 | E4:3 | D4:2 G4:1 | F#4:3 | G4:3 | D4:3 | E4:3 | C4:3 | D4:3 | E4:3 | D4:3 | F#4:3 | G4:3", 144, .6, .35, .5, .7, 0, .06)
    s.cama([("celos", .35), ("violas", .1), ("violas", -.1)], cc1, 144, 48, 69, .45, .5, .45, .2)
    s.arpejo("harpa", cc1, "0 2 3 4 3 2", .5, 144, 55, .45, .3, .4, .45)
    return s


def serenna():
    """Sereníssima República: canais, máscaras e contas. Sol menor, cravo, um círculo de quintas que não pára."""
    s = Peca("serenna", 92, 128, 91, sala_s=2.6)
    m1 = "G4:1 D5:2 C5:.5 Bb4:.5 | Eb5:1.5 D5:.5 C5:2 | C5:1 F5:2 Eb5:.5 D5:.5 | D5:1.5 C5:.5 Bb4:2 | Bb4:1 Eb5:2 D5:.5 C5:.5 | C5:1.5 Bb4:.5 A4:2 | A4:1 D5:1 C5:1 F#4:1 | G4:4"
    c1 = prog("Gm:4 Cm:4 F:4 Bb:4 Eb:4 Am7b5:4 D7:4 Gm:4")
    m2 = "D5:1 F5:2 Eb5:.5 D5:.5 | C5:2 A4:2 | Bb4:1 D5:2 C5:.5 Bb4:.5 | A4:2 F4:2 | G4:1 Bb4:1 Eb5:2 | D5:1 G5:1.5 F5:.5 Eb5:1 | D5:1 C5:1 Bb4:1 A4:1 | G4:2 F#4:2"
    c2 = prog("Bb:4 F/A:4 Gm:4 F:4 Eb:4 Gm:3 Cm:1 Bb:1 F:1 Gm:1 D:1 Cm:2 D:2")
    for t, c in ((0, c1), (32, c1), (64, c2), (96, c1)):
        s.arpejo("cravo", c, "0 2 3 4 5 4 3 2", .25, t, 50, .5, .25, .3, .42, .25, .3)
        s.baixo("celosp" if t < 96 else "celos", c, "x.8.", 1 if t < 96 else 1, t, 36, .5, .75, .25)
    s.mel("rabeca", m1, 0, .6, -.15, .45, .9, 0, .03)
    s.mel("violinos", m1, 32, .65, -.35, .45, .85, 0, .03)
    s.mel("oboe", "Bb4:4 | G4:2 Eb5:2 | A4:4 | F4:2 D5:2 | G4:4 | Eb5:2 C5:2 | F#4:2 A4:2 | Bb4:4", 32, .52, .3, .45, .65, 0, .05)
    s.cama([("celos", .35), ("violas", .15), ("violas", -.1)], c1, 32, 46, 67, .38, .45, .45, .25)
    s.baixo("baixo", c1, t0=32, lo=31, vel=.45, ganho=.5, ataque=.05)
    s.mel("flauta", m2, 64, .6, -.1, .45, .8, 0, .04)
    s.mel("violinosp", "Bb4:1 D5:1 Bb4:1 F4:1 | A4:1 C5:1 A4:1 F4:1 | G4:1 Bb4:1 G4:1 D4:1 | F4:1 A4:1 C5:1 A4:1 | G4:1 Bb4:1 Eb5:1 Bb4:1 | Bb4:1 D5:1 G4:1 C5:1 | F4:1 A4:1 G4:1 F#4:1 | Eb4:1 G4:1 A4:1 D4:1", 64, .5, -.35, .4, .65, ataque=0)
    s.cama([("celos", .35), ("violas", .1), ("violinos", -.3)], c2, 64, 46, 69, .36, .45, .5, .3)
    s.mel("violinos", m1, 96, .8, -.35, .45, 1.0, 0, .02)
    s.mel("violinos", "D4:4 | G4:2 Eb4:2 | F4:4 | F4:2 D4:2 | Eb4:4 | G4:2 Eb4:2 | F#4:2 D4:2 | D4:4", 96, .6, -.15, .45, .65, 0, .04)
    s.mel("trompa", "G3:4 | C4:4 | A3:4 | Bb3:4 | G3:4 | C4:4 | D4:2 C4:2 | Bb3:4", 96, .55, .4, .55, .65, 0, .08)
    s.mel("sinetas", "G5:4 r:4 F5:4 r:4 Eb5:4 r:4 D5:4 r:4", 96, .4, .3, .6, .3, 0, 0, solta=2)
    s.baixo("baixo", c1, "x.8.", 1, 96, 31, .55, .55, .9)
    s.cama([("violas", .15), ("violas", -.1)], c1, 96, 53, 69, .45, .5, .45, .15)
    return s


def piratas():
    """República dos Corsários: rum e tábuas. Giga em ré dórico, rabeca, harmónica e botas no chão."""
    s = Peca("piratas", 324, 384, 101, sala_s=1.7)
    m1 = "D5:2 A4:1 D5:2 E5:1 | F5:2 E5:1 D5:3 | C5:2 G4:1 C5:2 D5:1 | E5:2 D5:1 C5:3 | D5:2 A4:1 D5:2 E5:1 | F5:1 G5:1 F5:1 E5:2 C5:1 | A4:2 C5:1 B4:2 G4:1 | A4:6"
    m1b = "D5:2 A4:1 D5:2 E5:1 | F5:2 E5:1 D5:3 | C5:2 G4:1 C5:2 D5:1 | E5:2 D5:1 C5:3 | D5:2 A4:1 D5:2 E5:1 | F5:1 G5:1 F5:1 E5:2 C5:1 | D5:1 C5:1 A4:1 G4:1 A4:1 C5:1 | D5:6"
    c1 = prog("Dm:6 Dm:6 C:6 C:6 Dm:6 F:3 C:3 Am:3 G:3 Am:6 Dm:6 Dm:6 C:6 C:6 Dm:6 F:3 C:3 Dm:3 C:3 Dm:6")
    m2 = "A5:2 F5:1 D5:2 F5:1 | A5:1 G5:1 F5:1 E5:3 | G5:2 E5:1 C5:2 E5:1 | G5:1 F5:1 E5:1 D5:3 | F5:2 D5:1 A4:2 D5:1 | E5:2 C5:1 G4:2 C5:1 | D5:1 C5:1 A4:1 G4:1 A4:1 C5:1 | D5:6"
    c2 = prog("Dm:6 F:3 C:3 C:6 C:3 Dm:3 Dm:6 C:6 Dm:3 C:3 Dm:6 Dm:6 F:3 C:3 C:6 C:3 Dm:3 Dm:6 C:6 Dm:3 C:3 Dm:6")
    for t, c in ((0, c1), (96, c1), (192, c2), (288, c1)):
        s.arpejo("viola", c, "0 - 4 3 - 4", 1, t, 50, .55, .35, .2, .7, .7)
        s.baixo("baixop", c, "x..5..", 1, t, 33, .6, .8, 1.5)
        s.ritmo("bombo", "X.....", 1, t + (0 if t else 48), t + 96, .5, 0, .2, .55)
        s.ritmo("adufem", "...x.o", 1, t + (0 if t else 48), t + 96, .55, .2, .25, .4)
        if t:
            s.ritmo("pandeireta", "o.ox.o", 1, t, t + 96, .5, -.35, .25, .26)
    s.mel("harmonica", m1 + " | " + m1b, 0, .5, -.1, .3, .7, 0, .02, ligado=.98, solta=.12)
    s.mel("rabeca", m1 + " | " + m1b, 96, .7, -.15, .3, .95, 0, .015, ligado=.98, solta=.12)
    s.cama([("harmonica", .3), ("harmonica", .35)], c1, 96, 55, 69, .35, .22, .3, .1)
    s.mel("rabeca", m2 + " | " + m2, 192, .75, -.15, .3, .95, 0, .015, ligado=.98, solta=.12)
    s.mel("flautas", m2, 240, .5, .2, .3, .5, 1, .01, ligado=.95, solta=.1)
    s.cama([("celos", .35), ("violas", .1)], c2, 192, 45, 64, .4, .45, .35, .15)
    s.mel("rabeca", m1 + " | " + m1b, 288, .8, -.2, .3, .95, 0, .015, ligado=.98, solta=.12)
    s.mel("violinos", m1 + " | " + m1b, 288, .6, -.4, .3, .5, 0, .02, ligado=.98, solta=.15)
    s.mel("harmonica", "A4:3 F4:3 | A4:6 | G4:6 | G4:3 E4:3 | F4:6 | A4:3 G4:3 | E4:3 D4:3 | E4:6 | A4:3 F4:3 | A4:6 | G4:6 | G4:3 E4:3 | F4:6 | A4:3 G4:3 | F4:3 E4:3 | D4:6", 288, .5, .25, .3, .5, 0, .03)
    s.cama([("celos", .35), ("violas", .1), ("trompa", .3)], c1, 288, 45, 65, .45, .5, .35, .1)
    return s


def fogueira():
    """À noite, ao lume: o tema devagar, harpa e rabeca."""
    s = Peca("fogueira", 56, 64, 111, sala_s=2.6, humano=.018)
    a = prog(AC)
    s.arpejo("harpa", a + desl(a, 32), "0 2 3 4 5 4 3 2", .5, 0, 45, .4, .15, .45, .85)
    s.mel("flautat", A1, 0, .5, -.2, .55, .8, 0, .08)
    s.mel("rabeca", A1, 32, .5, -.15, .55, .75, 0, .08)
    s.cama([("celos", .3), ("violas", -.1)], a, 32, 45, 62, .3, .42, .6, 1.0)
    return s


BAT = "Dm:4 Dm:4 Bb:4 Bb:4 C:4 C:4 Dm:4 Dm:4 Gm:4 Gm:4 Dm:4 Dm:4 Bb:4 C:4 Asus4:4 A:4"


def batalha():
    """Batalha: duas camadas que tocam ao mesmo tempo. A base está sempre; a outra sobe quando as linhas se tocam."""
    pr = prog(BAT)
    b1 = Peca("batalha_a", 142, 128, 131, sala_s=2.2)
    for t in (0, 64):
        c = pr
        b1.arpejo("celosc", c, "0 0 2 0 3 0 2 0", .5, t, 38, .62, .3, .25, .85, .25)
        b1.baixo("baixo", c, "x..x..x.", .5, t, 26, .6, .5, .9, .2)
        b1.ritmo("taiko", "X..x..x.X..x..xx", .5, t, t + 64, .68, 0, .35, .7)
        b1.ritmo("taikop", "..o..o.x..o..o.o", .5, t, t + 64, .5, -.3, .35, .35)
        b1.cama([("celost", .35), ("violas", -.1)], c, t, 45, 64, .35, .35, .5, .5)
    b1.arpejo("violasc", pr, "2 3 2 4 2 3 2 5", .5, 64, 50, .5, .1, .3, .6, .25)
    b2 = Peca("batalha_b", 142, 128, 132, sala_s=2.4)
    h = "D4:2 A4:4 G4:1 F4:1 | F4:3 G4:1 D4:4 | C4:2 G4:4 A4:1 G4:1 | F4:3 E4:1 D4:4 | G4:2 D5:4 C5:1 Bb4:1 | A4:3 G4:1 F4:4 | D4:2 F4:2 G4:2 C5:2 | D5:4 C#5:4"
    b2.mel("trompa", h, 0, .8, .25, .5, 1.0, 0, .03)
    b2.mel("trombone", h, 0, .7, .1, .45, .6, -1, .03)
    b2.arpejo("violinosc", pr, "3 4 5 4 3 4 6 4", .5, 0, 50, .6, -.35, .3, .6, .25)
    b2.ritmo("caixa", "x.ooX.oox.ooX.xx", .5, 0, 128, .55, .1, .3, .3)
    b2.ritmo("pratoh", "X" + "." * 31, .5, 0, 128, .6, -.2, .45, .45)
    b2.coro(pr, 0, 53, 72, 4, "a", .55, .7)
    b2.mel("trompete", h, 64, .75, .05, .45, .7, 0, .02)
    b2.mel("violinos", h, 64, .85, -.35, .45, 1.0, 1, .03)
    b2.mel("trompa", "F4:4 D4:4 | D4:4 F4:4 | E4:4 G4:4 | A4:4 F4:4 | D4:4 G4:4 | F4:4 A4:4 | Bb4:4 G4:4 | E4:8", 64, .8, .35, .5, .8, 0, .05)
    b2.cama([("trombone", .2), ("trombone", 0), ("violas", -.1)], pr, 64, 41, 62, .6, .55, .45, .05)
    b2.baixo("tuba", pr, "x.......", .5, 64, 26, .7, .5, 6)
    b2.coro(pr, 64, 55, 74, 4, "a", .6, .7)
    b2.timpano(" ".join(["D3:4 D3:3 D3:1 | Bb2:4 Bb2:4 | C3:4 C3:3 C3:1 | D3:4 D3:4 | G2:4 G2:3 G2:1 | D3:4 D3:4 | Bb2:4 C3:4 | A2:2 A2:2 A2:1 A2:1 A2:1 A2:1"] * 2), 0, .75, .7)
    b2.rolo("prato", 64, .7, .6)
    return [b1, b2]


def cerco():
    """Muralhas e dragões: cinco por quatro, pesado, com a terra a tremer."""
    ch = "Em:5 Em:5 C:5 D:5 Em:5 G:5 Am:5 B:5"
    pr = prog(ch) + desl(prog(ch), 40)
    a = Peca("cerco_a", 118, 80, 141, sala_s=2.8)
    a.arpejo("celosc", pr, "0 0 0 2 0 0 3 0 2 0", .5, 0, 40, .68, .3, .3, .9, .25)
    a.ritmo("taiko", "X..X..X.x.", .5, 0, 80, .85, 0, .45, .9)
    a.ritmo("bombo", "X.....X...", .5, 0, 80, .7, 0, .4, .6)
    a.ritmo("bigorna", "....x...o.", .5, 40, 80, .4, .35, .5, .2)
    a.baixo("tuba", pr, "x.....x...", .5, 0, 28, .65, .55, 3)
    a.baixo("baixo", pr, "x..x..x.x.", .5, 0, 28, .6, .5, .9, .2)
    a.cama([("celost", .35), ("violas", 0), ("violinost", -.35)], pr, 0, 45, 71, .4, .4, .55, .3)
    b = Peca("cerco_b", 118, 80, 142, sala_s=2.8)
    h = "E3:3 B3:2 | A3:3 G3:2 | G3:3 E3:2 | F#3:3 D3:2 | E3:3 B3:2 | D4:3 B3:2 | C4:3 A3:2 | B3:5"
    b.mel("trombone", h + " | " + h, 0, .85, .15, .5, 1.0, 0, .02)
    b.mel("trompa", h + " | " + h, 0, .85, .3, .55, .95, 0, .03)
    b.mel("trompete", h, 40, .75, 0, .5, .7, 1, .02)
    b.mel("violinos", h, 40, .85, -.35, .5, .9, 2, .03)
    b.coro(pr, 0, 52, 71, 4, "o", .9, .75)
    b.arpejo("violinosc", pr, "3 4 3 5 3 4 3 6 5 4", .5, 0, 52, .62, -.3, .35, .55, .25)
    b.ritmo("pratoh", "X" + "." * 19, .5, 0, 80, .6, -.2, .5, .45)
    b.ritmo("gongo", "X" + "." * 39, .5, 0, 80, .6, 0, .5, .5)
    return [a, b]


TODAS = {f.__name__: f for f in (tema, estrada, korvath, skjold, helara, rio, harmonia, aldermar, serenna, piratas, fogueira, batalha, cerco)}
ALVO = {"estrada": -21.5, "fogueira": -22.5, "tema": -18.5}


def gravar(nome, y):
    os.makedirs(SAI, exist_ok=True)
    w = tempfile.mktemp(".wav")
    sf.write(w, y, SR, "PCM_24")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4.5", os.path.join(SAI, nome + ".ogg")], check=True)
    os.remove(w)


if __name__ == "__main__":
    for n in sys.argv[1:] or TODAS:
        r = TODAS[n]()
        ps = r if isinstance(r, list) else [r]
        ys = [p.fechar(volta=True) for p in ps]
        if len(ys) == 2:
            # as duas camadas equilibram-se pela soma, para somadas darem o volume certo
            soma = mestre(ys[0] + ys[1], -17.5)
            import pyloudnorm
            g = 10 ** ((-17.5 - pyloudnorm.Meter(SR).integrated_loudness(ys[0] + ys[1])) / 20)
            for p, y in zip(ps, ys):
                y = y * g
                k = np.abs(y).max()
                gravar(p.nome, (y if k < .8 else np.where(np.abs(y) > .5, np.sign(y) * (.5 + .35 * np.tanh((np.abs(y) - .5) / .35)), y)).astype(np.float32))
        else:
            gravar(ps[0].nome, mestre(ys[0], ALVO.get(n, -19.5)))
        print("%-10s %5.1f s  %d notas" % (n, ps[0].n / SR, sum(len(p.notas) for p in ps)), flush=True)
