class_name Protetores
extends RefCounted
## Algumas capitais têm um monstro que as defende. O que lhe acontece na batalha fica: pode sair ferido ou morrer.
## Se ficar vivo quando a cidade cai, ou aceita o novo dono, ou luta até ao fim.
## m.gloria["protetores"] = {cidade: {"vida": quanto lhe resta, "fim": "" | "morto" | "teu"}}

const P := {
	"Korvath": {"b": "golem", "nome": "O Forno", "fala": "Está sentado na praça, no meio das cinzas da forja. Levanta-se. Afinal não estava sentado."},
	"Skjoldheim": {"b": "troll", "nome": "O Avô Bertil", "fala": "Põe-se à frente da casa do rei. Diz que mora ali há mais tempo do que a casa."},
	"Helara": {"b": "minotauro", "nome": "O Inquilino", "fala": "Saiu do labirinto quando ouviu o barulho. Olha para a tua bandeira como quem olha para uma porta fechada."},
	"Shenhai": {"b": "leao", "nome": "Dona Jade", "fala": "Desceu do pedestal pela segunda vez na vida. Da primeira, o inimigo não ficou para contar."},
	"Nefaris": {"b": "escorpiao", "nome": "Sua Santidade", "fala": "Os sacerdotes fugiram todos. Ele ficou, com o ouro a brilhar na carapaça."},
	"Torre de Aldermar": {"b": "grifo", "nome": "O Marquês", "fala": "Está no telhado mais alto. Tem na boca a bandeira que lá puseste há cinco minutos."},
}


static func de(m: Mundo, i: int) -> Dictionary:
	return P.get(String(m.pov[i]["nome"]), {})


static func estado(m: Mundo, i: int) -> Dictionary:
	var n := String(m.pov[i]["nome"])
	return (m.gloria.get_or_add("protetores", {}) as Dictionary).get_or_add(n, {"vida": cheio(P[n]["b"]), "fim": ""})


static func cheio(b: String) -> int:
	return roundi(Colossos.VIDA[b] * 1.25)


## Há protetor vivo, e está do lado de quem manda na cidade?
static func ha(m: Mundo, i: int) -> bool:
	if de(m, i).is_empty():
		return false
	var e := estado(m, i)
	return e["fim"] != "morto" and int(e["vida"]) > 0 and (e["fim"] == "teu") == Cidades.e_tua(m, i)


static func unidade(m: Mundo, i: int) -> Dictionary:
	var p := de(m, i)
	var s := Colossos.spec(p["b"])
	s["nome"] = m.L(p["nome"])
	s["max"] = cheio(p["b"])
	s["homens"] = clampi(int(estado(m, i)["vida"]), 1, int(s["max"]))
	s["protege"] = true
	return s


## Depois de uma batalha com a guarnição: quanto lhe ficou. Devolve se morreu agora.
static func ficou(m: Mundo, i: int, h: Hoste, venceste: bool) -> bool:
	var lutou := int(m.gloria.get("prot_luta", -1)) == i
	m.gloria.erase("prot_luta")
	for u: Dictionary in h.unidades:
		if u.get("protege", false):
			var e := estado(m, i)
			e["vida"] = int(u["homens"])
			if int(e["vida"]) <= 0:
				morre(m, i, venceste)
				return true
			if int(e["vida"]) < int(u["max"]) * 0.6:
				m._ev({"tipo": "beira", "ic": "shield", "texto": m.L("%s saiu ferido da batalha.") % m.L(de(m, i)["nome"])})
			return false
	# se já nem vem na lista, é porque morreu
	if ha(m, i) and lutou:
		morre(m, i, venceste)
		return true
	return false


static func morre(m: Mundo, i: int, venceste: bool) -> void:
	var e := estado(m, i)
	e["vida"] = 0
	e["fim"] = "morto"
	m._ev({"tipo": "beira", "ic": "shield", "grande": false, "texto": m.L("%s morreu a defender %s.") % [m.L(de(m, i)["nome"]), m.L(m.pov[i]["nome"])]})
	if venceste:
		Trofeus.ganhar(m, de(m, i)["b"])


## A cidade passou a ser tua e ele está vivo: quem está muito ferido cede mais vezes; quem está inteiro quase nunca.
static func conquistada(m: Mundo, i: int) -> void:
	if de(m, i).is_empty() or estado(m, i)["fim"] != "" or int(estado(m, i)["vida"]) <= 0:
		return
	var parte := float(estado(m, i)["vida"]) / cheio(de(m, i)["b"])
	m.cena = {"id": "protetor", "p": "aceita" if m.rng.randf() > 0.30 + parte * 0.55 else "recusa", "i": i}


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var i := int(c["i"])
	var p := de(m, i)
	var q := {"cara": -1, "bicho": p["b"], "nome": m.L(p["nome"]), "fala": m.L(p["fala"]), "op": []}
	var o: Array = q["op"]
	match String(c["p"]):
		"fim":
			q["fala"] = c["txt"]
			o.append(Estrada._op(m.L("Seguir caminho"), func() -> void: m.cena = {}))
		"aceita":
			q["fala"] = m.L(p["fala"]) + " " + m.L("Depois senta-se outra vez. Quem manda mudou, a casa é a mesma.")
			o.append(Estrada._op(m.L("Deixá-lo guardar a cidade."), func() -> void:
				estado(m, i)["fim"] = "teu"
				Estrada._fim(m, m.L("Vai defender %s por ti. As feridas saram com o tempo.") % m.L(m.pov[i]["nome"]))))
		"venceu":
			q["fala"] = m.L("Caiu à porta da casa que guardava. Os teus homens tiraram o elmo sem ninguém mandar.")
			o.append(Estrada._op(m.L("Enterrá-lo com honras."), func() -> void:
				estado(m, i)["fim"] = "morto"
				estado(m, i)["vida"] = 0
				Estrada._fim(m, Trofeus.ganhar(m, p["b"]))))
		_:
			q["fala"] = m.L(p["fala"]) + " " + m.L("Não quer ser teu. Vai lutar até ao fim.")
			o.append(Estrada._op(m.L("Acabar com isto."), func() -> void:
				m.cena = {}
				var h := Estrada.lutar(m, "O protetor", [["levas", 0, 1]], 0, "covil")
				h.nome = m.L(p["nome"])
				var s := unidade(m, i)
				s["cacado"] = Covis.CACADO.get(p["b"], 5.0)
				h.unidades = [s]
				h.rota = 1000 + i))
	return q


## Saram devagar.
static func dia(m: Mundo) -> void:
	for n: String in m.gloria.get("protetores", {}):
		var e: Dictionary = m.gloria["protetores"][n]
		if e["fim"] != "morto" and int(e["vida"]) > 0:
			e["vida"] = mini(cheio(P[n]["b"]), int(e["vida"]) + 7)


## Uma linha para a janela da cidade ("" se não tem).
static func dizer(m: Mundo, i: int) -> String:
	var p := de(m, i)
	if p.is_empty():
		return ""
	var e := estado(m, i)
	if e["fim"] == "morto":
		return m.L("%s guardava esta cidade. Morreu, e ninguém tomou o lugar dele.") % m.L(p["nome"])
	var parte := int(100.0 * int(e["vida"]) / cheio(p["b"]))
	return m.L("Protetor: %s, %s. %s") % [m.L(p["nome"]), m.L(Tipos.de(p["b"]).nome).to_lower(), m.L("Está inteiro.") if parte >= 95 else m.L("Está ferido (%d%% da força).") % parte]
