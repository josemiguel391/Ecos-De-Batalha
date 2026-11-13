class_name Mundo
extends RefCounted
## O mapa do mundo: as terras de Aldermar (a sul) e de Korvath (a norte), as povoações e as hostes que andam nelas.
##
## Só regras, nada de desenho (isso é scripts/jogo/mapa.gd). O tempo conta-se em horas de jogo;
## a 1× passa uma hora por segundo. Medidas em "passos", como na batalha, mas o mapa é muito maior.

const LARG := 4400.0
const ALT := 3000.0
const CEL := 40.0                        ## tamanho de cada quadrado da grelha dos caminhos
const ENCONTRO := 46.0                   ## a esta distância duas hostes inimigas encontram-se
const VISTA_IA := 520.0                  ## até onde uma hoste do computador repara na tua

const NOMES_LADO := ["Aldermar", "Korvath"]

const POVOACOES := [
	{"nome": "Torre de Aldermar", "tipo": "cidade", "lado": 0, "x": 2150.0, "y": 2560.0},
	{"nome": "Guarda do Vale", "tipo": "castelo", "lado": 0, "x": 850.0, "y": 2060.0},
	{"nome": "Atalaia de Ribamar", "tipo": "castelo", "lado": 0, "x": 3420.0, "y": 1930.0},
	{"nome": "Vale Fundo", "tipo": "aldeia", "lado": 0, "x": 1500.0, "y": 2360.0},
	{"nome": "Ribeira", "tipo": "aldeia", "lado": 0, "x": 2430.0, "y": 1840.0},
	{"nome": "Pedra Alta", "tipo": "aldeia", "lado": 0, "x": 3950.0, "y": 2460.0},
	{"nome": "Ponte Velha", "tipo": "aldeia", "lado": 0, "x": 1180.0, "y": 1720.0},
	{"nome": "Korvath", "tipo": "cidade", "lado": 1, "x": 2300.0, "y": 430.0},
	{"nome": "Cinzal", "tipo": "castelo", "lado": 1, "x": 3560.0, "y": 760.0},
	{"nome": "Charneca", "tipo": "aldeia", "lado": 1, "x": 1150.0, "y": 760.0},
	{"nome": "Norte Velho", "tipo": "aldeia", "lado": 1, "x": 640.0, "y": 1230.0},
	{"nome": "Gralha", "tipo": "aldeia", "lado": 1, "x": 2900.0, "y": 1160.0},
	{"nome": "Fojo", "tipo": "aldeia", "lado": 1, "x": 4020.0, "y": 1260.0},
]

