class_name Cartas
extends RefCounted
## As cartas que os reis te mandam, fechadas com lacre. Podes aceitar, recusar, queimar, ou deixar a Xica
## falsificar a resposta: se correr bem, dois reinos ficam em guerra e ninguém sabe porquê.
## m.cartas: [{r, tipo, dia, ate, e (outro reino), o (ouro), i (povoação), aberta}]   m.promessas: [{t, r, e, i, ate}]

const VIVE := 5            ## dias até uma carta sem resposta contar como má educação

const T := {
	"amizade": {"tit": "Uma mão estendida", "txt": "Dizem-me que és gente séria. Manda-me %d de ouro para a festa da colheita, e a minha casa será a tua.",
		"sim": "Manda o ouro", "nao": "Agora não posso"},
	"tributo": {"tit": "O que me deves", "txt": "As estradas por onde andas são minhas. Quero %d de ouro, ou mando os meus homens buscá-lo.",
		"sim": "Paga", "nao": "Que venham"},
	"socorro": {"tit": "Socorro", "txt": "Os exércitos de %s entraram nas minhas terras. Vence um deles em cinco dias e serás pago como um príncipe.",
		"sim": "Dou a minha palavra", "nao": "Não é a minha guerra"},
	"casar": {"tit": "Uma proposta de casamento", "txt": "Tenho em casa quem precise de par, e tu precisas de um nome. %s aceita-te, e não peço dote.",
		"sim": "Aceito", "nao": "O meu coração tem dono"},
	"comercio": {"tit": "Negócios", "txt": "Os meus mercadores querem alguém de confiança em %s. A casa é tua, se disseres que sim. Os outros vão ter inveja.",
		"sim": "Fico com a casa", "nao": "Já tenho que chegue"},
	"paz": {"tit": "Chega de sangue", "txt": "Já enterrei gente a mais por tua causa. Manda %d de ouro para as viúvas, e isto acaba hoje.",
		"sim": "Paz", "nao": "Ainda não"},
	"segredo": {"tit": "Queima depois de ler", "txt": "Pago %d de ouro por um favor pequeno: que se saiba em %s que o rei deles é um cobarde. Ninguém dirá que fui eu.",
		"sim": "Fica entre nós", "nao": "Não faço isso"},
	"convite": {"tit": "Um lugar à mesa", "txt": "Há festa em %s nos próximos quatro dias. Vem, come, e deixa-te ver ao meu lado.",
		"sim": "Lá estarei", "nao": "Tenho batalhas"},
}


## Uma vez por dia: chega correio, e o que ficou sem resposta estraga-se.
static func dia(m: Mundo) -> void:
	for i in range(m.cartas.size() - 1, -1, -1):
		var c: Dictionary = m.cartas[i]
		if m.dia() > int(c["ate"]):
			m.cartas.remove_at(i)
			m.mudar_relacao(int(c["r"]), -4.0)
			m._ev({"tipo": "carta", "ic": "scroll-quill", "lado": 1, "texto": m.L("%s esperou pela tua resposta. Já não espera.") % m.L(Mundo.REINOS[int(c["r"])]["curto"])})
	for j in range(m.promessas.size() - 1, -1, -1):
		var p: Dictionary = m.promessas[j]
		if m.dia() > int(p["ate"]):
			m.promessas.remove_at(j)
			m.mudar_relacao(int(p["r"]), -14.0)
			m._ev({"tipo": "carta", "ic": "scroll-quill", "lado": 1, "texto": m.L("Faltaste à palavra que deste a %s.") % m.L(Mundo.REINOS[int(p["r"])]["curto"])})
	if m.dia() < 2 or m.dia() < int(m.gloria.get("prox_carta", 0)) or m.cartas.size() >= 3:
		return
	var nova := _escrever(m)
	if not nova.is_empty():
		m.cartas.append(nova)
		m.gloria["prox_carta"] = m.dia() + m.rng.randi_range(1, 2)
		m._ev({"tipo": "carta", "ic": "scroll-quill", "carta": true, "texto": m.L("Chegou uma carta com o lacre de %s.") % m.L(Mundo.REINOS[int(nova["r"])]["curto"])})


