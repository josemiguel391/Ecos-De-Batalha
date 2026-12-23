extends SceneTree
## As relações entre os reinos: razões, guerras com motivo, tratados, pazes e o que o jogador pode fazer.
## godot --headless --path . -s res://scripts/testes/relacoes_teste.gd

var _bem := 0
var _mal := 0


func _certo(c: bool, nome: String) -> void:
	if c:
		_bem += 1
	else:
		_mal += 1
		print("FALHOU: ", nome)


func _init() -> void:
	var m := Mundo.criar(41)
	_certo(m.entre.size() == 21, "há 21 pares")
	_certo(Relacoes.em_guerra(m, 1, 6) and Relacoes.em_guerra(m, 5, 4), "as duas guerras do princípio")
	_certo(Relacoes.opiniao(m, 3, 6) == Relacoes.opiniao(m, 6, 3), "a opinião é a mesma dos dois lados")
	_certo(Relacoes.opiniao(m, 1, 6) < 0.0 and Relacoes.opiniao(m, 3, 7) > 0.0, "uns odeiam-se, outros não")
	# guerra com aliados
	Relacoes.par(m, 2, 7)["trat"] = "alianca"
	var antes := m.guerras.size()
	var entrou := 0
	for k in 12:
		var x := Mundo.criar(50 + k)
		Relacoes.par(x, 2, 7)["trat"] = "alianca"
		Relacoes.guerra(x, 3, 7, "rota")
		_certo(x.em_guerra(3, 7), "a guerra conta para as hostes")
		entrou += 1 if x.em_guerra(2, 3) else 0
	_certo(entrou >= 5 and entrou <= 12, "os aliados costumam vir (%d em 12)" % entrou)
	Relacoes.guerra(m, 1, 6, "fronteira")
	_certo(m.guerras.size() == antes, "não se declara a mesma guerra duas vezes")
	# paz tua
	m.jogador().ouro = 5000
	_certo(Relacoes.falta_paz(m, 1, 6) != "", "sem confiança não há mesa")
	m.relacao[1] = 20.0
	m.relacao[6] = 20.0
	var op := Relacoes.opiniao(m, 1, 6)
	_certo(Relacoes.mediar(m, 1, 6), "mediar")
	_certo(not m.em_guerra(1, 6) and Relacoes.par(m, 1, 6)["trat"] == "tregua" and Relacoes.opiniao(m, 1, 6) > op, "trégua e melhor opinião")
	_certo(m.jogador().ouro < 5000 and m.relacao[1] > 20.0, "custa ouro e dá amizade")
	var o1 := Relacoes.opiniao(m, 1, 2)
	Relacoes.festa(m, 1, 2)
	_certo(Relacoes.opiniao(m, 1, 2) > o1, "a festa aproxima")
	# guardar e abrir
	var n := Mundo.de_dic(bytes_to_var(var_to_bytes(m.para_dic())))
	_certo(n != null and is_equal_approx(Relacoes.opiniao(n, 1, 6), Relacoes.opiniao(m, 1, 6)) and Relacoes.par(n, 1, 6)["trat"] == "tregua", "guarda-se tudo")
	var d := m.para_dic()
	d["versao"] = 9
	d.erase("entre")
	var v := Mundo.de_dic(d)
	_certo(v != null and v.entre.size() == 21, "campanhas da 0.10 abrem na mesma")
	# sessenta dias de mundo: nem paz eterna nem todos contra todos
	for sem: int in [3, 8, 21]:
		var w := Mundo.criar(sem)
		var soma := 0
		var maxi_g := 0
		var mini_g := 99
		var ev := 0
		var decl := 0
		var tratados := 0
		for k in 240:
			w.eventos.clear()
			w.hora += 6.0
			Relacoes.passo(w)
			soma += w.guerras.size()
			maxi_g = maxi(maxi_g, w.guerras.size())
			mini_g = mini(mini_g, w.guerras.size())
			ev += w.eventos.size()
			for e: Dictionary in w.eventos:
				decl += 1 if String(e["texto"]).contains("declarou") or String(e["texto"]).contains("declared") else 0
			for g in w.guerras:
				@warning_ignore("integer_division")
				if (Relacoes.par(w, g / 16, g % 16)["guerra"] as Dictionary).is_empty():
					_certo(false, "guerra sem ficha")
		for p: String in w.entre:
			tratados += 1 if w.entre[p]["trat"] in ["comercio", "alianca"] else 0
		print("mundo %d: guerras em média %.1f (de %d a %d), %d declarações, %d tratados, %.1f notícias por dia" % [sem, soma / 240.0, mini_g, maxi_g, decl, tratados, ev / 60.0])
		_certo(soma / 240.0 > 1.0 and maxi_g <= 7, "há guerras, mas não todas ao mesmo tempo")
		_certo(decl >= 2, "começam guerras novas")
		_certo(ev / 60.0 < 1.6, "não enche o ecrã de notícias")
	print("relações: %d certo, %d erros" % [_bem, _mal])
	quit(1 if _mal > 0 else 0)
