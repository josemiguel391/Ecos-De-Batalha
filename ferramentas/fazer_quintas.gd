extends SceneTree
## Espalha quintas pelo mundo, à beira das estradas e à volta das terras: campos, casa e moinho.
## Escreve scripts/regras/quintas.gd. Correr depois de ferramentas/mundo.py: godot --headless --path . -s res://ferramentas/fazer_quintas.gd

func _init() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var m := Mundo.criar(5, 1)
	var lista: Array[Vector4] = []
	var todas: Array[Vector4] = []
	todas.assign(Geografia.LAVOURAS)
	var tenta: Array[Vector2] = []
	for e: Array in Geografia.ESTRADAS:
		for i in e.size() - 1:
			var a: Vector2 = e[i]
			var b: Vector2 = e[i + 1]
			var d := a.distance_to(b)
			var k := 0.0
			while k < d:
				var p := a.lerp(b, k / d)
				tenta.append(p + (b - a).normalized().orthogonal() * r.randf_range(150.0, 420.0) * (1.0 if r.randf() < 0.5 else -1.0))
				k += 30.0
	for p2 in m.pov:
		for k2 in 70:
			tenta.append(Vector2(p2["x"], p2["y"]) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(380.0, 1500.0))
	for k3 in tenta.size():
		var j := r.randi() % tenta.size()
		var t := tenta[k3]
		tenta[k3] = tenta[j]
		tenta[j] = t
	for q in tenta:
		var rg := TerrenoMundo.regiao(q.x, q.y)
		var chance: float = [1.0, 0.0, 0.0, 0.5, 1.0, 0.8, 0.8, 0.45][rg]
		if r.randf() > chance or lista.size() >= 150:
			continue
		var l := Vector4(roundf(q.x), roundf(q.y), roundf(r.randf_range(90.0, 170.0)), roundf(r.randf_range(70.0, 115.0)))
		if rg == 3 and TerrenoMundo.rio_em(q.x, q.y) < -110:
			continue                     # no deserto só se semeia à beira de água
		if _cabe(m, l, todas):
			lista.append(l)
			todas.append(l)
	var f := FileAccess.open("res://scripts/regras/quintas.gd", FileAccess.WRITE)
	f.store_string("class_name Quintas\n## Feito por ferramentas/fazer_quintas.gd: os campos longe das terras. x, y, raio x, raio y.\n\nconst CAMPOS: Array[Vector4] = [\n")
	for l2 in lista:
		f.store_string("\tVector4(%d, %d, %d, %d),\n" % [l2.x, l2.y, l2.z, l2.w])
	f.store_string("]\n\n\nstatic var _todas: Array[Vector4] = []\n\n\n## Todos os campos do mundo.\nstatic func todas() -> Array[Vector4]:\n\tif _todas.is_empty():\n\t\t_todas.assign(Geografia.LAVOURAS)\n\t\t_todas.append_array(CAMPOS)\n\treturn _todas\n")
	f.close()
	print("quintas ", lista.size())
	quit()


func _cabe(m: Mundo, l: Vector4, todas: Array[Vector4]) -> bool:
	if l.x < 300.0 or l.y < 300.0 or l.x > Mundo.LARG - 300.0 or l.y > Mundo.ALT - 300.0:
		return false
	for o in todas:
		if pow((l.x - o.x) / (l.z + o.z + 60.0), 2.0) + pow((l.y - o.y) / (l.w + o.w + 60.0), 2.0) < 1.0:
			return false
	if m.povoacao_em(l.x, l.y, 230.0) >= 0:
		return false
	for mr: Dictionary in Geografia.MARCOS:
		if absf(float(mr["x"]) - l.x) < l.z + 110.0 and absf(float(mr["y"]) - l.y) < l.w + 100.0:
			return false
	for sr: Dictionary in Mundo.PAISAGEM:
		if absf(float(sr["x"]) - l.x) < l.z + 260.0 and absf(float(sr["y"]) - l.y) < l.w + 240.0:
			return false
	for gy in range(-6, 7):
		for gx in range(-6, 7):
			var x := l.x + gx * l.z * 0.19
			var y := l.y + gy * l.w * 0.19
			if TerrenoMundo.costa(x, y) < 45.0 or TerrenoMundo.rio_em(x, y) > -18 or TerrenoMundo.marcas(x, y) & (TerrenoMundo.ESTRADA | TerrenoMundo.SERRA) or TerrenoMundo.regiao(x, y) == 2:
				return false
			for i in m.pov.size():
				if absf(x - float(m.pov[i]["x"])) < float(Planta.de(i)["raio"]) * 0.9 + 30.0 and absf(y - float(m.pov[i]["y"])) < float(Planta.de(i)["raio"]) * 0.9 + 30.0:
					return false
	return true
