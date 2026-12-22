class_name Desastres
extends RefCounted
## O que o mundo faz sem pedir licença, de longe a longe: o Monte Brasa, terramotos, vagas de frio e cheias.

const DURA := 132.0


static func comecar(m: Mundo) -> void:
	m.vulcao = {"prox": m.hora + 24.0 * m.rng.randf_range(16.0, 34.0), "ate": -1.0}
	m.sismo = {"prox": m.hora + 24.0 * m.rng.randf_range(10.0, 26.0), "h": -999.0, "x": 0.0, "y": 0.0}
	m.vaga = {"prox": m.hora + 24.0 * m.rng.randf_range(12.0, 24.0), "ate": -1.0, "graus": 0.0}


## De 0 (calmo) a 1 (em plena erupção).
static func erupcao(m: Mundo) -> float:
	var f := float(m.vulcao.get("ate", -1.0)) - m.hora
	if f <= 0.0:
		return 0.0
	return minf(1.0, minf(f / 40.0, (DURA - f) / 10.0 + 0.15))


## Só a terra queimada sofre com o vulcão.
static func no_vulcao(x: float, y: float) -> bool:
	return TerrenoMundo.regiao(x, y) == 2


static func hora(m: Mundo) -> void:
	if m.vulcao.is_empty():
		comecar(m)
	if m.hora > float(m.vulcao["prox"]):
		m.vulcao = {"prox": m.hora + DURA + 24.0 * m.rng.randf_range(38.0, 75.0), "ate": m.hora + DURA}
		m._ev({"tipo": "vulcao", "ic": "volcano", "lado": 1, "texto": m.L("O Monte Brasa rebentou! A lava corre pela terra queimada e a cinza tapa o sol.")})
		for i in m.pov.size():
			var p := m.pov[i]
			if no_vulcao(p["x"], p["y"]):
				p["tam"] = maxf(60.0, float(p["tam"]) - m.rng.randf_range(6.0, 14.0))
				_vida(p, 0.05, -10.0)
	if m.hora > float(m.sismo["prox"]):
		_terramoto(m)
	if m.hora > float(m.vaga["prox"]):
		var g := m.rng.randf_range(7.0, 12.0) + (4.0 if Vida.estacao(m) == 3 else 0.0)
		m.vaga = {"prox": m.hora + 24.0 * m.rng.randf_range(16.0, 34.0), "ate": m.hora + 24.0 * m.rng.randf_range(3.0, 6.0), "graus": g}
		m._ev({"tipo": "frio", "ic": "snowflake-2", "lado": 1, "texto": m.L("Vem aí uma vaga de frio: menos %d graus durante uns dias. Junta lenha.") % roundi(g)})
	if m.rng.randf() < 0.0012 and Vida.estacao(m) in [0, 2]:
		_cheia(m)


static func _vida(p: Dictionary, doentes: float, esperanca: float) -> void:
	var v: Dictionary = p.get("vida", {})
	if v.is_empty():
		return
	v["doentes"] = float(v["doentes"]) + float(v["gente"]) * doentes
	v["esperanca"] = clampf(float(v["esperanca"]) + esperanca, 0.0, 100.0)


static func _terramoto(m: Mundo) -> void:
	var e := m.pov[m.rng.randi() % m.pov.size()]
	var c := Vector2(e["x"], e["y"]) + Vector2.from_angle(m.rng.randf() * TAU) * m.rng.randf_range(100.0, 900.0)
	m.sismo = {"prox": m.hora + 24.0 * m.rng.randf_range(22.0, 50.0), "h": m.hora, "x": c.x, "y": c.y}
	var nomes: Array[String] = []
	for i in m.pov.size():
		var p := m.pov[i]
		var d := c.distance_to(Vector2(p["x"], p["y"]))
		if d > 1700.0:
			continue
		var f := 1.0 - d / 1700.0
		p["tam"] = maxf(55.0, float(p["tam"]) - 22.0 * f)
		p["guarda"] = float(p["guarda"]) * (1.0 - 0.25 * f)
		for k: String in p["distritos"]:
			if int(p["distritos"][k]) > 1 and m.rng.randf() < 0.28 * f:
				p["distritos"][k] = int(p["distritos"][k]) - 1
		_vida(p, 0.10 * f, -14.0 * f)
		var v: Dictionary = p.get("vida", {})
		if not v.is_empty():
			for l: Dictionary in v["lotes"]:
				if l["t"] != "" and m.rng.randf() < 0.22 * f:
					l["n"] = int(l["n"]) - 1
					if int(l["n"]) <= 0:
						l["t"] = ""
						l["n"] = 0
						l["g"] = 0
		if p["tipo"] != "aldeia":
			nomes.append(m.L(p["nome"]))
	m._ev({"tipo": "sismo", "ic": "earth-crack", "lado": 1, "texto": m.L("A terra tremeu! Caíram casas em: %s.") % ", ".join(nomes) if not nomes.is_empty() else m.L("A terra tremeu ao longe.")})


static func _cheia(m: Mundo) -> void:
	for _t in 20:
		var i := m.rng.randi() % m.pov.size()
		var p := m.pov[i]
		var perto := false
		for o: Vector2 in [Vector2(0, 0), Vector2(260, 0), Vector2(-260, 0), Vector2(0, 260), Vector2(0, -260)]:
			perto = perto or TerrenoMundo.rio_em(float(p["x"]) + o.x, float(p["y"]) + o.y) > -60
		if not perto:
			continue
		p["tam"] = maxf(60.0, float(p["tam"]) - 7.0)
		(p["mexido"] as Dictionary)["trigo"] = float((p["mexido"] as Dictionary).get("trigo", 0.0)) + 0.4
		var v: Dictionary = p.get("vida", {})
		if not v.is_empty():
			v["comida"] = float(v["comida"]) * 0.6
		m._ev({"tipo": "cheia", "ic": "wave-crest", "lado": 1, "longe": not m.conhecido(p["x"], p["y"]), "texto": m.L("O rio saiu do leito em %s e levou parte das colheitas.") % m.L(p["nome"])})
		return
