#!/usr/bin/env python3
"""Constrói as imagens grandes do mapa (a capital e as serras) a partir dos programas em C desta pasta.
Precisa de gcc e do Pillow. Correr: python3 ferramentas/gerar_imagens.py"""
import os, subprocess, sys, tempfile
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__))
fora = os.path.join(aqui, '..', 'imagens')

def pam(p):
    b = open(p, 'rb').read(); cab, dados = b.split(b'ENDHDR\n', 1)
    d = dict(l.split(b' ', 1) for l in cab.split(b'\n') if b' ' in l)
    return Image.frombytes('RGBA', (int(d[b'WIDTH']), int(d[b'HEIGHT'])), dados)

CIDADES = ['korvath', 'skjoldheim', 'helara', 'nefaris', 'shenhai', 'vila_0', 'vila_1', 'vila_2', 'mirtos', 'kharun', 'kiyomi', 'serenna', 'fiorino', 'basilopolis']
PAISAGEM = ['arvore_mae', 'colosso', 'dragao', 'farol', 'circulo', 'vulcao', 'picos', 'mesas'] + ['copas_%d' % i for i in range(1, 6)]
modelos = {}

def compilar(prog, t):
    exe = os.path.join(t, prog + '.exe')
    subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', exe, os.path.join(aqui, prog + '.c'), '-lm'], check=True)
    return exe

def gravar_png(pasta, nome):
    im = pam(os.path.join(pasta, nome)); im.save(os.path.join(fora, nome + '.png')); return im

