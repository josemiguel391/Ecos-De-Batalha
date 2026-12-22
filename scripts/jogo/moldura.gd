class_name Moldura
extends Control
## A janela grande do jogo: título com ícone, separadores à esquerda, corpo a rolar e um rodapé.

signal escolheu(aba: String)
signal fechou

var corpo: VBoxContainer
var rodape: HBoxContainer
var direita: HBoxContainer
var _nav: VBoxContainer
var _painel_nav: Control
var _tit: Label
var _sub: Label
var _ic: Control
var _rol: ScrollContainer


func fazer(ui: Interface, larg: float = 1240.0, alt: float = 720.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ui._cortina(0.55))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.papel(8.0, 6.0))
	p.custom_minimum_size = Vector2(larg, alt)
	cc.add_child(p)
	var v := Ui.coluna(8)
	p.add_child(v)
	var cab := Ui.linha(12)
	v.add_child(cab)
	_ic = Control.new()
	cab.add_child(_ic)
	var ts := Ui.coluna(0)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tit = Ui.texto("", 27, Tema.OSSO, Tema.pixel)
	_sub = Ui.texto("", 14, Tema.CINZA)
	ts.add_child(_tit)
	ts.add_child(_sub)
	cab.add_child(ts)
	direita = Ui.linha(16)
	cab.add_child(direita)
	var x := Ui.so_icone("cancel", Lingua.t("Fechar") + " (Esc)", func() -> void: fechou.emit(), 38.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(x)
	v.add_child(_risco())
	var h := Ui.linha(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	_nav = Ui.coluna(5)
	_nav.custom_minimum_size = Vector2(178, 0)
	_painel_nav = _nav
	h.add_child(_nav)
	_rol = ScrollContainer.new()
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(_rol)
	corpo = Ui.coluna(9)
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rol.add_child(corpo)
	rodape = Ui.linha(10)
	rodape.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(rodape)


func _risco() -> Control:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(0, 7)
	q.pintor = func(ci: Control) -> void:
		var w := ci.size.x
		for k in 40:
			var a := 1.0 - absf(k - 19.5) / 20.0
			ci.draw_rect(Rect2(w * k / 40.0, 3, w / 40.0 + 1, 1), Color(0.76, 0.60, 0.33, a * 0.9))
		var c := Vector2(w / 2, 3.5)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(6, 0), c + Vector2(0, 3.5), c + Vector2(-6, 0)]), Color("e6c27a"))
	return q


func titulo(ic: String, txt: String, sub: String = "") -> void:
	var novo := Ui.icone(ic, 40.0, Color("e6c27a"))
	_ic.get_parent().add_child(novo)
	_ic.get_parent().move_child(novo, 0)
	_ic.queue_free()
	_ic = novo
	_tit.text = txt
	_sub.text = sub
	_sub.visible = sub != ""


func limpar() -> void:
	for c: Node in [corpo, rodape, direita]:
		for f in c.get_children():
			c.remove_child(f)
			f.queue_free()


## Separadores: [id, nome, ícone, (há novidade)].
func abas(lista: Array, ativa: String) -> void:
	for c in _nav.get_children():
		_nav.remove_child(c)
		c.queue_free()
	_painel_nav.visible = lista.size() > 1
	for a: Array in lista:
		var id := String(a[0])
		var b := Ui.botao(String(a[1]), func() -> void: escolheu.emit(id), true, "", String(a[2]))
		b.toggle_mode = true
		b.set_pressed_no_signal(id == ativa)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(178, 40)
		b.size_flags_vertical = Control.SIZE_FILL
		(b.get_child(0) as Control).position = Vector2(9, 10)
		if a.size() > 3 and a[3]:
			var pt := Quadro.new()
			pt.position = Vector2(164, 7)
			pt.custom_minimum_size = Vector2(10, 10)
			pt.pintor = func(ci: Control) -> void: ci.draw_circle(Vector2(5, 5), 4.5, Color("e5553f"))
			b.add_child(pt)
		_nav.add_child(b)


func ao_cimo() -> void:
	_rol.scroll_vertical = 0
