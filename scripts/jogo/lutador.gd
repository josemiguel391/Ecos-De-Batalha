class_name Lutador
extends RefCounted
## Os bonecos da batalha, com movimentos a sério: cada tropa respira, anda, corre, guarda, golpeia
## de duas maneiras com a arma que tem, apara, leva golpes, grita, foge, cai e fica no chão.
##
## Usa as mesmas peças desenhadas à mão de Figuras (caras, elmos, troncos, escudos), mas monta-as
## com pernas e braços que dobram e armas que rodam. As folhas saem de scripts/testes/fazer_lutadores.gd
## para imagens/luta/REINO_TROPA.png; na batalha só se carregam as tropas que lá estão.

## Monta-se em medidas de "boneco" (13 de largo, 24 de alto) e pinta-se ao dobro, para caber detalhe.
const F := 2
const L := 64 * F                ## largura da célula
const A := 52 * F                ## altura da célula
const PE := Vector2(32, 45)      ## onde ficam os pés, em medidas de boneco
const ESC := 0.62                ## tamanho no campo: um ponto da folha vale isto em pontos do chão
const OX := 26                   ## canto do corpo (13 de largo, 24 de alto)
const OY := 22
const POSES := 36
const VISTAS := 3                ## costas, frente, direita (a esquerda é a direita ao espelho)
const COLUNAS := 18              ## células por linha na folha de cada tropa

# as poses, por esta ordem em cada vista
const PARADO := 0                ## 2: respira
const ANDAR := 2                 ## 6
const GUARDA := 8                ## 2
const GOLPE_A := 10              ## 4: balanço, meio, bate, recolhe
const GOLPE_B := 14              ## 3: balanço, bate, recolhe
const APARAR := 17
const SOFRE := 18
const BRADO := 19                ## 2
const CORRER := 21               ## 6
const FUGA := 27                 ## 4
const CAIR := 31                 ## 3
const CORPO := 34
const CANSADO := 35

const HASTE := "haste"
const CORTE := "corte"
const DOIS := "dois"
const ARCO := "arco"
const BESTA := "besta"
const CLASSES := {"lanca": HASTE, "forquilha": HASTE, "espada": CORTE, "machado": CORTE, "alfange": CORTE, "katana": DOIS, "machadao": DOIS, "arco": ARCO, "besta": BESTA}

static var g := PackedByteArray()
static var _rasto := []          ## o risco de luz da arma: [x, y, força]


# ---------- pôr peças na grelha ----------

static func _pt(x: int, y: int, k: int) -> void:
	if x >= 0 and x < L and y >= 0 and y < A:
		g[y * L + x] = k


static var _dobrados := {}


## Um molde desenhado à mão, ao dobro do tamanho e com as quinas arredondadas (Scale2x).
static func _dobrar(mapa: Array) -> Array:
	var chave := "/".join(PackedStringArray(mapa))
	if _dobrados.has(chave):
		return _dobrados[chave]
	var alt := mapa.size()
	var larg := 0
	for l: String in mapa:
		larg = maxi(larg, l.length())
	var ler := func(x: int, y: int) -> int:
		if y < 0 or y >= alt or x < 0:
			return 46
		var l: String = mapa[y]
		return l.unicode_at(x) if x < l.length() else 46
	var out := []
	for y in alt:
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for x in larg:
			var e: int = ler.call(x, y)
			var c: int = ler.call(x, y - 1)
			var d: int = ler.call(x - 1, y)
			var f: int = ler.call(x + 1, y)
			var h: int = ler.call(x, y + 1)
			if c != h and d != f:
				a.append(d if d == c else e)
				a.append(f if c == f else e)
				b.append(d if d == h else e)
				b.append(f if h == f else e)
			else:
				a.append_array([e, e])
				b.append_array([e, e])
		out.append(a)
		out.append(b)
	_dobrados[chave] = out
	return out


static func _por(mapa: Array, ox: float, oy: float, inclina: float = 0.0, arfa: float = 0.0) -> void:
	var g2 := _dobrar(mapa)
	var nl := g2.size()
	var x0 := roundi(ox * F)
	var y0 := roundi(oy * F)
	for r in nl:
		var linha: PackedInt32Array = g2[r]
		var dx := roundi(inclina * F * (1.0 - float(r) / maxf(1.0, nl - 1.0))) if inclina != 0.0 else 0
		for c in linha.size():
			var k := linha[c]
			if k == 46:
				continue
			_pt(x0 + c + dx, y0 + r + (roundi(arfa * F * (c - 22.0) / 22.0) if arfa != 0.0 else 0), k)


static func _linha(a: Vector2, b: Vector2, larg: int, letra: String) -> void:
	var p0 := a * F
	var p1 := b * F
	var n := maxi(1, ceili(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y))))
	var k := letra.unicode_at(0)
	var w := 2 if larg == 1 else 4
	var h := 1 if larg == 1 else 3
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / n)
		for q in w:
			for q2 in h:
				if larg > 1 and q2 != 1 and (q == 0 or q == w - 1):
					continue
				_pt(roundi(p.x) + q, roundi(p.y) + q2, k)


## Uma arma, agarrada em "mao", virada para "ang" graus (0 é para a direita, -90 para cima).
## "pega" é a distância da mão à ponta de trás; "esc" encolhe-a quando aponta para quem vê ou para o fundo.
static func _arma(arma: String, mao: Vector2, ang: float, pega: float, esc: float) -> void:
	var a := deg_to_rad(ang)
	var d := Vector2(cos(a), sin(a))
	var fino := 0.42 * maxf(absf(d.x), absf(d.y)) + 0.01
	for y in A:
		for x in L:
			var q := Vector2(x + 0.5, y + 0.5) / F - mao
			var v := q.x * -d.y + q.y * d.x
			if absf(v) > 6.0:
				continue
			var u := (q.x * d.x + q.y * d.y) / esc + pega
			var k := _perfil(arma, u, v, fino)
			if k != "":
				g[y * L + x] = k.unicode_at(0)


static func _perfil(arma: String, u: float, v: float, fino: float) -> String:
	if u < -0.5:
		return ""
	var m := absf(v)
	match arma:
		"lanca":
			if u > 32.0:
				return ""
			if u > 26.0:
				var w := [1.0, 1.7, 1.7, 1.2, 0.8, 0.5][clampi(int(u - 26.0), 0, 5)] as float
				return ("i" if v <= 0.2 else "I") if m <= w else ""
			return ("q" if u > 24.8 else "w") if m <= fino else ""
		"forquilha":
			if u > 30.0:
				return ""
			if u > 25.0:
				return "i" if absf(m - 2.0) <= 0.6 or m <= 0.5 or (u < 26.2 and m < 2.5) else ""
			return "w" if m <= fino else ""
		"espada":
			if u > 15.0:
				return ""
			if u < 2.5:
				return "q" if m <= fino else ""
			if u < 3.6:
				return "g" if m <= 2.2 else ""
			return ("i" if v <= 0.1 else "I") if m <= (1.05 if u < 13.6 else 0.6) else ""
		"alfange":
			var c := v + pow(maxf(0.0, u - 4.0) / 9.0, 2.0) * 2.0
			if u > 13.5:
				return ""
			if u < 2.5:
				return "q" if m <= fino else ""
			if u < 3.6:
				return "g" if m <= 1.6 else ""
			return ("i" if c <= 0.2 else "I") if absf(c) <= (1.0 if u < 8.0 else 1.4) else ""
		"katana":
			var ck := v + pow(maxf(0.0, u - 5.0) / 14.0, 2.0) * 2.4
			if u > 19.0:
				return ""
			if u < 5.0:
				return "q" if m <= fino else ""
			if u < 6.0:
				return "g" if m <= 1.6 else ""
			return ("i" if ck <= 0.0 else "I") if absf(ck) <= 0.85 else ""
		"machado":
			if u > 14.0:
				return ""
			if u > 9.0 and v < 0.0 and v > -4.6 and absf(u - 11.5) < 1.2 + m * 0.35:
				return "i" if v < -3.2 else "I"
			return "w" if m <= fino else ""
		"machadao":
			if u > 25.0:
				return ""
			if u > 18.0 and m > 0.4 and m < 4.6 and absf(u - 21.5) < 1.0 + m * 0.62:
				return "i" if m > 3.2 else "I"
			return "w" if m <= fino else ""
		"punhal":
			if u > 9.0:
				return ""
			return "q" if u < 2.0 and m <= fino else ("i" if u >= 2.0 and m <= 0.7 else "")
	return ""


## O risco de luz que a arma deixa: um arco entre dois ângulos, que se apaga para trás.
static func _arco_luz(centro: Vector2, a0: float, a1: float, r0: float, r1: float, achata: float = 1.0) -> void:
	for y in A:
		for x in L:
			var q := Vector2(x, y) / F - centro
			q.y /= achata
			var r := q.length()
			if r < r0 or r > r1:
				continue
			var an := rad_to_deg(q.angle())
			var p := -1.0
			for volta: float in [-360.0, 0.0, 360.0]:
				var t := (an + volta - a0) / (a1 - a0)
				if t >= 0.0 and t <= 1.0:
					p = maxf(p, t)
			# um crescente: começa em nada e alarga até à lâmina
			if p < 0.0 or r < lerpf(r1 - 0.4, r0, p * p):
				continue
			# em três degraus, como o resto do desenho
			_rasto.append([x, y, [0.3, 0.55, 0.85][clampi(int(p * 3.0), 0, 2)]])


