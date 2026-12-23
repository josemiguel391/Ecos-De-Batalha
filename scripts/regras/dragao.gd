class_name Dragao
extends RefCounted
## O último dragão de Vharn. Dorme debaixo dos ossos, acorda um dia, queima terras, e só se mata no covil.
## m.dragao: {fase: dorme | sinais | voa | pousa | morto, x, y, alvo, vida, prox, hoste, fogo (hora do último fogo)}

const COVIL := Vector2(4980.0, 4860.0)
const VOO := 190.0            ## passos por hora
const DESCANSO := 70.0


static func novo(m: Mundo) -> Dictionary:
	return {"fase": "dorme", "x": COVIL.x, "y": COVIL.y, "alvo": -1, "vida": 100.0, "prox": 0.0, "hoste": -1, "fogo": -99.0}


## O que é preciso para o dragão se interessar por ti.
static func condicoes(m: Mundo) -> Array:
	return [
		{"txt": m.L("Vencer 15 batalhas"), "tem": m.vencidas, "de": 15},
		{"txt": m.L("Ter duas terras tuas"), "tem": Cidades.minhas(m).size(), "de": 2},
		{"txt": m.L("Visitar os Ossos de Vharn"), "tem": 1 if m.visitas.has("Ossos de Vharn") else 0, "de": 1},
		{"txt": m.L("Chegar ao dia 20"), "tem": m.dia(), "de": 20},
	]


static func pronto(m: Mundo) -> bool:
	return m.dragao.get("fase", "") == "dorme" and condicoes(m).all(func(c: Dictionary) -> bool: return int(c["tem"]) >= int(c["de"]))


## O corno soou: três dias, e ele acorda.
static func chamar(m: Mundo) -> void:
	m.dragao["fase"] = "sinais"
	m.dragao["prox"] = m.hora + 24.0 * 3.0


static func acordado(m: Mundo) -> bool:
	return m.dragao.get("fase", "dorme") in ["voa", "pousa"]


static func hora(m: Mundo, dt: float) -> void:
	var d := m.dragao
	if d.is_empty():
		return
	match String(d["fase"]):
		"dorme":
			# não acorda sozinho: é preciso ser alguém, ir lá, e soprar no corno
			if pronto(m) and not m.gloria.get("ossos_quentes", false):
				m.gloria["ossos_quentes"] = true
				m._ev({"tipo": "dragao", "ic": "dragon-head", "lado": 1, "grande": true, "texto": m.L("Os pastores dizem que os Ossos de Vharn estão quentes, e que à noite alguma coisa respira lá em baixo. Dizem também que perguntam por ti.")})
		"sinais":
			if m.hora > float(d["prox"]):
				d["fase"] = "pousa"
				d["prox"] = m.hora + 6.0
				_guardas(m)
				m._ev({"tipo": "dragao", "ic": "dragon-head", "lado": 1, "grande": true, "texto": m.L("O dragão de Vharn acordou! Nem todos os ossos eram dele. O covil fica nos Ossos de Vharn.")})
		"pousa":
			if m.hora > float(d["prox"]):
				_escolher(m)
		"voa":
			var al := COVIL if int(d["alvo"]) < 0 else m.porta(int(d["alvo"]))
			var p := Vector2(d["x"], d["y"]).move_toward(al, VOO * dt)
			d["x"] = p.x
			d["y"] = p.y
			if p.distance_to(al) < 4.0:
				if int(d["alvo"]) < 0:
					d["fase"] = "pousa"
					d["prox"] = m.hora + DESCANSO
					d["vida"] = minf(100.0, float(d["vida"]) + 8.0)
				else:
					_queimar(m, int(d["alvo"]))
					d["alvo"] = -1


static func _guardas(m: Mundo) -> void:
	var n := 130 + mini(110, m.dia())
	var h := m.nova_hoste(Mundo.BANDIDOS, "Filhos de Vharn", COVIL.x + 40.0, COVIL.y + 90.0, [["general", 0, 10], ["machados", 0, roundi(n * 0.4)], ["lanceiros", 0, roundi(n * 0.35)], ["arqueiros", 0, roundi(n * 0.25)]])
	h.classe = "dragao"
	h.casa = Vector2(h.x, h.y)
	h.ouro = 600
	m.dragao["hoste"] = h.id


