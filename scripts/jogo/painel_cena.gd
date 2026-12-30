class_name PainelCena
extends RefCounted
## As conversas a meio do caminho: quem aparece na estrada, o rival, os duelos e as noites à fogueira.
## Lê Mundo.cena através de Estrada.cena() e desenha quem fala, o que diz e as tuas respostas.

var ui: Interface
var jogo: Jogo
var caixa: PanelContainer
var _corpo: VBoxContainer
var _assin := ""
var _mexe: Quadro                     ## o desenho que se mexe: a arena ou a fogueira
var _justa := {}                       ## a lança que se está a correr: {fase, t, alvo, zona, larg}
var _espaco_antes := false
var _passo := {}                       ## o duelo que se está a ver: {vai, k, bem, t}


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	caixa = PanelContainer.new()
	caixa.theme = Tema.tema_de("cronica")
	caixa.visible = false
	ui.raiz.add_child(caixa)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 10)
	caixa.add_child(_corpo)


func aberta() -> bool:
	return caixa != null and caixa.visible


## Chamado a cada imagem pelo painel do mapa.
func ver(delta: float) -> void:
	var m := jogo.mundo
	if m == null or m.cena.is_empty() or not m.encontro.is_empty():
		if caixa.visible:
			caixa.visible = false
			_assin = ""
		return
	if not _passo.is_empty():
		_passo["t"] = float(_passo["t"]) + delta
		if float(_passo["t"]) > 1.5:
			_passo = {}
			_assin = ""
	_ver_justa(m, delta)
	if _mexe != null and is_instance_valid(_mexe):
		_mexe.queue_redraw()
	var a := str(m.cena)
	if a != _assin:
		_assin = a
		_refazer(m)
	var jan := ui.raiz.size
	if caixa.size.y > caixa.get_combined_minimum_size().y + 1.0:
		caixa.reset_size()
	caixa.position = ((jan - caixa.size) / 2.0).round()


func _refazer(m: Mundo) -> void:
	Tema.usar("cronica")
	caixa.add_theme_stylebox_override("panel", Tema.papel(12.0, 12.0))
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		c.queue_free()
	var q := Estrada.cena(m)
	caixa.visible = true
	caixa.move_to_front()
	if q.get("noite", false):
		_noite(m, q)
	elif q.get("duelo", false):
		_duelo(m, q)
	elif q.get("justa", false):
		_fazer_justa(m, q)
	else:
		var v: VBoxContainer
		if q.get("tabua", false):
			_corpo.add_child(_tabua(m))
		if q.has("vet"):
			v = _com_vet(q)
		elif q.has("heroi"):
			v = _com_heroi(q)
		elif q.has("bicho"):
			v = _com_bicho(m, q)
		elif q.has("lugar"):
			v = _com_lugar(q)
		elif q.get("herdar", false):
			v = _herdar(m, q)
		elif int(q["cara"]) >= 0:
			v = Ui.conversa(_corpo, int(q["cara"]), String(q["nome"]), String(q["fala"]), 560.0, Vector2(192, 224))
		else:
			v = _sem_cara(q)
		_respostas(v, q)
	caixa.reset_size()


## O luto: o retrato de quem não voltou.
func _com_vet(q: Dictionary) -> VBoxContainer:
	var l := Ui.linha(16)
	_corpo.add_child(l)
	l.add_child(Rosto.quadro(q["vet"], Vector2(200, 232)))
	var v := Ui.coluna(6)
	l.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 23, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 560.0))
	return v


func _com_heroi(q: Dictionary) -> VBoxContainer:
	var l := Ui.linha(16)
	_corpo.add_child(l)
	l.add_child(Ui.retrato(String(q["heroi"]), 4.0))
	var v := Ui.coluna(6)
	l.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 23, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 560.0))
	return v


## Uma criatura no covil dela.
const LUGAR_DE := {"golem": "forja", "troll": "neve", "minotauro": "labirinto", "escorpiao": "deserto", "leao": "templo", "grifo": "falesia", "lobo": "penumbra", "cogumelo": "cogumelos"}


func _com_bicho(m: Mundo, q: Dictionary) -> VBoxContainer:
	var b := String(q["bicho"])
	var d := Quadro.new()
	d.custom_minimum_size = Vector2(780, 300)
	d.clip_contents = true
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var deitado: bool = m.cena["p"] == "venceu"
	d.pintor = func(ci: Control) -> void:
		var lg: String = LUGAR_DE[b]
		pintar_lugar(ci, lg, Rect2(0, 0, 780, 300), 2.0, 0.5)
		var qd := 11 if deitado else int(Time.get_ticks_msec() / 620.0) & 1
		ci.draw_rect(Rect2(320, 268, 150, 9), Color(0.02, 0.02, 0.06, 0.35))
		ci.draw_texture_rect_region(Conto._im("colossos"), Rect2(390 - 184, (294 if b == "golem" else 274) - 296, 416, 320), Rect2(qd * 208, Colossos.linha(b) * 160, 208, 160))
	_corpo.add_child(d)
	_mexe = d
	var v := Ui.coluna(6)
	_corpo.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 23, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 772.0))
	return v


