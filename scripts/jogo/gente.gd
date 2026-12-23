class_name Gente
extends RefCounted
## Quem vive no mapa além das hostes: gente nas estradas, camponeses nos campos, rebanhos, quintas e moinhos,
## as cenas à beira do caminho (Mundo.beira) e o que a companhia traz atrás (mulas, bombardas, cavalos e o cão).
## Só se vê: não muda regra nenhuma. As imagens são de ferramentas/moldes/gente.py.

const L := 72
const A := 56
const COL := 10
const PE := Vector2(36, 50)
const ORDEM := ["enxada", "enxada_1", "ceifeira", "ceifeira_1", "cesto", "cesto_1", "frade", "frade_1", "pastor", "pastor_1", "miudo", "miudo_1", "lenhador", "lenhador_1", "romeiro", "romeiro_1", "trovador", "trovador_1", "ovelha", "ovelha_1", "ovelha_p", "ovelha_p_1", "vaca", "vaca_1", "mula", "mula_1", "cavalo", "cavalo_1", "galinha", "galinha_1", "carro", "carro_1", "carro_m", "carro_m_1", "bombarda", "bombarda_1", "circo", "carroca", "forca", "espada", "banca", "boda", "ponte", "cinzas", "tabuleta"]
## Quem anda nas estradas e a que passo (pontos por hora do mundo).
const VIAJA := [["carro", 95.0], ["cesto", 80.0], ["romeiro", 85.0], ["carro_m", 90.0], ["frade", 70.0], ["lenhador", 85.0], ["trovador", 95.0], ["carro", 120.0], ["mula", 80.0], ["miudo", 110.0]]
## O que se vê em cada cena, de trás para a frente: [peça, desvio, virado para a esquerda]
const CENAS := {
	"ponte": [["ponte", Vector2(0, 0), false], ["romeiro", Vector2(-2, -9), false]],
	"circo": [["circo", Vector2(0, -4), false], ["trovador", Vector2(-24, 4), true], ["miudo", Vector2(26, 5), true], ["cavalo", Vector2(38, -3), false]],
	"carroca": [["carroca", Vector2(0, 0), false], ["cesto", Vector2(-26, 5), false]],
	"corda": [["forca", Vector2(0, 0), false], ["lenhador", Vector2(-14, 4), false], ["enxada", Vector2(26, 5), true]],
	"dados": [["cinzas", Vector2(10, 2), false], ["miudo", Vector2(0, 0), false]],
	"ferido": [["cesto", Vector2(0, 0), false]],
	"boda": [["boda", Vector2(0, -6), false], ["cesto", Vector2(-20, 6), false], ["ceifeira", Vector2(2, 8), true], ["trovador", Vector2(22, 7), true], ["miudo", Vector2(-34, 4), false]],
	"desertores": [["cinzas", Vector2(0, 0), false]],
	"espada": [["espada", Vector2(0, 0), false], ["frade", Vector2(20, 3), true]],
	"ovelhas": [["pastor", Vector2(0, 0), false], ["ovelha", Vector2(-24, -8), true], ["ovelha", Vector2(-34, -3), false], ["ovelha_p", Vector2(-30, -12), false]],
	"ossos": [["banca", Vector2(0, 0), false], ["frade", Vector2(0, -8), false]],
	"ferreiro": [["mula", Vector2(12, 0), false], ["lenhador", Vector2(-12, 3), false]],
}

static var _tex: Texture2D
static var _k := {}

var m: Mundo
var estradas: Array[PackedVector2Array] = []
var _somas: Array[PackedFloat32Array] = []
var _caixas: Array[Rect2] = []
## campo -> {casa: Vector2, peca, moinho: Vector2 ou INF, gado: Vector2 ou INF, bicho, n}
var quintas: Array[Dictionary] = []
var inverno := 0.0                       ## com neve no chão ninguém anda nos campos


