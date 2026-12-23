#!/usr/bin/env python3
"""As figuras dos brasões: imagens/brasoes.png (células de 48, 8 por linha, na ordem de Brasao.FIGURAS).
Vêm de game-icons.net (CC BY 3.0), do pacote npm @iconify-json/game-icons.   uso: python3 ferramentas/gerar_brasoes.py <icons.json>"""
import json, sys, io, os, cairosvg, numpy as np
from PIL import Image
F = "lion wolf-head raven eagle-emblem bear-head boar griffin-symbol unicorn stag-head dragon-head sea-dragon owl swan horse-head rooster bull hound octopus fleur-de-lys oak rose laurels wheat sun moon round-star crown castle broadsword crossed-swords battle-axe anchor trident drakkar scallop fire mountains templar-shield holy-grail skull-crossed-bones".split()
D = json.load(open(sys.argv[1])); T = 48; at = Image.new('RGBA', (T * 8, T * (-(-len(F) // 8))))
for i, n in enumerate(F):
    c = D['icons'][n]; w, h = c.get('width', D.get('width', 512)), c.get('height', D.get('height', 512))
    p = cairosvg.svg2png(('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" color="#fff">%s</svg>' % (w, h, c['body'])).encode(), output_width=192, output_height=192)
    a = Image.open(io.BytesIO(p)).convert('RGBA'); b = a.getbbox(); a = a.crop(b); k = T / max(a.size); a = a.resize((max(1, round(a.width * k)), max(1, round(a.height * k))), Image.LANCZOS)
    m = np.array(a); m[..., :3] = 255; at.paste(Image.fromarray(m), (i % 8 * T + (T - a.width) // 2, i // 8 * T + (T - a.height) // 2))
at.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'imagens', 'brasoes.png')); print(json.dumps(F))
