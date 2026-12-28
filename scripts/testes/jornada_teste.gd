extends SceneTree
## Ensaio das passagens de barco, dos trabalhos, das cartas, dos poderes, das fronteiras e da crónica.
##     godot --headless --path . -s res://scripts/testes/jornada_teste.gd


func _certo(sim: bool, o_que: String) -> void:
	if sim:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


func _mundo(semente: int) -> Mundo:
	var m := Mundo.criar(semente)
	var eu := m.jogador()
	eu.ouro = 9000
	eu.unidades = [{"tipo": "general", "nome": "Tu e os companheiros", "homens": 11, "max": 11}]
	for t: String in ["lanceiros", "lanceiros", "arqueiros", "cavalaria"]:
		eu.unidades.append({"tipo": t, "nome": Tipos.de(t).nome, "homens": Tipos.de(t).homens, "max": Tipos.de(t).homens})
	m.gloria["sem_guia"] = true
	return m


func _sentar(m: Mundo, i: int) -> void:
	var eu := m.jogador()
	var p := m.porta(i)
	eu.x = p.x
	eu.y = p.y
	eu.em_pov = i
	eu.caminho = PackedVector2Array()


## Só o jogador anda: aqui não interessa quem o assalta pelo caminho.
func _so_eu(m: Mundo) -> void:
	m.hostes = m.hostes.filter(func(h: Hoste) -> bool: return h.lado == 0)


