class_name Estrada
extends RefCounted
## O que acontece a meio do caminho: gente à beira da estrada, duelos, partidas, e quem anda à tua procura.
##
## Em m.beira estão as cenas espalhadas pelo mapa ({id, x, y, ate}); quando a companhia se chega, uma delas passa
## para m.cena e o tempo para até o jogador decidir. cena() devolve quem fala, o que diz e as respostas.

## [cara em imagens/rua.png, nome, o que se vê de longe, tropas que se veem no mapa, peso]
const C := {
	"duelo": {"cara": 15, "nome": "Dom Reinaldo do Vau", "longe": "Um cavaleiro sozinho, parado no meio do caminho.", "boneco": ["pesada", 3]},
	"ponte": {"cara": 4, "nome": "Gaspar, dono da ponte", "longe": "Uma ponte com um homem sentado em cima.", "boneco": ["levas", 6]},
	"circo": {"cara": 14, "nome": "Fagulha, do Grande Circo Fagulha", "longe": "Um carro pintado, parado numa encruzilhada.", "boneco": ["corsarios", 7]},
	"carroca": {"cara": 3, "nome": "Mestre Hilário, mercador", "longe": "Uma carroça com uma roda no ar.", "boneco": ["levas", 3]},
	"corda": {"cara": 13, "nome": "O homem da corda", "longe": "Três homens, uma árvore e uma corda.", "boneco": ["levas", 9]},
	"dados": {"cara": 6, "nome": "Bernardo Mão-Leve", "longe": "Um rapaz sentado numa pedra a deitar dados.", "boneco": ["arqueiros", 6]},
	"ferido": {"cara": 13, "nome": "Um homem no chão", "longe": "Um homem caído à beira do caminho.", "boneco": ["levas", 2]},
	"boda": {"cara": 5, "nome": "Dona Eufémia, mãe da noiva", "longe": "Música, fumo de porco assado e gente a dançar.", "boneco": ["levas", 6]},
	"cao": {"cara": -1, "nome": "Um cão", "longe": "Um cão sentado no caminho, a olhar para vocês.", "boneco": ["cao", 0]},
	"desertores": {"cara": 2, "nome": "Um sargento sem bandeira", "longe": "Homens armados à volta de uma fogueira apagada.", "boneco": ["lanceiros", 1]},
	"espada": {"cara": 8, "nome": "Um velho com uma pedra", "longe": "Uma pedra com uma espada espetada.", "boneco": ["levas", 6]},
	"ovelhas": {"cara": 6, "nome": "Um pastor a chorar", "longe": "Um pastor sem ovelhas.", "boneco": ["levas", 6]},
	"ossos": {"cara": 7, "nome": "Mestre Osório, relíquias e parecidos", "longe": "Uma banca no meio de nada.", "boneco": ["levas", 4]},
	"vida_viuva": {"cara": 5, "nome": "A mãe do Anselmo", "longe": "Uma mulher parada no caminho, a olhar para a cara de quem passa.", "boneco": ["levas", 6], "vida": "mercenario"},
	"vida_recruta": {"cara": 15, "nome": "Um recrutador", "longe": "Uma mesa no meio da estrada e uma fila de ninguém.", "boneco": ["lanceiros", 1], "vida": "mercenario"},
	"vida_velho": {"cara": 2, "nome": "Um soldado do outro lado", "longe": "Um homem sozinho ao pé de um lume, com uma túnica que conheces.", "boneco": ["pesada", 1], "vida": "mercenario"},
	"vida_campo": {"cara": 13, "nome": "Um campo cheio de lanças tortas", "longe": "Um campo cheio de lanças tortas. Conheces este sítio.", "boneco": ["levas", 6], "vida": "mercenario"},
	"lanterna": {"cara": -1, "nome": "Uma lanterna", "longe": "Uma lanterna a andar sozinha entre as árvores.", "boneco": ["levas", 6], "bioma": 5, "lugar": "penumbra"},
	"porta": {"cara": -1, "nome": "Uma porta num cogumelo", "longe": "Um cogumelo com uma porta e uma chaminé a deitar fumo.", "boneco": ["levas", 6], "bioma": 4, "lugar": "cogumelos"},
	"concha": {"cara": -1, "nome": "Uma concha", "longe": "Uma concha do tamanho de uma carroça.", "boneco": ["levas", 6], "bioma": 7, "lugar": "coral"},
	"ferreiro": {"cara": 7, "nome": "Mestre Bigorna", "longe": "Um ferreiro com a forja às costas de um burro.", "boneco": ["levas", 5]},
}

