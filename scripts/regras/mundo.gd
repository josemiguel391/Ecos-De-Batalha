class_name Mundo
extends RefCounted
## O mundo da campanha: povoações, reinos, exércitos, caravanas, navios e o que cada um anda a fazer.
## Só regras: quem desenha é scripts/jogo/mapa.gd. O tempo conta-se em horas; as distâncias em passos.

const LARG := Geografia.LARG
const ALT := Geografia.ALT
const CEL := 40.0                        ## tamanho de cada quadrado da grelha dos caminhos
## Quanto se anda por hora, em relação aos números das tropas.
const MARCHA := 18.75             ## quanto se anda por hora: 0,5 / Mapa.RITMO, para a companhia ter sempre o mesmo passo no ecrã
## O dia do mapa é comprido (15 minutos), mas a vida corre como se fosse de seis: tudo o que se conta em horas
## (cercos, saques, feridas, recrutas) avança VIDA vezes mais depressa do que o relógio.
const VIDA := 2.5
const ENCONTRO := 46.0                   ## a esta distância duas hostes inimigas encontram-se
const VISTA_IA := 520.0                  ## até onde uma hoste do computador repara nas outras
const PIRATAS := 8
const BANDIDOS := 9

## Os reinos do mundo. O 0 és tu; os piratas e os salteadores são inimigos de toda a gente.
const REINOS := [
	{"nome": "A tua companhia", "curto": "Tu", "clara": Color("8cbcec"), "escura": Color("1a3a62"), "cor": Color("2f6db3")},
	{"nome": "Domínio de Korvath", "curto": "Korvath", "clara": Color("ee9478"), "escura": Color("5f1d1a"), "cor": Color("b53a30")},
	{"nome": "Confederação de Skjold", "curto": "Skjold", "clara": Color("c4ecf4"), "escura": Color("24505e"), "cor": Color("4f97ab")},
	{"nome": "Liga de Helara", "curto": "Helara", "clara": Color("f2f0ff"), "escura": Color("3f4a80"), "cor": Color("aeb4dc")},
	{"nome": "Dinastia do Rio Dourado", "curto": "Rio Dourado", "clara": Color("ffd766"), "escura": Color("6b4519"), "cor": Color("d69c2c")},
	{"nome": "Corte da Harmonia Eterna", "curto": "Harmonia Eterna", "clara": Color("8fe0b4"), "escura": Color("1c5f4c"), "cor": Color("35a274")},
	{"nome": "Reino de Aldermar", "curto": "Aldermar", "clara": Color("a9b8ff"), "escura": Color("262a6e"), "cor": Color("4a52b8")},
	{"nome": "República de Serenna", "curto": "Serenna", "clara": Color("f6b9d8"), "escura": Color("6a1f4c"), "cor": Color("c2487f")},
	{"nome": "República dos Corsários", "curto": "Corsários", "clara": Color("d8d2c0"), "escura": Color("1b1820"), "cor": Color("4a4450")},
	{"nome": "Salteadores", "curto": "Bandidos", "clara": Color("d9c08c"), "escura": Color("3e3222"), "cor": Color("7a6644")},
]

const POVOACOES := Geografia.POVOACOES
const PAISAGEM := Geografia.PAISAGEM
const PASSOS := Geografia.PASSOS

## Nomes de mares e vales, para o mapa.
const LUGARES := [
	{"nome": "Mar de Bruma", "x": 1080.0, "y": 5520.0}, {"nome": "Mar Estreito", "x": 8400.0, "y": 9480.0}, {"nome": "Golfo do Lobo", "x": 3120.0, "y": 4080.0},
	{"nome": "Baía das Runas", "x": 3240.0, "y": 5940.0}, {"nome": "Lagoa do Rei", "x": 2940.0, "y": 7860.0}, {"nome": "Golfo dos Mármores", "x": 3120.0, "y": 11280.0},
	{"nome": "Mar dos Enforcados", "x": 9240.0, "y": 14340.0}, {"nome": "Mar da Aurora", "x": 18000.0, "y": 8520.0}, {"nome": "Golfo dos Grous", "x": 16920.0, "y": 4680.0},
	{"nome": "Mar do Norte", "x": 9240.0, "y": 1560.0}, {"nome": "Vale do Corvo", "x": 3600.0, "y": 8760.0}, {"nome": "Estepe dos Cavalos", "x": 14640.0, "y": 6360.0},
	{"nome": "Mar de Dunas", "x": 13920.0, "y": 11160.0}, {"nome": "Vale do Lótus", "x": 13800.0, "y": 4200.0}, {"nome": "Terra Queimada", "x": 6840.0, "y": 5400.0},
	{"nome": "Mar do Caminho", "x": 19700.0, "y": 5700.0}, {"nome": "Mar do Fim", "x": 19300.0, "y": 12200.0}, {"nome": "Bosque Lilás", "x": 22700.0, "y": 4300.0}, {"nome": "Cinzas Frias", "x": 23900.0, "y": 7300.0}, {"nome": "Selva Funda", "x": 23700.0, "y": 11300.0}, {"nome": "Mata da Penumbra", "x": 22900.0, "y": 9560.0}, {"nome": "Ilhas de Coral", "x": 20300.0, "y": 8100.0},
]

## As rotas de comércio com nome. As caravanas e os navios andam por elas para lá e para cá.
const ROTAS := [
	{"nome": "Rota do Ferro", "mar": false, "lado": 1, "bem": "ferro", "por": ["Korvath", "Portão de Cinza", "Atalaia de Ribamar", "Torre de Aldermar", "Ponte Velha", "Ribeira", "Figueiral", "Porto Mirtos"]},
	{"nome": "Rota das Peles", "mar": false, "lado": 2, "bem": "peles", "por": ["Ravnfjord", "Isbre", "Skjoldheim", "Skarn", "Norte Velho", "Korvath"]},
	{"nome": "Rota do Vinho", "mar": false, "lado": 3, "bem": "vinho", "por": ["Thalassa", "Vinha Alta", "Helara", "Figueiral", "Ribeira", "Torre de Aldermar"]},
	{"nome": "Rota do Trigo", "mar": false, "lado": 6, "bem": "trigo", "por": ["Guarda do Vale", "Pedra Alta", "Ribeira", "Ponte Velha", "Torre de Aldermar", "Portão de Cinza"]},
	{"nome": "Rota da Seda", "mar": false, "lado": 5, "bem": "seda", "por": ["Shenhai", "Lótus", "Três Poços", "Porto Fiorino"]},
	{"nome": "Rota das Especiarias", "mar": false, "lado": 4, "bem": "especiarias", "por": ["Nefaris", "Medjara", "Três Poços", "Porto Fiorino"]},
	{"nome": "Rota do Sal", "mar": false, "lado": 4, "bem": "sal", "por": ["Sal-Amun", "Nefaris", "Palmeiral", "Tamareira", "Porto Lanterna"]},
	{"nome": "Travessia do Mar Estreito", "mar": true, "lado": 7, "bem": "seda", "por": ["Atalaia de Ribamar", "Serenna", "Basilópolis"]},
	{"nome": "Rota do Norte", "mar": true, "lado": 2, "bem": "peles", "por": ["Ravnfjord", "Nordvik", "Cinzal", "Pescara", "Serenna"]},
	{"nome": "Rota dos Mármores", "mar": true, "lado": 3, "bem": "vinho", "por": ["Thalassa", "Costa Branca", "Porto Mirtos", "Serenna", "Cinzal"]},
	{"nome": "Rota das Dunas", "mar": true, "lado": 7, "bem": "especiarias", "por": ["Serenna", "Porto Lanterna", "Tamareira", "Areal", "Duna Alta"]},
	{"nome": "Rota do Oriente", "mar": true, "lado": 5, "bem": "seda", "por": ["Tsurugi", "Pescara", "Serenna", "Porto Lanterna"]},
	{"nome": "Rota da Outra Margem", "mar": true, "lado": 5, "bem": "seda", "por": ["Tsurugi", "Porto dos Grous", "Nova Serenna", "Porto do Meio"]},
	{"nome": "Rota da Prata", "mar": true, "lado": 7, "bem": "especiarias", "por": ["Porto do Meio", "Porto Serpente", "Areias de Prata", "Ilhéu do Farol", "Duna Alta"]},
]

const VISAO := {"hoste": 430.0, "batedor": 560.0, "cidade": 620.0, "vila": 500.0, "aldeia": 330.0}
const BATEDORES := 2                     ## quantos grupos de batedores tens
const BAT_VEL := 270.0                   ## passos por hora
const NX := TerrenoMundo.NX              ## o mapa do que já se viu: um quadradinho por cada CEL
const NY := TerrenoMundo.NY

## O que muda com a dificuldade: tamanho dos bandos, ouro com que começas e quanto pagam os trabalhos.
const DIF_MAPA := [{"homens": 0.78, "ouro": 700, "paga": 1.3}, {"homens": 1.0, "ouro": 450, "paga": 1.0}, {"homens": 1.16, "ouro": 300, "paga": 0.85}]

const NOMES_TROPAS := {
	0: {"general": ["Tu e os companheiros"]},
	1: {"lanceiros": ["Lanças Negras", "Lanças de Ferrugem", "Lanças do Fojo"], "pesada": ["Punho de Korvath", "Couraças de Cinza"], "levas": ["Levas da Charneca", "Levas do Norte", "Levas da Gralha"], "arqueiros": ["Arcos de Cinza", "Arcos do Corvo"], "cavalaria": ["Lobos de Korvath", "Corcéis da Noite"], "general": ["Senhor de Korvath", "Capitão de Korvath"]},
	2: {"machados": ["Machados de Skjold", "Filhos da Geada", "Ursos de Ravnfjord"], "pesada": ["Parede de Carvalho"], "levas": ["Pescadores do Fiorde"], "arqueiros": ["Arcos de Teixo"], "general": ["Jarl e os seus"]},
	3: {"falange": ["Falange de Helara", "Escudos de Bronze", "Falange de Mirtos"], "pesada": ["Guarda da Deusa"], "levas": ["Pastores do Espinhaço"], "arqueiros": ["Arqueiros da Costa"], "general": ["Estratego e a sua guarda"]},
	4: {"carros": ["Carros do Sol", "Carros do Escaravelho"], "lanceiros": ["Lanças do Rio", "Guardas do Templo"], "levas": ["Gente dos Canais"], "arqueiros": ["Arcos de Nefaris", "Arcos das Dunas"], "general": ["O Filho do Rio"]},
	5: {"retentores": ["Retentores do Grou", "Lâminas de Shenhai", "Casa do Lótus"], "arqcav": ["Cavaleiros do Vento"], "levas": ["Gente dos Arrozais"], "arqueiros": ["Arcos de Bambu"], "general": ["Senhor da Guerra"]},
	6: {"lanceiros": ["Lanceiros da Torre", "Lanceiros do Vale", "Lanceiros da Ponte", "Lanceiros de Ribamar"], "pesada": ["Guarda de Ferro", "Escudos do Rei"], "levas": ["Milícia da Aldeia", "Gente de Vale Fundo"], "arqueiros": ["Arqueiros do Bosque", "Arqueiros da Ribeira"], "cavalaria": ["Cavaleiros do Grifo", "Cavaleiros da Aurora"], "general": ["Marechal de Aldermar"]},
	7: {"besteiros": ["Besteiros de Serenna", "Besteiros do Doge"], "lanceiros": ["Lanças da Lagoa"], "pesada": ["Guarda do Doge"], "levas": ["Estivadores do Cais"], "general": ["O Condottiero"]},
	8: {"corsarios": ["Irmãos da Costa", "Cães do Mar", "Afogados"], "besteiros": ["Atiradores do Mastro"], "levas": ["Ratos do Porão"], "general": ["Capitão e o seu papagaio"]},
	9: {"levas": ["Salteadores", "Desertores", "Gente sem terra"], "arqueiros": ["Caçadores furtivos"], "lanceiros": ["Lanças quebradas"], "general": ["O chefe do bando"]},
}

