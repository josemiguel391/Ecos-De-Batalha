class_name PainelReino
extends Node
## As janelas do que é teu. A companhia, as terras, os reinos, a família e os espiões são páginas do livro do Gil;
## o saber, as leis e a glória ficam na parede dos vitrais.

const VITRAIS := ["saber", "leis"]
## Os separadores, pela ordem das teclas F1 a F9: id, nome, ícone, cor da fita.
const ABAS := [["companhia", "Companhia", "cavalry", "vermelho"], ["terras", "Terras", "castle", "verde"], ["comercio", "Comércio", "trade", "turquesa"], ["saber", "Saber", "open-book", "azul"], ["leis", "Leis", "scales", "roxo"], ["reinos", "Reinos", "crown", "ambar"], ["familia", "Família", "family-tree", "vinho"], ["espias", "Espiões", "drama-masks", "negro"], ["cronica", "Crónica", "scroll-quill", "couro"]]

var ui: Interface
var jogo: Jogo
var janela: Moldura
var _aba := "companhia"
var _arvore := "tec"
var _heroi := "brites"
var _quem := "herois"                    ## que gente mostra a página da companhia: "herois" ou "vets"
var _vet := -1
var _peca := ""                         ## a peça que se está a passar a outro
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
		"cronica":
			return m.cronica.size() > int(m.gloria.get("lidas", 1))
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
	var vit := _aba in VITRAIS
	janela.vestir("vitral" if vit else "cronica", (_aba == "companhia" and not m.herois.is_empty()) or _aba == "cronica")
	janela.limpar()
	var t: Array = {"companhia": ["cavalry", "A companhia"], "terras": ["castle", "As tuas terras"], "saber": ["open-book", "Saber"], "leis": ["scales", "Livro de leis"], "reinos": ["crown", "Os reinos"], "comercio": ["trade", "Ouro e comércio"], "cronica": ["scroll-quill", "A crónica"], "familia": ["family-tree", "A tua casa"], "espias": ["drama-masks", "Espiões"]}[_aba]
	janela.titulo(t[0], Lingua.t(String(t[1])), "")
	var fitas: Array = []
	for f: Array in ABAS:
		fitas.append([f[0], Lingua.t(String(f[1])), f[2], novidade(m, f[0]), f[3]])
	janela.abas(fitas, _aba)
	call("_" + _aba + "_", janela.corpo, m)


func _bt(txt: String, faz: Callable, pode: bool = true, dica: String = "", ic: String = "") -> Button:
	var b := Ui.botao(txt, func() -> void:
		faz.call()
		refazer.call_deferred(), pode, dica, ic)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


# ---------- a companhia e os heróis ----------

func _companhia_(c: VBoxContainer, m: Mundo) -> void:
	if not m.vets.is_empty() and not m.herois.is_empty():
		var sel := Ui.linha(6)
		janela.esquerda_pag.add_child(sel)
		for s: Array in [["herois", Lingua.t("Companheiros")], ["vets", Lingua.t("Veteranos") + " (%d)" % Veteranos.vivos(m).size()]]:
			var b := _bt(s[1], func() -> void: _quem = s[0])
			b.toggle_mode = true
			b.set_pressed_no_signal(_quem == s[0])
			sel.add_child(b)
		if _quem == "vets":
			_pagina_vets(janela.esquerda_pag, m)
			_vida_vet(janela.direita_pag, m)
			return
	if m.herois.is_empty():
		c.add_child(Ui.par(Lingua.t("Já não anda ninguém contigo dos que começaram."), 17))
		return
	if not m.herois.has(_heroi):
		_heroi = m.herois.keys()[0]
	_pagina_heroi(janela.esquerda_pag, m, _heroi)
	_historia(janela.direita_pag, m, _heroi)


## Os veteranos: um retrato grande do escolhido, com o que veste e o que perdeu, e os outros por baixo.
func _pagina_vets(c: VBoxContainer, m: Mundo) -> void:
	var todos := Veteranos.vivos(m)
	todos.append_array(m.vets.filter(func(x: Dictionary) -> bool: return not x["vivo"]))
	var v := Veteranos.de(m, _vet)
	if v.is_empty():
		v = todos[0]
		_vet = int(v["id"])
	var l := Ui.linha(14)
	c.add_child(l)
	l.add_child(Rosto.quadro(v, Vector2(200, 232)))
	var d := Ui.coluna(4)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(d)
	d.add_child(Ui.par(String(v["nome"]), 25, Tema.OSSO))
	(d.get_child(0) as Label).add_theme_font_override("font", Tema.pixel)
	if v["alc"] != "":
		d.add_child(Ui.texto("«%s»" % Veteranos.alcunha(m, v), 22, Tema.CARMIM_TINTA, Tema.pixel))
	var u := Veteranos.unidade(m, v)
	var de := Lingua.t(String(u["nome"])) if not u.is_empty() else Lingua.t(Tipos.de(String(v["tipo"])).nome)
	d.add_child(Ui.par(Lingua.t("%s · de %s") % [de, Lingua.t(String(v["terra"]))], 16, Tema.CLARO))
	d.add_child(Ui.texto(Lingua.t("%d batalhas · %d inimigos") % [int(v["bat"]), int(v["mata"])], 16, Tema.OURO_TINTA, Tema.texto_forte))
	if v["vivo"]:
		var dm := Veteranos.dom(v)
		d.add_child(Ui.texto(Lingua.t("+%d%% golpe · +%d%% defesa · +%d moral") % [roundi(float(dm["golpe"]) * 100.0), roundi(float(dm["guarda"]) * 100.0), roundi(float(dm["moral"]))], 15, Tema.AZUL_TINTA, Tema.texto_forte))
		if float(v["folga"]) > 0.0:
			d.add_child(Ui.texto(Lingua.t("A curar-se: não luta por agora."), 15, Tema.CARMIM_TINTA))
	else:
		d.add_child(Ui.texto(Lingua.t("Morreu no dia %d.") % int(v.get("morreu", 0)), 16, Tema.CARMIM_TINTA, Tema.texto_forte))
	for f: String in v["fer"]:
		d.add_child(Ui.texto("· " + Lingua.t(String(Veteranos.FERIDAS[f]["nome"])), 15, Tema.CARMIM_TINTA))
	# o que traz vestido
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	c.add_child(g)
	for k: String in ["elmo", "corpo", "arma", "escudo"]:
		var n := int(v["eq"][k])
		var h := Ui.linha(6)
		h.custom_minimum_size = Vector2(232, 0)
		var nome := Lingua.t(String(Veteranos.PECAS[k][n]))
		if k == "arma" and v["aco"] != "":
			nome = "«%s»" % Lingua.t(String(v["aco"]))
		h.add_child(Ui.texto("◆".repeat(n) + "◇".repeat(3 - n), 15, Tema.OURO_TINTA if n > 0 else Tema.CINZA))
		h.add_child(Ui.texto(nome, 15, Tema.OSSO if n > 0 else Tema.CINZA, Tema.texto_forte))
		g.add_child(h)
	var suj := Ui.linha(8)
	c.add_child(suj)
	suj.add_child(Ui.texto(Lingua.t("Lama e ferrugem"), 15, Tema.CLARO, Tema.texto_forte))
	suj.add_child(Ui.barra(float(v["suj"]), Color("8a5a30"), 130.0, 10.0))
	c.add_child(ui._ornamento())
	var gr := GridContainer.new()
	gr.columns = 6
	gr.add_theme_constant_override("h_separation", 6)
	gr.add_theme_constant_override("v_separation", 4)
	c.add_child(gr)
	for x: Dictionary in todos.slice(0, 12):
		gr.add_child(_medalha_vet(m, x))


