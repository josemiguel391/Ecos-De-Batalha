class_name Campo
extends Node2D
## O campo de batalha no ecrã: faz andar as regras, desenha o chão e os bonecos, e transforma o rato em ordens.
##
## Como está montado:
##  - As regras (pasta scripts/regras) não sabem nada de ecrãs. Aqui chama-se Batalha.passo() 60 vezes por segundo
##    de jogo e lê-se o resultado.
##  - O mundo é pintado em pixel art numa imagem pequena ("_vista") e depois esticado sem alisar, por um número
##    inteiro (o zoom). É isso que dá os pixels grandes e direitos.
##  - A vista é inclinada: um ponto (x, y) do campo, à altura h, cai em (x, y * KY - h * ALT_PX). Ver Chao.projetar.
##  - Estandartes, letreiros e textos que sobem são desenhados por cima, em tamanho real ("_sobre"), para se lerem bem.
##
## Camadas dentro do mundo, de baixo para cima: chão · marcas (corpos, flechas espetadas) · sob (aneis de seleção,
## ordens) · vivos (bonecos e árvores, ordenados de trás para a frente) · ar (flechas, pó, brilhos).

signal aviso(texto: String, lado: int)       ## uma linha para o registo da batalha
signal selecao_mudou
signal batalha_acabou(vencedor: int)
signal recusado(texto: String)               ## uma ordem que não pôde ser dada, e porquê
signal som(nome: String, wx: float, wy: float, vol: float)   ## algo que se ouve, num sítio do campo
signal golpe_dado(nome: String, wx: float, wy: float, vol: float)   ## uma arma que chegou ao outro
signal pediu(o_que: String)
signal ordem_dada(texto: String)             ## uma ordem do jogador, já em palavras, para o registo de ordens                  ## o jogador carregou numa tecla que é com a interface ("ajuda", "menu")

const KY := Chao.KY
const ALT_PX := Chao.ALT_PX
const PASSO := 1.0 / 60.0
const RITMO := 0.8                ## a batalha anda um pouco mais devagar do que o relógio, para dar tempo de pensar
const MARGEM_X := 300.0
const MARGEM_CIMA := 270.0
const MARGEM_BAIXO := 290.0
const ZOOM_MAX := 5
const COR_SEL := Color("ffe9a8")
const COR_ALVO := Color("ff7a5c")
const COR_SOMBRA := Color(1, 1, 1, 0.3)
## Um risco da cor da hoste aos pés de cada boneco (tecla K liga e desliga).
var aneis := true

var b: Batalha
var cen := {}
var montra := false               ## batalha de fundo do menu: ninguém manda, a câmara passeia
var tropas: Array[Tropa] = []
var sel: Array[int] = []          ## ids das unidades escolhidas
var inspecionada := -1            ## unidade inimiga em que se clicou, para ver o que é
var hover := -1
var pausa := false
var velocidade := 1.0
var zoom := 2
var zoom_min := 1
var centro := Vector2.ZERO        ## ponto de arte que está no meio do ecrã
var arte_org := Vector2.ZERO      ## canto e tamanho da imagem do chão, em pixels de arte
var arte_tam := Vector2.ZERO

var _vista: SubViewport
var _forno: SubViewport
var _mundo: Node2D
var _chao: Sprite2D
var _nit: ShaderMaterial
var _sombras: Sombras
var luta := 0.0                                      ## 0 a 1: quanta gente se está a bater (para a música)
var _marcas: Tela
var _sob: Tela
var _vivos: Tela
var _ar: Tela
var _ecra: Sprite2D
var _olhar: Olhar
var _vinheta: Sprite2D
var _sol: Sprite2D
var _sobre: Tela

var _centro_alvo := Vector2.ZERO
var _tl := Vector2.ZERO           ## canto do ecrã, em pixels de arte
var _vis_tam := Vector2(720, 405)  ## tamanho do que se vê, em pixels de arte
var _vis := Rect2()               ## o que se vê, em pixels de arte
var _acum := 0.0
var _t := 0.0                     ## relógio do ecrã (anda mesmo em pausa)
var _fim_avisado := false
var _tem_colinas := false
var _tremor := 0.0
var _rng := RandomNumberGenerator.new()

# rato
var _rato := Vector2.ZERO
var _esq := false
var _esq_ini := Vector2.ZERO
var _esq_duplo := false
var _dir := false
var _dir_ini := Vector2.ZERO
var _dir_duplo := false
var _a_arrastar := false
var _previa: Array = []           ## onde ficariam as unidades se largasse agora o botão direito
var _placas := {}                 ## id -> retângulo do estandarte no ecrã

# cenário fixo (árvores das matas, pedras dos ecos)
var _n_arv := 0
var _arv_wx := PackedFloat32Array()
var _arv_wy := PackedFloat32Array()
var _arv_dx := PackedFloat32Array()
var _arv_dy := PackedFloat32Array()
var _arv_sx := PackedFloat32Array()
var _arv_sy := PackedFloat32Array()
var _arv_w := PackedFloat32Array()
var _arv_h := PackedFloat32Array()
var _arv_alfa := PackedFloat32Array()
var _arv_alvo := PackedFloat32Array()
var _arv_some := PackedByteArray()      ## 1 = fica transparente quando há tropas atrás
var _prox_arv := 0.0
var _orla: Array[Dictionary] = []
var _enfeites: Array[Dictionary] = []
var _acamp: Array[Dictionary] = []
var _clareiras: Array[Rect2] = []
var _fogos := PackedVector2Array()      ## fogueiras dos acampamentos (pixels de arte)
var _sombras_fixas: Array[Dictionary] = []
var _brilhos := PackedVector2Array()
var _ciscos: Array[Dictionary] = []
var _rotulos: Array[Dictionary] = []

# efeitos
var _sangue := PackedVector2Array()
var _espetadas := PackedVector2Array()  ## flechas no chão, aos pares de pontos
var _marcas_sujas := false
var _prox_marcas := 0.0
var _flutuantes: Array[Dictionary] = []
var _po: Array[Dictionary] = []
var _pings: Array[Dictionary] = []
var _fogo_amigo := {}
var _prox_po := 0.0

# listas para desenhar os vivos de trás para a frente
var _dx := PackedFloat32Array()
var _dy := PackedFloat32Array()
var _dsx := PackedFloat32Array()
var _dsy := PackedFloat32Array()
var _dw := PackedFloat32Array()
var _dh := PackedFloat32Array()
var _da := PackedFloat32Array()
var _dsomb := PackedByteArray()
var _chaves := PackedInt64Array()
var _quedas: Array[Dictionary] = []     ## quem está a cair agora (só depois fica um corpo no chão)
var _salpicos := PackedVector2Array()   ## gotas no ar: posição e velocidade, aos pares
const T_QUEDA := 0.62
var _corpos: Array[Array] = []          ## [célula, onde, ao espelho]
var _lento := 0.0                       ## segundos em que o tempo quase para: o choque de uma carga, a queda de um general
var _panos: Array[Dictionary] = []      ## estandartes a cair
var _lascas := PackedFloat32Array()     ## faíscas e lascas: x, y, vx, vy, vida, tipo
const LASCA := 6
var _cx_placa: Array = []

# quanto custa cada imagem, em milésimos de segundo (para o mostrador do F3)
var custo_regras := 0.0
var custo_bonecos := 0.0
var custo_desenho := 0.0
var _brasao := {}
var _tex_vet: Array[Texture2D] = []     ## os bonecos dos veteranos nesta imagem
var _vets_sitio: Array = []             ## onde está cada um: [ponto no desenho, veterano, a cavalo]
var _caidos_vet: Array[Dictionary] = []
var _gotas: Array[Dictionary] = []      ## lama a saltar
var n_desenhados := 0


func _ready() -> void:
	Tema.preparar()
	Figuras.preparar()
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
	_marcas = _camada(_mundo, _pintar_marcas)
	_sob = _camada(_mundo, _pintar_sob)
	_sombras = Sombras.new()
	_sombras.tela.pintor = func(ci: CanvasItem) -> void: _sombras.pintar(ci)
	_mundo.add_child(_sombras)
	_vivos = _camada(_mundo, _pintar_vivos)
	_ar = _camada(_mundo, _pintar_ar)
	# os bonecos têm mais detalhe do que o chão: desenham-se com arestas limpas a qualquer aproximação
	var nit := ShaderMaterial.new()
	_nit = nit
	nit.shader = load("res://scripts/jogo/nitido.gdshader")
	for cam: Tela in [_marcas, _vivos]:
		cam.material = nit
		cam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	_ecra = Sprite2D.new()
	_ecra.centered = false
	_ecra.texture = _vista.get_texture()
	_ecra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ecra)
	_olhar = Olhar.new(_ecra)

	# cantos do ecrã mais escuros, como ao cair da tarde
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.04, 0.09, 0.0), Color(0.03, 0.04, 0.09, 0.0), Color(0.03, 0.04, 0.09, 0.5)])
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

	# e uma luz quente a vir de poente (canto de cima, à esquerda)
	var g2 := Gradient.new()
	g2.offsets = PackedFloat32Array([0.0, 1.0])
	g2.colors = PackedColorArray([Color(1.0, 0.6, 0.3, 0.17), Color(1.0, 0.6, 0.3, 0.0)])
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.width = 256
	gt2.height = 256
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.0, 0.0)
	gt2.fill_to = Vector2(0.95, 0.55)
	_sol = Sprite2D.new()
	_sol.centered = false
	_sol.texture = gt2
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sol.material = soma
	add_child(_sol)

	_sobre = _camada(self, _pintar_sobre)
	_fazer_placas()
	_ceu = Ceu.new()
	add_child(_ceu)
	move_child(_ceu, _sobre.get_index())
	get_viewport().size_changed.connect(_ajustar_ecra)


func _camada(pai: Node, pintor: Callable) -> Tela:
	var t := Tela.new()
	t.pintor = pintor
	pai.add_child(t)
	return t


func _caixa_placa(fundo: Color, borda: Color, grossura: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(grossura)
	s.set_corner_radius_all(4)
	s.anti_aliasing = true
	return s


# ---------- começar uma batalha ----------

## Monta um campo. "opcoes" são as de Batalha.criar; "e_montra" é a batalha que passa atrás do menu.
var _ceu: Ceu


## As placas com as cores dos dois lados.
func _fazer_placas() -> void:
	_cx_placa.clear()
	for lado in 2:
		var eq: Dictionary = Tema.equipa(lado)
		var escura: Color = eq["escura"]
		var clara: Color = eq["clara"]
		_cx_placa.append([
			_caixa_placa(Color(escura, 0.9), Color(clara, 0.85), 1),
			_caixa_placa(Color(escura.lightened(0.12), 0.96), COR_SEL, 2),
			_caixa_placa(Color(escura.lightened(0.08), 0.94), Color(1, 1, 1, 0.95), 2),
			_caixa_placa(Color(0.92, 0.9, 0.84, 0.85), Color(clara, 0.9), 1),
		])


func preparar(cenario: Dictionary, opcoes: Dictionary, e_montra: bool) -> void:
	if b != null:
		b.libertar()
	cen = cenario
	montra = e_montra
	Tema.lados = cen.get("reinos", [0, 1])
	_fazer_placas()
	b = Batalha.criar(cenario, opcoes)
	var semente := int(opcoes.get("semente", 1))
	tropas.clear()
	Lutador.limpar_vets()
	_por_tropas(semente)
	sel.clear()
	inspecionada = -1
	hover = -1
	pausa = false
	velocidade = 1.0
	_acum = 0.0
	_fim_avisado = false
	_tem_colinas = not b.terreno.colinas.is_empty()
	_corpos.clear()
	_panos.clear()
	_lento = 0.0
	_lascas.clear()
	_sangue.clear()
	_quedas.clear()
	luta = 0.0
	_caidos_vet.clear()
	_gotas.clear()
	_salpicos.clear()
	_espetadas.clear()
	_flutuantes.clear()
	_po.clear()
	_pings.clear()
	_previa.clear()
	_fogo_amigo.clear()
	_chamas.clear()
	_setas.clear()
	_magias.clear()
	_col_mortos.clear()
	_col_esp.clear()
	_clarao = 0.0
	if _tex_col == null:
		_tex_col = load("res://imagens/colossos.png")
		_tex_mag = load("res://imagens/magia.png")
	_marcas_sujas = true
	_esq = false
	_dir = false
	_a_arrastar = false

	arte_org = Vector2(-MARGEM_X, -MARGEM_CIMA)
	arte_tam = Vector2(b.larg + MARGEM_X * 2.0, roundf(b.alt * KY) + MARGEM_CIMA + MARGEM_BAIXO)
	var sem_campo := absi(String(cenario["id"]).hash()) % 9973
	_montar_cenario(sem_campo)
	_cozer_chao(sem_campo)
	_construir_muralha()
	_ajustar_ecra()
	enquadrar()
	selecao_mudou.emit()


## Os bonecos de todas as unidades, e o atlas com as tropas que estão no campo.
func _por_tropas(semente: int) -> void:
	var quais := []
	for u in b.unidades:
		if u.tipo.colosso:
			continue
		var q := [u.lado, int(Tema.lados[u.lado]), Figuras.TIPOS[Figuras.indice_tipo(u.tipo.chave)]]
		if not q in quais:
			quais.append(q)
	quais.sort()
	Lutador.preparar(quais)
	var meu: Dictionary = cen.get("brasao", Brasao.inicial())
	_brasao = meu if int(Tema.lados[0]) == 0 else {}
	Figuras.bandeiras(meu, Brasao.REINOS[clampi(int(Tema.lados[1]), 0, 9)])
	_nit.set_shader_parameter("meu_ate", float(Lutador.meu_ate) if int(meu["c1"]) != 0 and int(Tema.lados[0]) == 0 else 0.0)
	_nit.set_shader_parameter("minha_cor", Brasao.cor(int(meu["c1"])))
	var gente := 0
	for u in b.unidades:
		gente += u.homens
	if tropas.is_empty():
		Tropa.razao = 1.0 if gente <= 240 else (1.8 if gente <= 600 else 3.2)
	for i in range(tropas.size(), b.unidades.size()):
		tropas.append(Tropa.new(b.unidades[i], semente))
	for t in tropas:
		t.todas = tropas


func comecar() -> void:
	if b != null:
		b.comecar()
		if not montra:
			som.emit("trompa_inicio", centro.x, centro.y / KY, 0.8)


func _montar_cenario(sem: int) -> void:
	var t := b.terreno
	var campo := Vector2(b.larg, b.alt)
	var lista := Chao.arvores_das_matas(t, sem)
	Chao.arvores_da_terra(lista, b.terra, cen.get("alem", false))
	var n_matas := lista.size()
	lista.append_array(Chao.aderecos_dos_ecos(t, sem))
	_n_arv = lista.size()
	_arv_wx.resize(_n_arv)
	_arv_wy.resize(_n_arv)
	_arv_dx.resize(_n_arv)
	_arv_dy.resize(_n_arv)
	_arv_sx.resize(_n_arv)
	_arv_sy.resize(_n_arv)
	_arv_w.resize(_n_arv)
	_arv_h.resize(_n_arv)
	_arv_alfa.resize(_n_arv)
	_arv_alvo.resize(_n_arv)
	_arv_some.resize(_n_arv)
	_sombras_fixas.clear()
	for j in _n_arv:
		var d: Dictionary = lista[j]
		var peca: Dictionary = Figuras.pecas[d["peca"]]
		var r: Rect2 = peca["r"]
		var pe: Vector2 = peca["pe"]
		var wx: float = d["x"]
		var wy: float = d["y"]
		var a := _p(wx, wy)
		_arv_wx[j] = wx
		_arv_wy[j] = wy
		_arv_dx[j] = roundf(a.x) - pe.x
		_arv_dy[j] = roundf(a.y) - pe.y
		_arv_sx[j] = r.position.x
		_arv_sy[j] = r.position.y
		_arv_w[j] = r.size.x
		_arv_h[j] = r.size.y
		_arv_alfa[j] = 1.0
		_arv_alvo[j] = 1.0
		_arv_some[j] = 1 if j < n_matas and r.size.y > 14.0 else 0
		_sombras_fixas.append({"x": roundf(a.x), "y": roundf(a.y), "g": 2 if r.size.y > 30.0 else (1 if r.size.y > 14.0 else 0)})
	var acamp := Chao.acampamentos(campo, sem)
	if t.muralha:
		acamp = acamp.filter(func(a0: Dictionary) -> bool: return (float(a0["y"]) > t.rio_pts[0].y) == (t.muro_dono == 1))
	_acamp = acamp
	var clareiras: Array[Rect2] = []
	for lado in 2:
		var caixa := Rect2()
		var primeiro := true
		for d in acamp:
			if (String(d["peca"]).ends_with("_%d" % lado) and String(d["peca"]).begins_with("pa")):
				caixa = Rect2(float(d["x"]) - 215.0, float(d["y"]) - 40.0, 430.0, 175.0)
				primeiro = false
		if not primeiro:
			clareiras.append(caixa)
	_clareiras = clareiras
	_orla = Chao.arvores_da_orla(t, campo, arte_org, arte_tam, sem, clareiras)
	Chao.arvores_da_terra(_orla, b.terra, cen.get("alem", false))
	if b.terra == 3:
		_orla = _orla.filter(func(a: Dictionary) -> bool: return int(a["x"]) % 7 == 0)
	_fogos.clear()
	for d in acamp:
		_orla.append(d)
		if d.has("fogo"):
			var pa := _p(d["x"], d["y"])
			_fogos.append(pa.round() + Vector2(0, -3))

	var dono := int(cen.get("acampados", -1))
	for kf in b.fogos.size():
		var ff := b.fogos[kf]
		if t.muralha:
			_fogos.append((_p(ff.x, ff.y) + Vector2(0, -34)).round())
			continue
		_orla.append({"x": ff.x, "y": ff.y, "peca": "fogueira"})
		_fogos.append(_p(ff.x, ff.y).round() + Vector2(0, -3))
		if dono >= 0:
			for q in 3:
				_orla.append({"x": ff.x + [-62.0, 58.0, 4.0][q], "y": ff.y + [-18.0, -26.0, -66.0][q], "peca": "tenda_%d" % dono if not (kf == 1 and q == 2) else "pavilhao_%d" % dono})
			_orla.append({"x": ff.x + 30.0, "y": ff.y + 24.0, "peca": ["armas", "barril", "caixa", "saco"][kf % 4]})

	# brilhos na água e ciscos de luz perto das matas e dos ecos
	_brilhos = Chao.brilhos_da_agua(t, campo, sem)
	for i in _brilhos.size():
		var w := _brilhos[i]
		_brilhos[i] = _p(w.x, w.y)
	_ciscos.clear()
	var r2 := RandomNumberGenerator.new()
	r2.seed = sem + 4242
	for f in t.florestas:
		for _i in 9:
			var ang := r2.randf() * TAU
			var dd := 0.75 + r2.randf() * 0.5
			var lx := cos(ang) * float(f["rx"]) * dd
			var ly := sin(ang) * float(f["ry"]) * dd
			_ciscos.append({"x": float(f["x"]) + lx * float(f["c"]) - ly * float(f["s"]), "y": float(f["y"]) + lx * float(f["s"]) + ly * float(f["c"]),
				"f": r2.randf() * TAU, "cor": Color("ffe59a"), "sobe": false})
	for e in t.ecos:
		var bom: bool = e["tipo"] == "bom"
		for _i in 12:
			var ang2 := r2.randf() * TAU
			var d2 := sqrt(r2.randf()) * float(e["r"]) * 0.9
			_ciscos.append({"x": float(e["x"]) + cos(ang2) * d2, "y": float(e["y"]) + sin(ang2) * d2, "f": r2.randf() * TAU,
				"cor": Color("ffd97a") if bom else Color("b58cf0"), "sobe": true})

	# nomes dos sítios
	_rotulos.clear()
	var usados := {}
	for e2 in t.ecos:
		_rotulos.append({"x": float(e2["x"]), "y": float(e2["y"]) + float(e2["r"]) + 8.0, "txt": Lingua.t(String(e2["nome"])), "eco": true, "bom": e2["tipo"] == "bom"})
		usados[String(e2["nome"])] = true
	for k in t.colinas:
		if k.has("nome"):
			_rotulos.append({"x": float(k["x"]), "y": float(k["y"]) + float(k["ry"]) * 0.45, "txt": Lingua.t(String(k["nome"])), "eco": false, "bom": true})
	for f2 in t.florestas:
		if f2.has("nome"):
			_rotulos.append({"x": float(f2["x"]), "y": float(f2["y"]) + float(f2["ry"]) + 4.0, "txt": Lingua.t(String(f2["nome"])), "eco": false, "bom": true})
	if t.tem_rio:
		var xr := b.larg * 0.84
		_rotulos.append({"x": xr, "y": t.rio_y(xr), "txt": Lingua.t(String(t.rio.get("nome", "Rio"))), "eco": false, "bom": true})
		for v in t.vaus:
			if v.has("nome") and not usados.has(String(v["nome"])):
				_rotulos.append({"x": float(v["x"]), "y": float(v["y"]) + float(v["r"]) * 0.75, "txt": Lingua.t(String(v["nome"])), "eco": false, "bom": true})


## Pinta o chão uma vez para uma imagem (com as árvores de fora do campo e as sombras das de dentro).
func _cozer_chao(sem: int) -> void:
	var velho := _forno
	_forno = SubViewport.new()
	_forno.size = Vector2i(arte_tam)
	_forno.disable_3d = true
	_forno.transparent_bg = false
	_forno.render_target_update_mode = SubViewport.UPDATE_ONCE
	_forno.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var r := ColorRect.new()
	r.size = arte_tam
	var estrada := Chao.estrada_de(cen)
	var larg_estrada := 12.0
	if not estrada.is_empty():
		larg_estrada = float(((cen["terreno"] as Dictionary)["estrada"] as Dictionary).get("largura", 12.0))
	_enfeites = Chao.enfeites(b.terreno, Vector2(b.larg, b.alt), estrada, sem)
	r.material = Chao.material(b.terreno, arte_org, arte_tam, Vector2(b.larg, b.alt), float(sem % 89), estrada, larg_estrada, _clareiras, [], b.terra)
	(r.material as ShaderMaterial).set_shader_parameter("alem", 1 if cen.get("alem", false) else 0)
	(r.material as ShaderMaterial).set_shader_parameter("molhado", 1.0 if b.ceu in ["chuva", "trovoada"] else 0.0)
	_forno.add_child(r)
	var orla := Tela.new()
	orla.position = -arte_org
	orla.pintor = _pintar_orla
	orla.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_forno.add_child(orla)
	add_child(_forno)
	_chao.texture = _forno.get_texture()
	_chao.position = arte_org
	if velho != null:
		velho.queue_free()


func _pintar_orla(ci: CanvasItem) -> void:
	var atlas := Figuras.atlas
	var sombras := [Figuras.pecas["sombra_p"], Figuras.pecas["sombra_a"], Figuras.pecas["sombra_g"]]
	var cor_s := Color(1, 1, 1, 0.26)
	for d0: Dictionary in _enfeites:
		var pe0: Dictionary = Figuras.pecas[d0["peca"]]
		var r0: Rect2 = pe0["r"]
		var p0: Vector2 = pe0["pe"]
		var a0 := _p(d0["x"], d0["y"])
		ci.draw_texture_rect_region(atlas, Rect2(roundf(a0.x) - p0.x, roundf(a0.y) - p0.y, r0.size.x, r0.size.y), r0)
	for s in _sombras_fixas:
		var ps: Dictionary = sombras[int(s["g"])]
		var rs: Rect2 = ps["r"]
		ci.draw_texture_rect_region(atlas, Rect2(float(s["x"]) - rs.size.x * 0.35, float(s["y"]) - rs.size.y * 0.45, rs.size.x, rs.size.y), rs, cor_s)
	if b.terreno.muralha:
		_pintar_muralha(ci)
	elif b.terreno.ponte:
		_pintar_ponte(ci)
	var ordem := _orla.duplicate()
	ordem.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["y"]) < float(q["y"]))
	for d: Dictionary in ordem:
		var peca: Dictionary = Figuras.pecas[d["peca"]]
		var r: Rect2 = peca["r"]
		var pe: Vector2 = peca["pe"]
		var a := _p(d["x"], d["y"])
		var fora := maxf(maxf(-float(d["x"]), float(d["x"]) - b.larg), maxf(-float(d["y"]), float(d["y"]) - b.alt))
		var esc := 1.0 - clampf((fora - 40.0) / 240.0, 0.0, 1.0) * 0.5
		if d.has("fogo") or not String(d["peca"]).contains("_") or String(d["peca"]).begins_with("tenda") or String(d["peca"]).begins_with("pavilhao"):
			esc = 1.0
		ci.draw_texture_rect_region(atlas, Rect2(roundf(a.x) - pe.x, roundf(a.y) - pe.y, r.size.x, r.size.y), r, Color(esc, esc, minf(1.0, esc + 0.08), 1.0))


