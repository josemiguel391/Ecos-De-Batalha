class_name Cenarios
extends RefCounted
## Os campos de batalha e as dificuldades. Tudo dados: para criar um campo novo basta acrescentar uma entrada.
##
## Medidas: o campo tem 1800 x 950 "passos". O jogador começa em baixo (sul), virado para cima.
## Em cada exército, "x" e "y" são o centro da unidade. "margem": true encosta-a à margem do rio.

const LADOS := [
	{"nome": "Aldermar", "hoste": "Hoste de Aldermar"},
	{"nome": "Korvath", "hoste": "Hoste de Korvath"},
]

const DIFICULDADES := [
	{"id": 0, "nome": "Escudeiro", "homens": 0.74, "moral": -10.0, "moral_tua": 8.0, "ordens_em_pausa": true,
		"descricao": "Para aprender: inimigo com menos homens e cavalaria pouco esperta, e a tua gente aguenta mais. Podes pausar e dar ordens."},
	{"id": 1, "nome": "Capitão", "homens": 0.94, "moral": -2.0, "moral_tua": 3.0, "ordens_em_pausa": true,
		"descricao": "Um inimigo a sério, que flanqueia e protege os arqueiros. Podes pausar e dar ordens."},
	{"id": 2, "nome": "Marechal", "homens": 1.14, "moral": 7.0, "ordens_em_pausa": false,
		"descricao": "Inimigo reforçado e mais firme. Em pausa não podes dar ordens."},
]