const NOMES_BANDO := ["Bando da Gralha", "Lobos do Caminho", "Os Sem-Rei", "Bando do Zarolho", "Mãos Negras", "Raposas do Passo", "Os Enforcados", "Bando da Lama", "Corvos da Ponte", "Bando do Coxo", "Os Esfomeados", "Lâminas da Bruma"]
const NOMES_FROTA := ["A Viúva Alegre", "O Dente do Tubarão", "A Maré Negra", "O Beijo da Sereia", "O Rei dos Ratos", "A Mão do Morto"]

var hostes: Array[Hoste] = []
var pov: Array[Dictionary] = []          ## as povoações (cópias de POVOACOES, com o que nelas muda)
var terreno: TerrenoMundo
var hora := 8.0                          ## horas desde o início (começa às 8 da manhã do dia 1)
var eventos: Array[Dictionary] = []      ## o que aconteceu desde a última vez que alguém leu (a interface limpa)
var encontro := {}                       ## {"a": id da tua hoste, "b": id da inimiga, "quem": lado que atacou, "mar": bool} ou vazio
var rng := RandomNumberGenerator.new()
var vencidas := 0
var derrotas := 0
var dif := 1                             ## dificuldade da campanha
var semente := 0
var jurado := 0                          ## o reino que serves, ou 0
var relacao: Array[float] = []           ## o que cada reino pensa de ti, de -100 a 100
var guerras: Array[int] = []             ## pares de reinos em guerra: a * 16 + b, com a < b
var trabalho := {}                       ## o trabalho que aceitaste (ver comercio.gd), ou vazio
var feitos_por_reino := 0                ## vitórias ao serviço do reino que serves
var feudos: Array[int] = []              ## aldeias que te deram
var batedores: Array[Dictionary] = []    ## {"id", "x", "y", "caminho", "fase": "vai" | "fica" | "volta", "espera", "dir"}
var bat_perdidos: Array[float] = []      ## horas que faltam para cada grupo perdido ser substituído
var explorado := PackedByteArray()       ## 255 onde a tua gente já esteve ou já viu
var visivel := PackedByteArray()         ## 255 onde a tua gente está a ver agora
var bencaos := {}                        ## bênção -> hora a que acaba (ver cidades.gd)
var visitas := {}                        ## monumentos e ruínas onde já paraste -> a que hora
var feitorias := {}                      ## zona de comércio -> nível da tua feitoria
var aliados: Array[int] = []
var cerco := {}                          ## o cerco que tens montado, ou vazio
var guarnicao := {}                      ## a guarnição que está agora em campo, ou vazio
var sabidos: Array[String] = []          ## o que já se aprendeu (ver saber.gd)
var pontos := {}
var estudo := {}                         ## árvore -> o que se está a estudar
var governo := ""
var livro: Array[String] = []            ## leis assinadas (ver vida.gd)
var prox_lei := 0.0
var herois := {}                         ## os companheiros (ver herois.gd)
var eleicao := {}
var corso := {}
var vulcao := {}
var sismo := {}
var familia := {}                        ## par, filhos, herdeiro e feridas (ver dinastia.gd)
var pessoa := {}                         ## quem és e em que ponto vai a tua vida (ver vidas.gd); vazio na campanha livre
var antes: Array[Dictionary] = []        ## os que já mandaram na companhia
var gloria := {}                         ## como vai a campanha: mandatos, vitória, guia (ver vitoria.gd e guia.gd)
var espia := {}                          ## o ofício em que a Xica anda, ou vazio (ver espias.gd)
var espiado := {}                        ## cidade -> até que hora tem a porta comprada
var dragao := {}                         ## ver dragao.gd
var defesa := {}                         ## a hoste que junta a guarnição e a companhia quando defendes uma muralha
var vaga := {}                           ## a vaga de frio
var cartas: Array[Dictionary] = []       ## por responder (ver cartas.gd)
var promessas: Array[Dictionary] = []    ## a palavra que deste
var cronica: Array[Dictionary] = []      ## o livro que se escreve sozinho (ver cronica.gd)
var passagem := {}                       ## a viagem que pagaste num porto: {para, mar}
var beira: Array[Dictionary] = []        ## gente à beira da estrada (ver estrada.gd)
var entre := {}                          ## o que os reinos pensam uns dos outros (ver relacoes.gd)
var vets: Array[Dictionary] = []         ## os soldados que ganharam nome (ver veteranos.gd)
var campas: Array[Dictionary] = []       ## onde ficaram enterrados
var cena := {}                           ## a conversa que está a decorrer, ou vazio: enquanto dura, o tempo para
var rival := {}                          ## ver rival.gd
var zonas: Array[Dictionary] = []        ## contas das zonas de comércio (refazem-se todos os dias)
var em_batalha := false                  ## está a meio de uma batalha (só conta em Marechal: sair a meio é recuar)
var _fixa := PackedByteArray()           ## o que as povoações veem sozinhas
var _prox_visao := 0.0
var _prox_bat := 0
var _prox_hoste := 0
var _relogio := 0.0
var _tique := 0
var _dia := 1
var _andava := false
var _ef_vista := 0.0                     ## guardados aqui porque se usam muitas vezes por segundo
var _ef_marcha := 0.0
var _ef_mar := 0.0
var _ef_recruta := 0.0
var _minhas: Array[int] = []             ## as terras tuas, contadas uma vez por passo

# as três grelhas: a pé, de barco, e as duas juntas (para quem tem navios); são iguais em todas as campanhas
static var _terra_g: AStarGrid2D
static var _mar_g: AStarGrid2D
static var _ambos_g: AStarGrid2D


static var _canal := Vector2.ZERO
static var _canal_cel: Array[Vector2i] = []
static var _corrente := false


## No canal que liga os dois mares, entre as duas correntes.
static func no_canal(x: float, y: float) -> bool:
	return absf(y - _canal.y - 430.0) < 600.0 and absf(x - (_canal.x - (y - _canal.y) * 0.19)) < 150.0


## A corrente do canal sobe para quem está em guerra com o dono dele.
func _por_corrente(sim: bool) -> void:
	if sim == _corrente:
		return
	_corrente = sim
	for c in _canal_cel:
		_mar_g.set_point_solid(c, sim)
		if TerrenoMundo.custo((c.x + 0.5) * CEL, (c.y + 0.5) * CEL) <= 0.0:
			_ambos_g.set_point_solid(c, sim)


static func _fazer_grelhas() -> void:
	if _terra_g != null:
		return
	TerrenoMundo._ler()
	var gs: Array[AStarGrid2D] = []
	for _k in 3:
		var g := AStarGrid2D.new()
		g.region = Rect2i(0, 0, NX, NY)
		g.cell_size = Vector2(CEL, CEL)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.update()
		gs.append(g)
	var d := TerrenoMundo._g
	var i := 0
	for gy in NY:
		for gx in NX:
			var cel := Vector2i(gx, gy)
			var cu := d[i]
			var mk := d[i + 2]
			i += 3
			if cu > 0:
				gs[0].set_point_weight_scale(cel, cu / 20.0)
				gs[2].set_point_weight_scale(cel, cu / 20.0)
			else:
				gs[0].set_point_solid(cel, true)
				if mk & (TerrenoMundo.MAR | TerrenoMundo.PRAIA) == 0:
					gs[2].set_point_solid(cel, true)
				elif mk & TerrenoMundo.PRAIA:
					gs[2].set_point_weight_scale(cel, 5.0)
			if mk & TerrenoMundo.MAR == 0:
				gs[1].set_point_solid(cel, true)
	for c2: Dictionary in PASSOS:
		if c2["tipo"] == "canal":
			_canal = Vector2(c2["x"], c2["y"])
	for gy2 in range(int(_canal.y / CEL) - 40, int(_canal.y / CEL) + 60):
		for gx2 in range(int(_canal.x / CEL) - 30, int(_canal.x / CEL) + 30):
			if no_canal((gx2 + 0.5) * CEL, (gy2 + 0.5) * CEL) and not gs[1].is_point_solid(Vector2i(gx2, gy2)):
				_canal_cel.append(Vector2i(gx2, gy2))
	_terra_g = gs[0]
	_mar_g = gs[1]
	_ambos_g = gs[2]


## O chão e as povoações: iguais em todas as campanhas.
static func _base() -> Mundo:
	_fazer_grelhas()
	var m := Mundo.new()
	m.terreno = TerrenoMundo.new()
	for p: Dictionary in POVOACOES:
		var c := p.duplicate()
		c["saque"] = 0.0
		c["terra"] = p["lado"]           # de que povo é a gente, mande quem mandar
		c["guarda"] = {"cidade": 420.0, "vila": 170.0, "aldeia": 0.0}[p["tipo"]]
		c["mocos"] = {"cidade": 70.0, "vila": 40.0, "aldeia": 22.0}[p["tipo"]]
		c["mexido"] = {}
		c["cerco"] = 0.0
		c["tam"] = 100.0                 # 100 é a cidade como nasce; mais, cresce para fora das muralhas
		c["obra"] = {}
		c["leis"] = []
		c["vida"] = {}
		c["marav"] = 0
		c["obra_m"] = 0.0
		c["folga"] = 0.0
		c["distritos"] = Cidades.iniciais(m.pov.size(), c)
		m.pov.append(c)
	m.explorado.resize(NX * NY)
	m._fixa.resize(NX * NY)
	m.visivel.resize(NX * NY)
	return m


static func criar(sem: int, dificuldade: int = 1, quem: Dictionary = {}) -> Mundo:
	var m := _base()
	m.semente = sem
	m.rng.seed = sem
	m.dif = dificuldade
	for _k in REINOS.size():
		m.relacao.append(0.0)
	m.guerras = [1 * 16 + 6, 4 * 16 + 5]
	# tu, dez companheiros e uma bolsa pequena, à porta de uma aldeia de Aldermar
	var casa: Dictionary = m.pov[m.pov_de("Vale Fundo")]
	var eu := m.nova_hoste(0, "A tua companhia", float(casa["x"]) + 60.0, float(casa["y"]) + 95.0, [["general", 0, 11]])
	eu.classe = "bando"
	Contas.hoje = {}
	eu.ouro = int(DIF_MAPA[dificuldade]["ouro"])
	Contas.hoje = {}
	m._pintar_vista(m.explorado, eu.x, eu.y, 1300.0)
	m.gloria["ini"] = [eu.x, eu.y]
	for r in range(1, 8):
		for _k in 2:
			m._novo_senhor(r)
	for i in ROTAS.size():
		for _k in 2 if i < 9 else 1:
			m._novo_mercador(i)
	for _k in 21:
		m._novo_bando()
	for _k in 8:
		m._nova_frota()
	m._ver(0.0)
	Cidades.contas_do_comercio(m)
	m.herois = Herois.novos()
	m.pontos = {"tec": 0.0, "cul": 0.0, "gov": 0.0}
	Politica.nova(m)
	Desastres.comecar(m)
	m.familia = Dinastia.nova()
	m.dragao = Dragao.novo(m)
	m.rival = Rival.novo(m)
	Relacoes.iniciar(m)
	m._ev({"tipo": "inicio", "texto": Lingua.t("Dez companheiros, uma bolsa e um mundo inteiro. Tudo começa em Vale Fundo.")})
	Cronica.nota(m, "partida", "A partida", "Saímos ao nascer do dia: dez companheiros, uma bolsa pequena e uma ideia grande. O Gil já ia a escrever isto.")
	if not quem.is_empty():
		Vidas.comecar(m, quem)
	Contas.ligar(m)
	return m


