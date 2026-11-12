class_name Figuras
extends RefCounted
## Todos os bonecos do jogo em pixel art: soldados, cavalos, árvores, pedras, estandartes.
##
## Nada disto vem de ficheiros de imagem. Cada boneco é um pequeno mapa de texto em que cada letra é uma cor,
## e as árvores e pedras são geradas por código. No arranque junta-se tudo numa só imagem (o "atlas"),
## e o campo pinta os bonecos a partir dela.
##
## Para mudar o aspeto de uma tropa: mexer nos mapas (TRONCO, CABECAS, _equipamento...) ou nas cores (_paleta).
## Para ver o resultado sem abrir o jogo:  godot --headless --path . -s res://scripts/testes/ver_figuras.gd

const CL := 36                   ## largura de uma célula (um boneco numa pose)
const CA := 36                   ## altura de uma célula
const PE := Vector2(17, 31)      ## onde ficam os pés dentro da célula
const COLUNAS := 32
const N_VAR := 3                 ## variantes de cada tropa (tons de pele, cabelo, pelagens, chapéus)
const TIPOS: Array[String] = ["lanceiros", "pesada", "levas", "arqueiros", "cavalaria", "general"]

# para onde o boneco está virado
const COSTAS := 0
const FRENTE := 1
const DIREITA := 2
const ESQUERDA := 3

# o que está a fazer
const PARADO := 0
const PASSO1 := 1
const PASSO2 := 2
const ATAQUE := 3

const LARG := COLUNAS * CL
const ALT_CELULAS := 18 * CA
const ALT := 980

# O corpo de um peão tem 11 pixels de largo e 20 de alto; o canto dele fica aqui dentro da célula.
const OX := 12
const OY := 12

# Letras: t/T túnica ou sobreveste (cor da hoste, escura) · e emblema · m mangas (cota de malha, placas ou pano)
#         h/H elmo, capuz ou chapéu · y cabelo · s/S pele · k olhos e fendas · l pernas · f botas · q couro · g ouro
#         w madeira · i ferro · o/O escudo (face, orla) · c penacho ou capa
#         b/B/n/d cavalo (pelo, sombra, crina, cascos) · x/X manta da sela
const CABECAS := {
	"lanceiros": [
		["....hhh....", "..hhhhhhh..", ".hhhhhhhhh.", "HHHHHHHHHHH", "..yyyyyyy..", "..yyyyyyy..", "...SSSSS..."],
		["....hhh....", "..hhhhhhh..", ".hhhhhhhhh.", "HHHHHHHHHHH", "..sksssks..", "..sssssss..", "...sssss..."],
		["....hhh....", "..hhhhhhh..", ".hhhhhhhhh.", "HHHHHHHHHHH", "...yysssk..", "...yysssss.", "....ySSs..."],
	],
	"pesada": [
		["....ccc....", "...hhhhh...", "..hhhhhhh..", "..hhhhhhh..", "..hhhhhhh..", "..HhhhhhH..", "...HHHHH..."],
		["....ccc....", "...hhhhh...", "..hhhhhhh..", "..kkkkkkk..", "..hhhkhhh..", "..hhhkhhh..", "...HHHHH..."],
		["....ccc....", "...hhhhh...", "..hhhhhhh..", "..hhhhkkk..", "..hhhhhhh..", "..hhhhhkh..", "...HHHHH..."],
	],
	"levas": [
		["...........", "...hhhhh...", "..hhhhhhh..", "..hhhhhhh..", "..hhhhhhh..", "..hhhhhhh..", "...SSSSS..."],
		["...........", "...hhhhh...", "..hhhhhhh..", "..hsssssh..", "..sksssks..", "..sssssss..", "...sssss..."],
		["...........", "...hhhhh...", "..hhhhhhh..", "..hhhhsss..", "..hhhssks..", "..hhssssss.", "...hSSs...."],
	],
	"levas_chapeu": [
		["....hhh....", "...hhhhh...", "hhhhhhhhhhh", "..yyyyyyy..", "..yyyyyyy..", "..yyyyyyy..", "...SSSSS..."],
		["....hhh....", "...hhhhh...", "hhhhhhhhhhh", "..sksssks..", "..sssssss..", "..sssssss..", "...sssss..."],
		["....hhh....", "...hhhhh...", "hhhhhhhhhhh", "...yysssk..", "...yysssss.", "...yyssss..", "....ySSs..."],
	],
	"arqueiros": [
		[".....h.....", "....hhh....", "...hhhhh...", "..hhhhhhh..", "..hhhhhhh..", "..hhhhhhh..", "...hhhhh..."],
		[".....h.....", "....hhh....", "...hhhhh...", "..hhhhhhh..", "..hsksksh..", "..hsssssh..", "...hsssh..."],
		[".....h.....", "....hhh....", "...hhhhh...", "..hhhhhhh..", "..hhhhsks..", "..hhhhssss.", "...hhhSs..."],
	],
}

## Tronco: de costas, de frente, de lado (virado para a direita). 9 linhas, debaixo da cabeça.
const TRONCOS := [
	[".mmtttttmm.", "mmmtttttmmm", "mmmtttttmmm", "mmmtttttmmm", "mmmtttttmmm", "smmtttttmms", "s..qqqqq..s", "...ttttt...", "...tt.tt..."],
	[".mmtttttmm.", "mmmtttttmmm", "mmmttettmmm", "mmmteeetmmm", "mmmttettmmm", "smmtttttmms", "s..qqgqq..s", "...ttttt...", "...tt.tt..."],
	["...mttm....", "...mmttt...", "...mmttt...", "...mmttt...", "...mmttts..", "...mmttts..", "...qqgqq...", "...ttttt...", "...tt.tt..."],
]

## Pernas: [de frente ou de costas, de lado], cada uma com parado, passo 1 e passo 2.
const PERNAS := [
	[["...ll.ll...", "...ll.ll...", "...ll.ll...", "...ff.ff..."],
	 ["...ll.ll...", "...ll.ll...", "...ff.ll...", "......ff..."],
	 ["...ll.ll...", "...ll.ll...", "...ll.ff...", "...ff......"]],
	[["....ll.....", "....ll.....", "....ll.....", "....fff...."],
	 ["...l..l....", "..ll..ll...", ".ll....ll..", ".f......ff."],
	 ["....ll.....", "....ll.....", "...ll......", "...fff....."]],
]

