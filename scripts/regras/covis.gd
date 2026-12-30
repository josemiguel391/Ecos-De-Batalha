class_name Covis
extends RefCounted
## Os sítios onde vivem as criaturas. Não se compram: ou as domas, com três provas diferentes para cada uma, ou as matas.
## Domar dá-te a besta; matar dá-te um troféu (ver Trofeus). Chega-se lá pelo rasto que contam nas povoações.
## m.gloria["covis"] = {número: {"deu": vezes que lhe deste de comer, "quando": hora da última, "fim": "" | "morto" | "amigo"}}

const C := [
	{"b": "troll", "nome": "A ponte do troll", "x": 5150.0, "y": 2650.0, "fala": "Está sentado em cima de uma ponte que não atravessa nada, com a moca ao colo. Olha para ti e estende a mão."},
	{"b": "golem", "nome": "A estátua quente", "x": 6250.0, "y": 5250.0, "fala": "Está parado no meio da cinza. Há quem diga que é uma estátua. Encostas a mão e tiras logo a mão."},
	{"b": "minotauro", "nome": "O muro deitado", "x": 4300.0, "y": 12350.0, "fala": "Está à sombra de um muro que ele próprio deitou abaixo. Mastiga uma oliveira."},
	{"b": "escorpiao", "nome": "A cova na areia", "x": 15600.0, "y": 11250.0, "fala": "A areia mexe-se. Primeiro vês o ferrão. O resto demora um bocado a chegar."},
	{"b": "grifo", "nome": "O ninho de mastros", "x": 5900.0, "y": 9150.0, "fala": "Fez o ninho com mastros de navio. Está muito vaidoso do ninho."},
	{"b": "leao", "nome": "O pedestal partido", "x": 23500.0, "y": 3150.0, "fala": "Dorme em cima de um pedestal partido. Crescem-lhe cogumelos na juba."},
	{"b": "troll", "nome": "O troll sem ponte", "x": 24100.0, "y": 2350.0, "fala": "Anda à procura de uma ponte há onze anos. Traz pedras debaixo do braço, para o caso de ter de fazer uma."},
	{"b": "golem", "nome": "O golem apagado", "x": 24350.0, "y": 7650.0, "fala": "Está coberto de cinza fria. Quando te chegas, acende um olho. Depois o outro."},
	{"b": "grifo", "nome": "A escada partida", "x": 23900.0, "y": 10400.0, "fala": "Vive no cimo de uma escada que não leva a lado nenhum. Deixa cair ossos em quem passa."},
	{"b": "lobo", "nome": "O guarda-lanternas", "x": 23200.0, "y": 9450.0, "fala": "Há lanternas acesas nas árvores todas. Ao meio está alguém muito grande, a pôr azeite numa delas. Tem as orelhas levantadas."},
	{"b": "cogumelo", "nome": "O mais velho do bosque", "x": 22350.0, "y": 4450.0, "fala": "Pensaste que era mais um cogumelo. Depois abriu os olhos e perguntou-te se sabias que horas eram."},
	{"b": "escorpiao", "nome": "A praia de prata", "x": 22450.0, "y": 13100.0, "fala": "Brilha tanto que um dos teus homens julgou que era um tesouro. Agora está em cima de uma pedra e não desce."},
]
const VEZES := 3
const CACADO := {"escorpiao": 11.0, "minotauro": 7.0}      ## (os outros: 5) sozinha contra muitos: medido para 150 homens com arqueiros ganharem quase sempre
const PREMIO := 300
## O que cada uma quer, por ordem. ["bem", mercadoria, quantos] · ["ouro", quanto] · ["noite"] · ["vitorias", quantas desde a última prova]
const PROVAS := {
	"troll": [["ouro", 60, "Paga a portagem da ponte.", "Conta as moedas três vezes. Diz que tens crédito."], ["bem", "peixe", 5, "Quer peixe. Muito.", "Come o peixe com as espinhas, a pele e o cesto."], ["vitorias", 1, "Só anda com quem ganha. Vence uma batalha e volta.", "Pede-te que lhe contes a batalha. Ri-se nas partes erradas."]],
	"golem": [["bem", "ferro", 3, "Tem uma racha no peito. Traz ferro.", "Mete o ferro no peito como quem põe um botão."], ["noite", "À noite quase se apaga. Volta de noite e fica ao pé dele.", "Passaram a noite calados. De manhã ele ainda ardia."], ["vitorias", 2, "Quer ver se vales a pena. Vence duas batalhas e volta.", "Pousa-te a mão no ombro. O cavalo ajoelha-se."]],
	"minotauro": [["bem", "trigo", 8, "Está cansado de comer oliveiras. Traz trigo.", "Come sem levantar os olhos. Deixa-te um punhado."], ["bem", "vinho", 4, "O rei dele bebia vinho à frente dele e nunca lhe deu nenhum.", "Bebe devagar. Diz a primeira palavra em doze anos: «Mais.»"], ["vitorias", 2, "Não segue quem perde. Vence duas batalhas e volta.", "Olha para as marcas do teu escudo e acena com os cornos."]],
	"escorpiao": [["bem", "peles", 2, "De noite faz frio na areia. Traz peles.", "Leva as peles para dentro da cova e volta com uma às costas."], ["noite", "Só sai do buraco de noite. Vem quando escurecer.", "Dá três voltas à fogueira e senta-se do teu lado."], ["bem", "especiarias", 2, "Os sacerdotes davam-lhe especiarias aos domingos.", "Espirra. É um barulho que ninguém devia ter de ouvir."]],
	"leao": [["bem", "especiarias", 2, "No templo queimavam-lhe incenso. Traz especiarias para o fumo.", "Fecha os olhos e respira fundo. Cai-lhe musgo da juba."], ["noite", "As estátuas só se mexem quando ninguém está a ver. Volta de noite.", "Viraste-te um instante. Quando olhaste, estava dez passos mais perto."], ["vitorias", 2, "Guardava exércitos. Mostra-lhe que tens um: vence duas batalhas.", "Senta-se à frente da tua bandeira, como se fosse uma porta."]],
	"grifo": [["bem", "peixe", 6, "Já comeu as ovelhas todas daqui à volta. Traz peixe.", "Apanha-os no ar. Todos menos um, que era para ti."], ["ouro", 90, "Gosta de coisas que brilham. Atira-lhe moedas.", "Arruma-as no ninho por tamanhos."], ["vitorias", 1, "Quer subir contigo a algum lado. Vence uma batalha e volta.", "Abre as asas por cima da companhia. Metade dos homens deita-se no chão."]],
	"lobo": [["noite", "De dia esconde-se com vergonha. Volta de noite.", "Dá-te uma lanterna para segurar enquanto acende outra."], ["bem", "peles", 3, "Rasgou o casaco todo. Traz peles para o remendar.", "Cose melhor do que tu."], ["noite", "Falta-lhe acender a última. Vai com ele, de noite.", "Ficam os dois a olhar para a luz. Ele deixa de tremer."]],
	"cogumelo": [["bem", "sal", 3, "Diz que a sopa dele nunca sabe a nada. Traz sal.", "Prova, pensa muito tempo e diz: «Ah.»"], ["bem", "trigo", 6, "Quer dar pão aos lenhadores que adormeceram. Traz trigo.", "Fez pão. Ninguém sabe onde é que ele tem o forno."], ["ouro", 40, "Quer pagar-lhes o dia de trabalho que perderam.", "Deixou as moedas em montinhos, ao lado de cada um."]],
}

