class_name Mapa
extends Node2D
## O mapa do mundo, visto como a batalha: de cima e inclinado, em pixel art.
##
## Mostra o Mundo (scripts/regras/mundo.gd): o chão com rios, colinas, matas, estradas e campos lavrados,
## as povoações (scripts/jogo/edificios.gd) e as hostes, que andam com os mesmos bonecos da batalha.
## Rato: esquerdo escolhe a tua hoste; direito manda-a para onde clicaste, atrás de uma hoste inimiga ou para uma povoação.

signal aviso(texto: String, lado: int)
signal mudou                               ## a escolha ou o que está debaixo do rato mudou (para a interface)

const KY := Chao.KY
const ALT_PX := Chao.ALT_PX
const ZOOM_MAX := 4
const MARGEM := Vector2(220.0, 260.0)    ## à volta do mapa, para as árvores da orla e o céu

var m: Mundo
var pausa := false
var velocidade := 1.0                    ## horas de jogo por segundo
var zoom := 2
var zoom_min := 1
var centro := Vector2.ZERO               ## centro do ecrã, em pixels de arte
var escolhida := true                    ## a tua hoste está escolhida
var por_baixo := {}                      ## o que está debaixo do rato: {"hoste": id} ou {"pov": índice} ou {}
var ativo := false

var arte_org := Vector2.ZERO
var arte_tam := Vector2.ZERO
var _vista: SubViewport
var _forno: SubViewport
var _mundo: Node2D
var _chao: Sprite2D
var _vivos: Tela
var _ecra: Sprite2D
var _vinheta: Sprite2D
var _sobre: Tela
var _centro_alvo := Vector2.ZERO
var _tl := Vector2.ZERO
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _arrastar_meio := false
var _rato_ant := Vector2.ZERO
var _orla: Array[Dictionary] = []
var _arvores: Array[Dictionary] = []
var _enfeites: Array[Dictionary] = []
var _fumos: Array[Dictionary] = []
var _ultimo_clique := 0
var _rotulos: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()
	_vista = SubViewport.new()
	_vista.disable_3d = true
	_vista.transparent_bg = false
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vista.snap_2d_transforms_to_pixel = true
	_vista.size = Vector2i(720, 405)
	add_child(_vista)
	_mundo = Node2D.new()
	_vista.add_child(_mundo)
	_chao = Sprite2D.new()
	_chao.centered = false
	_mundo.add_child(_chao)
	_vivos = Tela.new()
	_vivos.pintor = _pintar_vivos
	_mundo.add_child(_vivos)
	_ecra = Sprite2D.new()
	_ecra.centered = false
	_ecra.texture = _vista.get_texture()
	_ecra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ecra)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.04, 0.09, 0.0), Color(0.03, 0.04, 0.09, 0.0), Color(0.03, 0.04, 0.09, 0.45)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.18, 0.5)
	_vinheta = Sprite2D.new()
	_vinheta.centered = false
	_vinheta.texture = gt
	add_child(_vinheta)
	_sobre = Tela.new()
	_sobre.pintor = _pintar_sobre
	add_child(_sobre)
	get_viewport().size_changed.connect(_ajustar_ecra)


## Prepara o mapa para um mundo novo (ou para o mesmo, depois de uma batalha).
func preparar(mundo: Mundo) -> void:
	var novo := m != mundo
	m = mundo
	if novo:
		arte_org = Vector2(-MARGEM.x, -MARGEM.y)
		arte_tam = Vector2(Mundo.LARG + MARGEM.x * 2.0, roundf(Mundo.ALT * KY) + MARGEM.y + 160.0)
		_montar()
		_cozer()
		_ajustar_ecra()
		var eu := m.jogador()
		if eu != null:
			centro = _p(eu.x, eu.y) + Vector2(0, -20)
			_centro_alvo = centro
	_ajustar_ecra()


# ---------- montar o cenário ----------

func _p(wx: float, wy: float) -> Vector2:
	return Vector2(wx, wy * KY - m.terreno.altura(wx, wy) * ALT_PX)