## Cavalo visto de lado (virado para a direita): 12 linhas de corpo e 4 de pernas (parado, estendido, recolhido).
const CAVALO_LADO := [
	"..................nn....",
	".................nbbb...",
	"................nbbbbb..",
	"...............nnbbbbbb.",
	"...............nbbbkbbbb",
	"..............nnbb...BBb",
	"..............nbbb......",
	"nn..bbbbbbbbbbbbbbb.....",
	"nnbbbbbbbbbbbbbbbbbb....",
	"nbbbbbbbbbbbbbbbbbbB....",
	"n.bbbbbbbbbbbbbbbbBB....",
	"n..BBbbbbbbbbbbbBBB.....",
]
const CAVALO_LADO_PERNAS := [
	["...bb..........bb.......", "...bb..........bb.......", "...b.b.........b.b......", "...d.d.........d.d......"],
	["..bb............bbb.....", ".bb...............bb....", "bb..................bb..", "d....................d.."],
	["....bbb.......bbb.......", ".....bb.....bb.........", ".....b.b...b.b.........", ".....d.d...d.d........."],
]
const CAVALO_COSTAS := ["..bbbbbbb..", ".bbbbbbbbb.", ".bbbbnbbbb.", ".bbbbnbbbb.", ".BbbbnbbbB."]
const CAVALO_FRENTE := ["....b.b....", "....bbb....", "....bnb....", "....bbb....", "....bbb....", "....kbk....",
	"...........", "..bbbbbbb..", ".bbbbbbbbb.", ".bbbbbbbbb.", ".bbbbbbbbb.", ".BbbbbbbbB."]
const CAVALO_PERNAS_FRENTE := [
	[".bb.....bb.", ".bb.....bb.", ".b.......b.", ".d.......d."],
	[".bb.....bb.", ".bb.....bb.", ".b.......d.", ".d........."],
	[".bb.....bb.", ".bb.....bb.", ".d.......b.", ".........d."],
]

const MORTO := ["..hh..ttttt.....", ".hshh.tttttllllf", "..hh..tttttllllf", ".......ttt......"]
const CAVALO_MORTO := ["......bbbbbbbb.....", "..nbbbbbbbbbbbbb...", ".nbbbbbbbbbbbbbbbb.", "nbbbbbbbbbbbbbbbbbb",
	"...b.b.....bb.bbbbb", "...d.d.........bbb."]

const BANDEIRA := [
	["tttttt.", "teeettt", "ttttttt", "tttttt.", "..tt..."],
	[".tttttt", "tteeett", "ttttttt", ".tttttt", "...tt.."],
]
const BANDEIRA_GENERAL := [
	["gggggggg.", "gtttettgg", "gteeeettg", "gtttettgg", "gtttetgg.", "gggggg...", "..gg....."],
	[".gggggggg", "ggttettgg", "gteeeettg", "ggttettgg", ".ggtetttg", "...gggggg", ".....gg.."],
]

static var atlas: ImageTexture
static var pecas := {}           ## nome -> {"r": zona no atlas, "pe": onde assenta no chão}
static var _img: Image
static var _cx := 1
static var _cy := ALT_CELULAS + 2
static var _linha := 0


static func indice_tipo(chave: String) -> int:
	return maxi(0, TIPOS.find(chave))


## O canto, dentro do atlas, da célula deste boneco nesta pose.
@warning_ignore("integer_division")
static func origem(tipo_i: int, lado: int, variante: int, vista: int, pose: int) -> Vector2:
	var i := (((lado * 6 + tipo_i) * N_VAR + variante) * 4 + vista) * 4 + pose
	return Vector2((i % COLUNAS) * CL, (i / COLUNAS) * CA)


static func preparar() -> void:
	if atlas != null:
		return
	var dados := PackedByteArray()
	dados.resize(LARG * ALT * 4)
	for ti in TIPOS.size():
		var tipo := TIPOS[ti]
		for v in N_VAR:
			var paletas := [_paleta(tipo, 0, v), _paleta(tipo, 1, v)]
			for vista in 3:
				for pose in 4:
					var g := _compor(tipo, v, vista, pose)
					for lado in 2:
						var o := origem(ti, lado, v, vista, pose)
						_pintar(g, paletas[lado], dados, int(o.x), int(o.y), false)
						if vista == DIREITA:
							var o2 := origem(ti, lado, v, ESQUERDA, pose)
							_pintar(g, paletas[lado], dados, int(o2.x), int(o2.y), true)
	_img = Image.create_from_data(LARG, ALT, false, Image.FORMAT_RGBA8, dados)
	_aderecos()
	atlas = ImageTexture.create_from_image(_img)


## A imagem inteira, para testes.
static func imagem() -> Image:
	preparar()
	return _img


# ---------- composição de um boneco ----------

static func _por(g: PackedByteArray, mapa: Array, ox: int, oy: int) -> void:
	for r in mapa.size():
		var linha: String = mapa[r]
		var y := oy + r
		if y < 0 or y >= CA:
			continue
		for c in linha.length():
			var k := linha.unicode_at(c)
			if k == 46:
				continue
			var x := ox + c
			if x < 0 or x >= CL:
				continue
			g[y * CL + x] = k


## Uma haste vertical de uma só letra, de y0 a y1.
static func _v(x: int, y0: int, y1: int, k: String) -> Array:
	var m := []
	for _i in range(y0, y1 + 1):
		m.append(k)
	return [m, x, y0]


static func _h(x0: int, x1: int, y: int, k: String) -> Array:
	return [[k.repeat(x1 - x0 + 1)], x0, y]


static func _compor(tipo: String, variante: int, vista: int, pose: int) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(CL * CA)
	if tipo == "cavalaria" or tipo == "general":
		_compor_cavalo(g, tipo == "general", vista, pose)
	else:
		_compor_peao(g, tipo, variante, vista, pose)
	_contornar(g)
	return g


