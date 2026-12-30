extends SceneTree
## Monstros, ataques especiais, feitiços, covis, os biomas da Outra Margem e a vida de mercenário.
## Correr: godot --headless --path . -s res://scripts/testes/criaturas_teste.gd

func certo(ok: bool, txt: String) -> void:
	if ok:
		print("certo: ", txt)
	else:
		push_error("falhou: " + txt)
		print("SCRIPT ERROR falhou: ", txt)


func _campo(m: Mundo, meus: Array, deles: Array, sem: int) -> Batalha:
	var eu := m.jogador()
	eu.unidades = eu.unidades.filter(func(u: Dictionary) -> bool: return u["tipo"] == "general")
	for tt: String in ["lanceiros", "pesada", "arqueiros"]:
		eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 80, "max": 90})
	for ch: String in meus:
		eu.unidades.append(Colossos.spec(ch))
	var h := m.nova_hoste(1, "Hoste", eu.x + 40.0, eu.y, [["general", 0, 18], ["pesada", 0, 80], ["lanceiros", 0, 90], ["arqueiros", 0, 60]])
	for ch2: String in deles:
		h.unidades.append(Colossos.spec(ch2))
	m.encontro = {"a": eu.id, "b": h.id, "quem": 1, "mar": false}
	var c := Cenarios.de_encontro(m, eu, h, 1, sem)
	c["ceu"] = "limpo"
	c["noite"] = 0.0
	m.hostes.erase(h)
	m.encontro = {}
	var b := Batalha.criar(c, {"dificuldade": 1, "semente": sem})
	b.comecar()
	return b


func _especiais(m: Mundo) -> void:
	for ch: String in Especiais.E:
		var b := _campo(m, [ch], [], 7)
		var u := Especiais.de_quem(b, "esp_" + ch)
		certo(b.poderes.any(func(p: Dictionary) -> bool: return p["id"] == "esp_" + ch), "%s: o ataque está na barra" % ch)
		var al: Unidade = null
		for x in b.unidades:
			if x.lado == 1 and x.tipo.chave == "pesada":
				al = x
		var longe: float = 200.0 if ch in ["troll", "minotauro", "escorpiao", "grifo"] else 80.0
		b.passo(1.0 / 30.0)
		u.x = al.x
		u.y = al.y + longe
		certo(not Especiais.usar(b, "esp_" + ch, al, Vector2.INF), "%s: no princípio ainda não pode" % ch)
		u.esp_prox = 0.0
		var antes := 0.0
		for x2 in b.unidades:
			if x2.lado == 1:
				antes += x2.homens * 4.0 + x2.moral
		certo(Especiais.usar(b, "esp_" + ch, al, Vector2.INF), "%s: usa-o" % ch)
		for _k in 30 * 5:
			b.passo(1.0 / 30.0)
		var depois := 0.0
		var presos := 0
		for x3 in b.unidades:
			if x3.lado == 1:
				depois += x3.homens * 4.0 + x3.moral
				presos += 1 if x3.gelado > b.tempo else 0
		certo(depois < antes - 8.0, "%s: sentiram-no (%d)" % [ch, roundi(antes - depois)])
		certo(u.fora_ate < b.tempo and b.terreno.agua(u.x, u.y) < 2, "%s: acabou em terra firme" % ch)
		certo(not Especiais.pronto(b, u), "%s: tem de descansar" % ch)
		if ch == "cogumelo":
			certo(presos > 0, "os esporos prendem")


func _batalhas(m: Mundo) -> void:
	# quanto vale cada um: a mesma batalha, com e sem ele, com o computador dos dois lados
	var base := 0
	for s in 6:
		base += _ganha(m, [], [], s)
	print("  sem ninguém: ganhas %d de 6" % base)
	for ch: String in Colossos.ORDEM:
		var com := 0
		var contra := 0
		_usos = 0
		for s2 in 4:
			com += _ganha(m, [ch], [], s2)
			contra += _ganha(m, [], [ch], s2)
		print("  %s: contigo ganhas %d de 4, contra ti %d de 4, especiais %d" % [ch, com, contra, _usos])
		if Especiais.E.has(ch):
			certo(_usos > 0, "%s usa o especial sozinho" % ch)
		certo(com >= contra, "%s: ajuda mais do que estorva" % ch)


