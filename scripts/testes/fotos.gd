class_name Fotos
extends RefCounted
## Ferramenta de quem desenvolve: corre o jogo sozinho e guarda imagens de cada ecrã, para ver se está tudo bem.
##
##   godot --path . -- --fotos /pasta/onde/guardar [--roteiro tudo|chao|batalha|fim]

var jogo: Jogo
var pasta := ""


func correr(o_jogo: Jogo, a_pasta: String, roteiro: String) -> void:
	jogo = o_jogo
	pasta = a_pasta
	match roteiro:
		"chao":
			await _chao()
		"batalha":
			await _batalha()
		"fim":
			await _fim()
		"rato":
			await _rato()
		"medir":
			await _medir()
		"anim":
			await _anim()
		"corpo":
			await _corpo()
		"acampamento":
			await _acampamento()
		"mundo":
			await _mundo()
		"novo":
			await _novo()
		"livro":
			await _livro()
		"montra":
			await _montra()
		"cartaz":
			await _cartaz()
		"bonito":
			await _bonito()
		"onze":
			await _onze()
		"treze":
			await _treze()
		"margem":
			await _margem()
		"vidas":
			await _vidas()
		"contos":
			await _contos()
		"bichos":
			await _bichos()
		"especiais":
			await _especiais()
		"dez":
			await _dez()
		"vivo":
			await _vivo()
		"novidades":
			await _novidades()
		"correr":
			await _correr()
		"clima":
			await _clima()
		"assalto":
			await _assalto()
		"janelas":
			await _janelas()
		"cidades":
			await _cidades()
		"mar":
			await _mar()
		"terras":
			await _terras()
		"opcoes":
			jogo.voltar_ao_menu()
			await _espera(1.5)
			jogo.interface.abrir_opcoes()
			await _espera(0.5)
			await _foto("opcoes")
		_:
			await _tudo()
	jogo.get_tree().quit()


func _espera(s: float) -> void:
	await jogo.get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var im := jogo.get_viewport().get_texture().get_image()
	im.save_png(pasta.path_join(nome + ".png"))
	print("foto ", nome, " · ", Engine.get_frames_per_second(), " imagens por segundo")


func _tudo() -> void:
	jogo.voltar_ao_menu()
	await _espera(2.0)
	jogo.campo.velocidade = 4.0
	await _espera(7.0)
	jogo.campo.velocidade = 1.0
	await _foto("1_menu")
	jogo.interface._treino.visible = true
	await _foto("1b_treino")
	jogo.interface._treino.visible = false
	jogo.ver_instrucoes()
	await _espera(1.2)
	await _foto("2_instrucoes")
	jogo.fechar_instrucoes()
	await _espera(0.8)
	var c := jogo.campo
	c.escolher(1, false)
	await _espera(0.5)
	await _foto("3_antes")
	c.sel.clear()
	for u in c.b.unidades:
		if u.lado == 0:
			c.sel.append(u.id)
	c.selecao_mudou.emit()
	c.alternar_pausa()
	c.velocidade = 4.0
	# manda avançar tudo: ataca a unidade inimiga mais próxima de cada uma
	for u in c.b.unidades:
		if u.lado != 0:
			continue
		var melhor: Unidade = null
		for e in c.b.unidades:
			if e.lado == 1 and (melhor == null or Batalha.dist(u, e) < Batalha.dist(u, melhor)):
				melhor = e
		if melhor != null and not u.atira:
			c.b.mandar_atacar(u, melhor.id)
	await _espera(13.0)
	c.velocidade = 1.0
	c.escolher(1, false)
	c.centrar_em(c.b.unidades[1])
	await _espera(1.5)
	await _foto("4_batalha")
	c._zoom_em(c.get_viewport_rect().size / 2.0, 1)
	await _espera(1.0)
	await _foto("5_perto")
	c._zoom_em(c.get_viewport_rect().size / 2.0, -1)
	jogo.interface._pedido("ajuda")
	await _espera(0.6)
	await _foto("6_ajuda")
	jogo.interface._pedido("ajuda")
	jogo.interface._pedido("codice")
	await _espera(0.6)
	await _foto("6b_codice")
	jogo.interface._pedido("codice")
	c.pausa = false
	c.velocidade = 4.0
	var limite := 0
	while not c.b.acabou and limite < 80:
		await _espera(1.0)
		limite += 1
	c.velocidade = 1.0
	await _espera(4.5)
	await _foto("7_fim")


func _chao() -> void:
	for i in Cenarios.LISTA.size():
		jogo.cen_i = i
		jogo.comecar_batalha()
		var c := jogo.campo
		c.zoom = c.zoom_min
		c._ajustar_ecra()
		c._centro_alvo = Vector2(c.b.larg / 2.0, c.b.alt * Chao.KY / 2.0)
		c.centro = c._centro_alvo
		await _espera(1.6)
		await _foto("chao_%d_longe" % i)
		c._zoom_em(c.get_viewport_rect().size / 2.0, 1)
		var alvo := Vector2(c.b.larg * 0.42, c.b.alt * 0.46)
		if not c.b.terreno.colinas.is_empty():
			var k: Dictionary = c.b.terreno.colinas[0]
			alvo = Vector2(k["x"], k["y"])
		if c.b.terreno.tem_rio:
			alvo = Vector2(620.0, 450.0)
		c._centro_alvo = c._p(alvo.x, alvo.y)
		c.centro = c._centro_alvo
		await _espera(1.2)
		await _foto("chao_%d_perto" % i)


func _batalha() -> void:
	jogo.comecar_batalha()
	var c := jogo.campo
	c.alternar_pausa()
	c.velocidade = 4.0
	for u in c.b.unidades:
		if u.lado != 0 or u.atira:
			continue
		var melhor: Unidade = null
		for e in c.b.unidades:
			if e.lado == 1 and (melhor == null or Batalha.dist(u, e) < Batalha.dist(u, melhor)):
				melhor = e
		c.b.mandar_atacar(u, melhor.id)
	for k in 5:
		await _espera(6.0)
		c.centrar_em(c.b.unidades[1])
		await _espera(0.8)
		await _foto("batalha_%d" % k)


func _fim() -> void:
	jogo.dif_i = 0
	jogo.comecar_batalha()
	var c := jogo.campo
	c.b.ia.append(IA.new(c.b, 0, "atacar", 2))
	c.alternar_pausa()
	c.velocidade = 4.0
	var limite := 0
	while not c.b.acabou and limite < 150:
		await _espera(1.0)
		limite += 1
	await _espera(5.0)
	await _foto("fim")


# ---------- testes do rato e do teclado ----------

func _botao(pos: Vector2, botao: int, carregado: bool, duplo: bool = false, shift: bool = false) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos * jogo.get_window().content_scale_factor
	e.global_position = e.position
	e.button_index = botao as MouseButton
	e.pressed = carregado
	e.double_click = duplo
	e.shift_pressed = shift
	Input.parse_input_event(e)
	await jogo.get_tree().process_frame
	await jogo.get_tree().process_frame


