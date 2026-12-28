class_name Vidas
extends RefCounted
## Quem és: uma pessoa com nome e cara, que escolheu uma vida. Cada vida tem um princípio, um caminho e um fim,
## e quando acaba (de velhice, de feridas ou porque chega) alguém pega na bandeira e o mundo continua.
##
## m.pessoa = {vida, nome, cara, serviu, contra, idade, desde, cap, esc}. Vazia: campanha livre, sem história.
## m.antes = os que já mandaram, com o que fizeram.

const V := {
	"mercenario": {"nome": "Mercenário", "ic": "broadsword", "arte": "campo", "aberta": true, "faz": "Perdeste uma guerra que não era tua. Voltas para casa a pé, com uma amiga e contas por acertar."},
	"bastardo": {"nome": "Filho bastardo", "ic": "crown", "arte": "salao", "aberta": false, "faz": "O teu pai é rei. Ele sabe, tu sabes, e a rainha também."},
	"mercador": {"nome": "Mercador", "ic": "trade", "arte": "mercado", "aberta": false, "faz": "Uma mula, uma dívida e uma rota que mais ninguém quer fazer."},
	"mago": {"nome": "Mago", "ic": "fire", "arte": "biblioteca", "aberta": false, "faz": "Expulsaram-te da torre. Podes servir um rei ou abrir uma escola."},
	"diplomata": {"nome": "Diplomata", "ic": "shaking-hands", "arte": "templo", "aberta": false, "faz": "Nunca pegaste numa espada. Já acabaste duas guerras e começaste uma."},
	"livre": {"nome": "Campanha livre", "ic": "world", "arte": "estrada", "aberta": true, "faz": "Sem história: dez companheiros, uma bolsa e o mundo inteiro."},
}
const CARAS := [0, 1, 2, 3, 4, 5, 8, 9, 10, 11, 13, 14]
const NOMES := {true: ["Leonor", "Teresa", "Joana", "Marta", "Branca", "Inês"], false: ["Miguel", "Rui", "Afonso", "Simão", "Tiago", "Martim"]}
const VELHO := 60                       ## a partir daqui já se fala nisso
const FIM := 66                         ## a partir daqui, qualquer noite serve
const VITORIAS := 3
const PAGAS := 2
const OURO := 4000

## A guerra que cada reino perdeu: contra quem, e onde.
const PERDEU := {1: [6, "no Portão de Cinza"], 2: [1, "nas neves de Skarn"], 3: [7, "à porta de Porto Mirtos"], 4: [5, "nos areais de Medjara"], 5: [4, "no Posto dos Ventos"], 6: [1, "na Charneca"]}

## Onde andam os companheiros que ainda não te conhecem, e o que te dizem.
const PORAI := {
	"gil": ["Torre de Aldermar", "Preciso de uma história nova. A última que vendi era sobre um nabo."],
	"tome": ["Ponta Ruiva", "Vi-vos chegar ontem. Vocês só chegaram hoje."],
	"inacia": ["Guarda do Vale", "Tens aí três homens a sangrar para dentro das botas. Eu não cobro. Eu ralho."],
	"bento": ["Ponte Velha", "O bispo pediu-me que me fosse embora. Com bons modos e com cães."],
	"zuleima": ["Foz do Corvo", "Tinha um navio. Agora tem-no o mar. Preciso de amigos com madeira."],
	"leonor": ["Atalaia de Ribamar", "Deves catorze moedas ao estalajadeiro e ainda nem jantaste. Precisas de mim."],
	"ursel": ["Korvath", "Procuro trabalho. Sem galinhas."],
	"baltasar": ["Helara", "A ponte que eu fiz caiu. Toda a gente fala da ponte, ninguém fala do rio."],
	"xica": ["Serenna", "Já nos conhecemos. Eu era a velha do cesto."],
}