static func peca(ci: CanvasItem, nome: String, a: Vector2, esquerda: bool = false, alfa: float = 1.0) -> void:
	if _tex == null:
		_tex = load("res://imagens/gente.png")
		for i in ORDEM.size():
			_k[ORDEM[i]] = i
	var k: int = _k[nome]
	var p := a.round()
	@warning_ignore("integer_division")
	var r := Rect2(k % COL * L, k / COL * A, L, A)
	if esquerda:
		ci.draw_texture_rect_region(_tex, Rect2(p.x - (L - PE.x), p.y - PE.y, -L, A), r, Color(1, 1, 1, alfa))
	else:
		ci.draw_texture_rect_region(_tex, Rect2(p - PE, Vector2(L, A)), r, Color(1, 1, 1, alfa))


static func _livre(q: Vector2, folga: float = 34.0) -> bool:
	return TerrenoMundo.costa(q.x, q.y) > folga and TerrenoMundo.rio_em(q.x, q.y) < -16 and TerrenoMundo.marcas(q.x, q.y) & (TerrenoMundo.ESTRADA | TerrenoMundo.SERRA) == 0


func montar(mundo: Mundo, as_estradas: Array[PackedVector2Array]) -> void:
	m = mundo
	estradas = as_estradas
	_somas.clear()
	_caixas.clear()
	for e in estradas:
		var s := PackedFloat32Array([0.0])
		var cx := Rect2(e[0], Vector2.ZERO)
		for i in range(1, e.size()):
			s.append(s[i - 1] + e[i - 1].distance_to(e[i]))
			cx = cx.expand(e[i])
		_somas.append(s)
		_caixas.append(cx)
	quintas.clear()
	var todos := Quintas.todas()
	for k in todos.size():
		var l := todos[k]
		var c := Vector2(l.x, l.y)
		var perto := 0
		var dm := INF
		for i in m.pov.size():
			var d := c.distance_to(Vector2(m.pov[i]["x"], m.pov[i]["y"]))
			if d < dm:
				dm = d
				perto = i
		var rg := TerrenoMundo.regiao(c.x, c.y)
		var q := {"c": c, "l": l, "casas": [], "moinho": Vector2.INF, "gado": Vector2.INF, "bicho": "vaca" if k % 3 == 1 and rg != 3 else "ovelha", "k": k}
		var s0 := Mapa._acaso(k, 3, 1) * TAU
		if dm > 330.0:
			for j in 9:
				var u := Vector2.from_angle(s0 + j * 0.7) * Vector2(l.z * 1.12 + 26.0, l.w * 1.12 + 30.0)
				if _livre(c + u) and m.povoacao_em(c.x + u.x, c.y + u.y, 170.0) < 0:
					var povo := clampi(int(m.pov[perto]["terra"]) - 1, 0, 7) * Pecas.POR_POVO
					q["casas"].append([povo + int(Mapa._acaso(k, 5, 2) * 7.99), c + u])
					var u2 := u + Vector2(46.0 if u.x < 0.0 else -46.0, 20.0 if u.y > 0.0 else -16.0)
					if u2.length() > 60.0 and _livre(c + u2):
						q["casas"].append([povo + 8 + int(Mapa._acaso(k, 6, 2) * 7.99), c + u2])
					break
		if Mapa._acaso(k, 7, 3) < 0.55 and rg != 1:
			for j2 in 9:
				var v := Vector2.from_angle(s0 + 2.4 + j2 * 0.7) * Vector2(l.z * 1.1 + 18.0, l.w * 1.1 + 14.0)
				if _livre(c + v) and m.povoacao_em(c.x + v.x, c.y + v.y, 170.0) < 0:
					q["moinho"] = c + v
					break
		for j3 in 9:
			var g := Vector2.from_angle(s0 + 4.2 + j3 * 0.7) * Vector2(l.z * 1.2 + 80.0, l.w * 1.2 + 64.0)
			if _livre(c + g, 80.0) and not m.terreno.na_floresta(c.x + g.x, c.y + g.y) and m.povoacao_em(c.x + g.x, c.y + g.y, 240.0) < 0:
				q["gado"] = c + g
				break
		quintas.append(q)


func ponto(k: int, d: float) -> Vector2:
	var s := _somas[k]
	var i := clampi(s.bsearch(d), 1, s.size() - 1)
	return estradas[k][i - 1].lerp(estradas[k][i], clampf((d - s[i - 1]) / maxf(0.01, s[i] - s[i - 1]), 0.0, 1.0))


