class_name Guia
extends RefCounted
## O tutorial da campanha: um passo de cada vez, com o que fazer, porquê, e uma seta de ouro a apontar o sítio.

const CAPS := ["Os primeiros passos", "O ouro", "A gente", "O mundo a sério"]

## cap: capítulo · ouro: o que a companhia ganha por aprender
const P := [
	{"id": "mover", "cap": 0, "tit": "Pôr a companhia a andar", "txt": "Usa W A S D. O tempo só passa enquanto andas: quando paras, o mundo espera por ti. Podes pensar à vontade."},
	{"id": "chegar", "cap": 0, "tit": "Entrar em Vale Fundo", "txt": "Segue a seta de ouro até à aldeia e carrega em E para entrar. É nas terras que se arranja gente, comida e trabalho."},
	{"id": "alistar", "cap": 0, "tit": "Arranjar gente", "txt": "Em «Alistar», contrata até seres 25. Pagas uma vez por cada homem. O soldo começa no quarto dia, e em Vale Fundo a gente custa metade nos primeiros dias."},
	{"id": "trabalho", "cap": 0, "tit": "O primeiro trabalho", "txt": "Em «Trabalhos», aceita «Procurados». O papel diz onde foram vistos, a que distância e quanto pagam. Só podes ter um de cada vez."},
	{"id": "vencer", "cap": 0, "tit": "A primeira batalha", "txt": "Segue a seta até ao último sítio onde os viram. Quando os vires, carrega em F para ir direito a eles. Na batalha, alguém te explica as ordens."},
	{"id": "receber", "cap": 0, "ouro": 40, "tit": "Receber a paga", "txt": "Volta a quem te deu o trabalho e entra. Sem voltar não há paga."},
	{"id": "contas", "cap": 1, "ouro": 20, "tit": "Ver para onde vai o ouro", "txt": "Carrega em F3. O livro de contas mostra o que entrou, o que saiu e para quantos dias chega o que tens. Olha para ele antes de contratar mais gente."},
	{"id": "biscate", "cap": 1, "tit": "Ganhar o dia", "txt": "Quando não há trabalho que te sirva, faz um biscate: está em «Trabalhos», uma vez por dia em cada terra. Paga por cabeça e não morre ninguém."},
	{"id": "comprar", "cap": 1, "tit": "Comprar barato", "txt": "Em «Mercado», compra alguma coisa que diga «barato». Leva-a contigo: noutra terra pode valer o dobro."},
	{"id": "visitar", "cap": 1, "tit": "Outra terra", "txt": "Vai a uma povoação onde nunca estiveste. A primeira vez pagam-te as notícias da estrada, e há mais trabalhos na parede."},
	{"id": "vender", "cap": 1, "ouro": 40, "tit": "Vender caro", "txt": "Vende o que trouxeste onde disser «caro», ou onde te derem mais do que pagaste."},
	{"id": "beber", "cap": 2, "tit": "Gente de confiança", "txt": "Abre a companhia (F1) e bebe um copo com alguém. Com três corações, um companheiro usa o seu poder nas batalhas."},
	{"id": "noite", "cap": 2, "tit": "Uma noite à fogueira", "txt": "Quando escurecer, carrega em N para acampar. Os homens acordam com mais ânimo e os companheiros conversam. Andar de noite é arriscado: há emboscadas."},
	{"id": "estudar", "cap": 2, "tit": "Aprender alguma coisa", "txt": "No saber (F4), escolhe o que estudar. Os pontos chegam sozinhos, todos os dias, mas só servem depois de escolheres."},
	{"id": "pano", "cap": 2, "ouro": 40, "tit": "Um estandarte teu", "txt": "Carrega no escudo ao lado do nome da companhia e desenha o teu. Vai na bandeira, nas muralhas e nas túnicas."},
	{"id": "mundo", "cap": 3, "tit": "Ver o mundo", "txt": "Carrega em M. As fronteiras dos reinos, as cidades e as rotas aparecem à medida que exploras."},
	{"id": "rasto", "cap": 3, "tit": "Pegadas grandes", "txt": "Nas povoações fala-se de bichos. Quando ouvires falar de um, segue os sinais no mapa até ao covil dele."},
	{"id": "besta", "cap": 3, "ouro": 60, "tit": "Domar ou matar", "txt": "As bestas não se vendem. Passa as três provas e vem contigo. Mata-a e ficas com um troféu, que ajuda para sempre. Se fores lutar, leva uns 150 homens, com arqueiros."},
	{"id": "terra", "cap": 3, "tit": "Uma terra tua", "txt": "Jura serviço a um reino e vence por ele, ou cerca uma cidade secundária. Uma terra dá renda todos os dias: é ela que paga um exército a sério."},
	{"id": "obra", "cap": 3, "ouro": 100, "tit": "Construir", "txt": "Duplo clique na tua cidade para a governar, e ergue um distrito ou um edifício."},
]