static func _compor_peao(g: PackedByteArray, tipo: String, variante: int, vista: int, pose: int) -> void:
	var eq := _equipamento(tipo, vista, pose)
	for p: Array in eq[0]:
		_por(g, p[0], OX + int(p[1]), OY + int(p[2]))
	var lado := 1 if vista == DIREITA else 0
	var passo := pose if pose < 3 else (1 if lado == 1 else 0)
	_por(g, PERNAS[lado][passo], OX, OY + 16)
	_por(g, TRONCOS[vista], OX, OY + 7)
	var cab := tipo
	if tipo == "levas" and variante == 1:
		cab = "levas_chapeu"
	_por(g, CABECAS[cab][vista], OX, OY)
	for p2: Array in eq[1]:
		_por(g, p2[0], OX + int(p2[1]), OY + int(p2[2]))


## O que cada tropa traz nas mãos. Devolve [peças atrás do corpo, peças à frente do corpo];
## cada peça é [mapa, x, y] a contar do canto do corpo (11 de largo; a cabeça começa em y = 0, os pés acabam em y = 19).
static func _equipamento(tipo: String, vista: int, pose: int) -> Array:
	var antes := []
	var depois := []
	var atq := pose == ATAQUE
	var escudo_redondo := [".ooo.", "ooooo", "oOeOo", "ooooo", ".ooo."]
	var escudo_longo := ["oooooo", "ooeeoo", "oeeeeo", "ooeeoo", "ooeeoo", ".oeeo.", "..oo.."]
	match tipo:
		"lanceiros", "levas":
			var ponta := [".i.", ".i."] if tipo == "lanceiros" else ["i.i", "iii"]
			if vista == COSTAS:
				if tipo == "lanceiros":
					antes.append([["Oo", "Oo", "Oo", "Oo", "Oo", "O."], -1, 8])
				if atq:
					depois.append([ponta, 9, -6])
					depois.append(_v(10, -4, 13, "w"))
				else:
					depois.append([ponta, 9, -11])
					depois.append(_v(10, -9, 15, "w"))
			elif vista == FRENTE:
				if atq:
					depois.append(_v(10, 10, 20, "w"))
					depois.append([ponta, 9, 21])
				else:
					depois.append([ponta, 9, -11])
					depois.append(_v(10, -9, 15, "w"))
				if tipo == "lanceiros":
					depois.append([escudo_redondo, -2, 8])
			else:
				if atq:
					depois.append(_h(0, 15, 11, "w"))
					depois.append([["ii"] if tipo == "lanceiros" else ["i.", "ii", "i."], 16, 11 if tipo == "lanceiros" else 10])
				else:
					antes.append([ponta, 6, -11])
					antes.append(_v(7, -9, 15, "w"))
				if tipo == "lanceiros":
					depois.append([["oo.", "ooo", "ooo", "ooo", "ooo", "oo."], 7, 8])
		"pesada":
			if vista == COSTAS:
				antes.append([["OO", "Oo", "Oo", "Oo", "Oo", "Oo", ".O"], -1, 7])
				if atq:
					depois.append(_v(10, -6, 0, "i"))
					depois.append([["ggg", ".q."], 9, 1])
				else:
					depois.append([["g"], 10, 13])
					depois.append(_v(10, 14, 18, "i"))
			elif vista == FRENTE:
				if atq:
					depois.append(_v(10, -6, 0, "i"))
					depois.append([["ggg", ".q."], 9, 1])
				else:
					depois.append(_v(10, 6, 11, "i"))
					depois.append([["ggg", ".q."], 9, 12])
				depois.append([escudo_longo, -3, 7])
			else:
				if atq:
					depois.append([["g", "g", "g"], 9, 10])
					depois.append(_h(10, 15, 11, "i"))
				else:
					antes.append(_v(6, 4, 10, "i"))
					antes.append([["ggg"], 5, 11])
				depois.append([["oo.", "ooo", "ooo", "ooo", "ooo", "ooo", ".o."], 7, 7])
		"arqueiros":
			var arco := ["w.", ".w", ".w", ".w", ".w", ".w", ".w", ".w", ".w", "w."]
			if vista == COSTAS:
				depois.append([["..ee", "..ee", ".qq.", ".qq.", "qq..", "qq..", "q..."], 5, 6])
				depois.append([[".w", "w.", "w.", "w.", "w.", "w.", "w.", "w.", "w.", ".w"], -2, 3 if atq else 6])
			elif vista == FRENTE:
				depois.append([arco, 10, 3 if atq else 6])
				if atq:
					depois.append([["i"], 9, 7])
			else:
				if atq:
					depois.append([arco, 9, 3])
					depois.append(_h(3, 10, 8, "w"))
					depois.append([["i"], 11, 8])
					depois.append([["e"], 2, 8])
				else:
					depois.append([arco, 7, 6])
				antes.append([["ee", "q.", "q.", "q."], 1, 6])
	return [antes, depois]


