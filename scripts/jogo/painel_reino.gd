class_name PainelReino
extends Node
## As janelas do que é teu: a companhia e os heróis, as terras, as três árvores do saber, o livro de leis e os reinos.

var ui: Interface
var jogo: Jogo
var janela: Moldura
var _aba := "companhia"
var _arvore := "tec"
var _heroi := "brites"
var _no := ""


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	janela = Moldura.new()
	ui.raiz.add_child(janela)
	janela.fazer(ui)
	janela.visible = false
	janela.fechou.connect(fechar)
	janela.escolheu.connect(func(a: String) -> void: abrir(a))


func abrir(aba: String) -> void:
	_aba = aba
	jogo.mapa.pausa = true
	janela.visible = true
	janela.move_to_front()
	refazer()
	janela.ao_cimo()


func fechar() -> void:
	janela.visible = false


## Há alguma coisa por decidir neste separador?
static func novidade(m: Mundo, aba: String) -> bool:
	match aba:
		"companhia":
			for hid: String in m.herois:
				if Missoes.a_escolher(m, hid) or (not Missoes.de(m, hid).is_empty() and int(Missoes.de(m, hid)["p"]) == 0 and not m.herois[hid]["mis"].get("visto", false)):
					return true
		"familia":
			for f: Dictionary in m.familia.get("filhos", []):
				if f["mestre"] == "" and Dinastia.idade(m, f) >= 6:
					return true
		"gloria":
			return not m.gloria.get("viu", false) and not Cidades.minhas(m).is_empty()
		"saber":
			for a: String in Saber.ARVORES:
				if String(m.estudo.get(a, "")) == "":
					for id: String in Saber.NOS:
						if Saber.NOS[id]["a"] == a and Saber.pode(m, id):
							return true
		"terras":
			for i in Cidades.minhas(m):
				if Vida.tem(m, i) and (m.pov[i]["vida"]["caso"] != "" or float(m.pov[i]["vida"]["zanga"]) > 70.0):
					return true
		"leis":
			if not Cidades.minhas(m).is_empty():
				for id2: String in Vida.LEIS:
					if Vida.pode_lei(m, id2):
						return true
	return false


func refazer() -> void:
	var m := jogo.mundo
	janela.limpar()
	var t: Array = {"companhia": ["cavalry", "A companhia"], "terras": ["castle", "As tuas terras"], "saber": ["open-book", "Saber"], "leis": ["scales", "Livro de leis"], "reinos": ["crown", "Os reinos"], "familia": ["family-tree", "A tua casa"], "espias": ["drama-masks", "Espiões"], "gloria": ["laurels", "Glória"]}[_aba]
	janela.titulo(t[0], Lingua.t(String(t[1])), "")
	janela.abas([["companhia", Lingua.t("Companhia"), "cavalry", novidade(m, "companhia")], ["terras", Lingua.t("Terras"), "castle", novidade(m, "terras")], ["saber", Lingua.t("Saber"), "open-book", novidade(m, "saber")], ["leis", Lingua.t("Leis"), "scales", novidade(m, "leis")], ["reinos", Lingua.t("Reinos"), "crown"],
		["familia", Lingua.t("Família"), "family-tree", novidade(m, "familia")], ["espias", Lingua.t("Espiões"), "drama-masks"], ["gloria", Lingua.t("Glória"), "laurels", novidade(m, "gloria")]], _aba)
	call("_" + _aba + "_", janela.corpo, m)


func _bt(txt: String, faz: Callable, pode: bool = true, dica: String = "", ic: String = "") -> Button:
	var b := Ui.botao(txt, func() -> void:
		faz.call()
		refazer.call_deferred(), pode, dica, ic)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


# ---------- a companhia e os heróis ----------

