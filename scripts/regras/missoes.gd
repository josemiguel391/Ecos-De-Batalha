class_name Missoes
extends RefCounted
## A história de cada companheiro. Começa quando ele confia em ti; tem duas etapas e acaba numa escolha tua.
## Etapas: "ir" (levar a companhia a um sítio), "luta" (vencer quem lá está) e "ouro" (pagar).

const S := {
	"brites": {"nome": "A irmã que ficou", "ini": "A Brites tem uma irmã. Ficou para trás numa retirada, há nove anos, na Vala dos Mil. Quer lá voltar.",
		"et": [{"t": "ir", "a": "Vala dos Mil", "txt": "Leva a Brites à Vala dos Mil."},
			{"t": "luta", "a": "Ponte Velha", "n": 60, "quem": "Lobos da Vala", "txt": "A irmã está viva e manda num bando perto de Ponte Velha. Vence-os."}],
		"fim": "A irmã está de joelhos, com a espada partida. A Brites não consegue olhar para ela.",
		"op": [["Perdoa-lhe", {"dom": {"moral": 5.0}, "leal": 25.0, "homens": 25}, "A irmã juntou-se à companhia com quem lhe restava."], ["Entrega-a a Aldermar", {"dom": {"golpe": 0.05}, "leal": -15.0, "ouro": 400, "rel": [6, 20.0]}, "Aldermar pagou bem. A Brites não fala disso."]]},
	"tome": {"nome": "O mapa do avô", "ini": "O avô do Tomé desenhou um mapa que acaba numa cruz, no Círculo dos Reis. Ele nunca disse a ninguém.",
		"et": [{"t": "ir", "a": "Círculo dos Reis", "txt": "Vai ao Círculo dos Reis procurar a cruz do mapa."},
			{"t": "ir", "a": "Árvore-Mãe", "txt": "Debaixo da pedra só havia uma folha seca. Só pode ser da Árvore-Mãe."}],
		"fim": "Entre as raízes está um caminho que não vem em mapa nenhum, e um caixote de ouro velho.",
		"op": [["Fica com o caminho", {"dom": {"marcha": 0.08, "vista": 0.10}, "leal": 20.0}, "O Tomé desenhou o resto do mapa. Sorriu, o que é raro."], ["Fica com o ouro", {"ouro": 900, "leal": -5.0}, "Pesava mais do que parecia. O Tomé ficou a olhar para as raízes."]]},
	"inacia": {"nome": "A febre de Ribeira", "ini": "Em Ribeira há uma febre que a Mestra Inácia já viu uma vez. Dessa vez chegou tarde.",
		"et": [{"t": "ir", "a": "Ribeira", "txt": "Leva a Mestra Inácia a Ribeira."},
			{"t": "ouro", "q": 250, "txt": "Faltam ervas e panos limpos. Paga 250 de ouro para tratar a aldeia."}],
		"fim": "A febre passou. Os velhos querem que ela fique, e ela está a pensar nisso.",
		"op": [["Pede-lhe que venha contigo", {"dom": {"cura": 0.40, "cerco_frio": 0.2}, "leal": 15.0}, "Veio, a ralhar contigo desde a primeira hora."], ["Deixa lá uma casa de cura", {"dom": {"esperanca": 6.0}, "leal": 25.0, "rel": [6, 15.0]}, "Puseram o teu nome por cima da porta, mal escrito."]]},
	"baltasar": {"nome": "A ponte que caiu", "ini": "O Baltasar fez uma ponte em Pedra Alta. Caiu com gente em cima. Ele mede tudo duas vezes desde esse dia.",
		"et": [{"t": "ir", "a": "Pedra Alta", "txt": "Volta com o Baltasar a Pedra Alta."},
			{"t": "ouro", "q": 400, "txt": "Quer fazê-la outra vez, em pedra. São 400 de ouro."}],
		"fim": "A ponte está de pé. Falta gravar uma frase na primeira pedra.",
		"op": [["Os nomes de quem morreu", {"dom": {"esperanca": 4.0, "obra_dias": -0.08}, "leal": 25.0}, "Leu os nomes em voz alta. Todos."], ["O teu nome", {"dom": {"relacao": 0.15}, "leal": -10.0, "cul": 30.0}, "Fica bem na pedra. O Baltasar achou-a torta."]]},
	"leonor": {"nome": "O livro roubado", "ini": "A Leonor fugiu de um banco de Serenna com um livro de contas. Agora o banco sabe onde ela está.",
		"et": [{"t": "luta", "a": "Foz do Corvo", "n": 55, "quem": "Cobradores do banco", "txt": "Os cobradores esperam perto da Foz do Corvo. Trata deles."},
			{"t": "ir", "a": "Atalaia de Ribamar", "txt": "Na Atalaia de Ribamar há quem saiba ler a cifra do livro."}],
		"fim": "O livro diz quem deve o quê a quem. Metade dos reis do mundo está lá.",
		"op": [["Cobra as dívidas", {"ouro": 1200, "leal": 5.0, "rel": [7, -25.0]}, "Pagaram todos. Nenhum agradeceu."], ["Guarda o livro para ti", {"dom": {"comercio": 0.06, "relacao": 0.15}, "leal": 20.0}, "Agora, quando entras numa sala, há senhores que se levantam."]]},
	"gil": {"nome": "A balada proibida", "ini": "O Gil escreveu uma balada sobre a rainha de pedra e o nariz dela. Em Aldermar há ordem para o prender.",
		"et": [{"t": "ir", "a": "Guarda do Vale", "txt": "Vai à Guarda do Vale ouvir o que se diz dele."},
			{"t": "ir", "a": "Torre de Aldermar", "txt": "Apresenta-te com ele na Torre de Aldermar."}],
		"fim": "O juiz já se ri, mas tem de fingir que não. Quer ouvir a balada até ao fim.",
		"op": [["Que cante tudo", {"dom": {"moral": 4.0, "recruta": 0.15}, "leal": 25.0, "cul": 40.0, "rel": [6, -5.0]}, "Cantou tudo. A sala inteira sabe o refrão."], ["Que peça desculpa", {"leal": -10.0, "rel": [6, 25.0]}, "Pediu desculpa em verso. Aldermar gostou de ti."]]},
	"zuleima": {"nome": "O navio sem luzes", "ini": "A Zuleima jura que viu o navio do pai, sem luzes, junto ao Farol de Ribamar. O pai morreu há doze anos.",
		"et": [{"t": "ir", "a": "Farol de Ribamar", "txt": "Vai ao Farol de Ribamar."},
			{"t": "ouro", "q": 300, "txt": "O faroleiro tem o diário de bordo. Quer 300 de ouro por ele."}],
		"fim": "O diário acaba com uma rota que ninguém navega e uma carta fechada, com o nome dela.",
		"op": [["Seguir a rota", {"dom": {"mar": 0.12, "presas": 0.2}, "leal": 15.0}, "A rota existe. Poupa dois dias a quem não tiver medo."], ["Abrir a carta", {"dom": {"moral": 3.0}, "leal": 35.0}, "Leu-a sozinha, na praia. Voltou a cantar."]]},
	"ursel": {"nome": "A espada por acabar", "ini": "O Ursel deixou uma espada a meio na Mina das Velas, no dia em que Korvath lhe levou o mestre.",
		"et": [{"t": "ir", "a": "Mina das Velas", "txt": "Leva o Ursel à Mina das Velas."},
			{"t": "luta", "a": "Charneca", "n": 70, "quem": "Guardas da mina", "txt": "Os guardas levaram a lâmina para perto da Charneca. Tira-lha."}],
		"fim": "Tem a lâmina nas mãos. Dá para uma espada, ou para cem facas de cozinha.",
		"op": [["A espada, para ti", {"dom": {"golpe": 0.07}, "leal": 15.0}, "Pesa como uma promessa."], ["Cem facas de cozinha", {"dom": {"esperanca": 5.0, "zanga": -4.0}, "leal": 25.0}, "Ofereceu uma a cada casa. As galinhas olham para ele de lado."]]},
	"bento": {"nome": "O santo falso", "ini": "O Frei Bento vendeu um osso de santo que era de cabra. Curou três pessoas. Agora não dorme.",
		"et": [{"t": "ir", "a": "Fonte das Runas", "txt": "Leva-o à Fonte das Runas para se confessar."},
			{"t": "ir", "a": "Ponta Ruiva", "txt": "Em Ponta Ruiva já há uma capela com o osso lá dentro."}],
		"fim": "Há uma fila de gente à porta da capela. Todos parecem melhores do que ele.",
		"op": [["Conta a verdade", {"dom": {"zanga": -6.0}, "leal": 20.0, "gov": 30.0}, "Contou. Riram-se, e a fila não ficou mais curta."], ["Deixa o santo em paz", {"dom": {"bencao": 0.35, "esperanca": 4.0}, "leal": 5.0}, "A cabra tem agora dia de festa."]]},
	"xica": {"nome": "A sétima cara", "ini": "Alguém anda a usar a cara da Xica para roubar. Ela está ofendida: nem sequer rouba bem.",
		"et": [{"t": "ir", "a": "Pedra Alta", "txt": "A impostora foi vista em Pedra Alta."},
			{"t": "luta", "a": "Ponte Velha", "n": 50, "quem": "Bando da impostora", "txt": "Apanha o bando dela perto de Ponte Velha."}],
		"fim": "Debaixo da máscara está uma rapariga de vinte anos, com muito jeito e nenhum medo.",
		"op": [["Ensina-a", {"dom": {"espia_h": 0.15}, "leal": 25.0}, "Agora há duas. Ninguém tem a certeza de quais."], ["Manda-a embora", {"dom": {"votos": -0.15}, "leal": 5.0, "ouro": 300}, "Deixou o que roubou e uma vénia."]]},
}


