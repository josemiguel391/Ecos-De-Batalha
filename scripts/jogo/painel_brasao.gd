class_name PainelBrasao
extends RefCounted
## A oficina do estandarte: escolhe-se como o pano se divide, as três cores e a figura, e vê-se logo no pano,
## no escudo e nos homens.

var ui: Interface
var jogo: Jogo
var caixa: PanelContainer
var b := {}
var _corpo: HBoxContainer
var _vistas: Array[Quadro] = []
var _rng := RandomNumberGenerator.new()


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	_rng.randomize()
	caixa = PanelContainer.new()
	caixa.theme = Tema.tema_de("cronica")
	caixa.visible = false
	ui.raiz.add_child(caixa)
	_corpo = Ui.linha(26)
	caixa.add_child(_corpo)


func aberta() -> bool:
	return caixa != null and caixa.visible


func abrir() -> void:
	b = Brasao.de(jogo.mundo).duplicate()
	Tema.usar("cronica")
	caixa.add_theme_stylebox_override("panel", Tema.papel(12.0, 12.0))
	_refazer()
	caixa.visible = true
	caixa.move_to_front()


func fechar() -> void:
	caixa.visible = false


func ver() -> void:
	if not caixa.visible:
		return
	if caixa.size.y > caixa.get_combined_minimum_size().y + 1.0:
		caixa.reset_size()
	caixa.position = ((ui.raiz.size - caixa.size) / 2.0).round()
	for q in _vistas:
		q.queue_redraw()


func _refazer() -> void:
	Tema.usar("cronica")
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		c.queue_free()
	_vistas.clear()
	# à esquerda: como fica
	var esq := Ui.coluna(8)
	_corpo.add_child(esq)
	esq.add_child(Ui.texto(Lingua.t("O teu estandarte"), 34, Tema.CARMIM_TINTA, Tema.pixel))
	esq.add_child(Ui.par(Lingua.t("É o que se vê de longe: na estrada, nas tuas muralhas, no livro e no peito dos teus homens."), 16, Tema.OSSO, 380.0))
	var v := Quadro.new()
	v.custom_minimum_size = Vector2(380, 330)
	v.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.clip_contents = true
	v.pintor = _pintar_vista
	esq.add_child(v)
	_vistas.append(v)
	# à direita: do que é feito
	var dir := Ui.coluna(8)
	_corpo.add_child(dir)
	dir.add_child(Ui.texto(Lingua.t("O pano"), 19, Tema.CARMIM_TINTA, Tema.pixel))
	var gd := GridContainer.new()
	gd.columns = 10
	gd.add_theme_constant_override("h_separation", 6)
	dir.add_child(gd)
	for d: String in Brasao.DIVISOES:
		var o := b.duplicate()
		o["div"] = d
		o["fig"] = ""
		gd.add_child(_mostra(Lingua.t(String(Brasao.NOMES_DIV[d])), Vector2(50, 58), b["div"] == d, func(ci: Control, r: Rect2) -> void: ci.draw_texture_rect(Brasao.textura(o, 24, 28, "escudo"), r.grow(-5), false), func() -> void: b["div"] = d))
	for k in 3:
		dir.add_child(Ui.texto([Lingua.t("Cor do pano e das túnicas"), Lingua.t("Segunda cor"), Lingua.t("Cor da figura")][k], 17, Tema.CARMIM_TINTA, Tema.pixel))
		var gc := GridContainer.new()
		gc.columns = 16
		gc.add_theme_constant_override("h_separation", 4)
		dir.add_child(gc)
		var ch := "c%d" % (k + 1)
		for i in Brasao.CORES.size():
			gc.add_child(_mostra("", Vector2(33, 30), int(b[ch]) == i, func(ci: Control, r: Rect2) -> void:
				ci.draw_rect(r.grow(-4), Color("2a1509"))
				ci.draw_rect(r.grow(-5), Brasao.cor(i))
				ci.draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 3)), Brasao.cor(i).lightened(0.25)), func() -> void: b[ch] = i))
	dir.add_child(Ui.texto(Lingua.t("A figura"), 17, Tema.CARMIM_TINTA, Tema.pixel))
	var gf := GridContainer.new()
	gf.columns = 14
	gf.add_theme_constant_override("h_separation", 3)
	gf.add_theme_constant_override("v_separation", 3)
	dir.add_child(gf)
	for f: String in [""] + Brasao.FIGURAS:
		gf.add_child(_mostra(Lingua.t("Sem figura") if f == "" else "", Vector2(39, 39), b["fig"] == f, func(ci: Control, r: Rect2) -> void:
			var kf := Brasao.FIGURAS.find(f)
			if kf >= 0:
				ci.draw_texture_rect_region(Mapa.tex("brasoes"), r.grow(-5), Rect2(kf % 8 * 48, floori(kf / 8.0) * 48, 48, 48), Color("3a2010"))
			else:
				ci.draw_line(r.position + Vector2(10, 10), r.end - Vector2(10, 10), Color("a8242a"), 3.0), func() -> void: b["fig"] = f))
	var l := Ui.linha(10)
	l.alignment = BoxContainer.ALIGNMENT_END
	dir.add_child(l)
	l.add_child(Ui.botao(Lingua.t("Ao calhas"), func() -> void:
		b = Brasao.ao_calhas(_rng)
		_refazer.call_deferred(), true, Lingua.t("Deixa a sorte escolher."), "cog"))
	l.add_child(Ui.botao(Lingua.t("Voltar"), fechar, true, "", "return-arrow"))
	l.add_child(Ui.botao(Lingua.t("Içar este estandarte"), func() -> void:
		jogo.mundo.gloria["brasao"] = b.duplicate()
		Figuras.vestir_companhia(b)
		jogo.mapa.refazer_letreiros()
		jogo.interface.painel_mapa._escudo.queue_redraw()
		jogo.guardar_campanha()
		jogo.som.tocar("feito", 0.6)
		fechar(), true, "", "check-mark"))


