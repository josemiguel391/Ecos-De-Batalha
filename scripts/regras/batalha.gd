class_name Batalha
extends RefCounted
## Uma batalha: o estado todo e as regras que a fazem avançar.
## Não desenha nada nem sabe de rato ou teclado, por isso pode correr sozinha (ver scripts/testes/simular.gd).
##
## Ordem de leitura sugerida: passo() no fim do ficheiro mostra o que acontece em cada instante.

# ---------- números de equilíbrio ----------
const K_CORPO := 0.07         ## baixas por combatente por segundo, antes de modificadores
const ARM_CORPO := 0.6         ## quanto a armadura protege corpo a corpo
const K_FLECHAS := 0.07        ## baixas por arqueiro por salva
const ARM_FLECHAS := 0.8       ## quanto a armadura protege das flechas
const MORAL_POR_PCT := 1.1     ## moral perdida por cada 1% de baixas
const CONTACTO := 3.0          ## distância a que duas unidades estão em combate
const DT_IA := 0.4             ## de quanto em quanto tempo o inimigo repensa
## O que cada chão faz: quanto cansa e quanto trava quem anda a pé e a cavalo.
const TERRAS := [
	{"cansa": 1.0, "pe": 1.0, "cavalo": 1.0}, {"cansa": 1.3, "pe": 0.88, "cavalo": 0.84}, {"cansa": 1.1, "pe": 0.97, "cavalo": 0.94}, {"cansa": 1.2, "pe": 0.93, "cavalo": 0.80},
	{"cansa": 1.0, "pe": 1.0, "cavalo": 1.0}, {"cansa": 1.05, "pe": 1.0, "cavalo": 1.0}, {"cansa": 1.12, "pe": 0.96, "cavalo": 0.90}, {"cansa": 0.95, "pe": 1.0, "cavalo": 1.06}]
## O que cada tempo faz: alcance e força das flechas, passo, cansaço e carga da cavalaria (lama).
const CEUS := {
	"limpo": {"alcance": 1.0, "tiro": 1.0, "passo": 1.0, "cansa": 1.0, "carga": 1.0},
	"chuva": {"alcance": 0.88, "tiro": 0.72, "passo": 0.95, "cansa": 1.08, "carga": 0.82},
	"trovoada": {"alcance": 0.76, "tiro": 0.52, "passo": 0.90, "cansa": 1.15, "carga": 0.68},
	"neve": {"alcance": 0.90, "tiro": 0.82, "passo": 0.96, "cansa": 1.10, "carga": 0.9},
	"nevao": {"alcance": 0.60, "tiro": 0.50, "passo": 0.86, "cansa": 1.30, "carga": 0.75},
	"areia": {"alcance": 0.50, "tiro": 0.45, "passo": 0.90, "cansa": 1.22, "carga": 0.85},
	"cinza": {"alcance": 0.75, "tiro": 0.80, "passo": 1.0, "cansa": 1.15, "carga": 1.0},
	"nevoeiro": {"alcance": 0.58, "tiro": 0.90, "passo": 1.0, "cansa": 1.0, "carga": 1.0},
}
var terra := 0
var maquinas: Array[Dictionary] = []    ## aríetes, torres, escadas e trabucos de um assalto (ver Maquinas)
var oleo: Array[Dictionary] = []        ## caldeirões em cima da muralha
var desespero := 0.0
var poderes: Array = []                 ## os dos teus companheiros (ver Poderes)
var feiticos: Array[Dictionary] = []    ## os que estão a cair e o chão que arde (ver Magia)
var reforcos: Array[Dictionary] = []    ## o que esses poderes mudaram e até quando
var fera := {}                          ## o dragão, se houver (ver Fera)
var pedras: Array[Dictionary] = []      ## pedras dos trabucos que vão no ar
var ceu := "limpo"
var noite := 0.0                        ## 0 de dia, 1 de noite fechada
var emboscada := -1                     ## que lado caiu em cima do outro às escuras (-1 = nenhum)
var alarme := false                     ## já alguém gritou
var fogos: Array[Vector2] = []          ## as fogueiras do acampamento (no campo): quem lhes está perto vê-se
var _prox_vista := 0.0

const PREF_FLECHAS := {"cavalaria": 1.25, "general": 1.1, "arqueiros": 1.15, "levas": 1.1, "lanceiros": 1.0, "pesada": 0.75}

var cen := {}
var larg := 1800.0
var alt := 950.0
var terreno: Terreno
var dif := {}
var unidades: Array[Unidade] = []
var vivas: Array[Unidade] = []       ## as que ainda estão no campo (refeita a cada passo)
var tempo := 0.0
var comecou := false
var discurso := ""             ## o que se disse à hoste (ver Discurso)
var estandartes := [0, 0]      ## quantos estandartes tomou cada lado
var acabou := false
var vencedor := -1
var t_fim := 0.0                     ## tempo de jogo em que a batalha se decidiu
var depois_fim := 0.0                ## segundos passados desde aí
var fim_x := 0.0                     ## onde a hoste vencida quebrou (para o eco)
var fim_y := 0.0
var eventos: Array[Dictionary] = []  ## o que aconteceu, para o ecrã mostrar; quem desenha esvazia isto
var salvas: Array[Dictionary] = []   ## flechas no ar
var pares := {}
var rng := RandomNumberGenerator.new()
var perdas := [0, 0]
var homens_inicio := [0, 0]
var colapso := [false, false]
var generais: Array[Unidade] = [null, null]
var general_caiu := [false, false]
var ia: Array[IA] = [null, null]
var prox_verif := 0.5

# resultados de funções de geometria (guardados aqui para não criar objetos a cada instante)
var _cd := 0.0
var _cax := 0.0
var _cay := 0.0
var _cbx := 0.0
var _cby := 0.0
var _mx := 0.0
var _my := 0.0
var _m_contorna := false
var _m_espera := false
var _vau_x := 0.0
var _vau_y := 0.0


## Opções: "dificuldade" (0 a 2), "semente", "ecos" (da crónica), "ia_jogador" ("atacar"/"defender" para o
## computador jogar também pelo jogador), "sem_ia" (ninguém pensa: para testes), "postura_inimigo".
static func criar(cenario: Dictionary, opcoes: Dictionary = {}) -> Batalha:
	var b := Batalha.new()
	b.cen = cenario
	var tam: Vector2 = cenario["tamanho"]
	b.larg = tam.x
	b.alt = tam.y
	b.terreno = Terreno.criar(cenario, opcoes.get("ecos", []))
	b.terra = int(cenario.get("terra", 0))
	for q: Dictionary in cenario.get("maquinas", []):
		b.maquinas.append(q.duplicate())
	for o: Dictionary in cenario.get("oleo", []):
		b.oleo.append(o.duplicate())
	if cenario.has("fera"):
		b.fera = Fera.nova(float(cenario["fera"]))
	b.ceu = String(cenario.get("ceu", "limpo"))
	b.noite = float(cenario.get("noite", 0.0))
	b.emboscada = int(cenario.get("emboscada", -1))
	for fg: Vector2 in cenario.get("fogos", []):
		b.fogos.append(fg)
	for pd: Dictionary in cenario.get("poderes", []):
		b.poderes.append(pd.duplicate())
	b.dif = Cenarios.DIFICULDADES[int(opcoes.get("dificuldade", 1))]
	b.rng.seed = int(opcoes.get("semente", 12345))
	for lado in 2:
		for spec: Dictionary in cenario["exercitos"][lado]:
			var u := b._criar_unidade(spec, lado)
			b.unidades.append(u)
			b.homens_inicio[lado] += u.homens
			if u.e_general:
				b.generais[lado] = u
	for u2 in b.unidades:
		b._ler_terreno(u2)
	if not opcoes.get("sem_ia", false):
		var postura := String(opcoes.get("postura_inimigo", cenario["ia"]["postura"]))
		b.ia[1] = IA.new(b, 1, postura, int(b.dif["id"]))
	var ia_jog := String(opcoes.get("ia_jogador", ""))
	if ia_jog != "":
		b.ia[0] = IA.new(b, 0, ia_jog, int(opcoes.get("nivel_jogador", 1)))
	return b


func _criar_unidade(spec: Dictionary, lado: int) -> Unidade:
	var t := Tipos.de(spec["tipo"])
	var u := Unidade.new()
	var mult := float(dif["homens"]) if lado == 1 else 1.0
	u.id = unidades.size()
	u.lado = lado
	u.tipo = t
	u.nome = Lingua.t(String(spec.get("nome", t.nome)))
	u.homens = maxi(6, roundi(t.homens * mult))
	u.homens_max = u.homens
	if spec.has("homens"):
		# vinda do mapa: a unidade traz os homens que lhe sobram (e conta-se a partir do tamanho cheio)
		u.homens = maxi(4, int(spec["homens"]))
		u.homens_max = maxi(u.homens, int(spec.get("max", u.homens)))
	u.dir = float(spec.get("dir", frente_do_lado(lado)))
	u.dir_espera = u.dir
	u.x = float(spec["x"])
	if spec.get("margem", false) and terreno.tem_rio:
		var sinal := -1.0 if lado == 1 else 1.0
		u.y = terreno.rio_y(u.x) + sinal * (terreno.rio_larg / 2.0 + t.fileiras * t.esp_y / 2.0 + 4.0)
	else:
		u.y = float(spec["y"])
	u.moral = t.moral + (float(dif["moral"]) if lado == 1 else float(dif.get("moral_tua", 0.0)))
	# o que vem de fora do campo: armas da forja, bênçãos, medo
	var ef: Dictionary = (cen.get("efeitos", [{}, {}]) as Array)[lado]
	u.moral += float(ef.get("moral", 0.0))
	u.mult_golpe = (1.0 + 0.06 * int(spec.get("aco", 0))) * float(ef.get("golpe", 1.0))
	u.mult_guarda = (1.0 + 0.05 * int(spec.get("aco", 0))) * float(ef.get("guarda", 1.0))
	u.cacado = float(spec.get("cacado", 1.0))
	u.moral_base = u.moral
	u.flechas = t.flechas
	u.recarga = rng.randf() * t.recarga
	u.dir_fuga = u.dir + PI
	u.e_general = t.papel == "general"
	u.papel = t.papel
	u.atira = t.alcance > 0.0
	u.reserva = spec.get("reserva", false)
	u.ref = int(spec.get("ref", -1))
	u.tochas = noite > 0.5 and bool(spec.get("tochas", true)) and not t.colosso
	u.a_dormir = float(spec.get("dorme", 0.0))
	for v: Dictionary in spec.get("vets", []):
		u.vets.append(v)
		u.mult_golpe *= 1.0 + float(v["dom"]["golpe"])
		u.mult_guarda *= 1.0 + float(v["dom"]["guarda"])
		u.moral += float(v["dom"]["moral"])
	u.moral_base = u.moral
	forma(u)
	return u


func comecar() -> void:
	comecou = true


## Desfaz as ligações circulares entre objetos, para o motor poder libertar a memória.
## Chamar quando se larga uma batalha.
func libertar() -> void:
	for u in unidades:
		u.contactos.clear()
		u.ordem = null
		u.fila.clear()
	for s in 2:
		if ia[s] != null:
			ia[s].b = null
		ia[s] = null
		generais[s] = null
	vivas.clear()


func _ev(d: Dictionary) -> void:
	d["t"] = tempo
	eventos.append(d)
	if eventos.size() > 600:
		eventos = eventos.slice(300)


# ---------- forma e leitura do terreno ----------