func _init() -> void:
	# --- pedir transporte: de cada porto a todos os outros, há sempre caminho
	var m := _mundo(5)
	var eu := m.jogador()
	var portos := range(m.pov.size()).filter(func(i: int) -> bool: return m.pov[i].has("cais") and int(m.pov[i]["lado"]) != Mundo.PIRATAS)
	var casa := m.pov_de("Vale Fundo")
	var longe := 0
	for j in Comercio.destinos(m, casa):
		_sentar(m, casa)
		eu.ouro = 9000
		if Comercio.embarcar(m, casa, j):
			longe += 1
		else:
			_certo(false, "de Vale Fundo a %s" % m.pov[j]["nome"])
		m.passagem = {}
		Comercio._largar_navios(eu)
	_certo(longe > 8, "há transporte de Vale Fundo para %d de %d portos" % [longe, portos.size() - 1])
	for nome: String in ["Tsurugi", "Duna Alta", "Basilópolis", "Ravnfjord", "Porto Lanterna", "Ilha Verde"]:
		var k := m.pov_de(nome)
		if k < 0 or not m.pov[k].has("cais"):
			print("  sem cais: ", nome)
			continue
		_sentar(m, casa)
		eu.ouro = 9000
		var h0 := m.hora
		_certo(Comercio.embarcar(m, casa, k), "embarca para " + nome)
		while not m.passagem.is_empty() and m.hora - h0 < 24.0 * 40.0:
			_so_eu(m)
			m.encontro = {}
			eu.ouro = maxi(eu.ouro, 4000)
			m.passo(0.05)
			m.eventos.clear()
		var alugados := eu.navios.any(func(n: Dictionary) -> bool: return n.get("alugado", false))
		_certo(eu.em_pov == k and not eu.no_mar and not alugados, "chega a %s em %.1f dias, em terra e sem os navios alugados" % [nome, (m.hora - h0) / 24.0])
	# --- trabalhos: todos os tipos se aceitam e se descrevem
	var vistos := {}
	for s in 12:
		var mt := _mundo(30 + s)
		for i in mt.pov.size():
			for t in Trabalhos.lista(mt, i):
				if vistos.has(t["tipo"]):
					continue
				vistos[t["tipo"]] = true
				Trabalhos.aceitar(mt, t)
				_certo(Trabalhos.descrever(mt, mt.trabalho).length() > 20, "trabalho %s: %s" % [t["tipo"], Trabalhos.descrever(mt, mt.trabalho)])
				var e2 := mt.jogador()
				match String(t["tipo"]):
					"explorar":
						e2.x = t["x"]
						e2.y = t["y"]
						Trabalhos.hora(mt, e2)
					"caca", "resgate":
						Trabalhos.venceu(mt, mt.hoste(int(mt.trabalho["hoste"])))
					"abastecer":
						e2.carga[t["bem"]] = int(t["n"])
				_certo(Trabalhos.pronto(mt, int(t["para"] if t.has("para") else t["de"])), "e recebe-se: " + String(t["tipo"]))
				mt.trabalho = {}
	_certo(vistos.size() == 6, "os seis tipos de trabalho aparecem (%s)" % ", ".join(vistos.keys()))
	# --- cartas: chegam sozinhas, todas se leem, e cada resposta faz o que promete
	var tipos := {}
	for s in 40:
		var mc := _mundo(100 + s)
		mc.hora = 24.0 * (12 + s)
		for r in range(1, 8):
			mc.relacao[r] = [-40.0, -12.0, 2.0, 20.0][s % 4]
		if s % 4 == 3:
			Cidades.tomar(mc, mc.pov_de("Vale Fundo"))
		var c := Cartas._escrever(mc)
		if c.is_empty():
			continue
		tipos[c["tipo"]] = int(tipos.get(c["tipo"], 0)) + 1
		mc.cartas.append(c)
		if Cartas.texto(mc, c).contains("%") or Cartas.promete(mc, c).contains("%"):
			_certo(false, "carta mal escrita: " + Cartas.texto(mc, c))
		match s % 5:
			0, 1, 2:
				if Cartas.pode_aceitar(mc, c):
					Cartas.aceitar(mc, c)
				else:
					Cartas.recusar(mc, c)
			3:
				Cartas.queimar(mc, c)
			_:
				if Cartas.vitima(mc, c) > 0:
					Cartas.falsificar(mc, c)
				else:
					Cartas.recusar(mc, c)
		if not mc.cartas.is_empty():
			_certo(false, "a carta não saiu da mesa: " + String(c["tipo"]))
	_certo(tipos.size() >= 6, "cartas: %s" % str(tipos))
	var mp := _mundo(7)
	mp.promessas.append({"t": "convite", "r": 1, "i": casa, "ate": mp.dia() + 10})
	var rel0 := float(mp.relacao[1])
	Cartas.chegou(mp, casa)
	_certo(mp.promessas.is_empty() and float(mp.relacao[1]) > rel0, "ir à festa cumpre a palavra")
	# --- quem não promete também tem cartas ao fim de um mês
	var mq := _mundo(9)
	for d in 40:
		mq.hora += 24.0
		Cartas.dia(mq)
	_certo(not mq.cartas.is_empty() or not String(mq.gloria.get("ult_carta", "")).is_empty(), "em quarenta dias alguém escreve")
	# --- poderes: cada um muda a batalha, e gasta-se
	for id: String in Poderes.P:
		var ex := [[{"tipo": "lanceiros", "x": 800, "y": 520}, {"tipo": "arqueiros", "x": 800, "y": 640}], [{"tipo": "general", "x": 800, "y": 200}, {"tipo": "lanceiros", "x": 800, "y": 330}]]
		var b := Batalha.criar({"id": "teste", "nome": "teste", "tamanho": Vector2(1800, 950), "lados": Cenarios.LADOS, "ia": {"postura": "atacar"}, "terreno": {}, "exercitos": ex}, {"sem_ia": true, "semente": 2})
		b.comecar()
		for _k in 30:
			b.passo(1.0 / 60.0)
		for u in b.vivas:
			if u.lado == 0:
				u.homens = roundi(u.homens * 0.6)
				u.moral = 40.0
		var p := {"id": id, "forte": true, "vezes": 1}
		if id == "ursel":
			b.unidades[3].em_combate = true   # o urro só assusta quem já está a lutar
		var antes := _estado(b)
		var usou := Poderes.usar(b, p)
		b.passo(1.0 / 60.0)
		_certo(usou and int(p["vezes"]) == 0 and _estado(b) != antes and not Poderes.usar(b, p), "poder de %s: %s" % [id, Poderes.P[id]["nome"]])
		for _k in 60 * 30:
			b.passo(1.0 / 60.0)
			b.eventos.clear()
		var limpo := true
		for u in b.unidades:
			limpo = limpo and is_equal_approx(u.mult_golpe, 1.0) and is_equal_approx(u.mult_guarda, 1.0) if "mult_golpe" in u and "mult_guarda" in u else limpo
		_certo(limpo and b.reforcos.is_empty(), "e passa ao fim do tempo")
		b.libertar()
	# --- os primeiros passos, do princípio ao fim da primeira paga, com a batalha jogada pelo computador
	var ganhas := 0
	for s in 8:
		var mg := Mundo.criar(300 + s)
		var eg := mg.jogador()
		Guia.atual(mg)
		eg.x += 400.0
		_certo(Guia.P[Guia.atual(mg)]["id"] == "chegar", "guia: depois de andar, entrar na aldeia") if s == 0 else null
		mg.gloria["entrou"] = true
		var vf := mg.pov_de("Vale Fundo")
		_sentar(mg, vf)
		var tipo0: String = Comercio.tropas_de(mg, vf)[0]
		Comercio.alistar(mg, vf, tipo0, 20)
		var ofertas := Comercio.trabalhos(mg, vf)
		Trabalhos.aceitar(mg, ofertas[0])
		if s == 0:
			_certo(eg.homens() >= 31 and eg.ouro >= 0, "guia: há ouro para vinte %s, e sobram %d" % [tipo0, eg.ouro])
			_certo(Guia.P[Guia.atual(mg)]["id"] == "vencer" and Guia.onde(mg, Guia.atual(mg)) != Vector2.INF, "guia: a seta aponta o bando")
		var bando := mg.hoste(int(mg.trabalho["hoste"]))
		mg.encontro = {"a": eg.id, "b": bando.id, "quem": 0, "mar": false}
		var bt := Batalha.criar(Cenarios.de_encontro(mg, eg, bando, 0, 50 + s), {"dificuldade": 1, "semente": s, "ia_jogador": "atacar"})
		bt.comecar()
		while not bt.acabou and bt.tempo < 600.0:
			bt.passo(1.0 / 60.0)
			bt.eventos.clear()
		ganhas += 1 if bt.vencedor == 0 else 0
		if s == 0:
			print("  primeira batalha: %d contra %d, %d s, perdas %d/%d" % [bt.homens_inicio[0], bt.homens_inicio[1], bt.tempo, bt.perdas[0], bt.perdas[1]])
			mg.vencidas += 1
			Trabalhos.venceu(mg, bando)
			_certo(Guia.P[Guia.atual(mg)]["id"] == "receber" and Trabalhos.pronto(mg, vf), "guia: volta-se à aldeia para receber")
		bt.libertar()
	_certo(ganhas >= 7, "a primeira batalha ganha-se quase sempre (%d em 8)" % ganhas)
	# --- fronteiras
	_certo(Fronteiras.dono_em(m, m.porta(casa).x, m.porta(casa).y) == int(m.pov[casa]["lado"]), "Vale Fundo fica dentro das suas fronteiras")
	for i in m.pov.size():
		if Fronteiras.povoacao_em(m.porta(i).x, m.porta(i).y) != i:
			_certo(false, "a porta de %s fica na terra de outro" % m.pov[i]["nome"])
	Cidades.tomar(m, casa)
	_certo(Fronteiras.dono_em(m, m.porta(casa).x, m.porta(casa).y) == 0, "e mudam de dono com ela")
	# --- crónica, guardar e carregar a meio de tudo
	_certo(not m.cronica.is_empty() and m.cronica.all(func(pg: Dictionary) -> bool: return not Cronica.texto(m, pg).contains("%")), "a crónica tem %d páginas bem escritas" % m.cronica.size())
	_sentar(m, casa)
	eu.ouro = 9000
	Comercio.embarcar(m, casa, m.pov_de("Ilha Verde"))
	m.cartas.append({"tipo": "amizade", "r": 2, "o": 100, "dia": m.dia()})
	var d := m.para_dic()
	var m2 := Mundo.de_dic(bytes_to_var(var_to_bytes(d)))
	_certo(m2 != null and var_to_str(m2.para_dic()) == var_to_str(d) and not m2.passagem.is_empty(), "guardar e carregar no meio de uma viagem")
	var d6 := d.duplicate(true)
	d6["versao"] = 6
	for k6: String in ["cartas", "promessas", "cronica", "passagem"]:
		d6.erase(k6)
	var m6 := Mundo.de_dic(d6)
	_certo(m6 != null and m6.cartas.is_empty(), "as campanhas da 0.7 ainda abrem")
	var d7 := d.duplicate(true)
	d7["versao"] = 7
	for k7: String in ["beira", "cena", "rival"]:
		d7.erase(k7)
	var m7 := Mundo.de_dic(d7)
	_certo(m7 != null and not m7.rival.is_empty(), "as campanhas da 0.8 ainda abrem, e o rival aparece-lhes")
	_encontros()
	_rival()
	_noites()
	_dragao()
	quit()