# ---------- guardar e carregar ----------

const _GUARDAR := ["hora", "encontro", "vencidas", "derrotas", "dif", "semente", "jurado", "relacao", "guerras", "trabalho", "feitos_por_reino", "feudos",
	"explorado", "em_batalha", "bat_perdidos", "sabidos", "pontos", "estudo", "governo", "livro", "prox_lei", "herois", "eleicao", "corso", "vulcao", "sismo", "vaga", "cartas", "promessas", "cronica", "passagem", "beira", "cena", "vets", "campas", "entre", "rival", "familia", "pessoa", "antes", "gloria", "espia", "espiado", "dragao", "defesa", "bencaos", "visitas", "feitorias", "aliados", "cerco", "guarnicao", "_prox_hoste", "_prox_bat", "_relogio", "_tique", "_dia"]
const _POV := ["saque", "lado", "guarda", "mocos", "mexido", "cerco", "tam", "obra", "leis", "folga", "distritos", "vida", "marav", "obra_m"]


func para_dic() -> Dictionary:
	var d := {"versao": 11, "hostes": [], "pov": [], "rng": [rng.seed, rng.state], "batedores": batedores.duplicate(true)}
	for k: String in _GUARDAR:
		d[k] = get(k)
	for h in hostes:
		d["hostes"].append(h.para_dic())
	for p in pov:
		var q := {}
		for k2: String in _POV:
			q[k2] = p[k2]
		d["pov"].append(q)
	return d


## Refaz o mundo a partir do que foi guardado. Devolve null se o ficheiro não servir.
static func de_dic(d: Dictionary) -> Mundo:
	if int(d.get("versao", 0)) not in [5, 6, 7, 8, 9, 10, 11] or not d.has_all(["hostes", "pov", "rng", "batedores"]) or (d["pov"] as Array).size() > POVOACOES.size():
		return null
	if int(d["versao"]) == 11 and not d.has_all(_GUARDAR):
		return null
	var m := _base()
	for k: String in _GUARDAR:
		if not d.has(k):
			continue                 # campanha de uma versão mais antiga: o que é novo começa do princípio
		if m.get(k) is Array:
			(m.get(k) as Array).assign(d[k])
		else:
			m.set(k, d[k])
	for b: Dictionary in d["batedores"]:
		m.batedores.append(b)
	Contas.hoje = {}
	for h: Dictionary in d["hostes"]:
		m.hostes.append(Hoste.de_dic(h))
	# campanhas de antes da Outra Margem: o que já lá estava volta como estava, e a terra nova nasce por descobrir
	for i in (d["pov"] as Array).size():
		for k2: String in _POV:
			m.pov[i][k2] = d["pov"][i][k2]
	if m.explorado.size() != NX * NY:
		var velho := m.explorado
		var nx0 := velho.size() / NY
		m.explorado = PackedByteArray()
		m.explorado.resize(NX * NY)
		for y in NY:
			for x in mini(nx0, NX):
				m.explorado[y * NX + x] = velho[y * nx0 + x]
	for f in Cidades.minhas(m):
		m._fixar(f)
	Cidades.contas_do_comercio(m)
	m.rng.seed = d["rng"][0]
	m.rng.state = d["rng"][1]
	if m.familia.is_empty():
		m.familia = Dinastia.nova()
	if m.dragao.is_empty():
		m.dragao = Dragao.novo(m)
	if m.rival.is_empty():
		m.rival = Rival.novo(m)
		m.rival["prox"] = m.hora + 24.0 * 1.5
	if m.entre.is_empty():
		Relacoes.iniciar(m)
	m._ver(0.0)
	Contas.ligar(m)
	return m


# ---------- quem é amigo de quem ----------

func em_guerra(a: int, b: int) -> bool:
	if a == b:
		return false
	if a == BANDIDOS or b == BANDIDOS or a == PIRATAS or b == PIRATAS:
		return not (a >= PIRATAS and b >= PIRATAS)
	if a == 0 or b == 0:
		var o := maxi(a, b)
		if o == 0:
			return false
		return relacao[o] < -30.0 or (jurado > 0 and o != jurado and em_guerra(jurado, o))
	return guerras.has(mini(a, b) * 16 + maxi(a, b))


func mudar_relacao(r: int, q: float) -> void:
	if r > 0 and r < BANDIDOS:
		relacao[r] = clampf(relacao[r] + q, -100.0, 100.0)


## Juras serviço a um reino: as guerras dele passam a ser tuas e ele paga-te todos os dias.
func jurar(r: int) -> void:
	jurado = r
	feitos_por_reino = 0
	mudar_relacao(r, 5.0)
	_ev({"tipo": "jura", "texto": Lingua.t("Agora serves: %s. As guerras dele são tuas.") % Lingua.t(String(REINOS[r]["nome"]))})


func largar() -> void:
	mudar_relacao(jurado, -15.0)
	_ev({"tipo": "jura", "texto": Lingua.t("Deixaste de servir: %s.") % Lingua.t(String(REINOS[jurado]["nome"]))})
	jurado = 0
	for f in feudos:
		pov[f].erase("teu")
	feudos.clear()
	_fixa.fill(0)
	for i in Cidades.minhas(self):
		_fixar(i)


## Atalho para traduzir (usado por cidades.gd).
func L(txt: Variant) -> String:
	return Lingua.t(String(txt))


func pov_de(nome: String) -> int:
	for i in pov.size():
		if pov[i]["nome"] == nome:
			return i
	return -1


func massa_da_pov(i: int) -> int:
	var p := porta(i)
	return TerrenoMundo.massa(p.x, p.y)


## À porta de uma povoação, por terra.
func porta(i: int) -> Vector2:
	var p := pov[i]
	return Vector2(float(p["x"]), float(p["y"]) + 45.0)


func nomes_de(r: int, tipo: String) -> Array:
	return (NOMES_TROPAS.get(r, {}) as Dictionary).get(tipo, [Tipos.de(tipo).nome])


# ---------- gente nova no mundo ----------

## Cria uma hoste. "tropas" é uma lista de [tipo, índice do nome, homens (se não for a unidade cheia)].
func nova_hoste(lado: int, nome: String, x: float, y: float, tropas: Array) -> Hoste:
	var h := Hoste.new()
	h.id = _prox_hoste
	_prox_hoste += 1
	h.lado = lado
	h.nome = nome
	h.x = x
	h.y = y
	h.dir = PI / 2.0
	for t: Array in tropas:
		var tipo := String(t[0])
		var nomes := nomes_de(lado, tipo)
		var n := int(t[2]) if t.size() > 2 else Tipos.de(tipo).homens
		if lado != 0:
			n = maxi(1, roundi(n * float(DIF_MAPA[dif]["homens"])))
		h.unidades.append({"tipo": tipo, "nome": String(nomes[int(t[1]) % nomes.size()]), "homens": n, "max": n})
	hostes.append(h)
	return h


func _sitios(r: int, tipos: Array) -> Array[int]:
	var out: Array[int] = []
	for i in pov.size():
		if int(pov[i]["lado"]) == r and pov[i]["tipo"] in tipos:
			out.append(i)
	return out


func _novo_senhor(r: int) -> Hoste:
	var ss := _sitios(r, ["cidade", "vila"])
	if ss.is_empty():
		return null
	var i := ss[rng.randi() % ss.size()]
	var q := porta(i)
	var tr: Array = Comercio.TROPAS[r]
	var lista := [["general", 0, 18]]
	for _k in rng.randi_range(4, 6):
		var nivel := 2 if rng.randf() < 0.35 else (1 if rng.randf() < 0.8 else 0)
		var op: Array = tr[nivel]
		var tp := String(op[rng.randi() % op.size()])
		lista.append([tp, rng.randi() % 4, roundi(Tipos.de(tp).homens * rng.randf_range(0.6, 0.95))])
	var nome := String(["Hoste de %s", "Guarda de %s"][rng.randi() % 2])
	var h := nova_hoste(r, "", q.x + rng.randf_range(-30, 30), q.y + rng.randf_range(0, 20), lista)
	h.nome = Lingua.t(nome) % Lingua.t(String(pov[i]["nome"]))
	# alguns senhores trazem o bicho da terra, outros trazem magos
	if dia() > 3 and Colossos.DE.has(r) and rng.randf() < 0.22:
		h.unidades.append(Colossos.spec("canhao" if r == 7 else "magos"))
	h.ia_estado = "ronda"
	h.ia_espera = rng.randf_range(2.0, 30.0)
	h.ouro = rng.randi_range(80, 220)
	return h


func _novo_mercador(ri: int) -> void:
	var ro: Dictionary = ROTAS[ri]
	var por: Array = ro["por"]
	var k := rng.randi() % por.size()
	var i := pov_de(por[k])
	var mar: bool = ro["mar"]
	var q: Vector2 = pov[i]["cais"] if mar else porta(i)
	var lado := int(ro["lado"])
	var h: Hoste
	if mar:
		h = nova_hoste(lado, "Navios da República" if lado == 7 else "Navios mercantes", q.x, q.y, [["besteiros" if lado == 7 else "arqueiros", 0, rng.randi_range(14, 26)], ["levas", 0, rng.randi_range(12, 24)]])
		h.classe = "mercante"
		h.no_mar = true
		h.navios = [Navios.novo("nau" if lado == 7 else "barca", rng), Navios.novo("barca", rng)]
	else:
		h = nova_hoste(lado, "Caravana", q.x, q.y, [["lanceiros", 0, rng.randi_range(10, 22)], ["levas", 0, rng.randi_range(8, 20)]])
		h.classe = "caravana"
	h.rota = ri
	h.passo_rota = k
	h.carga = {ro["bem"]: rng.randi_range(12, 26) * (2 if mar else 1)}
	h.ouro = rng.randi_range(60, 180)
	h.ia_espera = rng.randf_range(0.0, 12.0)


## Um bando novo de salteadores, à espreita num sítio apertado: um passo de montanha ou uma ponte.
func _novo_bando() -> void:
	var c := Vector2.ZERO
	for _k in 30:
		var ps: Dictionary = PASSOS[rng.randi() % PASSOS.size()]
		if ps["tipo"] == "estreito":
			continue
		var q := Vector2(ps["x"], ps["y"]) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 700)
		if TerrenoMundo.custo(q.x, q.y) > 0.0 and povoacao_em(q.x, q.y, 260.0) < 0:
			c = q
			break
	if c == Vector2.ZERO:
		return
	# no princípio são poucos; com os dias, a fama das estradas traz mais
	var aperta := clampf(dia() / 30.0, 0.0, 1.0)
	var n := roundi(rng.randi_range(9, 24) * lerpf(0.75, 1.5, aperta))
	if rng.randf() < lerpf(0.15, 0.5, aperta):
		n += rng.randi_range(12, 34)
	var lista := [["levas", rng.randi() % 3, n]]
	if n > 16:
		lista.append(["arqueiros", 0, roundi(n * 0.4)])
	if n > 30:
		lista.append(["lanceiros", 0, roundi(n * 0.5)])
	var h := nova_hoste(BANDIDOS, NOMES_BANDO[rng.randi() % NOMES_BANDO.size()], c.x, c.y, lista)
	h.classe = "salteadores"
	h.casa = c
	h.ia_estado = "espreita"
	h.ouro = rng.randi_range(20, 70) + n * 2