func _mostra(dica: String, tam: Vector2, escolhido: bool, pinta: Callable, faz: Callable) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = tam
	q.tooltip_text = dica
	q.mouse_filter = Control.MOUSE_FILTER_STOP
	q.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	q.pintor = func(ci: Control) -> void:
		var r := Rect2(Vector2.ZERO, tam)
		if escolhido:
			ci.draw_rect(r, Color("a8242a"))
			ci.draw_rect(r.grow(-2), Color("f4d98a"))
		elif (ci as Control).get_global_rect().has_point(ci.get_global_mouse_position()):
			ci.draw_rect(r, Color(0.6, 0.4, 0.15, 0.25))
		pinta.call(ci, r)
	q.mouse_entered.connect(q.queue_redraw)
	q.mouse_exited.connect(q.queue_redraw)
	q.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			faz.call()
			jogo.som.tocar("pagina", 0.4)
			_refazer.call_deferred())
	return q


func _pintar_vista(ci: Control) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	ci.draw_texture_rect_region(Mapa.tex("ui/arena"), Rect2(0, 0, 380, 330), Rect2(10, 5, 80, 69))
	# o pano grande, coluna a coluna, para ondular
	var tx := Brasao.textura(b, 44, 34)
	var o := Vector2(56, 40)
	ci.draw_rect(Rect2(o + Vector2(-9, -16), Vector2(9, 292)), Color("2a1509"))
	ci.draw_rect(Rect2(o + Vector2(-7, -14), Vector2(5, 288)), Color("8a5a34"))
	ci.draw_circle(o + Vector2(-5, -18), 7.0, Color("2a1509"))
	ci.draw_circle(o + Vector2(-5, -18), 5.0, Color("e8c04a"))
	for passada in 2:
		for x in 44:
			var on := roundf(sin(x * 0.17 - t * 3.4) * minf(3.0, x * 0.10)) * 4.0
			var a := o + Vector2(x * 4.0, on)
			if passada == 0:
				ci.draw_rect(Rect2(a - Vector2(4, 4), Vector2(12, 34 * 4 + 8)), Color("1c1018"))
			else:
				var luz := 1.0 + 0.16 * cos(x * 0.17 - t * 3.4)
				ci.draw_texture_rect_region(tx, Rect2(a, Vector2(4, 34 * 4)), Rect2(x, 0, 1, 34), Color(luz, luz, luz))
	ci.draw_texture_rect(Brasao.textura(b, 32, 38, "escudo"), Rect2(266, 34, 96, 114), false)
	# três homens vestidos com ele
	var k := 0
	for tp: String in ["lanceiros", "pesada", "arqueiros"]:
		var im := Lutador.de_lado(0, tp, b)
		var pose := (Lutador.PARADO + (int(t * 1.4 + k) & 1)) if k != 1 else Lutador.BRADO + (int(t * 2.0) & 1)
		@warning_ignore("integer_division")
		var r := Rect2((pose % Lutador.COLUNAS) * Lutador.L, (pose / Lutador.COLUNAS) * Lutador.A, Lutador.L, Lutador.A)
		var pe := Vector2(120 + k * 86, 312)
		ci.draw_texture_rect_region(im, Rect2(pe - Lutador.PE * Lutador.F * 2.0, Vector2(Lutador.L, Lutador.A) * 2.0), r)
		k += 1
	ci.draw_rect(Rect2(1, 1, 378, 328), Color("2a1509"), false, 4.0)
	ci.draw_rect(Rect2(5, 5, 370, 320), Color("c99532"), false, 2.0)
