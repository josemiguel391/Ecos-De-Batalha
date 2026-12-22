class_name Maquinas
extends RefCounted
## As máquinas de um assalto: o aríete que vai à porta, a torre e as escadas que encostam à muralha, os trabucos que atiram.
## Vivem em Batalha.maquinas: {q, x, y, v (passagem que abrem), fase, t}. As pedras no ar em Batalha.pedras.

const ANDA := {"ariete": 20.0, "torre": 14.0, "escada": 34.0}
const PARA := {"ariete": 34.0, "torre": 32.0, "escada": 22.0}


## Junta ao cenário as máquinas que o cerco construiu. "y0" é a linha da muralha.
static func do_cerco(cerco: Dictionary, passagens: Array, y0: float) -> Array:
	var l: Array = []
	for k in passagens.size():
		var v: Dictionary = passagens[k]
		match String(v["como"]):
			"porta":
				l.append({"q": "ariete", "x": v["x"], "y": y0 + 175.0, "v": k})
			"torre":
				l.append({"q": "torre", "x": v["x"], "y": y0 + 235.0, "v": k})
			"escada":
				l.append({"q": "escada", "x": v["x"], "y": y0 + 150.0, "v": k})
	for t in int(cerco.get("trabuco", 0)):
		l.append({"q": "trabuco", "x": [330.0, 1480.0, 900.0][t % 3], "y": 868.0, "v": -1, "t": 3.0 + t * 3.5})
	return l


static func passo(b: Batalha, dt: float) -> void:
	for k in b.maquinas.size():
		var q: Dictionary = b.maquinas[k]
		var y0 := b.terreno.rio_y(q["x"])
		if q["q"] == "trabuco":
			q["t"] = float(q["t"]) - dt
			if float(q["t"]) <= 0.0:
				q["t"] = b.rng.randf_range(9.0, 12.0)
				q["tiro"] = b.tempo
				_atirar(b, q, y0)
			continue
		match String(q.get("fase", "anda")):
			"anda":
				q["y"] = maxf(y0 + float(PARA[q["q"]]), float(q["y"]) - float(ANDA[q["q"]]) * dt)
				if float(q["y"]) <= y0 + float(PARA[q["q"]]) + 0.1:
					q["fase"] = "bate" if q["q"] == "ariete" else "feito"
					q["t"] = 0.0
					q["golpes"] = 0
					if q["q"] != "ariete":
						_abrir(b, int(q["v"]))
			"bate":
				q["t"] = float(q["t"]) + dt
				if float(q["t"]) >= 1.9:
					q["t"] = 0.0
					q["golpes"] = int(q["golpes"]) + 1
					b._ev({"tipo": "pancada", "x": q["x"], "y": y0, "lado": 0})
					if int(q["golpes"]) >= 5:
						q["fase"] = "feito"
						_abrir(b, int(q["v"]))
		# a porta já caiu: tira-se o aríete do caminho
		if q["q"] == "ariete" and q.get("fase", "") == "feito":
			q["x"] = move_toward(float(q["x"]), float(b.terreno.vaus[int(q["v"])]["x"]) + 128.0, 26.0 * dt)
			q["y"] = move_toward(float(q["y"]), y0 + 74.0, 14.0 * dt)
	var i := 0
	while i < b.pedras.size():
		var p: Dictionary = b.pedras[i]
		p["t"] = float(p["t"]) + dt
		if float(p["t"]) >= float(p["dur"]):
			b.pedras.remove_at(i)
			_cair(b, p)
		else:
			i += 1


static func _abrir(b: Batalha, k: int) -> void:
	var v: Dictionary = b.terreno.vaus[k]
	if not v.get("fechada", false):
		return
	v["fechada"] = false
	b._ev({"tipo": "aberta", "como": v["como"], "x": v["x"], "y": v["y"], "lado": 0})
	for u in b.vivas:
		if u.lado == 1 and u.estado == Unidade.OK and absf(u.x - float(v["x"])) < 220.0:
			b._abalo(u, 4.0)


static func _atirar(b: Batalha, q: Dictionary, y0: float) -> void:
	var al := {}
	# metade das vezes à muralha que ainda falta deitar abaixo, senão a quem está atrás dela
	for k in b.terreno.vaus.size():
		if b.terreno.vaus[k]["como"] == "brecha" and b.terreno.vaus[k].get("fechada", false):
			al = {"x": float(b.terreno.vaus[k]["x"]) + b.rng.randf_range(-30, 30), "y": y0, "v": k}
	if al.is_empty() or b.rng.randf() < 0.4:
		var us: Array[Unidade] = []
		for u in b.vivas:
			if u.lado == 1 and u.estado == Unidade.OK and u.lado_muro < 0 and u.contactos.is_empty():
				us.append(u)
		if not us.is_empty():
			var a: Unidade = us[b.rng.randi() % us.size()]
			al = {"x": a.x + b.rng.randf_range(-45, 45), "y": a.y + b.rng.randf_range(-25, 25), "v": -1}
	if al.is_empty():
		return
	al.merge({"x0": q["x"], "y0": q["y"], "t": 0.0, "dur": 2.4})
	b.pedras.append(al)
	b._ev({"tipo": "trabuco", "x": q["x"], "y": q["y"], "lado": 0})


static func _cair(b: Batalha, p: Dictionary) -> void:
	b._ev({"tipo": "pedra", "x": p["x"], "y": p["y"], "lado": 0, "muro": int(p["v"]) >= 0})
	if int(p["v"]) >= 0:
		var v: Dictionary = b.terreno.vaus[int(p["v"])]
		v["golpes"] = int(v.get("golpes", 0)) + 1
		if int(v["golpes"]) >= 3:
			_abrir(b, int(p["v"]))
		return
	for u in b.vivas:
		var d := Vector2(u.x - float(p["x"]), u.y - float(p["y"])).length()
		if u.estado != Unidade.FORA and d < maxf(u.meia_larg, u.meia_prof) + 14.0:
			b._baixas(u, b.rng.randf_range(1.5, 4.5), Contacto.FRENTE, null, "flechas")
			b._abalo(u, 3.0)


## A passagem fechada mais à mão ainda está a ser aberta?
static func a_abrir(b: Batalha) -> bool:
	return b.terreno.vaus.any(func(v: Dictionary) -> bool: return v.get("fechada", false) and v["como"] != "brecha")
