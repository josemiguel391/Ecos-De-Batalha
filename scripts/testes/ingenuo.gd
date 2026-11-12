extends SceneTree
## O que acontece a um jogador que faz o mais simples: escolhe tudo e manda atacar o inimigo mais próximo.
## Serve para afinar a dificuldade mais baixa: um principiante não deve ser varrido num minuto.
##
##   godot --headless --path . -s res://scripts/testes/ingenuo.gd

const DT := 1.0 / 60.0


func _init() -> void:
	for cen: Dictionary in Cenarios.LISTA:
		for d in 3:
			var linhas := []
			for s in 2:
				var b := Batalha.criar(cen, {"dificuldade": d, "semente": (s + 1) * 1237})
				b.comecar()
				var prox := 0.0
				while not b.acabou and b.tempo < 1200.0:
					if b.tempo >= prox:
						prox = b.tempo + 4.0
						_mandar(b)
					b.passo(DT)
					b.eventos.clear()
				linhas.append("%s aos %ds (perdas %d%% / %d%%)" % ["ganha" if b.vencedor == 0 else "perde", roundi(b.t_fim),
					roundi(100.0 * b.perdas[0] / b.homens_inicio[0]), roundi(100.0 * b.perdas[1] / b.homens_inicio[1])])
				b.libertar()
			print("%s, %s: %s" % [cen["nome"], Cenarios.DIFICULDADES[d]["nome"], " · ".join(linhas)])
	quit()


## De 4 em 4 segundos: quem não tem que fazer ataca o inimigo de pé mais próximo. Os arqueiros ficam onde estão.
func _mandar(b: Batalha) -> void:
	for u in b.unidades:
		if u.lado != 0 or u.atira or not b.pode_receber_ordens(u) or u.ordem != null or u.em_combate:
			continue
		var melhor: Unidade = null
		for e in b.unidades:
			if e.lado == 1 and e.estado == Unidade.OK and (melhor == null or Batalha.dist(u, e) < Batalha.dist(u, melhor)):
				melhor = e
		if melhor != null:
			b.mandar_atacar(u, melhor.id)
