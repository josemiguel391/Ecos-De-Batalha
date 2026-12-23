class_name CampoNaval
extends Node2D
## A batalha no mar, no ecrã. As regras estão em scripts/regras/batalha_naval.gd.
## Rato: esquerdo escolhe navios (ou arrasta uma caixa); direito manda-os para a água ou contra um inimigo.

const KY := 0.5

var jogo: Jogo
var ui: Interface
var b: BatalhaNaval
var ativo := false
var pausa := false
var velocidade := 1.0
var zoom := 2
var centro := Vector2.ZERO
var sel: Array[int] = []
var modo := ""                         ## o modo de ataque escolhido em baixo ("" = o próprio de cada navio)
var reinos := [0, 8]
var _ao_acabar: Callable
var _vista: SubViewport
var _vis_tam := Vector2(720, 405)
var _agua: ColorRect
var _mundo: Node2D
var _vivos: Tela
var _ecra: Sprite2D
var _olhar: Olhar
var _ceu: Ceu
var _sobre: Tela
var _tl := Vector2.ZERO
var _alvo := Vector2.ZERO
var _t := 0.0
var _acum := 0.0
var _caixa := Vector2.INF
var _esteiras: Array[Dictionary] = []
var _faiscas: Array[Dictionary] = []
var _avisos: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _raiz: Control
var _barra: Label
var _lado_a: Label
var _lado_b: Label
var _lista: HBoxContainer
var _botoes := {}
var _fim: Control
var _fim_corpo: VBoxContainer
var _bt_vel: Array[Button] = []
var _prox := 0.0


func fazer(o_jogo: Jogo) -> void:
	jogo = o_jogo
	ui = jogo.interface
	_vista = SubViewport.new()
	_vista.disable_3d = true
	_vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vista.snap_2d_transforms_to_pixel = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	_agua = ColorRect.new()
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://scripts/jogo/mar.gdshader")
	mt.set_shader_parameter("campo", Vector2(BatalhaNaval.LARG, BatalhaNaval.ALT * KY))
	_agua.material = mt
	_vista.add_child(_agua)
	_mundo = Node2D.new()
	_vista.add_child(_mundo)
	_vivos = Tela.new()
	_vivos.pintor = _pintar
	_mundo.add_child(_vivos)
	_ecra = Sprite2D.new()
	_ecra.centered = false
	_ecra.texture = _vista.get_texture()
	_ecra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ecra)
	_olhar = Olhar.new(_ecra)
	_ceu = Ceu.new()
	add_child(_ceu)
	_sobre = Tela.new()
	_sobre.pintor = _pintar_sobre
	add_child(_sobre)
	_fazer_interface()
	mostrar(false)


func mostrar(sim: bool) -> void:
	visible = sim
	ativo = sim
	_raiz.visible = sim
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim else SubViewport.UPDATE_DISABLED


func preparar(bn: BatalhaNaval, lados: Array, acabar: Callable) -> void:
	b = bn
	reinos = lados
	_ao_acabar = acabar
	pausa = true
	velocidade = 1.0
	modo = ""
	sel.clear()
	_esteiras.clear()
	_faiscas.clear()
	_avisos.clear()
	for n in b.navios:
		if n.lado == 0:
			sel.append(n.id)
	centro = Vector2(1300, (BatalhaNaval.ALT - 480.0) * KY)
	_alvo = centro
	_fim.visible = false
	_refazer_lista()
	mostrar(true)
	_avisar(Lingua.t("Dá as primeiras ordens. Espaço para começar."), 0)


# ---------- painéis ----------