func _medalha_vet(m: Mundo, x: Dictionary) -> Control:
	var b := Ui._vazio(Veteranos.nome(m, x), Vector2(78, 98))
	b.pressed.connect(func() -> void:
		_vet = int(x["id"])
		_peca = ""
		refazer.call_deferred())
	var q: Quadro = b.get_meta("q")
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var n := Veteranos.curto(m, x)
	var este: bool = int(x["id"]) == _vet
	q.pintor = func(ci: Control) -> void:
		Rosto.pintar(ci, x, Rect2(7, 0, 64, 74))
		if este:
			ci.draw_rect(Rect2(5, -2, 68, 78), Tema.CARMIM, false, 2.0)
		var f := Tema.texto_forte
		var tam := 14
		while tam > 10 and f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 80.0:
			tam -= 1
		var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		ci.draw_string(f, Vector2(39.0 - w / 2.0, 90), n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Tema.CARMIM_TINTA if este or b.is_hovered() else (Tema.OSSO if x["vivo"] else Tema.CINZA))
	return b


## Página da direita: o que lhe aconteceu, e o que podes fazer por ele.
func _vida_vet(c: VBoxContainer, m: Mundo) -> void:
	var v := Veteranos.de(m, _vet)
	if v.is_empty():
		return
	var tt := Ui.texto(Lingua.t("O que se conta dela") if Veteranos.e_ela(v) else Lingua.t("O que se conta dele"), 32, Tema.CARMIM_TINTA, Tema.pixel)
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(tt)
	c.add_child(ui._ornamento())
	var hs: Array = v["hist"]
	for h: Array in hs.slice(maxi(0, hs.size() - 9)):
		var l := Ui.linha(8)
		c.add_child(l)
		var dd := Ui.texto(Lingua.t("Dia %d") % int(h[0]), 15, Tema.CARMIM_TINTA, Tema.texto_forte)
		dd.custom_minimum_size = Vector2(56, 0)
		dd.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		l.add_child(dd)
		var txt := String(h[1])
		l.add_child(Ui.par(txt.left(1).to_upper() + txt.substr(1) + ("" if txt.ends_with(".") else "."), 17, Tema.OSSO, 380.0))
	if not v["vivo"]:
		var ha := m.campas.any(func(k: Dictionary) -> bool: return String(k["nome"]).begins_with(String(v["nome"])))
		c.add_child(Ui.par(Lingua.t("A campa está na estrada onde caiu, com o nome numa pedra.") if ha else Lingua.t("Não tem campa. Tem quem se lembre."), 17, Tema.CINZA))
		return
	c.add_child(ui._ornamento())
	var custo := Veteranos.custo_limpar(m)
	c.add_child(_bt(Lingua.t("Um dia de limpezas para todos: %d de ouro") % custo, func() -> void:
		if Veteranos.limpar(m):
			jogo.som.tocar("lamina", 0.5), custo > 0 and m.jogador().ouro >= custo, Lingua.t("Ferro sujo corta menos e protege menos.")))
	var ls := Ui.linha(6)
	c.add_child(ls)
	ls.add_child(Ui.texto(Lingua.t("Passar a outro:"), 16, Tema.CLARO, Tema.texto_forte))
	for k: String in ["elmo", "corpo", "arma", "escudo"]:
		var bp := _bt(Lingua.t({"elmo": "Elmo", "corpo": "Armadura", "arma": "Arma", "escudo": "Escudo"}[k]), func() -> void: _peca = "" if _peca == k else k, int(v["eq"][k]) > 0)
		bp.toggle_mode = true
		bp.set_pressed_no_signal(_peca == k)
		ls.add_child(bp)
	if _peca != "" and int(v["eq"][_peca]) > 0:
		var fl := HFlowContainer.new()
		c.add_child(fl)
		for o in Veteranos.vivos(m):
			if o == v or int(o["eq"][_peca]) >= int(v["eq"][_peca]):
				continue
			var pc := _peca
			fl.add_child(_bt(Veteranos.curto(m, o), func() -> void:
				Veteranos.trocar(m, v, o, pc)
				_peca = ""))


## Página da esquerda: quem é, o que sabe fazer, onde anda e os outros nove.
func _pagina_heroi(c: VBoxContainer, m: Mundo, id: String) -> void:
	var d: Dictionary = Herois.H[id]
	var e: Dictionary = m.herois[id]
	var nome := Lingua.t(String(d["nome"]))
	var cab := Ui.linha(6)
	c.add_child(cab)
	cab.add_child(Ui.inicial(nome.left(1), 0, 0.92))
	var vn := Ui.coluna(-6)
	vn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(vn)
	vn.add_child(Ui.texto(nome.substr(1), 44 if nome.length() < 16 else 36, Tema.OSSO, Tema.pixel))
	vn.add_child(Ui.texto(Lingua.t(String(d["titulo"])) + " · " + Lingua.t("nível %d") % int(e["n"]), 19, Tema.CARMIM_TINTA, Tema.texto_forte))
	var l := Ui.linha(14)
	c.add_child(l)
	l.add_child(Ui.quadro(id, not Herois.apto(m, id)))
	var v := Ui.coluna(7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.par(Lingua.t(String(d["feitio"])), 17, Tema.OSSO))
	var lx := Ui.linha(8)
	v.add_child(lx)
	var nx := Ui.texto(Lingua.t("Experiência"), 15, Tema.CLARO, Tema.texto_forte)
	nx.custom_minimum_size = Vector2(88, 0)
	lx.add_child(nx)
	lx.add_child(Ui.barra(float(e["xp"]) / Herois.precisa(int(e["n"])), Tema.AZUL, 148.0, 10.0))
	var ll := Ui.linha(3)
	v.add_child(ll)
	var nl := Ui.texto(Lingua.t("Lealdade"), 15, Tema.CLARO, Tema.texto_forte)
	nl.custom_minimum_size = Vector2(88, 0)
	ll.add_child(nl)
	ll.tooltip_text = "%d%%" % roundi(float(e["leal"]))
	ll.mouse_filter = Control.MOUSE_FILTER_STOP
	for k in 5:
		ll.add_child(Ui.icone("hearts", 24.0, Tema.CARMIM if float(e["leal"]) > k * 20.0 + 10.0 else Color(Tema.CINZA, 0.4)))
	if float(e["ferido"]) > 0.0:
		v.add_child(Ui.texto(Lingua.t("Ferido: faltam %d dias.") % ceili(float(e["ferido"])), 15, Tema.CARMIM_TINTA))
	for k2 in 3:
		v.add_child(_habilidade(d, e, k2))
	var lo := HFlowContainer.new()
	c.add_child(lo)
	var bc := _bt(Lingua.t("Com a companhia"), func() -> void: Herois.mandar(m, id, -1))
	bc.toggle_mode = true
	bc.set_pressed_no_signal(int(e["onde"]) < 0)
	lo.add_child(bc)
	var terras := Cidades.minhas(m).filter(func(i: int) -> bool: return m.pov[i]["tipo"] != "aldeia")
	if not terras.is_empty():
		var onde := int(e["onde"])
		var bg := MenuButton.new()
		bg.flat = false
		bg.toggle_mode = true
		bg.text = (Lingua.t("Governar %s") % Lingua.t(String(m.pov[onde]["nome"])) if onde >= 0 else Lingua.t("Governar") + "…")
		bg.set_pressed_no_signal(onde >= 0)
		var pm := bg.get_popup()
		for i: int in terras:
			var ja := Herois.governador(m, i)
			pm.add_item(Lingua.t(String(m.pov[i]["nome"])) + (" · " + Lingua.t(String(Herois.H[ja]["nome"])) if ja != "" and ja != id else ""), i)
		pm.id_pressed.connect(func(i: int) -> void:
			Herois.mandar(m, id, i)
			refazer.call_deferred())
		lo.add_child(bg)
	c.add_child(ui._ornamento())
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 0)
	c.add_child(g)
	for h: String in Herois.H:
		if m.herois.has(h):
			g.add_child(_medalha(m, h))


