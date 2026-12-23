class_name Relacoes
extends RefCounted
## O que os reinos pensam uns dos outros. Cada par tem uma opinião feita de razões que se podem ler; quando azeda, há guerra;
## quando aquece, há comércio e alianças. As guerras têm motivo, têm quem as esteja a ganhar, e acabam.
## m.entre["a_b"]: {"raz": [[id, valor, dia]], "trat": "" | "comercio" | "alianca" | "tregua", "ate": hora, "guerra": {} ou {desde, por, quem, pt}}

const GENIO := {1: -8, 2: -4, 3: 4, 4: 2, 5: 6, 6: 0, 7: 8}        ## uns são mais fáceis de aturar do que outros
const PESA := {                      ## razões: [texto, quanto se esbate por dia]
	"fronteira": ["Partilham uma fronteira, e cada um acha que é um bocado mais para lá.", 0.0],
	"antiga": ["Uma guerra antiga de que ninguém sabe o motivo.", 0.0],
	"parentes": ["As duas casas são primas.", 0.0],
	"rota": ["Vivem da mesma rota de comércio.", 0.0],
	"inimigo": ["Têm um inimigo em comum.", 3.0],
	"amigo_dele": ["São amigos de quem lhes faz guerra.", 3.0],
	"sangue": ["Mataram-se há pouco tempo.", 3.5],
	"cidade": ["Tiraram-lhes uma terra.", 2.0],
	"tratado": ["Cumprem o que assinaram.", 0.0],
	"boato": ["Ouviram dizer coisas. Más coisas.", 3.0],
	"festa": ["Beberam juntos à tua custa.", 2.5],
	"insulto": ["Um embaixador riu-se do chapéu errado.", 2.5],
	"presente": ["Um cavalo oferecido, e bom.", 2.5],
	"poder": ["Estão a ficar grandes demais.", 4.0],
	"paz_tua": ["Foste tu que os sentaste à mesma mesa.", 1.5],
}
## Como começa cada par: [razões de nascença]. Quem não está aqui mal se conhece.
const NASCE := {
	"1_6": [["fronteira", -22], ["antiga", -22]], "1_2": [["fronteira", -20], ["rota", 8]], "3_6": [["fronteira", -8], ["parentes", 22]], "4_5": [["antiga", -30], ["fronteira", -18]],
	"3_7": [["rota", 20], ["fronteira", -14]], "4_7": [["rota", 18]], "5_7": [["rota", 22]], "2_6": [["fronteira", -14], ["antiga", -8]], "1_7": [["rota", 10], ["insulto", -16]], "3_4": [["parentes", 16], ["fronteira", -10]],
	"6_7": [["rota", 14]], "2_7": [["rota", 12]], "1_3": [["antiga", -12]], "3_5": [["presente", 10]],
}


static func ch(a: int, b: int) -> String:
	return "%d_%d" % [mini(a, b), maxi(a, b)]


static func iniciar(m: Mundo) -> void:
	for a in range(1, 8):
		for b in range(a + 1, 8):
			var raz := []
			for q: Array in NASCE.get(ch(a, b), []):
				raz.append([q[0], float(q[1]), 1])
			m.entre[ch(a, b)] = {"raz": raz, "trat": "", "ate": 0.0, "guerra": {}}
	for k in m.guerras:
		@warning_ignore("integer_division")
		var e := par(m, k / 16, k % 16)
		if not e.is_empty():
			e["guerra"] = {"desde": 0.0, "por": "antiga", "quem": k % 16, "pt": 0.0}


static func par(m: Mundo, a: int, b: int) -> Dictionary:
	if m.entre.is_empty():
		iniciar(m)
	return m.entre.get(ch(a, b), {})


static func opiniao(m: Mundo, a: int, b: int) -> float:
	var e := par(m, a, b)
	if e.is_empty():
		return 0.0
	var v := float(GENIO[a]) + float(GENIO[b])
	for q: Array in e["raz"]:
		v += float(q[1])
	return clampf(v, -100.0, 100.0)


## A razão que mais pesa, para bem ou para mal.
static func porque(m: Mundo, a: int, b: int) -> String:
	var e := par(m, a, b)
	var mal := opiniao(m, a, b) < 0.0
	var melhor: Array = []
	for q: Array in e.get("raz", []):
		if (float(q[1]) < 0.0) == mal and (melhor.is_empty() or absf(q[1]) > absf(melhor[1])):
			melhor = q
	return m.L(PESA[melhor[0]][0]) if not melhor.is_empty() else m.L("Mal se conhecem.")