func _nova_frota() -> void:
	var es: Array = PASSOS.filter(func(p: Dictionary) -> bool: return p["tipo"] == "estreito")
	var ps: Dictionary = es[rng.randi() % es.size()]
	var s := _sitios(PIRATAS, ["cidade", "vila", "aldeia"])
	var ini := Vector2(ps["x"], ps["y"])
	if not s.is_empty():
		ini = pov[s[rng.randi() % s.size()]].get("cais", ini)
	var nn := rng.randi_range(1, 3)
	var h := nova_hoste(PIRATAS, NOMES_FROTA[rng.randi() % NOMES_FROTA.size()], ini.x, ini.y, [["corsarios", rng.randi() % 3, 22 * nn], ["besteiros", 0, 7 * nn]])
	h.classe = "frota"
	h.no_mar = true
	h.casa = Vector2(ps["x"], ps["y"])
	h.ia_estado = "espreita"
	h.ouro = 60 * nn + rng.randi_range(0, 80)
	for k in nn:
		h.navios.append(Navios.novo("gale" if k == 0 and nn > 1 else "barca", rng, Navios.NOMES_PIRATAS))


# ---------- o que se vê ----------

func _fixar(i: int) -> void:
	pov[i]["teu"] = true
	_pintar_vista(_fixa, float(pov[i]["x"]), float(pov[i]["y"]), float(VISAO[pov[i]["tipo"]]))


func _pintar_vista(onde: PackedByteArray, x: float, y: float, raio: float) -> void:
	var r2 := raio * raio
	for gy in range(maxi(0, int((y - raio) / CEL)), mini(NY, int((y + raio) / CEL) + 1)):
		for gx in range(maxi(0, int((x - raio) / CEL)), mini(NX, int((x + raio) / CEL) + 1)):
			var dx := (gx + 0.5) * CEL - x
			var dy := (gy + 0.5) * CEL - y
			if dx * dx + dy * dy < r2:
				onde[gy * NX + gx] = 255


## Até onde uma hoste tua enxerga: mais do alto e no mar, menos dentro da mata, de noite e com mau tempo.
func visao_da_hoste(h: Hoste) -> float:
	var r: float = VISAO["hoste"]
	if h.no_mar:
		r *= 1.4
	elif TerrenoMundo.marcas(h.x, h.y) & TerrenoMundo.MONTE:
		r *= 1.35
	elif terreno.na_floresta(h.x, h.y):
		r *= 0.6
	var hd := hora_do_dia()
	if hd < 5.0 or hd > 21.0:
		r *= 0.75
	if Cidades.abencoado(self, "vista"):
		r *= 1.5
	r *= 1.0 + _ef_vista
	return r * float(TEMPOS[tempo_em(h.x, h.y)]["vista"])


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
	for f in _minhas:
		if p.distance_to(Vector2(pov[f]["x"], pov[f]["y"])) < float(VISAO[pov[f]["tipo"]]) * k:
			return true
	return false


func conhecido(x: float, y: float) -> bool:
	var gx := int(x / CEL)
	var gy := int(y / CEL)
	return gx >= 0 and gy >= 0 and gx < NX and gy < NY and explorado[gy * NX + gx] > 0


func _ver(dt: float) -> void:
	_minhas = Cidades.minhas(self)
	for h in hostes:
		if h.lado == 0:
			continue
		var agora := ve(h.x, h.y, terreno.na_floresta(h.x, h.y))
		if agora:
			if not h.a_vista and hora - h.visto_h > 8.0 and em_guerra(0, h.lado):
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
	return BATEDORES + int(Saber.ef(self, "batedores")) - batedores.size() - bat_perdidos.size()


## Manda um grupo de batedores espreitar um sítio. Devolve false se não houver grupo livre ou caminho.
func mandar_batedor(para: Vector2) -> bool:
	var eu := jogador()
	if eu == null or batedores_livres() <= 0:
		return false
	var c := caminho(Vector2(eu.x, eu.y), para, _terra_g)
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
				c = caminho(pos, Vector2(eu.x, eu.y), _terra_g)
		b["caminho"] = c
		# quem passa rente a uma hoste inimiga arrisca-se a não voltar
		for h in hostes:
			if em_guerra(0, h.lado) and Vector2(h.x, h.y).distance_to(pos) < 90.0 and rng.randf() < 0.3 * dt:
				batedores.remove_at(i)
				bat_perdidos.append(40.0)
				_ev({"tipo": "batedor", "lado": 1, "texto": Lingua.t("Um grupo de batedores foi apanhado por %s.") % Lingua.t(h.nome)})
				break
		i -= 1


func chamar_batedores() -> void:
	for b in batedores:
		b["fase"] = "volta"
		b["caminho"] = PackedVector2Array()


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
	Cronica.ouviu(self, d)


# ---------- o tempo que faz ----------

## Cada tempo: quanto deixa andar e quanto deixa ver. As batalhas usam a mesma tabela (ver batalha.gd).
const TEMPOS := {
	"limpo": {"nome": "Céu limpo", "anda": 1.0, "vista": 1.0},
	"chuva": {"nome": "Chuva", "anda": 0.86, "vista": 0.8},
	"trovoada": {"nome": "Trovoada", "anda": 0.72, "vista": 0.6},
	"neve": {"nome": "Neve", "anda": 0.78, "vista": 0.75},
	"nevao": {"nome": "Nevão", "anda": 0.6, "vista": 0.45},
	"areia": {"nome": "Tempestade de areia", "anda": 0.62, "vista": 0.4},
	"cinza": {"nome": "Chuva de cinza", "anda": 0.85, "vista": 0.6},
	"nevoeiro": {"nome": "Nevoeiro", "anda": 0.92, "vista": 0.45},
}


## O tempo que faz num sítio. São frentes grandes que passam pelo mundo; o que trazem depende da terra.
## 0 de dia, 1 de noite fechada.
static func noite(h: float) -> float:
	return clampf((h - 20.0) / 1.8, 0.0, 1.0) if h > 12.0 else clampf((5.8 - h) / 1.6, 0.0, 1.0)


func noite_agora() -> float:
	return noite(hora_do_dia())


## Quanta lama há: 0 se está seco, 1 com trovoada. Fica lama umas horas depois de parar de chover.
func encharcado(x: float, y: float) -> float:
	if TerrenoMundo.regiao(x, y) in [2, 3]:
		return 0.0
	var agora := hora
	var q := 0.0
	for k in 4:
		hora = maxf(0.0, agora - 1.6 * k)
		var c := tempo_em(x, y)
		if c == "trovoada":
			q = maxf(q, 1.0 - 0.2 * k)
		elif c == "chuva":
			q = maxf(q, 0.75 - 0.18 * k)
	hora = agora
	return q


## A Mata da Penumbra: a floresta assombrada da Outra Margem.
static func na_penumbra(x: float, y: float) -> bool:
	return TerrenoMundo.alem(x) and TerrenoMundo.regiao(x, y) == 5 and TerrenoMundo.costa(x, y) > -40.0


func tempo_em(x: float, y: float) -> String:
	if na_penumbra(x, y):
		return "chuva" if sin(hora * VIDA * 0.09 + semente) > 0.86 else "nevoeiro"
	var s := semente % 997 * 0.13
	var t := hora * VIDA
	var v := sin(x / 2100.0 - t * 0.071 + s) + sin(y / 1700.0 + t * 0.043 + s * 1.7) + sin((x + y) / 3300.0 - t * 0.029 + s * 0.6)
	var hd := hora_do_dia()
	v += 0.30 + (0.35 if Vida.estacao(self) in [0, 2, 3] else 0.0)
	if Desastres.erupcao(self) > 0.1 and TerrenoMundo.regiao(x, y) == 2:
		return "cinza"
	if float(vaga.get("ate", -1.0)) > hora and TerrenoMundo.regiao(x, y) not in [2, 3, 6] and v > 0.5 and Vida.estacao(self) != 1:
		return "nevao" if v > 1.6 else "neve"
	if v < 1.35:
		if v < -1.7 and hd > 4.0 and hd < 9.5 and TerrenoMundo.regiao(x, y) != 3:
			return "nevoeiro"
		return "limpo"
	var forte := v > 2.05
	if TerrenoMundo.costa(x, y) < -30.0:
		return "trovoada" if forte else "chuva"
	match TerrenoMundo.regiao(x, y):
		1:
			return "nevao" if forte else "neve"
		2:
			return "cinza"
		3:
			return "areia" if v > 1.7 else "limpo"
	if Vida.inverno(self) > 0.35 and TerrenoMundo.regiao(x, y) != 6:
		return "nevao" if v > 2.5 else "neve"
	return "trovoada" if forte else "chuva"


## Para onde sopra o vento (roda devagar com os dias).
func vento() -> float:
	return semente % 31 * 0.2 + hora * VIDA * 0.021 + sin(hora * VIDA * 0.055) * 0.9


# ---------- terreno e caminhos ----------

func na_estrada(x: float, y: float, folga: float = 16.0) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(folga, 0), Vector2(-folga, 0), Vector2(0, folga), Vector2(0, -folga)]:
		if TerrenoMundo.marcas(x + o.x, y + o.y) & TerrenoMundo.ESTRADA:
			return true
	return false


static func regiao(x: float, y: float) -> int:
	return TerrenoMundo.regiao(x, y)


static func na_serra(x: float, y: float, folga: float = 0.0) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(folga, 0), Vector2(-folga, 0), Vector2(0, folga), Vector2(0, -folga)]:
		if TerrenoMundo.marcas(x + o.x, y + o.y) & TerrenoMundo.SERRA:
			return true
	return false


## Dentro das muralhas de uma cidade (ou vila): anda-se à volta delas. Devolve o índice da povoação, ou -1.
static func na_cidade(x: float, y: float, aldeias: bool = false) -> int:
	for i in POVOACOES.size():
		var p: Dictionary = POVOACOES[i]
		if p["tipo"] == "aldeia" and not aldeias:
			continue
		if Planta.dentro(i, Vector2(x - float(p["x"]), y - float(p["y"])), p["tipo"] == "aldeia"):
			return i
	return -1


## Multiplica a velocidade de quem anda, conforme o chão que pisa e o tempo que faz.
func ritmo(x: float, y: float) -> float:
	var c := TerrenoMundo.custo(x, y)
	var r := 1.0
	if c <= 1.05 and c > 0.0:
		r = 1.3
	elif c > 3.0:
		r = 0.6
	elif c > 2.0:
		r = 0.8
	return r * float(TEMPOS[tempo_em(x, y)]["anda"])


func _cel(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / CEL), 0, NX - 1), clampi(int(p.y / CEL), 0, NY - 1))


## A célula livre mais próxima (para quem clica em cima de um monte, por exemplo).
func _livre(g: AStarGrid2D, c: Vector2i) -> Vector2i:
	if not g.is_point_solid(c):
		return c
	for r in range(1, 14):
		var melhor := Vector2i(-1, -1)
		var dm := 9999
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var q := c + Vector2i(dx, dy)
				if dx * dx + dy * dy < dm and g.is_in_boundsv(q) and not g.is_point_solid(q):
					dm = dx * dx + dy * dy
					melhor = q
		if melhor.x >= 0:
			return melhor
	return c