# ---------- pernas ----------

const PASSO_X: Array[float] = [4.0, 2.0, -1.0, -4.0, -2.0, 2.0]
const PASSO_Y: Array[float] = [0.0, 0.0, 0.0, 1.0, 3.0, 2.0]
const CORRE_X: Array[float] = [6.0, 2.0, -3.0, -6.0, -3.0, 3.0]
const CORRE_Y: Array[float] = [0.0, 0.0, 1.0, 3.0, 5.0, 4.0]


static func _perna(anca: Vector2, pe: Vector2, joelho: float, letra: String, de_lado: bool) -> void:
	var meio := (anca + pe) * 0.5 + Vector2(joelho, 0)
	_linha(anca, meio, 2, letra)
	_linha(meio, pe + Vector2(0, -2), 2, letra)
	_por(["ff.", "fff"] if de_lado else ["ff", "ff"], pe.x, pe.y - 1.0)


## "modo": parado, andar, correr, guarda, estoca, recua, largo, ajoelha. "q" é a passada (0 a 5).
static func _pernas(vista: int, modo: String, q: int, dx: float, dy: float, malha: bool) -> void:
	var l1 := "m" if malha else "l"
	var l2 := "T" if malha else "L"
	var y0 := OY + 17.0 + dy
	var chao := OY + 23.0
	if vista == Figuras.DIREITA:
		var x0 := OX + 5.0 + dx
		var fa := Vector2.ZERO                       # (para a frente, para cima)
		var fb := Vector2.ZERO
		match modo:
			"andar":
				fa = Vector2(PASSO_X[q], PASSO_Y[q])
				fb = Vector2(PASSO_X[(q + 3) % 6], PASSO_Y[(q + 3) % 6])
			"correr":
				fa = Vector2(CORRE_X[q], CORRE_Y[q])
				fb = Vector2(CORRE_X[(q + 3) % 6], CORRE_Y[(q + 3) % 6])
			"guarda":
				fa = Vector2(3, 0)
				fb = Vector2(-3, 0)
			"estoca":
				fa = Vector2(6, 0)
				fb = Vector2(-5, 0)
			"recua":
				fa = Vector2(1, 0)
				fb = Vector2(-4, 0)
			"largo":
				fa = Vector2(2, 0)
				fb = Vector2(-2, 0)
			"ajoelha":
				_linha(Vector2(x0, y0), Vector2(x0 + 4, chao - 2), 2, l1)
				_linha(Vector2(x0 + 4, chao), Vector2(x0 - 2, chao), 2, l1)
				_por(["ff"], int(x0) - 4, int(chao))
				return
		var base := OX + 5.0
		_perna(Vector2(x0, y0), Vector2(base + fb.x, chao - fb.y), 1.0 + (1.0 if fb.y > 1.0 else 0.0), l2, true)
		_perna(Vector2(x0, y0), Vector2(base + fa.x, chao - fa.y), 1.0 + (1.0 if fa.y > 1.0 else 0.0), l1, true)
		return
	var ea := 0.0
	var eb := 0.0
	var abre := 0.0
	match modo:
		"andar":
			ea = PASSO_Y[q]
			eb = PASSO_Y[(q + 3) % 6]
		"correr":
			ea = CORRE_Y[q] * 0.9
			eb = CORRE_Y[(q + 3) % 6] * 0.9
		"guarda", "recua":
			abre = 1.0
		"estoca":
			abre = 1.0
			ea = 1.0
		"largo":
			abre = 1.0
		"ajoelha":
			_por(["lll.lll", "ff...ff"] if not malha else ["mmm.mmm", "ff...ff"], OX + 3 + int(dx), int(chao) - 1)
			return
	_perna(Vector2(OX + 4 + dx, y0), Vector2(OX + 4 - abre, chao - ea), 0.0, l1, false)
	_perna(Vector2(OX + 7 + dx, y0), Vector2(OX + 7 + abre, chao - eb), 0.0, l1, false)


# ---------- o que faz o corpo em cada pose ----------

## [pernas, passada, desvio x, desvio y, inclinação, cabeça x, cabeça y]
static func _postura(vista: int, pose: int) -> Array:
	var lado := vista == Figuras.DIREITA
	var s := 1.0 if lado else 0.0
	# de frente e de costas, avançar é mexer-se para baixo ou para cima no ecrã
	var av := 1.0 if vista == Figuras.FRENTE else (-1.0 if vista == Figuras.COSTAS else 0.0)
	if pose < 2:
		return ["parado", 0, 0.0, float(pose), 0.0, 0.0, 0.0]
	if pose < GUARDA:
		var q := pose - ANDAR
		return ["andar", q, 0.0, [0.0, -1.0, 0.0, 0.0, -1.0, 0.0][q], 1.0 * s, 0.0, 0.0]
	if pose >= CORRER and pose < FUGA:
		var c := pose - CORRER
		return ["correr", c, 1.0 * s, [0.0, -1.0, -2.0, 0.0, -1.0, -2.0][c] + 1.0, 3.0 * s, 0.0, 0.0]
	if pose >= FUGA and pose < CAIR:
		var f: int = [0, 1, 3, 4][pose - FUGA]
		return ["correr", f, 1.0 * s, [0.0, -1.0, 0.0, -1.0][pose - FUGA], 2.0 * s, 0.0, 0.0]
	match pose:
		GUARDA:
			return ["guarda", 0, 0.0, 1.0, 1.0 * s, 0.0, 0.0]
		GUARDA + 1:
			return ["guarda", 0, 1.0 * s, 2.0, 1.0 * s, 0.0, 0.0]
		GOLPE_A:
			return ["recua", 0, -1.0 * s, 1.0 - av, -2.0 * s, 0.0, 0.0]
		GOLPE_A + 1:
			return ["guarda", 0, 1.0 * s, 0.0, 1.0 * s, 0.0, 0.0]
		GOLPE_A + 2, GOLPE_B + 1:
			return ["estoca", 0, 2.0 * s, 1.0 + av, 3.0 * s, 0.0, 0.0]
		GOLPE_A + 3, GOLPE_B + 2:
			return ["guarda", 0, 1.0 * s, 1.0, 2.0 * s, 0.0, 0.0]
		GOLPE_B:
			return ["guarda", 0, -1.0 * s, 1.0 - av, -1.0 * s, 0.0, 0.0]
		APARAR:
			return ["recua", 0, -1.0 * s, 2.0, -1.0 * s, 0.0, 1.0]
		SOFRE:
			return ["recua", 0, -2.0 * s, 1.0 - av, -3.0 * s, -1.0 * s if lado else 1.0, 0.0]
		BRADO:
			return ["largo", 0, 0.0, 0.0, 0.0, 0.0, 0.0]
		BRADO + 1:
			return ["largo", 0, 0.0, -1.0, -1.0 * s, 0.0, -1.0]
		CAIR:
			return ["recua", 0, -2.0 * s, 0.0, -4.0 * s, -1.0, 0.0]
		CAIR + 1, CAIR + 2:
			return ["ajoelha", 0, -2.0 * s, 4.0, -4.0 * s, -1.0, 1.0]
		CANSADO:
			return ["largo", 0, 0.0, 2.0, 2.0 * s, 0.0, 1.0]
	return ["parado", 0, 0.0, 0.0, 0.0, 0.0, 0.0]


