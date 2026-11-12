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
const EQUIPAS := [
	{"cor": Color("2f6db3"), "clara": Color("8cbcec"), "escura": Color("1a3a62"), "orla": Color("e7bd5a")},
	{"cor": Color("b53a30"), "clara": Color("ee9478"), "escura": Color("5f1d1a"), "orla": Color("f0e3c8")},
]

static var texto: Font
static var texto_medio: Font
static var texto_forte: Font
static var texto_extra: Font
static var titulo: Font
static var titulo_forte: Font
static var titulo_mapa: Font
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
	_papel = _fazer_papel(48, true, 7, PAPEL, PAPEL_ESCURO)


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


static var _papel: ImageTexture
static var _papel_botao: ImageTexture


## Uma folha de pergaminho em pixel art: manchas, bordas queimadas e rasgadas. Feita uma vez, esticada aos bocados.
static func _fazer_papel(lado: int, rasgado: bool, semente: int, base: Color, escura: Color) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var n := lado
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.09
	var bordo := PackedFloat32Array()
	bordo.resize(n * 4)
	for i in bordo.size():
		bordo[i] = floorf((ruido.get_noise_1d(i * 7.0) * 0.5 + 0.5) * 2.6) if rasgado else 0.0
	for y in n:
		for x in n:
			var d_esq := x - bordo[y]
			var d_dir := (n - 1 - x) - bordo[n + y]
			var d_cima := y - bordo[2 * n + x]
			var d_baixo := (n - 1 - y) - bordo[3 * n + x]
			var d := minf(minf(d_esq, d_dir), minf(d_cima, d_baixo))
			if d < 0.0:
				continue
			if d < 1.0:
				im.set_pixel(x, y, PAPEL_ORLA)
				continue
			var mancha := ruido.get_noise_2d(x * 2.0, y * 2.0) * 0.5 + 0.5
			var queimado := 1.0 - clampf((d - 1.0) / 5.0, 0.0, 1.0)
			var v := mancha * 0.45 + queimado * 0.75 + (r.randf() - 0.5) * 0.08
			var c := base
			if v > 0.72:
				c = escura.darkened(0.12)
			elif v > 0.5:
				c = escura
			elif v > 0.36:
				c = base.lerp(escura, 0.45)
			if r.randf() < 0.015:
				c = c.darkened(0.12)
			im.set_pixel(x, y, c)
	im.resize(n * 3, n * 3, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(im)


## Painel de pergaminho. "margem_x/y" é o espaço entre a borda e o conteúdo.
static func papel(margem_x: float = 16.0, margem_y: float = 12.0) -> StyleBoxTexture:
	preparar()
	var s := StyleBoxTexture.new()
	s.texture = _papel
	s.set_texture_margin_all(30.0)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = margem_x + 4.0
	s.content_margin_right = margem_x + 4.0
	s.content_margin_top = margem_y + 3.0
	s.content_margin_bottom = margem_y + 3.0
	return s


## Botão: um pedaço de pergaminho mais escuro, com borda de tinta.
static func botao(fundo: Color, borda: Color, margem_x: float = 12.0, margem_y: float = 6.0) -> StyleBoxFlat:
	var s := caixa(fundo, borda, 2, margem_x, margem_y)
	s.set_border_width_all(2)
	s.border_width_bottom = 3
	s.anti_aliasing = false
	return s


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
	t.set_stylebox("normal", "Button", botao(Color("dcc28c"), Color("7a5634")))
	t.set_stylebox("hover", "Button", botao(Color("eedaa6"), Color("4a3020")))
	t.set_stylebox("pressed", "Button", botao(Color("8f2a1f"), Color("4a120c")))
	t.set_stylebox("hover_pressed", "Button", botao(Color("a6362a"), Color("4a120c")))
	t.set_stylebox("disabled", "Button", botao(Color("d8c49a", 0.55), Color("7a5634", 0.4)))
	t.set_stylebox("focus", "Button", foco)
	t.set_font("font", "Button", texto_forte)
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", OSSO)
	t.set_color("font_hover_color", "Button", OSSO)
	t.set_color("font_focus_color", "Button", OSSO)
	t.set_color("font_pressed_color", "Button", Color("fbeccb"))
	t.set_color("font_hover_pressed_color", "Button", Color("fbeccb"))
	t.set_color("font_disabled_color", "Button", CINZA)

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
