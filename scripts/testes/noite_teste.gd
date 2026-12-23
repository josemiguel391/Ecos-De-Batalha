extends SceneTree
## Veteranos, noite, emboscadas, lama e torneios.
## Correr: godot --headless --path . -s res://scripts/testes/noite_teste.gd

func certo(ok: bool, txt: String) -> void:
	if ok:
		print("certo: ", txt)
	else:
		push_error("falhou: " + txt)
		print("SCRIPT ERROR falhou: ", txt)


func _companhia(m: Mundo) -> Hoste:
	var eu := m.jogador()
	eu.unidades = eu.unidades.filter(func(u: Dictionary) -> bool: return u["tipo"] == "general")
	for tt: String in ["lanceiros", "pesada", "arqueiros", "cavalaria"]:
		eu.unidades.append({"tipo": tt, "nome": Tipos.de(tt).nome, "homens": 60, "max": 90})
	return eu


## Joga uma batalha inteira com o computador dos dois lados. Devolve a batalha.
func _jogar(cen: Dictionary, sem: int, ate: float = 420.0) -> Batalha:
	var b := Batalha.criar(cen, {"dificuldade": 1, "semente": sem})
	b.ia[0] = IA.new(b, 0, "atacar", 1)
	b.comecar()
	while not b.acabou and b.tempo < ate:
		b.passo(1.0 / 30.0)
	return b