func _habilidade(d: Dictionary, e: Dictionary, k: int) -> Control:
	var ok: bool = int(e["n"]) >= int(Herois.NIVEIS[k])
	var l := Ui.linha(8)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(38, 38)
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := String(d["ic"])
	q.pintor = func(ci: Control) -> void:
		if ok:
			Ui.pintar_lacre(ci, Vector2(19, 19), "ouro", 1, ic, 20.0, 0.0, 0.62)
		else:
			ci.draw_arc(Vector2(19, 19), 16.0, 0, TAU, 32, Color(Tema.CINZA, 0.7), 1.5, true)
			Ui.desenhar_icone(ci, "padlock", Rect2(10, 10, 18, 18), Color(Tema.CINZA, 0.8))
	l.add_child(q)
	var v := Ui.coluna(-4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.texto(Lingua.t(String(d["hab"][k][0])) + ("" if ok else " · " + Lingua.t("nível %d") % Herois.NIVEIS[k]), 15, Tema.OSSO if ok else Tema.CINZA, Tema.texto_forte))
	v.add_child(Ui.par(Lingua.t(String(d["hab"][k][1])), 14, Tema.CARMIM_TINTA if ok else Tema.CINZA))
	return l


func _medalha(m: Mundo, id: String) -> Control:
	var n := Lingua.t(String(Herois.H[id]["nome"])).split(" ")[0 if id != "inacia" and id != "bento" else 1]
	var b := Ui._vazio(Lingua.t(String(Herois.H[id]["nome"])) + " · " + Lingua.t(String(Herois.H[id]["titulo"])), Vector2(95, 116))
	b.pressed.connect(func() -> void:
		_heroi = id
		refazer.call_deferred())
	var md := Ui.medalha(id, id == _heroi, not Herois.apto(m, id))
	b.add_child(md)
	var sinal: bool = Missoes.a_escolher(m, id) or (not Missoes.de(m, id).is_empty() and int(Missoes.de(m, id)["p"]) == 0 and not m.herois[id]["mis"].get("visto", false))
	var q: Quadro = b.get_meta("q")
	b.move_child(q, 1)
	q.pintor = func(ci: Control) -> void:
		var f := Tema.texto_forte
		var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		ci.draw_string(f, Vector2(52.0 - w / 2.0, 113), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Tema.CARMIM_TINTA if id == _heroi or b.is_hovered() else Tema.OSSO)
		if sinal:
			Ui.rubi(ci, Vector2(82, 20))
	return b