const CONTOS := {
	"mercenario": {"nome": "Mercenário", "p": [
		{"onde": "campo", "txt": "Combateste três anos por {reino}. No último dia, o teu capitão recebeu ouro do outro lado e abriu-lhes a passagem.", "args": ["reino"], "cam": [60, 110], "ar": "chuva", "quem": [["t", "meu", "lanceiros", 220, 196, "golpe", {}], ["t", "meu", "levas", 200, 206, "golpe", {}], ["t", "meu", "lanceiros", 168, 200, "corpo", {}], ["t", "meu", "pesada", 260, 212, "corpo", {}], ["t", "deles", "pesada", 330, 198, "anda", {"esp": true, "vai": -9.0}], ["t", "deles", "lanceiros", 352, 206, "anda", {"esp": true, "vai": -9.0}], ["t", "deles", "machados", 376, 200, "anda", {"esp": true, "vai": -9.0}], ["t", "deles", "lanceiros", 398, 208, "anda", {"esp": true, "vai": -9.0}], ["t", "deles", "pesada", 420, 202, "anda", {"esp": true, "vai": -9.0}]]},
		{"onde": "campo", "txt": "Chamava-se Valdemar Corvo. Foi-se embora a cavalo. Tu e a Brites foram a pé.", "cam": [130, 190], "ar": "chuva", "quem": [["t", 8, "general", 380, 198, "corre", {"vai": 46.0}], ["t", "meu", "levas", 236, 206, "cansado", {}], ["t", "meu", "pesada", 262, 202, "parado", {}], ["t", "meu", "lanceiros", 176, 210, "corpo", {}], ["t", "meu", "arqueiros", 310, 212, "corpo", {}]]},
		{"onde": "estrada", "txt": "Foram onze dias até casa. A Brites contou as pontes. Foram dezasseis.", "cam": [60, 130], "quem": [["t", "meu", "levas", 200, 208, "anda", {"vai": 14.0}], ["t", "meu", "pesada", 176, 204, "anda", {"vai": 14.0}]]},
		{"onde": "aldeia", "txt": "Vale Fundo tem menos gente do que quando saíste. E tem o Vasco, do moinho, que já fez a mala.", "cam": [100, 100], "quem": [["t", 6, "levas", 312, 200, "brada", {"esp": true}], ["t", "meu", "levas", 172, 206, "anda", {"vai": 8.0}], ["t", "meu", "pesada", 150, 202, "anda", {"vai": 8.0}]]}]},
	# como começam as vidas que ainda não se podem jogar: já se podem ver
	"bastardo": {"nome": "Filho bastardo", "p": [
		{"onde": "salao", "txt": "O teu pai é rei. A tua mãe lavava-lhe as camisas.", "cam": [60, 40], "quem": [["o", "rei", 320, 184, "parado", {}], ["o", "lavadeira", 196, 208, "anda", {"vai": 9.0}], ["t", 6, "pesada", 262, 196, "parado", {}], ["t", 6, "pesada", 384, 196, "parado", {"esp": true}]]},
		{"onde": "aldeia", "txt": "Todos os anos, no teu dia de anos, um cavaleiro deixava uma bolsa à porta. Nunca trazia carta.", "som": [[2.6, "x_moedas", 0.7, 1.0, 0.0]], "cam": [60, 120], "quem": [["t", 6, "cavalaria", 230, 206, "anda", {"vai": 17.0}], ["o", "bastardo", 402, 204, "parado", {"esp": true}]]},
		{"onde": "salao", "txt": "Este ano veio um arauto: o rei está a morrer, e a rainha quer saber ao certo quantos filhos ele tem.", "som": [[0.3, "x_sino", 0.8, 0.8, 2.8], [1.2, "pagina", 0.6, 1.0, 0.0]], "cam": [40, 100], "escuro": 0.34, "quem": [["o", "rainha", 300, 186, "parado", {}], ["t", 6, "retentores", 356, 200, "parado", {"esp": true}], ["t", 6, "pesada", 236, 204, "parado", {}], ["t", 6, "pesada", 420, 204, "parado", {"esp": true}]]},
		{"onde": "falesia", "txt": "Tinhas as bolsas todas por abrir. Abriste-as nessa noite e compraste uma espada.", "som": [[0.4, "x_moedas", 0.9, 1.0, 0.0], [1.6, "lamina", 0.6, 0.9, 0.0]], "cam": [60, 170], "ar": "vento", "quem": [["o", "bastardo", 250, 206, "anda", {"vai": 15.0}]]}]},
	"mercador": {"nome": "Mercador", "p": [
		{"onde": "mercado", "txt": "O teu tio deixou-te uma mula, uma balança e uma dívida.", "som": [[2.6, "x_moedas", 0.5, 0.8, 0.0]], "cam": [100, 60], "quem": [["o", "mula", 330, 206, "parado", {}], ["o", "mercador", 286, 208, "parado", {}], ["t", 7, "corsarios", 430, 204, "parado", {"esp": true}], ["t", 7, "corsarios", 462, 208, "brada", {"esp": true}]]},
		{"onde": "mercado", "txt": "A balança estava viciada. O teu tio não te avisou. Avisaram-te os clientes.", "cam": [60, 150], "quem": [["o", "mula", 400, 206, "corre", {"vai": 34.0}], ["o", "mercador", 350, 208, "corre", {"vai": 34.0}], ["t", 7, "machados", 270, 206, "corre", {"vai": 32.0}], ["t", 7, "levas", 244, 202, "corre", {"vai": 31.0}], ["t", 7, "levas", 226, 210, "corre", {"vai": 33.0}]]},
		{"onde": "deserto", "txt": "Toda a gente vende sal onde há sal. Tu lembraste-te de o levar para onde não há.", "cam": [60, 130], "ar": "areia", "quem": [["o", "mula", 270, 206, "anda", {"vai": 12.0}], ["o", "mercador", 222, 208, "anda", {"vai": 12.0}]]},
		{"onde": "estrada", "txt": "A mula conhecia o caminho. Já lá tinha passado com o teu tio. Das duas vezes, a correr.", "cam": [60, 140], "quem": [["o", "mula", 290, 206, "anda", {"vai": 15.0}], ["o", "mercador", 238, 208, "anda", {"vai": 15.0}]]}]},
	"mago": {"nome": "Mago", "p": [
		{"onde": "biblioteca", "txt": "Eras o melhor aluno da torre. Também eras o único que fazia perguntas.", "som": [[0.8, "pagina", 0.7, 1.0, 1.9]], "cam": [60, 40], "quem": [["o", "mesa", 226, 206, "parado", {}], ["o", "aprendiz", 186, 208, "parado", {}], ["b", "magos", 420, 206, "parado", {"esp": true}]]},
		{"onde": "biblioteca", "txt": "Perguntaste o que havia atrás da porta do fundo. Depois abriste-a.", "cam": [40, 40], "escuro": 0.42, "treme": 1.8, "treme_em": 2.0, "clarao": 0.5, "porta": true, "ar": "esporos", "quem": [["o", "aprendiz", 244, 206, "parado", {}]]},
		{"onde": "torre", "txt": "Foste expulso antes do jantar. A torre ainda deitava fumo.", "cam": [60, 130], "ar": "faiscas", "arde": [310, 86], "quem": [["o", "aprendiz", 390, 208, "anda", {"vai": 12.0}]]},
		{"onde": "penumbra", "txt": "O que saiu da porta vem atrás de ti. Por enquanto, só quer conversar.", "cam": [130, 80], "ar": "pirilampos", "quem": [["b", "lobo", 210, 200, "anda", {"cor": "2c2450", "vai": 9.0}], ["o", "aprendiz", 366, 208, "anda", {"vai": 9.0}]]}]},
	"diplomata": {"nome": "Diplomata", "p": [
		{"onde": "templo", "txt": "Acabaste a tua primeira guerra com um almoço. Durou nove horas e ninguém se quis levantar primeiro.", "cam": [100, 60], "ar": "petalas", "quem": [["o", "mesa", 320, 206, "parado", {}], ["t", 5, "retentores", 270, 206, "parado", {}], ["t", 4, "retentores", 370, 206, "parado", {"esp": true}], ["o", "diplomata", 320, 196, "parado", {}]]},
		{"onde": "salao", "txt": "A segunda acabou num casamento. Os noivos não se falam, mas os exércitos foram para casa.", "som": [[0.2, "x_sino", 0.7, 1.25, 1.1]], "cam": [60, 40], "ar": "petalas", "quem": [["o", "noivo", 298, 196, "parado", {}], ["o", "noiva", 342, 196, "parado", {"esp": true}], ["t", 1, "pesada", 220, 206, "brada", {}], ["t", 2, "pesada", 424, 206, "brada", {"esp": true}], ["o", "diplomata", 180, 210, "parado", {}]]},
		{"onde": "biblioteca", "txt": "Depois enganaste-te numa carta. Escreveste «porco» onde querias escrever «primo».", "som": [[0.8, "pagina", 0.8, 1.0, 0.0], [2.4, "lacre", 0.8, 1.0, 0.0]], "cam": [60, 40], "quem": [["o", "mesa", 320, 206, "parado", {}], ["o", "diplomata", 276, 208, "parado", {}]]},
		{"onde": "campo", "txt": "Há agora dois exércitos num campo por tua causa. Levas uma mesa, duas cadeiras e nenhuma espada.", "cam": [100, 40], "ar": "vento", "quem": [["o", "mesa", 316, 208, "parado", {}], ["o", "diplomata", 316, 198, "parado", {}], ["t", 1, "pesada", 130, 200, "brada", {}], ["t", 1, "lanceiros", 104, 206, "brada", {}], ["t", 1, "pesada", 152, 210, "parado", {}], ["t", 1, "lanceiros", 178, 202, "parado", {}], ["t", 3, "pesada", 500, 200, "brada", {"esp": true}], ["t", 3, "lanceiros", 526, 206, "brada", {"esp": true}], ["t", 3, "pesada", 478, 210, "parado", {"esp": true}], ["t", 3, "falange", 454, 202, "parado", {"esp": true}]]}]},
	"fim_rei": {"nome": "Um lugar à mesa", "p": [
		{"onde": "falesia", "txt": "O rei deu-te uma terra e um lugar à mesa dele. Sentaste-te ao pé da porta, por hábito.", "cam": [180, 210], "ar": "vento", "quem": [["t", 6, "general", 420, 204, "parado", {"esp": true}], ["t", 0, "pesada", 340, 206, "parado", {}], ["t", 0, "lanceiros", 300, 210, "brada", {}]]}]},
	"fim_terra": {"nome": "Muralhas tuas", "p": [
		{"onde": "aldeia", "txt": "Tens terra tua. Quem bate à porta pergunta por ti pelo nome.", "cam": [60, 130], "quem": [["t", 0, "pesada", 250, 206, "parado", {}], ["t", 6, "levas", 300, 202, "brada", {"esp": true}], ["t", 6, "levas", 336, 208, "parado", {"esp": true}]]}]},
	"fim_ouro": {"nome": "Chega", "p": [
		{"onde": "estrada", "txt": "Contaste o ouro três vezes. Chega para nunca mais acordares com uma trompa.", "cam": [90, 140], "quem": [["t", 0, "pesada", 280, 206, "parado", {}], ["t", 0, "levas", 250, 210, "brada", {}]]}]},
	"reforma": {"p": [
		{"onde": "fogueira", "txt": "{velho} encostou a bandeira a uma tenda e disse que já chegava.", "args": ["velho"], "cam": [100, 110], "ar": "pirilampos", "quem": [["t", 0, "machados", 262, 208, "cansado", {}], ["t", 0, "pesada", 384, 208, "parado", {"esp": true}], ["t", 0, "levas", 408, 212, "parado", {"esp": true}]]},
		{"onde": "estrada", "txt": "De manhã, {novo} pegou nela. A companhia foi atrás.", "args": ["novo"], "cam": [80, 150], "quem": [["t", 0, "general", 300, 204, "anda", {"vai": 14.0}], ["t", 0, "pesada", 256, 208, "anda", {"vai": 14.0}], ["t", 0, "lanceiros", 232, 204, "anda", {"vai": 14.0}], ["t", 0, "levas", 208, 210, "anda", {"vai": 14.0}]]}]},
	"velhice": {"p": [
		{"onde": "fogueira", "txt": "{velho} adormeceu ao pé do lume, no meio de uma história, e já não acordou.", "args": ["velho"], "cam": [100, 110], "ar": "pirilampos", "quem": [["t", 0, "machados", 270, 208, "corpo", {}], ["t", 0, "pesada", 384, 208, "cansado", {"esp": true}], ["t", 0, "levas", 408, 212, "cansado", {"esp": true}]]},
		{"onde": "estrada", "txt": "Ninguém ouviu o fim da história. De manhã, {novo} pegou na bandeira.", "args": ["novo"], "cam": [80, 150], "quem": [["t", 0, "general", 300, 204, "anda", {"vai": 14.0}], ["t", 0, "pesada", 256, 208, "anda", {"vai": 14.0}], ["t", 0, "lanceiros", 232, 204, "anda", {"vai": 14.0}]]}]},
	"batalha": {"p": [
		{"onde": "campo", "txt": "{velho} não voltou desta batalha.", "args": ["velho"], "cam": [100, 120], "ar": "chuva", "quem": [["t", 0, "machados", 300, 204, "corpo", {}], ["t", 0, "pesada", 250, 206, "cansado", {}], ["t", 0, "levas", 226, 210, "cansado", {}]]},
		{"onde": "campo", "txt": "{novo} apanhou a bandeira do chão antes que mais alguém a visse caída.", "args": ["novo"], "cam": [120, 150], "ar": "chuva", "quem": [["t", 0, "pesada", 300, 206, "brada", {}], ["t", 0, "levas", 250, 210, "parado", {}], ["t", 0, "lanceiros", 228, 204, "parado", {}]]}]},
}


