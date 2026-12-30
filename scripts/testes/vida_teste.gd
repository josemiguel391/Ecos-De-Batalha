extends SceneTree
## Ensaio da vida na cidade, das árvores do saber, dos heróis, das eleições e dos desastres.
##     godot --headless --path . -s res://scripts/testes/vida_teste.gd


func _certo(sim: bool, o_que: String) -> void:
	if sim:
		print("  certo: " + o_que)
	else:
		push_error("SCRIPT ERROR: falhou: " + o_que)


## Um governador razoável: põe a Fogueira conforme o frio, constrói o que falta e cumpre o que promete.
func _governar(m: Mundo, i: int) -> void:
	var v: Dictionary = m.pov[i]["vida"]
	if v["caso"] != "":
		Vida.escolher(m, i, 0)
	v["fogo"] = 1
	for f in [1, 2, 3]:
		v["fogo"] = f
		if Vida.graus(m, i, 1) > 2.0:
			break
	if float(v["zanga"]) > 70.0:
		Vida.prometer(m, i)
	for id: String in ["sopa", "sinos", "aprendizes", "procissao"]:
		if Vida.pode_lei(m, id):
			Vida.assinar(m, id)
			break
	if (v["obra"] as Dictionary).is_empty():
		var quer := "serracao" if Vida.entra(m, i)["lenha"] < Vida.gasto_lenha(m, i, mini(3, int(v["fogo"]) + 1)) else ("cacadores" if Vida.entra(m, i)["comida"] < Vida.gasto_comida(m, i) * 1.15 else ("casas" if Vida.tetos(m, i) < int(v["gente"]) else ("cura" if float(v["doentes"]) > 20 else "armazem")))
		var ls: Array = v["lotes"]
		for k in ls.size():
			if (ls[k]["t"] == quer and int(ls[k]["n"]) < 3) or ls[k]["t"] == "":
				if Vida.erguer(m, i, k, quer):
					break
	Vida.distribuir(m, i)


func _init() -> void:
	for cid: String in ["Porto Mirtos", "Skjoldheim", "Nefaris", "Torre de Aldermar"]:
		for ativo: bool in [true, false]:
			var m := Mundo.criar(11)
			var eu := m.jogador()
			eu.ouro = 2500
			m.hostes = m.hostes.filter(func(h: Hoste) -> bool: return h.lado == 0)
			var i := m.pov_de(cid)
			Cidades.tomar(m, i)
			var v: Dictionary = m.pov[i]["vida"]
			var g0 := int(v["gente"])
			var linha := ""
			var frio := 99.0
			for d in 48:
				m.hora += 24.0
				Desastres.hora(m)
				if ativo:
					_governar(m, i)
				Vida.dia(m)
				if not Vida.tem(m, i):
					linha += " perdida no dia %d" % (d + 1)
					break
				v = m.pov[i]["vida"]
				frio = minf(frio, Vida.temperatura(m, m.pov[i]["x"], m.pov[i]["y"]))
				if d % 12 == 11:
					linha += " | %s: gente %d doentes %d comida %d lenha %d esp %d zanga %d fogo %d" % [Vida.ESTACOES[d / 12], v["gente"], v["doentes"], v["comida"], v["lenha"], v["esperanca"], v["zanga"], v["fogo"]]
			print("%s (%s) %d pessoas, frio pior %d°%s" % [cid, "governada" if ativo else "ao abandono", g0, frio, linha])
	var m2 := Mundo.criar(3)
	var eu2 := m2.jogador()
	eu2.ouro = 6000
	_certo(m2.herois.size() == 10, "dez companheiros")
	Saber.estudar(m2, "ferraria")
	Saber.estudar(m2, "contos")
	Saber.estudar(m2, "juramento")
	for _d in 12:
		Saber.dia(m2)
	_certo("ferraria" in m2.sabidos and Saber.ef(m2, "golpe") > 0.05, "aprende-se: golpe +%d%%" % roundi(Saber.ef(m2, "golpe") * 100.0))
	for id: String in Saber.NOS:
		for r: String in Saber.NOS[id]["pede"]:
			if not Saber.NOS.has(r) or int(Saber.NOS[r]["c"]) >= int(Saber.NOS[id]["c"]):
				push_error("SCRIPT ERROR: %s pede %s" % [id, r])
	for b in 5:
		for _k in 6:
			m2.relacao[7] = 20.0             # o azar dos boatos não conta para esta conta
			Politica.comprar(m2, b)
	print("  votos: tu %d%%, casas %s, gasto %d" % [Politica.votos(m2, 9) * 100, [0, 1, 2].map(func(q: int) -> int: return roundi(Politica.votos(m2, q) * 100)), 6000 - eu2.ouro])
	m2.hora += 24.0 * 31
	Politica.dia(m2)
	_certo(Politica.e_doge(m2), "com votos comprados chega-se a doge")
	Politica.decreto(m2, "frota")
	_certo(eu2.navios.size() == 1, "o doge manda armar uma galé")
	Politica.pedir_carta(m2, 4)
	_certo(Politica.corso_contra(m2, 4), "carta de corso contra o Rio Dourado")
	# o vulcão só mexe na terra queimada
	m2.vulcao["prox"] = 0.0
	Desastres.hora(m2)
	m2.hora += 20.0
	var ko := m2.pov[m2.pov_de("Korvath")]
	_certo(Desastres.erupcao(m2) > 0.4 and m2.tempo_em(ko["x"], ko["y"]) == "cinza" and float(ko["tam"]) < 100.0, "o Monte Brasa rebenta e cobre Korvath de cinza")
	_certo(float(m2.pov[0]["tam"]) >= 100.0, "Aldermar nem dá por isso")
	var antes := m2.pov.reduce(func(s: float, p: Dictionary) -> float: return s + float(p["tam"]), 0.0) as float
	m2.sismo["prox"] = 0.0
	Desastres.hora(m2)
	_certo((m2.pov.reduce(func(s: float, p: Dictionary) -> float: return s + float(p["tam"]), 0.0) as float) < antes, "terramoto: " + String(m2.eventos[m2.eventos.size() - 1]["texto"]))
	var d := m2.para_dic()
	var m3 := Mundo.de_dic(bytes_to_var(var_to_bytes(d)))
	_certo(m3 != null and var_to_str(m3.para_dic()["herois"]) == var_to_str(d["herois"]) and var_to_str(m3.para_dic()["pov"]) == var_to_str(d["pov"]), "guardar e carregar")
	quit()
