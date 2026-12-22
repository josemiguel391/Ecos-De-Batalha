class_name Ui
extends RefCounted
## Peças pequenas da interface: ícones, etiquetas com ícone, barras, retratos e botões só com ícone.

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
	l.text = txt
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_override("font", fonte if fonte != null else Tema.texto)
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


static func barra(f: float, cor: Color, larg: float = 160.0, alt: float = 9.0, marca: float = -1.0) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(larg, alt + 2)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := clampf(f, 0.0, 1.0)
	q.pintor = func(ci: Control) -> void:
		ci.draw_rect(Rect2(0, 1, larg, alt), Color("0b0e12"))
		ci.draw_rect(Rect2(1, 2, (larg - 2) * v, alt - 2), cor)
		ci.draw_rect(Rect2(1, 2, (larg - 2) * v, maxf(1.0, (alt - 2) * 0.35)), cor.lightened(0.25))
		if marca >= 0.0:
			ci.draw_rect(Rect2(larg * marca - 1, 0, 2, alt + 2), Color("f3ead6"))
	return q


static func retrato(id: String, escala: float = 2.0, apagado: bool = false) -> Quadro:
	if _re == null:
		_re = load("res://imagens/retratos.png")
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(48, 56) * escala + Vector2(6, 6)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k := int(Herois.H[id]["arte"])
	q.pintor = func(ci: Control) -> void:
		ci.draw_rect(Rect2(0, 0, 48 * escala + 6, 56 * escala + 6), Color("0b0e12"))
		ci.draw_texture_rect_region(_re, Rect2(3, 3, 48 * escala, 56 * escala), Rect2(k * 48, 0, 48, 56), Color(0.45, 0.45, 0.5) if apagado else Color.WHITE)
		ci.draw_rect(Rect2(1, 1, 48 * escala + 4, 56 * escala + 4), Color("b08a4c"), false, 1.5)
	return q


static func caixa(cor: Color = Color(0.10, 0.13, 0.17, 0.75), borda: Color = Color(0.45, 0.42, 0.34, 0.45), mx: float = 12.0, my: float = 9.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(cor, borda, 5, mx, my))
	return p


static func botao(txt: String, faz: Callable, pode: bool = true, dica: String = "", ic: String = "") -> Button:
	var b := Button.new()
	b.text = ("      " if ic != "" else "") + txt
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not pode
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ic != "":
		var i := icone(ic, 20.0, Color("ece2cc") if pode else Color("6f7680"))
		i.position = Vector2(8, 7)
		b.add_child(i)
	b.pressed.connect(faz)
	return b


## Botão quadrado só com ícone (barra lateral, velocidades). "sinal" acende um ponto vermelho quando devolve true.
static func so_icone(ic: String, dica: String, faz: Callable, tam: float = 48.0, alternar: bool = false, sinal: Callable = Callable()) -> Button:
	var b := Button.new()
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = alternar
	b.custom_minimum_size = Vector2(tam, tam)
	var q := Quadro.new()
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.pintor = func(ci: Control) -> void:
		var m := tam * 0.17
		desenhar_icone(ci, ic, Rect2(m, m, tam - 2 * m, tam - 2 * m), Color("ffe2a0") if b.is_hovered() or b.button_pressed else Color("d9cdb4"))
		if sinal.is_valid() and sinal.call():
			ci.draw_circle(Vector2(tam - 7, 7), 6.5, Color("12161b"))
			ci.draw_circle(Vector2(tam - 7, 7), 5.0, Color("e5553f"))
	b.mouse_entered.connect(q.queue_redraw)
	b.mouse_exited.connect(q.queue_redraw)
	b.toggled.connect(func(_v: bool) -> void: q.queue_redraw())
	b.add_child(q)
	b.set_meta("q", q)
	if faz.is_valid():
		b.pressed.connect(faz)
	return b