static func tem(m: Mundo, vida: String = "") -> bool:
	return not m.pessoa.is_empty() and (vida == "" or m.pessoa["vida"] == vida)


## A pessoa no formato que o Rosto sabe pintar.
static func rosto(p: Dictionary) -> Dictionary:
	return {"cara": int(p["cara"]), "eq": {"elmo": 0, "corpo": 0 if p.get("vida", "") != "mercenario" or int(p.get("cap", 0)) < 1 else (1 if int(p.get("cap", 0)) < 3 else 2), "arma": 0, "escudo": 0}, "fer": p.get("fer", []), "suj": 0.0, "vivo": true}


static func e_mulher(cara: int) -> bool:
	return cara in Veteranos.MULHERES


static func idade(m: Mundo) -> int:
	return int(m.pessoa["idade"]) + m.dia() - int(m.pessoa["desde"]) if tem(m) else 0


static func contar(m: Mundo, id: String, dados: Dictionary = {}) -> void:
	m.gloria["conto"] = {"id": id, "dados": dados}


# ---------- começar ----------

static func comecar(m: Mundo, p: Dictionary) -> void:
	var r := int(p["serviu"])
	var c := int(PERDEU[r][0])
	m.pessoa = {"vida": "mercenario", "nome": String(p["nome"]), "cara": int(p["cara"]), "serviu": r, "contra": c, "idade": 24, "desde": m.dia(), "cap": 0, "esc": "", "venc0": 0}
	m.familia["chefe"] = String(p["nome"])
	var eu := m.jogador()
	var casa: Dictionary = m.pov[m.pov_de("Vale Fundo")]
	var o := Vector2(casa["x"], casa["y"])
	# ainda falta um bocado de estrada
	for k in 40:
		var s := o + Vector2.from_angle(0.9 + k * 0.45) * (760.0 - k * 8.0)
		if TerrenoMundo.custo(s.x, s.y) > 0.0 and TerrenoMundo.massa(s.x, s.y) == TerrenoMundo.massa(eu.x, eu.y) and m.povoacao_em(s.x, s.y, 260.0) < 0:
			eu.x = s.x
			eu.y = s.y
			break
	eu.unidades = [{"tipo": "general", "nome": m.L("Tu e a Brites"), "homens": 5, "max": 5}]
	m.gloria["ini"] = [eu.x, eu.y]
	m._pintar_vista(m.explorado, eu.x, eu.y, 1300.0)
	var b: Dictionary = m.herois["brites"]
	b["leal"] = 80.0
	m.herois = {"brites": b}
	m.gloria["porai"] = PORAI.keys()
	m.rival["prox"] = 1.0e9
	m.mudar_relacao(r, 12.0)
	m.mudar_relacao(c, -8.0)
	m.cronica.clear()
	Cronica.nota(m, "partida", "O regresso", "Voltámos a pé, eu e a Brites. O resto da companhia ficou lá. Em Vale Fundo ainda há luz em algumas janelas.")
	m.eventos.clear()
	m._ev({"tipo": "inicio", "texto": m.L("Falta pouco para casa. Vale Fundo é já ali.")})
	contar(m, "mercenario", {"meu": r, "deles": c, "reino": m.L(Mundo.REINOS[r]["curto"])})


