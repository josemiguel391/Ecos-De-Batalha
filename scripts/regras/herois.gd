class_name Herois
extends RefCounted
## Os dez companheiros que começaram contigo: nome, feitio, o que sabem fazer e onde andam.
## Cada um tem três habilidades (níveis 1, 3 e 6). Na companhia ajudam a tropa; a governar uma cidade, ajudam essa cidade.

const NIVEIS := [1, 3, 6]

const H := {
	"brites": {"nome": "Brites Ferrão", "titulo": "Capitã da frente", "feitio": "Teimosa. Não recua, nem quando devia.", "ic": "sword-clash", "arte": 0,
		"hab": [["Primeira a entrar", "Mais 5% de golpe.", {"golpe": 0.05}], ["Muro de gente", "Mais 6% de defesa.", {"guarda": 0.06}], ["Lenda viva", "Mais 6% de golpe e mais moral.", {"golpe": 0.06, "moral": 4.0}]], "gosta": "batalha"},
	"tome": {"nome": "Tomé Meia-Légua", "titulo": "Batedor", "feitio": "Fala pouco e vê tudo.", "ic": "binoculars", "arte": 1,
		"hab": [["Olho de falcão", "Vês 20% mais longe.", {"vista": 0.20}], ["Atalhos", "Marchas 8% mais depressa.", {"marcha": 0.08}], ["Ninguém o viu", "Mais um grupo de batedores.", {"batedores": 1.0}]], "gosta": "ruina"},
	"inacia": {"nome": "Mestra Inácia", "titulo": "Curandeira", "feitio": "Ralha com quem se corta e com quem não se corta.", "ic": "healing", "arte": 2,
		"hab": [["Linha e agulha", "Feridos e doentes curam-se 30% mais depressa.", {"cura": 0.30}], ["Caldo de ossos", "Menos doença e frio nos cercos.", {"cerco_frio": 0.4}], ["Mãos quentes", "Mais 6 de esperança na cidade onde estiver.", {"esperanca": 6.0}]], "gosta": "curar"},
	"baltasar": {"nome": "Baltasar Prumo", "titulo": "Engenheiro", "feitio": "Mede tudo duas vezes, até o vinho.", "ic": "compass", "arte": 3,
		"hab": [["Contas certas", "Máquinas de cerco 25% mais rápidas.", {"cerco": 0.25}], ["Mestre de obras", "Obras 15% mais rápidas.", {"obra_dias": -0.15}], ["Ponto fraco", "Trabucos 30% mais fortes.", {"trabuco": 0.3}]], "gosta": "obra"},
	"leonor": {"nome": "Leonor das Contas", "titulo": "Tesoureira", "feitio": "Sabe quanto deves. A toda a gente.", "ic": "two-coins", "arte": 4,
		"hab": [["Regatear", "Vendes 5% mais caro.", {"comercio": 0.05}], ["Livro de contas", "Soldos 10% mais baixos.", {"soldo": -0.10}], ["Juros", "As terras rendem mais 12%.", {"renda": 0.12}]], "gosta": "ouro"},
	"gil": {"nome": "Gil Trovas", "titulo": "Jogral", "feitio": "Exagera sempre. Quase sempre a teu favor.", "ic": "lyre", "arte": 5,
		"hab": [["Cantiga de guerra", "A tropa quebra mais devagar.", {"moral": 4.0}], ["Boa fama", "As ofertas aos senhores valem mais 20%.", {"relacao": 0.20}], ["Romance de ti", "Mais 20% de gente quer alistar-se.", {"recruta": 0.20}]], "gosta": "festa"},
	"zuleima": {"nome": "Zuleima do Leme", "titulo": "Pilota", "feitio": "Jura que o mar lhe responde.", "ic": "ship-wheel", "arte": 6,
		"hab": [["Ler as correntes", "Navios 12% mais rápidos.", {"mar": 0.12}], ["Costa conhecida", "Portagens a metade.", {"portagem": -0.5}], ["Abordagem limpa", "Ficas com mais ouro das presas no mar.", {"presas": 0.4}]], "gosta": "mar"},
	"ursel": {"nome": "Ursel Mãos-de-Ferro", "titulo": "Ferreiro", "feitio": "Grande, calado e com medo de galinhas.", "ic": "anvil", "arte": 7,
		"hab": [["Fio de navalha", "Mais 4% de golpe.", {"golpe": 0.04}], ["Remendos", "Mais 5% de defesa.", {"guarda": 0.05}], ["Aço de Korvath", "Armas da forja 25% mais baratas.", {"armas": -0.25}]], "gosta": "obra"},
	"bento": {"nome": "Frei Bento", "titulo": "Frade", "feitio": "Reza de manhã e joga às cartas à noite.", "ic": "prayer", "arte": 8,
		"hab": [["Missa curta", "Mais 4 de moral.", {"moral": 4.0}], ["Confissões", "Menos 6 de zanga na cidade onde estiver.", {"zanga": -6.0}], ["Santo à força", "As bênçãos duram mais 40%.", {"bencao": 0.4}]], "gosta": "bencao"},
	"xica": {"nome": "Xica Sete-Caras", "titulo": "Espia", "feitio": "Nunca é a mesma pessoa duas vezes.", "ic": "drama-masks", "arte": 9,
		"hab": [["Portas dos fundos", "Vês quantos homens há nas guarnições.", {"espia": 1.0}], ["Vento na taberna", "Votos de Serenna 25% mais baratos.", {"votos": -0.25}], ["Porta aberta", "As guarnições cercadas começam mais fracas.", {"traicao": 0.12}]], "gosta": "corso"},
}