## Um sítio em vez de uma cara.
func _com_lugar(q: Dictionary) -> VBoxContainer:
	var d := Quadro.new()
	d.custom_minimum_size = Vector2(780, 246)
	d.clip_contents = true
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.pintor = func(ci: Control) -> void:
		pintar_lugar(ci, String(q["lugar"]), Rect2(0, 0, 780, 246), 2.0)
	_corpo.add_child(d)
	var v := Ui.coluna(6)
	_corpo.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 23, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 772.0))
	return v


## Um dos sítios das cenas curtas, cortado para caber numa moldura.
static func pintar_lugar(ci: CanvasItem, nome: String, r: Rect2, e: float, meio: float = 0.5, cor: Color = Color.WHITE) -> void:
	var t := r.size / e
	var o := Vector2(clampf(640.0 * meio - t.x / 2.0, 0.0, 640.0 - t.x), clampf(212.0 - t.y, 0.0, 224.0 - t.y)).round()
	for s: String in ["", "_f"]:
		ci.draw_texture_rect_region(Conto._im("lugares/" + nome + s), r, Rect2(o, t), cor)
	ci.draw_rect(r.grow(-1), Color("2a1608"), false, 3.0)
	ci.draw_rect(r.grow(-4), Color("c99532"), false, 2.0)


## Quem pega na bandeira: uma ficha por cada um que pode.
func _herdar(m: Mundo, q: Dictionary) -> VBoxContainer:
	var v := Ui.coluna(8)
	_corpo.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 28, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 900.0))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for h: Dictionary in q["quem"]:
		var cx := Ui.caixa("", 8.0, 6.0)
		cx.custom_minimum_size = Vector2(452, 0)
		g.add_child(cx)
		var l := Ui.linha(12)
		cx.add_child(l)
		if h["t"] == "heroi":
			l.add_child(Ui.retrato(String(h["k"]), 2.0))
		else:
			l.add_child(Rosto.quadro({"cara": h["cara"], "eq": {"elmo": 0, "corpo": 0, "arma": 0, "escudo": 0}, "fer": [], "suj": 0.0, "vivo": true}, Vector2(104, 120)))
		var c := Ui.coluna(3)
		l.add_child(c)
		c.add_child(Ui.texto(Lingua.t(String(h["nome"])), 20, Tema.OSSO, Tema.pixel))
		c.add_child(Ui.texto(Lingua.t("%s · %d anos") % [String(h["quem"]), int(h["idade"])] if h["t"] != "heroi" else String(h["quem"]), 14, Tema.CINZA))
		c.add_child(Ui.par(String(h["traz"]), 15, Tema.CLARO, 300.0))
		c.add_child(Ui.botao(Lingua.t("Dar-lhe a bandeira"), func() -> void: Vidas.passar(m, h, String(m.cena["como"]))))
	return v


# ---------- o torneio ----------

