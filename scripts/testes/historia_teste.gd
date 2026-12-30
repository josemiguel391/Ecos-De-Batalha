extends SceneTree
## Ensaio das histórias, da família, dos espiões, do dragão, das defesas e das vitórias.
##     godot --headless --path . -s res://scripts/testes/historia_teste.gd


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
	var m := Mundo.criar(21)
	var eu := m.jogador()
	eu.ouro = 20000
	_companhia(eu)
	# histórias: todos os sítios existem e todas chegam ao fim
	for id: String in Missoes.S:
		for e: Dictionary in Missoes.S[id]["et"]:
			if e.has("a") and Missoes.onde(m, e["a"]) == Vector2.INF:
				_certo(false, "sítio que não existe: " + String(e["a"]))
		m.herois[id]["mis"] = {"p": 0, "h": -1}
		Missoes._preparar(m, id)
		for _v in 4:
			var et := Missoes.etapa(m, id)
			if et.is_empty():
				break
			match String(et["t"]):
				"ir":
					var q := Missoes.onde(m, et["a"])
					eu.x = q.x
					eu.y = q.y
					Missoes.hora(m, eu)
				"ouro":
					Missoes.pagar(m, id)
				"luta":
					var h := m.hoste(int(m.herois[id]["mis"]["h"]))
					m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
					for u in h.unidades:
						u["homens"] = 1
					m.resolver_sem_batalha()
		_certo(Missoes.a_escolher(m, id), "história de %s: %s" % [Herois.H[id]["nome"], Missoes.S[id]["nome"]])
		Missoes.escolher(m, id, 0)
	_certo(Missoes.ef(m, "golpe") > 0.0 and Saber.ef(m, "marcha") > 0.0, "os dons das histórias contam")
	# família
	_companhia(eu)
	Cidades.tomar(m, m.pov_de("Porto Mirtos"))
	m.relacao[6] = 80.0
	eu.ouro = 5000
	var tent := 0
	while (m.familia["par"] as Dictionary).is_empty() and tent < 20:
		m.familia["pediu"] = -99
		m.relacao[6] = 80.0
		Dinastia.pedir(m, 6, 0)
		tent += 1
	_certo(6 in m.aliados, "casamento com Aldermar à %dª, e aliança" % tent)
	for _d in 160:
		m.hora += 24.0
		Dinastia.dia(m)
	var fs: Array = m.familia["filhos"]
	_certo(fs.size() > 0 and Dinastia.idade(m, fs[0]) >= 18, "%d filhos, o mais velho com %d anos" % [fs.size(), Dinastia.idade(m, fs[0]) if not fs.is_empty() else 0])
	if not fs.is_empty():
		Dinastia.educar(m, 0, "espada")
		var g0 := Dinastia.ef(m, "golpe")
		_certo(g0 > 0.0, "o herdeiro aprendeu armas")
		for _k in 3:
			Dinastia.ferir(m)
		_certo(m.familia["chefe"] != "" and not m.gloria.get("fim", false), "à terceira ferida, manda %s" % m.familia["chefe"])
	m.familia = Dinastia.nova()
	for _k2 in 3:
		Dinastia.ferir(m)
	_certo(m.familia["regente"], "sem herdeiro, fica %s" % m.familia["chefe"])
	for _k3 in 3:
		Dinastia.ferir(m)
	_certo(m.gloria.get("fim", false), "à segunda, acaba a campanha")
	m.gloria = {}
	# espiões
	m.explorado.fill(255)
	var conta := {"planos": 0, "porta": 0, "boatos": 0, "cofre": 0}
	var alvo := m.pov_de("Atalaia de Ribamar")
	for q2: String in conta:
		for _t in 30:
			m.herois["xica"]["ferido"] = 0.0
			m.espia = {}
			var antes := m.pontos.duplicate()
			eu.ouro = 3000
			if not Espias.mandar(m, alvo, q2):
				_certo(false, "mandar a Xica: " + q2)
				break
			m.hora = float(m.espia["ate"]) + 0.1
			Espias.hora(m)
			if float(m.herois["xica"]["ferido"]) <= 0.0:
				conta[q2] += 1
			m.pontos = antes
			m.guerras = [1 * 16 + 6]
	_certo(conta.values().all(func(n: int) -> bool: return n > 5 and n < 30), "ofícios da Xica em 30: %s" % str(conta))
	m.espiado[alvo] = m.hora + 50.0
	_certo(Espias.porta_aberta(m, alvo), "a porta comprada fica aberta")
	# defesa: tu do lado de dentro
	for caso: Array in [["Porto Mirtos", true, 260], ["Porto Mirtos", false, 200], ["Torre de Aldermar", true, 420]]:
		var i := m.pov_de(caso[0])
		_companhia(eu)
		Cidades.tomar(m, i)
		m.pov[i]["guarda"] = 170.0
		m.hostes = m.hostes.filter(func(h: Hoste) -> bool: return h.lado == 0)
		m.encontro = {}
		eu.em_pov = i if caso[1] else -1
		var n := int(caso[2])
		var h := m.nova_hoste(1, "Hoste de Korvath", m.porta(i).x, m.porta(i).y, [["general", 0, 18], ["pesada", 0, roundi(n * 0.35)], ["lanceiros", 0, roundi(n * 0.35)], ["arqueiros", 0, roundi(n * 0.3)]])
		h.ia_alvo = i
		m.relacao[1] = -90.0
		_certo(Cidades.cercador(m, i) == h, "sabe-se quem cerca")
		Cidades.defender(m, i, h)
		var g := m.hoste(int(m.encontro["a"]))
		var cen := Cenarios.de_encontro(m, g, h, 1, 77)
		var b := Batalha.criar(cen, {"dificuldade": 1, "semente": 5, "ia_jogador": "defender"})
		b.comecar()
		var verteu := 0
		while not b.acabou and b.tempo < 1200.0:
			b.passo(1.0 / 60.0)
			for ev in b.eventos:
				if ev["tipo"] == "oleo":
					verteu += 1
			b.eventos.clear()
		print("  defesa de %s (%s): %d contra %d · vencedor %d aos %d s · perdas %d/%d · óleo %d vezes" % [caso[0], "companhia dentro" if caso[1] else "só a guarnição", b.homens_inicio[0], b.homens_inicio[1], b.vencedor, b.tempo, b.perdas[0], b.perdas[1], verteu])
		_certo(b.acabou, "a defesa acaba")
		var k := 0
		for lado in 2:
			for sp: Dictionary in cen["exercitos"][lado]:
				(g if lado == 0 else h).unidades[int(sp["ref"])]["homens"] = b.unidades[k].homens
				k += 1
		var antes2 := eu.homens()
		m.depois_da_batalha(b.vencedor)
		_certo((int(m.pov[i]["lado"]) == 0) == (b.vencedor == 0) and m.defesa.is_empty() and m.encontro.is_empty() and m.hoste(g.id) == null, "a cidade fica com quem ganhou; a companhia passou de %d para %d" % [antes2, eu.homens()])
		b.libertar()
	# o dragão
	m.dragao = Dragao.novo(m)
	m.dragao["prox"] = 0.0
	for _q in 400:
		m.hora += 0.25
		Dragao.hora(m, 0.25)
	_certo(m.dragao["fase"] == "dorme", "o dragão não acorda sozinho")
	Dragao.chamar(m)
	var fogos := 0
	var fases := {}
	for _h in 24 * 40 * 4:
		m.hora += 0.25
		Dragao.hora(m, 0.25)
		fases[m.dragao["fase"]] = true
		if float(m.dragao["fogo"]) == m.hora:
			fogos += 1
	_certo(fases.has("sinais") and fases.has("voa") and fases.has("pousa") and fogos > 3, "o dragão acordou e queimou %d terras em 40 dias" % fogos)
	var cov := m.hoste(int(m.dragao["hoste"]))
	eu.x = Dragao.COVIL.x
	eu.y = Dragao.COVIL.y + 120.0
	eu.em_pov = -1
	_certo(TerrenoMundo.custo(cov.x, cov.y) > 0.0 and TerrenoMundo.massa(cov.x, cov.y) == TerrenoMundo.massa(m.porta(m.pov_de("Vale Fundo")).x, m.porta(m.pov_de("Vale Fundo")).y), "chega-se ao covil a pé")
	for sem in 3:
		_companhia(eu)
		eu.unidades.append({"tipo": "arqueiros", "nome": "Arqueiros", "homens": 64, "max": 64})
		m.encontro = {"a": eu.id, "b": cov.id, "quem": 0, "mar": false}
		var c2 := Cenarios.de_encontro(m, eu, cov, 0, 90 + sem)
		var b2 := Batalha.criar(c2, {"dificuldade": 1, "semente": 3 + sem, "ia_jogador": "atacar"})
		b2.comecar()
		while not b2.acabou and b2.tempo < 1200.0:
			b2.passo(1.0 / 60.0)
			b2.eventos.clear()
		print("  covil: %d contra %d e o dragão · vencedor %d aos %d s · perdas %d/%d · vida do dragão %d (%s)" % [b2.homens_inicio[0], b2.homens_inicio[1], b2.vencedor, b2.tempo, b2.perdas[0], b2.perdas[1], b2.fera["vida"], b2.fera["fase"]])
		_certo(b2.acabou, "a caça acaba")
		b2.libertar()
	m.encontro["dragao"] = 0.0
	m.depois_da_batalha(0)
	_certo(m.dragao["fase"] == "morto", "dragão morto, tesouro ganho")
	# vitórias
	m.gloria = {"doge": 3}
	Vitoria.dia(m)
	_certo(m.gloria["ganhou"] == "doge", "ganha-se como doge")
	m.gloria = {}
	for nome: String in ["Korvath", "Helara", "Nefaris", "Shenhai", "Torre de Aldermar"]:
		Cidades.tomar(m, m.pov_de(nome))
	Vitoria.dia(m)
	_certo(m.gloria["ganhou"] == "conquista", "ganha-se pela conquista")
	m.gloria = {}
	_certo(Guia.atual(m) >= 0, "o guia vai no passo %d" % Guia.atual(m))
	m._ver(0.0)
	Contas.ligar(m)
	var d := m.para_dic()
	var m2 := Mundo.de_dic(bytes_to_var(var_to_bytes(d)))
	_certo(m2 != null and var_to_str(m2.para_dic()) == var_to_str(d), "guardar e carregar tudo o que é novo")
	if m2 != null:
		var dd := m2.para_dic()
		for kk: String in d:
			if var_to_str(d[kk]) != var_to_str(dd[kk]):
				if kk == "hostes":
					for hi in (d[kk] as Array).size():
						for hk: String in d[kk][hi]:
							if var_to_str(d[kk][hi][hk]) != var_to_str(dd[kk][hi][hk]):
								print("    hoste ", hi, " ", hk, " ", var_to_str(d[kk][hi][hk]), " / ", var_to_str(dd[kk][hi][hk]))
				print("    diferente: ", kk, " ", var_to_str(d[kk]).left(300), " / ", var_to_str(dd[kk]).left(300))
	var d5 := d.duplicate(true)
	d5["versao"] = 5
	for k5: String in ["familia", "gloria", "espia", "espiado", "dragao", "defesa"]:
		d5.erase(k5)
	var m5 := Mundo.de_dic(d5)
	_certo(m5 != null and not m5.familia.is_empty() and not m5.dragao.is_empty(), "as campanhas da versão anterior ainda abrem")
	quit()
