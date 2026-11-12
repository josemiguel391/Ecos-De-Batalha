extends SceneTree
## Corre batalhas sem ecrã, para ver se as regras fazem o que devem e se os campos estão equilibrados.
##
##   godot --headless --path . -s res://scripts/testes/simular.gd            (10 batalhas por caso)
##   godot --headless --path . -s res://scripts/testes/simular.gd -- 30      (30 batalhas por caso)
##   godot --headless --path . -s res://scripts/testes/simular.gd -- 0       (só as experiências pequenas)
##
## Nas batalhas completas, o computador joga pelos dois lados.

const DT := 1.0 / 60.0


func _init() -> void:
	var n := 10
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].is_valid_int():
		n = int(args[0])
	_regras()
	if n > 0:
		_campos(n)
	quit()


func _correr(b: Batalha, max_t: float) -> void:
	b.comecar()
	while not b.acabou and b.tempo < max_t:
		b.passo(DT)
		b.eventos.clear()


func _mini(exercitos: Array, terreno: Dictionary = {}, semente: int = 1) -> Batalha:
	var cen := {"id": "teste", "nome": "teste", "tamanho": Vector2(1800, 950), "lados": Cenarios.LADOS,
		"ia": {"postura": "atacar"}, "terreno": terreno, "exercitos": exercitos}
	return Batalha.criar(cen, {"sem_ia": true, "semente": semente})


func _txt(u: Unidade) -> String:
	var est := ["de pé", "em fuga", "fora"]
	return "%s %d/%d moral %d %s" % [u.nome, u.homens, u.homens_max, roundi(u.moral), est[u.estado]]