## A tábua dos oito nomes, com quem já passou.
func _tabua(m: Mundo) -> Control:
	var c := m.cena
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(772, 236)
	var nome := func(k: int) -> String: return Torneio._nome(m) if k < 0 else Lingua.t(String(Torneio.GENTE[k][0]))
	q.pintor = func(ci: Control) -> void:
		var f := Tema.texto_forte
		ci.draw_rect(Rect2(0, 0, 772, 236), Color("3a2212"))
		ci.draw_rect(Rect2(3, 3, 766, 230), Color("6b4526"))
		for k in 6:
			ci.draw_rect(Rect2(3, 3 + k * 39, 766, 1), Color("4a2e18"))
		var y_de := func(volta: int, k: int) -> float: return 26.0 + 27.0 * ([k, k * 2 + 0.5, k * 4 + 1.5][volta] as float)
		var listas: Array = [c["lista"], c["ganhos"][0], c["ganhos"][1]]
		for v in 3:
			var n := [8, 4, 2][v] as int
			for k in n:
				var x := 16.0 + v * 256.0
				var y: float = y_de.call(v, k)
				var ha: bool = k < (listas[v] as Array).size()
				var quem := int(listas[v][k]) if ha else 99
				var cx := Rect2(x, y - 13.0, 222, 23)
				ci.draw_rect(cx, Color("ead2a0") if ha else Color("b8976a"))
				ci.draw_rect(cx, Color("c99532") if ha and quem < 0 else Color("4a2c14"), false, 2.0 if ha and quem < 0 else 1.0)
				if ha:
					var fora: bool = v < 2 and not (listas[v + 1] as Array).is_empty() and not quem in (listas[v + 1] as Array)
					ci.draw_string(f, Vector2(x + 8, y + 5), nome.call(quem), HORIZONTAL_ALIGNMENT_LEFT, 210, 15, Tema.CARMIM_TINTA if quem < 0 else (Color("9a8260") if fora else Color("3a2212")))
					if fora:
						ci.draw_line(Vector2(x + 6, y - 1), Vector2(x + 200, y - 1), Color("8a2a20"), 2.0)
				if v > 0:
					var ya: float = y_de.call(v - 1, k * 2)
					var yb: float = y_de.call(v - 1, k * 2 + 1)
					ci.draw_line(Vector2(x - 18, ya), Vector2(x - 18, yb), Color("e2b04a"), 2.0)
					ci.draw_line(Vector2(x - 34, ya), Vector2(x - 18, ya), Color("e2b04a"), 2.0)
					ci.draw_line(Vector2(x - 34, yb), Vector2(x - 18, yb), Color("e2b04a"), 2.0)
					ci.draw_line(Vector2(x - 18, y), Vector2(x, y), Color("e2b04a"), 2.0)
	return q


const CORRIDA := 2.3                   ## segundos de galope até ao choque


func _fazer_justa(m: Mundo, q: Dictionary) -> void:
	var c := m.cena
	if _justa.is_empty():
		_justa = {"fase": "espera", "t": 0.0, "alvo": 0, "zona": 0.7, "larg": 0.2}
	var a := Quadro.new()
	a.custom_minimum_size = Vector2(772, 300)
	a.clip_contents = true
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.pintor = func(ci: Control) -> void: _pintar_justa(ci, m)
	a.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_picar(m))
	_corpo.add_child(a)
	_mexe = a
	var v := Ui.conversa(_corpo, int(q["cara"]), String(q["nome"]), _fala_justa(m), 600.0, Vector2(144, 168))
	var h := Ui.linha(8)
	v.add_child(h)
	if c.has("acabou"):
		h.add_child(Ui.botao(Lingua.t("Seguir") if c["acabou"] else Lingua.t("Aceitar a derrota"), func() -> void:
			_justa = {}
			Torneio._passar(m, m.cena["acabou"])
			_assin = ""))
		return
	h.add_child(Ui.texto(Lingua.t("Apontar a lança:"), 17, Tema.OSSO, Tema.texto_forte))
	for k in 3:
		var al: Dictionary = Torneio.ALVOS[k]
		h.add_child(Ui.botao(Lingua.t(String(al["nome"])), func() -> void: _largar(m, k), true, Lingua.t(String(al["dica"]))))
	v.add_child(Ui.par(Lingua.t("Escolhe o alvo e arranca. Depois carrega em espaço (ou na liça) quando a marca entrar na faixa dourada."), 14, Tema.CINZA, 600.0))


func _fala_justa(m: Mundo) -> String:
	var c := m.cena
	var ul: Dictionary = c.get("ultima", {})
	if ul.is_empty():
		return Lingua.t("O teu cavalo já viu isto e não está impressionado.")
	if ul["queda"]:
		return Lingua.t("Em cheio no elmo! Sai da sela, dá uma volta no ar e aterra sentado, com muita dignidade.")
	if c.has("acabou"):
		return Lingua.t("Três lanças. %d a %d. Passas à final!") % [int(c["pt"][0]), int(c["pt"][1])] if c["acabou"] else Lingua.t("Três lanças. %d a %d. Desta vez não.") % [int(c["pt"][0]), int(c["pt"][1])]
	if int(ul["meu"]) > 0 and int(ul["dele"]) > 0:
		return Lingua.t("As duas lanças partem-se ao mesmo tempo. O povo gosta mais assim.")
	if int(ul["meu"]) > 0:
		return Lingua.t("A lança faz-se em lascas no peito dele. A tua mão ficou a tremer, mas não digas a ninguém.")
	if int(ul["dele"]) > 0:
		return Lingua.t("Acertaste no ar. O ar não se queixou. Ele acertou em ti.")
	return Lingua.t("Passaram um pelo outro sem se tocar, como primos num casamento.")


func _largar(m: Mundo, k: int) -> void:
	if String(_justa.get("fase", "")) != "espera":
		return
	_justa = {"fase": "corre", "t": 0.0, "alvo": k, "zona": randf_range(0.58, 0.86), "larg": float(Torneio.ALVOS[k]["larg"]) + float(m.cena["mao_eu"])}
	jogo.som.tocar("carga", 0.7)
	_assin = str(m.cena)


