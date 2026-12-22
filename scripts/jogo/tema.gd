class_name Tema
extends RefCounted
## Cores, letras e o aspeto dos painéis e botões. Os painéis são pergaminho com tinta escura;
## o que se escreve por cima do campo usa as cores vivas (LUZ, BOM_VIVO...), com contorno escuro.

const NOITE := Color("0f151b")
const PAINEL := Color(0.059, 0.082, 0.106, 0.92)
const PAINEL_2 := Color(0.118, 0.153, 0.188, 0.95)
const ARESTA := Color(0.937, 0.902, 0.816, 0.17)
# tinta (texto sobre pergaminho)
const OSSO := Color("2e2116")
const CLARO := Color("4a3829")
const CINZA := Color("7d6650")
const OURO_TINTA := Color("8a5a12")
const AZUL_TINTA := Color("1f4f8a")
const CARMIM_TINTA := Color("8f2a1f")
# luz (texto por cima do campo)
const LUZ := Color("efe6d0")
const BOM_VIVO := Color("8fd07a")
const AVISO_VIVO := Color("e8c15a")
const MAU_VIVO := Color("ef6f5b")
# pergaminho
const PAPEL := Color("e8d5a6")
const PAPEL_ESCURO := Color("c9ac76")
const PAPEL_ORLA := Color("5b3d22")
const OURO := Color("e2b04a")
const TINTA_OURO := Color("1a1408")
const AZUL := Color("3f7fc6")
const AZUL_FUNDO := Color("1d4372")
const AZUL_CLARO := Color("9cc6f2")
const CARMIM := Color("c9483c")
const CARMIM_FUNDO := Color("6a231d")
const CARMIM_CLARO := Color("f3a08f")
const BOM := Color("3d7a2a")
const AVISO := Color("a8741a")
const MAU := Color("a8321f")
const CONTORNO := Color("10141a")

## Cores de cada hoste no campo: 0 = Aldermar (jogador), 1 = Korvath.
## Que reino é cada lado da batalha em curso (0 = tu).
static var lados := [0, 1]


static func equipa(lado: int) -> Dictionary:
	return EQUIPAS[lados[lado]]


const EQUIPAS := [
	{"cor": Color("2f6db3"), "clara": Color("8cbcec"), "escura": Color("1a3a62"), "orla": Color("e7bd5a")},
	{"cor": Color("b53a30"), "clara": Color("ee9478"), "escura": Color("5f1d1a"), "orla": Color("f0e3c8")},
	{"cor": Color("4f97ab"), "clara": Color("c4ecf4"), "escura": Color("24505e"), "orla": Color("efe4c8")},
	{"cor": Color("aeb4dc"), "clara": Color("f2f0ff"), "escura": Color("3f4a80"), "orla": Color("e7bd5a")},
	{"cor": Color("d69c2c"), "clara": Color("ffd766"), "escura": Color("6b4519"), "orla": Color("2f6d9a")},
	{"cor": Color("35a274"), "clara": Color("8fe0b4"), "escura": Color("1c5f4c"), "orla": Color("e7bd5a")},
	{"cor": Color("4a52b8"), "clara": Color("a9b8ff"), "escura": Color("262a6e"), "orla": Color("f0e3c8")},
	{"cor": Color("c2487f"), "clara": Color("f6b9d8"), "escura": Color("6a1f4c"), "orla": Color("e7bd5a")},
	{"cor": Color("4a4450"), "clara": Color("d8d2c0"), "escura": Color("1b1820"), "orla": Color("d8d2c0")},
	{"cor": Color("7a6644"), "clara": Color("d9c08c"), "escura": Color("3e3222"), "orla": Color("a89468")},
]

static var texto: Font
static var texto_medio: Font
static var texto_forte: Font
static var texto_extra: Font
static var titulo: Font
static var titulo_forte: Font
static var titulo_mapa: Font
static var pixel: Font                  ## letra gótica em pixel (Ecos Gotica): títulos, cabeçalhos e botões
static var _feito := false


