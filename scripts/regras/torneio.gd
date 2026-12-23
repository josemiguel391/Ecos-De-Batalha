class_name Torneio
extends RefCounted
## Os torneios das cidades. De tempos a tempos uma cidade levanta uma liça: oito nomes numa tábua, três voltas.
## Primeiro a pé, depois a justa a cavalo, e a final a pé contra o último que sobrar.
## Vai quem tu escolheres: tu, um companheiro ou um veterano. Estado em m.gloria["torneio"] e m.cena.

const DURA := 36.0                       ## horas em que a lista está aberta
const JUSTAS := 3                        ## lanças por justa
const ALVOS := [
	{"nome": "Ao escudo", "pontos": 1, "larg": 0.30, "dica": "Alvo grande, 1 ponto."},
	{"nome": "Ao peito", "pontos": 2, "larg": 0.18, "dica": "2 pontos."},
	{"nome": "Ao elmo", "pontos": 3, "larg": 0.09, "dica": "Alvo pequeno, 3 pontos. Em cheio, deita-o ao chão."},
]
## Os cavaleiros da lista: [nome, cara, de que reino é a roupa, manha, mão na justa].
const GENTE := [
	["Dom Fuas Espalha-Brasas", 15, 1, 0.10, 0.55], ["Olaf Barba-Molhada", 4, 2, 0.05, 0.45], ["Calisto de Helara", 11, 3, 0.18, 0.60], ["Nefri Dois-Leques", 9, 4, 0.22, 0.50], ["Mestre Kenji", 10, 5, 0.25, 0.65],
	["Bruno Três-Queixos", 7, 1, 0.0, 0.40], ["Dona Violante de Serenna", 5, 7, 0.20, 0.70], ["O Cavaleiro da Couve", 15, 9, 0.12, 0.35], ["Ragna a Alta", 1, 2, 0.15, 0.62], ["Primo do Conde", 6, 7, 0.0, 0.20],
	["Dom Telmo Sem-Pressa", 2, 3, 0.08, 0.58], ["O Escudeiro Mascarado", 13, 8, 0.28, 0.66],
]


static func aberto(m: Mundo, i: int) -> bool:
	var t: Dictionary = m.gloria.get("torneio", {})
	return not t.is_empty() and int(t["pov"]) == i and m.hora < float(t["ate"]) and not t["feito"]


## A cidade que tem um torneio a decorrer, ou -1.
static func onde(m: Mundo) -> int:
	var t: Dictionary = m.gloria.get("torneio", {})
	return int(t["pov"]) if not t.is_empty() and m.hora < float(t["ate"]) and not t["feito"] else -1


static func hora(_m: Mundo, _eu: Hoste) -> void:
	pass


static func dia(m: Mundo) -> void:
	var eu := m.jogador()
	if eu == null or m.dia() < 2 or onde(m) >= 0 or m.hora < float(m.gloria.get("prox_torneio", 0.0)) or m.rng.randf() > 0.6:
		return
	var sitios := []
	for i in m.pov.size():
		var p := m.pov[i]
		if p["tipo"] == "cidade" and not m.em_guerra(0, int(p["lado"])) and int(p["lado"]) != Mundo.PIRATAS and m.porta(i).distance_to(Vector2(eu.x, eu.y)) < 6500.0 and TerrenoMundo.massa(m.porta(i).x, m.porta(i).y) == TerrenoMundo.massa(eu.x, eu.y):
			sitios.append(i)
	if sitios.is_empty():
		return
	abrir(m, sitios[m.rng.randi() % sitios.size()])


static func abrir(m: Mundo, i: int) -> void:
	m.gloria["torneio"] = {"pov": i, "ate": m.hora + DURA, "feito": false}
	m.gloria["prox_torneio"] = m.hora + DURA + 24.0 * m.rng.randf_range(0.8, 2.2)
	m._ev({"tipo": "beira", "ic": "laurels", "texto": m.L("Há torneio em %s! A lista fecha daqui a dia e meio.") % m.L(m.pov[i]["nome"]), "x": m.porta(i).x, "y": m.porta(i).y})


