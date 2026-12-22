extends SceneTree
## Ensaio do mapa sem janela: caminhos, bandos a saquear, encontros e uma batalha nascida no mapa.
##     godot --headless --path . -s res://scripts/testes/mapa_teste.gd


func _init() -> void:
	var m := Mundo.criar(7)
	print("povoações: %d · hostes: %d" % [m.pov.size(), m.hostes.size()])
	var eu := m.jogador()
	# caminhos: da capital a Korvath (tem de atravessar o rio por uma ponte ou um vau)
	var c := m.caminho(Vector2(eu.x, eu.y), Vector2(4300, 1520))
	print("caminho até Korvath: %d pontos" % c.size())
	var cruza := false
	for p in c:
		if m.terreno.agua(p.x, p.y) == 1:
			cruza = true
	print("  passa por um vau: %s" % cruza)
	assert(not c.is_empty())
	# todas as povoações se alcançam a partir da capital
	for p2 in m.pov:
		if m.caminho(Vector2(eu.x, eu.y), Vector2(float(p2["x"]), float(p2["y"]) + 30.0)).is_empty():
			push_error("SCRIPT ERROR: sem caminho para %s" % p2["nome"])
	assert(m.mandar_batedor(Vector2(4300, 2000)))
	# deixa correr três dias sem fazer nada: os bandos devem saquear alguma coisa
	var t0 := Time.get_ticks_msec()
	var saques := 0
	var encontros := 0
	var guardou := false
	while m.hora < 24.0 * 5.0:
		if not guardou and m.hora > 20.0:
			# guardar e carregar a meio: o mundo continua igual
			guardou = true
			var d := m.para_dic()
			var f := FileAccess.open("user://teste.save", FileAccess.WRITE)
			f.store_var(d)
			f.close()
			f = FileAccess.open("user://teste.save", FileAccess.READ)
			var m2 := Mundo.de_dic(f.get_var())
			var igual := m2 != null
			for _k in 200:
				if igual and m.encontro.is_empty():
					m.passo(0.05)
					m2.passo(0.05)
			if not igual or var_to_str(m.para_dic()) != var_to_str(m2.para_dic()):
				push_error("SCRIPT ERROR: a campanha carregada não ficou igual")
			else:
				print("  guardar e carregar: igual depois de 10 horas")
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
	var vis := 0
	for v in m.explorado:
		vis += 1 if v > 0 else 0
	print("explorado: %d%% · batedores livres %d" % [roundi(100.0 * vis / m.explorado.size()), m.batedores_livres()])
	for h in m.hostes:
		print("  %s · lado %d · %d/%d homens · (%.0f, %.0f) · %s" % [h.nome, h.lado, h.homens(), h.homens_max(), h.x, h.y, h.ia_estado])
	quit()