## A ponte de pedra que atravessa o rio de alto a baixo do campo.
func _pintar_ponte(ci: CanvasItem) -> void:
	var v: Dictionary = b.terreno.vaus[0]
	var meia := b.terreno.rio_larg / 2.0 + 20.0
	var w := float(v["r"]) - 18.0
	var cimo := _p(v["x"], float(v["y"]) - meia).y
	var fundo := _p(v["x"], float(v["y"]) + meia).y
	var cx := float(v["x"])
	ci.draw_rect(Rect2(cx - w - 6, cimo + 5, w * 2 + 20, fundo - cimo + 5), Color(0.03, 0.06, 0.10, 0.45))
	var y := cimo
	while y <= fundo:
		var k := (y - cimo) / (fundo - cimo)
		var sobe := roundf(7.0 * sin(k * PI))
		for bl in int(w * 2 / 6.0):
			var x := cx - w + bl * 6.0
			var h := absf(sin(floorf(x / 6.0) * 12.9 + floorf(y / 3.0) * 78.2) * 43758.5)
			var c := Color("b6a78b").lerp(Color("93856d"), h - floorf(h))
			ci.draw_rect(Rect2(x + (3.0 if int(y / 3.0) % 2 == 0 else 0.0), y - sobe, 5, 2), c)
			ci.draw_rect(Rect2(x, y - sobe + 2, 6, 1), Color("6d624f"))
		y += 3.0
	for ld: float in [-1.0, 1.0]:
		y = cimo - 3.0
		while y <= fundo + 3.0:
			var k2 := clampf((y - cimo) / (fundo - cimo), 0.0, 1.0)
			var sb := roundf(7.0 * sin(k2 * PI))
			ci.draw_rect(Rect2(cx + ld * (w + 2) - 3, y - sb - 7, 6, 8), Color("7c7264"))
			ci.draw_rect(Rect2(cx + ld * (w + 2) - 3, y - sb - 8, 6, 2), Color("d8ccb4"))
			y += 1.0
		for yy: float in [cimo - 3.0, fundo + 3.0]:
			ci.draw_rect(Rect2(cx + ld * (w + 2) - 6, yy - 18, 12, 20), Color("8d8272"))
			ci.draw_rect(Rect2(cx + ld * (w + 2) - 7, yy - 20, 14, 4), Color("e2d7c0"))
			ci.draw_rect(Rect2(cx + ld * (w + 2) + 2, yy - 16, 4, 18), Color("675d50"))


## A muralha do assalto, com a porta arrombada, as escadas e as brechas, e a cidade lá atrás.
func _pintar_muralha(ci: CanvasItem) -> void:
	var povo := int(cen["muralha"])
	var o := (povo - 1) * Pecas.POR_POVO
	var y0 := float(b.terreno.vaus[0]["y"])
	var sorte := RandomNumberGenerator.new()
	sorte.seed = absi(String(cen["id"]).hash())
	# casas e distritos lá atrás, por filas
	var tua := b.terreno.muro_dono == 0
	var fila := 690.0 if tua else -250.0
	while fila < (1190.0 if tua else 235.0):
		var x := -300.0 + sorte.randf() * 30.0
		while x < b.larg + 300.0:
			if absf(x - 900.0) > 44.0 and ((fila > 935.0 if tua else fila < 165.0) or absf(x - 900.0) > (620.0 if tua else 470.0)):
				var pc := o + sorte.randi() % 32
				if (fila > 960.0 if tua else fila < 40.0) and sorte.randf() < 0.05:
					pc = o + Pecas.DISTRITOS + [0, 1, 3, 7][sorte.randi() % 4]
					Mapa._peca_cidade(ci, pc, _p(x + 40.0, fila))
					x += 74.0
				else:
					Mapa._peca_cidade(ci, pc, _p(x, fila + sorte.randf_range(-6, 6)))
			x += sorte.randf_range(27.0, 38.0)
		fila += 36.0


# ---------- a muralha e as máquinas: têm volume, e a tropa passa por trás e por cima ----------

const PASSEIO := [0, 56, 45, 54, 54, 43, 53, 55, 44]     ## altura do caminho de ronda de cada povo
var _blocos: Array[Dictionary] = []                      ## pedaços da muralha, por ordem de profundidade
var _muro_y := 0.0
var _sobe := 0.0


## Corta a muralha em pedaços: panos inteiros, panos partidos à beira das brechas, a porta e as torres.
func _construir_muralha() -> void:
	_blocos.clear()
	if b == null or not b.terreno.muralha:
		return
	var povo := int(cen["muralha"])
	var o := (povo - 1) * 6
	_sobe = PASSEIO[povo]
	_muro_y = float(b.terreno.vaus[0]["y"])
	var furos: Array = []
	for v: Dictionary in b.terreno.vaus:
		if v["como"] == "porta":
			furos.append([float(v["x"]) - 74.0, float(v["x"]) + 74.0, false])
			_blocos.append({"x": float(v["x"]), "k": o + (0 if v.get("fechada", false) else 1), "y": _muro_y + 3.0, "de": -86.0, "ate": 400.0, "alfa": 1.0})
		elif v["como"] == "brecha" and not v.get("fechada", false):
			furos.append([float(v["x"]) - 40.0, float(v["x"]) + 40.0, true])
	if not b.terreno.vaus.any(func(v2: Dictionary) -> bool: return v2["como"] == "porta"):
		var livre := not furos.any(func(f2: Array) -> bool: return absf((float(f2[0]) + float(f2[1])) / 2.0 - 900.0) < 130.0)
		if livre:
			furos.append([826.0, 974.0, false])
			_blocos.append({"x": 900.0, "k": o, "y": _muro_y + 3.0, "de": -86.0, "ate": 400.0, "alfa": 1.0})
	furos.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var ini := -420.0
	var partido := false
	furos.append([b.larg + 420.0, b.larg + 420.0, false])
	for f: Array in furos:
		var fim := float(f[0])
		var x := ini
		while x < fim - 1.0:
			var w := minf(120.0, fim - x)
			_blocos.append({"x": x + 60.0, "k": o + 2, "y": _muro_y, "de": -62.0, "ate": -60.0 + w + (54.0 if w >= 120.0 else 0.0), "alfa": 1.0})
			x += w
		if partido:
			_blocos.append({"x": ini + 58.0, "k": o + 4, "y": _muro_y + 0.5, "de": -64.0, "ate": minf(400.0, fim - ini - 58.0), "alfa": 1.0})
		if f[2]:
			_blocos.append({"x": fim - 58.0, "k": o + 3, "y": _muro_y + 0.5, "de": maxf(-64.0, ini - fim + 58.0), "ate": 400.0, "alfa": 1.0})
		# onde vai um pano partido não se pinta o inteiro
		if f[2] or partido:
			var i0 := ini if partido else -9999.0
			var f0 := fim if f[2] else 9999.0
			for bl in _blocos:
				if int(bl["k"]) == o + 2:
					var e0 := float(bl["x"]) + float(bl["de"])
					var e1 := float(bl["x"]) + float(bl["ate"])
					if partido and e0 < i0 + 116.0 and e1 > i0 - 1.0 and e0 >= i0 - 4.0:
						bl["de"] = float(bl["de"]) + (i0 + 116.0 - e0)
					if f[2] and e1 > f0 - 116.0 and e0 < f0 and e0 >= ini - 4.0:
						bl["ate"] = float(bl["ate"]) - (e1 - (f0 - 116.0))
		ini = float(f[1])
		partido = f[2]
	# torres de espaço a espaço, longe das passagens
	for tx: float in [40.0, 210.0, 460.0, 620.0, 800.0, 1000.0, 1180.0, 1345.0, 1540.0, 1700.0, -140.0, 1900.0]:
		var perto := false
		for v3: Dictionary in b.terreno.vaus:
			perto = perto or absf(tx - float(v3["x"])) < (100.0 if v3["como"] in ["brecha", "porta"] else 62.0)
		if not perto and absf(tx - 900.0) > 140.0:
			_blocos.append({"x": tx, "k": o + 5, "y": _muro_y + 4.0, "de": -30.0, "ate": 400.0, "alfa": 1.0})
	_blocos.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["y"]) < float(q["y"]) if p["y"] != q["y"] else float(p["x"]) < float(q["x"]))


func _pintar_bloco(ci: CanvasItem, d: Dictionary) -> void:
	if d.has("oleo"):
		_pintar_caldeirao(ci, d["oleo"])
		return
	if d.has("fera"):
		_pintar_fera(ci)
		return
	if d.has("gelo"):
		var g: Dictionary = d["gelo"]
		var tg := float(g["t"])
		var resta := float(g["dur"]) - tg
		var kg := mini(2, int(tg * 11.0)) if tg < 0.32 else (3 if resta > 0.6 else 7 + mini(2, int((0.6 - resta) * 5.0)))
		_quadro(ci, 1, kg, _p(g["x"], g["y"]), float(g["e"]))
		return
	var r: Array = PecasCidade.CERCO[int(d["k"])]
	var a := Vector2(roundf(d["x"]), roundf(float(d["py"]) if d.has("py") else float(d["y"]) * KY))
	var de := maxf(0.0, float(d.get("de", -999.0)) + float(r[4]))
	var ate := minf(float(r[2]), float(d.get("ate", 999.0)) + float(r[4]))
	if ate <= de:
		return
	var alto := Rect2(a.x - float(r[4]) + de, a.y - float(r[5]), ate - de, r[3])
	if alto.intersects(_vis):
		ci.draw_texture_rect_region(Mapa.tex("cerco"), alto, Rect2(float(r[0]) + de, r[1], ate - de, r[3]), Color(1, 1, 1, d["alfa"]))
		# o pano de quem manda na muralha, pendurado nas torres e por cima da porta
		var peca := posmod(int(d["k"]), 6)
		if int(d["k"]) < PecasCidade.MAQUINAS and b.terreno.muralha and peca in [0, 1, 5]:
			var dono: Dictionary = cen.get("brasao", Brasao.inicial()) if b.terreno.muro_dono == 0 else Brasao.REINOS[clampi(int(Tema.lados[1]), 0, 9)]
			var mexe := 1.0 if int(_t * 1.6 + a.x) % 4 == 0 else 0.0
			var pb := Vector2(a.x - 9.0, a.y - _sobe * (0.98 if peca == 5 else 1.16))
			ci.draw_rect(Rect2(pb + Vector2(-2, -2), Vector2(22, 3)), Color("2a1a14"))
			ci.draw_rect(Rect2(pb + Vector2(-1, 0), Vector2(20, 29 + mexe)), Color(0.075, 0.086, 0.13, 0.95))
			ci.draw_texture_rect(Brasao.textura(dono, 18, 28), Rect2(pb, Vector2(18, 28 + mexe)), false)


## As máquinas deste instante, prontas a entrar na fila de quem se desenha.
func _maquinas_ja() -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	var cima := b.terreno.muro_dono == 0
	for q in b.maquinas:
		if q.get("fase", "") == "arde" and float(q.get("t", 0.0)) > 7.0:
			continue
		var x := float(q["x"])
		var y := float(q["y"])
		var anda: bool = q.get("fase", "anda") == "anda" and b.comecou and not pausa
		match String(q["q"]):
			"ariete":
				var f := 0
				if q.get("fase", "") == "bate":
					var t := float(q["t"]) / 1.9
					f = 1 if t < 0.35 else (2 if t < 0.8 else 3)
				l.append({"x": x, "y": y + 14.0, "k": PecasCidade.MAQUINAS + f, "alfa": 1.0, "py": y * KY + (float(int(_t * 5.0) % 2) if anda else 0.0)})
			"torre":
				l.append({"x": x, "y": y + 14.0, "k": PecasCidade.MAQUINAS + (4 if q.get("fase", "") != "feito" else 5), "alfa": 1.0, "py": y * KY + (float(int(_t * 4.0) % 2) if anda else 0.0)})
			"trabuco":
				var dt := b.tempo - float(q.get("tiro", -99.0))
				l.append({"x": x, "y": y, "k": PecasCidade.MAQUINAS + (8 if dt < 1.4 else (7 if dt < 4.0 else 6)), "alfa": 1.0})
			"escada":
				for ld: float in [-19.0, 19.0]:
					l.append({"x": x + ld, "y": y, "k": PecasCidade.MAQUINAS + 9, "alfa": 1.0, "py": y * KY - (6.0 if anda else 0.0)})
	for c in b.oleo:
		l.append({"x": c["x"], "y": _muro_y + (6.5 if not cima else 7.5), "alfa": 1.0, "oleo": c})
	return l


## Um caldeirão de ferro em cima da muralha, e o óleo a cair quando o vertem.
func _pintar_caldeirao(ci: CanvasItem, c: Dictionary) -> void:
	var a := Vector2(roundf(float(c["x"]) + 24.0), roundf(_muro_y * KY - _sobe - 5.0))
	var ha := b.tempo - float(c["verteu"])
	var tomba := ha < 1.6
	ci.draw_rect(Rect2(a + Vector2(-9, 3), Vector2(18, 2)), Color("3a2a1c"))
	ci.draw_rect(Rect2(a + Vector2(-8, 0), Vector2(2, 5)), Color("5a4028"))
	ci.draw_rect(Rect2(a + Vector2(6, 0), Vector2(2, 5)), Color("5a4028"))
	var o := a + (Vector2(-3, 1) if tomba else Vector2.ZERO)
	ci.draw_rect(Rect2(o + Vector2(-7, -8), Vector2(14, 10)), Color("14120f"))
	ci.draw_rect(Rect2(o + Vector2(-6, -7), Vector2(12, 8)), Color("3b3a3e"))
	ci.draw_rect(Rect2(o + Vector2(-6, -7), Vector2(3, 7)), Color("626168"))
	if int(c["cargas"]) > 0:
		ci.draw_rect(Rect2(o + Vector2(-6, -9), Vector2(12, 2)), Color("e8a33a") if b.tempo >= float(c["pronto"]) else Color("7a5a2c"))
	if tomba:
		var fim := (float(c["x"]) + 0.0)
		var chao_y := (_muro_y + (22.0 if b.terreno.muro_dono == 1 else -22.0)) * KY
		for k in 26:
			var f := fposmod(k / 26.0 + b.tempo * 1.7, 1.0)
			var px := lerpf(o.x - 7.0, fim + sin(k * 4.1) * 17.0, minf(1.0, f * 1.4))
			var py := lerpf(o.y - 5.0, chao_y, f * f)
			ci.draw_rect(Rect2(roundf(px), roundf(py), 2, 5), Color("f2b04a") if k % 3 else Color("ffe08a"))


## Onde se vê alguém que está perto da muralha: em cima dela, a trepar, a passar a porta. Devolve (x, quanto sobe, y de ordem).
func _no_muro(u: Unidade, wx: float, wy: float) -> Vector3:
	var dono := b.terreno.muro_dono
	var d := (wy - _muro_y) * (1.0 if dono == 1 else -1.0)      # d > 0: do lado de fora
	if absf(d) > 175.0:
		return Vector3(wx, 0.0, wy)
	for v in b.terreno.vaus:
		var cx := float(v["x"])
		var dx := wx - cx
		var como := String(v["como"])
		if absf(dx) < float(v["r"]) + 6.0 and not v.get("fechada", false):
			if como == "porta":
				return Vector3(cx + dx * lerpf(0.36, 1.0, clampf((absf(d) - 16.0) / 60.0, 0.0, 1.0)), 0.0, wy)
			if como == "brecha":
				return Vector3(cx + dx * lerpf(0.55, 1.0, clampf((absf(d) - 14.0) / 50.0, 0.0, 1.0)), 5.0 * clampf(1.0 - absf(d) / 26.0, 0.0, 1.0), wy)
			var aperta := clampf((absf(d) - 26.0) / 50.0, 0.0, 1.0)
			var nx := cx + dx * lerpf(0.3, 1.0, aperta)
			if como == "escada":
				nx = cx + lerpf(-19.0 if dx < 0.0 else 19.0, dx, aperta)
			var alto := clampf((30.0 - d) / 24.0, 0.0, 1.0) if d > 0.0 else clampf((70.0 + d) / 45.0, 0.0, 1.0)
			return Vector3(nx, alto * _sobe, (_muro_y + 24.0 if dono == 1 else (_muro_y - 3.0 if d > 10.0 else _muro_y + 8.0)) if d > -40.0 and alto > 0.05 else wy)
	if u.lado == dono and u.atira and d < 0.0 and u.estado == Unidade.OK:
		var k := clampf((150.0 + d) / 35.0, 0.0, 1.0)
		var no_cimo := _muro_y * KY - _sobe + (clampf(d / 110.0, -1.0, 0.0) * 9.0 if dono == 1 else -9.0 - clampf(d / 110.0, -1.0, 0.0) * 9.0) + 3.0
		return Vector3(wx, lerpf(0.0, wy * KY - no_cimo, k), (_muro_y + 1.0 if dono == 1 else _muro_y + 5.0 - d * 0.02) if k > 0.5 else wy)
	return Vector3(wx, 0.0, wy)


# ---------- o dragão ----------

var _chamas: Array[Dictionary] = []
var _setas: Array[Dictionary] = []


# ---------- as criaturas, os canhões e os feitiços ----------