static func _compor_cavalo(g: PackedByteArray, general: bool, vista: int, pose: int) -> void:
	var pernas := pose if pose < 3 else 1
	var atq := pose == ATAQUE
	var topo := int(PE.y) - 15
	if vista == DIREITA:
		var hx := 6
		_por(g, CAVALO_LADO, hx, topo)
		_por(g, CAVALO_LADO_PERNAS[pernas], hx, topo + 12)
		if general:
			_por(g, ["xxxxxxxxxxxx", "xxxxxxxxxxxx", "xxxxxxxxxxxx", "XXXXXXXXXXX."], hx + 3, topo + 7)
		else:
			_por(g, ["xxxxxxx", "xxxxxxx", "xxxxxxx", "XXXXXXX"], hx + 6, topo + 7)
		var rx := hx + 9 - 3
		var ry := topo + 7 - 6
		if general:
			_por(g, ["cc..", "ccc.", "cccc", ".ccc", "..cc"], rx + 1, ry + 1)
		_por(g, TRONCOS[DIREITA].slice(0, 6), rx, ry)
		_por(g, CABECAS["lanceiros"][DIREITA] if not general else CABECAS["pesada"][DIREITA], rx, ry - 7)
		_por(g, ["l", "l", "l", "ff"], rx + 5, ry + 6)
		if atq:
			_por(g, _h(0, 18, 0, "w")[0], rx + 4, ry + 3)
			_por(g, ["ii"], rx + 23, ry + 3)
		else:
			_por(g, [".i.", ".i."], rx + 7, ry - 13)
			_por(g, _v(0, 0, 18, "w")[0], rx + 8, ry - 11)
	else:
		var hx2 := OX
		var ry2 := topo + 7 - 6
		var frente := vista == FRENTE
		if not frente:
			_por(g, CAVALO_COSTAS, hx2, topo + 7)
			_por(g, CAVALO_PERNAS_FRENTE[pernas], hx2, topo + 12)
		var tronco: Array = TRONCOS[vista].slice(0, 6)
		if general and not frente:
			_por(g, [".ccccccccc.", ".ccccccccc.", ".ccccccccc.", "ccccccccccc", "ccccccccccc", ".ccccccccc."], hx2, ry2 + 1)
		_por(g, tronco, hx2, ry2)
		_por(g, CABECAS["pesada" if general else "lanceiros"][vista], hx2, ry2 - 7)
		_por(g, ["l", "l", "f"], hx2 - 1, ry2 + 6)
		_por(g, ["l", "l", "f"], hx2 + 11, ry2 + 6)
		if frente:
			_por(g, CAVALO_FRENTE, hx2, topo)
			_por(g, CAVALO_PERNAS_FRENTE[pernas], hx2, topo + 12)
			if general:
				_por(g, ["x.......x", "x.......x", "X.......X"], hx2 + 1, topo + 8)
		else:
			_por(g, ["x.......x", "X.......X"], hx2 + 1, topo + 8)
		if atq and frente:
			_por(g, _v(0, 0, 9, "w")[0], hx2 + 10, ry2 + 4)
			_por(g, [".i.", ".i."], hx2 + 9, ry2 + 14)
		elif atq:
			_por(g, [".i.", ".i."], hx2 + 9, ry2 - 7)
			_por(g, _v(0, 0, 9, "w")[0], hx2 + 10, ry2 - 5)
		else:
			_por(g, [".i.", ".i."], hx2 + 9, ry2 - 13)
			_por(g, _v(0, 0, 18, "w")[0], hx2 + 10, ry2 - 11)


## Risco escuro à volta do boneco, para se ler bem em cima da erva.
static func _contornar(g: PackedByteArray) -> void:
	var cheios := PackedInt32Array()
	for i in g.size():
		if g[i] != 0:
			cheios.append(i)
	for i in cheios:
		@warning_ignore("integer_division")
		var y := i / CL
		var x := i % CL
		if x > 0 and g[i - 1] == 0:
			g[i - 1] = 35
		if x < CL - 1 and g[i + 1] == 0:
			g[i + 1] = 35
		if y > 0 and g[i - CL] == 0:
			g[i - CL] = 35
		if y < CA - 1 and g[i + CL] == 0:
			g[i + CL] = 35


## Pinta um boneco no atlas. "pal" traz três paletas: normal, com luz e na sombra.
## A luz vem de poente, da esquerda do ecrã: o pixel com o contorno à esquerda fica mais claro,
## o pixel com o contorno à direita (ou por baixo) fica mais escuro. Dá volume sem desenhar à mão.
static func _pintar(g: PackedByteArray, pal: Array, dados: PackedByteArray, cx: int, cy: int, espelho: bool) -> void:
	var normal: Dictionary = pal[0]
	var claro: Dictionary = pal[1]
	var escuro: Dictionary = pal[2]
	var lado_luz := 1 if espelho else -1
	for y in CA:
		var base := y * CL
		for x in CL:
			var k := g[base + x]
			if k == 0:
				continue
			var cor: int = normal[k]
			if k != 35:
				var xl := x + lado_luz
				var xs := x - lado_luz
				var luz := xl < 0 or xl >= CL or g[base + xl] == 35 or g[base + xl] == 0
				var sombra := xs < 0 or xs >= CL or g[base + xs] == 35 or g[base + xs] == 0
				var em_baixo := y + 1 >= CA or g[base + CL + x] == 35
				if luz and not sombra:
					cor = claro[k]
				elif (sombra and not luz) or (em_baixo and not luz):
					cor = escuro[k]
			var px := cx + (CL - 1 - x if espelho else x)
			dados.encode_u32(((cy + y) * LARG + px) * 4, cor)


# ---------- cores ----------

static func _cores_base(lado: int, v: int) -> Dictionary:
	var eq: Dictionary = Tema.EQUIPAS[lado]
	var cor: Color = eq["cor"]
	var clara: Color = eq["clara"]
	var escura: Color = eq["escura"]
	var orla: Color = eq["orla"]
	var peles := [Color("e8b88a"), Color("d6a070"), Color("b9825a")]
	var pele: Color = peles[v % 3]
	return {
		"#": Color(0.075, 0.086, 0.13, 0.93), "k": Color("1b1d2b"),
		"s": pele, "S": pele.darkened(0.28),
		"l": Color("4d423c"), "f": Color("2a2428"),
		"w": Color("8f6d45"), "i": Color("e6ebf2"), "g": Color("e2b04a"), "q": Color("6b4a2e"),
		"e": orla, "o": clara, "O": escura, "t": cor, "T": escura, "u": clara, "c": clara,
		"h": Color("bcc5cf"), "H": Color("818d9b"),
		"b": Color("8a5a36"), "B": Color("603c24"), "n": Color("2a1c16"), "d": Color("1e1a1c"),
		"x": cor, "X": escura, "r": Color("7a1f1f"),
		"m": Color("8f97a3"), "y": [Color("3a2a20"), Color("6b4a2a"), Color("a8783c")][v % 3],
	}


