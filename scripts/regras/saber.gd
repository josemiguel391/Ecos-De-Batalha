class_name Saber
extends RefCounted
## As três árvores do que se aprende: técnica, cultura e governo. Os pontos entram todos os dias e vão para o que escolheres estudar.
## ef(m, chave) soma tudo o que mexe numa conta: o que se sabe, a forma de governo, os heróis e as maravilhas.

const ARVORES := {"tec": ["Técnica", "gears"], "cul": ["Cultura", "lyre"], "gov": ["Governo", "scales"]}
const CUSTO := [16, 36, 70, 115, 180]

## id: árvore, coluna, linha, ícone, nome, o que faz, o que pede antes, efeitos
const NOS := {
	"carpintaria": {"a": "tec", "c": 0, "l": 0, "ic": "wood-axe", "nome": "Carpintaria", "faz": "Obras 10% mais rápidas.", "pede": [], "ef": {"obra_dias": -0.10}},
	"ferraria": {"a": "tec", "c": 0, "l": 1, "ic": "anvil", "nome": "Ferraria", "faz": "A tropa bate 4% mais forte.", "pede": [], "ef": {"golpe": 0.04}},
	"arado": {"a": "tec", "c": 0, "l": 2, "ic": "plow", "nome": "Arado de ferro", "faz": "Os campos dão mais 20% de comida.", "pede": [], "ef": {"comida": 0.20}},
	"lareiras": {"a": "tec", "c": 0, "l": 3, "ic": "campfire", "nome": "Lareiras de tijolo", "faz": "A Grande Fogueira gasta menos 15% de lenha.", "pede": [], "ef": {"lenha": -0.15}},
	"engenhos": {"a": "tec", "c": 1, "l": 0, "ic": "catapult", "nome": "Engenhos de guerra", "faz": "Máquinas de cerco 30% mais rápidas de fazer.", "pede": ["carpintaria"], "ef": {"cerco": 0.30}},
	"tempera": {"a": "tec", "c": 1, "l": 1, "ic": "broadsword", "nome": "Têmpera do aço", "faz": "Mais 5% de golpe.", "pede": ["ferraria"], "ef": {"golpe": 0.05}},
	"irrigacao": {"a": "tec", "c": 1, "l": 2, "ic": "watering-can", "nome": "Irrigação", "faz": "Mais 25% de comida, mesmo em terra seca.", "pede": ["arado"], "ef": {"comida": 0.25}},
	"cartas": {"a": "tec", "c": 1, "l": 3, "ic": "treasure-map", "nome": "Cartas de marear", "faz": "Navios 12% mais rápidos e vês mais longe.", "pede": [], "ef": {"mar": 0.12, "vista": 0.12}},
	"torres": {"a": "tec", "c": 2, "l": 0, "ic": "siege-tower", "nome": "Torres de cerco", "faz": "Podes levar torres de cerco: metem gente em cima da muralha.", "pede": ["engenhos"], "ef": {}},
	"placas": {"a": "tec", "c": 2, "l": 1, "ic": "breastplate", "nome": "Couraças de placas", "faz": "Mais 8% de defesa.", "pede": ["tempera"], "ef": {"guarda": 0.08}},
	"estufas": {"a": "tec", "c": 2, "l": 2, "ic": "greenhouse", "nome": "Estufas", "faz": "Podes erguer estufas: dão comida até no inverno.", "pede": ["irrigacao", "lareiras"], "ef": {}},
	"quilhas": {"a": "tec", "c": 2, "l": 3, "ic": "ship-wheel", "nome": "Quilhas fundas", "faz": "Mais 15% de velocidade no mar e cascos mais baratos.", "pede": ["cartas"], "ef": {"mar": 0.15}},
	"contrapeso": {"a": "tec", "c": 3, "l": 0, "ic": "trebuchet", "nome": "Contrapeso", "faz": "Os trabucos deitam a muralha abaixo 60% mais depressa.", "pede": ["torres"], "ef": {"trabuco": 0.6}},
	"falanges": {"a": "tec", "c": 3, "l": 1, "ic": "shield-reflect", "nome": "Arte da guerra", "faz": "A tropa entra na batalha com mais moral.", "pede": ["placas"], "ef": {"moral": 6.0}},
	"medicina": {"a": "tec", "c": 3, "l": 2, "ic": "medical-pack", "nome": "Medicina", "faz": "Os doentes e os feridos curam-se 40% mais depressa.", "pede": ["estufas"], "ef": {"cura": 0.4}},
	"relojoaria": {"a": "tec", "c": 4, "l": 0, "ic": "clockwork", "nome": "Relojoaria", "faz": "Obras 15% mais baratas e 15% mais rápidas.", "pede": ["contrapeso"], "ef": {"obra_custo": -0.15, "obra_dias": -0.15}},
	"mestres": {"a": "tec", "c": 4, "l": 1, "ic": "battle-axe", "nome": "Mestres de armas", "faz": "Mais 8% de golpe e 6% de defesa.", "pede": ["falanges"], "ef": {"golpe": 0.08, "guarda": 0.06}},
	"caldeiras": {"a": "tec", "c": 4, "l": 2, "ic": "boiling-bubbles", "nome": "Água quente nas paredes", "faz": "O calor da Fogueira chega um anel mais longe.", "pede": ["medicina"], "ef": {"calor": 4.0}},

	"contos": {"a": "cul", "c": 0, "l": 0, "ic": "lyre", "nome": "Contos à fogueira", "faz": "Mais 5 de esperança nas tuas cidades.", "pede": [], "ef": {"esperanca": 5.0}},
	"mesa": {"a": "cul", "c": 0, "l": 1, "ic": "beer-stein", "nome": "Mesa farta", "faz": "As ofertas aos senhores valem mais 25%.", "pede": [], "ef": {"relacao": 0.25}},
	"feiras": {"a": "cul", "c": 0, "l": 2, "ic": "two-coins", "nome": "Feiras", "faz": "Vendes 6% mais caro e as zonas de comércio rendem mais.", "pede": [], "ef": {"comercio": 0.06}},
	"calendario": {"a": "cul", "c": 1, "l": 0, "ic": "sundial", "nome": "Calendário", "faz": "Preparam-se melhor para o frio: menos 2 graus de rigor.", "pede": ["contos"], "ef": {"frio": 2.0}},
	"romanceiro": {"a": "cul", "c": 1, "l": 1, "ic": "scroll-unfurled", "nome": "Romanceiro", "faz": "Os heróis aprendem 30% mais depressa.", "pede": ["contos", "mesa"], "ef": {"xp": 0.30}},
	"escolas": {"a": "cul", "c": 1, "l": 2, "ic": "open-book", "nome": "Escolas", "faz": "Podes erguer escolas, que dão saber todos os dias.", "pede": ["feiras"], "ef": {}},
	"teatro": {"a": "cul", "c": 2, "l": 0, "ic": "drama-masks", "nome": "Teatro", "faz": "Menos 6 de zanga nas tuas cidades.", "pede": ["calendario"], "ef": {"zanga": -6.0}},
	"peregrinos": {"a": "cul", "c": 2, "l": 1, "ic": "walking-boot", "nome": "Caminhos de peregrinos", "faz": "As bênçãos dos monumentos duram mais 50%.", "pede": ["romanceiro"], "ef": {"bencao": 0.5}},
	"arquitetos": {"a": "cul", "c": 2, "l": 2, "ic": "greek-temple", "nome": "Arquitetos", "faz": "Podes construir maravilhas nas tuas cidades grandes.", "pede": ["escolas"], "ef": {}},
	"embaixadas": {"a": "cul", "c": 3, "l": 0, "ic": "shaking-hands", "nome": "Embaixadas", "faz": "A paz custa menos 30% e podes ter mais um aliado.", "pede": ["teatro"], "ef": {"paz": -0.3, "aliados": 1.0}},
	"epopeia": {"a": "cul", "c": 3, "l": 1, "ic": "laurels", "nome": "Epopeia", "faz": "Mais moral, e mais gente quer alistar-se.", "pede": ["peregrinos"], "ef": {"moral": 6.0, "recruta": 0.25}},
	"universidade": {"a": "cul", "c": 3, "l": 2, "ic": "bookshelf", "nome": "Universidade", "faz": "Mais 4 de saber por dia em cada árvore.", "pede": ["arquitetos"], "ef": {"saber": 4.0}},
	"idade_ouro": {"a": "cul", "c": 4, "l": 1, "ic": "crown-coin", "nome": "Idade de ouro", "faz": "As tuas terras rendem mais 25%, com mais 8 de esperança.", "pede": ["embaixadas", "epopeia", "universidade"], "ef": {"renda": 0.25, "esperanca": 8.0}},

	"juramento": {"a": "gov", "c": 0, "l": 0, "ic": "fist", "nome": "Juramento da companhia", "faz": "Soldos 10% mais baixos.", "pede": [], "ef": {"soldo": -0.10}},
	"dizimos": {"a": "gov", "c": 0, "l": 1, "ic": "pay-money", "nome": "Dízimos", "faz": "As terras rendem mais 12%.", "pede": [], "ef": {"renda": 0.12}},
	"tribunal": {"a": "gov", "c": 0, "l": 2, "ic": "gavel", "nome": "Tribunal", "faz": "Menos 5 de zanga nas tuas cidades.", "pede": [], "ef": {"zanga": -5.0}},
	"milicias": {"a": "gov", "c": 1, "l": 0, "ic": "guards", "nome": "Milícias", "faz": "Guarnições 25% maiores nas tuas terras.", "pede": ["juramento"], "ef": {"guarnicao": 0.25}},
	"escrivaes": {"a": "gov", "c": 1, "l": 1, "ic": "quill-ink", "nome": "Escrivães", "faz": "Obras 15% mais rápidas; leis novas de 2 em 2 dias.", "pede": ["dizimos"], "ef": {"obra_dias": -0.15, "leis": 1.0}},
	"forais": {"a": "gov", "c": 1, "l": 2, "ic": "tied-scroll", "nome": "Forais", "faz": "As cidades crescem mais depressa.", "pede": ["tribunal"], "ef": {"cresce": 0.4}},
	"junta": {"a": "gov", "c": 2, "l": 0, "ic": "crossed-swords", "nome": "Junta de capitães", "faz": "Forma de governo. Mais 8% de golpe e soldos 15% mais baixos, mas mais 6 de zanga.", "pede": ["milicias"], "forma": true, "ef": {"golpe": 0.08, "soldo": -0.15, "zanga": 6.0}},
	"senhorio": {"a": "gov", "c": 2, "l": 1, "ic": "castle", "nome": "Senhorio", "faz": "Forma de governo. As terras rendem mais 20% e as guarnições são maiores.", "pede": ["escrivaes"], "forma": true, "ef": {"renda": 0.20, "guarnicao": 0.2}},
	"republica": {"a": "gov", "c": 2, "l": 2, "ic": "vote", "nome": "República", "faz": "Forma de governo. Mais 12% no comércio, mais 6 de esperança, menos 4 de zanga.", "pede": ["forais"], "forma": true, "ef": {"comercio": 0.12, "esperanca": 6.0, "zanga": -4.0}},
	"teocracia": {"a": "gov", "c": 2, "l": 3, "ic": "church", "nome": "Teocracia", "faz": "Forma de governo. Mais 12 de esperança e bênçãos mais longas.", "pede": ["forais"], "forma": true, "ef": {"esperanca": 12.0, "bencao": 0.3}},
	"levas": {"a": "gov", "c": 3, "l": 0, "ic": "barracks-tent", "nome": "Levas do reino", "faz": "Mais 35% de gente pronta a alistar-se.", "pede": ["milicias"], "ef": {"recruta": 0.35}},
	"casa_moeda": {"a": "gov", "c": 3, "l": 1, "ic": "coins", "nome": "Casa da Moeda", "faz": "Obras 12% mais baratas e mais 10% de renda.", "pede": ["escrivaes"], "ef": {"obra_custo": -0.12, "renda": 0.10}},
	"liberdades": {"a": "gov", "c": 3, "l": 2, "ic": "breaking-chain", "nome": "Carta de liberdades", "faz": "Mais 10 de esperança e menos 5 de zanga.", "pede": ["forais"], "ef": {"esperanca": 10.0, "zanga": -5.0}},
	"coroa": {"a": "gov", "c": 4, "l": 1, "ic": "crown", "nome": "Coroa", "faz": "Podes proclamar o teu reino, se tiveres três cidades.", "pede": ["levas", "casa_moeda", "liberdades"], "ef": {"moral": 6.0, "renda": 0.15}},
}