func _mexer(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos * jogo.get_window().content_scale_factor
	e.global_position = e.position
	Input.parse_input_event(e)
	await jogo.get_tree().process_frame
	await jogo.get_tree().process_frame


func _clique(pos: Vector2, botao: int, duplo: bool = false, shift: bool = false) -> void:
	await _mexer(pos)
	await _botao(pos, botao, true, duplo, shift)
	await _botao(pos, botao, false, false, shift)


func _arrasto(de: Vector2, ate: Vector2, botao: int) -> void:
	await _mexer(de)
	await _botao(de, botao, true)
	await _mexer(de.lerp(ate, 0.5))
	await _mexer(ate)
	await _botao(ate, botao, false)


func _tecla(codigo: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	await jogo.get_tree().process_frame
	var e2 := InputEventKey.new()
	e2.keycode = codigo
	e2.physical_keycode = codigo
	e2.pressed = false
	Input.parse_input_event(e2)
	await jogo.get_tree().process_frame


func _ver(nome: String, certo: bool, extra: String = "") -> void:
	print("  ", "certo " if certo else "ERRADO", " · ", nome, " ", extra)


func _rato() -> void:
	jogo.cen_i = 0
	jogo.dif_i = 1
	jogo.comecar_batalha()
	var c := jogo.campo
	var b := c.b
	await _espera(1.0)
	var u := b.unidades[0]
	var pu := c.mundo_para_ecra(u.x, u.y)
	await _clique(pu, MOUSE_BUTTON_LEFT)
	_ver("clique escolhe a unidade", c.sel == [0], str(c.sel))
	var destino := pu + Vector2(40, -180)
	await _clique(destino, MOUSE_BUTTON_RIGHT)
	var w := c.ecra_para_mundo(destino)
	_ver("clique direito manda marchar", u.ordem != null and u.ordem.tipo == Ordem.MOVER and Vector2(u.ordem.x, u.ordem.y).distance_to(w) < 3.0,
		"" if u.ordem == null else "%s para %s" % [Vector2(u.ordem.x, u.ordem.y), w])
	# o painel da unidade pode tapar o canto: põe a unidade no meio do ecrã
	c._centro_alvo = c._p(u.x, u.y)
	c.centro = c._centro_alvo
	await _espera(0.2)
	pu = c.mundo_para_ecra(u.x, u.y)
	await _clique(pu, MOUSE_BUTTON_LEFT, true)
	_ver("duplo clique escolhe as do mesmo tipo", c.sel.size() == 3, str(c.sel))
	# afastar para caberem todas no ecrã, e escolher com um retângulo
	c.zoom = c.zoom_min
	c._ajustar_ecra()
	c._centro_alvo = Vector2(b.larg / 2.0, b.alt * Chao.KY / 2.0)
	c.centro = c._centro_alvo
	await _espera(0.4)
	var jan := c.get_viewport_rect().size
	var topo := c.mundo_para_ecra(0.0, b.alt * 0.55).y
	await _arrasto(Vector2(20, topo), Vector2(jan.x - 20.0, c.mundo_para_ecra(0.0, b.alt).y - 20.0), MOUSE_BUTTON_LEFT)
	var falta := ""
	for x in b.unidades:
		if x.lado == 0 and not c.sel.has(x.id):
			falta += " %s em %s (ecrã %s)" % [x.nome, Vector2(x.x, x.y), c.mundo_para_ecra(x.x, x.y)]
	_ver("arrastar escolhe todas", c.sel.size() == 9, str(c.sel.size()) + falta + " caixa de y=%d a y=%d" % [topo, c.mundo_para_ecra(0.0, b.alt).y - 60.0])
	await _foto("rato_1_todas")
	var a0 := Vector2(jan.x / 2.0, topo - 60.0)
	await _mexer(a0)
	await _botao(a0, MOUSE_BUTTON_RIGHT, true)
	await _mexer(a0 + Vector2(60, -10))
	await _mexer(a0 + Vector2(160, -20))
	await _espera(0.3)
	await _foto("rato_2_previa")
	await _botao(a0 + Vector2(160, -20), MOUSE_BUTTON_RIGHT, false)
	var com_frente := 0
	for x in b.unidades:
		if x.lado == 0 and x.ordem != null and x.ordem.tem_frente:
			com_frente += 1
	_ver("arrastar com o direito alinha e vira", com_frente == 9, "%d com frente, frente %.2f" % [com_frente, b.unidades[1].ordem.frente if b.unidades[1].ordem != null else 9.0])
	await _tecla(KEY_ESCAPE)
	_ver("Esc larga a escolha", c.sel.is_empty())
	await _clique(c.mundo_para_ecra(b.unidades[1].x, b.unidades[1].y), MOUSE_BUTTON_LEFT)
	await _tecla(KEY_C)
	_ver("C põe em quadrado", b.unidades[1].formacao == Unidade.QUADRADO, str(b.unidades[1].formacao))
	await _tecla(KEY_X)
	_ver("X põe em parede", b.unidades[1].formacao == Unidade.PAREDE and b.unidades[1].parede)
	await _tecla(KEY_Q)
	_ver("Q põe na defensiva", b.unidades[1].postura == Unidade.DEFENSIVA)
	await _tecla(KEY_Q)
	_ver("Q outra vez volta ao normal", b.unidades[1].postura == Unidade.NORMAL)
	await _tecla(KEY_Z)
	# atacar um inimigo: é preciso vê-lo no ecrã
	var ini := b.unidades[11]
	c._centro_alvo = c._p(ini.x, ini.y)
	c.centro = c._centro_alvo
	await _espera(0.3)
	await _clique(c.mundo_para_ecra(ini.x, ini.y), MOUSE_BUTTON_RIGHT)
	var o := b.unidades[1].ordem
	_ver("clique direito num inimigo manda atacar", o != null and o.tipo == Ordem.ATACAR and o.alvo == 11, "" if o == null else "tipo %d alvo %d" % [o.tipo, o.alvo])
	await _clique(c.mundo_para_ecra(ini.x, ini.y), MOUSE_BUTTON_LEFT)
	_ver("clique num inimigo mostra quem é", c.inspecionada == 11 and c.sel.is_empty(), str(c.inspecionada))
	await _foto("rato_3_inimigo")
	var z := c.zoom
	var e := InputEventMouseButton.new()
	e.position = Vector2(700, 400)
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	Input.parse_input_event(e)
	await _espera(0.2)
	_ver("a roda aproxima", c.zoom == z + 1, "%d -> %d" % [z, c.zoom])
	await _tecla(KEY_SPACE)
	_ver("Espaço começa a batalha", b.comecou and not c.pausa)
	await _tecla(KEY_SPACE)
	_ver("Espaço outra vez faz pausa", c.pausa)
	await _tecla(KEY_PLUS)
	_ver("+ põe a velocidade no dobro", is_equal_approx(c.velocidade, 2.0))
	# os botões do painel
	c.escolher(1, false)
	await _espera(0.3)
	var bt: Button = jogo.interface._bt_form[2]
	await _clique(bt.global_position + bt.size / 2.0, MOUSE_BUTTON_LEFT)
	_ver("botão Quadrado do painel", b.unidades[1].formacao == Unidade.QUADRADO, str(b.unidades[1].formacao))
	_ver("clicar no painel não larga a escolha", c.sel == [1], str(c.sel))
	await _foto("rato_4_quadrado")


func _medir() -> void:
	jogo.comecar_batalha()
	var c := jogo.campo
	c.b.ia.append(IA.new(c.b, 0, "atacar", 2))
	c.zoom = c.zoom_min
	c._ajustar_ecra()
	c._centro_alvo = Vector2(c.b.larg / 2.0, c.b.alt * Chao.KY / 2.0)
	c.alternar_pausa()
	for k in 8:
		await _espera(5.0)
		print("t=%3d s · regras %.2f ms · bonecos %.2f ms · desenho %.2f ms · %d desenhados · %d imagens/s" % [
			roundi(c.b.tempo), c.custo_regras, c.custo_bonecos, c.custo_desenho, c.n_desenhados, Engine.get_frames_per_second()])


func _anim() -> void:
	jogo.cen_i = 0
	jogo.comecar_batalha()
	var c := jogo.campo
	var b := c.b
	b.ia.append(IA.new(b, 0, "atacar", 2))
	jogo.interface._hud.visible = false
	c.alternar_pausa()
	c.zoom = 4
	c._ajustar_ecra()
	for k in 4:
		c.centrar_em(b.unidades[6])
		c.centro = c._centro_alvo
		await _espera(0.35)
		await _foto("anim_cav_%d" % k)
	c.zoom = 3
	c._ajustar_ecra()
	c.velocidade = 2.0
	# espera até os arqueiros começarem a disparar
	var limite := 0
	while b.salvas.is_empty() and limite < 300:
		await _espera(0.1)
		limite += 1
	c.velocidade = 0.5
	for k in 3:
		var v: Dictionary = b.salvas[0] if not b.salvas.is_empty() else {}
		if not v.is_empty():
			c._centro_alvo = c._p((float(v["sx"]) + float(v["ax"])) / 2.0, (float(v["sy"]) + float(v["ay"])) / 2.0)
			c.centro = c._centro_alvo
		await _espera(0.5)
		await _foto("anim_flechas_%d" % k)


## Fotos seguidas de um corpo a corpo, para ver golpes, quedas e quem está atrás.
func _corpo() -> void:
	jogo.cen_i = 0
	jogo.comecar_batalha()
	var c := jogo.campo
	var b := c.b
	b.ia.append(IA.new(b, 0, "atacar", 2))
	jogo.interface._hud.visible = false
	c.alternar_pausa()
	c.velocidade = 3.0
	var limite := 0
	var alvo: Unidade = null
	while alvo == null and limite < 900:
		await _espera(0.1)
		limite += 1
		for un in b.unidades:
			if un.em_combate and not un.tipo.alcance > 0.0:
				alvo = un
				break
	c.velocidade = 0.6
	c.zoom = 4
	c._ajustar_ecra()
	await _espera(2.0)
	for k in 6:
		c._centro_alvo = c._p(alvo.x, alvo.y)
		c.centro = c._centro_alvo
		await _espera(0.25)
		await _foto("corpo_%d" % k)
	c.zoom = 2
	c._ajustar_ecra()
	await _espera(0.3)
	await _foto("corpo_largo")


## Passeio pelo mundo, com tudo descoberto.
func _pronto() -> void:
	await _espera(0.3)
	while jogo.mapa.a_cozer():
		await _espera(0.1)
	await _espera(0.35)


func _ir(x: float, y: float, z: int) -> void:
	var mp := jogo.mapa
	mp.ver_mundo(false)
	mp.zoom = z
	mp._ajustar_ecra()
	mp.centro = mp._p(x, y)
	mp._centro_alvo = mp.centro
	await _pronto()


func _mundo() -> void:
	Input.warp_mouse(Vector2(1300, 380))
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	var ui := jogo.interface.painel_mapa
	mp.pausa = true
	await _pronto()
	await _foto("a_inicio")
	mp.ver_mundo(true)
	await _espera(0.4)
	await _foto("a_mundo")
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	for h in m.hostes:
		h.a_vista = true
	mp._tex_exp = []
	await _espera(0.4)
	await _foto("a_mundo_aberto")
	mp.ver_mundo(false)
	ui.tudo.visible = false
	for c: Array in [["b_serenna", "Serenna", 0, -330, 14.0, 2], ["b_caveira", "Porto Fortuna", 0, -330, 18.7, 2], ["b_fiorino", "Porto Fiorino", 0, -150, 14.0, 2], ["b_enseada", "Enseada do Enforcado", 0, -150, 22.0, 2], ["b_korvath", "Korvath", 100, 0, 18.0, 1],
			["b_skjold", "Skjoldheim", 0, -300, 12.0, 1], ["b_helara", "Helara", 0, -200, 12.0, 1], ["b_nefaris", "Nefaris", -200, 0, 12.0, 1], ["b_shenhai", "Shenhai", 0, 0, 12.0, 1], ["b_aldermar", "Torre de Aldermar", 0, 0, 12.0, 1], ["b_portao", "Portão de Cinza", 0, 300, 12.0, 1], ["b_medjara", "Medjara", -200, 300, 12.0, 1]]:
		var p: Dictionary = m.pov[m.pov_de(c[1])]
		m.hora = c[4]
		await _ir(float(p["x"]) + c[2], float(p["y"]) + c[3], c[5])
		await _foto(c[0])
	m.hora = 14.0
	for ps: Array in [["c_ponte", 7, 2], ["c_costa", Vector2(2300, 9800), 1], ["c_atois", Vector2(8300, 9900), 1], ["c_fiordes", Vector2(2400, 2300), 1]]:
		var q: Vector2 = ps[1] if ps[1] is Vector2 else Vector2(Geografia.PONTES[ps[1]]["x"], Geografia.PONTES[ps[1]]["y"])
		await _ir(q.x, q.y, ps[2])
		await _foto(ps[0])
	ui.tudo.visible = true
	# navios no mar e o tempo que faz
	var eu := m.jogador()
	for h2 in m.hostes:
		if h2.classe == "mercante" or h2.classe == "frota":
			h2.a_andar = true
			await _ir(h2.x, h2.y, 2)
			await _foto("d_navios_%s" % h2.classe)
			break
	eu.em_pov = m.pov_de("Porto Fiorino")
	eu.ouro = 1500
	jogo.interface.painel_mapa.cidade.abrir(eu.em_pov)
	for ab: String in ["gente", "mercado", "porto", "trabalhos", "senhor"]:
		jogo.interface.painel_mapa.cidade._aba = ab
		jogo.interface.painel_mapa.cidade.refazer()
		await _espera(0.3)
		await _foto("e_" + ab)
	jogo.interface.painel_mapa.cidade.fechar()


func _mar() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	jogo.mapa.pausa = true
	var eu := m.jogador()
	eu.navios = [Navios.novo("gale", m.rng), Navios.novo("nau", m.rng), Navios.novo("barca", m.rng), Navios.novo("brulote", m.rng)]
	eu.unidades.append({"tipo": "besteiros", "nome": "x", "homens": 60, "max": 60})
	eu.unidades.append({"tipo": "corsarios", "nome": "x", "homens": 80, "max": 80})
	eu.unidades.append({"tipo": "pesada", "nome": "x", "homens": 80, "max": 84})
	eu.x = 8700.0
	eu.y = 9650.0
	eu.no_mar = true
	var eles := m.nova_hoste(8, "A Maré Negra", eu.x + 10.0, eu.y, [["corsarios", 0, 150], ["besteiros", 0, 50]])
	eles.classe = "frota"
	eles.no_mar = true
	for t: String in ["gale", "barca", "barca", "dracar"]:
		eles.navios.append(Navios.novo(t, m.rng))
	eu.alvo_hoste = eles.id
	eles.a_vista = true
	jogo.mapa.zoom = 2
	jogo.mapa.centro = jogo.mapa._p(eu.x, eu.y)
	jogo.mapa._centro_alvo = jogo.mapa.centro
	await _espera(1.5)
	await _foto("m_0_mapa")
	m._procurar_encontros()
	await _espera(0.6)
	await _foto("m_1_encontro")
	jogo.interface.painel_mapa._enc.visible = false
	jogo.batalha_do_mapa()
	var nv := jogo.naval
	await _espera(0.5)
	await _foto("m_2_inicio")
	nv.b.ia[0] = true
	nv.pausa = false
	nv.velocidade = 4.0
	for k in 7:
		await _espera(3.2)
		var c := Vector2.ZERO
		var q := 0
		for n in nv.b.navios:
			if n.vivo():
				c += Vector2(n.x, n.y * 0.5)
				q += 1
		if q > 0:
			nv._alvo = c / q
			nv.centro = nv._alvo
		await _espera(0.1)
		await _foto("m_3_luta_%d" % k)
	nv.velocidade = 20.0
	var esp := 0
	while not nv.b.acabou and esp < 200:
		await _espera(0.2)
		esp += 1
	await _espera(0.5)
	await _foto("m_4_fim")


## Batalhas em cada terra e com cada tempo.
## As cidades por distritos, uma a uma.
func _cidades() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	mp.pausa = true
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	mp._tex_exp = []
	jogo.interface.painel_mapa.tudo.visible = false
	for c: Array in [["serenna", "Serenna", 60, 30, 13.0, 1], ["basil", "Basilópolis", -40, 40, 13.0, 1], ["basil_noite", "Basilópolis", 0, -20, 20.5, 2], ["fortuna", "Porto Fortuna", 0, 0, 13.0, 1], ["fortuna_noite", "Porto Fortuna", 0, 0, 21.5, 2], ["skjold", "Skjoldheim", 0, 0, 12.0, 1], ["shenhai", "Shenhai", 0, 0, 12.0, 1], ["korvath", "Korvath", 0, 0, 12.0, 1], ["aldermar", "Torre de Aldermar", 0, 0, 12.0, 2], ["helara", "Helara", 0, 0, 12.0, 1], ["nefaris", "Nefaris", 0, 0, 12.0, 1], ["mirtos", "Porto Mirtos", 0, 0, 12.0, 2], ["aldeia", "Vale Fundo", 0, 0, 12.0, 2], ["enseada", "Enseada do Enforcado", 0, 0, 12.0, 2]]:
		var p: Dictionary = m.pov[m.pov_de(c[1])]
		m.hora = c[4]
		await _ir(float(p["x"]) + c[2], float(p["y"]) + c[3], c[5])
		await _foto("c_" + String(c[0]))
	m.hora = 12.0
	for d: Array in [["deserto", 11900, 11300], ["neve", 5200, 2500], ["cinza", 6000, 5300], ["estepe", 14800, 6000], ["jardim", 13300, 2300], ["canal", 10380, 7000]]:
		await _ir(d[1], d[2], 2 if d[0] != "canal" else 1)
		await _foto("e_" + String(d[0]))


## Distritos, zonas de comércio, cerco, assalto e ponte.
func _novo() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	var eu := m.jogador()
	mp.pausa = true
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	mp._tex_exp = []
	eu.ouro = 3000
	m.hora = 12.0
	var pm := jogo.interface.painel_mapa
	var c := pm.cidade
	for q: Array in [["basil", "Basilópolis", "cidade"], ["fortuna", "Porto Fortuna", "cidade"], ["mirtos", "Porto Mirtos", "gente"], ["zona", "Serenna", "mercado"], ["dipl", "Serenna", "senhor"]]:
		var i := m.pov_de(q[1])
		eu.x = m.porta(i).x
		eu.y = m.porta(i).y
		eu.em_pov = i
		mp.centrar_na_hoste()
		mp.centro = mp._centro_alvo
		await _espera(2.0)
		c.abrir(i)
		c._aba = q[2]
		c.refazer()
		await _espera(0.6)
		await _foto("n_" + String(q[0]))
		c.fechar()
	mp.ver_mundo(true)
	await _espera(0.5)
	await _foto("n_mundo")
	mp.ver_mundo(false)
	eu.unidades = [{"tipo": "general", "nome": "Tu e os companheiros", "homens": 11, "max": 11}]
	for t: String in ["pesada", "lanceiros", "pesada", "lanceiros", "arqueiros", "arqueiros", "levas"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
	var k := m.pov_de("Porto Mirtos")
	eu.x = m.porta(k).x
	eu.y = m.porta(k).y
	eu.em_pov = k
	Cidades.comecar_cerco(m, k)
	m.cerco["ariete"] = 1
	m.cerco["escadas"] = 1
	m.cerco["trabuco"] = 2
	m.cerco["muralha"] = 45.0
	mp.centrar_na_hoste()
	mp.centro = mp._centro_alvo
	await _espera(1.5)
	c.abrir(k)
	await _espera(0.5)
	await _foto("n_cerco")
	c.fechar()
	Cidades.assaltar(m)
	jogo.batalha_do_mapa()
	jogo.campo.comecar()
	await _espera(2.0)
	await _foto("n_assalto")
	jogo.campo.velocidade = 4.0
	await _espera(9.0)
	await _foto("n_assalto2")
	m.encontro = {}
	m.guarnicao = {}
	m.cerco = {}
	jogo.ir_para_mapa()


func _terras() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	jogo.mapa.pausa = true
	var eu := m.jogador()
	eu.unidades = [{"tipo": "general", "nome": "Tu e os companheiros", "homens": 11, "max": 11}]
	for t: String in ["falange", "machados", "retentores", "corsarios", "besteiros", "arqcav", "carros"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
	for c: Array in [["neve", "Skjoldheim", 2, "nevao"], ["cinza", "Korvath", 1, "cinza"], ["areia", "Nefaris", 4, "areia"], ["jardim", "Shenhai", 5, "chuva"], ["erva", "Torre de Aldermar", 9, "trovoada"], ["seca", "Helara", 3, "nevoeiro"], ["garganta", "Portas de Helara", 3, "limpo"], ["ponte", "Ponte dos Reis", 7, "limpo"]]:
		var q := Vector2.ZERO
		for ps: Dictionary in Mundo.PASSOS:
			if ps["nome"] == c[1]:
				q = Vector2(ps["x"], ps["y"])
		if q == Vector2.ZERO:
			q = m.porta(m.pov_de(c[1])) + Vector2(0, 60)
		var eles: Hoste = null
		for h in m.hostes:
			if h.lado == int(c[2]) and h.classe in ["hoste", "salteadores"]:
				eles = h
		eles.x = q.x
		eles.y = q.y
		eu.x = q.x
		eu.y = q.y
		m.encontro = {"a": eu.id, "b": eles.id, "quem": 1, "mar": false}
		var cen := Cenarios.de_encontro(m, eu, eles, 1, 7)
		cen["ceu"] = c[3]
		jogo._mostrar_mapa(false)
		jogo.estado = "batalha"
		jogo.campo.preparar(cen, {"dificuldade": 1, "semente": 7}, false)
		jogo.interface.mostrar_batalha(true)
		jogo.campo.comecar()
		await _espera(4.0)
		await _foto("t_" + String(c[0]))
	m.encontro = {}


func _acampamento() -> void:
	jogo.comecar_batalha()
	var c := jogo.campo
	jogo.interface._hud.visible = false
	c.zoom = 3
	c._ajustar_ecra()
	c._centro_alvo = c._p(c.b.larg * 0.5, c.b.alt + 60.0)
	c.centro = c._centro_alvo
	await _espera(1.5)
	await _foto("acampamento_nosso")
	c._centro_alvo = c._p(c.b.larg * 0.5, -60.0)
	c.centro = c._centro_alvo
	await _espera(1.5)
	await _foto("acampamento_deles")
	c.zoom = 2
	c._ajustar_ecra()
	var f: Dictionary = c.b.terreno.florestas[0]
	c._centro_alvo = c._p(f["x"], f["y"])
	c.centro = c._centro_alvo
	await _espera(1.0)
	await _foto("mata")


## Todas as janelas novas, com uma campanha a meio.
func _janelas() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	var eu := m.jogador()
	mp.pausa = true
	await _espera(1.5)
	mp.centrar_na_hoste()
	await _foto("j_mapa")
	eu.ouro = 4000
	for id: String in ["Porto Mirtos", "Skjoldheim", "Torre de Aldermar"]:
		Cidades.tomar(m, m.pov_de(id))
	for q: String in ["serra", "estufas", "arquitetos", "escrita", "leis", "conselho"]:
		if Saber.NOS.has(q) and q not in m.sabidos:
			m.sabidos.append(q)
	m.estudo["tec"] = "torres" if Saber.pode(m, "torres") else ""
	var ids := m.herois.keys()
	for k in ids.size():
		m.herois[ids[k]]["n"] = 1 + k % 6
	Herois.mandar(m, ids[2], m.pov_de("Skjoldheim"))
	m.livro.append("sopa")
	var pm := jogo.interface.painel_mapa
	for a: String in ["companhia", "terras", "saber", "leis", "reinos"]:
		pm.reino.abrir(a)
		await _espera(0.6)
		await _foto("j_" + a)
	pm.reino._arvore = "gov"
	pm.reino.abrir("saber")
	await _espera(0.6)
	await _foto("j_saber_gov")
	pm.reino.fechar()
	for q2: Array in [["Skjoldheim", 0.0, 3], ["Porto Mirtos", 0.0, -1], ["Torre de Aldermar", 24.0 * 40.0, 5]]:
		m.hora = 20.0 + float(q2[1])
		var i := m.pov_de(q2[0])
		var v: Dictionary = m.pov[i]["vida"]
		v["fogo"] = 2
		var tipos := ["casas", "serracao", "casas", "cacadores", "cozinha", "casas", "cura", "taberna", "armazem", "altar", "casas", "oficina"]
		var ls: Array = v["lotes"]
		for k2 in mini(ls.size(), tipos.size() + 4):
			if k2 < tipos.size() and ls[k2]["t"] == "":
				ls[k2] = {"t": tipos[k2], "n": 1 + k2 % 3, "g": 0}
		v["gente"] = 180
		Vida.distribuir(m, i)
		v["caso"] = Vida.CASOS.keys()[0] if int(q2[2]) == 5 else ""
		pm.cidade.abrir(i, true)
		pm.cidade.vida.escolhido = ls.size() - 1 if int(q2[2]) == 5 else int(q2[2])
		pm.cidade.refazer()
		await _espera(1.2)
		await _foto("j_vida_" + String(q2[0]).left(4))
	pm.cidade._aba = "governo"
	pm.cidade.refazer()
	await _espera(0.5)
	await _foto("j_governo")
	pm.cidade._aba = "cidade"
	pm.cidade.refazer()
	await _espera(0.5)
	await _foto("j_distritos")
	for q3: Array in [["Serenna", "eleicoes"], ["Porto Fortuna", "corso"], ["Basilópolis", "gente"], ["Basilópolis", "mercado"]]:
		pm.cidade.abrir(m.pov_de(q3[0]))
		pm.cidade._aba = q3[1]
		pm.cidade.refazer()
		await _espera(0.5)
		await _foto("j_" + String(q3[1]))
	pm.cidade.fechar()


## Um assalto com tudo, em cidades de povos diferentes.
func _assalto() -> void:
	for q: Array in [["Torre de Aldermar", 0], ["Nefaris", 1], ["Skjoldheim", 2], ["Basilópolis", 3]]:
		jogo.comecar_campanha()
		var m := jogo.mundo
		var eu := m.jogador()
		eu.ouro = 3000
		for t: String in ["pesada", "lanceiros", "pesada", "lanceiros", "arqueiros", "arqueiros", "pesada"]:
			eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
		m.hora = 12.0
		var k := m.pov_de(q[0])
		eu.x = m.porta(k).x
		eu.y = m.porta(k).y
		eu.em_pov = k
		Cidades.comecar_cerco(m, k)
		for w: String in ["ariete", "escadas", "torre"]:
			m.cerco[w] = 1
		m.cerco["trabuco"] = 2
		m.cerco["muralha"] = 60.0
		m.encontro = {}
		Cidades.assaltar(m)
		jogo.batalha_do_mapa()
		var c := jogo.campo
		c.b.ia[0] = IA.new(c.b, 0, "atacar", 1)
		c.comecar()
		for passo: Array in [[2.0, 1.0, "a"], [2.6, 4.0, "b"], [3.0, 4.0, "c"], [5.0, 4.0, "d"]]:
			c.velocidade = passo[1]
			await _espera(passo[0])
			c.velocidade = 1.0
			c.centro = c._p(900.0, 470.0)
			c._centro_alvo = c.centro
			await _espera(0.2)
			await _foto("as_%d%s" % [q[1], passo[2]])
			if q[1] > 1 and passo[2] == "b":
				break
		m.encontro = {}
		m.guarnicao = {}
		m.cerco = {}
		jogo.ir_para_mapa()


## Inverno, erupção, terramoto e maravilhas no mapa.
func _clima() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	mp.pausa = true
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	mp._tex_exp = []
	var sem := []
	for i in m.pov.size():
		if m.pov[i]["tipo"] == "cidade":
			m.pov[i]["marav"] = 1
			if Planta.sitio_da_maravilha(i, Vector2(m.pov[i]["x"], m.pov[i]["y"])) == Vector2.INF:
				sem.append(m.pov[i]["nome"])
	print("sem sítio para a maravilha: ", sem)
	m.hora = 12.0
	for q: Array in [["mar_ald", "Torre de Aldermar", 0.0], ["mar_nef", "Nefaris", 0.0], ["mar_bas", "Basilópolis", 0.0], ["mar_ser", "Serenna", 0.0], ["inverno_ald", "Torre de Aldermar", 24.0 * 42.0], ["inverno_vale", "Vale Fundo", 24.0 * 42.0]]:
		m.hora = 12.0 + float(q[2])
		var p := m.pov[m.pov_de(q[1])]
		mp._neve = Vida.inverno(m)
		mp._centro_alvo = mp._p(p["x"], p["y"])
		mp.centro = mp._centro_alvo
		await _espera(5.0 if float(q[2]) > 0.0 else 2.0)
		await _foto("c_" + String(q[0]))
	for sm: String in ["Torre de Aldermar", "Porto Fortuna", "Nefaris"]:
		var pp := m.pov[m.pov_de(sm)]
		var st := Planta.sitio_da_maravilha(m.pov_de(sm), Vector2(pp["x"], pp["y"]))
		m.hora = 12.0
		mp._centro_alvo = mp._p(st.x, st.y) - Vector2(0, 40)
		mp.centro = mp._centro_alvo
		await _espera(2.5)
		await _foto("c_sitio_" + sm.left(5))
	m.hora = 24.0 * 5 + 13.0
	mp._neve = 0.0
	for e: Array in [["c_brasa_calmo", 0.0], ["c_brasa", 1.0]]:
		m.vulcao = {"prox": m.hora + 9000.0, "ate": m.hora + (70.0 if float(e[1]) > 0.0 else -1.0)}
		mp._lava = e[1]
		mp._centro_alvo = mp._p(6540.0, 4150.0)
		mp.centro = mp._centro_alvo
		await _espera(4.0)
		await _foto(e[0])


## Deixa a campanha andar depressa com terra na mão, a abrir janelas pelo caminho, para apanhar erros.
func _correr() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var eu := m.jogador()
	eu.ouro = 60000
	for t: String in ["pesada", "lanceiros", "arqueiros"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
	for id: String in ["Porto Mirtos", "Skjoldheim", "Torre de Aldermar"]:
		Cidades.tomar(m, m.pov_de(id))
	var pm := jogo.interface.painel_mapa
	jogo.mapa.velocidade = 8.0
	jogo.mapa.pausa = false
	var pior := 0.0
	for volta in 26:
		for _q in 8:
			await jogo.get_tree().process_frame
			pior = maxf(pior, jogo.get_process_delta_time())
			for _k in 40:
				if m.encontro.is_empty():
					m.passo(0.25)
		for _c in 12:
			if not m.cena.is_empty():
				var ops: Array = Estrada.cena(m)["op"]
				(ops[m.rng.randi() % ops.size()]["faz"] as Callable).call()
		if volta % 3 == 0 and Acampamento.pode(m):
			Acampamento.montar(m)
		if not m.encontro.is_empty():
			pm._enc.visible = false
			m.resolver_sem_batalha()
		for a: String in Saber.ARVORES:
			if String(m.estudo.get(a, "")) == "":
				for id2: String in Saber.NOS:
					if Saber.NOS[id2]["a"] == a and Saber.pode(m, id2):
						Saber.estudar(m, id2)
						break
		pm.reino.abrir(["companhia", "terras", "saber", "leis", "reinos"][volta % 5])
		await _espera(0.1)
		pm.reino.fechar()
		var ms := Cidades.minhas(m)
		if not ms.is_empty():
			var i: int = ms[volta % ms.size()]
			pm.cidade.abrir(i, true)
			for ab: String in ["cidade", "governo", "vida"]:
				pm.cidade._aba = ab
				pm.cidade.refazer()
				await jogo.get_tree().process_frame
			if Vida.tem(m, i):
				if m.pov[i]["vida"]["caso"] != "":
					Vida.escolher(m, i, 0)
				Vida.distribuir(m, i)
			pm.cidade.fechar()
		jogo.mapa.pausa = false
		if m.jogador() == null:
			break
		if volta in [8, 25]:
			await _espera(0.4)
			await _foto("r_%d" % volta)
	print("dia ", m.dia(), " · terras ", Cidades.minhas(m).size(), " · sabidos ", m.sabidos.size(), " · pior quadro ", pior)


## As novidades: história, família, espiões, glória, defesa com óleo e a caça ao dragão.
func _novidades() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var mp := jogo.mapa
	var pm := jogo.interface.painel_mapa
	var eu := m.jogador()
	mp.pausa = true
	await _espera(1.0)
	await _foto("v_guia")
	eu.ouro = 6000
	for t: String in ["pesada", "lanceiros", "pesada", "lanceiros", "arqueiros", "arqueiros", "arqueiros"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
	Cidades.tomar(m, m.pov_de("Torre de Aldermar"))
	m.herois["brites"]["mis"] = {"p": 2, "h": -1}
	m.herois["tome"]["mis"] = {"p": 0, "h": -1}
	pm.reino._heroi = "brites"
	pm.reino.abrir("companhia")
	await _espera(0.6)
	await _foto("v_historia")
	m.relacao[3] = 60.0
	m.familia["par"] = {"nome": "Beatriz", "r": 6, "desde": 0.0}
	m.familia["filhos"] = [{"nome": "Inês", "nasc": m.hora - 24.0 * 40.0, "mestre": "espada", "feito": true}, {"nome": "Lopo", "nasc": m.hora - 24.0 * 16.0, "mestre": "", "feito": false}, {"nome": "Violante", "nasc": m.hora - 24.0 * 38.0, "mestre": "mar", "feito": true}]
	m.familia["herdeiro"] = 0
	m.familia["feridas"] = 1
	m.explorado.fill(255)
	mp._tex_exp = []
	for a: String in ["familia", "espias", "cronica"]:
		pm.reino.abrir(a)
		await _espera(0.6)
		await _foto("v_" + a)
	m.familia["par"] = {}
	pm.reino.abrir("familia")
	await _espera(0.5)
	await _foto("v_casar")
	pm.reino.fechar()
	# o dragão no mapa
	m._fixa.fill(255)
	m._ver(0.0)
	m.hora = 12.0
	m.dragao = {"fase": "voa", "x": 5200.0, "y": 5600.0, "alvo": m.pov_de("Vale Fundo"), "vida": 100.0, "prox": 99999.0, "hoste": -1, "fogo": -99.0}
	mp._centro_alvo = mp._p(5100.0, 5600.0)
	mp.centro = mp._centro_alvo
	await _espera(3.0)
	await _foto("v_dragao_mapa")
	pm._grande({"tipo": "dragao", "ic": "dragon-head", "lado": 1, "texto": m.L("O dragão de Vharn acordou! Nem todos os ossos eram dele. O covil fica nos Ossos de Vharn.")})
	await _espera(0.6)
	await _foto("v_acordou")
	jogo.interface.raiz.get_child(jogo.interface.raiz.get_child_count() - 1).queue_free()
	# a caça
	Dragao._guardas(m)
	var cov := m.hoste(int(m.dragao["hoste"]))
	eu.em_pov = -1
	eu.x = cov.x
	eu.y = cov.y + 30.0
	m.encontro = {"a": eu.id, "b": cov.id, "quem": 0, "mar": false}
	jogo.batalha_do_mapa()
	var c := jogo.campo
	c.b.ia[0] = IA.new(c.b, 0, "atacar", 1)
	c.comecar()
	var tirou := {}
	for _k in 900:
		await jogo.get_tree().process_frame
		c.velocidade = 3.0
		var fs := String(c.b.fera["fase"])
		c._centro_alvo = c._p(c.b.fera["x"], float(c.b.fera["y"]) - 30.0)
		c.centro = c._centro_alvo
		if not tirou.has(fs) and (fs != "pousada" or float(c.b.fera["t"]) > 3.0) and (fs != "cospe" or float(c.b.fera["t"]) > 0.7) and (fs != "ronda" or c.b.tempo > 5.0) and (fs != "morta" or float(c.b.fera["z"]) < 4.0):
			tirou[fs] = true
			await _foto("v_luta_" + fs)
		if tirou.has("morta"):
			break
	m.encontro = {}
	jogo.ir_para_mapa()
	# defender a muralha
	var i := m.pov_de("Torre de Aldermar")
	m.pov[i]["guarda"] = 170.0
	eu.em_pov = i
	m.relacao[1] = -90.0
	var h := m.nova_hoste(1, "Hoste de Korvath", m.porta(i).x, m.porta(i).y, [["general", 0, 18], ["pesada", 0, 150], ["lanceiros", 0, 150], ["arqueiros", 0, 100], ["lanceiros", 1, 80]])
	h.ia_alvo = i
	pm.cidade.abrir(i, true)
	m.pov[i]["cerco"] = 5.0
	pm.cidade._aba = "governo"
	pm.cidade.refazer()
	await _espera(0.5)
	await _foto("v_cercada")
	pm.cidade.fechar()
	Cidades.defender(m, i, h)
	await _espera(0.6)
	await _foto("v_encontro")
	pm._enc.visible = false
	jogo.batalha_do_mapa()
	c.comecar()
	await _espera(1.5)
	c.centro = c._p(900.0, 500.0)
	c._centro_alvo = c.centro
	await _espera(0.3)
	await _foto("v_defesa_a")
	var deu := false
	for _k2 in 700:
		await jogo.get_tree().process_frame
		c.velocidade = 3.0
		var mc := Maquinas.melhor_caldeirao(c.b)
		if mc >= 0 and Maquinas.debaixo(c.b, mc) > 40:
			c.velocidade = 1.0
			await _foto("v_defesa_b")
			c.verter_oleo(mc)
			await _espera(0.35)
			await _foto("v_defesa_oleo")
			deu = true
			break
	print("óleo vertido: ", deu)
	c.velocidade = 4.0
	await _espera(5.0)
	c.velocidade = 1.0
	await _foto("v_defesa_c")
	m.gloria["ganhou"] = "conquista"
	jogo.ir_para_mapa()
	m.encontro = {}
	pm._grande({"tipo": "vitoria", "ic": "castle", "texto": m.L("Ganhaste a campanha: %s!") % m.L("Conquistador")})
	await _espera(0.6)
	await _foto("v_vitoria")


## A versão 0.8: boas-vindas, objetivos, comércio, crónica, cartas, confiança, passagens, fronteiras e poderes.
func _livro() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var m := jogo.mundo
	var eu := m.jogador()
	var pm := jogo.interface.painel_mapa
	mp.pausa = true
	await _espera(1.0)
	pm.boas_vindas()
	await _espera(0.5)
	await _foto("l_boasvindas")
	for c in jogo.interface.raiz.get_children():
		if c is Control and c.get_index() == jogo.interface.raiz.get_child_count() - 1:
			c.queue_free()
	await _espera(0.6)
	await _foto("l_inicio")
	eu.ouro = 3000
	eu.unidades.append({"tipo": "lanceiros", "nome": "Lanceiros", "homens": 90, "max": 96})
	eu.unidades.append({"tipo": "arqueiros", "nome": "Arqueiros", "homens": 60, "max": 64})
	eu.unidades.append({"tipo": "cavalaria", "nome": "Cavalaria", "homens": 38, "max": 40})
	var vf := m.pov_de("Vale Fundo")
	eu.x = m.porta(vf).x
	eu.y = m.porta(vf).y
	eu.em_pov = vf
	pm.cidade.abrir(vf)
	pm.cidade._aba = "trabalhos"
	pm.cidade.refazer()
	await _espera(0.5)
	await _foto("l_trabalho1")
	m.gloria["sem_guia"] = true
	for nome: String in ["Atalaia de Ribamar", "Torre de Aldermar"]:
		pm.cidade.abrir(m.pov_de(nome))
		pm.cidade._aba = "trabalhos"
		pm.cidade.refazer()
		await _espera(0.5)
		await _foto("l_trabalhos_" + nome.left(3))
	pm.cidade.abrir(m.pov_de("Atalaia de Ribamar"))
	pm.cidade._aba = "porto"
	pm.cidade.refazer()
	await _espera(0.5)
	await _foto("l_porto")
	pm.cidade.fechar()
	var t := Trabalhos.lista(m, m.pov_de("Atalaia de Ribamar"))
	m.aceitar(t[-1])
	m.promessas.append({"t": "convite", "r": 6, "i": m.pov_de("Guarda do Vale"), "ate": 9})
	for id: String in m.herois:
		m.herois[id]["leal"] = 76.0
	m.herois["brites"]["leal"] = 95.0
	m.herois["gil"]["leal"] = 40.0
	for x in range(0, Mundo.NX):
		for y in range(0, Mundo.NY):
			if x < 260 and y > 120:
				m.explorado[y * Mundo.NX + x] = 255
	m.cartas.append({"r": 6, "tipo": "socorro", "dia": 1, "ate": 12, "aberta": false, "e": 1, "o": 600, "i": -1})
	m.cartas.append({"r": 7, "tipo": "segredo", "dia": 1, "ate": 12, "aberta": false, "e": 3, "o": 300, "i": -1})
	await _espera(1.6)
	await _foto("l_objetivos")
	mp._tex_exp = []
	var fr := Vector2(3300, 9900)
	for k in 400:
		var q := Vector2(2600 + k * 14.0, 9300)
		if Fronteiras.dono_em(m, q.x, q.y) >= 0 and Fronteiras.dono_em(m, q.x + 40, q.y) >= 0 and Fronteiras.dono_em(m, q.x, q.y) != Fronteiras.dono_em(m, q.x + 40, q.y):
			fr = q
	mp.seguir = false
	mp.centro = mp._p(fr.x, fr.y)
	mp._centro_alvo = mp.centro
	eu.x = fr.x + 60.0
	eu.y = fr.y
	await _espera(1.8)
	await _foto("l_fronteira")
	mp.ver_mundo(true)
	await _espera(1.0)
	await _foto("l_mundo")
	mp.ver_mundo(false)
	pm.cartas.mostrar(m.cartas[0])
	await _espera(0.5)
	await _foto("l_carta1")
	m.cartas[0]["aberta"] = true
	pm.cartas.mostrar(m.cartas[0])
	await _espera(0.5)
	await _foto("l_carta2")
	pm.cartas.fechar()
	Cronica.nota(m, "vitoria", "A batalha de %s", Cronica.VIT[0], ["Ribeira"], [180, 210])
	m.cronica[-1]["contra"] = "Lobos do Caminho"
	Cronica.nota(m, "casamento", "Um casamento", "Casaste com Beatriz, de Aldermar! Houve festa três dias.")
	Cronica.nota(m, "dragao", "O dragão", "O dragão de Vharn acordou! Nem todos os ossos eram dele. O covil fica nos Ossos de Vharn.")
	for a: String in ["companhia", "comercio", "cronica"]:
		pm.reino.abrir(a)
		await _espera(0.6)
		await _foto("l_" + a)
	pm.reino._folha = 0
	pm.reino.refazer()
	await _espera(0.4)
	await _foto("l_capa")
	print("livro em ", Cronica.exportar(m, Tema.tx("cronica").get_image()))
	pm.reino.fechar()
	pm._ajuda.visible = true
	await _espera(0.4)
	await _foto("l_ajuda")
	pm._ajuda.visible = false
	# uma batalha com poderes e com a aula à vista
	var h := m.nova_hoste(Mundo.BANDIDOS, "Lobos do Caminho", eu.x + 30.0, eu.y, [["general", 0, 8], ["lanceiros", 0, 80], ["levas", 0, 90]])
	m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
	jogo.batalha_do_mapa()
	Opcoes.aula_feita = false
	jogo.interface._aulas.comecar()
	await _espera(1.5)
	jogo.campo.escolher(jogo.campo.b.unidades[1].id, false)
	await _espera(0.6)
	await _foto("l_batalha1")
	jogo.campo.sel.clear()
	jogo.campo.alternar_pausa()
	jogo.campo.velocidade = 4.0
	jogo.campo.ordem_atacar_perto(false)
	await _espera(5.0)
	for k2 in jogo.campo.b.poderes.size():
		if k2 < 3:
			jogo.interface.usar_poder(k2)
	jogo.campo.velocidade = 1.0
	await _espera(1.0)
	await _foto("l_batalha2")
	Opcoes.aula_feita = true


## O mundo vivo: campos, estradas com gente, encontros, o rival, o duelo e a noite à fogueira.
func _vivo() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var mp := jogo.mapa
	var pm := jogo.interface.painel_mapa
	var eu := m.jogador()
	mp.pausa = true
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	mp._tex_exp = []
	for h in m.hostes:
		h.a_vista = true
	m.hora = 34.0
	var qs := Quintas.CAMPOS
	for k in mini(5, qs.size()):
		var l := qs[(k * 23 + 3) % qs.size()]
		await _ir(l.x, l.y, 3 if k < 3 else 2)
		await _foto("w_campo_%d" % k)
	await _ir(eu.x, eu.y, 3)
	m.gloria["cao"] = "Bolota"
	eu.comboio = {"cavalos": 4, "mulas": 3, "bombardas": 1}
	var t0 := Time.get_ticks_usec()
	for _r in 50:
		var lx: Array[Dictionary] = []
		mp.gente.juntar(lx, Rect2(mp._canto.x, mp._canto.y / Mapa.KY, mp._vis_tam.x, mp._vis_tam.y / Mapa.KY).grow(70.0), 1.0)
	print("juntar a gente: %d us" % ((Time.get_ticks_usec() - t0) / 50.0))
	for id: String in Estrada.C:
		m.beira.clear()
		m.beira.append({"id": id, "x": eu.x + 170.0, "y": eu.y + 20.0, "ate": 9999.0})
		m.cena = {"id": id, "p": "ini"} if id in ["duelo", "circo", "cao", "boda"] else {}
		await _espera(0.9)
		await _foto("w_b_" + id)
	m.beira.clear()
	m.cena = {"id": "duelo", "p": "ini"}
	Estrada.desafiar(m, "cavaleiro", 15, m.L(Estrada.C["duelo"]["nome"]), 0.0)
	await _espera(0.5)
	await _foto("w_duelo_0")
	Estrada.responder(m, int(m.cena["vai"]))
	for k3 in 5:
		await _espera(0.22)
		await _foto("w_duelo_%d" % (k3 + 1))
	m.cena = {"id": "corno", "p": "ini"}
	await _espera(0.6)
	await _foto("w_corno")
	m.cena = {"id": "rival_ola", "p": "ini"}
	await _espera(1.4)
	await _foto("w_rival")
	m.cena = {}
	Rival.aparecer(m)
	m.encontro = {"a": eu.id, "b": int(m.rival["hoste"]), "quem": 1, "mar": false}
	await _espera(1.4)
	await _foto("w_rival_enc")
	m.recuar()
	pm._enc.visible = false
	m.hora = 24.0 * 3.0 + 21.0
	for id2: String in ["brites", "tome", "inacia", "gil", "ursel", "xica"]:
		if m.herois.has(id2):
			m.herois[id2]["ca"] = true
	await _espera(0.5)
	await _foto("w_noite")
	m.cena = {}
	pm.acampar()
	await _espera(0.8)
	await _foto("w_fogueira")
	m.cena = {}
	pm.brasao.abrir()
	await _espera(0.6)
	await _foto("w_brasao_0")
	pm.brasao.b = {"div": "esquartelado", "c1": 5, "c2": 6, "fig": "griffin-symbol", "c3": 8}
	pm.brasao._refazer()
	await _espera(0.5)
	await _foto("w_brasao_1")
	m.gloria["brasao"] = pm.brasao.b.duplicate()
	Figuras.vestir_companhia(pm.brasao.b)
	pm.brasao.fechar()
	Cidades.tomar(m, m.pov_de("Vale Fundo"))
	m.hora += 14.0
	await _espera(0.5)
	await _foto("w_brasao_mapa")
	pm.reino._folha = 0
	pm.reino.abrir("cronica")
	await _espera(0.5)
	await _foto("w_capa")
	pm.reino.fechar()
	for tt: String in ["lanceiros", "lanceiros", "pesada", "arqueiros", "cavalaria"]:
		eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 90, "max": 90})
	eu.unidades[0]["homens"] = 10
	Rival.aparecer(m)
	m.encontro = {"a": eu.id, "b": int(m.rival["hoste"]), "quem": 1, "mar": false}
	jogo.batalha_do_mapa()
	await _espera(1.0)
	jogo.campo.comecar()
	await _espera(14.0)
	await _foto("w_batalha")
	return
	await _espera(0.8)
	await _foto("w_fogueira")


## Imagens para mostrar o jogo: a luta de perto, com estandarte próprio, e o mundo a mexer.
func _montra() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var mp := jogo.mapa
	var eu := m.jogador()
	m.gloria["sem_guia"] = true
	m.gloria["brasao"] = {"div": "esquartelado", "c1": 5, "c2": 6, "fig": "griffin-symbol", "c3": 8}
	Figuras.vestir_companhia(m.gloria["brasao"])
	for h in m.hostes:
		h.a_vista = h.lado == 0
	m.explorado.fill(255)
	mp._tex_exp = []
	for tt: String in ["lanceiros", "lanceiros", "pesada", "pesada", "arqueiros", "cavalaria"]:
		eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": Tipos.de(tt).homens, "max": Tipos.de(tt).homens})
	m.gloria["cao"] = "Bolota"
	eu.comboio = {"cavalos": 0, "mulas": 3, "bombardas": 1}
	m.hora = 34.0
	mp.pausa = true
	m.beira.append({"id": "circo", "x": eu.x + 210.0, "y": eu.y - 60.0, "ate": 9999.0})
	await _ir(eu.x + 90.0, eu.y - 60.0, 3)
	await _espera(1.0)
	await _foto("m_mapa")
	m.beira.clear()
	var h2 := m.nova_hoste(1, "Hoste de Korvath", eu.x + 30.0, eu.y, [["general", 0, 18], ["pesada", 0, 84], ["lanceiros", 0, 96], ["lanceiros", 0, 96], ["arqueiros", 0, 64], ["pesada", 0, 84]])
	m.encontro = {"a": eu.id, "b": h2.id, "quem": 1, "mar": false}
	jogo.batalha_do_mapa()
	await _espera(1.0)
	var c := jogo.campo
	if not c.b.comecou:
		c.comecar()
	c.zoom = 3
	c._ajustar_ecra()
	for u in c.b.unidades:
		if u.lado == 0 and not u.atira and not u.e_general:
			var melhor: Unidade = null
			for e in c.b.unidades:
				if e.lado == 1 and (melhor == null or Batalha.dist(u, e) < Batalha.dist(u, melhor)):
					melhor = e
			c.b.mandar_atacar(u, melhor.id)
	c.velocidade = 4.0
	var n := 0
	for _k in 60:
		await _espera(1.0)
		var foco: Unidade = null
		for u2 in c.b.unidades:
			if u2.lado == 0 and u2.em_luta() if u2.has_method("em_luta") else (u2.lado == 0 and u2.tipo.chave == "pesada"):
				foco = u2
				break
		if foco != null:
			c.centrar_em(foco)
		if _k % 5 == 4:
			await _foto("m_luta_%02d" % n)
			n += 1
		if c.b.acabou:
			break


## A versão 0.10: veteranos, noite, torneio e lama.
func _dez() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var pm := jogo.interface.painel_mapa
	var eu := m.jogador()
	jogo.mapa.pausa = true
	m.hora = 24.0 * 5 + 12.0
	eu.unidades = eu.unidades.filter(func(u: Dictionary) -> bool: return u["tipo"] == "general")
	for tt: String in ["lanceiros", "pesada", "levas", "arqueiros", "cavalaria"]:
		eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 60, "max": 90})
	eu.ouro = 3000
	var fez := [m.L("aguentou de pé quando metade dos seus já tinha caído"), m.L("ficou com a lança firme quando vieram os cavalos"), m.L("lutou às escuras e nunca perdeu os seus de vista")]
	for k in 8:
		var v := Veteranos.nascer(m, eu.unidades[1 + k % 5], fez[k % 3])
		v["bat"] = 2 + k
		v["mata"] = 4 + k * 3
		v["suj"] = [0.1, 0.9, 0.5, 0.0, 0.8, 0.4, 1.0, 0.2][k]
		v["eq"] = {"elmo": [1, 0, 2, 0, 3, 0, 1, 0][k], "corpo": [1, 2, 0, 3, 3, 1, 0, 2][k], "arma": [1, 3, 0, 2, 3, 0, 1, 0][k], "escudo": k % 3}
	for kk: Array in [[1, "olho"], [3, "cicatriz"], [3, "cara"], [5, "orelha"], [6, "nariz"], [7, "olho"]]:
		(m.vets[kk[0]]["fer"] as Array).append(kk[1])
	Veteranos.alcunhar(m, m.vets[1], "olho")
	Veteranos.alcunhar(m, m.vets[4], "cavalos")
	Veteranos.alcunhar(m, m.vets[6], "lama")
	m.vets[1]["aco"] = "Madrugada"
	pm.reino._quem = "vets"
	pm.reino._vet = int(m.vets[1]["id"])
	pm.reino.abrir("companhia")
	await _espera(0.6)
	await _foto("d_vets")
	pm.reino.fechar()
	# o luto
	Veteranos.morrer(m, m.vets[4], m.L("Caiu em %s, com %d batalhas às costas.") % [m.L("Vale Fundo"), 6])
	Veteranos.hora(m, eu)
	await _espera(1.8)
	await _foto("d_luto")
	m.campas.append({"x": eu.x + 60.0, "y": eu.y + 30.0, "nome": Veteranos.nome(m, m.vets[4]), "dia": 5, "visto": m.hora})
	m.cena = {}
	# o torneio
	var ci := m.povoacao_mais_perto(eu.x, eu.y, 0, true)
	for i in m.pov.size():
		if m.pov[i]["tipo"] == "cidade" and not m.em_guerra(0, int(m.pov[i]["lado"])):
			ci = i
			break
	Torneio.abrir(m, ci)
	eu.x = m.porta(ci).x
	eu.y = m.porta(ci).y
	eu.em_pov = ci
	pm.cidade.abrir(ci)
	pm.cidade._aba = "torneio"
	pm.cidade.refazer()
	await _espera(1.6)
	await _foto("d_torneio_cidade")
	pm.cidade.fechar()
	Torneio.entrar(m, ci)
	await _espera(1.5)
	await _foto("d_torneio_quem")
	Torneio.escolher(m, Torneio.quem_pode(m)[-1], 50)
	await _espera(1.5)
	await _foto("d_torneio_tabua")
	Torneio.comecar_volta(m)
	await _espera(1.2)
	await _foto("d_torneio_duelo")
	Torneio._passar(m, true)
	Torneio.comecar_volta(m)
	await _espera(1.0)
	await _foto("d_justa_0")
	pm.cena._largar(m, 1)
	await _espera(1.1)
	await _foto("d_justa_1")
	pm.cena._justa["pos"] = pm.cena._justa["zona"]
	await _espera(1.35)
	await _foto("d_justa_2")
	await _espera(3.0)
	Torneio.embate(m, 2, 0.0)
	pm.cena._assin = ""
	await _espera(1.2)
	await _foto("d_justa_3")
	m.cena = {}
	await _espera(0.4)
	m.campas[0]["x"] = eu.x + 90.0
	m.campas[0]["y"] = eu.y + 60.0
	Torneio.abrir(m, ci)
	await _espera(0.3)
	await _foto("d_mapa")
	# lama
	var ini := _inimigos(m, eu)
	m.encontro = {"a": eu.id, "b": ini.id, "quem": 0, "mar": false}
	var c := Cenarios.de_encontro(m, eu, ini, 0, 77)
	c["ceu"] = "trovoada"
	c["terreno"]["lamas"] = [{"x": 620.0, "y": 520.0, "rx": 230.0, "ry": 90.0, "rot": 0.1}, {"x": 1130.0, "y": 450.0, "rx": 210.0, "ry": 85.0, "rot": -0.15}, {"x": 900.0, "y": 640.0, "rx": 160.0, "ry": 60.0, "rot": 0.0}]
	await _lutar(c, 1.0)
	for u in jogo.campo.b.unidades:
		if u.lado == 0:
			jogo.campo.b.mandar_mover(u, u.x, 480.0, false, 0.0, true)
	jogo.campo.velocidade = 4.0
	await _espera(6.0)
	jogo.campo.velocidade = 1.0
	await _foto("d_lama_0")
	_perto()
	await _espera(1.0)
	await _foto("d_lama_1")
	await _espera(8.0)
	await _foto("d_lama_2")
	# noite
	m.hora = 24.0 * 6 + 23.0
	c = Cenarios.de_encontro(m, eu, ini, 0, 78)
	c["ceu"] = "limpo"
	await _lutar(c, 1.0)
	for u in jogo.campo.b.unidades:
		if u.lado == 0:
			jogo.campo.b.mandar_mover(u, u.x, 480.0, false, 0.0, true)
	await _foto("d_noite_0")
	jogo.campo.velocidade = 4.0
	await _espera(8.0)
	jogo.campo.velocidade = 1.0
	_perto()
	await _espera(1.0)
	await _foto("d_noite_1")
	# emboscada
	m.encontro["emboscada"] = 0
	c = Cenarios.de_encontro(m, eu, ini, 0, 79)
	c["ceu"] = "limpo"
	await _lutar(c, 1.0)
	await _foto("d_emb_0")
	for u in jogo.campo.b.unidades:
		if u.lado == 0:
			jogo.campo.b.mandar_mover(u, u.x, 330.0)
	jogo.campo.velocidade = 4.0
	await _espera(9.0)
	jogo.campo.velocidade = 1.0
	jogo.campo.centro = Vector2(900, 330 * Campo.KY)
	jogo.campo._centro_alvo = jogo.campo.centro
	await _espera(0.5)
	await _foto("d_emb_1")
	await _espera(4.0)
	_perto()
	await _espera(1.5)
	await _foto("d_emb_2")
	m.encontro["emboscada"] = 1
	c = Cenarios.de_encontro(m, eu, ini, 1, 80)
	c["ceu"] = "limpo"
	await _lutar(c, 3.0)
	await _foto("d_emb_3")
	jogo.campo.velocidade = 4.0
	await _espera(6.0)
	jogo.campo.velocidade = 1.0
	await _foto("d_emb_4")
	# a folha do resultado
	jogo.campo.velocidade = 4.0
	for u in jogo.campo.b.unidades:
		if u.lado == 1:
			u.moral = -20.0
		elif u.vets.size() > 0 and u.vets[0]["caiu"] == "":
			jogo.campo.b._perigo(u, 400)
	m.encontro = {"a": eu.id, "b": ini.id, "quem": 1, "mar": false}
	await _espera(14.0)
	await _foto("d_fim")
	m.encontro = {}
	jogo.voltar_ao_menu()
	jogo.interface._treino.visible = true
	await _espera(0.8)
	await _foto("d_treino")


## A mesa dos reis, e que música toca em cada sítio (0.11).
func _onze() -> void:
	jogo.estado = "menu"
	await _espera(1.0)
	print("menu: ", jogo.musica.agora)
	jogo.comecar_campanha()
	var m := jogo.mundo
	var pm := jogo.interface.painel_mapa
	var eu := m.jogador()
	jogo.mapa.pausa = true
	eu.ouro = 3000
	Relacoes.juntar(m, 3, 7, "rota", 30.0)
	Relacoes.par(m, 3, 7)["trat"] = "comercio"
	Relacoes.par(m, 5, 7)["trat"] = "alianca"
	Relacoes.par(m, 1, 2)["trat"] = "tregua"
	Relacoes.pesou(m, 1, 6, 5.0, true)
	for r in range(1, 8):
		m.relacao[r] = [0, 15, 20, 45, 12, 38, 60, 25][r]
	pm.reino.abrir("reinos")
	await _espera(0.8)
	await _foto("mesa")
	pm.reino._rei_a = 3
	pm.reino._rei_b = 7
	pm.reino.refazer()
	await _espera(0.4)
	await _foto("mesa2")
	pm.reino.fechar()
	for i in m.pov.size():
		if m.pov[i]["tipo"] == "cidade":
			eu.em_pov = i
			await _espera(3.5)
			print(m.pov[i]["nome"], ": ", jogo.musica.agora)
	eu.em_pov = -1
	await _espera(7.5)
	print("fora: ", jogo.musica.agora)
	var ini := _inimigos(m, eu)
	m.encontro = {"a": eu.id, "b": ini.id, "quem": 0, "mar": false}
	await _lutar(Cenarios.de_encontro(m, eu, ini, 0, 77), 1.5)
	print("batalha: ", jogo.musica.agora, " ", jogo.musica._vol)
	for u in jogo.campo.b.unidades:
		if u.lado == 0:
			jogo.campo.b.mandar_mover(u, u.x, 330.0, false, 0.0, true)
	for k in 5:
		for _p in 240:
			jogo.campo.b.passo(1.0 / 30.0)
		await _espera(3.5)
		print("  luta %.2f  volumes %s" % [jogo.campo.luta, str(jogo.musica._vol)])


## Vistas fixas para comparar o aspeto de uma versão para a outra.
func _bonito() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var mp := jogo.mapa
	mp.pausa = true
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	mp._tex_exp = []
	m.gloria["sem_guia"] = true
	for h in m.hostes:
		h.a_vista = true
	var eu := m.jogador()
	for q: Array in [["vale", Vector2(eu.x, eu.y), 11.0, "limpo"], ["vale_tarde", Vector2(eu.x, eu.y), 19.0, "limpo"], ["vale_chuva", Vector2(eu.x, eu.y), 14.0, "chuva"], ["vale_noite", Vector2(eu.x, eu.y), 23.5, "limpo"],
			["aldermar", Vector2.INF, 15.0, "limpo"], ["trovoada", Vector2.INF, 17.0, "trovoada"]]:
		var w: Vector2 = q[1]
		if w == Vector2.INF:
			w = m.porta(m.pov_de("Torre de Aldermar"))
		m.hora = 24.0 * 5 + float(q[2])
		mp.ceu_forcado = String(q[3])
		await _ir(w.x, w.y, 2)
		await _espera(2.0)
		await _foto("b_" + String(q[0]))
	mp.ceu_forcado = ""
	for q2: Array in [["luta", "limpo"], ["luta_chuva", "chuva"]]:
		var c: Dictionary = Cenarios.por_id("vau").duplicate(true)
		c["ceu"] = q2[1]
		await _lutar(c, 0.2)
		var b := jogo.campo.b
		for u in b.unidades:
			if u.lado == 0 and not u.e_general:
				b.mandar_mover(u, u.x, 430.0, false, 0.0, true)
		for k in 900:
			b.passo(1.0 / 30.0)
			if k % 20 == 0:
				await jogo.get_tree().process_frame
		_perto()
		await _espera(1.0)
		await _foto("b_" + String(q2[0]))


## Contas, trabalhos, rasto, provas, troféus e protetores (0.13).
func _treze() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var eu := m.jogador()
	var pm := jogo.interface.painel_mapa
	m.gloria["saudou"] = true
	await _espera(1.0)
	await _foto("t_guia")
	var vf := m.pov_de("Vale Fundo")
	eu.x = m.porta(vf).x
	eu.y = m.porta(vf).y
	eu.em_pov = vf
	pm.cidade.abrir(vf)
	m.cena = {}
	pm.cidade._aba = "trabalhos"
	pm.cidade.refazer()
	await _espera(0.6)
	await _foto("t_parede")
	m.vencidas = 2
	m.gloria["pagas"] = 1
	m.hora = 24.0 * 6 + 10.0
	m.passo(0.3)
	m.cena = {}
	m.encontro = {}
	pm.cidade.refazer()
	await _espera(0.4)
	await _foto("t_parede2")
	for t in Trabalhos.lista(m, vf):
		if t["tipo"] == "caca":
			m.aceitar(t)
	m.hora += 3.0
	pm.cidade.refazer()
	await _espera(0.6)
	await _foto("t_em_maos")
	pm.cidade.fechar()
	# as contas de uma semana
	var l := []
	for d in 6:
		l.append({"dia": d + 1, "c": {"soldos": -[0, 0, 0, 12, 16, 21][d], "gente": -[40, 0, 25, 0, 90, 0][d], "trabalhos": [0, 140, 0, 165, 0, 128][d], "despojos": [0, 62, 0, 0, 88, 0][d], "biscates": [39, 0, 45, 0, 0, 45][d], "mercado": [0, -48, 0, 71, 0, 0][d], "noticias": [0, 0, 35, 20, 0, 0][d]}})
	m.gloria["contas"] = l
	pm.reino.abrir("comercio")
	await _espera(0.6)
	await _foto("t_contas")
	m.gloria["trofeus"] = ["troll", "lobo", "grifo"]
	pm.reino.abrir("familia")
	await _espera(0.6)
	await _foto("t_trofeus")
	pm.reino.janela._rol.scroll_vertical = 9999
	await _espera(0.3)
	await _foto("t_trofeus2")
	pm.reino.fechar()
	m.gloria.erase("rasto")
	Covis.ouvir(m, vf)
	var rasto: Dictionary = m.gloria.get("rasto", {})
	m.gloria.erase("rasto")
	m.explorado.fill(255)
	m._fixa.fill(255)
	jogo.mapa._tex_exp = []
	# o círculo de onde foram vistos
	var h := m.hoste(int(m.trabalho.get("hoste", -1)))
	if h != null:
		eu.em_pov = -1
		eu.x = float(m.trabalho["vx"]) - 130.0
		eu.y = float(m.trabalho["vy"]) + 30.0
		h.x += 1500.0
		m._ver(0.0)
		jogo.mapa.zoom = 2
		jogo.mapa.centrar_na_hoste()
		await _espera(12.0)
		await _foto("t_vistos")
	m.trabalho = {}
	rasto["n"] = 1
	m.gloria["rasto"] = rasto
	prints("rasto", m.gloria.get("rasto"))
	if not rasto.is_empty():
		var s := Covis.rasto_onde(m)
		eu.em_pov = -1
		eu.x = s.x - 110.0
		eu.y = s.y + 40.0
		m._ver(0.0)
		jogo.mapa.centrar_na_hoste()
		await _espera(12.0)
		prints(jogo.mapa._canto, jogo.mapa._vis_tam, eu.x, eu.y, jogo.mapa.zoom)
		await _foto("t_rasto")
	m.gloria["sem_guia"] = true
	m.cena = {"id": "covil", "p": "ini", "k": 0}
	await _espera(0.8)
	await _foto("t_prova")
	var kv := m.pov_de("Korvath")
	m.cena = {"id": "protetor", "p": "recusa", "i": kv}
	await _espera(0.8)
	await _foto("t_protetor")
	m.cena = {}
	Protetores.estado(m, kv)["vida"] = 60
	eu.em_pov = kv
	pm.cidade.abrir(kv, true)
	m.cena = {}
	pm.cidade._aba = "cidade"
	pm.cidade.refazer()
	await _espera(0.6)
	await _foto("t_korvath")
	pm.cidade.fechar()


## A Outra Margem (0.12).
func _margem() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var eu := m.jogador()
	m.gloria["sem_guia"] = true
	m.gloria["saudou"] = true
	m.hora = 24.0 * 2 + 11.0
	m.explorado.fill(255)
	m._fixa.fill(255)
	m._ver(0.0)
	jogo.mapa._tex_exp = []
	jogo.mapa.pausa = true
	await _espera(0.4)
	for q: Array in [["cogumelal", 22350.0, 4450.0], ["cogumelos2", 22900.0, 5100.0], ["penumbra", 23200.0, 9450.0], ["penumbra2", 22450.0, 9900.0], ["serenna", 21800.0, 5700.0], ["cinzas", 24100.0, 6900.0], ["selva", 23700.0, 11000.0], ["prata", 22500.0, 13200.0], ["coral", 20350.0, 8100.0], ["ossos", 23900.0, 1500.0]]:
		eu.x = q[1]
		eu.y = q[2]
		prints(q[0], TerrenoMundo.regiao(eu.x, eu.y), m.tempo_em(eu.x, eu.y), TerrenoMundo.costa(eu.x, eu.y))
		jogo.mapa.zoom = 2
		jogo.mapa.centrar_na_hoste()
		await _espera(2.6)
		await _foto("m_" + String(q[0]))
	m.cena = {"id": "covil", "p": "ini", "k": 9}
	await _espera(0.8)
	await _foto("m_covil_lobo")
	m.cena = {"id": "covil", "p": "venceu", "k": 10}
	await _espera(0.8)
	await _foto("m_covil_cogumelo")
	for id: String in ["lanterna", "porta", "concha"]:
		m.cena = {"id": id, "p": "ini"}
		await _espera(0.8)
		await _foto("m_" + id)
	m.cena = {}
	jogo.mapa.ver_mundo(true)
	await _espera(0.8)
	await _foto("m_mundo")
	jogo.mapa.ver_mundo(false)
	jogo.interface.painel_mapa.reino.abrir("comercio")
	await _espera(0.6)
	await _foto("m_rotas")
	jogo.interface.painel_mapa.reino.fechar()


## Todas as cenas curtas, plano a plano (0.12).
func _contos() -> void:
	jogo.comecar_campanha()
	await _espera(0.5)
	jogo.mundo.gloria["saudou"] = true
	var dados := {"meu": 1, "deles": 6, "reino": Lingua.t(String(Mundo.REINOS[1]["nome"])), "velho": "Miguel", "novo": "Inês"}
	for id: String in (["bastardo", "mercador", "mago", "diplomata"] if OS.has_environment("SO_VIDAS") else Conto.C.keys() + Vidas.CONTOS.keys()):
		jogo.conto.abrir(id, Callable(), dados)
		for k in jogo.conto._planos.size():
			jogo.conto._k = k
			jogo.conto._entrar()
			await _espera(2.6 if id != "canhao" or k != 1 else 2.45)
			await _foto("c_%s_%d" % [id, k])
		jogo.conto.fechar()


## Escolher uma vida, os capítulos e quem herda (0.12).
func _vidas() -> void:
	var pv := PainelVidas.new()
	pv.abrir(jogo.interface, jogo)
	await _espera(0.4)
	await _foto("v_escolha")
	# uma vida por abrir mostra como começa, e volta à mesma janela
	(pv._cartao("bastardo") as Button).pressed.emit()
	await _espera(1.5)
	await _foto("v_espreitar")
	jogo.conto.fechar()
	await _espera(0.2)
	await _foto("v_voltou")
	pv._p = {"vida": "mercenario", "cara": 4, "nome": "Miguel", "serviu": 2}
	pv._criar()
	await _espera(0.3)
	await _foto("v_criar")
	pv._jan.queue_free()
	jogo.comecar_campanha({"vida": "mercenario", "nome": "Miguel", "cara": 4, "serviu": 2})
	await _espera(2.0)
	await _foto("v_conto")
	jogo.conto.fechar()
	var m := jogo.mundo
	var eu := m.jogador()
	await _espera(0.6)
	await _foto("v_mapa_ini")
	for c in jogo.interface.raiz.get_children():
		if c.has_meta("dono"):
			c.queue_free()
	m.gloria["sem_guia"] = true
	for cena: Dictionary in [{"id": "vida_vasco", "p": "ini"}, {"id": "vida_nome", "p": "ini"}, {"id": "vida_junta", "p": "ini", "q": "gil"}, {"id": "vida_escolha", "p": "ini"}, {"id": "vida_viuva", "p": "ini"}, {"id": "vida_recruta", "p": "ini"}, {"id": "vida_velho", "p": "ini"}, {"id": "vida_campo", "p": "ini"}, {"id": "rival_ola", "p": "ini"}, {"id": "vida_fim", "p": "ini"}]:
		m.cena = cena.duplicate()
		await _espera(0.5)
		await _foto("v_" + String(cena["id"]) + String(cena.get("q", "")))
	Vidas._entra_vasco(m)
	m.vets[0]["bat"] = 4
	m.familia["filhos"] = [{"nome": "Inês", "nasc": m.hora - 24.0 * 21, "mestre": "espada", "feito": true}]
	m.pessoa["cap"] = 4
	m.cena = {"id": "vida_herda", "p": "ini", "como": "reforma"}
	await _espera(0.5)
	await _foto("v_herdar")
	Vidas.passar(m, Vidas.herdeiros(m)[0], "reforma")
	await _espera(1.5)
	await _foto("v_passou")
	jogo.conto.fechar()
	jogo.interface.painel_mapa.reino.abrir("familia")
	await _espera(0.5)
	await _foto("v_familia")
	jogo.interface.painel_mapa.reino.fechar()
	var ci := m.pov_de("Torre de Aldermar")
	eu.x = m.porta(ci).x
	eu.y = m.porta(ci).y
	eu.em_pov = ci
	eu.ouro = 2000
	m.relacao[6] = 30.0
	jogo.interface.painel_mapa.cidade.abrir(ci)
	m.cena = {}
	jogo.interface.painel_mapa.cidade._aba = "gente"
	jogo.interface.painel_mapa.cidade.refazer()
	await _espera(0.5)
	await _foto("v_contratar")
	eu.unidades.append(Colossos.spec("grifo"))
	m.gloria.erase("conto")
	jogo.interface.painel_mapa.cidade.fechar()
	eu.em_pov = -1
	eu.x += 260.0
	eu.y += 120.0
	jogo.mapa.zoom = 3
	await _espera(1.0)
	await _foto("v_mapa_grifo")


## As criaturas, os canhões e os feitiços em batalha (0.12).
func _especiais() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var eu := m.jogador()
	jogo.mapa.pausa = true
	m.hora = 24.0 * 6 + 12.0
	m.gloria["sem_guia"] = true
	for ch: String in Especiais.E:
		eu.unidades = eu.unidades.filter(func(u: Dictionary) -> bool: return u["tipo"] == "general")
		for tt: String in ["pesada", "lanceiros"]:
			eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 80, "max": 90})
		eu.unidades.append(Colossos.spec(ch))
		var h := m.nova_hoste(1, "Hoste", eu.x + 40.0, eu.y, [["general", 0, 18], ["pesada", 0, 80], ["lanceiros", 0, 90], ["arqueiros", 0, 60]])
		m.encontro = {"a": eu.id, "b": h.id, "quem": 1, "mar": false}
		var c := Cenarios.de_encontro(m, eu, h, 1, 90)
		c["ceu"] = "limpo"
		c["noite"] = 1.0 if ch == "lobo" else 0.0
		await _lutar(c, 0.6)
		var b := jogo.campo.b
		var u := Especiais.de_quem(b, "esp_" + ch)
		var al: Unidade = null
		for x in b.vivas:
			if x.lado == 1 and x.tipo.chave == ("arqueiros" if ch == "grifo" else "pesada"):
				al = x
		var longe: float = {"troll": 260.0, "minotauro": 190.0, "escorpiao": 230.0, "grifo": 260.0}.get(ch, 74.0)
		u.x = al.x - longe * 0.8
		u.y = al.y + longe * 0.6
		u.esp_prox = 0.0
		jogo.campo.centrar_em(al if longe > 100.0 else u)
		jogo.campo.zoom = 2
		await _espera(0.5)
		prints(ch, Especiais.usar(b, "esp_" + ch, al, Vector2.INF))
		var o: Dictionary = Especiais.E[ch]
		await _espera(float(o["prep"]) * 0.75)
		await _foto("e_%s_1" % ch)
		if float(o["vai"]) > 0.0:
			await _espera(float(o["prep"]) * 0.25 + float(o["vai"]) * 0.5)
			await _foto("e_%s_2" % ch)
			await _espera(float(o["vai"]) * 0.5 + 0.2)
		else:
			await _espera(float(o["prep"]) * 0.25 + ({"cogumelo": 1.6, "leao": 0.6, "lobo": 0.6, "troll": 0.4}.get(ch, 0.35) as float))
			if ch == "troll":
				await _foto("e_%s_2" % ch)
				await _espera(0.75)
		await _foto("e_%s_3" % ch)
		prints(ch, "matou", u.mortes)
		m.hostes.erase(h)
		m.encontro = {}


