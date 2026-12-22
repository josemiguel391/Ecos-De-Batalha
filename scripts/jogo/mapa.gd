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
const MARGEM := Vector2(90.0, 300.0)    ## à volta do mapa, para as árvores da orla e o céu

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
var a_mandar_batedor := false            ## o próximo clique escolhe para onde vão os batedores
var mini_tex: ImageTexture               ## o mapa inteiro em pequeno, para o canto do ecrã
var mini_mat := ShaderMaterial.new()      ## o mesmo nevoeiro, para o mapa pequeno
var _nevoa: ColorRect
var _tex_exp: Array = []
var _tex_vis: Array = []
var _vis_ant := PackedByteArray()
var _passa := 1.0
var _tapa: Array[Dictionary] = []
var _azulejo := -1                       ## que pedaço do chão se está a pintar (-1 = já está tudo)
var _forno_r: ColorRect
var _forno_t: Tela
var _nuvens: Tela
var _nuvem_tex: ImageTexture
var _luzes: Tela
var _halo: GradientTexture2D
var _prox_nevoa := 0.0
var _prox_brilho := 0.0
var _brilhos: Array[Dictionary] = []

const MOINHOS := [Vector2(3330, 3470), Vector2(4690, 2890), Vector2(6090, 3330), Vector2(3990, 3790), Vector2(4560, 3930)]
static var _tex := {}