static var _sitios := {}


## O sítio certo: em terra, onde se passa, e longe das povoações.
static func onde(m: Mundo, k: int) -> Vector2:
	if not _sitios.has(k):
		var o := Vector2(C[k]["x"], C[k]["y"])
		var s := o
		for q in 160:
			var t := o + Vector2.from_angle(q * 2.4) * q * 9.0
			if TerrenoMundo.custo(t.x, t.y) > 0.0 and TerrenoMundo.costa(t.x, t.y) > 60.0 and TerrenoMundo.rio_em(t.x, t.y) < -40 and m.povoacao_em(t.x, t.y, 420.0) < 0:
				s = t
				break
		_sitios[k] = s
	return _sitios[k]


static func estado(m: Mundo, k: int) -> Dictionary:
	var d: Dictionary = m.gloria.get_or_add("covis", {})
	return d.get_or_add(str(k), {"deu": 0, "quando": -99.0, "fim": "", "longe": -99.0, "venc": 0})


static func vivo(m: Mundo, k: int) -> bool:
	return (m.gloria.get("covis", {}) as Dictionary).get(str(k), {}).get("fim", "") == ""


static func hora(m: Mundo, eu: Hoste) -> void:
	seguir(m, eu)
	if eu.no_mar or eu.em_pov >= 0 or not m.cena.is_empty() or not m.encontro.is_empty():
		return
	for k in C.size():
		if not vivo(m, k):
			continue
		var d := onde(m, k).distance_to(Vector2(eu.x, eu.y))
		if d < 130.0 and m.hora > float(estado(m, k)["longe"]):
			estado(m, k)["longe"] = m.hora + 8.0
			m.cena = {"id": "covil", "p": "ini", "k": k}
			return