func _bichos() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	var eu := m.jogador()
	jogo.mapa.pausa = true
	m.hora = 24.0 * 6 + 12.0
	m.gloria["sem_guia"] = true
	for k in 3:
		eu.unidades = eu.unidades.filter(func(u: Dictionary) -> bool: return u["tipo"] == "general")
		for tt: String in ["lanceiros", "pesada", "levas", "arqueiros"]:
			eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 80, "max": 90})
		for tb: String in [["grifo", "magos"], ["golem", "canhao"], ["escorpiao", "magos"]][k]:
			eu.unidades.append(Colossos.spec(tb))
		var lista := [["general", 0, 18], ["pesada", 0, 80], ["lanceiros", 0, 90], ["arqueiros", 0, 60]]
		var h := m.nova_hoste([1, 3, 7][k], "Hoste", eu.x + 40.0, eu.y, lista)
		for te: String in [["golem", "troll"], ["minotauro", "leao"], ["canhao", "magos"]][k]:
			h.unidades.append(Colossos.spec(te))
		m.encontro = {"a": eu.id, "b": h.id, "quem": 1, "mar": false}
		var c := Cenarios.de_encontro(m, eu, h, 1, 90 + k)
		c["ceu"] = "limpo"
		c["noite"] = 1.0 if k == 2 else 0.0
		await _lutar(c, 1.0)
		await _foto("f_%d_inicio" % k)
		jogo.campo.velocidade = 4.0
		await _espera(5.0)
		jogo.campo.velocidade = 1.0
		_perto_col()
		await _espera(1.0)
		await _foto("f_%d_a" % k)
		var b := jogo.campo.b
		if k != 1:
			for id: String in ["fogo", "gelo", "raio"]:
				var al: Unidade = null
				for x in b.vivas:
					if x.lado == 1 and x.estado == Unidade.OK and (al == null or x.homens > al.homens):
						al = x
				if al == null:
					break
				jogo.campo.centrar_em(al)
				for p: Dictionary in b.poderes:
					if p["id"] == id:
						Poderes.usar(b, p, al)
				if id == "fogo":
					await _espera(1.25)
					await _foto("f_%d_meteoro" % k)
					await _espera(0.75)
				elif id == "gelo":
					await _espera(1.7)
				else:
					await _espera(0.16)
				await _foto("f_%d_%s" % [k, id])
				await _espera(1.4)
		else:
			await _espera(2.2)
			await _foto("f_1_b")
			await _espera(2.6)
			await _foto("f_1_c")
		_perto_col()
		await _espera(3.0)
		await _foto("f_%d_z" % k)
		m.hostes.erase(h)


