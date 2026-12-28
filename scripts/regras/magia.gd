class_name Magia
extends RefCounted
## Os três feitiços dos magos. Demoram um instante a cair: quem vê a marca no chão ainda pode sair de lá.

const F := {
	"fogo": {"nome": "Meteoro", "ic": "fire", "faz": "Cai uma pedra a arder onde estiver o rato. Mata muitos e deixa o chão em chamas.", "atraso": 1.7, "raio": 58.0, "cor": "ff8a34"},
	"gelo": {"nome": "Geada", "ic": "snowflake-1", "faz": "Congela o chão. Quem lá estiver mal se consegue mexer durante 9 segundos.", "atraso": 0.9, "raio": 62.0, "cor": "8fe0ff"},
	"raio": {"nome": "Raio", "ic": "lightning-storm", "faz": "Acerta numa unidade e salta para as três mais perto.", "atraso": 0.0, "raio": 0.0, "cor": "cfd6ff"},
}
const BALA := {"raio": 26.0}            ## a bola do canhão de fogo
const PEDRA := {"raio": 46.0}           ## o pedregulho do troll
const ARDE := 6.0                       ## quanto tempo fica o fogo no chão


static func e_um(id: String) -> bool:
	return F.has(id)


## Os que a companhia leva para a batalha, no mesmo formato dos poderes dos companheiros.
static func da_companhia(eu: Hoste) -> Array:
	for u in eu.unidades:
		if u["tipo"] == "magos" and int(u["homens"]) > 0:
			return ["fogo", "gelo", "raio"].map(func(id: String) -> Dictionary: return {"id": id, "forte": false, "vezes": 1})
	return []


static func _magos(b: Batalha, lado: int) -> Unidade:
	for u in b.vivas:
		if u.lado == lado and u.tipo.chave == "magos" and u.estado == Unidade.OK:
			return u
	return null


static func usar(b: Batalha, p: Dictionary, alvo: Unidade, onde: Vector2) -> bool:
	var u := _magos(b, 0)
	if u == null or int(p["vezes"]) <= 0 or not b.comecou or b.acabou:
		return false
	var e := alvo
	if e == null or e.lado == 0 or e.estado != Unidade.OK:
		e = null
		var perto := onde if onde != Vector2.INF else Vector2(u.x, u.y)
		for d in b.vivas:
			if d.lado == 1 and d.estado == Unidade.OK and not d.oculta and (e == null or perto.distance_squared_to(Vector2(d.x, d.y)) < perto.distance_squared_to(Vector2(e.x, e.y))):
				e = d
	if e == null:
		return false
	u.t_pisa = b.tempo
	lancar(b, 0, String(p["id"]), e, onde if p["id"] != "raio" and alvo == null else Vector2.INF)
	p["vezes"] = int(p["vezes"]) - 1
	return true


static func lancar(b: Batalha, lado: int, id: String, alvo: Unidade, onde: Vector2 = Vector2.INF) -> void:
	var p := onde if onde != Vector2.INF else Vector2(alvo.x, alvo.y)
	if id == "raio":
		_raio(b, lado, alvo)
		return
	b.feiticos.append({"id": id, "lado": lado, "x": p.x, "y": p.y, "cai": b.tempo + float(F[id]["atraso"]), "caiu": false, "fim": 0.0})
	b._ev({"tipo": "feitico", "id": id, "lado": lado, "x": p.x, "y": p.y, "falta": F[id]["atraso"]})


static func _raio(b: Batalha, lado: int, alvo: Unidade) -> void:
	var pts := [[alvo.x, alvo.y]]
	var ja := [alvo]
	var de := alvo
	for k in 4:
		b._baixas(de, b.rng.randf_range(4.0, 7.0) * (1.0 - k * 0.15), Contacto.FRENTE, _magos(b, lado), "magia")
		b._abalo(de, 15.0, Lingua.t("Um raio"))
		var prox: Unidade = null
		for e in b.vivas:
			if e.lado != lado and e.estado == Unidade.OK and e not in ja and Batalha.dist(e, de) < 230.0 and (prox == null or Batalha.dist(e, de) < Batalha.dist(prox, de)):
				prox = e
		if prox == null:
			break
		ja.append(prox)
		pts.append([prox.x, prox.y])
		de = prox
	b._ev({"tipo": "raio", "lado": lado, "x": alvo.x, "y": alvo.y, "pts": pts})


