class_name Mapa
extends Node2D
## O mapa do mundo, visto como a batalha: de cima e inclinado, em pixel art.
##
## Mostra o Mundo (scripts/regras/mundo.gd): o chão com rios, colinas, matas, estradas e campos lavrados,
## as povoações (scripts/jogo/edificios.gd) e as hostes, que andam com os mesmos bonecos da batalha.
## Rato: esquerdo escolhe a tua hoste; direito manda-a para onde clicaste, atrás de uma hoste inimiga ou para uma povoação.

signal aviso(texto: String, lado: int)
signal governar(i: int)                    ## duplo clique numa terra tua
signal mudou                               ## a escolha ou o que está debaixo do rato mudou (para a interface)

const KY := Chao.KY
const ALT_PX := Chao.ALT_PX
const ZOOM_MAX := 4
const MARGEM := Vector2(0.0, 0.0)

var m: Mundo
var pausa := false
## Horas de jogo por segundo, na velocidade 1. Um dia inteiro dura perto de um minuto e meio.
## Horas por segundo à velocidade 1. Decisão do Miguel: o dia (das 5 às 21) dura 10 minutos e a noite 5.
const RITMO := 24.0 / 900.0
var velocidade := 1.0                    ## 1, 2.5 ou 6 vezes o ritmo
var _sozinho := false                    ## o tempo só está a andar porque a companhia anda: para quando ela parar
var _guia := false                       ## a companhia está a ser levada com W A S D
var seguir := true                       ## a câmara vai atrás da companhia
var zoom := 2
var zoom_min := 1
var centro := Vector2.ZERO               ## centro do ecrã, em pixels de arte
var escolhida := true                    ## a tua hoste está escolhida
var por_baixo := {}                      ## o que está debaixo do rato: {"hoste": id} ou {"pov": índice} ou {}
var ativo := false

var arte_org := Vector2.ZERO
var arte_tam := Vector2.ZERO
var _vista: SubViewport
var _vis_tam := Vector2(720, 405)         ## tamanho e canto do que se vê, em pixels de arte
var _canto := Vector2.ZERO
var _fornos: Array[Dictionary] = []      ## pedaços do chão já pintados: {"vp", "r", "t", "spr", "k", "uso"}
var _vista_tex: Texture2D                ## o mundo inteiro numa imagem (ferramentas/mundo.py)
var _terra_tex: ImageTexture
var mundo_todo := false                  ## a ver o mundo inteiro de uma vez (tecla M)
var _bruma_mundo: ColorRect
var _img_mundo: TextureRect
var _fundo_mundo: ColorRect
var _ceu: Ceu
var _agua: ColorRect                    ## a água, o vento e a lava a mexer (agua_viva.gdshader)
var _olhar: Olhar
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
var _bombas: Array[Dictionary] = []       ## pedras em brasa que o vulcão atira
var _fumos: Array[Dictionary] = []
var _ultimo_clique := 0
var _rotulos: Array[Dictionary] = []
var a_mandar_batedor := false            ## o próximo clique escolhe para onde vão os batedores
var mini_mat := ShaderMaterial.new()      ## o mesmo nevoeiro, para o mapa pequeno
var _nevoa: ColorRect
var _tex_exp: Array = []
var _tex_vis: Array = []
var _vis_ant := PackedByteArray()
var _quem_manda := PackedByteArray()
var _passa := 1.0
var _tapa: Array[Dictionary] = []
var _nuvens: Tela
var _nuvem_tex: ImageTexture
var _luzes: Tela
var _halo: GradientTexture2D
var _prox_nevoa := 0.0
var _prox_brilho := 0.0
var _brilhos: Array[Dictionary] = []

var _moinhos: Array[Vector2] = []
var gente := Gente.new()                  ## quem anda e trabalha no mapa
var _estradas: Array[PackedVector2Array] = []
var _assin: Array[String] = []            ## a cara de cada cidade quando foi pintada
var _calcada: ImageTexture
static var atlas_cidades: Texture2D
static var _tex := {}


