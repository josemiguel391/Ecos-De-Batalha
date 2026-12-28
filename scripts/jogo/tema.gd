class_name Tema
extends RefCounted
## Cores, letras e o aspeto dos painéis e botões.
## O que se escreve por cima do campo usa as cores vivas (LUZ, BOM_VIVO...), com contorno escuro.
##
## Três estilos, e cada janela veste um:
##   "cronica": o livro do Gil. O mapa, a companhia e tudo o que se escreve.
##   "vitral": o que fica para sempre. O saber, as leis, a glória e as grandes notícias.
##   "salao": a guerra. As batalhas, os encontros, a vitória e a derrota.
## "usar" troca as cores e as letras; quem monta uma janela chama-o primeiro. As peças são pintadas por
## ferramentas/moldes/gerar_moldes.py.

# luz (texto por cima do campo, igual em todos os estilos)
const LUZ := Color("efe6d0")
const BOM_VIVO := Color("8fd07a")
const AVISO_VIVO := Color("e8c15a")
const MAU_VIVO := Color("ef6f5b")
const AZUL_CLARO := Color("9cc6f2")
const CARMIM_CLARO := Color("f3a08f")
const CONTORNO := Color("10141a")

static var estilo := ""
# texto: título, corpo, apagado, destaque, azul e vermelho
static var OSSO: Color
static var CLARO: Color
static var CINZA: Color
static var OURO_TINTA: Color
static var AZUL_TINTA: Color
static var CARMIM_TINTA: Color
static var BOM: Color
static var AVISO: Color
static var MAU: Color
# cores cheias, para barras e ícones
static var OURO: Color
static var AZUL: Color
static var CARMIM: Color
static var VERDE: Color
static var POCO: Color                  ## o fundo das barras
static var RISCO: Color                 ## linhas finas
static var ACESO: Color                 ## ícone do que já tens
static var BT: Array = []               ## letra dos botões: normal, rato em cima, escolhido, desligado, principal

const ESTILOS := {
	"cronica": {"texto": ["24120e", "3f2415", "62411f", "8a3a0c", "1d468c", "9c1f1a"], "bom": ["2c6a34", "8a5608", "a8281e"], "cheias": ["c08a1e", "2b56b4", "a8242a", "2f7a48"], "poco": "2a1610", "risco": "9a6a34", "aceso": "8a3a0c",
		"bt": ["3a2012", "8e1b1b", "ffe9b8", "9a7a54", "ffe9b8"], "letras": ["Alegreya-Medium", "Alegreya-Bold", "Almendra-Bold", "Alegreya-Bold"], "tam": [1.13, 1.10, 1.16, 1.04]},
	"vitral": {"texto": ["f1ebff", "ccc9e0", "aab0cc", "ffd98a", "8fc4ff", "ff9d8c"], "bom": ["9be08a", "f0c860", "ff8a78"], "cheias": ["f0ae3c", "4a86e0", "dc4a4c", "4fae6a"], "poco": "05060b", "risco": "c99532", "aceso": "ffe9a8",
		"bt": ["f4f2ff", "ffffff", "fffbe4", "7a7f9a", "fff6ea"], "letras": ["Alegreya-Medium", "Alegreya-Bold", "Almendra-Bold", "Alegreya-Bold"], "tam": [1.13, 1.10, 1.16, 1.04]},
	"salao": {"texto": ["f5e8cc", "dcc7a2", "c0a784", "f3c95e", "96c4f0", "f49a80"], "bom": ["9ad47c", "eab850", "f0806a"], "cheias": ["e2ab3c", "4a80d8", "c8402f", "5fa64e"], "poco": "0a0506", "risco": "8a6a3a", "aceso": "ffe6a0",
		"bt": ["ece2ca", "fff4d8", "2a1605", "7f8893", "fff0cc"], "letras": ["Alegreya-Medium", "Alegreya-Bold", "Texturina-Bold", "Alegreya-Bold"], "tam": [1.13, 1.10, 0.94, 1.04]},
}


static func usar(e: String) -> void:
	if e == estilo or e == "":
		return
	preparar()
	estilo = e
	var d: Dictionary = _lido[e]
	OSSO = d["t"][0]
	CLARO = d["t"][1]
	CINZA = d["t"][2]
	OURO_TINTA = d["t"][3]
	AZUL_TINTA = d["t"][4]
	CARMIM_TINTA = d["t"][5]
	BOM = d["b"][0]
	AVISO = d["b"][1]
	MAU = d["b"][2]
	OURO = d["c"][0]
	AZUL = d["c"][1]
	CARMIM = d["c"][2]
	VERDE = d["c"][3]
	POCO = d["poco"]
	RISCO = d["risco"]
	ACESO = d["aceso"]
	BT = d["bt"]
	texto = d["l"][0]
	texto_medio = d["l"][0]
	texto_forte = d["l"][1]
	texto_extra = d["l"][1]
	pixel = d["l"][2]
	letra_botao = d["l"][3]