## Por onde pode andar esta hoste: a pé, só por mar, ou pelos dois se tiver navios que cheguem para toda a gente.
func grelha_de(h: Hoste) -> AStarGrid2D:
	_por_corrente(not no_canal(h.x, h.y) and h.lado != Cidades.dono_do_canal(self) and em_guerra(h.lado, Cidades.dono_do_canal(self)))
	if h.classe == "frota" or h.classe == "mercante":
		return _mar_g
	return _ambos_g if h.lugares() >= h.homens() and not h.navios.is_empty() else _terra_g


## De cais a cais, sem nunca pisar terra.
func caminho_mar(de: Vector2, para: Vector2) -> PackedVector2Array:
	_por_corrente(not no_canal(de.x, de.y) and Cidades.dono_do_canal(self) != 0 and em_guerra(0, Cidades.dono_do_canal(self)))
	return caminho(de, para, _mar_g)


## O caminho de um ponto a outro, já com o último ponto exato. Vazio se não houver.
func caminho(de: Vector2, para: Vector2, g: AStarGrid2D = null) -> PackedVector2Array:
	if g == null:
		g = _terra_g
	var a := _livre(g, _cel(de))
	var b := _livre(g, _cel(para))
	var ids := g.get_id_path(a, b)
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
	return _alisar(g, de, out)