## O que o adversário vai fazer, e como se percebe.
const SINAIS := [
	["Levanta a espada acima da cabeça.", "Enche o peito de ar e olha para o teu elmo.", "Agarra o punho com as duas mãos."],
	["Recua um pé e aponta-te a lâmina.", "Encolhe o braço, como quem arma uma mola.", "Baixa o ombro e fecha um olho."],
	["Fecha-se atrás do escudo e espera por ti.", "Dá um passo ao lado e não tem pressa.", "Finca os dois pés no chão."],
]
## A resposta certa a cada um: aparar o golpe de cima, desviar-se da estocada, empurrar quem espera.
const RESPOSTAS := [["Aparar", "Bom contra um golpe de cima."], ["Desviar-me", "Bom contra uma estocada."], ["Empurrar com o ombro", "Bom contra quem está à espera."]]


static func _ouro(m: Mundo, n: int) -> void:
	m.jogador().ouro = maxi(0, m.jogador().ouro + n)


static func _todos(m: Mundo, q: float) -> void:
	for id: String in m.herois:
		if Herois.apto(m, id):
			m.herois[id]["leal"] = clampf(float(m.herois[id]["leal"]) + q, 0.0, 100.0)


static func _animo(m: Mundo, q: float) -> void:
	m.gloria["animo"] = clampf(float(m.gloria.get("animo", 0.0)) + q, -20.0, 20.0)


static func _tem(m: Mundo, id: String) -> bool:
	return m.herois.has(id) and Herois.apto(m, id)


## De quarto em quarto de hora, a andar: põe gente à frente da companhia e repara em quem já se alcançou.
static func hora(m: Mundo, eu: Hoste) -> void:
	for k in range(m.beira.size() - 1, -1, -1):
		var b := m.beira[k]
		if m.hora > float(b["ate"]) or Vector2(b["x"], b["y"]).distance_to(Vector2(eu.x, eu.y)) > 5200.0:
			m.beira.remove_at(k)
	if eu.no_mar or eu.em_pov >= 0 or not m.passagem.is_empty() or not m.cerco.is_empty():
		return
	var p := Vector2(eu.x, eu.y)
	for k in m.beira.size():
		if p.distance_to(Vector2(m.beira[k]["x"], m.beira[k]["y"])) < 135.0:
			m.cena = {"id": m.beira[k]["id"], "p": "ini", "x": eu.x, "y": eu.y}
			m.beira.remove_at(k)
			return
	if Dragao.pronto(m) and p.distance_to(Dragao.COVIL) < 240.0 and m.hora > float(m.gloria.get("corno_nao", -99.0)):
		m.cena = {"id": "corno", "p": "ini"}
		return
	if not eu.a_andar or m.hora < float(m.gloria.get("prox_beira", 30.0)) or (Guia.a_ensinar(m) and m.vencidas == 0):
		return
	# quanto mais histórias já se viveram, mais espaçadas vêm
	var cansa := 1.0 + minf(1.0, float(m.gloria.get("n_beira", 0)) / 16.0)
	m.gloria["prox_beira"] = m.hora + m.rng.randf_range(3.0, 6.5) * cansa
	var s := a_frente(m, eu, m.rng.randf_range(620.0, 980.0))
	if s == Vector2.INF:
		return
	var feitos: Array = m.gloria.get("feitas", [])
	var op := []
	for id: String in C:
		if id in feitos or (id == "cao" and m.gloria.has("cao")) or (id == "ossos" and m.dia() < 5):
			continue
		if C[id].has("vida") and (not Vidas.tem(m, C[id]["vida"]) or int(m.pessoa["cap"]) < 1 or id in (m.gloria.get("vividas", []) as Array)):
			continue
		if C[id].has("bioma"):
			# estes só acontecem na sua terra, e aí vêm à frente dos outros
			if TerrenoMundo.alem(eu.x) and TerrenoMundo.regiao(eu.x, eu.y) == int(C[id]["bioma"]):
				op = [id]
				break
			continue
		op.append(id)
	if op.is_empty():
		return
	# o que é da tua vida vem à frente do que podia acontecer a qualquer um
	var minhas := op.filter(func(id3: String) -> bool: return C[id3].has("vida"))
	if not minhas.is_empty() and m.rng.randf() < 0.5:
		op = minhas
	var id2: String = op[m.rng.randi() % op.size()]
	feitos.append(id2)
	if C[id2].has("vida"):
		(m.gloria.get_or_add("vividas", []) as Array).append(id2)
	if feitos.size() > C.size() - 4:
		feitos.pop_front()
	m.gloria["feitas"] = feitos
	m.gloria["n_beira"] = int(m.gloria.get("n_beira", 0)) + 1
	m.beira.append({"id": id2, "x": s.x, "y": s.y, "ate": m.hora + 40.0})
	m._ev({"tipo": "beira", "ic": "walking-boot", "texto": m.L(C[id2]["longe"])})