func _montar() -> void:
	var t := m.terreno
	var campo := Vector2(Mundo.LARG, Mundo.ALT)
	var sem := 4411
	# árvores das matas, mas não em cima das povoações nem das estradas
	_arvores.clear()
	for a in Chao.arvores_das_matas(t, sem):
		if _livre_de_obras(float(a["x"]), float(a["y"]), 26.0):
			_arvores.append(a)
	_orla = Chao.arvores_da_orla(t, campo, arte_org, arte_tam, sem)
	var todas := PackedVector2Array()
	for e in m.estradas:
		if not todas.is_empty():
			todas.append(Vector2(-99999, -99999))
		todas.append_array(_alisar(e))
	_enfeites.clear()
	for d in Chao.enfeites(t, campo, PackedVector2Array(), sem):
		if _livre_de_obras(float(d["x"]), float(d["y"]), 20.0):
			_enfeites.append(d)
	_rotulos.clear()
	for k in t.colinas:
		if k.has("nome"):
			_rotulos.append({"x": float(k["x"]), "y": float(k["y"]) + float(k["ry"]) * 0.3, "txt": String(k["nome"])})
	for f in t.florestas:
		if f.has("nome"):
			_rotulos.append({"x": float(f["x"]), "y": float(f["y"]), "txt": String(f["nome"])})
	_rotulos.append({"x": 2050.0, "y": t.rio_y(2050.0) + 10.0, "txt": String(t.rio.get("nome", "Rio"))})
	for v in t.vaus:
		if not v.get("ponte", false):
			_rotulos.append({"x": float(v["x"]), "y": float(v["y"]) + 50.0, "txt": String(v["nome"])})
	set_meta("estradas", todas)


func _livre_de_obras(x: float, y: float, folga: float) -> bool:
	for p in m.pov:
		var raio := 150.0 if p["tipo"] == "cidade" else (110.0 if p["tipo"] == "castelo" else 95.0)
		if Vector2(x, y - 30.0).distance_to(Vector2(float(p["x"]), float(p["y"]))) < raio:
			return false
	return not m.na_estrada(x, y, folga)


func _alisar(e: PackedVector2Array) -> PackedVector2Array:
	var pts := e
	for _v in 2:
		var novo := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			novo.append(pts[i].lerp(pts[i + 1], 0.25))
			novo.append(pts[i].lerp(pts[i + 1], 0.75))
		novo.append(pts[pts.size() - 1])
		pts = novo
	return pts


## Pinta uma vez o chão do mapa inteiro, com as árvores, as pedras e as povoações (que não mexem).
func _cozer() -> void:
	if _forno != null:
		_forno.queue_free()
	_forno = SubViewport.new()
	_forno.size = Vector2i(arte_tam)
	_forno.disable_3d = true
	_forno.transparent_bg = false
	_forno.render_target_update_mode = SubViewport.UPDATE_ONCE
	_forno.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var r := ColorRect.new()
	r.size = arte_tam
	var lavouras: Array[Vector4] = []
	for p in m.pov:
		var px := float(p["x"])
		var py := float(p["y"])
		match String(p["tipo"]):
			"cidade":
				lavouras.append(Vector4(px - 260.0, py + 40.0, 170.0, 110.0))
				lavouras.append(Vector4(px + 260.0, py + 30.0, 170.0, 110.0))
			"castelo":
				lavouras.append(Vector4(px + 170.0, py + 30.0, 120.0, 80.0))
			_:
				lavouras.append(Vector4(px + (110.0 if int(p["x"]) % 2 == 0 else -110.0), py + 50.0, 150.0, 95.0))
	var estradas: PackedVector2Array = get_meta("estradas")
	r.material = Chao.material(m.terreno, arte_org, arte_tam, Vector2(Mundo.LARG, Mundo.ALT), 7.0, estradas, 14.0, [], lavouras)
	_forno.add_child(r)
	var t := Tela.new()
	t.position = -arte_org
	t.pintor = _pintar_fixos
	_forno.add_child(t)
	add_child(_forno)
	_chao.texture = _forno.get_texture()
	_chao.position = arte_org