## Tira pontos que estão em linha reta, para a hoste não andar aos zigue-zagues.
func _alisar(g: AStarGrid2D, de: Vector2, pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out := PackedVector2Array()
	var atual := de
	var i := 0
	while i < pts.size():
		var mais_longe := i
		var j := i + 1
		while j < pts.size() and j < i + 9:
			if _reta_livre(g, atual, pts[j]):
				mais_longe = j
			j += 1
		out.append(pts[mais_longe])
		atual = pts[mais_longe]
		i = mais_longe + 1
	return out


func _reta_livre(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / (CEL * 0.45)) + 1
	var c0 := g.get_point_weight_scale(_cel(a))
	for k in range(1, n + 1):
		var c := _cel(a.lerp(b, float(k) / n))
		if g.is_point_solid(c) or absf(g.get_point_weight_scale(c) - c0) > 0.5:
			return false
	return true


## Levar a companhia "à mão" (teclas W A S D). "d" é a direção; se houver um obstáculo, contorna-o ao de leve.
## Devolve false se não há por onde ir.
func guiar(h: Hoste, d: Vector2) -> bool:
	var g := grelha_de(h)
	var p := Vector2(h.x, h.y)
	h.alvo_hoste = -1
	h.destino_pov = -1
	for a: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
		var q := p + d.normalized().rotated(a) * 46.0
		if q.x < 60.0 or q.y < 60.0 or q.x > LARG - 60.0 or q.y > ALT - 60.0:
			continue
		if not g.is_point_solid(_cel(q)) and not g.is_point_solid(_cel(p.lerp(q, 0.5))):
			h.caminho = PackedVector2Array([q])
			h.em_pov = -1
			return true
	h.caminho = PackedVector2Array()
	return false


## Largaram-se as teclas: a companhia para. Se estiver às portas de uma povoação, fica nela.
func largar_guia(h: Hoste) -> void:
	h.caminho = PackedVector2Array()
	for i in pov.size():
		if Vector2(h.x, h.y).distance_to(porta(i)) < 130.0 or (h.no_mar and pov[i].has("cais") and Vector2(h.x, h.y).distance_to(pov[i]["cais"]) < 130.0):
			h.em_pov = i
			return


func mandar(h: Hoste, para: Vector2) -> void:
	h.caminho = caminho(Vector2(h.x, h.y), para, grelha_de(h))
	h.alvo_hoste = -1
	h.destino_pov = -1
	if not h.caminho.is_empty():
		h.em_pov = -1


func mandar_perseguir(h: Hoste, alvo: Hoste) -> void:
	h.alvo_hoste = alvo.id
	h.destino_pov = -1
	h.em_pov = -1
	h.caminho = caminho(Vector2(h.x, h.y), Vector2(alvo.x, alvo.y), grelha_de(h))


func mandar_para_povoacao(h: Hoste, i: int) -> void:
	var g := grelha_de(h)
	var q: Vector2 = pov[i].get("cais", porta(i)) if g == _mar_g else porta(i)
	mandar(h, q)
	h.destino_pov = i
	if h.caminho.is_empty() and Vector2(h.x, h.y).distance_to(q) < 90.0:
		h.em_pov = i


func povoacao_em(x: float, y: float, raio: float = 70.0) -> int:
	var dentro := na_cidade(x, y, true)
	if dentro >= 0:
		return dentro
	for i in pov.size():
		if Vector2(x, y).distance_to(Vector2(float(pov[i]["x"]), float(pov[i]["y"]))) < raio:
			return i
	return -1


## A povoação mais perto. Com "de_quem", só as que não estão em guerra com esse lado.
func povoacao_mais_perto(x: float, y: float, de_quem: int = -1, abrigo: bool = false) -> int:
	var melhor := -1
	var dm := INF
	var ms := TerrenoMundo.massa(x, y)
	for i in pov.size():
		var p := pov[i]
		if de_quem >= 0 and em_guerra(de_quem, int(p["lado"])):
			continue
		if abrigo and ms > 0 and massa_da_pov(i) != ms:
			continue
		var d := Vector2(x, y).distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < dm:
			dm = d
			melhor = i
	return melhor


# ---------- o tempo a passar ----------

## Faz passar "dt" horas. Para sozinho quando há um encontro (a interface decide o que fazer).
func passo(dt: float) -> void:
	# em pedaços curtos, para nenhuma volta do relógio ficar por contar
	while dt > 0.1:
		_passo(0.1)
		dt -= 0.1
	_passo(dt)


func _passo(dt: float) -> void:
	if not encontro.is_empty() or not cena.is_empty():
		return
	hora += dt
	Contas.ligar(self)
	for h in hostes:
		_andar(h, dt)
	_andar_batedores(dt)
	_ver(dt)
	_relogio -= dt
	var eu0 := jogador()
	if eu0 != null:
		if _andava and not eu0.a_andar:
			Cidades.ao_parar(self, eu0)
		_andava = eu0.a_andar
		Cidades.portagem(self, eu0)
		if not passagem.is_empty():
			Comercio.andar_passagem(self, eu0)
	if _relogio <= 0.0:
		Cidades.andar_cerco(self, 0.25)
		Desastres.hora(self)
		Dragao.hora(self, 0.25)
		Espias.hora(self)
		if eu0 != null:
			Missoes.hora(self, eu0)
			Trabalhos.hora(self, eu0)
			Estrada.hora(self, eu0)
			Vidas.hora(self, eu0)
			Covis.hora(self, eu0)
			Veteranos.hora(self, eu0)
			Torneio.hora(self, eu0)
		_ef_vista = Saber.ef(self, "vista")
		_ef_marcha = Saber.ef(self, "marcha")
		_ef_mar = Saber.ef(self, "mar")
		_ef_recruta = Saber.ef(self, "recruta")
		_relogio = 0.25 / VIDA           # cada volta conta como um quarto de hora
		_tique += 1
		for k in range(hostes.size() - 1, -1, -1):
			var h2 := hostes[k]
			_descansar(h2, 0.25)
			if h2.lado != 0 and h2.classe != "guarnicao" and (h2.id + _tique) % 3 == 0:
				_pensar(h2, 0.75)
		_saques(0.25)
		_lutas_do_mundo()
		_povoacoes(0.25)
		if _tique % 24 == 0:
			Relacoes.passo(self)
		if dia() != _dia:
			_dia = dia()
			_dia_novo()
	_procurar_encontros()


func _andar(h: Hoste, dt: float) -> void:
	h.descanso = maxf(0.0, h.descanso - dt * VIDA)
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
		else:
			var ult := h.caminho[h.caminho.size() - 1] if not h.caminho.is_empty() else Vector2(h.x, h.y)
			if ult.distance_to(Vector2(alvo.x, alvo.y)) > (55.0 if h.lado == 0 else 130.0):
				h.caminho = caminho(Vector2(h.x, h.y), Vector2(alvo.x, alvo.y), grelha_de(h))
	h.a_andar = not h.caminho.is_empty()
	if not h.a_andar:
		if h.destino_pov >= 0:
			var q: Vector2 = pov[h.destino_pov].get("cais", porta(h.destino_pov)) if h.classe in ["frota", "mercante"] else porta(h.destino_pov)
			if Vector2(h.x, h.y).distance_to(q) < 110.0:
				h.em_pov = h.destino_pov
				if h.lado == 0:
					_ev({"tipo": "chegou", "pov": h.em_pov, "texto": Lingua.t("A companhia chegou a %s.") % Lingua.t(String(pov[h.em_pov]["nome"])), "nome": String(pov[h.em_pov]["nome"])})
			h.destino_pov = -1
		return
	h.em_pov = -1
	var v := h.velocidade()
	if h.no_mar:
		# à vela: de vento em popa anda-se mais, contra o vento menos
		v = h.vel_mar() * (1.24 if h.lado == 0 and Cidades.abencoado(self, "vento") else 1.0 + 0.24 * cos(h.dir - vento())) * float(TEMPOS[tempo_em(h.x, h.y)]["anda"]) * (1.0 + _ef_mar if h.lado == 0 else 1.0)
	else:
		v *= ritmo(h.x, h.y)
		if h.classe == "caravana":
			v *= 0.72
		if h.lado == 0:
			v *= (1.18 if Cidades.abencoado(self, "marcha") else 1.0) * (1.0 + _ef_marcha)
		if h.carregado() > h.porao():
			v *= 0.7
	if h.lado == 0 and h.no_mar and not passagem.is_empty():
		v *= 2.4   # quem vive disto conhece as correntes
	var resta := v * dt * MARCHA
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
	if not h.navios.is_empty() and h.classe not in ["frota", "mercante"]:
		var agora := TerrenoMundo.custo(h.x, h.y) <= 0.0 or (h.no_mar and TerrenoMundo.marcas(h.x, h.y) & TerrenoMundo.MAR != 0)
		if agora != h.no_mar:
			h.no_mar = agora
			if h.lado == 0:
				_ev({"tipo": "embarque", "texto": Lingua.t("Embarcaram todos. Vento em popa!") if agora else Lingua.t("Desembarcaram. Os navios esperam ao largo e vêm ter contigo a qualquer praia.")})


## Os feridos voltam às fileiras: depressa dentro de uma povoação amiga, devagar no campo. Gente nova só alistando.
func _descansar(h: Hoste, dt: float) -> void:
	var em_casa := h.em_pov >= 0 and not em_guerra(h.lado, int(pov[h.em_pov]["lado"])) and float(pov[h.em_pov]["saque"]) <= 0.0
	if h.lado == 0:
		# os teus companheiros curam-se; as outras fileiras enchem-se com ouro
		for u in h.unidades:
			if u["tipo"] == "general" and int(u["homens"]) < int(u["max"]) and rng.randf() < ((0.09 * (1.0 + 0.6 * Cidades.nivel(self, h.em_pov, "templo"))) if em_casa else 0.02) * dt * 4.0:
				u["homens"] = int(u["homens"]) + 1
		return
	var por_hora := 0.03 if em_casa else 0.004
	for u in h.unidades:
		var mx := int(u["max"])
		if int(u["homens"]) < mx and rng.randf() < minf(1.0, mx * por_hora * dt):
			u["homens"] = mini(mx, int(u["homens"]) + maxi(1, int(mx * por_hora * dt)))


func _povoacoes(dt: float) -> void:
	for p in pov:
		var mx := Cidades.mocos_max(p) * (1.0 + _ef_recruta)
		if float(p["saque"]) <= 0.0:
			p["mocos"] = minf(mx, float(p["mocos"]) + mx * 0.006 * dt)
			var gm := Cidades.guarda_max(p)
			p["guarda"] = minf(gm, float(p["guarda"]) + gm * 0.004 * dt)
		var d: Dictionary = p["mexido"]
		for k: String in d.keys():
			d[k] = float(d[k]) * (1.0 - 0.012 * dt)
			if absf(d[k]) < 0.004:
				d.erase(k)


## Uma vez por dia: soldos, rendas, ofícios, gente nova e as voltas que os reinos dão.
func _dia_novo() -> void:
	var eu := jogador()
	if eu != null:
		var paga := Comercio.soldos(eu, self)
		var renda := Cidades.dia(self)
		var trocas := Cidades.contas_do_comercio(self)
		renda += trocas + Vida.dia(self) + Politica.dia(self)
		Maravilhas.dia(self)
		Saber.dia(self)
		Missoes.dia(self)
		Cartas.dia(self)
		Dinastia.dia(self)
		Espias.dia(self)
		Estrada.dia(self)
		Rival.dia(self)
		Veteranos.dia(self)
		Colossos.dia(self)
		Vidas.dia(self)
		Torneio.dia(self)
		if gloria.has("animo"):
			gloria["animo"] = move_toward(float(gloria["animo"]), 0.0, 3.0)
		Vitoria.dia(self)
		Herois.dia(self, eu.ouro + renda - paga >= 0)
		Herois.viu(self, "ouro", 1.0 if renda > paga else -0.5)
		if jurado > 0:
			renda += (30 + eu.homens()) * 2
		Contas.por("rendas")
		eu.ouro += renda
		Contas.por("soldos")
		eu.ouro -= paga
		Contas.dia(self)
		Protetores.dia(self)
		if dia() == Comercio.FOLGA + 1 and paga > 0:
			_ev({"tipo": "beira", "ic": "coins", "texto": L("Primeiro dia de soldo: pagaste %d. A partir de agora é todos os dias. As contas estão em F3.") % paga})
		elif eu.ouro > 0 and Contas.chega(self) == 2:
			_ev({"tipo": "soldo", "lado": 1, "ic": "coins", "texto": L("O ouro só dá para mais dois dias de soldos. Arranja trabalho ou dispensa gente.")})
		if eu.ouro < 0:
			eu.ouro = 0
			var foram := 0
			for u in eu.unidades:
				if u["tipo"] != "general":
					var f := ceili(int(u["homens"]) * 0.12)
					u["homens"] = int(u["homens"]) - f
					foram += f
			_limpar(eu)
			if foram > 0:
				_ev({"tipo": "soldo", "lado": 1, "texto": Lingua.t("Não há ouro para os soldos: %d homens foram-se embora de noite.") % foram})
	if trabalho.has("ate") and hora > float(trabalho["ate"]):
		mudar_relacao(int(pov[int(trabalho["de"])]["lado"]), -6.0)
		_ev({"tipo": "trabalho", "lado": 1, "texto": Lingua.t("O prazo do trabalho passou. Ficaram zangados contigo.")})
		trabalho = {}
	# quem falta volta a aparecer
	var conta := {}
	for h in hostes:
		conta[h.classe + str(h.lado)] = int(conta.get(h.classe + str(h.lado), 0)) + 1
	for r in range(1, 8):
		if int(conta.get("hoste" + str(r), 0)) < 2 and rng.randf() < 0.6:
			_novo_senhor(r)
	if int(conta.get("salteadores9", 0)) < 16 and rng.randf() < 0.95:
		_novo_bando()
	if int(conta.get("frota8", 0)) < 6 and rng.randf() < 0.75:
		_nova_frota()
	var por_rota := {}
	for h2 in hostes:
		if h2.rota >= 0:
			por_rota[h2.rota] = true
	for i in ROTAS.size():
		if not por_rota.has(i) and rng.randf() < 0.75:
			_novo_mercador(i)


const FIXAS := ["guarnicao", "missao", "dragao", "defesa"]      ## hostes que não andam nem se metem com as outras
const VIZINHOS := [[1, 6], [1, 2], [3, 6], [4, 5], [3, 7], [4, 7], [5, 7], [2, 6], [1, 7], [3, 4]]


## Quem fica parado junto de uma aldeia inimiga saqueia-a; junto de uma cidade secundária, cerca-a.
func _saques(dt: float) -> void:
	for i in pov.size():
		var p := pov[i]
		if float(p["saque"]) > 0.0:
			p["saque"] = maxf(0.0, float(p["saque"]) - dt)
			if float(p["saque"]) <= 0.0 and conhecido(p["x"], p["y"]):
				_ev({"tipo": "refeita", "texto": Lingua.t("%s voltou a erguer-se.") % Lingua.t(String(p["nome"])), "nome": String(p["nome"])})
			continue
		if (p["tipo"] == "cidade" and int(p["lado"]) != 0) or (not cerco.is_empty() and int(cerco["pov"]) == i):
			continue
		var quem: Hoste = null
		for h in hostes:
			if h.ia_alvo == i and not h.a_andar and em_guerra(h.lado, int(p["lado"])) and Vector2(h.x, h.y).distance_to(porta(i)) < 120.0:
				quem = h
		if quem == null:
			p["cerco"] = maxf(0.0, float(p["cerco"]) - dt)
			if float(p["cerco"]) <= 0.0 and not (p["leis"] as Array).is_empty():
				p["leis"] = []
				p["folga"] = 0.0
			continue
		var meu := Cidades.e_tua(self, i)
		if meu and float(p["cerco"]) <= 0.0:
			_ev({"tipo": "cercada", "lado": 1, "texto": Lingua.t("%s está cercada por %s! Aguenta umas %d horas.") % [Lingua.t(String(p["nome"])), Lingua.t(quem.nome), int(Cidades.aguenta(self, i) / VIDA)]})
			_chamar_aliados(i)
		p["cerco"] = float(p["cerco"]) + dt
		if p["tipo"] == "aldeia" and float(p["cerco"]) > Cidades.aguenta(self, i):
			p["cerco"] = 0.0
			p["saque"] = 96.0
			p["mocos"] = 0.0
			p["tam"] = maxf(60.0, float(p["tam"]) - 16.0)
			quem.ouro += 60
			quem.ia_alvo = -1
			_ev({"tipo": "saque", "lado": 1, "longe": not conhecido(p["x"], p["y"]), "texto": Lingua.t("%s foi saqueada por %s.") % [Lingua.t(String(p["nome"])), Lingua.t(quem.nome)], "nome": String(p["nome"])})
		elif p["tipo"] != "aldeia" and float(p["cerco"]) > Cidades.aguenta(self, i):
			if meu and not defesa.get("nao", false):
				# as escadas estão postas: decides tu como se defende
				Cidades.defender(self, i, quem)
				return
			defesa = {}
			p["cerco"] = 0.0
			quem.ia_alvo = -1
			if quem.forca() * rng.randf_range(0.8, 1.2) > float(p["guarda"]) * 1.7:
				_aplicar_perdas_simples(quem, 0.25)
				Relacoes.pesou(self, quem.lado, int(p["lado"]), 4.0, true)
				p["lado"] = quem.lado
				p["guarda"] = 70.0
				p["tam"] = maxf(60.0, float(p["tam"]) - 10.0)
				p.erase("teu")
				feudos.erase(i)
				_ev({"tipo": "conquista", "lado": 1, "minha": meu, "texto": Lingua.t("%s caiu! Agora manda lá: %s.") % [Lingua.t(String(p["nome"])), Lingua.t(String(REINOS[quem.lado]["nome"]))]})
			else:
				_aplicar_perdas_simples(quem, 0.35)
				p["guarda"] = float(p["guarda"]) * 0.7


## Quem é teu aliado manda a hoste mais próxima quando te cercam uma terra.
func _chamar_aliados(i: int) -> void:
	for h in hostes:
		if h.lado in aliados and h.classe == "hoste" and h.descanso <= 0.0 and Vector2(h.x, h.y).distance_to(porta(i)) < 4200.0:
			for o in hostes:
				if o.ia_alvo == i and em_guerra(h.lado, o.lado) and not o.no_mar:
					h.ia_estado = "caca"
					mandar_perseguir(h, o)
					_ev({"tipo": "aliados", "texto": Lingua.t("%s marcha em teu socorro.") % Lingua.t(h.nome)})
					return


## As lutas em que tu não entras resolvem-se sozinhas.
func _lutas_do_mundo() -> void:
	var eu := jogador()
	for i in range(hostes.size() - 1, -1, -1):
		if i >= hostes.size():
			continue
		var a := hostes[i]
		if a.lado == 0 or a.descanso > 0.0 or a.em_pov >= 0 or a.classe in FIXAS:
			continue
		for b in hostes:
			if b == a or b.lado == 0 or b.classe in FIXAS or b.no_mar != a.no_mar or b.descanso > 0.0 or b.em_pov >= 0 or absf(a.x - b.x) > ENCONTRO or absf(a.y - b.y) > ENCONTRO or not em_guerra(a.lado, b.lado):
				continue
			if eu != null and (eu.alvo_hoste == a.id or eu.alvo_hoste == b.id) and Vector2(eu.x, eu.y).distance_to(Vector2(a.x, a.y)) < 160.0:
				continue
			var ga := a.forca() * rng.randf_range(0.75, 1.25) >= b.forca() * rng.randf_range(0.75, 1.25)
			var v := a if ga else b
			var d := b if ga else a
			var rz := minf(1.0, d.forca() / maxf(1.0, v.forca()))
			_aplicar_perdas_simples(v, 0.05 + 0.25 * rz)
			_aplicar_perdas_simples(d, 0.45 + 0.25 * rz)
			v.descanso = 3.0
			Relacoes.pesou(self, v.lado, d.lado, 1.5)
			v.ouro += d.ouro
			d.ouro = 0
			if v.a_vista or d.a_vista or (v.classe == "hoste" and d.classe == "hoste"):
				_ev({"tipo": "luta", "longe": not (v.a_vista or d.a_vista), "texto": Lingua.t("%s venceu %s.") % [Lingua.t(v.nome), Lingua.t(d.nome)]})
			if d.classe != "hoste" or d.homens() < d.homens_max() * 0.35:
				hostes.erase(d)
			else:
				d.descanso = 12.0
				d.ia_estado = "volta"
				var r := povoacao_mais_perto(d.x, d.y, d.lado, true)
				if r >= 0:
					mandar_para_povoacao(d, r)
			break


func _aplicar_perdas_simples(h: Hoste, frac: float) -> void:
	for u in h.unidades:
		var f := frac * rng.randf_range(0.7, 1.3)
		if u["tipo"] == "general":
			f *= 0.5
		u["homens"] = maxi(0, int(round(float(u["homens"]) * (1.0 - clampf(f, 0.0, 0.95)))))


## Tira da tua companhia as unidades que ficaram vazias (os companheiros nunca).
func _limpar(h: Hoste) -> void:
	for k in range(h.unidades.size() - 1, -1, -1):
		if int(h.unidades[k]["homens"]) <= 0 and h.unidades[k]["tipo"] != "general":
			h.unidades.remove_at(k)


# ---------- o que pensam os outros ----------

func _pensar(h: Hoste, dt: float) -> void:
	h.ia_espera -= dt
	if h.classe in FIXAS:
		return                       # ficam onde estão, à espera
	match h.classe:
		"caravana", "mercante":
			_pensar_mercador(h)
		"salteadores", "frota":
			_pensar_ladrao(h)
		_:
			_pensar_senhor(h)


func _pensar_mercador(h: Hoste) -> void:
	if not h.caminho.is_empty() or h.ia_espera > 0.0:
		return
	var por: Array = ROTAS[h.rota]["por"]
	if h.em_pov >= 0 and h.ia_estado != "pronto":
		h.ia_estado = "pronto"
		h.ia_espera = 7.0
		return
	h.ia_estado = "viagem"
	# para lá e para cá: um passo_rota que sobe até ao fim e depois desce
	var n := por.size()
	h.passo_rota = (h.passo_rota + 1) % (2 * n - 2)
	var k := h.passo_rota if h.passo_rota < n else 2 * n - 2 - h.passo_rota
	mandar_para_povoacao(h, pov_de(por[k]))


## Salteadores e piratas: esperam no seu sítio, caem em cima de quem é mais fraco e fogem de quem é mais forte.
func _pensar_ladrao(h: Hoste) -> void:
	var aqui := Vector2(h.x, h.y)
	var f := h.forca()
	var presa: Hoste = null
	var medo: Hoste = null
	var dp := VISTA_IA if h.classe == "salteadores" else 800.0
	var dmd := 380.0
	for o in hostes:
		if o.no_mar != h.no_mar or not em_guerra(h.lado, o.lado) or o.em_pov >= 0 or not o.viva():
			continue
		if o.lado == 0 and dia() <= Comercio.FOLGA and h.classe == "salteadores":
			continue                     # os primeiros dias são para aprender
		if o.lado == 0 and h.lado == PIRATAS and Cidades.abencoado(self, "bandeira"):
			continue
		var d := aqui.distance_to(Vector2(o.x, o.y)) * (2.2 if o.lado == 0 and Cidades.abencoado(self, "fumo") else 1.0)
		var rz := f / maxf(1.0, o.forca())
		if rz > 0.9 and d < dp and o.descanso <= 0.0:
			dp = d
			presa = o
		elif rz < 0.6 and d < dmd:
			dmd = d
			medo = o
	if h.descanso > 0.0:
		presa = null
	if medo != null:
		if h.ia_estado != "fuga" or h.caminho.is_empty():
			h.ia_estado = "fuga"
			mandar(h, aqui + (aqui - Vector2(medo.x, medo.y)).normalized() * 600.0)
		return
	if presa != null and aqui.distance_to(h.casa) < 1700.0:
		if h.alvo_hoste != presa.id:
			h.ia_estado = "caca"
			mandar_perseguir(h, presa)
		return
	if h.ia_estado == "caca" or h.ia_estado == "fuga":
		h.alvo_hoste = -1
		h.ia_estado = "espreita"
		h.caminho = PackedVector2Array()
	if h.caminho.is_empty() and h.ia_espera <= 0.0:
		h.ia_espera = rng.randf_range(5.0, 16.0)
		mandar(h, h.casa + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 420.0 if h.classe == "salteadores" else 900.0))


