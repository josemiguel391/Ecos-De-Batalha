class_name Especiais
extends RefCounted
## O ataque especial de cada monstro. Primeiro levanta-se (dá tempo de o ver chegar), depois acontece, e a seguir precisa de descansar.
## Os teus só o fazem quando mandas, mas ao fim de um bocado sem ordens decidem sozinhos.

## prep: segundos a preparar; vai: segundos a andar até lá; fica: segundos a recompor-se; alc: até onde chega.
const E := {
	"golem": {"nome": "A racha", "faz": "Bate com os dois punhos e abre o chão à frente dele. O que sai de lá arde.", "cada": 26.0, "prep": 0.9, "vai": 0.0, "fica": 0.9, "alc": 210.0, "cor": "ff8a34"},
	"troll": {"nome": "Pedregulho", "faz": "Arranca uma pedra do chão e atira-a para onde estiver o rato.", "cada": 22.0, "prep": 1.3, "vai": 0.0, "fica": 0.7, "alc": 400.0, "cor": "8fe0ff"},
	"minotauro": {"nome": "A direito", "faz": "Baixa a cabeça e corre em linha reta. Passa por cima de tudo o que apanhar.", "cada": 25.0, "prep": 0.8, "vai": 0.9, "fica": 0.6, "alc": 320.0, "cor": "d84a3a"},
	"escorpiao": {"nome": "Por baixo", "faz": "Mete-se na terra e sai debaixo dos pés do inimigo. O veneno vem com ele.", "cada": 28.0, "prep": 0.9, "vai": 1.4, "fica": 0.7, "alc": 340.0, "cor": "f060a8"},
	"leao": {"nome": "Rugido de pedra", "faz": "Ruge para a frente. Quem o ouve perde a vontade de lutar, e os teus ganham-na.", "cada": 27.0, "prep": 0.8, "vai": 0.0, "fica": 1.3, "alc": 250.0, "cor": "f878b0"},
	"grifo": {"nome": "Voo picado", "faz": "Levanta voo e cai em cima de quem escolheres. É bom contra arqueiros.", "cada": 26.0, "prep": 0.6, "vai": 1.2, "fica": 0.6, "alc": 420.0, "cor": "f4c850"},
	"lobo": {"nome": "O uivo", "faz": "Uiva para a lua. Durante 12 segundos bate duas vezes mais depressa, e os inimigos perto dele têm medo.", "cada": 30.0, "prep": 0.7, "vai": 0.0, "fica": 1.1, "alc": 200.0, "cor": "fcc452"},
	"cogumelo": {"nome": "Sesta", "faz": "Enche o ar de esporos à volta dele. Quem lá estiver adormece em pé durante 8 segundos.", "cada": 28.0, "prep": 0.9, "vai": 0.0, "fica": 0.9, "alc": 140.0, "cor": "98e44c"},
}
const SOZINHO := 14.0                   ## segundos sem ordens até um dos teus decidir por si
const FURIA := 12.0


static func e_um(id: String) -> bool:
	return id.begins_with("esp_")


static func ficha(id: String) -> Dictionary:
	return E[id.trim_prefix("esp_")]


static func da_companhia(eu: Hoste) -> Array:
	var out := []
	for u in eu.unidades:
		if E.has(u["tipo"]) and int(u["homens"]) > 0:
			out.append({"id": "esp_" + String(u["tipo"]), "forte": false, "vezes": 1})
	return out


static func de_quem(b: Batalha, id: String) -> Unidade:
	for u in b.unidades:
		if u.lado == 0 and u.tipo.chave == id.trim_prefix("esp_"):
			return u
	return null


static func ocupado(b: Batalha, u: Unidade) -> bool:
	return b.tempo < u.esp_ate


static func pronto(b: Batalha, u: Unidade) -> bool:
	return u != null and u.estado == Unidade.OK and b.comecou and not b.acabou and b.tempo >= u.esp_prox and not ocupado(b, u)


## De 0 a 1: quanto falta para poder outra vez.
static func descanso(b: Batalha, u: Unidade) -> float:
	return clampf((u.esp_prox - b.tempo) / float(E[u.tipo.chave]["cada"]), 0.0, 1.0)


static func _perto(b: Batalha, u: Unidade, onde: Vector2, ate: float) -> Unidade:
	var m: Unidade = null
	for e in b.vivas:
		if e.lado != u.lado and e.estado == Unidade.OK and not e.oculta and Batalha.dist(e, u) <= ate + e.raio:
			if m == null or Vector2(e.x, e.y).distance_squared_to(onde) < Vector2(m.x, m.y).distance_squared_to(onde):
				m = e
	return m