func _pintar_fixos(ci: CanvasItem) -> void:
	var atlas := Figuras.atlas
	for d0 in _enfeites:
		var pe0: Dictionary = Figuras.pecas[d0["peca"]]
		var r0: Rect2 = pe0["r"]
		var a0 := _p(d0["x"], d0["y"])
		ci.draw_texture_rect_region(atlas, Rect2((a0 - pe0["pe"]).round(), r0.size), r0)
	# a ponte
	for v in m.terreno.vaus:
		if v.get("ponte", false):
			var pt := Edificios.de("ponte", 0, 1)
			var a := _p(float(v["x"]), float(v["y"]) + 45.0)
			ci.draw_texture(pt["tex"], (a - (pt["pe"] as Vector2)).round())
	# árvores, aderecos e povoações, de trás para a frente
	var coisas: Array[Dictionary] = []
	for a2 in _arvores:
		coisas.append({"y": float(a2["y"]), "arv": a2})
	for a3 in _orla:
		coisas.append({"y": float(a3["y"]), "arv": a3})
	for i in m.pov.size():
		coisas.append({"y": float(m.pov[i]["y"]), "pov": i})
	coisas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	var sombra: Dictionary = Figuras.pecas["sombra_g"]
	for c in coisas:
		if c.has("arv"):
			var d: Dictionary = c["arv"]
			var peca: Dictionary = Figuras.pecas[d["peca"]]
			var r: Rect2 = peca["r"]
			var a4 := _p(d["x"], d["y"])
			if r.size.y > 14.0:
				var rs: Rect2 = sombra["r"]
				ci.draw_texture_rect_region(atlas, Rect2(a4.x - rs.size.x * 0.35, a4.y - rs.size.y * 0.45, rs.size.x, rs.size.y), rs, Color(1, 1, 1, 0.24))
			ci.draw_texture_rect_region(atlas, Rect2((a4 - peca["pe"]).round(), r.size), r)
		else:
			var i2: int = c["pov"]
			var p: Dictionary = m.pov[i2]
			var ed := Edificios.de(String(p["tipo"]), int(p["lado"]), i2 * 31 + 5)
			var a5 := _p(float(p["x"]), float(p["y"]))
			var tex: Texture2D = ed["tex"]
			# sombra comprida para a direita (o sol está a poente)
			ci.draw_texture_rect(tex, Rect2((a5 - (ed["pe"] as Vector2)).round() + Vector2(6, 4), tex.get_size()), false, Color(0, 0, 0, 0.18))
			ci.draw_texture(tex, (a5 - (ed["pe"] as Vector2)).round())


# ---------- câmara ----------

func _ajustar_ecra() -> void:
	if m == null:
		return
	var jan := get_viewport_rect().size
	zoom_min = clampi(ceili(maxf(jan.x / arte_tam.x, jan.y / arte_tam.y)), 1, ZOOM_MAX)
	zoom = clampi(zoom, zoom_min, ZOOM_MAX)
	var quer := Vector2i(ceili(jan.x / zoom) + 2, ceili(jan.y / zoom) + 2)
	if _vista.size != quer:
		_vista.size = quer
	_ecra.scale = Vector2(zoom, zoom)
	_vinheta.scale = jan / 256.0
	_posicionar()


func _posicionar() -> void:
	var jan := get_viewport_rect().size
	var vis := jan / zoom
	var lo := arte_org + vis / 2.0
	var hi := arte_org + arte_tam - vis / 2.0
	centro = centro.clamp(lo, hi) if lo.x <= hi.x and lo.y <= hi.y else arte_org + arte_tam / 2.0
	_centro_alvo = _centro_alvo.clamp(lo, hi) if lo.x <= hi.x and lo.y <= hi.y else centro
	_tl = centro - vis / 2.0
	var tli := _tl.floor()
	_mundo.position = -tli
	_ecra.position = -(_tl - tli) * zoom


func centrar_na_hoste() -> void:
	var eu := m.jogador()
	if eu != null:
		_centro_alvo = _p(eu.x, eu.y)


func ecra_para_arte(pos: Vector2) -> Vector2:
	return _tl + pos / zoom


func arte_para_ecra(a: Vector2) -> Vector2:
	return (a - _tl) * zoom


func ecra_para_mundo(pos: Vector2) -> Vector2:
	var a := ecra_para_arte(pos)
	var wy := a.y / KY
	for _i in 6:
		wy = (a.y + m.terreno.altura(a.x, wy) * ALT_PX) / KY
	return Vector2(a.x, wy)


func _zoom_em(pos: Vector2, sentido: int) -> void:
	var novo := clampi(zoom + sentido, zoom_min, ZOOM_MAX)
	if novo == zoom:
		return
	var a := ecra_para_arte(pos)
	zoom = novo
	_ajustar_ecra()
	var jan := get_viewport_rect().size
	centro = a - (pos - jan / 2.0) / zoom
	_centro_alvo = centro
	_posicionar()


# ---------- tempo ----------

