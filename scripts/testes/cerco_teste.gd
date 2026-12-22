extends SceneTree
## Ensaio dos distritos, zonas de comércio, bênçãos, ruínas, portagem, cercos, assaltos e diplomacia.
##     godot --headless --path . -s res://scripts/testes/cerco_teste.gd


func _certo(sim: bool, o_que: String) -> void:
	if sim:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


func _companhia(eu: Hoste) -> void:
	eu.unidades = [{"tipo": "general", "nome": "Tu e os companheiros", "homens": 11, "max": 11}]
	for t: String in ["pesada", "lanceiros", "pesada", "lanceiros", "arqueiros", "arqueiros"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})


func _init() -> void:
	var m := Mundo.criar(5)
	var eu := m.jogador()
	eu.ouro = 9000
	# comércio: alguém manda em cada zona, e uma feitoria rende
	_certo(m.zonas.size() == Geografia.ZONAS.size() and float(m.zonas[0]["vale"]) > float(m.zonas[8]["vale"]) * 3.0, "o canal vale %d, o Mar Gelado %d" % [m.zonas[0]["vale"], m.zonas[8]["vale"]])
	print("  quem manda: ", m.zonas.map(func(z: Dictionary) -> String: return Mundo.REINOS[z["dono"]]["curto"] if z["dono"] >= 0 else "-"))
	Cidades.abrir_feitoria(m, 0)
	var g := Cidades.contas_do_comercio(m)
	_certo(g > 0, "uma feitoria no canal rende %d por dia" % g)
	# bênção e ruína
	for s: Dictionary in Mundo.PAISAGEM:
		if s.has("nome") and s["nome"] == "Ossos de Vharn":
			eu.x = float(s["x"]) + 100.0
			eu.y = float(s["y"]) + 60.0
	Cidades.ao_parar(m, eu)
	_certo(Cidades.abencoado(m, "medo"), "os ossos do dragão metem medo")
	var ru: Dictionary = Geografia.MARCOS.filter(func(r: Dictionary) -> bool: return r.has("nome"))[0]
	eu.x = ru["x"]
	eu.y = ru["y"]
	Cidades.ao_parar(m, eu)
	_certo(m.visitas.has(ru["nome"]), "revistar %s: %s" % [ru["nome"], m.eventos[m.eventos.size() - 1]["texto"]])
	# portagem e corrente
	eu.navios = [Navios.novo("gale", m.rng), Navios.novo("gale", m.rng), Navios.novo("gale", m.rng)]
	var ci := m.pov_de("Cinzal")
	var mi := m.pov_de("Porto Mirtos")
	var pl := m.pov_de("Porto Lanterna")
	eu.x = (m.pov[ci]["cais"] as Vector2).x
	eu.y = (m.pov[ci]["cais"] as Vector2).y
	eu.no_mar = true
	var perto := 0.0
	var ant := Vector2(eu.x, eu.y)
	m.grelha_de(eu)
	var cam := m.caminho(m.pov[ci]["cais"], m.pov[pl]["cais"], Mundo._mar_g)
	var passa := false
	for q in cam:
		perto += ant.distance_to(q)
		for k0 in 40:
			var qq := ant.lerp(q, k0 / 40.0)
			passa = passa or Mundo.no_canal(qq.x, qq.y)
		ant = q
	_certo(passa, "de Cinzal a Porto Lanterna vai-se pelo canal: %d passos" % int(perto))
	m.relacao[7] = -80.0
	var longe := 0.0
	ant = Vector2(eu.x, eu.y)
	var cam2 := m.caminho(m.pov[ci]["cais"], m.pov[pl]["cais"], Mundo._mar_g if m.grelha_de(eu) != null else null)
	for q2 in cam2:
		longe += ant.distance_to(q2)
		ant = q2
	_certo(cam2.is_empty() or longe > perto, "com a corrente erguida, a volta é de %d passos" % int(longe))
	m.relacao[7] = 0.0
	eu.x = Mundo._canal.x
	eu.y = Mundo._canal.y + 200.0
	var o0 := eu.ouro
	Cidades.portagem(m, eu)
	_certo(eu.ouro < o0, "portagem: %d" % (o0 - eu.ouro))
	eu.no_mar = false
	eu.navios.clear()
	# distritos
	m.hostes = m.hostes.filter(func(h: Hoste) -> bool: return h.lado == 0)
	Cidades.tomar(m, mi)
	var r0 := Cidades.renda(m, mi)
	var antes := Cidades.nivel(m, mi, "mercado")
	_certo(Cidades.comecar_obra(m, mi, "mercado"), "obra começada")
	for _d in 9:
		Cidades.dia(m)
	_certo(Cidades.nivel(m, mi, "mercado") == antes + 1 and Cidades.renda(m, mi) > r0, "mercado no nível %d: a renda subiu de %d para %d" % [antes + 1, r0, Cidades.renda(m, mi)])
	_certo(Planta.pecas_de(mi, m.pov[mi]).size() > 80, "a planta tem %d peças" % Planta.pecas_de(mi, m.pov[mi]).size())
	# cercos: por fome, e assaltos com cada meio
	for caso: Array in [["Kharun", "fome", {}], ["Kiyomi", "ariete", {"ariete": 1}], ["Thalassa", "escadas", {"escadas": 1}], ["Atalaia de Ribamar", "brechas", {"muralha": 0.0}], ["Porto Lanterna", "tudo", {"ariete": 1, "escadas": 1, "muralha": 20.0}], ["Nefaris", "tudo, capital", {"ariete": 1, "escadas": 1, "muralha": 20.0}]]:
		var i := m.pov_de(caso[0])
		_companhia(eu)
		eu.ouro = 9000
		eu.descanso = 0.0
		eu.x = m.porta(i).x
		eu.y = m.porta(i).y
		eu.em_pov = i
		eu.caminho.clear()
		eu.a_andar = false
		Cidades.comecar_cerco(m, i)
		if caso[1] == "fome":
			Cidades.fazer_maquina(m, "trabuco")
			var h := 0.0
			var homens := eu.homens()
			while int(m.pov[i]["lado"]) != 0 and h < 900.0:
				m.passo(0.25)
				h += 0.25
				if not m.encontro.is_empty():
					print("    saída da guarnição às %d horas" % h)
					m.resolver_sem_batalha()
					if m.cerco.is_empty() and int(m.pov[i]["lado"]) != 0:
						break
			_certo(int(m.pov[i]["lado"]) == 0 or m.cerco.is_empty(), "%s: %s ao fim de %d horas, com %d de %d homens" % [caso[0], "rendeu-se" if int(m.pov[i]["lado"]) == 0 else "o cerco falhou", h, eu.homens(), homens])
			continue
		for k: String in caso[2]:
			m.cerco[k] = caso[2][k]
		var guarda := int(m.pov[i]["guarda"])
		Cidades.assaltar(m)
		var eles := m.hoste(int(m.encontro["b"]))
		var cen := Cenarios.de_encontro(m, eu, eles, 0, 77)
		var b := Batalha.criar(cen, {"dificuldade": 1, "semente": 3, "ia_jogador": "atacar"})
		b.comecar()
		var atravessou := 0
		while not b.acabou and b.tempo < 900.0:
			b.passo(1.0 / 60.0)
			b.eventos.clear()
		for u in b.unidades:
			if u.lado == 0 and u.lado_muro < 0:
				atravessou += 1
		print("  assalto (%s) a %s: %d contra %d · vencedor %d aos %d s · perdas %d/%d · %d unidades tuas entraram" % [caso[1], caso[0], eu.homens(), guarda, b.vencedor, b.tempo, b.perdas[0], b.perdas[1], atravessou])
		_certo(b.acabou, "o assalto acaba")
		m.depois_da_batalha(b.vencedor)
		_certo((int(m.pov[i]["lado"]) == 0) == (b.vencedor == 0) and m.guarnicao.is_empty() and m.encontro.is_empty(), "a cidade fica com quem ganhou")
		m.cerco = {}
		b.libertar()
	# diplomacia e guardar
	m.relacao[5] = 60.0
	_certo(Cidades.pode_aliar(m, 5), "pode aliar-se")
	Cidades.aliar(m, 5)
	Cidades.declarar_guerra(m, 5)
	_certo(m.aliados.is_empty() and m.em_guerra(0, 5), "trair um aliado dá guerra")
	m._ver(0.0)
	var d := m.para_dic()
	var m2 := Mundo.de_dic(bytes_to_var(var_to_bytes(d)))
	_certo(m2 != null and var_to_str(m2.para_dic()) == var_to_str(d), "guardar e carregar com distritos, feitorias e bênçãos")
	if m2 != null:
		var d2 := m2.para_dic()
		for k3: String in d:
			if var_to_str(d[k3]) != var_to_str(d2[k3]):
				print("    diferente: ", k3, " ", var_to_str(d[k3]).left(300), " / ", var_to_str(d2[k3]).left(300))
	quit()