## Um sítio bom à frente da companhia, no caminho que leva (ou para onde está virada).
static func a_frente(m: Mundo, eu: Hoste, dist: float) -> Vector2:
	var p := Vector2(eu.x, eu.y)
	var s := p + Vector2.from_angle(eu.dir) * dist
	var falta := dist
	for q in eu.caminho:
		var d := p.distance_to(q)
		if d >= falta:
			s = p.lerp(q, falta / d)
			break
		falta -= d
		p = q
	for k in 16:
		var t := s + (Vector2.from_angle(k * 2.4) * k * 16.0 if k > 0 else Vector2.ZERO)
		if TerrenoMundo.custo(t.x, t.y) > 0.0 and TerrenoMundo.massa(t.x, t.y) == TerrenoMundo.massa(eu.x, eu.y) and m.povoacao_em(t.x, t.y, 300.0) < 0:
			return t
	return Vector2.INF


## Uma luta que nasce de uma conversa.
static func lutar(m: Mundo, nome: String, tropas: Array, ouro: int, classe: String = "missao") -> Hoste:
	var eu := m.jogador()
	var h := m.nova_hoste(Mundo.BANDIDOS, nome, eu.x + 30.0, eu.y - 20.0, tropas)
	h.classe = classe
	h.ouro = ouro
	h.a_vista = true
	h.casa = Vector2(h.x, h.y)
	m.encontro = {"a": eu.id, "b": h.id, "quem": 0, "mar": false}
	return h


static func _fim(m: Mundo, txt: String) -> void:
	m.cena["p"] = "fim"
	m.cena["txt"] = txt


static func _op(txt: String, faz: Callable, pode: bool = true, nota: String = "") -> Dictionary:
	return {"txt": txt, "faz": faz, "pode": pode, "nota": nota}


