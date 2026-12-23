class_name Direcoes
## Onde fica uma coisa e como lá se chega, dito como se diria a alguém na estrada.


static func terra_mais_perto(m: Mundo, s: Vector2) -> int:
	var melhor := -1
	var dm := INF
	for i in m.pov.size():
		var d := m.porta(i).distance_to(s)
		if d < dm:
			dm = d
			melhor = i
	return melhor


## Por que terras se passa a caminho, pela ordem.
static func por_onde(m: Mundo, de: Vector2, para: Vector2) -> Array[int]:
	var out: Array[int] = []
	var cam := m.caminho(de, para, Mundo._terra_g)
	if cam.is_empty():
		return out
	var a := de
	for b in cam:
		var n := maxi(1, int(a.distance_to(b) / 120.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			for i in m.pov.size():
				if not i in out and m.porta(i).distance_to(p) < 330.0 and m.porta(i).distance_to(de) > 420.0 and m.porta(i).distance_to(para) > 420.0:
					out.append(i)
		a = b
	return out


## "Fica perto de X, nas terras de Y, a norte daqui. Segue por A e B."
static func dizer(m: Mundo, de: Vector2, para: Vector2) -> String:
	if para == Vector2.INF:
		return ""
	var i := terra_mais_perto(m, para)
	var t := ""
	var d := m.porta(i).distance_to(para)
	if d > 60.0 and d < 1500.0:
		t = m.L("Fica a %s de %s, nas terras de %s.") % [Objetivos.rumo(para - m.porta(i)), m.L(m.pov[i]["nome"]), m.L(Mundo.REINOS[int(m.pov[i]["lado"])]["curto"])]
	elif d <= 60.0:
		t = m.L("Fica nas terras de %s.") % m.L(Mundo.REINOS[int(m.pov[i]["lado"])]["curto"])
	if TerrenoMundo.massa(de.x, de.y) != TerrenoMundo.massa(para.x, para.y):
		var porto := porto_mais_perto(m, de)
		return t + " " + (m.L("É do outro lado do mar: pede transporte ao capitão de %s.") % m.L(m.pov[porto]["nome"]) if porto >= 0 else m.L("É do outro lado do mar."))
	var por := por_onde(m, de, para)
	t += " " + m.L("Daqui, segue para %s.") % Objetivos.rumo(para - de)
	if por.size() == 1:
		t += " " + m.L("Passas por %s.") % m.L(m.pov[por[0]]["nome"])
	elif por.size() > 1:
		t += " " + m.L("Passas por %s e depois por %s.") % [m.L(m.pov[por[0]]["nome"]), m.L(m.pov[por[por.size() - 1]]["nome"])]
	return t.strip_edges()


static func porto_mais_perto(m: Mundo, de: Vector2) -> int:
	var melhor := -1
	var dm := INF
	for i in m.pov.size():
		if m.pov[i].has("cais") and TerrenoMundo.massa(m.porta(i).x, m.porta(i).y) == TerrenoMundo.massa(de.x, de.y) and int(m.pov[i]["lado"]) != Mundo.PIRATAS:
			var d := m.porta(i).distance_to(de)
			if d < dm:
				dm = d
				melhor = i
	return melhor


## Onde se arranja barato uma mercadoria, na mesma terra.
static func onde_ha(m: Mundo, bem: String, de: Vector2) -> int:
	var melhor := -1
	var dm := INF
	for i in m.pov.size():
		if bem in (Comercio.FAZ.get(int(m.pov[i]["terra"]), []) as Array) and TerrenoMundo.massa(m.porta(i).x, m.porta(i).y) == TerrenoMundo.massa(de.x, de.y):
			var d := m.porta(i).distance_to(de)
			if d < dm:
				dm = d
				melhor = i
	return melhor
