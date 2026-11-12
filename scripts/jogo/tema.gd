class_name Tema
extends RefCounted
## Cores, letras e o aspeto dos painéis e botões. Um só ambiente: fim de tarde, tinta escura, osso e ouro.

const NOITE := Color("0f151b")
const PAINEL := Color(0.059, 0.082, 0.106, 0.92)
const PAINEL_2 := Color(0.118, 0.153, 0.188, 0.95)
const ARESTA := Color(0.937, 0.902, 0.816, 0.17)
const OSSO := Color("efe6d0")
const CLARO := Color("cfc6b1")
const CINZA := Color("a9a08c")
const OURO := Color("e2b04a")
const TINTA_OURO := Color("1a1408")
const AZUL := Color("3f7fc6")
const AZUL_FUNDO := Color("1d4372")
const AZUL_CLARO := Color("9cc6f2")
const CARMIM := Color("c9483c")
const CARMIM_FUNDO := Color("6a231d")
const CARMIM_CLARO := Color("f3a08f")
const BOM := Color("8fd07a")
const AVISO := Color("e8c15a")
const MAU := Color("ef6f5b")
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

	t.set_stylebox("panel", "PanelContainer", caixa(PAINEL, ARESTA))
	t.set_stylebox("panel", "Panel", caixa(PAINEL, ARESTA))

	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.border_color = OURO
	foco.set_border_width_all(2)
	foco.set_corner_radius_all(5)
	foco.set_expand_margin_all(2.0)
	t.set_stylebox("normal", "Button", caixa(PAINEL_2, ARESTA, 4, 12.0, 6.0))
	t.set_stylebox("hover", "Button", caixa(PAINEL_2.lightened(0.07), Color(OSSO, 0.42), 4, 12.0, 6.0))
	t.set_stylebox("pressed", "Button", caixa(OURO, OURO, 4, 12.0, 6.0))
	t.set_stylebox("hover_pressed", "Button", caixa(OURO.lightened(0.1), OURO, 4, 12.0, 6.0))
	t.set_stylebox("disabled", "Button", caixa(Color(PAINEL_2, 0.5), ARESTA, 4, 12.0, 6.0))
	t.set_stylebox("focus", "Button", foco)
	t.set_font("font", "Button", texto_forte)
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", OSSO)
	t.set_color("font_hover_color", "Button", OSSO)
	t.set_color("font_focus_color", "Button", OSSO)
	t.set_color("font_pressed_color", "Button", TINTA_OURO)
	t.set_color("font_hover_pressed_color", "Button", TINTA_OURO)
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
static func tom(v: float, bom: float, aviso: float) -> Color:
	if v >= bom:
		return BOM
	if v >= aviso:
		return AVISO
	return MAU
