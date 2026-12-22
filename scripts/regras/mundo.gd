class_name Mundo
extends RefCounted
## O mapa do mundo: as terras de Aldermar (a sul) e de Korvath (a norte), as povoações e as hostes que andam nelas.
##
## Só regras, nada de desenho (isso é scripts/jogo/mapa.gd). O tempo conta-se em horas de jogo;
## a 1× passa uma hora por segundo. Medidas em "passos", como na batalha, mas o mapa é muito maior.

const LARG := 8000.0
const ALT := 5000.0
const CEL := 40.0                        ## tamanho de cada quadrado da grelha dos caminhos
const ENCONTRO := 46.0                   ## a esta distância duas hostes inimigas encontram-se
const VISTA_IA := 520.0                  ## até onde uma hoste do computador repara na tua

const NOMES_LADO := ["Aldermar", "Korvath", "Skjold", "Helara", "Rio Dourado", "Harmonia Eterna"]
## Os reinos do mundo. Por agora só Aldermar (tu) e Korvath andam em guerra; os outros estão em paz com toda a gente.
const REINOS := [
	{"nome": "Reino de Aldermar", "clara": Color("8cbcec"), "escura": Color("1a3a62")},
	{"nome": "Domínio de Korvath", "clara": Color("ee9478"), "escura": Color("5f1d1a")},
	{"nome": "Confederação de Skjold", "clara": Color("c4ecf4"), "escura": Color("24505e")},
	{"nome": "Liga de Helara", "clara": Color("f2f0ff"), "escura": Color("3f4a80")},
	{"nome": "Dinastia do Rio Dourado", "clara": Color("ffd766"), "escura": Color("6b4519")},
	{"nome": "Corte da Harmonia Eterna", "clara": Color("8fe0b4"), "escura": Color("1c5f4c")},
]

const POVOACOES := [
	{"nome": "Torre de Aldermar", "tipo": "cidade", "lado": 0, "x": 4150.0, "y": 3560.0, "capital": true, "modelo": "capital"},
	{"nome": "Guarda do Vale", "tipo": "vila", "lado": 0, "x": 2850.0, "y": 3060.0, "modelo": "vila_0"},
	{"nome": "Atalaia de Ribamar", "tipo": "vila", "lado": 0, "x": 5420.0, "y": 2930.0, "modelo": "vila_0"},
	{"nome": "Vale Fundo", "tipo": "aldeia", "lado": 0, "x": 3500.0, "y": 3360.0, "modelo": "aldeia_0"},
	{"nome": "Ribeira", "tipo": "aldeia", "lado": 0, "x": 4430.0, "y": 2840.0, "modelo": "aldeia_0"},
	{"nome": "Pedra Alta", "tipo": "aldeia", "lado": 0, "x": 5950.0, "y": 3460.0, "modelo": "aldeia_0"},
	{"nome": "Ponte Velha", "tipo": "aldeia", "lado": 0, "x": 3180.0, "y": 2720.0, "modelo": "aldeia_0"},
	{"nome": "Korvath", "tipo": "cidade", "lado": 1, "x": 4300.0, "y": 1430.0, "modelo": "korvath"},
	{"nome": "Cinzal", "tipo": "vila", "lado": 1, "x": 5560.0, "y": 1760.0, "modelo": "vila_1"},
	{"nome": "Charneca", "tipo": "aldeia", "lado": 1, "x": 3150.0, "y": 1760.0, "modelo": "aldeia_1"},
	{"nome": "Norte Velho", "tipo": "aldeia", "lado": 1, "x": 2640.0, "y": 2230.0, "modelo": "aldeia_1"},
	{"nome": "Gralha", "tipo": "aldeia", "lado": 1, "x": 4900.0, "y": 2160.0, "modelo": "aldeia_1"},
	{"nome": "Fojo", "tipo": "aldeia", "lado": 1, "x": 6020.0, "y": 2260.0, "modelo": "aldeia_1"},
	{"nome": "Skjoldheim", "tipo": "cidade", "lado": 2, "x": 1450.0, "y": 1180.0, "modelo": "skjoldheim"},
	{"nome": "Ravnfjord", "tipo": "vila", "lado": 2, "x": 2950.0, "y": 640.0, "modelo": "vila_2"},
	{"nome": "Ulvdal", "tipo": "aldeia", "lado": 2, "x": 2150.0, "y": 900.0, "modelo": "aldeia_2"},
	{"nome": "Helara", "tipo": "cidade", "lado": 3, "x": 1300.0, "y": 3700.0, "modelo": "helara"},
	{"nome": "Porto Mirtos", "tipo": "vila", "lado": 3, "x": 900.0, "y": 4640.0, "modelo": "mirtos"},
	{"nome": "Olival", "tipo": "aldeia", "lado": 3, "x": 1950.0, "y": 4500.0, "modelo": "aldeia_3"},
	{"nome": "Nefaris", "tipo": "cidade", "lado": 4, "x": 7150.0, "y": 3850.0, "modelo": "nefaris"},
	{"nome": "Kharun", "tipo": "vila", "lado": 4, "x": 6650.0, "y": 4720.0, "modelo": "kharun"},
	{"nome": "Palmeiral", "tipo": "aldeia", "lado": 4, "x": 7550.0, "y": 3050.0, "modelo": "aldeia_4"},
	{"nome": "Shenhai", "tipo": "cidade", "lado": 5, "x": 7150.0, "y": 1450.0, "modelo": "shenhai"},
	{"nome": "Kiyomi", "tipo": "vila", "lado": 5, "x": 6450.0, "y": 640.0, "modelo": "kiyomi"},
	{"nome": "Arrozal", "tipo": "aldeia", "lado": 5, "x": 7600.0, "y": 2050.0, "modelo": "aldeia_5"},
]