# ---------- os capítulos ----------

static func capitulo(m: Mundo) -> Dictionary:
	if not tem(m, "mercenario"):
		return {}
	var p := m.pessoa
	match int(p["cap"]):
		0:
			return {"tit": m.L("Voltar a casa"), "txt": m.L("Vai a Vale Fundo. É lá que vives."), "onde": m.porta(m.pov_de("Vale Fundo"))}
		1:
			return {"tit": m.L("Fazer um nome"), "txt": m.L("Vence %d batalhas (%d feitas) e recebe a paga de %d trabalhos (%d feitos).") % [VITORIAS, mini(VITORIAS, m.vencidas), PAGAS, mini(PAGAS, int(m.gloria.get("pagas", 0)))], "onde": Vector2.INF}
		2:
			var h := m.hoste(int(m.rival.get("hoste", -1)))
			return {"tit": m.L("O homem que vos vendeu"), "txt": m.L("O Valdemar Corvo sabe que estás vivo e anda atrás de ti. Vence-o três vezes (%d feitas).") % mini(3, int(m.rival["eu"])), "onde": Vector2(h.x, h.y) if h != null and h.a_vista else Vector2.INF}
		3:
			match String(p["esc"]):
				"rei":
					return {"tit": m.L("Um lugar à mesa"), "txt": m.L("Jura serviço a um rei, na cidade dele.") if m.jurado <= 0 else m.L("Vence batalhas por %s até te darem uma terra (%d de 5).") % [m.L(Mundo.REINOS[m.jurado]["curto"]), mini(5, m.feitos_por_reino)], "onde": Vector2.INF}
				"terra":
					return {"tit": m.L("Uma terra tua"), "txt": m.L("Fica com duas terras tuas (%d de 2). Podes cercá-las ou ganhá-las.") % mini(2, Cidades.minhas(m).size()), "onde": Vector2.INF}
				"ouro":
					return {"tit": m.L("Pousar a espada"), "txt": m.L("Junta %d de ouro na arca (tens %d).") % [OURO, m.jogador().ouro], "onde": Vector2.INF}
			return {"tit": m.L("E agora?"), "txt": m.L("A Brites quer falar contigo."), "onde": Vector2.INF}
		4:
			return {"tit": m.L("A tua história está feita"), "txt": m.L("Podes continuar, ou passar a bandeira a alguém no livro da companhia, em Família (F7)."), "onde": Vector2.INF}
	return {}