func _process(delta: float) -> void:
	if m == null or not ativo:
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
	if d == Vector2.ZERO:
		d = Opcoes.empurrao_das_bordas(get_viewport())
	if d != Vector2.ZERO:
		_centro_alvo += d.normalized() * 700.0 * delta / zoom
	centro = centro.lerp(_centro_alvo, 1.0 - exp(-12.0 * delta))
	_posicionar()
	if not pausa and m.encontro.is_empty():
		m.passo(minf(delta, 0.1) * velocidade)
	_atualizar_fumos(delta)
	_ver_por_baixo()
	_vivos.queue_redraw()
	_sobre.queue_redraw()


func _atualizar_fumos(delta: float) -> void:
	for i in m.pov.size():
		var p := m.pov[i]
		if float(p["saque"]) > 0.0 and _rng.randf() < delta * 6.0:
			var a := _p(float(p["x"]) + _rng.randf_range(-45, 45), float(p["y"]) + _rng.randf_range(-40, 10))
			_fumos.append({"p": a + Vector2(0, -6), "t": 0.0, "v": Vector2(_rng.randf_range(2, 6), -_rng.randf_range(8, 14)), "fogo": _rng.randf() < 0.35})
	var k := _fumos.size() - 1
	while k >= 0:
		var f := _fumos[k]
		f["t"] = float(f["t"]) + delta
		f["p"] = (f["p"] as Vector2) + (f["v"] as Vector2) * delta
		if float(f["t"]) > 3.5:
			_fumos.remove_at(k)
		k -= 1


func _ver_por_baixo() -> void:
	var rato := get_viewport().get_mouse_position()
	var antes := por_baixo
	por_baixo = {}
	var melhor := 26.0
	for h in m.hostes:
		var e := arte_para_ecra(_p(h.x, h.y) + Vector2(0, -8))
		var d := e.distance_to(rato) / zoom
		if d < melhor:
			melhor = d
			por_baixo = {"hoste": h.id}
	if por_baixo.is_empty():
		var w := ecra_para_mundo(rato)
		var i := m.povoacao_em(w.x, w.y + 20.0, 85.0)
		if i >= 0:
			por_baixo = {"pov": i}
	if por_baixo != antes:
		mudou.emit()


# ---------- rato e teclado ----------

func _unhandled_input(ev: InputEvent) -> void:
	if m == null or not ativo:
		return
	if ev is InputEventMouseButton:
		var b := ev as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			_zoom_em(b.position, 1)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			_zoom_em(b.position, -1)
		elif b.button_index == MOUSE_BUTTON_MIDDLE:
			_arrastar_meio = b.pressed
			_rato_ant = b.position
		elif b.button_index == MOUSE_BUTTON_LEFT and b.pressed:
			_ver_por_baixo()
			var eu := m.jogador()
			escolhida = por_baixo.has("hoste") and eu != null and int(por_baixo["hoste"]) == eu.id
			if b.double_click and escolhida:
				centrar_na_hoste()
			mudou.emit()
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			_mandar(b.position)
	elif ev is InputEventMouseMotion and _arrastar_meio:
		var mm := ev as InputEventMouseMotion
		_centro_alvo -= mm.relative / zoom
		centro = _centro_alvo
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_SPACE:
				pausa = not pausa
				mudou.emit()
			KEY_1:
				velocidade = 1.0
				pausa = false
				mudou.emit()
			KEY_2:
				velocidade = 3.0
				pausa = false
				mudou.emit()
			KEY_3:
				velocidade = 8.0
				pausa = false
				mudou.emit()
			KEY_C:
				centrar_na_hoste()


func _mandar(pos: Vector2) -> void:
	var eu := m.jogador()
	if eu == null or not m.encontro.is_empty():
		return
	_ver_por_baixo()
	if por_baixo.has("hoste"):
		var h := m.hoste(int(por_baixo["hoste"]))
		if h != null and h.lado != eu.lado:
			m.mandar_perseguir(eu, h)
			aviso.emit(Lingua.t("A tua hoste vai atrás de %s.") % Lingua.t(h.nome), 0)
			mudou.emit()
			return
	if por_baixo.has("pov"):
		var i: int = por_baixo["pov"]
		m.mandar_para_povoacao(eu, i)
		aviso.emit(Lingua.t("A caminho de %s.") % Lingua.t(String(m.pov[i]["nome"])), 0)
		mudou.emit()
		return
	var w := ecra_para_mundo(pos)
	m.mandar(eu, w)
	if eu.caminho.is_empty():
		aviso.emit(Lingua.t("Não há caminho até lá."), 0)
	mudou.emit()


