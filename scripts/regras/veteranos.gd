class_name Veteranos
extends RefCounted
## Os soldados que ficam: têm nome, ganham alcunha, perdem olhos e orelhas, apanham armas melhores, sujam-nas,
## e um dia não voltam. Vivem em Mundo.vets; cada um está agarrado a uma unidade pelo número dela ("uid").

const MAX := 12                          ## quantos vivos ao mesmo tempo
const POR_UNIDADE := 3
const NOMES_H := ["Zé Fagundes", "Tonho da Serra", "Rui Bacalhau", "Martim Ferro", "Bernardo Couve", "Vasco Tição", "Adão Pinheiro", "Simão Rolha", "Lopo Carriço", "Nuno Gaivota", "Pêro Sardinha", "Estêvão Bolota", "Gaspar Nabo", "Duarte Caruncho", "Inácio Loureiro", "Abel Pedreira", "Tibúrcio Melro", "Crispim Vale"]
const NOMES_M := ["Joana Fagulha", "Catarina Seixo", "Brízida Lontra", "Marta Urtiga", "Leocádia Ponte", "Teresa Malho", "Águeda Raposo", "Luzia Picanço", "Domingas Freixo", "Sancha Cardo", "Violante Rocha", "Eufrásia Pomba"]
const MULHERES := [2, 5, 8, 11, 13, 15]      ## que caras são de mulher

## Alcunhas: como se ganham e o que dizem.
const ALC := {
	"olho": ["Zarolho", "Zarolha"], "perna": ["Coxo", "Coxa"], "orelha": ["Meia-Orelha", "Meia-Orelha"], "nariz": ["Nariz Torto", "Nariz Torto"], "mao": ["Três Dedos", "Três Dedos"],
	"cavalos": ["Mata-Cavalos", "Mata-Cavalos"], "bandeira": ["Rasga-Bandeiras", "Rasga-Bandeiras"], "noite": ["Coruja", "Coruja"], "lama": ["Pé-na-Lama", "Pé-na-Lama"], "muro": ["Trepa-Muros", "Trepa-Muros"],
	"vidas": ["Sete Vidas", "Sete Vidas"], "so": ["o Último", "a Última"], "flecha": ["Olho de Falcão", "Olho de Falcão"], "velho": ["Osso Duro", "Osso Duro"], "mata": ["Ceifeiro", "Ceifeira"], "dragao": ["Queimado", "Queimada"], "torneio": ["Campeão", "Campeã"],
}
const FERIDAS := {
	"cicatriz": {"nome": "Uma cicatriz na testa", "conta": "ficou com a testa aberta de um lado ao outro", "peso": 5, "golpe": 0.0, "moral": 0.5},
	"cara": {"nome": "Um corte na cara", "conta": "levou um corte na cara que nunca mais o deixou sorrir direito", "peso": 4, "golpe": 0.0, "moral": 0.5},
	"orelha": {"nome": "Perdeu uma orelha", "conta": "perdeu uma orelha e diz que era a que ouvia pior", "peso": 3, "golpe": 0.0, "moral": 0.0},
	"nariz": {"nome": "Nariz partido", "conta": "partiu o nariz, e ninguém o soube endireitar", "peso": 3, "golpe": 0.0, "moral": 0.0},
	"olho": {"nome": "Perdeu um olho", "conta": "perdeu um olho", "peso": 3, "golpe": -0.01, "moral": 1.5},
	"perna": {"nome": "Coxeia", "conta": "ficou a coxear", "peso": 2, "golpe": -0.01, "moral": 0.5},
	"mao": {"nome": "Perdeu dois dedos", "conta": "deixou dois dedos no campo", "peso": 2, "golpe": -0.01, "moral": 0.5},
}
const PECAS := {
	"elmo": ["Sem elmo", "Elmo de nasal", "Elmo fechado", "Elmo de capitão"],
	"corpo": ["Túnica remendada", "Cota de malha", "Couraça", "Couraça dourada"],
	"arma": ["A arma que lhe deram", "Boa lâmina", "Aço temperado", "Aço com nome"],
	"escudo": ["Escudo rachado", "Escudo novo", "Escudo ferrado", "Escudo de brasão"],
}
const ACOS := ["Espinha", "Madrugada", "Língua de Sogra", "Última Palavra", "Bom Dia", "Saudade", "Ferrão", "Teimosa"]