static func ef(m: Mundo, chave: String) -> float:
	var s := 0.0
	for id: String in m.sabidos:
		var n: Dictionary = NOS[id]
		if n.has("forma") and m.governo != id:
			continue
		s += float((n["ef"] as Dictionary).get(chave, 0.0))
	return s + Herois.ef(m, chave) + Maravilhas.ef(m, chave) + Missoes.ef(m, chave) + Dinastia.ef(m, chave) + Trofeus.ef(m, chave)


static func custo(id: String) -> int:
	return int(CUSTO[int(NOS[id]["c"])])


static func pode(m: Mundo, id: String) -> bool:
	if id in m.sabidos:
		return false
	for r: String in NOS[id]["pede"]:
		if r not in m.sabidos:
			return false
	return true


static func estudar(m: Mundo, id: String) -> void:
	if pode(m, id):
		m.estudo[NOS[id]["a"]] = id


## Quanto entra por dia em cada árvore.
static func por_dia(m: Mundo) -> Dictionary:
	var u := ef(m, "saber")
	var d := {"tec": 2.0 + u, "cul": 2.0 + u, "gov": 2.0 + u}
	for i in Cidades.minhas(m):
		d["tec"] += 0.7 * Cidades.nivel(m, i, "forja") + 0.4 * Cidades.nivel(m, i, "estaleiro")
		d["cul"] += 0.6 * Cidades.nivel(m, i, "templo") + 0.4 * Cidades.nivel(m, i, "mercado")
		d["gov"] += 0.8 + 0.7 * Cidades.nivel(m, i, "nobre")
		var e := Vida.saber_de(m, i)
		for k: String in d:
			d[k] += e
	for k2: String in d:
		d[k2] *= Mundo.VIDA
	return d