## O terreno do mapa, no mesmo formato dos campos de batalha (ver cenarios.gd).
const TERRENO := {
	"colinas": [
		{"x": 620.0, "y": 600.0, "rx": 260.0, "ry": 160.0, "rot": 0.2, "h": 0.9},
		{"x": 1700.0, "y": 950.0, "rx": 300.0, "ry": 170.0, "rot": -0.1, "h": 1.0, "nome": "Montes de Cinza"},
		{"x": 3100.0, "y": 470.0, "rx": 280.0, "ry": 150.0, "rot": 0.15, "h": 0.8},
		{"x": 3900.0, "y": 1050.0, "rx": 240.0, "ry": 150.0, "rot": 0.0, "h": 0.9},
		{"x": 2300.0, "y": 500.0, "rx": 250.0, "ry": 140.0, "rot": 0.0, "h": 0.7},
		{"x": 500.0, "y": 2420.0, "rx": 220.0, "ry": 140.0, "rot": 0.1, "h": 0.7},
		{"x": 1880.0, "y": 2050.0, "rx": 260.0, "ry": 150.0, "rot": -0.2, "h": 0.8, "nome": "Outeiro da Gralha"},
		{"x": 2950.0, "y": 2520.0, "rx": 300.0, "ry": 170.0, "rot": 0.1, "h": 0.9},
		{"x": 3820.0, "y": 2120.0, "rx": 220.0, "ry": 130.0, "rot": 0.0, "h": 0.7},
		{"x": 1250.0, "y": 1950.0, "rx": 200.0, "ry": 110.0, "rot": 0.3, "h": 0.6},
		{"x": 4150.0, "y": 2750.0, "rx": 200.0, "ry": 120.0, "rot": 0.0, "h": 0.6},
		{"x": 2700.0, "y": 1350.0, "rx": 180.0, "ry": 100.0, "rot": 0.0, "h": 0.5},
	],
	"florestas": [
		{"x": 300.0, "y": 1080.0, "rx": 240.0, "ry": 170.0, "rot": 0.1, "nome": "Mata Negra"},
		{"x": 1450.0, "y": 300.0, "rx": 320.0, "ry": 160.0, "rot": 0.0, "nome": "Floresta de Korvath"},
		{"x": 2050.0, "y": 1250.0, "rx": 230.0, "ry": 130.0, "rot": 0.2},
		{"x": 3330.0, "y": 1100.0, "rx": 250.0, "ry": 140.0, "rot": -0.1, "nome": "Bosque do Corvo"},
		{"x": 4220.0, "y": 600.0, "rx": 210.0, "ry": 190.0, "rot": 0.0},
		{"x": 880.0, "y": 1370.0, "rx": 190.0, "ry": 100.0, "rot": 0.2},
		{"x": 700.0, "y": 2720.0, "rx": 260.0, "ry": 140.0, "rot": 0.0, "nome": "Bosque Velho"},
		{"x": 1650.0, "y": 2760.0, "rx": 240.0, "ry": 120.0, "rot": 0.1},
		{"x": 2650.0, "y": 2150.0, "rx": 240.0, "ry": 140.0, "rot": -0.2, "nome": "Mata do Lobo"},
		{"x": 3500.0, "y": 2680.0, "rx": 220.0, "ry": 130.0, "rot": 0.0},
		{"x": 4250.0, "y": 1880.0, "rx": 190.0, "ry": 220.0, "rot": 0.0},
		{"x": 3050.0, "y": 1850.0, "rx": 170.0, "ry": 100.0, "rot": 0.3},
		{"x": 2750.0, "y": 280.0, "rx": 180.0, "ry": 110.0, "rot": 0.0},
		{"x": 160.0, "y": 2000.0, "rx": 190.0, "ry": 240.0, "rot": 0.0},
		{"x": 3820.0, "y": 340.0, "rx": 200.0, "ry": 120.0, "rot": 0.1},
		{"x": 1080.0, "y": 2330.0, "rx": 140.0, "ry": 90.0, "rot": 0.0},
	],
	"rio": {
		"largura": 70.0, "nome": "Rio Corvo",
		"pontos": [Vector2(-120, 1560), Vector2(400, 1500), Vector2(800, 1585), Vector2(1180, 1525), Vector2(1500, 1450),
			Vector2(1900, 1500), Vector2(2300, 1590), Vector2(2650, 1545), Vector2(3000, 1450), Vector2(3400, 1480),
			Vector2(3760, 1565), Vector2(4100, 1500), Vector2(4520, 1460)],
		"vaus": [
			{"x": 1180.0, "y": 1525.0, "r": 46.0, "nome": "Ponte Velha", "ponte": true},
			{"x": 2650.0, "y": 1545.0, "r": 64.0, "nome": "Vau do Corvo"},
			{"x": 3760.0, "y": 1565.0, "r": 64.0, "nome": "Vau dos Afogados"},
		],
	},
	"ecos": [],
}

## Estradas: cada uma é uma linha de pontos. Só servem para andar mais depressa (e para a vista).
const ESTRADAS := [
	[Vector2(2150, 2560), Vector2(1820, 2460), Vector2(1500, 2360), Vector2(1200, 2210), Vector2(850, 2060)],
	[Vector2(1500, 2360), Vector2(1330, 2030), Vector2(1180, 1720), Vector2(1180, 1525), Vector2(1170, 1200), Vector2(1150, 760), Vector2(1700, 560), Vector2(2300, 430)],
	[Vector2(2150, 2560), Vector2(2300, 2200), Vector2(2430, 1840), Vector2(2650, 1545), Vector2(2800, 1300), Vector2(2900, 1160), Vector2(2620, 800), Vector2(2300, 430)],
	[Vector2(2430, 1840), Vector2(2980, 1960), Vector2(3420, 1930), Vector2(3700, 2220), Vector2(3950, 2460)],
	[Vector2(2900, 1160), Vector2(3250, 920), Vector2(3560, 760), Vector2(3800, 1000), Vector2(4020, 1260)],
	[Vector2(4020, 1260), Vector2(3820, 1400), Vector2(3760, 1565), Vector2(3600, 1760), Vector2(3420, 1930)],
	[Vector2(1150, 760), Vector2(850, 1000), Vector2(640, 1230)],
]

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
var _grelha := AStarGrid2D.new()
var _prox_hoste := 0
var _prox_reforco := 60.0                ## daqui a quantas horas Korvath junta uma hoste nova


