class_name Brasao
## O estandarte do jogador: como se divide o pano, as cores e a figura. Pinta-se ponto a ponto, para caber numa
## bandeira de 12 pontos ou num escudo de 200.

const DIVISOES := ["pleno", "partido", "cortado", "esquartelado", "faixa", "pala", "banda", "asna", "xadrez", "bordadura"]
## A ordem é a de imagens/brasoes.png (ferramentas/gerar_brasoes.py).
const FIGURAS := ["lion", "wolf-head", "raven", "eagle-emblem", "bear-head", "boar", "griffin-symbol", "unicorn", "stag-head", "dragon-head", "sea-dragon", "owl", "swan", "horse-head", "rooster", "bull", "hound", "octopus", "fleur-de-lys", "oak", "rose", "laurels", "wheat", "sun", "moon", "round-star", "crown", "castle", "broadsword", "crossed-swords", "battle-axe", "anchor", "trident", "drakkar", "scallop", "fire", "mountains", "templar-shield", "holy-grail", "skull-crossed-bones"]
const NOMES_DIV := {"pleno": "Liso", "partido": "Partido", "cortado": "Cortado", "esquartelado": "Quartéis", "faixa": "Faixa", "pala": "Pala", "banda": "Banda", "asna": "Asna", "xadrez": "Xadrez", "bordadura": "Bordadura"}
## As armas de cada reino, por ordem de Mundo.REINOS (a primeira é a da companhia, enquanto não a mudares).
const REINOS := [
	{"div": "faixa", "c1": 0, "c2": 1, "fig": "round-star", "c3": 7},
	{"div": "bordadura", "c1": 2, "c2": 10, "fig": "wolf-head", "c3": 8},
	{"div": "partido", "c1": 13, "c2": 1, "fig": "raven", "c3": 8},
	{"div": "banda", "c1": 8, "c2": 11, "fig": "sun", "c3": 6},
	{"div": "bordadura", "c1": 6, "c2": 2, "fig": "sea-dragon", "c3": 3},
	{"div": "cortado", "c1": 4, "c2": 5, "fig": "swan", "c3": 8},
	{"div": "esquartelado", "c1": 1, "c2": 11, "fig": "lion", "c3": 7},
	{"div": "pala", "c1": 14, "c2": 8, "fig": "anchor", "c3": 3},
	{"div": "pleno", "c1": 10, "c2": 9, "fig": "skull-crossed-bones", "c3": 8},
	{"div": "xadrez", "c1": 15, "c2": 10, "fig": "", "c3": 6},
]
const CORES := ["2f6db3", "163a7a", "a8242a", "5f1420", "2b7a4c", "123f2c", "c99532", "f0d060", "efe6d0", "9aa4b4", "232028", "5b3a8a", "c8541a", "2290a0", "b8547a", "6b4524"]


static func inicial() -> Dictionary:
	return (REINOS[0] as Dictionary).duplicate()


static func de(m: Mundo) -> Dictionary:
	return m.gloria.get("brasao", inicial()) if m != null else inicial()


## As armas de quem é deste reino, nesta campanha.
static func do_reino(m: Mundo, reino: int) -> Dictionary:
	return de(m) if reino == 0 else REINOS[clampi(reino, 0, REINOS.size() - 1)]


