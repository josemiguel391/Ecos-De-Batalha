class_name Cronica
extends RefCounted
## O livro que se escreve sozinho: cada batalha, casamento, traição ou cidade tomada vira uma página.
## m.cronica: [{dia, est, cena, tit, ta, txt, xa}]. Os textos ficam na língua de origem e traduzem-se ao ler.

const MAX := 160
## A miniatura de cada género de página (posição em imagens/ui/cronica.png).
const CENAS := {"partida": 0, "vitoria": 1, "derrota": 2, "mar": 3, "cerco": 4, "tomada": 5, "casamento": 6, "nascimento": 7, "morte": 8, "traicao": 9, "dragao": 10, "obra": 11, "paz": 12, "jura": 13, "coroa": 14, "adeus": 15}
const VIT := ["Eram %d contra %d. Ao fim do dia, os que sobravam deles corriam.", "%d dos nossos, %d dos outros. Quem lá esteve diz que o chão tremia.", "Foram %d a entrar contra %d. Jantámos na tenda deles."]
const DER := ["Eram %d contra %d. Não chegou. Os que voltaram não falaram ao jantar.", "%d dos nossos, %d dos outros. Perdemos o campo, a carga e alguns bons amigos."]


## Escreve uma página. "ta" e "xa" são o que entra nos espaços do título e do texto.
static func nota(m: Mundo, cena: String, tit: String, txt: String, ta: Array = [], xa: Array = []) -> void:
	m.cronica.append({"dia": m.dia(), "est": Vida.estacao(m), "cena": cena, "tit": tit, "ta": ta, "txt": txt, "xa": xa})
	if m.cronica.size() > MAX:
		m.cronica.remove_at(1)


static func _enche(m: Mundo, s: String, a: Array) -> String:
	if a.is_empty():
		return m.L(s)
	return m.L(s) % a.map(func(v: Variant) -> Variant: return m.L(v) if v is String else v)


static func titulo(m: Mundo, p: Dictionary) -> String:
	return _enche(m, p["tit"], p["ta"])


static func texto(m: Mundo, p: Dictionary) -> String:
	return _enche(m, p["txt"], p["xa"])


static func onde(m: Mundo) -> String:
	var eu := m.jogador()
	var melhor := ""
	var dm := INF
	for i in m.pov.size():
		var d := Vector2(eu.x, eu.y).distance_to(m.porta(i))
		if d < dm:
			dm = d
			melhor = m.pov[i]["nome"]
	return melhor


## Chamado depois de cada batalha tua.
static func batalha(m: Mundo, ganhou: bool, eles: Hoste, meus: int, deles: int, mar: bool) -> void:
	if ganhou and deles < 25 and m.vencidas > 3:
		return                       # escaramuças pequenas não merecem tinta
	var lista: Array = VIT if ganhou else DER
	nota(m, "mar" if mar else ("vitoria" if ganhou else "derrota"), ("A batalha de %s" if not mar else "A batalha no mar de %s") if ganhou else "O dia mau de %s", lista[m.rng.randi() % lista.size()], [onde(m)], [meus, deles])
	m.cronica[-1]["contra"] = eles.nome


## O que acontece no mundo e merece página.
static func ouviu(m: Mundo, e: Dictionary) -> void:
	var t := String(e.get("texto", ""))
	match String(e["tipo"]):
		"familia":
			if e.get("ic", "") == "hearts" and int(e.get("lado", 0)) == 0:
				_solta(m, "casamento", "Um casamento", t)
			elif e.get("ic", "") == "baby-face":
				_solta(m, "nascimento", "Um nascimento", t)
		"sucessao":
			_solta(m, "morte", "Morreu quem mandava", t)
		"fama":
			_solta(m, "traicao", "Uma traição", t)
		"jura":
			_solta(m, "jura", "Uma jura", t)
		"feudo":
			_solta(m, "jura", "A primeira terra", t)
		"tomada":
			_solta(m, "tomada", "As portas abriram-se", t)
		"conquista":
			if e.get("minha", false):
				_solta(m, "derrota", "Uma terra perdida", t)
		"dragao":
			if e.get("grande", false):
				_solta(m, "dragao", "O dragão", t)
		"maravilha":
			_solta(m, "obra", "Uma maravilha", t)
		"vitoria":
			_solta(m, "coroa", "O fim que toda a gente esperava", t)
		"fim_campanha":
			_solta(m, "adeus", "A última página", t)
		"guerra":
			if e.get("falsa", false):
				_solta(m, "traicao", "Uma carta que não era", t)
		"heroi":
			if e.get("ic", "") == "exit-door":
				_solta(m, "adeus", "Alguém se foi embora", t)
		"missao":
			if e.get("fim", false):
				_solta(m, "paz", String(Missoes.S[e["heroi"]]["nome"]), t)


## Uma página com um texto já feito (e já traduzido).
static func _solta(m: Mundo, cena: String, tit: String, txt: String) -> void:
	nota(m, cena, tit, txt)


## O livro inteiro numa página para o navegador, com as miniaturas lá dentro.
static func exportar(m: Mundo, imagem: Image) -> String:
	var h := "<!doctype html><html><head><meta charset='utf-8'><title>%s</title><style>body{background:#2a1610;margin:0;padding:40px 16px;font:19px/1.6 Georgia,serif;color:#24120e}main{max-width:720px;margin:auto;background:#eed9a6;padding:48px 56px;border:6px double #9a6a34}h1{text-align:center;font-size:44px;margin:0 0 4px}h2{color:#9c1f1a;margin:8px 0 2px}img{width:100%%;image-rendering:pixelated;border:4px solid #7a1f1a;box-sizing:border-box}section{margin:44px 0;break-inside:avoid}small{color:#62411f}p{margin:6px 0}</style></head><body><main><h1>%s</h1><p style='text-align:center'><small>%s</small></p>" % [m.L("A crónica da companhia"), m.L("A crónica da companhia"), m.L("Contada pelo Gil, que exagera.") + " " + m.L("Dia %d") % m.dia()]
	var feitas := {}
	for p: Dictionary in m.cronica:
		var k := int(CENAS.get(p["cena"], 0))
		if not feitas.has(k):
			@warning_ignore("integer_division")
			feitas[k] = Marshalls.raw_to_base64(imagem.get_region(Rect2i(k % 2 * 500, k / 2 * 156, 500, 156)).save_png_to_buffer())
		h += "<section><img src='data:image/png;base64,%s'><h2>%s</h2><small>%s</small><p>%s</p></section>" % [feitas[k], titulo(m, p).xml_escape(), (m.L("Dia %d") % int(p["dia"]) + ", " + m.L(Vida.ESTACOES[int(p["est"])]).to_lower()), texto(m, p).xml_escape()]
	h += "</main></body></html>"
	var pasta := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if pasta == "" or not DirAccess.dir_exists_absolute(pasta):
		pasta = OS.get_user_data_dir()
	var onde_ := pasta.path_join("Echoes of Battle - %s.html" % Time.get_date_string_from_system())
	var f := FileAccess.open(onde_, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(h)
	f.close()
	return onde_
