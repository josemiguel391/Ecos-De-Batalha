extends SceneTree
## Batalhas no mar sem janela: o computador dos dois lados.
##     godot --headless --path . -s res://scripts/testes/naval_teste.gd


func _init() -> void:
	var r := RandomNumberGenerator.new()
	var casos := {
		"barca x barca pirata": [[["barca", 35]], [["barca", 28]]],
		"galé x 2 barcas": [[["gale", 80]], [["barca", 30], ["barca", 30]]],
		"3 dracares x nau": [[["dracar", 50], ["dracar", 50], ["dracar", 50]], [["nau", 120]]],
		"2 naus x 2 galés": [[["nau", 110], ["nau", 110]], [["gale", 85], ["gale", 85]]],
		"nau e brulote x nau": [[["nau", 100], ["brulote", 6]], [["nau", 120]]],
	}
	for nome: String in casos:
		var v := 0
		var ts := 0.0
		var ev := {}
		var t0 := Time.get_ticks_msec()
		for s in 12:
			r.seed = s
			var fr := []
			for l in 2:
				var lista := []
				for q: Array in casos[nome][l]:
					var n := Navios.novo(q[0], r)
					n["gente"] = q[1]
					lista.append(n)
				fr.append(lista)
			var b := BatalhaNaval.criar(fr, {"semente": s, "vento": s * 0.55, "pedras": s % 5})
			b.ia = [true, true]
			while not b.acabou:
				b.passo(1.0 / 30.0)
				for e in b.eventos:
					ev[e["tipo"]] = int(ev.get(e["tipo"], 0)) + 1
				b.eventos.clear()
			v += 1 if b.vencedor == 0 else 0
			ts += b.tempo
			if b.tempo > 890.0:
				print("    (empatada, vento %.1f)" % b.vento)
		print("%s: lado 0 ganha %d/12 · dura %.0fs · %s · %d ms" % [nome, v, ts / 12.0, ev, Time.get_ticks_msec() - t0])
	quit()
