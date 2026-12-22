class_name Maquinas
extends RefCounted
## As máquinas de um assalto: o aríete que vai à porta, a torre e as escadas que encostam à muralha, os trabucos que atiram.
## Vivem em Batalha.maquinas: {q, x, y, v (passagem que abrem), fase, t}. As pedras no ar em Batalha.pedras.

const ANDA := {"ariete": 20.0, "torre": 14.0, "escada": 34.0}
const PARA := {"ariete": 34.0, "torre": 32.0, "escada": 22.0}


## Junta ao cenário as máquinas que o cerco construiu. "y0" é a linha da muralha; "s" diz de que lado vêm (1: de baixo).
static func do_cerco(cerco: Dictionary, passagens: Array, y0: float, s: float = 1.0) -> Array:
	var l: Array = []
	for k in passagens.size():
		var v: Dictionary = passagens[k]
		match String(v["como"]):
			"porta":
				l.append({"q": "ariete", "x": v["x"], "y": y0 + s * 175.0, "v": k})
			"torre":
				l.append({"q": "torre", "x": v["x"], "y": y0 + s * 235.0, "v": k})
			"escada":
				l.append({"q": "escada", "x": v["x"], "y": y0 + s * 150.0, "v": k})
	for t in int(cerco.get("trabuco", 0)):
		l.append({"q": "trabuco", "x": [330.0, 1480.0, 900.0][t % 3], "y": 868.0 if s > 0.0 else 62.0, "v": -1, "t": 3.0 + t * 3.5})
	return l


static func passo(b: Batalha, dt: float) -> void:
	var s := 1.0 if b.terreno.muro_dono == 1 else -1.0
	var de := 1 - b.terreno.muro_dono
	_oleo_da_ia(b)
	_sem_saida(b, dt)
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
				var fim := y0 + s * float(PARA[q["q"]])
				q["y"] = move_toward(float(q["y"]), fim, float(ANDA[q["q"]]) * dt)
				if absf(float(q["y"]) - fim) < 0.1:
					q["fase"] = "bate" if q["q"] == "ariete" else "feito"
					q["t"] = 0.0
					q["golpes"] = 0
					if q["q"] != "ariete":
						_abrir(b, int(q["v"]))
			"arde":
				pass
			"bate":
				q["t"] = float(q["t"]) + dt
				if float(q["t"]) >= 1.9:
					q["t"] = 0.0
					q["golpes"] = int(q["golpes"]) + 1
					b._ev({"tipo": "pancada", "x": q["x"], "y": y0, "lado": de})
					if int(q["golpes"]) >= 5:
						q["fase"] = "feito"
						_abrir(b, int(q["v"]))
		if q.get("fase", "") == "arde":
			q["t"] = float(q.get("t", 0.0)) + dt
			continue
		# a porta já caiu: tira-se o aríete do caminho
		if q["q"] == "ariete" and q.get("fase", "") == "feito":
			q["x"] = move_toward(float(q["x"]), float(b.terreno.vaus[int(q["v"])]["x"]) + 128.0, 26.0 * dt)
			q["y"] = move_toward(float(q["y"]), y0 + s * 74.0, 14.0 * dt)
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
	b._ev({"tipo": "aberta", "como": v["como"], "x": v["x"], "y": v["y"], "lado": 1 - b.terreno.muro_dono})
	for u in b.vivas:
		if u.lado == b.terreno.muro_dono and u.estado == Unidade.OK and absf(u.x - float(v["x"])) < 220.0:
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
			if u.lado == b.terreno.muro_dono and u.estado == Unidade.OK and u.contactos.is_empty():
				us.append(u)
		if not us.is_empty():
			var a: Unidade = us[b.rng.randi() % us.size()]
			al = {"x": a.x + b.rng.randf_range(-45, 45), "y": a.y + b.rng.randf_range(-25, 25), "v": -1}
	if al.is_empty():
		return
	al.merge({"x0": q["x"], "y0": q["y"], "t": 0.0, "dur": 2.4})
	b.pedras.append(al)
	b._ev({"tipo": "trabuco", "x": q["x"], "y": q["y"], "lado": 1 - b.terreno.muro_dono})


static func _cair(b: Batalha, p: Dictionary) -> void:
	b._ev({"tipo": "pedra", "x": p["x"], "y": p["y"], "lado": 1 - b.terreno.muro_dono, "muro": int(p["v"]) >= 0})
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


# ---------- óleo a ferver ----------

const ESPERA_OLEO := 13.0