static func _paleta(tipo: String, lado: int, v: int) -> Array:
	var p := _cores_base(lado, v)
	var eq: Dictionary = Tema.EQUIPAS[lado]
	var cor: Color = eq["cor"]
	var escura: Color = eq["escura"]
	match tipo:
		"pesada":
			p["m"] = Color("c3cad3")
			p["h"] = Color("ccd4dd")
			p["H"] = Color("8892a1")
			p["T"] = Color("6f7a88")
			if v == 1:
				p["c"] = eq["orla"]
		"levas":
			p["t"] = cor.lerp(Color("9a8a66"), 0.42 + 0.08 * v)
			p["T"] = Color("5a4636")
			p["h"] = [Color("5a3a22"), Color("dcb95c"), Color("2c2420")][v]
			p["H"] = [Color("3a2618"), Color("b08f3c"), Color("1c1614")][v]
			p["i"] = Color("b9bfc6")
			p["m"] = (p["t"] as Color).darkened(0.18)
			p["e"] = p["t"]
		"arqueiros":
			p["m"] = Color("7a5a3a")
			p["e"] = Color("e8e2d0")
			p["h"] = escura.lightened(0.08 * v)
			p["H"] = escura.darkened(0.3)
			p["T"] = Color("5f4630")
			p["w"] = Color("b08a52")
		"cavalaria":
			p["b"] = [Color("8a5a36"), Color("4a4048"), Color("a87848")][v]
			p["B"] = [Color("603c24"), Color("2e2830"), Color("7a5230")][v]
			p["n"] = [Color("2a1c16"), Color("18151c"), Color("e8dcc0")][v]
		"general":
			p["m"] = Color("d7b464")
			p["h"] = Color("e9bd58")
			p["H"] = Color("a87a2a")
			p["b"] = [Color("e6e0d2"), Color("cfc8ba"), Color("dccca4")][v]
			p["B"] = [Color("b0a898"), Color("9a9488"), Color("a8966c")][v]
			p["n"] = [Color("f6f1e6"), Color("8a8478"), Color("f0e8d0")][v]
			p["X"] = Color("e2b04a")
			p["d"] = Color("3a3436")
	var out := {}
	var claro := {}
	var escuro := {}
	for k: String in p:
		var c: Color = p[k]
		var i := k.unicode_at(0)
		out[i] = c.to_abgr32()
		claro[i] = Color(c.lightened(0.16).lerp(Color("ffd9a0"), 0.1), c.a).to_abgr32()
		escuro[i] = Color(c.darkened(0.22).lerp(Color("2a2448"), 0.08), c.a).to_abgr32()
	return [out, claro, escuro]


# ---------- adereços: árvores, pedras, corpos, estandartes ----------

static func _guardar(nome: String, im: Image, pe: Vector2) -> void:
	var w := im.get_width()
	var h := im.get_height()
	if _cx + w + 1 > LARG:
		_cx = 1
		_cy += _linha + 1
		_linha = 0
	_img.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(_cx, _cy))
	pecas[nome] = {"r": Rect2(_cx, _cy, w, h), "pe": pe}
	_cx += w + 1
	_linha = maxi(_linha, h)


## Guarda uma árvore: põe-lhe o contorno, corta o que sobra à volta e assenta-a pelo meio do pé da imagem.
static func _guardar_aparada(nome: String, im: Image, risco: Color) -> void:
	var pe := Vector2(im.get_width() / 2.0, im.get_height() - 2.0)
	_contorno_img(im, risco)
	var usado := im.get_used_rect()
	_guardar(nome, im.get_region(usado), pe - Vector2(usado.position))


## Faz uma imagem a partir de um mapa de texto e de um dicionário letra -> cor, com margem para o contorno.
static func _de_mapa(mapa: Array, cores: Dictionary, contorno: Color = Color(0, 0, 0, 0)) -> Image:
	var w := 0
	for l: String in mapa:
		w = maxi(w, l.length())
	var im := Image.create(w + 2, mapa.size() + 2, false, Image.FORMAT_RGBA8)
	for y in mapa.size():
		var linha: String = mapa[y]
		for x in linha.length():
			var k := linha[x]
			if k != "." and cores.has(k):
				im.set_pixel(x + 1, y + 1, cores[k])
	if contorno.a > 0.0:
		_contorno_img(im, contorno)
	return im


static func _contorno_img(im: Image, cor: Color) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var marcar: Array[Vector2i] = []
	for y in h:
		for x in w:
			if im.get_pixel(x, y).a > 0.0:
				continue
			if (x > 0 and im.get_pixel(x - 1, y).a > 0.0) or (x < w - 1 and im.get_pixel(x + 1, y).a > 0.0) \
					or (y > 0 and im.get_pixel(x, y - 1).a > 0.0) or (y < h - 1 and im.get_pixel(x, y + 1).a > 0.0):
				marcar.append(Vector2i(x, y))
	for p in marcar:
		im.set_pixel(p.x, p.y, cor)