const LISTA := [
	{
		"id": "campos", "nome": "Os Campos de Aldermar", "tipo": "Batalha campal",
		"resumo": "Duas hostes frente a frente. Korvath traz mais homens, tu trazes melhores.",
		"intro": "Korvath atravessou a fronteira ao amanhecer e vem direito a ti. Tem mais gente, mas metade são levas arrancadas ao arado.",
		"dica": "Prende-lhes a linha de frente com os lanceiros e mete a cavalaria pelo flanco. O Outeiro da Gralha e as Pedras dos Juramentados valem a pena.",
		"tamanho": Vector2(1800, 950), "lados": LADOS, "ia": {"postura": "atacar"}, "ia_montra": "atacar",
		"terreno": {
			"colinas": [
				{"x": 1250.0, "y": 520.0, "rx": 290.0, "ry": 170.0, "rot": -0.12, "h": 1.0, "nome": "Outeiro da Gralha"},
				{"x": 470.0, "y": 235.0, "rx": 210.0, "ry": 120.0, "rot": 0.2, "h": 0.6},
			],
			"florestas": [
				{"x": 380.0, "y": 545.0, "rx": 210.0, "ry": 150.0, "rot": 0.1, "nome": "Bosque Velho"},
				{"x": 1565.0, "y": 225.0, "rx": 170.0, "ry": 120.0, "rot": -0.2},
			],
			# a estrada é só para a vista: não muda nada nas regras
			"estrada": {"largura": 12.0, "pontos": [Vector2(680, -420), Vector2(720, 60), Vector2(800, 330), Vector2(752, 520), Vector2(700, 700), Vector2(760, 900), Vector2(830, 1420)]},
			"ecos": [
				{"x": 860.0, "y": 595.0, "r": 105.0, "tipo": "bom", "nome": "Pedras dos Juramentados",
					"desc": "Um exército antigo jurou aqui não recuar, e não recuou. Quem luta entre as pedras quebra mais devagar."},
			],
		},
		"exercitos": [
			[
				{"tipo": "lanceiros", "x": 660, "y": 770, "nome": "Lanceiros da Torre"},
				{"tipo": "pesada", "x": 815, "y": 770, "nome": "Guarda de Ferro"},
				{"tipo": "lanceiros", "x": 964, "y": 770, "nome": "Lanceiros do Vale"},
				{"tipo": "lanceiros", "x": 1124, "y": 770, "nome": "Lanceiros da Ponte"},
				{"tipo": "arqueiros", "x": 740, "y": 826, "nome": "Arqueiros do Bosque"},
				{"tipo": "arqueiros", "x": 1045, "y": 826, "nome": "Arqueiros da Ribeira"},
				{"tipo": "cavalaria", "x": 430, "y": 800, "nome": "Cavaleiros do Grifo"},
				{"tipo": "cavalaria", "x": 1350, "y": 800, "nome": "Cavaleiros da Aurora"},
				{"tipo": "general", "x": 892, "y": 885, "nome": "O General"},
			],
			[
				{"tipo": "levas", "x": 594, "y": 180, "nome": "Levas da Charneca"},
				{"tipo": "lanceiros", "x": 749, "y": 180, "nome": "Lanças Negras"},
				{"tipo": "pesada", "x": 900, "y": 180, "nome": "Punho de Korvath"},
				{"tipo": "lanceiros", "x": 1051, "y": 180, "nome": "Lanças de Ferrugem"},
				{"tipo": "levas", "x": 1206, "y": 180, "nome": "Levas do Norte"},
				{"tipo": "arqueiros", "x": 700, "y": 124, "nome": "Arcos de Cinza"},
				{"tipo": "arqueiros", "x": 1100, "y": 124, "nome": "Arcos do Corvo"},
				{"tipo": "cavalaria", "x": 400, "y": 150, "nome": "Lobos de Korvath"},
				{"tipo": "cavalaria", "x": 1400, "y": 150, "nome": "Corcéis da Noite"},
				{"tipo": "general", "x": 900, "y": 68, "nome": "Senhor de Korvath"},
			],
		],
	},
	{
		"id": "colina", "nome": "A Última Colina", "tipo": "Defesa",
		"resumo": "Eles são mais, tu estás no alto. Aguenta a crista até quebrarem.",
		"intro": "O resto do exército está a dois dias de marcha. Tens uma crista, um túmulo antigo e a milícia da aldeia. Korvath sobe a encosta com mais gente do que tu.",
		"dica": "Quem sobe chega cansado e bate mais fraco. Não desças. A Mata do Lobo tapa-te a esquerda, por isso a cavalaria deles vem pela direita.",
		"tamanho": Vector2(1800, 950), "lados": LADOS, "ia": {"postura": "atacar"}, "ia_montra": "defender",
		"terreno": {
			"colinas": [
				{"x": 900.0, "y": 665.0, "rx": 560.0, "ry": 195.0, "rot": 0.0, "h": 1.0, "nome": "A Última Colina"},
			],
			"florestas": [
				{"x": 470.0, "y": 690.0, "rx": 185.0, "ry": 150.0, "rot": 0.15, "nome": "Mata do Lobo"},
				{"x": 1430.0, "y": 300.0, "rx": 190.0, "ry": 125.0, "rot": 0.3},
			],
			"estrada": {"largura": 11.0, "pontos": [Vector2(1200, -420), Vector2(1120, 120), Vector2(1030, 380), Vector2(1010, 600), Vector2(1030, 760), Vector2(1080, 940), Vector2(1140, 1420)]},
			"ecos": [
				{"x": 900.0, "y": 700.0, "r": 100.0, "tipo": "bom", "nome": "Túmulo do Rei Sem Nome",
					"desc": "Ninguém sabe quem aqui jaz, só que morreu de pé. Quem luta junto ao túmulo quebra mais devagar."},
			],
		},
		"exercitos": [
			[
				{"tipo": "lanceiros", "x": 745, "y": 640, "nome": "Lanceiros da Torre"},
				{"tipo": "pesada", "x": 900, "y": 632, "nome": "Guarda de Ferro"},
				{"tipo": "lanceiros", "x": 1055, "y": 640, "nome": "Lanceiros do Vale"},
				{"tipo": "levas", "x": 1215, "y": 655, "nome": "Milícia da Aldeia"},
				{"tipo": "arqueiros", "x": 800, "y": 700, "nome": "Arqueiros do Bosque"},
				{"tipo": "arqueiros", "x": 1005, "y": 700, "nome": "Arqueiros da Ribeira"},
				{"tipo": "cavalaria", "x": 1400, "y": 765, "nome": "Cavaleiros do Grifo"},
				{"tipo": "general", "x": 900, "y": 775, "nome": "O General"},
			],
			[
				{"tipo": "levas", "x": 598, "y": 170, "nome": "Levas da Charneca"},
				{"tipo": "lanceiros", "x": 752, "y": 170, "nome": "Lanças Negras"},
				{"tipo": "pesada", "x": 902, "y": 170, "nome": "Punho de Korvath"},
				{"tipo": "lanceiros", "x": 1052, "y": 170, "nome": "Lanças de Ferrugem"},
				{"tipo": "levas", "x": 1206, "y": 170, "nome": "Levas do Norte"},
				{"tipo": "arqueiros", "x": 900, "y": 112, "nome": "Arcos de Cinza"},
				{"tipo": "cavalaria", "x": 1480, "y": 140, "nome": "Corcéis da Noite"},
				{"tipo": "general", "x": 900, "y": 60, "nome": "Senhor de Korvath"},
			],
		],
	},
	{
		"id": "vau", "nome": "O Vau do Corvo", "tipo": "Travessia",
		"resumo": "Eles guardam a margem norte. Há dois vaus, e um deles tem má fama.",
		"intro": "Korvath recuou para lá do rio e espera-te na outra margem. O vau de nascente está bem guardado. O de poente quase não tem lanças, e toda a gente sabe porquê.",
		"dica": "O rio só se passa a vau, e quem luta dentro de água luta pior. Amacia os defensores com flechas antes de atravessar.",
		"tamanho": Vector2(1800, 950), "lados": LADOS, "ia": {"postura": "defender"}, "ia_montra": "atacar",
		"terreno": {
			"colinas": [
				{"x": 900.0, "y": 225.0, "rx": 300.0, "ry": 130.0, "rot": 0.0, "h": 0.9, "nome": "Cabeço do Corvo"},
			],
			"florestas": [
				{"x": 255.0, "y": 765.0, "rx": 195.0, "ry": 135.0, "rot": 0.1},
				{"x": 1610.0, "y": 205.0, "rx": 160.0, "ry": 115.0, "rot": -0.1},
			],
			"estrada": {"largura": 12.0, "pontos": [Vector2(1330, -420), Vector2(1280, 120), Vector2(1240, 330), Vector2(1250, 504), Vector2(1240, 700), Vector2(1150, 900), Vector2(1080, 1420)]},
			"rio": {
				"largura": 112.0, "nome": "Rio Corvo",
				"pontos": [Vector2(-80, 505), Vector2(260, 472), Vector2(560, 442), Vector2(900, 482), Vector2(1250, 506), Vector2(1560, 470), Vector2(1880, 446)],
				"vaus": [
					{"x": 560.0, "y": 444.0, "r": 100.0, "nome": "Vau dos Afogados"},
					{"x": 1250.0, "y": 504.0, "r": 100.0, "nome": "Vau do Corvo"},
				],
			},
			"ecos": [
				{"x": 560.0, "y": 444.0, "r": 100.0, "tipo": "mau", "nome": "Vau dos Afogados",
					"desc": "Uma hoste inteira afogou-se aqui numa cheia. Quem atravessa sente o peso deles e quebra mais depressa."},
			],
		},
		"exercitos": [
			[
				{"tipo": "lanceiros", "x": 690, "y": 790, "nome": "Lanceiros da Torre"},
				{"tipo": "pesada", "x": 845, "y": 790, "nome": "Guarda de Ferro"},
				{"tipo": "lanceiros", "x": 994, "y": 790, "nome": "Lanceiros do Vale"},
				{"tipo": "lanceiros", "x": 1154, "y": 790, "nome": "Lanceiros da Ponte"},
				{"tipo": "arqueiros", "x": 770, "y": 846, "nome": "Arqueiros do Bosque"},
				{"tipo": "arqueiros", "x": 1075, "y": 846, "nome": "Arqueiros da Ribeira"},
				{"tipo": "cavalaria", "x": 460, "y": 820, "nome": "Cavaleiros do Grifo"},
				{"tipo": "cavalaria", "x": 1380, "y": 820, "nome": "Cavaleiros da Aurora"},
				{"tipo": "general", "x": 920, "y": 898, "nome": "O General"},
			],
			[
				{"tipo": "lanceiros", "x": 1250, "margem": true, "nome": "Lanças Negras"},
				{"tipo": "levas", "x": 560, "y": 332, "nome": "Levas da Charneca"},
				{"tipo": "lanceiros", "x": 905, "y": 372, "nome": "Lanças de Ferrugem", "reserva": true},
				{"tipo": "arqueiros", "x": 840, "y": 255, "nome": "Arcos de Cinza"},
				{"tipo": "arqueiros", "x": 1000, "y": 262, "nome": "Arcos do Corvo"},
				{"tipo": "cavalaria", "x": 730, "y": 190, "nome": "Lobos de Korvath", "reserva": true},
				{"tipo": "general", "x": 1010, "y": 180, "nome": "Senhor de Korvath"},
			],
		],
	},
	{
		"id": "archotes", "nome": "A Noite dos Archotes", "tipo": "Emboscada",
		"resumo": "Estão a dormir. Tens as tochas apagadas e uma só oportunidade.",
		"intro": "O acampamento de Korvath dorme à volta de quatro fogueiras. Tens menos gente, mas a tua está acordada. Chega-te devagar, em linha, e só depois manda atacar.",
		"dica": "A passo e sem tochas, só dão por ti quando já estás em cima deles. Quem corre faz barulho. Se vires que vai correr mal, acende as tochas (J).",
		"tamanho": Vector2(1800, 950), "lados": LADOS, "ia": {"postura": "defender"}, "ia_montra": "atacar",
		"noite": 1.0, "emboscada": 0, "acampados": 1, "fogos": [Vector2(610, 270), Vector2(800, 200), Vector2(1000, 275), Vector2(1190, 205)],
		"terreno": {
			"colinas": [{"x": 330.0, "y": 300.0, "rx": 230.0, "ry": 130.0, "rot": 0.1, "h": 0.8}],
			"florestas": [
				{"x": 330.0, "y": 560.0, "rx": 220.0, "ry": 140.0, "rot": 0.1, "nome": "Mata do Lobo"},
				{"x": 1480.0, "y": 520.0, "rx": 210.0, "ry": 140.0, "rot": -0.1},
			],
			"estrada": {"largura": 12.0, "pontos": [Vector2(960, -420), Vector2(920, 160), Vector2(890, 480), Vector2(940, 780), Vector2(900, 1420)]},
			"ecos": [],
		},
		"exercitos": [
			[
				{"tipo": "lanceiros", "x": 740, "y": 740, "nome": "Lanceiros da Torre", "tochas": false},
				{"tipo": "pesada", "x": 900, "y": 740, "nome": "Guarda de Ferro", "tochas": false},
				{"tipo": "machados", "x": 1050, "y": 740, "nome": "Machados do Norte", "tochas": false},
				{"tipo": "arqueiros", "x": 900, "y": 800, "nome": "Arqueiros do Bosque", "tochas": false},
				{"tipo": "cavalaria", "x": 1330, "y": 780, "nome": "Cavaleiros do Grifo", "tochas": false},
				{"tipo": "general", "x": 900, "y": 870, "nome": "O General", "tochas": false},
			],
			[
				{"tipo": "levas", "x": 610, "y": 245, "nome": "Levas da Charneca", "tochas": false, "dorme": -1.0},
				{"tipo": "lanceiros", "x": 800, "y": 245, "nome": "Lanças Negras", "tochas": false, "dorme": -1.0},
				{"tipo": "pesada", "x": 1000, "y": 245, "nome": "Punho de Korvath", "tochas": false, "dorme": -1.0},
				{"tipo": "arqueiros", "x": 1190, "y": 245, "nome": "Arcos de Cinza", "tochas": false, "dorme": -1.0},
				{"tipo": "levas", "x": 700, "y": 140, "nome": "Levas do Norte", "tochas": false, "dorme": -1.0},
				{"tipo": "cavalaria", "x": 1110, "y": 130, "nome": "Lobos de Korvath", "tochas": false, "dorme": -1.0},
				{"tipo": "general", "x": 900, "y": 95, "nome": "Senhor de Korvath", "tochas": false, "dorme": -1.0},
			],
		],
	},
	{
		"id": "lamacal", "nome": "O Lamaçal", "tipo": "Batalha campal",
		"resumo": "Choveu três dias. Eles trazem muitos cavalos, e há lama no meio.",
		"intro": "Korvath trouxe a flor da cavalaria e está com pressa. O campo é uma papa. O Baltasar mediu a lama com uma vara e perdeu a vara.",
		"dica": "Põe a infantaria atrás da lama e deixa-os vir. Cavalo atolado não carrega nem foge: manda-lhe os machados. Não metas lá os teus.",
		"tamanho": Vector2(1800, 950), "lados": LADOS, "ia": {"postura": "atacar"}, "ia_montra": "defender", "ceu": "trovoada",
		"terreno": {
			"colinas": [{"x": 900.0, "y": 760.0, "rx": 420.0, "ry": 130.0, "rot": 0.0, "h": 0.7}],
			"florestas": [
				{"x": 215.0, "y": 560.0, "rx": 190.0, "ry": 180.0, "rot": 0.0},
				{"x": 1600.0, "y": 560.0, "rx": 180.0, "ry": 180.0, "rot": 0.0},
			],
			"lamas": [
				{"x": 620.0, "y": 520.0, "rx": 230.0, "ry": 85.0, "rot": 0.08}, {"x": 1010.0, "y": 500.0, "rx": 250.0, "ry": 90.0, "rot": -0.05},
				{"x": 1340.0, "y": 560.0, "rx": 170.0, "ry": 75.0, "rot": 0.12}, {"x": 830.0, "y": 390.0, "rx": 170.0, "ry": 55.0, "rot": 0.0},
			],
			"estrada": {"largura": 12.0, "pontos": [Vector2(760, -420), Vector2(800, 120), Vector2(860, 420), Vector2(900, 720), Vector2(860, 1420)]},
			"ecos": [],
		},
		"exercitos": [
			[
				{"tipo": "lanceiros", "x": 700, "y": 680, "nome": "Lanceiros da Torre"},
				{"tipo": "pesada", "x": 860, "y": 680, "nome": "Guarda de Ferro"},
				{"tipo": "lanceiros", "x": 1020, "y": 680, "nome": "Lanceiros do Vale"},
				{"tipo": "machados", "x": 1180, "y": 690, "nome": "Machados do Norte"},
				{"tipo": "arqueiros", "x": 790, "y": 745, "nome": "Arqueiros do Bosque"},
				{"tipo": "arqueiros", "x": 960, "y": 745, "nome": "Arqueiros da Ribeira"},
				{"tipo": "general", "x": 890, "y": 830, "nome": "O General"},
			],
			[
				{"tipo": "cavalaria", "x": 560, "y": 170, "nome": "Lobos de Korvath"},
				{"tipo": "cavalaria", "x": 760, "y": 160, "nome": "Corcéis da Noite"},
				{"tipo": "cavalaria", "x": 1040, "y": 160, "nome": "Lanças de Ferrugem"},
				{"tipo": "cavalaria", "x": 1240, "y": 170, "nome": "Punho de Korvath"},
				{"tipo": "levas", "x": 800, "y": 95, "nome": "Levas da Charneca"},
				{"tipo": "levas", "x": 1000, "y": 95, "nome": "Levas do Norte"},
				{"tipo": "arqueiros", "x": 900, "y": 40, "nome": "Arcos de Cinza"},
				{"tipo": "general", "x": 900, "y": 220, "nome": "Senhor de Korvath"},
			],
		],
	},
]


