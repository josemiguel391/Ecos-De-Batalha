class_name PainelVida
extends RefCounted
## A cidade por dentro: a Grande Fogueira ao meio, três anéis de lotes à volta, e ao lado as contas do dia.

const LARG := 612.0
const ALT := 520.0
const MEIO := Vector2(LARG / 2.0, 274)
const RAIOS := [Vector2(112, 68), Vector2(194, 122), Vector2(272, 178)]

var escolhido := -1
var refazer: Callable
var _m: Mundo
var _i := -1
var _tela: Quadro
var _t := 0.0


static func ponto(p: Dictionary, k: int) -> Vector2:
	var a := Vida.anel_de(p, k)
	var ini := 0
	for r in a:
		ini += int(Vida.ANEIS[p["tipo"]][r])
	var n := int(Vida.ANEIS[p["tipo"]][a])
	var ang := TAU * (k - ini + (0.5 if a == 1 else 0.0)) / n - PI / 2.0 + (0.22 if a == 2 else 0.0)
	return MEIO + Vector2(cos(ang), sin(ang)) * (RAIOS[a] as Vector2)


## A mesma ideia, mas em tinta, para se ler no pergaminho.
static func tinta_do_frio(g: float) -> Color:
	if g >= 8.0:
		return Color("b8480e")
	if g >= 4.0:
		return Color("8a5608")
	if g >= -2.0:
		return Color("2f6f94")
	return Color("1d468c")


static func cor_do_frio(g: float) -> Color:
	if g >= 8.0:
		return Color("f2a04a")
	if g >= 4.0:
		return Color("e8d27a")
	if g >= -2.0:
		return Color("a9cfe6")
	return Color("5f9be0")


static func palavra_do_frio(g: float) -> String:
	if g >= 8.0:
		return "quente"
	if g >= 4.0:
		return "ameno"
	if g >= -2.0:
		return "frio"
	return "gelado"


func fazer(corpo: VBoxContainer, m: Mundo, i: int, a_refazer: Callable) -> void:
	_m = m
	_i = i
	refazer = a_refazer
	var p := m.pov[i]
	var v: Dictionary = p["vida"]
	if v["caso"] != "":
		corpo.add_child(_caso(v))
	var h := Ui.linha(14)
	corpo.add_child(h)
	_tela = Quadro.new()
	_tela.custom_minimum_size = Vector2(LARG, ALT)
	_tela.clip_contents = true
	Ui.emoldurar(_tela)
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.pintor = _pintar
	_tela.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var melhor := -1
			var dm := 34.0
			for k in (v["lotes"] as Array).size():
				var d := ponto(p, k).distance_to(ev.position + Vector2(0, 12))
				if d < dm:
					dm = d
					melhor = k
			escolhido = melhor
			refazer.call_deferred())
	h.add_child(_tela)
	var tm := Timer.new()
	tm.wait_time = 0.05
	tm.autostart = true
	tm.timeout.connect(func() -> void:
		_t += 0.05
		_tela.queue_redraw())
	_tela.add_child(tm)
	var d := Ui.coluna(8)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(d)
	_contas(d, p, v)
	if escolhido >= 0 and escolhido < (v["lotes"] as Array).size():
		_lote(d, p, v)
	else:
		_ajuda(d, p, v)


func _caso(v: Dictionary) -> Control:
	var c: Dictionary = Vida.CASOS[v["caso"]]
	var cx := Ui.caixa("alerta", 16.0, 12.0)
	var l := Ui.linha(14)
	cx.add_child(l)
	l.add_child(Ui.icone(c["ic"], 40.0, Tema.CARMIM))
	var col := Ui.coluna(7)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(col)
	col.add_child(Ui.par(Lingua.t(String(c["txt"])), 17, Tema.OSSO))
	var bs := Ui.linha(8)
	col.add_child(bs)
	for k in (c["op"] as Array).size():
		var op: Array = c["op"][k]
		var dica: Array[String] = []
		for q: String in op[1]:
			dica.append("%s %s%d" % [Lingua.t({"gente": "Gente", "esperanca": "Esperança", "zanga": "Zanga", "comida": "Comida", "lenha": "Lenha", "ouro": "Ouro", "doentes": "Doentes", "casas": "Casas"}[q]), "+" if float(op[1][q]) > 0 else "−", absi(int(op[1][q]))])
		bs.add_child(Ui.botao(Lingua.t(String(op[0])), func() -> void:
			Vida.escolher(_m, _i, k)
			refazer.call_deferred(), true, "  ·  ".join(dica)))
	return cx