## O que se vê agora: {cara, nome, fala, op: [{txt, faz, pode, nota}], duelo}
static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var id := String(c["id"])
	var eu := m.jogador()
	if id == "acampar":
		return Acampamento.cena(m)
	if id == "luto":
		return Veteranos.cena(m)
	if id == "torneio":
		return Torneio.cena(m)
	if id.begins_with("rival"):
		return Rival.cena(m)
	if id == "covil":
		return Covis.cena(m)
	if id == "protetor":
		return Protetores.cena(m)
	if id.begins_with("vida_"):
		return Vidas.cena(m)
	if c["p"] == "duelo":
		return _duelo(m)
	var q := {"cara": 13, "nome": "", "fala": "", "op": []}
	if C.has(id):
		q["cara"] = C[id]["cara"]
		q["nome"] = m.L(C[id]["nome"])
		if C[id].has("lugar"):
			q["lugar"] = C[id]["lugar"]
	if c["p"] == "fim":
		q["fala"] = c["txt"]
		q["op"] = [_op(m.L("Seguir caminho"), func() -> void: m.cena = {})]
		return q
	var o: Array = q["op"]
	match id:
		"lanterna":
			q["fala"] = m.L("Anda à tua frente, sem ninguém a segurá-la. Quando paras, ela pára.")
			o.append(_op(m.L("Segui-la."), func() -> void:
				if m.rng.randf() < 0.6:
					_ouro(m, 180)
					_fim(m, m.L("Leva-te a uma campa sem nome. Há lá 180 de ouro e um bilhete: «Obrigado por teres vindo.»"))
				else:
					_animo(m, -4.0)
					_fim(m, m.L("Anda em círculos contigo até de manhã. De vez em quando ouves alguém a rir-se, muito baixinho."))))
			o.append(_op(m.L("Apagá-la."), func() -> void:
				_animo(m, -3.0)
				_fim(m, m.L("Fica tudo escuro. Depois acendem-se vinte."))))
			o.append(_op(m.L("Seguir pelo caminho."), func() -> void: _fim(m, m.L("A lanterna fica parada a ver-te ir. Parece triste, se é que uma lanterna pode parecer triste."))))
		"porta":
			q["fala"] = m.L("A porta dá-te pelo joelho. Lá dentro ouve-se alguém a arrumar pratos à pressa.")
			o.append(_op(m.L("Bater à porta."), func() -> void:
				_animo(m, 8.0)
				_fim(m, m.L("Abre-se um postigo e dão-te uma sopa do tamanho de um dedal. É a melhor sopa que já comeste."))))
			o.append(_op(m.L("Espreitar pela chaminé."), func() -> void:
				_todos(m, 2.0)
				_fim(m, m.L("Levas com um balde de água. É um balde pequeno, mas bem apontado. A companhia ri-se até à noite."))))
			o.append(_op(m.L("Deixar uma moeda à porta."), func() -> void:
				_ouro(m, -20)
				_todos(m, 4.0)
				_fim(m, m.L("De manhã, as botas de toda a gente estão engraxadas. As do teu cavalo também, e o teu cavalo não tinha botas.")), eu.ouro >= 20, "-20"))
		"concha":
			q["fala"] = m.L("Encostas o ouvido. Não se ouve o mar. Ouve-se alguém a perguntar quem é.")
			o.append(_op(m.L("Dizer o teu nome."), func() -> void:
				_ouro(m, 200)
				_fim(m, m.L("«Não conheço», diz a concha, e fecha-se. Antes disso cospe uma pérola que vale 200 de ouro.")), true, "+200"))
			o.append(_op(m.L("Perguntar quem está aí dentro."), func() -> void:
				_animo(m, 4.0)
				_fim(m, m.L("«Eu perguntei primeiro.» Ficam nisto meia hora. Ninguém ganha."))))
			o.append(_op(m.L("Tentar levá-la."), func() -> void:
				_todos(m, 1.0)
				_fim(m, m.L("São precisos doze homens e nem assim. Lá de dentro alguém diz «um, dois, três» para ajudar."))))
		"duelo":
			q["fala"] = m.L("Alto! Jurei não deixar passar ninguém sem um duelo. Já cá estou há três dias e ainda não veio ninguém. Por favor.")
			o.append(_op(m.L("Desembainhar a espada."), func() -> void: desafiar(m, "cavaleiro", 15, m.L(C["duelo"]["nome"]), 0.0)))
			o.append(_op(m.L("Dar-lhe a volta pelo mato."), func() -> void:
				m.hora += 1.0
				_fim(m, m.L("Ouves um suspiro atrás de ti durante quase uma légua."))))
		"ponte":
			var preco := 10 + eu.homens() * 2
			q["fala"] = m.L("Esta ponte é minha. Fi-la eu. Bem, o meu avô. Bem, já cá estava. São %d de ouro para passar.") % preco
			o.append(_op(m.L("Pagar."), func() -> void:
				_ouro(m, -preco)
				_fim(m, m.L("Ele conta as moedas duas vezes e faz uma vénia com metade do corpo.")), eu.ouro >= preco, str(preco)))
			o.append(_op(m.L("Perguntar pelos papéis da ponte."), func() -> void:
				if _tem(m, "leonor") or m.rng.randf() < 0.5:
					_animo(m, 2.0)
					_fim(m, m.L("Não tem papéis. Tem um desenho de uma ponte. Passam todos, e ele fica a corrigir o desenho."))
				else:
					_ouro(m, -preco * 2)
					_fim(m, m.L("Tem papéis. Muitos. Um deles diz que quem pergunta paga a dobrar."))))
			o.append(_op(m.L("Passar à força."), func() -> void:
				m.cena = {}
				m.mudar_relacao(int(m.pov[Direcoes.terra_mais_perto(m, Vector2(eu.x, eu.y))]["lado"]), -4.0)
				lutar(m, "Os primos do Gaspar", [["levas", 0, clampi(roundi(eu.homens() * 0.5), 12, 90)], ["arqueiros", 0, clampi(roundi(eu.homens() * 0.15), 4, 30)]], 60)))
		"circo":
			if not c.has("alvo"):
				var ps := range(m.pov.size()).filter(func(i: int) -> bool: return m.pov[i]["tipo"] != "aldeia" and m.porta(i).distance_to(Vector2(eu.x, eu.y)) > 700.0 and m.porta(i).distance_to(Vector2(eu.x, eu.y)) < 4200.0)
				c["alvo"] = ps[m.rng.randi() % ps.size()] if not ps.is_empty() else 0
			var alvo := int(c["alvo"])
			var certo := posmod(roundi((m.porta(alvo) - Vector2(eu.x, eu.y)).angle() / (TAU / 8.0)), 8)
			q["fala"] = m.L("Uma companhia! Que alívio. O urso come o mapa, sabem? Todos os mapas. Para que lado fica %s?") % m.L(m.pov[alvo]["nome"])
			for k: int in [0, 1, 2]:
				var r := posmod(certo + [[0, 3, 5], [2, 0, 6], [4, 7, 0]][alvo % 3][k], 8)
				o.append(_op(m.L("Para %s.") % Objetivos.rumo(Vector2.from_angle(r * TAU / 8.0)), func() -> void:
					if r == certo:
						_todos(m, 3.0)
						_animo(m, 5.0)
						m.mudar_relacao(int(m.pov[alvo]["lado"]), 5.0)
						_fim(m, m.L("Fazem-vos um espetáculo ali mesmo. O urso faz uma vénia. O Gil jura que é um homem. A companhia segue a rir."))
					else:
						_animo(m, -2.0)
						m.mudar_relacao(int(m.pov[alvo]["lado"]), -2.0)
						_fim(m, m.L("Agradecem e vão-se embora aos saltos. Meia hora depois, a Zuleima pergunta: «Não era para o outro lado?»"))))
			o.append(_op(m.L("Também não sei."), func() -> void: _fim(m, m.L("«Honesto!», diz ela, e dá-te um nabo. É um nabo muito bom."))))
		"carroca":
			q["fala"] = m.L("Partiu-se a roda, fugiu a mula, e chove-me em cima desde terça. Se me ajudarem, não me esqueço.")
			o.append(_op(m.L("Ajudar com a roda."), func() -> void:
				m.hora += 2.0
				if m.rng.randf() < 0.22:
					m.cena = {}
					m._ev({"tipo": "beira", "ic": "crossed-swords", "lado": 1, "texto": m.L("Era uma armadilha! A carroça vinha cheia de gente.")})
					lutar(m, "Os da carroça", [["levas", 0, clampi(roundi(eu.homens() * 0.45), 12, 100)], ["corsarios", 0, clampi(roundi(eu.homens() * 0.2), 6, 40)]], 180)
				else:
					var bem: String = ["vinho", "sal", "peles"][m.rng.randi() % 3]
					eu.carga[bem] = int(eu.carga.get(bem, 0)) + 4
					_fim(m, m.L("O Baltasar arranja a roda e mais duas que não estavam partidas. O homem dá-vos 4 de %s.") % m.L(Comercio.NOMES[bem]).to_lower())))
			o.append(_op(m.L("Vender-lhe uma mula."), func() -> void:
				eu.comboio["mulas"] = int(eu.comboio.get("mulas", 0)) - 1
				_ouro(m, 60)
				_fim(m, m.L("Paga-te o triplo e agradece. A mula olha para ti como quem não esquece.")), int(eu.comboio.get("mulas", 0)) > 0, "+60"))
			o.append(_op(m.L("Ficar com a carga dele."), func() -> void:
				_ouro(m, 140)
				_todos(m, -5.0)
				m.mudar_relacao(int(m.pov[Direcoes.terra_mais_perto(m, Vector2(eu.x, eu.y))]["lado"]), -7.0)
				_fim(m, m.L("Ninguém diz nada durante o resto da tarde. É pior do que se dissessem.")), true, "+140"))
		"corda":
			q["fala"] = m.L("Este homem roubou uma galinha. É a lei. Bem, é a galinha do meu irmão. Vão andando, que isto é rápido.")
			o.append(_op(m.L("Pagar a galinha."), func() -> void:
				_ouro(m, -25)
				_todos(m, 2.0)
				if m.rng.randf() < 0.6:
					_juntar(m, "levas", 1)
					_fim(m, m.L("O homem da corda ao pescoço chama-se Tibúrcio e já não vos larga. Diz que cozinha. Traz a galinha."))
				else:
					_fim(m, m.L("Soltam-no. Ele agradece, abraça toda a gente, e só à noite dás pela falta de um anel.")), eu.ouro >= 25, "25"))
			o.append(_op(m.L("Mandar soltá-lo, já."), func() -> void:
				if eu.homens() >= 40:
					_todos(m, 3.0)
					_fim(m, m.L("Contam quantos vocês são. Contam quantos eles são. A corda, afinal, era para a roupa."))
				else:
					m.cena = {}
					lutar(m, "Os homens da corda", [["levas", 0, clampi(roundi(eu.homens() * 0.6), 9, 30)]], 40)))
			o.append(_op(m.L("Não é comigo."), func() -> void:
				_todos(m, -2.0)
				_fim(m, m.L("O Frei Bento fica para trás a rezar. Quando vos apanha, não fala com ninguém."))))
		"dados":
			q["fala"] = m.L("Um jogo rápido? Eu deito, tu deitas, ganha o maior. Os dados são honestos. Foram da minha avó, e ela morreu rica.")
			for a: int in [20, 60, 150]:
				o.append(_op(m.L("Apostar %d.") % a, func() -> void:
					var meu := m.rng.randi_range(1, 6) + m.rng.randi_range(1, 6)
					var dele := m.rng.randi_range(1, 6) + m.rng.randi_range(2, 6)
					_ouro(m, a if meu > dele else -a)
					_fim(m, (m.L("Tu: %d. Ele: %d. Ganhaste %d. Ele olha para os dados como quem foi traído pela família.") if meu > dele else m.L("Tu: %d. Ele: %d. Perdeste %d. «A avó manda cumprimentos.»")) % [meu, dele, a]), eu.ouro >= a, str(a)))
			o.append(_op(m.L("Pedir à Xica que veja os dados."), func() -> void:
				_ouro(m, 45)
				_fim(m, m.L("A Xica deita-os três vezes. Sai sempre seis. O rapaz devolve-vos o que tinha na bolsa e pede para aprender com ela.")), _tem(m, "xica"), "+45"))
		"ferido":
			q["fala"] = m.L("Levaram-me tudo. Até as botas. Quem é que leva botas? Água, por favor. E, se houver, botas.")
			o.append(_op(m.L("Parar e tratar dele."), func() -> void:
				m.hora += 2.0
				if m.rng.randf() < 0.3 and not _tem(m, "tome"):
					m.cena = {}
					m._ev({"tipo": "beira", "ic": "crossed-swords", "lado": 1, "texto": m.L("As botas estavam atrás da moita. E os amigos também.")})
					lutar(m, "Os amigos do ferido", [["levas", 0, clampi(roundi(eu.homens() * 0.35), 10, 80)], ["arqueiros", 0, clampi(roundi(eu.homens() * 0.25), 6, 50)]], 90)
				else:
					_todos(m, 3.0)
					_ouro(m, 80)
					m.mudar_relacao(int(m.pov[Direcoes.terra_mais_perto(m, Vector2(eu.x, eu.y))]["lado"]), 6.0)
					_fim(m, m.L("Era primo do alcaide. Manda-vos 80 de ouro e um par de botas, para o próximo."))))
			o.append(_op(m.L("Dar-lhe água e seguir."), func() -> void: _fim(m, m.L("Bebe tudo e devolve-te o cantil com cuidado. Só depois reparas que está furado."))))
			o.append(_op(m.L("Mandar o Tomé ver as moitas primeiro."), func() -> void:
				_ouro(m, 60)
				_animo(m, 3.0)
				_fim(m, m.L("O Tomé volta com quatro homens pelas orelhas. O ferido levanta-se, curado de repente. Ficam sem as armas e com vergonha.")), _tem(m, "tome")))
		"boda":
			q["fala"] = m.L("A minha filha casa hoje e o noivo só tem três amigos! Sentem-se, sentem-se. Há porco para um exército. Vocês são um exército?")
			o.append(_op(m.L("Ficar para a festa."), func() -> void:
				m.hora += 5.0
				_todos(m, 4.0)
				_animo(m, 8.0)
				_fim(m, m.L("O Ursel dança com a noiva, com a mãe da noiva e com o porco. Partem tarde, e a cantar.")), true, m.L("5 horas")))
			o.append(_op(m.L("Deixar um presente e seguir."), func() -> void:
				_ouro(m, -30)
				m.mudar_relacao(int(m.pov[Direcoes.terra_mais_perto(m, Vector2(eu.x, eu.y))]["lado"]), 8.0)
				_fim(m, m.L("A noiva chora. O noivo chora. O Gil também, mas esse chora com tudo.")), eu.ouro >= 30, "30"))
			o.append(_op(m.L("Estamos com pressa."), func() -> void: _fim(m, m.L("Atiram-vos com pão. É carinho, acho."))))
		"cao":
			q["fala"] = m.L("O cão olha para ti. Olha para o caminho. Olha para ti outra vez. Tem uma orelha a menos e muita opinião.")
			for nm: String in ["Trovão", "Bolota", "Senhor Costa"]:
				o.append(_op(m.L("Chamar-lhe %s.") % m.L(nm), func() -> void:
					m.gloria["cao"] = nm
					_todos(m, 5.0)
					_fim(m, m.L("%s levanta-se e passa para a frente da companhia, como se sempre tivesse sido ele a mandar.") % m.L(nm))))
			o.append(_op(m.L("Seguir sem ele."), func() -> void:
				_todos(m, -2.0)
				_fim(m, m.L("Dez companheiros olham para ti. Um cão também."))))
		"desertores":
			var nd := clampi(roundi(eu.homens() * 0.3), 8, 30)
			var rd := int(m.pov[Direcoes.terra_mais_perto(m, Vector2(eu.x, eu.y))]["lado"])
			q["fala"] = m.L("Somos %d. Tínhamos um rei, mas ele não tinha comida. Tu tens cara de quem janta. Precisas de lanças?") % nd
			o.append(_op(m.L("Venham connosco."), func() -> void:
				_ouro(m, -nd * 4)
				_juntar(m, "lanceiros", nd)
				m.mudar_relacao(rd, -6.0)
				_fim(m, m.L("Marcham atrás de vocês, em fila, a cheirar a panela. O rei deles não vai gostar.")), eu.ouro >= nd * 4 and eu.unidades.size() < 9, str(nd * 4)))
			o.append(_op(m.L("Entregá-los ao rei deles."), func() -> void:
				_ouro(m, nd * 6)
				_todos(m, -4.0)
				m.mudar_relacao(rd, 10.0)
				_fim(m, m.L("Pagam-te bem. Um dos rapazes pergunta-te o nome, para se lembrar.")), true, "+%d" % (nd * 6)))
			o.append(_op(m.L("Deixá-los ir em paz."), func() -> void: _fim(m, m.L("«Boa estrada», diz o sargento. Diz isto muito bem, como quem já a perdeu."))))
		"espada":
			q["fala"] = m.L("Quem tirar a espada da pedra será rei. Custa 5 de ouro a tentativa. Já tentaram quatrocentos. Faz as contas.")
			o.append(_op(m.L("Tentar."), func() -> void:
				_ouro(m, -5)
				_fim(m, m.L("Puxas. A pedra vem agarrada. O velho diz que assim não conta, mas ficas com a pedra.") if m.rng.randf() < 0.3 else m.L("Puxas até veres estrelas. A espada nem pisca. O velho dá-te uma palmada nas costas e um recibo.")), eu.ouro >= 5, "5"))
			o.append(_op(m.L("Deixar o Ursel tentar."), func() -> void:
				_animo(m, 6.0)
				_ouro(m, 120)
				_fim(m, m.L("O Ursel arranca a espada, a pedra e um metro de chão. O velho paga-lhe 120 para nunca mais lá voltar.")), _tem(m, "ursel"), "+120"))
			o.append(_op(m.L("Já há reis que cheguem."), func() -> void: _fim(m, m.L("«Isso dizem todos os que não conseguem», responde ele. E tem razão."))))
		"ovelhas":
			q["fala"] = m.L("Eram vinte e três. Adormeci às dezassete. Quando acordei, não havia nenhuma! Viram as minhas ovelhas?")
			o.append(_op(m.L("Procurar com ele."), func() -> void:
				m.hora += 2.5
				_ouro(m, 35)
				_todos(m, 2.0)
				_fim(m, m.L("Estavam atrás dele. Estiveram sempre atrás dele. Dá-vos 35 de ouro para não contarem a ninguém.")), true, m.L("2 horas")))
			o.append(_op(m.L("Mandar o cão."), func() -> void:
				_ouro(m, 35)
				_animo(m, 4.0)
				_fim(m, m.L("%s volta com vinte e quatro. Ninguém pergunta.") % m.L(String(m.gloria.get("cao", "")))), m.gloria.has("cao"), "+35"))
			o.append(_op(m.L("Comprar-lhe uma, se aparecer."), func() -> void: _fim(m, m.L("Ele agradece e volta a contar. À nona já ressona."))))
		"ossos":
			q["fala"] = m.L("Osso de dragão legítimo! Dente, costela, unha do pé. Afasta feras, sogras e chuva. Para ti, 40.")
			o.append(_op(m.L("Levar um dente."), func() -> void:
				_ouro(m, -40)
				m.visitas["_dente"] = m.hora
				_fim(m, m.L("O Baltasar diz que é de vaca. Mas de noite, no bolso, está morno. As vacas não costumam estar mornas.")), eu.ouro >= 40, "40"))
			o.append(_op(m.L("Perguntar onde os arranja."), func() -> void:
				m.visitas["_pista"] = m.hora
				_fim(m, m.L("Olha para os lados. «Nos Ossos de Vharn. Mas não faças barulho. E nunca, nunca, sopres num corno.»"))))
			o.append(_op(m.L("Isto é uma galinha."), func() -> void: _fim(m, m.L("«Foi», diz ele, com muita dignidade."))))
		"ferreiro":
			var u: Dictionary = {}
			for un in eu.unidades:
				if un["tipo"] != "general" and int(un.get("aco", 0)) < 3 and (u.is_empty() or int(un["homens"]) > int(u["homens"])):
					u = un
			var cf := 40 + (int(u["homens"]) * 3 if not u.is_empty() else 0)
			q["fala"] = m.L("Afio, endireito e remendo. Até faço milagres, mas esses pagam-se à parte. Queres armas melhores para essa gente?")
			o.append(_op(m.L("Armas novas para: %s.") % (m.L(String(u["nome"])) if not u.is_empty() else "…"), func() -> void:
				_ouro(m, -cf)
				u["aco"] = int(u.get("aco", 0)) + 1
				_fim(m, m.L("Trabalha a noite toda e canta pior do que o Gil. De manhã, as lâminas cortam o nevoeiro.")), not u.is_empty() and eu.ouro >= cf, str(cf)))
			o.append(_op(m.L("Hoje não."), func() -> void: _fim(m, m.L("«O ferro espera», diz ele. O burro, esse, já ia a andar."))))
		"corno":
			q["cara"] = -2
			q["nome"] = m.L("Os Ossos de Vharn")
			q["fala"] = m.L("O chão está quente. No meio das costelas há um corno de guerra, do tamanho de um homem, e uma inscrição: «Só quem quer ser lembrado sopra aqui.» Lá em baixo, qualquer coisa respira.")
			o.append(_op(m.L("Soprar no corno."), func() -> void:
				Dragao.chamar(m)
				_fim(m, m.L("O som não sai do corno. Sai da montanha. Durante três dias, os pássaros voam todos para o mesmo lado: para longe.")), true, m.L("acorda o dragão")))
			o.append(_op(m.L("Deixá-lo dormir."), func() -> void:
				m.gloria["corno_nao"] = m.hora + 24.0
				_fim(m, m.L("Afastam-se em bicos de pés. Até o Ursel."))))
	return q