## O número de uma unidade da companhia (dá-lhe um, se ainda não tiver).
static func uid(m: Mundo, u: Dictionary) -> int:
	if not u.has("uid"):
		m.gloria["uid"] = int(m.gloria.get("uid", 0)) + 1
		u["uid"] = m.gloria["uid"]
	return int(u["uid"])


static func de(m: Mundo, id: int) -> Dictionary:
	for v in m.vets:
		if int(v["id"]) == id:
			return v
	return {}


static func vivos(m: Mundo) -> Array[Dictionary]:
	return m.vets.filter(func(v: Dictionary) -> bool: return v["vivo"])


static func da_unidade(m: Mundo, u: Dictionary) -> Array[Dictionary]:
	if not u.has("uid"):
		return []
	return m.vets.filter(func(v: Dictionary) -> bool: return v["vivo"] and int(v["un"]) == int(u["uid"]))


static func unidade(m: Mundo, v: Dictionary) -> Dictionary:
	var eu := m.jogador()
	if eu != null:
		for u in eu.unidades:
			if int(u.get("uid", -1)) == int(v["un"]):
				return u
	return {}


static func e_ela(v: Dictionary) -> bool:
	return int(v["cara"]) in MULHERES


## "Zé Fagundes, o Zarolho". "Sete Vidas" e outros já trazem ou dispensam o artigo.
static func nome(m: Mundo, v: Dictionary) -> String:
	if v["alc"] == "":
		return v["nome"]
	return m.L("%s «%s»") % [v["nome"], alcunha(m, v)]


static func alcunha(m: Mundo, v: Dictionary) -> String:
	return m.L((ALC[v["alc"]] as Array)[1 if e_ela(v) else 0]) if v["alc"] != "" else ""


## Como lhe chamam no meio da luta: a alcunha, ou o primeiro nome.
static func curto(m: Mundo, v: Dictionary) -> String:
	return alcunha(m, v) if v["alc"] != "" else String(v["nome"]).get_slice(" ", 0)


static func nivel(v: Dictionary) -> int:
	@warning_ignore("integer_division")
	return mini(5, 1 + int(v["bat"]) / 2)


static func pecas(v: Dictionary) -> int:
	var n := 0
	for k: String in v["eq"]:
		n += int(v["eq"][k])
	return n


## O que um veterano dá à sua unidade em batalha: {"golpe", "guarda", "moral"}.
static func dom(v: Dictionary) -> Dictionary:
	var eq: Dictionary = v["eq"]
	var limpo := 1.0 - 0.5 * clampf(float(v["suj"]) - 0.4, 0.0, 0.6)       # ferro por limpar corta menos
	var d := {"golpe": 0.008 * nivel(v) + 0.006 * int(eq["arma"]) * limpo, "guarda": (0.006 * int(eq["corpo"]) + 0.004 * int(eq["escudo"]) + 0.004 * int(eq["elmo"])) * limpo, "moral": 1.5 + 0.7 * nivel(v)}
	for f: String in v["fer"]:
		d["golpe"] += float(FERIDAS[f]["golpe"])
		d["moral"] += float(FERIDAS[f]["moral"])
	return d


static func _escreve(m: Mundo, v: Dictionary, txt: String) -> void:
	(v["hist"] as Array).append([m.dia(), txt])


## Alguém que se fez notar passa a ter nome.
static func nascer(m: Mundo, u: Dictionary, fez: String) -> Dictionary:
	var usados: Array = m.vets.map(func(v: Dictionary) -> String: return v["nome"])
	var caras := range(16)
	for v0 in vivos(m):
		caras.erase(int(v0["cara"]))
	if caras.is_empty():
		return {}
	var cara: int = caras[m.rng.randi() % caras.size()]
	var nomes: Array = (NOMES_M if cara in MULHERES else NOMES_H).filter(func(n: String) -> bool: return not n in usados)
	if nomes.is_empty():
		return {}
	m.gloria["vet_n"] = int(m.gloria.get("vet_n", 0)) + 1
	var eu := m.jogador()
	var perto := m.povoacao_mais_perto(eu.x, eu.y) if eu != null else -1
	var v := {"id": m.gloria["vet_n"], "nome": nomes[m.rng.randi() % nomes.size()], "alc": "", "tipo": u["tipo"], "un": uid(m, u), "terra": m.pov[perto]["nome"] if perto >= 0 else "",
		"cara": cara, "bat": 1, "mata": m.rng.randi_range(1, 3), "fer": [], "eq": {"elmo": 0, "corpo": 0, "arma": 0, "escudo": 0}, "aco": "", "suj": 0.3, "hist": [], "vivo": true, "folga": 0.0}
	if u["tipo"] in ["pesada", "falange", "retentores"]:
		v["eq"]["corpo"] = 1
	m.vets.append(v)
	_escreve(m, v, fez)
	m._ev({"tipo": "veterano", "ic": "broadsword", "vet": v["id"], "texto": m.L("%s, dos %s, já não é só mais um: %s.") % [v["nome"], m.L(u["nome"]), fez]})
	return v