static func _aderecos() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 20260611
	var risco := Color(0.07, 0.11, 0.14, 0.9)

	# um quadradinho branco: serve para pintar retângulos lisos sem trocar de imagem
	var br := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	br.fill(Color.WHITE)
	_guardar("branco", br, Vector2.ZERO)

	# sombras no chão
	for s: Array in [["sombra_p", 13, 5], ["sombra_c", 24, 7], ["sombra_a", 26, 10], ["sombra_g", 34, 12]]:
		var w: int = s[1]
		var h: int = s[2]
		var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var dx := (x + 0.5 - w / 2.0) / (w / 2.0)
				var dy := (y + 0.5 - h / 2.0) / (h / 2.0)
				if dx * dx + dy * dy <= 1.0:
					im.set_pixel(x, y, Color(0.04, 0.08, 0.13, 1.0))
		_guardar(s[0], im, Vector2(w / 2.0, h / 2.0))

	# árvores de folha: verdes e de outono
	var verdes := [Color("a9b84c"), Color("6f9c3e"), Color("3d7a3d"), Color("27573f")]
	var verdes_b := [Color("93ad4a"), Color("5c8e3f"), Color("356f40"), Color("234f3d")]
	var outono := [Color("f2b34c"), Color("dc863a"), Color("b25a30"), Color("7a3a2e")]
	var outono_b := [Color("e9c45a"), Color("cf9a3c"), Color("a26a2e"), Color("6f442c")]
	for i in 6:
		_guardar_aparada("arvore_%d" % i, _arvore(r, verdes if i % 2 == 0 else verdes_b, 0.8 + 0.09 * i), risco)
	for i in 3:
		_guardar_aparada("outono_%d" % i, _arvore(r, outono if i != 1 else outono_b, 0.85 + 0.12 * i), risco)
	# bétulas (tronco branco, copa leve) e choupos (altos e estreitos)
	var betula := [Color("c9d46e"), Color("93bb50"), Color("5f9c47"), Color("3c7a46")]
	for i in 3:
		_guardar_aparada("betula_%d" % i, _arvore(r, betula, 0.66 + 0.07 * i, [Color("ebe7dc"), Color("b4afa4")], 0.85), risco)
	var choupo := [Color("b5c85a"), Color("82ad48"), Color("528c42"), Color("316a40")]
	for i in 2:
		_guardar_aparada("choupo_%d" % i, _choupo(r, choupo), risco)
	# pinheiros
	var pinho := [Color("7fa35a"), Color("4a7f55"), Color("2c5f49"), Color("1c453d")]
	for i in 3:
		_guardar_aparada("pinheiro_%d" % i, _pinheiro(r, pinho), risco)
	# moitas
	for i in 3:
		var im5 := _moita(r, verdes_b if i < 2 else outono_b)
		_contorno_img(im5, risco)
		_guardar("moita_%d" % i, im5, Vector2(6, im5.get_height() - 2))

	# enfeites do chão: rochas, tocos, troncos caídos, fetos e tufos altos
	var c_chao := {"a": Color("c2bdb0"), "m": Color("95918a"), "e": Color("64626a"), "o": Color("cdae7c"), "O": Color("a88858"),
		"t": Color("5b4334"), "T": Color("3a2a26"), "g": Color("79a843"), "G": Color("356f40"), "v": Color("5a8f3f")}
	var enfeites := {
		"rocha_0": [".aam.", "aammm", "ammme", ".eee."],
		"rocha_1": ["..am..", "aammme", "ammmee"],
		"rocha_2": [".am", "ame"],
		"toco": [".oOo.", "tOoOt", "ttTtt", "t.T.t"],
		"tronco": [".ttttttttt.", "otttTtttttT", "oTTtttTTtt."],
		"feto_0": ["g...g", ".g.g.", "G.g.G", ".GgG.", "..G.."],
		"feto_1": [".g.g.", "g.g.g", ".GgG."],
		"canas_0": [".g..g", "g.g.g", "g.vGg", "GvGvG"],
		"canas_1": ["g.g", "gvg", "GvG"],
	}
	for nome: String in enfeites:
		var com_risco := not (nome.begins_with("feto") or nome.begins_with("canas"))
		var im_e := _de_mapa(enfeites[nome], c_chao, Color(0.07, 0.11, 0.14, 0.75) if com_risco else Color(0, 0, 0, 0))
		_guardar(nome, im_e, Vector2(im_e.get_width() / 2.0, im_e.get_height() - 1.0))

	# acampamento: tendas nas cores de cada hoste, barris, caixas, sacos, lenha, feno, armas, carroça, cerca, fogueira
	var c_campo := {"w": Color("8f6d45"), "W": Color("5b4334"), "o": Color("b08a5a"), "O": Color("7a5a3a"), "i": Color("aeb4bd"),
		"k": Color("2a2428"), "s": Color("cdb78a"), "S": Color("9a8460"), "q": Color("6b4a2e"), "h": Color("e0c060"), "H": Color("b08f3c"),
		"a": Color("95918a"), "e": Color("64626a"), "g": Color("e2b04a")}
	var cantos := Color(0.07, 0.09, 0.12, 0.85)
	var mapas := {
		"barril": [".wwww.", "WiiiiW", "wwwwwW", "wwwwwW", "WiiiiW", ".WWWW."],
		"caixa": ["ooooooo", "oOoooOO", "ooOoOoO", "oooOooO", "ooOoOoO", "oOoooOO", "OOOOOOO"],
		"saco": ["..q..", ".sss.", "sssss", "ssssS", ".SSS."],
		"lenha": [".oo.oo.oo.", "oOooOooOo.", ".oo.oo.oo.", "..oo.oo.oo", ".oOooOooOo", "..oo.oo.oo"],
		"feno": ["...hhhh...", "..hhhhHh..", ".hhhhhhHh.", "hhhhhhhhHH", "HhHhHhHHHH"],
		"armas": ["i...i...i", "w.i.w.i.w", "w.w.w.w.w", "wWWWWWWWw", "w.w.w.w.w", "w.w.w.w.w", "W.......W"],
		"carroca": ["..wwwwwwwwwwwwww..", "..WoooooooooooOW..", "..WoooooooooooOW..", "wwwwwwwwwwwwwwwwww", "...k.kkk....k.kkk.", "...kkWkk....kkWkk.", "....kkk......kkk.."],
		"cerca": ["w....w....w.", "wwwwwwwwwwww", "w....w....w.", "wwwwwwwwwwww", "W....W....W."],
		"fogueira": [".a.wW.a.", "aeWwwWea", ".eaeaea."],
	}
	for nome: String in mapas:
		var im_c := _de_mapa(mapas[nome], c_campo, cantos)
		_guardar(nome, im_c, Vector2(im_c.get_width() / 2.0, im_c.get_height() - 1.0))
	var tenda := [
		"......w......", ".....uwt.....", "....uuwtT....", "...uuuwttT...", "..uuuuwtttT..", ".uuuuu.ttttT.",
		"uuuuu.k.ttttT", "uuuu.kkk.tttT", "uuu.kkkkk.ttT", "UUU.kkkkk.TTT"]
	var pavilhao := [
		"........g........", "........w........", ".......uwt.......", ".....uuuwttt.....", "...uuuuuwttttt...", ".uuuuuuuwttttttT.",
		"uuuuuuuuwtttttttT", ".eueueueueTeTeTe.", ".uuuu.kkkkk.tttT.", ".uuuu.kkkkk.tttT.", ".UUUU.kkkkk.TTTT."]
	for lado in 2:
		var eq: Dictionary = Tema.EQUIPAS[lado]
		var c_t := c_campo.duplicate()
		c_t["u"] = (eq["clara"] as Color).lerp(Color("e8dcc0"), 0.35)
		c_t["t"] = (eq["cor"] as Color).lerp(Color("c8b898"), 0.25)
		c_t["T"] = eq["escura"]
		c_t["U"] = (c_t["u"] as Color).darkened(0.28)
		c_t["e"] = eq["orla"]
		var im_t := _de_mapa(tenda, c_t, cantos)
		_guardar("tenda_%d" % lado, im_t, Vector2(im_t.get_width() / 2.0, im_t.get_height() - 1.0))
		var im_p := _de_mapa(pavilhao, c_t, cantos)
		_guardar("pavilhao_%d" % lado, im_p, Vector2(im_p.get_width() / 2.0, im_p.get_height() - 1.0))

	# pedras ao alto (ecos bons), estacas (ecos maus), dólmen e marco de batalhas passadas
	for i in 4:
		var im6 := _pedra(r, 4 + i % 3, 8 + (i * 5) % 6)
		_contorno_img(im6, risco)
		_guardar("pedra_%d" % i, im6, Vector2(im6.get_width() / 2.0, im6.get_height() - 2))
	var c_estaca := {"w": Color("3f3238"), "W": Color("2a2228"), "v": Color("7a569c"), "V": Color("553a70"), "o": Color("d9d4c8"), "k": Color("2a2228")}
	var estacas := [
		["w..", "w..", ".w.", ".wv", ".wV", ".w.", ".w.", "w..", "w..", "w.."],
		[".oo", ".ok", ".w.", ".w.", ".w.", "w..", "w..", "w..", "w.."],
		[".w.", ".wv", "vwV", ".wv", ".w.", ".w.", ".w.", ".w.", ".w.", ".w.", ".w."],
	]
	for i in estacas.size():
		var im7 := _de_mapa(estacas[i], c_estaca, risco)
		_guardar("estaca_%d" % i, im7, Vector2(2, im7.get_height() - 2))
	var c_pedra := {"a": Color("c2bdb0"), "m": Color("95918a"), "e": Color("64626a"), "v": Color("6f8a4a"), "k": Color("2b2a33"),
		"i": Color("b9bfc6"), "g": Color("b08a3a"), "t": Color("7a5a3a")}
	var dolmen := [
		".aaammmmmmme.",
		"aammmmmmmmmee",
		".ammmmmmmmee.",
		"..am.....me..",
		"..am.kkk.me..",
		"..am.kkk.me..",
		".vam.kkk.mev.",
	]
	_guardar("dolmen", _de_mapa(dolmen, c_pedra, risco), Vector2(7, 8))
	var marco := [
		"....i....",
		"....i....",
		"...gig...",
		"....t....",
		"..amme...",
		".ammmee..",
		"vammmmeev",
	]
	_guardar("marco", _de_mapa(marco, c_pedra, risco), Vector2(5, 8))

	# corpos e estandartes, nas cores de cada hoste
	for lado in 2:
		var base := _cores_base(lado, 0)
		for v in 2:
			var cores := _cores_base(lado, v + 1)
			cores["t"] = (cores["t"] as Color).darkened(0.18)
			cores["h"] = Color("8a8f98") if v == 0 else Color("5a3a22")
			_guardar("morto_%d_%d" % [lado, v], _de_mapa(MORTO, cores, Color(0.07, 0.09, 0.12, 0.75)), Vector2(6, 3))
		for v in 2:
			_guardar("bandeira_%d_%d" % [lado, v], _de_mapa(BANDEIRA[v], base), Vector2(0, 0))
			_guardar("bandeira_g_%d_%d" % [lado, v], _de_mapa(BANDEIRA_GENERAL[v], base), Vector2(0, 0))
	for v in 2:
		var cc := {"b": [Color("7a5234"), Color("46404a")][v], "n": Color("2a1c16"), "d": Color("1e1a1c")}
		_guardar("cavalo_morto_%d" % v, _de_mapa(CAVALO_MORTO, cc, Color(0.07, 0.09, 0.12, 0.75)), Vector2(8, 5))
	# o pau do estandarte
	var pau := []
	pau.append("g")
	for _i in 17:
		pau.append("w")
	_guardar("pau", _de_mapa(pau, {"g": Color("e2b04a"), "w": Color("6b4a2e")}), Vector2(1, 19))
	# nuvem de pó, em dois tamanhos
	_guardar("po_1", _de_mapa([".o.", "ooo", ".o."], {"o": Color.WHITE}), Vector2(2, 2))
	_guardar("po_2", _de_mapa([".ooo.", "ooooo", "ooooo", ".ooo."], {"o": Color.WHITE}), Vector2(3, 3))


