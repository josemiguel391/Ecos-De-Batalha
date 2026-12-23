class_name Espias
extends RefCounted
## O ofício da Xica: ir a uma cidade alheia, fazer o que lhe pediste e voltar, se ninguém a apanhar.

const O := {
	"planos": {"nome": "Roubar planos", "ic": "scroll-quill", "ouro": 60, "dias": 1.5, "hip": 0.70, "faz": "Trazes 45 pontos de técnica e ficas a saber quantos homens lá estão."},
	"porta": {"nome": "Abrir as portas", "ic": "exit-door", "ouro": 140, "dias": 2.0, "hip": 0.50, "faz": "Se assaltares nos 5 dias a seguir, a porta já está aberta."},
	"boatos": {"nome": "Espalhar boatos", "ic": "drama-masks", "ouro": 90, "dias": 1.5, "hip": 0.65, "faz": "O reino zanga-se com um vizinho e entra em guerra com ele."},
	"cofre": {"nome": "Esvaziar o cofre", "ic": "coins", "ouro": 40, "dias": 1.5, "hip": 0.55, "faz": "Trazes entre 250 e 600 de ouro."},
}


static func pode(m: Mundo) -> bool:
	return m.herois.has("xica") and Herois.apto(m, "xica") and int(m.herois["xica"]["onde"]) < 0 and m.espia.is_empty()


static func hipotese(m: Mundo, i: int, q: String) -> float:
	var h := float(O[q]["hip"]) + 0.05 * (int(m.herois["xica"]["n"]) - 1) + Missoes.ef(m, "espia_h") - 0.06 * Cidades.nivel(m, i, "quartel")
	return clampf(h - (0.10 if m.pov[i]["tipo"] == "cidade" else 0.0), 0.10, 0.90)


## As cidades onde se pode mandar: conhecidas, de outros, sem ser aldeias.
static func alvos(m: Mundo) -> Array[int]:
	var out: Array[int] = []
	for i in m.pov.size():
		var p := m.pov[i]
		if p["tipo"] != "aldeia" and int(p["lado"]) in range(1, 9) and m.conhecido(p["x"], p["y"]):
			out.append(i)
	return out


static func mandar(m: Mundo, i: int, q: String) -> bool:
	if not pode(m) or m.jogador().ouro < int(O[q]["ouro"]):
		return false
	m.jogador().ouro -= int(O[q]["ouro"])
	var longe := Vector2(m.jogador().x, m.jogador().y).distance_to(m.porta(i)) / 2600.0
	m.espia = {"q": q, "pov": i, "ate": m.hora + 24.0 * (float(O[q]["dias"]) + longe)}
	return true


static func porta_aberta(m: Mundo, i: int) -> bool:
	return float(m.espiado.get(i, -1.0)) > m.hora


static func hora(m: Mundo) -> void:
	if m.espia.is_empty() or m.hora < float(m.espia["ate"]):
		return
	var q := String(m.espia["q"])
	var i := int(m.espia["pov"])
	var p := m.pov[i]
	var r := int(p["lado"])
	m.espia = {}
	if not m.herois.has("xica"):
		return
	Herois.aprender_um(m, "xica", 30.0)
	if r == 0:
		return
	if m.rng.randf() > hipotese(m, i, q):
		m.herois["xica"]["ferido"] = m.rng.randf_range(5.0, 9.0)
		m.mudar_relacao(r, -14.0)
		m._ev({"tipo": "espia", "ic": "drama-masks", "lado": 1, "texto": m.L("Apanharam a Xica em %s. Fugiu por um telhado, com um tornozelo torcido, e sabem quem a mandou.") % m.L(p["nome"])})
		return
	Herois.viu(m, "corso", 5.0)
	match q:
		"planos":
			Saber.juntar(m, "tec", 45.0)
			m.visitas["_espia_%d" % i] = m.hora
			m._ev({"tipo": "espia", "ic": "scroll-quill", "texto": m.L("A Xica voltou de %s com planos debaixo da capa. A guarnição tem %d homens.") % [m.L(p["nome"]), int(p["guarda"])]})
		"porta":
			m.espiado[i] = m.hora + 24.0 * 5.0
			m._ev({"tipo": "espia", "ic": "exit-door", "texto": m.L("Em %s há um porteiro mais rico. Durante 5 dias, a porta abre-se quando assaltares.") % m.L(p["nome"])})
		"boatos":
			var ops: Array[int] = []
			for v: Array in Mundo.VIZINHOS:
				if r in v and not m.guerras.has(int(v[0]) * 16 + int(v[1])):
					ops.append(int(v[0]) * 16 + int(v[1]))
			if ops.is_empty():
				p["guarda"] = float(p["guarda"]) * 0.8
				m._ev({"tipo": "espia", "ic": "drama-masks", "texto": m.L("Os boatos da Xica esvaziaram as casernas de %s: um em cada cinco foi-se embora.") % m.L(p["nome"])})
			else:
				var k := ops[m.rng.randi() % ops.size()]
				@warning_ignore("integer_division")
				Relacoes.guerra(m, k / 16, k % 16, "boato", true)
				@warning_ignore("integer_division")
				m._ev({"tipo": "espia", "ic": "drama-masks", "texto": m.L("Um boato bem posto, e pronto: %s e %s entraram em guerra.") % [m.L(Mundo.REINOS[k / 16]["nome"]), m.L(Mundo.REINOS[k % 16]["nome"])]})
		"cofre":
			var o := m.rng.randi_range(250, 600)
			m.jogador().ouro += o
			m._ev({"tipo": "espia", "ic": "coins", "texto": m.L("A Xica trouxe %d de ouro de %s. Não perguntes.") % [o, m.L(p["nome"])]})


## Os outros também têm gente assim.
static func dia(m: Mundo) -> void:
	var ini: Array[int] = []
	for r in range(1, 8):
		if m.em_guerra(0, r):
			ini.append(r)
	var ms := Cidades.minhas(m).filter(func(i: int) -> bool: return Vida.tem(m, i))
	if ini.is_empty() or ms.is_empty() or m.rng.randf() > (0.02 if "vigias" in m.livro else 0.045):
		return
	var c: int = ms[m.rng.randi() % ms.size()]
	var v: Dictionary = m.pov[c]["vida"]
	v["lenha"] = float(v["lenha"]) * 0.6
	v["zanga"] = minf(100.0, float(v["zanga"]) + 8.0)
	m._ev({"tipo": "espia", "ic": "drama-masks", "lado": 1, "pov": c, "texto": m.L("Um espião de %s pegou fogo ao armazém de %s.") % [m.L(Mundo.REINOS[ini[m.rng.randi() % ini.size()]]["nome"]), m.L(m.pov[c]["nome"])]})
