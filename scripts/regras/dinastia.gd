class_name Dinastia
extends RefCounted
## A tua casa: casar com alguém de outro reino, criar filhos, escolher quem herda. E o que acontece quando te ferem de morte.
## Em Vharn os anos passam depressa: cada dois dias contam um ano de vida.

const DOTE := 400
const ANO := 1.0            ## dias de jogo por cada ano de vida
const ADULTO := 18
## Quem cada reino tem para casar (todos adultos) e o que traz consigo.
const NOIVOS := {
	1: {"q": ["Ilvara", "Drago"], "faz": "Mais 6% de golpe.", "ef": {"golpe": 0.06}},
	2: {"q": ["Runa", "Halvar"], "faz": "Mais 5 de moral.", "ef": {"moral": 5.0}},
	3: {"q": ["Cássia", "Teodoro"], "faz": "Mais 2 de saber por dia em cada árvore.", "ef": {"saber": 2.0}},
	4: {"q": ["Nefret", "Amon"], "faz": "As terras rendem mais 10%.", "ef": {"renda": 0.10}},
	5: {"q": ["Lian", "Haru"], "faz": "Obras 12% mais rápidas.", "ef": {"obra_dias": -0.12}},
	6: {"q": ["Beatriz", "Afonso"], "faz": "As ofertas aos senhores valem mais 20%.", "ef": {"relacao": 0.20}},
	7: {"q": ["Chiara", "Marco"], "faz": "Mais 8% no comércio.", "ef": {"comercio": 0.08}},
}
const NOMES := ["Inês", "Duarte", "Mafalda", "Lopo", "Branca", "Martim", "Violante", "Gonçalo", "Sancha", "Nuno"]
const MESTRES := {
	"espada": {"nome": "Mestre de armas", "ic": "crossed-swords", "faz": "Mais 5% de golpe.", "ef": {"golpe": 0.05}},
	"contas": {"nome": "Guarda-livros", "ic": "two-coins", "faz": "As terras rendem mais 8%.", "ef": {"renda": 0.08}},
	"livros": {"nome": "Escrivão", "ic": "open-book", "faz": "Mais 2 de saber por dia em cada árvore.", "ef": {"saber": 2.0}},
	"mar": {"nome": "Piloto", "ic": "sailboat", "faz": "Navios 10% mais rápidos.", "ef": {"mar": 0.10}},
}


static func nova() -> Dictionary:
	return {"par": {}, "filhos": [], "herdeiro": -1, "feridas": 0, "cura": 0.0, "chefe": "", "dom": {}, "pediu": -99, "regente": false}


static func idade(m: Mundo, f: Dictionary) -> int:
	return int((m.hora - float(f["nasc"])) / 24.0 / ANO)


static func ef(m: Mundo, chave: String) -> float:
	var s := float((m.familia.get("dom", {}) as Dictionary).get(chave, 0.0))
	var par: Dictionary = m.familia.get("par", {})
	if not par.is_empty():
		s += float((NOIVOS[int(par["r"])]["ef"] as Dictionary).get(chave, 0.0))
	for f: Dictionary in m.familia.get("filhos", []):
		if f["mestre"] != "" and idade(m, f) >= ADULTO and not f.get("fora", false):
			s += float((MESTRES[f["mestre"]]["ef"] as Dictionary).get(chave, 0.0)) * 0.5
	return s


## Porque é que ainda não podes pedir (texto vazio se podes).
static func falta(m: Mundo, r: int) -> String:
	if not (m.familia["par"] as Dictionary).is_empty():
		return "Já tens par."
	if m.em_guerra(0, r):
		return "Estão em guerra contigo."
	if m.relacao[r] < 30.0:
		return "Ainda não gostam de ti o bastante."
	if Cidades.minhas(m).is_empty():
		return "Precisas de uma terra tua."
	if m.jogador().ouro < DOTE:
		return "Falta ouro para o dote."
	if m.dia() - int(m.familia["pediu"]) < 4:
		return "Espera uns dias antes de pedir outra vez."
	return ""


static func hipotese(m: Mundo, r: int) -> float:
	return clampf(0.35 + m.relacao[r] / 160.0 + 0.06 * Cidades.minhas(m).size() + (0.15 if m.visitas.has("_coroa") else 0.0), 0.2, 0.95)


static func pedir(m: Mundo, r: int, k: int) -> bool:
	if falta(m, r) != "":
		return false
	m.familia["pediu"] = m.dia()
	var nome: String = NOIVOS[r]["q"][k]
	if m.rng.randf() > hipotese(m, r):
		m.mudar_relacao(r, -4.0)
		m._ev({"tipo": "familia", "ic": "hearts", "lado": 1, "texto": m.L("%s mandou dizer que não. Com muita educação.") % nome})
		return false
	m.jogador().ouro -= DOTE
	m.familia["par"] = {"nome": nome, "r": r, "desde": m.hora}
	_unir(m, r)
	Herois.viu(m, "festa", 8.0)
	Saber.juntar(m, "cul", 15.0)
	m._ev({"tipo": "familia", "ic": "hearts", "texto": m.L("Casaste com %s, de %s! Houve festa três dias, e os dois reinos são agora aliados.") % [nome, m.L(Mundo.REINOS[r]["nome"])]})
	return true


static func _unir(m: Mundo, r: int) -> void:
	m.mudar_relacao(r, 35.0)
	if r not in m.aliados and r != m.jurado:
		m.aliados.append(r)