static func onde(m: Mundo, nome: String) -> Vector2:
	var i := m.pov_de(nome)
	if i >= 0:
		return m.porta(i)
	for l: Array in [Mundo.PAISAGEM, Geografia.MARCOS]:
		for s: Dictionary in l:
			if s.get("nome", "") == nome:
				return Vector2(s["x"], s["y"])
	return Vector2.INF


## A história em curso de um companheiro: {} se ainda não começou.
static func de(m: Mundo, id: String) -> Dictionary:
	return (m.herois[id] as Dictionary).get("mis", {}) if m.herois.has(id) else {}


static func etapa(m: Mundo, id: String) -> Dictionary:
	var q := de(m, id)
	return S[id]["et"][int(q["p"])] if not q.is_empty() and int(q["p"]) < 2 else {}


static func a_escolher(m: Mundo, id: String) -> bool:
	return not de(m, id).is_empty() and int(de(m, id)["p"]) == 2


static func ef(m: Mundo, chave: String) -> float:
	var s := 0.0
	for id: String in m.herois:
		s += float((m.herois[id].get("dom", {}) as Dictionary).get(chave, 0.0))
	return s


## Um companheiro de cada vez vem ter contigo.
static func dia(m: Mundo) -> void:
	if m.dia() < 4 or m.dia() < int(m.gloria.get("prox_mis", 0)):
		return
	var ids: Array[String] = []
	for id: String in m.herois:
		var h: Dictionary = m.herois[id]
		if not h.has("mis") and int(h["onde"]) < 0 and Herois.apto(m, id) and (int(h["n"]) >= 2 or float(h["leal"]) >= 62.0):
			ids.append(id)
		elif h.has("mis") and int(h["mis"]["p"]) < 2:
			return
	if ids.is_empty():
		return
	var e := ids[m.rng.randi() % ids.size()]
	m.herois[e]["mis"] = {"p": 0, "h": -1}
	m.gloria["prox_mis"] = m.dia() + 5
	m._ev({"tipo": "missao", "ic": Herois.H[e]["ic"], "heroi": e, "texto": m.L("%s quer falar contigo: «%s».") % [m.L(Herois.H[e]["nome"]), m.L(S[e]["nome"])]})
	_preparar(m, e)