## A bola do canhão: vai pelo ar e só faz mal quando chega.
static func disparar(b: Batalha, u: Unidade, alvo: Unidade) -> void:
	var voa := 0.35 + Batalha.dist(u, alvo) / 420.0
	var p := Vector2(alvo.x, alvo.y)
	if alvo.estado == Unidade.OK and alvo.vel > 2.0:
		p += Vector2.from_angle(alvo.dir) * alvo.vel * voa * 0.8        # aponta à frente de quem anda
	p += Vector2(b.rng.randf_range(-16.0, 16.0), b.rng.randf_range(-12.0, 12.0))
	b.feiticos.append({"id": "bala", "lado": u.lado, "x": p.x, "y": p.y, "cai": b.tempo + voa, "caiu": false, "fim": 0.0, "de": u.id})
	b._ev({"tipo": "canhao", "u": u.id, "lado": u.lado, "x": p.x, "y": p.y, "x0": u.x, "y0": u.y, "falta": voa})


## A que distância está o ponto do corpo da unidade (e não do meio dela).
static func _longe(b: Batalha, u: Unidade, c: Vector2) -> float:
	return b._mais_perto_em(u, c.x, c.y).distance_to(c) - u.raio * 0.6


static func passo(b: Batalha, dt: float) -> void:
	for i in range(b.feiticos.size() - 1, -1, -1):
		var f: Dictionary = b.feiticos[i]
		var o: Dictionary = F.get(f["id"], PEDRA if f["id"] == "pedra" else BALA)
		var c := Vector2(f["x"], f["y"])
		if not f["caiu"]:
			if b.tempo < float(f["cai"]):
				continue
			f["caiu"] = true
			f["fim"] = b.tempo + ARDE
			b._ev({"tipo": "feitico_cai", "id": f["id"], "lado": f["lado"], "x": c.x, "y": c.y})
			for u in b.vivas:
				if u.estado == Unidade.FORA or _longe(b, u, c) > float(o["raio"]):
					continue
				if f["id"] == "bala":
					b._baixas(u, b.rng.randf_range(6.0, 11.0) * (1.0 if u.lado != int(f["lado"]) else 0.5), Contacto.FRENTE, b.unidades[int(f["de"])], "fogo")
					b._abalo(u, 11.0, Lingua.t("Uma bola de fogo"))
					u.desordem = maxf(u.desordem, 2.5)
					continue
				if f["id"] == "pedra":
					b._baixas(u, b.rng.randf_range(9.0, 14.0) * (1.0 if u.lado != int(f["lado"]) else 0.5), Contacto.FRENTE, b.unidades[int(f["de"])], "pisada")
					b._abalo(u, 18.0, Lingua.t("Caiu-lhes uma pedra em cima"))
					u.desordem = maxf(u.desordem, 4.0)
					continue
				if f["id"] == "gelo":
					if u.lado != int(f["lado"]):
						u.gelado = b.tempo + 9.0
						b._baixas(u, b.rng.randf_range(1.0, 3.0), Contacto.FRENTE, _magos(b, f["lado"]), "magia")
				else:
					# o fogo não escolhe lados
					b._baixas(u, b.rng.randf_range(9.0, 15.0) * (1.0 if u.lado != int(f["lado"]) else 0.5), Contacto.FRENTE, _magos(b, f["lado"]), "fogo")
					b._abalo(u, 22.0, Lingua.t("Caiu-lhes o céu em cima"))
					u.desordem = maxf(u.desordem, 4.0)
			if f["id"] != "fogo":
				b.feiticos.remove_at(i)
			continue
		if b.tempo >= float(f["fim"]):
			b.feiticos.remove_at(i)
			continue
		for u2 in b.vivas:
			if u2.estado == Unidade.OK and _longe(b, u2, c) < float(o["raio"]) * 0.6:
				u2.queima += dt * 0.9
				u2.moral -= dt * 1.5
				if u2.queima >= 1.0:
					u2.queima -= 1.0
					b._baixas(u2, 1.0, Contacto.FRENTE, null, "fogo")