## Página da direita: a história do companheiro escolhido. Onde vai, o que falta e, no fim, a escolha.
func _historia(c: VBoxContainer, m: Mundo, id: String) -> void:
	var q := Missoes.de(m, id)
	var st: Dictionary = Missoes.S[id]
	var cb := Ui.texto("· " + Lingua.t("Contado pelo Gil, que exagera") + " ·", 16, Tema.CINZA, Tema.texto_forte)
	cb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(cb)
	if q.is_empty():
		var es := Control.new()
		es.custom_minimum_size = Vector2(0, 40)
		c.add_child(es)
		var pv := Ui.par(Lingua.t("Ainda não te contou a história dele. Os companheiros falam quando confiam em ti: vence, paga a horas e sobe-os de nível."), 19, Tema.CLARO)
		pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(pv)
		c.add_child(_caracol())
		_confianca(c, m, id)
		return
	m.herois[id]["mis"]["visto"] = true
	var tt := Ui.texto(Lingua.t(String(st["nome"])), 34, Tema.CARMIM_TINTA, Tema.pixel)
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(tt)
	c.add_child(Ui.cena(id))
	var fim: bool = int(q["p"]) == 3
	var txt := Lingua.t(String(st["op"][int(q["op"])][2])) if fim else Lingua.t(String(st["ini"]))
	var l := Ui.linha(10)
	c.add_child(l)
	l.add_child(Ui.inicial(txt.left(1), 1, 0.8))
	l.add_child(Ui.par(txt.substr(1), 18, Tema.OSSO))
	if fim:
		_confianca(c, m, id)
		return
	if int(q["p"]) == 2:
		c.add_child(Ui.par(Lingua.t(String(st["fim"])), 18, Tema.OSSO))
		var pg := Ui.texto(Lingua.t("O que fazes?"), 20, Tema.CARMIM_TINTA, Tema.texto_forte)
		pg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(pg)
		for k in 2:
			c.add_child(_escolha(Lingua.t(String(st["op"][k][0])), " · ".join(_efeitos(st["op"][k][1]).split("\n")), "vermelho" if k == 0 else "negro", String(Herois.H[id]["ic"]) if k == 0 else "crown", func() -> void: Missoes.escolher(m, id, k)))
		return
	var e := Missoes.etapa(m, id)
	c.add_child(Ui.par(Lingua.t(String(e["txt"])), 18, Tema.OURO_TINTA))
	if e["t"] == "ouro":
		c.add_child(_bt(Lingua.t("Pagar %d") % int(e["q"]), func() -> void: Missoes.pagar(m, id), m.jogador().ouro >= int(e["q"]), "", "coins"))
	else:
		c.add_child(Ui.botao(Lingua.t("Ver no mapa"), func() -> void:
			fechar()
			var p := ui.painel_mapa.sitio_da_missao(m, id)
			jogo.mapa.ir_para_mini(p / Vector2(Mundo.LARG, Mundo.ALT)), true, "", "position-marker"))
		(c.get_child(c.get_child_count() - 1) as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_confianca(c, m, id)


var _disse := {}                         ## o que cada um te disse da última vez, ao copo


## O poder que cada companheiro tem nas batalhas, e como se ganha a confiança dele.
func _confianca(c: VBoxContainer, m: Mundo, id: String) -> void:
	c.add_child(ui._ornamento())
	var leal := float(m.herois[id]["leal"])
	var p: Dictionary = Poderes.P[id]
	var cx := Ui.caixa("" if leal >= Poderes.ABRE else "nao", 12.0, 8.0)
	c.add_child(cx)
	var l := Ui.linha(12)
	cx.add_child(l)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(56, 56)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.pintor = func(ci: Control) -> void: Ui.pintar_lacre(ci, Vector2(28, 28), "vermelho" if leal >= Poderes.ABRE else "negro", 1, p["ic"], 26.0, 0.0, 0.95)
	l.add_child(q)
	var v := Ui.coluna(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.texto(Lingua.t("Poder na batalha: %s") % Lingua.t(String(p["nome"])), 17, Tema.CARMIM_TINTA, Tema.texto_forte))
	v.add_child(Ui.par(Lingua.t(String(p["faz"])), 15, Tema.OSSO))
	v.add_child(Ui.par(Lingua.t("Precisa de três corações.") if leal < Poderes.ABRE else (Lingua.t("Com quatro corações fica mais forte.") if leal < Poderes.FORTE else (Lingua.t("Com cinco corações, usa-o duas vezes por batalha.") if leal < Poderes.DUAS else Lingua.t("No máximo: mais forte, e duas vezes por batalha."))), 14, Tema.CINZA))
	c.add_child(Ui.par("«%s»" % _disse[id] if _disse.has(id) else Lingua.t("Gosta de: %s.") % Lingua.t(String(Herois.GOSTA[Herois.H[id]["gosta"]])), 16, Tema.OURO_TINTA))
	var b := HFlowContainer.new()
	c.add_child(b)
	var ouro := m.jogador().ouro
	b.add_child(_bt(Lingua.t("Beber um copo · %d") % Herois.COPO, func() -> void: _disse[id] = Herois.copo(m, id), Herois.pode_mimar(m, id, "copo") and ouro >= Herois.COPO, Lingua.t("Mais lealdade. Uma vez a cada dois dias.")))
	b.add_child(_bt(Lingua.t("Oferecer algo · %d") % Herois.PRENDA, func() -> void: Herois.prenda(m, id), Herois.pode_mimar(m, id, "prenda") and ouro >= Herois.PRENDA, Lingua.t("Muito mais lealdade. Uma vez a cada seis dias.")))
	b.add_child(_bt(Lingua.t("Festa para todos · %d") % Herois.custo_festa(m), func() -> void: Herois.festa(m), Herois.pode_mimar(m, "", "festa") and ouro >= Herois.custo_festa(m), Lingua.t("Lealdade para todos os companheiros. Uma vez a cada dez dias.")))


## O cavaleiro montado num caracol, que os monges desenhavam nas margens.
func _caracol() -> Control:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(0, 160)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	q.pintor = func(ci: Control) -> void:
		var t := Tema.tx("caracol")
		ci.draw_texture(t, Vector2(ci.size.x - t.get_width() - 20.0, 0))
	return q


## Uma decisão: uma tira de pergaminho com um lacre.
func _escolha(txt: String, sub: String, cor: String, ic: String, faz: Callable) -> Button:
	var b := Ui._vazio("", Vector2(516, 72))
	b.pressed.connect(func() -> void:
		faz.call()
		refazer.call_deferred())
	var fundo := Tema.papel(0.0, 0.0, true)
	var q: Quadro = b.get_meta("q")
	q.pintor = func(ci: Control) -> void:
		ci.draw_style_box(fundo, Rect2(34, 5, ci.size.x - 38.0, 60))
		if b.is_hovered():
			ci.draw_rect(Rect2(40, 10, ci.size.x - 50.0, 50), Color(Tema.OURO, 0.22))
		Ui.pintar_lacre(ci, Vector2(38, 36), cor, 0, ic, 29.0, 0.15 if b.is_hovered() else 0.0, 0.84)
		var f := Tema.pixel
		ci.draw_string(f, Vector2(88, 34 if sub != "" else 43), txt, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 96.0, 22 if f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < ci.size.x - 100.0 else 18, Tema.CARMIM_TINTA if b.is_hovered() else Tema.OSSO)
		var tm := 15
		while tm > 11 and Tema.texto.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x > ci.size.x - 108.0:
			tm -= 1
		ci.draw_string(Tema.texto, Vector2(89, 54), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tm, Tema.CINZA)
	return b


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
		var gv := Herois.governador(m, i)
		l.add_child(Ui.icone({"cidade": "castle", "vila": "village", "aldeia": "huts-village"}[p["tipo"]], 34.0) if gv == "" else Ui.retrato(gv, 1.0))
		var v := Ui.coluna(1)
		v.custom_minimum_size = Vector2(230, 0)
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(p["nome"])), 19, Tema.OSSO, Tema.pixel))
		v.add_child(Ui.texto(Lingua.t("Governa: %s") % Lingua.t(String(Herois.H[gv]["nome"])) if gv != "" else Lingua.t("Sem governador"), 13, Tema.CINZA))
		for q: Array in [["coins", "+%d" % Cidades.renda(m, i), "Renda por dia"], ["shield", "%d" % int(p["guarda"]), "Guarnição"]]:
			var ch := Ui.chip(q[0], Lingua.t(String(q[2])))
			(ch.get_meta("l") as Label).text = q[1]
			ch.custom_minimum_size = Vector2(86, 0)
			l.add_child(ch)
		if Vida.tem(m, i):
			var vd: Dictionary = p["vida"]
			for b: Array in [["candle-flame", float(vd["esperanca"]), Tema.AZUL], ["fist", float(vd["zanga"]), Tema.CARMIM]]:
				l.add_child(Ui.icone(b[0], 18.0, b[2]))
				l.add_child(Ui.barra(float(b[1]) / 100.0, b[2], 90.0))
			if vd["caso"] != "":
				l.add_child(Ui.icone("info", 24.0, Tema.CARMIM_TINTA))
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
	q.custom_minimum_size = Vector2(1096, 400)
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sitio := func(n: Dictionary) -> Rect2: return Rect2(6 + int(n["c"]) * 224, 8 + int(n["l"]) * 98, 192, 78)
	var caixas := {"sim": Tema.cartao("sim"), "": Tema.cartao(""), "nao": Tema.cartao("nao")}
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
				var cl := Tema.OURO if o in m.sabidos else Color(Tema.CINZA, 0.6)
				ci.draw_polyline(PackedVector2Array([p0, Vector2(mx, p0.y), Vector2(mx, p1.y), p1]), cl, 2.0)
		for k2: String in Saber.NOS:
			var n2: Dictionary = Saber.NOS[k2]
			if n2["a"] != _arvore:
				continue
			var r2: Rect2 = sitio.call(n2)
			var tem: bool = k2 in m.sabidos
			var da := Saber.pode(m, k2)
			ci.draw_style_box(caixas["sim" if tem else ("" if da else "nao")], r2)
			if k2 == _no:
				ci.draw_rect(r2.grow(1.0), Tema.OURO_TINTA, false, 2.0)
			if String(m.estudo.get(_arvore, "")) == k2:
				ci.draw_rect(Rect2(r2.position + Vector2(8, 69), Vector2(176.0 * clampf(float(m.pontos.get(_arvore, 0.0)) / Saber.custo(k2), 0.0, 1.0), 4)), Tema.AZUL)
			if n2.has("forma"):
				ci.draw_rect(Rect2(r2.position + Vector2(1, 6), Vector2(3, 64)), Tema.CARMIM if m.governo != k2 else Tema.VERDE)
			Ui.desenhar_icone(ci, n2["ic"], Rect2(r2.position + Vector2(9, 14), Vector2(42, 42)), Tema.ACESO if tem else (Tema.OSSO if da else Color(Tema.CINZA, 0.6)))
			var tx := Lingua.t(String(n2["nome"]))
			var larg := 130.0
			ci.draw_multiline_string(Tema.texto_forte, r2.position + Vector2(57, 24 if Tema.texto_forte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > larg else 33), tx, HORIZONTAL_ALIGNMENT_LEFT, larg, 17, 2, Tema.OSSO if tem or da else Tema.CINZA)
			if not tem:
				ci.draw_string(Tema.texto, r2.position + Vector2(57, 62), Lingua.t("%d pontos") % Saber.custo(k2), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.CINZA)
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
			var cx := Ui.caixa("sim" if feita else ("" if pode else "nao"), 11.0, 6.0)
			v.add_child(cx)
			var l := Ui.linha(10)
			cx.add_child(l)
			l.add_child(Ui.icone(le["ic"], 30.0, Tema.ACESO if feita else (Tema.OSSO if pode else Tema.CINZA)))
			var t := Ui.coluna(0)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_child(t)
			t.add_child(Ui.texto(Lingua.t(String(le["nome"])), 16, Tema.OSSO if feita or pode else Tema.CINZA, Tema.texto_forte))
			t.add_child(Ui.par(Lingua.t(String(le["faz"])), 13, Tema.CLARO if feita or pode else Tema.CINZA))
			if pode and not Cidades.minhas(m).is_empty():
				l.add_child(_bt(Lingua.t("Assinar"), func() -> void: Vida.assinar(m, id)))
			elif feita:
				l.add_child(Ui.icone("check-mark", 20.0, Tema.VERDE))


# ---------- os reinos ----------

func _reinos_(c: VBoxContainer, m: Mundo) -> void:
	c.add_child(Ui.par(Lingua.t("Para ofertas, paz, alianças ou guerra, fala com o senhor da terra numa cidade do reino. As eleições são em Serenna e as cartas de corso em Porto Fortuna."), 15))
	_mesa(c, m)
	c.add_child(ui._cabecalho(Lingua.t("O que pensam de ti")))
	for r in range(1, 9):
		var re: Dictionary = Mundo.REINOS[r]
		var cx := Ui.caixa("", 14.0, 6.0)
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
			l.add_child(Ui.barra((m.relacao[r] + 100.0) / 200.0, Tema.VERDE if m.relacao[r] >= 15.0 else (Tema.CARMIM if m.relacao[r] < -30.0 else Tema.OURO), 130.0, 9.0, 0.35))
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


# ---------- a mesa dos reis ----------

var _rei_a := 1
var _rei_b := 6
const TRATOS := {"guerra": ["crossed-swords", "Em guerra", "c22f28"], "alianca": ["crown", "Aliança", "d9a02c"], "comercio": ["trade", "Comércio", "3c9a5a"], "tregua": ["shaking-hands", "Trégua", "7f8fa0"], "": ["", "", ""]}


## O que há agora entre dois reinos.
static func _trato(m: Mundo, a: int, b: int) -> String:
	return "guerra" if Relacoes.em_guerra(m, a, b) else String(Relacoes.par(m, a, b).get("trat", ""))