static func juntar(m: Mundo, a: int, b: int, id: String, v: float) -> void:
	var e := par(m, a, b)
	if e.is_empty():
		return
	for q: Array in e["raz"]:
		if q[0] == id:
			q[1] = clampf(float(q[1]) + v, -60.0, 60.0)
			q[2] = m.dia()
			return
	(e["raz"] as Array).append([id, v, m.dia()])


static func em_guerra(m: Mundo, a: int, b: int) -> bool:
	return m.guerras.has(mini(a, b) * 16 + maxi(a, b))


static func guerras_de(m: Mundo, r: int) -> int:
	var n := 0
	for o in range(1, 8):
		if o != r and em_guerra(m, r, o):
			n += 1
	return n


## a declara guerra a b. "por" é a razão (id em PESA). Os aliados de b podem vir em socorro.
static func guerra(m: Mundo, a: int, b: int, por: String, calado: bool = false) -> void:
	if a == b or a < 1 or b < 1 or a > 7 or b > 7 or em_guerra(m, a, b):
		return
	var e := par(m, a, b)
	m.guerras.append(mini(a, b) * 16 + maxi(a, b))
	e["trat"] = ""
	e["guerra"] = {"desde": m.hora, "por": por, "quem": a, "pt": 0.0}
	juntar(m, a, b, "sangue", -12.0)
	if not calado:
		m._ev({"tipo": "guerra", "lado": 1, "ic": "crossed-swords", "texto": m.L("%s declarou guerra a %s! %s") % [m.L(Mundo.REINOS[a]["nome"]), m.L(Mundo.REINOS[b]["nome"]), m.L(PESA[por][0])]})
	for o in range(1, 8):
		if o == a or o == b:
			continue
		if par(m, o, b)["trat"] == "alianca" and not em_guerra(m, o, a) and m.rng.randf() < 0.75:
			if par(m, o, a)["trat"] == "alianca":
				par(m, o, a)["trat"] = ""
			m.guerras.append(mini(o, a) * 16 + maxi(o, a))
			par(m, o, a)["trat"] = ""
			par(m, o, a)["guerra"] = {"desde": m.hora, "por": "amigo_dele", "quem": o, "pt": 0.0}
			m._ev({"tipo": "guerra", "lado": 1, "ic": "crossed-swords", "texto": m.L("%s honrou a aliança e entrou na guerra ao lado de %s.") % [m.L(Mundo.REINOS[o]["nome"]), m.L(Mundo.REINOS[b]["curto"])]})


static func paz(m: Mundo, a: int, b: int, tua: bool = false) -> void:
	var k := mini(a, b) * 16 + maxi(a, b)
	if not m.guerras.has(k):
		return
	m.guerras.erase(k)
	var e := par(m, a, b)
	var pt := float((e["guerra"] as Dictionary).get("pt", 0.0))
	e["guerra"] = {}
	e["trat"] = "tregua"
	e["ate"] = m.hora + 24.0 * 3.0
	if tua:
		juntar(m, a, b, "paz_tua", 26.0)
	var txt := m.L("%s e %s fizeram as pazes.") % [m.L(Mundo.REINOS[a]["nome"]), m.L(Mundo.REINOS[b]["nome"])]
	if absf(pt) > 3.0 and not tua:
		var ganhou := mini(a, b) if pt > 0.0 else maxi(a, b)
		txt += " " + m.L("%s ditou as condições.") % m.L(Mundo.REINOS[ganhou]["curto"])
	m._ev({"tipo": "paz", "ic": "shaking-hands", "texto": txt})


## Uma hoste de "a" bateu uma de "b", ou tomou-lhe uma terra: a guerra pende.
static func pesou(m: Mundo, a: int, b: int, q: float, terra: bool = false) -> void:
	if a < 1 or b < 1 or a > 7 or b > 7:
		return
	juntar(m, a, b, "cidade" if terra else "sangue", -14.0 if terra else -4.0)
	var e := par(m, a, b)
	if not (e["guerra"] as Dictionary).is_empty():
		e["guerra"]["pt"] = float(e["guerra"]["pt"]) + (q if a < b else -q)


static func cidades(m: Mundo, r: int) -> int:
	var n := 0
	for p in m.pov:
		if int(p["lado"]) == r and p["tipo"] != "aldeia":
			n += 1
	return n