## Recalcula a forma da formação a partir dos homens que restam.
func forma(u: Unidade) -> void:
	var t := u.tipo
	var figs := maxi(1, ceili(u.homens / t.por_figura))
	u.figuras = figs
	if u.estado == Unidade.FUGA:
		var r := clampf(sqrt(float(figs)) * 4.4, 8.0, 38.0)
		u.meia_larg = r
		u.meia_prof = r
		u.seg = 0.0
		u.raio = r
		u.colunas = ceili(sqrt(float(figs)))
		u.fileiras = u.colunas
		return
	if u.quadrado:
		# um bloco tão largo como fundo, virado para todos os lados
		var k := ceili(sqrt(float(figs)))
		u.colunas = k
		u.fileiras = ceili(float(figs) / k)
		u.meia_larg = k * t.esp_x * 0.9 / 2.0
		u.meia_prof = u.fileiras * t.esp_y * 0.9 / 2.0
		u.raio = maxf(u.meia_larg, u.meia_prof) + 1.5
		u.seg = 0.0
		return
	if u.cunha:
		# filas de 2, 4, 6... bonecos: estreita à frente, larga atrás
		var r := maxi(1, ceili((-1.0 + sqrt(1.0 + 4.0 * figs)) / 2.0))
		u.fileiras = r
		u.colunas = r + 1
		u.meia_larg = r * t.esp_x * 0.6
		u.meia_prof = r * t.esp_y / 2.0
		u.raio = u.meia_prof + 1.5
		u.seg = maxf(0.0, u.meia_larg - u.meia_prof)
		return
	if t.colosso:
		# um corpo só: não encolhe com a vida que perde
		u.colunas = 3
		u.fileiras = 2
		u.meia_larg = 27.0
		u.meia_prof = 18.0
		u.raio = 19.5
		u.seg = 9.0
		return
	var fundo := mini(t.fileiras, figs)
	var cols := ceili(float(figs) / fundo)
	u.colunas = cols
	u.fileiras = fundo
	u.meia_larg = cols * t.esp_x * (0.84 if u.parede else 1.0) / 2.0
	u.meia_prof = fundo * t.esp_y * (0.9 if u.parede else 1.0) / 2.0
	u.raio = u.meia_prof + 1.5
	u.seg = maxf(0.0, u.meia_larg - u.meia_prof)


## Quantos homens conseguem bater-se pela frente.
func _combatentes_frente(u: Unidade) -> float:
	if u.tipo.colosso:
		return 22.0 + 10.0 * float(u.homens) / u.homens_max if u.papel != "tiro" else 8.0
	return minf(u.homens, u.colunas * u.tipo.por_figura * 0.8 + 2.0)


func _mult_folego(u: Unidade) -> float:
	return 0.72 + 0.28 * clampf(u.folego / 100.0, 0.0, 1.0)


func _ler_terreno(u: Unidade) -> void:
	var t := terreno
	u.t_altura = t.altura(u.x, u.y) if not t.colinas.is_empty() else 0.0
	u.t_floresta = t.na_floresta(u.x, u.y) if not t.florestas.is_empty() else false
	u.t_agua = t.agua(u.x, u.y) if u.tipo.chave != "grifo" else 0          # o grifo passa por cima
	u.t_lama = t.lama(u.x, u.y) if not t.lamas.is_empty() else 0.0
	if t.ecos.is_empty():
		u.t_eco = {}
	else:
		u.t_eco = t.eco_em(u.x, u.y, u.lado)


# ---------- moral ----------

## A unidade está dentro da presença do seu general?
func em_aura(u: Unidade) -> bool:
	var g := generais[u.lado]
	if g == null or g.estado != Unidade.OK or not g.general_vivo:
		return false
	var dx := g.x - u.x
	var dy := g.y - u.y
	return dx * dx + dy * dy <= g.tipo.aura * g.tipo.aura


## Até onde a moral consegue recuperar: desce com as baixas, o cansaço e o mau terreno.
func teto_moral(u: Unidade) -> float:
	var c := u.moral_base - (1.0 - float(u.homens) / u.homens_max) * 45.0 - u.reagrupou * 12.0
	if em_aura(u):
		c += 6.0
	if not u.t_eco.is_empty():
		c += 8.0 if u.t_eco["tipo"] == "bom" else -12.0
	if u.t_altura > 0.3:
		c += 3.0
	if u.folego < 20.0:
		c -= 6.0
	if u.t_agua == 2:
		c -= 10.0
	if u.quadrado:
		c += 4.0
	return maxf(c, 15.0)


## Por quanto se multiplica um abalo: disciplina, general e ecos amortecem-no.
func _resistencia(u: Unidade) -> float:
	var r := 1.0 - u.tipo.disciplina * 0.45
	if em_aura(u):
		r *= 0.75
	if not u.t_eco.is_empty():
		r *= 0.7 if u.t_eco["tipo"] == "bom" else 1.35
	return r


func _abalo(u: Unidade, quanto: float, motivo: String = "") -> void:
	if u.estado != Unidade.OK or quanto <= 0.0:
		return
	u.moral -= quanto * _resistencia(u)
	if motivo != "" and quanto * _resistencia(u) >= 3.0:
		u.motivo = motivo
		u.t_motivo = tempo


## Alcance dos arqueiros de u (contra "alvo", se for dado: do alto atira-se mais longe).
func alcance(u: Unidade, alvo: Unidade = null) -> float:
	var a := u.tipo.alcance * float(CEUS[ceu]["alcance"])
	if noite > 0.5:
		# às escuras só se acerta em quem tem luz
		a *= 0.55 if alvo != null and not alvo.tochas and not alvo.a_luz and tempo >= alvo.acesa_ate and not alvo.em_combate else 0.85
	if alvo != null:
		var dh := u.t_altura - alvo.t_altura
		if dh > 0.12:
			a += 30.0
		elif dh < -0.12:
			a -= 30.0
	if u.t_floresta:
		a *= 0.85
	return a


# ---------- geometria ----------

