#!/usr/bin/env python3
"""Faz os ícones da interface e os retratos dos companheiros.
Os ícones vêm de game-icons.net (CC BY 3.0, ver fontes/CREDITOS-ICONES.txt), do pacote npm @iconify-json/game-icons.
uso: python3 ferramentas/gerar_ui.py <pasta do icons.json>     (precisa de cairosvg, numpy e Pillow)"""
import json, re, sys, glob, os, io
import cairosvg, numpy as np
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__)); raiz = os.path.join(aqui, '..')
D = json.load(open(os.path.join(sys.argv[1], 'icons.json'))); IC, AL = D['icons'], D.get('aliases', {})
TROCA = {'watering-can': 'water-drop', 'warehouse': 'wooden-crate', 'well': 'well', 'deer-track': 'deer', 'boiling-bubbles': 'boiling-bubbles', 'lantern-flame': 'lantern-flame', 'exit-door': 'exit-door', 'guards': 'guards'}
UI = '''coins crossed-swords castle world compass deer-head binoculars scroll-quill open-book cog sun moon heavy-rain lightning-storm snowflake-1 snowing fog sandstorm dust-cloud volcano hourglass person sailboat wheat log
two-coins greek-temple barracks-tent anvil barn anchor harbor-dock crown shop huts-village shop greek-temple trade village shaking-hands fist vote pirate-flag siege-tower ram catapult trebuchet ladder shield bow-arrow cavalry
treasure-map campfire thermometer-scale thermometer-cold thermometer-hot health-normal medical-pack hearts fire scales church lyre gears laurels sprout hammer-nails padlock check-mark cancel play-button pause-button next-button help home-garage
walking-boot horse-head tombstone baby-face prayer bookshelf arm-bandage exit-door earth-crack wave-crest candle-flame spears axe-sword heart-plus skull-crossed-bones star-formation round-star eye-target bed backpack hut wood-cabin info magnifying-glass speaker return-arrow save'''.split()
nomes = set(UI)
for f in glob.glob(os.path.join(raiz, 'scripts', '**', '*.gd'), recursive=True):
    t = open(f).read(); nomes |= set(re.findall(r'"ic": "([a-z0-9-]+)"', t)) | set(re.findall(r'(?:icone|_icone|_chip|_bt_ic|_ic)\(\s*"([a-z0-9-]+)"', t))
t = open(os.path.join(raiz, 'scripts/regras/politica.gd')).read(); nomes |= {b for b in re.findall(r'\["[^"]+", "([a-z0-9-]+)", [\d.]+\]', t)}
t = open(os.path.join(raiz, 'scripts/regras/saber.gd')).read(); nomes |= set(re.findall(r'"\w+": \["[^"]+", "([a-z0-9-]+)"\]', t))
for f in glob.glob(os.path.join(raiz, 'scripts', 'jogo', '*.gd')):
    if not f.endswith(('icones_ui.gd', 'lingua.gd')): nomes |= {b for b in re.findall(r'"([a-z0-9]+(?:-[a-z0-9]+)*)"', open(f).read()) if len(b) > 2 and (b in IC or b in AL or b in TROCA)}
falta = []; ok = []
for n in sorted(nomes):
    a = n if n in IC or n in AL else TROCA.get(n, n)
    if a in AL: a = AL[a]['parent']
    (ok.append((n, a)) if a in IC else falta.append(n))
