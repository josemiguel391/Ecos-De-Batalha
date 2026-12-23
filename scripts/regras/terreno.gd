class_name Terreno
extends RefCounted
## O terreno de um campo: colinas, florestas, rio e ecos, e as perguntas que as regras lhe fazem.

var colinas: Array[Dictionary] = []
var florestas: Array[Dictionary] = []
var ecos: Array[Dictionary] = []
var lamas: Array[Dictionary] = []     ## lamaçais: onde a chuva se junta. Prendem cavalos
var rio := {}                 ## vazio se não houver rio
var tem_rio := false
var ponte := false            ## a passagem é uma ponte de pedra: não atrasa nem desordena
var muro_dono := 1             ## que lado defende a muralha
var muralha := false          ## o "rio" é uma muralha: não se passa, mas atira-se por cima
var rio_pts := PackedVector2Array()
var rio_larg := 0.0
var rio_min_y := 0.0
var rio_max_y := 0.0
var vaus: Array[Dictionary] = []


static func criar(cen: Dictionary, ecos_cronica: Array = []) -> Terreno:
	var t := Terreno.new()
	var d: Dictionary = cen["terreno"]
	for h: Dictionary in d.get("colinas", []):
		t.colinas.append(_com_rotacao(h))
	for f: Dictionary in d.get("florestas", []):
		t.florestas.append(_com_rotacao(f))
	for l: Dictionary in d.get("lamas", []):
		t.lamas.append(_com_rotacao(l))
	for e: Dictionary in d.get("ecos", []):
		var c := e.duplicate()
		c["lado"] = int(c.get("lado", -1))
		c["cronica"] = false
		t.ecos.append(c)
	for e2: Dictionary in ecos_cronica:
		var c2 := e2.duplicate()
		c2["lado"] = int(c2.get("lado", -1))
		c2["cronica"] = true
		t.ecos.append(c2)
	if d.has("rio"):
		var r: Dictionary = d["rio"]
		var pts := PackedVector2Array()
		for p: Vector2 in r["pontos"]:
			pts.append(p)
		t.rio_pts = _suavizar(pts, 3)
		t.rio_larg = float(r["largura"])
		t.rio_min_y = INF
		t.rio_max_y = -INF
		for p2 in t.rio_pts:
			t.rio_min_y = minf(t.rio_min_y, p2.y)
			t.rio_max_y = maxf(t.rio_max_y, p2.y)
		for v: Dictionary in r.get("vaus", []):
			t.vaus.append(v.duplicate())
		t.rio = r
		t.tem_rio = true
		t.ponte = r.get("ponte", false)
		t.muralha = r.get("muralha", false)
		t.muro_dono = int(r.get("dono", 1))
	return t


static func _com_rotacao(o: Dictionary) -> Dictionary:
	var c := o.duplicate()
	var rot := float(c.get("rot", 0.0))
	c["rot"] = rot
	c["c"] = cos(rot)
	c["s"] = sin(rot)
	return c


## Arredonda uma linha quebrada (corta os cantos n vezes).
static func _suavizar(pts: PackedVector2Array, n: int) -> PackedVector2Array:
	for _k in n:
		var out := PackedVector2Array()
		out.append(pts[0])
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			out.append(a * 0.75 + b * 0.25)
			out.append(a * 0.25 + b * 0.75)
		out.append(pts[pts.size() - 1])
		pts = out
	return pts


## Altura do chão: 0 em planície, perto de 1 no cimo de uma colina.
func altura(x: float, y: float) -> float:
	var h := 0.0
	for k in colinas:
		var dx: float = x - k["x"]
		var dy: float = y - k["y"]
		var lx: float = (dx * k["c"] + dy * k["s"]) / k["rx"]
		var ly: float = (-dx * k["s"] + dy * k["c"]) / k["ry"]
		var d2 := lx * lx + ly * ly
		if d2 < 1.0:
			var f := 1.0 - d2
			h += float(k["h"]) * f * f
	return minf(h, 1.2)


## Quanta lama há aqui: 0 é chão firme, 1 é o meio de um lamaçal.
func lama(x: float, y: float) -> float:
	var m := 0.0
	for e in lamas:
		var dx: float = x - e["x"]
		var dy: float = y - e["y"]
		var lx: float = (dx * e["c"] + dy * e["s"]) / e["rx"]
		var ly: float = (-dx * e["s"] + dy * e["c"]) / e["ry"]
		m = maxf(m, clampf((1.0 - lx * lx - ly * ly) * 1.8, 0.0, 1.0))
	return m


static func dentro_elipse(e: Dictionary, x: float, y: float) -> bool:
	var dx: float = x - e["x"]
	var dy: float = y - e["y"]
	var lx: float = (dx * e["c"] + dy * e["s"]) / e["rx"]
	var ly: float = (-dx * e["s"] + dy * e["c"]) / e["ry"]
	return lx * lx + ly * ly < 1.0


func na_floresta(x: float, y: float) -> bool:
	for f in florestas:
		if dentro_elipse(f, x, y):
			return true
	return false


func _dist_ao_rio(x: float, y: float) -> float:
	var melhor := INF
	var p := Vector2(x, y)
	for i in rio_pts.size() - 1:
		var a := rio_pts[i]
		var b := rio_pts[i + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * t)
		if d < melhor:
			melhor = d
	return sqrt(melhor)


## 0 = terra seca, 1 = vau, 2 = água funda.
func agua(x: float, y: float) -> int:
	if not tem_rio:
		return 0
	if y < rio_min_y - rio_larg or y > rio_max_y + rio_larg:
		return 0
	if _dist_ao_rio(x, y) > rio_larg / 2.0:
		return 0
	for f in vaus:
		if f.get("fechada", false):
			continue
		var dx: float = x - f["x"]
		var dy: float = y - f["y"]
		if dx * dx + dy * dy < float(f["r"]) * float(f["r"]):
			return 1
	return 2


## O eco que vale para uma unidade deste lado neste sítio, ou {} se não houver.
func eco_em(x: float, y: float, lado: int) -> Dictionary:
	for e in ecos:
		var el: int = e["lado"]
		if el != -1 and el != lado:
			continue
		var dx: float = x - e["x"]
		var dy: float = y - e["y"]
		if dx * dx + dy * dy < float(e["r"]) * float(e["r"]):
			return e
	return {}


## A que altura (y) passa o meio do rio nesta coluna (x).
func rio_y(x: float) -> float:
	for i in rio_pts.size() - 1:
		var a := rio_pts[i]
		var b := rio_pts[i + 1]
		if x >= a.x and x <= b.x:
			var d := b.x - a.x
			var t := 0.0 if d == 0.0 else (x - a.x) / d
			return a.y + (b.y - a.y) * t
	return rio_pts[0].y