static func tex(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://imagens/%s.png" % nome)
	return _tex[nome]


static func pe(nome: String) -> Vector2:
	return Modelos.M[nome]["pe"]


## Pontas dos telhados da capital onde há flâmulas ao vento, a contar da porta (em pixels).
const FLAMULAS := [Vector2(0, -437), Vector2(-34, -142), Vector2(34, -142), Vector2(-180, -219), Vector2(180, -219), Vector2(-158, -251), Vector2(158, -251)]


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
	_nuvens = Tela.new()
	_nuvens.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_nuvens.pintor = _pintar_nuvens
	_mundo.add_child(_nuvens)
	_nevoa = ColorRect.new()
	_nevoa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/jogo/nevoa.gdshader")
	_nevoa.material = mat
	mini_mat.shader = mat.shader
	mini_mat.set_shader_parameter("simples", 1.0)
	_mundo.add_child(_nevoa)
	_vivos = Tela.new()
	_vivos.pintor = _pintar_vivos
	_mundo.add_child(_vivos)
	# as luzes acesas somam-se por cima, sem levarem com o escuro da noite
	_luzes = Tela.new()
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luzes.material = soma
	_luzes.pintor = _pintar_luzes
	_vista.add_child(_luzes)
	var gh := Gradient.new()
	gh.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gh.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	_halo = GradientTexture2D.new()
	_halo.gradient = gh
	_halo.width = 48
	_halo.height = 48
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_fazer_nuvens()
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
		mini_tex = null
		_tex_exp = []
		_tex_vis = []
		_nevoa.position = arte_org
		_nevoa.size = arte_tam
		var mat := _nevoa.material as ShaderMaterial
		mat.set_shader_parameter("origem", arte_org)
		mat.set_shader_parameter("tamanho", arte_tam)
		mat.set_shader_parameter("mundo", Vector2(Mundo.NX, Mundo.NY) * Mundo.CEL)
		mat.set_shader_parameter("ky", KY)
		var eu := m.jogador()
		if eu != null:
			centro = _p(eu.x, eu.y) + Vector2(0, -135)
			_centro_alvo = centro
	a_mandar_batedor = false
	_atualizar_nevoa(1.0)
	_ajustar_ecra()


## Dá ao nevoeiro o que o mundo diz que se vê. Só muda quando o mundo muda; a passagem é feita no shader.
func _atualizar_nevoa(peso: float) -> void:
	var mat := _nevoa.material as ShaderMaterial
	_passa = minf(1.0, _passa + peso)
	if (_passa >= 1.0 and m.visivel != _vis_ant) or _tex_exp.is_empty():
		_vis_ant = m.visivel.duplicate()
		var e := ImageTexture.create_from_image(Image.create_from_data(Mundo.NX, Mundo.NY, false, Image.FORMAT_L8, m.explorado))
		var v := ImageTexture.create_from_image(Image.create_from_data(Mundo.NX, Mundo.NY, false, Image.FORMAT_L8, m.visivel))
		_tex_exp = [_tex_exp[1], e] if not _tex_exp.is_empty() else [e, e]
		_tex_vis = [_tex_vis[1], v] if not _tex_vis.is_empty() else [v, v]
		_passa = 0.0
		for mt: ShaderMaterial in [mat, mini_mat]:
			mt.set_shader_parameter("exp_a", _tex_exp[0])
			mt.set_shader_parameter("exp_b", _tex_exp[1])
			mt.set_shader_parameter("vis_a", _tex_vis[0])
			mt.set_shader_parameter("vis_b", _tex_vis[1])
	mat.set_shader_parameter("passa", _passa)
	mini_mat.set_shader_parameter("passa", _passa)


func _fazer_nuvens() -> void:
	var fn := FastNoiseLite.new()
	fn.seed = 5
	fn.frequency = 0.008
	fn.fractal_octaves = 4
	var ni := fn.get_seamless_image(512, 320)
	var im := Image.create(512, 320, false, Image.FORMAT_RGBA8)
	for y in 320:
		for x in 512:
			var v := ni.get_pixel(x, y).r + (0.02 if (x + y) % 2 == 0 else -0.02)
			if v > 0.60:
				im.set_pixel(x, y, Color(0.04, 0.08, 0.16, 0.17))
	_nuvem_tex = ImageTexture.create_from_image(im)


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
			_arvores.append(_da_regiao(a))
	_orla.clear()
	for a2 in Chao.arvores_da_orla(t, campo, arte_org, arte_tam, sem):
		var rg := Mundo.regiao(clampf(a2["x"], 0.0, Mundo.LARG), clampf(a2["y"], 0.0, Mundo.ALT))
		if rg != 3 and not Mundo.no_mar(float(a2["x"]) - 26.0, a2["y"]):
			_orla.append(_da_regiao(a2, rg))
	var todas := PackedVector2Array()
	for e in m.estradas:
		if not todas.is_empty():
			todas.append(Vector2(-99999, -99999))
		todas.append_array(_alisar(e))
	_enfeites.clear()
	for d in Chao.enfeites(t, campo, PackedVector2Array(), sem, 700):
		if Mundo.regiao(d["x"], d["y"]) in [1, 3]:
			continue
		if _livre_de_obras(float(d["x"]), float(d["y"]), 20.0):
			_enfeites.append(d)
	_rotulos.clear()
	for k in t.colinas:
		if k.has("nome"):
			_rotulos.append({"x": float(k["x"]), "y": float(k["y"]) + float(k["ry"]) * 0.3, "txt": String(k["nome"])})
	for f in t.florestas:
		if f.has("nome"):
			_rotulos.append({"x": float(f["x"]), "y": float(f["y"]), "txt": String(f["nome"])})
	for lu: Dictionary in Mundo.LUGARES:
		_rotulos.append({"x": lu["x"], "y": lu["y"], "txt": lu["nome"], "vale": true})
	for sr: Dictionary in Mundo.PAISAGEM:
		if sr.has("nome"):
			_rotulos.append({"x": sr["x"], "y": float(sr["y"]) + 60.0, "txt": sr["nome"]})
	_tapa.clear()
	for sr2: Dictionary in Mundo.PAISAGEM:
		_tapa.append({"y": sr2["y"], "tex": tex(sr2["m"]), "o": (_p(sr2["x"], sr2["y"]) - pe(sr2["m"])).round()})
	for pv in m.pov:
		if pv["tipo"] != "aldeia":
			_tapa.append({"y": float(pv["y"]) - 40.0, "tex": tex(pv["modelo"]), "o": (_p(pv["x"], pv["y"]) - pe(pv["modelo"])).round()})
	_rotulos.append({"x": 4050.0, "y": t.rio_y(4050.0) + 10.0, "txt": String(t.rio.get("nome", "Rio"))})
	for v in t.vaus:
		if not v.get("ponte", false):
			_rotulos.append({"x": float(v["x"]), "y": float(v["y"]) + 50.0, "txt": String(v["nome"])})
	set_meta("estradas", todas)


## Troca uma árvore pela que cresce naquela terra: pinheiros nevados, ramos secos, palmeiras, cerejeiras ou ciprestes.
func _da_regiao(a: Dictionary, rg: int = -1) -> Dictionary:
	if rg < 0:
		rg = Mundo.regiao(a["x"], a["y"])
	var s := absi(int(float(a["x"]) * 7.0 + float(a["y"]) * 3.0))
	var copa: int = [0, 4, 5, 3, 2, 1][rg]
	if copa > 0 and (s % 10 < 8 or rg in [1, 2, 3]):
		a["copa"] = "copas_%d" % copa
		a["col"] = s % 3
	return a


func _livre_de_obras(x: float, y: float, folga: float) -> bool:
	if Mundo.no_mar(x - 26.0, y) or Mundo.na_serra(x, y, -8.0) or Mundo.na_cidade(x, y, 24.0, true) >= 0:
		return false
	for mo: Vector2 in MOINHOS:
		if mo.distance_to(Vector2(x, y)) < 40.0:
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
	# pinta-se aos pedaços, um por imagem: o mapa inteiro de uma vez era demais para placas fracas
	_forno.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_forno.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_forno.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var r := ColorRect.new()
	_forno_r = r
	var lavouras: Array[Vector4] = []
	for p in m.pov:
		var px := float(p["x"])
		var py := float(p["y"])
		var rg := Mundo.regiao(px, py)
		if rg == 1 or rg == 2:
			continue            # na neve e na cinza não se lavra
		match String(p["tipo"]):
			"cidade":
				lavouras.append(Vector4(px - 330.0, py + 60.0, 190.0, 120.0))
				lavouras.append(Vector4(px + 360.0, py + 70.0, 170.0, 120.0))
				lavouras.append(Vector4(px + 40.0, py + 230.0, 220.0, 100.0))
			"vila":
				lavouras.append(Vector4(px + 230.0, py + 40.0, 130.0, 90.0))
			_:
				lavouras.append(Vector4(px + (110.0 if int(p["x"]) % 20 == 0 else -110.0), py + 50.0, 150.0, 95.0))
	var estradas: PackedVector2Array = get_meta("estradas")
	r.material = Chao.material(m.terreno, arte_org, arte_tam, Vector2(Mundo.LARG, Mundo.ALT), 7.0, estradas, 14.0, [], lavouras, Mundo.REGIOES)
	_forno.add_child(r)
	var t := Tela.new()
	t.position = -arte_org
	t.pintor = _pintar_fixos
	t.visible = false
	_forno_t = t
	_azulejo = 0
	_forno.add_child(t)
	add_child(_forno)
	_chao.texture = _forno.get_texture()
	_chao.position = arte_org


const PEDACO := Vector2(1024, 512)


## Pinta o pedaço seguinte do chão; no fim, as árvores e as cidades por cima.
func _cozer_mais() -> void:
	if _azulejo < 0:
		return
	var nx := ceili(arte_tam.x / PEDACO.x)
	var ny := ceili(arte_tam.y / PEDACO.y)
	_forno.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _azulejo > 0:
		_forno.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	if _azulejo < nx * ny:
		@warning_ignore("integer_division")
		var o := Vector2(_azulejo % nx, _azulejo / nx) * PEDACO
		_forno_r.position = o
		_forno_r.size = PEDACO.min(arte_tam - o)
		var mt := _forno_r.material as ShaderMaterial
		mt.set_shader_parameter("origem", arte_org + o)
		mt.set_shader_parameter("tamanho", _forno_r.size)
		_azulejo += 1
	else:
		_forno_r.visible = false
		_forno_t.visible = true
		_forno_t.queue_redraw()
		_azulejo = -1
		_cozido_em = Engine.get_process_frames()


func a_cozer() -> bool:
	return _azulejo >= 0 or mini_tex == null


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
	for sr: Dictionary in Mundo.PAISAGEM:
		coisas.append({"y": float(sr["y"]) + (Modelos.M[sr["m"]]["raio"] as Vector2).y * 0.4, "serra": sr})
	coisas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	var sombra: Dictionary = Figuras.pecas["sombra_g"]
	for c in coisas:
		if c.has("arv"):
			var d: Dictionary = c["arv"]
			if d.has("copa"):
				var ac := _p(d["x"], d["y"])
				ci.draw_texture_rect_region(tex(d["copa"]), Rect2((ac - pe(d["copa"])).round(), Vector2(42, 62)), Rect2(int(d["col"]) * 42, 0, 42, 62))
				continue
			var peca: Dictionary = Figuras.pecas[d["peca"]]
			var r: Rect2 = peca["r"]
			var a4 := _p(d["x"], d["y"])
			if r.size.y > 14.0:
				var rs: Rect2 = sombra["r"]
				ci.draw_texture_rect_region(atlas, Rect2(a4.x - rs.size.x * 0.35, a4.y - rs.size.y * 0.45, rs.size.x, rs.size.y), rs, Color(1, 1, 1, 0.24))
			ci.draw_texture_rect_region(atlas, Rect2((a4 - peca["pe"]).round(), r.size), r)
		elif c.has("serra"):
			var se: Dictionary = c["serra"]
			ci.draw_texture(tex(se["m"]), (_p(se["x"], se["y"]) - pe(se["m"])).round())
		else:
			var i2: int = c["pov"]
			var p: Dictionary = m.pov[i2]
			ci.draw_texture(tex(p["modelo"]), (_p(float(p["x"]), float(p["y"])) - pe(p["modelo"])).round())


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
	if not pausa and m.encontro.is_empty() and not a_cozer():
		m.passo(minf(delta, 0.1) * velocidade)
	_atualizar_fumos(delta)
	_prox_nevoa -= delta
	if _prox_nevoa <= 0.0:
		_prox_nevoa = 0.12
		_atualizar_nevoa(0.35)
	(_nevoa.material as ShaderMaterial).set_shader_parameter("tempo", _t)
	_cozer_mais()
	if mini_tex == null and _azulejo < 0 and Engine.get_process_frames() > _cozido_em + 3:
		var im := _forno.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im = im.get_region(Rect2i(Vector2i(-arte_org), Vector2i(int(Mundo.LARG), int(Mundo.ALT * KY))))
		im.resize(MINI.x, MINI.y, Image.INTERPOLATE_LANCZOS)
		mini_tex = ImageTexture.create_from_image(im)
	# com o tempo a correr depressa, o dia e a noite notam-se menos, para o ecrã não andar a piscar
	_forca_noite = lerpf(_forca_noite, 0.3 if velocidade > 4.0 and not pausa else (0.8 if velocidade > 2.0 else 1.0), 1.0 - exp(-3.0 * delta))
	_mundo.modulate = Color.WHITE.lerp(cor_da_hora(m.hora_do_dia()), _forca_noite)
	_luzes.position = _mundo.position
	_nuvens.queue_redraw()
	_luzes.queue_redraw()
	_ver_por_baixo()
	_vivos.queue_redraw()
	_sobre.queue_redraw()


const MINI := Vector2i(288, 90)
var _cozido_em := 0
var _forca_noite := 1.0

const HORAS := [[0.0, Color(0.44, 0.50, 0.80)], [4.5, Color(0.44, 0.50, 0.80)], [6.5, Color(0.92, 0.76, 0.78)], [8.5, Color(1, 1, 1)],
	[16.5, Color(1, 1, 1)], [18.8, Color(1.06, 0.83, 0.66)], [20.6, Color(0.60, 0.56, 0.80)], [22.0, Color(0.44, 0.50, 0.80)], [24.0, Color(0.44, 0.50, 0.80)]]


## A luz do dia: branca à tarde, dourada ao pôr do sol, azul de noite (sem nunca escurecer demais).
static func cor_da_hora(h: float) -> Color:
	for i in HORAS.size() - 1:
		if h <= float(HORAS[i + 1][0]):
			var k := (h - float(HORAS[i][0])) / (float(HORAS[i + 1][0]) - float(HORAS[i][0]))
			return (HORAS[i][1] as Color).lerp(HORAS[i + 1][1], k)
	return HORAS[0][1]


## 0 de dia, 1 de noite fechada.
static func noite(h: float) -> float:
	return clampf((h - 17.8) / 2.6, 0.0, 1.0) if h > 12.0 else clampf((7.2 - h) / 2.0, 0.0, 1.0)


func _pintar_nuvens(ci: CanvasItem) -> void:
	if m == null:
		return
	var vis := Rect2(-_mundo.position, Vector2(_vista.size))
	var des := Vector2(_t * 7.0, _t * 1.6).floor()
	ci.draw_texture_rect_region(_nuvem_tex, vis, Rect2(vis.position - des, vis.size))
	# reflexos a tremeluzir no rio
	for b in _brilhos:
		var f := sin(PI * float(b["t"]) / 1.1)
		if f > 0.3:
			var w := roundf(2.0 + f * 5.0)
			ci.draw_rect(Rect2((b["p"] as Vector2) - Vector2(floorf(w / 2.0), 0), Vector2(w, 1)), Color(1.0, 0.97, 0.86, 0.75 * f))


func _pintar_luzes(ci: CanvasItem) -> void:
	if m == null:
		return
	var n := noite(m.hora_do_dia()) * _forca_noite
	if n <= 0.01:
		return
	var vis := Rect2(-_mundo.position, Vector2(_vista.size)).grow(420.0)
	for i in m.pov.size():
		var p := m.pov[i]
		if float(p["saque"]) > 0.0 or not m.conhecido(p["x"], p["y"]):
			continue
		var a := _p(p["x"], p["y"])
		var treme := 0.94 + 0.06 * sin(_t * 5.0 + i * 2.0)
		if not vis.has_point(a):
			continue
		var mo: Dictionary = Modelos.M[p["modelo"]]
		if mo["luzes"]:
			ci.draw_texture(tex(String(p["modelo"]) + "_luzes"), (a - pe(p["modelo"])).round(), Color(1, 1, 1, 0.62 * n))
		if p.has("capital"):
			_clarao(ci, a + Vector2(0, -300), 78.0, 0.42 * n * treme)
			_clarao(ci, a + Vector2(0, -196), 90.0, 0.20 * n)
			for q: Vector2 in [Vector2(-140, -110), Vector2(140, -110), Vector2(-85, -75), Vector2(85, -75), Vector2(0, -58)]:
				_clarao(ci, a + q, 60.0, 0.22 * n * treme)
		elif p["tipo"] == "aldeia":
			_clarao(ci, a + Vector2(0, -26), 60.0, 0.24 * n * treme)
		else:
			var ra: Vector2 = mo["raio"]
			for q2: Vector2 in [Vector2(-0.6, -0.55), Vector2(0.6, -0.55), Vector2(0, -0.3), Vector2(0, -1.3)]:
				_clarao(ci, a + Vector2(ra.x * q2.x, ra.y * q2.y), ra.x * 0.42, 0.22 * n * treme)
	for sr: Dictionary in Mundo.PAISAGEM:
		if Modelos.M[sr["m"]]["luzes"] and m.conhecido(sr["x"], sr["y"]):
			var a7 := _p(sr["x"], sr["y"])
			if vis.has_point(a7):
				ci.draw_texture(tex(String(sr["m"]) + "_luzes"), (a7 - pe(sr["m"])).round(), Color(1, 1, 1, 0.75 * n))
				if sr["m"] == "farol":
					_clarao(ci, a7 + Vector2(0, -127), 130.0, 0.6 * n)
				elif sr["m"] == "arvore_mae":
					_clarao(ci, a7 + Vector2(0, -150), 120.0, 0.12 * n)
				elif sr["m"] == "vulcao":
					_clarao(ci, a7 + Vector2(0, -95), 100.0, 0.5 * n * (0.85 + 0.15 * sin(_t * 3.0)))
	for h in m.hostes:
		if h.a_vista:
			_clarao(ci, _p(h.x, h.y) + Vector2(0, -6), 34.0, 0.34 * n * (0.9 + 0.1 * sin(_t * 9.0 + h.id)))


func _clarao(ci: CanvasItem, p: Vector2, raio: float, forca: float) -> void:
	ci.draw_texture_rect(_halo, Rect2((p - Vector2(raio, raio * 0.8)).round(), Vector2(raio * 2.0, raio * 1.6)), false, Color(1.0, 0.68, 0.32, forca))


func _atualizar_fumos(delta: float) -> void:
	_prox_brilho -= delta
	if _prox_brilho <= 0.0:
		_prox_brilho = 0.05
		var bx := ecra_para_arte(Vector2(_rng.randf() * get_viewport_rect().size.x, 0)).x
		if bx > 0.0 and bx < Mundo.LARG:
			var by := m.terreno.rio_y(bx) + _rng.randf_range(-24, 24)
			_brilhos.append({"p": Vector2(bx, by * KY).round(), "t": 0.0})
	var kb := _brilhos.size() - 1
	while kb >= 0:
		_brilhos[kb]["t"] = float(_brilhos[kb]["t"]) + delta
		if float(_brilhos[kb]["t"]) > 1.1:
			_brilhos.remove_at(kb)
		kb -= 1
	# o vulcão e as forjas de Korvath deitam fumo escuro
	if _rng.randf() < delta * 5.0:
		var fonte := _rng.randi_range(0, 2)
		var o := _p(4980, 960) + Vector2(_rng.randf_range(-16, 16), -118) if fonte == 0 else _p(4300, 1430) + Vector2((-82.0 if fonte == 1 else 82.0) + _rng.randf_range(-9, 9), -218)
		_fumos.append({"p": o, "t": 0.0, "v": Vector2(_rng.randf_range(4, 9), -_rng.randf_range(12, 18)), "fogo": _rng.randf() < 0.2})
	# lareiras acesas na capital
	if _rng.randf() < delta * 2.2:
		var cp := m.pov[0]
		var lados := -1.0 if _rng.randf() < 0.5 else 1.0
		_fumos.append({"p": _p(cp["x"], cp["y"]) + Vector2(lados * _rng.randf_range(70, 160), -_rng.randf_range(80, 160)), "t": 0.0,
			"v": Vector2(_rng.randf_range(2, 5), -_rng.randf_range(6, 10)), "fogo": false, "claro": true})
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
		if not h.a_vista:
			continue
		var e := arte_para_ecra(_p(h.x, h.y) + Vector2(0, -8))
		var d := e.distance_to(rato) / zoom
		if d < melhor:
			melhor = d
			por_baixo = {"hoste": h.id}
	if por_baixo.is_empty():
		var w := ecra_para_mundo(rato)
		var i := m.povoacao_em(w.x, w.y + 20.0, 85.0)
		if i >= 0 and m.conhecido(m.pov[i]["x"], m.pov[i]["y"]):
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
		elif a_mandar_batedor and b.pressed and (b.button_index == MOUSE_BUTTON_LEFT or b.button_index == MOUSE_BUTTON_RIGHT):
			a_mandar_batedor = false
			if m.mandar_batedor(ecra_para_mundo(b.position)):
				aviso.emit(Lingua.t("Os batedores partiram."), 0)
			else:
				aviso.emit(Lingua.t("Não há caminho até lá."), 0)
			mudou.emit()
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
			KEY_B:
				pedir_batedor()


func pedir_batedor() -> void:
	if a_mandar_batedor:
		a_mandar_batedor = false
	elif m.batedores_livres() > 0:
		a_mandar_batedor = true
		aviso.emit(Lingua.t("Clica no mapa para dizer aos batedores onde ir."), 0)
	else:
		aviso.emit(Lingua.t("Não tens batedores livres."), 0)
	mudou.emit()


## Leva a câmara para um ponto do mapa pequeno (0 a 1 em cada direção).
func ir_para_mini(q: Vector2) -> void:
	_centro_alvo = Vector2(q.x * Mundo.LARG, q.y * Mundo.ALT * KY)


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
	# caminho dos batedores
	for bt in m.batedores:
		var an := Vector2(bt["x"], bt["y"])
		for q2: Vector2 in bt["caminho"]:
			var sg := an.distance_to(q2)
			var k2 := 8.0
			while k2 < sg:
				var w2 := an.lerp(q2, k2 / sg)
				ci.draw_rect(Rect2(_p(w2.x, w2.y).round(), Vector2.ONE), Color(0.62, 0.86, 1.0, 0.8))
				k2 += 18.0
			an = q2
	for mo: Vector2 in MOINHOS:
		if m.conhecido(mo.x, mo.y):
			_pintar_moinho(ci, mo)
	# onde foram vistas pela última vez as hostes que já não se veem
	for hv in m.hostes:
		if not hv.a_vista and hv.visto_h > -900.0 and m.hora - hv.visto_h < 72.0:
			var pv := _p(hv.visto.x, hv.visto.y).round()
			ci.draw_texture_rect_region(atlas, Rect2(pv.x - 24, pv.y - 5, 48, 12), Figuras.pecas["anel_c"]["r"], Color(1.0, 0.55, 0.45, 0.35))
	# o que anda, de trás para a frente; o que passa por trás de uma serra ou da capital fica tapado
	var ordem: Array[Dictionary] = []
	for h in m.hostes:
		if h.a_vista:
			ordem.append({"y": h.y, "x": h.x, "h": h})
	for bt2 in m.batedores:
		ordem.append({"y": bt2["y"], "x": bt2["x"], "b": bt2})
	var cp := m.pov[0]
	for tp in _tapa:
		for q3 in ordem:
			if q3.has("tex") or float(q3["y"]) >= float(tp["y"]):
				continue
			var a3 := _p(q3["x"], q3["y"])
			if Rect2(tp["o"], (tp["tex"] as Texture2D).get_size()).intersects(Rect2(a3 - Vector2(16, 34), Vector2(32, 36))):
				ordem.append(tp)
				break
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	for q4 in ordem:
		if q4.has("h"):
			_pintar_hoste(ci, atlas, q4["h"])
		elif q4.has("b"):
			_pintar_batedor(ci, atlas, q4["b"])
		else:
			ci.draw_texture(q4["tex"], q4["o"])
	# flâmulas e pássaros da capital
	var ac := _p(cp["x"], cp["y"]).round()
	for i5 in FLAMULAS.size():
		var fl: Vector2 = ac + FLAMULAS[i5]
		var comp := 13 if i5 == 0 else 8
		ci.draw_rect(Rect2(fl + Vector2(0, -4), Vector2(1, 9)), Color("6b4519"))
		for xx in comp:
			var on := roundf(sin(_t * 6.0 - xx * 0.75 + i5) * minf(1.6, xx * 0.25))
			var al := maxf(1.0, roundf((6.0 if i5 == 0 else 4.0) * (1.0 - float(xx) / comp)))
			ci.draw_rect(Rect2(fl + Vector2(1 + xx, -4 + on), Vector2(1, al)), Color("3c6fb8") if xx % 5 != 2 else Color("f4cb5c"))
	for i6 in 9:
		var an6 := _t * (0.35 + 0.03 * (i6 % 3)) + i6 * 0.7
		var pa := (ac + Vector2(cos(an6) * (70.0 + i6 * 7.0), -330.0 + sin(an6) * 26.0 + i6 * 5.0)).round()
		var bate := int(_t * 7.0 + i6 * 1.7) % 3
		var cb := Color(0.10, 0.10, 0.16)
		ci.draw_rect(Rect2(pa, Vector2(1, 1)), cb)
		ci.draw_rect(Rect2(pa + Vector2(-2, -1 if bate == 0 else (0 if bate == 1 else 1)), Vector2(2, 1)), cb)
		ci.draw_rect(Rect2(pa + Vector2(1, -1 if bate == 0 else (0 if bate == 1 else 1)), Vector2(2, 1)), cb)
	# fumo das aldeias saqueadas
	for f in _fumos:
		var tt := float(f["t"])
		var pp := (f["p"] as Vector2).round()
		var al := clampf(1.0 - tt / 3.5, 0.0, 1.0)
		if bool(f["fogo"]) and tt < 0.6:
			ci.draw_rect(Rect2(pp, Vector2(2, 2)), Color(1.0, 0.6, 0.2, al))
		else:
			var tam := roundf(2.0 + tt * 2.0)
			if f.get("claro", false):
				ci.draw_rect(Rect2(pp - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), Color(0.86, 0.86, 0.90, 0.30 * al))
				continue
			ci.draw_rect(Rect2(pp - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), Color(0.24, 0.22, 0.22, 0.5 * al))


func _pintar_batedor(ci: CanvasItem, atlas: Texture2D, b: Dictionary) -> void:
	var base := _p(b["x"], b["y"]).round()
	var d := float(b["dir"])
	var anda := not (b["caminho"] as PackedVector2Array).is_empty()
	var vista := Figuras.DIREITA if cos(d) > 0.0 else Figuras.ESQUERDA
	if absf(cos(d)) < 0.45:
		vista = Figuras.COSTAS if sin(d) < 0.0 else Figuras.FRENTE
	ci.draw_texture_rect_region(atlas, Rect2(base.x - 12, base.y - 3, 24, 7), Figuras.pecas["anel_c"]["r"], Color(0.62, 0.86, 1.0, 0.8))
	var pose := Figuras.PARADO
	if anda:
		pose = Figuras.PASSO1 if int(_t * 8.0) % 2 == 0 else Figuras.PASSO2
	var o := Figuras.origem(Figuras.indice_tipo("cavalaria"), 0, int(b["id"]) % Figuras.N_VAR, vista, pose)
	ci.draw_texture_rect_region(atlas, Rect2(base - Figuras.PE, Vector2(Figuras.CL, Figuras.CA)), Rect2(o, Vector2(Figuras.CL, Figuras.CA)))


## Um moinho de vento: corpo caiado, telhado de colmo e quatro velas a rodar.
func _pintar_moinho(ci: CanvasItem, w: Vector2) -> void:
	var b := _p(w.x, w.y).round()
	ci.draw_rect(Rect2(b + Vector2(-8, -3), Vector2(22, 5)), Color(0.04, 0.09, 0.14, 0.32))
	for y in 22:
		var meia := 5 + int(y > 9) + int(y > 17)
		var yy := b.y - 22 + y
		ci.draw_rect(Rect2(b.x - meia - 1, yy, meia * 2 + 2, 1), Color("231c24"))
		ci.draw_rect(Rect2(b.x - meia, yy, meia * 2, 1), Color("cab187"))
		ci.draw_rect(Rect2(b.x - meia, yy, meia, 1), Color("f1e2c0"))
		ci.draw_rect(Rect2(b.x + meia - 2, yy, 2, 1), Color("a1876a"))
	ci.draw_rect(Rect2(b + Vector2(-2, -7), Vector2(4, 7)), Color("4a3226"))
	for y2 in 8:
		ci.draw_rect(Rect2(b.x - y2 - 1, b.y - 30 + y2, y2 * 2 + 2, 1), Color("7a3029") if y2 % 3 == 2 else Color("a84a35"))
		ci.draw_rect(Rect2(b.x - y2 - 1, b.y - 30 + y2, y2 + 1, 1), Color("ca6c46"))
	var eixo := b + Vector2(0, -20)
	for k in 4:
		var a := _t * 0.9 + k * PI / 2.0 + w.x
		var u := Vector2(cos(a), sin(a))
		var v := Vector2(-u.y, u.x)
		for r in range(2, 19):
			ci.draw_rect(Rect2((eixo + u * r).round(), Vector2.ONE), Color("4a3226"))
			if r > 5:
				for l in range(1, 4):
					ci.draw_rect(Rect2((eixo + u * r + v * l).round(), Vector2.ONE), Color("f3ead2") if r % 4 != 0 else Color("b48c5d"))
	ci.draw_rect(Rect2(eixo - Vector2(1, 1), Vector2(2, 2)), Color("2c1f21"))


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
		if not m.conhecido(r["x"], r["y"]):
			continue
		if zoom > 3 and r.has("vale"):
			continue
		var e := arte_para_ecra(_p(float(r["x"]), float(r["y"])))
		if Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e):
			var txt := Lingua.t(String(r["txt"]))
			var tam := 13 + zoom * 2
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			ci.draw_string_outline(f, e - Vector2(w / 2.0, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.05, 0.07, 0.06, 0.55))
			ci.draw_string(f, e - Vector2(w / 2.0, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.93, 0.9, 0.78, 0.8))
	for i in m.pov.size():
		var p: Dictionary = m.pov[i]
		if not m.conhecido(p["x"], p["y"]):
			continue
		var e2 := arte_para_ecra(_p(float(p["x"]), float(p["y"])) + Vector2(0, 46 if p["tipo"] == "cidade" else (34 if p["tipo"] == "vila" else 10)))
		if not Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e2):
			continue
		var nome := Lingua.t(String(p["nome"]))
		var tam2 := 15 if p["tipo"] == "aldeia" else (27 if p["tipo"] == "cidade" else 19)
		var w2 := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		var cor: Color = (Mundo.REINOS[int(p["lado"])]["clara"] as Color).lightened(0.35 if int(p["lado"]) < 2 else 0.1)
		var caixa := Rect2(e2 + Vector2(-w2 / 2.0 - 8, 2), Vector2(w2 + 16, tam2 + 8))
		ci.draw_rect(caixa, Color(0.06, 0.05, 0.05, 0.72))
		ci.draw_rect(caixa, Color(cor, 0.7), false, 1.0)
		ci.draw_string(f, caixa.position + Vector2(8, tam2 + 1), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, cor)
		if float(p["saque"]) > 0.0:
			var s := Lingua.t("saqueada")
			ci.draw_string(ft, caixa.position + Vector2(8, tam2 + 18), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.MAU_VIVO)
	for hv in m.hostes:
		if hv.a_vista or hv.visto_h < -900.0 or m.hora - hv.visto_h > 72.0:
			continue
		var ev := arte_para_ecra(_p(hv.visto.x, hv.visto.y) + Vector2(0, -8))
		var tv := Lingua.t("%s · vista há %d h") % [Lingua.t(hv.nome), int(m.hora - hv.visto_h)]
		var wv := ft.get_string_size(tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		ci.draw_rect(Rect2(ev + Vector2(-wv / 2.0 - 6, -16), Vector2(wv + 12, 19)), Color(0.16, 0.07, 0.07, 0.62))
		ci.draw_string(ft, ev + Vector2(-wv / 2.0, -2), tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.76, 0.68, 0.85))
	for h in m.hostes:
		if not h.a_vista:
			continue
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
	if a_mandar_batedor:
		var rt := get_viewport().get_mouse_position()
		ci.draw_arc(rt, float(Mundo.VISAO["batedor"]) * zoom, 0.0, TAU, 72, Color(0.62, 0.86, 1.0, 0.35), 2.0)
		ci.draw_arc(rt, 12.0, 0.0, TAU, 24, Color(0.62, 0.86, 1.0, 0.95), 2.0)
	if a_cozer():
		var tc := Lingua.t("A desenhar o mundo...")
		var wc := f.get_string_size(tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		ci.draw_rect(Rect2(Vector2.ZERO, jan), Color(0.07, 0.07, 0.09))
		ci.draw_string(f, Vector2((jan.x - wc) / 2.0, jan.y / 2.0), tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.93, 0.85, 0.62))