func _companhia_(c: VBoxContainer, m: Mundo) -> void:
	c.add_child(Ui.par(Lingua.t("Começaram contigo, sem terra nem soldo. Na companhia ajudam a tropa; se os mandares governar uma cidade, é a cidade que ganha."), 15))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	c.add_child(fl)
	if not m.herois.has(_heroi) and not m.herois.is_empty():
		_heroi = m.herois.keys()[0]
	for id: String in Herois.H:
		if not m.herois.has(id):
			continue
		var h: Dictionary = m.herois[id]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _heroi)
		b.custom_minimum_size = Vector2(92, 118)
		var re := Ui.retrato(id, 1.5, not Herois.apto(m, id))
		re.position = Vector2(7, 6)
		b.add_child(re)
		var n := Ui.texto(Lingua.t(String(Herois.H[id]["nome"])).split(" ")[0 if id != "inacia" and id != "bento" else 1] + " · " + str(int(h["n"])), 13, Tema.OSSO, Tema.texto_forte)
		n.position = Vector2(8, 97)
		b.add_child(n)
		b.pressed.connect(func() -> void:
			_heroi = id
			refazer.call_deferred())
		fl.add_child(b)
	if m.herois.is_empty():
		return
	var id2 := _heroi
	var d: Dictionary = Herois.H[id2]
	var e: Dictionary = m.herois[id2]
	var cx := Ui.caixa()
	c.add_child(cx)
	var l := Ui.linha(18)
	cx.add_child(l)
	l.add_child(Ui.retrato(id2, 4.0, not Herois.apto(m, id2)))
	var v := Ui.coluna(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.texto(Lingua.t(String(d["nome"])), 23, Tema.OSSO, Tema.pixel))
	v.add_child(Ui.texto(Lingua.t(String(d["titulo"])) + " · " + Lingua.t("nível %d") % int(e["n"]), 15, Tema.OURO_TINTA, Tema.texto_forte))
	v.add_child(Ui.par(Lingua.t(String(d["feitio"])), 16, Tema.CLARO))
	for b2: Array in [["Experiência", float(e["xp"]) / Herois.precisa(int(e["n"])), Color("6fb0e8")], ["Lealdade", float(e["leal"]) / 100.0, Color("e2b04a")]]:
		var lb := Ui.linha(8)
		var nm := Ui.texto(Lingua.t(String(b2[0])), 14)
		nm.custom_minimum_size = Vector2(96, 0)
		lb.add_child(nm)
		lb.add_child(Ui.barra(b2[1], b2[2], 200.0))
		v.add_child(lb)
	if float(e["ferido"]) > 0.0:
		v.add_child(Ui.texto(Lingua.t("Ferido: faltam %d dias.") % ceili(float(e["ferido"])), 15, Tema.CARMIM_TINTA))
	v.add_child(Ui.texto(Lingua.t("Onde anda:"), 14, Tema.CINZA))
	var lo := HFlowContainer.new()
	v.add_child(lo)
	var bc := _bt(Lingua.t("Com a companhia"), func() -> void: Herois.mandar(m, id2, -1))
	bc.toggle_mode = true
	bc.set_pressed_no_signal(int(e["onde"]) < 0)
	lo.add_child(bc)
	for i in Cidades.minhas(m):
		if m.pov[i]["tipo"] == "aldeia" or lo.get_child_count() > 7:
			continue
		var bg := _bt(Lingua.t("Governar %s") % Lingua.t(String(m.pov[i]["nome"])), func() -> void: Herois.mandar(m, id2, i))
		bg.toggle_mode = true
		bg.set_pressed_no_signal(int(e["onde"]) == i)
		lo.add_child(bg)
	var hv := Ui.coluna(8)
	hv.custom_minimum_size = Vector2(330, 0)
	l.add_child(hv)
	for k in 3:
		var ok: bool = int(e["n"]) >= int(Herois.NIVEIS[k])
		var ch := Ui.caixa(Color(0.17, 0.21, 0.26, 0.9) if ok else Color(0.09, 0.11, 0.14, 0.8), Color("b08a4c") if ok else Color(0.3, 0.33, 0.37, 0.5))
		hv.add_child(ch)
		var lh := Ui.linha(10)
		ch.add_child(lh)
		lh.add_child(Ui.icone(d["ic"] if ok else "padlock", 28.0, Tema.OURO_TINTA if ok else Tema.CINZA))
		var vh := Ui.coluna(0)
		vh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.add_child(vh)
		vh.add_child(Ui.texto(Lingua.t(String(d["hab"][k][0])) + ("" if ok else "  · " + Lingua.t("nível %d") % Herois.NIVEIS[k]), 16, Tema.OSSO if ok else Tema.CINZA, Tema.texto_forte))
		vh.add_child(Ui.par(Lingua.t(String(d["hab"][k][1])), 14, Tema.CLARO if ok else Tema.CINZA))


	_historia(c, m, id2)