func _fazer_interface() -> void:
	Tema.usar("salao")
	_raiz = MarginContainer.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		_raiz.add_theme_constant_override(l, 12)
	_raiz.theme = Tema.tema_de("salao")
	ui.raiz.add_child(_raiz)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(col)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.papel(6.0, 0.0, true))
	col.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)
	hb.add_child(ui._rotulo(Lingua.t("Batalha no mar"), 20, Tema.OSSO, Tema.pixel))
	hb.add_child(ui._espaco())
	_lado_a = ui._rotulo("", 16, Tema.AZUL_TINTA, Tema.texto_forte)
	hb.add_child(_lado_a)
	hb.add_child(ui._espaco(false, 20))
	_lado_b = ui._rotulo("", 16, Tema.CARMIM_TINTA, Tema.texto_forte)
	hb.add_child(_lado_b)
	hb.add_child(ui._espaco())
	_barra = ui._rotulo("", 15, Tema.CLARO, Tema.texto_forte)
	hb.add_child(_barra)
	for v: Array in [["½", 0.5], ["1×", 1.0], ["2×", 2.0], ["4×", 4.0]]:
		var bv := ui._botao(String(v[0]), "", true)
		bv.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
		bv.custom_minimum_size = Vector2(38, 30)
		bv.set_meta("v", v[1])
		bv.pressed.connect(func() -> void:
			velocidade = v[1]
			pausa = false)
		hb.add_child(bv)
		_bt_vel.append(bv)
	var bp := ui._botao(Lingua.t("Pausa"), Lingua.t("Espaço"))
	bp.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
	bp.pressed.connect(func() -> void: pausa = not pausa)
	hb.add_child(bp)
	var br := ui._botao(Lingua.t("Fugir"), Lingua.t("Dá a batalha por perdida e foge com os navios que restam."))
	br.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
	br.pressed.connect(func() -> void:
		if not b.acabou:
			b.acabou = true
			b.vencedor = 1)
	hb.add_child(br)
	var meio := Control.new()
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	var baixo := HBoxContainer.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_theme_constant_override("separation", 8)
	col.add_child(baixo)
	_lista = HBoxContainer.new()
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_child(_lista)
	baixo.add_child(ui._espaco())
	for q: Array in [["abalroar", "Abalroar", "1", "De proa contra o flanco. As galés têm esporão e partem cascos ao meio."], ["abordar", "Abordar", "2", "Encosta, lança ganchos e toma o navio com a gente que levas."], ["longe", "À distância", "3", "Anda à volta e deixa os arqueiros trabalhar."]]:
		var id := String(q[0])
		var bt := ui._botao("%s (%s)" % [Lingua.t(String(q[1])), q[2]], Lingua.t(String(q[3])), true)
		bt.add_theme_font_size_override("font_size", 20)
		bt.custom_minimum_size = Vector2(0, 42)
		bt.size_flags_vertical = Control.SIZE_SHRINK_END
		bt.pressed.connect(func() -> void: _escolher_modo(id))
		baixo.add_child(bt)
		_botoes[id] = bt
	var bl := ui._botao(Lingua.t("Largar (4)"), Lingua.t("Corta os ganchos e afasta-te."))
	bl.add_theme_font_size_override("font_size", 20)
	bl.custom_minimum_size = Vector2(0, 42)
	bl.size_flags_vertical = Control.SIZE_SHRINK_END
	bl.pressed.connect(_largar)
	baixo.add_child(bl)
	var j := ui._janela(620.0, 0.45)
	_fim = j[0]
	_fim_corpo = j[1]
	ui._guardar_estatuas(_fim, 310.0)
	_fim.visible = false
	Tema.usar("cronica")


func _escolher_modo(id: String) -> void:
	for i in sel:
		var n := b.navio(i)
		if n != null and n.lado == 0 and n.tipo != "brulote":
			n.modo = id
	_mostrar_modo()


func _mostrar_modo() -> void:
	var ms := {}
	for i in sel:
		ms[b.navio(i).modo] = true
	for id: String in _botoes:
		(_botoes[id] as Button).set_pressed_no_signal(ms.has(id))


func _largar() -> void:
	for i in sel:
		var n := b.navio(i)
		if n.preso >= 0:
			b.largar(n)
			b.ir(n, n.p() + Vector2.from_angle(n.dir) * 260.0)