## O terreno do mapa, no mesmo formato dos campos de batalha (ver cenarios.gd).
const TERRENO := {
	"colinas": [
		{"x": 5900.0, "y": 2050.0, "rx": 240.0, "ry": 150.0, "rot": 0.0, "h": 0.9},
		{"x": 2500.0, "y": 3420.0, "rx": 220.0, "ry": 140.0, "rot": 0.1, "h": 0.7},
		{"x": 3710.0, "y": 3040.0, "rx": 230.0, "ry": 140.0, "rot": -0.2, "h": 0.8, "nome": "Outeiro da Gralha"},
		{"x": 5820.0, "y": 3120.0, "rx": 220.0, "ry": 130.0, "rot": 0.0, "h": 0.7},
		{"x": 3250.0, "y": 2950.0, "rx": 200.0, "ry": 110.0, "rot": 0.3, "h": 0.6},
		{"x": 6150.0, "y": 3750.0, "rx": 200.0, "ry": 120.0, "rot": 0.0, "h": 0.6},
		{"x": 4700.0, "y": 2350.0, "rx": 180.0, "ry": 100.0, "rot": 0.0, "h": 0.5},
	],
	"florestas": [
		{"x": 2300.0, "y": 2080.0, "rx": 240.0, "ry": 170.0, "rot": 0.1, "nome": "Mata Negra"},
		{"x": 3450.0, "y": 1300.0, "rx": 320.0, "ry": 160.0, "rot": 0.0, "nome": "Floresta de Korvath"},
		{"x": 4050.0, "y": 2250.0, "rx": 230.0, "ry": 130.0, "rot": 0.2},
		{"x": 5330.0, "y": 2100.0, "rx": 250.0, "ry": 140.0, "rot": -0.1, "nome": "Bosque do Corvo"},
		{"x": 6220.0, "y": 1600.0, "rx": 210.0, "ry": 190.0, "rot": 0.0},
		{"x": 2880.0, "y": 2370.0, "rx": 190.0, "ry": 100.0, "rot": 0.2},
		{"x": 2700.0, "y": 3720.0, "rx": 260.0, "ry": 140.0, "rot": 0.0, "nome": "Bosque Velho"},
		{"x": 3650.0, "y": 3760.0, "rx": 240.0, "ry": 120.0, "rot": 0.1},
		{"x": 4650.0, "y": 3150.0, "rx": 240.0, "ry": 140.0, "rot": -0.2, "nome": "Mata do Lobo"},
		{"x": 5500.0, "y": 3680.0, "rx": 220.0, "ry": 130.0, "rot": 0.0},
		{"x": 6250.0, "y": 2880.0, "rx": 190.0, "ry": 220.0, "rot": 0.0},
		{"x": 5050.0, "y": 2850.0, "rx": 170.0, "ry": 100.0, "rot": 0.3},
		{"x": 4750.0, "y": 1280.0, "rx": 180.0, "ry": 110.0, "rot": 0.0},
		{"x": 2160.0, "y": 3000.0, "rx": 190.0, "ry": 240.0, "rot": 0.0},
		{"x": 5820.0, "y": 1340.0, "rx": 200.0, "ry": 120.0, "rot": 0.1},
		{"x": 3080.0, "y": 3330.0, "rx": 140.0, "ry": 90.0, "rot": 0.0},
		{"x": 800.0, "y": 1270.0, "rx": 220.0, "ry": 140.0, "rot": 0.1, "nome": "Mata das Runas"},
		{"x": 2000.0, "y": 1370.0, "rx": 250.0, "ry": 140.0, "rot": 0.1},
		{"x": 2560.0, "y": 560.0, "rx": 190.0, "ry": 110.0, "rot": 0.1},
		{"x": 1330.0, "y": 1830.0, "rx": 230.0, "ry": 130.0, "rot": 0.1},
		{"x": 1700.0, "y": 4180.0, "rx": 190.0, "ry": 120.0, "rot": 0.1},
		{"x": 720.0, "y": 3330.0, "rx": 170.0, "ry": 140.0, "rot": 0.1, "nome": "Ciprestal"},
		{"x": 1480.0, "y": 4780.0, "rx": 210.0, "ry": 100.0, "rot": 0.1},
		{"x": 7260.0, "y": 4790.0, "rx": 170.0, "ry": 90.0, "rot": 0.1, "nome": "Oásis de Sal"},
		{"x": 6900.0, "y": 3260.0, "rx": 150.0, "ry": 80.0, "rot": 0.1},
		{"x": 6760.0, "y": 1920.0, "rx": 230.0, "ry": 140.0, "rot": 0.1, "nome": "Bosque das Mil Flores"},
		{"x": 7730.0, "y": 1700.0, "rx": 140.0, "ry": 110.0, "rot": 0.1},
		{"x": 6950.0, "y": 380.0, "rx": 240.0, "ry": 110.0, "rot": 0.1},
		{"x": 7560.0, "y": 480.0, "rx": 200.0, "ry": 120.0, "rot": 0.1},
		{"x": 3900.0, "y": 4480.0, "rx": 240.0, "ry": 120.0, "rot": 0.1},
		{"x": 5560.0, "y": 4230.0, "rx": 250.0, "ry": 140.0, "rot": 0.1, "nome": "Mata da Coruja"},
		{"x": 5500.0, "y": 4760.0, "rx": 220.0, "ry": 100.0, "rot": 0.1},
	],
	"rio": {
		"largura": 70.0, "nome": "Rio Corvo",
		"pontos": [Vector2(150, 2760), Vector2(620, 2700), Vector2(1100, 2630), Vector2(1500, 2660), Vector2(1880, 2560), Vector2(2400, 2500), Vector2(2800, 2585), Vector2(3180, 2525), Vector2(3500, 2450),
			Vector2(3900, 2500), Vector2(4300, 2590), Vector2(4650, 2545), Vector2(5000, 2450), Vector2(5400, 2480),
			Vector2(5760, 2565), Vector2(6100, 2500), Vector2(6520, 2460), Vector2(6900, 2560), Vector2(7250, 2500), Vector2(7650, 2430), Vector2(8150, 2500)],
		"vaus": [
			{"x": 3180.0, "y": 2525.0, "r": 46.0, "nome": "Ponte Velha", "ponte": true},
			{"x": 4650.0, "y": 2545.0, "r": 64.0, "nome": "Vau do Corvo"},
			{"x": 5760.0, "y": 2565.0, "r": 64.0, "nome": "Vau dos Afogados"},
			{"x": 1100.0, "y": 2630.0, "r": 46.0, "nome": "Ponte das Runas", "ponte": true},
			{"x": 7250.0, "y": 2500.0, "r": 46.0, "nome": "Ponte Dourada", "ponte": true},
		],
	},
	"ecos": [],
}

## Estradas: cada uma é uma linha de pontos. Só servem para andar mais depressa (e para a vista).
const ESTRADAS := [
	[Vector2(4150, 3575), Vector2(4070, 3640), Vector2(3840, 3560), Vector2(3500, 3360), Vector2(3200, 3210), Vector2(2850, 3060)],
	[Vector2(3500, 3360), Vector2(3330, 3030), Vector2(3180, 2720), Vector2(3180, 2525), Vector2(3170, 2200), Vector2(3150, 1760), Vector2(3700, 1560), Vector2(4300, 1450)],
	[Vector2(4150, 3575), Vector2(4250, 3645), Vector2(4425, 3540), Vector2(4450, 3200), Vector2(4430, 2840), Vector2(4650, 2545), Vector2(4800, 2300), Vector2(4900, 2160), Vector2(4620, 1800), Vector2(4300, 1450)],
	[Vector2(4430, 2840), Vector2(4980, 2960), Vector2(5420, 2930), Vector2(5700, 3220), Vector2(5950, 3460)],
	[Vector2(4900, 2160), Vector2(5250, 1920), Vector2(5560, 1760), Vector2(5800, 2000), Vector2(6020, 2260)],
	[Vector2(6020, 2260), Vector2(5820, 2400), Vector2(5760, 2565), Vector2(5630, 2790), Vector2(5570, 2950), Vector2(5420, 2945)],
	[Vector2(3150, 1760), Vector2(2850, 2000), Vector2(2640, 2230)],
	[Vector2(1450, 1200), Vector2(1900, 1190), Vector2(2150, 930), Vector2(2550, 790), Vector2(2950, 665)],
	[Vector2(1450, 1200), Vector2(1420, 1500), Vector2(1250, 2100), Vector2(1100, 2630), Vector2(1130, 3050), Vector2(1010, 3300), Vector2(1020, 3640), Vector2(1300, 3725)],
	[Vector2(1300, 3725), Vector2(1200, 4200), Vector2(1100, 4560), Vector2(900, 4665)],
	[Vector2(1300, 3725), Vector2(1700, 3930), Vector2(2200, 3600), Vector2(2600, 3260), Vector2(2850, 3080)],
	[Vector2(1700, 3930), Vector2(1880, 4200), Vector2(1950, 4520)],
	[Vector2(2950, 665), Vector2(3150, 1000), Vector2(3170, 1400), Vector2(3150, 1760)],
	[Vector2(7150, 1475), Vector2(6720, 1550), Vector2(6300, 1200), Vector2(6270, 850), Vector2(6450, 665)],
	[Vector2(7150, 1475), Vector2(7350, 1750), Vector2(7600, 2070), Vector2(7400, 2300), Vector2(7250, 2500), Vector2(7350, 2800), Vector2(7550, 3070), Vector2(7490, 3500), Vector2(7440, 3880), Vector2(7150, 3875)],
	[Vector2(6720, 1550), Vector2(6300, 1900), Vector2(6020, 2260)],
	[Vector2(7150, 3875), Vector2(6860, 4250), Vector2(6850, 4600), Vector2(6650, 4745)],
	[Vector2(7150, 3875), Vector2(6650, 3960), Vector2(6300, 3620), Vector2(5950, 3460)],
]

