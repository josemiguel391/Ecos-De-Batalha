class_name Edificios
extends RefCounted
## As povoações do mapa desenhadas pixel a pixel: cidades amuralhadas, castelos, aldeias e a ponte.
##
## Cada desenho é feito uma vez (com uma semente, para cada povoação ser um pouco diferente) e fica numa textura.
## Vistas como o resto do jogo: de cima e inclinadas, com a luz a vir da esquerda, ao fim da tarde.

const CONTORNO := Color("231c1f")
const PEDRA := [Color("5d5853"), Color("847d73"), Color("aaa293"), Color("cfc7b6")]
const REBOCO := [Color("a68d6a"), Color("d2bd95"), Color("ebdcb6")]
const MADEIRA := [Color("412d21"), Color("6a472e"), Color("8f6643")]
const TELHA := [Color("5e251e"), Color("8a3b2c"), Color("b0553a"), Color("cf7a52")]
const ARDOSIA := [Color("2f3340"), Color("464b5c"), Color("5f6678"), Color("7d8597")]
const COLMO := [Color("62492a"), Color("8f7139"), Color("b99852"), Color("d8bc76")]
const QUEIMADO := [Color("1f1a1a"), Color("332926"), Color("4a3a33"), Color("5c4a3f")]
const JANELA := Color("2a2433")
const LUZ := Color("f4c56a")

static var _cache := {}


## {"tex": Texture2D, "pe": Vector2 (onde assenta no chão, dentro da imagem)}
static func de(tipo: String, lado: int, semente: int, saqueada: bool = false) -> Dictionary:
	var chave := "%s_%d_%d_%s" % [tipo, lado, semente, saqueada]
	if _cache.has(chave):
		return _cache[chave]
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var d := {}
	match tipo:
		"cidade":
			d = _cidade(lado, r)
		"castelo":
			d = _castelo(lado, r)
		"ponte":
			d = _ponte()
		_:
			d = _aldeia(lado, r, saqueada)
	var im: Image = d["im"]
	_contorno(im)
	var out := {"tex": ImageTexture.create_from_image(im), "pe": d["pe"]}
	_cache[chave] = out
	return out


# ---------- pincéis ----------