static func dia(m: Mundo) -> void:
	var fa := m.familia
	if fa.is_empty():
		return
	# as feridas saram devagar
	if int(fa["feridas"]) > 0:
		fa["cura"] = float(fa["cura"]) + 2.5 + Saber.ef(m, "cura")
		if float(fa["cura"]) >= 16.0:
			fa["cura"] = 0.0
			fa["feridas"] = int(fa["feridas"]) - 1
	var par: Dictionary = fa["par"]
	if par.is_empty():
		return
	m.relacao[int(par["r"])] = maxf(m.relacao[int(par["r"])], 5.0)
	var fs: Array = fa["filhos"]
	if fs.size() < 4 and m.hora - float(par["desde"]) > 24.0 * 3.0 and m.rng.randf() < 0.17 / (1.0 + fs.size()):
		var livres := NOMES.filter(func(n: String) -> bool: return not fs.any(func(f: Dictionary) -> bool: return f["nome"] == n))
		var nome: String = livres[m.rng.randi() % livres.size()]
		fs.append({"nome": nome, "nasc": m.hora, "mestre": "", "feito": false})
		if int(fa["herdeiro"]) < 0:
			fa["herdeiro"] = fs.size() - 1
		m._ev({"tipo": "familia", "ic": "baby-face", "texto": m.L("A tua casa cresceu: %s chegou ao mundo, aos gritos.") % nome})
	for f: Dictionary in fs:
		if not f["feito"] and idade(m, f) >= ADULTO:
			f["feito"] = true
			m._ev({"tipo": "familia", "ic": "crown", "texto": m.L("%s já tem idade para mandar.") % f["nome"]})


static func educar(m: Mundo, k: int, mestre: String) -> void:
	var f: Dictionary = m.familia["filhos"][k]
	if f["mestre"] == "" and idade(m, f) >= 6 and m.jogador().ouro >= 120:
		m.jogador().ouro -= 120
		f["mestre"] = mestre


## Um filho adulto que não é o herdeiro casa noutro reino e sela uma aliança.
static func casar_filho(m: Mundo, k: int, r: int) -> bool:
	var f: Dictionary = m.familia["filhos"][k]
	if idade(m, f) < ADULTO or f.get("fora", false) or k == int(m.familia["herdeiro"]) or m.em_guerra(0, r) or m.relacao[r] < 10.0:
		return false
	f["fora"] = true
	_unir(m, r)
	m._ev({"tipo": "familia", "ic": "hearts", "texto": m.L("%s casou em %s. Ganhaste um aliado e perdeste um lugar à mesa.") % [f["nome"], m.L(Mundo.REINOS[r]["nome"])]})
	return true


## Perdeste uma batalha com a guarda do general desfeita. À terceira ferida por sarar, é o fim de quem manda.
static func ferir(m: Mundo) -> void:
	var fa := m.familia
	fa["feridas"] = int(fa["feridas"]) + 1
	fa["cura"] = 0.0
	if int(fa["feridas"]) < 3:
		m._ev({"tipo": "familia", "ic": "arm-bandage", "lado": 1, "texto": m.L("Feriram-te a sério (%d de 3). Descansa: à terceira ferida por sarar, não te levantas.") % int(fa["feridas"])})
		return
	_suceder(m)


static func _suceder(m: Mundo) -> void:
	var fa := m.familia
	if Vidas.tem(m):
		# quem fica escolhe-se à volta do lume (ver vidas.gd)
		fa["feridas"] = 0
		m.cena = {"id": "vida_herda", "p": "ini", "como": "batalha"}
		return
	fa["feridas"] = 0
	var k := int(fa["herdeiro"])
	var fs: Array = fa["filhos"]
	if k >= 0 and k < fs.size() and idade(m, fs[k]) >= ADULTO and not fs[k].get("fora", false):
		var f: Dictionary = fs[k]
		fs.remove_at(k)
		var dom: Dictionary = fa["dom"]
		if f["mestre"] != "":
			for c: String in MESTRES[f["mestre"]]["ef"]:
				dom[c] = float(dom.get(c, 0.0)) + float(MESTRES[f["mestre"]]["ef"][c])
		fa["chefe"] = f["nome"]
		fa["par"] = {}
		fa["herdeiro"] = 0 if not fs.is_empty() else -1
		fa["regente"] = false
		_lealdade(m, -6.0)
		m._ev({"tipo": "sucessao", "ic": "crown", "texto": m.L("Morreste das feridas. %s herdou a companhia, as terras e as tuas dívidas. O reino continua.") % f["nome"]})
	elif not (fa["par"] as Dictionary).is_empty():
		fa["chefe"] = fa["par"]["nome"]
		fa["par"] = {}
		_lealdade(m, -10.0)
		m._ev({"tipo": "sucessao", "ic": "crown", "texto": m.L("Morreste das feridas. %s ficou a mandar, com a tua capa às costas.") % fa["chefe"]})
	elif not m.herois.is_empty() and not fa["regente"]:
		var melhor: String = m.herois.keys()[0]
		for id: String in m.herois:
			if float(m.herois[id]["leal"]) > float(m.herois[melhor]["leal"]):
				melhor = id
		fa["regente"] = true
		fa["chefe"] = Herois.H[melhor]["nome"]
		_lealdade(m, -18.0)
		m._ev({"tipo": "sucessao", "ic": "crown", "lado": 1, "texto": m.L("Morreste das feridas e não deixaste herdeiro. %s pegou na bandeira. Não haverá segunda vez.") % m.L(fa["chefe"])})
	else:
		m.gloria["fim"] = true
		m._ev({"tipo": "fim_campanha", "ic": "tombstone", "lado": 1, "texto": m.L("Não ficou ninguém para mandar. A companhia desfez-se numa manhã de chuva.")})


static func _lealdade(m: Mundo, q: float) -> void:
	for id: String in m.herois:
		m.herois[id]["leal"] = clampf(float(m.herois[id]["leal"]) + q, 6.0, 100.0)