## Onde fica a mão da arma e para onde ela aponta: [x, y, ângulo, encolhe, atrás do corpo].
static func _mao(classe: String, vista: int, pose: int) -> Array:
	var c := pose
	if pose >= ANDAR and pose < GUARDA:
		c = PARADO
	elif pose >= CORRER and pose < FUGA:
		c = CORRER
	if vista == Figuras.DIREITA:
		match classe:
			HASTE:
				match c:
					GUARDA: return [7, 13, -14, 1.0, false]
					GUARDA + 1: return [8, 13, -10, 1.0, false]
					GOLPE_A: return [1, 13, -6, 1.0, false]
					GOLPE_A + 1: return [8, 12, -2, 1.0, false]
					GOLPE_A + 2: return [15, 13, 2, 1.0, false]
					GOLPE_A + 3: return [9, 13, -6, 1.0, false]
					GOLPE_B: return [1, 6, 8, 1.0, false]
					GOLPE_B + 1: return [13, 8, 22, 1.0, false]
					GOLPE_B + 2: return [7, 8, 6, 1.0, false]
					APARAR: return [8, 10, -62, 1.0, false]
					SOFRE: return [6, 15, -60, 1.0, false]
					BRADO: return [8, 6, -80, 1.0, false]
					BRADO + 1: return [8, 2, -96, 1.0, false]
					CORRER: return [6, 14, -4, 1.0, false]
					CANSADO: return [10, 12, -88, 1.0, true]
				return [8, 14, -90, 1.0, true]
			CORTE:
				match c:
					GUARDA: return [10, 13, -58, 1.0, false]
					GUARDA + 1: return [10, 14, -50, 1.0, false]
					GOLPE_A: return [2, 4, -158, 1.0, false]
					GOLPE_A + 1: return [9, 2, -62, 1.0, false]
					GOLPE_A + 2: return [13, 13, 22, 1.0, false]
					GOLPE_A + 3: return [11, 16, 58, 1.0, false]
					GOLPE_B: return [1, 15, 150, 1.0, false]
					GOLPE_B + 1: return [14, 10, -12, 1.0, false]
					GOLPE_B + 2: return [11, 7, -70, 1.0, false]
					APARAR: return [11, 7, -112, 1.0, false]
					SOFRE: return [3, 15, 120, 1.0, false]
					BRADO: return [9, 4, -80, 1.0, false]
					BRADO + 1: return [9, 0, -88, 1.0, false]
					CORRER: return [3, 6, -128, 1.0, false]
					CANSADO: return [11, 17, 84, 1.0, false]
				return [7, 16, 62, 1.0, false]
			DOIS:
				match c:
					GUARDA: return [8, 13, -48, 1.0, false]
					GUARDA + 1: return [9, 14, -42, 1.0, false]
					GOLPE_A: return [3, 2, -140, 1.0, false]
					GOLPE_A + 1: return [10, 1, -58, 1.0, false]
					GOLPE_A + 2: return [13, 14, 28, 1.0, false]
					GOLPE_A + 3: return [10, 16, 52, 1.0, false]
					GOLPE_B: return [0, 13, 172, 1.0, false]
					GOLPE_B + 1: return [13, 11, -8, 1.0, false]
					GOLPE_B + 2: return [11, 7, -64, 1.0, false]
					APARAR: return [10, 9, -118, 1.0, false]
					SOFRE: return [4, 14, -100, 1.0, false]
					BRADO: return [8, 5, -84, 1.0, false]
					BRADO + 1: return [8, 1, -92, 1.0, false]
					CORRER: return [5, 12, -124, 1.0, false]
					CANSADO: return [10, 13, 90, 1.0, false]
				return [6, 14, -112, 1.0, true]
	elif vista == Figuras.FRENTE:
		match classe:
			HASTE:
				match c:
					GUARDA: return [10, 14, 100, 0.55, false]
					GUARDA + 1: return [10, 15, 98, 0.55, false]
					GOLPE_A: return [11, 9, 94, 0.36, false]
					GOLPE_A + 1: return [10, 12, 95, 0.5, false]
					GOLPE_A + 2: return [8, 17, 94, 0.78, false]
					GOLPE_A + 3: return [10, 14, 96, 0.55, false]
					GOLPE_B: return [12, 4, 70, 0.4, false]
					GOLPE_B + 1: return [9, 12, 104, 0.8, false]
					GOLPE_B + 2: return [11, 9, 90, 0.5, false]
					APARAR: return [9, 12, -160, 0.8, false]
					SOFRE: return [12, 14, -70, 1.0, false]
					BRADO: return [12, 6, -86, 1.0, false]
					BRADO + 1: return [12, 2, -92, 1.0, false]
					CORRER: return [10, 14, 100, 0.5, false]
				return [11, 14, -90, 1.0, false]
			CORTE:
				match c:
					GUARDA: return [11, 14, -70, 0.9, false]
					GUARDA + 1: return [11, 15, -66, 0.9, false]
					GOLPE_A: return [12, 3, -60, 1.0, false]
					GOLPE_A + 1: return [13, 9, 10, 1.0, false]
					GOLPE_A + 2: return [8, 17, 118, 1.0, false]
					GOLPE_A + 3: return [6, 16, 150, 0.9, false]
					GOLPE_B: return [3, 14, 170, 1.0, false]
					GOLPE_B + 1: return [11, 16, 40, 1.0, false]
					GOLPE_B + 2: return [12, 11, -40, 1.0, false]
					APARAR: return [10, 9, -165, 1.0, false]
					SOFRE: return [12, 15, 50, 1.0, false]
					BRADO: return [12, 5, -80, 1.0, false]
					BRADO + 1: return [12, 1, -88, 1.0, false]
					CORRER: return [12, 5, -70, 1.0, false]
				return [11, 15, 84, 0.9, false]
			DOIS:
				match c:
					GUARDA: return [9, 14, -64, 0.95, false]
					GUARDA + 1: return [9, 15, -60, 0.95, false]
					GOLPE_A: return [10, 3, -64, 1.0, false]
					GOLPE_A + 1: return [12, 10, 4, 1.0, false]
					GOLPE_A + 2: return [7, 17, 108, 0.95, false]
					GOLPE_A + 3: return [5, 16, 140, 0.9, false]
					GOLPE_B: return [2, 13, -172, 1.0, false]
					GOLPE_B + 1: return [10, 16, 38, 1.0, false]
					GOLPE_B + 2: return [11, 11, -40, 1.0, false]
					APARAR: return [9, 10, -170, 1.0, false]
					SOFRE: return [11, 14, -50, 1.0, false]
					BRADO: return [11, 5, -84, 1.0, false]
					BRADO + 1: return [11, 1, -90, 1.0, false]
					CORRER: return [10, 11, -50, 1.0, false]
				return [10, 14, -82, 1.0, false]
	else:
		match classe:
			HASTE:
				match c:
					GUARDA: return [2, 12, -84, 0.6, true]
					GUARDA + 1: return [2, 13, -82, 0.6, true]
					GOLPE_A: return [1, 14, -86, 0.4, true]
					GOLPE_A + 1: return [2, 11, -84, 0.55, true]
					GOLPE_A + 2: return [4, 7, -84, 0.8, true]
					GOLPE_A + 3: return [2, 11, -84, 0.6, true]
					GOLPE_B: return [0, 5, -110, 0.4, true]
					GOLPE_B + 1: return [3, 4, -76, 0.8, true]
					GOLPE_B + 2: return [1, 7, -88, 0.5, true]
					APARAR: return [3, 10, -20, 0.8, true]
					SOFRE: return [0, 14, -110, 1.0, false]
					BRADO: return [0, 6, -94, 1.0, false]
					BRADO + 1: return [0, 2, -88, 1.0, false]
					CORRER: return [2, 12, -80, 0.55, true]
				return [1, 14, -90, 1.0, false]
			CORTE:
				match c:
					GUARDA: return [1, 12, -108, 0.9, true]
					GUARDA + 1: return [1, 13, -112, 0.9, true]
					GOLPE_A: return [0, 3, -120, 1.0, false]
					GOLPE_A + 1: return [1, 5, -92, 1.0, true]
					GOLPE_A + 2: return [6, 5, -42, 1.0, true]
					GOLPE_A + 3: return [8, 9, -14, 0.9, true]
					GOLPE_B: return [9, 11, -10, 1.0, true]
					GOLPE_B + 1: return [2, 7, -128, 1.0, true]
					GOLPE_B + 2: return [0, 10, -160, 1.0, false]
					APARAR: return [3, 8, -16, 1.0, true]
					SOFRE: return [0, 15, 130, 1.0, false]
					BRADO: return [0, 5, -100, 1.0, false]
					BRADO + 1: return [0, 1, -92, 1.0, false]
					CORRER: return [0, 5, -110, 1.0, false]
				return [1, 15, 96, 0.9, false]
			DOIS:
				match c:
					GUARDA: return [3, 12, -112, 0.95, true]
					GUARDA + 1: return [3, 13, -116, 0.95, true]
					GOLPE_A: return [2, 3, -118, 1.0, false]
					GOLPE_A + 1: return [4, 4, -90, 1.0, true]
					GOLPE_A + 2: return [8, 5, -40, 1.0, true]
					GOLPE_A + 3: return [9, 9, -10, 0.9, true]
					GOLPE_B: return [10, 11, -6, 1.0, true]
					GOLPE_B + 1: return [3, 6, -130, 1.0, true]
					GOLPE_B + 2: return [1, 10, -160, 1.0, false]
					APARAR: return [4, 9, -12, 1.0, true]
					SOFRE: return [1, 14, -130, 1.0, false]
					BRADO: return [1, 5, -96, 1.0, false]
					BRADO + 1: return [1, 1, -90, 1.0, false]
					CORRER: return [2, 11, -130, 1.0, false]
				return [2, 14, -98, 1.0, false]
	return [7, 14, -90, 1.0, true]


static func _pega(arma: String, pose: int) -> float:
	match arma:
		"lanca", "forquilha":
			return 9.0 if pose < GUARDA or pose in [CANSADO, SOFRE] else (12.0 if pose in [BRADO, BRADO + 1] else 15.0)
		"machadao":
			return 9.0
		"katana":
			return 3.0
	return 1.0