const COL := Vector2(208, 160)                      ## uma célula de colossos.png
const COL_PE := Vector2(92, 148)
const MAG := Vector2(192, 160)                      ## uma célula de magia.png
static var _tex_col: Texture2D
static var _tex_mag: Texture2D
var _col_esp := {}                                  ## unidade -> está virada para a esquerda
var _col_mortos: Array[Array] = []                  ## os que caíram: [x, y, linha, espelho]
var _magias: Array[Dictionary] = []                 ## o que está a cair, a arder ou a rebentar
var _clarao := 0.0
var _col_alto := {}                                 ## a que altura vai o grifo


## Em que pose está: a respirar, a andar, a levantar o braço ou a bater.
func _pose_col(u: Unidade, t: Tropa) -> int:
	if b.tempo < u.esp_ate:
		# o ataque especial: 12 e 13 a preparar, 14 a acontecer, 15 a recompor-se
		var o: Dictionary = Especiais.E[u.tipo.chave]
		var f := b.tempo - u.t_esp
		var prep := float(o["prep"])
		if f < prep:
			return 12 if f < prep * 0.5 or u.tipo.chave == "minotauro" else 13
		if f < prep + float(o["vai"]):
			match u.tipo.chave:
				"minotauro":
					return 13 + int(f * 9.0) % 2
				"escorpiao":
					return -1                                   # vai por baixo
				_:
					return 13 if f < prep + float(o["vai"]) * 0.55 else 14
		return 14 if f < prep + float(o["vai"]) + float(o["fica"]) * (0.6 if u.tipo.chave != "troll" else 0.1) else 15
	var depois := b.tempo - u.t_pisa
	if u.papel == "tiro":
		# canhões e magos: primeiro largam o tiro, depois recolhem
		if depois >= 0.0 and depois < 0.45:
			return 8
		if depois >= 0.0 and depois < 1.0:
			return 9
		if b.comecou and u.vel < 2.0 and u.pisa < 1.1 and depois < 20.0 and not u.em_combate:
			return 6 if u.pisa > 0.45 else 7
	else:
		if depois >= 0.0 and depois < 0.3:
			return 8
		if depois >= 0.0 and depois < 0.62:
			return 9
		if u.em_combate and u.pisa < 0.55:
			return 6 if u.pisa > 0.24 else 7
	if t.n > 0 and t.abalo[0] > 0.2:
		return 10
	if u.vel > 2.0:
		return 2 + int(_t * (5.0 if u.vel < 26.0 else 8.0)) % 4
	return int(_t * 1.6 + u.id) & 1


func _por_colosso(ci: CanvasItem, onde: Vector2, linha: int, pose: int, espelho: bool, cor: Color) -> void:
	var e := Lutador.ESC
	var w := COL.x * e
	var x := onde.x - (COL.x - COL_PE.x if espelho else COL_PE.x) * e
	ci.draw_texture_rect_region(_tex_col, Rect2(x, onde.y - COL_PE.y * e, -w if espelho else w, COL.y * e), Rect2(pose * COL.x, linha * COL.y, COL.x, COL.y), cor)


func _por_magia(k: String, x: float, y: float, dur: float, mais: Dictionary = {}) -> void:
	var d := {"k": k, "x": x, "y": y, "t": 0.0, "dur": dur, "s": _rng.randi() % 1000}
	d.merge(mais, true)
	_magias.append(d)


## Um quadro de magia.png. "pe" é a fração da célula que assenta no ponto.
func _quadro(ci: CanvasItem, linha: int, k: int, p: Vector2, e: float, cor: Color = Color.WHITE, pe: Vector2 = Vector2(0.5, 0.76), ang: float = 0.0) -> void:
	if ang != 0.0:
		ci.draw_set_transform(p, ang, Vector2.ONE)
		ci.draw_texture_rect_region(_tex_mag, Rect2(-MAG * pe * e, MAG * e), Rect2(Vector2(k, linha) * MAG, MAG), cor)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	ci.draw_texture_rect_region(_tex_mag, Rect2((p - MAG * pe * e).round(), MAG * e), Rect2(Vector2(k, linha) * MAG, MAG), cor)


## O que fica no chão, por baixo das tropas: a roda que avisa e as brasas.
func _pintar_magias_chao(ci: CanvasItem) -> void:
	for d in _magias:
		var f := clampf(float(d["t"]) / float(d["dur"]), 0.0, 1.0)
		var p := _p(d["x"], d["y"])
		if d["k"] == "roda":
			var c := Color(d["cor"])
			c.a = minf(1.0, f * 5.0) * (0.72 + 0.28 * sin(_t * 14.0))
			_quadro(ci, 3, int(_t * 9.0) % 8, p, float(d["e"]), c)
		elif d["k"] == "racha":
			_racha(ci, d, f)
		elif d["k"] == "brasas":
			_quadro(ci, 4, mini(9, int(f * 10.0)), p, float(d["e"]), Color(1, 1, 1, minf(1.0, (1.0 - f) * 4.0)))


## A racha que o golem abre: preta por fora, a arder por dentro, e a fechar-se aos poucos.
func _racha(ci: CanvasItem, d: Dictionary, f: float) -> void:
	var rumo := Vector2.from_angle(float(d["dir"]))
	var ate := clampf(f * 14.0, 0.0, 1.0)
	var larga := (1.0 - maxf(0.0, f - 0.55) / 0.45)
	var n := 44
	for c in 3:
		for i in int(n * ate):
			var l: float = i / float(n)
			var w := rumo * (14.0 + l * 196.0) + rumo.orthogonal() * ((_acaso(int(d["s"]) + i / 3) - 0.5) * 26.0)
			var g: float = (13.0 * (1.0 - l * 0.7) * larga + _acaso(i * 7 + int(d["s"])) * 4.0) * [1.0, 0.62, 0.30][c]
			if g < 1.0:
				continue
			var q := _p(float(d["x"]) + w.x, float(d["y"]) + w.y).round()
			ci.draw_rect(Rect2(q - Vector2(3, g * 0.55).round(), Vector2(6, maxf(2.0, roundf(g * 1.1)))), [Color("120c18"), Color("c8401c"), Color("fcc452")][c] if c == 0 or larga > 0.35 else Color("3a1c1c"))
			if c == 0 and i % 5 == 0:
				ci.draw_rect(Rect2(q + Vector2(-5, -g * 0.7 - 5.0).round(), Vector2(6, 5)), Color("4a4650"))


## Um risco de raio aos bicos, de um ponto ao outro.
func _risco_raio(ci: CanvasItem, a: Vector2, z: Vector2, semente: int, alfa: float) -> void:
	var n := maxi(3, int(a.distance_to(z) / 13.0))
	var pts := PackedVector2Array([a])
	var lado := (z - a).normalized().orthogonal()
	for i in range(1, n):
		pts.append((a.lerp(z, float(i) / n) + lado * (_acaso(semente + i * 7) - 0.5) * 24.0).round())
	pts.append(z)
	for c: Array in [[Color("3b4fc8", 0.55 * alfa), 7.0], [Color("8fb4ff", alfa), 4.0], [Color("ffffff", alfa), 2.0]]:
		for i in n:
			ci.draw_line(pts[i], pts[i + 1], c[0], c[1])
	for i in range(1, n, 3):
		var fim := pts[i] + lado.rotated(_acaso(semente + i) * 1.6 - 0.8) * (14.0 + 16.0 * _acaso(semente + i * 3)) * (1.0 if i % 2 == 0 else -1.0)
		ci.draw_line(pts[i], fim, Color("8fb4ff", alfa), 1.5)


func _pintar_magias(ci: CanvasItem) -> void:
	var dt := get_process_delta_time() * (0.0 if pausa else velocidade)
	var i := _magias.size() - 1
	while i >= 0:
		var d := _magias[i]
		d["t"] = float(d["t"]) + dt
		var f := float(d["t"]) / float(d["dur"])
		if f >= 1.0:
			_magias.remove_at(i)
			i -= 1
			continue
		var p := _p(d["x"], d["y"])
		match String(d["k"]):
			"explosao":
				_quadro(ci, 0, int(f * 10.0), p, float(d["e"]))
			"meteoro":
				var de := p + Vector2(-190.0, -400.0)
				var q := de.lerp(p, f * f)
				ci.draw_rect(Rect2(p + Vector2(-9, -3) * (0.4 + f), Vector2(18, 6) * (0.4 + f)), Color(0, 0, 0, 0.28 * f))
				_quadro(ci, 2, 4 + int(_t * 14.0) % 4, q, float(d["e"]), Color.WHITE, Vector2(0.66, 0.5), (p - de).angle())
			"bala":
				var a := _p(d["x0"], d["y0"]) + Vector2(d["bx"], -30.0)
				var alto := minf(110.0, a.distance_to(p) * 0.28)
				var q1 := a.lerp(p, f) - Vector2(0, sin(PI * f) * alto)
				var q2 := a.lerp(p, f + 0.03) - Vector2(0, sin(PI * minf(1.0, f + 0.03)) * alto)
				ci.draw_rect(Rect2(a.lerp(p + Vector2(0, 0), f) + Vector2(-4, 26.0 * (1.0 - f)), Vector2(8, 3)), Color(0, 0, 0, 0.28))
				_quadro(ci, 2, int(_t * 14.0) % 4, q1, Lutador.ESC, Color.WHITE, Vector2(0.66, 0.5), (q2 - q1).angle())
			"pedra":
				# o pedregulho do troll, às voltas no ar
				var a3 := _p(d["x0"], d["y0"]) + Vector2(d["bx"], -120.0)
				var q4 := a3.lerp(p, f) - Vector2(0, sin(PI * f) * minf(90.0, a3.distance_to(p) * 0.25))
				ci.draw_rect(Rect2(a3.lerp(p, f) + Vector2(-10, 120.0 * (1.0 - f) - 2.0), Vector2(20, 5)), Color(0, 0, 0, 0.30))
				ci.draw_set_transform(q4.round(), snappedf(f * 9.0, PI / 4.0), Vector2.ONE)
				ci.draw_texture_rect_region(_tex_col, Rect2(-19, -14, 38, 28), Rect2(14 * 208 + 170, 160 + 32, 38, 28))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"nuvem":
				# esporos: manchas de quadrados que crescem, pairam e desaparecem
				for iq2 in 46:
					var ag2 := _acaso(int(d["s"]) + iq2 * 3) * TAU
					var rr := sqrt(_acaso(int(d["s"]) + iq2 * 5)) * float(d["raio"]) * minf(1.0, f * 6.0)
					var qn := (p + Vector2(cos(ag2 + f * 0.8) * rr, sin(ag2 + f * 0.8) * rr * KY - 14.0 - sin(f * 9.0 + iq2) * 6.0 - f * 22.0)).round()
					var gm := 6.0 + floorf(_acaso(iq2 * 11) * 5.0) * 4.0
					var al2 := minf(1.0, f * 8.0) * minf(1.0, (1.0 - f) * 2.5)
					ci.draw_rect(Rect2(qn - Vector2(gm, gm * 0.7) / 2.0, Vector2(gm, gm * 0.7).round()), Color([Color("5a7c34"), Color("8a5a8c"), Color("54b840")][iq2 % 3], 0.30 * al2))
					if iq2 % 2 == 0:
						ci.draw_rect(Rect2(qn, Vector2(3, 3)), Color(Color("d0fc74"), al2))
			"onda":
				# anéis de quadradinhos a abrir; "abre" é meia abertura, em radianos (PI = roda inteira)
				var co := Color(d["cor"])
				for an in 3:
					var fa := f * 1.35 - an * 0.17
					if fa <= 0.0 or fa >= 1.0:
						continue
					var ra := float(d["raio"]) * fa
					var np := maxi(8, int(ra * float(d["abre"]) / 5.0))
					co.a = (1.0 - fa) * 0.95
					for iq in np + 1:
						var ag := float(d["dir"]) + (float(iq) / np * 2.0 - 1.0) * float(d["abre"])
						var tq := 4.0 if (iq + an) % 3 else 6.0
						ci.draw_rect(Rect2((p + Vector2(cos(ag), sin(ag) * KY) * (ra + _acaso(iq * 13 + an) * 7.0)).round() - Vector2(tq, tq) / 2.0, Vector2(tq, tq)), co)
			"rasto":
				# o que levanta pó (ou areia) enquanto corre
				var ur := b.unidades[int(d["u"])]
				if not pausa and ur.estado == Unidade.OK and float(d["t"]) > float(d["espera"]):
					for _kt in 2:
						_puf(ur.x + _rng.randf_range(-20.0, 20.0), ur.y + _rng.randf_range(-7.0, 7.0), 1.5)
					if d["areia"]:
						var mt := _p(ur.x, ur.y)
						for iq3 in 11:
							var xx3 := (iq3 - 5) * 7.0
							var h3 := (1.0 - absf(iq3 - 5) / 6.0) * 15.0 + _acaso(iq3 + int(_t * 14.0)) * 6.0
							ci.draw_rect(Rect2((mt + Vector2(xx3 - 4.0, -h3)).round(), Vector2(8, roundf(h3))), Color("6b4a34") if iq3 % 3 else Color("8a6444"))
							ci.draw_rect(Rect2((mt + Vector2(xx3 - 4.0, -h3)).round(), Vector2(8, 2)), Color("c49a64"))
			"furia":
				var uf := b.unidades[int(d["u"])]
				if uf.estado == Unidade.OK:
					var pf := _p(uf.x, uf.y)
					for iq4 in 14:
						var fq := fposmod(_t * 0.9 + iq4 * 0.137, 1.0)
						ci.draw_rect(Rect2((pf + Vector2((_acaso(iq4 * 7) - 0.5) * 70.0, -10.0 - fq * 96.0)).round(), Vector2(3, 3)), Color(Color("fcc452"), (1.0 - fq) * minf(1.0, (1.0 - f) * 5.0)))
			"faisca":
				var a2 := _p(d["x0"], d["y0"]) + Vector2(0, -64.0)
				var alvo := p + Vector2(0, -12.0)
				for j in 9:
					var g := f - j * 0.035
					if g > 0.0:
						var q3 := (a2.lerp(alvo, g) + Vector2(0, sin(g * 9.0 + float(d["s"])) * 5.0)).round()
						var tm := 6.0 - j * 0.55
						ci.draw_rect(Rect2(q3 - Vector2(tm, tm) / 2.0, Vector2(tm, tm)), [Color("ffffff"), Color("cfe2ff"), Color("8fb4ff"), Color("4b6fe0")][mini(3, j / 2)])
			"raio":
				var pts: Array = d["pts"]
				var al := 1.0 if fmod(f * 7.0, 1.0) < 0.72 else 0.25
				var sm := int(d["s"]) + int(f * 7.0) * 31
				var p0 := _p(pts[0][0], pts[0][1])
				_risco_raio(ci, p0 + Vector2(-60.0 + float(int(d["s"]) % 50), -420.0), p0 + Vector2(0, -8), sm, al * (1.0 - f * f))
				for j2 in range(1, pts.size()):
					if f > j2 * 0.08:
						_risco_raio(ci, _p(pts[j2 - 1][0], pts[j2 - 1][1]) + Vector2(0, -16), _p(pts[j2][0], pts[j2][1]) + Vector2(0, -16), sm + j2 * 100, al * (1.0 - f * f))
		i -= 1
	if _clarao > 0.0:
		ci.draw_rect(_vis, Color(0.82, 0.88, 1.0, minf(0.42, _clarao)))
		_clarao = maxf(0.0, _clarao - get_process_delta_time() * 1.8)


func _explodir(ex: float, ey: float, e: float, chamas: int) -> void:
	_por_magia("explosao", ex, ey, 0.8, {"e": e})
	som.emit("estrondo", ex, ey, 1.0)
	som.emit("fogo", ex, ey, 0.6)
	for _k in chamas:
		_chamas.append({"x": ex + _rng.randf_range(-58.0, 58.0) * e, "y": ey + _rng.randf_range(-44.0, 44.0) * e, "t": _rng.randf_range(-0.4, 0.0), "dur": _rng.randf_range(1.2, 5.4 if chamas > 10 else 2.2)})
	for _k2 in 10:
		_puf(ex + _rng.randf_range(-50.0, 50.0) * e, ey + _rng.randf_range(-22.0, 22.0) * e, 1.8)


func _colosso_cai(u: Unidade, ex: float, ey: float) -> void:
	var p := _p(ex, ey)
	_abrandar(1.2)
	_tremor = maxf(_tremor, 0.5 if u.papel != "tiro" else 0.2)
	_dizer(ex, ey, Lingua.t("%s caiu!") % u.nome, "grande")
	aviso.emit(Lingua.t("%s caiu!") % u.nome, u.lado)
	som.emit("estrondo", ex, ey, 1.0)
	if u.papel != "tiro":
		som.emit("rugido", ex, ey, 0.6)
	_col_mortos.append([p.x, p.y, Colossos.linha(u.tipo.chave), _col_esp.get(u.id, false)])
	for _k in 26:
		_puf(ex + _rng.randf_range(-70.0, 70.0), ey + _rng.randf_range(-22.0, 26.0), 1.8)


## Escolhe a imagem do dragão: "a" é para onde vai (radianos). Devolve [peça, virar ao contrário].
static func peca_da_fera(a: Vector2, quadro: int) -> Array:
	var virar := a.x < -0.01
	var g := atan2(a.y, absf(a.x))
	var d := 0
	if g > 1.15:
		d = 2
	elif g > 0.42:
		d = 1
	elif g < -1.15:
		d = 4
	elif g < -0.42:
		d = 3
	return [d * 8 + quadro % 8, virar]


static func desenhar_fera(ci: CanvasItem, k: int, p: Vector2, virar: bool, cor: Color = Color.WHITE, esc: float = 1.0) -> void:
	var r: Array = PecasCidade.FERA[k]
	ci.draw_set_transform(p.round(), 0.0, Vector2(-esc if virar else esc, esc))
	ci.draw_texture_rect_region(Mapa.tex("fera"), Rect2(-float(r[4]), -float(r[5]), r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), cor)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _pintar_fera(ci: CanvasItem) -> void:
	var d := b.fera
	var chao: bool = float(d["z"]) < 12.0
	var p := Vector2(float(d["x"]), float(d["y"]) * KY - maxf(0.0, float(d["z"]) - 30.0) * 0.55)
	var k := 0
	var vira: bool = float(d["dir"]) < 0.0
	if d["fase"] == "morta":
		k = 44 if chao else 2
	elif chao:
		k = (42 + int(b.tempo * 6.0) % 2) if fmod(b.tempo, 4.2) < 1.3 else (41 if fmod(b.tempo, 1.6) < 0.8 else 40)
	else:
		var v := Vector2(d["dx"], d["dy"])
		if d["fase"] in ["ronda", "foge"]:
			v = Vector2(-sin(float(d["ang"])) * 560.0, cos(float(d["ang"])) * 300.0) if d["fase"] == "ronda" else Vector2(0, -1)
		var pf := peca_da_fera(Vector2(v.x, v.y * KY), int(b.tempo * (11.0 if d["fase"] != "cospe" else 6.5)) % 8)
		k = pf[0]
		vira = pf[1]
	desenhar_fera(ci, k, p, vira)
	# o jorro de fogo
	if float(d["fogo"]) > 0.0 and d["fase"] == "cospe":
		var u := Vector2(d["dx"], d["dy"])
		var boca := p + Vector2(u.x * 90.0, u.y * 90.0 * KY - 76.0)
		var al := Vector2(float(d["x"]) + u.x * 100.0, (float(d["y"]) + u.y * 100.0) * KY)
		for i in 34:
			var f := fposmod(i / 34.0 + b.tempo * 2.3, 1.0)
			var q := boca.lerp(al, f) + Vector2(sin(i * 7.3), cos(i * 5.1)) * (3.0 + 15.0 * f)
			var t := 3.0 + 6.0 * f
			ci.draw_rect(Rect2((q - Vector2(t, t) / 2.0).round(), Vector2(t, t).round()), [Color("fff2b0"), Color("ffc04a"), Color("f2752a"), Color("b8341c")][mini(3, int(f * 3.0 + _acaso(i) * 1.4))])


func _pintar_chamas(ci: CanvasItem) -> void:
	var dt := get_process_delta_time() * (0.0 if pausa else velocidade)
	var i := _chamas.size() - 1
	while i >= 0:
		var c := _chamas[i]
		c["t"] = float(c["t"]) + dt
		var f := float(c["t"]) / float(c["dur"])
		if f >= 1.0:
			_chamas.remove_at(i)
		elif f > 0.0:
			var p := _p(c["x"], c["y"]).round()
			var h := roundf((9.0 + 4.0 * sin(_t * 11.0 + i * 2.0)) * (1.0 - f * f))
			ci.draw_rect(Rect2(p + Vector2(-3, -h * 0.55), Vector2(6, h * 0.55)), Color("d9481f"))
			ci.draw_rect(Rect2(p + Vector2(-2, -h * 0.8), Vector2(4, h * 0.7)), Color("f59a2e"))
			ci.draw_rect(Rect2(p + Vector2(-1, -h), Vector2(2, h * 0.7)), Color("ffe28a"))
		i -= 1
	i = _setas.size() - 1
	while i >= 0:
		var s := _setas[i]
		s["t"] = float(s["t"]) + dt
		if float(s["t"]) > 0.6 or b.fera.is_empty():
			_setas.remove_at(i)
		else:
			var g := float(s["t"]) / 0.6
			var de := _p(s["x0"], s["y0"])
			var pa := Vector2(float(b.fera["x"]), float(b.fera["y"]) * KY - maxf(18.0, float(b.fera["z"]) * 0.6))
			for q in 6:
				var o := Vector2(sin(q * 2.4 + i) * 22.0, cos(q * 3.1) * 7.0)
				var a0 := de.lerp(pa, g) + o * (1.0 - g * 0.5) - Vector2(0, sin(PI * g) * 34.0)
				ci.draw_line(a0, a0 + (pa - de).normalized() * 6.0, Color("d8cdb4"), 1.0)
		i -= 1


