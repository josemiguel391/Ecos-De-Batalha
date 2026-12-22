class_name Guia
extends RefCounted
## Os primeiros passos de quem nunca jogou: uma lista curta que se vai riscando sozinha.

const P := [
	["alistar", "Alista 20 homens em Vale Fundo.", "Clica com o direito em Vale Fundo. Na janela, «Alistar»."],
	["trabalho", "Aceita um trabalho.", "Numa povoação, separador «Trabalhos»."],
	["estudar", "Escolhe o que estudar.", "O livro, à esquerda, ou a tecla F3."],
	["vencer", "Vence a tua primeira batalha.", "Procura salteadores do teu tamanho e clica neles com o direito."],
	["terra", "Arranja uma terra tua.", "Jura serviço a um reino e vence por ele, ou cerca uma cidade secundária."],
	["obra", "Constrói alguma coisa numa cidade tua.", "Duplo clique na cidade, para a governar."],
	["gloria", "Escolhe como queres ganhar.", "Os louros, à esquerda, ou a tecla F7."],
]


static func feito(m: Mundo, id: String) -> bool:
	match id:
		"alistar":
			return m.jogador() != null and m.jogador().homens() >= 31
		"trabalho":
			return not m.trabalho.is_empty() or m.vencidas > 2
		"estudar":
			return not m.sabidos.is_empty() or m.estudo.values().any(func(v: Variant) -> bool: return String(v) != "")
		"vencer":
			return m.vencidas > 0
		"terra":
			return not Cidades.minhas(m).is_empty()
		"obra":
			for i in Cidades.minhas(m):
				if not (m.pov[i]["obra"] as Dictionary).is_empty() or (Vida.tem(m, i) and not (m.pov[i]["vida"]["obra"] as Dictionary).is_empty()):
					return true
			return false
		_:
			return m.gloria.get("viu", false)


## O primeiro passo por fazer, ou -1. O que já se fez fica riscado para sempre.
static func atual(m: Mundo) -> int:
	if m.gloria.get("sem_guia", false):
		return -1
	var fs: Array = m.gloria.get_or_add("guia", [])
	for k in P.size():
		if P[k][0] in fs:
			continue
		if feito(m, P[k][0]):
			fs.append(P[k][0])
			continue
		return k
	return -1