func _refazer_lista() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for n in b.navios:
		if n.lado != 0 or n.estado in ["fundo", "fugiu"]:
			continue
		var q := Quadro.new()
		q.custom_minimum_size = Vector2(92, 74)
		q.mouse_filter = Control.MOUSE_FILTER_STOP
		q.tooltip_text = "%s «%s»" % [Lingua.t(String(n.info["nome"])), n.nome]
		q.pintor = func(ci: Control) -> void: _pintar_cartao(ci, n)
		q.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				sel = [n.id] as Array[int]
				if ev.double_click:
					_alvo = Vector2(n.x, n.y * KY)
				_mostrar_modo())
		_lista.add_child(q)
	_mostrar_modo()


func _pintar_cartao(ci: Control, n: BatalhaNaval.Navio) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(r, Color(0.10, 0.08, 0.08, 0.86))
	ci.draw_rect(r, Color("ffd766") if n.id in sel else Color("6b4a2e"), false, 2.0)
	ci.draw_texture_rect_region(Mapa.tex("navio_" + n.tipo), Rect2(4, 2, 84, 52), Rect2(112 + 14, int(reinos[n.dono]) * 112 + 36, 84, 52))
	ci.draw_rect(Rect2(6, 56, 80, 5), Color("2a1c18"))
	ci.draw_rect(Rect2(6, 56, 80 * n.casco / n.casco_max, 5), Color("c98a4a"))
	ci.draw_rect(Rect2(6, 64, 80, 5), Color("2a1c18"))
	ci.draw_rect(Rect2(6, 64, 80 * clampf(n.gente / maxf(1.0, float(n.info["homens"])), 0, 1), 5), Color("8cbcec"))


func _avisar(txt: String, lado: int) -> void:
	_avisos.append({"txt": txt, "lado": lado, "t": 0.0})
	if _avisos.size() > 5:
		_avisos.remove_at(0)


# ---------- câmara e rato ----------

func _ajustar() -> void:
	var jan := get_viewport_rect().size
	var quer := Vector2i(ceili(jan.x / zoom) + 2, ceili(jan.y / zoom) + 2)
	if _vista.size != quer * zoom:
		_vista.size = quer * zoom
	_agua.size = Vector2(quer * zoom)
	_vis_tam = Vector2(quer)
	_mundo.scale = Vector2(zoom, zoom)
	_olhar.mt.set_shader_parameter("grao", float(zoom))
	var vis := jan / zoom
	centro = centro.clamp(Vector2(-60, -60), Vector2(BatalhaNaval.LARG + 60, BatalhaNaval.ALT * KY + 60))
	_tl = centro - vis / 2.0
	var tli := _tl.floor()
	_mundo.position = -tli * zoom
	_ecra.position = -(_tl - tli) * zoom


func _para_mundo(p: Vector2) -> Vector2:
	var a := _tl + p / zoom
	return Vector2(a.x, a.y / KY)


func _para_ecra(w: Vector2) -> Vector2:
	return (Vector2(w.x, w.y * KY) - _tl) * zoom


func _navio_em(p: Vector2) -> BatalhaNaval.Navio:
	var melhor: BatalhaNaval.Navio = null
	var dm := 34.0
	for n in b.navios:
		if n.vivo():
			var d := (_para_ecra(n.p()) + Vector2(0, -10 * zoom)).distance_to(p) / zoom
			if d < dm:
				dm = d
				melhor = n
	return melhor