## Chega a câmara à criatura mais metida na luta.
func _perto_col() -> void:
	var b := jogo.campo.b
	var u: Unidade = null
	for x in b.unidades:
		if x.tipo.colosso and x.estado == Unidade.OK and (u == null or (x.em_combate and not u.em_combate)):
			u = x
	if u != null:
		jogo.campo.zoom = 2
		jogo.campo.centrar_em(u)


func _inimigos(m: Mundo, eu: Hoste) -> Hoste:
	var h := m.nova_hoste(Mundo.BANDIDOS, "Os da serra", eu.x + 30.0, eu.y - 20.0, [["levas", 0, 70], ["lanceiros", 0, 70], ["arqueiros", 0, 40], ["cavalaria", 0, 40]])
	h.a_vista = true
	return h


func _lutar(c: Dictionary, seg: float) -> void:
	c["brasao"] = Brasao.de(jogo.mundo)
	jogo._mostrar_mapa(false)
	jogo.em_campanha = true
	jogo.estado = "batalha"
	jogo.campo.preparar(c, {"dificuldade": 1, "semente": 5}, false)
	jogo.interface.mostrar_batalha(true)
	jogo.campo.comecar()
	await _espera(seg)


## A câmara em cima do meio da luta.
func _perto() -> void:
	var f := jogo.campo
	var melhor: Unidade = null
	for u in f.b.unidades:
		if u.lado == 0 and u.estado == Unidade.OK and (melhor == null or (u.em_combate and not u.vets.is_empty())):
			melhor = u
	if melhor != null:
		f.centrar_em(melhor)
		f.zoom = 3
		f._ajustar_ecra()
		f.sel.clear()
		f.sel.append(melhor.id)
		f.selecao_mudou.emit()