## Serras e monumentos: não se atravessam. "m" é a imagem (ver modelos.gd).
const PAISAGEM := [
	{"m": "serra_6", "x": 3690.0, "y": 1960.0, "nome": "Montes de Cinza"},
	{"m": "serra_7", "x": 3930.0, "y": 1850.0},
	{"m": "serra_8", "x": 3490.0, "y": 2080.0},
	{"m": "serra_2", "x": 2520.0, "y": 1560.0, "nome": "Dentes do Norte"},
	{"m": "serra_1", "x": 2760.0, "y": 1430.0},
	{"m": "serra_0", "x": 2270.0, "y": 1700.0},
	{"m": "serra_7", "x": 5130.0, "y": 1480.0, "nome": "Serra do Corvo"},
	{"m": "serra_8", "x": 4960.0, "y": 1620.0},
	{"m": "serra_8", "x": 5320.0, "y": 1590.0},
	{"m": "serra_1", "x": 6230.0, "y": 2030.0},
	{"m": "serra_1", "x": 4930.0, "y": 3560.0, "nome": "Serra da Atalaia"},
	{"m": "serra_3", "x": 5080.0, "y": 3650.0},
	{"m": "serra_3", "x": 2470.0, "y": 3420.0},
	{"m": "serra_4", "x": 760.0, "y": 760.0, "nome": "Espinha do Gigante"},
	{"m": "serra_5", "x": 1010.0, "y": 560.0},
	{"m": "serra_4", "x": 1950.0, "y": 560.0},
	{"m": "serra_5", "x": 2230.0, "y": 450.0},
	{"m": "serra_5", "x": 820.0, "y": 1620.0},
	{"m": "serra_4", "x": 1800.0, "y": 1740.0, "nome": "Montes da Geada"},
	{"m": "serra_5", "x": 480.0, "y": 1080.0},
	{"m": "serra_2", "x": 1800.0, "y": 3010.0, "nome": "Serra da Fronteira"},
	{"m": "serra_0", "x": 2130.0, "y": 3190.0},
	{"m": "serra_1", "x": 1580.0, "y": 3190.0},
	{"m": "serra_2", "x": 4350.0, "y": 4700.0, "nome": "Serra do Sul"},
	{"m": "serra_0", "x": 4680.0, "y": 4780.0},
	{"m": "serra_1", "x": 4080.0, "y": 4830.0},
	{"m": "serra_1", "x": 2700.0, "y": 4730.0},
	{"m": "serra_0", "x": 2950.0, "y": 4800.0},
	{"m": "vulcao", "x": 4980.0, "y": 960.0, "nome": "Monte Brasa"},
	{"m": "picos", "x": 7680.0, "y": 1240.0, "nome": "Pilares do Céu"},
	{"m": "picos", "x": 7700.0, "y": 820.0},
	{"m": "picos", "x": 6790.0, "y": 960.0},
	{"m": "mesas", "x": 6220.0, "y": 4180.0, "nome": "Mesas Vermelhas"},
	{"m": "mesas", "x": 7650.0, "y": 4430.0},
	{"m": "mesas", "x": 6560.0, "y": 3380.0},
	{"m": "mesas", "x": 7790.0, "y": 3620.0},
	{"m": "arvore_mae", "x": 3260.0, "y": 4420.0, "nome": "Árvore-Mãe"},
	{"m": "colosso", "x": 7130.0, "y": 4540.0, "nome": "Colosso Esquecido"},
	{"m": "dragao", "x": 3660.0, "y": 720.0, "nome": "Ossos de Vharn"},
	{"m": "circulo", "x": 5100.0, "y": 4230.0, "nome": "Pedras dos Juramentados"},
	{"m": "farol", "x": 480.0, "y": 4250.0, "nome": "Farol de Mirtos"},
]
## Vales e outras terras com nome, só para a vista.
const LUGARES := [
	{"x": 1560.0, "y": 2150.0, "nome": "Vale da Geada"}, {"x": 4150.0, "y": 2180.0, "nome": "Vale das Cinzas"}, {"x": 3650.0, "y": 4180.0, "nome": "Vale da Mãe"},
	{"x": 6900.0, "y": 2900.0, "nome": "Mar de Dunas"}, {"x": 7300.0, "y": 2250.0, "nome": "Vale do Lótus"}, {"x": 700.0, "y": 3900.0, "nome": "Costa dos Mármores"}, {"x": 120.0, "y": 2300.0, "nome": "Mar de Bruma"},
]
## As regiões: elipses com o seu chão e as suas árvores. 1 neve, 2 cinza, 3 areia, 4 jardim, 5 terra seca. Fora delas, erva.
const REGIOES := [
	{"t": 1, "x": 1500.0, "y": 650.0, "rx": 2150.0, "ry": 1250.0},
	{"t": 2, "x": 4500.0, "y": 1350.0, "rx": 1450.0, "ry": 950.0},
	{"t": 3, "x": 7500.0, "y": 3950.0, "rx": 1500.0, "ry": 1420.0},
	{"t": 4, "x": 7350.0, "y": 1150.0, "rx": 1500.0, "ry": 1330.0},
	{"t": 5, "x": 900.0, "y": 4050.0, "rx": 1350.0, "ry": 1330.0},
]

## O que se vê: até onde cada coisa tua enxerga, em passos.
const VISAO := {"hoste": 430.0, "batedor": 560.0, "cidade": 620.0, "vila": 500.0, "aldeia": 330.0}
const BATEDORES := 2                     ## quantos grupos de batedores tens
const BAT_VEL := 170.0                   ## passos por hora
const NX := 200                          ## o mapa do que já se viu: um quadradinho por cada CEL
const NY := 125

## O que muda com a dificuldade: tamanho das hostes de Korvath, quando sai a grande, de quanto em quanto há reforços.
const DIF_MAPA := [{"homens": 0.78, "grande": 76.0, "reforco": 96.0}, {"homens": 1.0, "grande": 52.0, "reforco": 72.0}, {"homens": 1.14, "grande": 44.0, "reforco": 56.0}]