func _unhandled_input(ev: InputEvent) -> void:
	if not ativo or b == null or _fim.visible:
		return
	if ev is InputEventMouseButton:
		var m := ev as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_WHEEL_UP and m.pressed:
			zoom = mini(4, zoom + 1)
		elif m.button_index == MOUSE_BUTTON_WHEEL_DOWN and m.pressed:
			zoom = maxi(1, zoom - 1)
		elif m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_caixa = m.position
			elif _caixa != Vector2.INF:
				var r := Rect2(_caixa, Vector2.ZERO).expand(m.position)
				var novos: Array[int] = []
				if r.size.length() < 12.0:
					var n := _navio_em(m.position)
					if n != null and n.lado == 0:
						novos.append(n.id)
				else:
					for n2 in b.navios:
						if n2.vivo() and n2.lado == 0 and r.has_point(_para_ecra(n2.p())):
							novos.append(n2.id)
				if not novos.is_empty():
					sel = novos
				_caixa = Vector2.INF
				_mostrar_modo()
		elif m.button_index == MOUSE_BUTTON_RIGHT and m.pressed:
			_mandar(m.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_SPACE:
				pausa = not pausa
			KEY_1:
				_escolher_modo("abalroar")
			KEY_2:
				_escolher_modo("abordar")
			KEY_3:
				_escolher_modo("longe")
			KEY_4:
				_largar()
			KEY_F, KEY_TAB:
				sel.clear()
				for n3 in b.navios:
					if n3.vivo() and n3.lado == 0:
						sel.append(n3.id)
				_mostrar_modo()


func _mandar(p: Vector2) -> void:
	var o := _navio_em(p)
	var w := _para_mundo(p)
	jogo.som.tocar("ordem", 0.5)
	var k := 0
	for i in sel:
		var n := b.navio(i)
		if not n.vivo() or n.lado != 0:
			continue
		if o != null and o.lado != 0:
			b.atacar(n, o)
		else:
			b.ir(n, w + Vector2((k - (sel.size() - 1) / 2.0) * 110.0, 0))
		k += 1


func _process(delta: float) -> void:
	if not ativo or b == null:
		return
	_t += delta
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y += 1.0
	if d == Vector2.ZERO and not _fim.visible:
		d = Opcoes.empurrao_das_bordas(get_viewport())
	_alvo += d.normalized() * 700.0 * delta / zoom if d != Vector2.ZERO else Vector2.ZERO
	_alvo = _alvo.clamp(Vector2(-60, -60), Vector2(BatalhaNaval.LARG + 60, BatalhaNaval.ALT * KY + 60))
	centro = centro.lerp(_alvo, 1.0 - exp(-12.0 * delta))
	if not pausa and not b.acabou:
		_acum += minf(delta, 0.1) * velocidade
		while _acum > 0.033:
			_acum -= 0.033
			b.passo(0.033)
	_ler_eventos()
	_mexer(0.0 if pausa else minf(delta, 0.1) * velocidade)
	_ajustar()
	var mt := _agua.material as ShaderMaterial
	mt.set_shader_parameter("canto", _tl)
	mt.set_shader_parameter("tamanho", _vis_tam)
	mt.set_shader_parameter("vento", Vector2.from_angle(b.vento) * b.forca_vento)
	mt.set_shader_parameter("tempo", fmod(_t, 900.0))
	mt.set_shader_parameter("bravo", b.forca_vento)
	_ceu.atualizar(b.ceu, zoom, _tl, delta, _t < 0.5)
	_olhar.atualizar(0, b.ceu, 0.0, delta, true)
	for a in _avisos:
		a["t"] = float(a["t"]) + delta
	while not _avisos.is_empty() and float(_avisos[0]["t"]) > 7.0:
		_avisos.remove_at(0)
	_vivos.queue_redraw()
	_sobre.queue_redraw()
	_prox -= delta
	if _prox <= 0.0:
		_prox = 0.2
		_lado_a.text = Lingua.t("Tu: %d navios, %d homens") % [b.navios_de(0), int(b.gente_de(0))]
		_lado_b.text = Lingua.t("Eles: %d navios, %d homens") % [b.navios_de(1), int(b.gente_de(1))]
		_barra.text = "%s · %s · %d:%02d" % [Lingua.t(String(Mundo.TEMPOS[b.ceu]["nome"])), Lingua.t("vento para %s") % PainelPovoacao.rumo(Vector2.from_angle(b.vento)), int(b.tempo / 60.0), int(b.tempo) % 60]
		for bv in _bt_vel:
			bv.set_pressed_no_signal(not pausa and is_equal_approx(velocidade, bv.get_meta("v")))
		for q in _lista.get_children():
			(q as Control).queue_redraw()
	if b.acabou and not _fim.visible:
		_acabar()


func _ler_eventos() -> void:
	for e in b.eventos:
		if String(e["texto"]) != "":
			_avisar(e["texto"], 0 if int(e["lado"]) == 0 else 1)
		var p := Vector2(e["x"], float(e["y"]) * KY)
		match String(e["tipo"]):
			"tiro":
				jogo.som.tocar("salva", 0.35, _rng.randf_range(0.9, 1.1))
			"embate", "rocha":
				jogo.som.tocar("estrondo", 0.9, 1.1)
				for _k in 26:
					_faiscas.append({"p": p + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-14, 2)), "v": Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-60, -10)), "t": 0.0, "d": _rng.randf_range(0.4, 1.1), "c": Color("8f6643") if _rng.randf() < 0.5 else Color(0.9, 0.96, 0.97), "g": 120.0})
			"abordagem":
				jogo.som.tocar("brado", 0.8)
				jogo.som.tocar("lamina", 0.7)
			"tomado":
				jogo.som.tocar("trompa_carga", 0.7)
				sel = sel.filter(func(i: int) -> bool: return b.navio(i).lado == 0)
				_refazer_lista()
			"fundo", "deriva":
				jogo.som.tocar("estrondo", 0.8, 0.8)
				sel = sel.filter(func(i: int) -> bool: return b.navio(i).vivo())
				_refazer_lista()
			"fogo":
				jogo.som.tocar("fuga", 0.7)
	b.eventos.clear()