## O arco de luz de cada golpe: [de, até] em graus, conforme a vista; vazio se for uma estocada.
static func _luz(classe: String, vista: int, pose: int) -> Array:
	if classe != CORTE and classe != DOIS:
		return []
	if vista == Figuras.DIREITA:
		match pose:
			11: return [-160.0, -60.0]
			12: return [-80.0, 24.0]
			15: return [130.0, -14.0]
	elif vista == Figuras.FRENTE:
		match pose:
			11: return [-70.0, 12.0]
			12: return [0.0, 120.0]
			15: return [160.0, 38.0]
	else:
		match pose:
			11: return [-160.0, -90.0]
			12: return [-120.0, -40.0]
			15: return [-10.0, -130.0]
	return []


# ---------- um peão ----------

static func _tronco_sem_bracos(vista: int, armadura: String, tira_e: bool, tira_d: bool) -> Array:
	var out := []
	for linha: String in Figuras._tronco(vista, armadura):
		var n := ""
		for c in linha.length():
			var k := linha[c]
			if vista == Figuras.DIREITA:
				if c in [5, 6] and out.size() >= 2 and out.size() <= 6:
					k = linha[7]
			elif (tira_e and c <= 2) or (tira_d and c >= 10):
				k = "."
			n += k
		out.append(n)
	return out


static func _braco(ombro: Vector2, mao: Vector2, letra: String) -> void:
	var meio := (ombro + mao) * 0.5 + Vector2(0, 1.0 if mao.y > ombro.y - 3.0 else 0.0)
	_linha(ombro, meio, 2, letra)
	_linha(meio, mao, 2, letra)
	_por(["ss", "ss"], mao.x, mao.y)


static func _cabeca(tipo: String, v: int, vista: int, x: float, y: float) -> void:
	_por(Figuras.CARA[vista], x, y)
	if Figuras._meu.has("pala") and vista != 0:
		# a pala do olho e a fita que a segura
		_por(["yykkkkyy." if vista == 1 else "..kkkkk.."], x + 2, y + 2)
		_por(["kk"], x + (4 if vista == 1 else 7), y + 3)
	var barba: String = Figuras.BARBAS[v % 3]
	var elmo: String = Figuras._kit(tipo, v, "elmo")
	if barba != "" and elmo != "fechado" and elmo != "coroa":
		for linha: Array in Figuras.BARBA[barba][vista]:
			_por([linha[1]], x, y + int(linha[0]))
	if elmo != "":
		var e: Array = Figuras.ELMOS[elmo][vista]
		_por(e[1], x, y + int(e[0]))
		# um pano atado ao elmo, com as pontas soltas atrás: no meio da luta é o que diz de quem é cada um
		var fita: int = {"fechado": 3, "nasal": 5, "ferro": 3}.get(elmo, -1)
		if fita >= 0:
			var yb := y + int(e[0]) + fita
			if vista == Figuras.COSTAS:
				_por(["...ttttttt...", "...tttTTtt...", ".....tTt.....", ".....tTt.....", "......Tt.....", "......T......"] if elmo != "ferro" else ["...ttttttt..."], x, yb - (1 if elmo == "nasal" else 0))
			elif vista == Figuras.FRENTE:
				_por(["...ttttttt...", "...TTTTTTT..."] if elmo == "fechado" else ["...ttttttt..."], x, yb)
			else:
				_por(["...ttttttt...", ".ttTTTTTTT...", ".tT..........", "tT..........."] if elmo == "fechado" else (["...ttttttt...", ".tt..........", "tT..........."]), x, yb)


static func _escudo(qual: String, vista: int, dx: int, dy: int) -> void:
	if qual == "":
		return
	var r := 5 if qual == "grande" else 4
	if vista == Figuras.FRENTE:
		if qual == "amendoa":
			_por(Figuras.AMENDOA, OX - 2 + dx, OY + 9 + dy)
		else:
			_por(Figuras._escudo_redondo(r), OX + 1 - r + dx, OY + 14 - r + dy)
	elif vista == Figuras.COSTAS:
		if qual == "amendoa":
			_por(Figuras.AMENDOA_COSTAS, OX + 8 + dx, OY + 9 + dy)
		else:
			_por(Figuras._escudo_costas(r), OX + 11 - r + dx, OY + 14 - r + dy)
	else:
		_por(Figuras.AMENDOA_LADO if qual == "amendoa" else ([".w.", "wow", "wow", "wow", "woo", "wiO", "wOO", "wOw", "wOw", "wOw", ".w."] if qual == "grande" else Figuras.REDONDO_LADO), OX + 9 + dx, OY + 9 + dy)


static func _peao(tipo: String, v: int, vista: int, pose: int) -> void:
	if pose == CORPO:
		_corpo_no_chao(tipo, v, vista)
		return
	var arma: String = Figuras._kit(tipo, v, "arma")
	var escudo: String = Figuras._kit(tipo, v, "escudo")
	var armadura: String = Figuras._kit(tipo, v, "corpo")
	var malha: bool = Figuras._kit(tipo, v, "pernas") == "malha"
	var classe: String = CLASSES.get(arma, CORTE)
	var manga: String = Figuras.ARMADURAS[armadura][1]
	var ps := _postura(vista, pose)
	var dx := float(ps[2])
	var dy := float(ps[3])
	var inc := float(ps[4])
	var lado := vista == Figuras.DIREITA
	var foge := pose >= FUGA and pose < CAIR
	var cai := pose >= CAIR and pose < CORPO
	# com arco e besta, de perto luta-se de punhal
	if classe in [ARCO, BESTA] and pose >= GOLPE_B and pose <= GOLPE_B + 2:
		arma = "punhal"
		classe = CORTE
	var atira := classe in [ARCO, BESTA]
	var m := _mao(classe, vista, pose) if not atira else [7, 14, 0, 1.0, false]
	var corpo := Vector2(OX + dx, OY + dy)
	var mao := corpo + Vector2(m[0], m[1])
	if lado and pose >= ANDAR and pose < GUARDA:
		mao.x += PASSO_X[(pose - ANDAR + 3) % 6] * 0.3
	var ombro := corpo + (Vector2(5 + inc * 0.8, 10) if lado else (Vector2(10, 9) if vista == Figuras.FRENTE else Vector2(1, 9)))
	var ombro2 := corpo + (Vector2(6 + inc * 0.8, 10) if lado else (Vector2(1, 9) if vista == Figuras.FRENTE else Vector2(10, 9)))
	if cai or foge:
		# larga tudo: os braços vão ao ar
		var q := pose - FUGA if foge else 0
		mao = corpo + ([Vector2(10, 5), Vector2(9, 7), Vector2(3, 6), Vector2(4, 4)][q] if lado and foge else (Vector2(-3, 4) if lado else ombro - corpo + Vector2(2 if vista == Figuras.FRENTE else -2, -6 + (q & 1) * 3)))
	var esx := 0
	var esy := 0
	if escudo != "":
		if pose in [GUARDA, GUARDA + 1, GOLPE_A + 3, GOLPE_B + 2]:
			esx = 1 if lado else (1 if vista == Figuras.FRENTE else -1)
			esy = -2
		elif pose == APARAR:
			esx = 2 if lado else (4 if vista == Figuras.FRENTE else -4)
			esy = -6
		elif pose in [GOLPE_A, GOLPE_B]:
			esx = 2 if lado else 0
			esy = -2
		elif pose in [GOLPE_A + 2, GOLPE_B + 1]:
			esx = -4 if lado else (-2 if vista == Figuras.FRENTE else 2)
		elif pose == SOFRE:
			esx = -3 if lado else 0
			esy = 1
		elif pose >= CORRER and pose < FUGA:
			esy = -1
		elif pose in [BRADO, BRADO + 1]:
			esy = -2
	if atira:
		_peao_atira(tipo, v, vista, pose, arma, armadura, malha, manga, ps, corpo)
		return
	var pega := _pega(arma, pose)
	var solta := foge or cai
	var tras: bool = m[4]
	if tras and not solta:
		_arma(arma, mao + Vector2(0.5, 0.5), m[2], pega, m[3])
		if classe != HASTE or pose >= GUARDA:
			_braco(ombro, mao, manga)
	_pernas(vista, ps[0], ps[1], dx, dy, malha)
	_por(_tronco_sem_bracos(vista, armadura, true, true), corpo.x, corpo.y + 8, inc)
	if escudo == "" and not solta and not lado:
		# a outra mão: agarra a haste ou vai solta
		var m2 := mao + Vector2(cos(deg_to_rad(m[2])), sin(deg_to_rad(m[2]))) * (-5.0 if classe != HASTE else 6.0) * float(m[3])
		if classe == CORTE or pose < GUARDA:
			m2 = ombro2 + Vector2(0, 6)
		_braco(ombro2, m2, manga)
	elif solta and not lado:
		_braco(ombro2, ombro2 + Vector2(-2 if vista == Figuras.FRENTE else 2, -5), manga)
	elif escudo != "" and vista == Figuras.FRENTE:
		_braco(ombro2, ombro2 + Vector2(1 + esx, 5 + esy), manga)
	_cabeca(tipo, v, vista, corpo.x + inc + float(ps[5]), corpo.y + float(ps[6]))
	if not solta:
		_escudo(escudo, vista, int(dx) + esx, int(dy) + esy)
	if not tras and not solta:
		_arma(arma, mao + Vector2(0.5, 0.5), m[2], pega, m[3])
	if (not tras and not solta) or (tras and lado) or solta:
		if lado and classe == DOIS and not solta:
			_braco(ombro2, mao - Vector2(cos(deg_to_rad(m[2])), sin(deg_to_rad(m[2]))) * 4.0, manga)
		if lado and classe == HASTE and escudo == "" and pose >= GUARDA and not solta:
			_braco(ombro2, mao + Vector2(cos(deg_to_rad(m[2])), sin(deg_to_rad(m[2]))) * 6.0, manga)
		_braco(ombro, mao, manga)
	var lz := _luz(classe, vista, pose)
	if not lz.is_empty():
		var comp: float = {"espada": 15.0, "alfange": 13.0, "machado": 13.0, "katana": 17.0, "machadao": 18.0, "punhal": 9.0}.get(arma, 13.0)
		_arco_luz(corpo + Vector2(6 + inc, 9), lz[0], lz[1], comp * 0.75, comp + 7.0, 1.0 if lado else 0.75)
	if pose == CAIR + 2:
		_rodar(-52.0 if lado else 58.0, Vector2(OX + 5, OY + 22))


