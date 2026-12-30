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
const CUSTO := {"levas": 4, "lanceiros": 9, "arqueiros": 10, "pesada": 20, "cavalaria": 34, "machados": 17, "falange": 14, "carros": 42, "retentores": 21, "besteiros": 14, "corsarios": 11, "arqcav": 30, "general": 0,
	"golem": 13, "troll": 13, "minotauro": 13, "escorpiao": 13, "leao": 13, "grifo": 16, "canhao": 16, "magos": 20, "lobo": 16, "cogumelo": 12}
const SOLDO := {"levas": 0.4, "lanceiros": 0.8, "arqueiros": 0.8, "pesada": 1.4, "cavalaria": 2.0, "machados": 1.2, "falange": 1.0, "carros": 2.4, "retentores": 1.5, "besteiros": 1.1, "corsarios": 0.9, "arqcav": 2.0, "general": 0.0,
	"golem": 0.4, "troll": 0.4, "minotauro": 0.4, "escorpiao": 0.4, "leao": 0.4, "grifo": 0.4, "canhao": 0.5, "magos": 0.7, "lobo": 0.4, "cogumelo": 0.3}


const FOLGA := 3                        ## os primeiros dias em que ninguém pede soldo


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
		Contas.por("mercado")
		eu.ouro -= c
		eu.carga[bem] = int(eu.carga.get(bem, 0)) + 1
		_mexer(m, i, bem, 0.012)
		feitos += 1
	if feitos > 0:
		m.gloria["comprou"] = true
	return feitos


static func vender(m: Mundo, i: int, bem: String, n: int) -> int:
	var eu := m.jogador()
	var feitos := 0
	while feitos < n and int(eu.carga.get(bem, 0)) > 0:
		Contas.por("mercado")
		eu.ouro += preco_venda(m, i, bem)
		eu.carga[bem] = int(eu.carga[bem]) - 1
		if int(eu.carga[bem]) <= 0:
			eu.carga.erase(bem)
		_mexer(m, i, bem, -0.010)
		feitos += 1
	if feitos > 0:
		m.gloria["vendeu"] = true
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
	if m.pov[i]["nome"] == "Vale Fundo" and m.dia() <= 12:
		c *= 0.5                         # conhecem-te desde pequeno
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
	Contas.por("gente")
	eu.ouro -= feitos * c
	p["mocos"] = float(p["mocos"]) - feitos
	return feitos


## O soldo de um dia. Uma companhia pequena partilha o que há e custa pouco por homem; um exército quer o soldo inteiro.
static func soldos(h: Hoste, m: Mundo = null, sem_folga: bool = false) -> int:
	if m != null and m.dia() <= FOLGA and not sem_folga:
		return 0
	var s := 0.0
	for u in h.unidades:
		s += 2.0 * int(u["homens"]) * float(SOLDO.get(u["tipo"], 1.0))
	if m != null:
		s *= clampf(remap(h.homens(), 30.0, 180.0, 0.4, 1.0), 0.4, 1.0)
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

## O que pedem nesta povoação (ver trabalhos.gd).
static func trabalhos(m: Mundo, i: int) -> Array[Dictionary]:
	return Trabalhos.lista(m, i)


# ---------- passagens: ir de barco sem ter barco ----------

## Os portos para onde há navio, primeiro os que ficam noutra terra.
static func destinos(m: Mundo, i: int) -> Array[int]:
	var out: Array[int] = []
	for j in m.pov.size():
		if j != i and m.pov[j].has("cais") and int(m.pov[j]["lado"]) != Mundo.PIRATAS and not m.em_guerra(0, int(m.pov[j]["lado"])):
			out.append(j)
	var aqui := m.massa_da_pov(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		var fa := m.massa_da_pov(a) != aqui
		var fb := m.massa_da_pov(b) != aqui
		if fa != fb:
			return fa
		return m.porta(a).distance_to(m.porta(i)) < m.porta(b).distance_to(m.porta(i)))
	return out


static func preco_passagem(m: Mundo, i: int, j: int) -> int:
	return roundi(15.0 + m.porta(i).distance_to(m.porta(j)) * 0.012 + m.jogador().homens() * 0.9)


