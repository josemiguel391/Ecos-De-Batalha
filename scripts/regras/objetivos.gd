class_name Objetivos
extends RefCounted
## Tudo o que tens em mãos, numa lista só: o guia, o trabalho, a palavra dada e as histórias dos companheiros.
## Cada um: {id, ic, tit, txt, onde (Vector2 ou INF), cor}


static func lista(m: Mundo) -> Array:
	var out := []
	var cp := Vidas.capitulo(m)
	if not cp.is_empty():
		out.append({"id": "vida", "ic": Vidas.V["mercenario"]["ic"], "tit": cp["tit"], "txt": cp["txt"], "onde": cp["onde"]})
	var k := Guia.atual(m)
	if k >= 0:
		out.append({"id": "guia", "ic": "flag-objective", "tit": m.L(Guia.P[k]["tit"]), "txt": Guia.texto(m, k), "onde": Guia.onde(m, k), "k": k})
	if not m.passagem.is_empty():
		var pp := int(m.passagem["para"])
		out.append({"id": "passagem", "ic": "sailboat", "tit": m.L("Em viagem"), "txt": m.L("Os navios levam-te a %s. Não tens de fazer nada: aproveita a vista.") % m.L(m.pov[pp]["nome"]), "onde": Vector2.INF})
	if not m.trabalho.is_empty():
		out.append({"id": "trabalho", "ic": "scroll-quill", "tit": m.L(Trabalhos.NOMES[m.trabalho["tipo"]]), "txt": Trabalhos.descrever(m, m.trabalho), "como": _como(m), "onde": Trabalhos.onde(m, m.trabalho)})
	if m.gloria.has("rasto"):
		var rt: Dictionary = m.gloria["rasto"]
		out.append({"id": "rasto", "ic": "binoculars", "tit": m.L("Pegadas grandes"), "txt": m.L(["Contaram-te de um bicho grande. Vai ver onde deixou pegadas.", "As pegadas continuam. Segue-as.", "O covil é aqui perto. Podes domá-lo ou matá-lo."][int(rt["n"])]), "onde": Covis.rasto_onde(m)})
	var kd := Covis.a_domar(m)
	if kd >= 0:
		out.append({"id": "domar", "ic": "hearts", "tit": m.L("Domar: %s") % m.L(Tipos.de(Covis.C[kd]["b"]).nome), "txt": Covis.dizer(m, kd), "onde": Covis.onde(m, kd)})
	if Dragao.pronto(m) and m.gloria.get("ossos_quentes", false):
		out.append({"id": "dragao", "ic": "dragon-head", "tit": m.L("Alguma coisa respira"), "txt": m.L("Vai aos Ossos de Vharn e sopra no corno, se te atreves. O dragão só acorda se fores tu a chamá-lo."), "onde": Dragao.COVIL})
	for p: Dictionary in m.promessas:
		if p["t"] == "convite":
			out.append({"id": "palavra", "ic": "lyre", "tit": m.L("Um convite"), "txt": m.L("Estão à tua espera em %s. Faltam %d dias.") % [m.L(m.pov[int(p["i"])]["nome"]), int(p["ate"]) - m.dia() + 1], "onde": m.porta(int(p["i"]))})
		else:
			var alvo := Vector2.INF
			var dm := INF
			var eu := m.jogador()
			for h in m.hostes:
				if h.lado == int(p["e"]) and h.classe == "hoste" and h.a_vista and Vector2(h.x, h.y).distance_to(Vector2(eu.x, eu.y)) < dm:
					dm = Vector2(h.x, h.y).distance_to(Vector2(eu.x, eu.y))
					alvo = Vector2(h.x, h.y)
			out.append({"id": "palavra", "ic": "crossed-swords", "tit": m.L("A tua palavra"), "txt": m.L("Vence um exército de %s. Faltam %d dias.") % [m.L(Mundo.REINOS[int(p["e"])]["curto"]), int(p["ate"]) - m.dia() + 1], "onde": alvo})
	for id: String in m.herois:
		if Missoes.a_escolher(m, id):
			out.append({"id": id, "ic": Herois.H[id]["ic"], "tit": m.L(Missoes.S[id]["nome"]), "txt": m.L("Falta decidires. Abre a companhia (F1)."), "onde": Vector2.INF})
			continue
		var e := Missoes.etapa(m, id)
		if not e.is_empty():
			var s := Vector2.INF
			if e.has("a"):
				var h2 := m.hoste(int(m.herois[id]["mis"]["h"])) if e["t"] == "luta" else null
				s = Vector2(h2.x, h2.y) if h2 != null else Missoes.onde(m, e["a"])
			out.append({"id": id, "ic": Herois.H[id]["ic"], "tit": m.L(Missoes.S[id]["nome"]), "txt": m.L(e["txt"]), "onde": s})
	return out


## Distância em palavras: rumo e dias de marcha.
static func longe(m: Mundo, s: Vector2) -> String:
	var eu := m.jogador()
	if s == Vector2.INF or eu == null:
		return ""
	var v := s - Vector2(eu.x, eu.y)
	if v.length() < 260.0:
		return m.L("é aqui")
	var dias := v.length() * 1.25 / (eu.velocidade() * Mundo.MARCHA * 24.0)
	var quanto := m.L("menos de um dia") if dias < 0.8 else (m.L("um dia") if dias < 1.5 else m.L("%d dias") % roundi(dias))
	return m.L("a %s · %s") % [rumo(v), quanto]


static func rumo(v: Vector2) -> String:
	return Lingua.t(["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"][posmod(roundi(v.angle() / (TAU / 8.0)), 8)])


## As direções custam contas: só se refazem quando a companhia muda de sítio.
static var _como_chave := []
static var _como_txt := ""
static func _como(m: Mundo) -> String:
	var eu := m.jogador()
	var ch := [m.trabalho.get("tipo"), m.trabalho.get("feito", false), m.trabalho.get("de"), m.trabalho.get("para", -1), roundi(eu.x / 700.0), roundi(eu.y / 700.0), int(m.trabalho.get("vh", 0.0)), int(m.hora - float(m.trabalho.get("vh", m.hora))), eu.carga.get(m.trabalho.get("bem", ""), 0)]
	if ch != _como_chave:
		_como_chave = ch
		_como_txt = Trabalhos.como(m, m.trabalho, Vector2(eu.x, eu.y))
	return _como_txt