## De quarto em quarto de hora: vê se um capítulo acabou.
static func hora(m: Mundo, eu: Hoste) -> void:
	if not tem(m, "mercenario") or not m.cena.is_empty() or not m.encontro.is_empty() or eu.no_mar or m.gloria.has("conto"):
		return
	var p := m.pessoa
	match int(p["cap"]):
		1:
			if m.vencidas >= VITORIAS and int(m.gloria.get("pagas", 0)) >= PAGAS and eu.em_pov < 0:
				m.cena = {"id": "vida_nome", "p": "ini"}
		2:
			if m.rival["fase"] in ["morto", "amigo"] and eu.em_pov < 0:
				p["cap"] = 3
				m.cena = {"id": "vida_escolha", "p": "ini"}
		3:
			var fez := false
			match String(p["esc"]):
				"rei":
					fez = not m.feudos.is_empty()
				"terra":
					fez = Cidades.minhas(m).size() >= 2
				"ouro":
					fez = eu.ouro >= OURO
				_:
					m.cena = {"id": "vida_escolha", "p": "ini"}
			if fez:
				p["cap"] = 4
				Cronica.nota(m, "jura", m.L(CONTOS["fim_" + String(p["esc"])]["nome"]), m.L(CONTOS["fim_" + String(p["esc"])]["p"][0]["txt"]))
				contar(m, "fim_" + String(p["esc"]))
				m.cena = {"id": "vida_fim", "p": "ini"}


## O Corvo só aparece quando a história chega a ele.
static func rival_espera(m: Mundo) -> bool:
	return tem(m, "mercenario") and int(m.pessoa["cap"]) < 2


## Entrar numa povoação: o Vasco em Vale Fundo, e os companheiros que andam por aí.
static func entrou(m: Mundo, i: int) -> void:
	if not tem(m) or not m.cena.is_empty():
		return
	var nome := String(m.pov[i]["nome"])
	if tem(m, "mercenario") and int(m.pessoa["cap"]) == 0 and nome == "Vale Fundo":
		m.pessoa["cap"] = 1
		m.cena = {"id": "vida_vasco", "p": "ini"}
		return
	for id: String in m.gloria.get("porai", []):
		if PORAI[id][0] == nome and not m.herois.has(id):
			m.cena = {"id": "vida_junta", "p": "ini", "q": id}
			return


## Quem está por conhecer nesta povoação ("" se ninguém): serve para o mapa e para as tabernas o dizerem.
static func porai_em(m: Mundo, i: int) -> String:
	for id: String in m.gloria.get("porai", []):
		if PORAI[id][0] == String(m.pov[i]["nome"]) and not m.herois.has(id):
			return id
	return ""


# ---------- a idade ----------

static func dia(m: Mundo) -> void:
	if not tem(m):
		return
	var a := idade(m)
	if a == VELHO:
		m._ev({"tipo": "familia", "ic": "hourglass", "texto": m.L("Fizeste %d anos. Os joelhos souberam primeiro. Pensa em quem fica com a bandeira.") % a})
	elif a >= FIM and m.cena.is_empty() and m.encontro.is_empty() and m.jogador() != null and not m.jogador().no_mar and m.rng.randf() < 0.12 + 0.05 * (a - FIM):
		m.cena = {"id": "vida_herda", "p": "ini", "como": "velhice"}


## Quem pode pegar na bandeira: [{t, k, nome, cara, idade, quem, traz}]
static func herdeiros(m: Mundo) -> Array:
	var out := []
	var fs: Array = m.familia.get("filhos", [])
	for k in fs.size():
		var f: Dictionary = fs[k]
		if Dinastia.idade(m, f) >= Dinastia.ADULTO and not f.get("fora", false):
			out.append({"t": "filho", "k": k, "nome": f["nome"], "cara": _cara_de(String(f["nome"])), "idade": Dinastia.idade(m, f), "quem": m.L("da tua casa"), "traz": m.L(Dinastia.MESTRES[f["mestre"]]["faz"]) if f["mestre"] != "" else m.L("Ainda ninguém lhe ensinou nada.")})
	var par: Dictionary = m.familia.get("par", {})
	if not par.is_empty():
		out.append({"t": "par", "k": 0, "nome": par["nome"], "cara": _cara_de(String(par["nome"])), "idade": 34, "quem": m.L("com quem casaste"), "traz": m.L("Mais 15 de amizade com %s.") % m.L(Mundo.REINOS[int(par["r"])]["curto"])})
	for v in Veteranos.vivos(m):
		if v.get("vasco", false) and int(v["bat"]) >= 2:
			out.append({"t": "vasco", "k": int(v["id"]), "nome": v["nome"], "cara": int(v["cara"]), "idade": 18 + m.dia(), "quem": m.L("o rapaz do moinho"), "traz": m.L("Mais 5 de moral. A tropa viu-o crescer.")})
	var ids := m.herois.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(m.herois[a]["leal"]) > float(m.herois[b]["leal"]))
	for id: String in ids.slice(0, 3):
		if Herois.apto(m, id):
			out.append({"t": "heroi", "k": id, "nome": Herois.H[id]["nome"], "cara": -1, "idade": 40, "quem": m.L(Herois.H[id]["titulo"]), "traz": m.L("%s Agora a dobrar.") % m.L(Herois.H[id]["hab"][0][1])})
	return out


