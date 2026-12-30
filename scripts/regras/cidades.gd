class_name Cidades
extends RefCounted
## Os distritos das cidades, as rendas, as obras, as zonas de comércio, as bênçãos dos monumentos,
## as ruínas e os cercos. As contas são todas aqui; quem as mostra é painel_povoacao.gd.

## Cada distrito: nome, o que faz, custo e dias de obra de cada nível (1 a 3).
const D := {
	"mercado": {"nome": "Mercado", "faz": "Compras mais barato e vendes mais caro. Rende mais.", "custo": [120, 260, 480], "dias": [1, 2, 3]},
	"templo": {"nome": "Templo", "faz": "Os feridos curam-se mais depressa. Rezar antes de partir dá coragem à tropa.", "custo": [140, 280, 520], "dias": [2, 2, 4]},
	"quartel": {"nome": "Quartel", "faz": "Mais gente pronta a alistar-se e guarnição maior. No nível 2 treina tropa de elite.", "custo": [150, 300, 560], "dias": [2, 2, 4]},
	"forja": {"nome": "Forja", "faz": "Dá armas melhores às tuas unidades: cada nível, mais golpe e mais defesa.", "custo": [160, 320, 600], "dias": [2, 3, 4]},
	"celeiro": {"nome": "Celeiro", "faz": "A cidade cresce mais depressa e aguenta mais tempo cercada.", "custo": [90, 200, 380], "dias": [1, 2, 3]},
	"porto": {"nome": "Porto", "faz": "Rende mais, conserta mais barato e puxa o comércio do mar para aqui.", "custo": [140, 300, 540], "dias": [2, 2, 4]},
	"estaleiro": {"nome": "Estaleiro", "faz": "Faz navios grandes. Cada nível torna-os mais baratos.", "custo": [180, 360, 640], "dias": [2, 3, 4]},
	"nobre": {"nome": "Bairro nobre", "faz": "Rende muito, e as ofertas aos senhores valem mais.", "custo": [200, 400, 760], "dias": [2, 3, 5]},
}
## O distrito em que cada povo é mestre.
const MESTRE := {1: "forja", 2: "estaleiro", 3: "templo", 4: "celeiro", 5: "mercado", 6: "nobre", 7: "porto", 8: "porto"}
const RENDA := {"cidade": 90.0, "vila": 38.0, "aldeia": 14.0}
const TAM_MAX := {"cidade": 158.0, "vila": 150.0, "aldeia": 145.0}


## Com que distritos nasce cada povoação.
static func iniciais(i: int, p: Dictionary) -> Dictionary:
	var out := {}
	var mestre := String(MESTRE.get(int(p["lado"]), "mercado"))
	for k: String in Planta.de(i)["lotes"]:
		var s := absi(hash([i, k])) % 10
		match String(p["tipo"]):
			"cidade":
				out[k] = 3 if k == mestre else (2 if s < 4 else 1)
			"vila":
				out[k] = 2 if k == mestre else (1 if k in ["mercado", "porto"] or s < 6 else 0)
			_:
				out[k] = 1
	return out


static func nivel(m: Mundo, i: int, k: String) -> int:
	return int((m.pov[i]["distritos"] as Dictionary).get(k, 0))


## É tua: conquistada por ti, ou dada pelo reino que serves.
static func e_tua(m: Mundo, i: int) -> bool:
	return int(m.pov[i]["lado"]) == 0 or i in m.feudos


static func minhas(m: Mundo) -> Array[int]:
	var out: Array[int] = []
	for i in m.pov.size():
		if e_tua(m, i):
			out.append(i)
	return out


static func renda(m: Mundo, i: int) -> int:
	var p := m.pov[i]
	if float(p["saque"]) > 0.0 or float(p["cerco"]) > 0.0:
		return 0
	var f := 1.0 + 0.18 * nivel(m, i, "mercado") + 0.22 * nivel(m, i, "nobre") + 0.15 * nivel(m, i, "porto")
	if e_tua(m, i):
		f *= 1.0 + Saber.ef(m, "renda") + Herois.ef_cidade(m, i, "renda")
	return roundi(2.0 * float(RENDA[p["tipo"]]) * f * float(p["tam"]) / 100.0)


static func guarda_max(p: Dictionary) -> float:
	var g: float = {"cidade": 420.0, "vila": 170.0, "aldeia": 0.0}[p["tipo"]]
	for l: Dictionary in (p.get("vida", {}) as Dictionary).get("lotes", []):
		if l["t"] == "torre":
			g += 25.0 * int(l["n"])
	return g * (0.85 + 0.15 * int((p["distritos"] as Dictionary).get("quartel", 0)))


static func mocos_max(p: Dictionary) -> float:
	var g: float = {"cidade": 90.0, "vila": 50.0, "aldeia": 26.0}[p["tipo"]]
	return g * (0.9 + 0.2 * int((p["distritos"] as Dictionary).get("quartel", 0))) * float(p["tam"]) / 100.0


# ---------- obras ----------