func _sinal(x: float) -> String:
	return ("+%d" if x >= 0.0 else "−%d") % absi(roundi(x))


func _contas(d: VBoxContainer, p: Dictionary, v: Dictionary) -> void:
	var cx := Ui.caixa()
	d.add_child(cx)
	var g := Ui.coluna(6)
	cx.add_child(g)
	var e := Vida.entra(_m, _i)
	var dc := float(e["comida"]) - Vida.gasto_comida(_m, _i)
	var dl := float(e["lenha"]) - Vida.gasto_lenha(_m, _i)
	var temp := Vida.temperatura(_m, p["x"], p["y"])
	var l1 := Ui.linha(14)
	g.add_child(l1)
	for a: Array in [["person", "%d" % int(v["gente"]), "Gente na cidade. Teto para %d." % Vida.tetos(_m, _i)], ["hammer-nails", "%d/%d" % [Vida.bracos(_m, _i) - Vida.ocupados(_m, _i), Vida.bracos(_m, _i)], "Braços livres e braços ao todo."], ["medical-pack", "%d" % int(v["doentes"]), "Doentes."], ["thermometer-scale", "%d°" % roundi(temp), "Frio que faz lá fora."]]:
		var c := Ui.chip(a[0], Lingua.t(String(a[2])) if not String(a[2]).contains("Teto") else Lingua.t("Gente na cidade. Teto para %d.") % Vida.tetos(_m, _i), Tema.OURO_TINTA if a[0] != "thermometer-scale" else tinta_do_frio(temp), 21.0)
		(c.get_meta("l") as Label).text = a[1]
		l1.add_child(c)
	for b: Array in [["wheat", "Comida", v["comida"], dc], ["wood-pile", "Lenha", v["lenha"], dl]]:
		var l := Ui.linha(8)
		g.add_child(l)
		l.add_child(Ui.icone(b[0], 20.0))
		var nm := Ui.texto(Lingua.t(String(b[1])), 15, Tema.OSSO, Tema.texto_forte)
		nm.custom_minimum_size = Vector2(66, 0)
		l.add_child(nm)
		l.add_child(Ui.barra(float(b[2]) / Vida.guarda_teto(_m, _i), Tema.VERDE if b[1] == "Comida" else Tema.OURO, 96.0))
		var dd := float(b[3])
		var fim := "" if dd >= 0.0 else "  " + Lingua.t("%d dias") % int(float(b[2]) / -dd)
		l.add_child(Ui.texto("%d  (%s)%s" % [int(b[2]), _sinal(dd), fim], 14, Tema.CLARO if dd >= 0.0 or float(b[2]) / -dd > 5.0 else Tema.CARMIM_TINTA))
	for b2: Array in [["candle-flame", "Esperança", v["esperanca"], Vida.alvo_esperanca(_m, _i), Tema.AZUL], ["fist", "Zanga", v["zanga"], Vida.alvo_zanga(_m, _i), Tema.CARMIM]]:
		var l2 := Ui.linha(8)
		g.add_child(l2)
		l2.add_child(Ui.icone(b2[0], 20.0, b2[4]))
		var nm2 := Ui.texto(Lingua.t(String(b2[1])), 15, Tema.OSSO, Tema.texto_forte)
		nm2.custom_minimum_size = Vector2(66, 0)
		l2.add_child(nm2)
		var ba := Ui.barra(float(b2[2]) / 100.0, b2[4], 150.0, 11.0, float(b2[3]) / 100.0)
		ba.mouse_filter = Control.MOUSE_FILTER_STOP
		ba.tooltip_text = Lingua.t("O risco claro é para onde caminha.")
		l2.add_child(ba)
		l2.add_child(Ui.texto(str(roundi(float(b2[2]))), 14))
	# a Fogueira
	var lf := Ui.linha(6)
	g.add_child(lf)
	lf.add_child(Ui.icone("campfire", 22.0, Color("c8541a")))
	lf.add_child(Ui.texto(Lingua.t("Fogueira"), 15, Tema.OSSO, Tema.texto_forte))
	for f in 4:
		var b3 := Ui.botao([Lingua.t("Apagada"), "I", "II", "III"][f], func() -> void:
			v["fogo"] = f
			refazer.call_deferred(), true, Lingua.t("Gasta %d de lenha por dia.") % roundi(Vida.gasto_lenha(_m, _i, f)))
		b3.toggle_mode = true
		b3.set_pressed_no_signal(int(v["fogo"]) == f)
		lf.add_child(b3)
	if float(v["zanga"]) >= 58.0 and (v["promessa"] as Dictionary).is_empty():
		g.add_child(Ui.botao(Lingua.t("Prometer-lhes alguma coisa"), func() -> void:
			Vida.prometer(_m, _i)
			refazer.call_deferred(), true, Lingua.t("Acalma-os já. Se faltares à palavra, é muito pior."), "shaking-hands"))
	if not (v["promessa"] as Dictionary).is_empty():
		g.add_child(Ui.par(Lingua.t("Prometeste %s. Faltam %d dias.") % [Lingua.t(String(Vida.PROMESSAS[v["promessa"]["q"]])), maxi(0, ceili((float(v["promessa"]["ate"]) - _m.hora) / 24.0))], 14, Tema.OURO_TINTA))