func _mexer(dt: float) -> void:
	if dt <= 0.0:
		return
	for n in b.navios:
		var p := Vector2(n.x, n.y * KY)
		if n.vivo() and n.vel > 5.0 and _rng.randf() < dt * 22.0:
			var u := Vector2(cos(n.dir), sin(n.dir) * KY)
			var l := Vector2(-sin(n.dir), cos(n.dir) * KY)
			for s: float in [-1.0, 1.0]:
				_esteiras.append({"p": p - u * n.meio * 0.8 + l * s * 5.0, "v": l * s * n.vel * 0.16, "t": 0.0, "d": 1.6 + n.vel * 0.03})
		if n.fogo > 0.0 and n.estado != "fundo":
			for _k in int(1 + n.fogo * 0.05):
				if _rng.randf() < dt * 20.0:
					var a := _rng.randf_range(-0.8, 0.8) * n.meio
					_faiscas.append({"p": p + Vector2(cos(n.dir), sin(n.dir) * KY) * a + Vector2(_rng.randf_range(-4, 4), -8), "v": Vector2(cos(b.vento) * 14.0, -_rng.randf_range(14, 34)), "t": 0.0, "d": _rng.randf_range(0.6, 1.7), "c": Color(1.0, 0.6, 0.2), "g": 0.0, "fogo": true})
		if n.preso >= 0 and _rng.randf() < dt * 9.0:
			_faiscas.append({"p": p + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-16, -6)), "v": Vector2(_rng.randf_range(-20, 20), -20), "t": 0.0, "d": 0.3, "c": Color(1, 0.98, 0.85), "g": 60.0})
		if n.estado == "a_afundar" and _rng.randf() < dt * 16.0:
			_faiscas.append({"p": p + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-4, 5)), "v": Vector2(0, -6), "t": 0.0, "d": 0.8, "c": Color(0.85, 0.95, 0.97), "g": 0.0})
	for lista: Array in [_esteiras, _faiscas]:
		var k := lista.size() - 1
		while k >= 0:
			var f: Dictionary = lista[k]
			f["t"] = float(f["t"]) + dt
			f["p"] = (f["p"] as Vector2) + (f["v"] as Vector2) * dt
			if f.has("g"):
				f["v"] = (f["v"] as Vector2) + Vector2(0, float(f["g"]) * dt)
			if float(f["t"]) > float(f["d"]):
				lista.remove_at(k)
			k -= 1