## A história do companheiro escolhido: onde vai, o que falta e, no fim, a escolha.
func _historia(c: VBoxContainer, m: Mundo, id: String) -> void:
	var q := Missoes.de(m, id)
	var st: Dictionary = Missoes.S[id]
	var cx := Ui.caixa(Color(0.20, 0.15, 0.09, 0.9) if not q.is_empty() and int(q["p"]) < 3 else Color(0.10, 0.13, 0.17, 0.6), Color("b08a4c") if not q.is_empty() else Color(0.4, 0.42, 0.45, 0.4))
	c.add_child(cx)
	var l := Ui.linha(14)
	cx.add_child(l)
	l.add_child(Ui.icone("open-book", 34.0, Tema.OURO_TINTA if not q.is_empty() else Tema.CINZA))
	var v := Ui.coluna(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	if q.is_empty():
		v.add_child(Ui.par(Lingua.t("Ainda não te contou a história dele. Os companheiros falam quando confiam em ti: vence, paga a horas e sobe-os de nível."), 15, Tema.CINZA))
		return
	m.herois[id]["mis"]["visto"] = true
	v.add_child(Ui.texto(Lingua.t(String(st["nome"])), 18, Tema.OSSO, Tema.pixel))
	if int(q["p"]) == 3:
		v.add_child(Ui.par(Lingua.t(String(st["op"][int(q["op"])][2])), 15))
		return
	v.add_child(Ui.par(Lingua.t(String(st["ini"])), 15))
	if int(q["p"]) == 2:
		v.add_child(Ui.par(Lingua.t(String(st["fim"])), 16, Tema.OSSO))
		var lo := Ui.linha(8)
		v.add_child(lo)
		for k in 2:
			lo.add_child(_bt(Lingua.t(String(st["op"][k][0])), func() -> void: Missoes.escolher(m, id, k), true, _efeitos(st["op"][k][1])))
		return
	var e := Missoes.etapa(m, id)
	v.add_child(Ui.par(Lingua.t(String(e["txt"])), 16, Tema.OURO_TINTA))
	if e["t"] == "ouro":
		v.add_child(_bt(Lingua.t("Pagar %d") % int(e["q"]), func() -> void: Missoes.pagar(m, id), m.jogador().ouro >= int(e["q"]), "", "coins"))
	else:
		v.add_child(Ui.botao(Lingua.t("Ver no mapa"), func() -> void:
			fechar()
			var p := ui.painel_mapa.sitio_da_missao(m, id)
			jogo.mapa.ir_para_mini(p / Vector2(Mundo.LARG, Mundo.ALT)), true, "", "position-marker"))
		(v.get_child(v.get_child_count() - 1) as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


const EF_NOME := {"golpe": "Golpe", "guarda": "Defesa", "moral": "Moral", "marcha": "Marcha", "vista": "Vista", "cura": "Cura", "cerco_frio": "Resistência nos cercos", "esperanca": "Esperança", "zanga": "Zanga", "obra_dias": "Duração das obras", "relacao": "Valor das ofertas", "comercio": "Comércio", "recruta": "Recrutas", "mar": "Velocidade no mar", "presas": "Ouro das presas", "bencao": "Duração das bênçãos", "espia_h": "Sorte dos espiões", "votos": "Preço dos votos", "renda": "Renda", "saber": "Saber por dia"}


static func _efeitos(e: Dictionary) -> String:
	var out: Array[String] = []
	for k: String in e.get("dom", {}):
		var x := float(e["dom"][k])
		out.append("%s %s%s" % [Lingua.t(String(EF_NOME.get(k, k))), "+" if x > 0 else "−", ("%d%%" % roundi(absf(x) * 100.0)) if absf(x) < 1.0 else str(roundi(absf(x)))])
	if e.has("leal"):
		out.append("%s %s%d" % [Lingua.t("Lealdade"), "+" if float(e["leal"]) > 0 else "−", absi(int(e["leal"]))])
	if e.has("ouro"):
		out.append("%s +%d" % [Lingua.t("Ouro"), int(e["ouro"])])
	if e.has("rel"):
		out.append("%s %s%d" % [Lingua.t(String(Mundo.REINOS[int(e["rel"][0])]["curto"])), "+" if float(e["rel"][1]) > 0 else "−", absi(int(e["rel"][1]))])
	if e.has("homens"):
		out.append("%s +%d" % [Lingua.t("Homens"), int(e["homens"])])
	return "\n".join(out)


# ---------- as terras ----------

func _terras_(c: VBoxContainer, m: Mundo) -> void:
	var ms := Cidades.minhas(m)
	if ms.is_empty():
		c.add_child(Ui.par(Lingua.t("Ainda não tens terra. Podes cercar uma cidade, ou servir um reino até te darem uma aldeia."), 17, Tema.OSSO))
		return
	if Saber.pode_proclamar(m):
		c.add_child(_bt(Lingua.t("Proclamar o teu reino"), func() -> void: Saber.proclamar(m), true, "", "crown"))
	for i in ms:
		var p := m.pov[i]
		var cx := Ui.caixa()
		c.add_child(cx)
		var l := Ui.linha(14)
		cx.add_child(l)
		l.add_child(Ui.icone({"cidade": "castle", "vila": "village", "aldeia": "huts-village"}[p["tipo"]], 34.0))
		var v := Ui.coluna(1)
		v.custom_minimum_size = Vector2(230, 0)
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(p["nome"])), 19, Tema.OSSO, Tema.pixel))
		var gv := Herois.governador(m, i)
		v.add_child(Ui.texto(Lingua.t("Governa: %s") % Lingua.t(String(Herois.H[gv]["nome"])) if gv != "" else Lingua.t("Sem governador"), 13, Tema.CINZA))
		for q: Array in [["coins", "+%d" % Cidades.renda(m, i), "Renda por dia"], ["shield", "%d" % int(p["guarda"]), "Guarnição"]]:
			var ch := Ui.chip(q[0], Lingua.t(String(q[2])))
			(ch.get_meta("l") as Label).text = q[1]
			ch.custom_minimum_size = Vector2(86, 0)
			l.add_child(ch)
		if Vida.tem(m, i):
			var vd: Dictionary = p["vida"]
			for b: Array in [["candle-flame", float(vd["esperanca"]), Color("6fb0e8")], ["fist", float(vd["zanga"]), Color("e0634a")]]:
				l.add_child(Ui.icone(b[0], 18.0, b[2]))
				l.add_child(Ui.barra(float(b[1]) / 100.0, b[2], 90.0))
			if vd["caso"] != "":
				l.add_child(Ui.icone("info", 24.0, Color("ffb060")))
		var es := Control.new()
		es.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(es)
		if float(p["cerco"]) > 0.0:
			l.add_child(Ui.texto(Lingua.t("cercada"), 15, Tema.CARMIM_TINTA, Tema.texto_forte))
		l.add_child(Ui.botao(Lingua.t("Governar"), func() -> void:
			fechar()
			jogo.mapa.ir_para_mini(Vector2(p["x"], p["y"]) / Vector2(Mundo.LARG, Mundo.ALT))
			ui.painel_mapa.cidade.abrir(i, true)))


# ---------- o saber ----------