static func premio(m: Mundo) -> int:
	return 260 + 60 * mini(5, int(m.gloria.get("torneios", 0)))


## Quem pode ir: [id, nome, cara (10 a 15 = gente, "vet" = retrato próprio), jeito]. O jeito é metade treino, metade sorte.
static func quem_pode(m: Mundo) -> Array:
	var out := [{"id": "eu", "nome": m.L("Tu"), "manha": 0.0, "mao": 0.0, "nota": m.L("Se perderes, perdes tu.")}]
	for id: String in ["brites", "ursel", "tome", "xica"]:
		if Herois.apto(m, id) and int(m.herois[id]["onde"]) < 0:
			var n := int(m.herois[id]["n"])
			out.append({"id": "h:" + id, "nome": m.L(Herois.H[id]["nome"]), "manha": -0.03 * n, "mao": 0.01 * n, "nota": m.L("Nível %d. Aprende com isto.") % n})
	var vs := Veteranos.vivos(m).filter(func(v: Dictionary) -> bool: return float(v["folga"]) <= 0.0)
	vs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Veteranos.nivel(a) * 3 + Veteranos.pecas(a) > Veteranos.nivel(b) * 3 + Veteranos.pecas(b))
	for v: Dictionary in vs.slice(0, 3):
		out.append({"id": "v:%d" % int(v["id"]), "nome": Veteranos.nome(m, v), "manha": -0.02 * Veteranos.nivel(v), "mao": 0.008 * Veteranos.pecas(v), "nota": m.L("%d batalhas. Se ganhar, fica com a couraça do prémio.") % int(v["bat"])})
	return out


static func entrar(m: Mundo, i: int) -> void:
	if not aberto(m, i):
		return
	m.cena = {"id": "torneio", "p": "ini", "pov": i}


static func _vet(m: Mundo) -> Dictionary:
	var q := String(m.cena.get("quem_vai", ""))
	return Veteranos.de(m, int(q.substr(2))) if q.begins_with("v:") else {}


static func _nome(m: Mundo) -> String:
	var q := String(m.cena["quem_vai"])
	if q == "eu":
		return m.L("Tu")
	if q.begins_with("h:"):
		return m.L(Herois.H[q.substr(2)]["nome"])
	return Veteranos.curto(m, _vet(m))


static func escolher(m: Mundo, q: Dictionary, aposta: int) -> void:
	var c := m.cena
	c["quem_vai"] = q["id"]
	c["manha_eu"] = q["manha"]
	c["mao_eu"] = q["mao"]
	c["aposta"] = aposta
	m.jogador().ouro -= aposta
	m.gloria["torneio"]["feito"] = true
	var ks := range(GENTE.size())
	for k in range(ks.size() - 1, 0, -1):
		var j := m.rng.randi() % (k + 1)
		var x: int = ks[k]
		ks[k] = ks[j]
		ks[j] = x
	c["lista"] = [-1] + ks.slice(0, 7)          # -1 és tu; os pares são vizinhos: 0-1, 2-3, 4-5, 6-7
	c["volta"] = 0
	c["ganhos"] = [[], []]                      # quem passou à segunda e à terceira volta
	c["p"] = "tabua"


static func adversario(m: Mundo) -> int:
	var c := m.cena
	match int(c["volta"]):
		0:
			return int(c["lista"][1])
		1:
			return int(c["ganhos"][0][1])
	return int(c["ganhos"][1][1])


static func comecar_volta(m: Mundo) -> void:
	var c := m.cena
	var g: Array = GENTE[adversario(m)]
	if int(c["volta"]) == 1:
		c["p"] = "justa"
		c["lanca"] = 0
		c["pt"] = [0, 0]
		c["ultima"] = {}
		return
	Estrada.desafiar(m, "torneio", int(g[1]), m.L(g[0]), clampf(float(g[3]) + 0.06 * int(c["volta"]) + float(c["manha_eu"]), 0.0, 0.4))