static func _dif_ang(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


static func _virar(u: Unidade, alvo: float, ritmo: float, dt: float) -> void:
	var d := _dif_ang(alvo, u.dir)
	var m := ritmo * dt
	u.dir = wrapf(u.dir + clampf(d, -m, m), -PI, PI)


static func dist(a: Unidade, b: Unidade) -> float:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return sqrt(dx * dx + dy * dy)


static func frente_do_lado(lado: int) -> float:
	return -PI / 2.0 if lado == 0 else PI / 2.0


## Pontos mais próximos entre dois segmentos. Resultado em _cd, _cax, _cay, _cbx, _cby.
func _seg_seg(p1x: float, p1y: float, q1x: float, q1y: float, p2x: float, p2y: float, q2x: float, q2y: float) -> void:
	var d1x := q1x - p1x
	var d1y := q1y - p1y
	var d2x := q2x - p2x
	var d2y := q2y - p2y
	var rx := p1x - p2x
	var ry := p1y - p2y
	var a := d1x * d1x + d1y * d1y
	var e := d2x * d2x + d2y * d2y
	var f := d2x * rx + d2y * ry
	var s := 0.0
	var t := 0.0
	var eps := 1e-9
	if a <= eps and e <= eps:
		pass
	elif a <= eps:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1x * rx + d1y * ry
		if e <= eps:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var bb := d1x * d2x + d1y * d2y
			var den := a * e - bb * bb
			s = clampf((bb * f - c * e) / den, 0.0, 1.0) if den > eps else 0.5
			t = (bb * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((bb - c) / a, 0.0, 1.0)
	_cax = p1x + d1x * s
	_cay = p1y + d1y * s
	_cbx = p2x + d2x * t
	_cby = p2y + d2y * t
	var dx := _cbx - _cax
	var dy := _cby - _cay
	_cd = sqrt(dx * dx + dy * dy)


## Cada formação é tratada como uma "cápsula": a linha da frente com um raio à volta.
func _dist_capsulas(a: Unidade, b: Unidade) -> void:
	var alx := -sin(a.dir) * a.seg
	var aly := cos(a.dir) * a.seg
	var blx := -sin(b.dir) * b.seg
	var bly := cos(b.dir) * b.seg
	_seg_seg(a.x - alx, a.y - aly, a.x + alx, a.y + aly, b.x - blx, b.y - bly, b.x + blx, b.y + bly)


## Espaço livre entre duas unidades (negativo se estão sobrepostas).
func folga(a: Unidade, b: Unidade) -> float:
	_dist_capsulas(a, b)
	return _cd - a.raio - b.raio


func _mais_perto_em(t: Unidade, x: float, y: float) -> Vector2:
	var lx := -sin(t.dir)
	var ly := cos(t.dir)
	var k := clampf((x - t.x) * lx + (y - t.y) * ly, -t.seg, t.seg)
	return Vector2(t.x + lx * k, t.y + ly * k)


## De que lado de "def" fica o ponto (ax, ay), medido pelo centro. Serve para planear.
func zona_de(def: Unidade, ax: float, ay: float) -> int:
	if def.estado == Unidade.FUGA:
		return Contacto.RETAGUARDA
	if def.quadrado:
		return Contacto.FRENTE
	var dx := ax - def.x
	var dy := ay - def.y
	var c := cos(def.dir)
	var s := sin(def.dir)
	var f := dx * c + dy * s
	var l := absf(-dx * s + dy * c)
	var hw := def.meia_larg
	if f >= 0.0:
		return Contacto.FRENTE if l <= hw + f * 1.1 + 6.0 else Contacto.FLANCO
	return Contacto.RETAGUARDA if l <= hw - f * 1.1 + 6.0 else Contacto.FLANCO


## Zona do contacto vista por quem defende; (nx, ny) aponta do defensor para o atacante.
func _zona_normal(def: Unidade, nx: float, ny: float) -> int:
	if def.estado == Unidade.FUGA:
		return Contacto.RETAGUARDA
	if def.quadrado:
		return Contacto.FRENTE       # o quadrado não tem flancos
	var d := nx * cos(def.dir) + ny * sin(def.dir)
	if d > 0.55:
		return Contacto.FRENTE       # até uns 55 graus da frente ainda conta como frente
	if d < -0.5:
		return Contacto.RETAGUARDA
	return Contacto.FLANCO


## Que parte da minha frente é ocupada pelo inimigo "o".
func _fracao_frente(eu: Unidade, o: Unidade) -> float:
	if eu.quadrado:
		return 1.0
	var lx := -sin(eu.dir)
	var ly := cos(eu.dir)
	var c := (o.x - eu.x) * lx + (o.y - eu.y) * ly
	var ext := o.raio
	if o.estado != Unidade.FUGA:
		ext = absf(-sin(o.dir) * lx + cos(o.dir) * ly) * o.meia_larg + absf(cos(o.dir) * lx + sin(o.dir) * ly) * o.meia_prof
	var a := maxf(-eu.meia_larg, c - ext - 10.0)
	var bb := minf(eu.meia_larg, c + ext + 10.0)
	var den := 2.0 * eu.meia_larg
	if den <= 0.0:
		den = 1.0
	return clampf((bb - a) / den, 0.12, 1.0)


## De que lado do alvo estou, medido como o contacto vai medir: 1 = mesmo à frente, 0 = de lado, -1 = atrás.
func lado_de_ataque(t: Unidade, x: float, y: float) -> float:
	var p := _mais_perto_em(t, x, y)
	var dx := x - p.x
	var dy := y - p.y
	var l := sqrt(dx * dx + dy * dy)
	if l == 0.0:
		l = 1.0
	return (dx * cos(t.dir) + dy * sin(t.dir)) / l


## Ponto de onde se entra pelo flanco de "e" (e, com "fundo", também o ponto atrás dele).
func ponto_flanco(u: Unidade, e: Unidade, fundo: bool) -> Dictionary:
	var fx := cos(e.dir)
	var fy := sin(e.dir)
	var lx := -fy
	var ly := fx
	var s := 1.0 if ((u.x - e.x) * lx + (u.y - e.y) * ly) >= 0.0 else -1.0
	var px := e.x + lx * s * (e.meia_larg + 145.0) - fx * 20.0
	var py := e.y + ly * s * (e.meia_larg + 145.0) - fy * 20.0
	if px < 40.0 or px > larg - 40.0 or py < 40.0 or py > alt - 40.0:
		s = -s
		px = e.x + lx * s * (e.meia_larg + 145.0) - fx * 20.0
		py = e.y + ly * s * (e.meia_larg + 145.0) - fy * 20.0
	var out := {"x": px, "y": py}
	if fundo:
		out["rx"] = e.x - fx * (e.meia_prof + 125.0) + lx * s * e.meia_larg * 0.3
		out["ry"] = e.y - fy * (e.meia_prof + 125.0) + ly * s * e.meia_larg * 0.3
	return out


# ---------- ordens ----------

func pode_receber_ordens(u: Unidade) -> bool:
	return u.estado == Unidade.OK and u.descontrolo <= 0.0


func mandar_mover(u: Unidade, x: float, y: float, tem_frente: bool = false, frente: float = 0.0, a_correr: bool = false, em_fila: bool = false) -> bool:
	if not pode_receber_ordens(u):
		return false
	var o := Ordem.mover(clampf(x, 24.0, larg - 24.0), clampf(y, 24.0, alt - 24.0), tem_frente, frente, a_correr)
	if em_fila and u.ordem != null:
		u.fila.append(o)
	else:
		u.ordem = o
		u.fila.clear()
	return true


func mandar_atacar(u: Unidade, id_alvo: int, a_correr: bool = false, em_fila: bool = false) -> bool:
	if not pode_receber_ordens(u):
		return false
	if id_alvo < 0 or id_alvo >= unidades.size():
		return false
	var t := unidades[id_alvo]
	if t.lado == u.lado or t.estado == Unidade.FORA:
		return false
	var o := Ordem.atacar(id_alvo, a_correr, t.estado == Unidade.FUGA)
	if em_fila and u.ordem != null:
		u.fila.append(o)
	else:
		u.ordem = o
		u.fila.clear()
	return true


func mandar_parar(u: Unidade) -> bool:
	if not pode_receber_ordens(u):
		return false
	u.ordem = null
	u.fila.clear()
	u.dir_espera = u.dir
	return true


## Muda a formação (Unidade.LINHA, PAREDE, QUADRADO ou CUNHA), se este tipo de tropa a souber fazer.
func mudar_formacao(u: Unidade, f: int) -> bool:
	if u.estado != Unidade.OK:
		return false
	var t := u.tipo
	if (f == Unidade.PAREDE and not t.parede) or (f == Unidade.QUADRADO and not t.quadrado) or (f == Unidade.CUNHA and not t.cunha):
		return false
	if u.formacao == f:
		return true
	_por_formacao(u, f)
	u.desordem = maxf(u.desordem, 1.5)      # mudar de formação desorganiza por um momento
	return true


func _por_formacao(u: Unidade, f: int) -> void:
	u.formacao = f
	u.parede = f == Unidade.PAREDE
	u.quadrado = f == Unidade.QUADRADO
	u.cunha = f == Unidade.CUNHA
	forma(u)


func por_parede(u: Unidade, ligar: bool) -> bool:
	if not u.tipo.parede:
		return false
	return mudar_formacao(u, Unidade.PAREDE if ligar else Unidade.LINHA)


func mudar_postura(u: Unidade, p: int) -> void:
	u.postura = p
	if p != Unidade.AGRESSIVA and u.ordem != null and u.ordem.automatica:
		u.ordem = null


func _proxima_ordem(u: Unidade) -> void:
	if u.fila.is_empty():
		u.ordem = null
	else:
		u.ordem = u.fila.pop_front()


## Para onde uma unidade se vira quando chega e ninguém lhe disse nada: para o inimigo.
func direcao_padrao(u: Unidade) -> float:
	var cx := 0.0
	var cy := 0.0
	var n := 0
	for e in unidades:
		if e.lado != u.lado and e.estado == Unidade.OK:
			cx += e.x
			cy += e.y
			n += 1
	var fd := frente_do_lado(u.lado)
	if n == 0:
		return fd
	var para := atan2(cy / n - u.y, cx / n - u.x)
	return fd if absf(_dif_ang(para, fd)) < 1.05 else para


# ---------- para onde aponta quem ataca ----------

## Que parte da frente de "t" já está ocupada (ou prestes a estar) por amigos de "u".
func _frente_ocupada(u: Unidade, t: Unidade) -> float:
	var occ := 0.0
	for c in t.contactos:
		if c.o != u and c.o.lado == u.lado and c.o.estado == Unidade.OK and c.zona_em_mim == Contacto.FRENTE:
			occ += c.frac
	if occ >= 0.75:
		return occ
	var du := dist(u, t)
	for f in vivas:
		if f == u or f.lado != u.lado or f.estado != Unidade.OK or f.em_combate:
			continue
		var o := f.ordem
		if o == null or o.tipo != Ordem.ATACAR or o.alvo != t.id:
			continue
		if f.atira and f.flechas > 0 and not f.suster_fogo:
			continue
		if dist(f, t) < du - 5.0 and zona_de(t, f.x, f.y) == Contacto.FRENTE:
			occ += minf(1.0, f.meia_larg / maxf(t.meia_larg, 1.0))
	return occ


## Ao centro se a frente do alvo está livre, à ponta mais próxima se está meio ocupada,
## e à volta pelo flanco se já está cheia. Resultado em _mx, _my, _m_contorna, _m_espera.
func _mira(u: Unidade, t: Unidade) -> void:
	_m_contorna = false
	_m_espera = false
	if t.estado == Unidade.OK:
		var d := lado_de_ataque(t, u.x, u.y)
		if d > 0.15:
			var occ := _frente_ocupada(u, t)
			if occ >= 0.75:
				var fp := ponto_flanco(u, t, false)
				if not terreno.tem_rio or terreno.agua(fp["x"], fp["y"]) != 2:
					_mx = fp["x"]
					_my = fp["y"]
					_m_contorna = true
					return
				var q := _mais_perto_em(t, u.x, u.y)   # sem espaço para contornar: espera atrás de quem lá está
				_mx = q.x
				_my = q.y
				_m_espera = true
				return
			if occ < 0.3 and d > 0.42:
				var lx := -sin(t.dir)
				var ly := cos(t.dir)
				var sala := maxf(0.0, t.meia_larg - u.meia_larg)
				var k := clampf((u.x - t.x) * lx + (u.y - t.y) * ly, -sala, sala)
				_mx = t.x + lx * k
				_my = t.y + ly * k
				return
	var p := _mais_perto_em(t, u.x, u.y)
	_mx = p.x
	_my = p.y


## O rio só se passa a vau. Quem tem ordem para a outra margem vai primeiro à entrada do vau mais em conta,
## atravessa a direito e só depois segue. Devolve true (e o ponto em _vau_x, _vau_y) se há desvio a fazer.
func _rota_vau(u: Unidade, tx: float, ty: float) -> bool:
	var tr := terreno
	if not tr.tem_rio or tr.vaus.is_empty() or u.t_agua == 2 or u.tipo.chave == "grifo":
		return false
	# quem tem ordem para parar no meio do vau e já está à frente dele vai a direito
	if tr.agua(tx, ty) == 1:
		for f0 in tr.vaus:
			if absf(tx - float(f0["x"])) < float(f0["r"]) and absf(u.x - float(f0["x"])) < float(f0["r"]):
				return false
	var s_t := 1.0 if ty - tr.rio_y(tx) > 0.0 else -1.0
	var meia := tr.rio_larg / 2.0 + 34.0
	var melhor := {}
	var bc := INF
	if u.t_agua == 1:
		for f in tr.vaus:
			var d0 := Vector2(u.x - f["x"], u.y - f["y"]).length()
			if d0 < bc:
				bc = d0
				melhor = f
		_vau_x = float(melhor["x"]) + clampf(u.x - float(melhor["x"]), -35.0, 35.0)
		_vau_y = tr.rio_y(melhor["x"]) + s_t * meia
		return true
	var s_u := 1.0 if u.y - tr.rio_y(u.x) > 0.0 else -1.0
	if s_u == s_t:
		return false
	for f2 in tr.vaus:
		var c := Vector2(u.x - f2["x"], u.y - f2["y"]).length() + Vector2(tx - f2["x"], ty - f2["y"]).length()
		if f2.get("fechada", false):
			c += 4000.0 if f2["como"] == "brecha" else 420.0
		if c < bc:
			bc = c
			melhor = f2
	var fx := float(melhor["x"])
	var ey := tr.rio_y(fx) + s_u * meia
	if melhor.get("fechada", false):
		# espera ao lado da máquina que a está a abrir
		_vau_x = fx + (70.0 if u.x > fx else -70.0)
		_vau_y = ey + s_u * 78.0
		return true
	if absf(u.x - fx) < 45.0 and (u.y - ey) * s_u < 22.0:
		_vau_x = fx + clampf(u.x - fx, -35.0, 35.0)
		_vau_y = tr.rio_y(fx) + s_t * meia
		return true
	_vau_x = fx
	_vau_y = ey
	return true


## No vau passa uma unidade de cada vez: quem vem atrás espera.
func _fila_vau(u: Unidade, wx: float, wy: float) -> bool:
	var du := Vector2(wx - u.x, wy - u.y).length()
	for f in vivas:
		if f == u or f.lado != u.lado or f.estado != Unidade.OK:
			continue
		if not (f.vel > 0.5 or f.em_combate or f.t_agua > 0):
			continue
		var df := Vector2(wx - f.x, wy - f.y).length()
		if df < du - 4.0 and df < 200.0 and folga(u, f) < 12.0:
			return true
	return false


# ---------- o que cada unidade faz por si ----------

func _tem_contacto_ok(u: Unidade) -> bool:
	for c in u.contactos:
		if c.o.estado == Unidade.OK:
			return true
	return false


func _contacto_com(u: Unidade, id: int) -> Contacto:
	for c in u.contactos:
		if c.o.id == id:
			return c
	return null


## Quanto o terreno e o cansaço abrandam a marcha.
func _mult_andar(u: Unidade, hx: float, hy: float) -> float:
	var m := 1.0
	var t := u.tipo
	if u.t_floresta:
		if t.cavalaria:
			m *= 0.5
		elif t.chave == "levas" or u.atira:
			m *= 0.92
		else:
			m *= 0.8
	if u.t_agua == 2:
		m *= 0.13 if t.cavalaria else 0.12
	elif u.t_agua == 1 and not terreno.ponte:
		m *= 0.68
	u.a_subir = false
	if not terreno.colinas.is_empty():
		var hn := terreno.altura(u.x + hx * 18.0, u.y + hy * 18.0) - u.t_altura
		if hn > 0.012:
			u.a_subir = true
			m *= 1.0 - clampf(hn * 6.0, 0.0, 0.32)
	m *= 0.78 + 0.22 * clampf(u.folego / 100.0, 0.0, 1.0)
	if u.aperto > 0.0:
		m *= 0.65
	if u.t_lama > 0.05:
		# quanto mais pesado, mais se enterra
		m *= 1.0 - u.t_lama * (0.62 if t.cavalaria else (0.22 + 0.45 * t.armadura))
	if u.atolada > 0.0:
		m *= 0.04
	if tempo < u.gelado:
		m *= 0.22
	if noite > 0.5 and not u.tochas and u.fila.is_empty() and u.correr:
		m *= 0.9             # às escuras, quem corre tropeça
	var te: Dictionary = TERRAS[terra]
	return m * float(te["cavalo"] if t.cavalaria else te["pe"]) * float(CEUS[ceu]["passo"])


## Postura agressiva: sem ordens, a unidade vai sozinha ao inimigo mais próximo que estiver ao alcance.
func _procurar_briga(u: Unidade) -> void:
	var t := u.tipo
	if t.colosso and t.papel == "tiro":
		return               # os canhões e os magos não vão à procura de ninguém
	var tem_flechas := u.atira and u.flechas > 0 and not u.suster_fogo
	var raio_b := 320.0 if t.cavalaria else 190.0
	if tem_flechas:
		raio_b = 520.0
	var melhor: Unidade = null
	var bd := raio_b
	for e in vivas:
		if e.lado == u.lado or e.estado != Unidade.OK or e.oculta:
			continue
		var d := dist(u, e)
		if tem_flechas and d <= alcance(u, e):
			return               # já tem em quem atirar daqui
		if d < bd:
			bd = d
			melhor = e
	if melhor != null:
		u.ordem = Ordem.atacar(melhor.id, false, false)
		u.ordem.automatica = true


func _cerebro(u: Unidade, dt: float) -> void:
	var t := u.tipo
	u.a_carregar = false
	if u.estado == Unidade.FUGA:
		_fugir(u, dt)
		return
	if u.a_dormir != 0.0:
		# ainda a dormir, ou à procura das botas
		u.vel = 0.0
		u.dist_corrida = 0.0
		if u.a_dormir > 0.0:
			u.a_dormir = maxf(0.0, u.a_dormir - dt)
		return
	var rumo := 0.0
	var tem_rumo := false
	var vel := 0.0
	var virar_para := 0.0
	var tem_virar := false
	var de_lado := false
	var correr := false

	if u.descontrolo > 0.0:
		u.descontrolo -= dt
		var p: Unidade = unidades[u.persegue] if u.persegue >= 0 else null
		if p == null or p.estado != Unidade.FUGA or u.descontrolo <= 0.0 or _tem_contacto_ok(u):
			u.descontrolo = 0.0
			u.persegue = -1
			u.ordem = null
			u.fila.clear()
		else:
			u.ordem = Ordem.atacar(p.id, true, true)

	if u.postura == Unidade.AGRESSIVA and u.ordem == null and not u.em_combate and u.descontrolo <= 0.0:
		_procurar_briga(u)

	var o := u.ordem
	while o != null and o.tipo == Ordem.ATACAR:
		var tt := unidades[o.alvo]
		# a infantaria não corre atrás de quem foge, a não ser que lho mandem (ou que perca a cabeça);
		# em postura defensiva nem a cavalaria persegue, e a agressiva larga quem já vai longe
		var larga := tt.estado == Unidade.FORA
		if tt.estado == Unidade.FUGA:
			if o.automatica:
				larga = dist(u, tt) > (420.0 if t.cavalaria else 200.0)
			elif u.postura == Unidade.DEFENSIVA or (not t.cavalaria and not o.perseguir):
				larga = true
		if not larga:
			break
		if tt.estado == Unidade.FUGA:
			u.dir_espera = u.dir
		_proxima_ordem(u)
		o = u.ordem
	u.alvo_tiro = -1

	if o != null and o.tipo == Ordem.ATACAR:
		var alvo := unidades[o.alvo]
		var toca := _contacto_com(u, alvo.id) != null
		if u.atira and u.flechas > 0 and not u.suster_fogo and not toca:
			var d := dist(u, alvo)
			u.alvo_tiro = alvo.id
			if d > alcance(u, alvo) * 0.9:
				var por_vau := _rota_vau(u, alvo.x, alvo.y)
				if por_vau:
					rumo = atan2(_vau_y - u.y, _vau_x - u.x)
				else:
					rumo = atan2(alvo.y - u.y, alvo.x - u.x)
				tem_rumo = true
				correr = o.correr or u.correr
				vel = t.corrida if correr else t.passo
				if por_vau and _fila_vau(u, _vau_x, _vau_y):
					vel = 0.0
			else:
				virar_para = atan2(alvo.y - u.y, alvo.x - u.x)
				tem_virar = true
		elif toca:
			vel = 0.0
		else:
			var px := 0.0
			var py := 0.0
			var contorna := false
			var espera := false
			var via_vau := _rota_vau(u, alvo.x, alvo.y)
			if via_vau:
				px = _vau_x
				py = _vau_y
				contorna = true
			else:
				_mira(u, alvo)
				px = _mx
				py = _my
				contorna = _m_contorna
				espera = _m_espera
			var dx := px - u.x
			var dy := py - u.y
			var dd := sqrt(dx * dx + dy * dy)
			rumo = atan2(dy, dx)
			tem_rumo = true
			var dist_carga := 230.0 if t.cavalaria else (95.0 if t.chave == "levas" else 65.0)
			correr = o.correr or u.correr or (not contorna and (dd - alvo.raio - u.meia_prof) < dist_carga) or (contorna and t.cavalaria and dd < 300.0)
			vel = t.corrida if correr else t.passo
			if via_vau and _fila_vau(u, px, py):
				vel = 0.0
			if espera:
				correr = false
				vel = t.passo
				for c in alvo.contactos:
					var qf := c.o
					if qf != u and qf.lado == u.lado and qf.estado == Unidade.OK and folga(u, qf) < 10.0:
						vel = 0.0
						break
	elif o != null and o.tipo == Ordem.MOVER:
		var mx := o.x - u.x
		var my := o.y - u.y
		var md := sqrt(mx * mx + my * my)
		if md >= 2.5 and _rota_vau(u, o.x, o.y):
			rumo = atan2(_vau_y - u.y, _vau_x - u.x)
			tem_rumo = true
			correr = o.correr or u.correr
			vel = t.corrida if correr else t.passo
			if _fila_vau(u, _vau_x, _vau_y):
				vel = 0.0
		elif md < 2.5:
			u.dir_espera = o.frente if o.tem_frente else direcao_padrao(u)
			_proxima_ordem(u)
		else:
			rumo = atan2(my, mx)
			tem_rumo = true
			correr = o.correr or u.correr
			vel = t.corrida if correr else t.passo
			if md < 45.0 and absf(_dif_ang(rumo, u.dir)) > 0.6:
				de_lado = true      # ajustes curtos fazem-se sem rodar a formação toda
			vel = minf(vel, md * 2.5 + 3.0)

	if u.parede:
		correr = false
		vel = minf(vel, t.passo * 0.45)
	elif u.quadrado:
		correr = false
		vel = minf(vel, t.passo * 0.3)
	if u.folego < 6.0 or u.t_agua == 2:
		if correr:
			vel = minf(vel, t.passo)
		correr = false

	# bloqueada por inimigos à frente?
	if tem_rumo and vel > 0.0 and not u.contactos.is_empty():
		var hx0 := cos(rumo)
		var hy0 := sin(rumo)
		for c2 in u.contactos:
			if c2.o.estado == Unidade.OK and hx0 * c2.nx + hy0 * c2.ny > 0.2:
				vel = 0.0
				break

	if tem_rumo and vel > 0.0:
		var hx := cos(rumo)
		var hy := sin(rumo)
		var mm := _mult_andar(u, hx, hy)
		var v := 0.0
		var ox := u.x
		var oy := u.y
		# a unidade começa logo a andar para onde tem de ir, e a formação vai rodando pelo caminho;
		# enquanto não está virada anda mais devagar
		var ad := 0.0
		var f := 0.6
		if not de_lado:
			if not u.quadrado:
				_virar(u, rumo, t.viragem * (0.5 if u.parede else 1.0), dt)
			ad = absf(_dif_ang(rumo, u.dir))
			f = 1.0
			if ad > 1.3:
				f = 0.5
			elif ad >= 0.35:
				f = 1.0 - (ad - 0.35) / 0.95 * 0.5
		# ninguém passa de parado a galope num instante
		v = minf(vel * f * mm, maxf(u.vel, 0.0) + t.corrida * (1.5 if t.cavalaria else 2.2) * dt)
		u.x += hx * v * dt
		u.y += hy * v * dt
		u.vx = (u.x - ox) / dt
		u.vy = (u.y - oy) / dt
		u.vel = v
		u.parado = 0.0
		if correr and v >= t.corrida * 0.7:
			u.dist_corrida += v * dt
			u.a_carregar = u.desordem <= 0.0 and u.aperto <= 0.0 and ad < 0.5     # só carrega quem vai de frente
		else:
			u.dist_corrida = maxf(0.0, u.dist_corrida - 80.0 * dt)
		u.a_correr = correr
	else:
		u.vx = 0.0
		u.vy = 0.0
		u.vel = 0.0
		u.a_correr = false
		u.parado += dt
		u.dist_corrida = 0.0
		_virar_parada(u, dt, virar_para, tem_virar)


## Parada, a unidade vira-se para quem a ataca ou ameaça, se conseguir.
func _virar_parada(u: Unidade, dt: float, virar_para: float, tem_virar: bool) -> void:
	if u.quadrado:
		return        # já está virada para todos os lados
	var t := u.tipo
	var alvo := 0.0
	var tem := false
	var ritmo := t.viragem * (0.6 if u.parede else 1.0)
	if not u.contactos.is_empty():
		var frente: Contacto = null
		var outro: Contacto = null
		for c in u.contactos:
			if c.o.estado != Unidade.OK:
				continue
			if c.zona_em_mim == Contacto.FRENTE:
				if frente == null or c.frac > frente.frac:
					frente = c
			elif outro == null or c.o.homens > outro.o.homens:
				outro = c
		if frente != null:
			# presa pela frente: não consegue virar, só endireita a linha
			if frente.zona_nele == Contacto.FRENTE:
				var oposto := wrapf(frente.o.dir + PI, -PI, PI)
				if absf(_dif_ang(oposto, u.dir)) < 0.9:
					_virar(u, oposto, 0.4, dt)
			return
		if outro != null:
			alvo = atan2(outro.py - u.y, outro.px - u.x)
			tem = true
			ritmo *= 0.35 * (0.4 + t.disciplina)
	elif tem_virar:
		alvo = virar_para
		tem = true
	else:
		var melhor: Unidade = null
		var bd := INF
		for e in vivas:
			if e.lado == u.lado or e.estado != Unidade.OK:
				continue
			var d := dist(u, e) - e.meia_larg * 0.5
			var lim := 190.0 if e.tipo.cavalaria else 115.0
			if d < lim and d < bd:
				bd = d
				melhor = e
		if melhor != null:
			if u.ameaca != melhor.id:
				u.ameaca = melhor.id
				u.t_ameaca = 0.0
			u.t_ameaca += dt
			var para := atan2(melhor.y - u.y, melhor.x - u.x)
			if absf(_dif_ang(para, u.dir)) < 0.55:
				return                                    # já está de frente para a ameaça
			var reacao := 0.4 + (1.0 - t.disciplina) * 3.0
			if u.postura == Unidade.DEFENSIVA:
				reacao *= 0.5
			if u.t_ameaca < reacao:
				return                                    # tempo de reação: a disciplina encurta-o
			alvo = para
			tem = true
			ritmo *= 0.45 + 0.55 * t.disciplina
		else:
			u.ameaca = -1
			u.t_ameaca = 0.0
			if u.atira and u.t_tiro > tempo - 4.0:
				return
			alvo = u.dir_espera
			tem = true
	if tem:
		_virar(u, alvo, ritmo, dt)


func _fugir(u: Unidade, dt: float) -> void:
	var t := u.tipo
	u.t_fuga += dt
	if tempo >= u.prox_fuga:
		u.prox_fuga = tempo + 0.5
		var ax := 0.0
		var ay := (1.0 if u.lado == 0 else -1.0) * 0.7
		for e in vivas:
			if e.lado == u.lado or e.estado != Unidade.OK:
				continue
			var dx := u.x - e.x
			var dy := u.y - e.y
			var d := sqrt(dx * dx + dy * dy)
			if d < 420.0:
				var w := 60.0 / maxf(40.0, d)
				var dd := d if d > 0.0 else 1.0
				ax += dx / dd * w
				ay += dy / dd * w
		u.dir_fuga = atan2(ay, ax)
	_virar(u, u.dir_fuga, 5.0, dt)
	var mm := 1.0
	if u.t_floresta:
		mm *= 0.6 if t.cavalaria else 0.9
	if u.t_agua == 2:
		mm *= 0.45
	elif u.t_agua == 1 and not terreno.ponte:
		mm *= 0.75
	var v := t.corrida * 1.08 * mm
	u.x += cos(u.dir) * v * dt
	u.y += sin(u.dir) * v * dt
	u.vx = cos(u.dir) * v
	u.vy = sin(u.dir) * v
	u.vel = v
	u.a_correr = true
	if u.x < -12.0 or u.y < -12.0 or u.x > larg + 12.0 or u.y > alt + 12.0:
		u.estado = Unidade.FORA
		u.fugiu = true
		_ev({"tipo": "saiu", "u": u.id, "lado": u.lado})


# ---------- colisões ----------

func _colidir() -> void:
	var n := vivas.size()
	for i in n:
		var a := vivas[i]
		if a.estado != Unidade.OK:
			continue
		for j in range(i + 1, n):
			var b := vivas[j]
			if b.estado != Unidade.OK:
				continue
			var alc := a.meia_larg + b.meia_larg + 24.0
			if absf(a.x - b.x) > alc or absf(a.y - b.y) > alc:
				continue
			_dist_capsulas(a, b)
			var gap := _cd - a.raio - b.raio
			if gap >= 0.0:
				continue
			var nx := 0.0
			var ny := 0.0
			if _cd > 0.01:
				nx = (_cbx - _cax) / _cd
				ny = (_cby - _cay) / _cd
			else:
				nx = b.x - a.x
				ny = b.y - a.y
				var l := sqrt(nx * nx + ny * ny)
				if l == 0.0:
					l = 1.0
				nx /= l
				ny /= l
			var ma := a.vel > 0.5
			var mb := b.vel > 0.5
			var wa := 0.5
			var wb := 0.5
			var pen := -gap
			if a.lado != b.lado:
				# inimigos não se atravessam: quem anda é que recua
				if ma and not mb:
					wa = 1.0
					wb = 0.0
				elif not ma and mb:
					wa = 0.0
					wb = 1.0
				a.x -= nx * pen * wa
				a.y -= ny * pen * wa
				b.x += nx * pen * wb
				b.y += ny * pen * wb
			else:
				# amigos podem atravessar-se, mas desorganizam-se; parados, afastam-se devagar
				if pen > 4.0:
					a.aperto = 0.3
					b.aperto = 0.3
				if not ma and not mb:
					var ea := not a.contactos.is_empty()
					var eb := not b.contactos.is_empty()
					if ea and eb:
						continue
					if ea:
						wa = 0.0
						wb = 1.0
					elif eb:
						wa = 1.0
						wb = 0.0
					var k := minf(pen, 0.7)
					a.x -= nx * k * wa
					a.y -= ny * k * wa
					b.x += nx * k * wb
					b.y += ny * k * wb
	for u in vivas:
		if u.estado != Unidade.OK:
			continue
		u.x = clampf(u.x, 20.0, larg - 20.0)
		u.y = clampf(u.y, 20.0, alt - 20.0)
		if terreno.muralha:
			_na_muralha(u)


## Ninguém atravessa a muralha a não ser pelas passagens.
func _na_muralha(u: Unidade) -> void:
	var y0 := terreno.rio_y(u.x)
	if u.lado_muro == 0:
		u.lado_muro = 1 if u.y > y0 else -1
	var meia := terreno.rio_larg / 2.0
	for f in terreno.vaus:
		if absf(u.x - float(f["x"])) < float(f["r"]) and not f.get("fechada", false):
			if absf(u.y - y0) > meia:
				u.lado_muro = 1 if u.y > y0 else -1
			return
	if (u.y - y0) * u.lado_muro < meia + 1.0:
		u.y = y0 + u.lado_muro * (meia + 1.0)


# ---------- contactos, cargas e corpo a corpo ----------

func _contactos() -> void:
	var n := vivas.size()
	for u in vivas:
		u.contactos.clear()
	for i in n:
		var a := vivas[i]
		if a.estado == Unidade.FORA:
			continue
		for j in range(i + 1, n):
			var b := vivas[j]
			if b.estado == Unidade.FORA or a.lado == b.lado:
				continue
			if a.estado == Unidade.FUGA and b.estado == Unidade.FUGA:
				continue
			if terreno.muralha and a.lado_muro != b.lado_muro and a.t_agua != 1 and b.t_agua != 1:
				continue
			var alc := a.meia_larg + b.meia_larg + 30.0
			if absf(a.x - b.x) > alc or absf(a.y - b.y) > alc:
				continue
			_dist_capsulas(a, b)
			if _cd - a.raio - b.raio > CONTACTO:
				continue
			var nx := 0.0
			var ny := 0.0
			if _cd > 0.01:
				nx = (_cbx - _cax) / _cd
				ny = (_cby - _cay) / _cd
			else:
				nx = b.x - a.x
				ny = b.y - a.y
				var l := sqrt(nx * nx + ny * ny)
				if l == 0.0:
					l = 1.0
				nx /= l
				ny /= l
			var mx := (_cax + _cbx) / 2.0
			var my := (_cay + _cby) / 2.0
			var z_a_em_b := _zona_normal(b, -nx, -ny)
			var z_b_em_a := _zona_normal(a, nx, ny)
			var ca := Contacto.new()
			ca.o = b
			ca.nx = nx
			ca.ny = ny
			ca.zona_em_mim = z_b_em_a
			ca.zona_nele = z_a_em_b
			ca.px = mx
			ca.py = my
			ca.frac = _fracao_frente(a, b) if z_b_em_a == Contacto.FRENTE else 0.0
			a.contactos.append(ca)
			var cb := Contacto.new()
			cb.o = a
			cb.nx = -nx
			cb.ny = -ny
			cb.zona_em_mim = z_a_em_b
			cb.zona_nele = z_b_em_a
			cb.px = mx
			cb.py = my
			cb.frac = _fracao_frente(b, a) if z_a_em_b == Contacto.FRENTE else 0.0
			b.contactos.append(cb)
			var chave := a.id * 100 + b.id
			var ult: float = pares.get(chave, -100.0)
			if tempo - ult > 2.0:
				_impacto(a, b, z_a_em_b, z_b_em_a, mx, my)
			pares[chave] = tempo
	for u2 in vivas:
		var soma := 0.0
		for c in u2.contactos:
			soma += c.frac
		for c2 in u2.contactos:
			if u2.quadrado:
				c2.parte = 1.0       # cada lado do quadrado bate-se por si
			else:
				c2.parte = c2.frac / soma if soma > 1.0 else c2.frac
		u2.em_combate = u2.estado == Unidade.OK and not u2.contactos.is_empty()


func _carga_valida(u: Unidade) -> bool:
	return u.estado == Unidade.OK and u.a_carregar and not u.parede and u.vel >= u.tipo.corrida * 0.7 \
			and u.dist_corrida >= (40.0 if u.tipo.cavalaria else 12.0)


## Primeiro choque entre duas unidades: é aqui que as cargas contam.
func _impacto(a: Unidade, b: Unidade, z_a_em_b: int, z_b_em_a: int, mx: float, my: float) -> void:
	var ca := _carga_valida(a)
	var cb := _carga_valida(b)
	_susto(a, b, mx, my)
	_susto(b, a, mx, my)
	if ca:
		_carga(a, b, z_a_em_b, mx, my)
	elif a.estado == Unidade.OK and b.estado == Unidade.OK and z_a_em_b != Contacto.FRENTE:
		_golpe_flanco(a, b, z_a_em_b, mx, my)
	if cb:
		_carga(b, a, z_b_em_a, mx, my)
	elif a.estado == Unidade.OK and b.estado == Unidade.OK and z_b_em_a != Contacto.FRENTE:
		_golpe_flanco(b, a, z_b_em_a, mx, my)


func _golpe_flanco(x: Unidade, y: Unidade, zona: int, mx: float, my: float) -> void:
	_abalo(y, 14.0 if zona == Contacto.RETAGUARDA else 9.0, Lingua.t("Apanhados pela retaguarda") if zona == Contacto.RETAGUARDA else Lingua.t("Apanhados pelo flanco"))
	y.t_flanco = tempo
	y.zona_golpe = zona
	_ev({"tipo": "flanco", "u": x.id, "v": y.id, "zona": zona, "x": mx, "y": my, "lado": x.lado})


func _carga(x: Unidade, y: Unidade, zona: int, mx: float, my: float) -> void:
	var t := x.tipo
	var mul := 1.0
	if zona == Contacto.FLANCO:
		mul = 1.6
	elif zona == Contacto.RETAGUARDA:
		mul = 1.9
	var base := t.carga * (float(CEUS[ceu]["carga"]) if t.cavalaria else 1.0) * minf(x.homens, x.colunas * t.por_figura * 1.5) * 0.0125
	if x.t_agua > 0 and not terreno.ponte:
		base *= 0.4
	if y.t_floresta and t.cavalaria:
		base *= 0.35
	var dh := x.t_altura - y.t_altura
	if dh < -0.1:
		base *= 0.6
	elif dh > 0.1:
		base *= 1.2
	base *= 1.0 - 0.75 * maxf(x.t_lama, y.t_lama)
	if escuro_em(x, y):
		base *= 1.25
	if x.cunha:
		base *= 1.3
	var travada := false
	if zona == Contacto.FRENTE and y.estado == Unidade.OK:
		if t.cavalaria and y.tipo.trava_cargas and (y.t_agua == 0 or terreno.ponte):
			travada = true
			base *= 0.15 if (y.parede or y.quadrado) else 0.3
		elif t.cavalaria and y.quadrado:
			base *= 0.4          # um quadrado sem lanças não espeta cavalos, mas não abre
		elif y.parede or y.quadrado:
			base *= 0.6
	var mortos := base * mul * (1.0 - y.tipo.armadura * 0.5) * (1.3 if y.estado == Unidade.FUGA else 1.0)
	_baixas(y, mortos, Contacto.FRENTE, x, "carga")
	var tab := [8.0, 15.0, 22.0] if t.cavalaria else [4.0, 7.0, 10.0]
	var sh: float = tab[zona] * clampf(float(x.homens) / maxi(1, y.homens) * (1.6 if t.cavalaria else 1.0), 0.4, 1.3)
	if x.cunha:
		sh *= 1.15
	if travada:
		sh *= 0.3
	elif y.quadrado:
		sh *= 0.5
	_abalo(y, sh, Lingua.t("Levaram com uma carga"))
	if zona != Contacto.FRENTE:
		y.t_flanco = tempo
		y.zona_golpe = zona
	if travada:
		y.travou_cavalos = true
		# os cavalos espetam-se nas lanças
		_baixas(x, y.colunas * y.tipo.por_figura * 0.22 * (1.0 - t.armadura * 0.5), Contacto.FRENTE, y, "carga")
		_abalo(x, 8.0)
	x.impeto = 0.0 if travada else (6.0 if x.cunha else 4.0)
	x.dist_corrida = 0.0
	if t.carga >= 5.0:
		_ev({"tipo": "carga", "u": x.id, "v": y.id, "zona": zona, "travada": travada, "x": mx, "y": my, "lado": x.lado, "cav": t.cavalaria})


## Baixas por segundo que "u" causa a quem está no contacto "c".
func _ritmo_corpo(u: Unidade, c: Contacto) -> float:
	var e := c.o
	var t := u.tipo
	var comb := 0.0
	if c.zona_em_mim == Contacto.FRENTE:
		comb = _combatentes_frente(u) * c.parte
	elif c.zona_em_mim == Contacto.FLANCO:
		comb = minf(u.homens, u.fileiras * t.por_figura + 2.0)    # de lado só a ponta da linha responde
	else:
		comb = _combatentes_frente(u) * 0.3
	if u.aperto > 0.0:
		comb *= 0.6
	var cerca := e.cercada and u.homens > e.homens * 3
	if cerca:
		# muitos contra poucos: os de trás contornam e chegam todos
		comb = maxf(comb, minf(u.homens * 0.5, e.homens * 2.0 + 6.0))
	if c.zona_nele != Contacto.FRENTE and e.estado == Unidade.OK:
		comb *= 1.35         # quem apanha o inimigo de lado ou por trás bate à vontade
	if u.cunha and u.impeto <= 0.0:
		comb *= 0.85         # passada a carga, a cunha tem pouca frente
	var forca_atq := t.ataque * u.mult_golpe * _mult_folego(u)
	if u.quadrado:
		forca_atq *= 0.8
	if u.postura == Unidade.AGRESSIVA:
		forca_atq *= 1.1
	elif u.postura == Unidade.DEFENSIVA:
		forca_atq *= 0.92
	if u.desordem > 0.0 or u.aperto > 0.0:
		forca_atq *= 0.85
	if u.atolada > 0.0:
		forca_atq *= 0.65
	if u.a_dormir != 0.0:
		forca_atq *= 0.22
	elif tempo < u.de_camisa:
		forca_atq *= 0.88
	if u.impeto > 0.0:
		forca_atq *= 1.25
	if u.parede:
		forca_atq *= 0.85
	if t.anti_cav > 1.0 and e.tipo.cavalaria and c.zona_em_mim == Contacto.FRENTE:
		forca_atq *= t.anti_cav
	var dh := u.t_altura - e.t_altura
	if dh > 0.1:
		forca_atq *= 1.18
	elif dh < -0.1:
		forca_atq *= 0.85
	if u.t_agua == 2:
		forca_atq *= 0.6
	elif u.t_agua == 1 and not terreno.ponte:
		forca_atq *= 0.82
	if u.t_floresta:
		if t.cavalaria:
			forca_atq *= 0.6
		elif not (t.chave == "levas" or u.atira):
			forca_atq *= 0.92
	var res := e.tipo.defesa * e.mult_guarda * _mult_folego(e)
	if e.estado == Unidade.FUGA:
		res *= 0.3
	else:
		if c.zona_nele == Contacto.FLANCO:
			res *= 0.68
		elif c.zona_nele == Contacto.RETAGUARDA:
			res *= 0.58
		if e.parede and c.zona_nele == Contacto.FRENTE:
			res *= 1.3
		if cerca:
			res *= 0.6
		if e.cunha:
			res *= 0.85
		if e.postura == Unidade.AGRESSIVA:
			res *= 0.9
		elif e.postura == Unidade.DEFENSIVA and e.vel < 0.5:
			res *= 1.12
		if e.desordem > 0.0 or e.aperto > 0.0:
			res *= 0.85
		if dh < -0.1:
			res *= 1.28
		if e.t_agua == 2:
			res *= 0.6
		elif e.t_agua == 1 and not terreno.ponte:
			res *= 0.8
		if e.t_floresta and e.tipo.cavalaria:
			res *= 0.7
		if e.atolada > 0.0:
			res *= 0.6
		elif e.t_lama > 0.4:
			res *= 0.88
		if e.a_dormir != 0.0:
			res *= 0.36
		elif tempo < e.de_camisa:
			res *= 0.80
	var p := forca_atq / (forca_atq + res)
	return comb * K_CORPO * p * (1.0 - e.tipo.armadura * ARM_CORPO) * (1.4 if e.estado == Unidade.FUGA else 1.0)


func _corpo_a_corpo(dt: float) -> void:
	for u in vivas:
		if u.estado != Unidade.OK or u.contactos.is_empty():
			continue
		for c in u.contactos:
			if c.o.estado == Unidade.FORA:
				continue
			var r := _ritmo_corpo(u, c) * dt * (0.55 + 0.9 * rng.randf())
			_baixas(c.o, r, c.zona_nele, u, "corpo")
	for u2 in vivas:
		if u2.estado != Unidade.OK:
			continue
		var fl := false
		var re := false
		for c2 in u2.contactos:
			if c2.o.estado != Unidade.OK:
				continue
			if c2.zona_em_mim == Contacto.FLANCO:
				fl = true
			elif c2.zona_em_mim == Contacto.RETAGUARDA:
				re = true
		if re:
			u2.moral -= 1.9 * dt * _resistencia(u2)
			u2.t_flanco = tempo
			u2.zona_golpe = Contacto.RETAGUARDA
		elif fl:
			u2.moral -= 1.7 * dt * _resistencia(u2)
			u2.t_flanco = tempo
			u2.zona_golpe = Contacto.FLANCO


## Tira homens a uma unidade e a moral que isso lhe custa. "causa": "corpo", "carga" ou "flechas".
func _baixas(u: Unidade, quantas: float, zona: int, autor: Unidade, causa: String) -> void:
	quantas *= u.cacado
	if autor != null and autor.cacado > 1.0:
		quantas *= 0.42
	if quantas <= 0.0 or u.estado == Unidade.FORA or u.fora_ate > tempo:
		return
	u.baixas_acum += quantas
	if u.estado == Unidade.OK:
		var zm := 1.0
		if causa == "corpo":
			# apanhados de lado ou por trás sentem mais as baixas; a disciplina segura-os
			var seg := 1.25 - 0.5 * u.tipo.disciplina
			if zona == Contacto.FLANCO:
				zm = 1.4 * seg
			elif zona == Contacto.RETAGUARDA:
				zm = 1.45 * seg
			# quem está a ganhar a troca aguenta melhor as suas baixas; quem está a perder, pior
			var troca := (u.sofrido + 2.0) / (u.dado + 2.0)
			zm *= clampf(pow(troca, 0.6), 0.55, 1.35)
		elif causa == "flechas":
			zm = 0.95
		var em := 1.0
		if not u.t_eco.is_empty():
			em = 0.8 if u.t_eco["tipo"] == "bom" else 1.25
		var perda := quantas / u.homens_max * 100.0 * MORAL_POR_PCT * zm * em * u.tipo.firmeza
		u.moral -= perda
		if perda > 0.0 and tempo - u.t_motivo > 2.0:
			if causa == "flechas":
				u.motivo = Lingua.t("Debaixo de flechas")
			elif zona == Contacto.FLANCO:
				u.motivo = Lingua.t("Baixas pelo flanco")
			elif zona == Contacto.RETAGUARDA:
				u.motivo = Lingua.t("Baixas pela retaguarda")
			else:
				u.motivo = Lingua.t("A perder a luta") if u.sofrido > u.dado * 1.3 else Lingua.t("Baixas")
	u.sofrido += quantas
	if autor != null:
		autor.dado += quantas
	u.t_golpe = tempo
	var inteiras := floori(u.baixas_acum)
	if inteiras <= 0:
		return
	u.baixas_acum -= inteiras
	var n := mini(inteiras, u.homens)
	u.homens -= n
	perdas[u.lado] += n
	if autor != null:
		autor.mortes += n
	if not u.vets.is_empty():
		_perigo(u, n)
	_ev({"tipo": "baixa", "u": u.id, "n": n, "lado": u.lado, "causa": causa})
	if u.e_general and u.general_vivo:
		for i in n:
			var restam := u.homens + (n - i - 1)
			var base := 0.003 if causa == "flechas" else 0.008
			if rng.randf() < base + 0.5 / float((restam + 2) * (restam + 2)):
				_general_perdido(u, true)
				break
	if u.homens <= 0:
		_destruir(u)
		return
	if u.estado == Unidade.FUGA and u.homens < u.homens_max * 0.08:
		_destruir(u)
		return
	forma(u)


## Caíram "n" homens: algum tinha nome?
func _perigo(u: Unidade, n: int) -> void:
	for v: Dictionary in u.vets:
		if v["caiu"] != "":
			continue
		var protege := 1.0 - 0.13 * int(v["eq"]["corpo"]) - 0.07 * int(v["eq"]["elmo"])
		if rng.randf() < float(n) / maxf(1.0, u.homens + n) * 0.5 * protege:
			v["caiu"] = "morto" if rng.randf() < 0.36 else "ferido"
			v["vivo"] = false
			u.mult_golpe /= 1.0 + float(v["dom"]["golpe"])
			u.mult_guarda /= 1.0 + float(v["dom"]["guarda"])
			u.moral_base -= float(v["dom"]["moral"])
			_abalo(u, 9.0 if v["caiu"] == "morto" else 4.0, Lingua.t("Viram cair %s") % v["nome"])
			_ev({"tipo": "veterano", "u": u.id, "lado": u.lado, "nome": v["nome"], "como": v["caiu"], "id": v["id"], "x": u.x, "y": u.y})
			return


# ---------- lama ----------

## Quão encharcado está o campo (0 a 1).
func lama_geral() -> float:
	return 0.0 if terreno.lamas.is_empty() else (1.0 if ceu == "trovoada" else (0.75 if ceu == "chuva" else 0.5))


## Cavalos a galope num lamaçal: mais cedo ou mais tarde, ficam.
func _atolar(u: Unidade, dt: float) -> void:
	if u.atolada > 0.0:
		u.atolada = maxf(0.0, u.atolada - dt)
		u.folego = maxf(0.0, u.folego - 2.2 * dt)
		return
	if u.t_lama < 0.3 or not u.tipo.cavalaria or u.vel < 14.0:
		return
	if rng.randf() < dt * u.t_lama * (0.22 + u.vel * 0.012):
		u.atolada = rng.randf_range(4.0, 7.0)
		u.a_carregar = false
		u.dist_corrida = 0.0
		u.desordem = maxf(u.desordem, u.atolada + 1.0)
		if u.vel > 30.0:
			_baixas(u, u.homens * rng.randf_range(0.02, 0.05), Contacto.FRENTE, null, "lama")
		_abalo(u, 6.0, Lingua.t("Os cavalos atolaram-se"))
		_ev({"tipo": "atolou", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})


# ---------- noite ----------

## A que distância se dá por uma unidade sem tochas.
func _ate_onde_se_ve(u: Unidade) -> float:
	var d := 105.0 + (45.0 if u.vel > 3.0 else 0.0) + (70.0 if u.vel > u.tipo.passo * 1.25 else 0.0) + (30.0 if u.tipo.cavalaria else 0.0)
	if u.t_floresta:
		d *= 0.6
	return d + (1.0 - noite) * 260.0


func _ver_no_escuro() -> void:
	for u in unidades:
		if u.estado == Unidade.FORA:
			u.oculta = false
			continue
		var ve := u.tochas or u.tipo.colosso or u.em_combate or tempo < u.acesa_ate or u.estado == Unidade.FUGA
		u.a_luz = false
		for f in fogos:
			if Vector2(u.x, u.y).distance_to(f) < 130.0:
				u.a_luz = true
				ve = true
				break
		if not ve:
			var ate := _ate_onde_se_ve(u)
			for e in vivas:
				# quem dorme não vê ninguém
				if e.lado != u.lado and e.a_dormir == 0.0 and dist(u, e) < ate * (1.0 if not e.tochas else 1.15):
					ve = true
					break
		if u.oculta and ve:
			u.acesa_ate = maxf(u.acesa_ate, tempo + 1.2)
			if u.lado == 1 and comecou:
				_ev({"tipo": "vulto", "u": u.id, "lado": 1, "x": u.x, "y": u.y})
		u.oculta = not ve
	_acordar()


## Emboscada: o acampamento dorme até alguém dar o alarme; depois acordam uns mais depressa do que outros.
func _acordar() -> void:
	if emboscada < 0 or alarme:
		return
	var dorme := 1 - emboscada
	for u in vivas:
		if u.lado == emboscada:
			for e in vivas:
				if e.lado == dorme and dist(u, e) < (38.0 if not u.tochas and u.vel < u.tipo.passo * 1.25 else (75.0 if not u.tochas else 210.0)):
					_dar_alarme(e)
					return
	for e2 in vivas:
		if e2.lado == dorme and (e2.em_combate or tempo - e2.t_golpe < 1.0):
			_dar_alarme(e2)
			return


func _dar_alarme(quem: Unidade) -> void:
	alarme = true
	for u in vivas:
		if u.lado != emboscada and u.a_dormir != 0.0:
			u.a_dormir = 5.0 + dist(u, quem) * 0.012 + rng.randf_range(2.0, 11.0) * (1.5 - u.tipo.disciplina)
			u.de_camisa = tempo + 55.0
			u.desordem = maxf(u.desordem, u.a_dormir + 4.0)
			_abalo(u, 16.0, Lingua.t("Acordaram com o inimigo em cima"))
	_ev({"tipo": "alarme", "lado": 1 - emboscada, "x": quem.x, "y": quem.y})


## Saíram do escuro sem ninguém dar por eles.
func escuro_em(x: Unidade, y: Unidade) -> bool:
	return noite > 0.5 and not x.tochas and (x.oculta or tempo < x.acesa_ate) and (y.a_dormir != 0.0 or y.t_combate < 1.0)


func _susto(x: Unidade, y: Unidade, mx: float, my: float) -> void:
	if x.estado != Unidade.OK or y.estado != Unidade.OK or not escuro_em(x, y):
		return
	_abalo(y, 24.0 if y.a_dormir != 0.0 else 15.0, Lingua.t("Saíram do escuro"))
	y.desordem = maxf(y.desordem, 5.0)
	_ev({"tipo": "susto", "u": x.id, "v": y.id, "lado": x.lado, "x": mx, "y": my})


## Acende ou apaga as tochas de uma unidade.
func por_tochas(u: Unidade, sim: bool) -> void:
	if u.estado == Unidade.OK:
		u.tochas = sim and noite > 0.5


func _general_perdido(u: Unidade, morto: bool) -> void:
	if morto:
		if not u.general_vivo:
			return
		u.general_vivo = false
	if general_caiu[u.lado] and not morto:
		return
	general_caiu[u.lado] = true
	for f in unidades:
		if f.lado == u.lado and f.estado == Unidade.OK and f != u:
			_abalo(f, 26.0 if morto else 16.0, Lingua.t("O general caiu") if morto else Lingua.t("O general fugiu"))
	_ev({"tipo": "general_morto" if morto else "general_fugiu", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})


## Quando uma unidade quebra, quem está perto também sente: os amigos abalam, os inimigos animam.
func _cadeia(u: Unidade, base: float) -> void:
	for f in vivas:
		if f == u or f.estado != Unidade.OK:
			continue
		var d := dist(u, f)
		if d > 240.0:
			continue
		var w := 1.0 - d / 240.0
		if f.lado == u.lado:
			_abalo(f, base * w * clampf(float(u.homens) / maxi(1, f.homens), 0.3, 1.0), Lingua.t("%s fugiram ao lado") % u.nome)
		else:
			f.moral = minf(maxf(f.moral, teto_moral(f)), f.moral + 7.0 * w)


func _destruir(u: Unidade) -> void:
	if u.estado == Unidade.FORA:
		return
	var era := u.estado
	Discurso.cai_estandarte(self, u)
	u.estado = Unidade.FORA
	u.destruida = true
	perdas[u.lado] += maxi(0, u.homens)
	u.homens = 0
	_ev({"tipo": "destruida", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})
	if era == Unidade.OK:
		_cadeia(u, 8.0)
	if u.e_general and u.general_vivo:
		_general_perdido(u, true)


func _quebrar(u: Unidade) -> void:
	if u.estado != Unidade.OK:
		return
	u.desfeita = u.desfeita or u.reagrupou >= 1 or u.homens < u.homens_max * 0.3 or colapso[u.lado]
	_cadeia(u, 10.0)
	for c in u.contactos:
		var e := c.o
		if e.estado == Unidade.OK and e.tipo.impetuoso and e.postura != Unidade.DEFENSIVA and e.descontrolo <= 0.0 and rng.randf() > e.tipo.disciplina:
			var outros := 0
			for c2 in e.contactos:
				if c2.o != u and c2.o.estado == Unidade.OK:
					outros += 1
			if outros == 0:
				e.descontrolo = 5.0 + rng.randf() * 5.0
				e.persegue = u.id
				_ev({"tipo": "impetuoso", "u": e.id, "lado": e.lado, "x": e.x, "y": e.y})
	Discurso.cai_estandarte(self, u)
	u.estado = Unidade.FUGA
	u.moral = 0.0
	u.ordem = null
	u.fila.clear()
	u.t_fuga = 0.0
	u.formacao = Unidade.LINHA
	u.parede = false
	u.quadrado = false
	u.cunha = false
	u.descontrolo = 0.0
	u.quebrou = true
	u.prox_fuga = 0.0
	u.prox_reagrupar = tempo + 6.0
	forma(u)
	_ev({"tipo": "fuga", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})
	if u.e_general and u.general_vivo:
		_general_perdido(u, false)


# ---------- flechas ----------

## "t" está em corpo a corpo com alguém deste lado?
func presa_com(t: Unidade, lado: int) -> bool:
	for c in t.contactos:
		if c.o.lado == lado and c.o.estado == Unidade.OK:
			return true
	return false


func _escolher_alvo(u: Unidade) -> Unidade:
	var melhor: Unidade = null
	var bs := 0.0
	var atual: Unidade = null
	var cs := 0.0
	for e in vivas:
		if e.lado == u.lado or e.estado != Unidade.OK:
			continue
		var d := dist(u, e)
		var alc := alcance(u, e)
		if d > alc or e.oculta:
			continue
		if presa_com(e, u.lado):
			continue      # sozinhos, os arqueiros não atiram para onde há amigos a lutar
		var s: float = (1.35 - d / alc) * float(PREF_FLECHAS.get(e.tipo.chave, 1.0)) * (0.6 if e.parede else 1.0) * (0.6 if e.t_floresta else 1.0)
		if e.id == u.alvo_auto:
			atual = e
			cs = s
		if s > bs:
			bs = s
			melhor = e
	if atual != null and cs >= bs * 0.75:
		return atual
	return melhor


func _disparar(u: Unidade, t: Unidade) -> void:
	var d := dist(u, t)
	var alc := alcance(u, t)
	var voo := 0.55 + d / 250.0
	var k := u.homens * K_FLECHAS * (1.05 - 0.45 * clampf(d / alc, 0.0, 1.0))
	var dh := u.t_altura - t.t_altura
	if dh > 0.12:
		k *= 1.15
	elif dh < -0.12:
		k *= 0.88
	if u.desordem > 0.0 or u.aperto > 0.0:
		k *= 0.8
	k *= _mult_folego(u) * (0.8 + 0.4 * rng.randf())
	salvas.append({
		"sx": u.x, "sy": u.y, "sdir": u.dir, "sw": u.meia_larg,
		"ax": t.x + t.vx * voo * 0.85, "ay": t.y + t.vy * voo * 0.85,
		"tw": t.meia_larg, "td": t.meia_prof, "tdir": t.dir,
		"t": 0.0, "T": voo, "atirador": u.id, "alvo": t.id, "k": k, "lado": u.lado,
		"fura": u.tipo.perfura, "fa": presa_com(t, u.lado), "n": mini(24, ceili(u.homens / 3.0)), "semente": rng.randi(),
	})
	u.flechas -= 1
	u.recarga = u.tipo.recarga * (0.9 + 0.2 * rng.randf())
	u.acesa_ate = tempo + 3.0           # de noite, atirar com fogo mostra onde se está
	u.t_tiro = tempo
	if u.flechas == 0:
		_ev({"tipo": "sem_flechas", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})


func _cair(v: Dictionary) -> void:
	var t := unidades[int(v["alvo"])]
	if t.estado == Unidade.FORA:
		return
	var falha := Vector2(t.x - v["ax"], t.y - v["ay"]).length()
	var f := clampf(1.3 - falha / (t.meia_larg + 35.0), 0.0, 1.0)
	if f <= 0.0:
		return
	var k: float = float(v["k"]) * f
	if t.t_floresta:
		k *= 0.5
	if t.parede:
		k *= 0.45 if zona_de(t, v["sx"], v["sy"]) == Contacto.FRENTE else 0.85
	if terreno.muralha and t.atira and t.lado == terreno.muro_dono and absf(t.y - terreno.rio_y(t.x)) < 110.0:
		k *= 0.72        # as ameias tapam quem está em cima da muralha
	if t.tipo.cavalaria:
		k *= 1.15
	if t.quadrado:
		k *= 1.25        # um bloco apertado é um alvo fácil
	if t.t_agua > 0 and not terreno.ponte:
		k *= 1.25
	if t.estado == Unidade.FUGA:
		k *= 0.7
	# o virote da besta fura; a chuva amolece as cordas e a areia tapa a vista
	k *= 1.0 - t.tipo.armadura * ARM_FLECHAS * (1.0 - float(v.get("fura", 0.0)))
	k *= float(CEUS[ceu]["tiro"])
	var lado: int = v["lado"]
	if v["fa"]:
		# atirar para dentro de um corpo a corpo acerta também nos amigos
		var amigos: Array[Unidade] = []
		for c in t.contactos:
			if c.o.lado == lado and c.o.estado == Unidade.OK:
				amigos.append(c.o)
		if not amigos.is_empty():
			var fa := k * 0.35
			k -= fa
			for a in amigos:
				_baixas(a, fa / amigos.size(), Contacto.FRENTE, null, "flechas")
			_ev({"tipo": "fogo_amigo", "u": amigos[0].id, "lado": lado, "x": amigos[0].x, "y": amigos[0].y})
	_baixas(t, k, Contacto.FRENTE, unidades[int(v["atirador"])], "flechas")


func _flechas(dt: float) -> void:
	for u in vivas:
		if not u.atira or u.estado != Unidade.OK:
			continue
		if u.recarga > 0.0:
			u.recarga -= dt * u.mult_tiro
		if u.flechas <= 0 or u.suster_fogo or not u.contactos.is_empty() or u.parado < 0.7 or u.recarga > 0.0:
			continue
		var t: Unidade = null
		if u.alvo_tiro >= 0:
			var ft := unidades[u.alvo_tiro]
			if ft.estado != Unidade.FORA and not ft.oculta and dist(u, ft) <= alcance(u, ft):
				t = ft
		else:
			t = _escolher_alvo(u)
			u.alvo_auto = t.id if t != null else -1
		if t != null:
			_disparar(u, t)
	var i := salvas.size() - 1
	while i >= 0:
		var v := salvas[i]
		v["t"] = float(v["t"]) + dt
		if float(v["t"]) >= float(v["T"]):
			_cair(v)
			_ev({"tipo": "queda", "x": v["ax"], "y": v["ay"], "w": v["tw"], "d": v["td"], "dir": v["tdir"], "n": v["n"], "semente": v["semente"]})
			salvas.remove_at(i)
		i -= 1


# ---------- moral, fôlego, reagrupar ----------

func _manutencao(dt: float) -> void:
	for u in vivas:
		if u.impeto > 0.0:
			u.impeto -= dt
		if u.desordem > 0.0:
			u.desordem -= dt
		if u.aperto > 0.0:
			u.aperto -= dt
			u.desordem = maxf(u.desordem, 1.2)
		var t := u.tipo
		if u.estado == Unidade.OK:
			u.t_combate = u.t_combate + dt if u.em_combate else 0.0
			var teto := teto_moral(u)
			if not u.em_combate and tempo - u.t_golpe > 3.0:
				var rec := 2.0
				if em_aura(u):
					rec += 1.5
				if not u.t_eco.is_empty() and u.t_eco["tipo"] == "bom":
					rec += 1.5
				if u.moral < teto:
					u.moral = minf(teto, u.moral + rec * dt)
			var esquece := exp(-dt / 8.0)
			u.dado *= esquece
			u.sofrido *= esquece
			# poucos homens a lutar contra muitos: sentem-se cercados e cedem depressa
			u.cercada = false
			if u.em_combate and (u.homens <= 14 or u.homens < u.homens_max * 0.2):
				var inimigos := 0
				for c in u.contactos:
					if c.o.estado == Unidade.OK:
						inimigos += c.o.homens
				if inimigos > u.homens * 3:
					u.cercada = true
					u.moral -= 4.5 * dt * _resistencia(u)
					u.motivo = Lingua.t("Cercados")
					u.t_motivo = tempo
			if u.moral > 100.0:
				u.moral = 100.0
			if u.firme_ate > tempo:
				u.moral = maxf(u.moral, 12.0)
			if u.moral <= 0.0:
				_quebrar(u)
				continue
			var gasto := 0.0
			if u.em_combate:
				gasto = 0.8
			elif u.vel > 0.5:
				if u.a_correr:
					gasto = 1.3 if t.cavalaria else 1.7
				else:
					gasto = 0.22
			if gasto > 0.0:
				if u.a_subir and u.vel > 0.5:
					gasto = maxf(gasto * 1.7, 1.6)
				if u.t_agua == 2 and u.vel > 0.5:
					gasto = maxf(gasto, 2.2)
				if u.t_floresta and u.vel > 0.5:
					gasto *= 1.15
				gasto *= 1.0 + t.armadura * 0.4
				gasto *= float(TERRAS[terra]["cansa"]) * float(CEUS[ceu]["cansa"])
				u.folego = maxf(0.0, u.folego - gasto * dt)
			else:
				u.folego = minf(100.0, u.folego + 2.4 * dt)
		elif u.estado == Unidade.FUGA:
			var perto := false
			for e in vivas:
				if e.lado != u.lado and e.estado == Unidade.OK and dist(u, e) < 230.0:
					perto = true
					break
			if not perto:
				u.moral = minf(40.0, u.moral + 4.0 * dt)
			if not u.desfeita and not perto and u.moral >= 22.0 and tempo >= u.prox_reagrupar and not colapso[u.lado]:
				u.prox_reagrupar = tempo + 1.0
				var p := 0.1 + 0.25 * t.disciplina + (0.25 if em_aura(u) else 0.0)
				if rng.randf() < p:
					u.estado = Unidade.OK
					u.moral = 30.0
					u.reagrupou += 1
					u.ordem = null
					u.fila.clear()
					u.dir = direcao_padrao(u)
					u.dir_espera = u.dir
					u.vel = 0.0
					u.vx = 0.0
					u.vy = 0.0
					u.parado = 0.0
					u.x = clampf(u.x, 30.0, larg - 30.0)
					u.y = clampf(u.y, 30.0, alt - 30.0)
					forma(u)
					_ev({"tipo": "reagrupar", "u": u.id, "lado": u.lado, "x": u.x, "y": u.y})


## Homens de um lado que ainda estão a combater (os que fogem não contam).
func forca(lado: int) -> int:
	var n := 0
	for u in unidades:
		if u.lado == lado and u.estado == Unidade.OK:
			n += u.homens
	return n


func _verificar_hostes() -> void:
	if acabou:
		return
	for s in 2:
		if colapso[s]:
			continue
		if forca(s) < homens_inicio[s] * 0.22:
			# com menos de um quarto da hoste de pé, o resto debanda
			colapso[s] = true
			_ev({"tipo": "colapso", "lado": s})
			for u in unidades:
				if u.lado == s and u.estado == Unidade.OK:
					u.desfeita = true
					_quebrar(u)
			for u2 in unidades:
				if u2.lado == s and u2.estado == Unidade.FUGA:
					u2.desfeita = true
	var de_pe := [0, 0]
	for u3 in unidades:
		if u3.estado == Unidade.OK:
			de_pe[u3.lado] += 1
	if de_pe[1] == 0 and de_pe[0] > 0 and Fera.viva(self):
		return                       # ainda falta o dragão
	if de_pe[0] == 0 or de_pe[1] == 0:
		if de_pe[0] > 0:
			vencedor = 0
		elif de_pe[1] > 0:
			vencedor = 1
		else:
			vencedor = 0 if perdas[0] <= perdas[1] else 1
		var vencido := 1 - vencedor
		var cx := 0.0
		var cy := 0.0
		var n := 0
		for u4 in unidades:
			if u4.lado == vencido and u4.estado != Unidade.FORA:
				cx += u4.x
				cy += u4.y
				n += 1
		fim_x = clampf(cx / n, 160.0, larg - 160.0) if n > 0 else larg / 2.0
		fim_y = clampf(cy / n, 160.0, alt - 160.0) if n > 0 else alt / 2.0
		acabou = true
		t_fim = tempo
		_ev({"tipo": "fim", "vencedor": vencedor})


# ---------- o passo ----------

## Avança a batalha "dt" segundos. O jogo chama isto 60 vezes por segundo de jogo.
func passo(dt: float) -> void:
	if not comecou:
		return
	if acabou:
		depois_fim += dt
		if depois_fim > 8.0:
			return
	tempo += dt
	vivas.clear()
	for u in unidades:
		if u.estado != Unidade.FORA:
			vivas.append(u)
	for u2 in vivas:
		_ler_terreno(u2)
		if u2.t_lama > 0.0 or u2.atolada > 0.0:
			_atolar(u2, dt)
			if u2.vel > 2.0 or u2.em_combate:
				u2.sujo = minf(1.0, u2.sujo + dt * 0.045)
	if noite > 0.5 and tempo >= _prox_vista:
		_prox_vista = tempo + 0.2
		_ver_no_escuro()
	if not acabou:
		for s in 2:
			var a := ia[s]
			if a != null and tempo >= a.prox:
				a.prox = tempo + DT_IA
				a.pensar()
	for u3 in vivas:
		_cerebro(u3, dt)          # cada unidade decide para onde vai e anda
	_colidir()                    # ninguém fica em cima de ninguém
	_contactos()                  # quem está encostado a quem, e por que lado
	_corpo_a_corpo(dt)            # baixas e moral de quem se bate
	if not maquinas.is_empty() and not acabou:
		Maquinas.passo(self, dt)
	if not fera.is_empty():
		Fera.passo(self, dt)
	Colossos.passo(self, dt)
	if not feiticos.is_empty():
		Magia.passo(self, dt)
	if not reforcos.is_empty():
		Poderes.passo(self)
	_flechas(dt)                  # salvas que saem e salvas que caem
	_manutencao(dt)               # moral que recupera, quem quebra, quem volta a formar, cansaço
	if tempo >= prox_verif:
		prox_verif = tempo + 0.5
		_verificar_hostes()       # alguma hoste debandou?


# ---------- leitura para a interface ----------

func palavra_moral(u: Unidade) -> String:
	if u.estado == Unidade.FORA:
		return Lingua.t("Destruídos") if u.destruida else Lingua.t("Fugiram")
	if u.estado == Unidade.FUGA:
		return Lingua.t("Em debandada") if u.desfeita else Lingua.t("Em fuga")
	if u.moral >= 55.0:
		return Lingua.t("Firmes")
	if u.moral >= 30.0:
		return Lingua.t("Abalados")
	return Lingua.t("Vacilantes")


## Lista do que está a afetar a unidade agora. Cada item: {"t": texto, "tom": "bom"/"aviso"/"mau"/""}.
## Porque é que a moral desceu há pouco (vazio se não houve nada de especial nos últimos segundos).
func motivo_moral(u: Unidade) -> String:
	if u.estado != Unidade.OK or tempo - u.t_motivo > 6.0:
		return ""
	return u.motivo


func estados(u: Unidade) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if u.estado != Unidade.OK:
		return out
	if u.descontrolo > 0.0:
		out.append({"t": Lingua.t("Fora de controlo"), "tom": "mau"})
	if u.cercada:
		out.append({"t": Lingua.t("Cercados"), "tom": "mau"})
	if u.em_combate and u.dado + u.sofrido > 3.0:
		if u.dado > u.sofrido * 1.3:
			out.append({"t": Lingua.t("A ganhar a luta"), "tom": "bom"})
		elif u.sofrido > u.dado * 1.3:
			out.append({"t": Lingua.t("A perder a luta"), "tom": "mau"})
	if tempo - u.t_flanco < 1.2 and u.em_combate:
		out.append({"t": Lingua.t("Atacados pela retaguarda") if u.zona_golpe == Contacto.RETAGUARDA else Lingua.t("Flanqueados"), "tom": "mau"})
	if u.em_combate:
		out.append({"t": Lingua.t("Em combate"), "tom": "aviso"})
	if u.impeto > 0.0:
		out.append({"t": Lingua.t("Ímpeto da carga"), "tom": "bom"})
	if u.parede:
		out.append({"t": Lingua.t("Parede de escudos"), "tom": "bom"})
	if u.quadrado:
		out.append({"t": Lingua.t("Em quadrado"), "tom": "bom"})
	if u.cunha:
		out.append({"t": Lingua.t("Em cunha"), "tom": "bom"})
	if u.a_dormir != 0.0:
		out.append({"t": Lingua.t("A dormir") if u.a_dormir < 0.0 else Lingua.t("A pegar nas armas"), "tom": "mau"})
	if u.atolada > 0.0:
		out.append({"t": Lingua.t("Atolados"), "tom": "mau"})
	elif tempo < u.gelado:
		out.append({"t": Lingua.t("Presos no gelo"), "tom": "mau"})
	elif u.veneno > 0.0:
		out.append({"t": Lingua.t("Envenenados"), "tom": "mau"})
	elif u.t_lama > 0.2:
		out.append({"t": Lingua.t("Na lama"), "tom": "mau" if u.tipo.cavalaria or u.tipo.armadura > 0.5 else "aviso"})
	if noite > 0.5 and u.oculta:
		out.append({"t": Lingua.t("Ninguém os vê"), "tom": "bom"})
	if u.t_altura > 0.3:
		out.append({"t": Lingua.t("Terreno alto"), "tom": "bom"})
	if u.t_floresta:
		out.append({"t": Lingua.t("Na floresta"), "tom": "mau" if u.tipo.cavalaria else ""})
	if u.t_agua == 2:
		out.append({"t": Lingua.t("Em água funda"), "tom": "mau"})
	elif u.t_agua == 1 and not terreno.ponte:
		out.append({"t": Lingua.t("Na brecha") if terreno.muralha else Lingua.t("No vau"), "tom": "aviso"})
	if not u.t_eco.is_empty():
		out.append({"t": Lingua.t(String(u.t_eco["nome"])), "tom": "bom" if u.t_eco["tipo"] == "bom" else "mau"})
	if not u.e_general and em_aura(u):
		out.append({"t": Lingua.t("General por perto"), "tom": "bom"})
	if u.desordem > 0.0 or u.aperto > 0.0:
		out.append({"t": Lingua.t("Desorganizados"), "tom": "aviso"})
	if u.folego < 25.0:
		out.append({"t": Lingua.t("Exaustos"), "tom": "mau"})
	if u.atira and u.flechas <= 0:
		out.append({"t": Lingua.t("Sem flechas"), "tom": "mau"})
	if u.suster_fogo and u.atira:
		out.append({"t": Lingua.t("A suster o fogo"), "tom": ""})
	if u.e_general and not u.general_vivo:
		out.append({"t": Lingua.t("General caído"), "tom": "mau"})
	return out