## Acrescenta à lista do que se desenha tudo o que está dentro de "vis" (em pontos do mundo).
func juntar(ordem: Array[Dictionary], vis: Rect2, t: float) -> void:
	var h := m.hora_do_dia()
	var dia := clampf(minf(h - 5.2, 21.0 - h) * 1.4, 0.0, 1.0)
	var neve := inverno
	for k in estradas.size():
		if not _caixas[k].grow(20.0).intersects(vis):
			continue
		var tot := _somas[k][_somas[k].size() - 1]
		for i in int(tot / 430.0) + 1:
			var sorte := Mapa._acaso(k, i, 11)
			var v: Array = VIAJA[int(Mapa._acaso(k, i, 12) * 9.99)]
			var alfa := 1.0 if sorte < 0.22 else dia
			if alfa <= 0.02:
				continue
			var ida := Mapa._acaso(k, i, 13) < 0.5
			var d := fposmod(Mapa._acaso(k, i, 14) * tot + m.hora * float(v[1]) * (1.0 if ida else -1.0), tot)
			var p := ponto(k, d) + Vector2(0, 7.0 if ida else -5.0)
			if not vis.has_point(p) or not m.conhecido(p.x, p.y) or m.povoacao_em(p.x, p.y, 40.0) >= 0:
				continue
			var fim := minf(d, tot - d)
			var q := ponto(k, clampf(d + (8.0 if ida else -8.0), 0.0, tot))
			ordem.append({"y": p.y, "x": p.x, "g": v[0], "esq": q.x < p.x, "a": alfa * clampf(fim / 40.0, 0.0, 1.0), "f": int(m.hora * float(v[1]) / 9.0 + sorte * 2.0) & 1})
			# um pastor nunca vai só, e um carro leva quem ande ao lado
			if v[0] == "carro_m" and sorte > 0.5:
				ordem.append({"y": p.y + 9.0, "x": p.x - 30.0, "g": "lenhador", "esq": q.x < p.x, "a": alfa, "f": int(m.hora * 10.0) & 1})
	for qn in quintas:
		var l: Vector4 = qn["l"]
		var c: Vector2 = qn["c"]
		if not vis.grow(260.0).has_point(c) or not m.conhecido(c.x, c.y):
			continue
		var n := int(qn["k"])
		if dia > 0.02 and neve < 1.5:
			for j in 2 + n % 3:
				var a := Mapa._acaso(n, j, 21) * TAU
				var r := 0.25 + 0.4 * Mapa._acaso(n, j, 22)
				var w := c + Vector2(cos(a) * l.z * r, sin(a) * l.w * r) + Vector2(sin(floorf(t / 9.0 + j) * 2.1) * 9.0, 0.0)
				ordem.append({"y": w.y, "x": w.x, "g": "ceifeira" if (n + j) % 2 == 0 else "enxada", "esq": (n + j) % 3 == 0, "a": dia, "f": int(t * 1.3 + j * 0.6) & 1})
		var g: Vector2 = qn["gado"]
		if g != Vector2.INF:
			var bicho: String = qn["bicho"]
			for j2 in (4 if bicho == "vaca" else 7):
				var fase := t * 0.10 + j2 * 1.7
				var o := Vector2(cos(j2 * 2.4) * (10.0 + j2 * 7.0) + sin(fase) * 12.0, sin(j2 * 2.4) * (8.0 + j2 * 5.0) + cos(fase * 0.7) * 6.0)
				var come := int(t * 0.7 + j2 * 1.3) % 3 == 0
				ordem.append({"y": g.y + o.y, "x": g.x + o.x, "g": "ovelha_p" if bicho == "ovelha" and j2 == 4 else bicho, "esq": cos(fase) < 0.0, "a": 1.0, "f": 1 if come else 0})
			if dia > 0.02:
				ordem.append({"y": g.y + 26.0, "x": g.x - 40.0, "g": "pastor", "esq": false, "a": dia, "f": 0})
		if not (qn["casas"] as Array).is_empty():
			var cs: Vector2 = qn["casas"][0][1]
			for j3 in 3:
				ordem.append({"y": cs.y + 12.0 + j3 * 5.0, "x": cs.x - 14.0 + j3 * 13.0 + sin(t * 0.5 + j3 * 2.0) * 5.0, "g": "galinha", "esq": cos(t * 0.5 + j3 * 2.0) < 0.0, "a": 1.0, "f": int(t * 3.0 + j3) & 1})
	for b in m.beira:
		if vis.has_point(Vector2(b["x"], b["y"])):
			ordem.append({"y": b["y"], "x": b["x"], "beira": b})