func _pensar_senhor(h: Hoste) -> void:
	var aqui := Vector2(h.x, h.y)
	var f := h.forca()
	if h.ia_estado == "volta":
		if h.caminho.is_empty() and h.homens() > h.homens_max() * 0.8:
			h.ia_estado = "ronda"
		return
	# inimigos à vista
	if h.descanso <= 0.0:
		var melhor: Hoste = null
		var dm := VISTA_IA
		for o in hostes:
			if o.no_mar or o.em_pov >= 0 or o.classe in FIXAS or not em_guerra(h.lado, o.lado) or not o.viva():
				continue
			var d := aqui.distance_to(Vector2(o.x, o.y)) * (2.2 if o.lado == 0 and Cidades.abencoado(self, "fumo") else 1.0)
			if d < dm:
				dm = d
				melhor = o
		if melhor != null:
			var rz := f / maxf(1.0, melhor.forca())
			if rz > 0.95:
				if h.alvo_hoste != melhor.id:
					h.ia_estado = "caca"
					mandar_perseguir(h, melhor)
				return
			if rz < 0.55 and h.ia_estado != "fuga":
				h.ia_estado = "fuga"
				h.ia_alvo = -1
				var r := povoacao_mais_perto(h.x, h.y, h.lado, true)
				if r >= 0:
					mandar_para_povoacao(h, r)
				return
	if h.ia_estado == "caca" or (h.ia_estado == "fuga" and h.caminho.is_empty()):
		h.ia_estado = "ronda"
		h.alvo_hoste = -1
		h.caminho = PackedVector2Array()
		h.ia_espera = 3.0
	if not h.caminho.is_empty() or h.ia_espera > 0.0:
		return
	if h.homens() < h.homens_max() * 0.55:
		h.ia_estado = "volta"
		var r2 := povoacao_mais_perto(h.x, h.y, h.lado, true)
		if r2 >= 0:
			mandar_para_povoacao(h, r2)
		return
	# em guerra: às vezes marcha-se contra uma aldeia ou uma cidade secundária do inimigo
	h.ia_alvo = -1
	var ms := TerrenoMundo.massa(h.x, h.y)
	if rng.randf() < 0.45:
		var alvo := -1
		var da := 4200.0
		for i in pov.size():
			var p := pov[i]
			if (p["tipo"] == "cidade" and int(p["lado"]) != 0) or int(p["lado"]) == PIRATAS or float(p["saque"]) > 0.0 or not em_guerra(h.lado, int(p["lado"])) or massa_da_pov(i) != ms:
				continue
			if p["tipo"] != "aldeia" and f < float(p["guarda"]) * 1.7:
				continue
			var d2 := aqui.distance_to(porta(i)) * rng.randf_range(0.7, 1.3)
			if d2 < da:
				da = d2
				alvo = i
		if alvo >= 0:
			h.ia_estado = "ataque"
			mandar_para_povoacao(h, alvo)
			h.ia_alvo = alvo
			h.ia_espera = 20.0
			return
	h.ia_estado = "ronda"
	var ss := _sitios(h.lado, ["cidade", "vila", "aldeia"]).filter(func(i: int) -> bool: return massa_da_pov(i) == ms)
	if not ss.is_empty():
		mandar_para_povoacao(h, ss[rng.randi() % ss.size()])
	h.ia_espera = rng.randf_range(6.0, 20.0)


# ---------- encontros ----------

func _procurar_encontros() -> void:
	var eu := jogador()
	if eu == null or not eu.viva() or not encontro.is_empty():
		return
	for h in hostes:
		if h.lado == 0 or h.no_mar != eu.no_mar or not h.viva() or absf(h.x - eu.x) > ENCONTRO or absf(h.y - eu.y) > ENCONTRO:
			continue
		var quem := 0 if eu.alvo_hoste == h.id else 1
		if quem == 1:
			# quem não te quer mal passa por ti; nas povoações ninguém te toca
			if h.lado == PIRATAS and Cidades.abencoado(self, "bandeira"):
				continue
			if not em_guerra(0, h.lado) or h.descanso > 0.0 or eu.em_pov >= 0 or (h.classe in ["caravana", "mercante"]) or h.alvo_hoste != eu.id:
				continue
		if eu.descanso > 0.0 and h.descanso > 0.0:
			continue
		encontro = {"a": eu.id, "b": h.id, "quem": quem, "mar": eu.no_mar}
		if quem == 1 and not eu.no_mar and rng.randf() < perigo_de_noite(eu, h):
			encontro["emboscada"] = 1
			encontro["sono"] = 1.0 - 0.18 * vigias()
		eu.caminho = PackedVector2Array()
		eu.alvo_hoste = -1
		h.caminho = PackedVector2Array()
		_ev({"tipo": "encontro", "texto": Lingua.t("%s está à vista!") % Lingua.t(h.nome)})
		return


## Quem faz os turnos da noite: cada companheiro apto conta (até três).
func vigias() -> int:
	return mini(3, herois.keys().filter(func(id: String) -> bool: return Herois.apto(self, id)).size())


## A probabilidade de seres tu a ser apanhado às escuras.
func perigo_de_noite(_eu: Hoste, h: Hoste) -> float:
	if noite_agora() < 0.6:
		return 0.0
	return clampf((0.62 if h.lado == BANDIDOS or h.id == int(rival.get("hoste", -1)) else 0.34) - 0.09 * vigias(), 0.08, 0.7)


## A probabilidade de lhes caíres em cima sem darem por ti: poucos homens e nenhum cavalo ajudam.
func hipotese_emboscada() -> float:
	var eu := hoste(int(encontro.get("a", -1)))
	var eles := hoste(int(encontro.get("b", -1)))
	if eu == null or eles == null or noite_agora() < 0.5 or encontro.get("mar", false) or encontro.has("assalto") or encontro.has("defesa") or encontro.has("emboscada") or Dragao.e_covil(self, eles):
		return 0.0
	var cavs := 0
	for u in eu.unidades:
		if Tipos.de(String(u["tipo"])).cavalaria:
			cavs += int(u["homens"])
	var q := 0.92 - eu.homens() * 0.0011 - cavs * 0.0016
	if tempo_em(eu.x, eu.y) in ["chuva", "trovoada", "nevoeiro"]:
		q += 0.15                    # a chuva tapa os passos
	if terreno.na_floresta(eu.x, eu.y):
		q += 0.1
	if int(encontro["quem"]) == 1:
		q -= 0.35                    # já andavam à tua procura
	return clampf(q, 0.1, 0.95)


## Tentar a emboscada. Se correr mal, eles estão acordados e à espera.
func tentar_emboscada() -> bool:
	var bem := rng.randf() < hipotese_emboscada()
	encontro["emboscada"] = 0 if bem else -1
	if not bem:
		encontro["quem"] = 1
	return bem


## Encontraste gente que não te fez mal: seguir viagem sem lutar.
func deixar_ir() -> void:
	var eles := hoste(int(encontro["b"]))
	encontro = {}
	if not guarnicao.is_empty():
		guarnicao = {}
		hostes.erase(eles)
	elif eles != null:
		eles.ia_espera = 0.0


## Recuar: a companhia foge para longe e perde alguns homens na retirada.
func recuar(pesado: bool = false) -> void:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	if encontro.has("defesa"):
		encontro = {}
		if eu != null and eles != null:
			Cidades.depois_da_defesa(self, eu, eles, false)
		return
	encontro = {}
	if eu == null:
		return
	if not guarnicao.is_empty():
		if eles != null and int(guarnicao["hoste"]) == eles.id:
			hostes.erase(eles)
		guarnicao = {}
		cerco = {}
	var perdas := 0
	for u in eu.unidades:
		var tira := int(float(u["homens"]) * (rng.randf_range(0.2, 0.32) if pesado else rng.randf_range(0.04, 0.12)))
		if u["tipo"] == "general":
			tira = mini(tira, maxi(0, int(u["homens"]) - 4))
		u["homens"] = int(u["homens"]) - tira
		perdas += tira
	_limpar(eu)
	eu.descanso = 6.0
	if eles != null:
		eles.descanso = 8.0
		eles.caminho = PackedVector2Array()
		eles.alvo_hoste = -1
		eles.ia_espera = 4.0
	_fugir(eu)
	_ev({"tipo": "recuo", "texto": Lingua.t("Recuaste. Ficaram para trás %d homens.") % perdas})


