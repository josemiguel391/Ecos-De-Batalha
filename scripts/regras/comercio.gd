class_name Comercio
extends RefCounted
## Mercadorias, preços, recrutas e trabalhos: tudo o que se faz com ouro numa povoação.

const BENS := {
	"trigo": 10, "peixe": 12, "sal": 18, "vinho": 28, "ferro": 40, "peles": 46, "especiarias": 80, "seda": 95,
}
const NOMES := {"trigo": "Trigo", "peixe": "Peixe salgado", "sal": "Sal", "vinho": "Vinho", "ferro": "Ferro", "peles": "Peles", "especiarias": "Especiarias", "seda": "Seda"}

## O que cada reino faz de sobra (barato lá) e o que lhe falta (caro lá).
const FAZ := {1: ["ferro"], 2: ["peles", "peixe"], 3: ["vinho", "sal"], 4: ["especiarias", "sal"], 5: ["seda", "trigo"], 6: ["trigo"], 7: ["peixe"], 8: ["peixe"]}
const QUER := {1: ["trigo", "vinho", "peles"], 2: ["trigo", "vinho", "especiarias"], 3: ["ferro", "trigo", "seda"], 4: ["ferro", "vinho", "seda"], 5: ["especiarias", "peles", "vinho"], 6: ["vinho", "sal", "especiarias"], 7: ["seda", "especiarias", "ferro"], 8: ["vinho", "ferro"]}

## Tropas que se alistam em cada reino: [aldeia, cidade secundária, capital].
const TROPAS := {
	1: [["levas"], ["lanceiros", "arqueiros"], ["pesada", "cavalaria"]],
	2: [["levas"], ["machados", "arqueiros"], ["machados", "pesada"]],
	3: [["levas"], ["falange", "arqueiros"], ["falange", "pesada"]],
	4: [["levas", "arqueiros"], ["lanceiros", "arqueiros"], ["carros", "lanceiros"]],
	5: [["levas"], ["retentores", "arqueiros"], ["retentores", "arqcav"]],
	6: [["levas", "arqueiros"], ["lanceiros", "arqueiros"], ["pesada", "cavalaria"]],
	7: [["levas"], ["besteiros", "lanceiros"], ["besteiros", "pesada"]],
	8: [["corsarios"], ["corsarios"], ["corsarios", "besteiros"]],
}
const CUSTO := {"levas": 4, "lanceiros": 9, "arqueiros": 10, "pesada": 20, "cavalaria": 34, "machados": 17, "falange": 14, "carros": 42, "retentores": 21, "besteiros": 14, "corsarios": 11, "arqcav": 30, "general": 0}
const SOLDO := {"levas": 0.4, "lanceiros": 0.8, "arqueiros": 0.8, "pesada": 1.4, "cavalaria": 2.0, "machados": 1.2, "falange": 1.0, "carros": 2.4, "retentores": 1.5, "besteiros": 1.1, "corsarios": 0.9, "arqcav": 2.0, "general": 0.0}


## O preço de um bem numa povoação, para comprar. Quanto mais compras, mais sobe; com os dias volta ao normal.
static func preco(m: Mundo, i: int, bem: String) -> int:
	var p := m.pov[i]
	var de := int(p.get("terra", p["lado"]))
	var f := 1.0
	if bem in FAZ.get(de, []):
		f = 0.62
	elif bem in QUER.get(de, []):
		f = 1.45
	f *= 0.92 + 0.16 * fposmod(float(p["x"]) * 0.013 + float(p["y"]) * 0.007 + bem.length() * 0.37, 1.0)
	if p["tipo"] == "cidade" and f > 1.0:
		f *= 1.06
	f *= 1.0 - 0.02 * int((p["distritos"] as Dictionary).get("mercado", 0))
	f *= 1.0 + float((p["mexido"] as Dictionary).get(bem, 0.0))
	return maxi(1, roundi(float(BENS[bem]) * f))


static func preco_venda(m: Mundo, i: int, bem: String) -> int:
	return maxi(1, floori(preco(m, i, bem) * minf(0.99, 0.87 + 0.02 * Cidades.nivel(m, i, "mercado") + Saber.ef(m, "comercio"))))


static func comprar(m: Mundo, i: int, bem: String, n: int) -> int:
	var eu := m.jogador()
	var feitos := 0
	while feitos < n:
		var c := preco(m, i, bem)
		if eu.ouro < c or eu.carregado() >= eu.porao():
			break
		eu.ouro -= c
		eu.carga[bem] = int(eu.carga.get(bem, 0)) + 1
		_mexer(m, i, bem, 0.012)
		feitos += 1
	return feitos


static func vender(m: Mundo, i: int, bem: String, n: int) -> int:
	var eu := m.jogador()
	var feitos := 0
	while feitos < n and int(eu.carga.get(bem, 0)) > 0:
		eu.ouro += preco_venda(m, i, bem)
		eu.carga[bem] = int(eu.carga[bem]) - 1
		if int(eu.carga[bem]) <= 0:
			eu.carga.erase(bem)
		_mexer(m, i, bem, -0.010)
		feitos += 1
	return feitos


static func _mexer(m: Mundo, i: int, bem: String, q: float) -> void:
	var d: Dictionary = m.pov[i]["mexido"]
	d[bem] = clampf(float(d.get(bem, 0.0)) + q, -0.55, 1.2)


# ---------- gente ----------

