class_name Planta
extends RefCounted
## Lê a planta de cada povoação (urbes.gd) e diz que peças se veem agora: as casas que já cresceram,
## os distritos erguidos e os que estão em obras.

const DIST := ["mercado", "templo", "quartel", "forja", "celeiro", "porto", "estaleiro", "nobre"]

static var _c := {}
static var _pecas := {}                  ## índice -> [assinatura, lista]


static func de(i: int) -> Dictionary:
	if _c.has(i):
		return _c[i]
	var u: Dictionary = Urbes.U[i]
	var d := {"raio": float(u["raio"]), "lotes": u["d"]}
	var b := Marshalls.base64_to_raw(u["p"])
	var ps: Array[Array] = []
	@warning_ignore("integer_division")
	for k in b.size() / 8:
		ps.append([float(b.decode_s16(k * 8 + 2)), b.decode_u16(k * 8 + 4), float(b.decode_s16(k * 8)), b[k * 8 + 6]])
	d["pecas"] = ps
	var rs: Array[Dictionary] = []
	b = Marshalls.base64_to_raw(u["r"])
	var o := 0
	while o < b.size():
		var n := b.decode_s16(o)
		var pts := PackedVector2Array()
		for k2 in n:
			pts.append(Vector2(b.decode_s16(o + 6 + k2 * 4), b.decode_s16(o + 8 + k2 * 4)))
		rs.append({"p": pts, "l": float(b.decode_s16(o + 2)), "o": b.decode_s16(o + 4)})
		o += 6 + n * 4
	d["ruas"] = rs
	d["chao"] = _pontos(u["c"])
	d["arv"] = _pontos(u["a"])
	var baixo := 40.0
	for q: Vector2 in d["chao"]:
		baixo = maxf(baixo, q.y)
	d["baixo"] = baixo
	_c[i] = d
	return d


static func _pontos(txt: String) -> PackedVector2Array:
	var b := Marshalls.base64_to_raw(txt)
	var out := PackedVector2Array()
	@warning_ignore("integer_division")
	for k in b.size() / 4:
		out.append(Vector2(b.decode_s16(k * 4), b.decode_s16(k * 4 + 2)))
	return out


## Muda quando a cidade muda de cara (para o mapa a voltar a pintar).
static func assinatura(p: Dictionary) -> String:
	return "%d|%s|%s" % [int(float(p.get("tam", 100.0)) / 6.0), str(p.get("distritos", {})), str((p.get("obra", {}) as Dictionary).get("q", ""))]


## As peças à vista, de trás para a frente: [y, peça, x], a contar da povoação.
static func pecas_de(i: int, p: Dictionary) -> Array:
	var ass := assinatura(p)
	if _pecas.has(i) and _pecas[i][0] == ass:
		return _pecas[i][1]
	var d := de(i)
	var tam := int(float(p.get("tam", 100.0)) / 6.0) * 6.0 + 4.0
	var out: Array[Array] = []
	for q: Array in d["pecas"]:
		if int(q[3]) <= tam:
			out.append([q[0], q[1], q[2]])
	var ds: Dictionary = p.get("distritos", {})
	var lt: Dictionary = d["lotes"]
	for k: String in lt:
		var v: Vector2 = lt[k]
		if String((p.get("obra", {}) as Dictionary).get("q", "")) == k:
			out.append([v.y + 8.0, Pecas.OBRA, v.x, v.y])
		elif int(ds.get(k, 0)) > 0:
			out.append([v.y + 8.0, (int(p["terra"]) - 1) * Pecas.POR_POVO + Pecas.DISTRITOS + DIST.find(k), v.x, v.y])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_pecas[i] = [ass, out]
	return out


## Este ponto (a contar da povoação) fica dentro da cidade?
static func dentro(i: int, v: Vector2, aldeia: bool) -> bool:
	var d := de(i)
	if absf(v.x) > float(d["raio"]) or absf(v.y) > float(d["raio"]):
		return false
	if aldeia:
		return v.length() < 95.0
	return Geometry2D.is_point_in_polygon(v, d["chao"])