## Uma lança. "alvo" é para onde se aponta; "erro" é quanto se falhou o momento (0 em cheio, 1 longe).
static func embate(m: Mundo, alvo: int, erro: float) -> Dictionary:
	var c := m.cena
	var a: Dictionary = ALVOS[alvo]
	var g: Array = GENTE[adversario(m)]
	var larg := float(a["larg"]) + float(c["mao_eu"])
	var meu := int(a["pontos"]) if erro <= larg else 0
	var cheio := erro <= larg * 0.4
	var alvo_dele := 0 if m.rng.randf() < 0.35 else (1 if m.rng.randf() < 0.75 else 2)
	var dele := int(ALVOS[alvo_dele]["pontos"]) if m.rng.randf() < float(g[4]) * [1.1, 0.85, 0.45][alvo_dele] else 0
	c["pt"][0] = int(c["pt"][0]) + meu
	c["pt"][1] = int(c["pt"][1]) + dele
	c["lanca"] = int(c["lanca"]) + 1
	var queda := meu == 3 and cheio
	c["ultima"] = {"alvo": alvo, "meu": meu, "dele": dele, "queda": queda, "n": c["lanca"]}
	if queda or (int(c["lanca"]) >= JUSTAS and int(c["pt"][0]) != int(c["pt"][1])) or int(c["lanca"]) >= 7:
		c["acabou"] = queda or int(c["pt"][0]) >= int(c["pt"][1])
	return c["ultima"]


static func depois_do_duelo(m: Mundo, ganhou: bool) -> void:
	_passar(m, ganhou)


static func _passar(m: Mundo, ganhou: bool) -> void:
	var c := m.cena
	c.erase("acabou")
	if not ganhou:
		_perdeu(m)
		return
	var v := int(c["volta"])
	if v >= 2:
		_ganhou(m)
		return
	# as outras lutas desta volta decidem-se pela mão de cada um, com alguma sorte
	var em: Array = c["lista"] if v == 0 else c["ganhos"][0]
	var passam := [-1]
	for k in range(2, em.size(), 2):
		var a := int(em[k])
		var b := int(em[k + 1])
		passam.append(a if float(GENTE[a][4]) + m.rng.randf() * 0.6 > float(GENTE[b][4]) + m.rng.randf() * 0.6 else b)
	c["ganhos"][v] = passam
	c["volta"] = v + 1
	c["p"] = "tabua"


static func _fim(m: Mundo, txt: String) -> void:
	m.cena["p"] = "fim"
	m.cena["txt"] = txt


static func _perdeu(m: Mundo) -> void:
	var q := String(m.cena["quem_vai"])
	var v := _vet(m)
	m.gloria["torneio"]["ate"] = m.hora
	Estrada._animo(m, -1.5)
	if not v.is_empty():
		if m.rng.randf() < 0.2:
			Veteranos.ferir(m, v)
		else:
			v["folga"] = 1.0
		_fim(m, m.L("%s sai da liça pelo próprio pé, que já é qualquer coisa. O povo bate palmas na mesma: caiu com jeito.") % Veteranos.nome(m, v))
	elif q.begins_with("h:"):
		Herois.aprender(m, 8.0)
		_fim(m, m.L("%s cospe um bocado de liça e pergunta quando é o próximo.") % _nome(m))
	else:
		_fim(m, m.L("Acordas a olhar para o céu. É um céu bonito. Alguém te devolve um dente que não é teu."))


