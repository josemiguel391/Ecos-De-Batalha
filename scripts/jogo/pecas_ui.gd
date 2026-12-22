class_name Ui
extends RefCounted
## Peças pequenas da interface: ícones, etiquetas com ícone, barras, retratos, lacres, fitas e letras iluminadas.

const RETRATO := Vector2(96, 112)
## As cores das fitas, dos vidros e dos lacres, pela ordem em que estão nas imagens.
const FITA := {"vermelho": 0, "verde": 1, "azul": 2, "roxo": 3, "ambar": 4, "vinho": 5, "negro": 6, "turquesa": 7, "couro": 8, "ferro": 9}
const LACRE := {"vermelho": 0, "negro": 1, "ouro": 2, "azul": 3, "verde": 4}
const FUNDO_HEROI := ["58183c", "1a573b", "1d388a", "8a4a10", "472688", "1b4f88", "0a4a58", "7f2a1a", "5a4024", "2e234c"]

static var _ic: Texture2D
static var _re: Texture2D


static func desenhar_icone(ci: CanvasItem, nome: String, r: Rect2, cor: Color) -> void:
	if _ic == null:
		_ic = load("res://imagens/ui_icones.png")
	if not IconesUI.P.has(nome):
		return
	var k: int = IconesUI.P[nome]
	@warning_ignore("integer_division")
	ci.draw_texture_rect_region(_ic, r, Rect2(k % IconesUI.COL * IconesUI.T, k / IconesUI.COL * IconesUI.T, IconesUI.T, IconesUI.T), cor)


static func icone(nome: String, tam: float = 22.0, cor: Color = Tema.OURO_TINTA) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(tam, tam)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.pintor = func(ci: Control) -> void: desenhar_icone(ci, nome, Rect2(0, 0, tam, tam), cor)
	return q


static func texto(txt: String, tam: int = 15, cor: Color = Tema.CLARO, fonte: Font = null) -> Label:
	var l := Label.new()
	var f := fonte if fonte != null else Tema.texto
	l.text = txt
	l.add_theme_font_size_override("font_size", Tema.corpo(tam, f))
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_override("font", f)
	return l


static func par(txt: String, tam: int = 15, cor: Color = Tema.CLARO, larg: float = 0.0) -> Label:
	var l := texto(txt, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(larg, 0)
	if larg <= 0.0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func linha(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func coluna(sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


## Ícone e número, lado a lado. O número fica em get_meta("l").
static func chip(nome: String, dica: String, cor: Color = Tema.OURO_TINTA, tam: float = 20.0) -> HBoxContainer:
	var h := linha(5)
	h.tooltip_text = dica
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(icone(nome, tam, cor))
	var l := texto("", 16, Tema.OSSO, Tema.texto_forte)
	h.add_child(l)
	h.set_meta("l", l)
	return h


## Uma barra com volume: fundo escuro, brilho em cima e sombra em baixo.
static func pintar_barra(ci: CanvasItem, r: Rect2, f: float, cor: Color, marca: float = -1.0) -> void:
	var v := clampf(f, 0.0, 1.0)
	ci.draw_rect(r.grow(1.0), Tema.POCO)
	var w := roundf(r.size.x * v)
	if w > 0.0:
		ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), cor)
		var b := maxf(2.0, roundf(r.size.y * 0.3))
		ci.draw_rect(Rect2(r.position, Vector2(w, b)), cor.lightened(0.32))
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - b), Vector2(w, b)), cor.darkened(0.3))
	if marca >= 0.0:
		ci.draw_rect(Rect2(r.position.x + r.size.x * marca - 1.0, r.position.y - 2.0, 2.0, r.size.y + 4.0), Color("f8eac4"))
		ci.draw_rect(Rect2(r.position.x + r.size.x * marca + 1.0, r.position.y - 2.0, 1.0, r.size.y + 4.0), Tema.POCO)


static func barra(f: float, cor: Color, larg: float = 160.0, alt: float = 9.0, marca: float = -1.0) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(larg, alt + 4)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.pintor = func(ci: Control) -> void: pintar_barra(ci, Rect2(1, 2, larg - 2, alt), f, cor, marca)
	return q


# ---------- retratos ----------