## Alugam-se navios que cheguem para todos. Quando desembarcares, vão-se embora.
static func embarcar(m: Mundo, i: int, j: int) -> bool:
	var eu := m.jogador()
	var c := preco_passagem(m, i, j)
	if eu.ouro < c or not m.passagem.is_empty():
		return false
	while eu.lugares() < eu.homens() or eu.navios.is_empty():
		var n := Navios.novo("nau" if eu.homens() - eu.lugares() > 40 else "barca", m.rng)
		n["alugado"] = true
		eu.navios.append(n)
	# parte-se do cais e vai-se sempre por mar: pelo caminho mais curto, a companhia atravessava uma língua de terra e perdia os navios
	var daqui: Vector2 = m.pov[i]["cais"]
	var q: Vector2 = m.pov[j]["cais"]
	var rumo := m.caminho_mar(daqui, q)
	if rumo.is_empty():
		_largar_navios(eu)
		return false
	eu.alvo_hoste = -1
	eu.x = daqui.x
	eu.y = daqui.y
	eu.no_mar = true
	eu.em_pov = -1
	eu.caminho = rumo
	eu.destino_pov = j
	eu.ouro -= c
	m.passagem = {"para": j, "mar": true}
	m._ev({"tipo": "embarque", "ic": "sailboat", "texto": m.L("Pagaste a passagem. O próximo porto é %s.") % m.L(m.pov[j]["nome"])})
	return true


static func _largar_navios(eu: Hoste) -> void:
	for k in range(eu.navios.size() - 1, -1, -1):
		if eu.navios[k].get("alugado", false):
			eu.navios.remove_at(k)


static func andar_passagem(m: Mundo, eu: Hoste) -> void:
	var para := int(m.passagem["para"])
	if eu.no_mar:
		m.passagem["mar"] = true
	if Vector2(eu.x, eu.y).distance_to(m.pov[para]["cais"]) < 60.0:
		# o navio encosta e a companhia sai para a porta da terra
		var p := m.porta(para)
		eu.x = p.x
		eu.y = p.y
		eu.caminho = PackedVector2Array()
		eu.em_pov = para
		eu.destino_pov = -1
		eu.a_andar = false
	elif eu.no_mar or not bool(m.passagem["mar"]) or (eu.destino_pov == para and not eu.caminho.is_empty()):
		return
	_largar_navios(eu)
	eu.no_mar = false
	m.passagem = {}
	m._ev({"tipo": "chegou" if eu.em_pov == para else "embarque", "pov": eu.em_pov, "ic": "sailboat", "texto": m.L("Desembarcaram. Os navios alugados já vão a caminho de casa.")})


# ---------- o que a companhia leva atrás ----------

const COMBOIO := {
	"cavalos": {"nome": "Cavalos", "ic": "horse-head", "ouro": 34, "max": 400, "faz": "Levam quem vai a pé. Com um para cada homem, a companhia anda quase metade mais depressa."},
	"mulas": {"nome": "Mulas", "ic": "backpack", "ouro": 22, "max": 60, "faz": "Cada uma carrega mais 30 de mercadoria. Andam quando lhes apetece, e a companhia espera."},
	"bombardas": {"nome": "Bombardas", "ic": "trebuchet", "ouro": 420, "max": 3, "faz": "Num cerco, já chegam montadas e batem na muralha desde o primeiro dia. Na estrada, são um castigo."},
}


static func preco_comboio(m: Mundo, i: int, k: String) -> int:
	var f := 1.0
	if k == "cavalos" and int(m.pov[i]["terra"]) in [4, 6]:
		f = 0.75
	if k == "bombardas" and int(m.pov[i]["terra"]) == 1:
		f = 0.8
	return roundi(int(COMBOIO[k]["ouro"]) * f)


static func comprar_comboio(m: Mundo, i: int, k: String, n: int) -> bool:
	var eu := m.jogador()
	var c := preco_comboio(m, i, k) * n
	var tem := int(eu.comboio.get(k, 0))
	if eu.ouro < c or tem + n > int(COMBOIO[k]["max"]):
		return false
	eu.ouro -= c
	eu.comboio[k] = tem + n
	return true


static func vender_comboio(m: Mundo, i: int, k: String) -> void:
	var eu := m.jogador()
	if int(eu.comboio.get(k, 0)) > 0:
		eu.comboio[k] = int(eu.comboio[k]) - 1
		eu.ouro += roundi(preco_comboio(m, i, k) * 0.6)