static func _junta(m: Mundo, k: int) -> void:
	estado(m, k)["fim"] = "amigo"
	var b: String = C[k]["b"]
	m.jogador().unidades.append(Colossos.spec(b))
	var vistos: Array = m.gloria.get_or_add("contos", [])
	if not b in vistos:
		vistos.append(b)
		Vidas.contar(m, b)


static func _cabe(m: Mundo, k: int) -> bool:
	return Colossos.meus(m).size() < Colossos.LEVA and m.jogador().unidades.size() < 9 and not Colossos.meus(m).any(func(u: Dictionary) -> bool: return u["tipo"] == C[k]["b"])


## O que falta para passar esta prova ("" se nada).
static func falta(m: Mundo, k: int) -> String:
	var e := estado(m, k)
	if int(e["deu"]) >= VEZES:
		return "" if _cabe(m, k) else m.L("Não há lugar para ele: só levas dois, e nunca dois iguais.")
	var p: Array = PROVAS[C[k]["b"]][int(e["deu"])]
	if m.hora - float(e["quando"]) < 12.0:
		return m.L("Volta amanhã.")
	match String(p[0]):
		"bem":
			var t := int(m.jogador().carga.get(p[1], 0))
			return "" if t >= int(p[2]) else m.L("%s: tens %d de %d") % [m.L(Comercio.NOMES[p[1]]), t, int(p[2])]
		"ouro":
			return "" if m.jogador().ouro >= int(p[1]) else m.L("Faltam-te moedas.")
		"noite":
			return "" if m.noite_agora() > 0.45 else m.L("Ainda é de dia.")
		_:
			var v := m.vencidas - int(e.get("venc", 0))
			return "" if v >= int(p[1]) else m.L("Vitórias: %d de %d") % [v, int(p[1])]


