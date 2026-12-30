class_name Trofeus
extends RefCounted
## O que fica de uma besta morta: um troféu com um dom para sempre. Domá-la dá a besta, matá-la dá isto. Nunca as duas coisas.
## m.gloria["trofeus"] = [criatura, ...]

const T := {
	"golem": {"nome": "Brasa do golem", "faz": "As armas temperam-se nela. Mais 5% de golpe.", "ef": {"golpe": 0.05}},
	"troll": {"nome": "Moca do troll", "faz": "Ninguém quer pagar menos a quem a traz às costas. Soldos 10% mais baixos.", "ef": {"soldo": -0.10}},
	"minotauro": {"nome": "Corno do minotauro", "faz": "Ouve-se do outro lado do vale. Mais 5 de moral.", "ef": {"moral": 5.0}},
	"escorpiao": {"nome": "Ferrão do escorpião", "faz": "Uma gota em cada lâmina. Mais 6% de golpe.", "ef": {"golpe": 0.06}},
	"leao": {"nome": "Dente do leão de jade", "faz": "Os reis tratam-te por senhor. A amizade ganha-se 20% mais depressa.", "ef": {"relacao": 0.20}},
	"grifo": {"nome": "Penas do grifo", "faz": "Os batedores juram que ajudam. Vês mais longe e andas 5% mais depressa.", "ef": {"vista": 0.12, "marcha": 0.05}},
	"lobo": {"nome": "Lanterna do lobisomem", "faz": "Nunca se apaga. Os companheiros aprendem 20% mais depressa à luz dela.", "ef": {"xp": 0.20}},
	"cogumelo": {"nome": "Chapéu do ancião", "faz": "Faz uma sopa que levanta qualquer um. As feridas saram mais depressa.", "ef": {"cura": 1.0}},
}


static func ef(m: Mundo, chave: String) -> float:
	var s := 0.0
	for b: String in m.gloria.get("trofeus", []):
		s += float((T[b]["ef"] as Dictionary).get(chave, 0.0))
	return s


static func tem(m: Mundo, b: String) -> bool:
	return b in (m.gloria.get("trofeus", []) as Array)


## Devolve o que dizer. Um segundo igual vale ouro, porque o dom não se soma.
static func ganhar(m: Mundo, b: String) -> String:
	if tem(m, b):
		Contas.por("despojos")
		m.jogador().ouro += 400
		return m.L("Já tinhas um troféu destes. Vendes este por 400 de ouro.")
	(m.gloria.get_or_add("trofeus", []) as Array).append(b)
	m._ev({"tipo": "missao", "ic": "laurels", "texto": m.L("Troféu: %s. %s Está na parede, em Família (F7).") % [m.L(T[b]["nome"]), m.L(T[b]["faz"])]})
	return m.L("Ficas com isto: %s. %s") % [m.L(T[b]["nome"]), m.L(T[b]["faz"])]