# ---------- desenhar o que mexe ----------

func _pintar_vivos(ci: CanvasItem) -> void:
	if m == null:
		return
	var atlas := Figuras.atlas
	var eu := m.jogador()
	# caminho da tua hoste: pegadas douradas até ao destino
	if eu != null and not eu.caminho.is_empty():
		var ant := Vector2(eu.x, eu.y)
		var resto := 0.0
		for q in eu.caminho:
			var seg := ant.distance_to(q)
			var k := resto
			while k < seg:
				var w := ant.lerp(q, k / seg)
				var a := _p(w.x, w.y).round()
				ci.draw_rect(Rect2(a, Vector2(2, 1)), Color(1.0, 0.86, 0.45, 0.85))
				k += 14.0
			resto = k - seg
			ant = q
		var fim := _p(ant.x, ant.y).round()
		var cor := Color(1.0, 0.86, 0.45)
		for i in range(-3, 4):
			ci.draw_rect(Rect2(fim + Vector2(i, i), Vector2.ONE), cor)
			ci.draw_rect(Rect2(fim + Vector2(i, -i), Vector2.ONE), cor)
	# as hostes, de trás para a frente
	var ordem := m.hostes.duplicate()
	ordem.sort_custom(func(a: Hoste, b: Hoste) -> bool: return a.y < b.y)
	for h: Hoste in ordem:
		_pintar_hoste(ci, atlas, h)
	# fumo das aldeias saqueadas
	for f in _fumos:
		var tt := float(f["t"])
		var pp := (f["p"] as Vector2).round()
		var al := clampf(1.0 - tt / 3.5, 0.0, 1.0)
		if bool(f["fogo"]) and tt < 0.6:
			ci.draw_rect(Rect2(pp, Vector2(2, 2)), Color(1.0, 0.6, 0.2, al))
		else:
			var tam := 2.0 + tt * 2.0
			ci.draw_rect(Rect2(pp - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), Color(0.24, 0.22, 0.22, 0.5 * al))


func _pintar_hoste(ci: CanvasItem, atlas: Texture2D, h: Hoste) -> void:
	var base := _p(h.x, h.y).round()
	var eq: Dictionary = Tema.EQUIPAS[h.lado]
	var sel := h.lado == 0 and escolhida
	var baixo: bool = int(por_baixo.get("hoste", -1)) == h.id
	# anel no chão
	var anel: Rect2 = Figuras.pecas["anel_c"]["r"]
	var cor_anel := Color(1.0, 0.86, 0.45, 0.95) if sel else Color(eq["clara"], 0.75 if baixo else 0.5)
	ci.draw_texture_rect_region(atlas, Rect2(base.x - 24, base.y - 5, 48, 12), anel, cor_anel)
	# bonecos: os tipos que mais pesam na hoste, em dois renques
	var tipos := h.tipos_por_homens()
	var vista := Figuras.FRENTE
	var cx := cos(h.dir)
	var cy := sin(h.dir)
	if absf(cx) > absf(cy) * 0.8:
		vista = Figuras.DIREITA if cx > 0.0 else Figuras.ESQUERDA
	elif cy < 0.0:
		vista = Figuras.COSTAS
	var lugares := [Vector2(-9, -3), Vector2(0, -5), Vector2(9, -3), Vector2(-5, 2), Vector2(5, 2)]
	var n := clampi(int(ceil(h.homens() / 120.0)), 1, 5)
	var sombra: Rect2 = Figuras.pecas["sombra_p"]["r"]
	var bonecos: Array[Dictionary] = []
	for i in n:
		var tipo: String = tipos[mini(i, tipos.size() - 1)] if not tipos.is_empty() else "levas"
		if tipo == "general" and i > 0:
			tipo = tipos[0]
		bonecos.append({"tipo": tipo, "o": lugares[i]})
	bonecos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["o"] as Vector2).y < (b["o"] as Vector2).y)
	# o estandarte atrás de todos
	var mastro := base + Vector2(1, -6)
	ci.draw_rect(Rect2(mastro + Vector2(0, -22), Vector2(1, 22)), Color("3a2a1e"))
	var ondula := 1 if (int(_t * 3.0 + h.id) % 2 == 0 and h.a_andar) else 0
	for yy in 6:
		for xx in 9:
			var c: Color = eq["escura"] if (yy % 4 != 2) else eq["clara"]
			if xx > 6 and yy > 3:
				continue
			ci.draw_rect(Rect2(mastro + Vector2(1 + xx, -22 + yy + (ondula if xx > 4 else 0)), Vector2.ONE), c)
	ci.draw_rect(Rect2(mastro + Vector2(0, -23), Vector2.ONE), Color("e8c66a"))
	for i2 in bonecos.size():
		var bo: Dictionary = bonecos[i2]
		var o: Vector2 = bo["o"]
		var ti := Figuras.indice_tipo(String(bo["tipo"]))
		var pose := Figuras.PARADO
		if h.a_andar:
			pose = Figuras.PASSO1 if int(_t * 5.0 + i2 * 0.7) % 2 == 0 else Figuras.PASSO2
		var orig := Figuras.origem(ti, h.lado, (h.id + i2) % Figuras.N_VAR, vista, pose)
		var pe := base + o
		ci.draw_texture_rect_region(atlas, Rect2(pe.x - 6, pe.y - 2, 13, 5), sombra, Color(1, 1, 1, 0.3))
		ci.draw_texture_rect_region(atlas, Rect2(pe - Figuras.PE, Vector2(Figuras.CL, Figuras.CA)), Rect2(orig, Vector2(Figuras.CL, Figuras.CA)))