## Verte o caldeirão que está debaixo do rato (ou o que apanhar mais gente, com "k" a -1).
func verter_oleo(k: int = -1) -> void:
	if b.oleo.is_empty() or b.terreno.muro_dono != 0:
		return
	if k < 0:
		k = Maquinas.melhor_caldeirao(b)
	if k < 0 or not Maquinas.verter(b, k):
		aviso.emit(Lingua.t("Não há ninguém debaixo dos caldeirões, ou ainda estão a aquecer."), -1)


func _caldeirao_em(pos: Vector2) -> int:
	if b.oleo.is_empty() or b.terreno.muro_dono != 0:
		return -1
	for k in b.oleo.size():
		var a := Vector2(float(b.oleo[k]["x"]) + 24.0, _muro_y * KY - _sobe - 8.0)
		if arte_para_ecra(a).distance_to(pos) < 15.0 * zoom:
			return k
	return -1


## A muralha fica meio transparente onde há gente tua do lado de lá.
func _ver_muralha(delta: float) -> void:
	for bl in _blocos:
		var alvo := 1.0
		for u in b.unidades:
			if u.estado != Unidade.FORA and u.y < _muro_y - 4.0 and u.y > _muro_y - 150.0 and absf(u.x - float(bl["x"])) < 95.0 + u.meia_larg and ((u.lado == 0) == (b.terreno.muro_dono == 1) or not u.contactos.is_empty()):
				alvo = 0.58
		bl["alfa"] = move_toward(float(bl["alfa"]), alvo, delta * 2.5)


# ---------- câmara ----------

func _ajustar_ecra() -> void:
	if b == null:
		return
	var jan := get_viewport_rect().size
	zoom_min = clampi(ceili(maxf(jan.x / arte_tam.x, jan.y / arte_tam.y)), 1, ZOOM_MAX)
	zoom = clampi(zoom, zoom_min, ZOOM_MAX)
	var quer := Vector2i(ceili(jan.x / zoom) + 2, ceili(jan.y / zoom) + 2)
	# pinta-se logo à escala do ecrã: os desenhos têm pontos grandes, mas andam a passo de pixel e não aos saltos
	_vis_tam = Vector2(quer)
	if _vista.size != quer * zoom:
		_vista.size = quer * zoom
	_mundo.scale = Vector2(zoom, zoom)
	_olhar.mt.set_shader_parameter("grao", float(zoom))
	_vinheta.scale = jan / 256.0
	_sol.scale = jan / 256.0


## Põe a câmara no sítio de início: sobre a hoste do jogador (ou a meio do campo, na montra).
func enquadrar() -> void:
	var jan := get_viewport_rect().size
	zoom = clampi(roundi(jan.y / 520.0), zoom_min, 3)
	_ajustar_ecra()
	var alvo := Vector2(b.larg / 2.0, b.alt / 2.0)
	if not montra:
		var s := Vector2.ZERO
		var n := 0
		for u in b.unidades:
			if u.lado == 0:
				s += Vector2(u.x, u.y)
				n += 1
		if n > 0:
			alvo = s / n
			alvo.y -= 170.0 / zoom
			if b.terreno.muralha:
				alvo.y = 540.0
	centro = _p(alvo.x, alvo.y)
	_centro_alvo = centro
	_posicionar_camara()


func centrar_em(u: Unidade) -> void:
	_centro_alvo = Chao.projetar(u.x, u.y, u.t_altura)


func _mover_camara(delta: float) -> void:
	if montra:
		_centro_alvo = Vector2(b.larg * 0.5 + sin(_t * 0.045) * b.larg * 0.2, b.alt * KY * 0.5 + cos(_t * 0.06) * 40.0)
	else:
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
		if d != Vector2.ZERO and not Input.is_key_pressed(KEY_CTRL):
			_centro_alvo += d.normalized() * 620.0 * delta / zoom
	centro = centro.lerp(_centro_alvo, 1.0 - exp(-12.0 * delta))


func _posicionar_camara() -> void:
	var jan := get_viewport_rect().size
	var vis := jan / zoom
	var lo := arte_org + vis / 2.0
	var hi := arte_org + arte_tam - vis / 2.0
	if lo.x <= hi.x:
		centro.x = clampf(centro.x, lo.x, hi.x)
		_centro_alvo.x = clampf(_centro_alvo.x, lo.x, hi.x)
	else:
		centro.x = arte_org.x + arte_tam.x / 2.0
	if lo.y <= hi.y:
		centro.y = clampf(centro.y, lo.y, hi.y)
		_centro_alvo.y = clampf(_centro_alvo.y, lo.y, hi.y)
	else:
		centro.y = arte_org.y + arte_tam.y / 2.0
	_tl = centro - vis / 2.0
	var tli := _tl.floor()
	_mundo.position = -tli * zoom
	var treme := Vector2.ZERO
	if _tremor > 0.0:
		treme = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * zoom * minf(1.0, _tremor * 5.0)
	_ecra.position = -(_tl - tli) * zoom + treme
	_vis = Rect2(tli, _vis_tam)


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
	_posicionar_camara()


# ---------- conversões ----------

## Onde cai, em pixels de arte, um ponto do campo.
func _p(wx: float, wy: float) -> Vector2:
	var h := b.terreno.altura(wx, wy) if _tem_colinas else 0.0
	return Vector2(wx, wy * KY - h * ALT_PX)


func ecra_para_arte(pos: Vector2) -> Vector2:
	return _tl + pos / zoom


func arte_para_ecra(a: Vector2) -> Vector2:
	return (a - _tl) * zoom


func mundo_para_ecra(wx: float, wy: float) -> Vector2:
	return (_p(wx, wy) - _tl) * zoom


## Quão bem se ouve o que acontece neste ponto do campo: 1 se está à vista e perto, quase nada se está longe do ecrã.
func ouvir(wx: float, wy: float) -> float:
	var a := Vector2(wx, wy * KY)
	var vis := get_viewport_rect().size / zoom
	var d := maxf(absf(a.x - centro.x) / (vis.x * 0.5), absf(a.y - centro.y) / (vis.y * 0.5))
	var perto := clampf(1.3 - d * 0.55, 0.1, 1.0)
	return perto * (0.6 if zoom == 1 else (0.82 if zoom == 2 else 1.0))


## Que ponto do campo está debaixo deste ponto do ecrã.
func ecra_para_mundo(pos: Vector2) -> Vector2:
	return _arte_para_mundo(ecra_para_arte(pos))


func _arte_para_mundo(a: Vector2) -> Vector2:
	var wy := a.y / KY
	if _tem_colinas:
		for _i in 6:
			wy = (a.y + b.terreno.altura(a.x, wy) * ALT_PX) / KY
	return Vector2(a.x, wy)


# ---------- o tempo a passar ----------

func _process(delta: float) -> void:
	if b == null:
		return
	_t += delta
	_ceu.atualizar(b.ceu, zoom, _tl, 0.0 if pausa else delta, _t < 0.5)
	_olhar.atualizar(b.terra, b.ceu, b.noite, delta)
	Lutador._vets_ja = 0
	_sol.visible = b.noite < 0.5
	var dt_jogo := 0.0
	var t0 := Time.get_ticks_usec()
	if not pausa and b.comecou:
		_lento = maxf(0.0, _lento - delta)
		_acum += delta * velocidade * RITMO * (0.28 if _lento > 0.0 else 1.0)
		var passos := 0
		while _acum >= PASSO and passos < 12:
			b.passo(PASSO)
			_acum -= PASSO
			passos += 1
			dt_jogo += PASSO
			_ler_eventos()
		if passos == 12:
			_acum = 0.0
	var t1 := Time.get_ticks_usec()
	for t in tropas:
		if dt_jogo <= 0.0 and not b.comecou:
			t.bradar_parado(delta)
		t.atualizar(dt_jogo)
		if not t.impactos.is_empty():
			_impactos(t)
		if not t.caidos.is_empty():
			_comecar_quedas(t)
	_avancar_quedas(dt_jogo)
	custo_regras = lerpf(custo_regras, (t1 - t0) / 1000.0, 0.1)
	custo_bonecos = lerpf(custo_bonecos, (Time.get_ticks_usec() - t1) / 1000.0, 0.1)
	_efeitos(delta, dt_jogo)
	if not _blocos.is_empty():
		_ver_muralha(delta)
	if not montra:
		_ver_rato()
	_mover_camara(delta)
	_posicionar_camara()
	_sob.queue_redraw()
	_vivos.queue_redraw()
	_ar.queue_redraw()
	_sobre.queue_redraw()
	if _marcas_sujas and _t >= _prox_marcas:
		_marcas_sujas = false
		_prox_marcas = _t + 0.12
		_marcas.queue_redraw()
	if b.acabou and not _fim_avisado and b.depois_fim > 3.2:
		_fim_avisado = true
		batalha_acabou.emit(b.vencedor)


func alternar_pausa() -> void:
	if b == null or b.acabou:
		return
	if not b.comecou:
		comecar()
		pausa = false
		return
	pausa = not pausa


func por_velocidade(v: float) -> void:
	velocidade = v


## Pode o jogador dar ordens agora?
func pode_mandar() -> bool:
	if b == null or montra or b.acabou:
		return false
	if (pausa or not b.comecou) and not bool(b.dif["ordens_em_pausa"]):
		return false
	return true


# ---------- o que aconteceu → efeitos e avisos ----------

func _ler_eventos() -> void:
	for e: Dictionary in b.eventos:
		var tipo: String = e["tipo"]
		var lado := int(e.get("lado", -1))
		var meu := lado == 0
		var u: Unidade = null
		if e.has("u"):
			u = b.unidades[int(e["u"])]
		var ex := float(e.get("x", 0.0))
		var ey := float(e.get("y", 0.0))
		match tipo:
			"baixa":
				tropas[u.id].causa = String(e["causa"])
			"queda":
				_espetar(e)
				som.emit("flechas_caem", ex, ey, 0.5)
			"carga":
				for _k in 12:
					_puf(ex + _rng.randf_range(-34.0, 34.0), ey + _rng.randf_range(-26.0, 26.0), 1.0)
				var zona := int(e["zona"])
				if e["travada"]:
					_dizer(ex, ey, Lingua.t("Carga travada!"), "mau" if meu else "bom")
				elif zona == Contacto.RETAGUARDA:
					_dizer(ex, ey, Lingua.t("Carga pela retaguarda!"), "bom" if meu else "mau")
				elif zona == Contacto.FLANCO:
					_dizer(ex, ey, Lingua.t("Carga pelo flanco!"), "bom" if meu else "mau")
				elif e["cav"]:
					_dizer(ex, ey, Lingua.t("Carga!"), "bom" if meu else "mau")
				if e["cav"] and _vis.grow(40.0).has_point(_p(ex, ey)):
					_tremor = 0.22
					_abrandar(0.32)
				som.emit("estrondo_ferro", ex, ey, 1.0 if e["cav"] else 0.7)
				if e["cav"]:
					som.emit("carga", ex, ey, 0.7)
			"flanco":
				_dizer(ex, ey, Lingua.t("Pela retaguarda!") if int(e["zona"]) == Contacto.RETAGUARDA else Lingua.t("Pelo flanco!"), "bom" if meu else "mau")
				som.emit("escudo", ex, ey, 0.8)
			"fuga":
				_dizer(ex, ey, Lingua.t("Em fuga!"), "mau" if meu else "bom")
				som.emit("fuga" if meu else "brado", ex, ey, 0.75)
				aviso.emit(Lingua.t("%s quebraram e fogem.") % u.nome, lado)
			"reagrupar":
				_dizer(ex, ey, Lingua.t("Voltam a formar"), "bom" if meu else "mau")
				aviso.emit(Lingua.t("%s voltaram a formar.") % u.nome, lado)
			"destruida":
				if u.tipo.colosso:
					_colosso_cai(u, ex, ey)
				else:
					_dizer(ex, ey, Lingua.t("Destruídos"), "mau" if meu else "bom")
					aviso.emit(Lingua.t("%s foram destruídos.") % u.nome, lado)
			"pisada":
				_tremor = maxf(_tremor, 0.18)
				som.emit("estrondo", ex, ey, 0.8)
				for _kc in 12:
					_puf(ex + _rng.randf_range(-42.0, 42.0), ey + _rng.randf_range(-16.0, 20.0), 1.5)
				if e["bicho"] == "golem":
					som.emit("fogo", ex, ey, 0.4)
					for _kd in 7:
						_chamas.append({"x": ex + _rng.randf_range(-34.0, 34.0), "y": ey + _rng.randf_range(-16.0, 16.0), "t": _rng.randf_range(-0.15, 0.0), "dur": _rng.randf_range(0.7, 1.9)})
			"especial":
				var oe: Dictionary = Especiais.E[e["id"]]
				_dizer(ex, ey - 230.0, Lingua.t(String(oe["nome"])) + "!", "bom" if meu else "mau")
				var prep := float(e["falta"])
				som.emit("x_" + String(e["id"]), ex, ey, 1.0)
				match String(e["id"]):
					"minotauro", "escorpiao":
						som.emit("rugido" if e["id"] == "minotauro" else "carga", ex, ey, 0.8)
						_por_magia("rasto", ex, ey, prep + float(e["vai"]), {"u": u.id, "espera": prep if e["id"] == "minotauro" else prep * 0.4, "areia": e["id"] == "escorpiao"})
					"grifo":
						som.emit("asas", ex, ey, 1.0)
					"lobo", "leao":
						som.emit("trompa_longe" if e["id"] == "lobo" else "asas", ex, ey, 0.5)
					_:
						som.emit("rugido", ex, ey, 0.6)
				if e["id"] in ["troll", "grifo", "escorpiao"]:
					_por_magia("roda", float(e["x1"]), float(e["y1"]), prep + float(e["vai"]) + 0.2, {"cor": oe["cor"], "e": 0.52})
				elif e["id"] == "cogumelo":
					_por_magia("roda", ex, ey, prep + 0.1, {"cor": oe["cor"], "e": 1.25})
			"especial_cai":
				var cf := Color(String(Especiais.E[e["id"]]["cor"]))
				match String(e["id"]):
					"golem":
						_tremor = maxf(_tremor, 0.6)
						_abrandar(0.35)
						som.emit("estrondo", ex, ey, 1.0)
						som.emit("fogo", ex, ey, 0.8)
						_por_magia("racha", ex, ey, 7.0, {"dir": e["dir"]})
						for kg in 22:
							var wg := Vector2.from_angle(float(e["dir"])) * (20.0 + kg * 8.5)
							_chamas.append({"x": ex + wg.x + _rng.randf_range(-9.0, 9.0), "y": ey + wg.y + _rng.randf_range(-6.0, 6.0), "t": -kg * 0.012, "dur": _rng.randf_range(1.6, 5.0)})
					"troll":
						som.emit("trabuco", ex, ey, 0.9)
						_por_magia("pedra", float(e["x1"]), float(e["y1"]), float(e["falta"]), {"x0": ex, "y0": ey, "bx": -44.0 if float(e["x1"]) < ex else 44.0})
					"grifo", "escorpiao":
						_tremor = maxf(_tremor, 0.4)
						som.emit("estrondo", ex, ey, 0.9)
						_por_magia("onda", ex, ey, 0.6, {"dir": 0.0, "abre": PI, "raio": 78.0, "cor": Color("e8d0a0")})
						for _kh in 22:
							_puf(ex + _rng.randf_range(-50.0, 50.0), ey + _rng.randf_range(-22.0, 22.0), 2.2)
					"minotauro":
						_tremor = maxf(_tremor, 0.25)
						for _ki in 14:
							_puf(ex + _rng.randf_range(-30.0, 30.0), ey + _rng.randf_range(-12.0, 12.0), 1.8)
					"leao":
						_tremor = maxf(_tremor, 0.45)
						som.emit("rugido", ex, ey, 1.0)
						_por_magia("onda", ex, ey, 1.2, {"dir": e["dir"], "abre": 0.95, "raio": 260.0, "cor": cf})
					"lobo":
						som.emit("rugido", ex, ey, 0.8)
						_por_magia("onda", ex, ey, 1.3, {"dir": 0.0, "abre": PI, "raio": 210.0, "cor": cf})
						_por_magia("furia", ex, ey, Especiais.FURIA, {"u": u.id})
					"cogumelo":
						som.emit("asas", ex, ey, 0.9)
						_por_magia("nuvem", ex, ey, 8.0, {"raio": 128.0})
			"canhao":
				_tremor = maxf(_tremor, 0.16)
				som.emit("estrondo", float(e["x0"]), float(e["y0"]), 1.0)
				var bx := -62.0 if ex < float(e["x0"]) else 62.0
				_col_esp[u.id] = bx < 0.0
				_por_magia("bala", ex, ey, float(e["falta"]), {"x0": e["x0"], "y0": e["y0"], "bx": bx})
				for _kf in 8:
					_puf(float(e["x0"]) + bx + _rng.randf_range(-10.0, 10.0), float(e["y0"]) - 40.0 + _rng.randf_range(-8.0, 8.0), 1.4)
			"faisca":
				_col_esp[u.id] = ex < float(e["x0"])
				som.emit("silvo", float(e["x0"]), float(e["y0"]), 0.6)
				_por_magia("faisca", ex, ey, 0.42, {"x0": e["x0"], "y0": e["y0"]})
			"feitico":
				var fm: Dictionary = Magia.F[e["id"]]
				_dizer(ex, ey, Lingua.t(String(fm["nome"])), "bom" if lado == 0 else "mau")
				som.emit("asas", ex, ey, 0.8)
				_por_magia("roda", ex, ey, float(e["falta"]) + 0.1, {"cor": fm["cor"], "e": float(fm["raio"]) / 92.0})
				if e["id"] == "fogo":
					_por_magia("meteoro", ex, ey, float(e["falta"]), {"e": 1.0})
			"feitico_cai":
				match String(e["id"]):
					"pedra":
						_tremor = maxf(_tremor, 0.5)
						som.emit("estrondo", ex, ey, 1.0)
						_por_magia("onda", ex, ey, 0.6, {"dir": 0.0, "abre": PI, "raio": 74.0, "cor": Color("e4f0e4")})
						for _kp in 24:
							_puf(ex + _rng.randf_range(-46.0, 46.0), ey + _rng.randf_range(-20.0, 20.0), 2.4)
					"bala":
						_tremor = maxf(_tremor, 0.2)
						_por_magia("brasas", ex, ey, 3.0, {"e": 0.32})
						_explodir(ex, ey, 0.5, 6)
					"fogo":
						_tremor = maxf(_tremor, 0.6)
						_clarao = 0.3
						_abrandar(0.5)
						_por_magia("brasas", ex, ey, Magia.ARDE + 2.0, {"e": 0.66})
						_explodir(ex, ey, 1.0, 34)
					"gelo":
						som.emit("estrondo_ferro", ex, ey, 0.9)
						_clarao = 0.14
						_por_magia("gelo", ex, ey, 9.0, {"e": 0.70})
			"raio":
				_tremor = maxf(_tremor, 0.3)
				_clarao = 0.42
				som.emit("estrondo", ex, ey, 1.0)
				_por_magia("raio", ex, ey, 0.62, {"pts": e["pts"]})
				for pr: Array in e["pts"]:
					for _kr in 5:
						_puf(float(pr[0]) + _rng.randf_range(-22.0, 22.0), float(pr[1]) + _rng.randf_range(-10.0, 10.0), 1.4)
			"saiu":
				aviso.emit(Lingua.t("%s abandonaram o campo.") % u.nome, lado)
			"veterano":
				var morto: bool = e["como"] == "morto"
				_dizer(ex, ey, Lingua.t("%s caiu!" if morto else "%s está ferido!") % e["nome"], "grande" if morto else "mau")
				aviso.emit(Lingua.t("%s caiu. Os outros viram." if morto else "%s foi levado para trás, ferido.") % e["nome"], 1)
				som.emit("fuga", ex, ey, 0.5)
				if morto:
					_abrandar(1.2)
					som.emit("tambor", ex, ey, 1.0)
			"atolou":
				_dizer(ex, ey, Lingua.t("Atolados na lama!"), "mau" if meu else "bom")
				if meu:
					aviso.emit(Lingua.t("%s atolaram-se. Dá a volta à lama com os cavalos.") % u.nome, 0)
				som.emit("fuga", ex, ey, 0.5)
				for _kl in 26:
					_salpicar(ex + _rng.randf_range(-40.0, 40.0), ey + _rng.randf_range(-22.0, 22.0), 1.6)
			"vulto":
				_dizer(ex, ey, Lingua.t("Vêm aí!"), "mau")
				som.emit("trompa_longe", ex, ey, 0.4)
			"alarme":
				_dizer(ex, ey, Lingua.t("Às armas!"), "grande")
				aviso.emit(Lingua.t("Deram o alarme! O acampamento acordou.") if not meu else Lingua.t("Estão a cair-nos em cima! Às armas!"), lado)
				som.emit("trompa_inicio", ex, ey, 1.0)
				som.emit("brado", ex, ey, 0.8)
			"susto":
				_dizer(ex, ey, Lingua.t("Saíram do escuro!"), "bom" if meu else "mau")
				_abrandar(0.5)
			"estandarte":
				_panos.append({"x": ex, "y": ey, "lado": 1 - lado, "t": 0.0})
				if meu:
					_dizer(ex, ey, Lingua.t("Estandarte tomado!"), "bom")
					aviso.emit(Lingua.t("O estandarte de %s é nosso.") % u.nome, 0)
					som.emit("brado", ex, ey, 0.8)
				else:
					_dizer(ex, ey, Lingua.t("Perdemos um estandarte"), "mau")
			"general_morto":
				_abrandar(1.1)
				_tremor = maxf(_tremor, 0.3)
				_dizer(ex, ey, Lingua.t("O teu general caiu!") if meu else Lingua.t("O general inimigo caiu!"), "grande")
				som.emit("tambor", centro.x, centro.y / KY, 1.0)
				aviso.emit(Lingua.t("O teu general caiu. A hoste vacila.") if meu else Lingua.t("O general deles caiu. A hoste vacila."), lado)
			"general_fugiu":
				_dizer(ex, ey, Lingua.t("O teu general foge!") if meu else Lingua.t("O general inimigo foge!"), "grande")
				aviso.emit(Lingua.t("A guarda do teu general fugiu.") if meu else Lingua.t("O general deles fugiu."), lado)
			"impetuoso":
				_dizer(ex, ey, Lingua.t("Perseguem sem ordem!"), "mau" if meu else "bom")
				if meu:
					aviso.emit(Lingua.t("%s perseguem sem ordem. Por agora não obedecem.") % u.nome, 0)
			"fogo_amigo":
				var antes := float(_fogo_amigo.get(u.id, -99.0))
				if b.tempo - antes > 4.0:
					_fogo_amigo[u.id] = b.tempo
					_dizer(ex, ey, Lingua.t("Fogo amigo!"), "mau" if meu else "bom")
					if meu:
						aviso.emit(Lingua.t("As tuas flechas estão a cair sobre %s.") % u.nome, 0)
			"sem_flechas":
				if meu:
					aviso.emit(Lingua.t("%s ficaram sem flechas.") % u.nome, 0)
			"pancada":
				som.emit("estrondo", ex, ey, 1.0)
				som.emit("tambor", ex, ey, 0.5)
				_tremor = maxf(_tremor, 0.14)
				for _k2 in 5:
					_puf(ex + _rng.randf_range(-24.0, 24.0), ey + 12.0, 0.8)
			"aberta":
				_construir_muralha()
				var frase: String = {"porta": "A porta caiu!", "brecha": "Abriu-se uma brecha!", "escada": "Escadas na muralha!", "torre": "A torre encostou!"}[e["como"]]
				_dizer(ex, ey, Lingua.t(frase), "grande" if e["como"] != "escada" else "bom")
				aviso.emit(Lingua.t(frase), 0)
				som.emit("brado", ex, ey, 0.9)
				if e["como"] in ["porta", "brecha"]:
					_tremor = 0.45
					for _k3 in 26:
						_puf(ex + _rng.randf_range(-60.0, 60.0), ey + _rng.randf_range(-20.0, 26.0), 1.6)
			"oleo":
				som.emit("flechas_caem", ex, ey, 1.0)
				som.emit("fuga", ex, ey, 0.6)
				_dizer(ex, ey, Lingua.t("Óleo a ferver!"), "bom" if meu else "mau")
				for _k5 in 16:
					_puf(ex + _rng.randf_range(-34.0, 34.0), ey + _rng.randf_range(-14.0, 18.0), 1.8)
			"ardeu":
				_dizer(ex, ey, Lingua.t("A máquina arde!"), "bom" if meu else "mau")
				som.emit("brado", ex, ey, 0.7)
			"poder":
				var pd: Dictionary = Poderes.ficha(String(e["id"]))
				_dizer(ex, ey, Lingua.t(String(pd["nome"])), "grande")
				som.emit("fogo" if e["id"] == "xica" else ("salva" if e["id"] == "zuleima" else "brado"), ex, ey, 1.0)
				_pings.append({"x": ex, "y": ey, "t": 0.0, "cor": COR_SEL})
				for _kp in 14:
					_puf(ex + _rng.randf_range(-60.0, 60.0), ey + _rng.randf_range(-20.0, 20.0), 1.4)
			"fera":
				match String(e["o"]):
					"desce":
						_dizer(ex, ey, Lingua.t("O dragão desce!"), "mau")
						som.emit("rugido", ex, ey, 1.0)
					"fogo":
						som.emit("fogo", ex, ey, 1.0)
						_tremor = maxf(_tremor, 0.3)
					"chama":
						for _k6 in 9:
							_chamas.append({"x": ex + _rng.randf_range(-44.0, 44.0), "y": ey + _rng.randf_range(-34.0, 34.0), "t": _rng.randf_range(-0.2, 0.0), "dur": _rng.randf_range(1.2, 3.4)})
						_puf(ex, ey, 1.6)
					"pousa":
						_dizer(ex, ey, Lingua.t("Pousou! Agora!"), "grande")
						_tremor = 0.4
						som.emit("estrondo", ex, ey, 1.0)
						for _k7 in 20:
							_puf(ex + _rng.randf_range(-70.0, 70.0), ey + _rng.randf_range(-20.0, 30.0), 1.6)
					"seta":
						_setas.append({"x0": ex, "y0": ey, "t": 0.0})
					"morre":
						_dizer(ex, ey, Lingua.t("O dragão caiu!"), "grande")
						aviso.emit(Lingua.t("O dragão caiu!"), 0)
						som.emit("brado", centro.x, centro.y / KY, 1.0)
						_tremor = 0.7
					"foge":
						aviso.emit(Lingua.t("O dragão fugiu, ferido."), 0)
			"trabuco":
				som.emit("trabuco", ex, ey, 0.9)
			"pedra":
				_tremor = maxf(_tremor, 0.25)
				som.emit("estrondo", ex, ey, 1.0)
				for _k4 in 12:
					_puf(ex + _rng.randf_range(-26.0, 26.0), ey + _rng.randf_range(-14.0, 14.0), 1.5)
			"colapso":
				som.emit("trompa_longe", centro.x, centro.y / KY, 0.9)
				aviso.emit(Lingua.t("A hoste de %s debandou.") % Lingua.t(String(cen["lados"][lado]["nome"])), lado)
	b.eventos.clear()


