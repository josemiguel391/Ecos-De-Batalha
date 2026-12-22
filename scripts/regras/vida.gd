class_name Vida
extends RefCounted
## A vida dentro das tuas cidades. Ao meio está a Grande Fogueira; à volta, três anéis de lotes.
## Quanto mais longe da Fogueira, mais frio. A gente come, aquece-se, adoece, trabalha, tem esperança e zanga-se.
## Tudo se acerta uma vez por dia, em dia(). O livro de leis é um só para todas as tuas terras.

const ANEIS := {"cidade": [6, 10, 14], "vila": [6, 10]}

## As estruturas, pela ordem das imagens (1 = casas). "gente": postos de trabalho por nível.
const E := {
	"casas": {"i": 1, "nome": "Casas", "ic": "huts-village", "faz": "Teto para 45 pessoas por nível.", "gente": 0, "ouro": 40, "lenha": 20, "dias": 2.0},
	"cozinha": {"i": 2, "nome": "Cozinha", "ic": "camp-cooking-pot", "faz": "Estica a comida: cada nível poupa 12%.", "gente": 6, "ouro": 60, "lenha": 20, "dias": 2.0},
	"cura": {"i": 3, "nome": "Casa de cura", "ic": "medical-pack", "faz": "Cura 7 doentes por dia, por nível.", "gente": 8, "ouro": 90, "lenha": 25, "dias": 3.0},
	"serracao": {"i": 4, "nome": "Serração", "ic": "axe-in-log", "faz": "13 de lenha por dia, por nível.", "gente": 14, "ouro": 50, "lenha": 0, "dias": 2.0},
	"estufa": {"i": 5, "nome": "Estufa", "ic": "greenhouse", "faz": "12 de comida por dia, por nível, mesmo no inverno.", "gente": 10, "ouro": 140, "lenha": 40, "dias": 4.0, "pede": "estufas"},
	"cacadores": {"i": 6, "nome": "Cabana de caça", "ic": "deer-track", "faz": "9 de comida por dia, por nível. No inverno dá menos.", "gente": 12, "ouro": 50, "lenha": 10, "dias": 2.0},
	"armazem": {"i": 7, "nome": "Armazém", "ic": "warehouse", "faz": "Guarda mais 200 de comida e de lenha, por nível.", "gente": 2, "ouro": 70, "lenha": 30, "dias": 2.0},
	"taberna": {"i": 8, "nome": "Taberna", "ic": "beer-stein", "faz": "Menos 7 de zanga por nível, e algum ouro.", "gente": 5, "ouro": 80, "lenha": 20, "dias": 2.0},
	"escola": {"i": 9, "nome": "Escola", "ic": "open-book", "faz": "Mais 1 de saber por dia em cada árvore, por nível.", "gente": 6, "ouro": 120, "lenha": 25, "dias": 3.0, "pede": "escolas"},
	"oficina": {"i": 10, "nome": "Oficina", "ic": "gears", "faz": "9 de ouro por dia, por nível.", "gente": 12, "ouro": 90, "lenha": 25, "dias": 3.0},
	"torre": {"i": 11, "nome": "Torre de vigia", "ic": "watchtower", "faz": "Menos 4 de zanga e mais 25 homens de guarnição, por nível.", "gente": 6, "ouro": 90, "lenha": 30, "dias": 3.0},
	"arena": {"i": 12, "nome": "Arena", "ic": "crossed-swords", "faz": "Menos 10 de zanga por nível. Às vezes alguém se aleija.", "gente": 4, "ouro": 130, "lenha": 30, "dias": 4.0},
	"altar": {"i": 13, "nome": "Altar", "ic": "prayer", "faz": "Mais 8 de esperança por nível.", "gente": 3, "ouro": 80, "lenha": 10, "dias": 2.0},
	"cisterna": {"i": 14, "nome": "Cisterna", "ic": "well", "faz": "Menos doença, e os incêndios apagam-se depressa.", "gente": 2, "ouro": 60, "lenha": 10, "dias": 2.0},
}
const ORDEM := ["casas", "serracao", "cacadores", "cozinha", "cura", "armazem", "taberna", "altar", "oficina", "torre", "cisterna", "arena", "escola", "estufa"]