var _usos := 0


func _ganha(m: Mundo, meus: Array, deles: Array, s: int) -> int:
	var b := _campo(m, meus, deles, 300 + s)
	b.ia[0] = IA.new(b, 0, "atacar", 1)
	while not b.acabou and b.tempo < 420.0:
		b.passo(1.0 / 30.0)
		for u in b.unidades:
			if u.t_esp == b.tempo:
				_usos += 1
			if is_nan(u.x) or is_nan(u.moral):
				certo(false, "contas estragadas em %s" % u.nome)
	return 1 if b.vencedor == 0 else 0


func _covis(m: Mundo) -> void:
	var eu := m.jogador()
	for k in Covis.C.size():
		var o := Covis.onde(m, k)
		certo(TerrenoMundo.custo(o.x, o.y) > 0.0 and TerrenoMundo.costa(o.x, o.y) > 30.0, "covil %d em terra" % k)
	certo(TerrenoMundo.regiao(Covis.onde(m, 9).x, Covis.onde(m, 9).y) == 5, "o lobisomem vive na Penumbra")
	certo(TerrenoMundo.regiao(Covis.onde(m, 10).x, Covis.onde(m, 10).y) == 4, "o cogumelo vive no bosque dos cogumelos")
	eu.unidades = [{"tipo": "general", "nome": "Tu", "homens": 11, "max": 11}, {"tipo": "pesada", "nome": "Os de sempre", "homens": 90, "max": 90}]
	eu.ouro = 900
	var c9 := Covis.onde(m, 9)
	eu.x = c9.x
	eu.y = c9.y
	m.cena = {}
	m.encontro = {}
	Covis.hora(m, eu)
	certo(m.cena.get("id", "") == "covil" and int(m.cena["k"]) == 9, "chegar ao covil abre a conversa")
	# as três provas do lobisomem: noite, peles, noite
	m.hora = floorf(m.hora / 24.0) * 24.0 + 13.0
	m.cena = {"id": "covil", "p": "ini", "k": 9}
	certo(not bool(Estrada.cena(m)["op"][0]["pode"]), "de dia o lobisomem não quer conversa")
	for v in 3:
		m.hora = floorf(m.hora / 24.0) * 24.0 + 24.0 + 1.0
		eu.carga["peles"] = 3
		m.cena = {"id": "covil", "p": "ini", "k": 9}
		var q := Estrada.cena(m)
		certo(q["bicho"] == "lobo" and bool(q["op"][0]["pode"]), "prova %d (%s)" % [v + 1, q["op"][0]["nota"]])
		(q["op"][0]["faz"] as Callable).call()
	certo(int(eu.carga.get("peles", 0)) == 3, "e as peles gastaram-se só uma vez")
	certo(eu.unidades.any(func(u: Dictionary) -> bool: return u["tipo"] == "lobo"), "à terceira prova vem connosco")
	certo(not Covis.vivo(m, 9), "e o covil fica vazio")
	m.cena = {"id": "covil", "p": "ini", "k": 10}
	(Estrada.cena(m)["op"][1]["faz"] as Callable).call()
	certo(not m.encontro.is_empty(), "também se pode lutar com eles")
	var h := m.hoste(int(m.encontro["b"]))
	certo(h.unidades.size() == 1 and h.unidades[0]["tipo"] == "cogumelo" and h.classe == "covil", "do outro lado está só ele")
	var cn := Cenarios.de_encontro(m, eu, h, 0, 5)
	var b := Batalha.criar(cn, {"dificuldade": 1, "semente": 5})
	b.ia[0] = IA.new(b, 0, "atacar", 1)
	b.comecar()
	while not b.acabou and b.tempo < 420.0:
		b.passo(1.0 / 30.0)
	certo(b.acabou, "a luta com ele acaba (%d s, ganhou o lado %d)" % [int(b.tempo), b.vencedor])
	m.encontro = {}
	m.cena = {}
	certo(Covis.venceu(m, h) and m.cena["p"] == "venceu", "quem ganha volta à conversa")
	(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
	certo(Colossos.meus(m).size() == 1 and Trofeus.tem(m, "cogumelo") and Saber.ef(m, "cura") >= 1.0, "matar dá o troféu, não a besta")
	m.hostes.erase(h)
	m.cena = {}


func _biomas(m: Mundo) -> void:
	var eu := m.jogador()
	var vistos := {}
	for gx in range(19400, 25500, 100):
		for gy in range(700, 14000, 100):
			if TerrenoMundo.costa(gx, gy) > 50.0:
				vistos[TerrenoMundo.regiao(gx, gy)] = int(vistos.get(TerrenoMundo.regiao(gx, gy), 0)) + 1
	for r in 8:
		certo(int(vistos.get(r, 0)) > 25, "a Outra Margem tem o bioma %d (%d quadrados)" % [r, int(vistos.get(r, 0))])
	var p5 := Covis.onde(m, 9)
	certo(Mundo.na_penumbra(p5.x, p5.y) and m.tempo_em(p5.x, p5.y) in ["nevoeiro", "chuva"], "na Penumbra nunca faz sol")
	certo(not Mundo.na_penumbra(5000.0, 5000.0), "e cá não há Penumbra")
	for id: String in ["lanterna", "porta", "concha"]:
		var n := 0
		for k in 9:
			m.cena = {"id": id, "p": "ini"}
			var q := Estrada.cena(m)
			n = (q["op"] as Array).size()
			if k >= n:
				break
			eu.ouro = 500
			(q["op"][k]["faz"] as Callable).call()
			certo(m.cena["p"] == "fim" and String(m.cena["txt"]) != "", "%s, resposta %d" % [id, k])
	m.cena = {}


func _vidas() -> void:
	var m := Mundo.criar(77, 1, {"vida": "mercenario", "nome": "Teresa", "cara": 1, "serviu": 2})
	var eu := m.jogador()
	certo(Vidas.tem(m, "mercenario") and m.herois.size() == 1, "começa-se com a Brites e mais ninguém")
	certo(Vidas.capitulo(m)["tit"] != "", "há um capítulo aberto")
	certo(m.gloria["conto"]["id"] == "mercenario", "e uma cena para o contar")
	for i in 500:
		m.passo(0.25)
		m.eventos.clear()
		m.encontro = {}
		m.cena = {}
	certo(m.dia() > 5, "o tempo passa (dia %d)" % m.dia())
	var d := m.para_dic()
	var m2 := Mundo.de_dic(JSON.parse_string(JSON.stringify(d)))
	certo(m2 != null and m2.pessoa["nome"] == "Teresa", "guarda-se e abre-se com a mesma pessoa")
	var hs := Vidas.herdeiros(m)
	certo(hs.size() > 0, "há quem herde (%d)" % hs.size())
	var nome := String(hs[0]["nome"])
	Vidas.passar(m, hs[0], "velhice")
	certo(m.pessoa["nome"] == nome and m.antes.size() == 1 and m.antes[0]["nome"] == "Teresa", "a bandeira passa para %s e a Teresa fica na lista" % nome)
	certo(m.jogador() != null and eu != null, "a companhia continua")


func _contos() -> void:
	for k: String in Conto.C.keys() + Vidas.CONTOS.keys():
		var c: Dictionary = Conto.C[k] if Conto.C.has(k) else Vidas.CONTOS[k]
		var ok := not (c["p"] as Array).is_empty()
		for p: Dictionary in c["p"]:
			ok = ok and ResourceLoader.exists("res://imagens/lugares/%s.png" % p["onde"]) and String(p["txt"]).length() > 8
		certo(ok, "a cena %s tem tudo" % k)
	for v: String in Vidas.V:
		certo(v == "livre" or Vidas.CONTOS.has(v), "a vida %s tem princípio" % v)
	for b: String in Colossos.ORDEM:
		certo(Conto.C.has(b), "%s tem história" % b)


func _initialize() -> void:
	var m := Mundo.criar(4242)
	_especiais(m)
	_batalhas(m)
	_covis(m)
	_biomas(m)
	_vidas()
	_contos()
	quit()