func _fugir(eu: Hoste) -> void:
	if eu.no_mar:
		var pt := Vector2(eu.x, eu.y)
		var melhor := -1
		for i in pov.size():
			if pov[i].has("cais") and not em_guerra(0, int(pov[i]["lado"])) and (melhor < 0 or pt.distance_to(pov[i]["cais"]) < pt.distance_to(pov[melhor]["cais"])):
				melhor = i
		if melhor >= 0:
			mandar_para_povoacao(eu, melhor)
		return
	var casa := povoacao_mais_perto(eu.x, eu.y, 0, true)
	if casa >= 0:
		mandar_para_povoacao(eu, casa)


## Resolve um encontro sem batalha: os capitães decidem. Devolve true se ganhaste.
func resolver_sem_batalha() -> bool:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	encontro["n"] = [eu.homens(), eles.homens()]
	var fa := eu.forca() * rng.randf_range(0.8, 1.2)
	var fb := eles.forca() * rng.randf_range(0.8, 1.2)
	if encontro.has("emboscada") and int(encontro["emboscada"]) >= 0:
		if int(encontro["emboscada"]) == 0:
			fa *= 1.35
		else:
			fb *= 1.25
	var vets_antes := Veteranos.contar(self)
	if encontro.has("defesa"):
		fa *= 1.45                   # quem está em cima da muralha tem vantagem
	if Dragao.e_covil(self, eles):
		fb = fb * 1.5 + 260.0
	var ganhou := fa >= fb
	if Dragao.e_covil(self, eles):
		encontro["dragao"] = float(dragao["vida"]) - (45.0 if ganhou else 12.0) - rng.randf_range(0.0, 20.0)
	var razao := minf(fa, fb) / maxf(fa, fb)
	_aplicar_perdas_simples(eu, (0.08 + 0.25 * razao) if ganhou else (0.35 + 0.25 * razao))
	_aplicar_perdas_simples(eles, (0.35 + 0.25 * razao) if ganhou else (0.08 + 0.25 * razao))
	Veteranos.sem_ver(self, vets_antes, _onde_estou(eu))
	depois_da_batalha(0 if ganhou else 1)
	return ganhou


func _onde_estou(h: Hoste) -> String:
	var p := povoacao_mais_perto(h.x, h.y)
	return Lingua.t(String(pov[p]["nome"])) if p >= 0 else Lingua.t("Batalha no campo")


## Depois de a batalha acabar (ou de ser resolvida): despojos, fama, e quem perdeu foge ou desfaz-se.
## As perdas já foram aplicadas às unidades das hostes.
func depois_da_batalha(vencedor: int) -> void:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	var atacaste: bool = int(encontro["quem"]) == 0
	var assalto := encontro.has("assalto")
	var vida_dragao := float(encontro.get("dragao", dragao.get("vida", 100.0)))
	if eu != null and eles != null and encontro.has("n"):
		Cronica.batalha(self, vencedor == 0, eles, int(encontro["n"][0]), int(encontro["n"][1]), encontro.get("mar", false))
	if vencedor == 0 and eles != null and eles.lado < PIRATAS and jurado > 0:
		Relacoes.pesou(self, jurado, eles.lado, 2.0)
	if encontro.has("defesa"):
		encontro = {}
		if eu != null and eles != null:
			Cidades.depois_da_defesa(self, eu, eles, vencedor == 0)
		return
	encontro = {}
	if eu == null or eles == null:
		return
	if vencedor != 0 and not eu.no_mar:
		for ug in eu.unidades:
			if ug["tipo"] == "general" and int(ug["homens"]) < int(ug["max"]) * 0.5:
				Dinastia.ferir(self)
				break
	if Rival.e_dele(self, eles):
		Rival.depois(self, vencedor == 0)
	var inocente := not em_guerra(0, eles.lado) and not Politica.corso_contra(self, eles.lado)
	Herois.depois_da_luta(self, vencedor == 0, clampf(eles.forca() / maxf(1.0, eu.forca()), 0.0, 1.0))
	Saber.juntar(self, "tec", 2.0)
	Saber.juntar(self, "cul", 3.0 if vencedor == 0 else 1.0)
	if vencedor == 0 and not eles.navios.is_empty():
		Politica.presa(self, eles, eles.navios.size())
		Herois.viu(self, "mar", 4.0)
	if not guarnicao.is_empty() and eles != null and int(guarnicao["hoste"]) == eles.id:
		var despojo := eles.ouro if vencedor == 0 else 0
		Contas.por("despojos")
		eu.ouro += despojo
		if vencedor == 0:
			vencidas += 1
			eu.vitorias += 1
		else:
			derrotas += 1
			cerco = {}
			eu.descanso = 10.0
			_fugir(eu)
			_ev({"tipo": "derrota", "lado": 1, "texto": Lingua.t("O assalto falhou. A companhia recuou para longe das muralhas.") if assalto else Lingua.t("A guarnição desfez o acampamento. O cerco acabou.")})
		for u0 in eu.unidades:
			if u0["tipo"] == "general":
				u0["homens"] = maxi(int(u0["homens"]), 5)
		Cidades.depois_da_guarnicao(self, eles, assalto, vencedor == 0)
		_limpar(eu)
		return
	if inocente and atacaste:
		mudar_relacao(eles.lado, -40.0 if eles.classe != "hoste" else -60.0)
		_ev({"tipo": "fama", "lado": 1, "texto": Lingua.t("%s não te perdoa este ataque.") % Lingua.t(String(REINOS[eles.lado]["nome"]))})
	if vencedor == 0:
		vencidas += 1
		eu.vitorias += 1
		eu.descanso = 2.0
		var mortos := eles.homens_max() - eles.homens()
		var despojos := roundi((eles.ouro + mortos * 3.5) * float(DIF_MAPA[dif]["paga"]))
		Contas.por("despojos")
		eu.ouro += despojos
		var txt := Lingua.t("Despojos: %d de ouro") % despojos
		for k: String in eles.carga:
			var cabe := mini(int(eles.carga[k]), maxi(0, eu.porao() - eu.carregado()))
			if cabe > 0:
				eu.carga[k] = int(eu.carga.get(k, 0)) + cabe
				txt += Lingua.t(" e %d de %s") % [cabe, Lingua.t(String(Comercio.NOMES[k])).to_lower()]
		_ev({"tipo": "despojos", "texto": txt + "."})
		eles.ouro = 0
		# um navio inteiro pode ficar para ti
		if eu.no_mar and not eles.navios.is_empty() and eu.navios.size() < 6:
			var n: Dictionary = eles.navios[0]
			n["casco"] = maxi(12, int(int(Navios.TABELA[n["tipo"]]["casco"]) * 0.35))
			eu.navios.append(n)
			_ev({"tipo": "despojos", "texto": Lingua.t("Ficaste com um navio deles: %s «%s».") % [Lingua.t(String(Navios.TABELA[n["tipo"]]["nome"])).to_lower(), Lingua.t(String(n["nome"]))]})
		if not inocente:
			if eles.lado >= PIRATAS:
				var perto := povoacao_mais_perto(eu.x, eu.y, 0)
				if perto >= 0:
					mudar_relacao(int(pov[perto]["lado"]), 3.0)
			if jurado > 0:
				feitos_por_reino += 1
				mudar_relacao(jurado, 4.0 if eles.lado < PIRATAS else 2.0)
				_dar_feudo()
		if Dragao.e_covil(self, eles):
			hostes.erase(eles)
			Dragao.depois(self, true, vida_dragao)
			_limpar(eu)
			return
		if Covis.venceu(self, eles):
			hostes.erase(eles)
			_limpar(eu)
			return
		if Missoes.venceu(self, eles):
			hostes.erase(eles)
			_limpar(eu)
			return
		Trabalhos.venceu(self, eles)
		Cartas.venceu(self, eles)
		if eles.classe != "hoste" or float(eles.homens()) < eles.homens_max() * 0.4 or rng.randf() < 0.3 or (trabalho.get("feito", false) and int(trabalho.get("hoste", -1)) == eles.id):
			hostes.erase(eles)
			_ev({"tipo": "desfeita", "texto": Lingua.t("%s: desfeitos. Os que sobraram fugiram.") % Lingua.t(eles.nome)})
		else:
			eles.descanso = 14.0
			eles.ia_estado = "volta"
			var casa := povoacao_mais_perto(eles.x, eles.y, eles.lado, true)
			if casa >= 0:
				mandar_para_povoacao(eles, casa)
	else:
		if Dragao.e_covil(self, eles):
			Dragao.depois(self, false, maxf(8.0, vida_dragao))
		derrotas += 1
		eles.vitorias += 1
		eles.descanso = 5.0
		eu.descanso = 10.0
		var levaram := mini(roundi(eu.ouro * (0.15 if dia() <= 10 else 0.3)), maxi(0, eu.ouro - 40))
		Contas.por("roubo")
		eu.ouro -= levaram
		eles.ouro += levaram
		eu.carga.clear()
		# os companheiros escapam sempre, com uns poucos
		for u in eu.unidades:
			if u["tipo"] == "general":
				u["homens"] = maxi(int(u["homens"]), 5)
		if eu.no_mar:
			# o navio que se salva leva toda a gente que sobrou
			if eu.navios.is_empty():
				eu.navios.append(Navios.novo("barca", rng))
			while eu.homens() > eu.lugares():
				for u3 in eu.unidades:
					if u3["tipo"] != "general" and int(u3["homens"]) > 0:
						u3["homens"] = int(u3["homens"]) - 1
						break
		_fugir(eu)
		_ev({"tipo": "derrota", "lado": 1, "texto": Lingua.t("A companhia foi batida. Levaram-te %d de ouro e a carga.") % levaram})
	_limpar(eu)


## Quem serve bem um reino acaba por receber uma aldeia.
func _dar_feudo() -> void:
	if feitos_por_reino < 5 * (feudos.size() + 1) or relacao[jurado] < 20.0:
		return
	for i in _sitios(jurado, ["aldeia"]):
		if i not in feudos:
			feudos.append(i)
			_fixar(i)
			_ev({"tipo": "feudo", "texto": Lingua.t("Pelos teus feitos, deram-te %s! A renda é tua, e podes lá construir.") % Lingua.t(String(pov[i]["nome"]))})
			return


# ---------- trabalhos ----------

func aceitar(t: Dictionary) -> void:
	Trabalhos.aceitar(self, t)


## Ao chegar a uma povoação: entrega-se o que se trazia ou recebe-se a paga. Devolve o ouro ganho.
func acertar_trabalho(i: int) -> int:
	if not Trabalhos.pronto(self, i):
		return 0
	if trabalho["tipo"] == "abastecer":
		var eu := jogador()
		eu.carga[trabalho["bem"]] = int(eu.carga[trabalho["bem"]]) - int(trabalho["n"])
	gloria["pagas"] = int(gloria.get("pagas", 0)) + 1
	var o := roundi(int(trabalho["ouro"]) * float(DIF_MAPA[dif]["paga"]))
	Contas.por("trabalhos")
	jogador().ouro += o
	mudar_relacao(int(pov[i]["lado"]), 5.0)
	_ev({"tipo": "trabalho", "texto": Lingua.t("Trabalho feito: recebeste %d de ouro.") % o})
	trabalho = {}
	Herois.aprender(self, 14.0)
	Saber.juntar(self, "gov", 2.0)
	return o