func _estado(b: Batalha) -> String:
	var s := ""
	for u in b.vivas:
		s += "%d %.2f %.2f %.2f %.2f %.2f %d;" % [u.homens, u.moral, u.mult_golpe, u.mult_guarda, u.mult_tiro, u.firme_ate, u.flechas]
	return s


func _limpo(sem: int) -> Mundo:
	var m := Mundo.criar(sem, 1)
	var eu := m.jogador()
	eu.unidades = []
	for t: Array in [["general", 11], ["lanceiros", 60], ["arqueiros", 40]]:
		eu.unidades.append({"tipo": t[0], "nome": t[0], "homens": t[1], "max": t[1]})
	eu.ouro = 5000
	return m


## Todas as cenas da estrada, com todas as respostas: nenhuma prende o jogador nem parte nada.
func _encontros() -> void:
	var lutas := 0
	var n := 0
	for id: String in Estrada.C:
		for sem in 3:
			var k := 0
			while true:
				var m := _limpo(100 + sem)
				if id.begins_with("vida_"):
					Vidas.comecar(m, {"nome": "Rui", "cara": 0, "serviu": 1 + sem})
				m.cena = {"id": id, "p": "ini", "x": 0.0, "y": 0.0}
				var q := Estrada.cena(m)
				if k >= (q["op"] as Array).size():
					break
				if bool(q["op"][k]["pode"]):
					(q["op"][k]["faz"] as Callable).call()
					n += 1
					var volta := 0
					while not m.cena.is_empty() and volta < 40:
						volta += 1
						var q2 := Estrada.cena(m)
						(q2["op"][m.rng.randi() % q2["op"].size()]["faz"] as Callable).call()
					if not m.cena.is_empty():
						_certo(false, "a cena %s não acaba na resposta %d" % [id, k])
					if not m.encontro.is_empty():
						lutas += 1
						var eles := m.hoste(int(m.encontro["b"]))
						if eles == null or eles.homens() < 5:
							_certo(false, "a luta de %s não tem ninguém" % id)
						m.resolver_sem_batalha()
				k += 1
	_certo(n > 100, "%d respostas a gente da estrada, %d deram luta" % [n, lutas])
	# aparecem quando se anda
	var ma := _limpo(7)
	ma.vencidas = 1
	ma.gloria["sem_guia"] = true
	ma.gloria["prox_beira"] = 0.0
	var eu := ma.jogador()
	eu.em_pov = -1
	var alvo := ma.porta(ma.pov_de("Vau de Pedra")) if ma.pov_de("Vau de Pedra") >= 0 else ma.porta(5)
	ma.mandar(eu, alvo)
	var vistas := 0
	for _k in 6000:
		if not ma.encontro.is_empty():
			ma.deixar_ir()
		if not ma.cena.is_empty():
			vistas += 1
			ma.cena = {}
		if not eu.a_andar:
			ma.mandar(eu, ma.porta(ma.rng.randi() % ma.pov.size()))
		ma.passo(0.05)
	_certo(vistas >= 3, "em %d dias a andar, %d encontros" % [6000 * 0.05 / 24.0, vistas])


