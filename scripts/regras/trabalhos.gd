class_name Trabalhos
extends RefCounted
## O que há para fazer em cada povoação. Seis géneros de trabalho; a lista muda de três em três dias.
## caca: vencer um bando · entrega: levar uma encomenda · escolta: levar alguém, com gente à espera no caminho
## explorar: ir ver um sítio e voltar · abastecer: trazer mercadoria · resgate: tirar alguém das mãos de um bando

const NOMES := {"caca": "Procurados", "entrega": "Encomenda", "escolta": "Escolta", "explorar": "Olhos e ouvidos", "abastecer": "Faz falta", "resgate": "Resgate"}
const ICONES := {"caca": "crossed-swords", "entrega": "scroll-quill", "escolta": "cavalry", "explorar": "binoculars", "abastecer": "wooden-crate", "resgate": "padlock"}
const QUEM := ["um mercador de lã", "a sobrinha do alcaide", "um cartógrafo míope", "dois monges calados", "a noiva do moleiro", "um notário com medo de cavalos"]


static func lista(m: Mundo, i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := m.pov[i]
	if int(p["lado"]) in [0, 8]:
		return out
	var aqui := m.porta(i)
	var r := RandomNumberGenerator.new()
	@warning_ignore("integer_division")
	r.seed = hash([i, m.dia() / 3, m.semente])
	# quem começa tem sempre um primeiro trabalho à medida
	if Guia.a_ensinar(m) and m.vencidas == 0 and p["nome"] == "Vale Fundo":
		out.append({"tipo": "caca", "hoste": -1, "ouro": 140, "de": i, "nome": "Ratos do Moinho", "facil": true})
		return out
	var melhor: Hoste = null
	var dm := 2600.0
	for h in m.hostes:
		if h.lado == 9 and h.classe == "salteadores":
			var d := aqui.distance_to(Vector2(h.x, h.y))
			if d < dm:
				dm = d
				melhor = h
	if melhor != null:
		out.append({"tipo": "caca", "hoste": melhor.id, "ouro": 50 + melhor.homens() * 5, "de": i, "nome": melhor.nome})
	var outros := []
	for _k in 14:
		var j := r.randi() % m.pov.size()
		var d2 := aqui.distance_to(m.porta(j))
		if j == i or d2 < 900.0 or d2 > 5200.0 or int(m.pov[j]["lado"]) == 8 or m.massa_da_pov(j) != m.massa_da_pov(i) or m.em_guerra(0, int(m.pov[j]["lado"])):
			continue
		if outros.is_empty():
			outros.append({"tipo": "entrega", "para": j, "ouro": roundi(35 + d2 * 0.022), "de": i, "prazo": 24.0 + d2 / 170.0})
		elif outros.size() == 1:
			outros.append({"tipo": "escolta", "para": j, "ouro": roundi(55 + d2 * 0.032), "de": i, "prazo": 28.0 + d2 / 150.0, "quem": r.randi() % QUEM.size()})
			break
	var sitios := []
	for s: Dictionary in Mundo.PAISAGEM + Geografia.MARCOS:
		var d3 := aqui.distance_to(Vector2(s["x"], s["y"]))
		if s.get("nome", "") != "" and d3 > 700.0 and d3 < 3800.0 and TerrenoMundo.massa(s["x"], s["y"]) == TerrenoMundo.massa(aqui.x, aqui.y):
			sitios.append(s)
	if not sitios.is_empty():
		var s2: Dictionary = sitios[r.randi() % sitios.size()]
		var d4 := aqui.distance_to(Vector2(s2["x"], s2["y"]))
		outros.append({"tipo": "explorar", "nome": s2["nome"], "x": s2["x"], "y": s2["y"], "ouro": roundi(40 + d4 * 0.02), "de": i})
		var s3: Dictionary = sitios[r.randi() % sitios.size()]
		outros.append({"tipo": "resgate", "nome": s3["nome"], "x": s3["x"], "y": s3["y"], "ouro": roundi(120 + aqui.distance_to(Vector2(s3["x"], s3["y"])) * 0.025), "de": i, "quem": r.randi() % QUEM.size(), "hoste": -1})
	var bens: Array = Comercio.BENS.keys()
	var bem: String = bens[r.randi() % bens.size()]
	var n: int = [6, 8, 10, 12][r.randi() % 4]
	outros.append({"tipo": "abastecer", "bem": bem, "n": n, "ouro": roundi(n * float(Comercio.BENS[bem]) * 1.5) + 25, "de": i})
	# três de cada vez, para a parede não ficar cheia
	while outros.size() > (3 if p["tipo"] != "aldeia" else 2) - (1 if melhor != null and p["tipo"] != "aldeia" else 0):
		outros.remove_at(r.randi() % outros.size())
	for o: Dictionary in outros:
		out.append(o)
	# cada papel só se arranca da parede uma vez: os novos vêm de três em três dias
	var ja: Array = (m.gloria.get("tirados", {}) as Dictionary).get(str(i), [])
	return out.filter(func(t: Dictionary) -> bool: return not _papel(m, t) in ja)


static func _papel(m: Mundo, t: Dictionary) -> String:
	@warning_ignore("integer_division")
	return "%d %s" % [m.dia() / 3, t["tipo"]]


static func _lugar(m: Mundo, c: Vector2, min_: float) -> Vector2:
	for k in 60:
		var t := c + Vector2.from_angle(k * 2.4) * (min_ + k * 9.0)
		if TerrenoMundo.custo(t.x, t.y) > 0.0 and TerrenoMundo.massa(t.x, t.y) == TerrenoMundo.massa(c.x, c.y) and m.povoacao_em(t.x, t.y, 240.0) < 0:
			return t
	return c


static func _bando(m: Mundo, nome: String, q: Vector2, n: int) -> Hoste:
	var h := m.nova_hoste(Mundo.BANDIDOS, nome, q.x, q.y, [["general", 0, clampi(n / 9, 2, 8)], ["levas", 0, roundi(n * 0.45)], ["lanceiros", 0, roundi(n * 0.3)], ["arqueiros", 0, roundi(n * 0.25)]] if n > 30 else [["levas", 0, n]])
	h.classe = "missao"
	h.casa = q
	h.ouro = 20 + n
	return h


static func aceitar(m: Mundo, t: Dictionary) -> void:
	m.trabalho = t.duplicate()
	var w := m.trabalho
	if not w.get("facil", false):
		var td: Dictionary = m.gloria.get_or_add("tirados", {})
		var l: Array = td.get(str(w["de"]), []).slice(-4)
		l.append(_papel(m, t))
		td[str(w["de"])] = l
	if w.has("prazo"):
		w["ate"] = m.hora + float(w["prazo"])
	var n := clampi(roundi(m.jogador().homens() * m.rng.randf_range(0.55, 0.85)), 18, 260)
	if w.get("facil", false):
		w["hoste"] = _bando(m, w["nome"], _lugar(m, m.porta(int(w["de"])), 420.0), 14).id
	elif w["tipo"] == "caca":
		_viram(m, w, 170.0)
	elif w["tipo"] == "resgate":
		w["hoste"] = _bando(m, "Raptores", _lugar(m, Vector2(w["x"], w["y"]), 90.0), n).id
	elif w["tipo"] == "escolta":
		w["meio"] = m.porta(int(w["de"])).distance_to(m.porta(int(w["para"]))) * m.rng.randf_range(0.35, 0.6)


## Alguém os viu: fica o sítio (mais ou menos) e a hora.
static func _viram(m: Mundo, w: Dictionary, erro: float) -> void:
	var h := m.hoste(int(w["hoste"]))
	if h != null:
		var v := Vector2(h.x, h.y) + Vector2.from_angle(m.rng.randf() * TAU) * m.rng.randf() * erro
		w["vx"] = v.x
		w["vy"] = v.y
		w["vh"] = m.hora


## Um bando a monte: enquanto não se vê, vale o último sítio onde foi visto. Chegando lá, há rasto fresco.
static func _rasto(m: Mundo, w: Dictionary, p: Vector2) -> void:
	var h := m.hoste(int(w["hoste"]))
	if h == null:
		# outros chegaram primeiro
		w["feito"] = true
		w["ouro"] = roundi(int(w["ouro"]) * 0.5)
		m._ev({"tipo": "trabalho", "texto": m.L("Alguém tratou deles antes de ti. Volta a %s: ainda te dão metade.") % m.L(m.pov[int(w["de"])]["nome"])})
	elif h.a_vista:
		_viram(m, w, 0.0)
	elif not w.has("vx"):
		_viram(m, w, 170.0)
	elif p.distance_to(Vector2(w["vx"], w["vy"])) < 230.0:
		_viram(m, w, 40.0)
		var v := Vector2(w["vx"], w["vy"]) - p
		if v.length() > 230.0:
			m._ev({"tipo": "trabalho", "ic": "binoculars", "texto": m.L("Já não estão aqui, mas as cinzas ainda estão quentes. Foram para %s.") % Objetivos.rumo(v)})
	elif m.hora - float(w["vh"]) > 14.0:
		_viram(m, w, 220.0)
		var i := Direcoes.terra_mais_perto(m, Vector2(w["vx"], w["vy"]))
		m._ev({"tipo": "trabalho", "ic": "binoculars", "texto": m.L("Um pastor viu %s a %s de %s.") % [m.L(w["nome"]), Objetivos.rumo(Vector2(w["vx"], w["vy"]) - m.porta(i)), m.L(m.pov[i]["nome"])]})


## De quarto em quarto de hora: chegaste ao sítio? Está alguém à tua espera no caminho?
static func hora(m: Mundo, eu: Hoste) -> void:
	var w := m.trabalho
	if w.is_empty() or w.get("feito", false):
		return
	var p := Vector2(eu.x, eu.y)
	if w["tipo"] == "caca":
		_rasto(m, w, p)
		return
	if w["tipo"] == "explorar" and p.distance_to(Vector2(w["x"], w["y"])) < 260.0:
		w["feito"] = true
		m._ev({"tipo": "trabalho", "ic": "binoculars", "texto": m.L("Já viste o que havia para ver. Volta a %s para receber.") % m.L(m.pov[int(w["de"])]["nome"])})
	elif w["tipo"] == "escolta" and float(w["meio"]) > 0.0 and p.distance_to(m.porta(int(w["para"]))) < float(w["meio"]) and not eu.no_mar and eu.em_pov < 0:
		w["meio"] = 0.0
		var h := _bando(m, "Gente à espera", _lugar(m, p + Vector2.from_angle(eu.dir) * 260.0, 60.0), clampi(roundi(eu.homens() * 0.6), 16, 220))
		h.classe = "salteadores"
		h.ia_estado = "caca"
		h.a_vista = true
		m.mandar_perseguir(h, eu)
		m._ev({"tipo": "trabalho", "ic": "crossed-swords", "lado": 1, "texto": m.L("Emboscada! Alguém não quer que %s chegue a %s.") % [m.L(QUEM[int(w["quem"])]), m.L(m.pov[int(w["para"])]["nome"])]})
	elif w["tipo"] == "resgate" and m.hoste(int(w["hoste"])) == null:
		w["hoste"] = _bando(m, "Raptores", _lugar(m, Vector2(w["x"], w["y"]), 90.0), 30).id


static func venceu(m: Mundo, eles: Hoste) -> void:
	var w := m.trabalho
	if w.is_empty() or w["tipo"] not in ["caca", "resgate"] or int(w["hoste"]) != eles.id:
		return
	w["feito"] = true
	m._ev({"tipo": "trabalho", "texto": (m.L("Trabalho feito. Volta a %s para receber.") if w["tipo"] == "caca" else m.L("Está livre, com fome e muito para contar. Leva-o a %s.")) % m.L(m.pov[int(w["de"])]["nome"])})


## Está tudo pronto para receber nesta povoação?
static func pronto(m: Mundo, i: int) -> bool:
	var w := m.trabalho
	if w.is_empty():
		return false
	match String(w["tipo"]):
		"entrega", "escolta":
			return int(w["para"]) == i
		"abastecer":
			return int(w["de"]) == i and int(m.jogador().carga.get(w["bem"], 0)) >= int(w["n"])
		_:
			return int(w["de"]) == i and w.get("feito", false)


static func paga(m: Mundo, t: Dictionary) -> int:
	return roundi(int(t["ouro"]) * float(Mundo.DIF_MAPA[m.dif]["paga"]))


static func onde(m: Mundo, w: Dictionary) -> Vector2:
	if w.get("feito", false):
		return m.porta(int(w["de"]))
	match String(w["tipo"]):
		"resgate":
			return Vector2(w["x"], w["y"])
		"caca":
			var h := m.hoste(int(w["hoste"]))
			if h != null and not h.a_vista and w.has("vx"):
				return Vector2(w["vx"], w["vy"])
			if h != null and (h.a_vista or h.classe == "missao"):
				return Vector2(h.x, h.y)
			return h.visto if h != null and h.visto_h > -900.0 else Vector2.INF
		"entrega", "escolta":
			return m.porta(int(w["para"]))
		"explorar":
			return Vector2(w["x"], w["y"])
		_:
			if int(m.jogador().carga.get(w["bem"], 0)) >= int(w["n"]):
				return m.porta(int(w["de"]))
			var onde_ha := Direcoes.onde_ha(m, w["bem"], m.porta(int(w["de"])))
			return m.porta(onde_ha) if onde_ha >= 0 else Vector2.INF


## O que fazer agora, passo a passo, e por onde se vai. "aqui" é de onde se parte.
static func como(m: Mundo, w: Dictionary, aqui: Vector2) -> String:
	var s := onde(m, w)
	if w.get("feito", false):
		return Direcoes.dizer(m, aqui, m.porta(int(w["de"])))
	match String(w["tipo"]):
		"caca":
			if int(w["hoste"]) < 0:
				return m.L("Ficam perto da aldeia. Quando aceitares, a seta de ouro mostra-te onde.")
		"resgate":
			s = Vector2(w["x"], w["y"])
		"abastecer":
			if int(m.jogador().carga.get(w["bem"], 0)) < int(w["n"]):
				var o := Direcoes.onde_ha(m, w["bem"], m.porta(int(w["de"])))
				if o < 0:
					return m.L("Nesta terra ninguém faz disso. Procura no mercado de um porto.")
				return m.L("Em %s há disso barato, no mercado.") % m.L(m.pov[o]["nome"]) + " " + Direcoes.dizer(m, aqui, m.porta(o))
			s = m.porta(int(w["de"]))
	return Direcoes.dizer(m, aqui, s)


static func descrever(m: Mundo, t: Dictionary) -> String:
	var o := paga(m, t)
	var de := m.pov[int(t["de"])]
	var casa := m.L(de["nome"])
	if t.get("feito", false):
		return m.L("Está feito. Volta a %s para receber %d de ouro.") % [casa, o]
	match String(t["tipo"]):
		"caca":
			var h := m.hoste(int(t["hoste"]))
			var s := m.L("Acabar com: %s. Pagam %d de ouro.") % [m.L(t["nome"]), o]
			if w_visto(m, t) != "":
				s += " " + w_visto(m, t) + " " + m.L("São cerca de %d homens.") % maxi(10, roundi(h.homens() / 5.0) * 5) if h != null else ""
			elif h != null:
				s += " " + m.L("Andam a %s daqui, com cerca de %d homens.") % [Objetivos.rumo(Vector2(h.x, h.y) - m.porta(int(t["de"]))), maxi(10, roundi(h.homens() / 5.0) * 5)]
			elif t.get("facil", false):
				s += " " + m.L("São poucos e estão aqui perto. Bom para começar.")
			return s
		"entrega":
			return m.L("Levar uma encomenda a %s, a %s de %s. %s Pagam %d de ouro.") % [m.L(m.pov[int(t["para"])]["nome"]), Objetivos.rumo(m.porta(int(t["para"])) - m.porta(int(t["de"]))), casa, m.L("Tens um dia.") if _dias(m, t) <= 1 else m.L("Tens %d dias.") % _dias(m, t), o]
		"escolta":
			return m.L("Levar %s a %s, a %s de %s. Pode haver gente à espera no caminho. %s Pagam %d de ouro.") % [m.L(QUEM[int(t["quem"])]), m.L(m.pov[int(t["para"])]["nome"]), Objetivos.rumo(m.porta(int(t["para"])) - m.porta(int(t["de"]))), casa, m.L("Tens um dia.") if _dias(m, t) <= 1 else m.L("Tens %d dias.") % _dias(m, t), o]
		"explorar":
			return m.L("Ir a %s, a %s de %s, ver o que lá se passa e voltar. Pagam %d de ouro.") % [m.L(t["nome"]), Objetivos.rumo(Vector2(t["x"], t["y"]) - m.porta(int(t["de"]))), casa, o]
		"resgate":
			return m.L("Levaram %s para %s. Vence os raptores e traz de volta quem levaram. Pagam %d de ouro.") % [m.L(QUEM[int(t["quem"])]), m.L(t["nome"]), o]
		_:
			return m.L("Trazer %d de %s a %s. Tens %d. Pagam %d de ouro.") % [int(t["n"]), m.L(Comercio.NOMES[t["bem"]]).to_lower(), casa, int(m.jogador().carga.get(t["bem"], 0)), o]


## "Vistos pela última vez a norte de X, há 3 horas."
static func w_visto(m: Mundo, w: Dictionary) -> String:
	if not w.has("vx"):
		return ""
	var v := Vector2(w["vx"], w["vy"])
	var i := Direcoes.terra_mais_perto(m, v)
	var h := int(m.hora - float(w["vh"]))
	return m.L("Vistos pela última vez a %s de %s, %s.") % [Objetivos.rumo(v - m.porta(i)), m.L(m.pov[i]["nome"]), m.L("agora mesmo") if h < 1 else m.L("há uma hora") if h < 2 else m.L("há %d horas") % h]


# ---------- biscates ----------

const BISCATES := {"aldeia": ["Ajudar na colheita", "Meio dia a dobrar as costas. O Vasco diz que o trigo é pesado porque está cheio de ideias."], "vila": ["Guardar o mercado", "Meio dia em pé, com cara de poucos amigos."], "cidade": ["Descarregar barcos e carroças", "Meio dia a carregar sacos para gente que não agradece."]}


## Trabalho sem glória: há sempre, uma vez por dia em cada terra. Paga por cabeça, até 60 homens.
static func biscate(m: Mundo, i: int) -> int:
	return roundi((14 + mini(60, m.jogador().homens()) * {"aldeia": 1.0, "vila": 1.2, "cidade": 1.4}[m.pov[i]["tipo"]]) * float(Mundo.DIF_MAPA[m.dif]["paga"]))


static func pode_biscate(m: Mundo, i: int) -> bool:
	return m.hora >= float((m.gloria.get("biscates", {}) as Dictionary).get(str(i), -99.0))


static func fazer_biscate(m: Mundo, i: int) -> void:
	if not pode_biscate(m, i):
		return
	var o := biscate(m, i)
	(m.gloria.get_or_add("biscates", {}) as Dictionary)[str(i)] = m.hora + 18.0
	m.passo(5.0)
	Contas.por("biscates")
	m.jogador().ouro += o
	m._ev({"tipo": "trabalho", "ic": "coins", "texto": m.L("Ganharam %d de ouro com o suor da testa.") % o})


## A primeira vez que chegas a uma terra, o escrivão paga-te as notícias que trazes da estrada.
static func noticias(m: Mundo, i: int) -> void:
	var v: Array = m.gloria.get_or_add("visitadas", [])
	var n := String(m.pov[i]["nome"])
	if n in v:
		return
	v.append(n)
	if n == "Vale Fundo" or v.size() == 1:
		return
	var o: int = {"aldeia": 20, "vila": 35, "cidade": 60}[m.pov[i]["tipo"]]
	Contas.por("noticias")
	m.jogador().ouro += o
	m._ev({"tipo": "beira", "ic": "scroll-quill", "texto": m.L("Primeira vez em %s: pagam-te %d de ouro pelas notícias da estrada.") % [m.L(n), o]})


static func _dias(m: Mundo, t: Dictionary) -> int:
	return maxi(1, int((float(t["ate"]) - m.hora) / 24.0 if t.has("ate") else float(t["prazo"]) / 24.0))