# ---------- desenhar ----------

func _pintar(ci: CanvasItem) -> void:
	if b == null:
		return
	for e in _esteiras:
		var al := 1.0 - float(e["t"]) / float(e["d"])
		ci.draw_rect(Rect2((e["p"] as Vector2).round(), Vector2(3 if al > 0.5 else 2, 1)), Color(0.86, 0.95, 0.96, 0.75 * al))
	# escolhidos e para onde vão
	for i in sel:
		var n := b.navio(i)
		if not n.vivo():
			continue
		var p := Vector2(n.x, n.y * KY)
		for k in 40:
			var an := k * TAU / 40.0
			if k % 4 != 3:
				ci.draw_rect(Rect2((p + Vector2(cos(an) * (n.meio + 12.0), sin(an) * (n.meio + 12.0) * KY)).round(), Vector2.ONE), Color(1.0, 0.86, 0.45, 0.95))
		var o := b.navio(n.alvo)
		var fim := Vector2(o.x, o.y * KY) if o != null else (Vector2(n.ponto.x, n.ponto.y * KY) if n.ponto != Vector2.INF else Vector2.INF)
		if fim != Vector2.INF:
			var l := p.distance_to(fim)
			var q := 20.0
			while q < l:
				ci.draw_rect(Rect2(p.lerp(fim, q / l).round(), Vector2(2, 1)), Color(1.0, 0.42, 0.32, 0.85) if o != null else Color(1.0, 0.86, 0.45, 0.8))
				q += 9.0
	var coisas: Array[Dictionary] = []
	for n2 in b.navios:
		if n2.estado != "fundo":
			coisas.append({"y": n2.y, "n": n2})
	for pd in b.pedras:
		coisas.append({"y": pd["y"], "pd": pd})
	coisas.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return float(a["y"]) < float(c["y"]))
	for c in coisas:
		if c.has("pd"):
			var pd2: Dictionary = c["pd"]
			var pp := Vector2(pd2["x"], float(pd2["y"]) * KY)
			for k2 in 90:
				var a2 := k2 * TAU / 90.0
				var rr := float(pd2["r"]) + 8.0 + sin(_t * 1.8 + k2 * 0.9) * 2.5
				if (k2 * 7 + int(_t * 3.0)) % 5 != 0:
					ci.draw_rect(Rect2((pp + Vector2(cos(a2) * rr * 1.08, sin(a2) * rr * 0.62)).round(), Vector2(3, 1)), Color(0.90, 0.97, 0.97, 0.85))
			ci.draw_texture(Mapa.tex("serra_3"), (pp - Mapa.pe("serra_3")).round())
			continue
		_pintar_navio(ci, c["n"])
	for l in b.lacos:
		var a3 := b.navio(l[0])
		var c3 := b.navio(l[1])
		for k3: float in [-0.5, 0.0, 0.5]:
			var q1 := Vector2(a3.x + cos(a3.dir) * a3.meio * k3, (a3.y + sin(a3.dir) * a3.meio * k3) * KY - 9)
			var q2 := Vector2(c3.x + cos(c3.dir) * c3.meio * k3, (c3.y + sin(c3.dir) * c3.meio * k3) * KY - 9)
			ci.draw_line(q1.round(), q2.round(), Color("d8c08c"), 1.0)
	for s in b.salvas:
		var f := float(s["t"]) / float(s["d"])
		for k4 in int(s["n"]):
			var de := Vector2(float(s["x0"]) + sin(k4 * 5.1) * 16.0, float(s["y0"]) * KY - 12.0)
			var para := Vector2(float(s["x1"]) + sin(k4 * 3.7 + 1.0) * 22.0, float(s["y1"]) * KY - 6.0 + cos(k4 * 2.3) * 6.0)
			var g := clampf(f - k4 * 0.006, 0.0, 1.0)
			var al2 := sin(g * PI) * de.distance_to(para) * 0.20
			var z := de.lerp(para, g) - Vector2(0, al2)
			var g2 := minf(1.0, g + 0.03)
			var z2 := de.lerp(para, g2) - Vector2(0, sin(g2 * PI) * de.distance_to(para) * 0.20)
			ci.draw_line(z, z + (z2 - z).normalized() * 5.0, Color(0.96, 0.93, 0.80), 1.0)
	for h in _faiscas:
		var vida := 1.0 - float(h["t"]) / float(h["d"])
		if h.get("fogo", false):
			var cf := Color(1.0, 0.92, 0.5) if vida > 0.75 else (Color(1.0, 0.55, 0.15) if vida > 0.45 else Color(0.20, 0.18, 0.20, 0.6))
			var tm := 3.0 if vida > 0.45 else 4.0
			ci.draw_rect(Rect2((h["p"] as Vector2).round(), Vector2(tm, tm)), cf)
		else:
			ci.draw_rect(Rect2((h["p"] as Vector2).round(), Vector2(2, 1)), Color(h["c"], vida))