## O livro de leis. "so" = caminhos que se excluem (ordem ou fé).
const LEIS := {
	"sopa": {"r": "adaptar", "ic": "bowl-of-rice", "nome": "Sopa rala", "faz": "A comida rende mais 25%. Mais 7 de zanga.", "ef": {"poupa": 0.25, "zanga": 7.0}},
	"turnos": {"r": "adaptar", "ic": "hourglass", "nome": "Turnos longos", "faz": "Tudo produz mais 25%. Mais 9 de zanga e mais doentes.", "ef": {"faina": 0.25, "zanga": 9.0, "doenca": 0.15}},
	"aprendizes": {"r": "adaptar", "ic": "hammer-nails", "nome": "Aprendizes", "faz": "Os mais novos aprendem ofício: mais 12% de braços, menos 5 de esperança.", "ef": {"bracos": 0.12, "esperanca": -5.0}},
	"casa_comum": {"r": "adaptar", "ic": "family-house", "nome": "Casa comum", "faz": "Cabe mais 30% de gente em cada casa. Mais 4 de zanga.", "ef": {"casas": 0.30, "zanga": 4.0}},
	"cuidados": {"r": "adaptar", "ic": "healing", "nome": "Rações para doentes", "faz": "Curam-se mais 50%. Gasta-se mais 6% de comida.", "pede": "sopa", "ef": {"cura": 0.5, "poupa": -0.06}},
	"lenha": {"r": "adaptar", "ic": "log", "nome": "Lenha contada", "faz": "A Fogueira gasta menos 25%, mas aquece menos um grau.", "pede": "turnos", "ef": {"lenha": -0.25, "calor": -1.0}},
	"campas": {"r": "adaptar", "ic": "tombstone", "nome": "Campas com nome", "faz": "Cada morte pesa metade na esperança.", "pede": "casa_comum", "ef": {"luto": -0.5}},
	"vigias": {"r": "ordem", "ic": "lantern-flame", "nome": "Ronda da noite", "faz": "Menos 8 de zanga.", "ef": {"zanga": -8.0}},
	"pregoeiro": {"r": "ordem", "ic": "hunting-horn", "nome": "Pregoeiro", "faz": "Mais 7 de esperança: as notícias saem sempre boas.", "pede": "vigias", "ef": {"esperanca": 7.0}},
	"cadeia": {"r": "ordem", "ic": "prisoner", "nome": "Cadeia", "faz": "Menos 14 de zanga, menos 5 de esperança.", "pede": "vigias", "ef": {"zanga": -14.0, "esperanca": -5.0}},
	"punho": {"r": "ordem", "ic": "mailed-fist", "nome": "Punho de ferro", "faz": "A zanga nunca passa de 60. Menos 12 de esperança.", "pede": "cadeia", "ef": {"tecto_zanga": 60.0, "esperanca": -12.0}},
	"sinos": {"r": "fe", "ic": "ringing-bell", "nome": "Toque dos sinos", "faz": "Mais 7 de esperança.", "ef": {"esperanca": 7.0}},
	"mesa_fe": {"r": "fe", "ic": "bread", "nome": "Mesa do templo", "faz": "A comida rende mais 10% e há menos 4 de zanga.", "pede": "sinos", "ef": {"poupa": 0.10, "zanga": -4.0}},
	"procissao": {"r": "fe", "ic": "candle-flame", "nome": "Procissão do fogo", "faz": "Mais 10 de esperança. Perde-se 5% de faina.", "pede": "sinos", "ef": {"esperanca": 10.0, "faina": -0.05}},
	"profeta": {"r": "fe", "ic": "pope-crown", "nome": "Voz da Fogueira", "faz": "A esperança nunca desce de 35. Mais 8 de zanga.", "pede": "procissao", "ef": {"chao_esperanca": 35.0, "zanga": 8.0}},
}