func _saber_(c: VBoxContainer, m: Mundo) -> void:
	var pd := Saber.por_dia(m)
	var l := Ui.linha(8)
	c.add_child(l)
	for a: String in Saber.ARVORES:
		var ar: Array = Saber.ARVORES[a]
		var b := Ui.botao("%s   +%d" % [Lingua.t(String(ar[0])), roundi(pd[a])], func() -> void:
			_arvore = a
			_no = ""
			refazer.call_deferred(), true, Lingua.t("Pontos que entram por dia. Vêm dos distritos, das escolas, das batalhas e das ruínas."), ar[1])
		b.toggle_mode = true
		b.set_pressed_no_signal(a == _arvore)
		b.custom_minimum_size = Vector2(190, 38)
		l.add_child(b)
	var id := String(m.estudo.get(_arvore, ""))
	var es := Ui.par(Lingua.t("A estudar: %s (%d de %d, faltam %d dias)") % [Lingua.t(String(Saber.NOS[id]["nome"])), int(m.pontos.get(_arvore, 0.0)), Saber.custo(id), maxi(1, ceili((Saber.custo(id) - float(m.pontos.get(_arvore, 0.0))) / maxf(0.1, pd[_arvore])))] if id != "" else Lingua.t("Escolhe o que estudar a seguir."), 15, Tema.AZUL_TINTA if id != "" else Tema.OURO_TINTA)
	l.add_child(es)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(960, 400)
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sitio := func(n: Dictionary) -> Rect2: return Rect2(6 + int(n["c"]) * 193, 8 + int(n["l"]) * 98, 172, 76)
	q.pintor = func(ci: Control) -> void:
		for k: String in Saber.NOS:
			var n: Dictionary = Saber.NOS[k]
			if n["a"] != _arvore:
				continue
			var r: Rect2 = sitio.call(n)
			for o: String in n["pede"]:
				var ro: Rect2 = sitio.call(Saber.NOS[o])
				var p0 := Vector2(ro.end.x, ro.get_center().y)
				var p1 := Vector2(r.position.x, r.get_center().y)
				var mx := p1.x - 11.0
				var cl := Color("e0b45c") if o in m.sabidos else Color(0.38, 0.43, 0.49)
				ci.draw_polyline(PackedVector2Array([p0, Vector2(mx, p0.y), Vector2(mx, p1.y), p1]), cl, 2.0)
		for k2: String in Saber.NOS:
			var n2: Dictionary = Saber.NOS[k2]
			if n2["a"] != _arvore:
				continue
			var r2: Rect2 = sitio.call(n2)
			var tem: bool = k2 in m.sabidos
			var da := Saber.pode(m, k2)
			var fd := Color("5a4720") if tem else (Color("26323f") if da else Color("171c23"))
			ci.draw_style_box(Tema.caixa(fd, Color("f0cd84") if tem or k2 == _no else (Color("6c8296") if da else Color(0.28, 0.32, 0.37)), 6), r2)
			if String(m.estudo.get(_arvore, "")) == k2:
				ci.draw_rect(Rect2(r2.position + Vector2(5, 69), Vector2(162.0 * clampf(float(m.pontos.get(_arvore, 0.0)) / Saber.custo(k2), 0.0, 1.0), 4)), Color("8fc1f0"))
			if n2.has("forma"):
				ci.draw_rect(Rect2(r2.position + Vector2(1, 6), Vector2(3, 64)), Color("e5553f") if m.governo != k2 else Color("8fd07a"))
			Ui.desenhar_icone(ci, n2["ic"], Rect2(r2.position + Vector2(9, 14), Vector2(42, 42)), Color("ffe2a0") if tem else (Color("dfe7ee") if da else Color("5d6874")))
			var tx := Lingua.t(String(n2["nome"]))
			var larg := 112.0
			ci.draw_multiline_string(Tema.texto_forte, r2.position + Vector2(57, 24 if Tema.texto_forte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > larg else 33), tx, HORIZONTAL_ALIGNMENT_LEFT, larg, 15, 2, Tema.OSSO if tem or da else Tema.CINZA)
			if not tem:
				ci.draw_string(Tema.texto, r2.position + Vector2(57, 62), Lingua.t("%d pontos") % Saber.custo(k2), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.CINZA)
	q.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for k3: String in Saber.NOS:
				if Saber.NOS[k3]["a"] == _arvore and (sitio.call(Saber.NOS[k3]) as Rect2).has_point(ev.position):
					_no = k3
					Saber.estudar(m, k3)
					refazer.call_deferred())
	c.add_child(q)
	var cx := Ui.caixa()
	c.add_child(cx)
	var lx := Ui.linha(14)
	cx.add_child(lx)
	if _no == "":
		lx.add_child(Ui.par(Lingua.t("Clica num quadrado para o estudar. Os pontos entram sozinhos todos os dias."), 15, Tema.CINZA))
	else:
		var n3: Dictionary = Saber.NOS[_no]
		lx.add_child(Ui.icone(n3["ic"], 40.0))
		var vx := Ui.coluna(2)
		vx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lx.add_child(vx)
		vx.add_child(Ui.texto(Lingua.t(String(n3["nome"])), 18, Tema.OSSO, Tema.pixel))
		vx.add_child(Ui.par(Lingua.t(String(n3["faz"])), 15))
		if n3.has("forma") and _no in m.sabidos:
			lx.add_child(_bt(Lingua.t("Governar assim") if m.governo != _no else Lingua.t("É a tua forma de governo"), func() -> void: Saber.mudar_governo(m, _no), m.governo != _no, Lingua.t("Mudar de governo faz subir a zanga nas tuas cidades.")))


# ---------- as leis ----------