## Os sete à volta da mesa, com o que há entre eles. Clica-se num, depois noutro.
func _mesa(c: VBoxContainer, m: Mundo) -> void:
	var l := Ui.linha(18)
	c.add_child(l)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(520, 432)
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sitio := func(r: int) -> Vector2: return Vector2(260, 214) + Vector2(196, 158) * Vector2.from_angle(-PI / 2.0 + (r - 1) * TAU / 7.0)
	q.pintor = func(ci: Control) -> void:
		# a mesa
		for k in 4:
			var e: float = [1.0, 0.965, 0.93, 0.5][k]
			var pts := PackedVector2Array()
			for i in 48:
				pts.append(Vector2(260, 218) + Vector2(158, 122) * e * Vector2.from_angle(i * TAU / 48.0))
			ci.draw_colored_polygon(pts, [Color("2a160a"), Color("7a4e28"), Color("915f32"), Color("845528")][k])
		for i2 in 9:
			var yv := 218.0 - 100.0 + i2 * 25.0
			var mx := 146.0 * sqrt(maxf(0.0, 1.0 - pow((yv - 218.0) / 113.0, 2.0)))
			ci.draw_line(Vector2(260 - mx, yv), Vector2(260 + mx, yv), Color("6e4422", 0.6), 1.0)
		for a in range(1, 8):
			for b in range(a + 1, 8):
				var t := _trato(m, a, b)
				var pa: Vector2 = sitio.call(a)
				var pb: Vector2 = sitio.call(b)
				var este: bool = (a == _rei_a and b == _rei_b) or (a == _rei_b and b == _rei_a)
				var perto: bool = a == _rei_a or b == _rei_a
				if t == "":
					if este:
						ci.draw_dashed_line(pa, pb, Color("ffe9b8", 0.8), 2.0, 6.0)
					continue
				var cor := Color(String(TRATOS[t][2]))
				var alfa := 1.0 if este or perto else 0.5
				ci.draw_line(pa, pb, Color(0.1, 0.05, 0.02, 0.6 * alfa), 7.0 if este else 5.0, true)
				ci.draw_line(pa, pb, Color(cor, alfa), 4.0 if este else 2.6, true)
				var meio := pa.lerp(pb, 0.5)
				ci.draw_circle(meio, 12.0, Color(0.12, 0.06, 0.03, alfa))
				ci.draw_circle(meio, 10.5, Color(cor, alfa))
				Ui.desenhar_icone(ci, TRATOS[t][0], Rect2(meio - Vector2(7.5, 7.5), Vector2(15, 15)), Color(1, 0.96, 0.86, alfa))
		for r in range(1, 8):
			var p: Vector2 = sitio.call(r)
			var sel := r == _rei_a or r == _rei_b
			if sel:
				ci.draw_circle(p, 37.0, Color("ffd766" if r == _rei_a else "fff0c0", 0.55))
			ci.draw_texture_rect(Brasao.textura(Brasao.REINOS[r], 26, 32, "escudo"), Rect2((p - Vector2(26, 34)).round(), Vector2(52, 64)), false)
			var nm := Lingua.t(String(Mundo.REINOS[r]["curto"]))
			var w := Tema.texto_forte.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			ci.draw_string_outline(Tema.texto_forte, p + Vector2(-w / 2.0, 44), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color("f3e2b8"))
			ci.draw_string(Tema.texto_forte, p + Vector2(-w / 2.0, 44), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("3a1c0c"))
	q.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for r in range(1, 8):
				if (sitio.call(r) as Vector2).distance_to(ev.position) < 36.0 and r != _rei_b:
					_rei_a = _rei_b
					_rei_b = r
					jogo.som.tocar("clique", 0.6)
					refazer.call_deferred())
	q.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.add_child(q)
	var v := Ui.coluna(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(v)
	var a2 := _rei_a
	var b2 := _rei_b
	var t2 := _trato(m, a2, b2)
	var op := Relacoes.opiniao(m, a2, b2)
	v.add_child(Ui.texto(Lingua.t("%s e %s") % [Lingua.t(String(Mundo.REINOS[a2]["curto"])), Lingua.t(String(Mundo.REINOS[b2]["curto"]))], 24, Tema.OSSO, Tema.pixel))
	var est := Ui.linha(10)
	v.add_child(est)
	if t2 != "":
		est.add_child(Ui.icone(TRATOS[t2][0], 20.0, Color(String(TRATOS[t2][2]))))
		est.add_child(Ui.texto(Lingua.t(String(TRATOS[t2][1])), 16, Color(String(TRATOS[t2][2])).darkened(0.25), Tema.texto_forte))
	est.add_child(Ui.barra((op + 100.0) / 200.0, Tema.VERDE if op >= 15.0 else (Tema.CARMIM if op < -25.0 else Tema.OURO), 170.0, 9.0, 0.5))
	est.add_child(Ui.texto("%+d" % roundi(op), 17, Tema.OSSO, Tema.texto_forte))
	if t2 == "guerra":
		var g: Dictionary = Relacoes.par(m, a2, b2)["guerra"]
		var pt := float(g.get("pt", 0.0)) * (1.0 if a2 < b2 else -1.0)
		v.add_child(Ui.par(Lingua.t("Está empatada.") if absf(pt) < 2.0 else Lingua.t("Quem está a ganhar: %s.") % Lingua.t(String(Mundo.REINOS[a2 if pt > 0.0 else b2]["curto"])), 15, Tema.CARMIM_TINTA, 440))
	var raz: Array = (Relacoes.par(m, a2, b2)["raz"] as Array).duplicate()
	raz.sort_custom(func(x: Array, y: Array) -> bool: return absf(x[1]) > absf(y[1]))
	if raz.is_empty():
		v.add_child(Ui.par(Lingua.t("Mal se conhecem."), 15, Tema.CINZA))
	for z: Array in raz.slice(0, 6):
		var lz := Ui.linha(8)
		v.add_child(lz)
		var nv := Ui.texto("%+d" % roundi(z[1]), 16, Tema.BOM if float(z[1]) > 0.0 else Tema.CARMIM_TINTA, Tema.texto_forte)
		nv.custom_minimum_size = Vector2(38, 0)
		lz.add_child(nv)
		lz.add_child(Ui.par(Lingua.t(String(Relacoes.PESA[z[0]][0])), 15, Tema.CLARO, 400))
	v.add_child(ui._espaco(true, 4))
	var fp := Relacoes.falta_paz(m, a2, b2)
	if t2 == "guerra":
		v.add_child(_bt(Lingua.t("Sentá-los à mesa e fazer a paz (%d)") % Relacoes.custo_paz(m, a2, b2), func() -> void: Relacoes.mediar(m, a2, b2), fp == "", fp if fp != "" else Lingua.t("Pagas o jantar e os orgulhos. Os dois ficam a gostar mais de ti."), "shaking-hands"))
	else:
		var ff := Relacoes.falta_festa(m, a2, b2)
		v.add_child(_bt(Lingua.t("Dar uma festa aos dois (%d)") % 180, func() -> void: Relacoes.festa(m, a2, b2), ff == "", ff if ff != "" else Lingua.t("Aproxima-os: +18 entre eles."), "lyre"))
		var fb := Relacoes.falta_boato(m, a2, b2)
		v.add_child(_bt(Lingua.t("Mandar a Xica pôr um boato (%d)") % 120, func() -> void: Relacoes.boato(m, a2, b2), fb == "", fb if fb != "" else Lingua.t("Afasta-os: -24 entre eles. Se correr mal, afastam-se de ti."), "drama-masks"))


# ---------- a família ----------

## Os que mandaram antes de ti.
func _antes_(c: VBoxContainer, m: Mundo) -> void:
	if m.antes.is_empty():
		return
	c.add_child(ui._cabecalho(Lingua.t("Quem veio antes")))
	for ka in m.antes.size():
		var a: Dictionary = m.antes[ka]
		var l := Ui.linha(12)
		c.add_child(l)
		l.add_child(Rosto.quadro(Vidas.rosto(a).merged({"vivo": a["como"] == "reforma"}, true), Vector2(72, 84)))
		var v := Ui.coluna(2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(a["nome"])), 19, Tema.OSSO, Tema.pixel))
		v.add_child(Ui.par(Lingua.t({"reforma": "Pousou a bandeira aos %d anos e vive em Vale Fundo.", "velhice": "Morreu a dormir, aos %d anos.", "batalha": "Caiu em batalha, aos %d anos."}[a["como"]]) % int(a["idade"]) + " " + Lingua.t("%d batalhas ganhas, %d terras.") % [int(a["vencidas"]), int(a["terras"])], 15, Tema.CLARO, 700.0))
		if a["como"] == "reforma":
			var ca := m.jogador() != null and m.jogador().em_pov >= 0 and String(m.pov[m.jogador().em_pov]["nome"]) == "Vale Fundo"
			var bc := _bt(Lingua.t("Pedir conselho"), func() -> void:
				Vidas.conselho(m, ka), ca and Vidas.pode_conselho(m, ka), Lingua.t("Vai ter com ele a Vale Fundo.") if not ca else Lingua.t("Já te disse tudo o que sabia. Volta daqui a três dias."))
			v.add_child(bc)