## Arqueiros e besteiros: armar, esticar, largar e ir buscar outra flecha.
static func _peao_atira(tipo: String, v: int, vista: int, pose: int, arma: String, armadura: String, malha: bool, manga: String, ps: Array, corpo: Vector2) -> void:
	var lado := vista == Figuras.DIREITA
	var frente := vista == Figuras.FRENTE
	var inc := float(ps[4])
	var solta := pose >= FUGA and pose < CORPO
	var arco := arma == "arco"
	if pose in [GOLPE_A, GOLPE_A + 1, GOLPE_A + 2]:
		inc = -1.0 if lado else 0.0
	var fase := -1                   # 0 arma, 1 estica, 2 larga, 3 vai à aljava
	if pose >= GOLPE_A and pose <= GOLPE_A + 3:
		fase = pose - GOLPE_A
	var ombro := corpo + (Vector2(5 + inc, 10) if lado else Vector2(10 if frente else 1, 9))
	var ombro2 := corpo + (Vector2(6 + inc, 10) if lado else Vector2(1 if frente else 10, 9))
	# aljava às costas
	var al := ["e.e", "eee", "qqq", "qWq", "qqq", "qWq", "qqq", ".q."] if arco else ["i.i", "qqq", "qWq", "qqq", "qqq"]
	if vista != Figuras.COSTAS and not (pose >= CAIR):
		_por(al, corpo.x + (1 if lado else 9), corpo.y + (8 if arco else 13))
	if vista == Figuras.COSTAS and fase >= 0 and fase < 3:
		_arco_na_mao(arma, vista, corpo, fase, true)
	_pernas(vista, ["guarda", "guarda", "guarda", "largo"][fase] if fase >= 0 else String(ps[0]), int(ps[1]), float(ps[2]), float(ps[3]), malha)
	_por(_tronco_sem_bracos(vista, armadura, true, true), corpo.x, corpo.y + 8, inc)
	if vista == Figuras.COSTAS:
		_por(al, corpo.x + 6, corpo.y + 7)
	_cabeca(tipo, v, vista, corpo.x + inc + float(ps[5]), corpo.y + float(ps[6]))
	if solta:
		_braco(ombro, ombro + Vector2(3 if lado else (2 if frente else -2), -5), manga)
		if not lado:
			_braco(ombro2, ombro2 + Vector2(-2 if frente else 2, -5), manga)
		if pose == CAIR + 2:
			_rodar(-52.0 if lado else 58.0, Vector2(OX + 5, OY + 22))
		return
	if fase >= 0 and fase < 3:
		if vista != Figuras.COSTAS:
			_arco_na_mao(arma, vista, corpo, fase, false)
		if lado:
			_braco(ombro2, corpo + Vector2(11, 10), manga)
			_braco(ombro, corpo + (Vector2([9, 4, 2][fase], 10) if arco else Vector2(6, 12)), manga)
		elif frente:
			_braco(ombro, corpo + Vector2(9, 13), manga)
			_braco(ombro2, corpo + Vector2([7, 3, 1][fase], [13, 10, 9][fase]) if arco else corpo + Vector2(5, 14), manga)
		else:
			_braco(ombro, corpo + Vector2(1, 5), manga)
			_braco(ombro2, corpo + Vector2([5, 10, 11][fase], [6, 8, 7][fase]), manga)
		return
	# arma na mão, ao lado
	var erg := -6 if pose in [BRADO, BRADO + 1] else 0
	if arco:
		var arc := ["w.", ".w", ".w", ".w", ".w", ".w", ".w", ".w", ".w", ".w", ".w", "w."]
		_por(arc if vista != Figuras.COSTAS else [".w", "w.", "w.", "w.", "w.", "w.", "w.", "w.", "w.", "w.", "w.", ".w"], corpo.x + (8 if lado else (11 if frente else -1)), corpo.y + 9 + erg)
	elif lado:
		_por(["......w", ".qqqqqw", "q.....w"], corpo.x + 5, corpo.y + 14 + erg)
	elif frente:
		_por(["...q...", "...q...", "wwwqwww", "w..q..w"], corpo.x + 3, corpo.y + 14 + erg)
	if fase == 3:
		# a mão por cima do ombro, à procura da flecha
		_braco(ombro, corpo + (Vector2(2, 6) if lado else Vector2(10 if frente else 6, 6)), manga)
	else:
		_braco(ombro, ombro + Vector2(2 if lado else (0 if frente else 0), 5 + erg), manga)
	if not lado:
		_braco(ombro2, ombro2 + Vector2(0, 5), manga)


static func _arco_na_mao(arma: String, vista: int, corpo: Vector2, fase: int, _tras: bool) -> void:
	var x := corpo.x
	var y := corpo.y
	if arma == "besta":
		if vista == Figuras.DIREITA:
			_por(["......ww", "qqqqqqqwi" if fase < 2 else "qqqqqqqw.", "......ww"], x + 6 - (1 if fase == 2 else 0), y + 11)
		elif vista == Figuras.FRENTE:
			_por(["wwwqwww", "w..q..w", "...q...", "...i..."], x + 5, y + 12)
		else:
			_por(["...i...", "w..q..w", "wwwqwww"], x - 1, y + 3)
		return
	if vista == Figuras.DIREITA:
		# o arco dobra mais quanto mais se estica
		if fase == 1:
			_por(["w..", ".w.", ".ww", "..w", "..w", "..w", "..w", "..w", "..w", ".ww", ".w.", "w.."], x + 10, y + 5)
		else:
			_por(["ww.", ".ww", "..w", "..w", "..w", "..w", "..w", "..w", "..w", "..w", ".ww", "ww."], x + 10, y + 5)
		if fase < 2:
			var ate := 10 if fase == 0 else 4
			_linha(Vector2(x + ate, y + 11), Vector2(x + 14, y + 11), 1, "w")
			_por(["i"], x + 15, y + 11)
	elif vista == Figuras.FRENTE:
		_por(["..w.", ".ww.", "ww..", "w...", "w...", "w...", "w...", "ww..", ".ww.", "..w."] if fase == 1 else [".w", ".w", "w.", "w.", "w.", "w.", "w.", "w.", ".w", ".w"], x + 10, y + 9)
		if fase < 2:
			_por(["i", "i"], x + 10, y + 14)
	else:
		_por(["w..", ".w.", ".ww", "..w", "..w", "..w", ".ww", ".w.", "w.."], x - 1, y - 2)
		if fase < 2:
			_por(["i", "w", "w"], x + 1, y - 2)


## Deitado: o mesmo boneco, com a mesma roupa, tombado no chão.
static func _corpo_no_chao(tipo: String, v: int, vista: int) -> void:
	var de := Figuras.COSTAS if vista == 1 else Figuras.FRENTE
	var armadura: String = Figuras._kit(tipo, v, "corpo")
	_pernas(de, "largo", 0, 0, 0, Figuras._kit(tipo, v, "pernas") == "malha")
	_por(_tronco_sem_bracos(de, armadura, true, true), OX, OY + 8)
	var manga: String = Figuras.ARMADURAS[armadura][1]
	_braco(Vector2(OX + 1, OY + 9), Vector2(OX - 2, OY + 5 if vista == 0 else OY + 13), manga)
	_braco(Vector2(OX + 10, OY + 9), Vector2(OX + 13, OY + 14 if vista == 0 else OY + 6), manga)
	_cabeca(tipo, v, de, OX, OY)
	var velho := g.duplicate()
	g.fill(0)
	var direita := vista == 1
	for ty in 13 * F:
		for tx in 30 * F:
			var sx := roundi(ty * 19.0 / 12.0) + (OX - 3) * F
			var sy := (tx if not direita else 30 * F - 1 - tx) + (OY - 5) * F
			var k := velho[sy * L + sx]
			if k != 0:
				_pt((int(PE.x) - 15) * F + tx, (int(PE.y) - 10) * F + ty, k)


