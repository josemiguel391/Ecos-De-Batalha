extends SceneTree
## Uma companhia que se governa sozinha durante uns dias, para medir o ouro. Não é um teste: é uma régua.
##     DIAS=30 VIDA=livre godot --headless --path . -s res://scripts/testes/equilibrio.gd

var _tem := {}


func _init() -> void:
	var dias := int(OS.get_environment("DIAS")) if OS.has_environment("DIAS") else 25
	var vida := OS.get_environment("VIDA")
	for mt: Dictionary in (load("res://scripts/regras/trabalhos.gd") as Script).get_script_method_list():
		_tem[mt["name"]] = true
	var soma := {}
	var falidos := 0
	var n := 8
	for s in n:
		var r := _joga(100 + s * 7, dias, vida)
		falidos += 1 if r["fal"] > 0 else 0
		print("semente %d | %s | batalhas %d perdidas %d trabalhos %d biscates %d dias sem ouro %d" % [s, " ".join(r["txt"]), r["bat"], r["perd"], r["trab"], r["bis"], r["fal"]])
		for d: int in r["ouro"]:
			soma[d] = int(soma.get(d, 0)) + int(r["ouro"][d])
	var l := []
	for d2: int in soma:
		l.append("d%d %d" % [d2, soma[d2] / n])
	print("MÉDIA ouro: ", "  ".join(l), "  | companhias que ficaram sem ouro: %d de %d" % [falidos, n])
	quit()


func _joga(sem: int, dias: int, vida: String) -> Dictionary:
	var T := load("res://scripts/regras/trabalhos.gd") as Script
	var m := Mundo.criar(sem)
	if vida == "mercenario":
		Vidas.comecar(m, {"nome": "Rui", "cara": 0, "serviu": 1 + sem % 3})
		m.gloria.erase("conto")
	m.gloria["sem_guia"] = true
	var eu := m.jogador()
	var casa := m.pov_de("Vale Fundo")
	var r := {"ouro": {}, "txt": [], "bat": 0, "perd": 0, "trab": 0, "bis": 0, "fal": 0}
	var dia := 0
	var meta := casa
	var voltas := 0
	while m.dia() <= dias and voltas < 30000:
		voltas += 1
		m.cena = {}
		m.eventos.clear()
		if m.dia() != dia:
			dia = m.dia()
			if dia in [1, 2, 3, 4, 5, 7, 10, 15, 20, 25, 30, 40, 50, 60]:
				r["ouro"][dia] = eu.ouro
				r["txt"].append("d%d:%d(%d)" % [dia, eu.ouro, eu.homens()])
			if eu.ouro <= 0:
				r["fal"] += 1
		if not m.encontro.is_empty():
			var ale := m.hoste(int(m.encontro["b"])) if int(m.encontro["a"]) == eu.id else m.hoste(int(m.encontro["a"]))
			r["bat"] += 1
			if ale == null or not m.resolver_sem_batalha():
				r["perd"] += 1
			m.encontro = {}
			eu = m.jogador()
			if eu == null:
				break
			continue
		if eu.em_pov >= 0:
			var i := eu.em_pov
			var antes := m.trabalho
			m.acertar_trabalho(i)
			if not antes.is_empty() and m.trabalho.is_empty():
				r["trab"] += 1
				if OS.has_environment("LENTO"):      # quem joga devagar: meio dia parado depois de cada trabalho
					m.passo(12.0)
					continue
			if _tem.has("noticias"):
				T.call("noticias", m, i)
			var gasto := maxi(1, Comercio.soldos(eu, m))
			while eu.homens() < 32 + m.dia() * 6 and eu.ouro > gasto * 5 + 80 and int(m.pov[i]["mocos"]) > 0:
				var h0 := eu.homens()
				Comercio.alistar(m, i, "levas" if eu.homens() < 32 else ("lanceiros" if eu.homens() < 80 else "pesada"), 5)
				if eu.homens() == h0:
					break
				gasto = maxi(1, Comercio.soldos(eu, m))
			if m.trabalho.is_empty():
				var bom := {}
				for t: Dictionary in Comercio.trabalhos(m, i):
					if t["tipo"] == "caca":
						var hh := m.hoste(int(t.get("hoste", -1)))
						if hh != null and hh.forca() > eu.forca() * 0.95:
							continue
					elif t["tipo"] in ["abastecer", "resgate"]:
						continue
					if bom.is_empty() or int(t["ouro"]) > int(bom["ouro"]):
						bom = t
				if not bom.is_empty():
					m.aceitar(bom)
				elif _tem.has("pode_biscate") and T.call("pode_biscate", m, i):
					T.call("fazer_biscate", m, i)
					r["bis"] += 1
					continue
			if m.trabalho.is_empty():
				# a povoação amiga mais perto que não seja esta
				var dm := INF
				for j in m.pov.size():
					var d := m.porta(j).distance_to(m.porta(i))
					if j != i and d < dm * m.rng.randf_range(0.6, 1.0) and not m.em_guerra(0, int(m.pov[j]["lado"])) and int(m.pov[j]["lado"]) != Mundo.PIRATAS and TerrenoMundo.massa(m.porta(j).x, m.porta(j).y) == TerrenoMundo.massa(eu.x, eu.y):
						dm = d
						meta = j
				m.mandar_para_povoacao(eu, meta)
				m.passo(0.3)
				continue
		if (eu.caminho.is_empty() and eu.destino_pov < 0) or voltas % 40 == 0:
			var alvo := Trabalhos.onde(m, m.trabalho) if not m.trabalho.is_empty() else Vector2.INF
			var caca := m.hoste(int(m.trabalho.get("hoste", -1))) if m.trabalho.get("tipo", "") == "caca" else null
			if caca != null and caca.a_vista and not m.trabalho.get("feito", false):
				m.mandar_perseguir(eu, caca)
			elif alvo != Vector2.INF:
				var foi := false
				for j2 in m.pov.size():
					if m.porta(j2).distance_to(alvo) < 20.0:
						m.mandar_para_povoacao(eu, j2)
						foi = true
				if not foi:
					m.mandar(eu, alvo)
			else:
				m.mandar_para_povoacao(eu, meta if eu.em_pov != meta else casa)
		m.passo(0.1)
	if _tem.has("biscate"):
		var cc := {}
		for dd: Dictionary in load("res://scripts/regras/contas.gd").call("dias", m):
			for q: String in dd["c"]:
				cc[q] = int(cc.get(q, 0)) + int(dd["c"][q])
		print("   últimos 9 dias: ", cc)
	return r