## De que lado é a criatura desenhada neste ponto.
func _lado_em(x: float, y: float) -> int:
	for u in b.vivas:
		if u.tipo.colosso and absf(u.x - x) < 2.0 and absf(u.y * KY - u.t_altura * ALT_PX - y) < 4.0:
			return u.lado
	return 0


func _abrandar(seg: float) -> void:
	if not montra and velocidade <= 2.0 and Opcoes.abrandar:
		_lento = maxf(_lento, seg)


## Toda a gente levanta a arma e grita.
func bradar(lado: int) -> void:
	for t in tropas:
		if t.u.lado == lado and t.u.estado == Unidade.OK:
			for i in t.n:
				t.brande[i] = 0.7 + t.atraso[i] * 1.1
	som.emit("brado", centro.x, centro.y / KY, 1.0)


func _dizer(wx: float, wy: float, texto: String, tom: String) -> void:
	if _flutuantes.size() > 26:
		_flutuantes.pop_front()
	_flutuantes.append({"x": wx, "y": wy, "txt": texto, "tom": tom, "t": 0.0, "dur": 3.2 if tom == "grande" else 2.0})


func _puf(wx: float, wy: float, forca: float) -> void:
	if _po.size() > 140:
		return
	var a := _p(wx, wy)
	_po.append({"x": a.x, "y": a.y, "vx": _rng.randf_range(-5.0, 5.0), "vy": -_rng.randf_range(3.0, 9.0) * forca,
		"t": 0.0, "dur": _rng.randf_range(0.6, 1.3), "g": _rng.randi() % 2})


## Lama a saltar debaixo dos pés.
func _salpicar(wx: float, wy: float, forca: float) -> void:
	if _gotas.size() > 220:
		return
	var a := _p(wx, wy)
	_gotas.append({"x": a.x, "y": a.y, "vx": _rng.randf_range(-22.0, 22.0) * forca, "vy": -_rng.randf_range(18.0, 46.0) * forca, "t": 0.0, "dur": _rng.randf_range(0.35, 0.7), "c": _rng.randi() % 3})


func _espetar(e: Dictionary) -> void:
	var n := mini(int(e["n"]), 9)
	var c := cos(float(e["dir"]))
	var s := sin(float(e["dir"]))
	for _k in n:
		var lat := _rng.randf_range(-1.0, 1.0) * float(e["w"])
		var prof := _rng.randf_range(-1.0, 1.0) * (float(e["d"]) + 6.0)
		var wx := float(e["x"]) - s * lat + c * prof
		var wy := float(e["y"]) + c * lat + s * prof
		if not b.terreno.muralha and not b.terreno.ponte and b.terreno.agua(wx, wy) == 2:
			continue
		var a := _p(wx, wy).round()
		_espetadas.append(a)
		_espetadas.append(a + Vector2(-1.0 if _rng.randf() < 0.5 else 1.0, -3.0))
	if _espetadas.size() > 1400:
		_espetadas = _espetadas.slice(400)
	_marcas_sujas = true


## Golpes que chegaram: faíscas no ferro, lascas no escudo, sangue na carne, e o som de cada um.
func _impactos(t: Tropa) -> void:
	var j := 0
	var imp := t.impactos
	while j + Tropa.IMP_PASSO <= imp.size():
		var wx := imp[j]
		var wy := imp[j + 1]
		var d := Vector2(imp[j + 2], imp[j + 3])
		var o_que := int(imp[j + 4])
		j += Tropa.IMP_PASSO
		var a := _p(wx, wy) - Vector2(0, 15.0 if t.cavalo else 13.0)
		if not _vis.grow(20.0).has_point(a):
			continue
		if _lascas.size() < LASCA * 500:
			for _k in (5 if o_que == Tropa.APAROU else 4):
				var v := Vector2(d.x, d.y * KY) * _rng.randf_range(10.0, 46.0) + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-44, 6))
				_lascas.append_array([a.x, a.y, v.x, v.y, _rng.randf_range(0.16, 0.4), float(o_que)])
			if o_que != Tropa.ACERTOU:
				_lascas.append_array([a.x, a.y, 0.0, 0.0, 0.07, 9.0])
		golpe_dado.emit(["carne", "lamina", "escudo"][o_que], wx, wy, 0.75 if t.dura > 0.8 or t.cavalo else 0.5)


## Quem cai não desaparece logo: é atirado para trás, tomba e só então fica um corpo no chão.
func _comecar_quedas(t: Tropa) -> void:
	if t.u.tipo.colosso:
		return
	var lado := t.u.lado
	var j := 0
	var passo := Tropa.CAI_PASSO
	while j + passo <= t.caidos.size():
		var wx := t.caidos[j]
		var wy := t.caidos[j + 1]
		var kx := t.caidos[j + 2]
		var ky := t.caidos[j + 3]
		var v := int(t.caidos[j + 4])
		@warning_ignore("integer_division")
		var vq := v / 10 - 1
		v = v % 10
		j += passo
		if _quedas.size() > 260:
			_deixar_corpo(Lutador.celula(Lutador.bloco(lado, Figuras.TIPOS[t.tipo_i]), v, 0, 0), _rng.randf() < 0.5, wx, wy)
			continue
		# vira-se para quem lhe bateu (o contrário de para onde é atirado)
		var vista := 0
		if absf(kx) > absf(ky) * 0.9:
			vista = 3 if kx > 0.0 else 2
		elif ky < 0.0:
			vista = 1
		var base := Lutador.bloco(lado, Figuras.TIPOS[t.tipo_i])
		_quedas.append({"x": wx, "y": wy, "kx": kx, "ky": ky, "t": 0.0, "lado": lado, "cav": t.cavalo, "cel": Lutador.celula(base, v, vista, 0), "esp": vista == 3, "vet": t.u.vets[vq] if vq >= 0 and vq < t.u.vets.size() else {}, "vista": mini(vista, 2)})
		# um salpico de sangue
		if _rng.randf() < 0.8 and _salpicos.size() < 600:
			var a := _p(wx, wy) + Vector2(0, -7.0 if not t.cavalo else -10.0)
			for _q in 3:
				_salpicos.append(a)
				_salpicos.append(Vector2(kx * 22.0 + _rng.randf_range(-14, 14), -_rng.randf_range(10, 26)))


func _avancar_quedas(dt: float) -> void:
	if dt <= 0.0:
		return
	var i := _quedas.size() - 1
	while i >= 0:
		var q := _quedas[i]
		q["t"] = float(q["t"]) + dt
		if float(q["t"]) >= T_QUEDA:
			var wx: float = float(q["x"]) + float(q["kx"]) * 5.0
			var wy: float = float(q["y"]) + float(q["ky"]) * 5.0
			if (q["vet"] as Dictionary).is_empty():
				_deixar_corpo(int(q["cel"]), bool(q["esp"]), wx, wy)
			else:
				_caidos_vet.append({"q": q["vet"], "vista": q["vista"], "esp": q["esp"], "a": _p(wx, wy).round()})
			_quedas.remove_at(i)
		i -= 1
	var k := _salpicos.size() - 2
	while k >= 0:
		var v := _salpicos[k + 1]
		v.y += 90.0 * dt
		_salpicos[k] += v * dt
		_salpicos[k + 1] = v
		if v.y > 30.0:
			_sangue.append(_salpicos[k].round())
			_salpicos.remove_at(k + 1)
			_salpicos.remove_at(k)
			_marcas_sujas = true
		k -= 2


func _deixar_corpo(cel: int, espelho: bool, wx: float, wy: float) -> void:
	if not b.terreno.muralha and not b.terreno.ponte and b.terreno.agua(wx, wy) == 2:
		return
	var a := _p(wx, wy).round()
	if _rng.randf() < 0.5:
		golpe_dado.emit("tomba", wx, wy, 0.4)
	_corpos.append([cel + Lutador.CORPO, a + Vector2(_rng.randi_range(-1, 1), 3), espelho])
	if _corpos.size() > 700:
		_corpos = _corpos.slice(120)
	if _rng.randf() < 0.7:
		_sangue.append(a + Vector2(_rng.randi_range(-4, 4), _rng.randi_range(-1, 2)))
	if _sangue.size() > 900:
		_sangue = _sangue.slice(200)
	_marcas_sujas = true


func _efeitos(delta: float, dt_jogo: float) -> void:
	for pn in _panos:
		pn["t"] = float(pn["t"]) + dt_jogo
	var kl := _lascas.size() - LASCA
	while kl >= 0:
		_lascas[kl + 4] -= dt_jogo
		if _lascas[kl + 4] <= 0.0:
			var ult := _lascas.size() - LASCA
			for q in LASCA:
				_lascas[kl + q] = _lascas[ult + q]
			_lascas.resize(ult)
		else:
			_lascas[kl + 3] += 150.0 * dt_jogo
			_lascas[kl] += _lascas[kl + 2] * dt_jogo
			_lascas[kl + 1] += _lascas[kl + 3] * dt_jogo
		kl -= LASCA
	_tremor = maxf(0.0, _tremor - delta)
	var i := _flutuantes.size() - 1
	while i >= 0:
		var f := _flutuantes[i]
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) >= float(f["dur"]):
			_flutuantes.remove_at(i)
		i -= 1
	i = _po.size() - 1
	while i >= 0:
		var p := _po[i]
		p["t"] = float(p["t"]) + delta
		p["x"] = float(p["x"]) + float(p["vx"]) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		if float(p["t"]) >= float(p["dur"]):
			_po.remove_at(i)
		i -= 1
	var batem := 0
	var todos := 1
	for uv in b.unidades:
		if uv.estado == Unidade.OK:
			todos += uv.homens
			if uv.em_combate:
				batem += uv.homens
	luta = move_toward(luta, clampf(batem * 1.9 / todos, 0.0, 1.0) if b.comecou and not b.acabou else 0.0, delta * 0.22)
	i = _pings.size() - 1
	while i >= 0:
		var g := _pings[i]
		g["t"] = float(g["t"]) + delta
		if float(g["t"]) >= 0.55:
			_pings.remove_at(i)
		i -= 1
	i = _gotas.size() - 1
	while i >= 0:
		var gt := _gotas[i]
		gt["t"] = float(gt["t"]) + delta
		gt["vy"] = float(gt["vy"]) + 150.0 * delta
		gt["x"] = float(gt["x"]) + float(gt["vx"]) * delta
		gt["y"] = float(gt["y"]) + float(gt["vy"]) * delta
		if float(gt["t"]) >= float(gt["dur"]):
			_gotas.remove_at(i)
		i -= 1
	# cavalaria a galope levanta pó; na lama, toda a gente a faz saltar
	if dt_jogo > 0.0:
		_prox_po -= dt_jogo
		if _prox_po <= 0.0:
			_prox_po = 0.09
			var molhado := not b.terreno.lamas.is_empty()
			for t in tropas:
				if molhado:
					if t.n > 0 and t.u.t_lama > 0.1 and (t.u.vel > 3.0 or t.u.em_combate) and not (t.u.oculta and t.u.lado == 1):
						for _g in 3 if t.cavalo else 2:
							var kg := _rng.randi() % t.n
							if b.terreno.lama(t.x[kg], t.y[kg]) > 0.1:
								_salpicar(t.x[kg], t.y[kg], 1.1 if t.cavalo else 0.7)
					continue
				if t.cavalo and t.n > 0 and t.u.vel > 38.0:
					var k := _rng.randi() % t.n
					_puf(t.x[k], t.y[k], 0.6)
	# as árvores ficam transparentes quando há tropas atrás delas
	_prox_arv -= delta
	if _prox_arv <= 0.0:
		_prox_arv = 0.15
		for j in _n_arv:
			if _arv_some[j] == 0:
				continue
			var alvo := 1.0
			var ax := _arv_wx[j]
			var ay := _arv_wy[j]
			for u in b.unidades:
				if u.estado == Unidade.FORA:
					continue
				var ext := maxf(u.meia_larg, u.meia_prof) + 6.0
				if u.estado == Unidade.FUGA:
					ext = u.raio * 2.2
				if absf(ax - u.x) < ext + 14.0 and ay > u.y - ext - 4.0 and ay < u.y + ext + 46.0:
					alvo = 0.34
					break
			_arv_alvo[j] = alvo
	for j in _n_arv:
		if _arv_some[j] == 1 and _arv_alfa[j] != _arv_alvo[j]:
			_arv_alfa[j] = move_toward(_arv_alfa[j], _arv_alvo[j], delta * 3.5)


# ---------- desenhar: marcas no chão ----------

func _pintar_marcas(ci: CanvasItem) -> void:
	var atlas := Figuras.atlas
	var branco: Rect2 = Figuras.pecas["branco"]["r"]
	var cor_sangue := Color(0.42, 0.1, 0.12, 0.85)
	for p in _sangue:
		ci.draw_texture_rect_region(atlas, Rect2(p.x, p.y, 2, 1), branco, cor_sangue)
	var cor_corpo := Color(0.86, 0.84, 0.86, 1.0)
	for c: Array in _corpos:
		Lutador.desenhar(ci, c[0], c[1], c[2], cor_corpo)
	if _espetadas.size() >= 2:
		ci.draw_multiline(_espetadas, Color(0.2, 0.16, 0.14, 0.95), -1.0)
		var cor_pena := Color(0.93, 0.9, 0.82, 0.95)
		var k := 1
		while k < _espetadas.size():
			var q := _espetadas[k]
			ci.draw_texture_rect_region(atlas, Rect2(q.x, q.y - 1.0, 1, 1), branco, cor_pena)
			k += 2


# ---------- desenhar: por baixo dos bonecos ----------