func _familia_(c: VBoxContainer, m: Mundo) -> void:
	_familia_gente(c, m)
	_trofeus(c, m)


func _familia_gente(c: VBoxContainer, m: Mundo) -> void:
	var fa := m.familia
	var l0 := Ui.linha(18)
	c.add_child(l0)
	l0.add_child(Ui.texto(Lingua.t("Manda: %s") % (Lingua.t(String(fa["chefe"])) if fa["chefe"] != "" else Lingua.t("tu")), 18, Tema.OSSO, Tema.pixel))
	if Vidas.tem(m):
		l0.add_child(Ui.texto(Lingua.t("%d anos") % Vidas.idade(m), 16, Tema.CLARO))
	var lf := Ui.linha(5)
	l0.add_child(lf)
	lf.add_child(Ui.texto(Lingua.t("Feridas por sarar:"), 15))
	for k in 3:
		lf.add_child(Ui.icone("arm-bandage", 22.0, Tema.CARMIM if k < int(fa["feridas"]) else Color(Tema.CINZA, 0.45)))
	c.add_child(Ui.par(Lingua.t("Se perderes batalhas com a tua guarda desfeita, ficas ferido. À terceira ferida por sarar, morres e manda quem herdar. Cada dia conta um ano de vida."), 14, Tema.CINZA))
	if Vidas.tem(m):
		var fr := Vidas.falta_reforma(m)
		var lr := Ui.linha(12)
		c.add_child(lr)
		lr.add_child(_bt(Lingua.t("Passar a bandeira"), func() -> void:
			fechar()
			m.cena = {"id": "vida_herda", "p": "ini", "como": "reforma"}, fr == "", fr, "crown"))
		lr.add_child(Ui.par(fr if fr != "" else Lingua.t("Escolhes quem fica a mandar. Quem sai vai viver para Vale Fundo."), 14, Tema.CINZA, 700.0))
		_antes_(c, m)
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
		var fl2 := HFlowContainer.new()          # se os botões não couberem, passam para a linha de baixo
		fl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fl2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l2.add_child(fl2)
		if f["mestre"] != "":
			fl2.add_child(Ui.texto(Lingua.t(String(Dinastia.MESTRES[f["mestre"]]["nome"])) + ". " + Lingua.t(String(Dinastia.MESTRES[f["mestre"]]["faz"])), 14))
		elif id >= 6:
			fl2.add_child(Ui.texto(Lingua.t("Escolhe um mestre (120):"), 14, Tema.OURO_TINTA))
			for ms: String in Dinastia.MESTRES:
				fl2.add_child(_bt(Lingua.t(String(Dinastia.MESTRES[ms]["nome"])), func() -> void: Dinastia.educar(m, k3, ms), m.jogador().ouro >= 120, Lingua.t(String(Dinastia.MESTRES[ms]["faz"])), Dinastia.MESTRES[ms]["ic"]))
		if not f.get("fora", false) and k3 != int(fa["herdeiro"]) and (f["mestre"] != "" or id < 6):
			fl2.add_child(_bt(Lingua.t("Fazer herdeiro"), func() -> void: fa["herdeiro"] = k3))
			if id >= Dinastia.ADULTO:
				for r2 in range(1, 8):
					if not m.em_guerra(0, r2) and m.relacao[r2] >= 10.0 and r2 not in m.aliados and fl2.get_child_count() < 6:
						fl2.add_child(_bt(Lingua.t("Casar em %s") % Lingua.t(String(Mundo.REINOS[r2]["curto"])), func() -> void: Dinastia.casar_filho(m, k3, r2), true, Lingua.t("Ganhas um aliado."), "ring"))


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

## Serenna em eleições.
func eleicoes(c: VBoxContainer, m: Mundo, eu: Hoste, refaz: Callable) -> void:
	var e := m.eleicao
	c.add_child(Ui.par(Lingua.t("Os cinco bairros de Serenna escolhem o doge de 12 em 12 dias. Cada bairro vale um quinto dos votos, repartidos por quem lá tem mais amigos. Os amigos compram-se."), 15))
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
		c.add_child(Ui.par(Lingua.t("A República paga-te 180 de ouro por dia e o canal não te cobra. De quatro em quatro dias podes assinar um decreto."), 15))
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
	c.add_child(Ui.par(Lingua.t("A República dos Corsários paga %d de ouro por cada navio de um reino que lhe tragas ou afundes. A carta dura 10 dias. Esse reino vai saber, mas os outros não te levam a mal.") % Politica.PRESA, 16))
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


# ---------- as rotas de comércio ----------

var _zona := -1


## O mapa das zonas e das rotas, com o que cada uma te dá e como ganhar mais.
var _contas := true


## O livro de contas: o que entrou e saiu, dia a dia, e para quanto tempo chega.
func _contas_(c: VBoxContainer, m: Mundo) -> void:
	m.gloria["viu_contas"] = true
	var eu := m.jogador()
	var certo := Contas.certo(m)
	var topo := Ui.linha(34)
	c.add_child(topo)
	var n := Contas.chega(m)
	for q: Array in [["Na arca", str(eu.ouro), Tema.OSSO], ["Soldos por dia", _sinal(-Comercio.soldos(eu, m, true)).replace("·", "0"), Tema.CARMIM_TINTA], ["Certo por dia", _sinal(certo).replace("·", "0"), Tema.BOM if certo >= 0 else Tema.CARMIM_TINTA], ["Chega para", Lingua.t("sempre") if n < 0 else Lingua.t("%d dias") % n, Tema.CARMIM_TINTA if n >= 0 and n <= 3 else Tema.OSSO]]:
		var v := Ui.coluna(0)
		topo.add_child(v)
		v.add_child(Ui.texto(Lingua.t(String(q[0])), 14, Tema.CINZA))
		v.add_child(Ui.texto(String(q[1]), 30, q[2], Tema.pixel))
	c.add_child(Ui.par(Contas.resumo(m), 16, Tema.OSSO))
	var ds := Contas.dias(m).slice(-7)
	var g := GridContainer.new()
	g.columns = ds.size() + 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 7)
	c.add_child(g)
	var cel := func(t: String, cor: Color, tam: int = 16, forte: bool = false) -> void:
		var l := Ui.texto(t, tam, cor, Tema.texto_forte if forte else null)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.custom_minimum_size = Vector2(74, 0)
		g.add_child(l)
	g.add_child(Ui.texto("", 14))
	for d: Dictionary in ds:
		cel.call(Lingua.t("hoje") if int(d["dia"]) == m.dia() else Lingua.t("dia %d") % int(d["dia"]), Tema.CINZA, 14)
	cel.call(Lingua.t("Total"), Tema.OURO_TINTA, 14, true)
	var somas := []
	somas.resize(ds.size() + 1)
	somas.fill(0)
	for k: String in Contas.C:
		var tot := 0
		for d2: Dictionary in ds:
			tot += int((d2["c"] as Dictionary).get(k, 0))
		if not ds.any(func(d3: Dictionary) -> bool: return int((d3["c"] as Dictionary).get(k, 0)) != 0):
			continue
		var ln := Ui.linha(8)
		ln.custom_minimum_size = Vector2(250, 0)
		g.add_child(ln)
		ln.add_child(Ui.icone(Contas.C[k][1], 22.0, Tema.OURO_TINTA))
		ln.add_child(Ui.texto(Lingua.t(Contas.C[k][0]), 17, Tema.OSSO))
		for q2 in ds.size() + 1:
			var x := tot if q2 == ds.size() else int((ds[q2]["c"] as Dictionary).get(k, 0))
			somas[q2] += x
			cel.call(_sinal(x), Tema.CINZA if x == 0 else (Tema.BOM if x > 0 else Tema.CARMIM_TINTA), 16, q2 == ds.size())
	g.add_child(Ui.texto(Lingua.t("No fim do dia"), 17, Tema.OSSO, Tema.texto_forte))
	for q3 in somas.size():
		cel.call(_sinal(int(somas[q3])), Tema.BOM if int(somas[q3]) >= 0 else Tema.CARMIM_TINTA, 17, true)
	c.add_child(ui._ornamento())
	c.add_child(Ui.par(Lingua.t("Uma companhia até 30 homens paga pouco mais de um terço do soldo. A partir daí cada homem novo encarece os outros, até aos 180."), 14, Tema.CINZA))