static func _escrever(m: Mundo) -> Dictionary:
	var ops := []
	for r in range(1, 8):
		var rel := m.relacao[r]
		var guerra := m.em_guerra(0, r)
		var c := {"r": r, "dia": m.dia(), "ate": m.dia() + VIVE, "aberta": false, "e": 0, "o": 0, "i": -1}
		if guerra:
			if r != m.jurado and m.jurado == 0:
				ops.append(c.merged({"tipo": "paz", "o": 200 + m.dia() * 15}, true))
			continue
		if rel > -5.0:
			ops.append(c.merged({"tipo": "amizade", "o": 80 + m.dia() * 8}, true))
			var terras := range(m.pov.size()).filter(func(i: int) -> bool: return int(m.pov[i]["lado"]) == r and m.pov[i]["tipo"] != "aldeia" and TerrenoMundo.massa(m.porta(i).x, m.porta(i).y) == TerrenoMundo.massa(m.jogador().x, m.jogador().y))
			if not terras.is_empty():
				ops.append(c.merged({"tipo": "convite", "i": terras[m.rng.randi() % terras.size()]}, true))
		if rel < 0.0 and rel > -30.0:
			ops.append(c.merged({"tipo": "tributo", "o": 120 + m.dia() * 12}, true))
		for e in range(1, 8):
			if e != r and m.guerras.has(mini(r, e) * 16 + maxi(r, e)):
				ops.append(c.merged({"tipo": "socorro", "e": e, "o": 350 + m.dia() * 20}, true))
		for v: Array in Mundo.VIZINHOS:
			if r in v and rel > -10.0:
				ops.append(c.merged({"tipo": "segredo", "e": int(v[0]) if int(v[1]) == r else int(v[1]), "o": 220 + m.dia() * 10}, true))
		if rel > 12.0 and (m.familia["par"] as Dictionary).is_empty() and not Cidades.minhas(m).is_empty():
			ops.append(c.merged({"tipo": "casar", "o": m.rng.randi() % 2}, true))
		if rel > 8.0:
			for k in m.zonas.size():
				if int(m.zonas[k]["dono"]) == r and int(m.feitorias.get(k, 0)) == 0:
					ops.append(c.merged({"tipo": "comercio", "i": k}, true))
					break
	ops = ops.filter(func(o: Dictionary) -> bool: return not m.cartas.any(func(q: Dictionary) -> bool: return q["r"] == o["r"]) and m.gloria.get("ult_carta", "") != o["tipo"])
	if ops.is_empty():
		return {}
	var x: Dictionary = ops[m.rng.randi() % ops.size()]
	m.gloria["ult_carta"] = x["tipo"]
	return x


static func texto(m: Mundo, c: Dictionary) -> String:
	var s := m.L(T[c["tipo"]]["txt"])
	match String(c["tipo"]):
		"amizade", "tributo", "paz":
			return s % int(c["o"])
		"socorro":
			return s % m.L(Mundo.REINOS[int(c["e"])]["curto"])
		"casar":
			return s % Dinastia.NOIVOS[int(c["r"])]["q"][int(c["o"])]
		"comercio":
			return s % m.L(Geografia.ZONAS[int(c["i"])]["nome"])
		"segredo":
			return s % [int(c["o"]), m.L(Mundo.REINOS[int(c["e"])]["curto"])]
		_:
			return s % m.L(m.pov[int(c["i"])]["nome"])


## O que acontece se aceitares, em poucas palavras.
static func promete(m: Mundo, c: Dictionary) -> String:
	match String(c["tipo"]):
		"amizade":
			return m.L("Pagas %d. Ficam a gostar muito mais de ti.") % int(c["o"])
		"tributo":
			return m.L("Pagas %d e deixam-te em paz.") % int(c["o"])
		"paz":
			return m.L("Pagas %d e a guerra acaba.") % int(c["o"])
		"socorro":
			return m.L("Vence um exército deles em 5 dias: %d de ouro.") % int(c["o"])
		"casar":
			return m.L("Casas e ficam aliados.")
		"comercio":
			return m.L("Uma feitoria de graça.")
		"segredo":
			return m.L("Recebes %d. O outro reino fica zangado contigo.") % int(c["o"])
		_:
			return m.L("Vai lá em 4 dias: moral, amizade e um presente.")


static func pode_aceitar(m: Mundo, c: Dictionary) -> bool:
	if c["tipo"] in ["amizade", "tributo", "paz"]:
		return m.jogador().ouro >= int(c["o"])
	return c["tipo"] != "casar" or (m.familia["par"] as Dictionary).is_empty()


static func aceitar(m: Mundo, c: Dictionary) -> void:
	var r := int(c["r"])
	var o := int(c["o"])
	var eu := m.jogador()
	m.cartas.erase(c)
	match String(c["tipo"]):
		"amizade":
			eu.ouro -= o
			m.mudar_relacao(r, 16.0)
		"tributo":
			eu.ouro -= o
			m.mudar_relacao(r, 12.0)
		"paz":
			eu.ouro -= o
			m.relacao[r] = maxf(m.relacao[r], -8.0)
			Cronica.nota(m, "paz", "Paz com %s", "Acabou a guerra. Custou %d de ouro, e ninguém achou caro.", [Mundo.REINOS[r]["curto"]], [o])
		"socorro":
			m.promessas.append({"t": "socorro", "r": r, "e": int(c["e"]), "ate": m.dia() + 5, "o": o})
			m.mudar_relacao(r, 4.0)
		"casar":
			m.familia["par"] = {"nome": Dinastia.NOIVOS[r]["q"][o], "r": r, "desde": m.hora}
			Dinastia._unir(m, r)
			m._ev({"tipo": "familia", "ic": "hearts", "casou": true, "texto": m.L("Casaste com %s, de %s! Houve festa três dias, e os dois reinos são agora aliados.") % [Dinastia.NOIVOS[r]["q"][o], m.L(Mundo.REINOS[r]["curto"])]})
		"comercio":
			m.feitorias[int(c["i"])] = 1
			for v: Array in Mundo.VIZINHOS:
				if r in v:
					m.mudar_relacao(int(v[0]) if int(v[1]) == r else int(v[1]), -4.0)
			Cidades.contas_do_comercio(m)
		"segredo":
			eu.ouro += o
			m.mudar_relacao(int(c["e"]), -12.0)
			m.mudar_relacao(r, 7.0)
		"convite":
			m.promessas.append({"t": "convite", "r": r, "i": int(c["i"]), "ate": m.dia() + 4})
			m.mudar_relacao(r, 2.0)