static func usar(b: Batalha, id: String, alvo: Unidade, onde: Vector2) -> bool:
	var u := de_quem(b, id)
	if not pronto(b, u):
		return false
	if onde == Vector2.INF:
		onde = Vector2(u.x, u.y)
	var e := alvo if alvo != null and alvo.lado == 1 and alvo.estado == Unidade.OK and Batalha.dist(alvo, u) <= float(E[u.tipo.chave]["alc"]) + alvo.raio else _perto(b, u, onde, float(E[u.tipo.chave]["alc"]))
	return e != null and lancar(b, u, e)


static func lancar(b: Batalha, u: Unidade, e: Unidade) -> bool:
	var ch := u.tipo.chave
	var o: Dictionary = E[ch]
	var de := Vector2(u.x, u.y)
	var para := Vector2(e.x, e.y)
	if ch == "minotauro":
		para += (para - de).normalized() * 90.0           # acaba do outro lado
	if float(o["vai"]) > 0.0:
		para = _ate_onde(b, u, de, para, ch)
		if para.distance_to(de) < 40.0:
			return false
	u.esp_de = de
	u.esp_para = para
	u.t_esp = b.tempo
	u.esp_ate = b.tempo + float(o["prep"]) + float(o["vai"]) + float(o["fica"])
	u.esp_prox = u.esp_ate + float(o["cada"])
	u.esp_feito = false
	u.esp_alvo = e.id
	u.esp_ja = []
	u.dir = (para - de).angle()
	b._ev({"tipo": "especial", "id": ch, "u": u.id, "lado": u.lado, "x": u.x, "y": u.y, "x1": para.x, "y1": para.y, "falta": o["prep"], "vai": o["vai"]})
	return true


## Ninguém cai em água funda, e só o grifo passa por cima de uma muralha.
static func _ate_onde(b: Batalha, u: Unidade, de: Vector2, para: Vector2, ch: String) -> Vector2:
	para = para.clamp(Vector2(40, 40), Vector2(b.larg - 40.0, b.alt - 40.0))
	var bom := de
	for k in range(1, 21):
		var p := de.lerp(para, k / 20.0)
		var mau := b.terreno.agua(p.x, p.y) == 2
		if b.terreno.muralha and ch != "grifo" and (p.y > b.terreno.rio_y(p.x)) != (de.y > b.terreno.rio_y(de.x)):
			mau = true
		if mau and ch != "grifo":
			break
		if not mau:
			bom = p
	return bom


## Quem apanha com aquilo. Devolve quantas unidades foram.
static func _area(b: Batalha, u: Unidade, c: Vector2, raio: float, mata: Vector2, abalo: float, motivo: String) -> int:
	var n := 0
	for e in b.vivas:
		if e.lado == u.lado or e.estado == Unidade.FORA or e.id in u.esp_ja or Magia._longe(b, e, c) > raio:
			continue
		u.esp_ja.append(e.id)
		n += 1
		b._baixas(e, b.rng.randf_range(mata.x, mata.y), Contacto.FRENTE, u, "pisada")
		if not e.tipo.colosso:
			b._abalo(e, abalo, Lingua.t(motivo))
			e.desordem = maxf(e.desordem, 3.5)
			if e.parede:
				e.parede = false
				b.forma(e)
	return n