func _leis_(c: VBoxContainer, m: Mundo) -> void:
	var falta := m.prox_lei - m.hora
	c.add_child(Ui.par(Lingua.t("Valem em todas as tuas cidades. Uma lei assinada não se rasga. Entre a ordem e a fé, só podes seguir um caminho."), 15))
	c.add_child(Ui.texto(Lingua.t("Podes assinar uma lei agora.") if falta <= 0.0 else Lingua.t("Próxima lei daqui a %d horas.") % ceili(falta), 16, Tema.OURO_TINTA if falta <= 0.0 else Tema.CINZA, Tema.texto_forte))
	var h := Ui.linha(12)
	c.add_child(h)
	for ra: Array in [["adaptar", "Aguentar", "hut"], ["ordem", "Ordem", "mailed-fist"], ["fe", "Fé", "prayer"]]:
		var v := Ui.coluna(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var cb := Ui.linha(8)
		cb.add_child(Ui.icone(ra[2], 26.0))
		cb.add_child(Ui.texto(Lingua.t(String(ra[1])), 19, Tema.OURO_TINTA, Tema.pixel))
		v.add_child(cb)
		for id: String in Vida.LEIS:
			var le: Dictionary = Vida.LEIS[id]
			if le["r"] != ra[0]:
				continue
			var feita: bool = id in m.livro
			var pode := Vida.pode_lei(m, id)
			var cx := Ui.caixa(Color("5a4720") if feita else Color(0.12, 0.16, 0.20, 0.9 if pode else 0.6), Color("f0cd84") if feita else Color(0.42, 0.48, 0.55, 0.7 if pode else 0.3), 10.0, 7.0)
			v.add_child(cx)
			var l := Ui.linha(10)
			cx.add_child(l)
			l.add_child(Ui.icone(le["ic"], 30.0, Color("ffe2a0") if feita else (Tema.OSSO if pode else Tema.CINZA)))
			var t := Ui.coluna(0)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_child(t)
			t.add_child(Ui.texto(Lingua.t(String(le["nome"])), 16, Tema.OSSO if feita or pode else Tema.CINZA, Tema.texto_forte))
			t.add_child(Ui.par(Lingua.t(String(le["faz"])), 13, Tema.CLARO if feita or pode else Tema.CINZA))
			if pode and not Cidades.minhas(m).is_empty():
				l.add_child(_bt(Lingua.t("Assinar"), func() -> void: Vida.assinar(m, id)))
			elif feita:
				l.add_child(Ui.icone("check-mark", 20.0, Color("8fd07a")))


# ---------- os reinos ----------

func _reinos_(c: VBoxContainer, m: Mundo) -> void:
	c.add_child(Ui.par(Lingua.t("Para ofertas, paz, alianças ou guerra, fala com o senhor da terra numa cidade do reino. As eleições são em Serenna e as cartas de corso em Porto Fortuna."), 15))
	for r in range(1, 9):
		var re: Dictionary = Mundo.REINOS[r]
		var cx := Ui.caixa(Color(0.10, 0.13, 0.17, 0.75), Color(re["cor"], 0.8), 12.0, 7.0)
		c.add_child(cx)
		var l := Ui.linha(14)
		cx.add_child(l)
		var ps := Quadro.new()
		ps.custom_minimum_size = Vector2(26, 34)
		var cor: Color = re["cor"]
		var esc: Color = re["escura"]
		ps.pintor = func(ci: Control) -> void:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(1, 1), Vector2(25, 1), Vector2(25, 20), Vector2(13, 33), Vector2(1, 20)]), cor)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(13, 1), Vector2(25, 1), Vector2(25, 20), Vector2(13, 33)]), esc)
			ci.draw_polyline(PackedVector2Array([Vector2(1, 1), Vector2(25, 1), Vector2(25, 20), Vector2(13, 33), Vector2(1, 20), Vector2(1, 1)]), Color("e6c27a"), 1.5)
		l.add_child(ps)
		var v := Ui.coluna(0)
		v.custom_minimum_size = Vector2(270, 0)
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(re["nome"])), 17, Tema.OSSO, Tema.pixel))
		var n := 0
		for p in m.pov:
			if int(p["lado"]) == r and p["tipo"] != "aldeia":
				n += 1
		v.add_child(Ui.texto(Lingua.t("%d cidades") % n, 13, Tema.CINZA))
		var ini: Array[String] = []
		for o in range(1, 8):
			if r < 8 and m.guerras.has(mini(r, o) * 16 + maxi(r, o)):
				ini.append(Lingua.t(String(Mundo.REINOS[o]["curto"])))
		var gu := Ui.par(Lingua.t("Em guerra com: %s.") % ", ".join(ini) if not ini.is_empty() else "", 14, Tema.CLARO, 250)
		l.add_child(gu)
		if r < 8:
			l.add_child(Ui.barra((m.relacao[r] + 100.0) / 200.0, Color("8fd07a") if m.relacao[r] >= 15.0 else (Color("e0634a") if m.relacao[r] < -30.0 else Color("e2b04a")), 130.0, 9.0, 0.35))
			l.add_child(Ui.texto(PainelPovoacao.humor(m.relacao[r]), 14))
		var es: Array[String] = []
		if m.jurado == r:
			es.append(Lingua.t("serves este reino"))
		if r in m.aliados:
			es.append(Lingua.t("aliado"))
		if m.em_guerra(0, r) and r < 8:
			es.append(Lingua.t("em guerra contigo"))
		if Politica.corso_contra(m, r):
			es.append(Lingua.t("carta de corso"))
		if r == 7 and Politica.e_doge(m):
			es.append(Lingua.t("és o doge"))
		l.add_child(Ui.texto(" · ".join(es), 14, Tema.OURO_TINTA, Tema.texto_forte))


# ---------- a família ----------