static func _regiao(id: String) -> Rect2:
	if _re == null:
		_re = load("res://imagens/retratos.png")
	return Rect2(int(Herois.H[id]["arte"]) * RETRATO.x, 0, RETRATO.x, RETRATO.y)


## O retrato numa caixa com fio de ouro. A escala 2 dá 96 x 112 no ecrã.
static func retrato(id: String, escala: float = 2.0, apagado: bool = false) -> Quadro:
	var q := Quadro.new()
	var t := Vector2(48, 56) * escala
	q.custom_minimum_size = t + Vector2(8, 8)
	q.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_equal_approx(fmod(escala, 2.0), 0.0) else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var r := _regiao(id)
	var fundo := Color(String(FUNDO_HEROI[int(Herois.H[id]["arte"])]))
	q.pintor = func(ci: Control) -> void:
		ci.draw_rect(Rect2(0, 0, t.x + 8, t.y + 8), Color("2a1608"))
		ci.draw_rect(Rect2(1, 1, t.x + 6, t.y + 6), Color("c99532"))
		ci.draw_rect(Rect2(1, 1, t.x + 6, 1), Color("f8df86"))
		ci.draw_rect(Rect2(3, 3, t.x + 2, t.y + 2), Color("2a1608"))
		ci.draw_rect(Rect2(4, 4, t.x, t.y), fundo.darkened(0.25))
		ci.draw_circle(Vector2(4, 4) + t * Vector2(0.42, 0.38), t.x * 0.42, fundo)
		ci.draw_texture_rect_region(_re, Rect2(Vector2(4, 4), t), r, Color(0.5, 0.48, 0.52) if apagado else Color.WHITE)
	return q


## Folha de ouro e vinhas à volta: o retrato grande do livro (232 x 268).
static func quadro(id: String, apagado: bool = false) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(228, 262)
	q.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := _regiao(id)
	q.pintor = func(ci: Control) -> void:
		ci.draw_texture(Tema.tx("quadro"), Vector2.ZERO)
		ci.draw_texture_rect_region(_re, Rect2(20, 20, 192, 224), r, Color(0.5, 0.48, 0.52) if apagado else Color.WHITE)
	return q


static var _roda: PackedVector2Array


## O retrato num aro redondo, como uma medalha (92 x 92).
static func medalha(id: String, escolhido: bool = false, apagado: bool = false) -> Quadro:
	if _roda.is_empty():
		for k in 40:
			_roda.append(Vector2.from_angle(TAU * k / 40.0))
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(96, 96)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := _regiao(id)
	var fundo := Color(String(FUNDO_HEROI[int(Herois.H[id]["arte"])]))
	q.pintor = func(ci: Control) -> void:
		var c := Vector2(52, 52)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var tot := _re.get_size()
		for v in _roda:
			pts.append(c + v * 37.0)
			uvs.append((r.position + Vector2(48, 47) + v * 35.0) / tot)
		ci.draw_colored_polygon(pts, fundo)
		ci.draw_colored_polygon(pts, Color(0.5, 0.48, 0.52) if apagado else Color.WHITE, uvs, _re)
		ci.draw_texture_rect_region(Tema.tx("aros"), Rect2(0, 0, 104, 104), Rect2(104 if escolhido else 0, 0, 104, 104))
	return q


# ---------- letras iluminadas, lacres e cenas ----------

const SEM_ACENTO := {"Á": "A", "À": "A", "Â": "A", "Ã": "A", "É": "E", "Ê": "E", "Í": "I", "Ó": "O", "Ô": "O", "Õ": "O", "Ú": "U", "Ç": "C"}


## A primeira letra de um título, como nos livros antigos. "cor": 0 azul, 1 vermelho. Lado de 76.
static func inicial(letra: String, cor: int = 0, esc: float = 1.0) -> Quadro:
	var l := letra.to_upper()
	l = SEM_ACENTO.get(l, l)
	var k := clampi(l.unicode_at(0) - 65, 0, 25) + cor * 26
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(80, 80) * esc
	q.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if esc == 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	@warning_ignore("integer_division")
	q.pintor = func(ci: Control) -> void: ci.draw_texture_rect_region(Tema.tx("iniciais"), Rect2(Vector2.ZERO, Vector2(84, 84) * esc), Rect2(k % 13 * 84, k / 13 * 84, 84, 84))
	return q