with tempfile.TemporaryDirectory() as t:
    # o coração de cada cidade: só o castelo ou o templo grande; o resto da cidade são peças soltas (ver urbes.py)
    exe = compilar('capital', t); pec = compilar('pecas', t); cid = compilar('cidades', t); mon = compilar('monumentos', t)
    def fazer(n, cmd, meio=None):
        a, l = os.path.join(t, n), os.path.join(t, n + '_luzes')
        r = subprocess.run([a if c == '@' else l if c == '@l' else str(c) for c in cmd], check=True, capture_output=True, text=True).stdout.split()
        modelos[n] = r[:2] + (list(meio) if meio else r[2:]); gravar_png(t, n)
        if pam(l).getbbox(): gravar_png(t, n + '_luzes'); modelos[n].append('luzes')
        print(n)
    fazer('capital', [exe, '@', '@l', 1])
    for n in CIDADES: fazer(n, [cid, n, '@', '@l', 1])
    fazer('fortuna', [pec, 8, 'fortuna', 0, 0, '@', '@l'], (0, -36, 118, 92)); fazer('enseada', [pec, 8, 'fortuna', 1, 0, '@', '@l'], (0, -4, 72, 56))
    for r in range(1, 9): fazer('aldeia_%d' % r, [pec, r, 'largo', 0, 0, '@', '@l'], (0, -4, 34, 24))
    fazer('comporta', [pec, 0, 'comporta', 0, 0, '@', '@l'], (0, 0, 1, 1))
    for n in PAISAGEM: fazer(n, [mon, n, '@', '@l'])
    # o atlas das peças: casas, muralhas, torres, portas e distritos de cada povo, e no fim os marcos do mundo
    DIST = ['mercado', 'templo', 'quartel', 'forja', 'celeiro', 'porto', 'estaleiro', 'nobre']
    MARCOS = ['torre', 'templo', 'aqueduto', 'cemiterio', 'naufragio', 'mina', 'estatua', 'atalaia', 'acampamento', 'fonte', 'arco', 'farolim', 'pedras', 'obra']
    lista = [(p, q, v, d) for p in range(1, 9) for q, v, d in [('casa', v, d) for v in range(4) for d in range(8)] + [('muro', 0, d) for d in range(8)] + [('torre', 0, 0)] + [('porta', 0, d) for d in range(8)] + [(q, 0, 0) for q in DIST]]
    lista += [(0, q, 0, 0) for q in MARCOS] + [(0, 'doca', 0, d) for d in range(8)] + [(0, 'miudo', v, 0) for v in range(24)] + [(0, 'aqueduto', 1, 0)]
    from concurrent.futures import ThreadPoolExecutor
    def atlas(lista, nome, AW=2048):
        def uma(i):
            p, q, v, d = lista[i]; a = os.path.join(t, 'p%d' % i); r = subprocess.run([pec, str(p), q, str(v), str(d), a, a + 'l'], check=True, capture_output=True, text=True).stdout.split()
            im, lu = pam(a), pam(a + 'l'); b = im.getbbox(); os.remove(a); os.remove(a + 'l'); return im.crop(b), lu.crop(b), int(r[0]) - b[0], int(r[1]) - b[1]
        with ThreadPoolExecutor(2) as ex: feitas = list(ex.map(uma, range(len(lista))))
        x = y = alt = 0; sitio = {}
        for i in sorted(range(len(lista)), key=lambda i: -feitas[i][0].height):
            w, h = feitas[i][0].size
            if x + w + 1 > AW: x = 0; y += alt + 1; alt = 0
            sitio[i] = (x, y, w, h); x += w + 1; alt = max(alt, h)
        at, al = Image.new('RGBA', (AW, y + alt)), Image.new('RGBA', (AW, y + alt))
        for i, (im, lu, _, _) in enumerate(feitas): at.paste(im, sitio[i][:2]); al.paste(lu, sitio[i][:2])
        at.save(os.path.join(fora, nome + '.png')); al.save(os.path.join(fora, nome + '_luzes.png')); print('atlas', nome, at.size); return sitio, feitas
    sitio, feitas = atlas(lista, 'pecas')
    # cercos (por povo: porta fechada, porta arrombada, muro, muro partido à direita, à esquerda, torre; depois as máquinas) e vida na cidade (16 estruturas e a maravilha de cada povo)
    lc = [(p, q, v, 0) for p in range(1, 9) for q, v in (('bporta', 0), ('bporta', 1), ('bmuro', 0), ('bmuro', 1), ('bmuro', 2), ('btorre', 0))] + [(0, q, v, 0) for q, v in (('ariete', 0), ('ariete', 1), ('ariete', 2), ('ariete', 3), ('torrec', 0), ('torrec', 3), ('trabuco', 0), ('trabuco', 1), ('trabuco', 2), ('escada', 0))]
    le = [(p, 'estr', v, 0) for p in range(1, 9) for v in range(16)] + [(p, 'marav', 0, 0) for p in range(1, 9)]
    # o dragão: 5 direções (leste, sudeste, sul, nordeste, norte) x 4 batidas de asa; depois pousado, a cuspir e morto (virado a leste)
    ld = [(0, 'dragao', q, d) for d in (0, 2, 4, 14, 12) for q in range(4)] + [(0, 'dragao', q, 0) for q in (4, 5, 6)]
    with open(os.path.join(aqui, '..', 'scripts', 'regras', 'pecas_cidade.gd'), 'w') as f:
        f.write('class_name PecasCidade\nextends RefCounted\n## Onde está cada peça em imagens/cerco.png e imagens/estruturas.png. Gerado por ferramentas/gerar_imagens.py: não mexer à mão.\n## Cada linha: x, y, largura, altura, pé x, pé y.\n\nconst MAQUINAS := 48\nconst MARAVILHAS := 128\n')
        for nome, l in (('CERCO', lc), ('ESTRUTURAS', le), ('FERA', ld)):
            st, fe = atlas(l, nome.lower()); f.write('\nconst %s := [\n' % nome)
            for i in range(len(l)): f.write('\t[%d, %d, %d, %d, %d, %d],\n' % (*st[i], *fe[i][2:]))
            f.write(']\n')
    with open(os.path.join(aqui, '..', 'scripts', 'regras', 'pecas.gd'), 'w') as f:
        f.write('class_name Pecas\nextends RefCounted\n## Onde está cada peça das cidades em imagens/pecas.png. Gerado por ferramentas/gerar_imagens.py: não mexer à mão.\n## Por povo (1 a 8), %d peças seguidas: 32 casas (4 tipos x 8 direções), 8 muros, 1 torre, 8 portas, 8 distritos. Depois, os marcos.\n\nconst POR_POVO := %d\nconst MUROS := 32\nconst TORRE := 40\nconst PORTAS := 41\nconst DISTRITOS := 49\nconst MARCOS := %d\nconst OBRA := %d\nconst DOCAS := %d\nconst MIUDOS := %d\nconst AQUEDUTO := %d\n\n## x, y, largura, altura, pé x, pé y\nconst R := [\n' % (57, 57, 57 * 8, 57 * 8 + len(MARCOS) - 1, 57 * 8 + len(MARCOS), 57 * 8 + len(MARCOS) + 8, 57 * 8 + len(MARCOS) + 32))
        for i in range(len(lista)): f.write('\t[%d, %d, %d, %d, %d, %d],\n' % (*sitio[i], *feitas[i][2:]))
        f.write(']\n')
    # os navios: uma folha por tipo, 16 direções em coluna e um reino por linha
    from PIL import ImageColor
    CORES = [('1a3a62','2f6db3','8cbcec'),('5f1d1a','b53a30','ee9478'),('24505e','4f97ab','c4ecf4'),('3f4a80','aeb4dc','f2f0ff'),('6b4519','d69c2c','ffd766'),('1c5f4c','35a274','8fe0b4'),('262a6e','4a52b8','a9b8ff'),('6a1f4c','c2487f','f6b9d8'),('0f0d14','2a2632','5a5464'),('3e3222','7a6644','d9c08c')]
    FLOR = [0x7a3658, 0xb0557c, 0xdc83a2, 0xf4b0c2, 0xffe0e4]
    exe = compilar('navios', t); import numpy as np
    for n in ('barca', 'dracar', 'gale', 'nau', 'brulote'):
        folha = Image.new('RGBA', (16 * 112, 10 * 112))
        for d in range(16):
            a = os.path.join(t, 'n'); subprocess.run([exe, n, str(d), a, a + 'l'], check=True); im = np.array(pam(a))[8:120, 4:116]
            rgb = im[:, :, 0].astype(int) << 16 | im[:, :, 1].astype(int) << 8 | im[:, :, 2]
            for r, (e, c, cl) in enumerate(CORES):
                e, c, cl = [np.array(ImageColor.getrgb('#' + v)) for v in (e, c, cl)]; tons = [e * .8, e * .45 + c * .55, c, c * .45 + cl * .55, cl]; o = im.copy()
                for k, f in enumerate(FLOR): o[rgb == f, :3] = np.clip(tons[k], 0, 255)
                folha.paste(Image.fromarray(o), (d * 112, r * 112))
        folha.save(os.path.join(fora, 'navio_%s.png' % n))
    exe = compilar('serras', t)
    nomes = ['serra_%d' % i for i in range(12)]
    subprocess.run([exe] + [os.path.join(t, n) for n in nomes], check=True)
    for n in nomes:
        gravar_png(t, n)