## Escolhas difíceis. Cada opção: texto, efeitos imediatos.
const CASOS := {
	"refugiados": {"ic": "person", "txt": "Quarenta pessoas à porta, com neve até ao joelho. Pedem abrigo.", "op": [["Entrem todos", {"gente": 40, "esperanca": 6.0, "zanga": 3.0}], ["Só as crianças", {"gente": 12, "esperanca": -3.0}], ["Não há lugar", {"esperanca": -9.0}]]},
	"pao": {"ic": "bread", "txt": "Apanharam um homem a roubar pão do armazém. Diz que é para a filha.", "op": [["Dar-lhe o pão", {"comida": -10, "esperanca": 5.0, "zanga": 4.0}], ["Trabalho a dobrar", {"zanga": -2.0, "esperanca": -2.0}], ["Castigo na praça", {"zanga": -7.0, "esperanca": -7.0}]]},
	"incendio": {"ic": "fire", "txt": "Uma faísca da Fogueira pegou a um telhado. O fogo salta de casa em casa.", "op": [["Todos aos baldes", {"doentes": 8, "zanga": -2.0}], ["Deitar abaixo as casas do lado", {"casas": -1, "zanga": 5.0}]]},
	"lenha": {"ic": "wood-pile", "txt": "Um mercador traz carros de lenha e sabe bem o frio que faz.", "op": [["Pagar 90 de ouro", {"ouro": -90, "lenha": 130}], ["Ficar com a lenha à força", {"lenha": 130, "zanga": 3.0, "esperanca": -4.0}], ["Mandá-lo embora", {}]]},
	"nascimento": {"ic": "baby-face", "txt": "Nasceu a primeira criança do inverno. Querem dar-lhe o teu nome.", "op": [["Festa para todos", {"comida": -25, "esperanca": 10.0, "zanga": -4.0}], ["Um brinde e ao trabalho", {"esperanca": 4.0}]]},
	"velhos": {"ic": "old-king", "txt": "Os mais velhos pedem para sair das casas, para os novos ficarem perto da Fogueira.", "op": [["Ninguém sai", {"esperanca": 5.0, "lenha": -30}], ["Aceitar o que pedem", {"gente": -9, "esperanca": -8.0, "zanga": -3.0}]]},
	"greve": {"ic": "fist", "txt": "Os serradores cruzaram os braços: ou descansam um dia, ou não há lenha.", "op": [["Um dia de descanso", {"lenha": -25, "zanga": -10.0}], ["Pagar mais", {"ouro": -70, "zanga": -7.0}], ["Mandar a guarda", {"zanga": 9.0, "esperanca": -5.0}]]},
}


# ---------- o tempo ----------

const ANO := 48
const ESTACOES := ["Primavera", "Verão", "Outono", "Inverno"]


static func estacao(m: Mundo) -> int:
	@warning_ignore("integer_division")
	return ((m.dia() - 1) % ANO) / 12


## 0 fora do inverno; sobe até 1 a meio dele. Serve para pintar a neve no mapa.
static func inverno(m: Mundo) -> float:
	var d := fposmod(m.hora / 24.0, float(ANO))
	return clampf(1.0 - absf(d - 42.0) / 8.0, 0.0, 1.0)


const TERRA_T := [13.0, -5.0, 17.0, 29.0, 15.0, 19.0, 25.0, 15.0]


static func temperatura(m: Mundo, x: float, y: float) -> float:
	var rg := TerrenoMundo.regiao(x, y)
	var d := fposmod(m.hora / 24.0, float(ANO))
	var ano := cos((d - 18.0) / ANO * TAU) * 15.0 * (0.4 if rg in [3, 6] else 1.0)
	var t: float = TERRA_T[rg] + ano + cos((m.hora_do_dia() - 14.0) / 24.0 * TAU) * 4.0
	t += {"neve": -4.0, "nevao": -11.0, "chuva": -2.0, "trovoada": -3.0, "cinza": 3.0}.get(m.tempo_em(x, y), 0.0)
	if float(m.vaga.get("ate", -1.0)) > m.hora:
		t -= float(m.vaga["graus"]) * (0.4 if rg in [3, 6] else 1.0)
	return t


# ---------- começar ----------

static func _lote(t: String, n: int = 1) -> Dictionary:
	return {"t": t, "n": n, "g": 0}