## Quem ganha a batalha contra uma criatura fica com o troféu.
static func venceu(m: Mundo, eles: Hoste) -> bool:
	if eles.classe != "covil":
		return false
	if eles.rota >= 1000:
		m.cena = {"id": "protetor", "p": "venceu", "i": eles.rota - 1000}
	else:
		m.cena = {"id": "covil", "p": "venceu", "k": eles.rota}
	return true


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var k := int(c["k"])
	var e := estado(m, k)
	var b: String = C[k]["b"]
	var q := {"cara": -1, "bicho": b, "nome": m.L(C[k]["nome"]), "fala": m.L(C[k]["fala"]), "op": []}
	var o: Array = q["op"]
	if c["p"] == "fim":
		q["fala"] = c["txt"]
		o.append(Estrada._op(m.L("Seguir caminho"), func() -> void: m.cena = {}))
		return q
	if c["p"] == "venceu":
		q["fala"] = m.L("Não volta a levantar-se. A companhia fica um bocado calada.")
		o.append(Estrada._op(m.L("Ficar com o troféu."), func() -> void:
			e["fim"] = "morto"
			Contas.por("despojos")
			m.jogador().ouro += PREMIO
			Estrada._fim(m, Trofeus.ganhar(m, b)), true, "+%d" % PREMIO))
		return q
	var n := int(e["deu"])
	var f := falta(m, k)
	if n >= VEZES:
		o.append(Estrada._op(m.L("Vem connosco."), func() -> void:
			_junta(m, k)
			Estrada._fim(m, m.L("Quando te vais embora, ouves passos atrás de ti. Passos grandes.")), f == "", f))
	else:
		var p: Array = PROVAS[b][n]
		q["fala"] += " " + m.L(p[p.size() - 2])
		var dizer: String = {"bem": m.L("Dar-lhe o que pede."), "ouro": m.L("Dar-lhe %d de ouro.") % int(p[1] if p[0] == "ouro" else 0), "noite": m.L("Passar a noite ao pé dele.")}.get(p[0], m.L("Contar-lhe o que fizeste."))
		o.append(Estrada._op(m.L("Domar, prova %d de %d: %s") % [n + 1, VEZES, dizer], func() -> void:
			if p[0] == "bem":
				var cg: Dictionary = m.jogador().carga
				cg[p[1]] = int(cg[p[1]]) - int(p[2])
				if int(cg[p[1]]) <= 0:
					cg.erase(p[1])
			elif p[0] == "ouro":
				m.jogador().ouro -= int(p[1])
			e["deu"] = n + 1
			e["quando"] = m.hora
			e["venc"] = m.vencidas
			if n + 1 >= VEZES and _cabe(m, k):
				_junta(m, k)
				Estrada._fim(m, m.L(p[p.size() - 1]) + " " + m.L("Quando te vais embora, ouves passos atrás de ti. Passos grandes."))
			else:
				Estrada._fim(m, m.L(p[p.size() - 1])), f == "", f))
	var tr: Dictionary = Trofeus.T[b]
	o.append(Estrada._op(m.L("Matá-lo pelo troféu: %s") % m.L(tr["nome"]), func() -> void:
		m.cena = {}
		var s := Colossos.spec(b)
		s["homens"] = Colossos.VIDA[b]
		s["max"] = s["homens"]
		s["cacado"] = CACADO.get(b, 5.0)
		var h := Estrada.lutar(m, "Uma criatura", [["levas", 0, 1]], 0, "covil")
		h.nome = m.L(Tipos.de(b).nome)
		h.unidades = [s]
		h.rota = k, true, m.L("Leva uns 150 homens, com arqueiros")))
	o.append(Estrada._op(m.L("Deixá-lo em paz."), func() -> void: m.cena = {}))
	return q


# ---------- o rasto ----------