## O jogador carregou: é agora que a lança desce.
func _picar(_m: Mundo) -> void:
	if String(_justa.get("fase", "")) == "corre" and not _justa.has("pos"):
		_justa["pos"] = float(_justa["t"]) / CORRIDA
		jogo.som.tocar("silvo", 0.7)


func _ver_justa(m: Mundo, delta: float) -> void:
	var esp := Input.is_physical_key_pressed(KEY_SPACE)
	if m.cena.get("p", "") != "justa":
		_justa = {}
		_espaco_antes = esp
		return
	if _justa.is_empty():
		return
	if esp and not _espaco_antes:
		_picar(m)
	_espaco_antes = esp
	_justa["t"] = float(_justa["t"]) + delta
	if _justa["fase"] == "corre" and float(_justa["t"]) >= CORRIDA:
		var erro := absf(float(_justa.get("pos", 9.0)) - float(_justa["zona"]))
		var ul := Torneio.embate(m, int(_justa["alvo"]), erro)
		_justa["fase"] = "choque"
		_justa["t"] = 0.0
		_justa["ul"] = ul
		_assin = str(m.cena)
		jogo.som.tocar("estrondo_ferro" if int(ul["meu"]) + int(ul["dele"]) > 0 else "silvo", 1.0)
		if int(ul["meu"]) > 0:
			jogo.som.tocar("brado", 0.7)
	elif _justa["fase"] == "choque" and float(_justa["t"]) > 2.2:
		_justa = {"fase": "espera", "t": 0.0, "alvo": 0, "zona": 0.7, "larg": 0.2}
		_assin = ""


func _pintar_justa(ci: Control, m: Mundo) -> void:
	var c := m.cena
	if c.get("p", "") != "justa" or _justa.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0
	ci.draw_texture_rect(Mapa.tex("ui/lica"), Rect2(0, 0, 772, 300), false)
	var fase: String = _justa["fase"]
	var p := float(_justa["t"])
	var xa := 90.0
	var xb := 682.0
	var pa := Lutador.PARADO + (int(t * 1.4) & 1)
	var pb := Lutador.PARADO + (int(t * 1.4 + 0.5) & 1)
	var tr := 0.0
	var ul: Dictionary = _justa.get("ul", {})
	if fase == "corre":
		var k := p / CORRIDA
		var f := k * k
		xa = lerpf(90.0, 318.0, f)
		xb = lerpf(682.0, 454.0, f)
		pa = Lutador.CORRER + int(t * (6.0 + 8.0 * k)) % 6
		pb = Lutador.CORRER + int(t * (6.0 + 8.0 * k) + 2.0) % 6
	elif fase == "choque":
		xa = 318.0 + p * 170.0
		xb = 454.0 - p * 170.0
		tr = 5.0 if p < 0.18 and int(ul["meu"]) + int(ul["dele"]) > 0 else 0.0
		pa = Lutador.GOLPE_A + 2 if p < 0.35 else Lutador.CORRER + int(t * 9.0) % 6
		pb = Lutador.GOLPE_A + 2 if p < 0.35 else Lutador.CORRER + int(t * 9.0 + 2.0) % 6
		if int(ul["dele"]) > 0 and p > 0.12 and p < 0.8:
			pa = Lutador.SOFRE
		if int(ul["meu"]) > 0 and p > 0.12 and p < 0.8:
			pb = Lutador.SOFRE
		if ul["queda"] and p > 0.3:
			pb = Lutador.CAIR + mini(2, int((p - 0.3) * 6.0))
			xb = 454.0 - minf(p, 0.7) * 120.0
	var o := Vector2(sin(t * 60.0), cos(t * 47.0)) * tr
	_boneco(ci, int(Torneio.GENTE[Torneio.adversario(m)][2]), "cavalaria", Vector2(xb, 246) + o, pb, true, 3.0)
	# a barreira, entre os dois
	for k2 in 25:
		ci.draw_rect(Rect2(-8 + k2 * 32, 236, 32, 20), Color("b8342e") if k2 % 2 == 0 else Color("eee2c4"))
		ci.draw_rect(Rect2(-8 + k2 * 32, 252, 32, 4), Color("7a1f1c") if k2 % 2 == 0 else Color("b8a884"))
	ci.draw_rect(Rect2(0, 232, 772, 4), Color("6b4526"))
	_boneco(ci, 0, "cavalaria", Vector2(xa, 282) + o, pa, false, 3.0)
	if fase == "choque" and p < 0.6:
		for k3 in 26:
			var an := k3 * 2.399
			var d := p * (120.0 + (k3 * 37) % 90)
			var pl := Vector2(386, 150) + Vector2(cos(an), sin(an) * 0.7 + p * 0.9) * d
			if int(ul["meu"]) + int(ul["dele"]) > 0:
				ci.draw_rect(Rect2((pl / 4.0).floor() * 4.0, Vector2(8 if k3 % 3 == 0 else 4, 4)), [Color("e8cf9a"), Color("a87c4a"), Color("fff6d0")][k3 % 3])
	# a régua do momento certo
	if fase == "corre":
		var r := Rect2(186, 20, 400, 22)
		ci.draw_rect(r.grow(4), Color("2a1509"))
		ci.draw_rect(r, Color("6b4526"))
		var z := float(_justa["zona"])
		var l := float(_justa["larg"])
		ci.draw_rect(Rect2(r.position.x + 400.0 * (z - l), 20, 400.0 * minf(l * 2.0, 1.0 - z + l), 22), Color("e2b04a"))
		ci.draw_rect(Rect2(r.position.x + 400.0 * (z - l * 0.4), 20, 400.0 * l * 0.8, 22), Color("fff0b0"))
		var pm := float(_justa.get("pos", p / CORRIDA))
		ci.draw_rect(Rect2(r.position.x + 400.0 * pm - 3, 14, 6, 34), Color("d8343a") if not _justa.has("pos") else Color("f6f0e0"))
	# os pontos
	for ld in 2:
		var x := 16.0 if ld == 0 else 772.0 - 66.0
		ci.draw_rect(Rect2(x, 14, 50, 40), Color("2a1509"))
		ci.draw_rect(Rect2(x + 3, 17, 44, 34), Color("ead2a0"))
		ci.draw_string(Tema.pixel, Vector2(x, 46), str(int(c["pt"][ld])), HORIZONTAL_ALIGNMENT_CENTER, 50, 30, Tema.CARMIM_TINTA)
	ci.draw_rect(Rect2(1, 1, 770, 298), Color("2a1509"), false, 4.0)
	ci.draw_rect(Rect2(5, 5, 762, 290), Color("c99532"), false, 2.0)