func _sinal(x: int) -> String:
	return "·" if x == 0 else ("+%d" % x if x > 0 else "−%d" % -x)


## Os troféus das bestas, pendurados na parede.
func _trofeus(c: VBoxContainer, m: Mundo) -> void:
	c.add_child(ui._cabecalho(Lingua.t("Troféus")))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	c.add_child(g)
	for b: String in Trofeus.T:
		var tem := Trofeus.tem(m, b)
		var v := Ui.coluna(2)
		v.custom_minimum_size = Vector2(232, 0)
		g.add_child(v)
		var q := Ui.soldados(b, 0, Vector2(228, 160))
		q.modulate = Color.WHITE if tem else Color(0.12, 0.08, 0.05, 0.30)
		v.add_child(q)
		v.add_child(Ui.texto(Lingua.t(String(Trofeus.T[b]["nome"])) if tem else "?", 18, Tema.CARMIM_TINTA if tem else Tema.CINZA, Tema.pixel))
		v.add_child(Ui.par(Lingua.t(String(Trofeus.T[b]["faz"])) if tem else Lingua.t("Ainda anda por aí."), 13, Tema.CLARO if tem else Tema.CINZA, 228.0))


func _comercio_(c: VBoxContainer, m: Mundo) -> void:
	var sel := Ui.linha(6)
	c.add_child(sel)
	for q0: Array in [[true, "Livro de contas"], [false, "Rotas do mundo"]]:
		var b0 := _bt(Lingua.t(String(q0[1])), func() -> void: _contas = q0[0])
		b0.toggle_mode = true
		b0.set_pressed_no_signal(_contas == q0[0])
		sel.add_child(b0)
	if _contas:
		_contas_(c, m)
		return
	var tot := 0.0
	for z in m.zonas:
		tot += float(z["ganhas"])
	c.add_child(Ui.par(Lingua.t("A riqueza corre pelas setas, de zona em zona. Quem tem feitorias, terras ou navios numa zona fica com uma parte do que lá passa. Agora ganhas %d de ouro por dia.") % roundi(tot), 16))
	if _zona < 0 or _zona >= m.zonas.size():
		var eu := m.jogador()
		var perto := INF
		for k in Geografia.ZONAS.size():
			var d := Vector2(Geografia.ZONAS[k]["x"], Geografia.ZONAS[k]["y"]).distance_to(Vector2(eu.x, eu.y))
			if d < perto:
				perto = d
				_zona = k
	var l := Ui.linha(18)
	c.add_child(l)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(620, 349)
	q.clip_contents = true
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	q.pintor = func(ci: Control) -> void: _pintar_rotas(ci, m)
	q.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var melhor := 40.0
			for k2 in Geografia.ZONAS.size():
				var dz := (Vector2(Geografia.ZONAS[k2]["x"], Geografia.ZONAS[k2]["y"]) * 620.0 / Mundo.LARG).distance_to(ev.position)
				if dz < melhor:
					melhor = dz
					_zona = k2
			refazer.call_deferred())
	Ui.emoldurar(q)
	l.add_child(q)
	var v := Ui.coluna(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	var g: Dictionary = Geografia.ZONAS[_zona]
	var zz := m.zonas[_zona]
	v.add_child(Ui.texto(Lingua.t(String(g["nome"])), 26, Tema.CARMIM_TINTA, Tema.pixel))
	var dono := int(zz["dono"])
	for par: Array in [["Passam por dia", "%d" % roundi(float(zz["vale"]))], ["Quem manda", Lingua.t(String(Mundo.REINOS[dono]["nome"])) if dono >= 0 else Lingua.t("ninguém")], ["A tua parte", "%d%%" % roundi(float(zz["tua"]) * 100.0)], ["Ganhas por dia", "%d" % roundi(float(zz["ganhas"]))], ["A tua feitoria", Lingua.t("nível %d") % int(m.feitorias.get(_zona, 0)) if m.feitorias.has(_zona) else Lingua.t("não tens")]]:
		var lp := Ui.linha(8)
		v.add_child(lp)
		var n := Ui.texto(Lingua.t(String(par[0])), 16, Tema.CINZA)
		n.custom_minimum_size = Vector2(140, 0)
		lp.add_child(n)
		lp.add_child(Ui.texto(String(par[1]), 17, Tema.OSSO, Tema.texto_forte))
	v.add_child(Ui.par(Lingua.t("Para ganhar mais: abre uma feitoria no mercado de uma cidade desta zona, conquista terras aqui, ou deixa cá navios teus."), 15, Tema.OURO_TINTA))
	v.add_child(Ui.botao(Lingua.t("Ver no mapa"), func() -> void:
		fechar()
		jogo.mapa.seguir = false
		jogo.mapa.ir_para_mini(Vector2(g["x"], g["y"]) / Vector2(Mundo.LARG, Mundo.ALT)), true, "", "position-marker"))
	(v.get_child(v.get_child_count() - 1) as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(Ui.texto(Lingua.t("Caravanas e navios"), 19, Tema.OSSO, Tema.pixel))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 120)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var vr := Ui.coluna(5)
	vr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vr)
	for ro: Dictionary in Mundo.ROTAS:
		var bem := Lingua.t(String(Comercio.NOMES[ro["bem"]])).to_lower()
		vr.add_child(Ui.par("%s · %s · %s → %s" % [Lingua.t(String(ro["nome"])), bem, Lingua.t(String(ro["por"][0])), Lingua.t(String(ro["por"][-1]))], 14, Tema.CLARO))