static func criar(semente: int) -> Mundo:
	var m := Mundo.new()
	m.rng.seed = semente
	m.terreno = Terreno.criar({"terreno": TERRENO})
	for p: Dictionary in POVOACOES:
		var c := p.duplicate()
		c["saque"] = 0.0
		m.pov.append(c)
	for e: Array in ESTRADAS:
		m.estradas.append(PackedVector2Array(e))
	m._fazer_grelha()
	# a tua hoste, na Torre de Aldermar
	m.nova_hoste(0, "Hoste de Aldermar", 2150.0, 2500.0,
		[["lanceiros", 0], ["pesada", 0], ["lanceiros", 1], ["lanceiros", 2], ["arqueiros", 0], ["arqueiros", 1], ["cavalaria", 0], ["cavalaria", 1], ["general", 0]])
	# a hoste grande de Korvath, à espera na cidade
	var grande := m.nova_hoste(1, "Hoste de Korvath", 2300.0, 520.0,
		[["levas", 0], ["lanceiros", 0], ["pesada", 0], ["lanceiros", 1], ["levas", 1], ["arqueiros", 0], ["arqueiros", 1], ["cavalaria", 0], ["cavalaria", 1], ["general", 0]])
	grande.ia_estado = "guarda"
	grande.ia_espera = 52.0
	# dois bandos a saquear as tuas terras
	var bando := m.nova_hoste(1, "Saqueadores da Gralha", 2820.0, 1260.0, [["levas", 2], ["levas", 0], ["arqueiros", 1], ["cavalaria", 1], ["general", 1]])
	bando.ia_estado = "saque"
	var lobos := m.nova_hoste(1, "Lobos do Norte", 3640.0, 900.0, [["cavalaria", 0], ["levas", 1], ["arqueiros", 0], ["general", 1]])
	lobos.ia_estado = "saque"
	lobos.ia_espera = 10.0
	return m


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


## Quanto custa andar por aqui (1 = estrada; mais é mais lento). -1 = não se passa.
func custo(x: float, y: float) -> float:
	if x < 30.0 or y < 30.0 or x > LARG - 30.0 or y > ALT - 30.0:
		return -1.0
	var ag := terreno.agua(x, y)
	if ag == 2:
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
	_procurar_encontros()


func _andar(h: Hoste, dt: float) -> void:
	h.descanso = maxf(0.0, h.descanso - dt)
	if h.alvo_hoste >= 0:
		var alvo := hoste(h.alvo_hoste)
		if alvo == null or not alvo.viva():
			h.alvo_hoste = -1
			h.caminho = PackedVector2Array()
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
			if h.lado == int(p["lado"]) or h.a_andar:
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
	_prox_reforco = 72.0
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
	_ev({"tipo": "nova", "texto": Lingua.t("Korvath juntou uma hoste nova em %s.") % Lingua.t(String(casa["nome"])), "nome": String(casa["nome"])})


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
		_ev({"tipo": "ataque", "texto": Lingua.t("A hoste grande de Korvath saiu da cidade e vem a caminho da Torre de Aldermar!")})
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
func recuar() -> void:
	var eu := hoste(int(encontro["a"]))
	var eles := hoste(int(encontro["b"]))
	encontro = {}
	if eu == null:
		return
	var perdas := 0
	for u in eu.unidades:
		var tira := int(float(u["homens"]) * rng.randf_range(0.04, 0.12))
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