static func alcunhar(m: Mundo, v: Dictionary, qual: String) -> bool:
	if v["alc"] != "":
		return false
	for o in m.vets:
		if o["alc"] == qual:
			return false                # uma alcunha é só de uma pessoa
	v["alc"] = qual
	_escreve(m, v, m.L("Começaram a chamar-lhe «%s».") % alcunha(m, v))
	m._ev({"tipo": "veterano", "ic": "broadsword", "vet": v["id"], "texto": m.L("Na companhia já ninguém diz %s. Dizem «%s».") % [v["nome"], alcunha(m, v)]})
	return true


static func ferir(m: Mundo, v: Dictionary, conta: bool = true) -> String:
	var op := []
	for k: String in FERIDAS:
		if not k in v["fer"]:
			for _q in int(FERIDAS[k]["peso"]):
				op.append(k)
	if op.is_empty():
		return ""
	var f: String = op[m.rng.randi() % op.size()]
	(v["fer"] as Array).append(f)
	v["folga"] = m.rng.randf_range(0.8, 2.0)
	var frase := m.L(FERIDAS[f]["conta"])
	_escreve(m, v, frase.left(1).to_upper() + frase.substr(1) + ".")
	if conta:
		m._ev({"tipo": "veterano", "ic": "arm-bandage", "vet": v["id"], "lado": 1, "texto": "%s %s." % [nome(m, v), frase]})
	if (v["fer"] as Array).size() >= 3:
		alcunhar(m, v, "vidas")
	elif f in ALC and m.rng.randf() < 0.75:
		alcunhar(m, v, f)
	return f


## Não volta. A companhia dá por isso: perde ânimo, e fica à espera de que digas alguma coisa.
static func morrer(m: Mundo, v: Dictionary, como: String) -> void:
	v["vivo"] = false
	v["morreu"] = m.dia()
	_escreve(m, v, como)
	Estrada._animo(m, -3.0 - 1.2 * nivel(v))
	m._ev({"tipo": "veterano", "ic": "tombstone", "vet": v["id"], "lado": 1, "texto": m.L("%s não voltou.") % nome(m, v)})
	var fila: Array = m.gloria.get("luto", [])
	fila.append(v["id"])
	m.gloria["luto"] = fila


## Apanha uma peça do campo: fica com ela, se for melhor do que a que tem.
static func apanhar(m: Mundo, v: Dictionary, k: String, n: int, de_quem: String) -> bool:
	if n <= int(v["eq"][k]) or (k == "escudo" and v["tipo"] in ["arqueiros", "besteiros", "machados", "retentores"]):
		return false
	v["eq"][k] = n
	var txt := ""
	if k == "arma" and n == 3:
		v["aco"] = ACOS[m.rng.randi() % ACOS.size()]
		txt = m.L("tirou a um capitão uma arma com nome: %s") % m.L(v["aco"])
	else:
		txt = m.L("trouxe do campo: %s (%s)") % [m.L(PECAS[k][n]).to_lower(), de_quem]
	_escreve(m, v, txt.left(1).to_upper() + txt.substr(1) + ".")
	m._ev({"tipo": "veterano", "ic": "broadsword" if k == "arma" else "breastplate", "vet": v["id"], "texto": "%s %s." % [nome(m, v), txt]})
	return true


# ---------- a batalha ----------