## Árvore de folha: um tronco com ramos e uma copa feita de cachos, cada um com o seu brilho e a sua sombra.
static func _arvore(r: RandomNumberGenerator, tons: Array, tam: float, casca: Array = [Color("5b4334"), Color("3a2a26")], largo: float = 1.25) -> Image:
	var w := 58
	var h := 66
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bx := 29
	var by := h - 2
	var th := r.randi_range(8, 11) + roundi(tam * 2.0)
	var claro_casca: Color = (casca[0] as Color).lightened(0.18)
	for y in th + 8:
		im.set_pixel(bx - 1, by - y, casca[0] if y > 1 else casca[1])
		im.set_pixel(bx, by - y, casca[1])
		if y < 4:
			im.set_pixel(bx + 1, by - y, casca[1])
		if y % 5 == 2:
			im.set_pixel(bx - 1, by - y, claro_casca)
	im.set_pixel(bx - 2, by, casca[1])
	im.set_pixel(bx + 2, by, casca[1])
	# dois ramos a abrir
	for k in 5:
		im.set_pixel(bx - 2 - k, by - th - 3 - k, casca[0])
		im.set_pixel(bx + 1 + k, by - th - 4 - k, casca[1])
	var cy := by - th - 9.0 * tam
	var rx := 11.0 * tam * largo * 0.85
	var ry := 10.0 * tam * (2.05 - largo)
	var cachos: Array[Vector3] = []
	for _i in r.randi_range(15, 21):
		var a := r.randf() * TAU
		var d := sqrt(r.randf())
		cachos.append(Vector3(bx - 0.5 + cos(a) * d * rx, cy + sin(a) * d * ry, r.randf_range(3.2, 4.9) * maxf(tam, 0.75)))
	# de trás para a frente: os de baixo tapam os de cima
	cachos.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y < q.y)
	var brilho: Color = (tons[0] as Color).lightened(0.22)
	for c in cachos:
		var x0 := int(c.x - c.z) - 1
		var x1 := int(c.x + c.z) + 1
		var y0 := int(c.y - c.z) - 1
		var y1 := int(c.y + c.z) + 1
		for y in range(maxi(0, y0), mini(h, y1 + 1)):
			for x in range(maxi(0, x0), mini(w, x1 + 1)):
				var dx := (x + 0.5 - c.x) / c.z
				var dy := (y + 0.5 - c.y) / c.z
				var d2 := dx * dx + dy * dy
				if d2 > 1.0:
					continue
				var local := -(dx * 0.6 + dy * 0.8)
				var geral := -((x - bx) / rx * 0.45 + (y - cy) / ry * 0.65)
				var val := local * 0.55 + geral * 0.55 + (r.randf() - 0.5) * 0.22
				var tom := 0 if val > 0.48 else (1 if val > 0.05 else (2 if val > -0.38 else 3))
				if d2 > 0.7 and dy > 0.25:
					tom = 3
				var cor: Color = tons[tom]
				if tom == 0 and r.randf() < 0.12:
					cor = brilho
				im.set_pixel(x, y, cor)
	return im


