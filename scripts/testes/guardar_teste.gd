extends SceneTree
## Guardar, carregar e sair a meio de uma batalha, com o jogo inteiro a correr sem janela.
##     godot --headless --path . -s res://scripts/testes/guardar_teste.gd
## Apaga a campanha guardada deste computador: é só para quem desenvolve.


func _init() -> void:
	_correr.call_deferred()


func _abrir() -> Jogo:
	var j: Jogo = load("res://cenas/principal.tscn").instantiate()
	root.add_child(j)
	for _i in 3:
		await process_frame
	return j


func _ver(certo: bool, o_que: String) -> void:
	if certo:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


func _correr() -> void:
	DirAccess.remove_absolute(Jogo.CAMPANHA)
	for d in 3:
		var j := await _abrir()
		if d == 0:
			_ver(j.mundo == null, "sem ficheiro não há campanha")
		j.dif_i = d
		j.comecar_campanha()
		# o maior dos bandos: os pequenos fogem de ti, e então não há encontro
		var bandos := j.mundo.hostes.filter(func(h: Hoste) -> bool: return h.lado == 9 and not h.no_mar)
		bandos.sort_custom(func(p: Hoste, q: Hoste) -> bool: return p.homens() > q.homens())
		var bando: Hoste = bandos[0]
		bando.alvo_hoste = j.mundo.jogador().id
		bando.descanso = 0.0
		bando.unidades.append({"tipo": "levas", "nome": "Mais uns", "homens": 60, "max": 120})
		j.mundo.hora = 24.0 * 5.0        # nos primeiros dias deixam-te em paz
		j.mundo._dia = j.mundo.dia()
		j.mundo.jogador().x = bando.x + 20.0
		j.mundo.jogador().y = bando.y
		j.mundo.passo(0.05)
		_ver(not j.mundo.encontro.is_empty(), "há encontro (dificuldade %d)" % d)
		var antes := j.mundo.jogador().homens()
		j.batalha_do_mapa()
		_ver(int(j.campo.b.dif["id"]) == d, "a batalha usa a dificuldade da campanha")
		for _i in 5:
			await process_frame
		j.free()          # como se o jogo fosse fechado à força a meio da batalha
		var k := await _abrir()
		_ver(k.mundo != null and k.mundo.dif == d, "a campanha volta a abrir")
		k.continuar_campanha()
		if d == 2:
			_ver(k.mundo.encontro.is_empty() and k.mundo.jogador().homens() < antes, "em Marechal, sair a meio conta como retirada")
		else:
			_ver(not k.mundo.encontro.is_empty() and k.mundo.jogador().homens() == antes, "o encontro volta a aparecer")
		k.voltar_ao_menu()
		k.free()
	# um ficheiro estragado não pode rebentar o jogo
	var f := FileAccess.open(Jogo.CAMPANHA, FileAccess.WRITE)
	f.store_var({"versao": 3, "hostes": []})
	f.close()
	var e: Jogo = null
	e = await _abrir()
	_ver(e.mundo == null, "um ficheiro estragado é ignorado")
	e.free()
	DirAccess.remove_absolute(Jogo.CAMPANHA)
	quit()