static func _ganhou(m: Mundo) -> void:
	var c := m.cena
	var i := int(c["pov"])
	var ouro := premio(m) + int(c["aposta"]) * 4
	Estrada._ouro(m, ouro)
	Estrada._animo(m, 10.0)
	m.gloria["torneios"] = int(m.gloria.get("torneios", 0)) + 1
	m.gloria["torneio"]["ate"] = m.hora
	m.mudar_relacao(int(m.pov[i]["lado"]), 12.0)
	Estrada._todos(m, 3.0)
	Herois.aprender(m, 20.0)
	var v := _vet(m)
	if not v.is_empty():
		Veteranos.apanhar(m, v, "corpo", 3, m.L("o prémio do torneio"))
		Veteranos.alcunhar(m, v, "torneio")
		_fim(m, m.L("%s ajoelha-se para receber a couraça dourada, e a couraça não o deixa levantar-se. A cidade inteira canta-lhe o nome, mal. Prémio: %d de ouro.") % [Veteranos.nome(m, v), ouro])
		return
	# o prémio em ferro vai para quem mais o merece
	var vs := Veteranos.vivos(m)
	vs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["bat"]) > int(b["bat"]))
	if not vs.is_empty():
		Veteranos.apanhar(m, vs[0], "elmo", 3, m.L("o prémio do torneio"))
	m._ev({"tipo": "beira", "ic": "laurels", "texto": m.L("%s ganhou o torneio de %s!") % [_nome(m), m.L(m.pov[i]["nome"])] if c["quem_vai"] != "eu" else m.L("Ganhaste o torneio de %s!") % m.L(m.pov[i]["nome"])})
	_fim(m, m.L("Põem-te uma coroa de louros que te pica as orelhas. O Gil já vai na terceira estrofe, e ainda nem chegou à primeira lança. Prémio: %d de ouro.") % ouro)


## O que se vê agora. O painel sabe desenhar "tabua" e "justa"; o resto é uma conversa.
static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var i := int(c["pov"])
	var arauto := {"cara": 3, "nome": m.L("O arauto de %s") % m.L(m.pov[i]["nome"]), "fala": "", "op": []}
	var o: Array = arauto["op"]
	match String(c["p"]):
		"duelo":
			return Estrada._duelo(m)
		"ini":
			arauto["fala"] = m.L("Oito nomes, três voltas! A primeira a pé, a segunda a cavalo, a terceira como Deus quiser. O último de pé leva %d de ouro e uma peça dourada. Quem é que se inscreve?") % premio(m)
			for q: Dictionary in quem_pode(m):
				o.append(Estrada._op(m.L("%s.") % q["nome"], func() -> void:
					c["escolha"] = q
					c["p"] = "aposta", true, ""))
				o[-1]["dica"] = q["nota"]
			o.append(Estrada._op(m.L("Ficar só a ver."), func() -> void: m.cena = {}))
		"aposta":
			arauto["fala"] = m.L("E apostas? A casa paga quatro por um a quem apostar em si. A casa ainda não perdeu. A casa é o meu cunhado.")
			for a: int in [0, 50, 150]:
				o.append(Estrada._op(m.L("Apostar %d.") % a if a > 0 else m.L("Sem apostas."), func() -> void: escolher(m, c["escolha"], a), m.jogador().ouro >= a, str(a) if a > 0 else ""))
		"tabua":
			var g: Array = GENTE[adversario(m)]
			arauto["tabua"] = true
			arauto["fala"] = m.L(["Primeira volta, a pé: %s contra %s!", "Segunda volta, a justa: %s contra %s! Três lanças, e que o cavalo seja o mais esperto dos dois.", "A final! %s contra %s! Quem tiver crianças, tape-lhes os olhos. Ou não."][int(c["volta"])]) % [_nome(m), m.L(g[0])]
			o.append(Estrada._op(m.L("Entrar na liça."), func() -> void: comecar_volta(m)))
		"justa":
			arauto["justa"] = true
			arauto["nome"] = m.L(GENTE[adversario(m)][0])
			arauto["cara"] = GENTE[adversario(m)][1]
		_:
			arauto["fala"] = c["txt"]
			o.append(Estrada._op(m.L("Voltar à companhia."), func() -> void: m.cena = {}))
	return arauto