static var _lido := {}


static func _cores(l: Array) -> Array:
	return l.map(func(h: String) -> Color: return Color(h))


## O tamanho certo para uma letra, que nem todas têm o mesmo corpo.
static func corpo(tam: int, fonte: Font) -> int:
	var t: Array = ESTILOS[estilo]["tam"]
	var k := 0
	if fonte == pixel:
		k = 2
	elif fonte == texto_forte:
		k = 1
	return maxi(13, roundi(tam * float(t[k])))


static func tx(nome: String) -> Texture2D:
	if not _texs.has(nome):
		_texs[nome] = load("res://imagens/ui/%s.png" % nome)
	return _texs[nome]


static var _texs := {}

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
static var letreiro: Font               ## só para o nome do jogo e as grandes palavras de vitória e derrota
static var pixel: Font                  ## títulos e cabeçalhos
static var letra_botao: Font            ## botões e separadores
static var _feito := false


static func preparar() -> void:
	if _feito:
		return
	_feito = true
	var gotica := _fonte("res://fontes/GrenzeGotisch.ttf")
	titulo = _peso(gotica, 700, 0)
	titulo_forte = _peso(gotica, 900, 0)
	titulo_mapa = _peso(gotica, 500, 2)
	var sinais := _fonte("res://fontes/AlegreyaSans-Bold.ttf")     # para os sinais que as outras não têm
	letreiro = _fonte("res://fontes/UncialAntiqua-Regular.ttf")
	var feitas := {}
	for e: String in ESTILOS:
		var o: Dictionary = ESTILOS[e]
		var ls: Array = []
		for n: String in o["letras"]:
			if not feitas.has(n):
				var f := _fonte("res://fontes/%s.ttf" % n)
				# algarismos direitos e todos da mesma altura: nas letras antigas o 1 parece um I
				var v := FontVariation.new()
				v.base_font = f
				var ts := TextServerManager.get_primary_interface()
				if ts != null:
					v.opentype_features = {ts.name_to_tag("lnum"): 1}
				v.fallbacks = [sinais]
				feitas[n] = v
			ls.append(feitas[n])
		_lido[e] = {"t": _cores(o["texto"]), "b": _cores(o["bom"]), "c": _cores(o["cheias"]), "poco": Color(String(o["poco"])), "risco": Color(String(o["risco"])), "aceso": Color(String(o["aceso"])), "bt": _cores(o["bt"]), "l": ls}
	usar("cronica")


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