func _rival() -> void:
	for fim in 2:
		var m := _limpo(55)
		m.vencidas = 3
		m.gloria["sem_guia"] = true
		m.hora = 24.0 * 12.0
		m.jogador().em_pov = -1
		var eu := m.jogador()
		var ps := m.porta(m.pov_de("Vale Fundo"))
		eu.x = ps.x
		eu.y = ps.y + 200.0
		Rival.dia(m)
		var ola: bool = m.cena.get("id", "") == "rival_ola"
		m.cena = {}
		for v in 3:
			m.rival["prox"] = 0.0
			Rival.dia(m)
			var h := m.hoste(int(m.rival["hoste"]))
			if h == null:
				_certo(false, "o rival não apareceu à %dª" % (v + 1))
				return
			m.encontro = {"a": eu.id, "b": h.id, "quem": 1, "mar": false}
			for u in h.unidades:
				u["homens"] = 0
			m.depois_da_batalha(0)
			if v < 2:
				if m.cena.get("id", "") != "rival_perdeu":
					_certo(false, "o rival não fala depois de perder")
				(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
		_certo(ola and int(m.rival["cic"]) == 2 and m.cena["id"] == "rival_perdeu", "o rival apresenta-se, perde três vezes e tem duas cicatrizes")
		(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
		var voltas := 0
		while m.cena.get("p", "") == "duelo":
			voltas += 1
			var certo := int(m.cena["vai"])
			Estrada.responder(m, certo if fim == 0 else (certo + 1) % 3)
		if fim == 0:
			_certo(m.cena["id"] == "rival_fim", "ganha-se o duelo em %d golpes" % voltas)
			(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
			_certo(m.rival["fase"] == "amigo", "e ele junta-se à companhia")
		else:
			_certo(m.rival["fase"] != "morto" and m.cena["p"] == "fim", "perde-se o duelo e ele volta mais tarde")


func _noites() -> void:
	var m := _limpo(9)
	m.jogador().em_pov = -1
	m.hora = 24.0 * 2.0 + 12.0
	_certo(not Acampamento.pode(m), "de dia não se acampa")
	var vistas := {}
	for n in 14:
		m.encontro = {}
		m.cena = {}
		m.hora = 24.0 * (3.0 + n) + 21.0
		m.jogador().em_pov = -1
		if not Acampamento.pode(m):
			continue
		Acampamento.montar(m)
		vistas[int(m.cena["k"])] = true
		var voltas := 0
		while not m.cena.is_empty() and m.cena.get("id", "") == "acampar" and voltas < 5:
			voltas += 1
			var q := Estrada.cena(m)
			(q["op"][n % q["op"].size()]["faz"] as Callable).call()
		if m.encontro.is_empty() and m.cena.is_empty() and absf(m.hora_do_dia() - 5.7) > 0.3:
			_certo(false, "a noite não acaba de manhã: %.1f" % m.hora_do_dia())
	_certo(vistas.size() >= 9, "%d noites diferentes à fogueira" % vistas.size())


func _dragao() -> void:
	var m := _limpo(3)
	_certo(not Dragao.pronto(m), "o dragão não quer saber de quem começa")
	m.vencidas = 15
	m.hora = 24.0 * 61.0
	m.visitas["Ossos de Vharn"] = 1.0
	Cidades.tomar(m, 3)
	Cidades.tomar(m, 4)
	_certo(Dragao.pronto(m), "mas repara em quem já é alguém")
	var eu := m.jogador()
	eu.x = Dragao.COVIL.x
	eu.y = Dragao.COVIL.y + 100.0
	eu.em_pov = -1
	Estrada.hora(m, eu)
	(Estrada.cena(m)["op"][0]["faz"] as Callable).call()
	_certo(m.dragao["fase"] == "sinais", "e acorda quando lhe sopram no corno")
	# o estandarte
	var im := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	im.set_pixel(0, 0, Color("2f6db3"))
	im.set_pixel(1, 0, Color("bcc5cf"))
	Brasao.vestir(im, {"div": "pleno", "c1": 2, "c2": 3, "c3": 4, "fig": ""})
	_certo(im.get_pixel(0, 0).r > 0.6 and im.get_pixel(1, 0).is_equal_approx(Color("bcc5cf")), "a túnica muda de cor e o aço não")