## Um cão ou um monte de ossos não têm retrato: têm um desenho.
func _sem_cara(q: Dictionary) -> VBoxContainer:
	var l := Ui.linha(16)
	_corpo.add_child(l)
	var d := Quadro.new()
	d.custom_minimum_size = Vector2(200, 232)
	var cao: bool = int(q["cara"]) == -1
	d.pintor = func(ci: Control) -> void:
		ci.draw_rect(Rect2(0, 0, 200, 232), Color("2a1608"))
		ci.draw_rect(Rect2(2, 2, 196, 228), Color("c99532"))
		ci.draw_rect(Rect2(5, 5, 190, 222), Color("2f3a22") if cao else Color("2a1216"))
		ci.draw_circle(Vector2(90, 96), 84.0, Color("4a5a30") if cao else Color("6a2418"))
		if cao:
			Cao.desenhar(ci, Vector2(100, 196), 9.0, false, 0, jogo.interface.raiz.get_tree().get_frame() / 20)
		else:
			ci.draw_texture_rect_region(Mapa.tex("dragao"), Rect2(10, 40, 180, 150), Rect2(Vector2.ZERO, Mapa.tex("dragao").get_size()))
	l.add_child(d)
	var v := Ui.coluna(6)
	l.add_child(v)
	v.add_child(Ui.texto(String(q["nome"]), 21, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 560.0))
	return v


func _respostas(v: Container, q: Dictionary) -> void:
	for o: Dictionary in q["op"]:
		var b := Ui.resposta(String(o["txt"]), func() -> void:
			(o["faz"] as Callable).call()
			_assin = "", bool(o["pode"]), String(o.get("dica", "")), String(o["nota"]), 560.0)
		v.add_child(b)


# ---------- à fogueira ----------