## Pequenas experiências com as regras: uma unidade contra outra, de frente, de lado, por trás.
func _regras() -> void:
	print("--- lanceiros contra lanceiros, de frente")
	for s in [1, 2, 3]:
		var b := _mini([[{"tipo": "lanceiros", "x": 900, "y": 600, "nome": "A"}], [{"tipo": "lanceiros", "x": 900, "y": 400, "nome": "B"}]], {}, s)
		b.mandar_atacar(b.unidades[0], 1)
		b.mandar_atacar(b.unidades[1], 0)
		_correr(b, 400.0)
		print("  decidido aos %ds | %s | %s" % [roundi(b.tempo), _txt(b.unidades[0]), _txt(b.unidades[1])])

	print("--- dois contra um: o segundo ataca de frente (contorna sozinho), pelo flanco ou pela retaguarda")
	for modo: String in ["frente", "flanco", "retaguarda"]:
		var b2 := _mini([[{"tipo": "lanceiros", "x": 900, "y": 600, "nome": "A1"},
				{"tipo": "lanceiros", "x": 1060 if modo == "frente" else 1150, "y": 600 if modo == "frente" else 420, "nome": "A2"}],
				[{"tipo": "lanceiros", "x": 900, "y": 400, "nome": "B"}]], {}, 3)
		var a1 := b2.unidades[0]
		var a2 := b2.unidades[1]
		var alvo := b2.unidades[2]
		b2.mandar_atacar(a1, 2)
		b2.mandar_atacar(alvo, 0)
		b2.comecar()
		var t_contacto := -1.0
		var mandou := false
		var t_quebra := -1.0
		while not b2.acabou and b2.tempo < 400.0:
			b2.passo(DT)
			b2.eventos.clear()
			if t_contacto < 0.0 and a1.em_combate:
				t_contacto = b2.tempo
			if not mandou and t_contacto >= 0.0 and b2.tempo > t_contacto + 1.0:
				mandou = true
				if modo == "flanco":
					a2.x = alvo.x + alvo.meia_larg + 60.0
					a2.y = alvo.y
					a2.dir = PI
				elif modo == "retaguarda":
					a2.x = alvo.x
					a2.y = alvo.y - 70.0
					a2.dir = PI / 2.0
				b2.mandar_atacar(a2, 2)
			if t_quebra < 0.0 and alvo.estado != Unidade.OK:
				t_quebra = b2.tempo
		print("  %s: o alvo quebra %.0fs depois do primeiro choque | %s" % [modo, t_quebra - t_contacto, _txt(alvo)])

	print("--- cavalaria carrega lanceiros parados: frente, flanco, retaguarda")
	var pos := {"frente": [900, 700, -PI / 2.0], "flanco": [1250, 400, PI], "retaguarda": [900, 100, PI / 2.0]}
	for modo2: String in pos:
		var p: Array = pos[modo2]
		var b3 := _mini([[{"tipo": "cavalaria", "x": p[0], "y": p[1], "dir": p[2], "nome": "Cavalaria"}], [{"tipo": "lanceiros", "x": 900, "y": 400, "nome": "Lanceiros"}]], {}, 5)
		b3.mandar_atacar(b3.unidades[0], 1)
		b3.comecar()
		var impacto := ""
		while not b3.acabou and b3.tempo < 60.0:
			b3.passo(DT)
			b3.eventos.clear()
			b3.unidades[1].t_ameaca = 0.0       # os lanceiros não se viram: é o caso de estarem presos
			if impacto == "" and b3.unidades[0].em_combate:
				impacto = "no choque: cavalaria %d (moral %d), lanceiros %d (moral %d)" % [b3.unidades[0].homens, roundi(b3.unidades[0].moral), b3.unidades[1].homens, roundi(b3.unidades[1].moral)]
		print("  %s: %s | fim: %s | %s" % [modo2, impacto, _txt(b3.unidades[0]), _txt(b3.unidades[1])])

	print("--- cavalaria pela retaguarda: lanceiros em linha e em quadrado; cavalaria em linha e em cunha contra levas")
	for caso: String in ["linha", "quadrado", "cunha contra levas", "linha contra levas"]:
		var alvo_tipo := "levas" if caso.ends_with("levas") else "lanceiros"
		var b6 := _mini([[{"tipo": "cavalaria", "x": 900, "y": 100, "dir": PI / 2.0, "nome": "Cavalaria"}], [{"tipo": alvo_tipo, "x": 900, "y": 400, "nome": alvo_tipo}]], {}, 5)
		if caso == "quadrado":
			b6.mudar_formacao(b6.unidades[1], Unidade.QUADRADO)
		if caso == "cunha contra levas":
			b6.mudar_formacao(b6.unidades[0], Unidade.CUNHA)
		b6.mandar_atacar(b6.unidades[0], 1)
		b6.comecar()
		var choque := ""
		while not b6.acabou and b6.tempo < 60.0:
			b6.passo(DT)
			b6.eventos.clear()
			b6.unidades[1].t_ameaca = 0.0
			if choque == "" and b6.unidades[0].em_combate:
				choque = "no choque: cavalaria %d (moral %d), alvo %d (moral %d)" % [b6.unidades[0].homens, roundi(b6.unidades[0].moral), b6.unidades[1].homens, roundi(b6.unidades[1].moral)]
		print("  %s: %s | fim: %s | %s" % [caso, choque, _txt(b6.unidades[0]), _txt(b6.unidades[1])])

	print("--- restos de cavalaria (6 homens) contra uma linha inteira de lanceiros")
	var b7 := _mini([[{"tipo": "lanceiros", "x": 900, "y": 500, "nome": "Linha"}], [{"tipo": "cavalaria", "x": 900, "y": 420, "dir": PI / 2.0, "nome": "Restos"}]], {}, 4)
	b7.unidades[1].homens = 6
	b7.unidades[1].moral = 70.0
	b7.mandar_atacar(b7.unidades[1], 0)
	b7.mandar_atacar(b7.unidades[0], 1)
	var t7 := -1.0
	b7.comecar()
	while not b7.acabou and b7.tempo < 120.0:
		b7.passo(DT)
		b7.eventos.clear()
		if t7 < 0.0 and b7.unidades[1].em_combate:
			t7 = b7.tempo
		if b7.unidades[1].estado != Unidade.OK:
			break
	print("  os restos aguentam %.0fs | %s | %s" % [b7.tempo - t7, _txt(b7.unidades[0]), _txt(b7.unidades[1])])

	print("--- colina: lanceiros no alto contra lanceiros a subir")
	var b4 := _mini([[{"tipo": "lanceiros", "x": 900, "y": 500, "nome": "No alto"}], [{"tipo": "lanceiros", "x": 900, "y": 200, "nome": "A subir"}]],
			{"colinas": [{"x": 900.0, "y": 520.0, "rx": 300.0, "ry": 170.0, "rot": 0.0, "h": 1.0}]}, 1)
	b4.mandar_atacar(b4.unidades[1], 0)
	_correr(b4, 400.0)
	print("  decidido aos %ds | %s | %s" % [roundi(b4.tempo), _txt(b4.unidades[0]), _txt(b4.unidades[1])])

	print("--- arqueiros contra quem avança sobre eles")
	for tipo: String in ["lanceiros", "pesada", "levas", "cavalaria"]:
		var b5 := _mini([[{"tipo": "arqueiros", "x": 900, "y": 700, "nome": "Arqueiros"}], [{"tipo": tipo, "x": 900, "y": 250, "nome": tipo}]], {}, 2)
		b5.mandar_atacar(b5.unidades[1], 0)
		b5.comecar()
		var chegada := "nunca chegou"
		while not b5.acabou and b5.tempo < 200.0:
			b5.passo(DT)
			b5.eventos.clear()
			if chegada == "nunca chegou" and b5.unidades[1].em_combate:
				chegada = "chega com %d homens e moral %d" % [b5.unidades[1].homens, roundi(b5.unidades[1].moral)]
		print("  %s: %s" % [tipo, chegada])


## Batalhas completas, computador contra computador.
func _campos(n: int) -> void:
	print("--- batalhas completas (%d por caso), o computador joga pelos dois lados" % n)
	for cen: Dictionary in Cenarios.LISTA:
		for d in 3:
			var v := [0, 0]
			var sem_fim := 0
			var dur := 0.0
			var p := [0.0, 0.0]
			for s in n:
				var b := Batalha.criar(cen, {"dificuldade": d, "semente": (s + 1) * 7919, "ia_jogador": cen["ia_montra"]})
				_correr(b, 1500.0)
				if not b.acabou:
					sem_fim += 1
					continue
				v[b.vencedor] += 1
				dur += b.t_fim
				p[0] += float(b.perdas[0]) / b.homens_inicio[0]
				p[1] += float(b.perdas[1]) / b.homens_inicio[1]
				b.libertar()
			var m := maxi(1, n - sem_fim)
			print("  %s, %s: jogador %d, inimigo %d, sem fim %d | duração média %ds | baixas %d%% / %d%%" % [
				cen["nome"], Cenarios.DIFICULDADES[d]["nome"], v[0], v[1], sem_fim, roundi(dur / m), roundi(100.0 * p[0] / m), roundi(100.0 * p[1] / m)])