static var _fig: Image
static func figura(nome: String) -> Image:
	var k := FIGURAS.find(nome)
	if k < 0:
		return null
	if _fig == null:
		_fig = (load("res://imagens/brasoes.png") as Texture2D).get_image()
		if _fig.is_compressed():
			_fig.decompress()
		_fig.convert(Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	return _fig.get_region(Rect2i(k % 8 * 48, k / 8 * 48, 48, 48))


static func ao_calhas(r: RandomNumberGenerator) -> Dictionary:
	var a := r.randi() % CORES.size()
	var b := (a + r.randi_range(1, CORES.size() - 1)) % CORES.size()
	var c := a
	# a figura tem de se ver em cima das duas cores
	for _v in 30:
		c = r.randi() % CORES.size()
		if absf(cor(c).get_luminance() - cor(a).get_luminance()) > 0.3 and absf(cor(c).get_luminance() - cor(b).get_luminance()) > 0.15:
			break
	return {"div": DIVISOES[r.randi() % DIVISOES.size()], "c1": a, "c2": b, "c3": c, "fig": FIGURAS[r.randi() % FIGURAS.size()]}


static func cor(k: int) -> Color:
	return Color(String(CORES[clampi(k, 0, CORES.size() - 1)]))


static func _campo(div: String, u: float, v: float) -> bool:
	match div:
		"partido": return u > 0.5
		"cortado": return v > 0.5
		"esquartelado": return (u > 0.5) != (v > 0.5)
		"faixa": return absf(v - 0.5) < 0.17
		"pala": return absf(u - 0.5) < 0.17
		"banda": return absf(u - v) < 0.2
		"asna": return absf(v - 0.36 - absf(u - 0.5) * 0.9) < 0.12
		"xadrez": return (int(u * 4.0) + int(v * 4.0)) % 2 == 1
		"bordadura": return u < 0.13 or u > 0.87 or v < 0.11 or v > 0.89
	return false


## forma: "pano" (bandeira) ou "escudo".
static func imagem(b: Dictionary, w: int, h: int, forma: String = "pano") -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c1 := cor(int(b["c1"]))
	var c2 := cor(int(b["c2"]))
	var c3 := cor(int(b["c3"]))
	var fig := figura(String(b["fig"]))
	var lado := roundi(minf(w, h) * (0.62 if forma == "escudo" else 0.84))
	if fig != null and lado >= 5:
		fig.resize(lado, lado, Image.INTERPOLATE_LANCZOS if lado > 20 else Image.INTERPOLATE_BILINEAR)
	else:
		fig = null
	var fx := (w - lado) / 2.0
	var fy := (h - lado) * (0.42 if forma == "escudo" else 0.5)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w
			var v := (y + 0.5) / h
			if forma == "escudo" and not dentro(u, v):
				continue
			var c := c2 if _campo(String(b["div"]), u, v) else c1
			# a luz vem da esquerda e o pano faz ondas
			var luz := 1.08 - u * 0.2 + (0.07 * sin(u * 13.0 + v * 2.0) if forma == "pano" else 0.10 * (1.0 - v))
			if fig != null:
				var px := int(x - fx)
				var py := int(y - fy)
				if px >= 0 and py >= 0 and px < lado and py < lado:
					var a := fig.get_pixel(px, py).a
					c = c.lerp(c3, clampf(a * 1.25, 0.0, 1.0))
			im.set_pixel(x, y, Color(minf(1.0, c.r * luz), minf(1.0, c.g * luz), minf(1.0, c.b * luz), 1.0))
	return im


static func dentro(u: float, v: float) -> bool:
	if v < 0.45:
		return u > 0.02 and u < 0.98 and v > 0.01
	var larg := 0.48 * sqrt(maxf(0.0, 1.0 - pow((v - 0.45) / 0.55, 2.0)))
	return absf(u - 0.5) < larg


static var _guardadas := {}
static func textura(b: Dictionary, w: int, h: int, forma: String = "pano") -> ImageTexture:
	var ch := "%s_%d_%d_%s" % [str(b), w, h, forma]
	if not _guardadas.has(ch):
		if _guardadas.size() > 60:
			_guardadas.clear()
		_guardadas[ch] = ImageTexture.create_from_image(imagem(b, w, h, forma))
	return _guardadas[ch]


## Uma bandeira ao vento, com contorno: serve o mapa e o campo de batalha. "fase" é o quadro da onda.
static func bandeira(b: Dictionary, w: int, h: int, fase: int, franja: bool = false) -> Image:
	var pano := imagem(b, w, h)
	var im := Image.create(w + 2, h + 5, false, Image.FORMAT_RGBA8)
	for x in w:
		var on := roundi(sin(x * 0.55 - fase * PI) * minf(1.4, x * 0.16))
		var fim := h - (2 if x >= w - 2 else 0) if fase == 0 else h - (1 if x >= w - 1 else 0)
		for y in fim:
			var c := pano.get_pixel(x, y)
			var luz := 1.0 + 0.13 * cos(x * 0.55 - fase * PI)
			if franja and (y == 0 or y == fim - 1 or x == w - 1):
				c = Color("e2b04a")
			im.set_pixel(x + 1, y + 2 + on, Color(minf(1.0, c.r * luz), minf(1.0, c.g * luz), minf(1.0, c.b * luz)))
	var fora := Color(0.075, 0.086, 0.13, 0.95)
	var cop := im.duplicate()
	for y2 in im.get_height():
		for x2 in im.get_width():
			if cop.get_pixel(x2, y2).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x2, y2) + d
				if q.x >= 0 and q.y >= 0 and q.x < im.get_width() and q.y < im.get_height() and cop.get_pixelv(q).a > 0.0:
					im.set_pixel(x2, y2, fora)
					break
	return im


static func tex_bandeira(b: Dictionary, w: int, h: int, fase: int) -> ImageTexture:
	var ch := "b%s_%d_%d_%d" % [str(b), w, h, fase]
	if not _guardadas.has(ch):
		_guardadas[ch] = ImageTexture.create_from_image(bandeira(b, w, h, fase))
	return _guardadas[ch]


## O azul com que se pintou a companhia, trocado pela primeira cor do estandarte (o mesmo que faz nitido.gdshader).
static func trocar(c: Color, nova: Color) -> Color:
	var v := maxf(c.r, maxf(c.g, c.b))
	var mi := minf(c.r, minf(c.g, c.b))
	if v < 0.25 or (v - mi) / v < 0.30 or c.b < v or c.g < c.r:
		return c
	var s := (v - mi) / v
	var k := minf(1.0, v / 0.70)
	var o := Color(nova.r * k, nova.g * k, nova.b * k)
	return Color(o.lerp(Color(1, 0.98, 0.94), clampf((0.72 - s) * 1.1, 0.0, 0.5)), c.a)


static func vestir(im: Image, b: Dictionary) -> void:
	if int(b["c1"]) == 0:
		return
	var nova := cor(int(b["c1"]))
	var pts := im.get_data().to_int32_array()
	var d := {0: 0}
	for i in pts.size():
		var p := pts[i]
		if p == 0:
			continue
		if not d.has(p):
			var t := trocar(Color8(p & 255, (p >> 8) & 255, (p >> 16) & 255, (p >> 24) & 255), nova)
			d[p] = t.r8 | (t.g8 << 8) | (t.b8 << 16) | (t.a8 << 24)
		pts[i] = d[p]
	im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, pts.to_byte_array())