func _noite(m: Mundo, q: Dictionary) -> void:
	var ceu := Quadro.new()
	ceu.custom_minimum_size = Vector2(1040, 380)
	ceu.clip_contents = true
	ceu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gente: Array = m.herois.keys().filter(func(id: String) -> bool: return Herois.apto(m, id))
	ceu.pintor = func(ci: Control) -> void: _pintar_noite(ci, m, gente, q)
	_corpo.add_child(ceu)
	_mexe = ceu
	var l := Ui.linha(16)
	_corpo.add_child(l)
	if q.has("linhas"):
		l.add_child(Ui.retrato(q["a"], 2.0))
		var v := Ui.coluna(5)
		v.custom_minimum_size = Vector2(760, 0)
		l.add_child(v)
		for ln: Array in q["linhas"]:
			var h := Ui.linha(8)
			v.add_child(h)
			var de_a: bool = ln[0] == q["a"]
			var nm := Ui.texto(Lingua.t(String(Herois.H[ln[0]]["nome"])).get_slice(" ", 0), 17, Tema.CARMIM_TINTA if de_a else Tema.AZUL_TINTA, Tema.pixel)
			nm.custom_minimum_size = Vector2(96, 0)
			nm.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(nm)
			h.add_child(Ui.par(("“%s”" if Lingua.atual == "en" else "«%s»") % String(ln[1]), 18, Tema.OSSO, 640.0))
		_respostas(v, q)
		l.add_child(Ui.retrato(q["b"], 2.0))
	else:
		var v2 := Ui.coluna(8)
		l.add_child(v2)
		v2.add_child(Ui.par(String(q["fala"]), 18, Tema.OSSO, 1000.0))
		_respostas(v2, q)


func _pintar_noite(ci: Control, m: Mundo, gente: Array, q: Dictionary) -> void:
	ci.draw_texture_rect(Mapa.tex("ui/noite"), Rect2(0, 0, 1040, 380), false)
	var t := Time.get_ticks_msec() / 1000.0
	var f := Vector2(520, 330)
	# estrelas que piscam e uma que cai de vez em quando
	for k in 26:
		var e := Vector2(fmod(k * 173.7, 1040.0), fmod(k * 97.3, 210.0))
		if sin(t * (1.0 + k % 4 * 0.4) + k) > 0.6:
			ci.draw_rect(Rect2(e.floor(), Vector2(2, 2)), Color(1, 0.98, 0.9, 0.8))
	var ca := fmod(t, 11.0)
	if ca < 0.7:
		var s0 := Vector2(760, 30) + Vector2(-260, 90) * ca
		ci.draw_line(s0, s0 + Vector2(40, -14), Color(1, 1, 0.9, 1.0 - ca), 2.0)
	# a luz do lume no chão
	for k in 5:
		ci.draw_set_transform(f + Vector2(0, 10), 0.0, Vector2(1.0, 0.28))
		ci.draw_circle(Vector2.ZERO, 300.0 - k * 50.0 + 6.0 * sin(t * 7.0 + k), Color(1.0, 0.5, 0.16, 0.055))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# a companhia à volta: quem fala está mais perto do lume
	for k in gente.size():
		var id: String = gente[k]
		var fala: bool = id in [q.get("a", ""), q.get("b", "")]
		var lado := -1.0 if (k % 2 == 0) else 1.0
		var x := f.x + lado * (90.0 + (k / 2) * 74.0)
		if id == q.get("a", ""):
			x = f.x - 62.0
		elif id == q.get("b", ""):
			x = f.x + 62.0
		var y := f.y + 14.0 + (k % 3) * 9.0 + (6.0 if fala else 0.0)
		_sentado(ci, id, Vector2(x, y), x < f.x, t, fala)
	# o lume
	for k in 26:
		var fz := fposmod(t * 1.7 + k * 0.37, 1.0)
		var larg := (1.0 - fz) * 20.0
		var px := f.x + sin(k * 12.9 + t * 5.0) * larg
		ci.draw_rect(Rect2((Vector2(px, f.y + 6.0 - fz * 62.0) / 4.0).floor() * 4.0, Vector2(8, 8) * (1.2 - fz * 0.6)), [Color("fff3b0"), Color("ffc24a"), Color("f2792e"), Color("c8402a")][mini(3, int(fz * 4.4))])
	for k in 3:
		ci.draw_line(f + Vector2(-22 + k * 14, 12), f + Vector2(-4 + k * 12, 4), Color("4a2c18"), 6.0)
	for k in 9:
		var fa := fposmod(t * 0.35 + k * 0.111, 1.0)
		ci.draw_rect(Rect2((f + Vector2(sin(t + k * 2.0) * 26.0 * fa, -50.0 - fa * 150.0)).floor(), Vector2(2, 2)), Color(1.0, 0.7, 0.3, 1.0 - fa))
	if m.gloria.has("cao"):
		Cao.desenhar(ci, f + Vector2(30, 44), 4.0, true, 1, int(t * 1.5))