func _ajuda(d: VBoxContainer, p: Dictionary, v: Dictionary) -> void:
	var cx := Ui.caixa()
	d.add_child(cx)
	var c := Ui.coluna(7)
	cx.add_child(c)
	c.add_child(Ui.texto(Lingua.t("Clica num lote para construir ou mandar gente."), 15, Tema.OSSO, Tema.texto_forte))
	var an: Array = Vida.ANEIS[p["tipo"]]
	for a in an.size():
		var gr := Vida.graus(_m, _i, a)
		var l := Ui.linha(8)
		l.add_child(Ui.icone("thermometer-scale", 18.0, tinta_do_frio(gr)))
		l.add_child(Ui.texto(Lingua.t("%s anel: %d°, %s") % [Lingua.t(["Primeiro", "Segundo", "Terceiro"][a]), roundi(gr), Lingua.t(palavra_do_frio(gr))], 15))
		c.add_child(l)
	c.add_child(Ui.par(Lingua.t("Com frio, a gente adoece e trabalha menos. Aumenta a Fogueira antes do inverno e junta lenha."), 14, Tema.CINZA))
	c.add_child(Ui.botao(Lingua.t("Repartir a gente"), func() -> void:
		Vida.distribuir(_m, _i)
		refazer.call_deferred(), true, Lingua.t("Põe cada um onde faz mais falta: primeiro comida e lenha."), "person"))
	if not (v["obra"] as Dictionary).is_empty():
		c.add_child(Ui.par(Lingua.t("Em obras: %s, faltam %d dias.") % [Lingua.t(String(Vida.E[v["obra"]["t"]]["nome"])), ceili(float(v["obra"]["dias"]))], 14, Tema.AZUL_TINTA))