## O que vai para o campo com a unidade.
static func para_a_luta(m: Mundo, u: Dictionary) -> Array:
	var out := []
	for v in da_unidade(m, u):
		if float(v["folga"]) <= 0.0:
			out.append({"id": v["id"], "nome": curto(m, v), "dom": dom(v), "eq": (v["eq"] as Dictionary).duplicate(), "fer": (v["fer"] as Array).duplicate(), "suj": v["suj"], "tipo": v["tipo"], "cara": v["cara"], "vivo": true, "caiu": ""})
	return out


## Depois de uma batalha comandada por ti. "b" é a batalha; "exs" as unidades tuas, pela ordem em que entraram.
static func depois(m: Mundo, b: Batalha, venceste: bool, inimigo: String) -> void:
	var eu := m.jogador()
	if eu == null:
		return
	var onde := String(b.cen.get("nome", ""))
	var novos := 0
	for u in b.unidades:
		if u.lado != 0:
			continue
		var ref := int(u.ref)
		if ref < 0 or ref >= eu.unidades.size():
			continue
		var un := eu.unidades[ref]
		for q: Dictionary in u.vets:
			var v := de(m, int(q["id"]))
			if v.is_empty() or not v["vivo"]:
				continue
			v["bat"] = int(v["bat"]) + 1
			v["suj"] = minf(1.0, float(v["suj"]) + 0.22 + 0.35 * b.lama_geral())
			var quantos := mini(9, roundi(u.mortes * m.rng.randf_range(0.03, 0.09)))
			v["mata"] = int(v["mata"]) + quantos
			if q["caiu"] == "" and u.estado == Unidade.FORA and u.destruida:
				q["caiu"] = "morto" if m.rng.randf() < 0.6 else "ferido"
			if q["caiu"] == "" and m.rng.randf() < 0.7 * (1.0 - float(u.homens) / maxf(1.0, u.homens_max)) * (1.0 if u.mortes > 0 else 0.0):
				q["caiu"] = "ferido"            # aguentou de pé, mas não saiu inteiro
			if q["caiu"] == "morto":
				morrer(m, v, m.L("Caiu em %s, com %d batalhas às costas.") % [onde, v["bat"]])
				continue
			if q["caiu"] == "ferido":
				ferir(m, v)
			elif u.estado == Unidade.FORA:
				alcunhar(m, v, "so")
			_feitos_dele(m, b, u, v, quantos)
			if venceste and m.rng.randf() < 0.42:
				var k: String = ["elmo", "corpo", "arma", "escudo"][m.rng.randi() % 4]
				var tecto := 3 if b.general_caiu[1] and m.rng.randf() < 0.5 else 2
				apanhar(m, v, k, mini(tecto, int(v["eq"][k]) + 1), inimigo)
		# quem se fez notar hoje?
		var vs := da_unidade(m, un).size()
		if u.e_general or u.estado == Unidade.FORA or int(un["homens"]) < 4 or vs >= POR_UNIDADE or vivos(m).size() >= MAX or novos >= 2:
			continue
		var fez := _porque(m, b, u, venceste)
		if fez != "" and m.rng.randf() < (0.8 if vivos(m).size() < 3 else 0.4):
			if not nascer(m, un, fez).is_empty():
				novos += 1


static func _porque(m: Mundo, b: Batalha, u: Unidade, venceste: bool) -> String:
	if u.homens < u.homens_max * 0.4 and u.mortes > 5:
		return m.L("aguentou de pé quando metade dos seus já tinha caído")
	if u.travou_cavalos:
		return m.L("ficou com a lança firme quando vieram os cavalos")
	if u.atira and u.mortes > 14:
		return m.L("não falhou uma flecha a tarde inteira")
	if b.terreno.muralha and u.mortes > 8:
		return m.L("foi dos primeiros a chegar à muralha")
	if b.noite > 0.5 and u.mortes > 4:
		return m.L("lutou às escuras e nunca perdeu os seus de vista")
	if u.mortes > 16:
		return m.L("abriu caminho pelo meio deles")
	if venceste and u.mortes > 6:
		return m.L("foi buscar dois companheiros caídos debaixo de fogo")
	return ""


