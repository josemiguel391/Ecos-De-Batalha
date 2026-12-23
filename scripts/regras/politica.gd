class_name Politica
extends RefCounted
## As eleições de Serenna e as cartas de corso de Porto Fortuna.

const BAIRROS := [["Nobreza", "crown", 1.5], ["Mercadores", "two-coins", 1.2], ["Marinheiros", "anchor", 0.9], ["Artesãos", "hammer-nails", 0.9], ["Clero", "church", 1.1]]
const CASAS := ["Casa Morelli", "Casa Fiorino", "Casa Dandola"]
const MANDATO := 12


static func nova(m: Mundo) -> void:
	var ap := []
	for _c in CASAS.size():
		var l := []
		for _b in BAIRROS.size():
			l.append(m.rng.randf_range(4.0, 22.0))
		ap.append(l)
	m.eleicao = {"dia": m.dia() + MANDATO, "casas": ap, "teu": [0.0, 0.0, 0.0, 0.0, 0.0], "doge": m.eleicao.get("doge", m.rng.randi() % 3), "decreto": m.eleicao.get("decreto", -99)}


static func e_doge(m: Mundo) -> bool:
	return int(m.eleicao.get("doge", -1)) == 9


static func preco(m: Mundo, b: int) -> int:
	return roundi(45.0 * float(BAIRROS[b][2]) * (1.0 + float(m.eleicao["teu"][b]) / 45.0) * maxf(0.4, 1.0 + Saber.ef(m, "votos")) * (1.0 - clampf(m.relacao[7], -30.0, 60.0) / 200.0))


static func pode_concorrer(m: Mundo) -> bool:
	return m.relacao[7] > -15.0 and int(m.pov[m.pov_de("Serenna")]["lado"]) == 7


## Compra-se a boa vontade de um bairro. Às vezes sabe-se.
static func comprar(m: Mundo, b: int) -> bool:
	var c := preco(m, b)
	if not pode_concorrer(m) or m.jogador().ouro < c:
		return false
	m.jogador().ouro -= c
	m.eleicao["teu"][b] = float(m.eleicao["teu"][b]) + 10.0
	if m.rng.randf() < 0.07:
		m.mudar_relacao(7, -6.0)
		m._ev({"tipo": "eleicao", "ic": "vote", "lado": 1, "texto": m.L("Correu a voz de que andas a comprar votos em Serenna. Que surpresa.")})
	return true


static func quota(m: Mundo, quem: int, b: int) -> float:
	var s := float(m.eleicao["teu"][b])
	for c: Array in m.eleicao["casas"]:
		s += float(c[b])
	return (float(m.eleicao["teu"][b]) if quem == 9 else float(m.eleicao["casas"][quem][b])) / maxf(1.0, s)


static func votos(m: Mundo, quem: int) -> float:
	var s := 0.0
	for b in BAIRROS.size():
		s += quota(m, quem, b)
	return s / BAIRROS.size()


static func dia(m: Mundo) -> int:
	if m.eleicao.is_empty():
		nova(m)
	for c: Array in m.eleicao["casas"]:
		if m.rng.randf() < 0.4:
			var b := m.rng.randi() % BAIRROS.size()
			c[b] = float(c[b]) + m.rng.randf_range(1.0, 5.0)
	if m.dia() >= int(m.eleicao["dia"]):
		var melhor := 0
		for q: int in [1, 2, 9]:
			if votos(m, q) > votos(m, melhor):
				melhor = q
		if float((m.eleicao["teu"] as Array).max()) <= 0.0 and melhor == 9:
			melhor = 0
		m.eleicao["doge"] = melhor
		if melhor == 9:
			m.mudar_relacao(7, 25.0)
			m.gloria["doge"] = int(m.gloria.get("doge", 0)) + 1
			m._ev({"tipo": "eleicao", "ic": "crown", "texto": m.L("Os sinos de Serenna tocam por ti: és o novo doge! O canal não te cobra nada, e a República paga-te.")})
		else:
			m._ev({"tipo": "eleicao", "ic": "vote", "longe": not m.conhecido(m.pov[m.pov_de("Serenna")]["x"], m.pov[m.pov_de("Serenna")]["y"]), "texto": m.L("Eleições em Serenna: ganhou a %s.") % m.L(CASAS[melhor])})
		nova(m)
	return 180 if e_doge(m) else 0


## O doge pode assinar um decreto de quatro em quatro dias.
static func pode_decreto(m: Mundo) -> bool:
	return e_doge(m) and m.dia() - int(m.eleicao.get("decreto", -99)) >= 4


static func decreto(m: Mundo, q: String, alvo: int = 0) -> void:
	if not pode_decreto(m):
		return
	m.eleicao["decreto"] = m.dia()
	match q:
		"frota":
			if m.jogador().navios.size() < 6:
				m.jogador().navios.append(Navios.novo("gale", m.rng))
		"festa":
			for r in range(1, 8):
				m.mudar_relacao(r, 6.0)
			Herois.viu(m, "festa", 8.0)
		"guerra":
			var k := mini(7, alvo) * 16 + maxi(7, alvo)
			if m.guerras.has(k):
				Relacoes.paz(m, 7, alvo)
			else:
				Relacoes.guerra(m, 7, alvo, "rota")
	m._ev({"tipo": "eleicao", "ic": "scroll-quill", "texto": m.L("Assinaste um decreto da República.")})


# ---------- corso ----------

const PRESA := 110


static func pedir_carta(m: Mundo, r: int) -> void:
	m.corso = {"alvo": r, "ate": m.hora + 24.0 * 10.0, "presas": 0}
	m.mudar_relacao(r, -18.0)
	Herois.viu(m, "corso", 6.0)
	m._ev({"tipo": "corso", "ic": "pirate-flag", "texto": m.L("Tens carta de corso contra: %s. Cada navio que caia paga %d de ouro.") % [m.L(Mundo.REINOS[r]["nome"]), PRESA]})


static func corso_contra(m: Mundo, r: int) -> bool:
	return not m.corso.is_empty() and int(m.corso["alvo"]) == r and float(m.corso["ate"]) > m.hora


## Depois de uma vitória no mar: a presa paga-se.
static func presa(m: Mundo, eles: Hoste, navios: int) -> void:
	if navios <= 0 or not corso_contra(m, eles.lado):
		return
	var o := roundi(PRESA * navios * (1.0 + Saber.ef(m, "presas")))
	m.corso["presas"] = int(m.corso["presas"]) + navios
	m.jogador().ouro += o
	Herois.viu(m, "corso", 4.0)
	m._ev({"tipo": "corso", "ic": "pirate-flag", "texto": m.L("Porto Fortuna paga as presas: %d de ouro.") % o})