func _contorno(u: Unidade, folga: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if u.estado == Unidade.FUGA:
		var r := u.raio * 1.5 + folga
		for k in 17:
			var a := k * TAU / 16.0
			pts.append(_p(u.x + cos(a) * r, u.y + sin(a) * r))
		return pts
	var fx := cos(u.dir)
	var fy := sin(u.dir)
	var w := u.meia_larg + folga
	var d := u.meia_prof + folga
	var cantos := [Vector2(-w, d), Vector2(w, d), Vector2(w, -d), Vector2(-w, -d), Vector2(-w, d)]
	for i in 4:
		var p0: Vector2 = cantos[i]
		var p1: Vector2 = cantos[i + 1]
		var partes := 6 if _tem_colinas else 1
		for k in partes:
			var q := p0.lerp(p1, float(k) / partes)
			pts.append(_p(u.x - fy * q.x + fx * q.y, u.y + fx * q.x + fy * q.y))
	pts.append(pts[0])
	return pts


func _contorno_em(x: float, y: float, frente: float, w: float, d: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var fx := cos(frente)
	var fy := sin(frente)
	for q: Vector2 in [Vector2(-w, d), Vector2(w, d), Vector2(w, -d), Vector2(-w, -d), Vector2(-w, d)]:
		pts.append(_p(x - fy * q.x + fx * q.y, y + fx * q.x + fy * q.y))
	return pts


func _pintar_sob(ci: CanvasItem) -> void:
	if b == null:
		return
	_pintar_magias_chao(ci)
	if montra:
		return
	for g in _pings:
		var k := float(g["t"]) / 0.55
		var r := 5.0 + k * 22.0
		var cor: Color = g["cor"]
		var pts := PackedVector2Array()
		for i in 21:
			var a := i * TAU / 20.0
			pts.append(_p(float(g["x"]) + cos(a) * r, float(g["y"]) + sin(a) * r))
		ci.draw_polyline(pts, Color(cor, 1.0 - k), -1.0)
	for id in sel:
		var u := b.unidades[id]
		if u.estado == Unidade.FORA:
			continue
		var de := _p(u.x, u.y)
		var o := u.ordem
		if o != null and u.estado == Unidade.OK:
			if o.tipo == Ordem.MOVER:
				var ate := _p(o.x, o.y)
				ci.draw_dashed_line(de, ate, Color(COR_SEL, 0.75), -1.0, 3.0)
				if o.tem_frente:
					ci.draw_polyline(_contorno_em(o.x, o.y, o.frente, u.meia_larg, u.meia_prof), Color(COR_SEL, 0.55), -1.0)
				else:
					ci.draw_polyline(PackedVector2Array([ate + Vector2(-3, 0), ate + Vector2(0, -2), ate + Vector2(3, 0), ate + Vector2(0, 2), ate + Vector2(-3, 0)]), Color(COR_SEL, 0.9), -1.0)
				var ant := ate
				for q in u.fila:
					if q.tipo == Ordem.MOVER:
						var prox := _p(q.x, q.y)
						ci.draw_dashed_line(ant, prox, Color(COR_SEL, 0.45), -1.0, 3.0)
						ant = prox
			elif o.alvo >= 0 and not o.automatica:
				var alvo := b.unidades[o.alvo]
				if alvo.estado != Unidade.FORA:
					ci.draw_dashed_line(de, _p(alvo.x, alvo.y), Color(COR_ALVO, 0.85), -1.0, 3.0)
					ci.draw_polyline(_contorno(alvo, 3.0), Color(COR_ALVO, 0.7), -1.0)
		var cs := _contorno(u, 3.0)
		ci.draw_polyline(cs, COR_SEL, -1.0)
		if u.estado == Unidade.OK:
			# uma seta pequena a dizer para onde estão virados
			var fx := cos(u.dir)
			var fy := sin(u.dir)
			var d := u.meia_prof + 3.0
			ci.draw_polyline(PackedVector2Array([
				_p(u.x + fx * d - fy * 5.0, u.y + fy * d + fx * 5.0), _p(u.x + fx * (d + 6.0), u.y + fy * (d + 6.0)),
				_p(u.x + fx * d + fy * 5.0, u.y + fy * d - fx * 5.0)]), COR_SEL, -1.0)
	if inspecionada >= 0:
		var ui := b.unidades[inspecionada]
		if ui.estado != Unidade.FORA:
			ci.draw_polyline(_contorno(ui, 3.0), COR_ALVO, -1.0)
	if hover >= 0 and not sel.has(hover) and hover != inspecionada:
		var uh := b.unidades[hover]
		if uh.estado != Unidade.FORA and not (uh.oculta and uh.lado == 1):
			ci.draw_polyline(_contorno(uh, 3.0), Color(1, 1, 1, 0.8) if uh.lado == 0 else Color(COR_ALVO, 0.9), -1.0)
	for g2: Array in _previa:
		ci.draw_polyline(_contorno_em(g2[1], g2[2], g2[3], g2[4], g2[5]), Color(COR_SEL, 0.9), -1.0)
		var fx2 := cos(float(g2[3]))
		var fy2 := sin(float(g2[3]))
		var d2: float = float(g2[5]) + 2.0
		ci.draw_polyline(PackedVector2Array([
			_p(g2[1] + fx2 * d2 - fy2 * 5.0, g2[2] + fy2 * d2 + fx2 * 5.0), _p(g2[1] + fx2 * (d2 + 7.0), g2[2] + fy2 * (d2 + 7.0)),
			_p(g2[1] + fx2 * d2 + fy2 * 5.0, g2[2] + fy2 * d2 - fx2 * 5.0)]), Color(COR_SEL, 0.9), -1.0)


# ---------- desenhar: bonecos e árvores, de trás para a frente ----------

@warning_ignore("integer_division")
func _pintar_vivos(ci: CanvasItem) -> void:
	if b == null:
		return
	var t_ini := Time.get_ticks_usec()
	var atlas := Figuras.atlas
	var x0 := _vis.position.x - 14.0
	var x1 := _vis.end.x + 14.0
	var y0 := _vis.position.y - 4.0
	var y1 := _vis.end.y + 26.0
	var total := _n_arv + 8
	for t in tropas:
		total += t.n + 2
	if _dx.size() < total:
		var cap := total + 128
		_dx.resize(cap)
		_dy.resize(cap)
		_dsx.resize(cap)
		_dsy.resize(cap)
		_dw.resize(cap)
		_dh.resize(cap)
		_da.resize(cap)
		_dsomb.resize(cap)
		_chaves.resize(cap)
	var k := 0
	_sombras.limpar()
	_sombras.tela.queue_redraw()
	_sombras.forca(1.0 - 0.75 * float(cen.get("noite", 0.0)) - (0.45 if b.ceu != "limpo" else 0.0))
	var com_s := Opcoes.efeitos
	_tex_vet.clear()
	_vets_sitio.clear()
	var terreno := b.terreno
	var colinas := _tem_colinas
	var muro := not _blocos.is_empty()
	var tempo := b.tempo
	var pau: Dictionary = Figuras.pecas["pau"]
	var pau_r: Rect2 = pau["r"]
	for t in tropas:
		var n := t.n
		if n == 0:
			continue
		var u := t.u
		if u.oculta and u.lado == 1:
			continue                # às escuras: não se veem
		var foge := u.estado == Unidade.FUGA
		var com_vets := not u.vets.is_empty()
		var alcance := maxf(u.meia_larg, u.meia_prof) + (150.0 if foge else 50.0)
		var ca := Vector2(u.x, u.y * KY - u.t_altura * ALT_PX)
		if ca.x < x0 - alcance or ca.x > x1 + alcance or ca.y < y0 - alcance or ca.y > y1 + alcance:
			continue
		var cav := t.cavalo
		if u.tipo.colosso:
			var hc := terreno.altura(u.x, u.y) if colinas else 0.0
			var esp: bool = _col_esp.get(u.id, u.lado == 1)
			if absf(cos(u.dir)) > 0.22:
				esp = cos(u.dir) < 0.0
				_col_esp[u.id] = esp
			var pc := Vector2(roundf(u.x * zoom) / zoom, roundf((u.y * KY - hc * ALT_PX) * zoom) / zoom)
			_dx[k] = pc.x
			_dy[k] = pc.y
			var ps := _pose_col(u, t)
			if ps < 0:
				continue
			_col_alto[k] = 0.0
			if u.tipo.chave == "grifo" and u.fora_ate > b.tempo:
				var gg := clampf((b.tempo - u.t_esp - float(Especiais.E["grifo"]["prep"])) / float(Especiais.E["grifo"]["vai"]), 0.0, 1.0)
				_col_alto[k] = sin(PI * pow(gg, 0.8)) * 130.0
			_dsx[k] = float(ps)
			_dsy[k] = 1.0 if esp else 0.0
			_dw[k] = -3.0
			_dh[k] = float(Colossos.linha(u.tipo.chave))
			_da[k] = -1.0 if t.n > 0 and t.abalo[0] > 0.42 else 1.0
			_dsomb[k] = 0
			# acabado de cair (ou de sair do chão), vê-se por cima de quem está à volta
			_chaves[k] = ((int((u.y + (70.0 if b.tempo < u.esp_ate and u.esp_feito else 14.0)) * 8.0) + 16384) << 20) | k
			if com_s:
				var es := Lutador.ESC
				_sombras.juntar(_tex_col, Rect2(pc.x - (COL.x - COL_PE.x if esp else COL_PE.x) * es, pc.y - COL_PE.y * es, COL.x * es, COL.y * es), Rect2(_dsx[k] * COL.x, _dh[k] * COL.y, COL.x, COL.y), pc, esp)
			k += 1
			continue
		var base_i := Lutador.bloco(u.lado, Figuras.TIPOS[t.tipo_i])
		var sombra := (2 if cav else 1) + u.lado * 10
		var tx := t.x
		var ty := t.y
		var tox := t.ox
		var toy := t.oy
		var tg := t.golpe
		var tvari := t.vari
		var porta := t.porta if not foge else -1
		for i in n:
			var wx := tx[i]
			var wy := ty[i]
			var h := terreno.altura(wx, wy) if colinas else 0.0
			var axp := wx
			var ayp := wy * KY - h * ALT_PX
			var chave_y := wy
			var no_ar := false
			if muro:
				var nm := _no_muro(u, wx, wy)
				axp = nm.x
				ayp -= nm.y
				chave_y = nm.z
				no_ar = nm.y > 2.0
			if axp < x0 or axp > x1 or ayp < y0 or ayp > y1:
				continue
			var pose := t.pose_de(i, _t, tempo)
			if u.a_dormir != 0.0 and i % 11 != 4 and (u.a_dormir < 0.0 or t.atraso[i] * 6.0 < u.a_dormir):
				pose = Lutador.CORPO         # a dormir, enrolado na manta
			var g := tg[i]
			if g > 0.0:
				# encolhe-se a ganhar balanço e depois entra com o corpo todo
				var pg := 1.0 - g
				var kk := -1.2 * pg / 0.34 if pg < 0.34 else sin(PI * clampf((pg - 0.34) / 0.66, 0.0, 1.0)) * (4.0 if cav else 2.6)
				axp += t.gx[i] * kk
				ayp += t.gy[i] * kk * KY
			elif t.abalo[i] > 0.0:
				var qa := minf(1.0, t.abalo[i] * 3.0)
				axp -= t.gx[i] * 1.8 * qa
				ayp -= t.gy[i] * 1.8 * qa * KY
			var oxv := tox[i]
			var oyv := toy[i]
			var vista := 0
			if absf(oxv) > absf(oyv) * 0.9:
				vista = 2 if oxv > 0.0 else 3
			elif oyv > 0.0:
				vista = 1
			var idx := Lutador.celula(base_i, tvari[i], vista, pose)
			var px := roundf(axp * zoom) / zoom - Figuras.PE.x
			var py := roundf(ayp * zoom) / zoom - Figuras.PE.y
			_dx[k] = px
			_dy[k] = py
			_dsx[k] = float(idx)
			_dsy[k] = 1.0 if vista == 3 else 0.0
			_dw[k] = -1.0                            # um boneco: a célula vem do atlas dos lutadores
			_dh[k] = 1.0 if t.abalo[i] > (0.42 if t.abalo[i] > 0.36 else 0.29) else 0.0
			_da[k] = 1.0
			_da[k] = 1.0 - 0.55 * u.sujo
			_dsomb[k] = 0 if no_ar else sombra
			_chaves[k] = ((int(chave_y * 8.0) + 16384) << 20) | k
			if com_s and not no_ar:
				var cw := Lutador.cel_w[idx] * Lutador.ESC
				var cx := Lutador.cel_ox[idx] * Lutador.ESC
				var ps := Vector2(px + Figuras.PE.x, py + Figuras.PE.y)
				_sombras.juntar(Lutador.atlas, Rect2(ps.x - cx - cw if vista == 3 else ps.x + cx, ps.y + Lutador.cel_oy[idx] * Lutador.ESC, cw, Lutador.cel_h[idx] * Lutador.ESC), Rect2(Lutador.cel_x[idx], Lutador.cel_y[idx], Lutador.cel_w[idx], Lutador.cel_h[idx]), ps, vista == 3)
			if com_vets and t.vet[i] >= 0:
				var tv := Lutador.cel_vet(u.vets[t.vet[i]], int(Tema.lados[u.lado]), _brasao, mini(vista, 2), pose)
				if tv != null:
					_dw[k] = -2.0
					_dsx[k] = float(_tex_vet.size())
					_tex_vet.append(tv)
				_vets_sitio.append([Vector2(axp, ayp), u.vets[t.vet[i]], cav])
			k += 1
			if i == porta:
				# o estandarte: um pau e um pano que abana
				var nome := ("bandeira_g_%d_%d" if u.e_general else "bandeira_%d_%d") % [u.lado, (int(_t * 2.6) + u.id) & 1]
				var pano: Rect2 = Figuras.pecas[nome]["r"]
				var bx := px + (Figuras.PE.x + 7.0 if not cav else Figuras.PE.x + 9.0)
				var by := py + (Figuras.PE.y - 30.0 if not cav else Figuras.PE.y - 36.0)
				_dx[k] = bx
				_dy[k] = by
				_dsx[k] = pau_r.position.x
				_dsy[k] = pau_r.position.y
				_dw[k] = pau_r.size.x
				_dh[k] = pau_r.size.y
				_da[k] = 1.0
				_dsomb[k] = 0
				_chaves[k] = ((int(chave_y * 8.0) + 16385) << 20) | k
				k += 1
				_dx[k] = bx + 1.0
				_dy[k] = by - 1.0
				_dsx[k] = pano.position.x
				_dsy[k] = pano.position.y
				_dw[k] = pano.size.x
				_dh[k] = pano.size.y
				_da[k] = 1.0
				_dsomb[k] = 0
				_chaves[k] = ((int(chave_y * 8.0) + 16385) << 20) | k
				k += 1
	for j in _n_arv:
		var dxj := _arv_dx[j]
		var dyj := _arv_dy[j]
		if dxj > x1 or dxj + _arv_w[j] < x0 or dyj > y1 or dyj + _arv_h[j] < y0:
			continue
		_dx[k] = dxj
		_dy[k] = dyj
		_dsx[k] = _arv_sx[j]
		_dsy[k] = _arv_sy[j]
		_dw[k] = _arv_w[j]
		_dh[k] = _arv_h[j]
		_da[k] = _arv_alfa[j]
		_dsomb[k] = 0
		_chaves[k] = ((int(_arv_wy[j] * 8.0) + 16384) << 20) | k
		if com_s:
			_sombras.juntar(atlas, Rect2(dxj, dyj, _arv_w[j], _arv_h[j]), Rect2(_arv_sx[j], _arv_sy[j], _arv_w[j], _arv_h[j]), Vector2(dxj + _arv_w[j] * 0.5, dyj + _arv_h[j] - 3.0))
		k += 1

	# sombras primeiro, depois tudo por ordem de profundidade
	var s_p: Rect2 = Figuras.pecas["sombra_p"]["r"]
	var s_c: Rect2 = Figuras.pecas["sombra_c"]["r"]
	var a_p: Rect2 = Figuras.pecas["anel_p"]["r"]
	var a_c: Rect2 = Figuras.pecas["anel_c"]["r"]
	var cor_anel: Array[Color] = [Color(Tema.equipa(0)["clara"], 0.55), Color(Tema.equipa(1)["clara"], 0.55)]
	for i in k:
		var s0 := _dsomb[i]
		if s0 == 0:
			continue
		@warning_ignore("integer_division")
		var ld := s0 / 10
		var s := s0 % 10
		if s == 1:
			var r1 := Rect2(_dx[i] + Figuras.PE.x - 6.0, _dy[i] + Figuras.PE.y - 2.0, 13.0, 5.0)
			ci.draw_texture_rect_region(atlas, r1, s_p, COR_SOMBRA)
			if aneis:
				ci.draw_texture_rect_region(atlas, r1, a_p, cor_anel[ld])
		elif s == 2:
			var r2 := Rect2(_dx[i] + Figuras.PE.x - 11.0, _dy[i] + Figuras.PE.y - 3.0, 24.0, 7.0)
			ci.draw_texture_rect_region(atlas, r2, s_c, COR_SOMBRA)
			if aneis:
				ci.draw_texture_rect_region(atlas, r2, a_c, cor_anel[ld])
	for i in k:
		if _dw[i] < -2.5:
			ci.draw_texture_rect_region(atlas, Rect2(_dx[i] - 30.0, _dy[i] - 8.0, 60.0, 16.0), s_c, COR_SOMBRA)
			if aneis:
				ci.draw_texture_rect_region(atlas, Rect2(_dx[i] - 30.0, _dy[i] - 8.0, 60.0, 16.0), a_c, cor_anel[_lado_em(_dx[i], _dy[i])])
	for cm: Array in _col_mortos:
		_por_colosso(ci, Vector2(cm[0], cm[1]), int(cm[2]), 11, cm[3], Color(0.86, 0.84, 0.82))
	var ordem := _chaves.slice(0, k)
	ordem.sort()
	var branco := Color.WHITE
	var brilho := Color(1.7, 1.6, 1.5)
	var grandes: Array[Dictionary] = []
	for dm in _magias:
		if dm["k"] == "gelo":
			grandes.append({"x": dm["x"], "y": dm["y"], "gelo": dm})
	if muro or not b.fera.is_empty() or not grandes.is_empty():
		if muro:
			grandes.append_array(_maquinas_ja())
			grandes.append_array(_blocos)
		if not b.fera.is_empty():
			grandes.append({"x": b.fera["x"], "y": float(b.fera["y"]) + (30.0 if float(b.fera["z"]) < 12.0 else 90.0), "fera": true})
		grandes.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["y"]) < float(q["y"]) if p["y"] != q["y"] else float(p["x"]) < float(q["x"]))
	var ig := 0
	for chave in ordem:
		while ig < grandes.size() and int(float(grandes[ig]["y"]) * 8.0) + 16384 <= chave >> 20:
			_pintar_bloco(ci, grandes[ig])
			ig += 1
		var i := chave & 0xFFFFF
		if _dw[i] < -2.5:
			_por_colosso(ci, Vector2(_dx[i], _dy[i] - float(_col_alto.get(i, 0.0))), int(_dh[i]), int(_dsx[i]), _dsy[i] > 0.0, brilho if _da[i] < 0.0 else branco)
			continue
		if _dw[i] < -1.5:
			Lutador.desenhar_vet(ci, _tex_vet[int(_dsx[i])], Vector2(_dx[i] + Figuras.PE.x, _dy[i] + Figuras.PE.y), _dsy[i] > 0.0, brilho if _dh[i] > 0.0 else branco)
			continue
		if _dw[i] < 0.0:
			var cb := brilho if _dh[i] > 0.0 else branco
			if _da[i] < 0.99:
				var sj := (1.0 - _da[i]) / 0.55
				cb = cb.lerp(Color(0.66, 0.54, 0.40), sj * 0.8)       # quem anda na lama fica da cor dela
			Lutador.desenhar(ci, int(_dsx[i]), Vector2(_dx[i] + Figuras.PE.x, _dy[i] + Figuras.PE.y), _dsy[i] > 0.0, cb)
			continue
		var alfa := _da[i]
		ci.draw_texture_rect_region(atlas, Rect2(_dx[i], _dy[i], _dw[i], _dh[i]), Rect2(_dsx[i], _dsy[i], _dw[i], _dh[i]),
			branco if alfa >= 1.0 else Color(1, 1, 1, alfa))
	while ig < grandes.size():
		_pintar_bloco(ci, grandes[ig])
		ig += 1
	# quem está a cair: tomba de lado, atirado para trás
	for q in _quedas:
		var pq := float(q["t"]) / T_QUEDA
		var wx: float = float(q["x"]) + float(q["kx"]) * 5.0 * pq
		var wy: float = float(q["y"]) + float(q["ky"]) * 5.0 * pq
		if muro and wy < _muro_y and wy > _muro_y - 130.0:
			continue               # cai do lado de lá: a muralha tapa-o
		var hq := terreno.altura(wx, wy) if colinas else 0.0
		var pp := Vector2(roundf(wx), roundf(wy * KY - hq * ALT_PX - sin(PI * pq) * 3.0))
		if not _vis.grow(30.0).has_point(pp):
			continue
		if not (q["vet"] as Dictionary).is_empty():
			Lutador.desenhar_vet(ci, Lutador.cel_vet(q["vet"], int(Tema.lados[int(q["lado"])]), _brasao, int(q["vista"]), Lutador.CAIR + mini(2, int(pq * 3.0)), true), pp, q["esp"])
			continue
		Lutador.desenhar(ci, int(q["cel"]) + Lutador.CAIR + mini(2, int(pq * 3.0)), pp, q["esp"])
	# faíscas dos golpes e gotas no ar
	var pixel: Rect2 = Figuras.pecas["branco"]["r"]
	var sg := 0
	while sg < _salpicos.size():
		var sp := _salpicos[sg]
		ci.draw_texture_rect_region(atlas, Rect2(roundf(sp.x), roundf(sp.y), 1, 1), pixel, Color(0.62, 0.08, 0.07))
		sg += 2
	var fl := 0
	while fl < _lascas.size():
		var pl := Vector2(roundf(_lascas[fl]), roundf(_lascas[fl + 1]))
		match int(_lascas[fl + 5]):
			9:
				# o clarão de duas lâminas
				ci.draw_texture_rect_region(atlas, Rect2(pl.x - 2, pl.y, 5, 1), pixel, Color(1, 0.97, 0.8, 0.9))
				ci.draw_texture_rect_region(atlas, Rect2(pl.x, pl.y - 2, 1, 5), pixel, Color(1, 0.97, 0.8, 0.9))
			Tropa.APAROU:
				ci.draw_texture_rect_region(atlas, Rect2(pl.x, pl.y, 1, 1), pixel, Color(1, 0.92, 0.55) if _lascas[fl + 4] > 0.12 else Color(1, 0.55, 0.2))
			Tropa.NO_ESCUDO:
				ci.draw_texture_rect_region(atlas, Rect2(pl.x, pl.y, 1, 1), pixel, Color(0.72, 0.52, 0.32))
			_:
				ci.draw_texture_rect_region(atlas, Rect2(pl.x, pl.y, 1, 1), pixel, Color(0.7, 0.09, 0.08))
		fl += LASCA
	for pn in _panos:
		var tq := minf(1.0, float(pn["t"]) / 0.8)
		var base := _p(pn["x"], pn["y"]).round()
		var pano: Rect2 = Figuras.pecas["bandeira_%d_0" % int(pn["lado"])]["r"]
		ci.draw_set_transform(base, PI * 0.47 * tq * tq, Vector2.ONE * 1.4)
		ci.draw_texture_rect_region(atlas, Rect2(-1, -19, pau_r.size.x, pau_r.size.y), pau_r)
		ci.draw_texture_rect_region(atlas, Rect2(1, -18, pano.size.x, pano.size.y), pano)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	n_desenhados = k
	custo_desenho = lerpf(custo_desenho, (Time.get_ticks_usec() - t_ini) / 1000.0, 0.1)