static func custo_obra(m: Mundo, i: int, k: String) -> int:
	var n := nivel(m, i, k)
	if n >= 3:
		return 0
	var c := float((D[k]["custo"] as Array)[n])
	if String(MESTRE.get(int(m.pov[i]["terra"]), "")) == k:
		c *= 0.75
	c *= maxf(0.4, 1.0 + Saber.ef(m, "obra_custo"))
	return roundi(c * {"cidade": 1.3, "vila": 1.0, "aldeia": 0.7}[m.pov[i]["tipo"]])


static func comecar_obra(m: Mundo, i: int, k: String, paga: bool = true) -> bool:
	var p := m.pov[i]
	var n := nivel(m, i, k)
	if n >= 3 or not (p["obra"] as Dictionary).is_empty() or not (Planta.de(i)["lotes"] as Dictionary).has(k) or float(p["saque"]) > 0.0:
		return false
	if paga:
		var c := custo_obra(m, i, k)
		if m.jogador().ouro < c:
			return false
		Contas.por("obras")
		m.jogador().ouro -= c
	p["obra"] = {"q": k, "dias": float((D[k]["dias"] as Array)[n])}
	return true


## Uma vez por dia: as cidades crescem, as obras andam, os reinos constroem e as rendas entram.
static func dia(m: Mundo) -> int:
	var ganho := 0
	for i in m.pov.size():
		var p := m.pov[i]
		if float(p["saque"]) > 0.0 or float(p["cerco"]) > 0.0:
			continue
		var mx := float(TAM_MAX[p["tipo"]])
		p["tam"] = minf(mx, float(p["tam"]) + (0.22 + 0.16 * nivel(m, i, "celeiro") + (Saber.ef(m, "cresce") * 0.4 if e_tua(m, i) else 0.0)) * (1.0 - float(p["tam"]) / (mx + 8.0)) * 7.0)
		var ob: Dictionary = p["obra"]
		if not ob.is_empty():
			ob["dias"] = float(ob["dias"]) - (maxf(0.5, 1.0 - Saber.ef(m, "obra_dias") - Herois.ef_cidade(m, i, "obra_dias")) if e_tua(m, i) else 1.0)
			if float(ob["dias"]) <= 0.0:
				p["distritos"][ob["q"]] = nivel(m, i, ob["q"]) + 1
				p["obra"] = {}
				if e_tua(m, i):
					m._ev({"tipo": "obra", "texto": m.L("Obra acabada em %s: %s, nível %d.") % [m.L(p["nome"]), m.L(D[ob["q"]]["nome"]), nivel(m, i, ob["q"])]})
		elif not e_tua(m, i) and m.rng.randf() < 0.085:
			# os reinos também constroem: primeiro o que têm mais atrasado
			var pior := ""
			for k: String in p["distritos"]:
				if pior == "" or nivel(m, i, k) < nivel(m, i, pior):
					pior = k
			if pior != "" and nivel(m, i, pior) < (3 if p["tipo"] == "cidade" else 2):
				comecar_obra(m, i, pior, false)
		if e_tua(m, i):
			ganho += renda(m, i)
	return ganho


# ---------- forja, templo ----------

static func custo_armas(m: Mundo, i: int, u: Dictionary) -> int:
	var n := int(u.get("aco", 0)) + 1
	return maxi(5, roundi(int(u["max"]) * 2.2 * n * (1.0 - 0.06 * nivel(m, i, "forja")) * maxf(0.25, 1.0 + Saber.ef(m, "armas"))))


static func armar(m: Mundo, i: int, u: Dictionary) -> bool:
	var c := custo_armas(m, i, u)
	if int(u.get("aco", 0)) >= mini(3, nivel(m, i, "forja")) or m.jogador().ouro < c:
		return false
	Contas.por("obras")
	m.jogador().ouro -= c
	u["aco"] = int(u.get("aco", 0)) + 1
	return true


static func rezar(m: Mundo, i: int) -> bool:
	var c := 15 + m.jogador().homens()
	if nivel(m, i, "templo") < 1 or m.jogador().ouro < c or abencoado(m, "coragem"):
		return false
	Contas.por("obras")
	m.jogador().ouro -= c
	m.bencaos["coragem"] = m.hora + 24.0 * (1 + nivel(m, i, "templo"))
	return true


# ---------- bênçãos dos monumentos ----------