print(len(ok), 'ícones; faltam:', falta)
T, COL = 64, 20; at = Image.new('RGBA', (T * COL, T * (-(-len(ok) // COL)))); pos = {}
for i, (n, a) in enumerate(ok):
    c = IC[a]; w, h = c.get('width', D.get('width', 512)), c.get('height', D.get('height', 512))
    png = cairosvg.svg2png(('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" color="#fff">%s</svg>' % (w, h, c['body'])).encode(), output_width=T - 6, output_height=T - 6)
    im = np.array(Image.open(io.BytesIO(png)).convert('RGBA')); im[..., :3] = 255; at.paste(Image.fromarray(im), (i % COL * T + 3, i // COL * T + 3)); pos[n] = i
at.save(os.path.join(raiz, 'imagens', 'ui_icones.png'))

# ---------- retratos: pintados ponto a ponto, 48 x 56 ----------
PELE = {'clara': (236, 190, 152), 'morena': (196, 140, 98), 'escura': (128, 84, 58), 'rosada': (240, 178, 150)}
def rampa(c, k): c = np.array(c, float); return tuple(int(v) for v in np.clip(c * (0.52 + 0.24 * k) + (np.array((255, 236, 200)) - c) * max(0, k - 2) * 0.16 + np.array((8, 4, 22)) * max(0, 2 - k) * .5, 0, 255))
def retrato(pele, cab, corc, barba=0, corb=None, roupa=(90, 60, 50), gola=(200, 160, 80), chapeu=None, corch=(80, 60, 50), olhos=(60, 90, 120), extra=(), fundo=(52, 60, 78), velho=0, larg=11.0):
    W, H = 48, 56; im = np.zeros((H, W, 3), np.uint8); yy, xx = np.mgrid[0:H, 0:W]; cx = 23.5
    g = np.hypot((xx - 16) / 34, (yy - 14) / 40); 
    for k in range(4): im[g < 1.25 - k * .3] = rampa(fundo, k * .8)
    im[g >= 1.25] = rampa(fundo, 0)
    def forma(m, cor, lx=-.5, ly=-.6, cmx=None, cmy=None, rx=12, ry=12, dith=True):
        cmx = cx if cmx is None else cmx; nx, ny = (xx - cmx) / rx, (yy - cmy) / ry; l = 2.1 + (nx * lx + ny * ly) * 1.9 + (((xx + yy) % 2) * .35 if dith else 0); q = np.clip(l, 0, 4).astype(int)
        for k in range(5): im[m & (q == k)] = rampa(cor, k)
    ombros = ((xx - cx) / 23) ** 2 + ((yy - 60) / 19) ** 2 < 1
    if cab in ('comprido', 'tranca', 'lenco'): forma(((xx - cx) / 14.5) ** 2 + ((yy - 27) / 19) ** 2 < 1, corc, cmy=22, rx=16, ry=20)
    forma(ombros, roupa, cmy=54, rx=24, ry=14); forma((np.abs(xx - cx) < 5.5) & (yy > 32) & (yy < 45), pele, cmy=36, rx=9, ry=14); m = ombros & (np.abs(np.abs(xx - cx) - (yy - 41) * .62) < 1.6); im[m] = gola
    rosto = (((xx - cx) / larg) ** 2 + ((yy - 23) / 13.5) ** 2 < 1) | ((np.abs(xx - cx) < larg * .74 - np.maximum(0, yy - 31) * .55) & (yy > 24) & (yy < 38)); forma(rosto, pele, cmy=23, rx=larg + 1, ry=15)
    for s in (-1, 1): forma(((xx - cx - s * larg) / 2.2) ** 2 + ((yy - 24) / 3.4) ** 2 < 1, pele, cmy=24, rx=8, ry=9)
    for s in (-1, 1):                    # olhos, sobrancelhas, faces
        ex = int(cx + .5 + s * 4.6); im[22:24, ex - 2:ex + 2] = (246, 240, 226); im[22:24, ex - (1 if s < 0 else 0):ex + (1 if s < 0 else 2) - (0 if s < 0 else 1)] = olhos; im[21, ex - 2:ex + 2] = rampa(pele, 0); im[18 + (velho > 0), ex - 3:ex + 3] = rampa(corc, 1); im[24, ex - 2:ex + 2] = rampa(pele, 1.4)
        if velho: im[26, ex - 2:ex + 1] = rampa(pele, .9)
    im[22:29, 24] = rampa(pele, 3.2); im[24:29, 25] = rampa(pele, 1); im[28, 22:26] = rampa(pele, .9); im[32, 20:28] = (150, 70, 62); im[33, 21:27] = rampa(pele, 1.2); im[31, 21:27] = (182, 96, 84)
    if barba:
        b = rosto & (yy > 28) & ~((np.abs(xx - cx) < 3.6) & (yy > 30) & (yy < 34)); b |= (np.abs(xx - cx) < larg * .8 - np.maximum(0, yy - 33) * (1.0 if barba == 1 else .42)) & (yy > 32) & (yy < (39 if barba == 1 else 50)) & ~((np.abs(xx - cx) < 3.6) & (yy < 34))
        if barba == 3: b = (np.abs(xx - cx) < 5.5) & (yy > 29) & (yy < 31)
        forma(b, corb or corc, cmy=36, rx=12, ry=14)
    topo = (((xx - cx) / (larg + 1.6)) ** 2 + ((yy - 19) / 14.5) ** 2 < 1) & ((yy < 15) | ((np.abs(xx - cx) > larg - 1.6) & (yy < 27)))
    if cab == 'careca': pass
    elif cab == 'risca': forma(topo & ~((yy > 11) & (np.abs(xx - cx + 3) < 5)), corc, cmy=12, rx=14, ry=12)
    elif cab == 'crista': forma((np.abs(xx - cx) < 3.6) & (yy < 14) & (yy > 1), corc, cmy=8, rx=6, ry=8)
    elif cab == 'coroa': forma(topo & (yy > 11), corc, cmy=16, rx=14, ry=10)
    else: forma(topo, corc, cmy=12, rx=14, ry=12)
    if cab == 'tranca': forma((yy > 27) & (yy < 51) & (((xx - cx - 13 + (yy - 30) * .1) / 3.4) ** 2 + (((yy - 30) % 7 - 3) / 5.5) ** 2 < 1), corc, cmx=cx + 13, cmy=38, rx=5, ry=18)
    if chapeu == 'capuz': c = (((xx - cx) / 17) ** 2 + ((yy - 24) / 22) ** 2 < 1) & ~(((xx - cx) / 11.5) ** 2 + ((yy - 26) / 14.5) ** 2 < 1) & (yy < 44); forma(c, corch, cmy=20, rx=18, ry=22)
    if chapeu == 'aba': forma((((xx - cx) / 21) ** 2 + ((yy - 12) / 3.6) ** 2 < 1), corch, cmy=12, rx=22, ry=6); forma((((xx - cx) / 11.5) ** 2 + ((yy - 7) / 8.5) ** 2 < 1) & (yy < 12), corch, cmy=5, rx=12, ry=9); im[10:12, 13:35] = gola
    if chapeu == 'touca': forma((((xx - cx) / 13.5) ** 2 + ((yy - 13) / 11.5) ** 2 < 1) & (yy < 15), corch, cmy=8, rx=14, ry=10); im[14:16, 11:37] = rampa(corch, 1)
    if chapeu == 'boina': forma((((xx - cx + 4) / 16) ** 2 + ((yy - 9) / 6.5) ** 2 < 1), corch, cmx=cx - 4, cmy=7, rx=16, ry=8); [im.__setitem__((slice(1 + k, 3 + k), slice(36 - k, 39 - k)), gola) for k in range(7)]
    if chapeu == 'lenco': forma((((xx - cx) / 13) ** 2 + ((yy - 13) / 12) ** 2 < 1) & (yy < 16), corch, cmy=8, rx=14, ry=10); im[13:16:2, 11:37:4] = gola; forma((np.abs(xx - 38) < 3) & (yy > 14) & (yy < 24), corch, cmx=38, cmy=18, rx=5, ry=8)
    if 'cicatriz' in extra:
        for k in range(9): im[17 + k, 31 - k // 3] = rampa(pele, 3.6); im[17 + k, 32 - k // 3] = (170, 84, 72)
    if 'pala' in extra: im[20:26, 27:33] = (24, 20, 24); [im.__setitem__((15 + k // 3, 34 - k), (24, 20, 24)) for k in range(22)]
    if 'oculos' in extra:
        for ex in (19, 28):
            for a in np.arange(0, 6.3, .2): im[int(22.5 + np.sin(a) * 3.6), int(ex + np.cos(a) * 3.6)] = (222, 186, 96)
        im[22, 23:25] = (222, 186, 96)
    if 'brinco' in extra: im[28:31, 11:13] = (240, 200, 90)
    if 'pena' in extra:
        for k in range(12): im[max(0, 9 - k // 2) + 1, 30 + k] = (200, 70, 60); im[max(0, 8 - k // 2), 30 + k] = (240, 120, 90)
    esc = (np.abs(np.diff(im.astype(int).sum(2), axis=1, prepend=0)) > 330); return Image.fromarray(im)
R = [retrato('morena' and PELE['morena'], 'tranca', (92, 40, 26), roupa=(120, 124, 136), gola=(190, 60, 50), extra=('cicatriz',), olhos=(70, 96, 60), fundo=(74, 44, 48)),
     retrato(PELE['clara'], 'curto', (84, 62, 40), barba=1, roupa=(70, 92, 62), gola=(150, 120, 70), chapeu='capuz', corch=(62, 88, 60), olhos=(80, 120, 90), fundo=(40, 62, 54), larg=10.2),
     retrato(PELE['clara'], 'coroa', (196, 192, 190), roupa=(150, 156, 160), gola=(230, 226, 214), chapeu='touca', corch=(226, 222, 212), olhos=(70, 100, 140), velho=1, fundo=(50, 72, 84)),
     retrato(PELE['rosada'], 'careca', (120, 92, 60), barba=2, corb=(150, 104, 60), roupa=(110, 86, 60), gola=(212, 168, 84), extra=('oculos',), olhos=(90, 74, 50), fundo=(72, 62, 46), velho=1),
     retrato(PELE['morena'], 'risca', (32, 26, 32), roupa=(110, 46, 84), gola=(236, 196, 96), extra=('brinco',), olhos=(60, 44, 36), fundo=(66, 44, 72)),
     retrato(PELE['clara'], 'comprido', (204, 150, 70), barba=3, roupa=(176, 62, 50), gola=(236, 200, 100), chapeu='boina', corch=(52, 96, 128), olhos=(60, 110, 150), extra=(), fundo=(56, 72, 104)),
     retrato(PELE['escura'], 'comprido', (28, 22, 26), roupa=(52, 100, 116), gola=(226, 214, 190), chapeu='lenco', corch=(186, 58, 52), extra=('brinco',), olhos=(40, 30, 26), fundo=(36, 76, 92)),
     retrato(PELE['rosada'], 'crista', (196, 84, 40), barba=2, corb=(196, 84, 40), roupa=(84, 66, 56), gola=(130, 126, 124), olhos=(80, 120, 150), fundo=(84, 52, 36), larg=12.6),
     retrato(PELE['clara'], 'coroa', (104, 78, 52), roupa=(104, 76, 52), gola=(196, 172, 130), olhos=(96, 72, 44), fundo=(62, 56, 48), larg=12.0),
     retrato(PELE['morena'], 'curto', (40, 34, 44), roupa=(46, 42, 60), gola=(120, 80, 150), chapeu='capuz', corch=(58, 50, 78), extra=('pala',), olhos=(110, 90, 150), fundo=(44, 38, 62), larg=10.0)]
f = Image.new('RGB', (48 * len(R), 56))
for i, r in enumerate(R): f.paste(r, (i * 48, 0))
f.save(os.path.join(raiz, 'imagens', 'retratos.png'))
with open(os.path.join(raiz, 'scripts', 'jogo', 'icones_ui.gd'), 'w') as g:
    g.write('class_name IconesUI\nextends RefCounted\n## Onde está cada ícone em imagens/ui_icones.png (células de %d). Gerado por ferramentas/gerar_ui.py: não mexer à mão.\n\nconst T := %d\nconst COL := %d\nconst P := {\n' % (T, T, COL)); [g.write('\t"%s": %d,\n' % (n, i)) for n, i in pos.items()]; g.write('}\n')