static func passo(b: Batalha, u: Unidade) -> void:
	var ch := u.tipo.chave
	var o: Dictionary = E[ch]
	var f := b.tempo - u.t_esp
	var prep := float(o["prep"])
	var vai := float(o["vai"])
	var rumo := (u.esp_para - u.esp_de).normalized()
	var onde := u.esp_de
	u.fora_ate = -1.0
	if vai > 0.0 and f >= prep:
		var g := clampf((f - prep) / vai, 0.0, 1.0)
		onde = u.esp_de.lerp(u.esp_para, g * g * (3.0 - 2.0 * g) if ch == "grifo" else g)
		if g < 1.0 and ch in ["grifo", "escorpiao"]:
			u.fora_ate = b.tempo + 0.1                       # no ar ou debaixo da terra, ninguém lhe chega
		if ch == "minotauro" and g < 1.0 and _area(b, u, onde + rumo * 14.0, 40.0, Vector2(6.0, 10.0), 18.0, "Passou-lhes um touro por cima") > 0:
			b._ev({"tipo": "pisada", "u": u.id, "lado": u.lado, "x": onde.x, "y": onde.y, "bicho": ch})
	u.x = onde.x
	u.y = onde.y
	u.dir = rumo.angle()
	u.vel = 0.0
	u.pisa = maxf(u.pisa, 1.2)
	if u.esp_feito or f < prep + vai:
		return
	u.esp_feito = true
	if b.terreno.muralha and ch == "grifo":
		u.lado_muro = 1 if u.y > b.terreno.rio_y(u.x) else -1
	var ev := {"tipo": "especial_cai", "id": ch, "u": u.id, "lado": u.lado, "x": u.x, "y": u.y, "dir": u.dir}
	match ch:
		"golem":
			for k in 7:
				_area(b, u, onde + rumo * (26.0 + k * 28.0), 30.0, Vector2(8.0, 13.0), 17.0, "O chão abriu-se")
		"troll":
			var voa := 0.4 + onde.distance_to(u.esp_para) / 460.0
			b.feiticos.append({"id": "pedra", "lado": u.lado, "x": u.esp_para.x, "y": u.esp_para.y, "cai": b.tempo + voa, "caiu": false, "fim": 0.0, "de": u.id})
			ev["x1"] = u.esp_para.x
			ev["y1"] = u.esp_para.y
			ev["falta"] = voa
		"escorpiao":
			_area(b, u, onde, 52.0, Vector2(5.0, 8.0), 16.0, "Saiu-lhes um bicho do chão")
			for i: int in u.esp_ja:
				b.unidades[i].veneno = maxf(b.unidades[i].veneno, 13.0)
		"grifo":
			_area(b, u, onde, 48.0, Vector2(7.0, 11.0), 17.0, "Caiu-lhes um bicho em cima")
		"leao":
			for e in b.vivas:
				var d := Vector2(e.x - u.x, e.y - u.y)
				if e.estado == Unidade.FORA or d.length() > float(o["alc"]) + e.raio:
					continue
				if e.lado == u.lado:
					e.moral = minf(100.0, e.moral + 12.0)
				elif absf(d.angle_to(rumo)) < 1.0 and not e.tipo.colosso:
					b._abalo(e, 30.0, Lingua.t("Ouviram o leão"))
					e.desordem = maxf(e.desordem, 3.0)
		"lobo":
			u.furia_ate = b.tempo + FURIA
			u.homens = mini(u.homens_max, u.homens + 6)
			for e2 in b.vivas:
				if e2.lado != u.lado and e2.estado == Unidade.OK and not e2.tipo.colosso and Batalha.dist(e2, u) < float(o["alc"]) + e2.raio:
					b._abalo(e2, 19.0 if b.noite > 0.4 else 13.0, Lingua.t("Um uivo"))
		"cogumelo":
			_area(b, u, onde, float(o["alc"]) - 20.0, Vector2(1.0, 3.0), 6.0, "Estão a cair de sono")
			for i2: int in u.esp_ja:
				b.unidades[i2].gelado = maxf(b.unidades[i2].gelado, b.tempo + 8.0)
				b.unidades[i2].folego = maxf(0.0, b.unidades[i2].folego - 30.0)
	b._ev(ev)


## O lado de lá usa-os assim que vale a pena. Os teus só ao fim de um bocado, e não saem do sítio sem ordem para atacar.
static func pensar(b: Batalha, u: Unidade) -> void:
	if not pronto(b, u):
		return
	if u.lado == 0 and b.tempo < u.esp_prox + SOZINHO:
		return
	var ch := u.tipo.chave
	var alc := float(E[ch]["alc"])
	var melhor: Unidade = null
	var vale := 0.0
	var ali := 0
	for e in b.vivas:
		if e.lado == u.lado or e.estado != Unidade.OK or e.oculta:
			continue
		var d := Batalha.dist(e, u)
		if d < 130.0 + e.raio:
			ali += 1
		if d > alc * 0.95 or (ch in ["troll", "minotauro", "escorpiao", "grifo"] and d < 95.0 + e.raio):
			continue
		var v: float = e.homens * (2.2 if ch == "grifo" and e.atira else 1.0) * (0.3 if e.tipo.colosso else 1.0)
		if v > vale:
			vale = v
			melhor = e
	match ch:
		"lobo", "golem":
			if not u.em_combate:
				return
		"cogumelo":
			if ali == 0:
				return
		"leao":
			if ali == 0 and not u.em_combate:
				return
		_:
			if u.lado == 0 and ch != "troll" and (u.ordem == null or melhor == null or u.ordem.alvo != melhor.id):
				return
			if ch == "minotauro" and u.em_combate:
				return
	if melhor != null and vale >= 8.0:
		lancar(b, u, melhor)