static func _comeca_por_letra(txt: String) -> bool:
	var l := txt.left(1).to_upper()
	l = SEM_ACENTO.get(l, l)
	return l >= "A" and l <= "Z"


static func pintar_lacre(ci: CanvasItem, centro: Vector2, cor: String, tamanho: int, ic: String, lado: float, brilho: float = 0.0, esc: float = 1.0) -> void:
	ci.draw_texture_rect_region(Tema.tx("lacres"), Rect2(centro - Vector2(56, 56) * esc, Vector2(112, 112) * esc), Rect2(tamanho * 112, int(LACRE[cor]) * 112, 112, 112), Color(1.0 + brilho, 1.0 + brilho, 1.0 + brilho))
	if ic != "":
		var base: Color = {"vermelho": Color("ff9a84"), "negro": Color("a7a3b2"), "ouro": Color("fff3b8"), "azul": Color("b8d6ff"), "verde": Color("b8ecb8")}[cor]
		var r := Rect2(centro - Vector2(lado, lado) / 2.0, Vector2(lado, lado))
		desenhar_icone(ci, ic, Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0.08, 0.02, 0.04, 0.6))
		desenhar_icone(ci, ic, r, base)


## Botão em lacre. "tamanho": 0 grande, 1 médio, 2 pequeno.
static func lacre(ic: String, dica: String, faz: Callable, cor: String = "vermelho", tamanho: int = 1, alternar: bool = false) -> Button:
	var lado: float = [84.0, 62.0, 46.0][tamanho]
	var b := _vazio(dica, Vector2(lado, lado))
	b.toggle_mode = alternar
	var q: Quadro = b.get_meta("q")
	q.pintor = func(ci: Control) -> void:
		var aceso := b.button_pressed
		pintar_lacre(ci, ci.size / 2.0, "vermelho" if aceso and cor == "negro" else cor, tamanho, ic, lado * 0.42, 0.18 if b.is_hovered() else 0.0)
	if faz.is_valid():
		b.pressed.connect(faz)
	return b


## Um botão sem fundo, que quem chama pinta por inteiro (get_meta("q")).
static func _vazio(dica: String, tam: Vector2) -> Button:
	var b := Button.new()
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = tam
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for e: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	var q := Quadro.new()
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_child(q)
	b.set_meta("q", q)
	b.mouse_entered.connect(q.queue_redraw)
	b.mouse_exited.connect(q.queue_redraw)
	b.toggled.connect(func(_v: bool) -> void: q.queue_redraw())
	return b


## A miniatura da história de um companheiro, na sua moldura (540 x 200).
static func cena(id: String) -> Quadro:
	var k := int(Herois.H[id]["arte"])
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(536, 192)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	@warning_ignore("integer_division")
	q.pintor = func(ci: Control) -> void:
		ci.draw_texture_rect_region(Tema.tx("cenas"), Rect2(20, 20, 500, 156), Rect2(k % 2 * 500, k / 2 * 156, 500, 156))
		ci.draw_texture(Tema.tx("moldura_cena"), Vector2.ZERO)
	return q


## Três soldados em sentido, dentro de um nicho com a cor do reino deles.
static func soldados(tipo: String, reino: int, tam: Vector2 = Vector2(176, 96), quantos: int = 3) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = tam
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	q.clip_contents = true
	var fl := Figuras.folha(reino)
	var ti := Figuras.indice_tipo(tipo)
	var cor: Color = Mundo.REINOS[reino]["escura"]
	q.pintor = func(ci: Control) -> void:
		var t := ci.size
		ci.draw_rect(Rect2(Vector2.ZERO, t), Color("2a1509"))
		var dentro := Rect2(Vector2(4, 4), t - Vector2(8, 8))
		for y in range(0, int(dentro.size.y), 4):          # céu em faixas, como nas iluminuras
			ci.draw_rect(Rect2(dentro.position + Vector2(0, y), Vector2(dentro.size.x, 4)), cor.lerp(Color("f0d9a0"), float(y) / dentro.size.y * 0.75))
		var chao := t.y - 26.0
		ci.draw_rect(Rect2(4, chao, t.x - 8, 22), Color("6d5a34"))
		ci.draw_rect(Rect2(4, chao, t.x - 8, 2), Color("8a7444"))
		var cel := Vector2(Figuras.CL, Figuras.CA)
		var passo := (t.x - 16.0) / quantos
		for k in quantos:
			var pe := Vector2(roundf((8.0 + passo * (k + 0.5)) / 2.0) * 2.0, t.y - (14.0 if k % 2 == 0 else 18.0))
			ci.draw_rect(Rect2(pe + Vector2(-14, -3), Vector2(28, 5)), Color(0, 0, 0, 0.3))
			ci.draw_texture_rect_region(fl, Rect2(pe - Figuras.PE * 2.0, cel * 2.0), Rect2(Figuras.origem(ti, 0, k % Figuras.N_VAR, Figuras.FRENTE, 0), cel))
		ci.draw_rect(Rect2(3, 3, t.x - 6, t.y - 6), Color("c99532"), false, 2.0)
	return q