## Nomes para as tropas novas que o mundo vai criando.
const NOMES_TROPAS := {
	0: {"lanceiros": ["Lanceiros da Torre", "Lanceiros do Vale", "Lanceiros da Ponte", "Lanceiros de Ribamar"],
		"pesada": ["Guarda de Ferro", "Escudos do Rei"], "levas": ["Milícia da Aldeia", "Gente de Vale Fundo"],
		"arqueiros": ["Arqueiros do Bosque", "Arqueiros da Ribeira"], "cavalaria": ["Cavaleiros do Grifo", "Cavaleiros da Aurora"],
		"general": ["O General"]},
	1: {"lanceiros": ["Lanças Negras", "Lanças de Ferrugem", "Lanças do Fojo"], "pesada": ["Punho de Korvath", "Couraças de Cinza"],
		"levas": ["Levas da Charneca", "Levas do Norte", "Levas da Gralha"], "arqueiros": ["Arcos de Cinza", "Arcos do Corvo"],
		"cavalaria": ["Lobos de Korvath", "Corcéis da Noite"], "general": ["Senhor de Korvath", "Capitão de Korvath"]},
}

var hostes: Array[Hoste] = []
var pov: Array[Dictionary] = []          ## as povoações (cópias de POVOACOES, com "saque" em horas)
var terreno: Terreno
var estradas: Array[PackedVector2Array] = []
var hora := 8.0                          ## horas desde o início (começa às 8 da manhã do dia 1)
var eventos: Array[Dictionary] = []      ## o que aconteceu desde a última vez que alguém leu (a interface limpa)
var encontro := {}                       ## {"a": id da tua hoste, "b": id da inimiga, "quem": lado que atacou} ou vazio
var rng := RandomNumberGenerator.new()
var vencidas := 0                        ## hostes de Korvath desfeitas por ti
var derrotas := 0
var dif := 1                             ## dificuldade da campanha
var batedores: Array[Dictionary] = []    ## {"id", "x", "y", "caminho", "fase": "vai" | "fica" | "volta", "espera", "dir"}
var bat_perdidos: Array[float] = []      ## horas que faltam para cada grupo perdido ser substituído
var explorado := PackedByteArray()       ## 255 onde a tua gente já esteve ou já viu
var visivel := PackedByteArray()         ## 255 onde a tua gente está a ver agora
var em_batalha := false                  ## está a meio de uma batalha (só conta em Marechal: sair a meio é recuar)
var _fixa := PackedByteArray()           ## o que as povoações veem sozinhas
var _prox_visao := 0.0
var _prox_bat := 0
var _grelha := AStarGrid2D.new()
var _prox_hoste := 0
var _prox_reforco := 60.0                ## daqui a quantas horas Korvath junta uma hoste nova


## O chão, as povoações e as estradas: iguais em todas as campanhas.
static func _base() -> Mundo:
	var m := Mundo.new()
	m.terreno = Terreno.criar({"terreno": TERRENO})
	for p: Dictionary in POVOACOES:
		var c := p.duplicate()
		c["saque"] = 0.0
		m.pov.append(c)
	for e: Array in ESTRADAS:
		m.estradas.append(PackedVector2Array(e))
	m._fazer_grelha()
	m.explorado.resize(NX * NY)
	m._fixa.resize(NX * NY)
	for p2 in m.pov:
		if int(p2["lado"]) == 0:
			m._pintar_vista(m.explorado, float(p2["x"]), float(p2["y"]), float(VISAO[p2["tipo"]]))
			m._pintar_vista(m._fixa, float(p2["x"]), float(p2["y"]), float(VISAO[p2["tipo"]]))
	return m


static func criar(semente: int, dificuldade: int = 1) -> Mundo:
	var m := _base()
	m.rng.seed = semente
	m.dif = dificuldade
	m._prox_reforco = float(DIF_MAPA[dificuldade]["reforco"])
	# a tua hoste, na Torre de Aldermar
	m.nova_hoste(0, "Hoste de Aldermar", 4150.0, 3615.0,
		[["lanceiros", 0], ["pesada", 0], ["lanceiros", 1], ["lanceiros", 2], ["arqueiros", 0], ["arqueiros", 1], ["cavalaria", 0], ["cavalaria", 1], ["general", 0]])
	# a hoste grande de Korvath, à espera na cidade
	var grande := m.nova_hoste(1, "Hoste de Korvath", 4300.0, 1520.0,
		[["levas", 0], ["lanceiros", 0], ["pesada", 0], ["lanceiros", 1], ["levas", 1], ["arqueiros", 0], ["arqueiros", 1], ["cavalaria", 0], ["cavalaria", 1], ["general", 0]])
	grande.ia_estado = "guarda"
	grande.ia_espera = float(DIF_MAPA[dificuldade]["grande"])
	# dois bandos a saquear as tuas terras
	var bando := m.nova_hoste(1, "Saqueadores da Gralha", 4820.0, 2260.0, [["levas", 2], ["levas", 0], ["arqueiros", 1], ["cavalaria", 1], ["general", 1]])
	bando.ia_estado = "saque"
	var lobos := m.nova_hoste(1, "Lobos do Norte", 5640.0, 1900.0, [["cavalaria", 0], ["levas", 1], ["arqueiros", 0], ["general", 1]])
	lobos.ia_estado = "saque"
	lobos.ia_espera = 10.0
	# as tuas terras já as conheces
	for gx in NX:
		for gy in NY:
			var wy := (gy + 0.5) * CEL
			var wx := (gx + 0.5) * CEL
			if wx > 2150.0 and wx < 6350.0 and wy > 2500.0 and wy > m.terreno.rio_y(wx) + 90.0:
				m.explorado[gy * NX + gx] = 255
	m._ver(0.0)
	return m


# ---------- guardar e carregar ----------

const _GUARDAR := ["hora", "encontro", "vencidas", "derrotas", "dif", "bat_perdidos", "explorado", "em_batalha", "_prox_hoste", "_prox_reforco", "_prox_bat"]


func para_dic() -> Dictionary:
	var d := {"versao": 2, "rng_seed": rng.seed, "rng_state": rng.state, "hostes": [], "pov": [], "batedores": batedores.duplicate(true)}
	for k: String in _GUARDAR:
		d[k] = get(k)
	for h in hostes:
		d["hostes"].append(h.para_dic())
	for p in pov:
		d["pov"].append([float(p["saque"]), float(p.get("cerco", 0.0))])
	return d


## Refaz o mundo a partir do que foi guardado. Devolve null se o ficheiro não servir.
static func de_dic(d: Dictionary) -> Mundo:
	if int(d.get("versao", 0)) != 2 or not d.has_all(["hostes", "pov", "batedores", "rng_seed", "rng_state"]) or (d["pov"] as Array).size() != POVOACOES.size():
		return null
	var m := _base()
	for k: String in _GUARDAR:
		if not d.has(k):
			return null
	m.hora = d["hora"]
	m.encontro = d["encontro"]
	m.vencidas = d["vencidas"]
	m.derrotas = d["derrotas"]
	m.dif = d["dif"]
	m.explorado = d["explorado"]
	m.em_batalha = d["em_batalha"]
	m._prox_hoste = d["_prox_hoste"]
	m._prox_reforco = d["_prox_reforco"]
	m._prox_bat = d["_prox_bat"]
	for x: float in d["bat_perdidos"]:
		m.bat_perdidos.append(x)
	for b: Dictionary in d["batedores"]:
		m.batedores.append(b)
	for h: Dictionary in d["hostes"]:
		m.hostes.append(Hoste.de_dic(h))
	for i in m.pov.size():
		m.pov[i]["saque"] = d["pov"][i][0]
		m.pov[i]["cerco"] = d["pov"][i][1]
	m.rng.seed = d["rng_seed"]
	m.rng.state = d["rng_state"]
	m._ver(0.0)
	return m


# ---------- o que se vê ----------