static func _molde(nome: String, margem: Array, sai: Array, dentro: Array, estica_y: bool = false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tx(nome)
	s.texture_margin_left = margem[0]
	s.texture_margin_top = margem[1]
	s.texture_margin_right = margem[2]
	s.texture_margin_bottom = margem[3]
	s.expand_margin_left = sai[0]
	s.expand_margin_top = sai[1]
	s.expand_margin_right = sai[2]
	s.expand_margin_bottom = sai[3]
	s.content_margin_left = dentro[0]
	s.content_margin_top = dentro[1]
	s.content_margin_right = dentro[2]
	s.content_margin_bottom = dentro[3]
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH if estica_y else StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s


## O fundo de uma janela. "fino" para barras e etiquetas.
static func papel(margem_x: float = 16.0, margem_y: float = 12.0, fino: bool = false) -> StyleBoxTexture:
	preparar()
	if fino:
		var b := 12.0 if estilo == "salao" else 10.0
		return _molde(estilo + "_fino", [22, 22, 22, 26], [8, 8, 8, 12], [margem_x + b, maxf(4.0, margem_y + b - 2.0), margem_x + b, maxf(4.0, margem_y + b - 2.0)])
	var g := 40.0 if estilo == "salao" else 34.0
	return _molde(estilo + "_grande", [68, 68, 68, 76], [12, 12, 12, 20], [margem_x + g, margem_y + g - 4.0, margem_x + g, margem_y + g - 4.0])


## Pergaminho pendurado num rolo de madeira.
static func rolo(margem_x: float = 14.0, margem_y: float = 4.0) -> StyleBoxTexture:
	return _molde("cronica_rolo", [40, 40, 40, 40], [8, 8, 8, 16], [margem_x + 26.0, margem_y + 23.0, margem_x + 26.0, margem_y + 13.0])


## Uma caixa dentro de uma janela. "tipo": "" normal, "sim" (já é teu), "nao" (ainda não podes), "alerta".
## O que anda por cima do jogo: um vidro escuro e discreto, para o mapa e a batalha é que se verem.
const VIDRO := Color(0.085, 0.062, 0.055, 0.80)
const V_CLARO := Color("f4e8cc")
const V_CINZA := Color("c9b894")
const V_OURO := Color("f0c662")
const V_MAU := Color("f29077")
const V_AZUL := Color("a4c8e4")


static func vidro(margem_x: float = 14.0, margem_y: float = 8.0, raio: int = 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = VIDRO
	s.border_color = Color(0.80, 0.65, 0.38, 0.42)
	s.set_border_width_all(1)
	s.set_corner_radius_all(raio)
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 7
	s.content_margin_left = margem_x
	s.content_margin_right = margem_x
	s.content_margin_top = margem_y
	s.content_margin_bottom = margem_y
	return s


static func cartao(tipo: String = "", margem_x: float = 14.0, margem_y: float = 10.0) -> StyleBoxTexture:
	return _molde("%s_cartao_%s" % [estilo, tipo if tipo != "" else "normal"], [18, 18, 18, 18], [2, 2, 2, 2], [margem_x, margem_y, margem_x, margem_y])


## Fundo de botão. "estado": normal, hover, escolhido, desligado, principal.
static func placa(estado: String, margem_x: float = 14.0, margem_y: float = 7.0) -> StyleBoxTexture:
	preparar()
	return _molde("%s_placa_%s" % [estilo, estado], [20, 16, 20, 18], [2, 2, 2, 4], [margem_x, margem_y, margem_x, margem_y], true)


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


static var _temas := {}


## O tema do Godot de cada estilo (botões, letras, etiquetas), feito uma só vez.
static func tema_de(e: String) -> Theme:
	if not _temas.has(e):
		var antes := estilo
		usar(e)
		_temas[e] = _criar_tema()
		usar(antes)
	return _temas[e]


static func _criar_tema() -> Theme:
	var t := Theme.new()
	t.default_font = texto
	t.default_font_size = 16

	t.set_color("font_color", "Label", OSSO)
	t.set_constant("line_spacing", "Label", 1)

	t.set_stylebox("panel", "PanelContainer", papel())
	t.set_stylebox("panel", "Panel", papel())
	t.set_stylebox("panel", "TooltipPanel", papel(4.0, 1.0, true))
	t.set_color("font_color", "TooltipLabel", OSSO)
	t.set_font("font", "TooltipLabel", texto)
	t.set_font_size("font_size", "TooltipLabel", 16)

	t.set_stylebox("panel", "PopupMenu", papel(4.0, 2.0, true))
	t.set_font("font", "PopupMenu", letra_botao)
	t.set_font_size("font_size", "PopupMenu", 17)
	t.set_color("font_color", "PopupMenu", OSSO)
	t.set_color("font_hover_color", "PopupMenu", CARMIM_TINTA)
	t.set_constant("v_separation", "PopupMenu", 8)
	var passa := StyleBoxFlat.new()
	passa.bg_color = Color(OURO, 0.28)
	t.set_stylebox("hover", "PopupMenu", passa)

	t.set_stylebox("normal", "Button", placa("normal", 17.0, 5.0))
	t.set_stylebox("hover", "Button", placa("hover", 17.0, 5.0))
	t.set_stylebox("pressed", "Button", placa("escolhido", 17.0, 5.0))
	t.set_stylebox("hover_pressed", "Button", placa("escolhido", 17.0, 5.0))
	t.set_stylebox("disabled", "Button", placa("desligado", 17.0, 5.0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", letra_botao)
	t.set_font_size("font_size", "Button", roundi(17 * float(ESTILOS[estilo]["tam"][3])))
	t.set_color("font_color", "Button", BT[0])
	t.set_color("font_hover_color", "Button", BT[1])
	t.set_color("font_focus_color", "Button", BT[0])
	t.set_color("font_pressed_color", "Button", BT[2])
	t.set_color("font_hover_pressed_color", "Button", BT[2])
	t.set_color("font_disabled_color", "Button", BT[3])

	if estilo == "vitral":                   # em cima de vidro às cores, a letra leva chumbo à volta
		t.set_constant("outline_size", "Button", 5)
		t.set_color("font_outline_color", "Button", Color("0b0a12"))
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 7)
	t.set_constant("v_separation", "HFlowContainer", 7)
	t.set_constant("h_separation", "GridContainer", 14)
	t.set_constant("v_separation", "GridContainer", 5)

	var linha := StyleBoxLine.new()
	linha.color = Color(RISCO, 0.7)
	linha.thickness = 2
	t.set_stylebox("separator", "HSeparator", linha)

	var barra := StyleBoxFlat.new()
	barra.bg_color = Color(RISCO, 0.75)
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