## Se a etapa é uma luta, põe os inimigos no sítio.
static func _preparar(m: Mundo, id: String) -> void:
	var e := etapa(m, id)
	if e.is_empty() or e["t"] != "luta":
		return
	var c := onde(m, e["a"])
	var q := c
	for k in 60:
		var t := c + Vector2.from_angle(k * 2.4) * (320.0 + k * 9.0)
		if TerrenoMundo.custo(t.x, t.y) > 0.0 and TerrenoMundo.massa(t.x, t.y) == TerrenoMundo.massa(c.x, c.y) and m.povoacao_em(t.x, t.y, 240.0) < 0:
			q = t
			break
	var n := int(e["n"]) + mini(90, m.dia())
	var h := m.nova_hoste(Mundo.BANDIDOS, String(e["quem"]), q.x, q.y, [["general", 0, 8], ["lanceiros", 0, roundi(n * 0.5)], ["arqueiros", 0, roundi(n * 0.25)], ["levas", 0, roundi(n * 0.25)]])
	h.classe = "missao"
	h.casa = q
	h.ouro = 120
	m.herois[id]["mis"]["h"] = h.id


static func _avancar(m: Mundo, id: String) -> void:
	var q: Dictionary = m.herois[id]["mis"]
	q["p"] = int(q["p"]) + 1
	q["h"] = -1
	Herois.aprender_um(m, id, 40.0)
	m._ev({"tipo": "missao", "ic": Herois.H[id]["ic"], "heroi": id, "texto": m.L(S[id]["fim"]) if int(q["p"]) == 2 else m.L(etapa(m, id)["txt"])})
	_preparar(m, id)