func _lote(d: VBoxContainer, p: Dictionary, v: Dictionary) -> void:
	var l: Dictionary = v["lotes"][escolhido]
	var a := Vida.anel_de(p, escolhido)
	var gr := Vida.graus(_m, _i, a)
	var cx := Ui.caixa()
	d.add_child(cx)
	var c := Ui.coluna(7)
	cx.add_child(c)
	var ob: Dictionary = v["obra"]
	var cab := Ui.linha(8)
	c.add_child(cab)
	cab.add_child(Ui.icone(Vida.E[l["t"]]["ic"] if l["t"] != "" else "hammer-nails", 26.0))
	cab.add_child(Ui.texto(Lingua.t(String(Vida.E[l["t"]]["nome"])) + " " + "I".repeat(int(l["n"])) if l["t"] != "" else Lingua.t("Lote vazio"), 18, Tema.OSSO, Tema.pixel))
	c.add_child(Ui.texto(Lingua.t("%s anel: %d°, %s") % [Lingua.t(["Primeiro", "Segundo", "Terceiro"][a]), roundi(gr), Lingua.t(palavra_do_frio(gr))], 15, tinta_do_frio(gr), Tema.texto_forte))
	if l["t"] != "":
		c.add_child(Ui.par(Lingua.t(String(Vida.E[l["t"]]["faz"])), 14))
		if Vida.postos(l) > 0:
			var lg := Ui.linha(6)
			c.add_child(lg)
			lg.add_child(Ui.icone("person", 20.0))
			lg.add_child(Ui.texto(Lingua.t("%d de %d a trabalhar") % [int(l["g"]), Vida.postos(l)], 15, Tema.OSSO))
			for q: int in [-5, 5]:
				lg.add_child(Ui.botao("%+d" % q, func() -> void:
					Vida.por_gente(_m, _i, escolhido, q)
					refazer.call_deferred()))
			c.add_child(Ui.texto(Lingua.t("Rende a %d%%.") % roundi(Vida.faina(_m, _i, escolhido) / maxf(1.0, float(l["n"])) * 100.0), 14, Tema.CINZA))
		var lb := Ui.linha(6)
		c.add_child(lb)
		if int(l["n"]) < 3:
			var cu := Vida.custo(_m, _i, escolhido, l["t"])
			lb.add_child(Ui.botao(Lingua.t("Melhorar"), func() -> void:
				Vida.erguer(_m, _i, escolhido, l["t"])
				refazer.call_deferred(), ob.is_empty() and _m.jogador().ouro >= int(cu["ouro"]) and float(v["lenha"]) >= int(cu["lenha"]), _custo_txt(cu)))
			lb.add_child(Ui.texto(_custo_txt(cu), 13, Tema.CINZA))
		c.add_child(Ui.botao(Lingua.t("Deitar abaixo"), func() -> void:
			Vida.demolir(_m, _i, escolhido)
			refazer.call_deferred()))
	elif not ob.is_empty():
		c.add_child(Ui.par(Lingua.t("Em obras: %s, faltam %d dias.") % [Lingua.t(String(Vida.E[ob["t"]]["nome"])), ceili(float(ob["dias"]))] + " " + Lingua.t("Só há mestres para uma obra de cada vez."), 14, Tema.AZUL_TINTA))
	else:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 5)
		g.add_theme_constant_override("v_separation", 5)
		c.add_child(g)
		for t: String in Vida.ORDEM:
			var cu2 := Vida.custo(_m, _i, escolhido, t)
			var sabe := Vida.pode_erguer(_m, t)
			var b := Ui.botao(Lingua.t(String(Vida.E[t]["nome"])), func() -> void:
				Vida.erguer(_m, _i, escolhido, t)
				refazer.call_deferred(), sabe and _m.jogador().ouro >= int(cu2["ouro"]) and float(v["lenha"]) >= int(cu2["lenha"]), Lingua.t(String(Vida.E[t]["faz"])) + "\n" + _custo_txt(cu2) + ("" if sabe else "\n" + Lingua.t("Falta aprender: %s.") % Lingua.t(String(Saber.NOS[Vida.E[t]["pede"]]["nome"]))), Vida.E[t]["ic"])
			b.add_theme_font_size_override("font_size", 16)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(172, 32)
			g.add_child(b)


static func _custo_txt(c: Dictionary) -> String:
	return Lingua.t("%d de ouro, %d de lenha, %d dias") % [int(c["ouro"]), int(c["lenha"]), ceili(float(c["dias"]))]


static func peca(ci: CanvasItem, k: int, a: Vector2, esc: float = 1.0, cor: Color = Color.WHITE) -> void:
	var r: Array = PecasCidade.ESTRUTURAS[k]
	ci.draw_texture_rect_region(Mapa.tex("estruturas"), Rect2((a - Vector2(r[4], r[5]) * esc).round(), Vector2(r[2], r[3]) * esc), Rect2(r[0], r[1], r[2], r[3]), cor)


static var _chaos := {}


static func _ruido(x: float, y: float, s: int) -> float:
	var xi := floori(x)
	var yi := floori(y)
	var u := smoothstep(0.0, 1.0, x - xi)
	var w := smoothstep(0.0, 1.0, y - yi)
	return lerpf(lerpf(Mapa._acaso(xi, yi, s), Mapa._acaso(xi + 1, yi, s), u), lerpf(Mapa._acaso(xi, yi + 1, s), Mapa._acaso(xi + 1, yi + 1, s), u), w)