## O que dá cada monumento a quem para à sua sombra. "h" são as horas que dura.
const BENCAOS := {
	"Árvore-Mãe": {"q": "cura", "h": 0.0, "txt": "A seiva da Árvore-Mãe fecha feridas: os teus feridos voltaram às fileiras."},
	"Monte Brasa": {"q": "fogo", "h": 24.0, "txt": "Aqueceram o ferro no Monte Brasa: durante um dia, a tua tropa bate com mais força."},
	"Irmã Velha": {"q": "fumo", "h": 24.0, "txt": "O fumo da Irmã Velha cola-se às capas: durante um dia, os inimigos veem-te mal."},
	"Ossos de Vharn": {"q": "medo", "h": 24.0, "txt": "Levam dentes do dragão à cinta: durante um dia, os inimigos entram na batalha com medo."},
	"Farol de Ribamar": {"q": "vista", "h": 48.0, "txt": "Do alto do farol vê-se meio mundo: durante dois dias, enxergas muito mais longe."},
	"Farol do Fim": {"q": "vista", "h": 48.0, "txt": "Do alto do farol vê-se meio mundo: durante dois dias, enxergas muito mais longe."},
	"Círculo dos Reis": {"q": "coragem", "h": 48.0, "txt": "Juraram todos no Círculo dos Reis: durante dois dias, a tropa quebra mais devagar."},
	"Colosso Esquecido": {"q": "pedra", "h": 24.0, "txt": "Dormiram aos pés do Colosso: durante um dia, a tua tropa aguenta melhor os golpes."},
	"Pilares do Céu": {"q": "marcha", "h": 48.0, "txt": "O ar dos Pilares do Céu alivia as pernas: durante dois dias, marchas mais depressa."},
	"Mesas Vermelhas": {"q": "marcha", "h": 24.0, "txt": "Aprenderam os atalhos das Mesas Vermelhas: durante um dia, marchas mais depressa."},
	"Pedras do Vento": {"q": "vento", "h": 48.0, "txt": "As Pedras do Vento cantaram: durante dois dias, os teus navios têm sempre vento."},
	"Farol dos Afogados": {"q": "bandeira", "h": 48.0, "txt": "O faroleiro deu-te uma bandeira negra: durante dois dias, os corsários deixam-te passar."},
	"O Rei Afogado": {"q": "fogo", "h": 24.0, "txt": "O Rei Afogado aceitou a tua moeda: durante um dia, a tua tropa bate com mais força."},
}
const NOMES_B := {"fogo": "Ferro quente", "fumo": "Capa de fumo", "medo": "Dentes do dragão", "vista": "Olhos do farol", "coragem": "Coragem", "pedra": "Pele de pedra", "marcha": "Pés leves", "vento": "Vento a favor", "bandeira": "Bandeira negra"}


static func abencoado(m: Mundo, q: String) -> bool:
	return float(m.bencaos.get(q, -1.0)) > m.hora


## Quando a companhia para: um monumento abençoa-a, uma ruína é revistada.
static func ao_parar(m: Mundo, eu: Hoste) -> void:
	var aqui := Vector2(eu.x, eu.y)
	for s: Dictionary in Mundo.PAISAGEM:
		if not s.has("nome") or not BENCAOS.has(s["nome"]) or aqui.distance_to(Vector2(s["x"], s["y"])) > 230.0:
			continue
		var n := String(s["nome"])
		if m.hora - float(m.visitas.get(n, -999.0)) < 120.0:
			continue
		m.visitas[n] = m.hora
		var bq: Dictionary = BENCAOS[n]
		if bq["q"] == "cura":
			for u in eu.unidades:
				u["homens"] = mini(int(u["max"]), int(u["homens"]) + ceili((int(u["max"]) - int(u["homens"])) * 0.6)) if u["tipo"] == "general" else mini(int(u["max"]), int(u["homens"]) + ceili((int(u["max"]) - int(u["homens"])) * 0.25))
		else:
			m.bencaos[bq["q"]] = m.hora + float(bq["h"]) * (1.0 + Saber.ef(m, "bencao"))
		Herois.viu(m, "bencao", 6.0)
		Saber.juntar(m, "cul", 8.0)
		m._ev({"tipo": "bencao", "texto": m.L(bq["txt"])})
	for k in Geografia.MARCOS.size():
		var r: Dictionary = Geografia.MARCOS[k]
		if r.has("nome") and not m.visitas.has(r["nome"]) and aqui.distance_to(Vector2(r["x"], r["y"])) < 130.0:
			_revistar(m, eu, r)
			return


## O que se encontra numa ruína: quase sempre bom, às vezes gente à espera.
static func _revistar(m: Mundo, eu: Hoste, r: Dictionary) -> void:
	m.visitas[r["nome"]] = m.hora
	Saber.juntar(m, "tec", 10.0)
	Saber.juntar(m, "cul", 6.0)
	Herois.viu(m, "ruina", 6.0)
	Herois.aprender(m, 10.0)
	var nome := m.L(r["nome"])
	var s := m.rng.randf()
	if s < 0.34:
		var o := m.rng.randi_range(90, 260)
		eu.ouro += o
		m._ev({"tipo": "ruina", "texto": m.L("%s: debaixo de uma laje havia uma arca. %d de ouro!") % [nome, o]})
	elif s < 0.54:
		var bem: String = ["especiarias", "seda", "vinho", "ferro"][m.rng.randi() % 4]
		var q := mini(m.rng.randi_range(4, 10), maxi(0, eu.porao() - eu.carregado()))
		eu.carga[bem] = int(eu.carga.get(bem, 0)) + q
		m._ev({"tipo": "ruina", "texto": m.L("%s: a carga de uma caravana perdida. Levas %d de %s.") % [nome, q, m.L(Comercio.NOMES[bem]).to_lower()]})
	elif s < 0.74:
		var u: Dictionary = eu.unidades[m.rng.randi() % eu.unidades.size()]
		u["aco"] = mini(3, int(u.get("aco", 0)) + 1)
		m._ev({"tipo": "ruina", "texto": m.L("%s: armas antigas, ainda com fio. Ficaram melhor armados: %s.") % [nome, m.L(u["nome"])]})
	elif s < 0.86:
		eu.ouro += 20
		m.bencaos["coragem"] = m.hora + 24.0
		m._ev({"tipo": "ruina", "texto": m.L("%s: um velho contou a história dos que ali caíram. A tropa saiu de lá com outra coragem.") % nome})
	else:
		var h := m.nova_hoste(Mundo.BANDIDOS, m.L("Fantasmas de %s") % nome, eu.x + 70.0, eu.y - 20.0, [["corsarios", 0, 18], ["arqueiros", 0, 10], ["general", 0, 5]])
		h.classe = "salteadores"
		h.ouro = m.rng.randi_range(120, 280)
		h.casa = Vector2(eu.x, eu.y)
		h.alvo_hoste = eu.id
		m._ev({"tipo": "ruina", "lado": 1, "texto": m.L("%s: não estava vazia! Saiu gente armada das pedras.") % nome})