## Por cima de tudo, no ecrã: nomes das povoações e dos sítios, e as placas das hostes.
func _pintar_sobre(ci: CanvasItem) -> void:
	if m == null or not ativo:
		return
	var f := Tema.pixel
	var ft := Tema.texto_forte
	var jan := get_viewport_rect().size
	for r in _rotulos:
		var e := arte_para_ecra(_p(float(r["x"]), float(r["y"])))
		if Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e):
			var txt := Lingua.t(String(r["txt"]))
			var tam := 13 + zoom * 2
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			ci.draw_string_outline(f, e - Vector2(w / 2.0, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.05, 0.07, 0.06, 0.55))
			ci.draw_string(f, e - Vector2(w / 2.0, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.93, 0.9, 0.78, 0.8))
	for i in m.pov.size():
		var p: Dictionary = m.pov[i]
		var e2 := arte_para_ecra(_p(float(p["x"]), float(p["y"])) + Vector2(0, 8))
		if not Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e2):
			continue
		var nome := Lingua.t(String(p["nome"]))
		var tam2 := 15 if p["tipo"] == "aldeia" else 19
		var w2 := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		var cor: Color = (Tema.EQUIPAS[int(p["lado"])]["clara"] as Color).lightened(0.35)
		var caixa := Rect2(e2 + Vector2(-w2 / 2.0 - 8, 2), Vector2(w2 + 16, tam2 + 8))
		ci.draw_rect(caixa, Color(0.06, 0.05, 0.05, 0.72))
		ci.draw_rect(caixa, Color(cor, 0.7), false, 1.0)
		ci.draw_string(f, caixa.position + Vector2(8, tam2 + 1), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, cor)
		if float(p["saque"]) > 0.0:
			var s := Lingua.t("saqueada")
			ci.draw_string(ft, caixa.position + Vector2(8, tam2 + 18), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.MAU_VIVO)
	for h in m.hostes:
		var e3 := arte_para_ecra(_p(h.x, h.y) + Vector2(0, -30))
		if not Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e3):
			continue
		var txt2 := "%s · %d" % [Lingua.t(h.nome), h.homens()]
		var w3 := ft.get_string_size(txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var eq: Dictionary = Tema.EQUIPAS[h.lado]
		var cx2 := Rect2(e3 + Vector2(-w3 / 2.0 - 6, -18), Vector2(w3 + 12, 20))
		ci.draw_rect(cx2, Color(eq["escura"], 0.88))
		ci.draw_rect(cx2, Color(1.0, 0.86, 0.45) if (h.lado == 0 and escolhida) else Color(eq["clara"], 0.9), false, 1.0)
		ci.draw_string(ft, cx2.position + Vector2(6, 15), txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.97, 0.94, 0.86))
		if h.descanso > 0.0:
			ci.draw_string(ft, cx2.position + Vector2(6, 34), Lingua.t("a refazer-se"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.AVISO_VIVO)