static func _feitos_dele(m: Mundo, b: Batalha, u: Unidade, v: Dictionary, quantos: int) -> void:
	if v["alc"] != "" or int(v["bat"]) < 2:
		return
	if not b.fera.is_empty():
		alcunhar(m, v, "dragao")
	elif u.travou_cavalos and m.rng.randf() < 0.7:
		alcunhar(m, v, "cavalos")
	elif u.tomou_estandarte and m.rng.randf() < 0.8:
		alcunhar(m, v, "bandeira")
	elif b.terreno.muralha and m.rng.randf() < 0.6:
		alcunhar(m, v, "muro")
	elif b.noite > 0.5 and m.rng.randf() < 0.6:
		alcunhar(m, v, "noite")
	elif b.lama_geral() > 0.4 and m.rng.randf() < 0.5:
		alcunhar(m, v, "lama")
	elif u.atira and u.mortes > 20 and m.rng.randf() < 0.6:
		alcunhar(m, v, "flecha")
	elif quantos >= 4 and int(v["mata"]) >= 14:
		alcunhar(m, v, "mata")
	elif int(v["bat"]) >= 7:
		alcunhar(m, v, "velho")


## Uma batalha decidida pelos capitães, ou no mar: só se sabe quantos faltam. "antes" é uid -> homens.
static func sem_ver(m: Mundo, antes: Dictionary, onde: String) -> void:
	for v in vivos(m):
		if not antes.has(int(v["un"])):
			continue
		var u := unidade(m, v)
		var tinha := float(antes[int(v["un"])])
		var perdeu := 1.0 - (float(u["homens"]) / maxf(1.0, tinha) if not u.is_empty() else 0.0)
		v["bat"] = int(v["bat"]) + 1
		v["suj"] = minf(1.0, float(v["suj"]) + 0.2)
		if m.rng.randf() < perdeu * 0.22:
			morrer(m, v, m.L("Caiu em %s, com %d batalhas às costas.") % [onde, v["bat"]])
		elif m.rng.randf() < perdeu * 0.3:
			ferir(m, v)


static func contar(m: Mundo) -> Dictionary:
	var d := {}
	var eu := m.jogador()
	if eu != null:
		for u in eu.unidades:
			if u.has("uid"):
				d[int(u["uid"])] = int(u["homens"])
	return d


# ---------- os dias ----------

## Quem ficou sem unidade passa para outra do mesmo ofício, ou para a guarda do capitão.
static func arrumar(m: Mundo) -> void:
	var eu := m.jogador()
	if eu == null:
		return
	for v in vivos(m):
		if not unidade(m, v).is_empty():
			continue
		var para := {}
		for u in eu.unidades:
			if int(u["homens"]) > 0 and u["tipo"] == v["tipo"] and da_unidade(m, u).size() < POR_UNIDADE:
				para = u
				break
		if para.is_empty():
			for u2 in eu.unidades:
				if u2["tipo"] == "general":
					para = u2
		if not para.is_empty():
			v["un"] = uid(m, para)


static func dia(m: Mundo) -> void:
	arrumar(m)
	for v in vivos(m):
		v["folga"] = maxf(0.0, float(v["folga"]) - 1.0)
		# de vez em quando, alguém limpa o ferro
		if m.rng.randf() < 0.3:
			v["suj"] = maxf(0.0, float(v["suj"]) - 0.15)


static func custo_limpar(m: Mundo) -> int:
	return 4 * vivos(m).filter(func(v: Dictionary) -> bool: return float(v["suj"]) > 0.15).size()


## Um dia de areia, azeite e queixas.
static func limpar(m: Mundo) -> bool:
	var c := custo_limpar(m)
	if c == 0 or m.jogador().ouro < c:
		return false
	m.jogador().ouro -= c
	for v in vivos(m):
		v["suj"] = 0.0
	return true


## Passa uma peça de um para outro (o outro fica com a que ele tinha).
static func trocar(m: Mundo, a: Dictionary, c: Dictionary, k: String) -> void:
	var x: int = a["eq"][k]
	a["eq"][k] = c["eq"][k]
	c["eq"][k] = x
	if k == "arma":
		var n: String = a["aco"]
		a["aco"] = c["aco"]
		c["aco"] = n
	_escreve(m, c, m.L("Recebeu das mãos de %s: %s.") % [curto(m, a), m.L(PECAS[k][int(c["eq"][k])]).to_lower()])


# ---------- o luto ----------