static func preparar() -> void:
	if _feito:
		return
	_feito = true
	texto = _fonte("res://fontes/AlegreyaSans-Regular.ttf")
	texto_medio = _fonte("res://fontes/AlegreyaSans-Medium.ttf")
	texto_forte = _fonte("res://fontes/AlegreyaSans-Bold.ttf")
	texto_extra = _fonte("res://fontes/AlegreyaSans-ExtraBold.ttf")
	var gotica := _fonte("res://fontes/GrenzeGotisch.ttf")
	titulo = _peso(gotica, 700, 0)
	titulo_forte = _peso(gotica, 900, 0)
	titulo_mapa = _peso(gotica, 500, 2)
	var molde := _fazer_moldura(44, 7)
	_molde_grande = _textura(molde, 3)
	_molde_fino = _textura(molde, 2)
	pixel = _fonte("res://fontes/EcosGotica.ttf")
	if pixel is FontFile:
		(pixel as FontFile).fallbacks = [gotica]


static func _fonte(caminho: String) -> Font:
	if ResourceLoader.exists(caminho):
		var r: Resource = load(caminho)
		if r is Font:
			return r
	var f := FontFile.new()
	if f.load_dynamic_font(caminho) == OK:
		return f
	return ThemeDB.fallback_font


## A Grenze Gotisch é uma letra de peso variável: isto escolhe o peso (500 normal, 700 negro, 900 muito negro).
static func _peso(base: Font, peso: int, espaco: int) -> Font:
	var v := FontVariation.new()
	v.base_font = base
	var ts := TextServerManager.get_primary_interface()
	if ts != null:
		v.variation_opentype = {ts.name_to_tag("wght"): peso}
	v.spacing_glyph = espaco
	return v


static var _molde_grande: ImageTexture
static var _molde_fino: ImageTexture
static var _botoes := {}