func _familia_(c: VBoxContainer, m: Mundo) -> void:
	var fa := m.familia
	var l0 := Ui.linha(18)
	c.add_child(l0)
	l0.add_child(Ui.texto(Lingua.t("Manda: %s") % (Lingua.t(String(fa["chefe"])) if fa["chefe"] != "" else Lingua.t("tu")), 18, Tema.OSSO, Tema.pixel))
	var lf := Ui.linha(5)
	l0.add_child(lf)
	lf.add_child(Ui.texto(Lingua.t("Feridas por sarar:"), 15))
	for k in 3:
		lf.add_child(Ui.icone("arm-bandage", 22.0, Color("e0634a") if k < int(fa["feridas"]) else Color(0.35, 0.38, 0.42)))
	c.add_child(Ui.par(Lingua.t("Se perderes batalhas com a tua guarda desfeita, ficas ferido. À terceira ferida por sarar, morres e manda quem herdar. Cada dois dias contam um ano de vida."), 14, Tema.CINZA))
	var par: Dictionary = fa["par"]
	if par.is_empty():
		c.add_child(ui._cabecalho(Lingua.t("Casar")))
		c.add_child(Ui.par(Lingua.t("Um casamento sela uma aliança. Pede a mão de alguém num reino que goste de ti. O dote são %d de ouro.") % Dinastia.DOTE, 15))
		for r in range(1, 8):
			var no: Dictionary = Dinastia.NOIVOS[r]
			var l := Ui.linha(12)
			c.add_child(l)
			var n := Ui.texto(Lingua.t(String(Mundo.REINOS[r]["nome"])), 16, Tema.OSSO, Tema.texto_forte)
			n.custom_minimum_size = Vector2(230, 0)
			l.add_child(n)
			var fz := Ui.texto(Lingua.t(String(no["faz"])), 14)
			fz.custom_minimum_size = Vector2(300, 0)
			l.add_child(fz)
			var fl := Dinastia.falta(m, r)
			for k2 in 2:
				l.add_child(_bt(String(no["q"][k2]), func() -> void: Dinastia.pedir(m, r, k2), fl == "", Lingua.t(fl) if fl != "" else Lingua.t("Hipótese: %d%%") % roundi(Dinastia.hipotese(m, r) * 100.0), "ring"))
	else:
		var cx := Ui.caixa()
		c.add_child(cx)
		var lp := Ui.linha(12)
		cx.add_child(lp)
		lp.add_child(Ui.icone("ring", 30.0))
		var vp := Ui.coluna(1)
		lp.add_child(vp)
		vp.add_child(Ui.texto("%s · %s" % [par["nome"], Lingua.t(String(Mundo.REINOS[int(par["r"])]["nome"]))], 18, Tema.OSSO, Tema.pixel))
		vp.add_child(Ui.texto(Lingua.t(String(Dinastia.NOIVOS[int(par["r"])]["faz"])), 15))
	var fs: Array = fa["filhos"]
	if fs.is_empty():
		return
	c.add_child(ui._cabecalho(Lingua.t("Filhos")))
	for k3 in fs.size():
		var f: Dictionary = fs[k3]
		var id := Dinastia.idade(m, f)
		var cf := Ui.caixa()
		c.add_child(cf)
		var l2 := Ui.linha(12)
		cf.add_child(l2)
		l2.add_child(Ui.icone("crown" if k3 == int(fa["herdeiro"]) else ("baby-face" if id < 6 else "person"), 28.0))
		var v2 := Ui.coluna(0)
		v2.custom_minimum_size = Vector2(190, 0)
		l2.add_child(v2)
		v2.add_child(Ui.texto(String(f["nome"]), 17, Tema.OSSO, Tema.pixel))
		v2.add_child(Ui.texto(Lingua.t("%d anos") % id + (" · " + Lingua.t("herda") if k3 == int(fa["herdeiro"]) else "") + (" · " + Lingua.t("casou fora") if f.get("fora", false) else ""), 14, Tema.CINZA))
		if f["mestre"] != "":
			l2.add_child(Ui.texto(Lingua.t(String(Dinastia.MESTRES[f["mestre"]]["nome"])) + ". " + Lingua.t(String(Dinastia.MESTRES[f["mestre"]]["faz"])), 14))
		elif id >= 6:
			l2.add_child(Ui.texto(Lingua.t("Escolhe um mestre (120):"), 14, Tema.OURO_TINTA))
			for ms: String in Dinastia.MESTRES:
				l2.add_child(_bt(Lingua.t(String(Dinastia.MESTRES[ms]["nome"])), func() -> void: Dinastia.educar(m, k3, ms), m.jogador().ouro >= 120, Lingua.t(String(Dinastia.MESTRES[ms]["faz"])), Dinastia.MESTRES[ms]["ic"]))
		if not f.get("fora", false) and k3 != int(fa["herdeiro"]) and (f["mestre"] != "" or id < 6):
			l2.add_child(_bt(Lingua.t("Fazer herdeiro"), func() -> void: fa["herdeiro"] = k3))
			if id >= Dinastia.ADULTO:
				for r2 in range(1, 8):
					if not m.em_guerra(0, r2) and m.relacao[r2] >= 10.0 and r2 not in m.aliados and l2.get_child_count() < 8:
						l2.add_child(_bt(Lingua.t("Casar em %s") % Lingua.t(String(Mundo.REINOS[r2]["curto"])), func() -> void: Dinastia.casar_filho(m, k3, r2), true, Lingua.t("Ganhas um aliado."), "ring"))


# ---------- os espiões ----------

var _alvo_espia := -1