static func _p(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


static func _ret(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_p(im, xx, yy, c)


## Uma casa: parede da frente em baixo, telhado grande por cima (vê-se de cima).
static func _casa(im: Image, x: int, base: int, w: int, hp: int, ht: int, telha: Array, r: RandomNumberGenerator, luzes: bool = true, queimada: bool = false) -> void:
	var topo := base - hp
	# parede: reboco com vigas de madeira
	for yy in range(topo, base):
		for xx in range(x, x + w):
			var c: Color = REBOCO[1]
			if xx == x:
				c = REBOCO[2]
			elif xx == x + w - 1:
				c = REBOCO[0]
			if yy == base - 1:
				c = c.darkened(0.18)
			_p(im, xx, yy, c)
	_ret(im, x, topo, w, 1, MADEIRA[1])
	_ret(im, x, topo, 1, hp, MADEIRA[1])
	_ret(im, x + w - 1, topo, 1, hp, MADEIRA[0])
	if w >= 10:
		_ret(im, x + w / 2, topo, 1, hp, MADEIRA[1])
	# porta e janelas
	var px := x + 2 + r.randi_range(0, maxi(0, w / 2 - 4))
	_ret(im, px, base - 4, 2, 4, MADEIRA[0])
	_p(im, px, base - 4, MADEIRA[1])
	var jx := x + w - 4
	if jx > px + 3:
		var acesa := luzes and not queimada and r.randf() < 0.6
		_ret(im, jx, topo + 2, 2, 2, LUZ if acesa else JANELA)
		if acesa:
			_p(im, jx + 1, topo + 3, LUZ.darkened(0.25))
	if queimada:
		for _k in w:
			_p(im, x + r.randi_range(0, w - 1), topo + r.randi_range(0, hp - 1), QUEIMADO[1])
	# telhado: beiral escuro em baixo, cumeeira clara em cima, fiadas de telha pelo meio
	var t0 := topo - ht
	for yy in range(t0, topo):
		var fila := yy - t0
		var recuo := 1 if fila == 0 else 0
		for xx in range(x - 1 + recuo, x + w + 1 - recuo):
			var c2: Color = telha[2]
			if fila == 0:
				c2 = telha[3]
			elif yy == topo - 1:
				c2 = telha[0]
			elif fila % 2 == 0:
				c2 = telha[1]
			if xx <= x and fila > 0 and yy < topo - 1:
				c2 = c2.lightened(0.12)
			elif xx >= x + w - 1 and fila > 0:
				c2 = c2.darkened(0.2)
			if fila % 2 == 1 and (xx + fila) % 3 == 0 and yy < topo - 1:
				c2 = telha[1]
			_p(im, xx, yy, c2)
	if queimada:
		# telhado aberto: vigas à vista
		var b0 := x + r.randi_range(1, maxi(1, w - 5))
		_ret(im, b0, t0 + 1, 4, ht - 2, QUEIMADO[0])
		for k in range(0, 4, 2):
			_ret(im, b0 + k, t0 + 1, 1, ht - 2, QUEIMADO[2])
	elif r.randf() < 0.45:
		# chaminé
		var cx := x + r.randi_range(1, maxi(1, w - 3))
		_ret(im, cx, t0 - 2, 2, 3, PEDRA[1])
		_p(im, cx, t0 - 2, PEDRA[2])


## Torre de pedra; "teto" põe-lhe um cone por cima com as cores do lado.
static func _torre(im: Image, x: int, base: int, w: int, h: int, teto: bool, lado: int, bandeira: bool = false) -> void:
	var topo := base - h
	for yy in range(topo, base):
		for xx in range(x, x + w):
			var k := float(xx - x) / maxf(1.0, w - 1.0)
			var c: Color = PEDRA[3] if k < 0.28 else (PEDRA[2] if k < 0.62 else PEDRA[1])
			if xx == x + w - 1:
				c = PEDRA[0]
			# juntas da pedra, desencontradas de fiada para fiada
			var fiada := (yy - topo) / 3
			if (yy - topo) % 3 == 2 or ((xx + fiada * 2) % 5 == 0 and (yy - topo) % 3 != 2):
				c = c.darkened(0.14)
			if yy == base - 1:
				c = c.darkened(0.25)
			_p(im, xx, yy, c)
	# seteira
	_ret(im, x + w / 2, topo + h / 3, 1, 3, JANELA)
	if teto:
		var eq: Dictionary = Tema.EQUIPAS[lado]
		var esc: Color = (eq["escura"] as Color).darkened(0.1)
		var cla: Color = eq["escura"]
		var alt := w + 2
		for i in alt:
			var meia := int(round((w + 2) / 2.0 * float(i + 1) / alt))
			var cx := x + w / 2
			for xx in range(cx - meia, cx + meia + (w % 2)):
				var c3: Color = cla if xx < cx else esc
				if xx == cx - meia:
					c3 = cla.lightened(0.25)
				if i == alt - 1:
					c3 = c3.darkened(0.25)
				_p(im, xx, topo - alt + i, c3)
		if bandeira:
			_bandeira(im, x + w / 2, topo - alt - 1, lado)
	else:
		# ameias
		_ret(im, x, topo - 1, w, 1, PEDRA[2])
		var xx2 := x
		while xx2 < x + w:
			_ret(im, xx2, topo - 3, mini(2, x + w - xx2), 2, PEDRA[3] if xx2 < x + w / 2 else PEDRA[2])
			xx2 += 3
		if bandeira:
			_bandeira(im, x + w / 2, topo - 3, lado)


static func _bandeira(im: Image, x: int, y_pe: int, lado: int) -> void:
	var eq: Dictionary = Tema.EQUIPAS[lado]
	_ret(im, x, y_pe - 9, 1, 9, MADEIRA[0])
	_p(im, x, y_pe - 10, Color("e8c66a"))
	var esc: Color = eq["escura"]
	var cla: Color = eq["clara"]
	for yy in 4:
		for xx in 6:
			var c: Color = esc if yy % 3 != 1 else cla
			if xx >= 4 and yy == 3:
				continue
			_p(im, x + 1 + xx, y_pe - 9 + yy, c)


## Pano de muralha visto de frente, com caminho de ronda e ameias.
static func _muralha(im: Image, x0: int, x1: int, base: int, h: int) -> void:
	var topo := base - h
	for yy in range(topo, base):
		for xx in range(x0, x1):
			var fiada := (yy - topo) / 3
			var c: Color = PEDRA[2]
			if (yy - topo) % 3 == 2 or (xx + fiada * 3) % 6 == 0:
				c = PEDRA[1]
			if yy == base - 1:
				c = PEDRA[0]
			_p(im, xx, yy, c)
	_ret(im, x0, topo - 2, x1 - x0, 2, PEDRA[3])
	var xx2 := x0
	while xx2 < x1:
		_ret(im, xx2, topo - 4, mini(2, x1 - xx2), 2, PEDRA[3])
		_p(im, xx2 + 1, topo - 3, PEDRA[2])
		xx2 += 4


## Muralha de lado: vê-se de cima, como uma faixa com o caminho de ronda.
static func _muralha_lado(im: Image, x: int, y0: int, y1: int, w: int) -> void:
	for yy in range(y0, y1):
		for xx in range(x, x + w):
			var c: Color = PEDRA[3] if xx < x + w - 2 else PEDRA[1]
			if (yy % 4) == 0 and xx == x:
				c = PEDRA[2]
			_p(im, xx, yy, c)


static func _portao(im: Image, cx: int, base: int, w: int, h: int) -> void:
	for yy in range(base - h, base):
		for xx in range(cx - w / 2, cx + w / 2):
			var arco := yy - (base - h) < 2 and (xx == cx - w / 2 or xx == cx + w / 2 - 1)
			if arco:
				continue
			var c := Color("1d1719")
			if (xx - cx) % 2 == 0 and yy > base - h + 1:
				c = MADEIRA[0]
			_p(im, xx, yy, c)


static func _contorno(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var marcar: Array[Vector2i] = []
	for y in h:
		for x in w:
			if im.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and im.get_pixel(q.x, q.y).a > 0.5 and im.get_pixel(q.x, q.y) != CONTORNO:
					marcar.append(Vector2i(x, y))
					break
	for m in marcar:
		im.set_pixel(m.x, m.y, CONTORNO)


# ---------- povoações ----------

static func _cidade(lado: int, r: RandomNumberGenerator) -> Dictionary:
	var im := Image.create(184, 136, false, Image.FORMAT_RGBA8)
	var telhas := [TELHA, TELHA, ARDOSIA] if lado == 1 else [TELHA, TELHA, COLMO]
	# muralha de trás com torres
	_muralha(im, 16, 168, 46, 12)
	_torre(im, 10, 50, 14, 26, true, lado)
	_torre(im, 160, 50, 14, 26, true, lado)
	_torre(im, 86, 46, 12, 22, true, lado)
	# muralhas dos lados
	_muralha_lado(im, 14, 46, 120, 7)
	_muralha_lado(im, 163, 46, 120, 7)
	# casas de trás
	var bases := [62, 78, 96, 112]
	for fila in bases.size():
		var base: int = bases[fila]
		var x := 24 + r.randi_range(0, 4)
		while x < 156:
			var w := r.randi_range(11, 17)
			if fila == 0 and x > 66 and x < 112:
				x = 114
				continue
			if x + w > 160:
				break
			_casa(im, x, base, w, r.randi_range(5, 7), r.randi_range(6, 8), telhas[r.randi() % telhas.size()], r)
			x += w + r.randi_range(2, 5)
		if fila == 0:
			# a torre de menagem, ao meio
			_torre(im, 74, 76, 26, 46, true, lado, true)
			_ret(im, 78, 60, 18, 1, PEDRA[1])
		if fila == 1:
			# uma igreja com campanário
			var ix := r.randi_range(30, 120)
			_casa(im, ix, base + 2, 20, 9, 9, ARDOSIA, r, false)
			_torre(im, ix + 14, base + 2, 7, 26, true, lado)
	# muralha da frente, com a porta e as torres da porta
	_muralha(im, 16, 168, 128, 14)
	_portao(im, 92, 128, 10, 9)
	_torre(im, 74, 130, 12, 26, false, lado, true)
	_torre(im, 100, 130, 12, 26, false, lado, true)
	_torre(im, 8, 132, 16, 28, true, lado)
	_torre(im, 160, 132, 16, 28, true, lado)
	return {"im": im, "pe": Vector2(92, 128)}


static func _castelo(lado: int, r: RandomNumberGenerator) -> Dictionary:
	var im := Image.create(124, 104, false, Image.FORMAT_RGBA8)
	_muralha(im, 14, 110, 38, 11)
	_torre(im, 8, 42, 13, 24, false, lado)
	_torre(im, 103, 42, 13, 24, false, lado)
	_muralha_lado(im, 12, 38, 92, 6)
	_muralha_lado(im, 106, 38, 92, 6)
	_casa(im, 22, 62, 22, 8, 8, ARDOSIA if lado == 1 else TELHA, r)
	_casa(im, 82, 66, 16, 6, 7, TELHA, r)
	# a torre de menagem
	_torre(im, 48, 78, 28, 50, false, lado, true)
	_casa(im, 24, 84, 14, 6, 6, COLMO, r)
	_muralha(im, 14, 110, 98, 13)
	_portao(im, 62, 98, 10, 9)
	_torre(im, 46, 100, 11, 24, false, lado, true)
	_torre(im, 69, 100, 11, 24, false, lado)
	_torre(im, 6, 102, 15, 26, false, lado)
	_torre(im, 103, 102, 15, 26, false, lado)
	return {"im": im, "pe": Vector2(62, 98)}


static func _aldeia(lado: int, r: RandomNumberGenerator, saqueada: bool) -> Dictionary:
	var im := Image.create(116, 72, false, Image.FORMAT_RGBA8)
	var lugares: Array[Vector2i] = []
	var n := r.randi_range(5, 7)
	var tentativas := 0
	while lugares.size() < n and tentativas < 200:
		tentativas += 1
		var p := Vector2i(r.randi_range(6, 92), r.randi_range(24, 66))
		var livre := true
		for q in lugares:
			if absi(q.x - p.x) < 20 and absi(q.y - p.y) < 14:
				livre = false
				break
		if livre:
			lugares.append(p)
	lugares.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)
	var capela := r.randi() % lugares.size()
	for i in lugares.size():
		var p2 := lugares[i]
		var telha: Array = COLMO if r.randf() < 0.7 else TELHA
		var arde := saqueada and r.randf() < 0.75
		if arde:
			telha = QUEIMADO
		if i == capela and not saqueada:
			_casa(im, p2.x, p2.y, 13, 7, 7, TELHA, r, false)
			_torre(im, p2.x + 9, p2.y, 5, 17, true, lado)
		else:
			_casa(im, p2.x, p2.y, r.randi_range(11, 15), r.randi_range(5, 6), r.randi_range(5, 7), telha, r, true, arde)
	# medas de palha e um poço
	for _k in r.randi_range(2, 3):
		var mx := r.randi_range(4, 106)
		var my := r.randi_range(30, 70)
		for yy in 4:
			for xx in range(-yy, yy + 2):
				_p(im, mx + xx, my - 4 + yy, COLMO[3] if xx < 0 else COLMO[2])
	var wx := r.randi_range(40, 70)
	var wy := r.randi_range(40, 66)
	_ret(im, wx, wy - 3, 5, 3, PEDRA[2])
	_ret(im, wx + 1, wy - 3, 3, 1, Color("2b4a5e"))
	_ret(im, wx, wy - 7, 1, 4, MADEIRA[1])
	_ret(im, wx + 4, wy - 7, 1, 4, MADEIRA[1])
	_ret(im, wx, wy - 8, 5, 1, MADEIRA[2])
	return {"im": im, "pe": Vector2(58, 64)}


## Ponte de madeira sobre o rio (atravessa-o de norte para sul).
static func _ponte() -> Dictionary:
	var im := Image.create(26, 58, false, Image.FORMAT_RGBA8)
	for yy in range(2, 54):
		for xx in range(4, 22):
			var c: Color = MADEIRA[2] if (yy / 2) % 2 == 0 else MADEIRA[1]
			if xx == 4 or xx == 21:
				c = MADEIRA[0]
			_p(im, xx, yy, c)
	# corrimãos e pilares
	for yy2 in range(0, 54, 9):
		_ret(im, 2, yy2, 2, 5, MADEIRA[0])
		_ret(im, 22, yy2, 2, 5, MADEIRA[0])
	_ret(im, 3, 0, 1, 54, MADEIRA[1])
	_ret(im, 22, 0, 1, 54, MADEIRA[1])
	return {"im": im, "pe": Vector2(13, 54)}