## O chão da cidade, ponto a ponto: terra batida à volta da Fogueira, ruas em estrela, erva ou neve por fora.
## Quanto mais quente o anel, menos neve lá fica. Só se faz de novo quando muda alguma coisa.
func _chao(p: Dictionary, rg: int, neva: bool, n_aneis: int) -> Texture2D:
	var gr := [0.0, 0.0, 0.0]
	for a in n_aneis:
		gr[a] = clampf(roundf(Vida.graus(_m, _i, a) / 3.0), -4.0, 5.0)
	var chave := "%d %d %s %s" % [_i, rg, neva, gr]
	if _chaos.has(chave):
		return _chaos[chave]
	if _chaos.size() > 12:
		_chaos.clear()
	var w := int(LARG / 2.0)
	var h := int(ALT / 2.0)
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	var erva: Color = [Color("4c6b3a"), Color("5d6f52"), Color("3f383b"), Color("b98f56"), Color("4c7544"), Color("7c7544"), Color("477f48"), Color("7f7842")][rg]
	var terra: Color = (Mapa.COR_CHAO[int(p["terra"])] as Color).darkened(0.18)
	var branco := Color("cfdce8")
	var raios: Array = []
	for a2 in n_aneis:
		raios.append((RAIOS[a2] as Vector2) + Vector2(41, 27))
	var nr := int(Vida.ANEIS[p["tipo"]][0])
	for y in h:
		for x in w:
			var d := Vector2(x * 2.0, y * 2.0) - MEIO
			var no := roundf(_ruido(x * 0.055, y * 0.09, 3) * 7.0 + (((x + y) % 2) - 0.5) * 0.7) / 7.0
			var fi := _ruido(x * 0.21, y * 0.33, 5)
			var tr := ((x + y) % 2) * 0.5 - 0.25 + (Mapa._acaso(x, y, 8) - 0.5) * 0.5
			var anel := 9
			for a3 in n_aneis:
				var q := d / (raios[a3] as Vector2)
				if q.length() < 1.0 + (no - 0.5) * 0.16 + (fi - 0.5) * 0.05:
					anel = a3
					break
			var c := erva
			var t := 0.0
			if anel < 9:
				c = terra.lerp(erva, 0.10 + 0.16 * anel)
				# as ruas: a volta de cada anel e as que saem do meio
				var bor := absf((d / (raios[anel] as Vector2)).length() - 0.97)
				var ang := fposmod(atan2(d.y / 0.62, d.x) + PI / 2.0 - PI / nr, TAU / nr) - 0.0
				var dist := minf(ang, TAU / nr - ang) * Vector2(d.x, d.y / 0.62).length()
				if dist < 7.0 + 3.0 * fi or (bor < 0.028 and anel < n_aneis - 1):
					c = terra.lightened(0.16)
					t = 0.35
					if (x + (y % 4) / 2 * 2) % 5 == 0 and y % 2 == 0:
						c = terra.darkened(0.10)
				elif Mapa._acaso(x, y, 4) > 0.985:
					c = terra.darkened(0.3)
			c = c.lightened(clampf((no - 0.5) * 0.35 + tr * 0.10, 0.0, 0.3)) if no * 0.35 + tr * 0.10 > 0.175 else c.darkened(clampf((0.5 - no) * 0.4 - tr * 0.10, 0.0, 0.35))
			if neva:
				var quente: float = gr[anel] if anel < 9 else -4.0
				var cobre := clampf(0.80 - quente * 0.22 - t, 0.0, 1.0)
				if no * 0.45 + fi * 0.55 + tr * 0.25 < cobre:
					c = branco.darkened(clampf(0.24 - no * 0.3 + (0.08 if fi > 0.6 else 0.0) + tr * 0.05, 0.0, 0.4))
			im.set_pixel(x, y, c)
	var tx := ImageTexture.create_from_image(im)
	_chaos[chave] = tx
	return tx