func _espias_(c: VBoxContainer, m: Mundo) -> void:
	if not m.herois.has("xica"):
		c.add_child(Ui.par(Lingua.t("Sem a Xica, não há quem faça este trabalho."), 16, Tema.CINZA))
		return
	var l := Ui.linha(16)
	c.add_child(l)
	l.add_child(Ui.retrato("xica", 2.4, not Herois.apto(m, "xica")))
	var v := Ui.coluna(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.texto(Lingua.t(String(Herois.H["xica"]["nome"])), 20, Tema.OSSO, Tema.pixel))
	v.add_child(Ui.par(Lingua.t("A Xica entra numa cidade, faz o que lhe pedes e volta. Se a apanharem, fica de cama uns dias e o reino fica a saber quem a mandou. Quanto mais nível tiver, melhor corre."), 15))
	if not m.espia.is_empty():
		v.add_child(Ui.texto(Lingua.t("Está em %s: %s. Volta daqui a %d dias.") % [Lingua.t(String(m.pov[int(m.espia["pov"])]["nome"])), Lingua.t(String(Espias.O[m.espia["q"]]["nome"])), ceili((float(m.espia["ate"]) - m.hora) / 24.0)], 16, Tema.AZUL_TINTA, Tema.texto_forte))
		return
	if not Espias.pode(m):
		v.add_child(Ui.texto(Lingua.t("Está ferida ou a governar uma cidade. Tem de andar com a companhia."), 15, Tema.CARMIM_TINTA))
	c.add_child(ui._cabecalho(Lingua.t("Onde")))
	var fl := HFlowContainer.new()
	c.add_child(fl)
	var al := Espias.alvos(m)
	if al.is_empty():
		fl.add_child(Ui.texto(Lingua.t("Ainda não conheces nenhuma cidade alheia. Explora o mapa."), 15, Tema.CINZA))
		return
	if _alvo_espia not in al:
		_alvo_espia = al[0]
	for i in al:
		var b := _bt(Lingua.t(String(m.pov[i]["nome"])), func() -> void: _alvo_espia = i, true, Lingua.t(String(Mundo.REINOS[int(m.pov[i]["lado"])]["nome"])))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == _alvo_espia)
		fl.add_child(b)
	c.add_child(ui._cabecalho(Lingua.t("O quê")))
	for q: String in Espias.O:
		var o: Dictionary = Espias.O[q]
		var lq := Ui.linha(12)
		c.add_child(lq)
		var bq := _bt(Lingua.t(String(o["nome"])), func() -> void: Espias.mandar(m, _alvo_espia, q), Espias.pode(m) and m.jogador().ouro >= int(o["ouro"]), "", o["ic"])
		bq.custom_minimum_size = Vector2(210, 34)
		lq.add_child(bq)
		lq.add_child(Ui.texto(Lingua.t("%d de ouro · hipótese %d%%") % [int(o["ouro"]), roundi(Espias.hipotese(m, _alvo_espia, q) * 100.0)], 15, Tema.OURO_TINTA, Tema.texto_forte))
		lq.add_child(Ui.par(Lingua.t(String(o["faz"])), 15))


# ---------- a glória ----------

func _gloria_(c: VBoxContainer, m: Mundo) -> void:
	m.gloria["viu"] = true
	c.add_child(Ui.par(Lingua.t("Há quatro maneiras de ganhar. Basta uma, e depois podes continuar a jogar."), 16))
	for id: String in Vitoria.M:
		var o: Dictionary = Vitoria.M[id]
		var q := Vitoria.medida(m, id)
		var feito: bool = String(m.gloria.get("ganhou", "")) == id
		var cx := Ui.caixa(Color("5a4720") if feito else Color(0.10, 0.13, 0.17, 0.75), Color("f0cd84") if feito else Color(0.45, 0.42, 0.34, 0.45))
		c.add_child(cx)
		var l := Ui.linha(16)
		cx.add_child(l)
		l.add_child(Ui.icone(o["ic"], 44.0))
		var v := Ui.coluna(3)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(o["nome"])), 19, Tema.OSSO, Tema.pixel))
		v.add_child(Ui.texto(Lingua.t(String(o["faz"])), 15))
		l.add_child(Ui.barra(float(q[0]) / float(q[1]), Color("e2b04a"), 240.0, 12.0))
		var t := Ui.texto("%d / %d" % [int(q[0]), int(q[1])], 17, Tema.OSSO, Tema.texto_forte)
		t.custom_minimum_size = Vector2(90, 0)
		l.add_child(t)
	c.add_child(ui._cabecalho(Lingua.t("Até agora")))
	c.add_child(Ui.par(Lingua.t("Dia %d. Batalhas ganhas: %d. Perdidas: %d. Terras: %d.") % [m.dia(), m.vencidas, m.derrotas, Cidades.minhas(m).size()], 15))
	if m.dragao.get("fase", "dorme") != "dorme":
		c.add_child(Ui.par(Lingua.t({"sinais": "Alguma coisa respira debaixo dos Ossos de Vharn.", "voa": "O dragão de Vharn anda no ar. Caça-o no covil, nos Ossos de Vharn.", "pousa": "O dragão de Vharn está no covil, nos Ossos de Vharn.", "morto": "Mataste o último dragão de Vharn."}[m.dragao["fase"]]), 15, Tema.CARMIM_TINTA if m.dragao["fase"] != "morto" else Tema.OURO_TINTA))


