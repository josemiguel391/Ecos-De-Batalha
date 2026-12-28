class_name PainelVidas
extends RefCounted
## O princípio de uma campanha: escolher uma vida, dar-lhe nome e cara e dizer por quem se combateu.

var ui: Interface
var jogo: Jogo
var _jan: Control
var _col: VBoxContainer
var _p := {}


func abrir(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	Tema.usar("cronica")
	var j := ui._janela(1080.0, 0.72)
	_jan = j[0]
	_col = j[1]
	_jan.set_meta("dono", self)                # quem abre a janela tem de viver tanto como ela
	_vidas()


func _limpar() -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()


func _vidas() -> void:
	_limpar()
	_col.add_child(Ui.texto(Lingua.t("Quem queres ser?"), 40, Tema.OSSO, Tema.pixel))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	_col.add_child(g)
	for id: String in Vidas.V:
		g.add_child(_cartao(id))
	var l := Ui.linha(10)
	_col.add_child(l)
	l.add_child(Ui.botao(Lingua.t("Voltar"), func() -> void: _jan.queue_free()))


func _cartao(id: String) -> Button:
	var o: Dictionary = Vidas.V[id]
	var aberta: bool = o["aberta"]
	var b := Ui._vazio("" if aberta else Lingua.t("Ainda não se pode jogar, mas já podes ver como começa."), Vector2(340, 236))
	var q: Quadro = b.get_meta("q")
	var f := Tema.texto
	q.pintor = func(ci: Control) -> void:
		var viva := b.is_hovered()
		ci.draw_rect(Rect2(0, 0, 340, 236), Color("2a1608"))
		ci.draw_rect(Rect2(2, 2, 336, 232), Color("ffd766") if viva else (Color("c99532") if aberta else Color("7a6648")))
		ci.draw_rect(Rect2(5, 5, 330, 226), Color("f4e2b4") if aberta else Color("cdb98e"))
		PainelCena.pintar_lugar(ci, String(o["arte"]), Rect2(8, 8, 324, 128), 1.0, 0.5, Color.WHITE if aberta or b.is_hovered() else Color(0.62, 0.58, 0.56))
		if id == "mercenario":
			ci.draw_texture_rect_region(Conto._im("luta/6_levas"), Rect2(96, 42, 128, 104), Rect2(0 * 128 + 72 % 18 * 128, 4 * 104, 128, 104))
			ci.draw_texture_rect_region(Conto._im("luta/6_pesada"), Rect2(128, 40, 128, 104), Rect2(72 % 18 * 128, 4 * 104, 128, 104))
		elif id == "mago" and aberta:
			ci.draw_texture_rect_region(Conto._im("colossos"), Rect2(80, -20, 208, 160), Rect2(0, 7 * 160, 208, 160))
		Ui.pintar_lacre(ci, Vector2(306, 142), "vermelho" if aberta else "negro", 2, o["ic"], 22.0, 0.0, 1.0)
		ci.draw_string(Tema.pixel, Vector2(16, 164), Lingua.t(String(o["nome"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("7a1c12") if aberta else Color("5c4a34"))
		ci.draw_multiline_string(f, Vector2(16, 184), Lingua.t(String(o["faz"])), HORIZONTAL_ALIGNMENT_LEFT, 308, 14, 3, Color("3a2412") if aberta else Color("6a573e"))
		if not aberta:
			ci.draw_string_outline(Tema.texto_forte, Vector2(18, 30), Lingua.t("Mais tarde"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color("1a100a"))
			ci.draw_string(Tema.texto_forte, Vector2(18, 30), Lingua.t("Mais tarde"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe9b8"))
			ci.draw_string_outline(Tema.texto_forte, Vector2(18, 128), Lingua.t("Ver como começa"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color("1a100a"))
			ci.draw_string(Tema.texto_forte, Vector2(18, 128), Lingua.t("Ver como começa"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd766"))
	b.pressed.connect(func() -> void:
		if not aberta:
			jogo.conto.abrir(id)
			return
		if id == "livre":
			_jan.queue_free()
			jogo.comecar_campanha()
			return
		_p = {"vida": id, "cara": 0, "nome": "", "serviu": 6}
		_nome_novo()
		_criar())
	return b


func _nome_novo() -> void:
	var ns: Array = Vidas.NOMES[Vidas.e_mulher(int(_p["cara"]))]
	if _p["nome"] == "" or _p["nome"] in Vidas.NOMES[true] or _p["nome"] in Vidas.NOMES[false]:
		_p["nome"] = ns[Vidas.CARAS.find(int(_p["cara"])) % ns.size()]


func _criar() -> void:
	_limpar()
	_col.add_child(Ui.texto(Lingua.t(String(Vidas.V[_p["vida"]]["nome"])), 40, Tema.OSSO, Tema.pixel))
	var l := Ui.linha(26)
	_col.add_child(l)
	var e := Ui.coluna(10)
	l.add_child(e)
	var cara := Quadro.new()
	cara.custom_minimum_size = Vector2(264, 308)
	cara.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cara.pintor = func(ci: Control) -> void: Rosto.pintar(ci, Vidas.rosto(_p), Rect2(Vector2.ZERO, Vector2(264, 308)))
	e.add_child(cara)
	var le := Ui.linha(10)
	le.alignment = BoxContainer.ALIGNMENT_CENTER
	e.add_child(le)
	var d := Ui.coluna(10)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(d)
	d.add_child(Ui.texto(Lingua.t("Como te chamas?"), 20, Tema.CARMIM_TINTA, Tema.pixel))
	var n := LineEdit.new()
	n.text = String(_p["nome"])
	n.max_length = 18
	n.custom_minimum_size = Vector2(340, 44)
	n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	n.add_theme_font_override("font", Tema.pixel)
	n.add_theme_font_size_override("font_size", 24)
	n.add_theme_color_override("font_color", Color("3a2412"))
	n.add_theme_color_override("caret_color", Color("7a1c12"))
	for est: String in ["normal", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("fff4d2")
		s.border_color = Color("c99532") if est == "focus" else Color("8a6a3a")
		s.set_border_width_all(2)
		s.set_content_margin_all(8)
		n.add_theme_stylebox_override(est, s)
	n.text_changed.connect(func(t: String) -> void: _p["nome"] = t)
	d.add_child(n)
	var muda := func(q: int) -> void:
		_p["cara"] = Vidas.CARAS[posmod(Vidas.CARAS.find(int(_p["cara"])) + q, Vidas.CARAS.size())]
		_nome_novo()
		n.text = String(_p["nome"])
		cara.queue_redraw()
	le.add_child(Ui.botao("‹", func() -> void: muda.call(-1)))
	le.add_child(Ui.texto(Lingua.t("Outra cara"), 16, Tema.CLARO))
	le.add_child(Ui.botao("›", func() -> void: muda.call(1)))
	d.add_child(Ui.texto(Lingua.t("Por quem combateste?"), 20, Tema.CARMIM_TINTA, Tema.pixel))
	var ls := Ui.linha(8)
	d.add_child(ls)
	var conta := Ui.par("", 17, Tema.OSSO, 680.0)
	conta.custom_minimum_size.y = 74.0
	var escudos: Array[Quadro] = []
	var diz := func() -> void:
		var r := int(_p["serviu"])
		var g: Array = Vidas.PERDEU[r]
		conta.text = Lingua.t("Três anos por %s. Perderam contra %s, %s. O reino que serviste lembra-se de ti, e o outro também.") % [Lingua.t(String(Mundo.REINOS[r]["nome"])), Lingua.t(String(Mundo.REINOS[int(g[0])]["nome"])), Lingua.t(String(g[1]))]
		for q2 in escudos:
			q2.queue_redraw()
	for r in range(1, 7):
		var b := Ui._vazio(Lingua.t(String(Mundo.REINOS[r]["nome"])), Vector2(84, 112))
		var q: Quadro = b.get_meta("q")
		q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escudos.append(q)
		q.pintor = func(ci: Control) -> void:
			var este := int(_p["serviu"]) == r
			if este:
				ci.draw_rect(Rect2(0, 0, 84, 112), Color("c99532"))
				ci.draw_rect(Rect2(3, 3, 78, 106), Color("fff0c4"))
			ci.draw_texture_rect(Brasao.textura(Brasao.REINOS[r], 26, 32, "escudo"), Rect2(16, 10, 52, 64), false, Color.WHITE if este or b.is_hovered() else Color(0.8, 0.76, 0.7))
			var nm := Lingua.t(String(Mundo.REINOS[r]["curto"]))
			var tl := 13
			while tl > 9 and Tema.texto_forte.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tl).x > 80.0:
				tl -= 1
			var w := Tema.texto_forte.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tl).x
			ci.draw_string(Tema.texto_forte, Vector2(42.0 - w / 2.0, 96), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tl, Color("3a2412"))
		b.pressed.connect(func() -> void:
			_p["serviu"] = r
			diz.call())
		ls.add_child(b)
	d.add_child(conta)
	diz.call()
	var lb := Ui.linha(12)
	lb.alignment = BoxContainer.ALIGNMENT_END
	_col.add_child(lb)
	lb.add_child(Ui.botao(Lingua.t("Voltar"), _vidas))
	var vai := ui._botao_ouro(Lingua.t("Começar"))
	vai.custom_minimum_size = Vector2(200, 50)
	vai.pressed.connect(func() -> void:
		if String(_p["nome"]).strip_edges() == "":
			_p["nome"] = ""
			_nome_novo()
		_p["nome"] = String(_p["nome"]).strip_edges()
		_jan.queue_free()
		jogo.comecar_campanha(_p))
	lb.add_child(vai)