static func por_id(id: String) -> Dictionary:
	for c: Dictionary in LISTA:
		if c["id"] == id:
			return c
	return LISTA[0]


## Quantos homens tem um lado neste campo (antes da dificuldade mexer nos números).
static func homens_de(cen: Dictionary, lado: int) -> int:
	var n := 0
	for u: Dictionary in cen["exercitos"][lado]:
		n += Tipos.de(u["tipo"]).homens
	return n


# ---------- batalhas que nascem no mapa ----------

## Monta um campo de batalha para o encontro de duas hostes no mapa.
## O chão vem do sítio do mapa onde se encontraram (rio, colinas, matas, estrada perto);
## as tropas vêm das hostes, com os homens que lhes restam. "atacante": 0 se foste tu a atacar.
static func de_encontro(m: Mundo, eu: Hoste, eles: Hoste, atacante: int, semente: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var cx := (eu.x + eles.x) / 2.0
	var cy := (eu.y + eles.y) / 2.0
	var t := m.terreno
	var terreno := {"colinas": [], "florestas": [], "ecos": []}
	var tipo := "Batalha campal"
	# os sítios apertados do mundo dão campos apertados
	var aperto := {}
	for ps: Dictionary in Mundo.PASSOS:
		if ps["tipo"] != "estreito" and Vector2(cx, cy).distance_to(Vector2(ps["x"], ps["y"])) < 260.0:
			aperto = ps
	var na_ponte: bool = aperto.get("tipo", "") == "ponte"
	var na_garganta: bool = aperto.get("tipo", "") == "passo"
	# rio: se se encontraram junto ao rio, o rio atravessa o campo: com dois vaus, ou com uma só ponte
	var junto_rio := na_ponte or t._dist_ao_rio(cx, cy) < 90.0
	if junto_rio:
		tipo = "Travessia"
		var y0 := 475.0 + r.randf_range(-30, 30)
		var pts: Array = []
		var x := -80.0
		while x <= 1880.0:
			pts.append(Vector2(x, y0 + sin(x / 300.0 + r.randf() * 0.4) * (0.0 if na_ponte else 28.0)))
			x += 280.0
		var v1 := r.randf_range(380.0, 700.0)
		var v2 := r.randf_range(1100.0, 1420.0)
		var vaus := [{"x": v1, "y": y0, "r": 105.0}, {"x": v2, "y": y0, "r": 105.0}]
		if na_ponte:
			tipo = "Ponte"
			vaus = [{"x": 900.0, "y": y0, "r": 118.0}]
		terreno["rio"] = {"largura": 100.0, "nome": "Rio", "pontos": pts, "vaus": vaus, "ponte": na_ponte}
	# colinas e matas: tantas quantas houver à volta no mapa (pelo menos uma de cada, para o campo não ser liso)
	var n_col := 1 if r.randf() < 0.6 else 0
	var n_mat := 0
	for o: Vector2 in [Vector2(0, 0), Vector2(300, 0), Vector2(-300, 0), Vector2(0, 300), Vector2(0, -300)]:
		if t.na_floresta(cx + o.x, cy + o.y):
			n_mat += 1
		if TerrenoMundo.marcas(cx + o.x, cy + o.y) & (TerrenoMundo.MONTE | TerrenoMundo.SERRA):
			n_col += 1
	var terra := TerrenoMundo.regiao(cx, cy)
	n_col = clampi(n_col, 1, 3)
	n_mat = clampi(n_mat + (1 if r.randf() < 0.5 else 0), 0 if terra in [3, 7] else 1, 3)
	var no_alto := TerrenoMundo.marcas(cx, cy) & TerrenoMundo.MONTE != 0 and not na_garganta
	if na_garganta:
		# uma garganta: encostas de um lado e do outro, com mata cerrada, e um corredor ao meio
		tipo = "Desfiladeiro"
		for ld: float in [-1.0, 1.0]:
			for k in 3:
				terreno["colinas"].append({"x": 900.0 + ld * (640.0 + r.randf_range(-30, 50)), "y": 170.0 + k * 305.0, "rx": 330.0, "ry": 190.0, "rot": 0.0, "h": 1.05})
			terreno["florestas"].append({"x": 900.0 + ld * 760.0, "y": 475.0 + r.randf_range(-60, 60), "rx": 170.0, "ry": 330.0, "rot": 0.0})
		n_col = 0
		n_mat = 0
	if no_alto and not junto_rio:
		tipo = "Defesa" if atacante == 1 else "Assalto"
		# encontraram-se numa colina: quem defende fica no alto
		var y_alto := 690.0 if atacante == 1 else 260.0
		terreno["colinas"].append({"x": 900.0 + r.randf_range(-120, 120), "y": y_alto, "rx": r.randf_range(480, 600), "ry": 190.0, "rot": r.randf_range(-0.08, 0.08), "h": 1.0})
		n_col -= 1
	for _i in n_col:
		var lx := r.randf_range(250.0, 1550.0)
		var ly := r.randf_range(150.0, 800.0)
		if junto_rio:
			ly = r.randf_range(130.0, 290.0) if r.randf() < 0.5 else r.randf_range(660.0, 820.0)
		terreno["colinas"].append({"x": lx, "y": ly, "rx": r.randf_range(180, 300), "ry": r.randf_range(100, 160), "rot": r.randf_range(-0.3, 0.3), "h": r.randf_range(0.55, 1.0)})
	for _j in n_mat:
		# as matas ficam para os lados, para não taparem o meio do campo
		var esq := r.randf() < 0.5
		var mx := r.randf_range(120.0, 470.0) if esq else r.randf_range(1330.0, 1680.0)
		var my := r.randf_range(160.0, 800.0)
		if junto_rio and absf(my - 475.0) < 140.0:
			my += 220.0 if my > 475.0 else -220.0
		terreno["florestas"].append({"x": mx, "y": my, "rx": r.randf_range(130, 210), "ry": r.randf_range(95, 145), "rot": r.randf_range(-0.3, 0.3)})
	if m.na_estrada(cx, cy, 80.0) or na_garganta or na_ponte:
		var ex := 900.0 if na_garganta or na_ponte else r.randf_range(600.0, 1200.0)
		terreno["estrada"] = {"largura": 12.0, "pontos": [Vector2(ex - 80, -420), Vector2(ex, 160), Vector2(ex + 60, 480), Vector2(ex - 30, 780), Vector2(ex + 40, 1420)]}
	var perto := m.povoacao_mais_perto(cx, cy)
	var nome := Lingua.t(String(m.pov[perto]["nome"])) if perto >= 0 else Lingua.t("Batalha no campo")
	if not aperto.is_empty():
		nome = Lingua.t(String(aperto["nome"]))
	var cen := {
		"id": "mapa_%d" % semente, "terra": terra, "alem": TerrenoMundo.alem(cx), "ceu": m.tempo_em(cx, cy), "noite": maxf(m.noite_agora(), 0.46 if Mundo.na_penumbra(cx, cy) else 0.0), "reinos": [0, eles.lado], "nome": nome, "lugar": String(m.pov[perto]["nome"]) if perto >= 0 else "",
		"tipo": tipo, "resumo": "", "intro": "", "dica": "",
		"tamanho": Vector2(1800, 950), "lados": [{"nome": "Tu", "hoste": "A tua companhia"}, {"nome": Mundo.REINOS[eles.lado]["curto"], "hoste": eles.nome}],
		"ia": {"postura": "atacar" if atacante == 1 or eles.forca() > eu.forca() * 1.1 else "defender"}, "ia_montra": "atacar",
		"terreno": terreno,
		"exercitos": [_dispor(eu, 0, r), _dispor(eles, 1, r)],
		"efeitos": efeitos(m), "poderes": Magia.da_companhia(eu) + Especiais.da_companhia(eu) + Poderes.da_companhia(m),
	}
	if m.encontro.has("assalto"):
		_muralhas(m, cen, int(m.encontro["assalto"]), r)
	elif m.encontro.has("defesa"):
		_defesa(m, cen, int(m.encontro["defesa"]), eles, r)
	elif m.encontro.has("emboscada") and int(m.encontro["emboscada"]) >= 0:
		_emboscada(m, cen, int(m.encontro["emboscada"]), r)
	elif Dragao.e_covil(m, eles):
		cen["fera"] = float(m.dragao["vida"])
		cen["nome"] = Lingua.t("O covil do dragão")
		cen["tipo"] = "Caça ao dragão"
		cen["ia"] = {"postura": "atacar"}
	_lamacal(m, cen, cx, cy, junto_rio, r)
	if float(cen["noite"]) > 0.5 and cen.has("muralha"):
		# tochas na muralha
		var ym: float = cen["terreno"]["rio"]["pontos"][0].y
		cen["fogos"] = [Vector2(330, ym), Vector2(720, ym), Vector2(1080, ym), Vector2(1470, ym)]
	for spec: Dictionary in cen["exercitos"][0]:
		spec["vets"] = Veteranos.para_a_luta(m, eu.unidades[int(spec["ref"])])
	return cen


## Onde a chuva se junta. Os sítios saem do mesmo acaso que o resto do campo.
static func _lamacal(m: Mundo, cen: Dictionary, x: float, y: float, junto_rio: bool, r: RandomNumberGenerator) -> void:
	var q := m.encharcado(x, y)
	if q <= 0.0:
		return
	var ls: Array = []
	var muro: bool = cen.has("muralha")
	for k in 2 + roundi(q * 2.0):
		var ly := r.randf_range(300.0, 660.0)
		if muro:
			ly = float(cen["terreno"]["rio"]["pontos"][0].y) + (135.0 if m.encontro.has("assalto") else -140.0) + r.randf_range(-20, 30)
		elif junto_rio:
			ly = 475.0 + (165.0 if k % 2 == 0 else -165.0) + r.randf_range(-25, 25)
		var lx := 330.0 + 1140.0 * (k + r.randf_range(0.1, 0.9)) / (2 + roundi(q * 2.0))
		ls.append({"x": lx, "y": ly, "rx": r.randf_range(130, 230) * (0.8 + 0.4 * q), "ry": r.randf_range(55, 95), "rot": 0.0 if muro else r.randf_range(-0.25, 0.25)})
	cen["terreno"]["lamas"] = ls


## De noite, uns a dormir e outros a chegar. "quem": 0 se foste tu a cair-lhes em cima.
static func _emboscada(m: Mundo, cen: Dictionary, quem: int, r: RandomNumberGenerator) -> void:
	cen["emboscada"] = quem
	cen["noite"] = 1.0
	cen["tipo"] = "Emboscada"
	var dorme := 1 - quem
	var yc := 235.0 if dorme == 1 else 715.0
	cen["terreno"].erase("rio")
	cen["terreno"]["colinas"] = cen["terreno"]["colinas"].filter(func(c: Dictionary) -> bool: return Vector2(c["x"], c["y"]).distance_to(Vector2(900, yc)) > 420.0)
	cen["terreno"]["florestas"] = cen["terreno"]["florestas"].filter(func(c: Dictionary) -> bool: return Vector2(c["x"], c["y"]).distance_to(Vector2(900, yc)) > 480.0)
	# matas de um lado e do outro, para se poder chegar sem ser visto
	for ld: float in [-1.0, 1.0]:
		cen["terreno"]["florestas"].append({"x": 900.0 + ld * r.randf_range(560, 660), "y": 475.0 + r.randf_range(-40, 40), "rx": 190.0, "ry": 130.0, "rot": 0.0})
	var fogos := []
	for k in 4:
		fogos.append(Vector2(900.0 + (k - 1.5) * 190.0 + r.randf_range(-25, 25), yc + (38.0 if k % 2 == 0 else -38.0)))
	cen["fogos"] = fogos
	cen["acampados"] = dorme
	var dormem: Array = cen["exercitos"][dorme]
	var n := dormem.size()
	for i in n:
		var s: Dictionary = dormem[i]
		@warning_ignore("integer_division")
		var fila := i / 4
		var na_fila := mini(4, n - fila * 4)
		s["x"] = 900.0 + ((i % 4) - (na_fila - 1) * 0.5) * 185.0
		s["y"] = yc + (fila - (n - 1) / 8) * (95.0 if dorme == 0 else -95.0)
		s["tochas"] = false
		s.erase("margem")
		# os que apanhas a dormir só acordam com o alarme; os teus já ouviram gritar
		s["dorme"] = -1.0 if dorme == 1 else r.randf_range(2.0, 9.0) * float(m.encontro.get("sono", 1.0))
	var vem: Array = cen["exercitos"][quem]
	for j in vem.size():
		var a: Dictionary = vem[j]
		a["tochas"] = false
		if quem == 1:
			var ld2 := [0.0, -1.0, 1.0][j % 3] as float
			a["x"] = 900.0 + ld2 * 600.0 + (r.randf_range(-190, 190) if ld2 == 0.0 else 0.0)
			@warning_ignore("integer_division")
			a["y"] = (330.0 if ld2 == 0.0 else 560.0) - 85.0 * (j / 3)
	cen["ia"] = {"postura": "defender" if quem == 0 else "atacar"}


## O que as bênçãos e o medo fazem a cada lado.
static func efeitos(m: Mundo) -> Array:
	return [{"moral": (12.0 if Cidades.abencoado(m, "coragem") else 0.0) + Saber.ef(m, "moral") + float(m.gloria.get("animo", 0.0)) * 0.6, "golpe": (1.1 if Cidades.abencoado(m, "fogo") else 1.0) + Saber.ef(m, "golpe"), "guarda": (1.12 if Cidades.abencoado(m, "pedra") else 1.0) + Saber.ef(m, "guarda")},
		{"moral": -12.0 if Cidades.abencoado(m, "medo") else 0.0, "golpe": 1.0, "guarda": 1.0}]


## Um assalto: a muralha corta o campo de lado a lado, e só se passa pela porta arrombada, pelas escadas e pelas brechas.
static func _muralhas(m: Mundo, cen: Dictionary, i: int, r: RandomNumberGenerator) -> void:
	var p := m.pov[i]
	var y0 := 425.0
	var ab: Array = []
	if int(m.cerco.get("ariete", 0)) > 0:
		ab.append({"x": 900.0, "y": y0, "r": 62.0, "como": "porta", "fechada": not Espias.porta_aberta(m, i)})
	elif Espias.porta_aberta(m, i):
		ab.append({"x": 900.0, "y": y0, "r": 62.0, "como": "porta"})
	if int(m.cerco.get("escadas", 0)) > 0:
		ab.append({"x": 540.0, "y": y0, "r": 46.0, "como": "escada", "fechada": true})
		ab.append({"x": 1260.0, "y": y0, "r": 46.0, "como": "escada", "fechada": true})
	if int(m.cerco.get("torre", 0)) > 0:
		ab.append({"x": 1440.0, "y": y0, "r": 46.0, "como": "torre", "fechada": true})
	var xs := [700.0, 1100.0, 360.0]
	var nb := Cidades.brechas(m)
	for k in nb:
		ab.append({"x": xs[k], "y": y0, "r": 66.0, "como": "brecha"})
	if ab.is_empty():
		ab.append({"x": 900.0, "y": y0, "r": 50.0, "como": "porta"})
	if nb < 3 and int(m.cerco.get("trabuco", 0)) > 0:
		ab.append({"x": xs[nb], "y": y0, "r": 66.0, "como": "brecha", "fechada": true})
	cen["maquinas"] = Maquinas.do_cerco(m.cerco, ab, y0)
	cen["oleo"] = Maquinas.caldeiroes(ab, 1) if p["tipo"] == "cidade" else []
	m.espiado.erase(i)
	cen["tipo"] = "Assalto às muralhas"
	cen["nome"] = Lingua.t(String(p["nome"]))
	cen["muralha"] = int(p["terra"])
	cen["terreno"] = {"colinas": [], "ecos": [], "florestas": [],
		"rio": {"largura": 30.0, "nome": "Muralha", "muralha": true, "pontos": [Vector2(-80, y0), Vector2(600, y0), Vector2(1200, y0), Vector2(1880, y0)], "vaus": ab}}
	cen["terreno"]["estrada"] = {"largura": 14.0, "pontos": [Vector2(900, -420), Vector2(900, 160), Vector2(900, 480), Vector2(880, 780), Vector2(940, 1420)]}
	for _k in 2:
		cen["terreno"]["florestas"].append({"x": r.randf_range(150, 350) if _k == 0 else r.randf_range(1450, 1650), "y": 800.0, "rx": 150.0, "ry": 100.0, "rot": 0.0})
	cen["ia"] = {"postura": "defender"}
	# os arqueiros em cima da muralha; os outros atrás das passagens, à espera
	var ps: Array = ab.map(func(v: Dictionary) -> float: return v["x"])
	var nt := 0
	var ni := 0
	for u: Dictionary in cen["exercitos"][1]:
		var tp := Tipos.de(u["tipo"])
		if tp.papel == "tiro":
			u["x"] = [620.0, 1180.0, 430.0, 1370.0, 800.0, 1000.0][nt % 6]
			u["y"] = 378.0
			nt += 1
		elif u["tipo"] == "general":
			u["y"] = 210.0
		else:
			@warning_ignore("integer_division")
			var fila := ni / ps.size()
			u["x"] = float(ps[ni % ps.size()])
			u["y"] = 322.0 - 62.0 * fila
			ni += 1
	for u2: Dictionary in cen["exercitos"][0]:
		u2["y"] = maxf(float(u2["y"]), 660.0)


## A tua muralha: tu ficas do lado de dentro (em baixo) e eles vêm do norte com as máquinas que tiverem.
static func _defesa(m: Mundo, cen: Dictionary, i: int, eles: Hoste, r: RandomNumberGenerator) -> void:
	var p := m.pov[i]
	var y0 := 470.0
	var n := eles.homens()
	var ab: Array = [{"x": 900.0, "y": y0, "r": 62.0, "como": "porta", "fechada": true},
		{"x": 540.0, "y": y0, "r": 46.0, "como": "escada", "fechada": true}, {"x": 1260.0, "y": y0, "r": 46.0, "como": "escada", "fechada": true}]
	if n > 330:
		ab.append({"x": 1440.0, "y": y0, "r": 46.0, "como": "torre", "fechada": true})
	var trab := 1 if n > 260 else 0
	if trab > 0:
		ab.append({"x": 700.0, "y": y0, "r": 66.0, "como": "brecha", "fechada": true})
	cen["tipo"] = "Defesa das muralhas"
	cen["nome"] = Lingua.t(String(p["nome"]))
	cen["muralha"] = int(p["terra"])
	cen["maquinas"] = Maquinas.do_cerco({"trabuco": trab}, ab, y0, -1.0)
	cen["oleo"] = Maquinas.caldeiroes(ab, 2 + Cidades.nivel(m, i, "quartel"))
	cen["terreno"] = {"colinas": [], "ecos": [], "florestas": [{"x": r.randf_range(150, 330), "y": 130.0, "rx": 150.0, "ry": 90.0, "rot": 0.0}],
		"rio": {"largura": 30.0, "nome": "Muralha", "muralha": true, "dono": 0, "pontos": [Vector2(-80, y0), Vector2(600, y0), Vector2(1200, y0), Vector2(1880, y0)], "vaus": ab},
		"estrada": {"largura": 14.0, "pontos": [Vector2(880, -420), Vector2(920, 160), Vector2(900, 480), Vector2(900, 780), Vector2(900, 1420)]}}
	cen["ia"] = {"postura": "atacar"}
	var ps := [900.0, 540.0, 1260.0, 720.0, 1080.0, 1440.0]
	var nt := 0
	var ni := 0
	for u: Dictionary in cen["exercitos"][0]:
		var tp := Tipos.de(u["tipo"])
		if tp.papel == "tiro":
			u["x"] = [720.0, 1080.0, 430.0, 1370.0, 250.0, 1560.0][nt % 6]
			u["y"] = y0 + 50.0 + 62.0 * (nt / 6)
			nt += 1
		elif u["tipo"] == "general":
			u["y"] = 850.0
		else:
			@warning_ignore("integer_division")
			var fila := ni / ps.size()
			u["x"] = float(ps[ni % ps.size()])
			u["y"] = y0 + 125.0 + 70.0 * fila
			ni += 1
	for u2: Dictionary in cen["exercitos"][1]:
		u2["y"] = minf(float(u2["y"]), 205.0)


## Põe as tropas de uma hoste em ordem de batalha: infantaria à frente, arqueiros atrás,
## cavalaria nas alas e o general no fim. O lado 0 fica em baixo (sul), o lado 1 em cima.
static func _dispor(h: Hoste, lado: int, r: RandomNumberGenerator) -> Array:
	var linha: Array[int] = []
	var tiro: Array[int] = []
	var cav: Array[int] = []
	var gen: Array[int] = []
	for i in h.unidades.size():
		var u: Dictionary = h.unidades[i]
		if int(u["homens"]) <= 0:
			continue
		match Tipos.de(String(u["tipo"])).papel:
			"tiro":
				tiro.append(i)
			"cav":
				cav.append(i)
			"general":
				gen.append(i)
			_:
				linha.append(i)
	# a infantaria mais pesada ao meio, as levas nas pontas
	var peso := {"falange": 0, "pesada": 0, "retentores": 0, "machados": 1, "lanceiros": 1, "corsarios": 1, "levas": 2}
	linha.sort_custom(func(a: int, b: int) -> bool: return int(peso.get(h.unidades[a]["tipo"], 1)) < int(peso.get(h.unidades[b]["tipo"], 1)))
	var ordem_meio: Array[int] = []
	for k in linha.size():
		if k % 2 == 0:
			ordem_meio.append(linha[k])
		else:
			ordem_meio.push_front(linha[k])
	var out := []
	var y_linha := 770.0
	var y_tiro := 830.0
	var y_gen := 890.0
	var passo := 156.0
	var largura := maxf(0.0, (ordem_meio.size() - 1) * passo)
	var x0 := 900.0 - largura / 2.0
	for k in ordem_meio.size():
		out.append(_spec(h, ordem_meio[k], x0 + k * passo, y_linha, lado))
	var lt := maxf(0.0, (tiro.size() - 1) * 300.0)
	for k in tiro.size():
		out.append(_spec(h, tiro[k], 900.0 - lt / 2.0 + k * 300.0, y_tiro, lado))
	for k in cav.size():
		var ala := -1.0 if k % 2 == 0 else 1.0
		@warning_ignore("integer_division")
		var fila := k / 2
		var xc := 900.0 + ala * (largura / 2.0 + 260.0 + fila * 30.0)
		out.append(_spec(h, cav[k], clampf(xc, 140.0, 1660.0), y_linha + 30.0 + fila * 60.0, lado))
	for k in gen.size():
		out.append(_spec(h, gen[k], 900.0 + k * 120.0 + r.randf_range(-20, 20), y_gen, lado))
	return out


static func _spec(h: Hoste, i: int, x: float, y: float, lado: int) -> Dictionary:
	var u: Dictionary = h.unidades[i]
	var yy := y if lado == 0 else 950.0 - y
	return {"tipo": u["tipo"], "x": roundf(x), "y": roundf(yy), "nome": u["nome"], "homens": int(u["homens"]), "max": int(u["max"]), "ref": i, "cacado": float(u.get("cacado", 1.0))}