static func hora(m: Mundo, eu: Hoste) -> void:
	if not m.cena.is_empty() or not m.encontro.is_empty() or eu.no_mar:
		return
	var fila: Array = m.gloria.get("luto", [])
	if not fila.is_empty():
		var id := int(fila.pop_front())
		var v := de(m, id)
		if not v.is_empty():
			m.cena = {"id": "luto", "p": "ini", "v": id, "x": eu.x, "y": eu.y}
		return
	# passar por uma campa
	for c in m.campas:
		if Vector2(c["x"], c["y"]).distance_to(Vector2(eu.x, eu.y)) < 150.0 and m.hora - float(c["visto"]) > 40.0:
			c["visto"] = m.hora
			Estrada._animo(m, 2.0)
			m._ev({"tipo": "veterano", "ic": "tombstone", "texto": m.L("Os homens tiraram os elmos ao passar pela campa de %s.") % c["nome"]})


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var v := de(m, int(c["v"]))
	var q := {"cara": -4, "vet": v, "nome": nome(m, v), "fala": "", "op": []}
	var o: Array = q["op"]
	if c["p"] == "fim":
		q["fala"] = c["txt"]
		o.append(Estrada._op(m.L("Seguir caminho"), func() -> void: m.cena = {}))
		return q
	var ela := e_ela(v)
	var h: Array = v["hist"]
	var lembra: String = h[0][1] if not h.is_empty() else ""
	q["fala"] = (m.L("Trouxeram-na num escudo. Tinha %d batalhas e nunca pediu nada a ninguém. À volta do lume contam outra vez como ela %s. Estão todos à espera de que digas alguma coisa.") if ela else m.L("Trouxeram-no num escudo. Tinha %d batalhas e nunca pediu nada a ninguém. À volta do lume contam outra vez como ele %s. Estão todos à espera de que digas alguma coisa.")) % [int(v["bat"]), lembra.left(1).to_lower() + lembra.substr(1).trim_suffix(".")]
	o.append(Estrada._op(m.L("Enterrar aqui, com o nome numa pedra."), func() -> void:
		m.campas.append({"x": c["x"], "y": c["y"], "nome": nome(m, v), "dia": m.dia(), "visto": m.hora})
		Estrada._animo(m, 5.0)
		c["p"] = "fim"
		c["txt"] = m.L("O Baltasar talhou a pedra. Demorou a noite toda e não deixou ninguém ajudar. Quem passar por esta estrada há de saber que aqui ficou %s.") % nome(m, v)))
	var outros := vivos(m).filter(func(x: Dictionary) -> bool: return int(x["eq"]["arma"]) < int(v["eq"]["arma"]) or int(x["eq"]["corpo"]) < int(v["eq"]["corpo"]) or int(x["eq"]["elmo"]) < int(v["eq"]["elmo"]))
	if pecas(v) > 0 and not outros.is_empty():
		var x: Dictionary = outros[0]
		o.append(Estrada._op(m.L("Dar o ferro dele a %s.") % curto(m, x) if not ela else m.L("Dar o ferro dela a %s.") % curto(m, x), func() -> void:
			for k: String in v["eq"]:
				if int(v["eq"][k]) > int(x["eq"][k]):
					x["eq"][k] = v["eq"][k]
					if k == "arma":
						x["aco"] = v["aco"]
			_escreve(m, x, m.L("Ficou com as armas de %s. Nunca as deixa a mais ninguém.") % nome(m, v))
			Estrada._animo(m, 3.0)
			c["p"] = "fim"
			c["txt"] = m.L("%s pegou nas armas com as duas mãos, como quem pega numa criança. Não disse nada. No dia seguinte já as trazia limpas.") % curto(m, x)))
	o.append(Estrada._op(m.L("Mandar o soldo à família (80 de ouro)."), func() -> void:
		m.jogador().ouro -= 80
		Estrada._animo(m, 6.0)
		for id: String in m.herois:
			m.herois[id]["leal"] = minf(100.0, float(m.herois[id]["leal"]) + 1.5)
		c["p"] = "fim"
		c["txt"] = m.L("A Leonor contou as moedas duas vezes e juntou uma dela. O mensageiro partiu para %s antes do nascer do sol.") % m.L(v["terra"]), m.jogador().ouro >= 80))
	o.append(Estrada._op(m.L("Não há tempo. Sigam."), func() -> void:
		Estrada._animo(m, -6.0)
		c["p"] = "fim"
		c["txt"] = m.L("Seguiram. Ninguém cantou nesse dia, e à noite sobrou uma tigela.")))
	return q