func _initialize() -> void:
	var m := Mundo.criar(4242)
	var eu := _companhia(m)
	m.hora = 24.0 * 4 + 23.0
	certo(m.noite_agora() > 0.9, "às onze é noite")
	var h := m.nova_hoste(Mundo.BANDIDOS, "Os da serra", eu.x + 30.0, eu.y - 20.0, [["levas", 0, 90], ["lanceiros", 0, 90], ["arqueiros", 0, 50], ["cavalaria", 0, 40]])
	m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
	var hip := m.hipotese_emboscada()
	certo(hip > 0.2 and hip < 0.95, "a hipótese de emboscada é %d%%" % roundi(hip * 100))
	# de dia, de noite, emboscada tua e emboscada deles
	var saldo := {}
	for qual: String in ["dia", "noite", "tua", "deles"]:
		var g := 0
		var perdas := 0
		var alarmes := 0
		var sustos := 0
		var dur := 0.0
		for s in 6:
			m.hora = 24.0 * 4 + (12.0 if qual == "dia" else 23.0)
			m.encontro = {"a": eu.id, "b": h.id, "quem": 1 if qual == "deles" else 0, "mar": false}
			if qual == "tua":
				m.encontro["emboscada"] = 0
			elif qual == "deles":
				m.encontro["emboscada"] = 1
			var c := Cenarios.de_encontro(m, eu, h, int(m.encontro["quem"]), 100 + s)
			c["ceu"] = "limpo"
			c["terreno"].erase("lamas")
			var b := Batalha.criar(c, {"dificuldade": 1, "semente": s})
			b.ia[0] = IA.new(b, 0, "atacar" if qual != "deles" else "defender", 1)
			if qual == "tua":
				# chega-se perto em linha, devagar, e só depois se ataca
				b.ia[0] = null
				for u in b.unidades:
					if u.lado == 0:
						b.mandar_mover(u, u.x, (300.0 if u.papel == "linha" else 340.0) if not u.e_general else 420.0)
			b.comecar()
			while not b.acabou and b.tempo < 420.0:
				if b.ia[0] == null and (b.alarme or b.tempo > 75.0):
					b.ia[0] = IA.new(b, 0, "atacar", 1)
				b.passo(1.0 / 30.0)
				for e in b.eventos:
					alarmes += int(e["tipo"] == "alarme")
					sustos += int(e["tipo"] == "susto")
				b.eventos.clear()
			g += int(b.vencedor == 0)
			perdas += b.perdas[0]
			dur += b.tempo
			b.libertar()
		saldo[qual] = [g, perdas / 6, alarmes, sustos, dur / 6.0]
		print("  %s: %d vitórias em 6, %d perdas, %d alarmes, %d sustos, %d s" % [qual, g, perdas / 6, alarmes, sustos, dur / 6.0])
	certo(saldo["tua"][2] == 6, "nas tuas emboscadas há sempre alarme")
	certo(saldo["tua"][3] >= 6, "e gente apanhada às escuras")
	certo(saldo["tua"][1] < saldo["noite"][1], "uma emboscada custa menos gente do que uma batalha às claras")
	certo(saldo["deles"][1] >= saldo["dia"][1], "ser emboscado custa mais")
	certo(saldo["noite"][4] < 400.0, "de noite as batalhas também acabam")
	# lama
	var atolou := 0
	var perdas_l := 0
	for s2 in 6:
		m.hora = 24.0 * 4 + 12.0
		m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
		var c2 := Cenarios.de_encontro(m, eu, h, 0, 200 + s2)
		c2["ceu"] = "trovoada"
		c2["terreno"]["lamas"] = [{"x": 600.0, "y": 470.0, "rx": 260.0, "ry": 100.0, "rot": 0.0}, {"x": 1200.0, "y": 470.0, "rx": 260.0, "ry": 100.0, "rot": 0.0}]
		var b2 := Batalha.criar(c2, {"dificuldade": 1, "semente": s2})
		b2.ia[0] = IA.new(b2, 0, "atacar", 1)
		b2.comecar()
		while not b2.acabou and b2.tempo < 420.0:
			b2.passo(1.0 / 30.0)
			for e2 in b2.eventos:
				atolou += int(e2["tipo"] == "atolou")
			b2.eventos.clear()
		perdas_l += b2.perdas[0]
		b2.libertar()
	print("  lama: %d vezes atolados em 6 batalhas, %d perdas" % [atolou, perdas_l / 6])
	certo(atolou > 0, "os cavalos atolam-se")
	var molhado := 0
	for d in 40:
		m.hora = 24.0 * d + 12.0
		if m.encharcado(eu.x, eu.y) > 0.0:
			molhado += 1
	certo(molhado > 1 and molhado < 30, "há lama em %d de 40 dias" % molhado)
	# veteranos
	m.hora = 24.0 * 5 + 12.0
	var mortos := 0
	var feridos := 0
	for s3 in 14:
		m.gloria["luto"] = []
		m.cena = {}
		for u in eu.unidades:
			u["homens"] = u["max"] if u["tipo"] != "general" else u["homens"]
			if u["tipo"] == "general":
				u["homens"] = 11
		m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
		var c3 := Cenarios.de_encontro(m, eu, h, 0, 300 + s3)
		var b3 := _jogar(c3, s3)
		Veteranos.depois(m, b3, b3.vencedor == 0, "Os da serra")
		b3.libertar()
		m.hora += 26.0
		Veteranos.dia(m)
		Veteranos.dia(m)
	for v in m.vets:
		mortos += int(not v["vivo"])
		feridos += int(not (v["fer"] as Array).is_empty())
	print("  em 14 batalhas: %d com nome, %d mortos, %d feridos, alcunhas %s" % [m.vets.size(), mortos, feridos, m.vets.map(func(v: Dictionary) -> String: return Veteranos.alcunha(m, v)).filter(func(t: String) -> bool: return t != "")])
	certo(m.vets.size() >= 4, "aparecem veteranos")
	certo(mortos > 0 and feridos > 0, "uns morrem e outros ficam marcados")
	certo(Veteranos.vivos(m).size() <= Veteranos.MAX, "nunca há mais do que o limite")
	certo(m.vets.any(func(v: Dictionary) -> bool: return Veteranos.pecas(v) > 1), "apanham armas melhores")
	# o luto, por todas as respostas
	for k in 4:
		var vk := Veteranos.nascer(m, eu.unidades[1], "x")
		if vk.is_empty():
			m.vets.clear()
			vk = Veteranos.nascer(m, eu.unidades[1], "x")
		vk["eq"]["arma"] = 2
		if Veteranos.vivos(m).size() < 2:
			Veteranos.nascer(m, eu.unidades[2], "y")
		m.gloria["luto"] = []
		m.cena = {}
		m.encontro = {}
		eu.no_mar = false
		eu.ouro = 500
		Veteranos.morrer(m, vk, "z")
		Veteranos.hora(m, eu)
		var q := Estrada.cena(m)
		certo(m.cena.get("id", "") == "luto" and (q["op"] as Array).size() >= 3, "luto com %d respostas" % (q["op"] as Array).size())
		var op: Dictionary = q["op"][mini(k, q["op"].size() - 1)]
		(op["faz"] as Callable).call()
		var q2 := Estrada.cena(m)
		(q2["op"][0]["faz"] as Callable).call()
		certo(m.cena.is_empty(), "o luto acaba")
	certo(m.campas.size() >= 1, "há uma campa no mapa")
	# guardar e ler
	var d2: Dictionary = str_to_var(var_to_str(m.para_dic()))
	var m2 := Mundo.de_dic(d2)
	certo(m2 != null and m2.vets.size() == m.vets.size() and m2.campas.size() == m.campas.size(), "guardam-se com a campanha")
	d2["versao"] = 8
	d2.erase("vets")
	d2.erase("campas")
	var m3 := Mundo.de_dic(d2)
	certo(m3 != null and m3.vets.is_empty(), "uma campanha da 0.9 abre")
	# torneio
	var cid := -1
	for i in m.pov.size():
		if m.pov[i]["tipo"] == "cidade":
			cid = i
			break
	var ganhos := 0
	for s4 in 40:
		m.gloria.erase("prox_torneio")
		Torneio.abrir(m, cid)
		certo(Torneio.aberto(m, cid), "torneio aberto") if s4 == 0 else null
		Torneio.entrar(m, cid)
		eu.ouro = 1000
		var qs := Torneio.quem_pode(m)
		var qe := Estrada.cena(m)
		(qe["op"][s4 % qs.size()]["faz"] as Callable).call()
		qe = Estrada.cena(m)
		(qe["op"][s4 % 3]["faz"] as Callable).call()
		var antes := int(m.gloria.get("torneios", 0))
		var guarda := 0
		while not m.cena.is_empty() and guarda < 200:
			guarda += 1
			match String(m.cena["p"]):
				"tabua":
					(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
				"duelo":
					# um jogador razoável: lê bem três em cada quatro
					Estrada.responder(m, int(m.cena["vai"]) if m.rng.randf() < 0.75 else (int(m.cena["vai"]) + 1) % 3)
				"justa":
					if m.cena.has("acabou"):
						Torneio._passar(m, m.cena["acabou"])
					else:
						Torneio.embate(m, 1, absf(m.rng.randfn(0.0, 0.14)))
				_:
					(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
		if guarda >= 200:
			certo(false, "o torneio não acaba: " + str(m.cena))
		ganhos += int(m.gloria.get("torneios", 0)) - antes
	certo(ganhos > 4 and ganhos < 36, "um jogador razoável ganha %d de 40 torneios" % ganhos)
	quit()