static func _juntar(m: Mundo, tipo: String, n: int) -> void:
	var eu := m.jogador()
	for u in eu.unidades:
		if u["tipo"] == tipo:
			u["homens"] = int(u["homens"]) + n
			u["max"] = maxi(int(u["max"]), int(u["homens"]))
			return
	if eu.unidades.size() < 9:
		eu.unidades.append({"tipo": tipo, "nome": Tipos.de(tipo).nome, "homens": n, "max": maxi(n, Tipos.de(tipo).homens)})


# ---------- duelos ----------

## Um contra um: lê-se o que o outro vai fazer e responde-se. "manha" é quantas vezes ele engana (0 a 1).
static func desafiar(m: Mundo, por: String, cara: int, nome: String, manha: float) -> void:
	m.cena["p"] = "duelo"
	m.cena["por"] = por
	m.cena["cara"] = cara
	m.cena["quem"] = nome
	m.cena["manha"] = manha
	m.cena["eu"] = 3
	m.cena["ele"] = 3
	m.cena["ult"] = -1
	m.cena["dito"] = ""
	_intencao(m)


static func _intencao(m: Mundo) -> void:
	m.cena["vai"] = m.rng.randi() % 3
	var mostra := int(m.cena["vai"])
	if m.rng.randf() < float(m.cena["manha"]):
		mostra = (mostra + m.rng.randi_range(1, 2)) % 3
	m.cena["sinal"] = SINAIS[mostra][m.rng.randi() % 3]