static func _escolher(m: Mundo) -> void:
	var d := m.dragao
	var meus := Cidades.minhas(m)
	var ops: Array[int] = []
	for i in m.pov.size():
		if float(m.pov[i]["saque"]) <= 0.0 and COVIL.distance_to(m.porta(i)) < 7000.0:
			ops.append(i)
			if i in meus:
				ops.append(i)
	if ops.is_empty():
		d["prox"] = m.hora + 24.0
		return
	d["alvo"] = ops[m.rng.randi() % ops.size()]
	d["fase"] = "voa"
	if int(d["alvo"]) in meus:
		m._ev({"tipo": "dragao", "ic": "dragon-head", "lado": 1, "pov": int(d["alvo"]), "texto": m.L("O dragão levantou voo e vai na direção de %s!") % m.L(m.pov[int(d["alvo"])]["nome"])})


static func _queimar(m: Mundo, i: int) -> void:
	var p := m.pov[i]
	var d := m.dragao
	d["fogo"] = m.hora
	var forte := Cidades.nivel(m, i, "quartel") + (1 if Vida.tem(m, i) and (p["vida"]["lotes"] as Array).any(func(l: Dictionary) -> bool: return l["t"] == "torre") else 0)
	var f := clampf(1.0 - 0.18 * forte, 0.3, 1.0)
	d["vida"] = maxf(35.0, float(d["vida"]) - 3.0 * forte)
	p["tam"] = maxf(60.0, float(p["tam"]) - 12.0 * f)
	p["guarda"] = float(p["guarda"]) * (1.0 - 0.18 * f)
	if p["tipo"] == "aldeia":
		p["saque"] = 60.0 * f
	if Vida.tem(m, i):
		var v: Dictionary = p["vida"]
		v["esperanca"] = maxf(0.0, float(v["esperanca"]) - 10.0 * f)
		v["comida"] = float(v["comida"]) * (1.0 - 0.3 * f)
		v["doentes"] = float(v["doentes"]) + float(v["gente"]) * 0.06 * f
	var meu := Cidades.e_tua(m, i)
	m._ev({"tipo": "dragao", "ic": "dragon-head", "lado": 1, "pov": i, "longe": not meu and not m.conhecido(p["x"], p["y"]), "texto": m.L("O dragão queimou %s!") % m.L(p["nome"]) + (" " + m.L("Os arqueiros da muralha ainda lhe acertaram.") if forte > 0 else "")})


static func e_covil(m: Mundo, h: Hoste) -> bool:
	return h != null and h.classe == "dragao"


## No fim da batalha do covil. "vida" é o que sobrou ao dragão (0 ou menos: morreu).
static func depois(m: Mundo, venceste: bool, vida: float) -> void:
	var d := m.dragao
	d["vida"] = maxf(0.0, vida)
	if vida <= 0.0:
		d["fase"] = "morto"
		m.jogador().ouro += 1800
		for r in range(1, 9):
			m.mudar_relacao(r, 15.0)
		m.familia["dom"]["moral"] = float(m.familia["dom"].get("moral", 0.0)) + 6.0
		m.familia["dom"]["golpe"] = float(m.familia["dom"].get("golpe", 0.0)) + 0.04
		for i in Cidades.minhas(m):
			if Vida.tem(m, i):
				m.pov[i]["vida"]["esperanca"] = minf(100.0, float(m.pov[i]["vida"]["esperanca"]) + 30.0)
		Saber.juntar(m, "cul", 60.0)
		m._ev({"tipo": "dragao", "ic": "dragon-head", "grande": true, "texto": m.L("Mataste o dragão de Vharn! O tesouro é teu, e em todas as tabernas do mundo há quem jure que lá esteve.")})
	elif venceste:
		d["fase"] = "voa"
		d["alvo"] = -1
		d["x"] = COVIL.x + 2600.0
		d["y"] = COVIL.y - 1500.0
		_guardas(m)
		m._ev({"tipo": "dragao", "ic": "dragon-head", "texto": m.L("O dragão fugiu, ferido. Há de voltar ao covil: é a altura de acabar com ele.")})
