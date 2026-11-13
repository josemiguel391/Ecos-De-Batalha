extends SceneTree
## Ensaio do mapa sem janela: caminhos, bandos a saquear, encontros e uma batalha nascida no mapa.
##     godot --headless --path . -s res://scripts/testes/mapa_teste.gd


func _init() -> void:
	var m := Mundo.criar(7)
	print("povoações: %d · hostes: %d" % [m.pov.size(), m.hostes.size()])
	var eu := m.jogador()
	# caminhos: da capital a Korvath (tem de atravessar o rio por uma ponte ou um vau)
	var c := m.caminho(Vector2(eu.x, eu.y), Vector2(2300, 520))
	print("caminho até Korvath: %d pontos" % c.size())
	var cruza := false
	for p in c:
		if m.terreno.agua(p.x, p.y) == 1:
			cruza = true
	print("  passa por um vau: %s" % cruza)
	assert(not c.is_empty())
	# deixa correr três dias sem fazer nada: os bandos devem saquear alguma coisa
	var t0 := Time.get_ticks_msec()
	var saques := 0
	var encontros := 0
	while m.hora < 24.0 * 4.0:
		m.passo(0.1)
		for e in m.eventos:
			if e["tipo"] == "saque":
				saques += 1
			print("  dia %d %02d:00  %s" % [int(float(e["hora"]) / 24.0) + 1, int(fmod(float(e["hora"]), 24.0)), e["texto"]])
		m.eventos.clear()
		if not m.encontro.is_empty():
			encontros += 1
			var eles := m.hoste(int(m.encontro["b"]))
			print("  ENCONTRO com %s (%d homens)" % [eles.nome, eles.homens()])
			if encontros == 1:
				# a batalha a sério, jogada pelo computador dos dois lados
				var cen := Cenarios.de_encontro(m, eu, eles, int(m.encontro["quem"]), 99)
				print("  campo: %s · %s · colinas %d matas %d rio %s" % [cen["nome"], cen["tipo"], cen["terreno"]["colinas"].size(), cen["terreno"]["florestas"].size(), cen["terreno"].has("rio")])
				var b := Batalha.criar(cen, {"dificuldade": 1, "semente": 5, "ia_jogador": "atacar"})
				b.comecar()
				while not b.acabou and b.tempo < 600.0:
					b.passo(1.0 / 60.0)
					b.eventos.clear()
				print("  batalha: vencedor %d aos %.0fs · perdas %d / %d" % [b.vencedor, b.tempo, b.perdas[0], b.perdas[1]])
				b.libertar()
				m.depois_da_batalha(b.vencedor)
			else:
				print("  os capitães decidem: %s" % ("vitória" if m.resolver_sem_batalha() else "derrota"))
	print("saques: %d · encontros: %d · tempo: %d ms" % [saques, encontros, Time.get_ticks_msec() - t0])
	for h in m.hostes:
		print("  %s · lado %d · %d/%d homens · (%.0f, %.0f) · %s" % [h.nome, h.lado, h.homens(), h.homens_max(), h.x, h.y, h.ia_estado])
	quit()