static func tex(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://imagens/%s.png" % nome)
	return _tex[nome]


static func pe(nome: String) -> Vector2:
	return Modelos.M[nome]["pe"]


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
	# por baixo de tudo, o mundo inteiro em pequeno: é o que se vê enquanto o chão a sério não está pintado
	_vista_tex = load("res://imagens/vista.png")
	_chao = Sprite2D.new()
	_chao.centered = false
	_chao.texture = _vista_tex
	_chao.scale = Vector2(Mundo.LARG / _vista_tex.get_width(), Mundo.ALT * KY / _vista_tex.get_height())
	_mundo.add_child(_chao)
	_terra_tex = ImageTexture.create_from_image(TerrenoMundo.imagem())
	_agua = ColorRect.new()
	_agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agua.size = Vector2(Mundo.LARG, Mundo.ALT * KY)
	var ma := ShaderMaterial.new()
	ma.shader = preload("res://scripts/jogo/agua_viva.gdshader")
	ma.set_shader_parameter("mundo", Vector2(Mundo.LARG, Mundo.ALT))
	ma.set_shader_parameter("terra", _terra_tex)
	ma.set_shader_parameter("terra_duro", _terra_tex)
	_agua.material = ma
	var cq := PackedVector3Array()
	for i in Geografia.POVOACOES.size():
		var pv: Dictionary = Geografia.POVOACOES[i]
		if Desastres.no_vulcao(pv["x"], pv["y"]) and cq.size() < 8:
			cq.append(Vector3(pv["x"], pv["y"], float(Planta.de(i)["raio"]) * 0.74))
	ma.set_shader_parameter("n_cidades", cq.size())
	cq.resize(8)
	ma.set_shader_parameter("cidades", cq)
	_mundo.add_child(_agua)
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
	mini_mat.set_shader_parameter("simples", 2.0)
	_mundo.add_child(_nevoa)
	_sombras = Sombras.new()
	_sombras.tela.pintor = func(ci: CanvasItem) -> void: _sombras.pintar(ci)
	_mundo.add_child(_sombras)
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
	_olhar = Olhar.new(_ecra)
	_vinheta = Sprite2D.new()
	_vinheta.centered = false
	_vinheta.texture = gt
	add_child(_vinheta)
	_fundo_mundo = ColorRect.new()
	_fundo_mundo.color = Color("2a1610")
	_fundo_mundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo_mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo_mundo.visible = false
	add_child(_fundo_mundo)
	_img_mundo = TextureRect.new()
	_img_mundo.texture = Tema.tx("mapa_tinta")
	_img_mundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_mundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_img_mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img_mundo.visible = false
	add_child(_img_mundo)
	_bruma_mundo = ColorRect.new()
	_bruma_mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bruma_mundo.material = mini_mat
	_bruma_mundo.visible = false
	add_child(_bruma_mundo)
	_ceu = Ceu.new()
	add_child(_ceu)
	_sobre = Tela.new()
	_sobre.pintor = _pintar_sobre
	add_child(_sobre)
	get_viewport().size_changed.connect(_ajustar_ecra)


## Prepara o mapa para um mundo novo (ou para o mesmo, depois de uma batalha).
func preparar(mundo: Mundo) -> void:
	var novo := m != mundo
	m = mundo
	if novo:
		arte_org = Vector2.ZERO
		arte_tam = Vector2(Mundo.LARG, roundf(Mundo.ALT * KY))
		_montar()
		_ajustar_ecra()
		_tex_exp = []
		_quem_manda = PackedByteArray()
		_tex_vis = []
		_neve = Vida.inverno(m)
		_inv = roundi(_neve * 3.0)
		_lava = Desastres.erupcao(m)
		_sismo_visto = -INF
		_nevoa.position = arte_org
		_nevoa.size = arte_tam
		var mat := _nevoa.material as ShaderMaterial
		mat.set_shader_parameter("origem", arte_org)
		mat.set_shader_parameter("tamanho", arte_tam)
		mat.set_shader_parameter("mundo", Vector2(Mundo.LARG, Mundo.ALT))
		mat.set_shader_parameter("ky", KY)
		var eu := m.jogador()
		if eu != null:
			centro = _p(eu.x, eu.y) + Vector2(0, -60)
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
	# de quem é cada bocado de chão, para as fronteiras. Só se refaz quando uma terra muda de mãos
	var quem := PackedByteArray()
	for p in m.pov:
		quem.append(int(p["lado"]))
	if quem != _quem_manda:
		_quem_manda = quem
		var fr := Fronteiras.imagem()
		var d := fr.get_data()
		@warning_ignore("integer_division")
		var ch := d.size() / (fr.get_width() * fr.get_height())
		var out := PackedByteArray()
		out.resize(fr.get_width() * fr.get_height())
		for k in out.size():
			var pv := d[k * ch]
			out[k] = 255 if pv == 255 else quem[pv] * 20
		var tx := ImageTexture.create_from_image(Image.create_from_data(fr.get_width(), fr.get_height(), false, Image.FORMAT_L8, out))
		var cores := PackedColorArray()
		for rr in 10:
			cores.append(Mundo.REINOS[rr]["cor"] if rr < Mundo.REINOS.size() else Color.WHITE)
		for mt2: ShaderMaterial in [mat, mini_mat]:
			mt2.set_shader_parameter("donos", tx)
			mt2.set_shader_parameter("cores", cores)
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
	return Vector2(wx, wy * KY)


func _montar() -> void:
	_moinhos.clear()
	_rotulos.clear()
	for f: Dictionary in Geografia.MATAS:
		_rotulos.append({"x": f["x"], "y": f["y"], "txt": f["nome"]})
	for ri: Dictionary in Geografia.RIOS:
		_rotulos.append({"x": ri["x"], "y": float(ri["y"]) + 10.0, "txt": ri["nome"]})
	for lu: Dictionary in Mundo.LUGARES:
		_rotulos.append({"x": lu["x"], "y": lu["y"], "txt": lu["nome"], "vale": true})
	for ps: Dictionary in Mundo.PASSOS:
		_rotulos.append({"x": ps["x"], "y": float(ps["y"]) + (0.0 if ps["tipo"] in ["estreito", "canal"] else 60.0), "txt": ps["nome"], "passo": true})
	for mr: Dictionary in Geografia.MARCOS:
		if mr.has("nome"):
			_rotulos.append({"x": mr["x"], "y": float(mr["y"]) + 50.0, "txt": mr["nome"], "ruina": true})
	for sr: Dictionary in Mundo.PAISAGEM:
		if sr.has("nome"):
			_rotulos.append({"x": sr["x"], "y": float(sr["y"]) + 60.0, "txt": sr["nome"]})
	_tapa.clear()
	for sr2: Dictionary in Mundo.PAISAGEM:
		_tapa.append({"y": sr2["y"], "tex": tex(sr2["m"]), "o": (_p(sr2["x"], sr2["y"]) - pe(sr2["m"])).round()})
	_assin.clear()
	for pv in m.pov:
		_assin.append(Planta.assinatura(pv))
		if pv["tipo"] != "aldeia":
			_tapa.append({"y": float(pv["y"]) - 40.0, "tex": tex(pv["modelo"]), "o": (_p(pv["x"], pv["y"]) - pe(pv["modelo"])).round()})
	if _estradas.is_empty():
		for e: Array in Geografia.ESTRADAS:
			_estradas.append(_alisar(PackedVector2Array(e)))
	gente.montar(m, _estradas)
	for qn in gente.quintas:
		if qn["moinho"] != Vector2.INF:
			_moinhos.append(qn["moinho"])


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


const PEDACO := Vector2(1024, 512)


func _novo_forno() -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(PEDACO)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var r := ColorRect.new()
	r.size = PEDACO
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://scripts/jogo/chao_mundo.gdshader")
	mt.set_shader_parameter("tamanho", PEDACO)
	mt.set_shader_parameter("mundo", Vector2(Mundo.LARG, Mundo.ALT))
	mt.set_shader_parameter("terra_liso", _terra_tex)
	mt.set_shader_parameter("terra_duro", _terra_tex)
	mt.set_shader_parameter("relevo", load("res://imagens/relevo.png"))
	r.material = mt
	vp.add_child(r)
	# ruas, depois as sombras de tudo, depois as próprias coisas
	var ru := Tela.new()
	ru.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	vp.add_child(ru)
	var so := Sombras.new()
	vp.add_child(so)
	var t := Tela.new()
	t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	vp.add_child(t)
	add_child(vp)
	var s := Sprite2D.new()
	s.centered = false
	s.texture = vp.get_texture()
	s.visible = false
	_mundo.add_child(s)
	_mundo.move_child(s, 1)
	var f := {"vp": vp, "r": r, "t": t, "ru": ru, "so": so, "spr": s, "k": Vector2i(-1, -1), "uso": 0, "feito": 0}
	ru.pintor = func(ci: CanvasItem) -> void: _pintar_ruas(ci, f)
	so.tela.pintor = func(ci: CanvasItem) -> void: _pintar_sombras(ci, f)
	t.pintor = func(ci: CanvasItem) -> void: _pintar_fixos(ci, f)
	_fornos.append(f)
	return f


## Uma cidade mudou (cresceu, ergueram um distrito, ardeu): o chão que a tem volta a ser pintado.
func _ver_cidades() -> void:
	for i in m.pov.size():
		var ass := Planta.assinatura(m.pov[i])
		if ass == _assin[i]:
			continue
		_assin[i] = ass
		var rd := float(Planta.de(i)["raio"])
		var a := _p(m.pov[i]["x"], m.pov[i]["y"])
		var caixa := Rect2(a - Vector2(rd, rd * KY + 260.0), Vector2(rd * 2.0, rd + 300.0)).grow(rd * 0.6 + 120.0)
		for f in _fornos:
			if f["k"].x >= 0 and Rect2(Vector2(f["k"]) * PEDACO, PEDACO).intersects(caixa):
				_refazer(f)
				(f["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Trata do chão à volta do ecrã: em cada imagem pinta no máximo um pedaço novo, primeiro os que se veem.
func _cozer_mais() -> void:
	_quadro += 1
	if _quadro % 40 == 0:
		_ver_cidades()
	var vis := _vis_tam
	var a := Vector2i(((_tl) / PEDACO).floor())
	var z := Vector2i(((_tl + vis) / PEDACO).floor())
	var falta := Vector2i(-1, -1)
	var melhor := 1e9
	var meio := (_tl + vis / 2.0) / PEDACO - Vector2(0.5, 0.5)
	_faltam = 0
	for cy in range(a.y - 1, z.y + 2):
		for cx in range(a.x - 1, z.x + 2):
			var k := Vector2i(cx, cy)
			if cx < 0 or cy < 0 or cx * PEDACO.x >= arte_tam.x or cy * PEDACO.y >= arte_tam.y:
				continue
			var tem := false
			for f in _fornos:
				if f["k"] == k:
					f["uso"] = _quadro
					tem = true
					(f["spr"] as Sprite2D).visible = _quadro > int(f["feito"]) + 1
					break
			if tem:
				continue
			var dentro := cx >= a.x and cx <= z.x and cy >= a.y and cy <= z.y
			if dentro:
				_faltam += 1
			var d := Vector2(k).distance_to(meio) + (0.0 if dentro else 100.0)
			if d < melhor:
				melhor = d
				falta = k
	if falta.x < 0:
		# nada de novo: aproveita para pôr ou tirar a neve de um pedaço
		for f3 in _fornos:
			if f3["k"].x >= 0 and (int(f3.get("inv", 0)) != _inv or int(f3.get("molha", 0)) != _molha):
				var so_molha := int(f3.get("inv", 0)) == _inv
				f3["inv"] = _inv
				f3["molha"] = _molha
				((f3["r"] as ColorRect).material as ShaderMaterial).set_shader_parameter("molhado", _molha / 2.0)
				((f3["r"] as ColorRect).material as ShaderMaterial).set_shader_parameter("inverno", _inv / 3.0)
				if not so_molha:
					_refazer(f3)
				(f3["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
				return
		return
	# usa um forno novo, ou o que há mais tempo não se vê
	var livre: Dictionary = {}
	var quer := (z.x - a.x + 3) * (z.y - a.y + 3) + 6
	if _fornos.size() < quer:
		livre = _novo_forno()
	else:
		for f2 in _fornos:
			if int(f2["uso"]) < _quadro and (livre.is_empty() or int(f2["uso"]) < int(livre["uso"])):
				livre = f2
	if livre.is_empty():
		return
	livre["k"] = falta
	livre["uso"] = _quadro
	livre["feito"] = _quadro
	var o := Vector2(falta) * PEDACO
	(livre["spr"] as Sprite2D).position = o
	(livre["spr"] as Sprite2D).visible = false
	livre["inv"] = _inv
	livre["molha"] = _molha
	((livre["r"] as ColorRect).material as ShaderMaterial).set_shader_parameter("molhado", _molha / 2.0)
	((livre["r"] as ColorRect).material as ShaderMaterial).set_shader_parameter("inverno", _inv / 3.0)
	_preparar_pedaco((livre["r"] as ColorRect).material as ShaderMaterial, o)
	for cam: Node2D in [livre["t"], livre["ru"], (livre["so"] as Sombras).tela]:
		cam.position = -o
	_refazer(livre)
	(livre["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Diz ao pintor que estradas, lavouras e pontes caem neste pedaço.
func _preparar_pedaco(mt: ShaderMaterial, o: Vector2) -> void:
	mt.set_shader_parameter("origem", o)
	var zona := Rect2(o.x, o.y / KY, PEDACO.x, PEDACO.y / KY).grow(60.0)
	var es := PackedVector2Array()
	for e in _estradas:
		var aberto := false
		for i in e.size() - 1:
			if Rect2(e[i], Vector2.ZERO).expand(e[i + 1]).grow(2.0).intersects(zona):
				if not aberto:
					if not es.is_empty():
						es.append(Vector2(-99999, -99999))
					es.append(e[i])
					aberto = true
				es.append(e[i + 1])
			else:
				aberto = false
	mt.set_shader_parameter("n_estrada", mini(200, es.size()))
	es.resize(200)
	mt.set_shader_parameter("estrada", es)
	var lv: Array[Vector4] = []
	for l: Vector4 in Quintas.todas():
		if zona.grow_individual(l.z, l.w, l.z, l.w).has_point(Vector2(l.x, l.y)):
			lv.append(l)
	mt.set_shader_parameter("n_lavouras", mini(16, lv.size()))
	while lv.size() < 16:
		lv.append(Vector4(0, 0, 1, 1))
	mt.set_shader_parameter("lavoura", lv.slice(0, 16))


var _quadro := 0
var _faltam := 0


## Há chão no ecrã ainda por pintar.
func a_cozer() -> bool:
	return _faltam > 0 or _quadro < 3


static func _acaso(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


const COPAS := [0, 4, 5, 3, 2, 1, 3, 0]
const COPAS_ALEM := [7, 4, 8, 8, 6, 9, 7, 10]      ## na Outra Margem


static func copa_de(rg: int, x: float) -> int:
	return COPAS_ALEM[rg] if TerrenoMundo.alem(x) else COPAS[rg]


## O que se encontra pelo chão de cada região (índices de miudezas em pecas.c).
const MIUDOS := [[0, 0, 1, 2, 3, 4, 4, 17, 18, 19, 20, 21, 22], [5, 6, 6, 6, 2, 9, 22], [7, 7, 8, 8, 9, 12], [10, 10, 11, 12, 9, 13, 4, 18], [0, 1, 14, 15, 15, 16, 4, 3],
	[13, 13, 0, 4, 22, 17, 21, 20], [16, 16, 0, 1, 4, 2], [13, 13, 4, 12, 22, 23, 19, 9]]
## O que há pelo chão na Outra Margem. O Bosque Lilás e as ilhas têm mais do que os outros.
const MIUDOS_ALEM := [[0, 1, 2, 3, 14, 15, 16, 22], [5, 6, 6, 6, 2, 9, 22], [7, 7, 8, 9, 12, 2], [10, 11, 12, 9, 22, 23, 19], [14, 15, 15, 15, 16, 16, 4], [2, 9, 12, 14, 22, 23, 7], [16, 16, 0, 1, 4, 2], [23, 23, 22, 19, 9, 20, 13]]


var _campos_aqui: Array[Vector4] = []      ## os campos perto do pedaço que se está a pintar


func _num_campo(x: float, y: float) -> bool:
	for l: Vector4 in _campos_aqui:
		if absf(x - l.x) < l.z * 1.3 and absf(y - l.y) < l.w * 1.3 and pow((x - l.x) / l.z, 2.0) + pow((y - l.y) / l.w, 2.0) < 1.45:
			return true
	return false


func _refazer(f: Dictionary) -> void:
	f["coisas"] = []
	f["feitas"] = false
	for cam: CanvasItem in [f["ru"], (f["so"] as Sombras).tela, f["t"]]:
		cam.queue_redraw()


func _pintar_ruas(ci: CanvasItem, f: Dictionary) -> void:
	if m == null or f["k"].x < 0:
		return
	var ecra := Rect2(Vector2(f["k"]) * PEDACO, PEDACO)
	for i in m.pov.size():
		var a0 := _p(m.pov[i]["x"], m.pov[i]["y"])
		var rd := float(Planta.de(i)["raio"])
		if ecra.grow(120.0).intersects(Rect2(a0 - Vector2(rd, rd * KY + 120.0), Vector2(rd * 2.0, rd + 160.0))):
			_pintar_chao_cidade(ci, i, m.pov[i], Planta.de(i))
	for pt: Dictionary in Geografia.PONTES:
		if ecra.grow(120.0).has_point(_p(pt["x"], pt["y"])):
			_pintar_ponte(ci, pt)


## A sombra de cada árvore, casa, torre e serra.
func _pintar_sombras(ci: CanvasItem, f: Dictionary) -> void:
	if m == null or f["k"].x < 0:
		return
	var so: Sombras = f["so"]
	so.limpar()
	for c: Dictionary in _coisas_de(f):
		if c.has("tex"):
			if c.has("pe"):
				so.inteira(c["tex"], c["o"], c["pe"])
			continue
		if c.has("mar"):
			continue
		var a := _p(c["x"], c.get("yy", c["y"]))
		if c.has("pc"):
			var r: Array = Pecas.R[int(c["pc"])]
			so.juntar(tex("pecas"), Rect2(a - Vector2(r[4], r[5]), Vector2(r[2], r[3])), Rect2(r[0], r[1], r[2], r[3]), a)
		elif c.has("copa"):
			var nc := "copas_%d" % int(c["copa"])
			so.juntar(tex(nc), Rect2(a - pe(nc), Vector2(42, 62)), Rect2(int(c["col"]) * 42, 0, 42, 62), a)
		else:
			var pc: Dictionary = Figuras.pecas[c["enf"] if c.has("enf") else c["peca"]]
			so.juntar(Figuras.atlas, Rect2(a - pc["pe"], (pc["r"] as Rect2).size), pc["r"], a)
	so.pintar(ci)


func _coisas_de(f: Dictionary) -> Array:
	if not f.get("feitas", false):
		f["coisas"] = _juntar_coisas(f["k"])
		var lts: Array[Vector2] = []
		for c: Dictionary in f["coisas"]:
			if c.get("copa", 0) == 9 and c["col"] == 1:
				lts.append(_p(c["x"], c.get("yy", c["y"])) + Vector2(-14, -25))
		f["lanternas"] = lts
		f["feitas"] = true
	return f["coisas"]


## Árvores, pedras, serras e povoações de um pedaço do chão, de trás para a frente.
func _juntar_coisas(k: Vector2i) -> Array[Dictionary]:
	var o := Vector2(k) * PEDACO
	var ecra := Rect2(o, PEDACO)
	var coisas: Array[Dictionary] = []
	_campos_aqui.clear()
	var za := Rect2(o.x, o.y / KY, PEDACO.x, PEDACO.y / KY).grow(130.0)
	for l0 in Quintas.todas():
		if za.grow_individual(l0.z * 1.3, l0.w * 1.3, l0.z * 1.3, l0.w * 1.3).has_point(Vector2(l0.x, l0.y)):
			_campos_aqui.append(l0)
	# as árvores nascem numa quadrícula torta: sempre as mesmas, seja qual for o pedaço
	var x0 := int(o.x / 21.0) - 4
	var x1 := int((o.x + PEDACO.x) / 21.0) + 2
	var y0 := int(o.y / KY / 23.0) - 1
	var y1 := int((o.y + PEDACO.y) / KY / 23.0) + 6
	for gy in range(y0, y1):
		for gx in range(x0, x1):
			var s := _acaso(gx, gy, 1)
			var x := gx * 21.0 + _acaso(gx, gy, 2) * 17.0
			var y := gy * 23.0 + _acaso(gx, gy, 3) * 19.0
			if x < 8.0 or y < 8.0 or x > Mundo.LARG - 8.0 or y > Mundo.ALT - 8.0:
				continue
			var mata := m.terreno.na_floresta(x, y)
			if mata and _num_campo(x, y):
				continue                 # uma clareira aberta à enxada
			if s > (0.90 if mata else 0.014):
				if s > 0.955 and s < 0.985 and not mata:
					var mi: Array = (MIUDOS_ALEM if TerrenoMundo.alem(x) else MIUDOS)[TerrenoMundo.regiao(x, y)]
					var qual := int(mi[int(_acaso(gx, gy, 8) * (mi.size() - 0.01))])
					if TerrenoMundo.costa(x, y) > 34.0 and TerrenoMundo.rio_em(x, y) < -16 and TerrenoMundo.marcas(x, y) & (TerrenoMundo.ESTRADA | TerrenoMundo.SERRA) == 0 and m.povoacao_em(x, y, 110.0) < 0 and not _num_campo(x, y):
						coisas.append({"y": y, "x": x, "yy": y, "pc": Pecas.MIUDOS + qual})
					continue
				if s > 0.985 and not mata and TerrenoMundo.costa(x, y) > 40.0 and TerrenoMundo.rio_em(x, y) < -16 and TerrenoMundo.regiao(x, y) != 1 and TerrenoMundo.marcas(x, y) & (TerrenoMundo.ESTRADA | TerrenoMundo.SERRA) == 0:
					coisas.append({"y": y - 400.0, "x": x, "yy": y, "enf": ["rocha_0", "rocha_1", "rocha_2", "toco", "feto_0", "canas_0"][int(_acaso(gx, gy, 5) * 5.99)]})
				continue
			if not mata and (TerrenoMundo.costa(x, y) < 40.0 or TerrenoMundo.rio_em(x, y) > -20 or TerrenoMundo.marcas(x, y) & (TerrenoMundo.ESTRADA | TerrenoMundo.SERRA) or m.povoacao_em(x, y, 150.0) >= 0 or _num_campo(x, y)):
				continue
			var rg := TerrenoMundo.regiao(x, y)
			var copa := copa_de(rg, x)
			var la := TerrenoMundo.alem(x)
			if la and rg == 4 and _acaso(gx, gy, 10) < 0.22:
				copa = 7
			elif la and rg == 0 and _acaso(gx, gy, 10) < 0.10:
				copa = 6
			elif not la and rg == 4 and sin(x / 410.0 + 1.3) + sin(y / 330.0 + 0.7) + sin((x + y) / 270.0) < 0.1:
				copa = 0
			if _inv > 0 and not la and rg in [0, 4, 5, 7] and _acaso(gx, gy, 9) < _inv * 0.27:
				coisas.append({"y": y, "x": x, "copa": 4, "col": int(_acaso(gx, gy, 6) * 2.99)})
			elif copa > 0 and (rg in [1, 2, 3, 6] or _acaso(gx, gy, 4) < 0.85):
				var cl := int(_acaso(gx, gy, 6) * 2.99)
				if copa == 9:
					cl = 1 if _acaso(gx, gy, 6) < 0.09 else (0 if _acaso(gx, gy, 6) < 0.55 else 2)      # só algumas têm lanterna
				coisas.append({"y": y, "x": x, "copa": copa, "col": cl})
			else:
				var q := _acaso(gx, gy, 7)
				var n := int(_acaso(gx, gy, 6) * 2.99)
				var peca := "arvore_%d" % int(_acaso(gx, gy, 6) * 5.99)
				if q < 0.10:
					peca = "outono_%d" % n
				elif q < 0.34:
					peca = "pinheiro_%d" % n
				elif q < 0.44:
					peca = "betula_%d" % n
				elif q < 0.52:
					peca = "moita_%d" % n
				coisas.append({"y": y, "x": x, "peca": peca})
	for qn in gente.quintas:
		for cs: Array in qn["casas"]:
			if ecra.grow(120.0).has_point(_p(cs[1].x, cs[1].y)):
				coisas.append({"y": cs[1].y, "x": cs[1].x, "yy": cs[1].y, "pc": cs[0]})
	for i in m.pov.size():
		var p := m.pov[i]
		var pl := Planta.de(i)
		var a0 := _p(p["x"], p["y"])
		if not ecra.grow(120.0).intersects(Rect2(a0 - Vector2(pl["raio"], float(pl["raio"]) * KY + 120.0), Vector2(float(pl["raio"]) * 2.0, float(pl["raio"]) + 160.0))):
			continue
		if int(p["marav"]) == 1 or float(p["obra_m"]) > 0.0:
			var sm := Planta.sitio_da_maravilha(i, Vector2(p["x"], p["y"]))
			if sm != Vector2.INF:
				coisas = coisas.filter(func(c0: Dictionary) -> bool: return Vector2(c0["x"], c0.get("yy", c0["y"])).distance_to(sm) > 105.0 if c0.has("x") else true)
				coisas.append({"y": sm.y + 20.0, "x": sm.x, "yy": sm.y, "mar": PecasCidade.MARAVILHAS + int(p["terra"]) - 1 if int(p["marav"]) == 1 else -1})
		var tp := tex(p["modelo"])
		coisas.append({"y": float(p["y"]), "tex": tp, "o": (a0 - pe(p["modelo"])).round(), "pe": a0})
		for q: Array in Planta.pecas_de(i, p):
			var lx := float(p["x"]) + float(q[2])
			var ly := float(p["y"]) + float(q[3] if q.size() > 3 else q[0])
			if ecra.grow(190.0).has_point(_p(lx, ly)):
				coisas.append({"y": float(p["y"]) + float(q[0]), "x": lx, "yy": ly, "pc": q[1]})
		var rgc := TerrenoMundo.regiao(p["x"], p["y"])
		for v: Vector2 in pl["arv"]:
			var t := {"y": float(p["y"]) + v.y, "x": float(p["x"]) + v.x}
			var cpc := copa_de(rgc, p["x"])
			if cpc > 0:
				t["copa"] = cpc
				t["col"] = int(_acaso(int(v.x), int(v.y), 6) * 2.99)
			else:
				t["peca"] = "arvore_%d" % int(_acaso(int(v.x), int(v.y), 6) * 5.99)
			coisas.append(t)
	for mr: Dictionary in Geografia.MARCOS:
		if ecra.grow(170.0).has_point(_p(mr["x"], mr["y"])):
			coisas.append({"y": mr["y"], "x": mr["x"], "yy": mr["y"], "pc": mr["p"]})
	for sr: Dictionary in Mundo.PAISAGEM:
		var ts := tex(sr["m"])
		if Rect2(_p(sr["x"], sr["y"]) - pe(sr["m"]), ts.get_size()).intersects(ecra):
			coisas.append({"y": float(sr["y"]) + (Modelos.M[sr["m"]]["raio"] as Vector2).y * 0.4, "tex": ts, "o": (_p(sr["x"], sr["y"]) - pe(sr["m"])).round(), "pe": _p(sr["x"], sr["y"])})
	coisas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	return coisas


func _pintar_fixos(ci: CanvasItem, f: Dictionary) -> void:
	if m == null or f["k"].x < 0:
		return
	var atlas := Figuras.atlas
	for c: Dictionary in _coisas_de(f):
		if c.has("tex"):
			ci.draw_texture(c["tex"], c["o"])
			continue
		if c.has("mar"):
			if int(c["mar"]) >= 0:
				PainelVida.peca(ci, int(c["mar"]), _p(c["x"], c["yy"]))
			else:
				for dq: Vector2 in [Vector2(-34, -8), Vector2(30, -12), Vector2(0, 14)]:
					_peca_cidade(ci, Pecas.OBRA, _p(c["x"], c["yy"]) + dq)
			continue
		if c.has("pc"):
			_peca_cidade(ci, int(c["pc"]), _p(c["x"], c["yy"]))
			continue
		if c.has("enf"):
			var pe0: Dictionary = Figuras.pecas[c["enf"]]
			var r0: Rect2 = pe0["r"]
			ci.draw_texture_rect_region(atlas, Rect2((_p(c["x"], c["yy"]) - pe0["pe"]).round(), r0.size), r0)
			continue
		var a := _p(c["x"], c["y"])
		if c.has("copa"):
			var nc := "copas_%d" % int(c["copa"])
			ci.draw_texture_rect_region(tex(nc), Rect2((a - pe(nc)).round(), Vector2(42, 62)), Rect2(int(c["col"]) * 42, 0, 42, 62))
			continue
		var peca2: Dictionary = Figuras.pecas[c["peca"]]
		var r: Rect2 = peca2["r"]
		ci.draw_texture_rect_region(atlas, Rect2((a - peca2["pe"]).round(), r.size), r)


static func _peca_cidade(ci: CanvasItem, k: int, a: Vector2, cor: Color = Color.WHITE, luzes: bool = false) -> void:
	var r: Array = Pecas.R[k]
	ci.draw_texture_rect_region(tex("pecas_luzes" if luzes else "pecas"), Rect2((a - Vector2(r[4], r[5])).round(), Vector2(r[2], r[3])), Rect2(r[0], r[1], r[2], r[3]), cor)


const COR_CHAO := [Color("96805f"), Color("5c5254"), Color("a8977c"), Color("bcac90"), Color("d0b27e"), Color("988e72"), Color("988464"), Color("cabea6"), Color("b48e5e")]


## O empedrado das cidades e as ruas, por baixo das casas.
func _pintar_chao_cidade(ci: CanvasItem, i: int, p: Dictionary, pl: Dictionary, desvio: Vector2 = Vector2.INF) -> void:
	if _calcada == null:
		var im := Image.create(64, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 64:
				var fi := y / 4
				var junta := y % 4 == 3 or (x + (fi % 2) * 3) % 6 == 5
				var b := (0.80 if junta else 0.94) + _acaso((x + (fi % 2) * 3) / 6, fi, 9) * 0.10
				im.set_pixel(x, y, Color(b, b, b, 1.0))
		_calcada = ImageTexture.create_from_image(im)
	var a := _p(p["x"], p["y"]) if desvio == Vector2.INF else desvio
	var cor: Color = COR_CHAO[int(p["terra"])]
	var tam := float(p["tam"])
	if p["tipo"] != "aldeia":
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for v: Vector2 in pl["chao"]:
			var q := Vector2(v.x, v.y * KY)
			pts.append(a + q)
			uv.append((a + q) / Vector2(64, 32))
		ci.draw_polygon(pts, PackedColorArray([Color(cor, 0.62)]), uv, _calcada)
	for passada in 2:
		for r: Dictionary in pl["ruas"]:
			if int(r["o"]) > tam + 4.0:
				continue
			var ln := PackedVector2Array()
			for v2: Vector2 in r["p"]:
				ln.append(a + Vector2(v2.x, v2.y * KY))
			if ln.size() > 1:
				ci.draw_polyline(ln, cor.darkened(0.30) if passada == 0 else cor.lightened(0.06), float(r["l"]) * 0.62 + (2.0 if passada == 0 else 0.0))


## Uma ponte de pedra em arco, virada para onde vai a estrada.
func _pintar_ponte(ci: CanvasItem, pt: Dictionary) -> void:
	var u := Vector2.from_angle(pt["ang"])
	var v := Vector2(-u.y, u.x)
	if v.y < 0.0:
		v = -v
	var meio := Vector2(pt["x"], pt["y"])
	var l := float(pt["comp"]) / 2.0 + 16.0
	for passada in 3:
		var t := -l
		while t <= l:
			var arco := 9.0 * sqrt(maxf(0.0, 1.0 - (t / l) * (t / l)))
			for w in ([15.0] if passada == 0 else ([-13.0, -10.5, -8.0, -5.5, -3.0, -0.5, 2.0, 4.5, 7.0, 9.5, 12.0] if passada == 1 else [-14.0, 14.0])):
				var q := meio + u * t + v * float(w)
				var a := (_p(q.x, q.y) - Vector2(0, arco)).round()
				if passada == 0:
					# o lado de cá: pedra, com os arcos por onde passa a água
					var oco := absf(fposmod(t + 14.0, 28.0) - 14.0) < 8.0 and absf(t) < l - 14.0
					ci.draw_rect(Rect2(a, Vector2(2, arco + 5.0)), Color("6d6568"))
					if oco:
						ci.draw_rect(Rect2(a + Vector2(0, 5), Vector2(2, arco)), Color("1a2b3c"))
				elif passada == 1:
					ci.draw_rect(Rect2(a, Vector2(2, 2)), Color("b8a688") if int(floorf(t / 4.0) + floorf(float(w) / 5.0)) % 2 == 0 else Color("a39274"))
				else:
					ci.draw_rect(Rect2(a - Vector2(0, 3), Vector2(2, 4)), Color("c6baa6") if int(floorf(t / 7.0)) % 2 == 0 else Color("9d928b"))
			t += 1.0


# ---------- câmara ----------

func _ajustar_ecra() -> void:
	if m == null:
		return
	var jan := get_viewport_rect().size
	zoom_min = 1 if jan.x < 2300.0 else 2
	zoom = clampi(zoom, zoom_min, ZOOM_MAX)
	var quer := Vector2i(ceili(jan.x / zoom) + 2, ceili(jan.y / zoom) + 2)
	_vis_tam = Vector2(quer)
	if _vista.size != quer * zoom:
		_vista.size = quer * zoom
	_mundo.scale = Vector2(zoom, zoom)
	_luzes.scale = _mundo.scale
	_olhar.mt.set_shader_parameter("grao", float(zoom))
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
	_canto = tli
	_mundo.position = -tli * zoom
	_ecra.position = -(_tl - tli) * zoom
	if _treme > 0.0:
		_ecra.position += Vector2(sin(_t * 61.0), cos(_t * 53.0)) * zoom * 3.2 * minf(1.0, _treme)


func centrar_na_hoste() -> void:
	var eu := m.jogador()
	if eu != null:
		_centro_alvo = _p(eu.x, eu.y)


## Onde fica, no ecrã, o mundo inteiro (quando se está a vê-lo de uma vez).
func _quadro_mundo() -> Rect2:
	var jan := get_viewport_rect().size
	var esc := minf(jan.x / Mundo.LARG, (jan.y - 60.0) / Mundo.ALT)
	var t := Vector2(Mundo.LARG, Mundo.ALT) * esc
	return Rect2(Vector2((jan.x - t.x) / 2.0, 54.0 + (jan.y - 60.0 - t.y) / 2.0).round(), t)


var alvo_mundo := Vector2.INF           ## o objetivo que se pediu para ver no mapa do mundo


func ver_mundo(sim: bool) -> void:
	if not sim:
		alvo_mundo = Vector2.INF
	mundo_todo = sim
	if m != null and sim:
		m.gloria["viu_mundo"] = true
	_ecra.visible = not sim
	_vinheta.visible = not sim
	_bruma_mundo.visible = sim
	_img_mundo.visible = sim
	_fundo_mundo.visible = sim
	mudou.emit()


func ecra_para_arte(pos: Vector2) -> Vector2:
	if mundo_todo:
		var q := _quadro_mundo()
		return (pos - q.position) / q.size * arte_tam
	return _tl + pos / zoom


func arte_para_ecra(a: Vector2) -> Vector2:
	if mundo_todo:
		var q := _quadro_mundo()
		return q.position + a / arte_tam * q.size
	return (a - _tl) * zoom


func ecra_para_mundo(pos: Vector2) -> Vector2:
	var a := ecra_para_arte(pos)
	return Vector2(a.x, a.y / KY)


func _zoom_em(pos: Vector2, sentido: int) -> void:
	if mundo_todo:
		if sentido > 0:
			centro = ecra_para_arte(pos)
			_centro_alvo = centro
			zoom = zoom_min
			ver_mundo(false)
			_ajustar_ecra()
		return
	if sentido < 0 and zoom <= zoom_min:
		ver_mundo(true)
		return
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
	var eu := m.jogador()
	_guiar_companhia(eu)
	if not pausa and m.encontro.is_empty():
		m.passo(minf(delta, 0.1) * velocidade * RITMO)
	# como no Bannerlord: se a companhia chegou e ninguém mandou esperar, o tempo fica parado
	if _sozinho and not _guia and eu != null and not eu.a_andar and eu.caminho.is_empty() and m.encontro.is_empty():
		_sozinho = false
		pausa = true
		mudou.emit()
	var d := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
	if d == Vector2.ZERO and not _guia:
		d = Opcoes.empurrao_das_bordas(get_viewport())
	if d != Vector2.ZERO and not mundo_todo:
		seguir = false
		_centro_alvo += d.normalized() * 700.0 * delta / zoom
	elif seguir and eu != null and not mundo_todo and (eu.a_andar or _guia):
		_centro_alvo = _p(eu.x, eu.y)
	centro = centro.lerp(_centro_alvo, 1.0 - exp(-(7.0 if seguir else 12.0) * delta))
	_posicionar()
	_atualizar_fumos(delta)
	_treme = maxf(0.0, _treme - delta)
	var hs := float(m.sismo.get("h", -999.0))
	if hs != _sismo_visto:
		if _sismo_visto > -INF and m.hora - hs < 4.0 and Vector2(centro.x, centro.y / KY).distance_to(Vector2(m.sismo["x"], m.sismo["y"])) < 3800.0:
			_treme = 2.4
		_sismo_visto = hs
	_prox_nevoa -= delta
	if _prox_nevoa <= 0.0:
		_prox_nevoa = 0.12
		_atualizar_nevoa(0.35)
	(_nevoa.material as ShaderMaterial).set_shader_parameter("tempo", _t)
	if not mundo_todo:
		_cozer_mais()
	else:
		var qm := _quadro_mundo()
		_fundo_mundo.size = get_viewport_rect().size
		_img_mundo.position = qm.position
		_img_mundo.size = qm.size
		_bruma_mundo.position = qm.position
		_bruma_mundo.size = qm.size
	# com o tempo a correr depressa, o dia e a noite notam-se menos, para o ecrã não andar a piscar
	_forca_noite = lerpf(_forca_noite, 0.35 if velocidade > 4.0 and not pausa else (0.7 if velocidade > 2.0 else 0.85), 1.0 - exp(-3.0 * delta))
	# na Mata da Penumbra nunca chega a ser dia
	_penumbra = move_toward(_penumbra, 1.0 if not mundo_todo and Mundo.na_penumbra(centro.x, centro.y / KY) else 0.0, delta * 0.7)
	_mundo.modulate = Color.WHITE.lerp(cor_da_hora(m.hora_do_dia()), _forca_noite).lerp(Color(0.50, 0.60, 0.74), _penumbra * 0.75)
	var faz := ceu_forcado if ceu_forcado != "" else m.tempo_em(centro.x, centro.y / KY)
	_ceu.cheio = 1.0 - 0.70 * _penumbra
	_ceu.atualizar("limpo" if mundo_todo else faz, zoom, _tl, delta)
	_luzes.position = _mundo.position
	var no := maxf(noite(m.hora_do_dia()) * _forca_noite, _penumbra * 0.62)
	_agua.visible = Opcoes.efeitos
	var ma := _agua.material as ShaderMaterial
	ma.set_shader_parameter("t", _t)
	ma.set_shader_parameter("dia", 1.0 - no)
	ma.set_shader_parameter("vento", m.vento())
	_lava = move_toward(_lava, Desastres.erupcao(m), delta * 0.25)
	_neve = move_toward(_neve, Vida.inverno(m), delta * 0.2)
	ma.set_shader_parameter("erupcao", _lava)
	_inv = roundi(_neve * 3.0)
	_olhar.atualizar(TerrenoMundo.regiao(centro.x, centro.y / KY) + (8 if TerrenoMundo.alem(centro.x) else 0), faz, no, delta, TerrenoMundo.costa(centro.x, centro.y / KY) < -60.0, m.hora_do_dia())
	if _penumbra > 0.0:
		_olhar.mt.set_shader_parameter("brilho", lerpf(lerpf(0.34, 0.95, no), 0.34, _penumbra))
	_agua_no_chao = move_toward(_agua_no_chao, 1.0 if faz in ["chuva", "trovoada"] else 0.0, delta * (0.10 if faz in ["chuva", "trovoada"] else 0.03))
	if absf(_agua_no_chao * 2.0 - _molha) > 0.75:
		_molha = roundi(_agua_no_chao * 2.0)
	_nuvens.queue_redraw()
	_luzes.queue_redraw()
	_ver_por_baixo()
	_vivos.queue_redraw()
	_sobre.queue_redraw()


const MINI := Vector2i(256, 144)
var _korvath := -1
var ceu_forcado := ""                    ## só para as fotografias: que tempo mostrar
var painel: PainelMapa                   ## para saber onde ficam as histórias em curso
var _treme := 0.0                        ## segundos de terramoto que faltam
var _sismo_visto := -INF
var _lava := 0.0
var _esporos := 0.0
var _penumbra := 0.0                      ## 1 quando se está na mata onde nunca é dia
var _neve := 0.0
var _agua_no_chao := 0.0                  ## chove há quanto: enche as poças
var _molha := 0                           ## quanto está pintado no chão, de 0 a 2
var _inv := 0                             ## quanta neve está pintada no chão, de 0 a 3
var _forca_noite := 1.0
var _sombras: Sombras                     ## as de quem anda pelo mapa

const HORAS := [[0.0, Color(0.44, 0.50, 0.80)], [4.0, Color(0.44, 0.50, 0.80)], [5.2, Color(0.92, 0.76, 0.78)], [7.0, Color(1, 1, 1)],
	[18.2, Color(1, 1, 1)], [19.9, Color(1.06, 0.83, 0.66)], [21.2, Color(0.60, 0.56, 0.80)], [22.2, Color(0.44, 0.50, 0.80)], [24.0, Color(0.44, 0.50, 0.80)]]


## A luz do dia: branca à tarde, dourada ao pôr do sol, azul de noite (sem nunca escurecer demais).
static func cor_da_hora(h: float) -> Color:
	for i in HORAS.size() - 1:
		if h <= float(HORAS[i + 1][0]):
			var k := (h - float(HORAS[i][0])) / (float(HORAS[i + 1][0]) - float(HORAS[i][0]))
			return (HORAS[i][1] as Color).lerp(HORAS[i + 1][1], k)
	return HORAS[0][1]


## 0 de dia, 1 de noite fechada.
static func noite(h: float) -> float:
	return Mundo.noite(h)


func _pintar_nuvens(ci: CanvasItem) -> void:
	if m == null:
		return
	var vis := Rect2(_canto, _vis_tam)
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
	var n := maxf(noite(m.hora_do_dia()) * _forca_noite, _penumbra * 0.75)
	for bo in _bombas:
		_clarao(ci, bo["p"], 11.0, 0.8)
	if _lava > 0.02 and not _vista_longe_do_monte():
		_clarao(ci, _p(6540.0, 3960.0) + Vector2(0, -112), 150.0, _lava * (0.55 + 0.12 * sin(_t * 7.0)))
	if n <= 0.01:
		return
	var vis := Rect2(_canto, _vis_tam).grow(420.0)
	for i in m.pov.size():
		var p := m.pov[i]
		if float(p["saque"]) > 0.0 or not m.conhecido(p["x"], p["y"]):
			continue
		var a := _p(p["x"], p["y"])
		var treme := 0.94 + 0.06 * sin(_t * 5.0 + i * 2.0)
		if not vis.has_point(a):
			continue
		var mo: Dictionary = Modelos.M[p["modelo"]]
		for q: Array in Planta.pecas_de(i, p):
			_peca_cidade(ci, q[1], _p(float(p["x"]) + float(q[2]), float(p["y"]) + float(q[3] if q.size() > 3 else q[0])), Color(1, 1, 1, 0.62 * n), true)
		if mo["luzes"]:
			ci.draw_texture(tex(String(p["modelo"]) + "_luzes"), (a - pe(p["modelo"])).round(), Color(1, 1, 1, 0.62 * n))
		if p.has("capital"):
			_clarao(ci, a + Vector2(0, -212), 78.0, 0.42 * n * treme)
			_clarao(ci, a + Vector2(0, -108), 90.0, 0.20 * n)
			for q3: Vector2 in [Vector2(-140, -10), Vector2(140, -10), Vector2(-85, 45), Vector2(85, 45), Vector2(0, 30)]:
				_clarao(ci, a + q3, 60.0, 0.22 * n * treme)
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
	# as lanternas penduradas nas árvores da Mata da Penumbra, e os pirilampos
	if _penumbra > 0.02:
		for f: Dictionary in _fornos:
			for la: Vector2 in f.get("lanternas", []):
				if vis.has_point(la):
					_clarao(ci, la, 34.0, 0.34 * _penumbra * (0.88 + 0.12 * sin(_t * 6.0 + la.x)))
					_clarao(ci, la, 7.0, 0.42 * _penumbra)
		for i8 in 26:
			var pb := _bolha(i8, 7.0, 0.32)
			var fo := maxf(0.0, sin(_t * (0.9 + 0.1 * (i8 % 5)) + i8 * 1.7))
			ci.draw_texture_rect(_halo, Rect2((pb - Vector2(6, 6)).round(), Vector2(12, 12)), false, Color(0.55, 1.0, 0.45, 0.55 * fo * _penumbra))
	for h in m.hostes:
		if h.a_vista:
			_clarao(ci, _p(h.x, h.y) + Vector2(0, -6), 34.0, 0.34 * n * (0.9 + 0.1 * sin(_t * 9.0 + h.id)))


## Uma coisinha a pairar no ar, sempre à volta do que se está a ver.
func _bolha(i: int, sobe: float, vira: float) -> Vector2:
	var sx := _acaso(i, 3, 40) * 700.0 + sin(_t * vira + i * 2.1) * 26.0
	var sy := _acaso(i, 7, 41) * 460.0 - _t * sobe * (0.6 + 0.6 * _acaso(i, 5, 42)) + sin(_t * vira * 1.7 + i) * 9.0
	return _canto + Vector2(fposmod(sx - _canto.x, maxf(_vis_tam.x, 1.0)), fposmod(sy - _canto.y, maxf(_vis_tam.y, 1.0)))


## Os esporos do Bosque Lilás e as pétalas das ilhas de coral.
func _pintar_ar(ci: CanvasItem) -> void:
	if not TerrenoMundo.alem(centro.x) or mundo_todo:
		return
	var rg := TerrenoMundo.regiao(centro.x, centro.y / KY)
	_esporos = move_toward(_esporos, 1.0 if rg == 4 else 0.0, 0.01)
	if _esporos <= 0.01:
		return
	for i in 70:
		var p := _bolha(i, 5.0, 0.5).round()
		var g := 2.0 if i % 5 == 0 else 1.0
		var br := 0.45 + 0.4 * sin(_t * 1.4 + i * 1.3)
		ci.draw_rect(Rect2(p, Vector2(g, g)), Color([Color("f4d8ff"), Color("d6ff9c"), Color("ffc8ec")][i % 3], br * _esporos))


func _vista_longe_do_monte() -> bool:
	return centro.distance_to(_p(6540.0, 3960.0)) > 1300.0


func _clarao(ci: CanvasItem, p: Vector2, raio: float, forca: float) -> void:
	ci.draw_texture_rect(_halo, Rect2((p - Vector2(raio, raio * 0.8)).round(), Vector2(raio * 2.0, raio * 1.6)), false, Color(1.0, 0.68, 0.32, forca))


func _atualizar_fumos(delta: float) -> void:
	_prox_brilho -= delta
	if _prox_brilho <= 0.0:
		_prox_brilho = 0.05
		for _k in 8:
			var bq := ecra_para_arte(Vector2(_rng.randf(), _rng.randf()) * get_viewport_rect().size)
			var by := bq.y / KY
			if TerrenoMundo.costa(bq.x, by) < -20.0 or TerrenoMundo.rio_em(bq.x, by) > 4:
				_brilhos.append({"p": bq.round(), "t": 0.0})
				break
	var kb := _brilhos.size() - 1
	while kb >= 0:
		_brilhos[kb]["t"] = float(_brilhos[kb]["t"]) + delta
		if float(_brilhos[kb]["t"]) > 1.1:
			_brilhos.remove_at(kb)
		kb -= 1
	# os vulcões deitam fumo; nas cidades à vista fumam as forjas e as chaminés
	if _lava > 0.05 and _rng.randf() < delta * 30.0 * _lava:
		var bq2 := _p(6540.0, 3960.0) + Vector2(_rng.randf_range(-14, 14), -120)
		if _rng.randf() < 0.45:
			_bombas.append({"p": bq2, "v": Vector2(_rng.randf_range(-62, 62), -_rng.randf_range(60, 125)), "t": 0.0, "ate": 3960.0 * KY + _rng.randf_range(-20, 90)})
		else:
			_fumos.append({"p": bq2, "t": 0.0, "v": Vector2(_rng.randf_range(2, 16), -_rng.randf_range(26, 46)), "fogo": _rng.randf() < 0.45})
	var kbm := _bombas.size() - 1
	while kbm >= 0:
		var bo := _bombas[kbm]
		bo["v"] = (bo["v"] as Vector2) + Vector2(0, 95.0) * delta
		bo["p"] = (bo["p"] as Vector2) + (bo["v"] as Vector2) * delta
		if (bo["p"] as Vector2).y > float(bo["ate"]):
			_fumos.append({"p": bo["p"], "t": 1.0, "v": Vector2(3, -9), "fogo": true})
			_bombas.remove_at(kbm)
		kbm -= 1
	if _rng.randf() < delta * 2.5:
		var vs := Mundo.PAISAGEM.filter(func(q: Dictionary) -> bool: return q["m"] == "vulcao")
		var vv: Dictionary = vs[_rng.randi() % vs.size()]
		_fumos.append({"p": _p(vv["x"], vv["y"]) + Vector2(_rng.randf_range(-16, 16), -118), "t": 0.0, "v": Vector2(_rng.randf_range(4, 9), -_rng.randf_range(12, 18)), "fogo": _rng.randf() < 0.2})
	var vis := Rect2(_canto, _vis_tam).grow(160.0)
	for i2 in m.pov.size():
		var pc := m.pov[i2]
		var ap := _p(pc["x"], pc["y"])
		if not vis.has_point(ap) or float(pc["saque"]) > 0.0 or _rng.randf() > delta * 2.6:
			continue
		var lt: Dictionary = Planta.de(i2)["lotes"]
		if _rng.randf() < 0.45 and lt.has("forja") and Cidades.nivel(m, i2, "forja") > 0:
			var f0: Vector2 = lt["forja"]
			_fumos.append({"p": ap + Vector2(f0.x + 16.0 + _rng.randi_range(0, 2) * 11.0, f0.y * KY - 44.0), "t": 0.0, "v": Vector2(_rng.randf_range(4, 9), -_rng.randf_range(10, 15)), "fogo": _rng.randf() < 0.15})
		else:
			var pq: Array = Planta.pecas_de(i2, pc)
			var ca: Array = pq[_rng.randi() % pq.size()]
			if int(ca[1]) % Pecas.POR_POVO < Pecas.MUROS and int(ca[1]) < Pecas.MARCOS:
				_fumos.append({"p": ap + Vector2(float(ca[2]), float(ca[0]) * KY - 20.0), "t": 0.0, "v": Vector2(_rng.randf_range(2, 5), -_rng.randf_range(6, 10)), "fogo": false, "claro": true})
	for qn in gente.quintas:
		if not (qn["casas"] as Array).is_empty() and _rng.randf() < delta * 1.6:
			var cs: Vector2 = qn["casas"][0][1]
			if vis.has_point(_p(cs.x, cs.y)):
				_fumos.append({"p": _p(cs.x, cs.y) + Vector2(4, -26), "t": 0.0, "v": Vector2(_rng.randf_range(2, 5), -_rng.randf_range(6, 10)), "fogo": false, "claro": true})
	for i in m.pov.size():
		var p := m.pov[i]
		if float(p["saque"]) > 0.0 and _rng.randf() < delta * 6.0:
			var a := _p(float(p["x"]) + _rng.randf_range(-90, 90), float(p["y"]) + _rng.randf_range(-70, 70))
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

## W A S D levam a companhia. O tempo anda enquanto ela anda.
func _guiar_companhia(eu: Hoste) -> void:
	if eu == null or mundo_todo or not m.encontro.is_empty() or get_viewport().gui_get_focus_owner() is LineEdit or Input.is_key_pressed(KEY_CTRL) or (painel != null and painel._janela_aberta()):
		_guia = false
		return
	var d := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if d != Vector2.ZERO:
		_guia = true
		seguir = true
		por_a_andar()
		m.guiar(eu, d)
	elif _guia:
		_guia = false
		m.largar_guia(eu)
		mudou.emit()


## Põe o tempo a andar só enquanto a companhia estiver a caminho.
func por_a_andar() -> void:
	if pausa:
		pausa = false
		_sozinho = true
		mudou.emit()


## Tecla F: ir atrás do inimigo à vista mais perto.
func perseguir_perto() -> void:
	var eu := m.jogador()
	var melhor: Hoste = null
	var dm := 1500.0
	for h in m.hostes:
		if h.lado != 0 and h.a_vista and h.no_mar == eu.no_mar and m.em_guerra(0, h.lado):
			var dd := Vector2(h.x, h.y).distance_to(Vector2(eu.x, eu.y))
			if dd < dm:
				dm = dd
				melhor = h
	if melhor == null:
		aviso.emit(Lingua.t("Não há inimigos à vista."), 0)
		return
	m.mandar_perseguir(eu, melhor)
	seguir = true
	por_a_andar()
	aviso.emit(Lingua.t("A tua hoste vai atrás de %s.") % Lingua.t(melhor.nome), 0)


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
			if por_baixo.has("pov") and Cidades.e_tua(m, int(por_baixo["pov"])) and b.double_click:
				governar.emit(int(por_baixo["pov"]))
				return
			escolhida = por_baixo.has("hoste") and eu != null and int(por_baixo["hoste"]) == eu.id
			if b.double_click and escolhida:
				centrar_na_hoste()
			mudou.emit()
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			_mandar(b.position)
	elif ev is InputEventMouseMotion and _arrastar_meio:
		var mm := ev as InputEventMouseMotion
		seguir = false
		_centro_alvo -= mm.relative / zoom
		centro = _centro_alvo
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_SPACE:
				pausa = not pausa
				_sozinho = false
				mudou.emit()
			KEY_F:
				perseguir_perto()
			KEY_1:
				_sozinho = _sozinho or pausa and m.jogador() != null and m.jogador().a_andar
				velocidade = 1.0
				pausa = false
				mudou.emit()
			KEY_2:
				velocidade = 2.5
				pausa = false
				mudou.emit()
			KEY_3:
				velocidade = 6.0
				pausa = false
				mudou.emit()
			KEY_C:
				seguir = true
				centrar_na_hoste()
			KEY_B:
				pedir_batedor()
			KEY_M:
				ver_mundo(not mundo_todo)
				_centro_alvo = centro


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
	if mundo_todo:
		ver_mundo(false)
	_centro_alvo = Vector2(q.x * Mundo.LARG, q.y * Mundo.ALT * KY)
	if _centro_alvo.distance_to(centro) > 2500.0:
		centro = _centro_alvo


func _mandar(pos: Vector2) -> void:
	var eu := m.jogador()
	if eu == null or not m.encontro.is_empty():
		return
	_ver_por_baixo()
	if por_baixo.has("hoste"):
		var h := m.hoste(int(por_baixo["hoste"]))
		if h != null and h.lado != eu.lado:
			m.mandar_perseguir(eu, h)
			seguir = true
			por_a_andar()
			aviso.emit(Lingua.t("A tua hoste vai atrás de %s.") % Lingua.t(h.nome), 0)
			mudou.emit()
			return
	if por_baixo.has("pov"):
		var i: int = por_baixo["pov"]
		m.mandar_para_povoacao(eu, i)
		seguir = true
		por_a_andar()
		aviso.emit(Lingua.t("A caminho de %s.") % Lingua.t(String(m.pov[i]["nome"])), 0)
		mudou.emit()
		return
	var w := ecra_para_mundo(pos)
	m.mandar(eu, w)
	if eu.caminho.is_empty():
		aviso.emit(Lingua.t("Não há caminho até lá."), 0)
	else:
		seguir = true
		por_a_andar()
	mudou.emit()


# ---------- desenhar o que mexe ----------

func _pintar_vivos(ci: CanvasItem) -> void:
	if m == null:
		return
	_sombras.limpar()
	_sombras.tela.queue_redraw()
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
	# onde foram vistas pela última vez as hostes que já não se veem
	for hv in m.hostes:
		if not hv.a_vista and hv.visto_h > -900.0 and m.hora - hv.visto_h < 72.0:
			var pv := _p(hv.visto.x, hv.visto.y).round()
			ci.draw_texture_rect_region(atlas, Rect2(pv.x - 24, pv.y - 5, 48, 12), Figuras.pecas["anel_c"]["r"], Color(1.0, 0.55, 0.45, 0.35))
	_pintar_covis(ci)
	# o que anda, de trás para a frente; o que passa por trás de uma serra ou da capital fica tapado
	var ordem: Array[Dictionary] = []
	for h in m.hostes:
		if h.a_vista:
			ordem.append({"y": h.y, "x": h.x, "h": h})
	for bt2 in m.batedores:
		ordem.append({"y": bt2["y"], "x": bt2["x"], "b": bt2})
	var cp := m.pov[0]
	var vis := Rect2(_canto.x, _canto.y / KY, _vis_tam.x, _vis_tam.y / KY).grow(70.0)
	gente.inverno = _inv
	gente.juntar(ordem, vis, _t)
	for mo: Vector2 in _moinhos:
		if vis.has_point(mo) and m.conhecido(mo.x, mo.y):
			ordem.append({"y": mo.y, "x": mo.x, "moi": mo})
	for tp in _tapa:
		for q3 in ordem:
			if q3.has("tex") or float(q3["y"]) >= float(tp["y"]):
				continue
			var a3 := _p(q3["x"], q3["y"])
			if Rect2(tp["o"], (tp["tex"] as Texture2D).get_size()).intersects(Rect2(a3 - Vector2(16, 34), Vector2(32, 36))):
				ordem.append(tp)
				break
	var postas := {}
	for q5 in ordem.duplicate():
		if not q5.has("h") and not q5.has("b"):
			continue
		var pq := Vector2(q5["x"], q5["y"])
		for i7 in m.pov.size():
			var pv2 := m.pov[i7]
			var dl := pq - Vector2(pv2["x"], pv2["y"])
			if absf(dl.x) > float(Planta.de(i7)["raio"]) + 40.0 or absf(dl.y) > float(Planta.de(i7)["raio"]) + 40.0:
				continue
			var caixa := Rect2(_p(pq.x, pq.y) - Vector2(16, 34), Vector2(32, 36))
			for pe2: Array in Planta.pecas_de(i7, pv2):
				if float(pe2[0]) <= dl.y or float(pe2[0]) > dl.y + 170.0 or absf(float(pe2[2]) - dl.x) > 80.0:
					continue
				var rp: Array = Pecas.R[int(pe2[1])]
				var ap2 := _p(float(pv2["x"]) + float(pe2[2]), float(pv2["y"]) + float(pe2[3] if pe2.size() > 3 else pe2[0]))
				if caixa.intersects(Rect2(ap2 - Vector2(rp[4], rp[5]), Vector2(minf(rp[2], rp[4] * 2.0), rp[3]))):
					var ch := "%d,%d,%d" % [i7, int(pe2[2]), int(pe2[0])]
					if not postas.has(ch):
						postas[ch] = true
						ordem.append({"y": float(pv2["y"]) + float(pe2[0]), "x": pq.x, "pc": pe2[1], "a": ap2})
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	for q4 in ordem:
		if q4.has("h"):
			_pintar_hoste(ci, atlas, q4["h"])
		elif q4.has("b"):
			_pintar_batedor(ci, atlas, q4["b"])
		elif q4.has("moi"):
			_pintar_moinho(ci, q4["moi"])
		elif q4.has("g") or q4.has("beira"):
			gente.desenhar(ci, q4, _t)
		elif q4.has("pc"):
			_peca_cidade(ci, q4["pc"], q4["a"])
		else:
			ci.draw_texture(q4["tex"], q4["o"])
	# a flâmula e os pássaros da torre de Aldermar
	var ac := _p(cp["x"], cp["y"]).round()
	var fl := ac + Vector2(0, -350)
	ci.draw_rect(Rect2(fl + Vector2(0, -4), Vector2(1, 9)), Color("6b4519"))
	for xx in 13:
		var on := roundf(sin(_t * 6.0 - xx * 0.75) * minf(1.6, xx * 0.25))
		ci.draw_rect(Rect2(fl + Vector2(1 + xx, -4 + on), Vector2(1, maxf(1.0, roundf(6.0 * (1.0 - xx / 13.0))))), Color("3c6fb8") if xx % 5 != 2 else Color("f4cb5c"))
	for i6 in 9:
		var an6 := _t * (0.35 + 0.03 * (i6 % 3)) + i6 * 0.7
		var pa := (ac + Vector2(cos(an6) * (70.0 + i6 * 7.0), -250.0 + sin(an6) * 26.0 + i6 * 5.0)).round()
		var bate := int(_t * 7.0 + i6 * 1.7) % 3
		var cb := Color(0.10, 0.10, 0.16)
		ci.draw_rect(Rect2(pa, Vector2(1, 1)), cb)
		ci.draw_rect(Rect2(pa + Vector2(-2, -1 if bate == 0 else (0 if bate == 1 else 1)), Vector2(2, 1)), cb)
		ci.draw_rect(Rect2(pa + Vector2(1, -1 if bate == 0 else (0 if bate == 1 else 1)), Vector2(2, 1)), cb)
	_pintar_ar(ci)
	_pintar_dragao(ci)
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


## O dragão de Vharn no mapa: pousado no covil ou a voar por cima das terras.
func _pintar_dragao(ci: CanvasItem) -> void:
	if not Dragao.acordado(m):
		return
	var d := m.dragao
	var q := Vector2(d["x"], d["y"])
	if not m.conhecido(q.x, q.y):
		return
	var p := _p(q.x, q.y)
	if d["fase"] == "pousa":
		Campo.desenhar_fera(ci, 40 if fmod(_t, 2.4) > 1.2 else 41, _p(q.x + 90.0, q.y + 40.0), false)
		return
	var al := Dragao.COVIL if int(d["alvo"]) < 0 else m.porta(int(d["alvo"]))
	var v := (al - q).normalized()
	var pf := Campo.peca_da_fera(Vector2(v.x, v.y * KY), int(_t * 9.0) % 8)
	Campo.desenhar_fera(ci, pf[0], p + Vector2(0, sin(_t * 1.7) * 3.0), pf[1])


## As setas de ouro: o guia, o trabalho, a palavra dada e as histórias. Se o sítio estiver fora do ecrã, aponta-se da borda.
func _pintar_missoes(ci: CanvasItem, jan: Vector2, pm: PainelMapa) -> void:
	var primeiro := true
	for o: Dictionary in pm.objetivos:
		var s: Vector2 = o["onde"]
		if s == Vector2.INF:
			continue
		var forte := primeiro
		primeiro = false
		var e := arte_para_ecra(_p(s.x, s.y) + Vector2(0, -26))
		var dentro := Rect2(Vector2(90, 90), (jan - Vector2(120, 130)).max(Vector2.ONE)).has_point(e)
		var a := e.clamp(Vector2(100, 130), (jan - Vector2(60, 60)).max(Vector2(100, 130))).round()
		var y := roundf(sin(_t * 3.0) * 4.0) if dentro else 0.0
		var r := 22.0 if forte else 16.0
		var ouro := Color("ffd766") if forte else Color("d8b878")
		if forte:
			ci.draw_arc(a + Vector2(0, y), r + 5.0 + 4.0 * fposmod(_t, 1.0), 0, TAU, 32, Color(1.0, 0.84, 0.4, 0.7 * (1.0 - fposmod(_t, 1.0))), 3.0)
		ci.draw_circle(a + Vector2(0, y), r, Color(0.07, 0.08, 0.10, 0.92))
		ci.draw_arc(a + Vector2(0, y), r, 0, TAU, 32, ouro, 2.5)
		if dentro:
			ci.draw_colored_polygon(PackedVector2Array([a + Vector2(-8, y + r - 1), a + Vector2(8, y + r - 1), a + Vector2(0, y + r + 12)]), ouro)
		else:
			var u := (e - a).normalized()
			ci.draw_colored_polygon(PackedVector2Array([a + u.orthogonal() * 8.0 + u * r, a - u.orthogonal() * 8.0 + u * r, a + u * (r + 13.0)]), ouro)
		Ui.desenhar_icone(ci, o["ic"], Rect2(a + Vector2(-r * 0.62, y - r * 0.62), Vector2(r, r) * 1.24), Color("ffe9b0"))
		if forte:
			var tx := Objetivos.longe(m, s)
			var ft := Tema.texto_forte
			var w := ft.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var pt := (a + Vector2(-w / 2.0, y - r - 9.0)).clamp(Vector2(8, 20), jan - Vector2(w + 8, 8))
			ci.draw_string_outline(ft, pt, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0.05, 0.05, 0.08, 0.9))
			ci.draw_string(ft, pt, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe9b0"))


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
	ci.draw_texture_rect_region(Figuras.folha(0), Rect2(base - Figuras.PE, Vector2(Figuras.CL, Figuras.CA)), Rect2(o, Vector2(Figuras.CL, Figuras.CA)))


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


## As pegadas do bicho que se segue, e o círculo onde foi visto quem procuras.
func _pintar_rasto(ci: CanvasItem) -> void:
	if m.gloria.has("rasto"):
		var rt: Dictionary = m.gloria["rasto"]
		var pts: Array = rt["pts"]
		var de := Vector2(rt["de"][0], rt["de"][1])
		for i in mini(int(rt["n"]) + 1, pts.size()):
			var a := Vector2(pts[i][0], pts[i][1])
			var ant := Vector2(pts[i - 1][0], pts[i - 1][1]) if i > 0 else de
			var u := (a - ant).normalized()
			# umas pegadas de cada lado do sinal, mais fracas ao longe
			for k in 9:
				var s := a + u * (k - 6) * 34.0 + u.orthogonal() * (9.0 if k % 2 == 0 else -9.0)
				if TerrenoMundo.custo(s.x, s.y) <= 0.0:
					continue
				_pegada(ci, _p(s.x, s.y).round(), 0.95 - absf(k - 6) * 0.10)
	var w := m.trabalho
	if w.get("tipo", "") == "caca" and w.has("vx") and not w.get("feito", false):
		var h := m.hoste(int(w["hoste"]))
		if h != null and not h.a_vista:
			var c := _p(float(w["vx"]), float(w["vy"]))
			var r := 26.0
			for q in 20:
				var t0 := q * TAU / 20.0 + _t * 0.15
				ci.draw_arc(c, r, t0, t0 + TAU / 34.0, 4, Color(1.0, 0.45, 0.32, 0.9), 2.0)


func _pegada(ci: CanvasItem, p: Vector2, alfa: float) -> void:
	# borda clara, cova escura e três dedos com garra
	var luz := Color(0.93, 0.87, 0.68, 0.55 * alfa)
	var cor := Color(0.13, 0.06, 0.05, 0.85 * alfa)
	ci.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(11, 6)), luz)
	ci.draw_rect(Rect2(p + Vector2(-4, 0), Vector2(9, 4)), cor)
	ci.draw_rect(Rect2(p + Vector2(-3, 4), Vector2(7, 1)), cor)
	for x: int in [-5, -1, 3]:
		var y := -4 if x == -1 else -3
		ci.draw_rect(Rect2(p + Vector2(x, y), Vector2(3, 3)), cor)
		ci.draw_rect(Rect2(p + Vector2(x + 1, y - 1), Vector2(1, 1)), cor)


## As criaturas nos covis: vêem-se de longe, quando já se passou por ali.
func _pintar_covis(ci: CanvasItem) -> void:
	_pintar_rasto(ci)
	for k in Covis.C.size():
		var o := Covis.onde(m, k)
		var p := _p(o.x, o.y)
		if not Covis.vivo(m, k) or not Rect2(_canto, _vis_tam).grow(90.0).has_point(p) or not m.conhecido(o.x, o.y):
			continue
		var e := 0.46
		var esp := m.jogador() != null and m.jogador().x < o.x
		var qd := (int(_t * 1.5) + k) & 1
		ci.draw_texture_rect_region(Figuras.atlas, Rect2(p.x - 22, p.y - 5, 44, 11), Figuras.pecas["sombra_c"]["r"], Color(0, 0, 0, 0.45))
		for q in 3:
			ci.draw_rect(Rect2((p + Vector2([-30, 26, 34][q], [2, 6, -1][q])).round(), Vector2(5, 1)), Color("e8dcc0"))
			ci.draw_rect(Rect2((p + Vector2([-29, 27, 35][q], [1, 5, -2][q])).round(), Vector2(1, 3)), Color("e8dcc0"))
		ci.draw_texture_rect_region(tex("colossos"), Rect2(p.x - (116.0 if esp else 92.0) * e, p.y - 148.0 * e, (-208.0 if esp else 208.0) * e, 160.0 * e), Rect2(qd * 208, Colossos.linha(Covis.C[k]["b"]) * 160, 208, 160))


func _pintar_hoste(ci: CanvasItem, atlas: Texture2D, h: Hoste) -> void:
	var base := (_p(h.x, h.y) * zoom).round() / zoom
	var eq: Dictionary = Tema.EQUIPAS[h.lado]
	var sel := h.lado == 0 and escolhida
	var baixo: bool = int(por_baixo.get("hoste", -1)) == h.id
	# anel no chão
	var anel: Rect2 = Figuras.pecas["anel_c"]["r"]
	var cor_anel := Color(1.0, 0.86, 0.45, 0.95) if sel else Color(eq["clara"], 0.75 if baixo else 0.5)
	ci.draw_texture_rect_region(atlas, Rect2(base.x - 24, base.y - 5, 48, 12), anel, cor_anel)
	if h.no_mar:
		_pintar_navios(ci, h, base)
		return
	if h.lado == 0:
		gente.comboio(ci, h, base, _t)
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
	var n := clampi(1 + int(h.homens() / 40.0), 1, 5)
	var bonecos: Array[Dictionary] = []
	for i in n:
		var tipo: String = tipos[mini(i, tipos.size() - 1)] if not tipos.is_empty() else "levas"
		if tipo == "general" and i > 0:
			tipo = tipos[0]
		if Colossos.e_um(tipo):
			tipo = "lanceiros"
		bonecos.append({"tipo": tipo, "o": lugares[i]})
	# as criaturas vão atrás, por cima das cabeças de toda a gente
	for uc in h.unidades:
		var lc := Colossos.linha(String(uc["tipo"]))
		if lc >= 0 and int(uc["homens"]) > 0:
			var ec := 0.34
			var esp := cos(h.dir) < -0.1
			var pc := base + Vector2(-17.0 if not esp else 17.0, -3.0)
			var ps := 0 if not h.a_andar else 2 + int(_t * 5.0) % 4
			ci.draw_texture_rect_region(tex("colossos"), Rect2(pc.x - (116.0 if esp else 92.0) * ec, pc.y - 148.0 * ec, (-208.0 if esp else 208.0) * ec, 160.0 * ec), Rect2(ps * 208, lc * 160, 208, 160))
			break
	bonecos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["o"] as Vector2).y < (b["o"] as Vector2).y)
	# o estandarte atrás de todos
	var mastro := base + Vector2(1, -6)
	ci.draw_rect(Rect2(mastro + Vector2(0, -22), Vector2(1, 22)), Color("3a2a1e"))
	ci.draw_texture(Brasao.tex_bandeira(Brasao.do_reino(m, h.lado), 13, 9, int(_t * 3.0 + h.id) & 1 if h.a_andar else 0), mastro + Vector2(0, -25))
	ci.draw_rect(Rect2(mastro + Vector2(0, -23), Vector2.ONE), Color("e8c66a"))
	for i2 in bonecos.size():
		var bo: Dictionary = bonecos[i2]
		var o: Vector2 = bo["o"]
		var ti := Figuras.indice_tipo(String(bo["tipo"]))
		var pose := Figuras.PARADO
		if h.a_andar:
			pose = Figuras.PASSO1 if int(_t * 5.0 + i2 * 0.7) % 2 == 0 else Figuras.PASSO2
		var orig := Figuras.origem(ti, 0, (h.id + i2) % Figuras.N_VAR, vista, pose)
		var pe := base + o
		_sombras.juntar(Figuras.folha(h.lado), Rect2(pe - Figuras.PE, Vector2(Figuras.CL, Figuras.CA)), Rect2(orig, Vector2(Figuras.CL, Figuras.CA)), pe)
		ci.draw_texture_rect_region(Figuras.folha(h.lado), Rect2(pe - Figuras.PE, Vector2(Figuras.CL, Figuras.CA)), Rect2(orig, Vector2(Figuras.CL, Figuras.CA)))


## Os navios de quem anda no mar, com a esteira atrás.
func _pintar_navios(ci: CanvasItem, h: Hoste, base: Vector2) -> void:
	var dir := posmod(roundi(h.dir / (TAU / 16.0)), 16)
	var u := Vector2(cos(h.dir), sin(h.dir) * KY)
	var lado := Vector2(-sin(h.dir), cos(h.dir) * KY)
	var nn := mini(3, maxi(1, h.navios.size()))
	var lugares := [Vector2.ZERO, -u * 40.0 + lado * 34.0, -u * 40.0 - lado * 34.0]
	var ns: Array[Dictionary] = []
	for i in nn:
		ns.append({"o": base + lugares[i], "t": String(h.navios[i]["tipo"]) if i < h.navios.size() else "barca"})
	ns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["o"] as Vector2).y < (b["o"] as Vector2).y)
	for q in ns:
		var a: Vector2 = q["o"] + Vector2(0, roundf(sin(_t * 1.6 + h.id) * 1.2))
		if h.a_andar:
			for k in range(3, 15):
				var c := a - u * k * 5.0
				var ab := k * 1.1
				for s: float in [-1.0, 1.0]:
					var e := (c + lado * ab * s + Vector2(sin(_t * 5.0 + k) * 1.0, 0)).round()
					ci.draw_rect(Rect2(e, Vector2(3 if k < 9 else 2, 1)), Color(0.90, 0.97, 0.97, 0.75 - k * 0.045))
		ci.draw_texture_rect_region(tex("navio_" + String(q["t"])), Rect2((a - Vector2(56, 84)).round(), Vector2(112, 112)), Rect2(dir * 112, h.lado * 112, 112, 112))


## Por cima de tudo, no ecrã: nomes das povoações e dos sítios, e as placas das hostes.
func _pintar_sobre(ci: CanvasItem) -> void:
	if m == null or not ativo:
		return
	Tema.usar("cronica")
	var f := Tema.pixel
	var ft := Tema.texto_forte
	var jan := get_viewport_rect().size
	if mundo_todo:
		_pintar_mundo_todo(ci, jan)
		return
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
		var e2 := arte_para_ecra(_p(float(p["x"]), float(p["y"])) + Vector2(0, float(Planta.de(i)["baixo"]) * KY + (12.0 if p["tipo"] != "aldeia" else 8.0)))
		if not Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e2):
			continue
		var nome := Lingua.t(String(p["nome"]))
		var tam2 := 15 if p["tipo"] == "aldeia" else (27 if p["tipo"] == "cidade" else 19)
		var w2 := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		var caixa := Rect2(e2 + Vector2(-w2 / 2.0 - 15, 2), Vector2(w2 + 30, tam2 + 9))
		_letreiro(ci, caixa, Mundo.REINOS[int(p["lado"])]["cor"] if int(p["lado"]) > 0 else Brasao.cor(int(Brasao.de(m)["c1"])))
		if p["tipo"] != "aldeia" or int(p["lado"]) == 0:
			var ae := roundf(tam2 * 1.75)
			ci.draw_texture_rect(Brasao.textura(Brasao.do_reino(m, int(p["lado"])), 20, 24, "escudo"), Rect2(caixa.position + Vector2(-ae * 0.62, (caixa.size.y - ae) / 2.0), Vector2(ae * 0.84, ae)).abs(), false)
		ci.draw_string(f, caixa.position + Vector2(15, tam2 + 2), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, Tema.OSSO)
		if float(p["saque"]) > 0.0:
			var s := Lingua.t("saqueada")
			ci.draw_string(ft, caixa.position + Vector2(8, tam2 + 18), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.MAU_VIVO)
	var tn := Torneio.onde(m)
	if tn >= 0:
		var et := arte_para_ecra(_p(m.pov[tn]["x"], m.pov[tn]["y"]) + Vector2(0, -78))
		if Rect2(Vector2(-60, -60), jan + Vector2(120, 120)).has_point(et):
			et = (et + Vector2(0, sin(_t * 2.0) * 4.0)).round()
			Ui.pintar_lacre(ci, et, "ouro", 1, "laurels", 26.0, 0.0, 0.62)
			var tt := Lingua.t("Torneio")
			var wt := f.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			ci.draw_string_outline(f, et + Vector2(-wt / 2.0, -30), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0.05, 0.04, 0.03, 0.85))
			ci.draw_string(f, et + Vector2(-wt / 2.0, -30), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffe2a0"))
	for cp in m.campas:
		var ecp := arte_para_ecra(_p(cp["x"], cp["y"])).round()
		if not Rect2(Vector2(-60, -60), jan + Vector2(120, 120)).has_point(ecp):
			continue
		var zg := roundf(zoom * 1.6)
		for bl: Array in [[-3, -8, 6, 8, "2a2622"], [-2, -9, 4, 1, "2a2622"], [-2, -8, 4, 7, "8d8577"], [-2, -8, 1, 7, "c9c0ae"], [-1, -6, 2, 1, "4a463e"], [-1, -4, 2, 1, "4a463e"], [-4, -1, 8, 1, "4a6a34"], [2, -3, 1, 2, "d8606a"]]:
			ci.draw_rect(Rect2(ecp + Vector2(bl[0], bl[1]) * zg, Vector2(bl[2], bl[3]) * zg), Color(String(bl[4])))
		if zoom < 3:
			continue
		var wc := ft.get_string_size(cp["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		ci.draw_string_outline(ft, ecp + Vector2(-wc / 2.0, 16), cp["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.05, 0.05, 0.05, 0.7))
		ci.draw_string(ft, ecp + Vector2(-wc / 2.0, 16), cp["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.93, 0.90, 0.80, 0.9))
	var wt := m.trabalho
	if wt.get("tipo", "") == "caca" and wt.has("vx") and not wt.get("feito", false) and m.hoste(int(wt["hoste"])) != null and not m.hoste(int(wt["hoste"])).a_vista:
		var ew := arte_para_ecra(_p(float(wt["vx"]), float(wt["vy"])) + Vector2(0, 34))
		var hw := int(m.hora - float(wt["vh"]))
		var tw := Lingua.t("%s: vistos aqui há %d h") % [Lingua.t(String(wt["nome"])), hw]
		var ww := ft.get_string_size(tw, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		ci.draw_rect(Rect2(ew + Vector2(-ww / 2.0 - 6, -15), Vector2(ww + 12, 20)), Color(0.20, 0.07, 0.05, 0.80))
		ci.draw_string(ft, ew + Vector2(-ww / 2.0, 0), tw, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.86, 0.74))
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
		var e3 := arte_para_ecra(_p(h.x, h.y) + Vector2(0, -36))
		if not Rect2(Vector2(-200, -50), jan + Vector2(400, 100)).has_point(e3):
			continue
		var amigo := h.lado != 0 and not m.em_guerra(0, h.lado)
		if amigo and zoom < 3 and int(por_baixo.get("hoste", -1)) != h.id:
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
	if painel != null:
		_pintar_missoes(ci, jan, painel)
	if a_mandar_batedor:
		var rt := get_viewport().get_mouse_position()
		ci.draw_arc(rt, float(Mundo.VISAO["batedor"]) * zoom, 0.0, TAU, 72, Color(0.62, 0.86, 1.0, 0.35), 2.0)
		ci.draw_arc(rt, 12.0, 0.0, TAU, 24, Color(0.62, 0.86, 1.0, 0.95), 2.0)


func refazer_letreiros() -> void:
	_sobre.queue_redraw()


## Uma tira de pergaminho com as pontas na cor de quem manda ali.
func _letreiro(ci: CanvasItem, r: Rect2, cor: Color) -> void:
	var q := r.position.round()
	var t := r.size.round()
	for lado in 2:
		var x := q.x - 5.0 if lado == 0 else q.x + t.x - 5.0
		var d := -1.0 if lado == 0 else 1.0
		var xx := x + (0.0 if lado == 0 else 10.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(xx - d * 12.0, q.y + 4), Vector2(xx + d * 5.0, q.y + 4), Vector2(xx + d * 0.0, q.y + 4 + t.y / 2.0), Vector2(xx + d * 5.0, q.y + 4 + t.y), Vector2(xx - d * 12.0, q.y + 4 + t.y)]), cor.darkened(0.25))
	ci.draw_rect(Rect2(q + Vector2(1, 3), t), Color(0.05, 0.03, 0.02, 0.45))
	ci.draw_rect(Rect2(q - Vector2.ONE, t + Vector2(2, 2)), Color("4a2c14"))
	ci.draw_rect(Rect2(q, t), Color("ead2a0"))
	ci.draw_rect(Rect2(q, Vector2(t.x, 2)), Color("f8eac4"))
	ci.draw_rect(Rect2(q + Vector2(0, t.y - 3), Vector2(t.x, 3)), Color("cfae78"))
	ci.draw_rect(Rect2(q, Vector2(4, t.y)), cor)
	ci.draw_rect(Rect2(q + Vector2(t.x - 4, 0), Vector2(4, t.y)), cor)


## O mundo inteiro: a imagem grande, as rotas, as cidades e quem anda à vista.
func _pintar_mundo_todo(ci: CanvasItem, jan: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, jan), Color(0.10, 0.22, 0.36, 0.0))
	var f := Tema.pixel
	var ft := Tema.texto_forte
	for ro: Dictionary in Mundo.ROTAS:
		var pts := _linha_da_rota(ro)
		var cor := Color("1d468c", 0.75) if ro["mar"] else Color("8a3a0c", 0.75)
		for i in pts.size() - 1:
			var a := arte_para_ecra(_p(pts[i].x, pts[i].y))
			var b := arte_para_ecra(_p(pts[i + 1].x, pts[i + 1].y))
			ci.draw_dashed_line(a, b, cor, 2.0, 7.0)
	_pintar_zonas(ci, f, ft)
	var ocupados: Array[Rect2] = []
	if m.zonas.size() == Geografia.ZONAS.size():             # os nomes desviam-se dos círculos
		for k in m.zonas.size():
			var rz := 14.0 + sqrt(float(m.zonas[k]["vale"])) * 0.62
			ocupados.append(Rect2(arte_para_ecra(_p(Geografia.ZONAS[k]["x"], Geografia.ZONAS[k]["y"])) - Vector2(rz, rz), Vector2(rz, rz) * 2.0))
	for passada: String in ["cidade", "vila"]:
		for p in m.pov:
			if p["tipo"] != passada:
				continue
			var e := arte_para_ecra(_p(p["x"], p["y"]))
			var tam := 21 if passada == "cidade" else 14
			var nome := Lingua.t(String(p["nome"]))
			var w := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var cor2: Color = Mundo.REINOS[int(p["lado"])]["escura"]
			var cx := Rect2()
			var bate := true
			for sitio: Vector2 in [Vector2(-w / 2.0 - 5, 5), Vector2(-w / 2.0 - 5, -tam - 9), Vector2(8, -tam / 2.0 - 2), Vector2(-w - 18, -tam / 2.0 - 2), Vector2(-w / 2.0 - 5, 22), Vector2(-w / 2.0 - 5, -tam - 26)]:
				cx = Rect2(e + sitio, Vector2(w + 10, tam + 5))
				bate = false
				for o in ocupados:
					bate = bate or o.intersects(cx)
				if not bate:
					break
			if bate:
				if passada == "vila":
					continue
				cx.position = e + Vector2(-w / 2.0 - 5, 5)
			ocupados.append(cx)
			ci.draw_circle(e, 5.0 if passada == "cidade" else 3.5, Color("2b1712"))
			ci.draw_circle(e, 3.5 if passada == "cidade" else 2.2, Mundo.REINOS[int(p["lado"])]["cor"])
			ci.draw_string_outline(f, cx.position + Vector2(5, tam), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color("efd9a8"))
			ci.draw_string(f, cx.position + Vector2(5, tam), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor2)
	for h in m.hostes:
		if h.a_vista:
			var e2 := arte_para_ecra(_p(h.x, h.y))
			ci.draw_circle(e2, 5.5 if h.lado == 0 else 4.0, Color("1a1418"))
			ci.draw_circle(e2, 4.0 if h.lado == 0 else 2.8, Color("ffd766") if h.lado == 0 else (Color("ff5a48") if m.em_guerra(0, h.lado) else Mundo.REINOS[h.lado]["clara"]))
			if h.lado == 0:
				ci.draw_arc(e2, 10.0 + 3.0 * sin(_t * 3.0), 0, TAU, 28, Color("ffd766"), 2.0)
	var eu := m.jogador()
	if eu != null and not eu.caminho.is_empty():
		var ant := arte_para_ecra(_p(eu.x, eu.y))
		for q in eu.caminho:
			var z := arte_para_ecra(_p(q.x, q.y))
			ci.draw_line(ant, z, Color(1.0, 0.95, 0.7, 0.9), 2.0)
			ant = z
	if alvo_mundo != Vector2.INF:
		# um X vermelho, como nos mapas a sério
		var ax := arte_para_ecra(_p(alvo_mundo.x, alvo_mundo.y))
		var rr := 13.0 + 3.0 * sin(_t * 4.0)
		for sg: float in [-1.0, 1.0]:
			ci.draw_line(ax + Vector2(-rr, -rr * sg), ax + Vector2(rr, rr * sg), Color("efd9a8"), 9.0)
		for sg2: float in [-1.0, 1.0]:
			ci.draw_line(ax + Vector2(-rr, -rr * sg2), ax + Vector2(rr, rr * sg2), Color("b01818"), 5.0)
		ci.draw_arc(ax, rr + 12.0, 0, TAU, 40, Color("b01818"), 3.0)
	var aj := Lingua.t("Círculos: zonas de comércio, na cor de quem manda · clique direito para marchar · M para voltar")
	var wa := ft.get_string_size(aj, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	ci.draw_rect(Rect2((jan.x - wa) / 2.0 - 10, jan.y - 30, wa + 20, 24), Color(0.05, 0.05, 0.07, 0.7))
	ci.draw_string(ft, Vector2((jan.x - wa) / 2.0, jan.y - 13), aj, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.93, 0.9, 0.78))


## As zonas de comércio, com a cor de quem manda e as setas por onde a riqueza escorre.
func _pintar_zonas(ci: CanvasItem, f: Font, ft: Font) -> void:
	if m.zonas.size() != Geografia.ZONAS.size():
		return
	var meio: Array[Vector2] = []
	for z: Dictionary in Geografia.ZONAS:
		meio.append(arte_para_ecra(_p(z["x"], z["y"])))
	for k in meio.size():
		for o: int in Geografia.ZONAS[k]["liga"]:
			var u := (meio[o] - meio[k]).normalized()
			var a := meio[k] + u * 26.0
			var b := meio[o] - u * 26.0
			var n := Vector2(-u.y, u.x)
			ci.draw_line(a, b, Color("efd9a8", 0.6), 5.0)
			ci.draw_line(a, b, Color("a8242a", 0.8), 2.0)
			ci.draw_colored_polygon(PackedVector2Array([b + u * 7.0, b - u * 5.0 + n * 6.0, b - u * 5.0 - n * 6.0]), Color("a8242a"))
			var fl := fposmod(_t * 0.22 + k * 0.17, 1.0)
			ci.draw_circle(a.lerp(b, fl), 2.8, Color("5a1410"))
	for k in meio.size():
		var z: Dictionary = Geografia.ZONAS[k]
		var e := m.zonas[k]
		var cor: Color = Mundo.REINOS[int(e["dono"])]["cor"] if int(e["dono"]) >= 0 else Color(0.5, 0.5, 0.5)
		var r := 13.0 + sqrt(float(e["vale"])) * 0.62
		ci.draw_circle(meio[k], r + 3.0, Color(0.07, 0.05, 0.05, 0.75))
		ci.draw_circle(meio[k], r, Color(cor, 0.92))
		ci.draw_arc(meio[k], r, 0, TAU, 36, Color("ffd766"), 2.0)
		if float(e["tua"]) > 0.01:
			ci.draw_arc(meio[k], r + 3.0, -PI / 2.0, -PI / 2.0 + TAU * float(e["tua"]), 36, Color("8fd0ff"), 4.0)
		var v := str(roundi(float(e["vale"])))
		var wv := ft.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		ci.draw_string_outline(ft, meio[k] + Vector2(-wv / 2.0, 5), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.05, 0.04, 0.04, 0.9))
		ci.draw_string(ft, meio[k] + Vector2(-wv / 2.0, 5), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff2cc"))
		if get_viewport().get_mouse_position().distance_to(meio[k]) < r + 8.0:
			var nm := Lingua.t(String(z["nome"])) + " · " + (Lingua.t(String(Mundo.REINOS[int(e["dono"])]["curto"])) if int(e["dono"]) >= 0 else Lingua.t("ninguém")) + " · " + Lingua.t("a tua parte: %d%%") % roundi(float(e["tua"]) * 100.0)
			var cxn := Rect2(meio[k] + Vector2(-f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0 - 8, -r - 32.0), Vector2(f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 16, 25))
			ci.draw_rect(cxn, Color("ead2a0"))
			ci.draw_rect(cxn, Color("4a2c14"), false, 2.0)
			ci.draw_string(f, cxn.position + Vector2(8, 19), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.OSSO)


var _rotas_feitas := {}


func _linha_da_rota(ro: Dictionary) -> PackedVector2Array:
	if not _rotas_feitas.has(ro["nome"]):
		var out := PackedVector2Array()
		var por: Array = ro["por"]
		for i in por.size() - 1:
			var a := m.pov_de(por[i])
			var b := m.pov_de(por[i + 1])
			if ro["mar"]:
				out.append(m.pov[a]["cais"])
				out.append_array(m.caminho(m.pov[a]["cais"], m.pov[b]["cais"], Mundo._mar_g))
			else:
				out.append(m.porta(a))
				out.append_array(m.caminho(m.porta(a), m.porta(b), Mundo._terra_g))
		_rotas_feitas[ro["nome"]] = out
	return _rotas_feitas[ro["nome"]]