## A vida que uma cidade já traz quando passa a ser tua.
static func nascer(m: Mundo, i: int) -> void:
	var p := m.pov[i]
	if p["tipo"] == "aldeia" or not (p.get("vida", {}) as Dictionary).is_empty():
		return
	var total := 0
	for a: int in ANEIS[p["tipo"]]:
		total += a
	var ls: Array = []
	for _k in total:
		ls.append(_lote("", 0))
	var gente := int(float(p["tam"]) * (3.3 if p["tipo"] == "cidade" else 1.35))
	var pe: Array = ["cozinha", "casas", "cura", "casas", "taberna", "casas", "serracao", "casas", "cacadores", "casas", "serracao", "casas"]
	if p["tipo"] == "cidade":
		pe.append_array(["armazem", "casas", "altar"])
	for k in pe.size():
		ls[k] = _lote(pe[k], 1)
	p["vida"] = {"gente": gente, "doentes": 4, "comida": 170.0, "lenha": 120.0, "esperanca": 48.0, "zanga": 24.0, "fogo": 1, "lotes": ls, "obra": {}, "caso": "", "promessa": {}, "ontem": {}}
	distribuir(m, i)


static func tem(m: Mundo, i: int) -> bool:
	return i >= 0 and Cidades.e_tua(m, i) and not (m.pov[i].get("vida", {}) as Dictionary).is_empty()


static func anel_de(p: Dictionary, k: int) -> int:
	var a: Array = ANEIS[p["tipo"]]
	for r in a.size():
		if k < int(a[r]):
			return r
		k -= int(a[r])
	return a.size() - 1


static func lei(m: Mundo, chave: String) -> float:
	var s := 0.0
	for id: String in m.livro:
		s += float((LEIS[id]["ef"] as Dictionary).get(chave, 0.0))
	return s


static func _ef(m: Mundo, i: int, chave: String) -> float:
	return Saber.ef(m, chave) + Herois.ef_cidade(m, i, chave) + lei(m, chave)


## Que calor chega a um anel, com a Fogueira neste nível.
static func graus(m: Mundo, i: int, anel: int) -> float:
	var p := m.pov[i]
	var f := int(p["vida"]["fogo"])
	var c := 0.0 if f == 0 or float(p["vida"]["lenha"]) <= 0.0 else maxf(0.0, f * 8.0 - anel * 5.0 + _ef(m, i, "calor"))
	return temperatura(m, p["x"], p["y"]) + c + _ef(m, i, "frio")


static func gasto_lenha(m: Mundo, i: int, fogo: int = -1) -> float:
	var v: Dictionary = m.pov[i]["vida"]
	var f := int(v["fogo"]) if fogo < 0 else fogo
	return [0.0, 11.0, 25.0, 44.0][f] * (1.0 + float(v["gente"]) / 700.0) * maxf(0.3, 1.0 + _ef(m, i, "lenha"))


static func gasto_comida(m: Mundo, i: int) -> float:
	var v: Dictionary = m.pov[i]["vida"]
	return float(v["gente"]) * 0.115 * maxf(0.35, 1.0 - lei(m, "poupa") - 0.12 * minf(3.0, _nivel(m, i, "cozinha")))


static func bracos(m: Mundo, i: int) -> int:
	var v: Dictionary = m.pov[i]["vida"]
	return maxi(0, int((float(v["gente"]) - float(v["doentes"])) * (0.42 + lei(m, "bracos"))))


static func ocupados(m: Mundo, i: int) -> int:
	var n := 0
	for l: Dictionary in m.pov[i]["vida"]["lotes"]:
		n += int(l["g"])
	return n


static func postos(l: Dictionary) -> int:
	return 0 if l["t"] == "" else int(E[l["t"]]["gente"]) * int(l["n"])


## Quanto rende um lote: gente que lá trabalha, frio que faz, leis.
static func faina(m: Mundo, i: int, k: int) -> float:
	var l: Dictionary = m.pov[i]["vida"]["lotes"][k]
	if l["t"] == "":
		return 0.0
	var mx := postos(l)
	var f := 1.0 if mx == 0 else float(l["g"]) / mx
	var g := graus(m, i, anel_de(m.pov[i], k))
	if g < 0.0:
		f *= maxf(0.35, 1.0 + g * 0.05)
	return f * int(l["n"]) * (1.0 + lei(m, "faina"))