# ---------- zonas de comércio ----------

const FEITORIA := [180, 340, 620]


## Quem manda em cada zona: contam os portos e mercados à volta, as frotas e as tuas feitorias.
## A riqueza escorre de zona para zona; quem está onde tudo passa fica com a parte maior.
static func contas_do_comercio(m: Mundo) -> int:
	var zs := Geografia.ZONAS
	var entra := PackedFloat32Array()
	entra.resize(zs.size())
	m.zonas.clear()
	var pesos: Array[Dictionary] = []
	for k in zs.size():
		var z: Dictionary = zs[k]
		var c := Vector2(z["x"], z["y"])
		var w := {}
		for i in m.pov.size():
			var p := m.pov[i]
			var d := c.distance_to(Vector2(p["x"], p["y"]))
			var al := float(z["raio"]) * 1.25 + 260.0
			if d > al or (z["mar"] and not p.has("cais")) or float(p["saque"]) > 0.0:
				continue
			var q: float = {"cidade": 5.0, "vila": 2.5, "aldeia": 0.7}[p["tipo"]]
			q *= 1.0 + 0.35 * nivel(m, i, "mercado") + (0.4 * nivel(m, i, "porto") if z["mar"] else 0.0)
			w[int(p["lado"])] = float(w.get(int(p["lado"]), 0.0)) + q * (1.15 - d / al)
		for h in m.hostes:
			if h.no_mar == bool(z["mar"]) and c.distance_to(Vector2(h.x, h.y)) < float(z["raio"]) and (h.lado == 0 or h.lado == Mundo.PIRATAS):
				w[h.lado] = float(w.get(h.lado, 0.0)) + (h.navios.size() * 1.1 if z["mar"] else h.homens() / 60.0)
		var fe := int(m.feitorias.get(k, 0))
		if fe > 0:
			w[0] = float(w.get(0, 0.0)) + 2.2 * fe
		pesos.append(w)
	# três passagens chegam para a riqueza ir da ponta do mundo até ao canal
	var total := PackedFloat32Array()
	total.resize(zs.size())
	for _v in 5:
		entra.fill(0.0)
		for k in zs.size():
			var liga: Array = zs[k]["liga"]
			for o: int in liga:
				entra[o] += total[k] * 0.45 / liga.size()
		for k in zs.size():
			total[k] = float(zs[k]["valor"]) * 9.0 + entra[k]
	var teu := 0.0
	for k in zs.size():
		var w: Dictionary = pesos[k]
		var soma := 0.0
		var dono := -1
		for r: int in w:
			soma += float(w[r])
			if dono < 0 or float(w[r]) > float(w[dono]):
				dono = r
		var quota := float(w.get(0, 0.0)) / maxf(3.0, soma)
		var ganhas := total[k] * 1.10 * quota * (1.25 if dono == 0 else 1.0)
		teu += ganhas
		m.zonas.append({"dono": dono, "vale": total[k], "tua": quota, "ganhas": ganhas})
	return roundi(teu)


static func zona_em(x: float, y: float) -> int:
	var melhor := -1
	var dm := 1e9
	for k in Geografia.ZONAS.size():
		var z: Dictionary = Geografia.ZONAS[k]
		var d := Vector2(x, y).distance_to(Vector2(z["x"], z["y"])) / float(z["raio"])
		if d < 1.35 and d < dm:
			dm = d
			melhor = k
	return melhor


## A zona servida por uma povoação (para abrir feitoria).
static func zona_de(m: Mundo, i: int) -> int:
	var p := m.pov[i]
	var melhor := -1
	var dm := 1e9
	for k in Geografia.ZONAS.size():
		var z: Dictionary = Geografia.ZONAS[k]
		if z["mar"] and not p.has("cais"):
			continue
		var d := Vector2(p["x"], p["y"]).distance_to(Vector2(z["x"], z["y"]))
		if d < float(z["raio"]) * 1.25 + 260.0 and d < dm:
			dm = d
			melhor = k
	return melhor


static func abrir_feitoria(m: Mundo, k: int) -> bool:
	var n := int(m.feitorias.get(k, 0))
	if n >= 3 or m.jogador().ouro < int(FEITORIA[n]):
		return false
	Contas.por("obras")
	m.jogador().ouro -= int(FEITORIA[n])
	m.feitorias[k] = n + 1
	contas_do_comercio(m)
	return true