static func _cara_de(nome: String) -> int:
	var ela := nome in ["Inês", "Mafalda", "Branca", "Violante", "Sancha", "Ilvara", "Runa", "Cássia", "Nefret", "Lian", "Beatriz", "Chiara"]
	var cs := CARAS.filter(func(c: int) -> bool: return e_mulher(c) == ela)
	return cs[absi(nome.hash()) % cs.size()]


## Pode passar a bandeira já? (texto vazio se sim)
static func falta_reforma(m: Mundo) -> String:
	if int(m.pessoa.get("cap", 9)) < 4 and idade(m) < 45:
		return m.L("Acaba a tua história ou chega aos 45 anos.")
	if herdeiros(m).is_empty():
		return m.L("Ainda não há ninguém a quem a passar.")
	return ""


## Alguém pega na bandeira. "como": reforma, velhice ou batalha.
static func passar(m: Mundo, h: Dictionary, como: String) -> void:
	var p := m.pessoa
	var eu := m.jogador()
	m.antes.append({"nome": p["nome"], "cara": p["cara"], "vida": p["vida"], "esc": p.get("esc", ""), "cap": p.get("cap", 0), "idade": idade(m), "dia": m.dia(), "como": como, "vencidas": m.vencidas - int(p.get("venc0", 0)), "terras": Cidades.minhas(m).size(), "ouro": eu.ouro if eu != null else 0, "conselho": -99.0})
	var fa := m.familia
	var dom: Dictionary = fa["dom"]
	match String(h["t"]):
		"filho":
			var f: Dictionary = fa["filhos"][int(h["k"])]
			(fa["filhos"] as Array).remove_at(int(h["k"]))
			if f["mestre"] != "":
				for c: String in Dinastia.MESTRES[f["mestre"]]["ef"]:
					dom[c] = float(dom.get(c, 0.0)) + float(Dinastia.MESTRES[f["mestre"]]["ef"][c])
			fa["par"] = {}
		"par":
			m.mudar_relacao(int(fa["par"]["r"]), 15.0)
			fa["par"] = {}
		"vasco":
			dom["moral"] = float(dom.get("moral", 0.0)) + 5.0
			for v in m.vets:
				if int(v["id"]) == int(h["k"]):
					m.vets.erase(v)
					break
			fa["par"] = {}
		"heroi":
			var ef: Dictionary = Herois.H[h["k"]]["hab"][0][2]
			for c2: String in ef:
				dom[c2] = float(dom.get(c2, 0.0)) + float(ef[c2])
			fa["par"] = {}
	fa["herdeiro"] = 0 if not (fa["filhos"] as Array).is_empty() else -1
	fa["feridas"] = 0
	fa["cura"] = 0.0
	fa["chefe"] = h["nome"]
	m.pessoa = {"vida": "herdeiro", "nome": h["nome"], "cara": int(h["cara"]) if int(h["cara"]) >= 0 else 10, "heroi": h["k"] if h["t"] == "heroi" else "", "serviu": p["serviu"], "contra": p["contra"], "idade": mini(44, int(h["idade"])), "desde": m.dia(), "cap": 9, "esc": "", "venc0": m.vencidas}
	Dinastia._lealdade(m, -4.0 if como == "reforma" else -8.0)
	Cronica.nota(m, "morte" if como != "reforma" else "paz", m.L("Outra mão na bandeira"), m.L({"reforma": "%s pousou a bandeira aos %d anos. %s pegou nela.", "velhice": "%s morreu a dormir, aos %d anos. %s pegou na bandeira.", "batalha": "%s caiu em batalha, aos %d anos. %s pegou na bandeira."}[como]) % [p["nome"], idade_de(m.antes[-1]), h["nome"]])
	m._ev({"tipo": "familia", "ic": "crown", "texto": m.L("%s manda agora na companhia. As terras, o ouro e as dívidas vêm junto.") % h["nome"]})
	contar(m, como, {"velho": p["nome"], "novo": h["nome"]})
	m.cena = {}


static func idade_de(a: Dictionary) -> int:
	return int(a["idade"])


## Quem já mandou e ainda está vivo dá conselhos, de três em três dias.
static func pode_conselho(m: Mundo, k: int) -> bool:
	return m.antes[k]["como"] == "reforma" and m.hora - float(m.antes[k]["conselho"]) >= 72.0


static func conselho(m: Mundo, k: int) -> void:
	if not pode_conselho(m, k):
		return
	m.antes[k]["conselho"] = m.hora
	for a: String in ["tec", "cul", "gov"]:
		Saber.juntar(m, a, 8.0)
	Estrada._animo(m, 3.0)


# ---------- as conversas ----------

static func vasco(m: Mundo) -> Dictionary:
	for v in m.vets:
		if v.get("vasco", false):
			return v
	return {}


static func _entra_vasco(m: Mundo) -> void:
	Estrada._juntar(m, "levas", 6)
	for u in m.jogador().unidades:
		if u["tipo"] == "levas":
			m.gloria["vet_n"] = int(m.gloria.get("vet_n", 0)) + 1
			m.vets.append({"id": m.gloria["vet_n"], "nome": "Vasco do Moinho", "alc": "", "tipo": "levas", "un": Veteranos.uid(m, u), "terra": "Vale Fundo", "vasco": true,
				"cara": 7, "bat": 0, "mata": 0, "fer": [], "eq": {"elmo": 0, "corpo": 0, "arma": 0, "escudo": 0}, "aco": "", "suj": 0.0, "hist": [[m.dia(), m.L("saiu de casa com a mala feita há dois anos")]], "vivo": true, "folga": 0.0})
			return