## Em que ponto do capítulo vai.
static func ponto(m: Mundo, k: int) -> String:
	var c := int(P[k]["cap"])
	var n := 0
	var ja := 0
	for q in P.size():
		if int(P[q]["cap"]) == c:
			n += 1
			ja += 1 if q <= k else 0
	return "%s %d/%d" % [m.L(CAPS[c]), ja, n]


static func feito(m: Mundo, id: String) -> bool:
	var eu := m.jogador()
	match id:
		"mover":
			var i: Array = m.gloria.get("ini", [])
			return m.vencidas > 0 or i.is_empty() or (eu != null and Vector2(eu.x, eu.y).distance_to(Vector2(i[0], i[1])) > 110.0)
		"chegar":
			return m.gloria.get("entrou", false)
		"alistar":
			return (eu != null and eu.homens() >= 25) or m.vencidas > 0
		"trabalho":
			return not m.trabalho.is_empty() or m.vencidas > 0
		"vencer":
			return m.vencidas > 0
		"receber":
			return m.gloria.get("pagas", 0) > 0 or m.trabalho.is_empty()
		"contas":
			return m.gloria.get("viu_contas", false)
		"biscate":
			return not (m.gloria.get("biscates", {}) as Dictionary).is_empty()
		"comprar":
			return m.gloria.get("comprou", false)
		"visitar":
			return (m.gloria.get("visitadas", []) as Array).size() >= 2
		"vender":
			return m.gloria.get("vendeu", false)
		"beber":
			return m.gloria.get("mimou", false)
		"pano":
			return m.gloria.has("brasao")
		"noite":
			return not (m.gloria.get("noites", []) as Array).is_empty()
		"estudar":
			return not m.sabidos.is_empty() or m.estudo.values().any(func(v: Variant) -> bool: return String(v) != "")
		"mundo":
			return m.gloria.get("viu_mundo", false)
		"rasto":
			return (m.gloria.get("covis", {}) as Dictionary).values().any(func(e: Dictionary) -> bool: return float(e["longe"]) > 0.0 or int(e["deu"]) > 0 or e["fim"] != "")
		"besta":
			return not (m.gloria.get("trofeus", []) as Array).is_empty() or not Colossos.meus(m).is_empty()
		"terra":
			return not Cidades.minhas(m).is_empty()
		_:
			for i2 in Cidades.minhas(m):
				if not (m.pov[i2]["obra"] as Dictionary).is_empty() or (Vida.tem(m, i2) and not (m.pov[i2]["vida"]["obra"] as Dictionary).is_empty()):
					return true
			return false


static func a_ensinar(m: Mundo) -> bool:
	return not m.gloria.get("sem_guia", false)


## O primeiro passo por fazer, ou -1. O que já se fez fica riscado para sempre.
static func atual(m: Mundo) -> int:
	if not a_ensinar(m):
		return -1
	var fs: Array = m.gloria.get_or_add("guia", [])
	for k in P.size():
		if P[k]["id"] in fs:
			continue
		if feito(m, P[k]["id"]):
			fs.append(P[k]["id"])
			var o := int(P[k].get("ouro", 0))
			if o > 0 and m.jogador() != null:
				Contas.por("outras")
				m.jogador().ouro += o
				m._ev({"tipo": "missao", "ic": "coins", "texto": m.L("Aprendeste uma coisa útil. A companhia fez uma coleta: %d de ouro.") % o})
			continue
		return k
	return -1


static func texto(m: Mundo, k: int) -> String:
	return m.L(P[k]["txt"])


static func onde(m: Mundo, k: int) -> Vector2:
	match String(P[k]["id"]):
		"chegar", "alistar", "trabalho":
			return m.porta(m.pov_de("Vale Fundo"))
		"vencer", "receber":
			return Trabalhos.onde(m, m.trabalho) if not m.trabalho.is_empty() else m.porta(m.pov_de("Vale Fundo"))
		"besta", "rasto":
			return Covis.o_que_se_segue(m)
	return Vector2.INF