# ---------- o canal ----------

static func dono_do_canal(m: Mundo) -> int:
	return int(m.pov[m.pov_de("Serenna")]["lado"])


## Quem passa o canal paga a quem manda nele.
static func portagem(m: Mundo, eu: Hoste) -> void:
	if not eu.no_mar or eu.navios.is_empty():
		return
	if m.hora - float(m.visitas.get("_canal", -999.0)) < 20.0 or not Mundo.no_canal(eu.x, eu.y):
		return
	m.visitas["_canal"] = m.hora
	var dono := dono_do_canal(m)
	if dono == 0 or Politica.e_doge(m):
		return
	var c := roundi((12 + eu.navios.size() * 9 + eu.carregado() * 0.25) * (0.5 if m.jurado == dono or dono in m.aliados else 1.0))
	c = mini(roundi(c * maxf(0.0, 1.0 + Saber.ef(m, "portagem"))), eu.ouro)
	eu.ouro -= c
	m._ev({"tipo": "portagem", "texto": m.L("Baixaram a corrente do canal. Portagem: %d de ouro.") % c})


# ---------- cercos ----------

## Máquinas que se fazem no acampamento: ouro e horas de trabalho.
const MAQUINAS := {
	"torre": {"nome": "Torre de cerco", "ouro": 190, "horas": 18.0, "max": 1, "pede": "torres", "faz": "Encosta à muralha e mete lá gente em cima."},
	"escadas": {"nome": "Escadas", "ouro": 60, "horas": 8.0, "max": 1, "faz": "Sobe-se à muralha em dois sítios."},
	"ariete": {"nome": "Aríete", "ouro": 110, "horas": 12.0, "max": 1, "faz": "Arromba a porta."},
	"trabuco": {"nome": "Trabuco", "ouro": 170, "horas": 16.0, "max": 3, "faz": "Deita a muralha abaixo, pedra a pedra."},
}


static func comecar_cerco(m: Mundo, i: int) -> void:
	var p := m.pov[i]
	var r := int(p["lado"])
	if not m.em_guerra(0, r):
		declarar_guerra(m, r)
	elif r > 0 and r < Mundo.PIRATAS:
		m.mudar_relacao(r, -20.0)
	m.cerco = {"pov": i, "horas": 0.0, "muralha": 100.0 if p["tipo"] == "cidade" else 70.0, "comida": 4.0 + 3.0 * nivel(m, i, "celeiro"), "trabuco": int(m.jogador().comboio.get("bombardas", 0)), "ariete": 0, "escadas": 0, "torre": 0, "obra": "", "falta": 0.0}
	p["guarda"] = float(p["guarda"]) * (1.0 - Saber.ef(m, "traicao"))
	m._ev({"tipo": "cerco", "texto": m.L("Montaste cerco a %s. Eles têm comida para %d dias.") % [m.L(p["nome"]), maxi(1, roundi(float(m.cerco["comida"]) / Mundo.VIDA))]})


static func levantar_cerco(m: Mundo) -> void:
	if m.cerco.is_empty():
		return
	m._ev({"tipo": "cerco", "texto": m.L("Levantaste o cerco a %s.") % m.L(m.pov[int(m.cerco["pov"])]["nome"])})
	m.cerco = {}


static func fazer_maquina(m: Mundo, q: String) -> bool:
	var c := m.cerco
	if c.is_empty() or (MAQUINAS[q].has("pede") and MAQUINAS[q]["pede"] not in m.sabidos) or c["obra"] != "" or int(c[q]) >= int(MAQUINAS[q]["max"]) or m.jogador().ouro < int(MAQUINAS[q]["ouro"]):
		return false
	Contas.por("obras")
	m.jogador().ouro -= int(MAQUINAS[q]["ouro"])
	c["obra"] = q
	c["falta"] = float(MAQUINAS[q]["horas"])
	return true


static func brechas(m: Mundo) -> int:
	var t := 100.0 if m.pov[int(m.cerco["pov"])]["tipo"] == "cidade" else 70.0
	return clampi(int((t - float(m.cerco["muralha"])) / t * 3.4), 0, 3)


static func pode_assaltar(m: Mundo) -> bool:
	return not m.cerco.is_empty() and (Espias.porta_aberta(m, int(m.cerco["pov"])) or int(m.cerco["escadas"]) > 0 or int(m.cerco["torre"]) > 0 or int(m.cerco["ariete"]) > 0 or brechas(m) > 0)