static func _duelo(m: Mundo) -> Dictionary:
	var c := m.cena
	var fala := (String(c["dito"]) + " " if c["dito"] != "" else "") + m.L(c["sinal"])
	var op := []
	for k in 3:
		op.append(_op(m.L(RESPOSTAS[k][0]), func() -> void: responder(m, k), true, ""))
		op[k]["dica"] = m.L(RESPOSTAS[k][1])
	return {"cara": c["cara"], "nome": c["quem"], "fala": fala, "op": op, "duelo": true}


static func responder(m: Mundo, k: int) -> void:
	var c := m.cena
	var vai := int(c["vai"])
	var bem := k == vai
	c["ult"] = [vai, k, bem]
	if bem:
		c["ele"] = int(c["ele"]) - 1
		c["dito"] = m.L(["O golpe morre na tua lâmina, e a tua não.", "Passa-te ao lado. Tu não lhe passas ao lado.", "Cai para trás com o escudo em cima."][k])
	else:
		c["eu"] = int(c["eu"]) - 1
		c["dito"] = m.L(["Vinha por cima. Ouves o elmo a tocar como um sino.", "Era uma estocada. Entrou pela malha.", "Estava à espera disso. Deixou-te passar e bateu."][vai])
	if int(c["ele"]) <= 0 or int(c["eu"]) <= 0:
		_acabou_duelo(m, int(c["ele"]) <= 0)
	else:
		_intencao(m)