## Um companheiro sentado: um vulto com a cor da roupa, o cabelo e o lume a dar-lhe na cara.
func _sentado(ci: Control, id: String, p: Vector2, direita: bool, t: float, fala: bool) -> void:
	var c: Array = {"brites": ["8b95a1", "94381e"], "tome": ["48623c", "48623c"], "inacia": ["2b56b4", "e8e4f0"], "baltasar": ["6c432a", "bd7e58"], "leonor": ["7c2850", "221f2e"], "gil": ["a8242a", "2b56b4"],
		"zuleima": ["2290a0", "a8242a"], "ursel": ["5e2e25", "ea7c30"], "bento": ["62462e", "664430"], "xica": ["44356c", "44356c"]}.get(id, ["6b6a76", "343042"])
	var roupa := Color(String(c[0]))
	var cab := Color(String(c[1]))
	var s := 1.0 if direita else -1.0
	var u := 4.0
	var g := 1.25 if id == "ursel" else 1.0
	var b := roundf(sin(t * (6.0 if fala else 1.6) + p.x)) * (1.0 if fala else 0.5) * 2.0
	p = (p / u).floor() * u
	var blocos := [[-3, -7, 6, 7, roupa.darkened(0.35)], [-3 if direita else 0, -2, 7, 3, roupa.darkened(0.5)], [-2, -12, 5, 5, Color("d6a070")], [-3, -14, 6, 3, cab], [-3 if direita else 2, -13, 2, 5, cab]]
	for bl: Array in blocos:
		ci.draw_rect(Rect2(p + Vector2(float(bl[0]) * g, float(bl[1]) * g) * u - Vector2(2, 2) + Vector2(0, b if float(bl[1]) < -8 else 0.0), Vector2(float(bl[2]), float(bl[3])) * u * g + Vector2(4, 4)), Color("0c0a14"))
	for bl2: Array in blocos:
		ci.draw_rect(Rect2(p + Vector2(float(bl2[0]) * g, float(bl2[1]) * g) * u + Vector2(0, b if float(bl2[1]) < -8 else 0.0), Vector2(float(bl2[2]), float(bl2[3])) * u * g), bl2[4])
	# o lado que apanha a luz
	var lx := 2.0 if direita else -3.0
	ci.draw_rect(Rect2(p + Vector2(lx * g, -7.0 * g) * u, Vector2(u, 6.0 * u * g)), roupa.lerp(Color("ffb060"), 0.45))
	ci.draw_rect(Rect2(p + Vector2((2.0 if direita else -2.0) * g, -11.0 * g) * u + Vector2(0, b), Vector2(u, 4.0 * u * g)), Color("ffd09a"))
	if fala and int(t * 5.0) % 3 != 0:
		ci.draw_rect(Rect2(p + Vector2(1.0 * s - 0.5, -9.0) * u + Vector2(0, b), Vector2(u, u)), Color("4a1c18"))


# ---------- duelo ----------

## Os dois bonecos frente a frente, em grande, com os mesmos golpes da batalha.
func _duelo(m: Mundo, q: Dictionary) -> void:
	var c := m.cena
	if c.get("ult", -1) is Array and _passo.is_empty() and c.get("visto", null) != c["ult"]:
		c["visto"] = c["ult"]
		_passo = {"vai": c["ult"][0], "k": c["ult"][1], "bem": c["ult"][2], "t": 0.0}
		jogo.som.tocar("silvo", 0.7)
		jogo.som.tocar("lamina" if int(c["ult"][1]) == 0 else ("escudo" if int(c["ult"][1]) == 2 else "carne"), 0.8)
		_assin = str(m.cena)
	var arena := Quadro.new()
	arena.custom_minimum_size = Vector2(772, 300)
	arena.clip_contents = true
	arena.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arena.pintor = func(ci: Control) -> void: _pintar_arena(ci, m)
	_corpo.add_child(arena)
	_mexe = arena
	var v := Ui.conversa(_corpo, int(q["cara"]), String(q["nome"]), String(q["fala"]), 600.0, Vector2(144, 168))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	for o: Dictionary in q["op"]:
		var b := Ui.botao(String(o["txt"]), func() -> void:
			if _passo.is_empty():
				(o["faz"] as Callable).call()
				_assin = "", true, String(o.get("dica", "")))
		b.custom_minimum_size = Vector2(190, 42)
		h.add_child(b)
	var aj := Ui.linha(8)
	v.add_child(aj)
	aj.add_child(Ui.par(Lingua.t("Lê o que ele vai fazer: apara o golpe de cima, desvia-te da estocada, empurra quem espera. Às vezes, engana-te."), 14, Tema.CINZA, 600.0))