## As horas de um cerco: máquinas, pedras, fome lá dentro, frio e doença cá fora.
static func andar_cerco(m: Mundo, dt: float) -> void:
	var c := m.cerco
	var eu := m.jogador()
	if c.is_empty() or eu == null:
		return
	var i := int(c["pov"])
	var p := m.pov[i]
	if int(p["lado"]) == 0 or eu.a_andar or Vector2(eu.x, eu.y).distance_to(m.porta(i)) > 260.0:
		levantar_cerco(m)
		return
	c["horas"] = float(c["horas"]) + dt
	p["cerco"] = 1.0
	if c["obra"] != "":
		c["falta"] = float(c["falta"]) - dt * clampf(eu.homens() / 60.0, 0.6, 1.8) * (1.0 + Saber.ef(m, "cerco"))
		if float(c["falta"]) <= 0.0:
			c[c["obra"]] = int(c[c["obra"]]) + 1
			m._ev({"tipo": "cerco", "texto": m.L("Está pronto: %s.") % m.L(MAQUINAS[c["obra"]]["nome"]).to_lower()})
			c["obra"] = ""
	var antes := brechas(m)
	c["muralha"] = maxf(0.0, float(c["muralha"]) - int(c["trabuco"]) * 0.75 * dt * (1.0 + Saber.ef(m, "trabuco")))
	if brechas(m) > antes:
		m._ev({"tipo": "cerco", "texto": m.L("Caiu um pano da muralha de %s! Já se entra por ali.") % m.L(p["nome"])})
	var tinha := float(c["comida"]) > 0.0
	c["comida"] = maxf(0.0, float(c["comida"]) - dt / 24.0)
	if float(c["comida"]) <= 0.0:
		if tinha:
			m._ev({"tipo": "cerco", "texto": m.L("Em %s acabou a comida. A guarnição começa a cair.") % m.L(p["nome"])})
		p["guarda"] = maxf(0.0, float(p["guarda"]) * (1.0 - 0.018 * dt))
		p["tam"] = maxf(60.0, float(p["tam"]) - 0.15 * dt)
	# cá fora: a comida paga-se, e o frio, a areia e a doença levam gente
	c["conta"] = float(c.get("conta", 0.0)) + eu.homens() * 0.016 * dt
	if float(c["conta"]) >= 1.0:
		var o := int(c["conta"])
		c["conta"] = float(c["conta"]) - o
		eu.ouro = maxi(0, eu.ouro - o)
	var t := m.tempo_em(eu.x, eu.y)
	var mau := 0.0008 + (0.004 if t in ["neve", "nevao", "tempestade", "areia"] else 0.0) + (0.006 if eu.ouro <= 0 else 0.0)
	mau *= maxf(0.2, 1.0 - Saber.ef(m, "cerco_frio"))
	for u in eu.unidades:
		if u["tipo"] != "general" and m.rng.randf() < int(u["homens"]) * mau * dt:
			u["homens"] = int(u["homens"]) - 1
	m._limpar(eu)
	if float(p["guarda"]) < guarda_max(p) * 0.16 + 12.0:
		m._ev({"tipo": "conquista", "texto": m.L("%s abriu as portas. A guarnição rendeu-se!") % m.L(p["nome"])})
		tomar(m, i)
	elif float(c["horas"]) > 10.0 and m.rng.randf() < 0.004 * dt and float(p["guarda"]) > 60.0 and m.encontro.is_empty():
		var h := guarnicao(m, i, 0.45)
		m.encontro = {"a": eu.id, "b": h.id, "quem": 1, "mar": false}
		m._ev({"tipo": "encontro", "lado": 1, "texto": m.L("A guarnição de %s saiu das portas para te atacar!") % m.L(p["nome"])})


## Os homens da guarnição, em pé de guerra. "parte" é a fração que vem à luta.
static func guarnicao(m: Mundo, i: int, parte: float = 1.0) -> Hoste:
	var p := m.pov[i]
	var n := int(float(p["guarda"]) * parte)
	var povo := int(p["terra"])
	var op: Array = Comercio.TROPAS.get(povo, Comercio.TROPAS[6])
	var tipos: Array = (op[1] as Array).duplicate()
	if p["tipo"] == "cidade":
		tipos.append_array(op[2])
	tipos.append("levas")
	tipos.append("arqueiros")
	var h := m.nova_hoste(int(p["lado"]), "", float(p["x"]), float(p["y"]) + 60.0, [])
	h.nome = m.L("Guarnição de %s") % m.L(p["nome"])
	h.classe = "guarnicao"
	h.em_pov = i
	h.ouro = 60 + n
	h.unidades.append({"tipo": "general", "nome": m.nomes_de(povo, "general")[0], "homens": 12, "max": 12})
	n -= 12
	if parte > 0.9 and Protetores.ha(m, i):
		h.unidades.append(Protetores.unidade(m, i))
		m.gloria["prot_luta"] = i
	var k := 0
	while n > 5 and h.unidades.size() < 9:
		var tp := String(tipos[k % tipos.size()])
		var q := mini(n, Tipos.de(tp).homens)
		var ns := m.nomes_de(povo, tp)
		h.unidades.append({"tipo": tp, "nome": String(ns[k % ns.size()]), "homens": q, "max": Tipos.de(tp).homens})
		n -= q
		k += 1
	m.guarnicao = {"hoste": h.id, "pov": i, "parte": parte, "homens": h.homens()}
	return h


static func assaltar(m: Mundo) -> void:
	var h := guarnicao(m, int(m.cerco["pov"]))
	m.encontro = {"a": m.jogador().id, "b": h.id, "quem": 0, "mar": false, "assalto": int(m.cerco["pov"])}