static func recusar(m: Mundo, c: Dictionary) -> void:
	m.cartas.erase(c)
	m.mudar_relacao(int(c["r"]), -9.0 if c["tipo"] == "tributo" else -2.0)


## Queimar: eles ofendem-se, a tua gente gosta.
static func queimar(m: Mundo, c: Dictionary) -> void:
	m.cartas.erase(c)
	m.mudar_relacao(int(c["r"]), -14.0)
	Saber.juntar(m, "cul", 8.0)
	for id: String in m.herois:
		m.herois[id]["leal"] = minf(100.0, float(m.herois[id]["leal"]) + 1.5)
	m._ev({"tipo": "carta", "ic": "fire", "lado": 1, "texto": m.L("A carta de %s ardeu à frente de toda a gente. A companhia bateu palmas.") % m.L(Mundo.REINOS[int(c["r"])]["curto"])})


## Com quem se pode arranjar uma guerra a partir desta carta (0 se com ninguém).
static func vitima(m: Mundo, c: Dictionary) -> int:
	var r := int(c["r"])
	for v: Array in Mundo.VIZINHOS:
		if r in v and not m.guerras.has(int(v[0]) * 16 + int(v[1])):
			return int(v[0]) if int(v[1]) == r else int(v[1])
	return 0


static func hipotese(m: Mundo) -> float:
	return clampf(0.45 + 0.05 * int(m.herois["xica"]["n"]) + float(m.herois["xica"]["leal"]) * 0.002 + Missoes.ef(m, "espia_h"), 0.1, 0.92) if m.herois.has("xica") else 0.0


static func falsificar(m: Mundo, c: Dictionary) -> bool:
	var r := int(c["r"])
	var e := vitima(m, c)
	m.cartas.erase(c)
	if e == 0 or not Espias.pode(m):
		return false
	Herois.aprender_um(m, "xica", 25.0)
	if m.rng.randf() < hipotese(m):
		m.guerras.append(mini(r, e) * 16 + maxi(r, e))
		Herois.viu(m, "corso", 6.0)
		m._ev({"tipo": "guerra", "ic": "drama-masks", "falsa": true, "texto": m.L("A Xica respondeu com a letra de outro rei. %s e %s estão em guerra, e ninguém percebe porquê.") % [m.L(Mundo.REINOS[r]["curto"]), m.L(Mundo.REINOS[e]["curto"])]})
		return true
	m.mudar_relacao(r, -18.0)
	m.mudar_relacao(e, -18.0)
	m.herois["xica"]["ferido"] = 4.0
	m._ev({"tipo": "espia", "ic": "drama-masks", "lado": 1, "texto": m.L("Reconheceram a letra da Xica. %s e %s estão furiosos, os dois contigo.") % [m.L(Mundo.REINOS[r]["curto"]), m.L(Mundo.REINOS[e]["curto"])]})
	return false


## Venceste alguém: cumpre-se a palavra dada?
static func venceu(m: Mundo, eles: Hoste) -> void:
	for i in range(m.promessas.size() - 1, -1, -1):
		var p: Dictionary = m.promessas[i]
		if p["t"] == "socorro" and eles.lado == int(p["e"]) and eles.classe in ["hoste", "guarnicao"]:
			m.promessas.remove_at(i)
			m.jogador().ouro += int(p["o"])
			m.mudar_relacao(int(p["r"]), 22.0)
			m._ev({"tipo": "carta", "ic": "coins", "texto": m.L("Palavra cumprida. %s mandou %d de ouro e um abraço.") % [m.L(Mundo.REINOS[int(p["r"])]["curto"]), int(p["o"])]})


static func chegou(m: Mundo, i: int) -> void:
	for k in range(m.promessas.size() - 1, -1, -1):
		var p: Dictionary = m.promessas[k]
		if p["t"] == "convite" and int(p["i"]) == i:
			m.promessas.remove_at(k)
			m.mudar_relacao(int(p["r"]), 16.0)
			m.bencaos["coragem"] = maxf(float(m.bencaos.get("coragem", 0.0)), m.hora + 24.0)
			m.jogador().ouro += 120
			Herois.viu(m, "festa", 8.0)
			m._ev({"tipo": "carta", "ic": "lyre", "texto": m.L("A festa em %s durou até de manhã. Saíste de lá com amigos, uma bolsa e dor de cabeça.") % m.L(m.pov[i]["nome"])})