func _pintar_vista(onde: PackedByteArray, x: float, y: float, raio: float) -> void:
	var r2 := raio * raio
	for gy in range(maxi(0, int((y - raio) / CEL)), mini(NY, int((y + raio) / CEL) + 1)):
		for gx in range(maxi(0, int((x - raio) / CEL)), mini(NX, int((x + raio) / CEL) + 1)):
			var dx := (gx + 0.5) * CEL - x
			var dy := (gy + 0.5) * CEL - y
			if dx * dx + dy * dy < r2:
				onde[gy * NX + gx] = 255


## Até onde uma hoste tua enxerga: mais de cima de um monte, menos dentro da mata.
func visao_da_hoste(h: Hoste) -> float:
	var r: float = VISAO["hoste"]
	if terreno.altura(h.x, h.y) > 0.3:
		r *= 1.35
	elif terreno.na_floresta(h.x, h.y):
		r *= 0.6
	return r


## Alguém teu vê este ponto? "escondido" encurta a vista para metade (gente metida na mata).
func ve(x: float, y: float, escondido: bool = false) -> bool:
	var k := 0.5 if escondido else 1.0
	var p := Vector2(x, y)
	for h in hostes:
		if h.lado == 0 and p.distance_to(Vector2(h.x, h.y)) < visao_da_hoste(h) * k:
			return true
	for b in batedores:
		if p.distance_to(Vector2(b["x"], b["y"])) < float(VISAO["batedor"]) * k:
			return true
	for q in pov:
		if int(q["lado"]) == 0 and p.distance_to(Vector2(q["x"], q["y"])) < float(VISAO[q["tipo"]]) * k:
			return true
	return false


func conhecido(x: float, y: float) -> bool:
	var gx := int(x / CEL)
	var gy := int(y / CEL)
	return gx >= 0 and gy >= 0 and gx < NX and gy < NY and explorado[gy * NX + gx] > 0


func _ver(dt: float) -> void:
	for h in hostes:
		if h.lado == 0:
			continue
		var agora := ve(h.x, h.y, terreno.na_floresta(h.x, h.y))
		if agora:
			if not h.a_vista and hora - h.visto_h > 8.0:
				_ev({"tipo": "avistada", "lado": 1, "texto": Lingua.t("À vista: %s, cerca de %d homens.") % [Lingua.t(h.nome), roundi(h.homens() / 10.0) * 10], "x": h.x, "y": h.y})
			h.visto = Vector2(h.x, h.y)
			h.visto_h = hora
			h.visto_n = roundi(h.homens() / 10.0) * 10
		h.a_vista = agora
	_prox_visao -= dt
	if _prox_visao > 0.0 and dt > 0.0:
		return
	_prox_visao = 0.25
	var v := _fixa.duplicate()
	for h2 in hostes:
		if h2.lado == 0:
			_pintar_vista(v, h2.x, h2.y, visao_da_hoste(h2))
			_pintar_vista(explorado, h2.x, h2.y, visao_da_hoste(h2))
	for b in batedores:
		_pintar_vista(v, b["x"], b["y"], VISAO["batedor"])
		_pintar_vista(explorado, b["x"], b["y"], VISAO["batedor"])
	visivel = v


# ---------- batedores ----------

func batedores_livres() -> int:
	return BATEDORES - batedores.size() - bat_perdidos.size()


## Manda um grupo de batedores espreitar um sítio. Devolve false se não houver grupo livre ou caminho.
func mandar_batedor(para: Vector2) -> bool:
	var eu := jogador()
	if eu == null or batedores_livres() <= 0:
		return false
	var c := caminho(Vector2(eu.x, eu.y), para)
	if c.is_empty():
		return false
	batedores.append({"id": _prox_bat, "x": eu.x, "y": eu.y, "caminho": c, "fase": "vai", "espera": 0.0, "dir": 0.0})
	_prox_bat += 1
	return true


func _andar_batedores(dt: float) -> void:
	var i := bat_perdidos.size() - 1
	while i >= 0:
		bat_perdidos[i] -= dt
		if bat_perdidos[i] <= 0.0:
			bat_perdidos.remove_at(i)
			_ev({"tipo": "batedor", "texto": Lingua.t("Tens outra vez um grupo de batedores pronto.")})
		i -= 1
	var eu := jogador()
	i = batedores.size() - 1
	while i >= 0:
		var b := batedores[i]
		var pos := Vector2(b["x"], b["y"])
		var c: PackedVector2Array = b["caminho"]
		var resta := BAT_VEL * ritmo(pos.x, pos.y) * dt
		while resta > 0.0 and not c.is_empty():
			var d := pos.distance_to(c[0])
			if d > 0.01:
				b["dir"] = (c[0] - pos).angle()
			if d <= resta:
				pos = c[0]
				resta -= d
				c.remove_at(0)
			else:
				pos += (c[0] - pos) / d * resta
				resta = 0.0
		b["x"] = pos.x
		b["y"] = pos.y
		if c.is_empty():
			if b["fase"] == "vai":
				b["fase"] = "fica"
				b["espera"] = 7.0
				_ev({"tipo": "batedor", "texto": Lingua.t("Os batedores chegaram e ficam à espreita.")})
			elif b["fase"] == "fica":
				b["espera"] = float(b["espera"]) - dt
				if float(b["espera"]) <= 0.0:
					b["fase"] = "volta"
			if b["fase"] == "volta" and eu != null:
				if pos.distance_to(Vector2(eu.x, eu.y)) < 60.0:
					batedores.remove_at(i)
					_ev({"tipo": "batedor", "texto": Lingua.t("Os batedores voltaram à hoste.")})
					i -= 1
					continue
				c = caminho(pos, Vector2(eu.x, eu.y))
		b["caminho"] = c
		# quem passa rente a uma hoste inimiga arrisca-se a não voltar
		for h in hostes:
			if h.lado == 1 and Vector2(h.x, h.y).distance_to(pos) < 90.0 and rng.randf() < 0.3 * dt:
				batedores.remove_at(i)
				bat_perdidos.append(40.0)
				_ev({"tipo": "batedor", "lado": 1, "texto": Lingua.t("Um grupo de batedores foi apanhado por %s.") % Lingua.t(h.nome)})
				break
		i -= 1


func chamar_batedores() -> void:
	for b in batedores:
		b["fase"] = "volta"
		b["caminho"] = PackedVector2Array()


## Cria uma hoste. "tropas" é uma lista de [tipo, índice do nome].
func nova_hoste(lado: int, nome: String, x: float, y: float, tropas: Array) -> Hoste:
	var h := Hoste.new()
	h.id = _prox_hoste
	_prox_hoste += 1
	h.lado = lado
	h.nome = nome
	h.x = x
	h.y = y
	h.dir = -PI / 2.0 if lado == 0 else PI / 2.0
	for t: Array in tropas:
		var tipo := String(t[0])
		var nomes: Array = NOMES_TROPAS[lado][tipo]
		var n := Tipos.de(tipo).homens
		if tipo == "general" and lado == 1 and int(t[1]) > 0:
			n = 14              # um capitão com poucos homens, não o próprio senhor
		if lado == 1:
			n = roundi(n * float(DIF_MAPA[dif]["homens"]))
		h.unidades.append({"tipo": tipo, "nome": String(nomes[int(t[1]) % nomes.size()]), "homens": n, "max": n})
	hostes.append(h)
	return h