## Chamado no fim de qualquer batalha com uma guarnição: quem ganhou fica com a cidade, ou a guarda fica mais curta.
static func depois_da_guarnicao(m: Mundo, eles: Hoste, assalto: bool, venceste: bool) -> void:
	var g := m.guarnicao
	m.guarnicao = {}
	var i := int(g["pov"])
	var p := m.pov[i]
	Protetores.ficou(m, i, eles, venceste)
	var resta := float(eles.homens()) / maxf(1.0, float(g["homens"]))
	p["guarda"] = float(p["guarda"]) * (1.0 - float(g["parte"]) * (1.0 - resta))
	m.hostes.erase(eles)
	if assalto and venceste:
		m._ev({"tipo": "conquista", "texto": m.L("Entraram pelas muralhas. %s é tua!") % m.L(p["nome"])})
		tomar(m, i)
		Protetores.conquistada(m, i)


# ---------- defender a tua muralha ----------

## Junta a guarnição e, se a companhia estiver lá dentro, a companhia também. O encontro fica à espera da tua decisão.
static func defender(m: Mundo, i: int, quem: Hoste) -> void:
	if not m.encontro.is_empty() or quem == null:
		return
	var p := m.pov[i]
	var eu := m.jogador()
	var dentro := eu != null and eu.em_pov == i
	var g := guarnicao(m, i)
	m.guarnicao = {}
	g.lado = 0
	g.classe = "defesa"
	g.a_vista = false
	g.ouro = 0
	g.nome = m.L("Defesa de %s") % m.L(p["nome"])
	var gov := Herois.governador(m, i)
	g.unidades[0]["nome"] = m.L(Herois.H[gov]["nome"]) if gov != "" else m.L("Capitão da guarda")
	var n_g := g.unidades.size()
	if dentro:
		# com a companhia lá dentro, quem manda és tu
		g.unidades.remove_at(0)
		n_g -= 1
		for u in eu.unidades:
			g.unidades.append(u.duplicate())
	m.defesa = {"hoste": g.id, "pov": i, "guarda": n_g, "dentro": dentro, "homens": g.homens()}
	m.encontro = {"a": g.id, "b": quem.id, "quem": 1, "mar": false, "defesa": i}
	m._ev({"tipo": "encontro", "lado": 1, "ic": "siege-tower", "texto": m.L("%s encosta as escadas às muralhas de %s!") % [m.L(quem.nome), m.L(p["nome"])]})


## Quem está a cercar esta terra tua, ou null.
static func cercador(m: Mundo, i: int) -> Hoste:
	for h in m.hostes:
		if h.ia_alvo == i and not h.a_andar and m.em_guerra(h.lado, 0) and Vector2(h.x, h.y).distance_to(m.porta(i)) < 120.0:
			return h
	return null


static func depois_da_defesa(m: Mundo, g: Hoste, eles: Hoste, venceste: bool) -> void:
	var d := m.defesa
	m.defesa = {}
	var i := int(d["pov"])
	var p := m.pov[i]
	var eu := m.jogador()
	var n := 0
	for k in g.unidades.size():
		if k < int(d["guarda"]):
			n += 0 if g.unidades[k].get("protege", false) else int(g.unidades[k]["homens"])
		elif eu != null and d["dentro"] and k - int(d["guarda"]) < eu.unidades.size():
			var u := eu.unidades[k - int(d["guarda"])]
			u["homens"] = maxi(int(g.unidades[k]["homens"]), 5 if u["tipo"] == "general" else 0)
	Protetores.ficou(m, i, g, false)
	if not venceste and Protetores.ha(m, i):
		Protetores.estado(m, i)["fim"] = ""
	m.hostes.erase(g)
	p["cerco"] = 0.0
	p["leis"] = []
	p["folga"] = 0.0
	eles.ia_alvo = -1
	Herois.depois_da_luta(m, venceste, 0.5)
	if venceste:
		m.vencidas += 1
		p["guarda"] = maxf(15.0, float(n))
		Contas.por("despojos")
		eu.ouro += eles.ouro
		eles.ouro = 0
		if Vida.tem(m, i):
			p["vida"]["esperanca"] = minf(100.0, float(p["vida"]["esperanca"]) + 14.0)
			p["vida"]["zanga"] = maxf(0.0, float(p["vida"]["zanga"]) - 12.0)
		Saber.juntar(m, "gov", 10.0)
		if eles.homens() < eles.homens_max() * 0.5:
			m.hostes.erase(eles)
		else:
			eles.descanso = 16.0
			eles.ia_estado = "volta"
			var c := m.povoacao_mais_perto(eles.x, eles.y, eles.lado, true)
			if c >= 0:
				m.mandar_para_povoacao(eles, c)
		m._ev({"tipo": "conquista", "ic": "shield", "texto": m.L("%s aguentou! Partiram as escadas deles para fazer lenha.") % m.L(p["nome"])})
	else:
		m.derrotas += 1
		p["lado"] = eles.lado
		p["guarda"] = maxf(50.0, eles.homens() * 0.4)
		p["tam"] = maxf(60.0, float(p["tam"]) - 12.0)
		p.erase("teu")
		m.feudos.erase(i)
		m._ev({"tipo": "conquista", "lado": 1, "texto": m.L("%s caiu! Agora manda lá: %s.") % [m.L(p["nome"]), m.L(Mundo.REINOS[eles.lado]["nome"])]})
		if d["dentro"] and eu != null:
			eu.descanso = 10.0
			m._fugir(eu)
	if eu != null:
		m._limpar(eu)


