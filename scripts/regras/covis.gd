class_name Covis
extends RefCounted
## Os sítios onde vivem as criaturas que ainda não são de ninguém. Podes lutar com elas, ou dar-lhes de comer até virem atrás de ti.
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
const COMIDA := 40
const VEZES := 3
const PREMIO := 500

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
	return d.get_or_add(str(k), {"deu": 0, "quando": -99.0, "fim": "", "longe": -99.0})


static func vivo(m: Mundo, k: int) -> bool:
	return (m.gloria.get("covis", {}) as Dictionary).get(str(k), {}).get("fim", "") == ""


static func hora(m: Mundo, eu: Hoste) -> void:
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


## Quem ganha a batalha contra uma criatura escolhe o que faz com ela.
static func venceu(m: Mundo, eles: Hoste) -> bool:
	if eles.classe != "covil":
		return false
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
		q["fala"] = m.L("Está no chão, a respirar devagar. Já não tem vontade de lutar com ninguém.")
		o.append(Estrada._op(m.L("Levá-lo contigo."), func() -> void:
			_junta(m, k)
			Estrada._fim(m, m.L("Levanta-se quando lhe estendes a mão. A companhia abre-lhe muito espaço.")), _cabe(m, k), m.L(Tipos.de(b).nome)))
		o.append(Estrada._op(m.L("Ficar com o que ele guardava."), func() -> void:
			e["fim"] = "morto"
			Estrada._ouro(m, PREMIO)
			Estrada._fim(m, m.L("Tinha um monte de moedas, três elmos e uma bota. A bota só tinha uma.")), true, "+%d" % PREMIO))
		return q
	var pode: bool = m.jogador().ouro >= COMIDA and m.hora - float(e["quando"]) >= 20.0
	o.append(Estrada._op(m.L("Dar-lhe de comer (%d de %d).") % [int(e["deu"]), VEZES], func() -> void:
		Estrada._ouro(m, -COMIDA)
		e["deu"] = int(e["deu"]) + 1
		e["quando"] = m.hora
		if int(e["deu"]) >= VEZES and _cabe(m, k):
			_junta(m, k)
			Estrada._fim(m, m.L("Quando te vais embora, ouves passos atrás de ti. Passos grandes."))
		else:
			Estrada._fim(m, m.L("Come tudo e vira-te as costas. Dizem que é bom sinal. Volta amanhã.") if int(e["deu"]) == 1 else m.L("Come tudo e cheira-te as botas. Está quase. Volta amanhã.") if int(e["deu"]) < VEZES else m.L("Come tudo e olha para a companhia. Não há lugar para ele: só levas dois, e nunca dois iguais."))
		, pode, "-%d" % COMIDA if m.hora - float(e["quando"]) >= 20.0 else m.L("Ainda não tem fome")))
	o.append(Estrada._op(m.L("Lutar com ele."), func() -> void:
		m.cena = {}
		var s := Colossos.spec(b)
		s["homens"] = roundi(Colossos.VIDA[b] * 1.5)
		s["max"] = s["homens"]
		var h := Estrada.lutar(m, "Uma criatura", [["levas", 0, 1]], 0, "covil")
		h.nome = m.L(Tipos.de(b).nome)
		h.unidades = [s]
		h.rota = k, true, m.L("Leva pelo menos uns 80 homens")))
	o.append(Estrada._op(m.L("Deixá-lo em paz."), func() -> void: m.cena = {}))
	return q