static func juntar(m: Mundo, a: String, q: float) -> void:
	m.pontos[a] = float(m.pontos.get(a, 0.0)) + q
	var id := String(m.estudo.get(a, ""))
	if id == "" or float(m.pontos[a]) < custo(id):
		return
	m.pontos[a] = float(m.pontos[a]) - custo(id)
	m.estudo[a] = ""
	m.sabidos.append(id)
	if NOS[id].has("forma") and m.governo == "":
		m.governo = id
	m._ev({"tipo": "saber", "ic": NOS[id]["ic"], "texto": m.L("Aprendeste: %s. %s") % [m.L(NOS[id]["nome"]), m.L(NOS[id]["faz"])]})


static func dia(m: Mundo) -> void:
	var d := por_dia(m)
	for a: String in d:
		juntar(m, a, d[a])


static func mudar_governo(m: Mundo, id: String) -> void:
	if id in m.sabidos and NOS[id].has("forma") and m.governo != id:
		m.governo = id
		for i in Cidades.minhas(m):
			var v: Dictionary = m.pov[i].get("vida", {})
			if not v.is_empty():
				v["zanga"] = minf(100.0, float(v["zanga"]) + 12.0)
		m._ev({"tipo": "saber", "ic": NOS[id]["ic"], "texto": m.L("Nova forma de governo: %s. As mudanças custam: há quem resmungue.") % m.L(NOS[id]["nome"])})


static func pode_proclamar(m: Mundo) -> bool:
	var n := 0
	for i in m.pov.size():
		if int(m.pov[i]["lado"]) == 0 and m.pov[i]["tipo"] != "aldeia":
			n += 1
	return "coroa" in m.sabidos and n >= 3 and not m.visitas.has("_coroa")


static func proclamar(m: Mundo) -> void:
	if not pode_proclamar(m):
		return
	m.visitas["_coroa"] = m.hora
	if m.jurado > 0:
		m.largar()
	for r in range(1, 8):
		m.mudar_relacao(r, 8.0 if m.relacao[r] >= 0.0 else -8.0)
	m._ev({"tipo": "coroa", "ic": "crown", "texto": m.L("Puseram-te a coroa na cabeça. Dez companheiros e uma bolsa: foi assim que começou o teu reino.")})