static func tomar(m: Mundo, i: int) -> void:
	var p := m.pov[i]
	var antes := int(p["lado"])
	p["lado"] = 0
	p["guarda"] = 40.0
	p["cerco"] = 0.0
	p["tam"] = maxf(60.0, float(p["tam"]) - 14.0)
	p["mocos"] = 5.0
	m.cerco = {}
	p["vida"] = {}
	Vida.nascer(m, i)
	m._fixar(i)
	if antes > 0 and antes < Mundo.PIRATAS:
		m.mudar_relacao(antes, -30.0)
	contas_do_comercio(m)
	Cronica.nota(m, "tomada", "%s é nossa", "As portas abriram-se ao fim da tarde. A gente de %s espreitava pelas janelas, a ver se tínhamos chifres.", [p["nome"]], [p["nome"]])


# ---------- diplomacia ----------

static func declarar_guerra(m: Mundo, r: int) -> void:
	if r in m.aliados:
		m.aliados.erase(r)
		for o in range(1, 8):
			m.mudar_relacao(o, -12.0)
		m._ev({"tipo": "guerra", "lado": 1, "texto": m.L("Traíste um aliado. O mundo inteiro reparou.")})
	if m.jurado == r:
		m.largar()
	if r > 0 and r < Mundo.PIRATAS:
		m.relacao[r] = minf(m.relacao[r], 0.0)
		m.mudar_relacao(r, -60.0)
		m._ev({"tipo": "guerra", "lado": 1, "texto": m.L("Estás em guerra com: %s.") % m.L(Mundo.REINOS[r]["nome"])})


static func oferta(m: Mundo, i: int, o: int) -> bool:
	var r := int(m.pov[i]["lado"])
	if m.jogador().ouro < o:
		return false
	m.jogador().ouro -= o
	m.mudar_relacao(r, o / 100.0 * (7.0 + 2.0 * nivel(m, i, "nobre")) * (1.0 + Saber.ef(m, "relacao")))
	return true


static func custo_paz(m: Mundo, r: int) -> int:
	return roundi((150 + (-30.0 - m.relacao[r]) * 9.0) * maxf(0.4, 1.0 + Saber.ef(m, "paz")))


static func pedir_paz(m: Mundo, r: int) -> bool:
	var c := custo_paz(m, r)
	if m.jogador().ouro < c or m.relacao[r] >= -30.0:
		return false
	Contas.por("obras")
	m.jogador().ouro -= c
	m.relacao[r] = -12.0
	m._ev({"tipo": "paz", "texto": m.L("Assinaste a paz com: %s.") % m.L(Mundo.REINOS[r]["nome"])})
	return true


static func pode_aliar(m: Mundo, r: int) -> bool:
	return r > 0 and r < Mundo.PIRATAS and r not in m.aliados and m.relacao[r] >= 40.0 and not minhas(m).is_empty() and m.aliados.size() < 2 + int(Saber.ef(m, "aliados"))


static func aliar(m: Mundo, r: int) -> void:
	m.aliados.append(r)
	m._ev({"tipo": "jura", "texto": m.L("Aliança assinada com: %s. Quem cercar as tuas terras terá de contar com eles.") % m.L(Mundo.REINOS[r]["nome"])})


# ---------- defender o que é teu ----------

## Quantas horas aguenta uma povoação cercada antes de cair.
static func aguenta(m: Mundo, i: int) -> float:
	if m.pov[i]["tipo"] == "aldeia":
		return 5.0 + (float(m.pov[i].get("folga", 0.0)))
	return 14.0 + (6.0 * nivel(m, i, "celeiro") + 5.0 * nivel(m, i, "quartel") if e_tua(m, i) else 0.0) + float(m.pov[i].get("folga", 0.0))


## As decisões difíceis de quem está cercado. Cada uma só se pode tomar uma vez por cerco.
const LEIS := {
	"racoes": {"nome": "Cortar as rações", "faz": "Aguentam mais 16 horas, mas a cidade perde gente."},
	"armar": {"nome": "Armar o povo", "faz": "Mais 60 homens na muralha. Ficam menos moços para alistar."},
	"arrabaldes": {"nome": "Queimar os arrabaldes", "faz": "O inimigo não tem onde se abrigar: mais 24 horas. As casas de fora ardem."},
}


static func lei(m: Mundo, i: int, q: String) -> void:
	var p := m.pov[i]
	var ls: Array = p.get("leis", [])
	if q in ls:
		return
	ls.append(q)
	p["leis"] = ls
	match q:
		"racoes":
			p["folga"] = float(p.get("folga", 0.0)) + 16.0
			p["tam"] = maxf(50.0, float(p["tam"]) - 8.0)
		"armar":
			p["guarda"] = float(p["guarda"]) + 60.0
			p["mocos"] = 0.0
		"arrabaldes":
			p["folga"] = float(p.get("folga", 0.0)) + 24.0
			p["tam"] = minf(float(p["tam"]), 92.0)