static func novos() -> Dictionary:
	var out := {}
	for id: String in H:
		out[id] = {"n": 1, "xp": 0.0, "onde": -1, "ferido": 0.0, "leal": 60.0}
	return out


static func apto(m: Mundo, id: String) -> bool:
	return m.herois.has(id) and float(m.herois[id]["ferido"]) <= 0.0


static func precisa(n: int) -> float:
	return 40.0 + n * 45.0


## O que dão os que andam com a companhia (os que governam cidades contam em ef_cidade).
static func ef(m: Mundo, chave: String) -> float:
	var s := 0.0
	for id: String in m.herois:
		if int(m.herois[id]["onde"]) < 0 and apto(m, id):
			s += _de(m, id, chave)
	return s


static func ef_cidade(m: Mundo, i: int, chave: String) -> float:
	for id: String in m.herois:
		if int(m.herois[id]["onde"]) == i and apto(m, id):
			return _de(m, id, chave) * 1.5
	return 0.0


static func _de(m: Mundo, id: String, chave: String) -> float:
	var s := 0.0
	for k in 3:
		if int(m.herois[id]["n"]) >= int(NIVEIS[k]):
			s += float((H[id]["hab"][k][2] as Dictionary).get(chave, 0.0))
	return s


static func governador(m: Mundo, i: int) -> String:
	for id: String in m.herois:
		if int(m.herois[id]["onde"]) == i:
			return id
	return ""


static func mandar(m: Mundo, id: String, i: int) -> void:
	if i >= 0 and governador(m, i) != "":
		m.herois[governador(m, i)]["onde"] = -1
	m.herois[id]["onde"] = i


static func aprender(m: Mundo, q: float, so_companhia: bool = true) -> void:
	for id: String in m.herois:
		var h: Dictionary = m.herois[id]
		if (so_companhia and int(h["onde"]) >= 0) or not apto(m, id):
			continue
		h["xp"] = float(h["xp"]) + q * (1.0 + Saber.ef(m, "xp"))
		while float(h["xp"]) >= precisa(int(h["n"])) and int(h["n"]) < 8:
			h["xp"] = float(h["xp"]) - precisa(int(h["n"]))
			h["n"] = int(h["n"]) + 1
			var k := NIVEIS.find(int(h["n"]))
			if k >= 0:
				m._ev({"tipo": "heroi", "ic": H[id]["ic"], "texto": m.L("%s aprendeu: %s. %s") % [m.L(H[id]["nome"]), m.L(H[id]["hab"][k][0]), m.L(H[id]["hab"][k][1])]})


## Só para um: por ter acabado uma etapa da sua história, ou um ofício.
static func aprender_um(m: Mundo, id: String, q: float) -> void:
	if m.herois.has(id):
		m.herois[id]["xp"] = float(m.herois[id]["xp"]) + q
		aprender(m, 0.0, false)


## Coisas de que gostam (e de que não gostam) mexem na lealdade.
static func viu(m: Mundo, o_que: String, q: float = 4.0) -> void:
	for id: String in m.herois:
		if H[id]["gosta"] == o_que:
			m.herois[id]["leal"] = clampf(float(m.herois[id]["leal"]) + q, 0.0, 100.0)


static func depois_da_luta(m: Mundo, ganhou: bool, duro: float) -> void:
	aprender(m, 22.0 if ganhou else 12.0)
	viu(m, "batalha", 3.0 if ganhou else -3.0)
	for id: String in m.herois:
		var h: Dictionary = m.herois[id]
		if int(h["onde"]) < 0 and apto(m, id) and m.rng.randf() < 0.04 + 0.10 * duro:
			h["ferido"] = m.rng.randf_range(4.0, 11.0)
			m._ev({"tipo": "heroi", "ic": "arm-bandage", "lado": 1, "texto": m.L("%s ficou de cama com um golpe feio. Volta daqui a %d dias.") % [m.L(H[id]["nome"]), ceili(float(h["ferido"]))]})
			return


static func dia(m: Mundo, pagos: bool) -> void:
	for id: String in m.herois.keys():
		var h: Dictionary = m.herois[id]
		h["ferido"] = maxf(0.0, float(h["ferido"]) - 1.0 - Saber.ef(m, "cura") * 0.5)
		h["leal"] = clampf(float(h["leal"]) + (0.3 if pagos else -7.0), 0.0, 100.0)
		if int(h["onde"]) >= 0:
			if not Cidades.e_tua(m, int(h["onde"])):
				h["onde"] = -1
			else:
				h["xp"] = float(h["xp"]) + 3.0
		if float(h["leal"]) <= 3.0:
			m.herois.erase(id)
			m._ev({"tipo": "heroi", "ic": "exit-door", "lado": 1, "texto": m.L("%s fez a trouxa e foi-se embora sem olhar para trás.") % m.L(H[id]["nome"])})
	aprender(m, 0.0, false)