FORMAS = [((133, 159), (125, 85)), ((103, 127), (95, 65)), ((158, 173), (150, 95)), ((73, 98), (65, 50)), ((158, 181), (150, 95)), ((103, 123), (95, 65))]
for i, (pe, raio) in enumerate(FORMAS + [FORMAS[2], FORMAS[0], FORMAS[3]] * 2):
    modelos['serra_%d' % i] = [pe[0], pe[1], 0, 0, raio[0], raio[1]]

# o jogo precisa de saber onde cada imagem assenta e quanto chão ocupa
with open(os.path.join(aqui, '..', 'scripts', 'regras', 'modelos.gd'), 'w') as f:
    f.write('class_name Modelos\nextends RefCounted\n## Onde assenta cada imagem do mapa ("pe", em pixels) e o chão que ocupa ("meio" e "raio", em passos, a contar do pé).\n## Gerado por ferramentas/gerar_imagens.py: não mexer à mão.\n\nconst M := {\n')
    for n, m in modelos.items():
        v = [float(x) for x in m[:6]]
        f.write('\t"%s": {"pe": Vector2(%g, %g), "meio": Vector2(%g, %g), "raio": Vector2(%g, %g), "luzes": %s},\n' % (n, *v, 'true' if 'luzes' in m else 'false'))
    f.write('}\n')