func _pintar_rotas(ci: Control, m: Mundo) -> void:
	var t := ci.size
	var f := t.x / Mundo.LARG
	ci.draw_texture_rect(Tema.tx("mapa_tinta"), Rect2(Vector2.ZERO, t), false)
	ci.draw_rect(Rect2(Vector2.ZERO, t), Color(0.95, 0.86, 0.66, 0.35))
	for ro: Dictionary in Mundo.ROTAS:
		var pts := jogo.mapa._linha_da_rota(ro)
		for i in range(0, pts.size() - 1):
			ci.draw_line(pts[i] * f, pts[i + 1] * f, Color("1d468c", 0.5) if ro["mar"] else Color("8a3a0c", 0.5), 1.5)
	var p := func(k: int) -> Vector2: return Vector2(Geografia.ZONAS[k]["x"], Geografia.ZONAS[k]["y"]) * f
	for k in Geografia.ZONAS.size():
		for o: int in Geografia.ZONAS[k]["liga"]:
			var u: Vector2 = (p.call(o) - p.call(k)).normalized()
			var a: Vector2 = p.call(k) + u * 15.0
			var b: Vector2 = p.call(o) - u * 17.0
			ci.draw_line(a, b, Color("f6e6bc"), 5.0)
			ci.draw_line(a, b, Color("a8242a"), 2.5)
			ci.draw_colored_polygon(PackedVector2Array([b + u * 6.0, b - u * 4.0 + u.orthogonal() * 6.0, b - u * 4.0 - u.orthogonal() * 6.0]), Color("a8242a"))
	for k2 in Geografia.ZONAS.size():
		var z := m.zonas[k2]
		var c: Vector2 = p.call(k2)
		var r := 11.0 + sqrt(float(z["vale"])) * 0.4
		var cor: Color = Mundo.REINOS[int(z["dono"])]["cor"] if int(z["dono"]) >= 0 else Color("807868")
		ci.draw_circle(c, r + 2.5, Color("24120e"))
		ci.draw_circle(c, r, cor)
		if float(z["tua"]) > 0.01:
			ci.draw_arc(c, r + 1.0, -PI / 2.0, -PI / 2.0 + TAU * float(z["tua"]), 32, Color("ffe08a"), 4.0)
		if k2 == _zona:
			ci.draw_arc(c, r + 6.0, 0, TAU, 40, Color("8e1b1b"), 3.0)
		var s := str(roundi(float(z["vale"])))
		var w := Tema.texto_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		ci.draw_string_outline(Tema.texto_forte, c + Vector2(-w / 2.0, 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color("24120e"))
		ci.draw_string(Tema.texto_forte, c + Vector2(-w / 2.0, 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff2cc"))


# ---------- a crónica ----------

var _folha := -1                         ## a página da esquerda; a primeira de todas é a capa


## O livro que se escreve sozinho: duas páginas de cada vez, uma por cada coisa que aconteceu.
func _cronica_(_c: VBoxContainer, m: Mundo) -> void:
	m.gloria["lidas"] = m.cronica.size()
	var n := m.cronica.size() + 1                 # mais a capa
	var ult := n - 1 - (n - 1) % 2
	if _folha < 0 or _folha > ult:
		_folha = ult
	for lado in 2:
		var c := janela.esquerda_pag if lado == 0 else janela.direita_pag
		var k := _folha + lado
		if k == 0:
			_capa(c, m)
		elif k < n:
			_pagina(c, m, m.cronica[k - 1], k)
		else:
			var es := Control.new()
			es.custom_minimum_size = Vector2(0, 180)
			c.add_child(es)
			var p := Ui.par(Lingua.t("O resto ainda não aconteceu."), 20, Tema.CINZA)
			p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(p)
		var enche := Control.new()
		enche.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(enche)
		var l := Ui.linha(10)
		l.alignment = BoxContainer.ALIGNMENT_BEGIN if lado == 0 else BoxContainer.ALIGNMENT_END
		c.add_child(l)
		if lado == 0 and _folha > 0:
			l.add_child(_vira(Lingua.t("Página anterior"), -2, "return-arrow"))
		elif lado == 1 and _folha < ult:
			l.add_child(_vira(Lingua.t("Página seguinte"), 2, "open-book"))
		elif lado == 1:
			l.add_child(Ui.botao(Lingua.t("Guardar o livro"), func() -> void:
				var onde := Cronica.exportar(m, Tema.tx("cronica").get_image())
				if onde == "":
					ui._avisar(Lingua.t("Não consegui guardar o livro."))
				else:
					jogo.mapa.aviso.emit(Lingua.t("O livro ficou em %s") % onde, 0)
					OS.shell_open(onde), true, Lingua.t("Faz uma página com o livro inteiro, para guardares ou mandares a alguém."), "scroll-quill"))


func _vira(txt: String, d: int, ic: String) -> Button:
	return Ui.botao(txt, func() -> void:
		_folha += d
		jogo.som.tocar("pagina", 0.7)
		refazer.call_deferred(), true, "", ic)


func _capa(c: VBoxContainer, m: Mundo) -> void:
	var lb := Ui.linha(16)
	lb.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(lb)
	var es := Quadro.new()
	es.custom_minimum_size = Vector2(80, 96)
	es.pintor = func(ci: Control) -> void: ci.draw_texture_rect(Brasao.textura(Brasao.de(m), 40, 48, "escudo"), Rect2(0, 0, 80, 96), false)
	es.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lb.add_child(es)
	var vb := Ui.coluna(4)
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lb.add_child(vb)
	vb.add_child(Ui.botao(Lingua.t("Mudar o estandarte"), func() -> void:
		fechar()
		jogo.interface.painel_mapa.brasao.abrir(), true, "", "flag-objective"))
	var ne := int(m.gloria.get("estandartes", 0))
	vb.add_child(Ui.texto(Lingua.t("%d estandartes tomados ao inimigo") % ne if ne != 1 else Lingua.t("1 estandarte tomado ao inimigo"), 15, Tema.CINZA, Tema.texto_medio))
	var t := Ui.par(Lingua.t("A crónica da companhia"), 38, Tema.CARMIM_TINTA)
	t.add_theme_font_override("font", Tema.pixel)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(t)
	var sb := Ui.par(Lingua.t("Contada pelo Gil, que exagera.") + " " + Lingua.t("Dia %d") % m.dia(), 17, Tema.CINZA)
	sb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(sb)
	c.add_child(ui._ornamento())
	c.add_child(Ui.texto(Lingua.t("Como pode acabar esta história"), 21, Tema.OSSO, Tema.pixel))
	c.add_child(Ui.par(Lingua.t("Há quatro maneiras de ganhar. Basta uma, e depois podes continuar a jogar."), 16))
	for id: String in Vitoria.M:
		var o: Dictionary = Vitoria.M[id]
		var q := Vitoria.medida(m, id)
		var l := Ui.linha(12)
		c.add_child(l)
		l.add_child(Ui.icone(o["ic"], 34.0, Tema.OURO_TINTA))
		var v := Ui.coluna(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(v)
		var lt := Ui.linha(8)
		v.add_child(lt)
		var nm := Ui.texto(Lingua.t(String(o["nome"])), 18, Tema.OSSO, Tema.texto_forte)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_child(nm)
		lt.add_child(Ui.texto("%d / %d" % [int(q[0]), int(q[1])], 17, Tema.CARMIM_TINTA, Tema.texto_forte))
		v.add_child(Ui.barra(clampf(float(q[0]) / float(q[1]), 0.0, 1.0), Tema.OURO, 400.0, 8.0))
		v.add_child(Ui.par(Lingua.t(String(o["faz"])), 14, Tema.CINZA))


func _pagina(c: VBoxContainer, m: Mundo, p: Dictionary, k: int) -> void:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(494, 160)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var i := int(Cronica.CENAS.get(p["cena"], 0))
	q.pintor = func(ci: Control) -> void:
		@warning_ignore("integer_division")
		ci.draw_texture_rect_region(Tema.tx("cronica"), Rect2((ci.size.x - 500.0) / 2.0, 2, 500, 156), Rect2(i % 2 * 500, i / 2 * 156, 500, 156))
	q.clip_contents = true
	Ui.emoldurar(q)
	c.add_child(q)
	var d := Ui.texto(Lingua.t("Dia %d") % int(p["dia"]) + " · " + Lingua.t(String(Vida.ESTACOES[int(p["est"])])), 16, Tema.CINZA, Tema.texto_forte)
	c.add_child(d)
	var t := Ui.par(Cronica.titulo(m, p), 32, Tema.CARMIM_TINTA)
	t.add_theme_font_override("font", Tema.pixel)
	c.add_child(t)
	var txt := Cronica.texto(m, p)
	if p.has("contra"):
		txt += " " + Lingua.t("Do outro lado: %s.") % Lingua.t(String(p["contra"]))
	var l := Ui.linha(10)
	c.add_child(l)
	if Ui._comeca_por_letra(txt):
		l.add_child(Ui.inicial(txt.left(1), k % 2, 0.8))
		txt = txt.substr(1)
	l.add_child(Ui.par(txt, 20, Tema.OSSO))

