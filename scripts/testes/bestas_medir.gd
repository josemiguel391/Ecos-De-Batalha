extends SceneTree
## Régua: quantos homens é preciso para matar cada besta no covil. Não é um teste.
func _init() -> void:
	var m := Mundo.criar(5)
	var eu := m.jogador()
	for b: String in Trofeus.T:
		var l := []
		for g: Array in [[0, 0, ["lanceiros"]], [0, 0, ["lanceiros", "arqueiros"]], [0, 0, ["levas", "lanceiros", "arqueiros"]]]:
			var v := 0
			var p := 0
			for s in 6:
				eu.unidades = [{"tipo": "general", "nome": "Tu", "homens": 11, "max": 11}]
				for tt: String in g[2]:
					eu.unidades.append({"tipo": tt, "nome": tt, "homens": 70, "max": 90})
				var sp := Colossos.spec(b)
				sp["homens"] = roundi(Colossos.VIDA[b] * 1.0)
				sp["cacado"] = Covis.CACADO.get(b, 5.0)
				sp["max"] = sp["homens"]
				var h := m.nova_hoste(9, "x", eu.x + 30.0, eu.y, [["levas", 0, 1]])
				h.unidades = [sp]
				h.classe = "covil"
				m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
				var bt := Batalha.criar(Cenarios.de_encontro(m, eu, h, 0, s), {"dificuldade": 1, "semente": s})
				bt.ia[0] = IA.new(bt, 0, "atacar", 1)
				bt.comecar()
				while not bt.acabou and bt.tempo < 420.0:
					bt.passo(1.0 / 30.0)
					bt.eventos.clear()
				v += 1 if bt.vencedor == 0 else 0
				p += int(bt.perdas[0])
				bt.libertar()
				m.hostes.erase(h)
			l.append("%dh: %d/6, perdas %d" % [eu.homens(), v, p / 6])
		print(b, " | ", " | ".join(l))
	quit()