## Um caldeirão por cima de cada passagem que se possa forçar.
static func caldeiroes(passagens: Array, cargas: int) -> Array:
	var l: Array = []
	for v: Dictionary in passagens:
		if v["como"] in ["porta", "escada", "torre"] and v.get("fechada", false):
			l.append({"x": v["x"], "cargas": cargas, "pronto": 4.0, "verteu": -9.0})
	return l


## Quantos homens estão debaixo deste caldeirão.
static func debaixo(b: Batalha, k: int) -> int:
	var c: Dictionary = b.oleo[k]
	var y0 := b.terreno.rio_y(c["x"])
	var s := 1.0 if b.terreno.muro_dono == 1 else -1.0
	var n := 0
	for u in b.vivas:
		if u.lado != b.terreno.muro_dono and u.estado == Unidade.OK and absf(u.x - float(c["x"])) < 52.0 + u.meia_larg * 0.6 and (u.y - y0) * s > -30.0 and (u.y - y0) * s < 64.0 + u.meia_prof:
			n += u.homens
	return n


static func pode_verter(b: Batalha, k: int) -> bool:
	return b.comecou and not b.acabou and int(b.oleo[k]["cargas"]) > 0 and b.tempo >= float(b.oleo[k]["pronto"])


static func verter(b: Batalha, k: int) -> bool:
	if not pode_verter(b, k):
		return false
	var c: Dictionary = b.oleo[k]
	var y0 := b.terreno.rio_y(c["x"])
	var s := 1.0 if b.terreno.muro_dono == 1 else -1.0
	c["cargas"] = int(c["cargas"]) - 1
	c["pronto"] = b.tempo + ESPERA_OLEO
	c["verteu"] = b.tempo
	b._ev({"tipo": "oleo", "x": c["x"], "y": y0 + s * 26.0, "lado": b.terreno.muro_dono})
	for u in b.vivas:
		if u.lado != b.terreno.muro_dono and u.estado == Unidade.OK and absf(u.x - float(c["x"])) < 52.0 + u.meia_larg * 0.6 and (u.y - y0) * s > -30.0 and (u.y - y0) * s < 64.0 + u.meia_prof:
			b._baixas(u, b.rng.randf_range(7.0, 12.0), Contacto.FRENTE, null, "flechas")
			b._abalo(u, 13.0)
	for q in b.maquinas:
		if q["q"] != "trabuco" and absf(float(q["x"]) - float(c["x"])) < 40.0 and absf(float(q["y"]) - y0) < 74.0 and q.get("fase", "anda") != "arde":
			q["dano"] = int(q.get("dano", 0)) + 1
			if int(q["dano"]) >= (1 if q["q"] == "escada" else 2) and q.get("fase", "") != "feito":
				q["fase"] = "arde"
				b._ev({"tipo": "ardeu", "x": q["x"], "y": q["y"], "lado": b.terreno.muro_dono})
	return true


## O melhor caldeirão para verter agora, ou -1.
static func melhor_caldeirao(b: Batalha) -> int:
	var m := -1
	var mn := 0
	for k in b.oleo.size():
		if pode_verter(b, k):
			var n := debaixo(b, k)
			if n > mn:
				mn = n
				m = k
	return m


static func _oleo_da_ia(b: Batalha) -> void:
	if b.oleo.is_empty() or (b.terreno.muro_dono == 0 and b.ia[0] == null):
		return
	var k := melhor_caldeirao(b)
	if k >= 0 and debaixo(b, k) > 45:
		verter(b, k)


## Sem nenhuma passagem aberta nem máquina a trabalhar, quem ataca acaba por desistir.
static func _sem_saida(b: Batalha, dt: float) -> void:
	for v in b.terreno.vaus:
		if not v.get("fechada", false):
			return
	for q in b.maquinas:
		if q["q"] != "trabuco" and q.get("fase", "anda") != "arde":
			return
		if q["q"] == "trabuco" and b.terreno.vaus.any(func(v2: Dictionary) -> bool: return v2["como"] == "brecha"):
			return
	b.desespero += dt
	if b.desespero > 12.0:
		b.desespero = 0.0
		for u in b.vivas:
			if u.lado != b.terreno.muro_dono and u.estado == Unidade.OK:
				b._abalo(u, 45.0)


## A passagem fechada mais à mão ainda está a ser aberta?
static func a_abrir(b: Batalha) -> bool:
	return b.terreno.vaus.any(func(v: Dictionary) -> bool: return v.get("fechada", false) and v["como"] != "brecha")