# ---------- desenhar: o que anda no ar ----------

static func _acaso(n: int) -> float:
	var s := sin(float(n) * 12.9898) * 43758.5453
	return s - floorf(s)


func _pintar_ar(ci: CanvasItem) -> void:
	if b == null:
		return
	var atlas := Figuras.atlas
	var pixel: Rect2 = Figuras.pecas["branco"]["r"]
	var vis := _vis.grow(8.0)
	_pintar_chamas(ci)
	_pintar_magias(ci)
	# pedras dos trabucos
	for pd in b.pedras:
		var tp := float(pd["t"]) / float(pd["dur"])
		var ch := Vector2(lerpf(pd["x0"], pd["x"], tp), lerpf(pd["y0"], pd["y"], tp) * KY).round()
		var ap := ch - Vector2(0, roundf(sin(PI * tp) * 190.0 + (1.0 - tp) * 60.0 + (26.0 if int(pd["v"]) >= 0 else 0.0) * tp))
		ci.draw_rect(Rect2(ch - Vector2(4, 1), Vector2(8, 3)), Color(0, 0, 0, 0.35))
		ci.draw_rect(Rect2(ap - Vector2(4, 3), Vector2(8, 6)), Color("2a2622"))
		ci.draw_rect(Rect2(ap - Vector2(3, 4), Vector2(6, 8)), Color("2a2622"))
		ci.draw_rect(Rect2(ap - Vector2(3, 3), Vector2(6, 6)), Color("8d8577"))
		ci.draw_rect(Rect2(ap - Vector2(2, 3), Vector2(3, 2)), Color("c9c0ae"))
	# brilhos da água
	for i in _brilhos.size():
		var p := _brilhos[i]
		if not vis.has_point(p):
			continue
		var s := sin(_t * (1.1 + (i % 5) * 0.23) + i * 1.7)
		if s > 0.55:
			ci.draw_texture_rect_region(atlas, Rect2(p.x, p.y, 2 if s > 0.85 else 1, 1), pixel, Color(1.0, 0.96, 0.82, 0.9))
	# ciscos de luz
	for i in _ciscos.size():
		var c := _ciscos[i]
		var fase: float = c["f"]
		var wx := float(c["x"]) + sin(_t * 0.31 + fase) * 9.0
		var wy := float(c["y"]) + cos(_t * 0.23 + fase * 1.3) * 6.0
		var a := _p(wx, wy)
		if c["sobe"]:
			a.y -= fposmod(_t * 5.0 + fase * 7.0, 22.0)
		else:
			a.y -= 8.0 + sin(_t * 0.5 + fase) * 5.0
		if not vis.has_point(a):
			continue
		var brilho := 0.5 + 0.5 * sin(_t * 1.7 + fase * 3.0)
		if brilho > 0.25:
			ci.draw_texture_rect_region(atlas, Rect2(roundf(a.x), roundf(a.y), 1, 1), pixel, Color(c["cor"], brilho * 0.9))
	# fogueiras dos acampamentos: chamas a tremer e fumo a subir
	var chamas := [Color("fff3b0"), Color("ffc24a"), Color("f2792e"), Color("c8402a")]
	var po: Rect2 = Figuras.pecas["po_1"]["r"]
	for fi in _fogos.size():
		var f := _fogos[fi]
		if not vis.grow(40.0).has_point(f):
			continue
		for k in 7:
			var semente := fi * 31 + k * 7 + int(_t * 9.0)
			var dx := floorf(_acaso(semente) * 5.0) - 2.0
			var alto := floorf(_acaso(semente + 3) * (5.0 - absf(dx)))
			var c: Color = chamas[mini(3, int(alto * 0.5 + absf(dx) * 0.6))]
			ci.draw_texture_rect_region(atlas, Rect2(f.x + dx, f.y - alto, 1, 1), pixel, c)
		for k in 5:
			var fase := fposmod(_t * 0.22 + k * 0.2 + fi * 0.37, 1.0)
			var sx := f.x + sin(_t * 0.7 + k * 2.1) * 2.0 + fase * 7.0
			var sy := f.y - 7.0 - fase * 34.0
			ci.draw_texture_rect_region(atlas, Rect2(roundf(sx) - 1.0, roundf(sy) - 1.0, po.size.x, po.size.y), po, Color(0.78, 0.76, 0.74, 0.42 * (1.0 - fase)))
	# flechas no ar
	if not b.salvas.is_empty():
		var pts := PackedVector2Array()
		var pontas := PackedVector2Array()
		for v: Dictionary in b.salvas:
			var prog := float(v["t"]) / float(v["T"])
			var n := int(v["n"])
			var sem := int(v["semente"]) % 100000
			var sdir := float(v["sdir"])
			var tdir := float(v["tdir"])
			var srx := -sin(sdir)
			var sry := cos(sdir)
			var trx := -sin(tdir)
			var try_ := cos(tdir)
			var dist := Vector2(float(v["ax"]) - float(v["sx"]), float(v["ay"]) - float(v["sy"])).length()
			for j in n:
				var r1 := _acaso(sem + j * 3)
				var r2 := _acaso(sem + j * 3 + 1)
				var r3 := _acaso(sem + j * 3 + 2)
				var pj := clampf(prog * 1.14 - r3 * 0.14, 0.0, 1.0)
				if pj <= 0.02 or pj >= 1.0:
					continue
				var ix := float(v["sx"]) + srx * (r1 * 2.0 - 1.0) * float(v["sw"])
				var iy := float(v["sy"]) + sry * (r1 * 2.0 - 1.0) * float(v["sw"])
				var fx := float(v["ax"]) + trx * (r2 * 2.0 - 1.0) * float(v["tw"]) + try_ * (r3 * 2.0 - 1.0) * float(v["td"])
				var fy := float(v["ay"]) + try_ * (r2 * 2.0 - 1.0) * float(v["tw"]) - trx * (r3 * 2.0 - 1.0) * float(v["td"])
				var p0 := pj - 0.05
				var a1 := _p(lerpf(ix, fx, pj), lerpf(iy, fy, pj)) - Vector2(0.0, sin(PI * pj) * dist * 0.2 + 6.0 * (1.0 - pj))
				var a0 := _p(lerpf(ix, fx, p0), lerpf(iy, fy, p0)) - Vector2(0.0, sin(PI * p0) * dist * 0.2 + 6.0 * (1.0 - p0))
				if not vis.has_point(a1):
					continue
				pts.append(a0)
				pts.append(a1)
				pontas.append(a1)
		if pts.size() >= 2:
			ci.draw_multiline(pts, Color(0.16, 0.13, 0.12), -1.0)
			for q in pontas:
				ci.draw_texture_rect_region(atlas, Rect2(roundf(q.x), roundf(q.y), 1, 1), pixel, Color(0.95, 0.93, 0.86))
	for gt in _gotas:
		ci.draw_texture_rect_region(atlas, Rect2(roundf(gt["x"]), roundf(gt["y"]), 1 + int(gt["c"]) % 2, 1), pixel, [Color("4a3420"), Color("6b4e30"), Color("8a6a44")][int(gt["c"])])
	_pintar_tochas(ci)
	# pó
	var po1: Rect2 = Figuras.pecas["po_1"]["r"]
	var po2: Rect2 = Figuras.pecas["po_2"]["r"]
	for d in _po:
		var k := float(d["t"]) / float(d["dur"])
		var r: Rect2 = po2 if int(d["g"]) == 1 and k < 0.6 else po1
		ci.draw_texture_rect_region(atlas, Rect2(roundf(float(d["x"])) - 2.0, roundf(float(d["y"])) - 2.0, r.size.x, r.size.y), r, Color(0.84, 0.76, 0.6, 0.6 * (1.0 - k)))


## As tochas, uma em cada sete homens, e a luz que deitam (que é o olhar final que pinta).
func _pintar_tochas(ci: CanvasItem) -> void:
	if b.noite <= 0.5:
		_olhar.luzes(0.0, PackedVector3Array())
		return
	var atlas := Figuras.atlas
	var pixel: Rect2 = Figuras.pecas["branco"]["r"]
	var tam := Vector2(_vista.size)
	var luzes := PackedVector3Array()
	for f in _fogos:
		if _vis.grow(120.0).has_point(f):
			luzes.append(Vector3(f.x, f.y, 128.0 + sin(_t * 7.0 + f.x) * 4.0))
	for c in _chamas:
		if luzes.size() < 40 and float(c["t"]) >= 0.0 and int(float(c["x"])) % 3 == 0:
			var pc := _p(c["x"], c["y"])
			luzes.append(Vector3(pc.x, pc.y, 60.0))
	for d in _magias:
		var pm := _p(d["x"], d["y"])
		match String(d["k"]):
			"explosao", "roda":
				luzes.append(Vector3(pm.x, pm.y - 10.0, 130.0 * float(d["e"])))
			"gelo":
				luzes.append(Vector3(pm.x, pm.y - 20.0, 90.0))
			"raio":
				for pr: Array in d["pts"]:
					var p2 := _p(pr[0], pr[1])
					luzes.append(Vector3(p2.x, p2.y, 120.0))
	for t2 in tropas:
		if t2.u.tipo.chave in ["golem", "magos"] and t2.n > 0 and not (t2.u.oculta and t2.u.lado == 1):
			var pg := _p(t2.u.x, t2.u.y)
			luzes.append(Vector3(pg.x, pg.y - 30.0, 74.0 + sin(_t * 5.0) * 3.0))
	var cores := [Color("fff6c8"), Color("ffcf5a"), Color("ff8a34")]
	for t in tropas:
		var u := t.u
		if t.n == 0 or not u.tochas or u.estado != Unidade.OK or u.a_dormir != 0.0 or (u.oculta and u.lado == 1):
			continue
		if not _vis.grow(130.0).has_point(_p(u.x, u.y)):
			continue
		var de := 7 if t.n > 14 else 4
		var ks := 0
		for i in range(mini(2, t.n - 1), t.n, de):
			var a := _p(t.x[i], t.y[i])
			var mao := (a + Vector2(5.0 if not t.cavalo else 7.0, -21.0 if not t.cavalo else -31.0)).round()
			ci.draw_texture_rect_region(atlas, Rect2(mao.x, mao.y - 7.0, 1, 8), pixel, Color("5a3a20"))
			for q in 9:
				var sm := i * 13 + q * 7 + int(_t * 11.0)
				var dx := floorf(_acaso(sm) * 4.0) - 1.5
				var al := floorf(_acaso(sm + 3) * (6.0 - absf(dx)))
				ci.draw_texture_rect_region(atlas, Rect2(mao.x + dx, mao.y - 8.0 - al, 1.5, 1.5), pixel, cores[mini(2, int(al * 0.45 + absf(dx) * 0.5))])
			if ks % 2 == 0 and luzes.size() < 60:
				luzes.append(Vector3(a.x + 5.0, a.y, 62.0 + sin(_t * 8.0 + i * 3.0 + u.id) * 3.0))
			ks += 1
	var uv := PackedVector3Array()
	for l in luzes:
		var e := arte_para_ecra(Vector2(l.x, l.y))
		uv.append(Vector3(e.x, e.y, l.z * zoom))
	_olhar.luzes(b.noite, uv, _ecra, tam, b.ceu)


# ---------- desenhar: por cima de tudo, em tamanho real ----------