func _pintar_navio(ci: CanvasItem, n: BatalhaNaval.Navio) -> void:
	var dir := posmod(roundi(n.dir / (TAU / 16.0)), 16)
	var p := Vector2(n.x, n.y * KY + sin(_t * 1.5 + n.id * 1.9) * 1.3 * b.forca_vento)
	var alt := 112.0
	var cor := Color.WHITE
	if n.estado == "a_afundar":
		# vai descendo: corta-se a imagem à linha de água
		var f := n.t_fundo / 5.0
		alt = 112.0 - 24.0 - f * 66.0
		p.y += f * 40.0
		cor = Color(0.8, 0.85, 0.95)
	elif n.estado == "fugiu":
		cor = Color(0.6, 0.62, 0.68)
	ci.draw_texture_rect_region(Mapa.tex("navio_" + n.tipo), Rect2((p - Vector2(56, 84)).round(), Vector2(112, alt)), Rect2(dir * 112, int(reinos[n.dono]) * 112, 112, alt), cor)
	if n.lado != n.dono and n.vivo():
		# navio tomado: leva a bandeira de quem o tomou
		var eq: Dictionary = Tema.EQUIPAS[int(reinos[n.lado])]
		ci.draw_rect(Rect2((p + Vector2(-1, -66)).round(), Vector2(1, 14)), Color("3a2a1e"))
		ci.draw_rect(Rect2((p + Vector2(0, -66)).round(), Vector2(11, 7)), eq["cor"])
		ci.draw_rect(Rect2((p + Vector2(0, -64)).round(), Vector2(11, 2)), eq["clara"])