static func _retrato_vasco() -> Dictionary:
	return {"cara": 7, "eq": {"elmo": 0, "corpo": 0, "arma": 0, "escudo": 0}, "fer": [], "suj": 0.0, "vivo": true}


static func _leal(m: Mundo, id: String, q: float) -> void:
	if m.herois.has(id):
		m.herois[id]["leal"] = clampf(float(m.herois[id]["leal"]) + q, 0.0, 100.0)


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var id := String(c["id"])
	var q := {"cara": 13, "nome": "", "fala": "", "op": []}
	var o: Array = q["op"]
	var op := func(txt: String, faz: Callable, pode: bool = true, nota: String = "") -> void: o.append(Estrada._op(m.L(txt), faz, pode, nota))
	var fim := func(txt: String) -> void: Estrada._fim(m, m.L(txt))
	match id:
		"vida_vasco":
			q["vet"] = _retrato_vasco()
			q["nome"] = m.L("Vasco, do moinho")
			q["fala"] = m.L("A Brites disse que vão precisar de gente. Já falei com o meu pai. Já fiz a mala. Já a desfiz e fiz outra vez. Vêm mais cinco comigo.")
		"vida_junta", "vida_escolha", "vida_fim":
			q["heroi"] = String(c.get("q", "brites" if m.herois.has("brites") else m.herois.keys()[0]))
			q["nome"] = m.L(Herois.H[q["heroi"]]["nome"])
		"vida_nome":
			q["cara"] = 4
			q["nome"] = m.L("Um estalajadeiro")
		"vida_viuva":
			q["cara"] = 5
			q["nome"] = m.L("A mãe do Anselmo")
		"vida_recruta":
			q["cara"] = 15
			q["nome"] = m.L("Um recrutador de %s") % m.L(Mundo.REINOS[int(m.pessoa["contra"])]["curto"])
		"vida_velho":
			q["cara"] = 2
			q["nome"] = m.L("Um soldado do outro lado")
		"vida_campo":
			q["lugar"] = "campo"
			q["nome"] = m.L("Um campo cheio de lanças tortas")
	if c["p"] == "fim":
		q["fala"] = c["txt"]
		op.call("Seguir caminho", func() -> void: m.cena = {})
		return q
	match id:
		"vida_vasco":
			op.call("Quantos anos tens?", func() -> void:
				_entra_vasco(m)
				fim.call("«Dezoito. Quase dezanove.» A Brites olha para ti e encolhe os ombros. O Vasco já está cá fora à espera."))
			op.call("Vens, mas ficas atrás.", func() -> void:
				_entra_vasco(m)
				_leal(m, "brites", 3.0)
				fim.call("Diz que sim três vezes. À saída da aldeia já vai à frente."))
			op.call("Vai para casa, Vasco.", func() -> void:
				_entra_vasco(m)
				fim.call("Abana a cabeça, muito sério, e começa a andar atrás de vocês. Os outros cinco também."))
		"vida_nome":
			q["fala"] = m.L("Então és tu. Esteve cá um homem a perguntar por ti. Capa preta, bom cavalo. Deixou o teu jantar pago e disse que gostava de saber que ainda andas.")
			var segue := func(txt: String) -> void:
				m.pessoa["cap"] = 2
				m.rival["prox"] = m.hora + 10.0
				fim.call(txt)
			op.call("Valdemar Corvo.", func() -> void: segue.call("A Brites empurra o prato para longe. «Não como isto», diz ela. O Vasco come os dois."))
			op.call("Para que lado foi?", func() -> void:
				Estrada._animo(m, 3.0)
				segue.call("«Para o mesmo que tu», diz o estalajadeiro. «Vão os dois sempre para o mesmo lado, não é?»"))
		"vida_junta":
			var h := String(c["q"])
			q["fala"] = m.L(PORAI[h][1])
			op.call("Vem connosco.", func() -> void:
				var n: Dictionary = Herois.novos()[h]
				n["leal"] = 55.0
				m.herois[h] = n
				(m.gloria["porai"] as Array).erase(h)
				m._ev({"tipo": "heroi", "ic": Herois.H[h]["ic"], "texto": m.L("%s juntou-se à companhia. %s") % [m.L(Herois.H[h]["nome"]), m.L(Herois.H[h]["hab"][0][1])]})
				m.cena = {}, true, m.L(Herois.H[h]["titulo"]))
			op.call("Agora não.", func() -> void: m.cena = {})
		"vida_escolha":
			q["fala"] = m.L("Acabou-se o homem e nós ainda cá estamos. Eu não tinha pensado no que vinha a seguir. Pensaste tu?")
			var vai := func(e: String, txt: String) -> void:
				m.pessoa["esc"] = e
				fim.call(txt)
			op.call("Quero um lugar à mesa de um rei.", func() -> void: vai.call("rei", "«Então temos de aprender a comer com garfo», diz a Brites."), true, m.L("Servir um reino até te dar uma terra"))
			op.call("Quero uma terra nossa.", func() -> void: vai.call("terra", "«Com muro», diz a Brites. «E com porta. E a chave fica comigo.»"), true, m.L("Ter duas terras tuas"))
			op.call("Quero juntar ouro e pousar a espada.", func() -> void: vai.call("ouro", "A Brites ri-se tanto que tem de se sentar. Depois vê que falas a sério e senta-se outra vez."), true, m.L("Juntar %d de ouro") % OURO)
		"vida_fim":
			q["fala"] = m.L("Fizemos o que dissemos que íamos fazer. Nunca me tinha acontecido. E agora, ficas ou passas a bandeira a alguém?")
			var hs := herdeiros(m)
			op.call("Passar a bandeira.", func() -> void: m.cena = {"id": "vida_herda", "p": "ini", "como": "reforma"}, not hs.is_empty(), m.L("Escolher quem fica"))
			op.call("Fico mais um pouco.", func() -> void: fim.call("«Eu sabia», diz ela, e vai pôr mais lenha no lume."), true, m.L("Podes passá-la mais tarde, em Família (F7)"))
		"vida_herda":
			q["cara"] = 13
			q["herdar"] = true
			q["nome"] = m.L("Quem fica com a bandeira?")
			q["fala"] = m.L({"reforma": "A companhia está toda à volta do lume, a fingir que não está à espera.", "velhice": "%s não acordou esta manhã. Alguém tem de dizer para onde se vai.", "batalha": "%s não volta a levantar-se. A tropa olha para a bandeira."}[c["como"]])
			if c["como"] != "reforma":
				q["fala"] = String(q["fala"]) % m.pessoa["nome"]
			q["quem"] = herdeiros(m)
			if (q["quem"] as Array).is_empty():
				op.call("Não ficou ninguém.", func() -> void:
					m.cena = {}
					m.gloria["fim"] = true
					m._ev({"tipo": "fim_campanha", "ic": "tombstone", "lado": 1, "texto": m.L("Não ficou ninguém para mandar. A companhia desfez-se numa manhã de chuva.")}))
			elif c["como"] == "reforma":
				op.call("Afinal fico mais um pouco.", func() -> void: m.cena = {})
		"vida_viuva":
			q["fala"] = m.L("Combateste com o meu Anselmo. Vi-os partir lado a lado. Ele não voltou e ninguém me diz nada.")
			op.call("Contar-lhe a verdade: o capitão vendeu-vos.", func() -> void:
				Estrada._animo(m, 5.0)
				fim.call("Fica calada um bocado. Depois pergunta como se chama esse capitão, e diz o nome em voz alta, duas vezes, para não se esquecer."))
			op.call("Dizer que morreu depressa e a rir.", func() -> void:
				Estrada._todos(m, 2.0)
				fim.call("Não era verdade. Ela também não acreditou. Agradeceu na mesma."))
			op.call("Dar-lhe o soldo dele.", func() -> void:
				Estrada._ouro(m, -100)
				_leal(m, "brites", 7.0)
				fim.call("Conta as moedas, devolve-te duas e diz que ele bebia. A Brites não diz nada até à noite."), m.jogador().ouro >= 100, "-100")
		"vida_recruta":
			q["fala"] = m.L("Três anos do lado errado. Acontece aos melhores. Pago-te a dobrar para acabares do lado certo.")
			var a := int(m.pessoa["serviu"])
			var b := int(m.pessoa["contra"])
			op.call("Aceitar o ouro.", func() -> void:
				Estrada._ouro(m, 300)
				m.mudar_relacao(b, 10.0)
				m.mudar_relacao(a, -12.0)
				_leal(m, "brites", -8.0)
				fim.call("A Brites não fala contigo até ao jantar. Ao jantar também não."), true, "+300")
			op.call("Recusar.", func() -> void:
				m.mudar_relacao(a, 4.0)
				_leal(m, "brites", 5.0)
				fim.call("«É pena», diz ele, e escreve qualquer coisa num caderno."))
			op.call("Convencer os homens dele a virem contigo.", func() -> void:
				Estrada._juntar(m, "lanceiros", 14)
				m.mudar_relacao(b, -8.0)
				fim.call("São catorze e estavam fartos dele. O recrutador vai-se embora a pé, porque o burro também ficou."), m.jogador().unidades.size() < 9)
		"vida_velho":
			q["fala"] = m.L("Eu estava naquele campo. Do outro lado. Podes sentar-te, que o lume não tem bandeira.")
			op.call("Sentar-me.", func() -> void:
				Estrada._animo(m, 6.0)
				fim.call("Falam até de madrugada. Ele diz-te que o Corvo recebeu trinta moedas por cada um de vocês e ainda pediu troco."))
			op.call("Convidá-lo para a companhia.", func() -> void:
				Estrada._juntar(m, "pesada", 6)
				fim.call("Vem ele e mais cinco. Um deles acertou-te no ombro há três anos. Pede desculpa e mostra-te o sítio, para confirmar."), m.jogador().unidades.size() < 9)
			op.call("Seguir sem dizer nada.", func() -> void: m.cena = {})
		"vida_campo":
			q["fala"] = m.L("É aqui. Já cresceu erva, mas conheces a colina, o poço e a árvore sem ramos.")
			op.call("Enterrar quem ficou.", func() -> void:
				Estrada._animo(m, 10.0)
				_leal(m, "brites", 8.0)
				Cronica.nota(m, "morte", m.L("As campas"), m.L("Voltámos ao campo onde nos venderam e enterrámos quem lá ficou. A Brites fez as filas direitas."))
				fim.call("Levam a tarde toda. A Brites faz as campas em filas direitas, como eles nunca conseguiam estar."))
			op.call("Procurar a tua espada antiga.", func() -> void:
				var g: Dictionary = m.jogador().unidades[0]
				g["aco"] = int(g.get("aco", 0)) + 1
				fim.call("Está debaixo de um escudo, com ferrugem até ao cabo. A Brites passa a noite a esfregá-la. De manhã corta outra vez."), true, m.L("A tua guarda bate mais forte"))
			op.call("Passar ao largo.", func() -> void: fim.call("Ninguém diz nada durante duas léguas."))
	return q