static func _nivel(m: Mundo, i: int, t: String) -> float:
	var s := 0.0
	var ls: Array = m.pov[i]["vida"]["lotes"]
	for k in ls.size():
		if ls[k]["t"] == t:
			s += faina(m, i, k)
	return s


static func saber_de(m: Mundo, i: int) -> float:
	return _nivel(m, i, "escola") if tem(m, i) else 0.0


static func tetos(m: Mundo, i: int) -> int:
	var n := 0
	for l: Dictionary in m.pov[i]["vida"]["lotes"]:
		if l["t"] == "casas":
			n += int(l["n"]) * 45
	return int(n * (1.0 + lei(m, "casas")))


static func guarda_teto(m: Mundo, i: int) -> float:
	return 260.0 + 200.0 * _nivel(m, i, "armazem")


## Comida e lenha que entram por dia.
static func entra(m: Mundo, i: int) -> Dictionary:
	var p := m.pov[i]
	var e := estacao(m)
	var campo: float = [0.7, 1.25, 1.1, 0.08][e]
	var c := _nivel(m, i, "cacadores") * 9.0 * (0.5 if e == 3 else 1.0) + _nivel(m, i, "estufa") * 12.0
	c += (Cidades.nivel(m, i, "celeiro") * 9.0 * campo + Cidades.nivel(m, i, "porto") * 6.0) * (1.0 if p["tipo"] == "cidade" else 0.55)
	c *= 1.0 + _ef(m, i, "comida")
	return {"comida": c, "lenha": _nivel(m, i, "serracao") * 13.0, "ouro": _nivel(m, i, "oficina") * 9.0 + _nivel(m, i, "taberna") * 3.0}


static func alvo_esperanca(m: Mundo, i: int) -> float:
	var v: Dictionary = m.pov[i]["vida"]
	var h := 50.0 + _nivel(m, i, "altar") * 8.0 + _ef(m, i, "esperanca") + float(v.get("animo", 0.0))
	if float(v["comida"]) <= 0.0:
		h -= 30.0
	if graus(m, i, 1) < 0.0:
		h += maxf(-26.0, graus(m, i, 1) * 2.0)
	return clampf(h, 0.0, 100.0)


static func alvo_zanga(m: Mundo, i: int) -> float:
	var v: Dictionary = m.pov[i]["vida"]
	var z := 26.0 - _nivel(m, i, "taberna") * 7.0 - _nivel(m, i, "torre") * 4.0 - _nivel(m, i, "arena") * 10.0 + _ef(m, i, "zanga")
	if float(v["comida"]) <= 0.0:
		z += 34.0
	z += clampf((float(v["gente"]) - tetos(m, i)) / maxf(1.0, float(v["gente"])) * 60.0, 0.0, 30.0)
	if graus(m, i, 1) < 0.0:
		z += minf(22.0, -graus(m, i, 1) * 1.6)
	return clampf(z, 0.0, 100.0)


# ---------- decidir ----------

static func pode_erguer(m: Mundo, t: String) -> bool:
	return not E[t].has("pede") or String(E[t]["pede"]) in m.sabidos


static func custo(m: Mundo, i: int, k: int, t: String) -> Dictionary:
	var l: Dictionary = m.pov[i]["vida"]["lotes"][k]
	var n := int(l["n"]) + 1 if l["t"] == t else 1
	var f := (0.6 + 0.6 * n) * maxf(0.4, 1.0 + _ef(m, i, "obra_custo"))
	return {"ouro": roundi(int(E[t]["ouro"]) * f), "lenha": roundi(int(E[t]["lenha"]) * f), "dias": float(E[t]["dias"]) * (0.7 + 0.3 * n)}


