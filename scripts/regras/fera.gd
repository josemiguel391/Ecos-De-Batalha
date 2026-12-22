class_name Fera
extends RefCounted
## O dragão numa batalha: anda em círculos lá em cima, desce a cuspir fogo e às vezes pousa. É no chão que se mata.
## Vive em Batalha.fera: {x, y, z (altura), vida, fase, t, dir, alvo, fogo}

const RONDA := 6.5
const CHAO := 9.0


static func nova(vida: float) -> Dictionary:
	return {"x": 900.0, "y": 120.0, "z": 120.0, "vida": vida, "fase": "ronda", "t": 0.0, "dir": 1.0, "alvo": -1, "ang": -1.6, "dx": 0.0, "dy": 1.0, "fogo": 0.0, "so": 0.0}


static func viva(b: Batalha) -> bool:
	return not b.fera.is_empty() and float(b.fera["vida"]) > 0.0 and b.fera["fase"] != "foge"


static func passo(b: Batalha, dt: float) -> void:
	var d := b.fera
	d["t"] = float(d["t"]) + dt
	d["fogo"] = maxf(0.0, float(d["fogo"]) - dt)
	var ax := float(d["x"])
	match String(d["fase"]):
		"ronda":
			d["ang"] = float(d["ang"]) + dt * 0.62
			var al := Vector2(900.0 + cos(d["ang"]) * 560.0, 470.0 + sin(d["ang"]) * 300.0)
			_ir(d, al, 300.0 * dt)
			d["z"] = move_toward(float(d["z"]), 120.0, 60.0 * dt)
			if float(d["t"]) > RONDA:
				var u := _alvo(b)
				if u != null:
					d["alvo"] = u.id
					d["fase"] = "desce"
					d["t"] = 0.0
					var v := (Vector2(u.x, u.y) - Vector2(d["x"], d["y"])).normalized()
					d["dx"] = v.x
					d["dy"] = v.y
					b._ev({"tipo": "fera", "o": "desce", "x": u.x, "y": u.y, "lado": 1})
		"desce":
			var u2 := b.unidades[int(d["alvo"])]
			_ir(d, Vector2(u2.x, u2.y) - Vector2(d["dx"], d["dy"]) * 90.0, 330.0 * dt)
			d["z"] = move_toward(float(d["z"]), 34.0, 95.0 * dt)
			if Vector2(d["x"], d["y"]).distance_to(Vector2(u2.x, u2.y)) < 105.0 or float(d["t"]) > 5.0:
				d["fase"] = "cospe"
				d["t"] = 0.0
				d["n"] = 0
				b._ev({"tipo": "fera", "o": "fogo", "x": d["x"], "y": d["y"], "lado": 1})
		"cospe":
			d["fogo"] = 0.3
			_ir(d, Vector2(d["x"], d["y"]) + Vector2(d["dx"], d["dy"]) * 200.0, 120.0 * dt)
			if float(d["t"]) > 0.35 * (int(d["n"]) + 1):
				d["n"] = int(d["n"]) + 1
				var f := Vector2(d["x"], d["y"]) + Vector2(d["dx"], d["dy"]) * 85.0
				b._ev({"tipo": "fera", "o": "chama", "x": f.x, "y": f.y, "lado": 1})
				for u3 in b.vivas:
					if u3.estado != Unidade.FORA and f.distance_to(Vector2(u3.x, u3.y)) < 62.0 + u3.meia_larg * 0.5:
						b._baixas(u3, b.rng.randf_range(1.2, 2.6), Contacto.FRENTE, null, "flechas")
						b._abalo(u3, 2.6)
			if float(d["t"]) > 1.8:
				d["t"] = 0.0
				d["fase"] = "pousada" if b.rng.randf() < 0.68 else "ronda"
				if d["fase"] == "pousada":
					b._ev({"tipo": "fera", "o": "pousa", "x": d["x"], "y": d["y"], "lado": 1})
		"pousada":
			d["z"] = move_toward(float(d["z"]), 0.0, 70.0 * dt)
			d["x"] = clampf(float(d["x"]), 120.0, b.larg - 120.0)
			d["y"] = clampf(float(d["y"]), 120.0, b.alt - 90.0)
			for u4 in b.vivas:
				if u4.lado == 0 and u4.estado == Unidade.OK and Vector2(d["x"], d["y"]).distance_to(Vector2(u4.x, u4.y)) < 58.0 + u4.meia_prof:
					b._baixas(u4, 0.75 * dt, Contacto.FRENTE, null, "corpo")
			if float(d["t"]) > CHAO:
				d["t"] = 0.0
				d["fase"] = "ronda"
				d["ang"] = (Vector2(d["x"], d["y"]) - Vector2(900, 470)).angle()
		"foge":
			d["z"] = float(d["z"]) + 60.0 * dt
			_ir(d, Vector2(d["x"], -900.0), 340.0 * dt)
			return
		"morta":
			d["z"] = move_toward(float(d["z"]), 0.0, 130.0 * dt)
			return
	if absf(float(d["x"]) - ax) > 0.02:
		d["dir"] = signf(float(d["x"]) - ax)
	_levar(b, dt)
	# quando já não há mais ninguém do lado dela, cansa-se e foge
	if b.forca(1) <= 0:
		d["so"] = float(d["so"]) + dt
		if float(d["so"]) > 150.0:
			d["fase"] = "foge"
			b._ev({"tipo": "fera", "o": "foge", "x": d["x"], "y": d["y"], "lado": 1})


static func _ir(d: Dictionary, al: Vector2, q: float) -> void:
	var p := Vector2(d["x"], d["y"]).move_toward(al, q)
	d["x"] = p.x
	d["y"] = p.y


static func _alvo(b: Batalha) -> Unidade:
	var us: Array[Unidade] = []
	for u in b.vivas:
		if u.lado == 0 and u.estado == Unidade.OK:
			us.append(u)
			if not u.e_general:
				us.append(u)
	return us[b.rng.randi() % us.size()] if not us.is_empty() else null


## Flechas de longe, lanças e machados quando está no chão.
static func _levar(b: Batalha, dt: float) -> void:
	var d := b.fera
	var chao: bool = float(d["z"]) < 12.0
	var p := Vector2(d["x"], d["y"])
	var dano := 0.0
	for u in b.vivas:
		if u.lado != 0 or u.estado != Unidade.OK:
			continue
		var l := p.distance_to(Vector2(u.x, u.y))
		if u.atira and u.flechas > 0 and l < 330.0:
			dano += u.homens * (0.0085 if chao else 0.0048)
			if b.rng.randf() < dt * 0.9:
				b._ev({"tipo": "fera", "o": "seta", "x": u.x, "y": u.y, "lado": 0})
		elif chao and l < 66.0 + maxf(u.meia_prof, u.meia_larg * 0.6):
			dano += u.homens * (0.021 if u.tipo.chave in ["lanceiros", "falange", "machados"] else 0.014)
	if dano <= 0.0:
		return
	d["vida"] = float(d["vida"]) - dano * dt
	if float(d["vida"]) <= 0.0:
		d["vida"] = 0.0
		d["fase"] = "morta"
		d["t"] = 0.0
		b._ev({"tipo": "fera", "o": "morre", "x": d["x"], "y": d["y"], "lado": 0})
		for u2 in b.vivas:
			if u2.lado == 0:
				u2.moral = minf(100.0, u2.moral + 25.0)
			else:
				b._abalo(u2, 40.0)