## Põe uma moldura de iluminura à volta de uma imagem.
static func emoldurar(c: Control) -> void:
	var s := StyleBoxTexture.new()
	s.texture = Tema.tx("moldura_cena")
	s.set_texture_margin_all(40.0)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.draw_center = false
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.offset_left = -8.0
	p.offset_top = -8.0
	p.offset_right = 8.0
	p.offset_bottom = 8.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.add_child(p)


# ---------- caixas e botões ----------

## Caixa dentro de uma janela. "tipo": "" normal, "sim" (já é teu), "nao" (ainda não podes), "alerta".
static func caixa(tipo: String = "", mx: float = 14.0, my: float = 10.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.cartao(tipo, mx, my))
	return p


## A cor da letra de um botão, conforme está.
static func cor_botao(b: Button, bt: Array) -> Color:
	if b.disabled:
		return bt[3]
	if b.button_pressed:
		return bt[2]
	return bt[1] if b.is_hovered() else bt[0]


static func botao(txt: String, faz: Callable, pode: bool = true, dica: String = "", ic: String = "") -> Button:
	var b := Button.new()
	var espaco := ""
	while ic != "" and Tema.letra_botao.get_string_size(espaco, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < 20.0:
		espaco += " "
	b.text = espaco + txt
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not pode
	b.custom_minimum_size = Vector2(0, 35)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ic != "":
		var bt := Tema.BT
		var q := Quadro.new()
		q.custom_minimum_size = Vector2(22, 22)
		q.position = Vector2(12, 6)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		q.pintor = func(ci: Control) -> void: desenhar_icone(ci, ic, Rect2(0, 0, 22, 22), cor_botao(b, bt))
		b.add_child(q)
		b.mouse_entered.connect(q.queue_redraw)
		b.mouse_exited.connect(q.queue_redraw)
		b.toggled.connect(func(_v: bool) -> void: q.queue_redraw())
	b.pressed.connect(faz)
	return b


## Botão quadrado só com ícone. "sinal" acende um rubi quando devolve true.
static func so_icone(ic: String, dica: String, faz: Callable, tam: float = 48.0, alternar: bool = false, sinal: Callable = Callable()) -> Button:
	var b := Button.new()
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = alternar
	b.custom_minimum_size = Vector2(tam, tam)
	var bt := Tema.BT
	var q := Quadro.new()
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.pintor = func(ci: Control) -> void:
		var m := tam * 0.17
		desenhar_icone(ci, ic, Rect2(m, m, tam - 2 * m, tam - 2 * m), cor_botao(b, bt))
		if sinal.is_valid() and sinal.call():
			rubi(ci, Vector2(tam - 7, 7))
	b.mouse_entered.connect(q.queue_redraw)
	b.mouse_exited.connect(q.queue_redraw)
	b.toggled.connect(func(_v: bool) -> void: q.queue_redraw())
	b.add_child(q)
	b.set_meta("q", q)
	if faz.is_valid():
		b.pressed.connect(faz)
	return b


## O sinal de "há aqui uma novidade".
static func rubi(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_circle(c, 7.0, Color("2a1608"))
	ci.draw_circle(c, 6.0, Color("e8bd4e"))
	ci.draw_circle(c, 4.2, Color("8c1430"))
	ci.draw_circle(c - Vector2(0.8, 0.8), 3.0, Color("e8564e"))
	ci.draw_circle(c - Vector2(1.5, 1.5), 1.1, Color("ffd2a8"))