## Quatro vezes por dia: as razões esbatem-se, os inimigos dos inimigos aproximam-se, e às vezes alguém faz uma asneira.
static func passo(m: Mundo) -> void:
	for a in range(1, 8):
		for b in range(a + 1, 8):
			var e := par(m, a, b)
			for k in range((e["raz"] as Array).size() - 1, -1, -1):
				var q: Array = e["raz"][k]
				var d := float(PESA[q[0]][1]) * 0.25
				if d > 0.0:
					q[1] = move_toward(float(q[1]), 0.0, d)
					if absf(q[1]) < 0.5:
						(e["raz"] as Array).remove_at(k)
			if e["trat"] == "tregua" and m.hora > float(e["ate"]):
				e["trat"] = ""
			# inimigos em comum aproximam; amigos do inimigo afastam
			for o in range(1, 8):
				if o == a or o == b:
					continue
				if em_guerra(m, a, o) and em_guerra(m, b, o):
					juntar(m, a, b, "inimigo", 2.2)
				elif (em_guerra(m, a, o) and par(m, b, o)["trat"] == "alianca") or (em_guerra(m, b, o) and par(m, a, o)["trat"] == "alianca"):
					juntar(m, a, b, "amigo_dele", -2.4)
	# quem cresce demais mete medo aos outros
	for r in range(1, 8):
		if cidades(m, r) >= 8:
			for o2 in range(1, 8):
				if o2 != r:
					juntar(m, r, o2, "poder", -1.6)
	_guerras(m)
	if m.rng.randf() < 0.30:
		_acaso(m)


static func _guerras(m: Mundo) -> void:
	# acabar: o cansaço, ou quando uma das partes já não tem dúvidas
	for k in m.guerras.duplicate():
		@warning_ignore("integer_division")
		var a: int = k / 16
		var b: int = k % 16
		var g: Dictionary = par(m, a, b)["guerra"]
		if g.is_empty():
			par(m, a, b)["guerra"] = {"desde": m.hora, "por": "antiga", "quem": a, "pt": 0.0}
			continue
		var dias := (m.hora - float(g["desde"])) / 24.0
		if m.rng.randf() < clampf((dias - 2.5) * 0.014 + absf(float(g["pt"])) * 0.012, 0.0, 0.2):
			paz(m, a, b)
	# começar: a opinião está no chão e ninguém anda já a braços com duas guerras
	if m.guerras.size() >= 5:
		return
	var pior := []
	for a2 in range(1, 8):
		for b2 in range(a2 + 1, 8):
			var v := opiniao(m, a2, b2)
			if v < -26.0 and not em_guerra(m, a2, b2) and par(m, a2, b2)["trat"] != "tregua" and guerras_de(m, a2) < 2 and guerras_de(m, b2) < 2:
				pior.append([v, a2, b2])
	pior.sort()
	for q: Array in pior.slice(0, 2):
		if m.rng.randf() < (-float(q[0]) - 18.0) * 0.009:
			var de: int = q[1] if m.rng.randf() < 0.5 else q[2]
			var por := "fronteira"
			var forte := 0.0
			for z: Array in par(m, q[1], q[2])["raz"]:
				if float(z[1]) < forte:
					forte = z[1]
					por = z[0]
			guerra(m, de, q[2] if de == q[1] else q[1], por)
			return


