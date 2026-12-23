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
		out.append({"tipo": "caca", "hoste": melhor.id, "ouro": 60 + melhor.homens() * 9, "de": i, "nome": melhor.nome})
	var outros := []
	for _k in 14:
		var j := r.randi() % m.pov.size()
		var d2 := aqui.distance_to(m.porta(j))
		if j == i or d2 < 900.0 or d2 > 5200.0 or int(m.pov[j]["lado"]) == 8 or m.massa_da_pov(j) != m.massa_da_pov(i) or m.em_guerra(0, int(m.pov[j]["lado"])):
			continue
		if outros.is_empty():
			outros.append({"tipo": "entrega", "para": j, "ouro": roundi(50 + d2 * 0.055), "de": i, "prazo": 24.0 + d2 / 170.0})
		elif outros.size() == 1:
			outros.append({"tipo": "escolta", "para": j, "ouro": roundi(120 + d2 * 0.075), "de": i, "prazo": 28.0 + d2 / 150.0, "quem": r.randi() % QUEM.size()})
			break
	var sitios := []
	for s: Dictionary in Mundo.PAISAGEM + Geografia.MARCOS:
		var d3 := aqui.distance_to(Vector2(s["x"], s["y"]))
		if s.get("nome", "") != "" and d3 > 700.0 and d3 < 3800.0 and TerrenoMundo.massa(s["x"], s["y"]) == TerrenoMundo.massa(aqui.x, aqui.y):
			sitios.append(s)
	if not sitios.is_empty():
		var s2: Dictionary = sitios[r.randi() % sitios.size()]
		var d4 := aqui.distance_to(Vector2(s2["x"], s2["y"]))
		outros.append({"tipo": "explorar", "nome": s2["nome"], "x": s2["x"], "y": s2["y"], "ouro": roundi(60 + d4 * 0.05), "de": i})
		var s3: Dictionary = sitios[r.randi() % sitios.size()]
		outros.append({"tipo": "resgate", "nome": s3["nome"], "x": s3["x"], "y": s3["y"], "ouro": roundi(190 + aqui.distance_to(Vector2(s3["x"], s3["y"])) * 0.05), "de": i, "quem": r.randi() % QUEM.size(), "hoste": -1})
	var bens: Array = Comercio.BENS.keys()
	var bem: String = bens[r.randi() % bens.size()]
	var n: int = [6, 8, 10, 12][r.randi() % 4]
	outros.append({"tipo": "abastecer", "bem": bem, "n": n, "ouro": roundi(n * float(Comercio.BENS[bem]) * 1.9) + 30, "de": i})
	# três de cada vez, para a parede não ficar cheia
	while outros.size() > (3 if p["tipo"] != "aldeia" else 2) - (1 if melhor != null and p["tipo"] != "aldeia" else 0):
		outros.remove_at(r.randi() % outros.size())
	for o: Dictionary in outros:
		out.append(o)
	return out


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
	if w.has("prazo"):
		w["ate"] = m.hora + float(w["prazo"])
	var n := clampi(roundi(m.jogador().homens() * m.rng.randf_range(0.55, 0.85)), 18, 260)
	if w.get("facil", false):
		w["hoste"] = _bando(m, w["nome"], _lugar(m, m.porta(int(w["de"])), 420.0), 14).id
	elif w["tipo"] == "resgate":
		w["hoste"] = _bando(m, "Raptores", _lugar(m, Vector2(w["x"], w["y"]), 90.0), n).id
	elif w["tipo"] == "escolta":
		w["meio"] = m.porta(int(w["de"])).distance_to(m.porta(int(w["para"]))) * m.rng.randf_range(0.35, 0.6)


## De quarto em quarto de hora: chegaste ao sítio? Está alguém à tua espera no caminho?
static func hora(m: Mundo, eu: Hoste) -> void:
	var w := m.trabalho
	if w.is_empty() or w.get("feito", false):
		return
	var p := Vector2(eu.x, eu.y)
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
		"caca", "resgate":
			var h := m.hoste(int(w["hoste"]))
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
			if h != null:
				s += " " + m.L("Andam a %s daqui, com cerca de %d homens.") % [Objetivos.rumo(Vector2(h.x, h.y) - m.porta(int(t["de"]))), maxi(10, roundi(h.homens() / 5.0) * 5)]
			elif t.get("facil", false):
				s += " " + m.L("São poucos e estão aqui perto. Bom para começar.")
			return s
		"entrega":
			return m.L("Levar uma encomenda a %s, a %s de %s. Tens %d dias. Pagam %d de ouro.") % [m.L(m.pov[int(t["para"])]["nome"]), Objetivos.rumo(m.porta(int(t["para"])) - m.porta(int(t["de"]))), casa, _dias(m, t), o]
		"escolta":
			return m.L("Levar %s a %s, a %s de %s. Pode haver gente à espera no caminho. Tens %d dias. Pagam %d de ouro.") % [m.L(QUEM[int(t["quem"])]), m.L(m.pov[int(t["para"])]["nome"]), Objetivos.rumo(m.porta(int(t["para"])) - m.porta(int(t["de"]))), casa, _dias(m, t), o]
		"explorar":
			return m.L("Ir a %s, a %s de %s, ver o que lá se passa e voltar. Pagam %d de ouro.") % [m.L(t["nome"]), Objetivos.rumo(Vector2(t["x"], t["y"]) - m.porta(int(t["de"]))), casa, o]
		"resgate":
			return m.L("Levaram %s para %s. Vence os raptores e traz de volta quem levaram. Pagam %d de ouro.") % [m.L(QUEM[int(t["quem"])]), m.L(t["nome"]), o]
		_:
			return m.L("Trazer %d de %s a %s. Tens %d. Pagam %d de ouro.") % [int(t["n"]), m.L(Comercio.NOMES[t["bem"]]).to_lower(), casa, int(m.jogador().carga.get(t["bem"], 0)), o]


static func _dias(m: Mundo, t: Dictionary) -> int:
	return maxi(1, int((float(t["ate"]) - m.hora) / 24.0 if t.has("ate") else float(t["prazo"]) / 24.0))