static func _rodar(graus: float, eixo: Vector2) -> void:
	var velho := g.duplicate()
	g.fill(0)
	eixo *= F
	var a := deg_to_rad(-graus)
	var ca := cos(a)
	var sa := sin(a)
	for y in A:
		for x in L:
			var q := Vector2(x, y) - eixo
			var sx := roundi(q.x * ca - q.y * sa + eixo.x)
			var sy := roundi(q.x * sa + q.y * ca + eixo.y)
			if sx >= 0 and sx < L and sy >= 0 and sy < A:
				g[y * L + x] = velho[sy * L + sx]


# ---------- a cavalo ----------

## Galope: [mão A x, mão A alto, mão B x, alto, pé A x, alto, pé B x, alto, arfar, subir]
const GALOPE := [
	[8, 3, 6, 2, -7, 2, -5, 1, 0.0, -2],
	[5, 0, 7, 2, -6, 4, -7, 3, 1.0, -1],
	[0, 0, 3, 0, -2, 5, -4, 5, 1.5, 0],
	[-4, 3, -2, 1, 5, 2, 3, 3, 0.0, 0],
	[-3, 5, -4, 4, 5, 0, 6, 1, -1.5, -1],
	[4, 5, 2, 5, 0, 0, 2, 0, -1.5, -1],
]


static func _pata(anca: Vector2, pe: Vector2, letra: String, para_tras: bool) -> void:
	var meio := (anca + pe) * 0.5 + Vector2(-1.0 if para_tras else 1.0, 0)
	_linha(anca, meio, 2, letra)
	_linha(meio, pe - Vector2(0, 1), 1 if letra == "B" else 2, letra)
	_por(["dd"], pe.x, pe.y)


static func _montado(tipo: String, v: int, vista: int, pose: int) -> void:
	var general := tipo == "general"
	var arco := tipo == "arqcav"
	var carro := tipo == "carros"
	var corpo: String = Figuras._kit(tipo, v, "corpo")
	var manga: String = Figuras.ARMADURAS[corpo][1]
	var chao := int(PE.y)
	if pose == CORPO:
		_por(Figuras.CAVALO_MORTO, OX - 4, chao - 5)
		_por(["xxxx", "xxxx", "XXXX"], OX + 5, chao - 4)
		return
	# o que faz o cavalo
	var f := [2, 0, 2, 0, -2, 0, -2, 0, 0.0, 0]
	var galopa := (pose >= CORRER and pose < CAIR) or pose in [GOLPE_A, GOLPE_A + 1, GOLPE_A + 2, GOLPE_A + 3]
	if pose == 1:
		f = [2, 0, 2, 0, -2, 0, -2, 0, 0.4, 0]
	elif pose >= ANDAR and pose < GUARDA:
		var q := pose - ANDAR
		var p := (q + 3) % 6
		f = [PASSO_X[q] * 0.9, PASSO_Y[q], PASSO_X[p] * 0.9, PASSO_Y[p], PASSO_X[p] * 0.9, PASSO_Y[p], PASSO_X[q] * 0.9, PASSO_Y[q], 0.0, -1 if q % 3 == 1 else 0]
	elif pose >= CORRER and pose < FUGA:
		f = GALOPE[pose - CORRER]
	elif pose >= FUGA and pose < CAIR:
		f = GALOPE[[0, 2, 3, 5][pose - FUGA]]
	elif galopa:
		f = GALOPE[[4, 0, 1, 3][pose - GOLPE_A]]
	elif pose in [SOFRE, BRADO + 1, CAIR]:
		f = [5, 9, 7, 7, 1, 0, -2, 0, -6.0, -3]              # empina-se
	elif pose in [BRADO, GOLPE_B + 1]:
		f = [4, 5, 3, 3, 0, 0, -2, 0, -3.0, -1]
	elif pose == CAIR + 1 or pose == CAIR + 2:
		f = [6, 0, 7, 0, 1, 0, 0, 0, 5.0, 4]                  # as mãos cedem
	var arfa := float(f[8])
	var topo := chao - 17 + int(f[9])
	var dorso := topo + 7
	var ty := dorso - 6 - (1 if absf(arfa) > 2.0 and arfa < 0.0 else 0)
	var m: Array = [8, 12, -90, 1.0, true]
	var pega := 9.0
	match pose:
		GUARDA, GUARDA + 1: m = [8, 12, -40, 1.0, false]
		GOLPE_A: m = [3, 11, -8, 1.0, false]
		GOLPE_A + 1: m = [8, 12, 2, 1.0, false]
		GOLPE_A + 2: m = [13, 13, 10, 1.0, false]
		GOLPE_A + 3: m = [8, 12, -4, 1.0, false]
		GOLPE_B: m = [3, 3, 12, 1.0, false]
		GOLPE_B + 1: m = [12, 8, 40, 1.0, false]
		GOLPE_B + 2: m = [8, 7, 10, 1.0, false]
		BRADO, BRADO + 1: m = [9, 4, -80, 1.0, false]
		APARAR, SOFRE: m = [7, 12, -60, 1.0, false]
	if pose >= CORRER and pose < FUGA:
		m = [6, 13, 3, 1.0, false]
	if pose >= GUARDA and pose != CANSADO:
		pega = 13.0
	var solta := pose >= FUGA
	if pose == CANSADO:
		solta = false
	if vista == Figuras.DIREITA:
		var hx := OX - 5
		var pf := Vector2(hx + 15, topo + 11 + arfa * 0.4)
		var pt := Vector2(hx + 3, topo + 11 - arfa * 0.6)
		_pata(pf + Vector2(1, 0), Vector2(hx + 15 + f[2], chao - f[3]), "B", false)
		_pata(pt + Vector2(1, 0), Vector2(hx + 4 + f[6], chao - f[7]), "B", true)
		if general:
			var voa := 3 if galopa else 0
			_por(["cc..", "ccc.", "cccc", "cccc", ".ccc", "..cc"] if voa == 0 else ["..cccc", "cccccc", ".ccccc", "ccccc.", ".cc..."], OX - voa, ty + 1)
		_por(Figuras.CAVALO_LADO, hx, topo, 0.0, arfa)
		_pata(pf, Vector2(hx + 16 + f[0], chao - f[1]), "b", false)
		_pata(pt, Vector2(hx + 3 + f[4], chao - f[5]), "b", true)
		if general:
			_por(["xxxxxxxxxxxx", "xxxxxxxxxxxx", "xxxxxxxxxxxx", "XXXXXXXXXXX."], hx + 3, topo + 7, 0.0, arfa * 0.5)
		else:
			_por(["xxxxxxx", "xxxxxxx", "xxxxxxx", "XXXXXXX"], hx + 6, topo + 7, 0.0, arfa * 0.3)
		if pose == CAIR + 2:
			return                                           # o cavaleiro já lá vai
		var bx := OX - 1 - (2 if pose in [SOFRE, CAIR] else 0)
		var inc := 3.0 if pose >= CORRER and pose < FUGA else (2.0 if galopa else (-2.0 if pose in [SOFRE, CAIR] else 0.0))
		var mao := Vector2(bx + m[0], ty + m[1] - 8)
		if m[4] and not arco and not solta:
			_arma("lanca", mao + Vector2(0.5, 0.5), m[2], pega, m[3])
		_por(_tronco_sem_bracos(Figuras.DIREITA, corpo, true, true).slice(0, 7), bx, ty, inc)
		_cabeca(tipo, v, Figuras.DIREITA, bx + inc, ty - 8)
		_por(["ll", "ll", "ll", "ff", "fff"], bx + 5, dorso)
		if carro:
			_por(["gxxxxxxg.", "xxxexxxx.", "xxxxxxxx.", "XXXXXXXXX"], hx - 7, dorso)
			var raio := ["..wwww..", ".w.ww.w.", "w..ww..w", "wwwggwww", "wwwggwww", "w..ww..w", ".w.ww.w.", "..wwww.."] if pose % 2 == 0 else ["..wwww..", ".ww..ww.", "ww.ww.ww", "w.wggw.w", "w.wggw.w", "ww.ww.ww", ".ww..ww.", "..wwww.."]
			_por(raio, hx - 7, chao - 7)
		var omb := Vector2(bx + 5 + inc, ty + 2)
		if solta:
			_braco(omb, omb + Vector2(4, -3), manga)
		elif arco:
			var fase := pose - GOLPE_A if pose >= GOLPE_A and pose <= GOLPE_A + 2 else -1
			_por(["w.", ".w", ".w", ".w", ".w", ".w", ".w", ".w", ".w", "w."], bx + 11, ty - 2)
			_braco(omb, Vector2(bx + 10, ty + 2), manga)
			if fase >= 0 and fase < 2:
				_linha(Vector2(bx + (9 if fase == 0 else 3), ty + 3), Vector2(bx + 14, ty + 3), 1, "w")
				_por(["i"], bx + 15, ty + 3)
			if fase >= 0:
				_braco(omb, Vector2(bx + [8, 2, 1][fase], ty + 2), manga)
		else:
			if not m[4]:
				_arma("lanca", mao + Vector2(0.5, 0.5), m[2], pega, m[3])
			_braco(omb, mao, manga)
		return
	# de frente e de costas
	var frente := vista == Figuras.FRENTE
	var sobe := roundi(-arfa * 0.6) if arfa < 0.0 else 0
	var ty2 := ty
	var x0 := OX
	if not frente:
		_por(Figuras.CAVALO_COSTAS, x0 + 1, topo + 7)
		_pata(Vector2(x0 + 2, topo + 11), Vector2(x0 + 2, chao - float(f[5]) * 0.8), "b", false)
		_pata(Vector2(x0 + 9, topo + 11), Vector2(x0 + 9, chao - float(f[7]) * 0.8), "b", true)
	if pose != CAIR + 2:
		_por(_tronco_sem_bracos(vista, corpo, true, true).slice(0, 7), x0, ty2)
		if general and not frente:
			_por(["...ccccccc...", "..ccccccccc..", ".ccccccccccc.", ".ccccccccccc.", "ccccccccccccc", "ccccccccccccc", ".ccccccccccc."], x0, ty2 + 1)
		elif general:
			_por(["c...........c", "c...........c", "cc.........cc", "cc.........cc"], x0 - 1, ty2 + 2)
		_cabeca(tipo, v, vista, x0, ty2 - 8)
	_por(["l", "l", "l", "f"], x0, dorso)
	_por(["l", "l", "l", "f"], x0 + 12, dorso)
	if frente:
		_por(Figuras.CAVALO_FRENTE, x0 + 1, topo - sobe + (1 if galopa else 0))
		_pata(Vector2(x0 + 2, topo + 11 - sobe), Vector2(x0 + 2, chao - float(f[1])), "b", false)
		_pata(Vector2(x0 + 9, topo + 11 - sobe), Vector2(x0 + 9, chao - float(f[3])), "b", true)
		_por(["x.........x", "x.........x", "X.........X"], x0 + 1, topo + 8)
	else:
		_por(["x.........x", "X.........X"], x0 + 1, topo + 8)
	if carro and not frente:
		_por(["gxxxxxxxxxxxg", "xxxxxxexxxxxx", "xxxxxxxxxxxxx", "XXXXXXXXXXXXX", "w...........w", "w...........w", "w...........w"], x0, dorso + 3)
	elif carro:
		_por(["w", "w", "w", "w", "w"], x0 - 1, chao - 4)
		_por(["w", "w", "w", "w", "w"], x0 + 13, chao - 4)
	if pose == CAIR + 2:
		return
	var ombr := Vector2(x0 + (10 if frente else 1), ty2 + 1)
	var omb2 := Vector2(x0 + (1 if frente else 10), ty2 + 1)
	if solta:
		_braco(ombr, ombr + Vector2(1, -4), manga)
		_braco(omb2, omb2 + Vector2(-1, -4), manga)
		return
	_braco(omb2, omb2 + Vector2(1 if frente else -1, 5), manga)
	if arco:
		_por(["w.", ".w", ".w", ".w", ".w", ".w", ".w", ".w", "w."], x0 + (12 if frente else -1), ty2 - (3 if pose in [GOLPE_A, GOLPE_A + 1] else 0))
		_braco(ombr, ombr + Vector2(1, 3), manga)
		return
	var ang := -90.0
	var esc := 1.0
	var mm := ombr + Vector2(0, 5)
	if pose in [GOLPE_A, GOLPE_A + 1, GOLPE_A + 2, GOLPE_A + 3, GOLPE_B, GOLPE_B + 1] or (pose >= CORRER and pose < FUGA):
		ang = 96.0 if frente else -84.0
		esc = 0.75 if pose in [GOLPE_A + 2, GOLPE_B + 1] else 0.5
		mm = ombr + Vector2(0, (3.0 if pose != GOLPE_A + 2 else 6.0) if frente else (3.0 if pose != GOLPE_A + 2 else -1.0))
	elif pose in [BRADO, BRADO + 1]:
		mm = ombr + Vector2(0, -4)
	_arma("lanca", mm + Vector2(0.5, 0.5), ang, pega, esc)
	_braco(ombr, mm, manga)