## O que a companhia traz atrás de si.
func comboio(ci: CanvasItem, h: Hoste, base: Vector2, t: float) -> void:
	var atras := -1.0 if cos(h.dir) >= 0.0 else 1.0
	var f := int(t * 5.0) & 1 if h.a_andar else 0
	var x := 26.0
	for i in mini(3, ceili(int(h.comboio.get("mulas", 0)) / 2.0)):
		peca(ci, "mula" + ("_1" if (f + i) & 1 else ""), base + Vector2(atras * x, -3.0 + (i % 2) * 5.0), atras > 0.0)
		x += 21.0
	for j in mini(2, int(h.comboio.get("bombardas", 0))):
		x += 6.0
		peca(ci, "bombarda" + ("_1" if f else ""), base + Vector2(atras * x, 1.0), atras > 0.0)
		x += 28.0
	if m.gloria.has("cao"):
		var pc := base + Vector2(-atras * (24.0 + (sin(t * 0.8) * 5.0 if h.a_andar else 0.0)), 5.0)
		if atras > 0.0:
			ci.draw_set_transform(pc.round(), 0.0, Vector2(-1, 1))
			Cao.desenhar(ci, Vector2.ZERO, 1.0, not h.a_andar, f, int(t * 6.0))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			Cao.desenhar(ci, pc.round(), 1.0, not h.a_andar, f, int(t * 6.0))


func desenhar(ci: CanvasItem, q: Dictionary, t: float) -> void:
	var a := Vector2(q["x"], float(q["y"]) * Mapa.KY)
	if q.has("g"):
		peca(ci, String(q["g"]) + ("_1" if int(q["f"]) == 1 else ""), a, q["esq"], q["a"])
		return
	var id: String = q["beira"]["id"]
	if id == "cao":
		Cao.desenhar(ci, a, 1.0, true, 0, int(t * 4.0))
	elif id == "duelo" or id == "desertores":
		for k in (1 if id == "duelo" else 4):
			var o := Vector2.ZERO if id == "duelo" else Vector2([-16, 14, -6, 22][k], [-2, -4, 6, 5][k])
			if id == "desertores" and k == 0:
				peca(ci, "cinzas", a)
			var tp := "pesada" if id == "duelo" else "lanceiros"
			var orig := Figuras.origem(Figuras.indice_tipo(tp), 0, k, Figuras.FRENTE, Figuras.PARADO)
			ci.draw_texture_rect_region(Figuras.folha(3 if id == "duelo" else 5), Rect2((a + o - Figuras.PE).round(), Vector2(Figuras.CL, Figuras.CA)), Rect2(orig, Vector2(Figuras.CL, Figuras.CA)))
	else:
		for p: Array in CENAS.get(id, []):
			var nome: String = p[0]
			var mexe: bool = ORDEM.has(nome + "_1") and int(t * (3.0 if id in ["boda", "circo"] else 0.8) + (p[1] as Vector2).x) & 1 == 1
			var salta := Vector2(0, -2.0 if mexe and id in ["boda", "circo"] and nome != "cavalo" else 0.0)
			peca(ci, nome + ("_1" if mexe else ""), a + p[1] + salta, p[2])
	# um balão com três pontos: há aqui qualquer coisa para ti
	var y := a.y - 46.0 + roundf(sin(t * 3.0) * 1.5)
	ci.draw_rect(Rect2(a.x - 9, y - 1, 19, 10), Color("2a1509"))
	ci.draw_rect(Rect2(a.x - 8, y, 17, 8), Color("f8eac4"))
	ci.draw_rect(Rect2(a.x - 2, y + 8, 4, 2), Color("f8eac4"))
	for k2 in 3:
		ci.draw_rect(Rect2(a.x - 5 + k2 * 5, y + 3 - (1 if int(t * 4.0) % 4 == k2 else 0), 2, 2), Color("a8242a"))
