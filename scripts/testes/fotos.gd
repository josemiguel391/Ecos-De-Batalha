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
		"capital":
			await _capital()
		"mapa":
			await _mapa()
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
	e.position = pos
	e.global_position = pos
	e.button_index = botao as MouseButton
	e.pressed = carregado
	e.double_click = duplo
	e.shift_pressed = shift
	Input.parse_input_event(e)
	await jogo.get_tree().process_frame
	await jogo.get_tree().process_frame


func _mexer(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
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
	await _tecla(KEY_3)
	_ver("3 põe a velocidade no dobro", is_equal_approx(c.velocidade, 2.0))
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


## Passeio pelos reinos, com tudo descoberto.
func _mundo() -> void:
	Input.warp_mouse(Vector2(1300, 380))
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var ui := jogo.interface.painel_mapa
	while mp.a_cozer():
		await _espera(0.2)
	var im := mp._forno.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(2400, int(2400.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
	im.save_png(pasta.path_join("mundo_inteiro.png"))
	jogo.mundo.explorado.fill(255)
	jogo.mundo._fixa.fill(255)
	jogo.mundo._ver(0.0)
	mp._tex_exp = []
	mp.pausa = true
	ui.tudo.visible = false
	for c: Array in [["korvath", 4300, 1430, 10.0, 2, -200], ["korvath_noite", 4300, 1430, 22.5, 2, -200], ["skjoldheim", 1450, 1180, 11.0, 2, -160], ["helara", 1300, 3700, 15.0, 2, -190], ["nefaris", 7150, 3850, 14.0, 2, -160], ["shenhai", 7150, 1450, 12.0, 2, -190],
			["guarda", 2850, 3060, 14.0, 2, -70], ["ravnfjord", 2950, 640, 14.0, 2, -70], ["mirtos", 800, 4500, 14.0, 2, -70], ["kharun", 6800, 4600, 14.0, 2, -70], ["kiyomi", 6500, 700, 14.0, 2, -70], ["cinzal", 5560, 1760, 14.0, 2, -70],
			["arvore", 3260, 4420, 14.0, 2, -80], ["vulcao", 4980, 1000, 18.5, 2, -40], ["vale", 1500, 2050, 12.0, 1, 0], ["pilares", 7500, 1050, 14.0, 1, 0], ["dragao", 3660, 760, 14.0, 2, 0], ["deserto", 6900, 3900, 14.0, 1, 0], ["costa", 700, 4100, 18.4, 1, 0]]:
		mp.m.hora = c[3]
		mp.zoom = c[4]
		mp._ajustar_ecra()
		mp.centro = mp._p(c[1], c[2]) + Vector2(0, c[5])
		mp._centro_alvo = mp.centro
		await _espera(0.35)
		await _foto(c[0])


func _capital() -> void:
	Input.warp_mouse(Vector2(1390, 300))
	jogo.comecar_campanha()
	var mp := jogo.mapa
	var ui := jogo.interface.painel_mapa
	mp.pausa = true
	while mp.a_cozer():
		await _espera(0.2)
	for c: Array in [["capital_dia", 14.0, 2, -212.0], ["capital_tarde", 18.9, 2, -212.0], ["capital_noite", 22.5, 2, -212.0], ["capital_perto", 10.0, 3, -90.0], ["mapa_todo", 11.0, 1, -260.0]]:
		mp.m.hora = c[1]
		mp.zoom = c[2]
		mp._ajustar_ecra()
		mp.centro = mp._p(4150, 3560) + Vector2(0, c[3])
		mp._centro_alvo = mp.centro
		ui.tudo.visible = c[2] == 1
		await _espera(0.5)
		await _foto(c[0])
	ui.tudo.visible = true
	mp.zoom = 2
	mp._ajustar_ecra()
	mp.centro = mp._p(4600, 2500)
	mp._centro_alvo = mp.centro
	mp.pausa = false
	mp.velocidade = 3.0
	jogo.mundo.mandar_batedor(Vector2(4750, 2050))
	jogo.mundo.mandar_batedor(Vector2(3500, 2250))
	await _espera(3.2)
	await _foto("batedores")
	mp.centro = mp._p(3500, 2150)
	mp._centro_alvo = mp.centro
	await _espera(0.5)
	await _foto("serras")


func _mapa() -> void:
	jogo.comecar_campanha()
	var mp := jogo.mapa
	while mp.a_cozer():
		await _espera(0.2)
	await _foto("mapa_1_capital")
	mp.zoom = 1
	mp._ajustar_ecra()
	mp.centro = mp._p(4200, 2900)
	mp._centro_alvo = mp.centro
	await _espera(0.5)
	await _foto("mapa_2_tudo")
	mp.zoom = 2
	mp._ajustar_ecra()
	mp.centro = mp._p(4300, 1700)
	mp._centro_alvo = mp.centro
	await _espera(0.5)
	await _foto("mapa_3_korvath")
	mp.centro = mp._p(3180, 2600)
	mp._centro_alvo = mp.centro
	await _espera(0.5)
	await _foto("mapa_4_ponte")
	# deixa correr até os bandos saquearem e virem ter connosco
	mp.velocidade = 8.0
	var eu := jogo.mundo.jogador()
	var bando: Hoste = jogo.mundo.hostes[2]
	jogo.mundo.mandar_perseguir(eu, bando)
	var n := 0
	while jogo.mundo.encontro.is_empty() and n < 400:
		await _espera(0.1)
		mp.centro = mp._p(eu.x, eu.y)
		mp._centro_alvo = mp.centro
		n += 1
	await _espera(0.6)
	await _foto("mapa_5_encontro")
	jogo.interface.painel_mapa._enc.visible = false
	jogo.batalha_do_mapa()
	await _espera(1.5)
	await _foto("mapa_6_batalha")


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
