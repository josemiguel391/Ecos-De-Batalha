class_name Chao
extends RefCounted
## Prepara o chão de um campo: entrega ao pintor (chao.gdshader) a descrição do terreno
## e decide onde ficam as árvores, as pedras e o resto do cenário.

const PINTOR := preload("res://scripts/jogo/chao.gdshader")

## Como o campo é visto: de cima e inclinado. KY achata a profundidade, ALT_PX é quanto sobe uma colina.
const KY := 0.5
const ALT_PX := 32.0


## Onde cai no ecrã (em pixels de arte) um ponto do campo à altura h.
static func projetar(x: float, y: float, h: float) -> Vector2:
	return Vector2(x, y * KY - h * ALT_PX)


## A estrada de um cenário, alisada. Devolve os pontos (vazio se não houver).
static func estrada_de(cen: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var e: Dictionary = (cen.get("terreno", {}) as Dictionary).get("estrada", {})
	if e.is_empty():
		return pts
	for p: Vector2 in e["pontos"]:
		pts.append(p)
	for _volta in 2:
		var novo := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			novo.append(pts[i].lerp(pts[i + 1], 0.25))
			novo.append(pts[i].lerp(pts[i + 1], 0.75))
		novo.append(pts[pts.size() - 1])
		pts = novo
	return pts


static func material(t: Terreno, org: Vector2, tam: Vector2, campo: Vector2, semente: float, estrada: PackedVector2Array = PackedVector2Array(), estrada_larg: float = 12.0, clareiras: Array[Rect2] = [], lavouras: Array[Vector4] = [], terra: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var cl := [Vector4.ZERO, Vector4.ZERO]
	for i in mini(2, clareiras.size()):
		cl[i] = Vector4(clareiras[i].position.x, clareiras[i].position.y, clareiras[i].size.x, clareiras[i].size.y)
	m.set_shader_parameter("n_clareiras", mini(2, clareiras.size()))
	m.set_shader_parameter("clareira", cl)
	m.shader = PINTOR
	m.set_shader_parameter("origem", org)
	m.set_shader_parameter("tamanho", tam)
	m.set_shader_parameter("campo", campo)
	m.set_shader_parameter("ky", KY)
	m.set_shader_parameter("alt_px", ALT_PX)
	m.set_shader_parameter("semente", semente)
	m.set_shader_parameter("terra_do_campo", terra)
	m.set_shader_parameter("n_estrada", mini(400, estrada.size()))
	m.set_shader_parameter("estrada", _encher2(estrada, 400))
	var lv: Array[Vector4] = []
	for i in 40:
		lv.append(lavouras[i] if i < lavouras.size() else Vector4(0, 0, 1, 1))
	m.set_shader_parameter("n_lavouras", mini(40, lavouras.size()))
	m.set_shader_parameter("lavoura", lv)
	m.set_shader_parameter("estrada_larg", estrada_larg)

	var pos := PackedVector2Array()
	var raio := PackedVector2Array()
	var rot := PackedVector2Array()
	var alt := PackedFloat32Array()
	for k in t.colinas:
		pos.append(Vector2(k["x"], k["y"]))
		raio.append(Vector2(k["rx"], k["ry"]))
		rot.append(Vector2(k["c"], k["s"]))
		alt.append(float(k["h"]))
	m.set_shader_parameter("n_colinas", mini(24, pos.size()))
	m.set_shader_parameter("colina_pos", _encher2(pos, 24))
	m.set_shader_parameter("colina_raio", _encher2(raio, 24, Vector2.ONE))
	m.set_shader_parameter("colina_rot", _encher2(rot, 24, Vector2(1, 0)))
	m.set_shader_parameter("colina_h", _encher1(alt, 24))

	pos = PackedVector2Array()
	raio = PackedVector2Array()
	rot = PackedVector2Array()
	for f in t.florestas:
		pos.append(Vector2(f["x"], f["y"]))
		raio.append(Vector2(f["rx"], f["ry"]))
		rot.append(Vector2(f["c"], f["s"]))
	m.set_shader_parameter("n_florestas", mini(40, pos.size()))
	m.set_shader_parameter("floresta_pos", _encher2(pos, 40))
	m.set_shader_parameter("floresta_raio", _encher2(raio, 40, Vector2.ONE))
	m.set_shader_parameter("floresta_rot", _encher2(rot, 40, Vector2(1, 0)))

	if t.tem_rio and not t.muralha:
		var leito := leito_longo(t)
		m.set_shader_parameter("n_rio", mini(64, leito.size()))
		m.set_shader_parameter("rio", _encher2(leito, 64))
		m.set_shader_parameter("rio_larg", t.rio_larg)
		m.set_shader_parameter("rio_lim", Vector2(t.rio_min_y - 40.0, t.rio_max_y + 40.0))
		pos = PackedVector2Array()
		alt = PackedFloat32Array()
		for v in t.vaus:
			pos.append(Vector2(v["x"], v["y"]))
			alt.append(float(v["r"]))
		m.set_shader_parameter("n_vaus", mini(8, pos.size()))
		m.set_shader_parameter("vau_pos", _encher2(pos, 8))
		m.set_shader_parameter("vau_raio", _encher1(alt, 8, 1.0))
	else:
		m.set_shader_parameter("n_rio", 0)
		m.set_shader_parameter("n_vaus", 0)

	pos = PackedVector2Array()
	raio = PackedVector2Array()
	rot = PackedVector2Array()
	for l in t.lamas:
		pos.append(Vector2(l["x"], l["y"]))
		raio.append(Vector2(l["rx"], l["ry"]))
		rot.append(Vector2(l["c"], l["s"]))
	m.set_shader_parameter("n_lamas", mini(8, pos.size()))
	m.set_shader_parameter("lama_pos", _encher2(pos, 8))
	m.set_shader_parameter("lama_raio", _encher2(raio, 8, Vector2.ONE))
	m.set_shader_parameter("lama_rot", _encher2(rot, 8, Vector2(1, 0)))

	pos = PackedVector2Array()
	alt = PackedFloat32Array()
	var tipo := PackedFloat32Array()
	for e in t.ecos:
		pos.append(Vector2(e["x"], e["y"]))
		alt.append(float(e["r"]))
		tipo.append(1.0 if e["tipo"] == "bom" else -1.0)
	m.set_shader_parameter("n_ecos", mini(8, pos.size()))
	m.set_shader_parameter("eco_pos", _encher2(pos, 8))
	m.set_shader_parameter("eco_raio", _encher1(alt, 8, 1.0))
	m.set_shader_parameter("eco_tipo", _encher1(tipo, 8))
	return m


static func _encher2(a: PackedVector2Array, n: int, vazio: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := a.duplicate()
	out.resize(n)
	for i in range(a.size(), n):
		out[i] = vazio
	return out


static func _encher1(a: PackedFloat32Array, n: int, vazio: float = 0.0) -> PackedFloat32Array:
	var out := a.duplicate()
	out.resize(n)
	for i in range(a.size(), n):
		out[i] = vazio
	return out


## O leito do rio prolongado para lá das margens do campo, para o rio não acabar de repente.
static func leito_longo(t: Terreno) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if not t.tem_rio or t.rio_pts.size() < 2:
		return pts
	# o pintor aceita 64 pontos: se houver mais, salta alguns
	var salto := ceili(t.rio_pts.size() / 60.0)
	var a := t.rio_pts[0]
	var b := t.rio_pts[1]
	pts.append(a + (a - b).normalized() * 600.0)
	var i := 0
	while i < t.rio_pts.size():
		pts.append(t.rio_pts[i])
		i += salto
	var u := t.rio_pts[t.rio_pts.size() - 1]
	var p := t.rio_pts[t.rio_pts.size() - 2]
	if pts[pts.size() - 1] != u:
		pts.append(u)
	pts.append(u + (u - p).normalized() * 600.0)
	return pts


static func _dist_leito(leito: PackedVector2Array, p: Vector2) -> float:
	var melhor := INF
	for i in leito.size() - 1:
		var a := leito[i]
		var ab := leito[i + 1] - a
		var l2 := ab.length_squared()
		var k := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		melhor = minf(melhor, p.distance_squared_to(a + ab * k))
	return sqrt(melhor)


## As árvores das matas que ficam dentro do campo. Cada uma: {"x", "y", "peca"} (peca = nome em Figuras.pecas).
static func arvores_das_matas(t: Terreno, semente: int) -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semente + 77
	var out: Array[Dictionary] = []
	for f in t.florestas:
		var rx: float = f["rx"]
		var ry: float = f["ry"]
		var quer := roundi(PI * rx * ry / 560.0)
		var minhas: Array[Vector2] = []
		var tentativas := 0
		while minhas.size() < quer and tentativas < quer * 30:
			tentativas += 1
			var a := r.randf() * TAU
			var d := sqrt(r.randf()) * 0.96
			var lx := cos(a) * rx * d
			var ly := sin(a) * ry * d
			var p := Vector2(float(f["x"]) + lx * float(f["c"]) - ly * float(f["s"]), float(f["y"]) + lx * float(f["s"]) + ly * float(f["c"]))
			var livre := true
			for q in minhas:
				if absf(q.x - p.x) < 18.0 and absf(q.y - p.y) < 21.0 and q.distance_to(p) < 19.0:
					livre = false
					break
			if livre:
				minhas.append(p)
				out.append({"x": p.x, "y": p.y, "peca": _que_arvore(r, d > 0.8)})
	return out


static func _que_arvore(r: RandomNumberGenerator, orla: bool) -> String:
	var s := r.randf()
	if orla and s < 0.22:
		return "moita_%d" % r.randi_range(0, 2)
	if s < 0.12:
		return "outono_%d" % r.randi_range(0, 2)
	if s < 0.34:
		return "pinheiro_%d" % r.randi_range(0, 2)
	if s < 0.47:
		return "betula_%d" % r.randi_range(0, 2)
	return "arvore_%d" % r.randi_range(0, 5)


## Troca as árvores comuns pelas que crescem naquela terra.
static func arvores_da_terra(lista: Array[Dictionary], terra: int, alem: bool = false) -> void:
	var copa: int = (Mapa.COPAS_ALEM if alem else Mapa.COPAS)[terra]
	if copa == 0:
		return
	for a in lista:
		var p := String(a["peca"])
		if p.begins_with("arvore") or p.begins_with("pinheiro") or p.begins_with("betula") or p.begins_with("outono") or p.begins_with("choupo") or (p.begins_with("moita") and terra in [1, 2, 3]):
			var n := absi(int(float(a["x"]) * 3.0 + float(a["y"]) * 7.0))
			if alem or terra in [1, 2, 3, 6] or n % 7 != 0:
				a["peca"] = "copa_%d_%d" % [copa, n % 3]


## As árvores que fecham o campo por fora, até ao limite da imagem. Ficam pintadas no chão de uma vez.
## O acampamento de cada hoste, fora do campo, atrás de onde ela começa. Cada coisa: {"x", "y", "peca"};
## as fogueiras levam também "fogo": true (o campo põe-lhes chamas e fumo).
static func acampamentos(campo: Vector2, semente: int) -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semente + 6061
	var out: Array[Dictionary] = []
	for lado in 2:
		var y0 := campo.y + 92.0 if lado == 0 else -118.0
		var cx := campo.x * (0.5 + r.randf_range(-0.1, 0.1))
		out.append({"x": cx, "y": y0 - 8.0, "peca": "pavilhao_%d" % lado})
		for i in 8:
			var lx := (i - 3.5) * 34.0 + r.randf_range(-5.0, 5.0)
			if absf(lx) < 26.0:
				lx += 22.0 * signf(lx + 0.01)
			out.append({"x": cx + lx, "y": y0 + r.randf_range(-8.0, 8.0) + (i % 2) * 22.0 - 6.0, "peca": "tenda_%d" % lado})
		for k in 2:
			out.append({"x": cx + (k * 2 - 1) * 62.0 + r.randf_range(-10.0, 10.0), "y": y0 + 44.0 + r.randf_range(-4.0, 4.0), "peca": "fogueira", "fogo": true})
		var soltos := ["barril", "barril", "barril", "caixa", "caixa", "saco", "saco", "saco", "lenha", "feno", "armas", "armas", "carroca"]
		for nome: String in soltos:
			out.append({"x": cx + r.randf_range(-150.0, 150.0), "y": y0 + r.randf_range(30.0, 66.0), "peca": nome})
		for k in 3:
			out.append({"x": cx - 175.0 + k * 13.0, "y": y0 + 74.0, "peca": "cerca"})
			out.append({"x": cx + 150.0 + k * 13.0, "y": y0 + 74.0, "peca": "cerca"})
	return out


static func arvores_da_orla(t: Terreno, campo: Vector2, org: Vector2, tam: Vector2, semente: int, clareiras: Array[Rect2] = []) -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semente + 991
	var leito := leito_longo(t)
	var out: Array[Dictionary] = []
	var y0 := org.y / KY - 20.0
	var y1 := (org.y + tam.y) / KY + 40.0
	var y := y0
	while y < y1:
		var x := org.x - 10.0 + r.randf() * 14.0
		while x < org.x + tam.x + 10.0:
			var px := x + (r.randf() - 0.5) * 12.0
			var py := y + (r.randf() - 0.5) * 12.0
			x += 21.0 + r.randf() * 9.0
			var fora := maxf(maxf(-px, px - campo.x), maxf(-py, py - campo.y))
			var na_clareira := false
			for c in clareiras:
				if c.has_point(Vector2(px, py)):
					na_clareira = true
			if na_clareira:
				continue
			# perto do campo a mata é rala; ao fundo fecha-se. Em baixo começa mais longe, para não tapar ninguém.
			var minimo := 46.0 if py > campo.y else 12.0
			if fora < minimo:
				continue
			if r.randf() > clampf((fora - minimo) / 55.0, 0.0, 1.0) * 0.92 + 0.08:
				continue
			if not leito.is_empty() and _dist_leito(leito, Vector2(px, py)) < t.rio_larg * 0.5 + 12.0:
				continue
			var peca := "pinheiro_%d" % r.randi_range(0, 2) if r.randf() < 0.45 else "arvore_%d" % r.randi_range(0, 5)
			if fora < minimo + 26.0 and r.randf() < 0.5:
				peca = "moita_%d" % r.randi_range(0, 1)
			elif r.randf() < 0.05:
				peca = "outono_%d" % r.randi_range(0, 2)
			elif r.randf() < 0.07:
				peca = "choupo_%d" % r.randi_range(0, 1)
			elif r.randf() < 0.08:
				peca = "betula_%d" % r.randi_range(0, 2)
			out.append({"x": px, "y": py, "peca": peca})
		y += 13.0 + r.randf() * 4.0
	return out


## Coisas pequenas espalhadas pelo chão (rochas, tocos, fetos, tufos altos). Ficam pintadas no chão.
static func enfeites(t: Terreno, campo: Vector2, estrada: PackedVector2Array, semente: int, quantos: int = 230) -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semente + 2024
	var leito := leito_longo(t)
	var out: Array[Dictionary] = []
	var tentativas := 0
	while out.size() < quantos and tentativas < quantos * 9:
		tentativas += 1
		var p := Vector2(r.randf_range(-40.0, campo.x + 40.0), r.randf_range(-30.0, campo.y + 40.0))
		if not leito.is_empty() and _dist_leito(leito, p) < t.rio_larg * 0.5 + 6.0:
			continue
		if not estrada.is_empty() and _dist_leito(estrada, p) < 12.0:
			continue
		var na_mata := t.na_floresta(p.x, p.y)
		var s := r.randf()
		var peca := ""
		if na_mata:
			peca = ("feto_%d" % r.randi_range(0, 1)) if s < 0.6 else ("toco" if s < 0.75 else ("tronco" if s < 0.87 else "rocha_%d" % r.randi_range(0, 2)))
		else:
			if s < 0.52:
				peca = "canas_%d" % r.randi_range(0, 1)
			elif s < 0.8:
				peca = "rocha_%d" % r.randi_range(0, 2)
			elif s < 0.9:
				peca = "feto_%d" % r.randi_range(0, 1)
			elif s < 0.95:
				peca = "toco"
			else:
				peca = "tronco"
		out.append({"x": p.x, "y": p.y, "peca": peca})
	return out


## Pedras, estacas e marcos de cada eco. Cada um: {"x", "y", "peca"}.
static func aderecos_dos_ecos(t: Terreno, semente: int) -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semente + 313
	var out: Array[Dictionary] = []
	for e in t.ecos:
		var c := Vector2(e["x"], e["y"])
		var raio: float = e["r"]
		var bom: bool = e["tipo"] == "bom"
		if e["cronica"]:
			out.append({"x": c.x, "y": c.y, "peca": "marco"})
			for i in 4:
				var a0 := i * TAU / 4.0 + 0.6 + r.randf() * 0.5
				out.append({"x": c.x + cos(a0) * raio * 0.34, "y": c.y + sin(a0) * raio * 0.34, "peca": ("pedra_%d" % (i % 2)) if bom else ("estaca_%d" % (i % 3))})
			continue
		if String(e["nome"]).contains("Túmulo"):
			out.append({"x": c.x, "y": c.y - 6.0, "peca": "dolmen"})
		var n := 9 if bom else 8
		for i in n:
			var a := i * TAU / n + r.randf() * 0.35
			var d := raio * (0.56 + r.randf() * 0.1)
			var p := Vector2(c.x + cos(a) * d, c.y + sin(a) * d)
			if t.agua(p.x, p.y) == 2:
				continue
			out.append({"x": p.x, "y": p.y, "peca": ("pedra_%d" % r.randi_range(0, 3)) if bom else ("estaca_%d" % r.randi_range(0, 2))})
	return out


## Pontos em cima da água, para os brilhos que se mexem. Devolve pares (x, y) do campo.
static func brilhos_da_agua(t: Terreno, campo: Vector2, semente: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not t.tem_rio:
		return out
	var r := RandomNumberGenerator.new()
	r.seed = semente + 5
	var tentativas := 0
	while out.size() < 170 and tentativas < 4000:
		tentativas += 1
		var x := r.randf_range(-120.0, campo.x + 120.0)
		var y := t.rio_y(clampf(x, 0.0, campo.x)) + (r.randf() - 0.5) * t.rio_larg * 0.86
		if x < 0.0 or x > campo.x or t.agua(x, y) > 0:
			out.append(Vector2(x, y))
	return out