## Nas povoações fala-se do que anda por perto. Só se segue um rasto de cada vez.
static func ouvir(m: Mundo, i: int) -> void:
	if m.gloria.has("rasto") or m.dia() < 3 or m.vencidas < 1:
		return
	var de := m.porta(i)
	var k := -1
	var dm := 4600.0
	for q in C.size():
		var o := onde(m, q)
		if vivo(m, q) and int(estado(m, q)["deu"]) == 0 and not m.conhecido(o.x, o.y) and TerrenoMundo.massa(o.x, o.y) == TerrenoMundo.massa(de.x, de.y) and o.distance_to(de) < dm:
			dm = o.distance_to(de)
			k = q
	if k < 0:
		return
	var cam := m.caminho(de, onde(m, k), Mundo._terra_g)
	if cam.is_empty():
		return
	# dois sinais pelo caminho e o covil no fim
	var pts := []
	for f: float in [0.36, 0.7]:
		var p := _a_meio(de, cam, f)
		# nunca dentro de muros nem colado a casas
		for t in 30:
			var q2 := _a_meio(de, cam, clampf(f + (t + 1) * 0.008 * (1 if t % 2 == 0 else -1), 0.05, 0.95))
			if m.povoacao_em(p.x, p.y, 420.0) < 0:
				break
			p = q2
		pts.append([p.x, p.y])
	pts.append([onde(m, k).x, onde(m, k).y])
	m.gloria["rasto"] = {"k": k, "n": 0, "pts": pts, "de": [de.x, de.y]}
	m._ev({"tipo": "missao", "ic": "binoculars", "texto": m.L("Em %s fala-se de pegadas muito grandes, a %s daqui.") % [m.L(m.pov[i]["nome"]), Objetivos.rumo(Vector2(pts[0][0], pts[0][1]) - de)]})


static func _a_meio(de: Vector2, cam: PackedVector2Array, f: float) -> Vector2:
	var tot := 0.0
	var a := de
	for b in cam:
		tot += a.distance_to(b)
		a = b
	var falta_ := tot * f
	a = de
	for b2 in cam:
		var d := a.distance_to(b2)
		if d >= falta_ and d > 0.0:
			return a.lerp(b2, falta_ / d)
		falta_ -= d
		a = b2
	return a


static func rasto_onde(m: Mundo) -> Vector2:
	var q: Dictionary = m.gloria["rasto"]
	var p: Array = q["pts"][int(q["n"])]
	return Vector2(p[0], p[1])


const SINAIS := ["Pegadas do tamanho de um escudo, fundas e frescas. Continuam para %s.", "Uma árvore partida ao meio e um cheiro que ninguém quer descrever. Está perto, a %s."]


static func seguir(m: Mundo, eu: Hoste) -> void:
	if not m.gloria.has("rasto"):
		return
	var q: Dictionary = m.gloria["rasto"]
	if not vivo(m, int(q["k"])) or int(estado(m, int(q["k"]))["longe"]) > 0:
		m.gloria.erase("rasto")
		return
	var n := int(q["n"])
	if n < 2 and rasto_onde(m).distance_to(Vector2(eu.x, eu.y)) < 200.0:
		var a := rasto_onde(m)
		q["n"] = n + 1
		m._ev({"tipo": "missao", "ic": "binoculars", "texto": m.L(SINAIS[n]) % Objetivos.rumo(rasto_onde(m) - a)})


## Para onde vai a seta: o rasto, ou a besta que estás a domar.
static func o_que_se_segue(m: Mundo) -> Vector2:
	if m.gloria.has("rasto"):
		return rasto_onde(m)
	var k := a_domar(m)
	return onde(m, k) if k >= 0 else Vector2.INF


## A besta a meio das provas, ou -1.
static func a_domar(m: Mundo) -> int:
	for q: Variant in m.gloria.get("covis", {}):
		var k := int(str(q))
		if vivo(m, k) and int(estado(m, k)["deu"]) > 0:
			return k
	return -1


## O que falta para a prova que vem a seguir, para o papel dos objetivos.
static func dizer(m: Mundo, k: int) -> String:
	var n := int(estado(m, k)["deu"])
	var f := falta(m, k)
	if n >= VEZES:
		return f if f != "" else m.L("Está pronto para ir contigo.")
	var p: Array = PROVAS[C[k]["b"]][n]
	return m.L("Prova %d de %d.") % [n + 1, VEZES] + " " + m.L(p[p.size() - 2]) + (" (" + f + ")" if f != "" else "")