static func _pintar(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


## Grão de madeira: riscas ao comprido com nós, escuras e claras.
static func _madeira(r: RandomNumberGenerator, ruido: FastNoiseLite, x: int, y: int, deitada: bool, base: Color) -> Color:
	var u := float(y) if deitada else float(x)
	var v := float(x) if deitada else float(y)
	var veio := ruido.get_noise_2d(v * 0.35, u * 2.2) * 0.5 + 0.5
	var c := base
	if veio > 0.68:
		c = base.darkened(0.25)
	elif veio < 0.3:
		c = base.lightened(0.12)
	if r.randf() < 0.03:
		c = c.darkened(0.15)
	return c


## Uma moldura de madeira escura com cantoneiras de ferro e rebites, e pergaminho velho por dentro.
## Desenhada em pixels grandes (cada pixel de arte fica com "escala" pixels de ecrã) e esticada aos bocados.
static func _fazer_moldura(n: int, semente: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.08
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var preto := Color("140e0a")
	var pau := Color("4a3324")
	var ouro := Color("a07a3a")
	var papel_c := Color("ddcdab")
	var papel_e := Color("c4ad84")
	var largura := 5
	for y in n:
		for x in n:
			var d := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
			var c: Color
			if d == 0:
				c = preto
			elif d <= largura:
				var deitada := mini(y, n - 1 - y) < mini(x, n - 1 - x)
				c = _madeira(r, ruido, x, y, deitada, pau)
				if d == 1 and (x < n / 2 or y < n / 2) and mini(x, y) == 1:
					c = c.lightened(0.18)
				if d == largura:
					c = c.darkened(0.35)
			elif d == largura + 1:
				c = preto.lightened(0.05)
			elif d == largura + 2:
				c = ouro
			else:
				# o meio repete-se ao esticar, por isso é quase liso: só uns pontinhos; a sombra fica junto à moldura
				var junto := 1.0 - clampf(float(d - largura - 3) / 3.0, 0.0, 1.0)
				c = papel_c
				if junto > 0.6:
					c = papel_e
				elif junto > 0.0:
					c = papel_c.lerp(papel_e, 0.5)
				if r.randf() < 0.025:
					c = c.darkened(0.06)
			im.set_pixel(x, y, c)
	# cantoneiras de ferro com rebites
	var ferro := Color("6f7277")
	var ferro_c := Color("a8acb0")
	var ferro_e := Color("34363b")
	for canto in 4:
		var sx := 1 if canto % 2 == 0 else -1
		var sy := 1 if canto < 2 else -1
		var ox := 0 if sx == 1 else n - 1
		var oy := 0 if sy == 1 else n - 1
		for a in 10:
			for b in 4:
				for troca in 2:
					var px := a if troca == 0 else b
					var py := b if troca == 0 else a
					var c2 := ferro
					if b == 0 or (troca == 0 and a == 0) or (troca == 1 and a == 0):
						c2 = ferro_c
					if b == 3 or a == 9:
						c2 = ferro_e
					_pintar(im, ox + sx * (px + 1), oy + sy * (py + 1), c2)
		for rb: Vector2i in [Vector2i(7, 2), Vector2i(2, 7), Vector2i(2, 2)]:
			_pintar(im, ox + sx * rb.x, oy + sy * rb.y, ferro_c.lightened(0.2))
			_pintar(im, ox + sx * (rb.x + 1), oy + sy * (rb.y + 1), ferro_e)
	return im


## Placa de madeira para botões: "estado" = normal, hover, escolhido, desligado, principal.
static func _fazer_placa(estado: String) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var ruido := FastNoiseLite.new()
	ruido.seed = 31
	ruido.frequency = 0.09
	var w := 24
	var h := 14
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var pau := Color("4a3324")
	if estado == "hover":
		pau = Color("5c4130")
	elif estado == "escolhido":
		pau = Color("6a4626")
	elif estado == "principal":
		pau = Color("7a2a1e")
	elif estado == "desligado":
		pau = Color("4a4038")
	var ouro := Color("d9a441")
	for y in h:
		for x in w:
			var d := mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
			var c := pau
			if y == 4 or y == 9:
				c = pau.darkened(0.18)
			elif y == 6:
				c = pau.lightened(0.07)
			if d == 0:
				c = Color("140e0a")
			elif y == 1:
				c = c.lightened(0.2)
			elif y == h - 2:
				c = c.darkened(0.35)
			if d == 1 and (estado == "escolhido" or estado == "principal"):
				c = ouro if y != h - 2 else ouro.darkened(0.3)
			im.set_pixel(x, y, c)
	# rebites nos cantos
	for p: Vector2i in [Vector2i(2, 3), Vector2i(w - 3, 3), Vector2i(2, h - 4), Vector2i(w - 3, h - 4)]:
		im.set_pixel(p.x, p.y, Color("b9a07a") if estado != "desligado" else Color("7a7068"))
		im.set_pixel(p.x, p.y + 1, Color("2a1e14"))
	if estado == "desligado":
		for y in h:
			for x in w:
				var c3 := im.get_pixel(x, y)
				im.set_pixel(x, y, Color(c3, c3.a * 0.6))
	return im


static func _textura(im: Image, escala: int) -> ImageTexture:
	var c := im.duplicate() as Image
	c.resize(im.get_width() * escala, im.get_height() * escala, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(c)


## Painel: moldura de madeira e ferro com pergaminho dentro. "fino" para barras (moldura mais pequena).
static func papel(margem_x: float = 16.0, margem_y: float = 12.0, fino: bool = false) -> StyleBoxTexture:
	preparar()
	var s := StyleBoxTexture.new()
	s.texture = _molde_fino if fino else _molde_grande
	var m := 22.0 if fino else 33.0
	s.set_texture_margin_all(m)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var borda := 16.0 if fino else 24.0
	s.content_margin_left = margem_x + borda
	s.content_margin_right = margem_x + borda
	s.content_margin_top = margem_y + borda - 4.0
	s.content_margin_bottom = margem_y + borda - 4.0
	return s


## Botão de madeira. "estado": normal, hover, escolhido, desligado, principal.
static func placa(estado: String, margem_x: float = 14.0, margem_y: float = 7.0) -> StyleBoxTexture:
	preparar()
	if not _botoes.has(estado):
		_botoes[estado] = _textura(_fazer_placa(estado), 2)
	var s := StyleBoxTexture.new()
	s.texture = _botoes[estado]
	s.set_texture_margin_all(10.0)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = margem_x
	s.content_margin_right = margem_x
	s.content_margin_top = margem_y
	s.content_margin_bottom = margem_y + 2.0
	return s


## Mantido por compatibilidade: botões passam a ser placas de madeira.
static func botao(fundo: Color, borda: Color, margem_x: float = 12.0, margem_y: float = 6.0) -> StyleBoxTexture:
	var estado := "normal"
	if borda == Color("8f2a1f"):
		estado = "escolhido"
	return placa(estado, margem_x, margem_y)


static func caixa(fundo: Color, borda: Color, raio: int = 5, margem_x: float = 12.0, margem_y: float = 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(1)
	s.set_corner_radius_all(raio)
	s.content_margin_left = margem_x
	s.content_margin_right = margem_x
	s.content_margin_top = margem_y
	s.content_margin_bottom = margem_y
	s.anti_aliasing = true
	return s


static func criar_tema() -> Theme:
	preparar()
	var t := Theme.new()
	t.default_font = texto
	t.default_font_size = 15

	t.set_color("font_color", "Label", OSSO)
	t.set_constant("line_spacing", "Label", 2)

	t.set_stylebox("panel", "PanelContainer", papel())
	t.set_stylebox("panel", "Panel", papel())
	t.set_stylebox("panel", "TooltipPanel", papel(8.0, 4.0))
	t.set_color("font_color", "TooltipLabel", OSSO)

	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.border_color = OURO
	foco.set_border_width_all(2)
	foco.set_corner_radius_all(5)
	foco.set_expand_margin_all(2.0)
	t.set_stylebox("normal", "Button", placa("normal", 9.0, 5.0))
	t.set_stylebox("hover", "Button", placa("hover", 9.0, 5.0))
	t.set_stylebox("pressed", "Button", placa("escolhido", 9.0, 5.0))
	t.set_stylebox("hover_pressed", "Button", placa("escolhido", 9.0, 5.0))
	t.set_stylebox("disabled", "Button", placa("desligado", 9.0, 5.0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", pixel)
	t.set_font_size("font_size", "Button", 20)
	t.set_color("font_color", "Button", Color("ead7a4"))
	t.set_color("font_hover_color", "Button", Color("fff0c8"))
	t.set_color("font_focus_color", "Button", Color("ead7a4"))
	t.set_color("font_pressed_color", "Button", Color("ffd77a"))
	t.set_color("font_hover_pressed_color", "Button", Color("ffe39a"))
	t.set_color("font_disabled_color", "Button", Color("9a8a76"))

	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 5)
	t.set_constant("v_separation", "HFlowContainer", 5)
	t.set_constant("h_separation", "GridContainer", 14)
	t.set_constant("v_separation", "GridContainer", 5)

	t.set_font("normal_font", "RichTextLabel", texto)
	t.set_font("bold_font", "RichTextLabel", texto_extra)
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)
	t.set_color("default_color", "RichTextLabel", OSSO)

	var barra := StyleBoxFlat.new()
	barra.bg_color = Color(OSSO, 0.25)
	barra.set_corner_radius_all(3)
	barra.content_margin_left = 3.0
	barra.content_margin_right = 3.0
	t.set_stylebox("grabber", "VScrollBar", barra)
	t.set_stylebox("grabber_highlight", "VScrollBar", barra)
	t.set_stylebox("grabber_pressed", "VScrollBar", barra)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t


## Cor de uma barra consoante o valor: verde, âmbar ou vermelho.
static func tom_vivo(v: float, bom: float, aviso: float) -> Color:
	if v >= bom:
		return BOM_VIVO
	if v >= aviso:
		return AVISO_VIVO
	return MAU_VIVO


static func tom(v: float, bom: float, aviso: float) -> Color:
	if v >= bom:
		return BOM
	if v >= aviso:
		return AVISO
	return MAU