func hoste(id: int) -> Hoste:
	for h in hostes:
		if h.id == id:
			return h
	return null


func jogador() -> Hoste:
	for h in hostes:
		if h.lado == 0:
			return h
	return null


func dia() -> int:
	return int(hora / 24.0) + 1


func hora_do_dia() -> float:
	return fmod(hora, 24.0)


func _ev(d: Dictionary) -> void:
	d["hora"] = hora
	eventos.append(d)


# ---------- terreno e caminhos ----------

func na_estrada(x: float, y: float, folga: float = 16.0) -> bool:
	var p := Vector2(x, y)
	for e in estradas:
		for i in e.size() - 1:
			var a := e[i]
			var ab := e[i + 1] - a
			var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * k) < folga:
				return true
	return false


## A linha da costa, a poente: a que x acaba o mar em cada altura do mapa (a mesma conta que faz o chao.gdshader).
static func costa(y: float) -> float:
	return 330.0 + 110.0 * sin(y / 520.0) + 60.0 * sin(y / 190.0 + 1.0)


static func no_mar(x: float, y: float) -> bool:
	return x < costa(y)


static func na_serra(x: float, y: float, folga: float = 0.0) -> bool:
	for s: Dictionary in PAISAGEM:
		var r: Vector2 = Modelos.M[s["m"]]["raio"] + Vector2(folga, folga)
		if ((Vector2(x, y) - Vector2(s["x"], s["y"])) / r).length_squared() < 1.0:
			return true
	return false


## Dentro das muralhas de uma cidade (ou vila): anda-se à volta delas. Devolve o índice da povoação, ou -1.
static func na_cidade(x: float, y: float, folga: float = 0.0, aldeias: bool = false) -> int:
	for i in POVOACOES.size():
		var p: Dictionary = POVOACOES[i]
		if p["tipo"] == "aldeia" and not aldeias:
			continue
		var mo: Dictionary = Modelos.M[p["modelo"]]
		if ((Vector2(x, y) - Vector2(p["x"], p["y"]) - (mo["meio"] as Vector2)) / ((mo["raio"] as Vector2) + Vector2(folga, folga))).length_squared() < 1.0:
			return i
	return -1


## Que terra é esta: 0 erva, 1 neve, 2 cinza, 3 areia, 4 jardim, 5 terra seca.
static func regiao(x: float, y: float) -> int:
	var t := 0
	var melhor := 0.0
	for g: Dictionary in REGIOES:
		var d := 1.0 - Vector2((x - float(g["x"])) / float(g["rx"]), (y - float(g["y"])) / float(g["ry"])).length_squared()
		if d > melhor:
			melhor = d
			t = g["t"]
	return t


## Quanto custa andar por aqui (1 = estrada; mais é mais lento). -1 = não se passa.
func custo(x: float, y: float) -> float:
	if x < 30.0 or y < 30.0 or x > LARG - 30.0 or y > ALT - 30.0:
		return -1.0
	var ag := terreno.agua(x, y)
	if ag == 2 or no_mar(x, y) or na_serra(x, y) or na_cidade(x, y) >= 0:
		return -1.0
	if na_estrada(x, y, 24.0):
		return 1.0
	var c := 1.7
	if ag == 1:
		c = 2.6
	if terreno.na_floresta(x, y):
		c = 3.2
	if terreno.altura(x, y) > 0.3:
		c += 0.7
	return c


## Multiplica a velocidade de uma hoste conforme o chão que pisa.
func ritmo(x: float, y: float) -> float:
	if na_estrada(x, y, 20.0):
		return 1.3
	var r := 1.0
	if terreno.agua(x, y) == 1:
		r = 0.55
	elif terreno.na_floresta(x, y):
		r = 0.6
	if terreno.altura(x, y) > 0.3:
		r *= 0.82
	return r


func _fazer_grelha() -> void:
	_grelha.region = Rect2i(0, 0, ceili(LARG / CEL), ceili(ALT / CEL))
	_grelha.cell_size = Vector2(CEL, CEL)
	_grelha.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grelha.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grelha.update()
	for gx in _grelha.region.size.x:
		for gy in _grelha.region.size.y:
			var c := custo((gx + 0.5) * CEL, (gy + 0.5) * CEL)
			var cel := Vector2i(gx, gy)
			if c < 0.0:
				_grelha.set_point_solid(cel, true)
			else:
				_grelha.set_point_weight_scale(cel, c)


func _cel(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / CEL), 0, _grelha.region.size.x - 1), clampi(int(p.y / CEL), 0, _grelha.region.size.y - 1))


## A célula livre mais próxima (para quem clica dentro de água, por exemplo).
func _livre(c: Vector2i) -> Vector2i:
	if not _grelha.is_point_solid(c):
		return c
	for r in range(1, 12):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if _grelha.is_in_boundsv(q) and not _grelha.is_point_solid(q):
					return q
	return c


## O caminho de um ponto a outro, já com o último ponto exato. Vazio se não houver.
func caminho(de: Vector2, para: Vector2) -> PackedVector2Array:
	var a := _livre(_cel(de))
	var b := _livre(_cel(para))
	var ids := _grelha.get_id_path(a, b)
	var out := PackedVector2Array()
	if ids.is_empty():
		return out
	for i in range(1, ids.size()):
		out.append(Vector2((ids[i].x + 0.5) * CEL, (ids[i].y + 0.5) * CEL))
	if b == _cel(para):
		if out.is_empty():
			out.append(para)
		else:
			out[out.size() - 1] = para
	return _alisar(de, out)