static func _acabou_duelo(m: Mundo, ganhou: bool) -> void:
	if String(m.cena["por"]) == "torneio":
		Torneio.depois_do_duelo(m, ganhou)
		return
	if String(m.cena["por"]) == "rival":
		Rival.depois_do_duelo(m, ganhou)
		return
	if ganhou:
		_ouro(m, 120)
		_animo(m, 7.0)
		_todos(m, 3.0)
		m.gloria["duelos"] = int(m.gloria.get("duelos", 0)) + 1
		_fim(m, m.L("«Finalmente!», diz ele no chão, muito contente. Dá-te 120 de ouro e o cinto, e vai para casa contar a toda a gente que perdeu."))
	else:
		_animo(m, -4.0)
		_fim(m, m.L("Ele ajuda-te a levantar, sacode-te o pó e deixa-te passar na mesma. «Foi o melhor dia da minha semana.»"))


# ---------- quem anda à tua procura ----------

## De tempos a tempos, a fama traz caçadores de prémios atrás da companhia.
static func dia(m: Mundo) -> void:
	var eu := m.jogador()
	if eu == null or m.dia() < 3 or eu.no_mar or eu.em_pov >= 0 or m.hora < float(m.gloria.get("prox_cacada", 0.0)) or Guia.a_ensinar(m):
		return
	m.gloria["prox_cacada"] = m.hora + 24.0 * m.rng.randf_range(1.6, 3.2)
	if m.rng.randf() > 0.35 + clampf(eu.ouro / 4000.0, 0.0, 0.45):
		return
	var s := a_frente(m, eu, -1500.0)
	if s == Vector2.INF:
		return
	var n := clampi(roundi(eu.homens() * m.rng.randf_range(0.5, 0.9)), 16, 260)
	var nome: String = ["Caçadores de prémios", "Os Irmãos Navalha", "Cobradores de dívidas", "A Quadrilha da Ponte Velha"][m.rng.randi() % 4]
	var h := m.nova_hoste(Mundo.BANDIDOS, nome, s.x, s.y, [["general", 0, clampi(n / 10, 2, 10)], ["cavalaria", 0, roundi(n * 0.35)], ["corsarios", 0, roundi(n * 0.4)], ["arqueiros", 0, roundi(n * 0.15)]])
	h.classe = "salteadores"
	h.ia_estado = "caca"
	h.casa = s
	h.ouro = 60 + n * 3
	h.a_vista = true
	m.mandar_perseguir(h, eu)
	m._ev({"tipo": "beira", "ic": "eye-target", "lado": 1, "grande": true, "texto": m.L("Alguém pôs um preço na tua cabeça. %s seguem o teu rasto a cavalo.") % m.L(nome)})
