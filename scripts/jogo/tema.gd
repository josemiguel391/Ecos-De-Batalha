class_name Tema
extends RefCounted
## Cores, letras e o aspeto dos painéis e botões. Os painéis são escuros, com um fio de ouro e letra clara;
## o que se escreve por cima do campo usa as cores vivas (LUZ, BOM_VIVO...), com contorno escuro.

const NOITE := Color("0f151b")
const PAINEL := Color(0.059, 0.082, 0.106, 0.92)
const PAINEL_2 := Color(0.118, 0.153, 0.188, 0.95)
const ARESTA := Color(0.937, 0.902, 0.816, 0.17)
# texto sobre os painéis escuros
const OSSO := Color("f3ead6")
const CLARO := Color("d2c8b4")
const CINZA := Color("98917f")
const OURO_TINTA := Color("e9c06a")
const AZUL_TINTA := Color("8fc1f0")
const CARMIM_TINTA := Color("f28a75")
# luz (texto por cima do campo)
const LUZ := Color("efe6d0")
const BOM_VIVO := Color("8fd07a")
const AVISO_VIVO := Color("e8c15a")
const MAU_VIVO := Color("ef6f5b")
# pergaminho
const PAPEL := Color("1a212a")
const PAPEL_ESCURO := Color("232d38")
const PAPEL_ORLA := Color("8a6c3c")
const OURO := Color("e2b04a")
const TINTA_OURO := Color("1a1408")
const AZUL := Color("3f7fc6")
const AZUL_FUNDO := Color("1d4372")
const AZUL_CLARO := Color("9cc6f2")
const CARMIM := Color("c9483c")
const CARMIM_FUNDO := Color("6a231d")
const CARMIM_CLARO := Color("f3a08f")
const BOM := Color("7fc56c")
const AVISO := Color("e0ad4c")
const MAU := Color("e5705a")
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
static var pixel: Font                  ## Cinzel: títulos e cabeçalhos
static var letra_botao: Font            ## Marcellus: botões e separadores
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
	_molde_grande = ImageTexture.create_from_image(_fazer_moldura(96, 13, true))
	_molde_fino = ImageTexture.create_from_image(_fazer_moldura(64, 8, false))
	pixel = _fonte("res://fontes/Cinzel-Bold.ttf")
	letra_botao = _fonte("res://fontes/Marcellus-Regular.ttf")
	for f: Font in [pixel, letra_botao]:
		if f is FontFile:
			(f as FontFile).fallbacks = [texto_forte]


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


## Um painel escuro com o canto cortado, um fio de ouro e um losango em cada canto. Desenhado com bordas suaves.
static func _fazer_moldura(n: int, corte: int, rico: bool) -> Image:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ouro := Color("b08a4c")
	for y in n:
		for x in n:
			var dx := mini(x, n - 1 - x) + 0.5
			var dy := mini(y, n - 1 - y) + 0.5
			var d := minf(minf(dx, dy), (dx + dy - corte) * 0.7071)
			var k := float(y) / n
			var c := Color("202833").lerp(Color("131920"), k)
			c.a = clampf(d + 0.5, 0.0, 1.0) * 0.965
			if d < 2.0:
				c = Color(Color("0a0d11"), c.a)
			var fio := clampf(1.0 - absf(d - 3.0) / 0.95, 0.0, 1.0)
			c = Color(c.lerp(ouro.lightened(0.25 * (1.0 - k)), fio * 0.92), c.a)
			if rico:
				var fio2 := clampf(1.0 - absf(d - 7.5) / 0.7, 0.0, 1.0)
				c = Color(c.lerp(ouro, fio2 * 0.30), c.a)
				var lo := absf(dx - 11.0) + absf(dy - 11.0)
				if lo < 5.2:
					c = Color(c.lerp(Color("e6c27a") if lo < 3.0 else Color("131920"), clampf(5.2 - lo, 0.0, 1.0)), c.a)
			im.set_pixel(x, y, c)
	return im


## Painel: "fino" para barras e etiquetas.
static func papel(margem_x: float = 16.0, margem_y: float = 12.0, fino: bool = false) -> StyleBoxTexture:
	preparar()
	var s := StyleBoxTexture.new()
	s.texture = _molde_fino if fino else _molde_grande
	s.set_texture_margin_all(14.0 if fino else 24.0)
	var borda := 8.0 if fino else 16.0
	s.content_margin_left = margem_x + borda
	s.content_margin_right = margem_x + borda
	s.content_margin_top = margem_y + borda - 2.0
	s.content_margin_bottom = margem_y + borda - 2.0
	return s


const PLACAS := {
	"normal": [Color("2b3643"), Color("50606f")], "hover": [Color("384757"), Color("d9b066")], "escolhido": [Color("6a5220"), Color("f0cd84")],
	"desligado": [Color(0.13, 0.16, 0.19, 0.6), Color(0.3, 0.35, 0.4, 0.4)], "principal": [Color("8c3326"), Color("eabf73")],
}


## Fundo de botão. "estado": normal, hover, escolhido, desligado, principal.
static func placa(estado: String, margem_x: float = 14.0, margem_y: float = 7.0) -> StyleBoxFlat:
	preparar()
	var c: Array = PLACAS[estado]
	var s := caixa(c[0], c[1], 5, margem_x, margem_y)
	s.shadow_color = Color(0, 0, 0, 0.25 if estado != "desligado" else 0.0)
	s.shadow_size = 2
	s.shadow_offset = Vector2(0, 1)
	return s


static func botao(_fundo: Color, borda: Color, margem_x: float = 12.0, margem_y: float = 6.0) -> StyleBoxFlat:
	return placa("escolhido" if borda == Color("8f2a1f") else "normal", margem_x, margem_y)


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
	t.set_font("font", "Button", letra_botao)
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", Color("ece2cc"))
	t.set_color("font_hover_color", "Button", Color("fff0c8"))
	t.set_color("font_focus_color", "Button", Color("ece2cc"))
	t.set_color("font_pressed_color", "Button", Color("ffd77a"))
	t.set_color("font_hover_pressed_color", "Button", Color("ffe39a"))
	t.set_color("font_disabled_color", "Button", Color("6f7680"))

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