## Tira pontos que estão em linha reta, para a hoste não andar aos zigue-zagues.
func _alisar(de: Vector2, pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out := PackedVector2Array()
	var atual := de
	var i := 0
	while i < pts.size():
		var mais_longe := i
		var j := i + 1
		while j < pts.size() and j < i + 8:
			if _reta_livre(atual, pts[j]):
				mais_longe = j
			j += 1
		out.append(pts[mais_longe])
		atual = pts[mais_longe]
		i = mais_longe + 1
	return out


func _reta_livre(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / (CEL * 0.5)) + 1
	var c0 := custo(a.x, a.y)
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var c := custo(p.x, p.y)
		if c < 0.0 or absf(c - c0) > 0.5:
			return false
	return true


func mandar(h: Hoste, para: Vector2) -> void:
	h.caminho = caminho(Vector2(h.x, h.y), para)
	h.alvo_hoste = -1
	h.destino_pov = -1
	if not h.caminho.is_empty():
		h.em_pov = -1


func mandar_perseguir(h: Hoste, alvo: Hoste) -> void:
	h.alvo_hoste = alvo.id
	h.destino_pov = -1
	h.em_pov = -1
	h.caminho = caminho(Vector2(h.x, h.y), Vector2(alvo.x, alvo.y))


func mandar_para_povoacao(h: Hoste, i: int) -> void:
	var p := pov[i]
	mandar(h, Vector2(float(p["x"]), float(p["y"]) + 30.0))
	h.destino_pov = i
	if h.caminho.is_empty() and Vector2(h.x, h.y).distance_to(Vector2(float(p["x"]), float(p["y"]))) < 90.0:
		h.em_pov = i


func povoacao_em(x: float, y: float, raio: float = 70.0) -> int:
	var dentro := na_cidade(x, y, 0.0, true)
	if dentro >= 0:
		return dentro
	for i in pov.size():
		if Vector2(x, y).distance_to(Vector2(float(pov[i]["x"]), float(pov[i]["y"]))) < raio:
			return i
	return -1


func povoacao_mais_perto(x: float, y: float, lado: int = -1, de_refugio: bool = false) -> int:
	var melhor := -1
	var dm := INF
	for i in pov.size():
		var p := pov[i]
		if lado >= 0 and int(p["lado"]) != lado:
			continue
		if de_refugio and p["tipo"] == "aldeia":
			continue
		var d := Vector2(x, y).distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < dm:
			dm = d
			melhor = i
	return melhor


# ---------- o tempo a passar ----------

## Faz passar "dt" horas. Para sozinho quando há um encontro (a interface decide o que fazer).
func passo(dt: float) -> void:
	if not encontro.is_empty():
		return
	hora += dt
	for h in hostes:
		if h.lado == 1:
			_pensar(h, dt)
		_andar(h, dt)
		_descansar(h, dt)
	_saques(dt)
	_reforcos(dt)
	_andar_batedores(dt)
	_ver(dt)
	_procurar_encontros()


func _andar(h: Hoste, dt: float) -> void:
	h.descanso = maxf(0.0, h.descanso - dt)
	if h.alvo_hoste >= 0:
		var alvo := hoste(h.alvo_hoste)
		if alvo == null or not alvo.viva():
			h.alvo_hoste = -1
			h.caminho = PackedVector2Array()
		elif h.lado == 0 and not alvo.a_vista:
			# fugiu-te da vista: segue-se até onde foi vista e depois desiste-se
			if h.caminho.is_empty():
				h.alvo_hoste = -1
				_ev({"tipo": "rasto", "texto": Lingua.t("Perdeste o rasto de %s.") % Lingua.t(alvo.nome)})
		elif h.caminho.is_empty() or h.caminho[h.caminho.size() - 1].distance_to(Vector2(alvo.x, alvo.y)) > 80.0:
			h.caminho = caminho(Vector2(h.x, h.y), Vector2(alvo.x, alvo.y))
	if h.caminho.is_empty():
		h.a_andar = false
		if h.destino_pov >= 0:
			h.em_pov = h.destino_pov
			h.destino_pov = -1
			if h.lado == 0:
				_ev({"tipo": "chegou", "texto": Lingua.t("A hoste chegou a %s.") % Lingua.t(String(pov[h.em_pov]["nome"])), "nome": String(pov[h.em_pov]["nome"])})
		return
	h.a_andar = true
	var resta := h.velocidade() * ritmo(h.x, h.y) * dt
	while resta > 0.0 and not h.caminho.is_empty():
		var alvo_p := h.caminho[0]
		var d := Vector2(h.x, h.y).distance_to(alvo_p)
		if d > 0.01:
			h.dir = atan2(alvo_p.y - h.y, alvo_p.x - h.x)
		if d <= resta:
			h.x = alvo_p.x
			h.y = alvo_p.y
			resta -= d
			h.caminho.remove_at(0)
		else:
			h.x += (alvo_p.x - h.x) / d * resta
			h.y += (alvo_p.y - h.y) / d * resta
			resta = 0.0


## Os feridos voltam às fileiras e, dentro de uma povoação amiga, recrutam-se homens novos.
func _descansar(h: Hoste, dt: float) -> void:
	var em_casa := h.em_pov >= 0 and int(pov[h.em_pov]["lado"]) == h.lado and float(pov[h.em_pov]["saque"]) <= 0.0
	var por_hora := 0.03 if em_casa else 0.003
	if em_casa and pov[h.em_pov]["tipo"] == "cidade":
		por_hora = 0.05
	# nos reinos em paz deixam-te descansar, mas poucos se juntam a ti
	if h.em_pov >= 0 and int(pov[h.em_pov]["lado"]) > 1:
		por_hora = 0.012
	for u in h.unidades:
		var mx := int(u["max"])
		var n := float(u["homens"])
		if n < mx:
			u["homens"] = mini(mx, int(n + maxf(mx * por_hora * dt, 0.0) + (1.0 if rng.randf() < fmod(mx * por_hora * dt, 1.0) else 0.0)))
	if em_casa:
		# uma unidade desfeita volta a erguer-se, devagar, com gente nova
		for u2 in h.unidades:
			if int(u2["homens"]) == 0 and rng.randf() < 0.02 * dt:
				u2["homens"] = 6


## Bandos de Korvath parados junto de uma aldeia tua saqueiam-na.
func _saques(dt: float) -> void:
	for i in pov.size():
		var p := pov[i]
		if float(p["saque"]) > 0.0:
			p["saque"] = maxf(0.0, float(p["saque"]) - dt)
			if float(p["saque"]) <= 0.0:
				_ev({"tipo": "refeita", "texto": Lingua.t("%s voltou a erguer-se.") % Lingua.t(String(p["nome"])), "nome": String(p["nome"])})
			continue
		if p["tipo"] != "aldeia":
			continue
		for h in hostes:
			if h.lado == int(p["lado"]) or int(p["lado"]) > 1 or h.a_andar:
				continue
			if Vector2(h.x, h.y).distance_to(Vector2(float(p["x"]), float(p["y"]))) < 90.0:
				p["cerco"] = float(p.get("cerco", 0.0)) + dt
				if float(p["cerco"]) > 5.0:
					p["saque"] = 96.0
					p["cerco"] = 0.0
					_ev({"tipo": "saque", "lado": int(p["lado"]), "texto": Lingua.t("%s foi saqueada por %s.") % [Lingua.t(String(p["nome"])), Lingua.t(h.nome)], "nome": String(p["nome"]), "quem": h.nome})
				break


func _reforcos(dt: float) -> void:
	_prox_reforco -= dt
	if _prox_reforco > 0.0:
		return
	_prox_reforco = float(DIF_MAPA[dif]["reforco"])
	var n := 0
	for h in hostes:
		if h.lado == 1:
			n += 1
	if n >= 3:
		return
	var casa := pov[7] if rng.randf() < 0.5 else pov[8]
	var h2 := nova_hoste(1, Lingua.t("Bando de %s") % Lingua.t(String(casa["nome"])), float(casa["x"]) + rng.randf_range(-40, 40), float(casa["y"]) + 70.0,
		[["levas", rng.randi()], ["lanceiros", rng.randi()], ["arqueiros", rng.randi()], ["cavalaria", rng.randi()], ["general", 1]])
	h2.ia_estado = "saque"
	_ev({"tipo": "nova", "lado": 1, "texto": Lingua.t("Dizem os mercadores que Korvath anda a juntar gente nova.")})


## Duas hostes inimigas encostadas: param tudo e perguntam ao jogador.
func _procurar_encontros() -> void:
	var eu := jogador()
	if eu == null or not eu.viva():
		return
	for h in hostes:
		if h.lado == eu.lado or not h.viva():
			continue
		if Vector2(h.x, h.y).distance_to(Vector2(eu.x, eu.y)) < ENCONTRO:
			if eu.descanso > 0.0 and h.descanso > 0.0:
				continue
			var quem := 0 if eu.alvo_hoste == h.id else 1
			if h.descanso > 0.0 and quem == 1:
				continue
			encontro = {"a": eu.id, "b": h.id, "quem": quem}
			eu.caminho = PackedVector2Array()
			eu.alvo_hoste = -1
			h.caminho = PackedVector2Array()
			_ev({"tipo": "encontro", "texto": Lingua.t("%s está à vista!") % Lingua.t(h.nome)})
			return


# ---------- o que pensa Korvath ----------

func _pensar(h: Hoste, dt: float) -> void:
	h.ia_espera -= dt
	var eu := jogador()
	var d_eu := INF
	if eu != null and eu.viva():
		d_eu = Vector2(h.x, h.y).distance_to(Vector2(eu.x, eu.y))
	# primeiro: a tua hoste está perto?
	if d_eu < VISTA_IA and h.descanso <= 0.0:
		var razao := h.forca() / maxf(1.0, eu.forca())
		if razao >= 0.85 and h.ia_estado != "caca":
			h.ia_estado = "caca"
			mandar_perseguir(h, eu)
			return
		if razao < 0.6 and h.ia_estado != "fuga":
			h.ia_estado = "fuga"
			var refugio := povoacao_mais_perto(h.x, h.y, 1, true)
			if refugio >= 0:
				mandar_para_povoacao(h, refugio)
			return
	if h.ia_estado == "caca":
		if d_eu > VISTA_IA * 1.6 or eu == null or not eu.viva():
			h.ia_estado = "saque"
			h.alvo_hoste = -1
			h.caminho = PackedVector2Array()
		return
	if h.ia_estado == "fuga" or h.ia_estado == "volta":
		if h.caminho.is_empty():
			# em casa: fica a refazer-se até ter gente que chegue
			if float(h.homens()) > h.homens_max() * 0.8:
				h.ia_estado = "saque"
				h.ia_espera = 4.0
		return
	if h.ia_espera > 0.0:
		return
	if h.ia_estado == "guarda":
		# a hoste grande sai ao fim de uns dias, direita à tua capital
		h.ia_estado = "ataque"
		mandar_para_povoacao(h, 0)
		_ev({"tipo": "ataque", "texto": Lingua.t("Dizem os mercadores que a hoste grande de Korvath saiu da cidade, a caminho da Torre de Aldermar!")})
		return
	if h.ia_estado == "ataque":
		if h.caminho.is_empty():
			h.ia_espera = 12.0
			mandar_para_povoacao(h, rng.randi_range(3, 6))
		return
	# saque: escolhe uma aldeia tua que não esteja já saqueada e vai lá
	if h.caminho.is_empty():
		if h.em_pov >= 0 and int(pov[h.em_pov]["lado"]) != h.lado and float(pov[h.em_pov]["saque"]) <= 0.0:
			return       # está a saquear: deixa-o acabar
		var opcoes: Array[int] = []
		for i in pov.size():
			if int(pov[i]["lado"]) == 0 and pov[i]["tipo"] == "aldeia" and float(pov[i]["saque"]) <= 0.0:
				opcoes.append(i)
		if opcoes.is_empty():
			h.ia_espera = 10.0
			mandar_para_povoacao(h, povoacao_mais_perto(h.x, h.y, 1))
			return
		opcoes.sort_custom(func(a: int, b: int) -> bool:
			return Vector2(h.x, h.y).distance_to(Vector2(float(pov[a]["x"]), float(pov[a]["y"]))) < Vector2(h.x, h.y).distance_to(Vector2(float(pov[b]["x"]), float(pov[b]["y"]))))
		var escolha := opcoes[mini(rng.randi_range(0, 1), opcoes.size() - 1)]
		var p := pov[escolha]
		mandar(h, Vector2(float(p["x"]) + rng.randf_range(-30, 30), float(p["y"]) + 60.0))
		h.destino_pov = escolha
		h.ia_espera = 6.0


# ---------- depois de um encontro ----------

## Recuar: a tua hoste foge para a povoação amiga mais perto e perde alguns homens na retirada.
func recuar(pesado: bool = false) -> void:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	encontro = {}
	if eu == null:
		return
	var perdas := 0
	for u in eu.unidades:
		var tira := int(float(u["homens"]) * (rng.randf_range(0.2, 0.32) if pesado else rng.randf_range(0.04, 0.12)))
		u["homens"] = int(u["homens"]) - tira
		perdas += tira
	eu.descanso = 6.0
	if eles != null:
		eles.descanso = 4.0
		eles.caminho = PackedVector2Array()
		eles.alvo_hoste = -1
		eles.ia_espera = 4.0
	var casa := povoacao_mais_perto(eu.x, eu.y, 0, true)
	if casa >= 0:
		mandar_para_povoacao(eu, casa)
	_ev({"tipo": "recuo", "texto": Lingua.t("Recuaste. Ficaram para trás %d homens.") % perdas})


## Resolve um encontro sem batalha: os capitães decidem. Devolve true se ganhaste.
func resolver_sem_batalha() -> bool:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	var fa := eu.forca() * rng.randf_range(0.8, 1.2)
	var fb := eles.forca() * rng.randf_range(0.8, 1.2)
	var ganhou := fa >= fb
	var razao := minf(fa, fb) / maxf(fa, fb)
	_aplicar_perdas_simples(eu, (0.08 + 0.25 * razao) if ganhou else (0.35 + 0.25 * razao))
	_aplicar_perdas_simples(eles, (0.35 + 0.25 * razao) if ganhou else (0.08 + 0.25 * razao))
	depois_da_batalha(0 if ganhou else 1)
	return ganhou


func _aplicar_perdas_simples(h: Hoste, frac: float) -> void:
	for u in h.unidades:
		var f := frac * rng.randf_range(0.7, 1.3)
		if u["tipo"] == "general":
			f *= 0.5
		u["homens"] = maxi(0, int(round(float(u["homens"]) * (1.0 - clampf(f, 0.0, 0.95)))))


## Depois de a batalha acabar (ou de ser resolvida): quem perdeu foge ou desfaz-se.
## As perdas já foram aplicadas às unidades das hostes.
func depois_da_batalha(vencedor: int) -> void:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	encontro = {}
	if eu == null or eles == null:
		return
	if vencedor == 0:
		vencidas += 1
		eu.vitorias += 1
		eu.descanso = 2.0
		if float(eles.homens()) < eles.homens_max() * 0.3 or rng.randf() < 0.25:
			hostes.erase(eles)
			_ev({"tipo": "desfeita", "texto": Lingua.t("%s foi desfeita. Os que sobraram fugiram para norte.") % Lingua.t(eles.nome)})
		else:
			eles.descanso = 10.0
			eles.ia_estado = "volta"
			var casa := povoacao_mais_perto(eles.x, eles.y, 1, true)
			if casa >= 0:
				mandar_para_povoacao(eles, casa)
			_ev({"tipo": "fuga", "texto": Lingua.t("%s fugiu para %s a lamber as feridas.") % [Lingua.t(eles.nome), Lingua.t(String(pov[casa]["nome"])) if casa >= 0 else Lingua.t("norte")]})
	else:
		derrotas += 1
		eles.vitorias += 1
		eles.descanso = 3.0
		eu.descanso = 10.0
		# o general escapa sempre, com uns poucos
		for u in eu.unidades:
			if u["tipo"] == "general":
				u["homens"] = maxi(int(u["homens"]), 6)
		var casa2 := povoacao_mais_perto(eu.x, eu.y, 0, true)
		if casa2 >= 0:
			mandar_para_povoacao(eu, casa2)
		_ev({"tipo": "derrota", "texto": Lingua.t("A tua hoste foi batida e recua para %s.") % (Lingua.t(String(pov[casa2]["nome"])) if casa2 >= 0 else Lingua.t("sul"))})
