extends SceneTree
## Ensaio do mundo sem janela: caminhos, comércio, barcos, encontros, uma batalha nascida no mapa e guardar a meio.
##     godot --headless --path . -s res://scripts/testes/mapa_teste.gd


func _certo(sim: bool, o_que: String) -> void:
	if sim:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var m := Mundo.criar(7)
	print("povoações: %d · hostes: %d · a criar: %d ms" % [m.pov.size(), m.hostes.size(), Time.get_ticks_msec() - t0])
	var eu := m.jogador()
	var a_pe := 0
	var de_barco := 0
	eu.navios.append(Navios.novo("barca", m.rng))
	for i in m.pov.size():
		if not m.caminho(Vector2(eu.x, eu.y), m.porta(i)).is_empty():
			a_pe += 1
		if m.caminho(Vector2(eu.x, eu.y), m.porta(i), m.grelha_de(eu)).is_empty():
			push_error("SCRIPT ERROR: nem de barco se chega a %s" % m.pov[i]["nome"])
		else:
			de_barco += 1
	print("a pé chega-se a %d povoações; com um navio a %d" % [a_pe, de_barco])
	_certo(de_barco == m.pov.size(), "com um navio chega-se a todo o lado")
	for ro: Dictionary in Mundo.ROTAS:
		var por: Array = ro["por"]
		for k in por.size() - 1:
			var a := m.pov_de(por[k])
			var b := m.pov_de(por[k + 1])
			if a < 0 or b < 0 or (ro["mar"] and not (m.pov[a].has("cais") and m.pov[b].has("cais"))):
				push_error("SCRIPT ERROR: rota %s: falta porto ou povoação em %s-%s" % [ro["nome"], por[k], por[k + 1]])
			elif (m.caminho(m.pov[a]["cais"], m.pov[b]["cais"], Mundo._mar_g) if ro["mar"] else m.caminho(m.porta(a), m.porta(b))).is_empty():
				push_error("SCRIPT ERROR: rota %s cortada entre %s e %s" % [ro["nome"], por[k], por[k + 1]])
	# comprar barato e vender caro
	eu.ouro = 2000
	var ko := m.pov_de("Korvath")
	var se := m.pov_de("Serenna")
	Comercio.comprar(m, ko, "ferro", 20)
	var gasto := 2000 - eu.ouro
	var n_ferro := int(eu.carga.get("ferro", 0))
	Comercio.vender(m, se, "ferro", n_ferro)
	_certo(eu.ouro > 2000, "ferro de Korvath vendido em Serenna dá lucro (%d ferro, gastou %d, ganhou %d)" % [n_ferro, gasto, eu.ouro - 2000])
	var antes := eu.homens()
	_certo(Comercio.alistar(m, m.pov_de("Vale Fundo"), "levas", 10) == 10 and eu.homens() == antes + 10, "alistar gente")
	# de barco até à ilha da República
	eu.ouro = 5000
	m.hostes = m.hostes.filter(func(h: Hoste) -> bool: return h.lado == 0)
	m.mandar_para_povoacao(eu, se)
	var h0 := m.hora
	var embarcou := false
	while eu.em_pov != se and m.hora < h0 + 500.0:
		m.passo(0.1)
		embarcou = embarcou or eu.no_mar
	_certo(eu.em_pov == se and embarcou, "viagem a Serenna: %.1f dias" % ((m.hora - h0) / 24.0))
	# vinte dias de mundo, sem fazer nada
	m = Mundo.criar(7)
	eu = m.jogador()
	t0 = Time.get_ticks_msec()
	var conta := {}
	var encontros := 0
	var guardou := false
	while m.hora < 24.0 * 20.0:
		if not guardou and m.hora > 60.0 and m.encontro.is_empty():
			guardou = true
			var f := FileAccess.open("user://teste.save", FileAccess.WRITE)
			f.store_var(m.para_dic())
			f.close()
			f = FileAccess.open("user://teste.save", FileAccess.READ)
			var m2 := Mundo.de_dic(f.get_var())
			for _k in 200:
				if m.encontro.is_empty():
					m.passo(0.05)
					m2.passo(0.05)
			_certo(m2 != null and var_to_str(m.para_dic()) == var_to_str(m2.para_dic()), "guardar e carregar: igual depois de 10 horas")
		m.passo(0.1)
		for e in m.eventos:
			conta[e["tipo"]] = int(conta.get(e["tipo"], 0)) + 1
			if e["tipo"] in ["conquista", "saque", "guerra", "paz", "luta"]:
				print("  dia %d %02d:00  %s" % [int(float(e["hora"]) / 24.0) + 1, int(fmod(float(e["hora"]), 24.0)), e["texto"]])
		m.eventos.clear()
		if not m.encontro.is_empty():
			encontros += 1
			m.resolver_sem_batalha()
	print("acontecimentos: ", conta)
	print("encontros: %d · hostes %d · tempo: %d ms" % [encontros, m.hostes.size(), Time.get_ticks_msec() - t0])
	# batalhas nascidas no mapa: na neve, numa garganta e numa ponte
	eu.unidades.append({"tipo": "lanceiros", "nome": "Teste", "homens": 80, "max": 96})
	eu.unidades.append({"tipo": "besteiros", "nome": "Teste", "homens": 50, "max": 60})
	eu.unidades.append({"tipo": "machados", "nome": "Teste", "homens": 60, "max": 72})
	var sitios := {"neve": m.porta(m.pov_de("Skjoldheim")), "ponte": Vector2.ZERO, "passo": Vector2.ZERO}
	for ps: Dictionary in Mundo.PASSOS:
		if sitios.has(ps["tipo"]):
			sitios[ps["tipo"]] = Vector2(ps["x"], ps["y"])
	for k2: String in sitios:
		var ini := m.nova_hoste(2, "Hoste de teste", 0, 0, [["general", 0, 18], ["machados", 0], ["arqueiros", 0], ["pesada", 0, 60]])
		for h3: Hoste in [eu, ini]:
			h3.x = (sitios[k2] as Vector2).x
			h3.y = (sitios[k2] as Vector2).y
		var cen := Cenarios.de_encontro(m, eu, ini, 1, 99)
		var b2 := Batalha.criar(cen, {"dificuldade": 1, "semente": 5, "ia_jogador": "atacar"})
		b2.comecar()
		while not b2.acabou and b2.tempo < 600.0:
			b2.passo(1.0 / 60.0)
			b2.eventos.clear()
		_certo(b2.acabou, "batalha (%s): %s · terra %d · céu %s · vencedor %d aos %.0fs · perdas %d/%d" % [k2, cen["tipo"], cen["terra"], cen["ceu"], b2.vencedor, b2.tempo, b2.perdas[0], b2.perdas[1]])
		b2.libertar()
	quit()