static func erguer(m: Mundo, i: int, k: int, t: String) -> bool:
	var v: Dictionary = m.pov[i]["vida"]
	var l: Dictionary = v["lotes"][k]
	if not (v["obra"] as Dictionary).is_empty() or not pode_erguer(m, t) or (l["t"] != "" and l["t"] != t) or int(l["n"]) >= 3:
		return false
	var c := custo(m, i, k, t)
	if m.jogador().ouro < int(c["ouro"]) or float(v["lenha"]) < int(c["lenha"]):
		return false
	m.jogador().ouro -= int(c["ouro"])
	v["lenha"] = float(v["lenha"]) - int(c["lenha"])
	v["obra"] = {"k": k, "t": t, "dias": c["dias"]}
	return true


static func demolir(m: Mundo, i: int, k: int) -> void:
	m.pov[i]["vida"]["lotes"][k] = _lote("", 0)


static func por_gente(m: Mundo, i: int, k: int, q: int) -> void:
	var l: Dictionary = m.pov[i]["vida"]["lotes"][k]
	var livres := bracos(m, i) - ocupados(m, i)
	l["g"] = clampi(int(l["g"]) + mini(q, livres), 0, postos(l))


## Reparte a gente pelo que faz mais falta: primeiro comer e aquecer, depois curar, depois o resto.
static func distribuir(m: Mundo, i: int) -> void:
	var ls: Array = m.pov[i]["vida"]["lotes"]
	for l: Dictionary in ls:
		l["g"] = 0
	var ha := bracos(m, i)
	for t: String in ["serracao", "cacadores", "estufa", "cura", "cozinha", "taberna", "torre", "altar", "escola", "armazem", "cisterna", "oficina", "arena"]:
		for k in ls.size():
			if ls[k]["t"] == t and ha > 0:
				var q := mini(ha, postos(ls[k]))
				ls[k]["g"] = q
				ha -= q


static func pode_lei(m: Mundo, id: String) -> bool:
	if id in m.livro or m.hora < m.prox_lei:
		return false
	var r := String(LEIS[id]["r"])
	for o: String in m.livro:
		var ro := String(LEIS[o]["r"])
		if r != "adaptar" and ro != "adaptar" and ro != r:
			return false
	return not LEIS[id].has("pede") or String(LEIS[id]["pede"]) in m.livro


static func assinar(m: Mundo, id: String) -> void:
	if not pode_lei(m, id):
		return
	m.livro.append(id)
	m.prox_lei = m.hora + (48.0 if Saber.ef(m, "leis") > 0.0 else 72.0)
	m._ev({"tipo": "lei", "ic": LEIS[id]["ic"], "texto": m.L("Lei assinada: %s.") % m.L(LEIS[id]["nome"])})


static func escolher(m: Mundo, i: int, op: int) -> void:
	var v: Dictionary = m.pov[i]["vida"]
	if v["caso"] == "":
		return
	var e: Dictionary = CASOS[v["caso"]]["op"][op][1]
	v["caso"] = ""
	for k: String in e:
		match k:
			"ouro":
				m.jogador().ouro = maxi(0, m.jogador().ouro + int(e[k]))
			"esperanca", "zanga":
				v[k] = clampf(float(v[k]) + float(e[k]), 0.0, 100.0)
			"casas":
				for l: Dictionary in v["lotes"]:
					if l["t"] == "casas":
						l["n"] = int(l["n"]) - 1
						if int(l["n"]) <= 0:
							l["t"] = ""
							l["n"] = 0
						break
			_:
				v[k] = maxf(0.0, float(v[k]) + float(e[k]))


## A tua gente faz-te um ultimato. Se prometeres e cumprires, ficam contigo.
static func prometer(m: Mundo, i: int) -> void:
	var v: Dictionary = m.pov[i]["vida"]
	if not (v["promessa"] as Dictionary).is_empty():
		return
	var o := "comida" if float(v["comida"]) < gasto_comida(m, i) * 4.0 else ("casas" if tetos(m, i) < int(v["gente"]) else "calma")
	v["promessa"] = {"q": o, "ate": m.hora + 120.0}
	v["zanga"] = maxf(0.0, float(v["zanga"]) - 18.0)


const PROMESSAS := {"comida": "comida para quatro dias no armazém", "casas": "um teto para toda a gente", "calma": "a zanga abaixo de 45"}


