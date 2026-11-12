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
	{"id": 2, "nome": "Marechal", "homens": 1.08, "moral": 5.0, "ordens_em_pausa": false,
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