## Uma coisa que acontece entre dois reinos quaisquer.
static func _acaso(m: Mundo) -> void:
	var a := m.rng.randi_range(1, 7)
	var b := m.rng.randi_range(1, 7)
	if a == b or em_guerra(m, a, b):
		return
	var e := par(m, a, b)
	var v := opiniao(m, a, b)
	var na := m.L(Mundo.REINOS[a]["curto"])
	var nb := m.L(Mundo.REINOS[b]["curto"])
	var ali := 0
	for o in range(1, 8):
		if o != a and par(m, a, o)["trat"] == "alianca":
			ali += 1
		if o != b and par(m, b, o)["trat"] == "alianca":
			ali += 1
	if v > 42.0 and e["trat"] == "comercio" and ali < 2:
		e["trat"] = "alianca"
		juntar(m, a, b, "tratado", 14.0)
		m._ev({"tipo": "aliados", "ic": "crown", "texto": m.L("%s e %s assinaram uma aliança. Quem mexer num mexe nos dois.") % [na, nb]})
	elif v > 22.0 and e["trat"] == "":
		e["trat"] = "comercio"
		juntar(m, a, b, "tratado", 8.0)
		m._ev({"tipo": "dinheiro", "ic": "trade", "texto": m.L("%s e %s abriram as estradas aos mercadores um do outro.") % [na, nb]})
	elif v < -5.0 and e["trat"] in ["comercio", "alianca"]:
		e["trat"] = ""
		juntar(m, a, b, "insulto", -10.0)
		m._ev({"tipo": "guerra", "lado": 1, "ic": "scroll-quill", "texto": m.L("%s rasgou o tratado com %s à frente do embaixador.") % [na, nb]})
	elif m.rng.randf() < (0.6 if v < 10.0 else 0.35):
		juntar(m, a, b, "insulto", -m.rng.randf_range(10.0, 20.0))
		m._ev({"tipo": "guerra", "lado": 1, "ic": "drama-masks", "longe": true, "texto": m.L(["O embaixador de %s riu-se do chapéu do rei de %s. O chapéu era a coroa.", "Caçadores de %s apanharam um veado. O veado era de %s, e o rei contava-os.", "Um casamento entre %s e %s acabou à pancada antes do bolo.", "%s devolveu um presente a %s. Ainda dentro do embrulho."][m.rng.randi() % 4]) % [na, nb]})
	else:
		juntar(m, a, b, "presente", m.rng.randf_range(10.0, 20.0))
		m._ev({"tipo": "dinheiro", "ic": "laurels", "longe": true, "texto": m.L(["%s mandou médicos a %s, por causa da febre. Agora têm todos a mesma febre, mas são amigos.", "O rei de %s perdeu às cartas com o de %s e pagou a rir.", "%s ofereceu um cavalo a %s. Um cavalo bom, por uma vez."][m.rng.randi() % 3]) % [na, nb]})


# ---------- o que podes fazer ----------

static func custo_paz(m: Mundo, a: int, b: int) -> int:
	return 250 + roundi(maxf(0.0, -opiniao(m, a, b)) * 5.0)


## O que falta para os sentares à mesa ("" se nada).
static func falta_paz(m: Mundo, a: int, b: int) -> String:
	if not em_guerra(m, a, b):
		return m.L("Não estão em guerra.")
	for r: int in [a, b]:
		if m.relacao[r] < 10.0:
			return m.L("%s não confia em ti o suficiente (precisas de 10).") % m.L(Mundo.REINOS[r]["curto"])
	if m.jogador().ouro < custo_paz(m, a, b):
		return m.L("Custa %d de ouro.") % custo_paz(m, a, b)
	return ""


static func mediar(m: Mundo, a: int, b: int) -> bool:
	if falta_paz(m, a, b) != "":
		return false
	m.jogador().ouro -= custo_paz(m, a, b)
	paz(m, a, b, true)
	m.mudar_relacao(a, 8.0)
	m.mudar_relacao(b, 8.0)
	Saber.juntar(m, "gov", 12.0)
	return true


static func falta_festa(m: Mundo, a: int, b: int) -> String:
	if em_guerra(m, a, b):
		return m.L("Estão em guerra: só a paz os senta à mesa.")
	return "" if m.jogador().ouro >= 180 else m.L("Custa %d de ouro.") % 180


static func festa(m: Mundo, a: int, b: int) -> void:
	if falta_festa(m, a, b) != "":
		return
	m.jogador().ouro -= 180
	juntar(m, a, b, "festa", 18.0)
	m.mudar_relacao(a, 2.0)
	m.mudar_relacao(b, 2.0)


static func falta_boato(m: Mundo, _a: int, _b: int) -> String:
	if not Espias.pode(m):
		return m.L("A Xica não está em condições.")
	return "" if m.jogador().ouro >= 120 else m.L("Custa %d de ouro.") % 120


## A Xica põe um boato a correr. Pode correr mal.
static func boato(m: Mundo, a: int, b: int) -> bool:
	if falta_boato(m, a, b) != "":
		return false
	m.jogador().ouro -= 120
	Herois.aprender_um(m, "xica", 12.0)
	if m.rng.randf() < Cartas.hipotese(m):
		juntar(m, a, b, "boato", -24.0)
		m._ev({"tipo": "espia", "ic": "drama-masks", "texto": m.L("O boato já corre. %s e %s deixaram de se cumprimentar.") % [m.L(Mundo.REINOS[a]["curto"]), m.L(Mundo.REINOS[b]["curto"])]})
		return true
	m.herois["xica"]["ferido"] = 2.0
	m.mudar_relacao(a, -10.0)
	m.mudar_relacao(b, -10.0)
	juntar(m, a, b, "inimigo", 8.0)
	m._ev({"tipo": "espia", "ic": "drama-masks", "lado": 1, "texto": m.L("Perceberam que o boato era teu. Agora têm uma coisa em comum: tu.")})
	return false