## De quarto em quarto de hora: a companhia chegou ao sítio?
static func hora(m: Mundo, eu: Hoste) -> void:
	for id: String in m.herois:
		var e := etapa(m, id)
		if e.is_empty():
			continue
		if e["t"] == "ir" and Vector2(eu.x, eu.y).distance_to(onde(m, e["a"])) < 250.0:
			_avancar(m, id)
			return
		if e["t"] == "luta" and m.hoste(int(m.herois[id]["mis"]["h"])) == null:
			_preparar(m, id)          # os do sítio sumiram-se sem ser às tuas mãos: aparecem outros


## Venceste alguém: era de uma história?
static func venceu(m: Mundo, eles: Hoste) -> bool:
	for id: String in m.herois:
		var e := etapa(m, id)
		if not e.is_empty() and e["t"] == "luta" and int(m.herois[id]["mis"]["h"]) == eles.id:
			_avancar(m, id)
			return true
	return false


static func pagar(m: Mundo, id: String) -> bool:
	var e := etapa(m, id)
	if e.is_empty() or e["t"] != "ouro" or m.jogador().ouro < int(e["q"]):
		return false
	m.jogador().ouro -= int(e["q"])
	_avancar(m, id)
	return true


static func escolher(m: Mundo, id: String, k: int) -> void:
	if not a_escolher(m, id):
		return
	var op: Array = S[id]["op"][k]
	var ef0: Dictionary = op[1]
	var h: Dictionary = m.herois[id]
	h["mis"] = {"p": 3, "h": -1, "op": k}
	h["leal"] = clampf(float(h["leal"]) + float(ef0.get("leal", 0.0)), 8.0, 100.0)
	h["dom"] = (ef0.get("dom", {}) as Dictionary).duplicate()
	m.jogador().ouro += int(ef0.get("ouro", 0))
	if ef0.has("rel"):
		m.mudar_relacao(int(ef0["rel"][0]), float(ef0["rel"][1]))
	for a: String in ["tec", "cul", "gov"]:
		if ef0.has(a):
			Saber.juntar(m, a, float(ef0[a]))
	if ef0.has("homens"):
		var eu := m.jogador()
		var n := int(ef0["homens"])
		for u in eu.unidades:
			if u["tipo"] == "lanceiros" and int(u["homens"]) + n <= Tipos.de("lanceiros").homens:
				u["homens"] = int(u["homens"]) + n
				u["max"] = maxi(int(u["max"]), int(u["homens"]))
				n = 0
				break
		if n > 0 and eu.unidades.size() < 9:
			eu.unidades.append({"tipo": "lanceiros", "nome": "Lobos da Vala", "homens": n, "max": Tipos.de("lanceiros").homens})
	m._ev({"tipo": "missao", "ic": Herois.H[id]["ic"], "heroi": id, "fim": true, "texto": m.L(op[2])})