func _pintar_arena(ci: Control, m: Mundo) -> void:
	var c := m.cena
	if c.is_empty() or not c.has("eu"):
		return
	var t := Time.get_ticks_msec() / 1000.0
	var lica: bool = String(c.get("por", "")) == "torneio"
	ci.draw_texture_rect(Mapa.tex("ui/lica" if lica else "ui/arena"), Rect2(0, 0, 772, 300), false)
	for k in 14:
		var nv := fposmod(k * 97.0 + t * (4.0 + k % 3 * 3.0), 860.0) - 40.0
		ci.draw_rect(Rect2((Vector2(nv, 232.0 + (k * 31) % 60) / 4.0).floor() * 4.0, Vector2(4, 4)), Color(0.96, 0.86, 0.5, 0.5))
	var pe := 0
	var pd := 0
	var ax := 0.0
	var bx := 0.0
	var tr := 0.0
	if _passo.is_empty():
		pe = Lutador.GUARDA + (int(t * 1.6) & 1)
		pd = Lutador.GUARDA + (int(t * 1.6 + 0.6) & 1)
		match int(c.get("vai", 2)):
			0: pd = pd if int(t) % 3 != 0 else Lutador.GOLPE_A
			1: pd = pd if int(t) % 3 != 0 else Lutador.GOLPE_B
	else:
		var p := float(_passo["t"])
		var bem: bool = _passo["bem"]
		var bate := [Lutador.GOLPE_A, Lutador.GOLPE_A + 1, Lutador.GOLPE_A + 2, Lutador.GOLPE_A + 3] if int(_passo["vai"]) == 0 else [Lutador.GOLPE_B, Lutador.GOLPE_B, Lutador.GOLPE_B + 1, Lutador.GOLPE_B + 2]
		var fa := clampi(int(p / 0.16), 0, 3)
		if p < 0.62:
			pd = bate[fa] if int(_passo["vai"]) != 2 else Lutador.APARAR
			pe = (Lutador.APARAR if bem and int(_passo["k"]) == 0 else (Lutador.PARADO if bem else [Lutador.GUARDA, Lutador.GUARDA, Lutador.SOFRE, Lutador.SOFRE][fa]))
			bx = -30.0 * float(fa >= 2)
			ax = -24.0 * float(fa >= 2) if not bem or int(_passo["k"]) == 1 else 0.0
		elif bem:
			var fb := clampi(int((p - 0.62) / 0.14), 0, 3)
			pe = [Lutador.GOLPE_A, Lutador.GOLPE_A + 1, Lutador.GOLPE_A + 2, Lutador.GOLPE_A + 3][fb]
			pd = Lutador.GUARDA if fb < 2 else (Lutador.SOFRE if int(c["ele"]) > 0 else Lutador.CAIR)
			ax = 34.0 * float(fb >= 2)
			bx = 26.0 * float(fb >= 2)
			tr = 3.0 if fb == 2 else 0.0
		else:
			pe = Lutador.SOFRE
			pd = Lutador.BRADO + (int(p * 6.0) & 1)
			ax = -26.0
	var o := Vector2(sin(t * 60.0), cos(t * 47.0)) * tr
	_boneco(ci, 0, "pesada", Vector2(282 + ax * 2.0, 276) + o, pe, false)
	_boneco(ci, int(Torneio.GENTE[Torneio.adversario(m)][2]) if lica else (9 if String(c["por"]) == "rival" else 1), "pesada", Vector2(490 + bx * 2.0, 276) + o, pd, true)
	for k in 3:
		Ui.desenhar_icone(ci, "hearts", Rect2(18 + k * 34, 14, 30, 30), Color("d8343a") if k < int(c["eu"]) else Color(0.1, 0.1, 0.1, 0.5))
		Ui.desenhar_icone(ci, "hearts", Rect2(772 - 48 - k * 34, 14, 30, 30), Color("d8343a") if k < int(c["ele"]) else Color(0.1, 0.1, 0.1, 0.5))
	ci.draw_rect(Rect2(1, 1, 770, 298), Color("2a1509"), false, 4.0)
	ci.draw_rect(Rect2(5, 5, 762, 290), Color("c99532"), false, 2.0)


func _boneco(ci: Control, reino: int, tropa: String, pe: Vector2, pose: int, espelho: bool, e: float = 4.0) -> void:
	var tex := Lutador.de_lado(reino, tropa, Brasao.de(jogo.mundo) if reino == 0 else {})
	var k := pose
	@warning_ignore("integer_division")
	var r := Rect2((k % Lutador.COLUNAS) * Lutador.L, (k / Lutador.COLUNAS) * Lutador.A, Lutador.L, Lutador.A)
	ci.draw_set_transform(pe, 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, 62.0 if e > 3.5 else 78.0, Color(0, 0, 0, 0.3))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var w := Lutador.L * e
	ci.draw_texture_rect_region(tex, Rect2(pe.x - w / 2.0, pe.y - Lutador.PE.y * Lutador.F * e, -w if espelho else w, Lutador.A * e), r)
