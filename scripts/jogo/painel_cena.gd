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
	else:
		var v: VBoxContainer
		if int(q["cara"]) >= 0:
			v = Ui.conversa(_corpo, int(q["cara"]), String(q["nome"]), String(q["fala"]), 560.0, Vector2(192, 224))
		else:
			v = _sem_cara(q)
		_respostas(v, q)
	caixa.reset_size()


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
	ci.draw_texture_rect(Mapa.tex("ui/arena"), Rect2(0, 0, 772, 300), false)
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
	_boneco(ci, 9 if String(c["por"]) == "rival" else 1, "pesada", Vector2(490 + bx * 2.0, 276) + o, pd, true)
	for k in 3:
		Ui.desenhar_icone(ci, "hearts", Rect2(18 + k * 34, 14, 30, 30), Color("d8343a") if k < int(c["eu"]) else Color(0.1, 0.1, 0.1, 0.5))
		Ui.desenhar_icone(ci, "hearts", Rect2(772 - 48 - k * 34, 14, 30, 30), Color("d8343a") if k < int(c["ele"]) else Color(0.1, 0.1, 0.1, 0.5))
	ci.draw_rect(Rect2(1, 1, 770, 298), Color("2a1509"), false, 4.0)
	ci.draw_rect(Rect2(5, 5, 762, 290), Color("c99532"), false, 2.0)


func _boneco(ci: Control, reino: int, tropa: String, pe: Vector2, pose: int, espelho: bool) -> void:
	var tex := Lutador.de_lado(reino, tropa, Brasao.de(jogo.mundo) if reino == 0 else {})
	var k := pose
	@warning_ignore("integer_division")
	var r := Rect2((k % Lutador.COLUNAS) * Lutador.L, (k / Lutador.COLUNAS) * Lutador.A, Lutador.L, Lutador.A)
	var e := 4.0
	ci.draw_set_transform(pe, 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, 62.0, Color(0, 0, 0, 0.3))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var w := Lutador.L * e
	ci.draw_texture_rect_region(tex, Rect2(pe.x - w / 2.0, pe.y - Lutador.PE.y * Lutador.F * e, -w if espelho else w, Lutador.A * e), r)