static func tropas_de(m: Mundo, i: int) -> Array:
	var p := m.pov[i]
	var op: Array = TROPAS.get(int(p.get("terra", p["lado"])), TROPAS[6])
	var k: int = {"aldeia": 0, "vila": 1, "cidade": 2}[p["tipo"]]
	var out: Array = (op[k] as Array).duplicate()
	# um quartel de nível 2 treina também a tropa do escalão de cima
	if k < 2 and Cidades.nivel(m, i, "quartel") >= 2:
		for t: String in op[k + 1]:
			if t not in out:
				out.append(t)
	return out


static func custo_de(m: Mundo, i: int, tipo: String) -> int:
	var c := float(CUSTO[tipo])
	if (m.jurado > 0 and m.jurado == int(m.pov[i]["lado"])) or Cidades.e_tua(m, i):
		c *= 0.8
	return maxi(1, roundi(c))


## Alista até n homens deste tipo. Enchem primeiro as unidades que já tens; depois formam outra (até 9 ao todo).
static func alistar(m: Mundo, i: int, tipo: String, n: int) -> int:
	var eu := m.jogador()
	var p := m.pov[i]
	var c := custo_de(m, i, tipo)
	n = mini(n, mini(int(p["mocos"]), floori(float(eu.ouro) / c)))
	var feitos := 0
	while feitos < n:
		var onde: Dictionary = {}
		for u in eu.unidades:
			if u["tipo"] == tipo and int(u["homens"]) < int(u["max"]):
				onde = u
				break
		if onde.is_empty():
			if eu.unidades.size() >= 9:
				break
			var nomes: Array = m.nomes_de(int(p.get("terra", p["lado"])), tipo)
			onde = {"tipo": tipo, "nome": String(nomes[(eu.unidades.size() + i) % nomes.size()]), "homens": 0, "max": Tipos.de(tipo).homens}
			eu.unidades.append(onde)
		var q := mini(n - feitos, int(onde["max"]) - int(onde["homens"]))
		onde["homens"] = int(onde["homens"]) + q
		feitos += q
	eu.ouro -= feitos * c
	p["mocos"] = float(p["mocos"]) - feitos
	return feitos


static func soldos(h: Hoste, m: Mundo = null) -> int:
	var s := 0.0
	for u in h.unidades:
		s += int(u["homens"]) * float(SOLDO.get(u["tipo"], 1.0))
	return roundi(s * (maxf(0.3, 1.0 + Saber.ef(m, "soldo")) if m != null else 1.0))


# ---------- navios ----------

static func navios_de(m: Mundo, i: int) -> Array:
	var p := m.pov[i]
	if not p.has("cais"):
		return []
	var out := []
	for k: String in Navios.TABELA:
		if int(p.get("terra", p["lado"])) in Navios.TABELA[k]["reinos"] and (k == "barca" or Cidades.nivel(m, i, "estaleiro") >= 1):
			out.append(k)
	return out


static func preco_navio(m: Mundo, i: int, tipo: String) -> int:
	return roundi(int(Navios.TABELA[tipo]["ouro"]) * (1.06 - 0.06 * Cidades.nivel(m, i, "estaleiro")) * (1.0 + Saber.ef(m, "navios")))


static func comprar_navio(m: Mundo, i: int, tipo: String) -> bool:
	var eu := m.jogador()
	var c := preco_navio(m, i, tipo)
	if eu.ouro < c or eu.navios.size() >= 6:
		return false
	eu.ouro -= c
	eu.navios.append(Navios.novo(tipo, m.rng))
	return true


static func conserto(h: Hoste, m: Mundo = null) -> int:
	var c := 0.0
	for n in h.navios:
		c += (int(Navios.TABELA[n["tipo"]]["casco"]) - int(n["casco"])) * 0.8
	if m != null and h.em_pov >= 0:
		c *= 1.1 - 0.12 * Cidades.nivel(m, h.em_pov, "porto")
	return ceili(c)


static func consertar(m: Mundo) -> bool:
	var eu := m.jogador()
	var c := conserto(eu, m)
	if c <= 0 or eu.ouro < c:
		return false
	eu.ouro -= c
	for n in eu.navios:
		n["casco"] = int(Navios.TABELA[n["tipo"]]["casco"])
	return true


# ---------- trabalhos ----------

## O que pedem nesta povoação: caçar um bando perto ou levar uma encomenda. Muda de três em três dias.
static func trabalhos(m: Mundo, i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := m.pov[i]
	if int(p["lado"]) in [0, 8]:
		return out
	var aqui := Vector2(p["x"], p["y"])
	var melhor: Hoste = null
	var dm := 2600.0
	for h in m.hostes:
		if h.lado == 9:
			var d := aqui.distance_to(Vector2(h.x, h.y))
			if d < dm:
				dm = d
				melhor = h
	if melhor != null:
		out.append({"tipo": "caca", "hoste": melhor.id, "ouro": 60 + melhor.homens() * 9, "de": i, "nome": melhor.nome})
	var r := RandomNumberGenerator.new()
	@warning_ignore("integer_division")
	r.seed = hash([i, m.dia() / 3])
	for _k in 12:
		var j := r.randi() % m.pov.size()
		var q := m.pov[j]
		var d2 := aqui.distance_to(Vector2(q["x"], q["y"]))
		if j == i or d2 < 900.0 or d2 > 5200.0 or int(q["lado"]) == 8:
			continue
		if m.massa_da_pov(j) != m.massa_da_pov(i) and not (q.has("cais") and p.has("cais")):
			continue
		out.append({"tipo": "entrega", "para": j, "ouro": roundi(50 + d2 * 0.055), "de": i, "prazo": 72.0 + d2 / 22.0})
		break
	return out