## Serenna em eleições.
func eleicoes(c: VBoxContainer, m: Mundo, eu: Hoste, refaz: Callable) -> void:
	var e := m.eleicao
	c.add_child(Ui.par(Lingua.t("Os cinco bairros de Serenna escolhem o doge de 30 em 30 dias. Cada bairro vale um quinto dos votos, repartidos por quem lá tem mais amigos. Os amigos compram-se."), 15))
	c.add_child(Ui.texto(Lingua.t("Faltam %d dias. Doge: %s.") % [maxi(0, int(e["dia"]) - m.dia()), Lingua.t("tu") if Politica.e_doge(m) else Lingua.t(String(Politica.CASAS[int(e["doge"])]))], 17, Tema.OURO_TINTA, Tema.texto_forte))
	var cores := [Color("c2487f"), Color("4a78c2"), Color("6aa05a"), Color("ffd766")]
	for b in Politica.BAIRROS.size():
		var l := Ui.linha(12)
		c.add_child(l)
		l.add_child(Ui.icone(Politica.BAIRROS[b][1], 26.0))
		var nm := Ui.texto(Lingua.t(String(Politica.BAIRROS[b][0])), 16, Tema.OSSO, Tema.texto_forte)
		nm.custom_minimum_size = Vector2(110, 0)
		l.add_child(nm)
		var qs := [Politica.quota(m, 0, b), Politica.quota(m, 1, b), Politica.quota(m, 2, b), Politica.quota(m, 9, b)]
		var ba := Quadro.new()
		ba.custom_minimum_size = Vector2(430, 22)
		ba.pintor = func(ci: Control) -> void:
			var x := 0.0
			for k in 4:
				ci.draw_rect(Rect2(x, 0, 430.0 * qs[k], 22), cores[k])
				x += 430.0 * qs[k]
			ci.draw_rect(Rect2(0, 0, 430, 22), Color("0b0e12"), false, 2.0)
		l.add_child(ba)
		var p := Politica.preco(m, b)
		l.add_child(Ui.botao(Lingua.t("Comprar votos por %d") % p, func() -> void:
			Politica.comprar(m, b)
			refaz.call_deferred(), Politica.pode_concorrer(m) and eu.ouro >= p, "", "two-coins"))
	var lt := Ui.linha(18)
	c.add_child(lt)
	for k2 in 4:
		var q2 := Quadro.new()
		q2.custom_minimum_size = Vector2(14, 14)
		q2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cr: Color = cores[k2]
		q2.pintor = func(ci: Control) -> void: ci.draw_rect(Rect2(0, 0, 14, 14), cr)
		lt.add_child(q2)
		lt.add_child(Ui.texto("%s: %d%%" % [Lingua.t(String(Politica.CASAS[k2])) if k2 < 3 else Lingua.t("Tu"), roundi(Politica.votos(m, k2 if k2 < 3 else 9) * 100.0)], 16, Tema.OSSO, Tema.texto_forte))
	if not Politica.pode_concorrer(m):
		c.add_child(Ui.par(Lingua.t("Serenna não te quer ver nem pintado. Melhora a relação com a República para poderes concorrer."), 15, Tema.CARMIM_TINTA))
	if Politica.e_doge(m):
		c.add_child(ui._cabecalho(Lingua.t("Decretos do doge")))
		c.add_child(Ui.par(Lingua.t("A República paga-te 90 de ouro por dia e o canal não te cobra. De dez em dez dias podes assinar um decreto."), 15))
		var ld := Ui.linha(8)
		c.add_child(ld)
		var da := Politica.pode_decreto(m)
		ld.add_child(Ui.botao(Lingua.t("Armar uma galé para ti"), func() -> void:
			Politica.decreto(m, "frota")
			refaz.call_deferred(), da and eu.navios.size() < 6, "", "sailboat"))
		ld.add_child(Ui.botao(Lingua.t("Festa da República"), func() -> void:
			Politica.decreto(m, "festa")
			refaz.call_deferred(), da, Lingua.t("Todos os reinos passam a gostar mais de ti."), "drama-masks"))
		for r: int in [1, 4]:
			ld.add_child(Ui.botao((Lingua.t("Paz com %s") if m.guerras.has(mini(7, r) * 16 + maxi(7, r)) else Lingua.t("Guerra a %s")) % Lingua.t(String(Mundo.REINOS[r]["curto"])), func() -> void:
				Politica.decreto(m, "guerra", r)
				refaz.call_deferred(), da, "", "crossed-swords"))


## Porto Fortuna passa cartas de corso.
func corso(c: VBoxContainer, m: Mundo, eu: Hoste, refaz: Callable) -> void:
	c.add_child(Ui.par(Lingua.t("A República dos Corsários paga %d de ouro por cada navio de um reino que lhe tragas ou afundes. A carta dura 25 dias. Esse reino vai saber, mas os outros não te levam a mal.") % Politica.PRESA, 16))
	if not m.corso.is_empty() and float(m.corso["ate"]) > m.hora:
		c.add_child(Ui.texto(Lingua.t("Tens carta contra: %s. Faltam %d dias. Presas: %d.") % [Lingua.t(String(Mundo.REINOS[int(m.corso["alvo"])]["nome"])), ceili((float(m.corso["ate"]) - m.hora) / 24.0), int(m.corso["presas"])], 17, Tema.OURO_TINTA, Tema.texto_forte))
		return
	if eu.navios.is_empty():
		c.add_child(Ui.par(Lingua.t("Sem navio, a carta só serve para embrulhar peixe."), 15, Tema.CINZA))
	var fl := HFlowContainer.new()
	c.add_child(fl)
	for r in range(1, 8):
		fl.add_child(Ui.botao(Lingua.t("Carta contra %s") % Lingua.t(String(Mundo.REINOS[r]["curto"])), func() -> void:
			Politica.pedir_carta(m, r)
			refaz.call_deferred(), true, "", "pirate-flag"))