static func _arvore_antiga(r: RandomNumberGenerator, tons: Array, tam: float, casca: Array = [Color("5b4334"), Color("3a2a26")], largo: float = 1.25) -> Image:
	var w := 52
	var h := 62
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bx := 26
	var by := h - 2
	var th := r.randi_range(7, 10) + roundi(tam * 2.0)
	for y in th + 4:
		im.set_pixel(bx - 1, by - y, casca[0])
		im.set_pixel(bx, by - y, casca[1])
	im.set_pixel(bx - 2, by, casca[1])
	im.set_pixel(bx + 1, by, casca[1])
	var cy := by - th - 7.0 * tam
	var bolas: Array[Vector3] = [Vector3(bx - 0.5, cy, 8.4 * tam)]
	for _i in r.randi_range(4, 6):
		var a := r.randf() * TAU
		var d := (4.2 + r.randf() * 3.4) * tam
		bolas.append(Vector3(bx - 0.5 + cos(a) * d * largo, cy + sin(a) * d * (2.05 - largo), (3.6 + r.randf() * 2.4) * tam))
	for y in h:
		for x in w:
			var melhor := 9.0
			var v := 0.0
			for b in bolas:
				var dx := (x - b.x) / b.z
				var dy := (y - b.y) / b.z
				var d2 := dx * dx + dy * dy
				if d2 < 1.0 and d2 < melhor:
					melhor = d2
					v = dx * -0.62 + dy * -0.78
			if melhor > 1.0:
				continue
			var geral := (x - bx) / (11.5 * tam) * -0.62 + (y - cy) / (11.5 * tam) * -0.78
			var val := v * 0.5 + geral * 0.62 + (r.randf() - 0.5) * 0.34
			var tom := 0 if val > 0.44 else (1 if val > 0.1 else (2 if val > -0.34 else 3))
			im.set_pixel(x, y, tons[tom])
	return im


static func _choupo(r: RandomNumberGenerator, tons: Array) -> Image:
	var w := 20
	var h := 56
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bx := 10
	var by := h - 2
	for y in 7:
		im.set_pixel(bx - 1, by - y, Color("6b5240"))
		im.set_pixel(bx, by - y, Color("3a2a26"))
	var alto := r.randi_range(36, 44)
	var cy := by - 5.0 - alto / 2.0
	for y in h:
		for x in w:
			var dx := (x + 0.5 - bx) / (4.6 + sin(y * 0.9) * 0.5)
			var dy := (y - cy) / (alto / 2.0)
			if dx * dx + dy * dy > 1.0:
				continue
			var val := dx * -0.75 + dy * -0.35 + (r.randf() - 0.5) * 0.5
			im.set_pixel(x, y, tons[0 if val > 0.55 else (1 if val > 0.1 else (2 if val > -0.4 else 3))])
	return im


static func _pinheiro(r: RandomNumberGenerator, tons: Array) -> Image:
	var w := 26
	var h := 46
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bx := 13
	var by := h - 2
	for y in 5:
		im.set_pixel(bx - 1, by - y, Color("5b4334"))
		im.set_pixel(bx, by - y, Color("3a2a26"))
	var topo := by - r.randi_range(29, 41)
	for y in range(topo, by - 3):
		var t := float(y - topo)
		var andar := fmod(t, 6.0)
		var meia := 0.7 + andar * 0.72 + t * 0.15
		for x in range(-11, 11):
			var cxp := x + 0.5
			if absf(cxp) > meia:
				continue
			var val := -cxp / (meia + 0.6) * 0.75 + (0.3 if andar < 1.0 else 0.0) - (0.5 if andar > 4.5 else 0.0) + (r.randf() - 0.5) * 0.3
			var tom := 0 if val > 0.5 else (1 if val > 0.05 else (2 if val > -0.45 else 3))
			im.set_pixel(bx + x, y, tons[tom])
	return im


static func _moita(r: RandomNumberGenerator, tons: Array) -> Image:
	var w := 13
	var h := 10
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bolas: Array[Vector3] = [Vector3(6.0, 5.5, 3.3), Vector3(3.5 + r.randf(), 6.2, 2.3), Vector3(8.5 + r.randf(), 6.0, 2.5)]
	for y in h - 1:
		for x in w:
			var dentro := false
			var v := 0.0
			for b in bolas:
				var dx := (x + 0.5 - b.x) / b.z
				var dy := (y + 0.5 - b.y) / (b.z * 0.85)
				if dx * dx + dy * dy < 1.0:
					dentro = true
					v = maxf(v, dx * -0.6 + dy * -0.8)
			if not dentro:
				continue
			var val := v + (r.randf() - 0.5) * 0.4
			im.set_pixel(x, y, tons[0 if val > 0.5 else (1 if val > 0.1 else (2 if val > -0.3 else 3))])
	return im


static func _pedra(r: RandomNumberGenerator, w: int, h: int) -> Image:
	var im := Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var clara := Color("c2bdb0")
	var meia := Color("95918a")
	var escura := Color("64626a")
	var inclina := r.randi_range(0, 1)
	for y in h:
		for x in w:
			if y == 0 and (x == 0 or x == w - 1 or (inclina == 1 and x == w - 2)):
				continue
			if y == 1 and inclina == 1 and x == w - 1:
				continue
			var c := meia
			if x == 0 or y == 0:
				c = clara
			if x == w - 1 or y == h - 1:
				c = escura
			if x > 0 and x < w - 1 and r.randf() < 0.1:
				c = escura
			if y >= h - 2 and r.randf() < 0.45:
				c = Color("6f8a4a")
			im.set_pixel(x + 1, y + 1, c)
	return im
