class_name Maravilhas
extends RefCounted
## Uma obra única por povo. Quem a tem na mão, tem o proveito.

const M := {
	1: {"nome": "Forja do Mundo", "ic": "volcano", "faz": "Mais 10% de golpe para a tua tropa e armas a metade do preço.", "ef": {"golpe": 0.10, "armas": -0.5}},
	2: {"nome": "Navio de Pedra", "ic": "drakkar", "faz": "Navios 20% mais rápidos e mais moral.", "ef": {"mar": 0.20, "moral": 5.0}},
	3: {"nome": "Biblioteca de Mármore", "ic": "bookshelf", "faz": "Mais 5 de saber por dia em cada árvore.", "ef": {"saber": 5.0}},
	4: {"nome": "Jardins Suspensos", "ic": "palm-tree", "faz": "Mais 40% de comida e mais 8 de esperança.", "ef": {"comida": 0.40, "esperanca": 8.0}},
	5: {"nome": "Grande Relógio de Água", "ic": "clock-tower", "faz": "Obras 30% mais rápidas.", "ef": {"obra_dias": -0.30}},
	6: {"nome": "Catedral dos Reis", "ic": "church", "faz": "Mais 15 de esperança e bênçãos 60% mais longas.", "ef": {"esperanca": 15.0, "bencao": 0.6}},
	7: {"nome": "Arsenal das Cem Quilhas", "ic": "harbor-dock", "faz": "Mais 15% no comércio e navios a 70% do preço.", "ef": {"comercio": 0.15, "navios": -0.3}},
	8: {"nome": "Farol dos Naufragados", "ic": "lighthouse", "faz": "Vês 40% mais longe e as presas no mar valem mais 50%.", "ef": {"vista": 0.40, "presas": 0.5}},
}
const CUSTO := 1400
const LENHA := 180
const DIAS := 18.0


static func ef(m: Mundo, chave: String) -> float:
	var s := 0.0
	for i in m.pov.size():
		if m.pov[i].get("marav", 0) == 1 and int(m.pov[i]["lado"]) == 0:
			s += float((M[int(m.pov[i]["terra"])]["ef"] as Dictionary).get(chave, 0.0))
	return s


static func pode(m: Mundo, i: int) -> bool:
	var p := m.pov[i]
	return p["tipo"] == "cidade" and int(p["lado"]) == 0 and int(p.get("marav", 0)) == 0 and float(p.get("obra_m", 0.0)) <= 0.0 and "arquitetos" in m.sabidos


static func comecar(m: Mundo, i: int) -> bool:
	var v: Dictionary = m.pov[i].get("vida", {})
	if not pode(m, i) or m.jogador().ouro < CUSTO or float(v.get("lenha", 0.0)) < LENHA:
		return false
	m.jogador().ouro -= CUSTO
	v["lenha"] = float(v["lenha"]) - LENHA
	m.pov[i]["obra_m"] = DIAS
	return true


static func dia(m: Mundo) -> void:
	for i in m.pov.size():
		var p := m.pov[i]
		if p["tipo"] != "cidade" or int(p.get("marav", 0)) == 1:
			continue
		if float(p.get("obra_m", 0.0)) > 0.0:
			p["obra_m"] = float(p["obra_m"]) - (1.0 - Saber.ef(m, "obra_dias") if int(p["lado"]) == 0 else 1.0)
			if float(p["obra_m"]) <= 0.0:
				p["marav"] = 1
				m._ev({"tipo": "maravilha", "ic": M[int(p["terra"])]["ic"], "texto": m.L("Maravilha acabada em %s: %s!") % [m.L(p["nome"]), m.L(M[int(p["terra"])]["nome"])]})
				Herois.viu(m, "obra", 12.0)
		elif int(p["lado"]) > 0 and m.dia() > 25 and m.rng.randf() < 0.0025:
			p["obra_m"] = DIAS * 2.0
			m._ev({"tipo": "maravilha", "ic": M[int(p["terra"])]["ic"], "longe": true, "texto": m.L("Em %s começaram a erguer uma maravilha: %s.") % [m.L(p["nome"]), m.L(M[int(p["terra"])]["nome"])]})