func _pintar_sobre(ci: CanvasItem) -> void:
	if b == null:
		return
	Tema.usar("salao")
	var ft := Tema.texto_forte
	var jan := get_viewport_rect().size
	for n in b.navios:
		if not n.vivo():
			continue
		var e := _para_ecra(n.p()) + Vector2(0, -n.meio * 0.6 * zoom - 34.0 * zoom)
		var eq: Dictionary = Tema.EQUIPAS[int(reinos[n.lado])]
		var txt := "%d" % int(n.gente)
		var r := Rect2(e + Vector2(-34, -18), Vector2(68, 26))
		ci.draw_rect(r, Color(eq["escura"], 0.86))
		ci.draw_rect(r, Color("ffd766") if n.id in sel else Color(eq["clara"], 0.9), false, 1.0)
		ci.draw_string(ft, r.position + Vector2(5, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.97, 0.94, 0.86))
		var m: String = {"abalroar": "»", "abordar": "#", "longe": "~", "fogo": "!"}.get(n.modo, "")
		ci.draw_string(ft, r.position + Vector2(54, 14), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.97, 0.86, 0.5))
		ci.draw_rect(Rect2(r.position + Vector2(4, 18), Vector2(60, 5)), Color(0.05, 0.05, 0.06))
		var fc := n.casco / n.casco_max
		ci.draw_rect(Rect2(r.position + Vector2(4, 18), Vector2(60 * fc, 5)), Tema.tom(fc * 100.0, 65.0, 35.0))
	if _caixa != Vector2.INF:
		var rb := Rect2(_caixa, Vector2.ZERO).expand(get_viewport().get_mouse_position())
		if rb.size.length() > 12.0:
			ci.draw_rect(rb, Color(1.0, 0.86, 0.45, 0.12))
			ci.draw_rect(rb, Color(1.0, 0.86, 0.45, 0.9), false, 1.0)
	# rosa dos ventos
	var c := Vector2(jan.x - 74, 128)
	ci.draw_circle(c, 40, Color(0.06, 0.07, 0.10, 0.62))
	ci.draw_arc(c, 40, 0, TAU, 40, Color("c98a4a"), 2.0)
	var u := Vector2.from_angle(b.vento)
	u = Vector2(u.x, u.y)
	var l := Vector2(-u.y, u.x)
	ci.draw_colored_polygon(PackedVector2Array([c + u * 31, c - u * 14 + l * 12, c - u * 6, c - u * 14 - l * 12]), Color("ffd766"))
	var tv := Lingua.t("vento")
	ci.draw_string(ft, c + Vector2(-ft.get_string_size(tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2.0, 56), tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.92, 0.80))
	var y := 106.0
	for a in _avisos:
		var al := clampf(7.0 - float(a["t"]), 0.0, 1.0)
		ci.draw_string_outline(ft, Vector2(18, y), a["txt"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0.04, 0.05, 0.06, 0.9 * al))
		ci.draw_string(ft, Vector2(18, y), a["txt"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Tema.LUZ if int(a["lado"]) == 0 else Tema.MAU_VIVO, al))
		y += 22.0
	if pausa and not b.acabou:
		var tp := Lingua.t("Em pausa · espaço para continuar")
		var w := Tema.pixel.get_string_size(tp, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		ci.draw_string_outline(Tema.pixel, Vector2((jan.x - w) / 2.0, 110), tp, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.05, 0.05, 0.07, 0.8))
		ci.draw_string(Tema.pixel, Vector2((jan.x - w) / 2.0, 110), tp, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffe9b0"))


func _acabar() -> void:
	Tema.usar("salao")
	var ganhou := b.vencedor == 0
	jogo.som.tocar("vitoria" if ganhou else "derrota", 0.9)
	for c in _fim_corpo.get_children():
		c.queue_free()
	_fim_corpo.add_child(ui._estandarte(Lingua.t("Vitória no mar!") if ganhou else Lingua.t("Derrota no mar"), ganhou))
	ui._estatuas(_fim, "cavaleiro" if ganhou else "morte", "cavaleiro" if ganhou else "morte", Color(1.12, 1.04, 0.9) if ganhou else Color(0.78, 0.74, 0.84))
	var tomados := 0
	var perdidos := 0
	for n in b.navios:
		if n.dono == 1 and n.lado == 0 and n.vivo():
			tomados += 1
		if n.dono == 0 and (n.lado == 1 or not n.vivo()) and n.tipo != "brulote":
			perdidos += 1
	_fim_corpo.add_child(ui._paragrafo(Lingua.t("Navios que tomaste: %d. Navios que perdeste: %d. Gente a salvo: %d de %d.") % [tomados, perdidos, int(b.gente_de(0)), int(b.gente_ini[0])], 17))
	var bt := ui._botao_ouro(Lingua.t("Voltar ao mapa"))
	bt.pressed.connect(func() -> void:
		_fim.visible = false
		mostrar(false)
		_ao_acabar.call())
	_fim_corpo.add_child(bt)
	_fim.visible = true
