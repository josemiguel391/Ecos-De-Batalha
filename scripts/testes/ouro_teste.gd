extends SceneTree
## O ouro, os trabalhos, o rasto, as provas, os troféus e os protetores (0.13).
##     godot --headless --path . -s res://scripts/testes/ouro_teste.gd


func _certo(sim: bool, o_que: String) -> void:
	if sim:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


func _init() -> void:
	var m := Mundo.criar(21)
	var eu := m.jogador()
	var casa := m.pov_de("Vale Fundo")
	# --- soldos
	eu.unidades.append({"tipo": "lanceiros", "nome": "L", "homens": 20, "max": 90})
	_certo(Comercio.soldos(eu, m) == 0, "nos primeiros dias não há soldo")
	m.hora = 24.0 * 5
	m.passo(0.5)
	m.gloria.erase("contas")
	var pq := Comercio.soldos(eu, m)
	eu.unidades[-1]["homens"] = 180
	var gd := Comercio.soldos(eu, m)
	_certo(pq > 0 and pq < 20 and gd > pq * 12, "20 lanceiros custam %d por dia, 180 custam %d" % [pq, gd])
	eu.unidades[-1]["homens"] = 40
	# --- contas: o que se aponta bate certo com a arca
	Contas.ligar(m)
	Contas.hoje.clear()
	var antes := eu.ouro
	Trabalhos.fazer_biscate(m, casa)
	_certo(eu.ouro > antes and not Trabalhos.pode_biscate(m, casa), "um biscate paga %d, uma vez por dia" % (eu.ouro - antes))
	Comercio.comprar(m, casa, "trigo", 3)
	Comercio.alistar(m, casa, Comercio.tropas_de(m, casa)[0], 5)
	eu.ouro -= 7
	var soma := 0
	for k: String in Contas.hoje:
		soma += int(Contas.hoje[k])
	_certo(soma == eu.ouro - antes and Contas.hoje.has("biscates") and Contas.hoje.has("mercado") and Contas.hoje.has("gente") and int(Contas.hoje["outras"]) == -7, "o livro bate certo com a arca: %s" % Contas.hoje)
	var o1 := eu.ouro
	m._dia_novo()
	_certo((m.gloria["contas"] as Array).size() == 1 and eu.ouro < o1 and Contas.chega(m) > 0, "o dia fecha-se no livro; o ouro chega para %d dias" % Contas.chega(m))
	# --- notícias
	Trabalhos.noticias(m, casa)
	var j := 0
	while j == casa or int(m.pov[j]["lado"]) == 0:
		j += 1
	var o2 := eu.ouro
	Trabalhos.noticias(m, j)
	Trabalhos.noticias(m, j)
	_certo(eu.ouro - o2 in [20, 35, 60], "as notícias pagam-se uma vez")
	# --- trabalhos: cada papel uma vez; a caça tem sempre um sítio
	m.gloria["sem_guia"] = true
	var cacas := 0
	for i in m.pov.size():
		for t in Trabalhos.lista(m, i):
			if t["tipo"] != "caca" or m.gloria.get("tirados", {}).has(str(i)):
				continue
			Trabalhos.aceitar(m, t)
			cacas += 1
			var h := m.hoste(int(m.trabalho["hoste"]))
			h.a_vista = false
			if Trabalhos.onde(m, m.trabalho).distance_to(Vector2(h.x, h.y)) > 200.0 or Trabalhos.w_visto(m, m.trabalho) == "" or Trabalhos.descrever(m, m.trabalho).contains("%"):
				_certo(false, "último sítio de %s" % h.nome)
			if Trabalhos.lista(m, i).any(func(t2: Dictionary) -> bool: return t2["tipo"] == "caca"):
				_certo(false, "o papel voltou à parede")
			# foram-se embora: ao chegar lá, há rasto novo
			var velho := Vector2(m.trabalho["vx"], m.trabalho["vy"])
			h.x += 900.0
			eu.x = velho.x
			eu.y = velho.y
			Trabalhos.hora(m, eu)
			if Trabalhos.onde(m, m.trabalho).distance_to(Vector2(h.x, h.y)) > 60.0:
				_certo(false, "rasto fresco")
			m.trabalho = {}
	_certo(cacas > 5, "%d caças, todas com um último sítio e rasto fresco" % cacas)
	# --- o rasto até ao covil
	var mr := Mundo.criar(4)
	mr.hora = 24.0 * 6
	mr.vencidas = 2
	var com := 0
	for i2 in mr.pov.size():
		mr.gloria.erase("rasto")
		Covis.ouvir(mr, i2)
		com += 1 if mr.gloria.has("rasto") else 0
	_certo(com >= 6, "em %d povoações fala-se de pegadas" % com)
	mr.gloria.erase("rasto")
	var ix := 0
	while not mr.gloria.has("rasto"):
		Covis.ouvir(mr, ix)
		ix += 1
	var er := mr.jogador()
	for _p in 2:
		er.x = Covis.rasto_onde(mr).x
		er.y = Covis.rasto_onde(mr).y
		Covis.hora(mr, er)
	var kr := int(mr.gloria["rasto"]["k"])
	_certo(int(mr.gloria["rasto"]["n"]) == 2 and Covis.rasto_onde(mr).distance_to(Covis.onde(mr, kr)) < 1.0, "dois sinais levam ao covil")
	er.x = Covis.onde(mr, kr).x
	er.y = Covis.onde(mr, kr).y
	Covis.hora(mr, er)
	_certo(mr.cena.get("id", "") == "covil", "e a besta está lá")
	# --- todas as provas se conseguem passar
	for b: String in Covis.PROVAS:
		_certo((Covis.PROVAS[b] as Array).size() == 3 and Trofeus.T.has(b), "%s: três provas e um troféu" % b)
		for p: Array in Covis.PROVAS[b]:
			if p[0] == "bem" and not Comercio.BENS.has(p[1]):
				_certo(false, "mercadoria %s" % p[1])
	for k2 in Covis.C.size():
		var mp := Mundo.criar(3)
		var ep := mp.jogador()
		ep.unidades.append({"tipo": "pesada", "nome": "P", "homens": 60, "max": 90})
		for v in 3:
			mp.hora = floorf(mp.hora / 24.0) * 24.0 + 25.0
			mp.vencidas += 3
			ep.ouro = 2000
			for bm: String in Comercio.BENS:
				ep.carga[bm] = 12
			mp.cena = {"id": "covil", "p": "ini", "k": k2}
			var q := Estrada.cena(mp)
			if not q["op"][0]["pode"]:
				_certo(false, "covil %d, prova %d: %s" % [k2, v + 1, q["op"][0]["nota"]])
			(q["op"][0]["faz"] as Callable).call()
		if Colossos.meus(mp).size() != 1:
			_certo(false, "covil %d: a besta não veio" % k2)
	_certo(true, "os %d covis domam-se em três provas" % Covis.C.size())
	# --- ninguém vende bestas
	var vende := false
	for i3 in m.pov.size():
		for tc: String in Colossos.ha(m, i3):
			vende = vende or tc in Colossos.BICHOS
	_certo(not vende, "nenhuma cidade vende bestas")
	# --- protetores: ferido, vencido, aceita ou recusa
	for n: String in Protetores.P:
		_certo(m.pov_de(n) >= 0 and m.pov[m.pov_de(n)]["tipo"] == "cidade", "%s tem %s" % [n, Protetores.P[n]["nome"]])
	var mk := Mundo.criar(9)
	var kv := mk.pov_de("Korvath")
	var g := Cidades.guarnicao(mk, kv, 1.0)
	_certo(g.unidades.any(func(u: Dictionary) -> bool: return u.get("protege", false)), "o protetor está na muralha")
	var foi := {}
	for s in 30:
		var ms := Mundo.criar(9)
		ms.rng.seed = s * 77
		Protetores.estado(ms, kv)["vida"] = 1 + s * 4
		Cidades.tomar(ms, kv)
		Protetores.conquistada(ms, kv)
		foi[ms.cena["p"]] = int(foi.get(ms.cena["p"], 0)) + 1
		var q2 := Estrada.cena(ms)
		(q2["op"][0]["faz"] as Callable).call()
		if foi.size() == 2 and ms.encontro.is_empty() and not Protetores.ha(ms, kv):
			_certo(false, "quem aceita fica a guardar")
	_certo(foi.size() == 2, "uns aceitam, outros recusam: %s" % foi)
	var mf := Mundo.criar(9)
	for u2: Dictionary in g.unidades:
		if u2.get("protege", false):
			u2["homens"] = 40
	Protetores.ficou(mf, kv, g, false)
	_certo(int(Protetores.estado(mf, kv)["vida"]) == 40, "a ferida fica")
	Protetores.dia(mf)
	_certo(int(Protetores.estado(mf, kv)["vida"]) > 40, "e sara devagar")
	for u3: Dictionary in g.unidades:
		if u3.get("protege", false):
			u3["homens"] = 0
	Protetores.ficou(mf, kv, g, true)
	_certo(not Protetores.ha(mf, kv) and Trofeus.tem(mf, "golem"), "se morrer na muralha, ficas com o troféu")
	# --- um protetor que recusa luta-se e acaba
	Trofeus.ef(mf, "golpe")
	quit()