## Imagens para a página do jogo: a emboscada e o lamaçal, jogados pelo computador.
func _cartaz() -> void:
	jogo.comecar_campanha()
	var m := jogo.mundo
	jogo.mapa.pausa = true
	for q: Array in [["archotes", [36.0, 6.0, 10.0]], ["lamacal", [44.0, 9.0, 10.0]]]:
		var c: Dictionary = Cenarios.por_id(q[0]).duplicate(true)
		var k := 0
		for spec: Dictionary in c["exercitos"][0]:
			if k < 5:
				var v := Veteranos.nascer(m, {"tipo": spec["tipo"], "nome": "x"}, "x")
				if not v.is_empty():
					v["eq"] = {"elmo": k % 3, "corpo": 1 + k % 3, "arma": k % 4, "escudo": 1}
					v["suj"] = 0.5
					Veteranos.alcunhar(m, v, ["olho", "cavalos", "vidas", "lama", "flecha"][k])
					spec["vets"] = [{"id": v["id"], "nome": Veteranos.curto(m, v), "dom": Veteranos.dom(v), "eq": v["eq"], "fer": [], "suj": 0.5, "tipo": v["tipo"], "cara": v["cara"], "vivo": true, "caiu": ""}]
			k += 1
		await _lutar(c, 0.2)
		var b := jogo.campo.b
		if q[0] == "archotes":
			for u in b.unidades:
				if u.lado == 0:
					b.mandar_mover(u, u.x, 285.0 if u.papel == "linha" else 345.0)
		for z in 3:
			jogo.campo.velocidade = 4.0
			var alvo_t: float = b.tempo + float(q[1][z])
			while b.tempo < alvo_t and not b.acabou:
				if (b.alarme or q[0] != "archotes") and b.ia[0] == null:
					b.ia[0] = IA.new(b, 0, "atacar" if q[0] == "archotes" else "defender", 1)
				await jogo.get_tree().process_frame
			jogo.campo.velocidade = 0.5
			var sx := Vector2.ZERO
			var n := 0
			for u2 in b.vivas:
				if u2.em_combate or (n == 0 and u2.lado == 0):
					sx += Vector2(u2.x, u2.y)
					n += 1
			jogo.campo.zoom = 2 if z == 0 else 3
			jogo.campo._ajustar_ecra()
			jogo.campo.centro = Vector2(sx.x / maxi(1, n), sx.y / maxi(1, n) * Campo.KY)
			jogo.campo._centro_alvo = jogo.campo.centro
			await _espera(0.6)
			await _foto("c_%s_%d" % [q[0], z])
		m.vets.clear()
