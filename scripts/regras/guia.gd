class_name Guia
extends RefCounted
## O tutorial da campanha: um passo de cada vez, com o que fazer, porquê, e uma seta de ouro a apontar o sítio.

const P := [
	{"id": "mover", "tit": "Pôr a companhia a andar", "txt": "Usa W A S D para levar a companhia. O tempo só passa enquanto andas: quando paras, o mundo espera por ti."},
	{"id": "chegar", "tit": "Entrar em Vale Fundo", "txt": "Segue a seta de ouro até à aldeia. Quando lá estiveres, carrega em E para entrar."},
	{"id": "alistar", "tit": "Arranjar gente", "txt": "No separador «Alistar», contrata 20 homens. Pagas uma vez para os contratar e um soldo pequeno todos os dias."},
	{"id": "trabalho", "tit": "O primeiro trabalho", "txt": "No separador «Trabalhos», aceita «Procurados». São poucos e estão perto. Só podes ter um trabalho de cada vez."},
	{"id": "vencer", "tit": "A primeira batalha", "txt": "Segue a seta até ao bando, ou carrega em F para ir direito a ele. Na batalha, alguém te explica as ordens."},
	{"id": "receber", "tit": "Receber a paga", "txt": "Volta a Vale Fundo e entra. O ouro dos trabalhos é o que paga os soldos no princípio."},
	{"id": "beber", "tit": "Gente de confiança", "txt": "Abre a companhia (F1) e bebe um copo com alguém. Com três corações, um companheiro usa o seu poder nas batalhas."},
	{"id": "pano", "tit": "Um estandarte teu", "txt": "Carrega no escudo ao lado do nome da companhia e desenha o teu. Vai na bandeira, nas muralhas e nas túnicas."},
	{"id": "noite", "tit": "Uma noite à fogueira", "txt": "Quando escurecer, carrega em N para acampar. Os companheiros têm muito que dizer uns dos outros."},
	{"id": "estudar", "tit": "Aprender alguma coisa", "txt": "No saber (F4), escolhe o que estudar. Os pontos chegam sozinhos, todos os dias."},
	{"id": "mundo", "tit": "Ver o mundo", "txt": "Carrega em M. As fronteiras dos reinos, as cidades e as rotas aparecem à medida que exploras."},
	{"id": "terra", "tit": "Uma terra tua", "txt": "Jura serviço a um reino e vence por ele, ou cerca uma cidade secundária. Uma terra dá renda, gente e um sítio onde construir."},
	{"id": "obra", "tit": "Construir", "txt": "Duplo clique na tua cidade para a governar, e ergue um distrito ou um edifício."},
]


static func feito(m: Mundo, id: String) -> bool:
	var eu := m.jogador()
	match id:
		"mover":
			var i: Array = m.gloria.get("ini", [])
			return m.vencidas > 0 or i.is_empty() or (eu != null and Vector2(eu.x, eu.y).distance_to(Vector2(i[0], i[1])) > 110.0)
		"chegar":
			return m.gloria.get("entrou", false)
		"alistar":
			return eu != null and eu.homens() >= 31
		"trabalho":
			return not m.trabalho.is_empty() or m.vencidas > 0
		"vencer":
			return m.vencidas > 0
		"receber":
			return m.gloria.get("pagas", 0) > 0 or m.trabalho.is_empty()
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
	return Vector2.INF