func _pintar_sobre(ci: CanvasItem) -> void:
	if b == null:
		return
	var jan := get_viewport_rect().size
	_placas.clear()
	if not montra:
		# nomes dos sítios
		if zoom <= 3:
			for r in _rotulos:
				var p := mundo_para_ecra(r["x"], r["y"])
				if p.x < -200.0 or p.x > jan.x + 200.0 or p.y < -40.0 or p.y > jan.y + 40.0:
					continue
				var txt: String = r["txt"]
				var tam := 15 if zoom == 1 else 17
				var larg := Tema.titulo_mapa.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
				var org := Vector2(roundf(p.x - larg / 2.0), roundf(p.y + tam))
				var cor := Color(Tema.LUZ, 0.74)
				if r["eco"]:
					cor = Color("ffe2a0") if r["bom"] else Color("d2b4ff")
				ci.draw_string_outline(Tema.titulo_mapa, org, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.04, 0.06, 0.09, 0.62))
				ci.draw_string(Tema.titulo_mapa, org, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		# os que têm nome
		if zoom >= 2:
			for vs: Array in _vets_sitio:
				var pv: Vector2 = arte_para_ecra((vs[0] as Vector2) - Vector2(0, 33.0 if vs[2] else 27.0)).round()
				var nv: String = vs[1]["nome"]
				var tv := 13 if zoom == 2 else 15
				var lv := Tema.texto_forte.get_string_size(nv, HORIZONTAL_ALIGNMENT_LEFT, -1, tv).x
				ci.draw_string_outline(Tema.texto_forte, pv - Vector2(roundf(lv / 2.0), 0), nv, HORIZONTAL_ALIGNMENT_LEFT, -1, tv, 4, Color(0.05, 0.04, 0.03, 0.85))
				ci.draw_string(Tema.texto_forte, pv - Vector2(roundf(lv / 2.0), 0), nv, HORIZONTAL_ALIGNMENT_LEFT, -1, tv, Color("ffe2a0"))
		else:
			for vs2: Array in _vets_sitio:
				var pp2 := arte_para_ecra((vs2[0] as Vector2) - Vector2(0, 26)).round()
				ci.draw_rect(Rect2(pp2 - Vector2(2, 2), Vector2(4, 4)), Color("2a1509"))
				ci.draw_rect(Rect2(pp2 - Vector2(1, 1), Vector2(2, 2)), Color("ffe2a0"))
		# estandartes de cada unidade
		var esc := 0.86 if zoom == 1 else 1.0
		var pw := roundf(30.0 * esc)
		var ph := roundf(21.0 * esc)
		for u in b.unidades:
			if u.estado == Unidade.FORA or (u.oculta and u.lado == 1):
				continue
			var foge := u.estado == Unidade.FUGA
			var topo := (u.meia_prof if not foge else u.raio) * KY + (92.0 if u.tipo.colosso else (36.0 if u.tipo.cavalaria else 30.0))
			var c := (Chao.projetar(u.x, u.y, u.t_altura) - Vector2(0.0, topo) - _tl) * zoom
			var rect := Rect2(roundf(c.x - pw / 2.0), roundf(c.y - ph - 6.0), pw, ph)
			if rect.end.x < 0.0 or rect.position.x > jan.x or rect.end.y < 0.0 or rect.position.y > jan.y:
				continue
			_placas[u.id] = rect.grow(3.0)
			var estilo := 0
			if sel.has(u.id) or u.id == inspecionada:
				estilo = 1
			elif u.id == hover:
				estilo = 2
			if foge:
				if fmod(_t, 0.8) < 0.4:
					estilo = 3
			var caixa: StyleBoxFlat = _cx_placa[u.lado][estilo]
			ci.draw_style_box(caixa, rect)
			var cor_icone := Tema.LUZ if estilo != 3 else Color(Tema.equipa(u.lado)["escura"])
			var ie := 15.0 * esc / 24.0
			Icones.desenhar(ci, u.tipo.chave, rect.position + Vector2((pw - 24.0 * ie) / 2.0, (ph - 24.0 * ie) / 2.0), ie, cor_icone)
			# força (comprimento) e moral (cor)
			var barra := Rect2(rect.position.x, rect.end.y + 2.0, pw, 4.0)
			ci.draw_rect(barra, Color(0.04, 0.05, 0.08, 0.85))
			var frac := clampf(float(u.homens) / u.homens_max, 0.0, 1.0)
			var cor_b := Tema.tom_vivo(u.moral, 55.0, 30.0) if not foge else Color(0.85, 0.85, 0.85)
			ci.draw_rect(Rect2(barra.position.x + 1.0, barra.position.y + 1.0, maxf(1.0, (pw - 2.0) * frac), 2.0), cor_b)
			if u.a_dormir != 0.0:
				var zz := "z" + "z".repeat(int(_t * 2.0 + u.id) % 3)
				ci.draw_string_outline(Tema.texto_extra, rect.position + Vector2(pw + 3.0, 6.0), zz, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color(0.04, 0.05, 0.08, 0.8))
				ci.draw_string(Tema.texto_extra, rect.position + Vector2(pw + 3.0, 6.0), zz, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("cfe0ff"))
			elif u.oculta and u.lado == 0:
				Ui.desenhar_icone(ci, "moon", Rect2(rect.position + Vector2(pw + 2.0, 1.0), Vector2(16, 16)), Color("cfe0ff"))
			if u.atolada > 0.0:
				ci.draw_string_outline(Tema.texto_extra, rect.position + Vector2(-13.0, ph - 4.0), "~", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, Color(0.04, 0.05, 0.08, 0.8))
				ci.draw_string(Tema.texto_extra, rect.position + Vector2(-13.0, ph - 4.0), "~", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("d9a066"))
			if u.descontrolo > 0.0 and u.estado == Unidade.OK:
				ci.draw_string(Tema.texto_extra, rect.position + Vector2(pw + 3.0, ph - 4.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.MAU_VIVO)
	# caldeirões: quantas cargas têm, e se vale a pena
	if not montra and b.terreno.muro_dono == 0:
		for ko in b.oleo.size():
			var oc := b.oleo[ko]
			var po := arte_para_ecra(Vector2(float(oc["x"]) + 24.0, _muro_y * KY - _sobe - 20.0)).round()
			var pronto := Maquinas.pode_verter(b, ko)
			var ha := Maquinas.debaixo(b, ko) if pronto else 0
			var ro := Rect2(po - Vector2(24, 26), Vector2(48, 24))
			ci.draw_style_box(Tema.placa("principal" if ha > 0 else "normal"), ro)
			Ui.desenhar_icone(ci, "cauldron", Rect2(ro.position + Vector2(4, 3), Vector2(18, 18)), Color("ffe2a0") if pronto else Color("6f7680"))
			ci.draw_string(Tema.texto_forte, ro.position + Vector2(27, 17), str(int(oc["cargas"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.OSSO if pronto else Tema.CINZA)
			if ha > 0 and fmod(_t, 0.8) < 0.5:
				ci.draw_string(Tema.texto_forte, ro.position + Vector2(18, -5), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffd77a"))
	if not montra and not b.fera.is_empty():
		var lb := 420.0
		var rb := Rect2(roundf((jan.x - lb) / 2.0), 98, lb, 12)
		ci.draw_string_outline(Tema.pixel, rb.position + Vector2(0, -6), Lingua.t("O dragão de Vharn"), HORIZONTAL_ALIGNMENT_CENTER, lb, 16, 5, Color(0.04, 0.05, 0.07, 0.9))
		ci.draw_string(Tema.pixel, rb.position + Vector2(0, -6), Lingua.t("O dragão de Vharn"), HORIZONTAL_ALIGNMENT_CENTER, lb, 16, Color("ffb27a"))
		ci.draw_rect(rb, Color("0b0e12"))
		ci.draw_rect(Rect2(rb.position + Vector2(2, 2), Vector2((lb - 4.0) * clampf(float(b.fera["vida"]) / 100.0, 0.0, 1.0), 8)), Color("d9502e"))
		ci.draw_rect(rb, Color("b08a4c"), false, 1.0)
	# textos que sobem
	for f in _flutuantes:
		var k := float(f["t"]) / float(f["dur"])
		var p2 := mundo_para_ecra(f["x"], f["y"]) - Vector2(0.0, 26.0 * zoom * 0.5 + 34.0 + float(f["t"]) * 16.0)
		var grande: bool = f["tom"] == "grande"
		var tam2 := 24 if grande else 17
		var cor2 := Tema.OURO if grande else (Tema.BOM_VIVO if f["tom"] == "bom" else Tema.MAU_VIVO)
		var alfa := 1.0 - smoothstep(0.65, 1.0, k)
		var txt2: String = f["txt"]
		var fonte := Tema.titulo_forte if grande else Tema.texto_extra
		var l2 := fonte.get_string_size(txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		var org2 := Vector2(roundf(p2.x - l2 / 2.0), roundf(p2.y))
		ci.draw_string_outline(fonte, org2, txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, 5, Color(0.05, 0.06, 0.09, 0.9 * alfa))
		ci.draw_string(fonte, org2, txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, Color(cor2, alfa))
	# retângulo de escolha
	if _esq and _rato.distance_to(_esq_ini) > 6.0:
		var rr := Rect2(_esq_ini, _rato - _esq_ini).abs()
		ci.draw_rect(rr, Color(COR_SEL, 0.12))
		ci.draw_rect(rr, Color(COR_SEL, 0.9), false, 1.0)


# ---------- rato e teclado ----------

func _unhandled_input(ev: InputEvent) -> void:
	if b == null or montra:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		_rato = mb.position
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					_zoom_em(mb.position, 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_zoom_em(mb.position, -1)
			MOUSE_BUTTON_MIDDLE:
				_a_arrastar = mb.pressed
			MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_esq = true
					_esq_ini = mb.position
					_esq_duplo = mb.double_click
				elif _esq:
					_esq = false
					var cal := _caldeirao_em(mb.position)
					if cal >= 0 and _esq_ini.distance_to(mb.position) < 8.0:
						verter_oleo(cal)
						return
					_largar_esquerdo(mb.position, mb.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					_dir = true
					_dir_ini = mb.position
					_dir_duplo = mb.double_click
				elif _dir:
					_dir = false
					_previa.clear()
					_largar_direito(mb.position, mb.shift_pressed)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		_rato = mm.position
		if _a_arrastar:
			_centro_alvo -= mm.relative / zoom
			centro = _centro_alvo
	elif ev is InputEventKey:
		var k := ev as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_SPACE:
				alternar_pausa()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				_tecla_unidade(int(k.keycode) - KEY_1, k.ctrl_pressed or k.shift_pressed)
			KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_PERIOD:
				_mudar_ritmo(1)
			KEY_MINUS, KEY_KP_SUBTRACT, KEY_COMMA:
				_mudar_ritmo(-1)
			KEY_TAB:
				_proxima_unidade()
			KEY_F:
				ordem_atacar_perto(k.shift_pressed)
			KEY_B:
				ordem_flanquear()
			KEY_N:
				ordem_recuar()
			KEY_G:
				verter_oleo()
			KEY_J:
				ordem_tochas()
			KEY_H:
				pediu.emit("ajuda")
			KEY_L:
				pediu.emit("codice")
			KEY_K:
				aneis = not aneis
				aviso.emit(Lingua.t("Cores da hoste aos pés: ") + (Lingua.t("ligadas") if aneis else Lingua.t("desligadas")), -1)
			KEY_O:
				pediu.emit("ordens")
			KEY_ESCAPE:
				if not sel.is_empty() or inspecionada >= 0:
					sel.clear()
					inspecionada = -1
					selecao_mudou.emit()
				else:
					pediu.emit("menu")
			KEY_T:
				ordem_parar()
			KEY_R:
				ordem_correr()
			KEY_Y:
				ordem_fogo()
			KEY_Z:
				ordem_formacao(Unidade.LINHA)
			KEY_X:
				ordem_formacao(Unidade.PAREDE)
			KEY_C:
				ordem_formacao(Unidade.QUADRADO)
			KEY_V:
				ordem_formacao(Unidade.CUNHA)
			KEY_Q:
				ordem_postura(Unidade.DEFENSIVA)
			KEY_E:
				ordem_postura(Unidade.AGRESSIVA)
			KEY_A:
				if k.ctrl_pressed:
					sel.clear()
					for u in b.unidades:
						if u.lado == 0 and u.estado == Unidade.OK:
							sel.append(u.id)
					inspecionada = -1
					selecao_mudou.emit()


## O que está debaixo do rato, e a pré-visualização de quando se arrasta com o botão direito.
func _ver_rato() -> void:
	var sobre_painel := get_viewport().gui_get_hovered_control() != null
	_rato = get_viewport().get_mouse_position()
	if sobre_painel and not _esq and not _dir:
		hover = -1
		return
	var u := _apanhar(_rato)
	hover = u.id if u != null else -1
	_previa.clear()
	if _dir and _rato.distance_to(_dir_ini) > 14.0:
		var us := minhas()
		if not us.is_empty():
			var w0 := ecra_para_mundo(_dir_ini)
			var w1 := ecra_para_mundo(_rato)
			var frente := atan2(w1.y - w0.y, w1.x - w0.x)
			for o: Array in _alinhar(us, w0.x, w0.y, frente):
				var uu: Unidade = o[0]
				_previa.append([uu.id, o[1], o[2], frente, uu.meia_larg, uu.meia_prof])


func _dist_unidade(u: Unidade, w: Vector2) -> float:
	var dx := w.x - u.x
	var dy := w.y - u.y
	if u.estado == Unidade.FUGA:
		return maxf(0.0, sqrt(dx * dx + dy * dy) - u.raio * 1.5)
	var fx := cos(u.dir)
	var fy := sin(u.dir)
	var lf := dx * fx + dy * fy
	var ll := -dx * fy + dy * fx
	var ox := maxf(absf(ll) - u.meia_larg, 0.0)
	var oy := maxf(absf(lf) - u.meia_prof, 0.0)
	return sqrt(ox * ox + oy * oy)


## A unidade que está neste ponto do ecrã (ou null).
func _apanhar(pos: Vector2) -> Unidade:
	for id: int in _placas:
		var r: Rect2 = _placas[id]
		if r.has_point(pos):
			return b.unidades[id]
	var a := ecra_para_arte(pos)
	var w := _arte_para_mundo(a)
	var w2 := _arte_para_mundo(a + Vector2(0.0, 14.0))      # os bonecos têm altura: também conta um pouco abaixo
	var melhor: Unidade = null
	var md := 7.0
	for u in b.unidades:
		if u.estado == Unidade.FORA or (u.oculta and u.lado == 1):
			continue
		var d := minf(_dist_unidade(u, w), _dist_unidade(u, w2))
		if d < md:
			md = d
			melhor = u
	return melhor


func _largar_esquerdo(pos: Vector2, shift: bool) -> void:
	if pos.distance_to(_esq_ini) > 6.0:
		var rr := Rect2(_esq_ini, pos - _esq_ini).abs()
		if not shift:
			sel.clear()
		for u in b.unidades:
			if u.lado != 0 or u.estado == Unidade.FORA:
				continue
			var c := mundo_para_ecra(u.x, u.y) - Vector2(0.0, 6.0 * zoom)
			if rr.has_point(c) and not sel.has(u.id):
				sel.append(u.id)
		inspecionada = -1
	else:
		var u := _apanhar(pos)
		if u != null and u.lado == 0:
			inspecionada = -1
			if _esq_duplo:
				sel.clear()
				for o in b.unidades:
					if o.lado == 0 and o.estado == Unidade.OK and o.tipo == u.tipo:
						sel.append(o.id)
			elif shift:
				if sel.has(u.id):
					sel.erase(u.id)
				else:
					sel.append(u.id)
			else:
				sel.clear()
				sel.append(u.id)
		elif u != null:
			inspecionada = u.id
			sel.clear()
		elif not shift:
			sel.clear()
			inspecionada = -1
	selecao_mudou.emit()


func _largar_direito(pos: Vector2, shift: bool) -> void:
	var us := minhas()
	if us.is_empty():
		for id in sel:
			var su := b.unidades[id]
			if su.lado == 0 and su.estado == Unidade.OK and su.descontrolo > 0.0:
				_dizer(su.x, su.y, Lingua.t("Não obedecem!"), "mau")
		return
	if not pode_mandar():
		if b.acabou:
			return
		recusado.emit(Lingua.t("Em Marechal não se dão ordens em pausa.") if b.comecou else Lingua.t("Em Marechal as ordens só se dão com a batalha a correr."))
		return
	var w0 := ecra_para_mundo(_dir_ini)
	if pos.distance_to(_dir_ini) > 14.0:
		var w1 := ecra_para_mundo(pos)
		var frente := atan2(w1.y - w0.y, w1.x - w0.x)
		for o: Array in _alinhar(us, w0.x, w0.y, frente):
			var u: Unidade = o[0]
			b.mandar_mover(u, o[1], o[2], true, frente, u.correr or _dir_duplo, shift)
		_registar_ordem(us, Lingua.t("formar em linha") + (Lingua.t(" (a correr)") if _dir_duplo else ""))
		_pings.append({"x": w0.x, "y": w0.y, "t": 0.0, "cor": COR_SEL})
		som.emit("ordem", w0.x, w0.y, 0.7)
		return
	var alvo := _apanhar(pos)
	if alvo != null and alvo.lado == 1:
		for u2 in us:
			b.mandar_atacar(u2, alvo.id, u2.correr or _dir_duplo, shift)
		_registar_ordem(us, Lingua.t("atacar %s%s") % [alvo.nome, Lingua.t(" a correr") if _dir_duplo else ""])
		_pings.append({"x": alvo.x, "y": alvo.y, "t": 0.0, "cor": COR_ALVO})
		som.emit("ordem", alvo.x, alvo.y, 0.7)
		return
	var c := Vector2.ZERO
	for u3 in us:
		c += Vector2(u3.x, u3.y)
	c /= us.size()
	_registar_ordem(us, Lingua.t("marchar") + (Lingua.t(" a correr") if _dir_duplo else "") + (Lingua.t(" (depois das outras ordens)") if shift else ""))
	for u4 in us:
		b.mandar_mover(u4, w0.x + u4.x - c.x, w0.y + u4.y - c.y, false, 0.0, u4.correr or _dir_duplo, shift)
	_pings.append({"x": w0.x, "y": w0.y, "t": 0.0, "cor": COR_SEL})
	som.emit("ordem", w0.x, w0.y, 0.7)


## Põe as unidades em linha, viradas para "frente": infantaria ao meio, cavalaria nas pontas,
## arqueiros atrás e o general atrás de todos. Devolve uma lista de [unidade, x, y].
func _alinhar(us: Array[Unidade], x: float, y: float, frente: float) -> Array:
	var lx := -sin(frente)
	var ly := cos(frente)
	var fx := cos(frente)
	var fy := sin(frente)
	var linha: Array[Unidade] = []
	var cav: Array[Unidade] = []
	var arq: Array[Unidade] = []
	var gen: Array[Unidade] = []
	for u in us:
		if u.e_general:
			gen.append(u)
		elif u.papel == "cav":
			cav.append(u)
		elif u.papel == "tiro":
			arq.append(u)
		else:
			linha.append(u)
	var por_lado := func(p: Unidade, q: Unidade) -> bool: return p.x * lx + p.y * ly < q.x * lx + q.y * ly
	linha.sort_custom(por_lado)
	cav.sort_custom(por_lado)
	arq.sort_custom(por_lado)
	var primeira: Array[Unidade] = []
	if not linha.is_empty():
		var meio := ceili(cav.size() / 2.0)
		for i in meio:
			primeira.append(cav[i])
		for u2 in linha:
			primeira.append(u2)
		for i in range(meio, cav.size()):
			primeira.append(cav[i])
	else:
		primeira = cav
	var segunda := arq
	if primeira.is_empty():
		primeira = segunda
		segunda = []
	if primeira.is_empty():
		primeira = gen
		gen = []
	var out := []
	var tot := 0.0
	for i in primeira.size():
		tot += primeira[i].meia_larg * 2.0
		if i > 0:
			tot += 34.0 if (primeira[i].tipo.cavalaria or primeira[i - 1].tipo.cavalaria) else 15.0
	var pos := -tot / 2.0
	for i in primeira.size():
		if i > 0:
			pos += 34.0 if (primeira[i].tipo.cavalaria or primeira[i - 1].tipo.cavalaria) else 15.0
		var c := pos + primeira[i].meia_larg
		pos += primeira[i].meia_larg * 2.0
		out.append([primeira[i], x + lx * c, y + ly * c])
	if not segunda.is_empty():
		var tot2 := 0.0
		for u3 in segunda:
			tot2 += u3.meia_larg * 2.0
		var gap := 0.0
		if segunda.size() > 1:
			gap = maxf(15.0, (maxf(tot, tot2) * 0.7 - tot2) / (segunda.size() - 1))
		var pos2 := -(tot2 + gap * (segunda.size() - 1)) / 2.0
		for u4 in segunda:
			var c2 := pos2 + u4.meia_larg
			pos2 += u4.meia_larg * 2.0 + gap
			out.append([u4, x + lx * c2 - fx * 56.0, y + ly * c2 - fy * 56.0])
	var recuo := 118.0 if not segunda.is_empty() else 100.0
	for i in gen.size():
		out.append([gen[i], x + lx * i * 90.0 - fx * recuo, y + ly * i * 90.0 - fy * recuo])
	return out


# ---------- ordens (também chamadas pelos botões da interface) ----------

const NOMES_FORMACAO := ["linha", "parede de escudos", "quadrado", "cunha"]
const NOMES_POSTURA := ["normal", "defensiva", "agressiva"]


func _registar_ordem(us: Array[Unidade], o_que: String) -> void:
	if us.is_empty():
		return
	var quem := us[0].nome if us.size() == 1 else Lingua.t("%d unidades") % us.size()
	ordem_dada.emit("%s: %s" % [quem, o_que])

## As unidades escolhidas que são do jogador e obedecem.
func minhas() -> Array[Unidade]:
	var out: Array[Unidade] = []
	if b == null:
		return out
	for id in sel:
		var u := b.unidades[id]
		if u.lado == 0 and b.pode_receber_ordens(u):
			out.append(u)
	return out


## Teclas 1 a 9: a unidade com esse número. Outra vez a mesma tecla: a câmara vai ter com ela.
func _tecla_unidade(k: int, juntar: bool) -> void:
	var meus := b.unidades.filter(func(u: Unidade) -> bool: return u.lado == 0)
	if k >= meus.size() or meus[k].estado == Unidade.FORA:
		return
	if sel.size() == 1 and sel[0] == meus[k].id and not juntar:
		centrar_em(meus[k])
	escolher(meus[k].id, juntar)


func _proxima_unidade() -> void:
	var meus := b.unidades.filter(func(u: Unidade) -> bool: return u.lado == 0 and u.estado == Unidade.OK)
	if meus.is_empty():
		return
	var i := 0
	for j in meus.size():
		if sel.size() == 1 and meus[j].id == sel[0]:
			i = (j + 1) % meus.size()
	escolher(meus[i].id, false)
	centrar_em(meus[i])


func _mudar_ritmo(d: int) -> void:
	var vs := [0.5, 1.0, 2.0, 4.0]
	por_velocidade(vs[clampi(vs.find(velocidade) + d, 0, 3)])


## Sem ninguém escolhido, a ordem é para toda a gente.
func _escolhidas_ou_todas() -> Array[Unidade]:
	if sel.is_empty():
		for u in b.unidades:
			if u.lado == 0 and u.estado == Unidade.OK and not u.e_general:
				sel.append(u.id)
		selecao_mudou.emit()
	return minhas()


## O inimigo a atacar: o que está debaixo do rato, ou o mais perto de cada um.
func _alvo_de(u: Unidade) -> Unidade:
	if hover >= 0 and b.unidades[hover].lado == 1 and b.unidades[hover].estado != Unidade.FORA:
		return b.unidades[hover]
	var melhor: Unidade = null
	var dm := INF
	for e in b.unidades:
		if e.lado == 1 and e.estado == Unidade.OK and Batalha.dist(u, e) < dm:
			dm = Batalha.dist(u, e)
			melhor = e
	return melhor


## F: atacar. Shift e F: carregar a correr.
func ordem_atacar_perto(carga: bool = false) -> void:
	if not _posso():
		return
	var us := _escolhidas_ou_todas()
	var nome := ""
	for u in us:
		var e := _alvo_de(u)
		if e != null and b.mandar_atacar(u, e.id, carga or u.correr):
			nome = e.nome
			_pings.append({"x": e.x, "y": e.y, "t": 0.0, "cor": COR_ALVO})
	if nome != "":
		_registar_ordem(us, (Lingua.t("carregar sobre %s") if carga else Lingua.t("atacar %s")) % (nome if us.size() == 1 else Lingua.t("o inimigo mais perto")))
		som.emit("trompa_carga" if carga else "ordem", centro.x, centro.y / KY, 0.7)


## B: dar a volta e entrar pelo flanco.
func ordem_flanquear() -> void:
	if not _posso():
		return
	var us := _escolhidas_ou_todas()
	for u in us:
		var e := _alvo_de(u)
		if e == null:
			continue
		var f := b.ponto_flanco(u, e, false)
		b.mandar_mover(u, f["x"], f["y"], false, 0.0, true)
		b.mandar_atacar(u, e.id, true, true)
		_pings.append({"x": f["x"], "y": f["y"], "t": 0.0, "cor": COR_SEL})
	_registar_ordem(us, Lingua.t("dar a volta e atacar de flanco"))
	som.emit("ordem", centro.x, centro.y / KY, 0.7)


## N: recuar um pouco, sempre de frente para o inimigo.
func ordem_recuar() -> void:
	if not _posso():
		return
	var us := minhas()
	for u in us:
		b.mandar_mover(u, u.x - cos(u.dir) * 130.0, u.y - sin(u.dir) * 130.0, true, u.dir, false)
	_registar_ordem(us, Lingua.t("recuar"))


func _posso() -> bool:
	if pode_mandar():
		return true
	if b != null and not b.acabou and not montra:
		recusado.emit(Lingua.t("Em Marechal não se dão ordens em pausa."))
	return false


func ordem_parar() -> void:
	if not _posso():
		return
	for u in minhas():
		b.mandar_parar(u)
	_registar_ordem(minhas(), "parar")


func ordem_correr() -> void:
	var us := minhas()
	if us.is_empty():
		return
	var ligar := false
	for u in us:
		if not u.correr:
			ligar = true
	for u in us:
		u.correr = ligar
		if u.ordem != null:
			u.ordem.correr = ligar
	_registar_ordem(us, Lingua.t("andar a correr") if ligar else Lingua.t("andar a passo"))


## Arqueiros: suster o fogo (não disparam até nova ordem) ou voltar a disparar.
func ordem_fogo() -> void:
	var us: Array[Unidade] = []
	for u in minhas():
		if u.atira:
			us.append(u)
	if us.is_empty():
		return
	var suster := false
	for u in us:
		if not u.suster_fogo:
			suster = true
	for u in us:
		u.suster_fogo = suster
	_registar_ordem(us, Lingua.t("suster o fogo") if suster else Lingua.t("retomar o fogo"))


## De noite: acender ou apagar as tochas.
func ordem_tochas() -> void:
	var us := minhas()
	if us.is_empty() or b.noite <= 0.5:
		return
	var acender := false
	for u in us:
		if not u.tochas:
			acender = true
	for u in us:
		b.por_tochas(u, acender)
	_registar_ordem(us, Lingua.t("acender as tochas") if acender else Lingua.t("apagar as tochas"))


func ordem_formacao(f: int) -> void:
	if not _posso():
		return
	for u in minhas():
		b.mudar_formacao(u, f)
	_registar_ordem(minhas(), Lingua.t("formação em ") + Lingua.t(NOMES_FORMACAO[f]))


## Põe a postura; se todas já a tiverem, volta ao normal.
func ordem_postura(p: int) -> void:
	var us := minhas()
	if us.is_empty():
		return
	var todas := true
	for u in us:
		if u.postura != p:
			todas = false
	for u in us:
		b.mudar_postura(u, Unidade.NORMAL if todas else p)
	_registar_ordem(us, Lingua.t("postura ") + Lingua.t(NOMES_POSTURA[Unidade.NORMAL if todas else p]))


## Escolhe uma unidade (pelos cartões da interface).
func escolher(id: int, juntar: bool) -> void:
	inspecionada = -1
	if juntar:
		if sel.has(id):
			sel.erase(id)
		else:
			sel.append(id)
	else:
		sel.clear()
		sel.append(id)
	selecao_mudou.emit()