func _pintar(ci: Control) -> void:
	var p := _m.pov[_i]
	var v: Dictionary = p["vida"]
	var rg := TerrenoMundo.regiao(p["x"], p["y"])
	var temp := Vida.temperatura(_m, p["x"], p["y"])
	var neva := temp < 1.0 or rg == 1
	var an: Array = Vida.ANEIS[p["tipo"]]
	ci.draw_texture_rect(_chao(p, rg, neva, an.size()), Rect2(0, 0, LARG, ALT), false)
	for a in an.size():
		var gr := Vida.graus(_m, _i, a)
		var r: Vector2 = (RAIOS[a] as Vector2) + Vector2(41, 27)
		for k in 60:
			if k % 2 == 0:
				ci.draw_line((MEIO + Vector2(cos(k * TAU / 60.0), sin(k * TAU / 60.0)) * r).round(), (MEIO + Vector2(cos((k + 1) * TAU / 60.0), sin((k + 1) * TAU / 60.0)) * r).round(), Color(cor_do_frio(gr), 0.55), 2.0)
	var fogo := int(v["fogo"]) if float(v["lenha"]) > 0.0 else 0
	if fogo > 0:
		var br := 0.9 + 0.1 * sin(_t * 7.0) * sin(_t * 3.1)
		for k3 in 9:
			var q := (k3 + 1) / 9.0
			ci.draw_set_transform(MEIO, 0.0, Vector2(1.0, 0.58))
			ci.draw_circle(Vector2.ZERO, (90.0 + 72.0 * fogo) * q, Color(1.0, 0.56, 0.18, 0.040 * br))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# tudo o que assenta no chão, de trás para a frente
	var base := (int(p["terra"]) - 1) * 16
	var ordem: Array = [[MEIO.y + 6.0, base, MEIO, 1.0]]
	var ls: Array = v["lotes"]
	for k4 in ls.size():
		var a2 := ponto(p, k4)
		var l: Dictionary = ls[k4]
		var em_obra: bool = not (v["obra"] as Dictionary).is_empty() and int(v["obra"]["k"]) == k4
		var idx: int = base + (int(Vida.E[l["t"]]["i"]) if l["t"] != "" else 15)
		ordem.append([a2.y, -1 if em_obra else idx, a2, 0.86 + 0.07 * int(l["n"]), k4])
	# gente a andar de um lado para o outro
	for g in mini(46, int(v["gente"]) / 6):
		var an2 := g % an.size()
		var ang := Mapa._acaso(g, 5, 3) * TAU + _t * (0.05 + 0.05 * Mapa._acaso(g, 6, 3)) * (1.0 if g % 2 == 0 else -1.0)
		var rr: Vector2 = (RAIOS[an2] as Vector2) + Vector2(-38, -24) + Vector2(1, 0.58) * (Mapa._acaso(g, 7, 3) * 12.0)
		var w := MEIO + Vector2(cos(ang), sin(ang)) * rr
		ordem.append([w.y, -2, w, g])
	# a mata à volta
	for g2 in 150:
		var q4 := Vector2(Mapa._acaso(g2, 21, _i), Mapa._acaso(g2, 22, _i)) * Vector2(LARG + 20.0, ALT + 50.0) - Vector2(10, 0)
		var fora := ((q4 - MEIO) / ((RAIOS[an.size() - 1] as Vector2) + Vector2(41, 27))).length()
		if fora > 1.16 and Mapa._acaso(g2, 23, _i) < (fora - 0.95) * 2.2:
			ordem.append([q4.y, -3, q4, g2])
	ordem.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for o: Array in ordem:
		if int(o[1]) == -3:
			var cp := int(Mapa.COPAS[rg])
			var a3: Vector2 = o[2]
			if cp > 0 or neva:
				var nc := "copas_%d" % (cp if cp > 0 else 4)
				ci.draw_texture_rect_region(Mapa.tex(nc), Rect2((a3 - Mapa.pe(nc)).round(), Vector2(42, 62)), Rect2(int(Mapa._acaso(int(o[3]), 6, 1) * 2.99) * 42, 0, 42, 62))
			else:
				var pq: Dictionary = Figuras.pecas["arvore_%d" % int(Mapa._acaso(int(o[3]), 6, 1) * 5.99) if int(o[3]) % 3 > 0 else "pinheiro_%d" % (int(o[3]) % 9 / 3)]
				var r3: Rect2 = pq["r"]
				ci.draw_texture_rect_region(Figuras.atlas, Rect2((a3 - (pq["pe"] as Vector2)).round(), r3.size), r3)
			continue
		if int(o[1]) == -2:
			var w2: Vector2 = (o[2] as Vector2).round()
			var cr: Color = [Color("c26a4a"), Color("5a7fa8"), Color("d8c08a"), Color("7a9a5a"), Color("8a6a9a")][int(o[3]) % 5]
			ci.draw_rect(Rect2(w2 + Vector2(-2, 1), Vector2(6, 2)), Color(0, 0, 0, 0.25))
			ci.draw_rect(Rect2(w2 + Vector2(-1, -5 + int(_t * 6.0 + o[3]) % 2), Vector2(3, 6)), cr.darkened(0.2))
			ci.draw_rect(Rect2(w2 + Vector2(-1, -8 + int(_t * 6.0 + o[3]) % 2), Vector2(3, 3)), Color("e0b48c"))
			continue
		if int(o[1]) == -1:
			Mapa._peca_cidade(ci, Pecas.OBRA, o[2])
			continue
		var apag := Color(0.62, 0.62, 0.72) if int(o[1]) == base and fogo == 0 else Color.WHITE
		peca(ci, int(o[1]), o[2], float(o[3]), apag)
		if o.size() > 4:
			var l3: Dictionary = ls[int(o[4])]
			var c := o[2] as Vector2
			if int(o[4]) == escolhido:
				ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
				ci.draw_arc(Vector2.ZERO, 38.0, 0, TAU, 40, Color("ffe08a"), 2.5)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if l3["t"] != "" and Vida.postos(l3) > 0:
				var f := float(l3["g"]) / Vida.postos(l3)
				ci.draw_rect(Rect2(c + Vector2(-16, 15), Vector2(32, 5)), Color(0.04, 0.05, 0.06, 0.9))
				ci.draw_rect(Rect2(c + Vector2(-15, 16), Vector2(30 * f, 3)), Color("8fd07a") if f > 0.6 else (Color("e8c15a") if f > 0.0 else Color("e5553f")))
			elif l3["t"] == "":
				ci.draw_string(Tema.texto_forte, c + Vector2(-4, 5), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.95, 0.8, 0.55))
	# faúlhas, neve ou chuva
	if fogo > 0:
		for k5 in 16 * fogo:
			var vida := fposmod(_t * (0.35 + 0.3 * Mapa._acaso(k5, 1, 9)) + Mapa._acaso(k5, 2, 9), 1.0)
			var s := MEIO + Vector2(sin(_t * 2.0 + k5) * 10.0 + (Mapa._acaso(k5, 3, 9) - 0.5) * 22.0, -44.0 - vida * 110.0)
			ci.draw_rect(Rect2(s.round(), Vector2(2, 2)), Color(1.0, 0.72 - 0.3 * vida, 0.25, 1.0 - vida))
	var ceu := _m.tempo_em(p["x"], p["y"])
	if ceu in ["neve", "nevao"] or (neva and temp < -3.0):
		for k6 in (260 if ceu == "nevao" else 120):
			var ve := 26.0 + 40.0 * Mapa._acaso(k6, 1, 11)
			var q2 := Vector2(fposmod(Mapa._acaso(k6, 2, 11) * LARG + sin(_t * 0.8 + k6) * 14.0 + _t * (70.0 if ceu == "nevao" else 8.0), LARG), fposmod(Mapa._acaso(k6, 3, 11) * ALT + _t * ve, ALT))
			ci.draw_rect(Rect2(q2.round(), Vector2(2, 2)), Color(1, 1, 1, 0.75))
	elif ceu in ["chuva", "trovoada"]:
		for k7 in 150:
			var q3 := Vector2(fposmod(Mapa._acaso(k7, 2, 12) * LARG - _t * 60.0, LARG), fposmod(Mapa._acaso(k7, 3, 12) * ALT + _t * 520.0, ALT))
			ci.draw_line(q3, q3 + Vector2(-2, 11), Color(0.75, 0.86, 1.0, 0.35), 1.0)
	var no := Mapa.noite(_m.hora_do_dia())
	ci.draw_rect(Rect2(0, 0, LARG, ALT), Color(0.05, 0.07, 0.20, 0.30 * no))
	ci.draw_rect(Rect2(0, 0, LARG, ALT), Color("8a6c3c"), false, 2.0)