static func _cumpriu(m: Mundo, i: int, q: String) -> bool:
	var v: Dictionary = m.pov[i]["vida"]
	if q == "comida":
		return float(v["comida"]) >= gasto_comida(m, i) * 4.0
	if q == "casas":
		return tetos(m, i) >= int(v["gente"])
	return float(v["zanga"]) < 45.0


# ---------- um dia na cidade ----------

static func dia(m: Mundo) -> int:
	var ouro := 0
	for i in Cidades.minhas(m):
		if m.pov[i]["tipo"] != "aldeia" and (m.pov[i].get("vida", {}) as Dictionary).is_empty():
			nascer(m, i)
		if tem(m, i) and float(m.pov[i]["saque"]) <= 0.0:
			ouro += _dia(m, i)
	return ouro


static func _dia(m: Mundo, i: int) -> int:
	var p := m.pov[i]
	var v: Dictionary = p["vida"]
	var nome := m.L(p["nome"])
	var cercada := float(p["cerco"]) > 0.0
	var e := entra(m, i)
	var teto := guarda_teto(m, i)
	var come := gasto_comida(m, i)
	var arde := gasto_lenha(m, i)
	var tinha_lenha := float(v["lenha"]) > 0.0
	v["comida"] = clampf(float(v["comida"]) + float(e["comida"]) * (0.25 if cercada else 1.0) - come, 0.0, teto)
	v["lenha"] = clampf(float(v["lenha"]) + float(e["lenha"]) * (0.2 if cercada else 1.0) - arde, 0.0, teto)
	var fome := float(v["comida"]) <= 0.0
	if tinha_lenha and float(v["lenha"]) <= 0.0 and int(v["fogo"]) > 0:
		m._ev({"tipo": "cidade", "ic": "campfire", "lado": 1, "pov": i, "texto": m.L("A Grande Fogueira de %s apagou-se: não há lenha.") % nome})
	# doença: frio por anel, fome, turnos longos
	var gente := float(v["gente"])
	var mau := 0.004 + lei(m, "doenca") * 0.05 + (0.05 if fome else 0.0)
	var aneis: Array = ANEIS[p["tipo"]]
	for a in aneis.size():
		var g := graus(m, i, a)
		if g < 4.0:
			mau += (4.0 - g) * 0.0062 * [0.2, 0.35, 0.45][a]
	mau *= maxf(0.4, 1.0 - 0.15 * _nivel(m, i, "cisterna"))
	var sao := (4.0 + _nivel(m, i, "cura") * 7.0) * (1.0 + _ef(m, i, "cura"))
	v["doentes"] = clampf(float(v["doentes"]) + (gente - float(v["doentes"])) * minf(0.16, mau) - sao, 0.0, gente * 0.9)
	# mortes
	var mortos := 0
	var grav := float(v["doentes"]) / maxf(1.0, gente)
	if grav > 0.16 or fome:
		mortos = roundi(gente * (maxf(0.0, grav - 0.16) * 0.10 + (0.012 if fome else 0.0)))
	if mortos > 0:
		v["gente"] = maxf(20.0, gente - mortos)
		v["doentes"] = maxf(0.0, float(v["doentes"]) - mortos)
		v["esperanca"] = maxf(0.0, float(v["esperanca"]) - minf(14.0, mortos * 0.8) * maxf(0.2, 1.0 + lei(m, "luto")))
		m._ev({"tipo": "cidade", "ic": "tombstone", "lado": 1, "pov": i, "texto": m.L("Em %s morreram %d pessoas esta noite.") % [nome, mortos]})
	# ânimo
	v["esperanca"] = lerpf(float(v["esperanca"]), alvo_esperanca(m, i), 0.16)
	v["zanga"] = lerpf(float(v["zanga"]), alvo_zanga(m, i), 0.16)
	if lei(m, "tecto_zanga") > 0.0:
		v["zanga"] = minf(float(v["zanga"]), lei(m, "tecto_zanga"))
	if lei(m, "chao_esperanca") > 0.0:
		v["esperanca"] = maxf(float(v["esperanca"]), lei(m, "chao_esperanca"))
	# quem está bem fica, e chama outros
	var quer := float(p["tam"]) * (3.6 if p["tipo"] == "cidade" else 1.5)
	if not fome and float(v["esperanca"]) > 40.0 and float(v["gente"]) < quer:
		v["gente"] = float(v["gente"]) + minf(6.0, (quer - float(v["gente"])) * 0.05) * (float(v["esperanca"]) - 30.0) / 40.0
	elif float(v["esperanca"]) < 15.0:
		var foram := int(float(v["gente"]) * 0.05)
		v["gente"] = maxf(20.0, float(v["gente"]) - foram)
		m._ev({"tipo": "cidade", "ic": "walking-boot", "lado": 1, "pov": i, "texto": m.L("%d pessoas deixaram %s: já não acreditam em ti.") % [foram, nome]})
	# promessas
	var pr: Dictionary = v["promessa"]
	if not pr.is_empty():
		if _cumpriu(m, i, pr["q"]):
			v["promessa"] = {}
			v["esperanca"] = minf(100.0, float(v["esperanca"]) + 14.0)
			m._ev({"tipo": "cidade", "ic": "shaking-hands", "pov": i, "texto": m.L("Cumpriste a promessa que fizeste em %s. Ninguém se vai esquecer.") % nome})
		elif m.hora > float(pr["ate"]):
			v["promessa"] = {}
			v["zanga"] = minf(100.0, float(v["zanga"]) + 26.0)
			v["esperanca"] = maxf(0.0, float(v["esperanca"]) - 14.0)
			m._ev({"tipo": "cidade", "ic": "fist", "lado": 1, "pov": i, "texto": m.L("Faltaste à palavra em %s.") % nome})
	if float(v["zanga"]) >= 92.0 and int(p["lado"]) == 0:
		p["lado"] = int(p["terra"])
		p["guarda"] = 90.0
		p["vida"] = {}
		p.erase("teu")
		m._ev({"tipo": "revolta", "ic": "fist", "lado": 1, "texto": m.L("%s revoltou-se e pôs-te na rua!") % nome})
		return 0
	if float(v["zanga"]) >= 74.0 and pr.is_empty():
		m._ev({"tipo": "cidade", "ic": "fist", "lado": 1, "pov": i, "texto": m.L("Em %s há gente na praça aos gritos. Promete-lhes alguma coisa, ou perdes a cidade.") % nome})
	# obras
	var ob: Dictionary = v["obra"]
	if not ob.is_empty():
		ob["dias"] = float(ob["dias"]) - maxf(0.4, 1.0 - _ef(m, i, "obra_dias"))
		if float(ob["dias"]) <= 0.0:
			var l: Dictionary = v["lotes"][int(ob["k"])]
			l["t"] = ob["t"]
			l["n"] = int(l["n"]) + 1
			v["obra"] = {}
			por_gente(m, i, int(ob["k"]), 999)
			m._ev({"tipo": "cidade", "ic": E[ob["t"]]["ic"], "pov": i, "texto": m.L("Obra acabada em %s: %s, nível %d.") % [nome, m.L(E[ob["t"]]["nome"]), int(l["n"])]})
	# gente a menos para os postos: solta alguns
	var sobra := ocupados(m, i) - bracos(m, i)
	for k in range((v["lotes"] as Array).size() - 1, -1, -1):
		if sobra <= 0:
			break
		var t := mini(sobra, int(v["lotes"][k]["g"]))
		v["lotes"][k]["g"] = int(v["lotes"][k]["g"]) - t
		sobra -= t
	# acontecimentos
	if v["caso"] == "" and m.rng.randf() < 0.11:
		var frio := graus(m, i, 1) < 4.0
		var ops := ["pao", "incendio", "greve", "nascimento"]
		if frio:
			ops.append_array(["refugiados", "lenha", "velhos"])
		v["caso"] = ops[m.rng.randi() % ops.size()]
		m._ev({"tipo": "caso", "ic": CASOS[v["caso"]]["ic"], "pov": i, "texto": m.L("Em %s precisam que decidas uma coisa.") % nome})
	v["ontem"] = {"comida": float(e["comida"]) - come, "lenha": float(e["lenha"]) - arde}
	return roundi(float(e["ouro"]))