# ---------- acabar ----------

static func compor(tipo: String, v: int, vista: int, pose: int) -> void:
	g.resize(L * A)
	g.fill(0)
	_rasto.clear()
	if tipo in Figuras.MONTADOS:
		_montado(tipo, v, vista, pose)
	else:
		_peao(tipo, v, vista, pose)
	# risco escuro à volta
	var cheios := PackedInt32Array()
	for i in g.size():
		if g[i] != 0:
			cheios.append(i)
	for i in cheios:
		@warning_ignore("integer_division")
		var y := i / L
		var x := i % L
		if x > 0 and g[i - 1] == 0:
			g[i - 1] = 35
		if x < L - 1 and g[i + 1] == 0:
			g[i + 1] = 35
		if y > 0 and g[i - L] == 0:
			g[i - L] = 35
		if y < A - 1 and g[i + L] == 0:
			g[i + L] = 35


const DURO: Array[int] = [104, 72, 111, 79, 119, 103, 97]       # h H o O w g a: fazem sombra no que têm por baixo


static func _vazio(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= L or y >= A:
		return true
	var k := g[y * L + x]
	return k == 0 or k == 35


## Pinta a célula. A luz vem da esquerda e de cima; cada matéria tem o seu desenho:
## a malha tem anéis, o gibão pespontos, as placas brilho e juntas, o pano dobras, a madeira veios.
static func _pintar(pal: Array, dados: PackedByteArray, larg: int, cx: int, cy: int) -> void:
	var normal: Dictionary = pal[0]
	var claro: Dictionary = pal[1]
	var escuro: Dictionary = pal[2]
	for r: Array in _rasto:
		if g[int(r[1]) * L + int(r[0])] == 0 and float(r[2]) > 0.08:
			dados.encode_u32(((cy + int(r[1])) * larg + cx + int(r[0])) * 4, (int(clampf(float(r[2]) * 0.85, 0.0, 1.0) * 255.0) << 24) | 0xE4F6FF)
	for y in A:
		var base := y * L
		for x in L:
			var k := g[base + x]
			if k == 0:
				continue
			var cor: int = normal[k]
			if k != 35:
				var tom := 0
				if _vazio(x - 1, y) or _vazio(x - 2, y) or _vazio(x, y - 1):
					tom += 1
				if _vazio(x + 1, y) or _vazio(x + 2, y):
					tom -= 1
				if _vazio(x, y + 1):
					tom -= 1
				# a sombra do elmo na cara, do escudo no corpo
				var cima := g[base - L + x] if y > 0 else 0
				var cima2 := g[base - 2 * L + x] if y > 1 else 0
				if (cima != k and cima in DURO and not k in DURO) or (cima2 != k and cima2 in DURO and not k in DURO):
					tom -= 1
				match k:
					109:                                           # m: anéis de malha
						if (y & 1) == 1:
							tom += -1 if ((x + (y >> 1)) & 1) == 0 else 0
						elif ((x + (y >> 1)) & 3) == 0:
							tom += 1
					112:                                           # p: gibão pespontado
						if y % 5 == 0:
							tom -= 1
						elif y % 5 == 1 and x % 3 == 0:
							tom += 1
					97, 104:                                       # a h: chapa polida
						if _vazio(x - 3, y) and not _vazio(x - 2, y):
							tom += 1
						if k == 97 and y % 7 == 0:
							tom -= 1
					116, 120, 99, 111:                             # t x c o: pano
						var dobra := (x * 5 + (y >> 2) * 3) % 11
						if dobra == 0:
							tom -= 1
						elif dobra == 1 and k != 111:
							tom += 1
					119:                                           # w: madeira
						if (x + y * 3) % 7 == 0:
							tom -= 1
					98:                                            # b: pelo
						if (x * 3 + y * 5) % 13 == 0:
							tom -= 1
					108, 76:                                       # l L: calças
						if (x + y) % 6 == 0:
							tom -= 1
				if tom > 0:
					cor = claro[k]
				elif tom < 0:
					cor = escuro[k]
			dados.encode_u32(((cy + y) * larg + cx + x) * 4, cor)


## A folha de uma tropa de um reino: variantes × vistas × poses.
@warning_ignore("integer_division")
static func fazer_folha(reino: int, tipo: String) -> Image:
	Figuras._reino = reino
	var total := Figuras.N_VAR * VISTAS * POSES
	var larg := COLUNAS * L
	var alt := ceili(float(total) / COLUNAS) * A
	var dados := PackedByteArray()
	dados.resize(larg * alt * 4)
	for v in Figuras.N_VAR:
		var pal := Figuras._paleta(tipo, reino, v)
		for vista in VISTAS:
			for pose in POSES:
				compor(tipo, v, vista, pose)
				var i := (v * VISTAS + vista) * POSES + pose
				_pintar(pal, dados, larg, (i % COLUNAS) * L, (i / COLUNAS) * A)
	Figuras._reino = 0
	return Image.create_from_data(larg, alt, false, Image.FORMAT_RGBA8, dados)


# ---------- o atlas de uma batalha ----------

static var atlas: ImageTexture
static var _blocos := {}                     ## "lado_tropa" -> primeira célula
static var _lista := []
static var cel_x := PackedFloat32Array()     ## cada célula, aparada: onde está no atlas, que tamanho tem e a distância aos pés
static var cel_y := PackedFloat32Array()
static var cel_w := PackedFloat32Array()
static var cel_h := PackedFloat32Array()
static var cel_ox := PackedFloat32Array()
static var cel_oy := PackedFloat32Array()


## Junta num só atlas, bem apertadas, as tropas que vão lutar. "quais": [[lado, reino, tropa], ...]
@warning_ignore("integer_division")
static func preparar(quais: Array) -> void:
	if quais == _lista and atlas != null:
		return
	_lista = quais.duplicate(true)
	_blocos.clear()
	var porf := Figuras.N_VAR * VISTAS * POSES
	var n := quais.size() * porf
	for a: PackedFloat32Array in [cel_x, cel_y, cel_w, cel_h, cel_ox, cel_oy]:
		a.resize(n)
	var imgs := []
	var larg := 2048
	var cx := 1
	var cy := 1
	var linha := 0
	meu_ate = 0
	for q in quais.size():
		if q > 0 and int(quais[q][0]) != int(quais[q - 1][0]):
			cx = 1                       # as tropas de cada lado ficam em linhas separadas
			cy += linha + 1
			linha = 0
			meu_ate = cy
		var im := _folha(int(quais[q][1]), String(quais[q][2]))
		imgs.append(im)
		_blocos["%d_%s" % [quais[q][0], quais[q][2]]] = q * porf
		for k in porf:
			var canto := Vector2i((k % COLUNAS) * L, (k / COLUNAS) * A)
			var usado := im.get_region(Rect2i(canto, Vector2i(L, A))).get_used_rect()
			if cx + usado.size.x + 1 > larg:
				cx = 1
				cy += linha + 1
				linha = 0
			var i := q * porf + k
			cel_x[i] = cx
			cel_y[i] = cy
			cel_w[i] = usado.size.x
			cel_h[i] = usado.size.y
			cel_ox[i] = usado.position.x - PE.x * F
			cel_oy[i] = usado.position.y - (PE.y + 1.0) * F
			cx += usado.size.x + 1
			linha = maxi(linha, usado.size.y)
	var tudo := Image.create(larg, cy + linha + 1, false, Image.FORMAT_RGBA8)
	for q in quais.size():
		for k in porf:
			var i := q * porf + k
			tudo.blit_rect(imgs[q], Rect2i((k % COLUNAS) * L + int(cel_ox[i] + PE.x * F), (k / COLUNAS) * A + int(cel_oy[i] + (PE.y + 1.0) * F), int(cel_w[i]), int(cel_h[i])), Vector2i(int(cel_x[i]), int(cel_y[i])))
	if meu_ate == 0:
		meu_ate = tudo.get_height()
	atlas = ImageTexture.create_from_image(tudo)


static func _folha(reino: int, tropa: String) -> Image:
	var im := (load("res://imagens/luta/%d_%s.png" % [reino, tropa]) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	return im


static func bloco(lado: int, tropa: String) -> int:
	return int(_blocos.get("%d_%s" % [lado, tropa], -1))


## A célula de uma variante, vista (a esquerda é a direita ao espelho) e pose, a contar do bloco da tropa.
static func celula(base: int, v: int, vista: int, pose: int) -> int:
	return base + (v * VISTAS + mini(vista, 2)) * POSES + pose


static func desenhar(ci: CanvasItem, i: int, onde: Vector2, espelho: bool, cor: Color = Color.WHITE) -> void:
	var w := cel_w[i]
	var h := cel_h[i]
	if espelho:
		ci.draw_texture_rect_region(atlas, Rect2(onde.x - (cel_ox[i] + w) * ESC, onde.y + cel_oy[i] * ESC, -w * ESC, h * ESC), Rect2(cel_x[i], cel_y[i], w, h), cor)
	else:
		ci.draw_texture_rect_region(atlas, Rect2(onde.x + cel_ox[i] * ESC, onde.y + cel_oy[i] * ESC, w * ESC, h * ESC), Rect2(cel_x[i], cel_y[i], w, h), cor)


static var meu_ate := 0                  ## até que linha do atlas vão as tropas da companhia
static var _texturas := {}


## As 36 poses de uma tropa vista de lado, para desenhar em grande (duelos).
static func de_lado(reino: int, tropa: String, b: Dictionary = {}) -> Texture2D:
	var ch := "%d_%s_%s" % [reino, tropa, b.get("c1", 0)]
	if not _texturas.has(ch):
		@warning_ignore("integer_division")
		var im := _folha(reino, tropa).get_region(Rect2i(0, 2 * POSES / COLUNAS * A, COLUNAS * L, POSES / COLUNAS * A))
		if not b.is_empty():
			Brasao.vestir(im, b)
		_texturas[ch] = ImageTexture.create_from_image(im)
	return _texturas[ch]


# ---------- os veteranos: cada um com o seu boneco ----------

static var _vets := {}                   ## "id_vista_pose" -> textura
static var _vets_ja := 0                 ## quantos se fizeram nesta imagem (para não engasgar)


static func limpar_vets() -> void:
	_vets.clear()


## Uma célula do boneco de um veterano. Faz-se na primeira vez que é precisa; null se já se fizeram muitas nesta imagem.
static func cel_vet(q: Dictionary, reino: int, b: Dictionary, vista: int, pose: int, ja: bool = false) -> ImageTexture:
	var ch := "%d_%d_%d" % [int(q["id"]), vista, pose]
	if _vets.has(ch):
		return _vets[ch]
	if _vets_ja > 2 and not ja:
		return null
	_vets_ja += 1
	var eq: Dictionary = q["eq"]
	var tipo: String = q["tipo"]
	var v := int(q["cara"]) % Figuras.N_VAR
	var meu := {"elmo": ["", "nasal", "fechado", "fechado"][int(eq["elmo"])]}
	if int(eq["corpo"]) > 0:
		meu["corpo"] = ["tunica", "malha", "placas", "placas"][int(eq["corpo"])]
	if "olho" in q["fer"] and meu["elmo"] != "fechado":
		meu["pala"] = true
	var cores := {}
	if int(eq["corpo"]) > 0:
		cores["a"] = Color("e6b84e") if int(eq["corpo"]) == 3 else Color("b4bdc9")
		cores["A"] = Color("a8752a") if int(eq["corpo"]) == 3 else Color("727c8a")
	if int(eq["elmo"]) > 0:
		cores["h"] = Color("f0c45e") if int(eq["elmo"]) == 3 else Color("c2cbd6")
		cores["H"] = Color("a8752a") if int(eq["elmo"]) == 3 else Color("8590a0")
	if int(eq["arma"]) == 3:
		cores["i"] = Color("fff0b8")
	meu["cores"] = cores
	Figuras._reino = reino
	Figuras._meu = meu
	var pal := Figuras._paleta(tipo, reino, v)
	compor(tipo, v, vista, pose)
	var dados := PackedByteArray()
	dados.resize(L * A * 4)
	_pintar(pal, dados, L, 0, 0)
	Figuras._reino = 0
	Figuras._meu = {}
	var im := Image.create_from_data(L, A, false, Image.FORMAT_RGBA8, dados)
	if not b.is_empty():
		Brasao.vestir(im, b)
	var suj := float(q["suj"])
	if suj > 0.25:
		var r := RandomNumberGenerator.new()
		r.seed = int(q["id"]) * 77 + 5
		for _k in int(260.0 * suj):
			var x := r.randi() % L
			var y := int(A * (0.36 + 0.55 * sqrt(r.randf())))
			for d2: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var p := Vector2i(mini(L - 1, x + d2.x), mini(A - 1, y + d2.y))
				var c := im.get_pixelv(p)
				if c.a > 0.95 and c.get_luminance() > 0.12:
					im.set_pixelv(p, c.lerp(Color("5a4026"), 0.62))
	_vets[ch] = ImageTexture.create_from_image(im)
	return _vets[ch]


static func desenhar_vet(ci: CanvasItem, tex: Texture2D, onde: Vector2, espelho: bool, cor: Color = Color.WHITE, esc: float = ESC * 1.06) -> void:
	var w := L * esc
	var x := onde.x - PE.x * F * esc
	if espelho:
		x = onde.x - (L - PE.x * F) * esc
	ci.draw_texture_rect_region(tex, Rect2(x, onde.y - (PE.y + 1.0) * F * esc, -w if espelho else w, A * esc), Rect2(0, 0, L, A), cor)
