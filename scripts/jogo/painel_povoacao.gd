class_name PainelPovoacao
extends Node
## A janela de uma povoação: alistar gente, comprar e vender, tratar dos navios, servir o reino e aceitar trabalhos.
## As contas estão em scripts/regras/comercio.gd.

var ui: Interface
var jogo: Jogo
var janela: Moldura
var vida := PainelVida.new()
var _corpo: VBoxContainer
var _i := -1
var _aba := "gente"
var _longe := false                      ## a governar uma terra tua sem lá estar
var _sitios: Array = []                  ## onde ficou cada distrito na planta: [Rect2, distrito]
var _escolhido := ""
var ir := Callable()                     ## marchar para um sítio (é o mapa que sabe)


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	janela = Moldura.new()
	ui.raiz.add_child(janela)
	janela.fazer(ui)
	janela.visible = false
	janela.fechou.connect(fechar)
	janela.escolheu.connect(func(a: String) -> void:
		_aba = a
		refazer()
		janela.ao_cimo())
	_corpo = janela.corpo


func abrir(i: int, longe: bool = false) -> void:
	_i = i
	_longe = longe
	_escolhido = ""
	_assunto = ""
	vida.escolhido = -1
	var m := jogo.mundo
	_aba = ("vida" if Vida.tem(m, i) and Cidades.e_tua(m, i) else "cidade") if longe else ("cerco" if _hostil(i) else "gente")
	jogo.mapa.pausa = true
	if not longe:
		m.gloria["entrou"] = true
		Trabalhos.noticias(m, i)
		Covis.ouvir(m, i)
		m.acertar_trabalho(i)
		Cartas.chegou(m, i)
		Vidas.entrou(m, i)
	refazer()
	janela.visible = true
	janela.move_to_front()
	janela.ao_cimo()


func _hostil(i: int) -> bool:
	var m := jogo.mundo
	var r := int(m.pov[i]["lado"])
	return m.pov[i]["tipo"] != "aldeia" and r != 0 and r != Mundo.PIRATAS and m.em_guerra(0, r)


func fechar() -> void:
	janela.visible = false


func _bt(txt: String, faz: Callable, pode: bool = true, dica: String = "") -> Button:
	var b := ui._botao(txt, dica)
	b.custom_minimum_size = Vector2(0, 34)
	b.disabled = not pode
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		faz.call()
		refazer.call_deferred())
	return b


func _linha() -> HBoxContainer:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 10)
	return l


func _celula(txt: String, larg: float, tam: int = 15, cor: Color = Tema.CLARO, fonte: Font = null) -> Label:
	var r := ui._rotulo(txt, tam, cor, fonte)
	r.custom_minimum_size = Vector2(larg, 0)
	return r


func refazer() -> void:
	if _i < 0 or jogo.mundo == null:
		return
	Tema.usar("cronica")
	var m := jogo.mundo
	var p := m.pov[_i]
	var eu := m.jogador()
	janela.limpar()
	var tipo: String = {"cidade": Lingua.t("cidade"), "vila": Lingua.t("cidade secundária"), "aldeia": Lingua.t("aldeia")}[p["tipo"]]
	var r := int(p["lado"])
	var minha := Cidades.e_tua(m, _i)
	var sub := "%s · %s · %s" % [tipo, Lingua.t(String(Mundo.REINOS[r]["nome"])), humor(m.relacao[r]) if r != Mundo.PIRATAS or m.relacao[r] > 0 else Lingua.t("gente perigosa")]
	if minha:
		sub += " · " + Lingua.t("é tua")
	janela.titulo({"cidade": "castle", "vila": "village", "aldeia": "huts-village"}[p["tipo"]], Lingua.t(String(p["nome"])), sub)
	for ch: Array in [["coins", str(eu.ouro), "Ouro"], ["person", str(eu.homens()), "Homens da companhia"]]:
		var c0 := Ui.chip(ch[0], Lingua.t(String(ch[2])), Tema.OURO_TINTA, 24.0)
		(c0.get_meta("l") as Label).text = ch[1]
		janela.direita.add_child(c0)
	var lista := []
	if Vida.tem(m, _i) and minha:
		lista.append(["vida", Lingua.t("Vida"), "campfire", p["vida"]["caso"] != ""])
	lista.append(["cidade", Lingua.t("Distritos"), "village"])
	if not _longe and not _hostil(_i):
		lista.push_front(["gente", Lingua.t("Alistar"), "person"])
		lista.append(["mercado", Lingua.t("Mercado"), "trade"])
		lista.append(["estabulo", Lingua.t("Estrebaria"), "horse-head"])
		if Torneio.aberto(m, _i):
			lista.push_front(["torneio", Lingua.t("Torneio"), "laurels", true])
		if p.has("cais"):
			lista.append(["porto", Lingua.t("Porto"), "sailboat"])
		if not minha:
			lista.append(["trabalhos", Lingua.t("Trabalhos"), "scroll-quill"])
	if minha:
		lista.append(["governo", Lingua.t("Governo"), "crown"])
	elif not _longe:
		if p["tipo"] != "aldeia" and r != Mundo.PIRATAS:
			lista.append(["senhor", Lingua.t("Senhor da terra"), "crown"])
		if r == 7 and p["tipo"] == "cidade":
			lista.append(["eleicoes", Lingua.t("Eleições"), "vote"])
		if r == Mundo.PIRATAS and p["tipo"] != "aldeia":
			lista.append(["corso", Lingua.t("Carta de corso"), "pirate-flag"])
		if p["tipo"] != "aldeia":
			lista.append(["cerco", Lingua.t("Cerco"), "catapult"])
	if not lista.any(func(a: Array) -> bool: return a[0] == _aba):
		_aba = String(lista[0][0])
	janela.abas(lista, _aba)
	if float(p["saque"]) > 0.0 and _aba not in ["cidade", "vida", "governo"]:
		_corpo.add_child(ui._paragrafo(Lingua.t("Foi saqueada há pouco. Não há ninguém para te atender."), 16, Tema.CARMIM_TINTA))
	else:
		call("_" + _aba, m, p, eu)
	var sair := ui._botao_ouro(Lingua.t("Fechar") if _longe else Lingua.t("Partir"))
	sair.pressed.connect(fechar)
	janela.rodape.add_child(sair)


## O torneio: a liça, quem lá anda e a lista por preencher.
func _torneio(m: Mundo, _p: Dictionary, _eu: Hoste) -> void:
	var a := Quadro.new()
	a.custom_minimum_size = Vector2(772, 300)
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.pintor = func(ci: Control) -> void:
		ci.draw_texture_rect(Mapa.tex("ui/lica"), Rect2(0, 0, 772, 300), false)
		ci.draw_rect(Rect2(1, 1, 770, 298), Color("2a1509"), false, 4.0)
		ci.draw_rect(Rect2(5, 5, 762, 290), Color("c99532"), false, 2.0)
	_corpo.add_child(a)
	var v := Ui.conversa(_corpo, 3, Lingua.t("O arauto"), Lingua.t("Oito nomes, três voltas: a pé, a cavalo, e a final. Podes ir tu, um companheiro ou um veterano. O prémio são %d de ouro e uma peça dourada. A lista fecha daqui a %d horas.") % [Torneio.premio(m), int(float(m.gloria["torneio"]["ate"]) - m.hora)], 600.0)
	var b := Ui.botao(Lingua.t("Ver a lista"), func() -> void:
		fechar()
		Torneio.entrar(m, _i))
	b.custom_minimum_size = Vector2(220, 42)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)


func _vida(m: Mundo, _p: Dictionary, _eu: Hoste) -> void:
	vida.fazer(_corpo, m, _i, refazer)


func _eleicoes(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	ui.painel_mapa.reino.eleicoes(_corpo, m, eu, refazer)


func _corso(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	ui.painel_mapa.reino.corso(_corpo, m, eu, refazer)


static func humor(v: float) -> String:
	if v >= 50.0:
		return Lingua.t("adoram-te")
	if v >= 15.0:
		return Lingua.t("gostam de ti")
	if v > -15.0:
		return Lingua.t("mal te conhecem")
	if v > -30.0:
		return Lingua.t("desconfiam de ti")
	return Lingua.t("querem a tua cabeça")


## Quem atende, com cara e conversa. Devolve a coluna das respostas.
func _fala(m: Mundo, papel: String, dito: String = "") -> VBoxContainer:
	var q := Pessoas.de(m, _i, papel)
	return Ui.conversa(_corpo, int(q["cara"]), String(q["nome"]), dito if dito != "" else Pessoas.fala(m, _i, papel), 760.0, Vector2(96, 112) if papel == "trabalhos" else Vector2(144, 168))


func _gente(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	_fala(m, "gente")
	_corpo.add_child(ui._paragrafo(Lingua.t("Há %d homens prontos a alistar-se. Tens %d homens; os soldos custam %d de ouro por dia.") % [int(p["mocos"]), eu.homens(), Comercio.soldos(eu, m)], 15))
	for tipo: String in Comercio.tropas_de(m, _i):
		var t := Tipos.de(tipo)
		var c := Comercio.custo_de(m, _i, tipo)
		var cx := Ui.caixa("", 10.0, 4.0)
		_corpo.add_child(cx)
		var l := Ui.linha(16)
		cx.add_child(l)
		l.add_child(Ui.soldados(tipo, int(p["lado"])))
		var v := Ui.coluna(1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(v)
		v.add_child(Ui.texto(Lingua.t(t.nome), 21, Tema.OSSO, Tema.pixel))
		v.add_child(Ui.par(Lingua.t(t.descricao), 15, Tema.CLARO))
		var tem := 0
		for u0: Dictionary in eu.unidades:
			tem += int(u0["homens"]) if u0["tipo"] == tipo else 0
		v.add_child(Ui.texto(Lingua.t("%d de ouro cada") % c + (" · " + Lingua.t("tens %d") % tem if tem > 0 else ""), 15, Tema.CARMIM_TINTA, Tema.texto_forte))
		for n: int in [1, 5, 20]:
			var bn := _bt("+%d" % n, func() -> void: Comercio.alistar(m, _i, tipo, n), eu.ouro >= c and int(p["mocos"]) > 0)
			bn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(bn)
	for tc: String in Colossos.ha(m, _i):
		var fc := Colossos.falta(m, _i, tc)
		var cc := Ui.caixa("", 10.0, 4.0)
		_corpo.add_child(cc)
		var lc := Ui.linha(16)
		cc.add_child(lc)
		lc.add_child(Ui.soldados(tc, int(p.get("terra", p["lado"])), Vector2(230, 164)))
		var vc := Ui.coluna(3)
		vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lc.add_child(vc)
		vc.add_child(Ui.texto(Lingua.t(Tipos.de(tc).nome), 24, Tema.CARMIM_TINTA, Tema.pixel))
		vc.add_child(Ui.par(Lingua.t(String(Colossos.FAZ[tc])), 17, Tema.CLARO))
		vc.add_child(Ui.par(Lingua.t("Conta como uma unidade. Cura-se um pouco por dia. Podes levar dois."), 14, Tema.CINZA))
		var bs := Ui.linha(8)
		vc.add_child(bs)
		bs.add_child(_bt(Lingua.t("Contratar por %d de ouro") % Colossos.CUSTO[tc], func() -> void: Colossos.levar(m, _i, tc), fc == "", fc))
		bs.add_child(_bt(Lingua.t("De onde vem?"), func() -> void: jogo.abrir_conto(tc), true, ""))
		if fc != "":
			vc.add_child(Ui.par(fc, 14, Tema.CARMIM_TINTA))
	if eu.unidades.size() >= 9:
		_corpo.add_child(ui._paragrafo(Lingua.t("Já tens nove unidades: só dá para encher as que tens."), 14, Tema.CARMIM_TINTA))
	var g := _linha()
	g.add_child(_celula(Lingua.t("Dispensar gente:"), 130, 14, Tema.CINZA))
	for k in eu.unidades.size():
		var u := eu.unidades[k]
		if u["tipo"] == "general":
			continue
		g.add_child(_bt("%s (%d)" % [Lingua.t(Tipos.de(u["tipo"]).nome), int(u["homens"])], func() -> void: eu.unidades.erase(u), true, Lingua.t("Manda esta unidade embora")))
		if g.get_child_count() > 5:
			break
	if g.get_child_count() > 1:
		_corpo.add_child(g)
	# a forja e o templo
	var fj := Cidades.nivel(m, _i, "forja")
	if fj > 0:
		_corpo.add_child(ui._cabecalho(Lingua.t("Forja, nível %d: armas melhores") % fj))
		var ga := GridContainer.new()
		ga.columns = 3
		ga.add_theme_constant_override("h_separation", 8)
		for u2 in eu.unidades:
			var ac := int(u2.get("aco", 0))
			var ca := Cidades.custo_armas(m, _i, u2)
			ga.add_child(_bt("%s %s %s" % [Lingua.t(String(u2["nome"])), "◆".repeat(ac) + "◇".repeat(3 - ac), "" if ac >= 3 else str(ca)], func() -> void: Cidades.armar(m, _i, u2), ac < mini(3, fj) and eu.ouro >= ca, Lingua.t("Cada nível: +6% de golpe e +5% de defesa.")))
		_corpo.add_child(ga)
	if Cidades.nivel(m, _i, "templo") > 0:
		var cr := 15 + eu.homens()
		_corpo.add_child(_bt(Lingua.t("Rezar no templo por %d de ouro (coragem por %d dias)") % [cr, 1 + Cidades.nivel(m, _i, "templo")], func() -> void: Cidades.rezar(m, _i), eu.ouro >= cr and not Cidades.abencoado(m, "coragem")))


func _mercado(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	_fala(m, "mercado")
	_corpo.add_child(ui._paragrafo(Lingua.t("Levas %d de %d de carga. Compra onde há de sobra, vende onde faz falta: cada reino faz coisas diferentes.") % [eu.carregado(), eu.porao()], 15))
	var lm := VBoxContainer.new()
	lm.add_theme_constant_override("separation", 5)
	_corpo.add_child(lm)
	for bem: String in Comercio.BENS:
		var c := Comercio.preco(m, _i, bem)
		var v := Comercio.preco_venda(m, _i, bem)
		var tenho := int(eu.carga.get(bem, 0))
		var rz := c / float(Comercio.BENS[bem])
		var l := _linha()
		l.add_child(_celula(Lingua.t(String(Comercio.NOMES[bem])), 140, 17, Tema.OSSO, Tema.texto_forte))
		l.add_child(_celula("%d" % c, 50, 17, Tema.BOM if rz < 0.8 else (Tema.CARMIM_TINTA if rz > 1.25 else Tema.CLARO), Tema.texto_forte))
		l.add_child(_celula(Lingua.t("barato") if rz < 0.8 else (Lingua.t("caro") if rz > 1.25 else ""), 60, 14, Tema.CINZA))
		for n: int in [1, 10]:
			l.add_child(_bt(Lingua.t("Comprar %d") % n, func() -> void: Comercio.comprar(m, _i, bem, n), eu.ouro >= c and eu.carregado() < eu.porao()))
		l.add_child(_celula(Lingua.t("tens %d") % tenho, 70))
		for n2: int in [1, 10]:
			l.add_child(_bt(Lingua.t("Vender %d") % n2, func() -> void: Comercio.vender(m, _i, bem, n2), tenho > 0, Lingua.t("A %d cada") % v))
		lm.add_child(l)
	_zona(m, eu)


## A zona de comércio desta terra: quem manda nela e o que te cabe.
func _zona(m: Mundo, eu: Hoste) -> void:
	var k := Cidades.zona_de(m, _i)
	if k < 0 or k >= m.zonas.size():
		return
	var z := m.zonas[k]
	var fe := int(m.feitorias.get(k, 0))
	_corpo.add_child(ui._cabecalho(Lingua.t("Zona de comércio: %s") % Lingua.t(String(Geografia.ZONAS[k]["nome"]))))
	var dono := Lingua.t(String(Mundo.REINOS[int(z["dono"])]["nome"])) if int(z["dono"]) >= 0 else Lingua.t("ninguém")
	var lz := _linha()
	_corpo.add_child(lz)
	var pz := ui._paragrafo(Lingua.t("Passam por aqui %d de ouro por dia. Quem manda: %s. A tua parte é %d%% e rende-te %d por dia.") % [roundi(float(z["vale"])), dono, roundi(float(z["tua"]) * 100.0), roundi(float(z["ganhas"]))], 14)
	pz.custom_minimum_size = Vector2(610, 0)
	lz.add_child(pz)
	if fe < 3:
		var c := int(Cidades.FEITORIA[fe])
		lz.add_child(_bt(Lingua.t("Abrir feitoria (nível %d) por %d") % [fe + 1, c], func() -> void: Cidades.abrir_feitoria(m, k), eu.ouro >= c, Lingua.t("Uma feitoria puxa para ti parte do que passa na zona. Navios teus parados na zona também contam.")))


## A planta da cidade, com os distritos à vista, e o que se pode construir.
func _cidade(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	_protetor(m)
	var minha := Cidades.e_tua(m, _i)
	var pl := Planta.de(_i)
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(1020, 366)
	q.clip_contents = true
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	q.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	q.pintor = func(ci: Control) -> void: _pintar_planta(ci, m, p, pl)
	q.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for s: Array in _sitios:
				if (s[0] as Rect2).grow(6.0).has_point(ev.position):
					_escolhido = s[1]
					refazer.call_deferred())
	Ui.emoldurar(q)
	_corpo.add_child(q)
	var lt: Dictionary = pl["lotes"]
	if _escolhido == "" or not lt.has(_escolhido):
		_escolhido = String(Cidades.MESTRE.get(int(p["terra"]), "mercado"))
		if not lt.has(_escolhido):
			_escolhido = String(lt.keys()[0]) if not lt.is_empty() else ""
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 6)
	for k: String in Planta.DIST:
		if not lt.has(k):
			continue
		var n := Cidades.nivel(m, _i, k)
		var b := ui._botao("%s %s" % [Lingua.t(String(Cidades.D[k]["nome"])), "●".repeat(n) + "○".repeat(3 - n)], Lingua.t(String(Cidades.D[k]["faz"])), true)
		b.add_theme_font_size_override("font_size", 16)
		b.set_pressed_no_signal(k == _escolhido)
		b.pressed.connect(func() -> void:
			_escolhido = k
			refazer.call_deferred())
		g.add_child(b)
	var fl := HFlowContainer.new()
	for c in g.get_children():
		g.remove_child(c)
		fl.add_child(c)
	g.free()
	_corpo.add_child(fl)
	if _escolhido != "":
		var n2 := Cidades.nivel(m, _i, _escolhido)
		var l := _linha()
		var tx := Lingua.t(String(Cidades.D[_escolhido]["faz"]))
		if String(Cidades.MESTRE.get(int(p["terra"]), "")) == _escolhido:
			tx += " " + Lingua.t("Este povo é mestre nisto: sai mais barato.")
		var pa := ui._paragrafo("%s, %s. %s" % [Lingua.t(String(Cidades.D[_escolhido]["nome"])), Lingua.t("nível %d") % n2 if n2 > 0 else Lingua.t("por construir"), tx], 15)
		pa.custom_minimum_size = Vector2(620, 0)
		l.add_child(pa)
		var ob: Dictionary = p["obra"]
		if not ob.is_empty():
			l.add_child(_celula(Lingua.t("Em obras: %s, faltam %d dias.") % [Lingua.t(String(Cidades.D[ob["q"]]["nome"])), ceili(float(ob["dias"]))], 260, 14, Tema.AZUL_TINTA))
		elif minha and n2 < 3:
			var c2 := Cidades.custo_obra(m, _i, _escolhido)
			var esc := _escolhido
			l.add_child(_bt((Lingua.t("Construir por %d (%d dias)") if n2 == 0 else Lingua.t("Melhorar por %d (%d dias)")) % [c2, int((Cidades.D[_escolhido]["dias"] as Array)[n2])], func() -> void: Cidades.comecar_obra(m, _i, esc), eu.ouro >= c2))
		_corpo.add_child(l)
	_corpo.add_child(ui._paragrafo(Lingua.t("Dimensão da cidade: %d. Guarnição: %d homens. Renda: %d de ouro por dia.") % [roundi(float(p["tam"])), int(p["guarda"]), Cidades.renda(m, _i)], 14, Tema.CINZA))


## O mato à volta da cidade: atrás dela primeiro, à frente depois.
func _arvoredo(ci: Control, pl: Dictionary, rc: Rect2, f: float, rg: int, frente: bool) -> void:
	var meio := ci.size / f / 2.0
	var c := rc.get_center()
	var copa: int = Mapa.copa_de(rg, jogo.mundo.pov[_i]["x"])
	var atlas := Figuras.atlas as Texture2D if copa == 0 else Mapa.tex("copas_%d" % copa)
	for gy in range(int((c.y - meio.y) / 26.0), int((c.y + meio.y) / 26.0) + 3):
		for gx in range(int((c.x - meio.x) / 40.0) - 1, int((c.x + meio.x) / 40.0) + 2):
			var a := Vector2(gx * 40.0 + 34.0 * Mapa._acaso(gx, gy, 21), gy * 26.0 + 20.0 * Mapa._acaso(gx, gy, 22))
			if (a.y > 0.0) != frente:
				continue
			# quanto mais longe das casas, mais cerrado
			var longe := ((a - c) / (rc.size * Vector2(0.5, 0.5))).length()
			if longe < 1.12 or Mapa._acaso(gx, gy, 23) > (longe - 1.0) * 1.1:
				continue
			var n := int(Mapa._acaso(gx, gy, 6) * 2.99)
			if copa > 0:
				ci.draw_texture_rect_region(atlas, Rect2((a - Mapa.pe("copas_%d" % copa)).round(), Vector2(42, 62)), Rect2(n * 42, 0, 42, 62))
			else:
				var pc: Dictionary = Figuras.pecas["pinheiro_%d" % n if Mapa._acaso(gx, gy, 7) < 0.3 else "arvore_%d" % int(Mapa._acaso(gx, gy, 6) * 5.99)]
				var rp: Rect2 = pc["r"]
				ci.draw_texture_rect_region(atlas, Rect2((a - pc["pe"]).round(), rp.size), rp)


func _pintar_planta(ci: Control, m: Mundo, p: Dictionary, pl: Dictionary) -> void:
	var rc := Rect2(Vector2.ZERO, Vector2(60, 60))
	for v: Vector2 in pl["chao"]:
		rc = rc.expand(Vector2(v.x, v.y * 0.5))
	for k0: String in pl["lotes"]:
		var v0: Vector2 = pl["lotes"][k0]
		rc = rc.expand(Vector2(v0.x - 50, v0.y * 0.5 - 40)).expand(Vector2(v0.x + 50, v0.y * 0.5 + 16))
	var mo: Dictionary = Modelos.M[p["modelo"]]
	rc = rc.expand(Vector2(0, -(mo["pe"] as Vector2).y * 0.9)).grow(14.0).grow_side(SIDE_BOTTOM, 26.0)
	var f := minf(1.0, minf(ci.size.x / rc.size.x, ci.size.y / rc.size.y))
	var o := ci.size / 2.0 - rc.get_center() * f
	var fundo: Color = [Color("5f8a4a"), Color("c3d3e2"), Color("4b4346"), Color("d8ae6e"), Color("5f9850"), Color("9a934f"), Color("5aa55a"), Color("a3964f")][TerrenoMundo.regiao(p["x"], p["y"])]
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), fundo)
	for k1 in 90:
		var h := Vector2(Mapa._acaso(k1, 1, 5), Mapa._acaso(k1, 2, 5)) * ci.size
		ci.draw_circle(h, 10.0 + 34.0 * Mapa._acaso(k1, 3, 5), Color(fundo.lightened(0.10) if k1 % 2 == 0 else fundo.darkened(0.10), 0.16))
	ci.draw_set_transform(o, 0.0, Vector2(f, f))
	_arvoredo(ci, pl, rc, f, TerrenoMundo.regiao(p["x"], p["y"]), false)
	jogo.mapa._pintar_chao_cidade(ci, _i, p, pl, Vector2.ZERO)
	var pecas := Planta.pecas_de(_i, p)
	var posto := false
	for q: Array in pecas:
		if not posto and float(q[0]) > 0.0:
			posto = true
			ci.draw_texture(Mapa.tex(p["modelo"]), -(mo["pe"] as Vector2))
		Mapa._peca_cidade(ci, int(q[1]), Vector2(float(q[2]), float(q[3] if q.size() > 3 else q[0]) * 0.5))
	if not posto:
		ci.draw_texture(Mapa.tex(p["modelo"]), -(mo["pe"] as Vector2))
	_arvoredo(ci, pl, rc, f, TerrenoMundo.regiao(p["x"], p["y"]), true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_sitios.clear()
	for k: String in pl["lotes"]:
		var v2: Vector2 = pl["lotes"][k]
		var a := o + Vector2(v2.x, v2.y * 0.5 + 10.0) * f
		var n := Cidades.nivel(m, _i, k)
		var txt := Lingua.t(String(Cidades.D[k]["nome"]))
		var w := Tema.texto_forte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var cx := Rect2(a + Vector2(-w / 2.0 - 7, 0), Vector2(w + 14, 27))
		for _v in 4:
			for s0: Array in _sitios:
				if (s0[0] as Rect2).intersects(cx):
					cx.position.y = (s0[0] as Rect2).position.y - 29.0 if a.y < (s0[0] as Rect2).position.y + 4.0 else (s0[0] as Rect2).end.y + 2.0
		cx.position = cx.position.clamp(Vector2(2, 2), ci.size - cx.size - Vector2(2, 2))
		_sitios.append([cx, k])
		var sel := k == _escolhido
		if n == 0:
			ci.draw_arc(o + Vector2(v2.x, v2.y * 0.5) * f, 26.0 * f, 0, TAU, 28, Color(1, 0.95, 0.8, 0.9), 2.0)
		ci.draw_rect(cx, Color("efd9a8"))
		ci.draw_rect(cx, Color("a8242a") if sel else Color("7a5230"), false, 2.0 if sel else 1.0)
		ci.draw_string(Tema.texto_forte, cx.position + Vector2(7, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.OSSO if n > 0 else Tema.CINZA)
		for d in 3:
			ci.draw_circle(cx.position + Vector2(cx.size.x / 2.0 + (d - 1) * 9.0, 20.5), 2.8, Color("a8242a") if d < n else Color("c9ab78"))


## O que decides numa terra tua.
func _governo(m: Mundo, p: Dictionary, _eu: Hoste) -> void:
	_corpo.add_child(ui._paragrafo(Lingua.t("Rende %d de ouro por dia. Tem %d homens de guarnição e cresce devagar enquanto houver paz.") % [Cidades.renda(m, _i), int(p["guarda"])], 16))
	if float(p["cerco"]) > 0.0:
		_corpo.add_child(ui._paragrafo(Lingua.t("Está cercada há %d horas! Aguenta ao todo %d. Se chegares a tempo e venceres quem a cerca, salva-se.") % [int(float(p["cerco"]) / Mundo.VIDA), int(Cidades.aguenta(m, _i) / Mundo.VIDA)], 16, Tema.CARMIM_TINTA))
		var quem := Cidades.cercador(m, _i)
		if quem != null and p["tipo"] != "aldeia":
			_corpo.add_child(ui._paragrafo(Lingua.t("Lá fora estão cerca de %d homens. Podes esperar por ajuda ou obrigá-los a atacar já, contigo a comandar a muralha.") % (roundi(quem.homens() / 10.0) * 10), 15))
			_corpo.add_child(_bt(Lingua.t("Comandar a defesa"), func() -> void:
				Cidades.defender(m, _i, quem)
				fechar(), m.encontro.is_empty(), Lingua.t("Se a companhia estiver dentro da cidade, luta também.")))
		for q: String in Cidades.LEIS:
			var l := _linha()
			var tx := ui._paragrafo(Lingua.t(String(Cidades.LEIS[q]["faz"])), 15)
			tx.custom_minimum_size = Vector2(620, 0)
			l.add_child(_bt(Lingua.t(String(Cidades.LEIS[q]["nome"])), func() -> void: Cidades.lei(m, _i, q), q not in (p["leis"] as Array)))
			l.add_child(tx)
			_corpo.add_child(l)
	else:
		_corpo.add_child(ui._paragrafo(Lingua.t("Se a cercarem, voltas aqui para decidir: cortar rações, armar o povo ou queimar os arrabaldes."), 15, Tema.CINZA))
	if p["tipo"] != "aldeia":
		_corpo.add_child(ui._cabecalho(Lingua.t("Quem governa")))
		var fl := HFlowContainer.new()
		_corpo.add_child(fl)
		var gv := Herois.governador(m, _i)
		for id: String in m.herois:
			var bh := _bt(Lingua.t(String(Herois.H[id]["nome"])), func() -> void: Herois.mandar(m, id, -1 if id == gv else _i), true, Lingua.t(String(Herois.H[id]["titulo"])) + "\n" + Lingua.t(String(Herois.H[id]["hab"][0][1])))
			bh.toggle_mode = true
			bh.set_pressed_no_signal(id == gv)
			fl.add_child(bh)
	if p["tipo"] == "cidade" and Maravilhas.M.has(int(p["terra"])):
		var w: Dictionary = Maravilhas.M[int(p["terra"])]
		_corpo.add_child(ui._cabecalho(Lingua.t("A maravilha")))
		var lw := _linha()
		_corpo.add_child(lw)
		var qw := Quadro.new()
		qw.custom_minimum_size = Vector2(230, 200)
		qw.clip_contents = true
		Ui.emoldurar(qw)
		qw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		qw.pintor = func(ci: Control) -> void:
			ci.draw_rect(Rect2(0, 0, 230, 200), Color("3d5a45"))
			ci.draw_rect(Rect2(0, 0, 230, 80), Color("7f9cb4"))
			var rr: Array = PecasCidade.ESTRUTURAS[PecasCidade.MARAVILHAS + int(p["terra"]) - 1]
			PainelVida.peca(ci, PecasCidade.MARAVILHAS + int(p["terra"]) - 1, Vector2(115, 165), minf(1.0, 160.0 / float(rr[3])), Color.WHITE if p["marav"] else Color(0.25, 0.27, 0.32))
			ci.draw_rect(Rect2(0, 0, 230, 200), Color("8a6c3c"), false, 2.0)
		lw.add_child(qw)
		var vw := Ui.coluna(6)
		vw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lw.add_child(vw)
		vw.add_child(Ui.texto(Lingua.t(String(w["nome"])), 20, Tema.OSSO, Tema.pixel))
		vw.add_child(Ui.par(Lingua.t(String(w["faz"])), 16))
		if p["marav"]:
			vw.add_child(Ui.texto(Lingua.t("Está de pé e vê-se de longe."), 15, Tema.OURO_TINTA))
		elif float(p["obra_m"]) > 0.0:
			vw.add_child(Ui.texto(Lingua.t("Em obras: faltam %d dias.") % ceili(float(p["obra_m"])), 15, Tema.AZUL_TINTA))
		else:
			vw.add_child(_bt(Lingua.t("Erguer por %d de ouro e %d de lenha (%d dias)") % [Maravilhas.CUSTO, Maravilhas.LENHA, int(Maravilhas.DIAS)], func() -> void: Maravilhas.comecar(m, _i), Maravilhas.pode(m, _i) and _eu.ouro >= Maravilhas.CUSTO and float(p["vida"].get("lenha", 0.0)) >= Maravilhas.LENHA, Lingua.t("Falta aprender: %s.") % Lingua.t(String(Saber.NOS["arquitetos"]["nome"])) if "arquitetos" not in m.sabidos else ""))
	if not m.aliados.is_empty():
		var ns: Array[String] = []
		for a in m.aliados:
			ns.append(Lingua.t(String(Mundo.REINOS[a]["nome"])))
		_corpo.add_child(ui._paragrafo(Lingua.t("Aliados: %s.") % ", ".join(ns), 15))


## Cercar: máquinas, fome e assalto.
func _cerco(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	_protetor(m)
	var r := int(p["lado"])
	if m.cerco.is_empty() or int(m.cerco["pov"]) != _i:
		_corpo.add_child(ui._paragrafo(Lingua.t("Lá dentro há cerca de %d homens. Tens %d. Cercar corta-lhes a comida; com escadas, aríete ou brechas, podes assaltar.") % [roundi(float(p["guarda"]) / 10.0) * 10, eu.homens()], 16))
		if not m.em_guerra(0, r):
			_corpo.add_child(ui._paragrafo(Lingua.t("Não estás em guerra com esta gente. Se montares cerco, passas a estar, e as ordens deles vêm atrás de ti."), 15, Tema.CARMIM_TINTA))
		_corpo.add_child(_bt(Lingua.t("Montar cerco"), func() -> void: Cidades.comecar_cerco(m, _i), eu.homens() >= 30 and not eu.no_mar, Lingua.t("Precisas de pelo menos 30 homens.")))
		return
	var c := m.cerco
	var mx := 100.0 if p["tipo"] == "cidade" else 70.0
	for b: Array in [["Muralha", float(c["muralha"]) / mx, Lingua.t("Brechas: %d") % Cidades.brechas(m)], ["Comida lá dentro", float(c["comida"]) / 13.0, Lingua.t("%d dias") % ceili(float(c["comida"]) / Mundo.VIDA)], ["Guarnição", float(p["guarda"]) / Cidades.guarda_max(p), Lingua.t("cerca de %d homens") % (roundi(float(p["guarda"]) / 10.0) * 10)]]:
		var l := _linha()
		l.add_child(_celula(Lingua.t(String(b[0])), 160, 16, Tema.OSSO, Tema.texto_forte))
		var ba := Quadro.new()
		ba.custom_minimum_size = Vector2(420, 18)
		var fr := clampf(float(b[1]), 0.0, 1.0)
		ba.pintor = func(ci: Control) -> void:
			Ui.pintar_barra(ci, Rect2(1, 3, 418, 11), fr, Tema.CARMIM if fr < 0.35 else Tema.OURO)
		l.add_child(ba)
		l.add_child(_celula(String(b[2]), 200, 15))
		_corpo.add_child(l)
	_corpo.add_child(ui._paragrafo(Lingua.t("Cercas há %d horas. Tens %d homens. A comida da companhia custa %d de ouro por dia, e o frio e a doença levam gente.") % [int(float(c["horas"]) / Mundo.VIDA), eu.homens(), roundi(eu.homens() * 0.96)], 15))
	for q: String in Cidades.MAQUINAS:
		var t: Dictionary = Cidades.MAQUINAS[q]
		var l2 := _linha()
		l2.add_child(_celula("%s (%d)" % [Lingua.t(String(t["nome"])), int(c[q])], 130, 16, Tema.OSSO, Tema.texto_forte))
		l2.add_child(_celula(Lingua.t(String(t["faz"])), 400, 15))
		if c["obra"] == q:
			l2.add_child(_celula(Lingua.t("a construir: faltam %d horas") % ceili(float(c["falta"]) / Mundo.VIDA), 240, 15, Tema.AZUL_TINTA))
		else:
			l2.add_child(_bt(Lingua.t("Construir por %d (%d horas)") % [int(t["ouro"]), ceili(float(t["horas"]) / Mundo.VIDA)], func() -> void: Cidades.fazer_maquina(m, q), c["obra"] == "" and int(c[q]) < int(t["max"]) and eu.ouro >= int(t["ouro"]) and (not t.has("pede") or t["pede"] in m.sabidos), Lingua.t("Falta aprender: %s.") % Lingua.t(String(Saber.NOS[t["pede"]]["nome"])) if t.has("pede") and t["pede"] not in m.sabidos else ""))
		_corpo.add_child(l2)
	var l3 := _linha()
	for hh: int in [6, 24]:
		l3.add_child(_bt(Lingua.t("Esperar %d horas") % hh, func() -> void: _esperar(m, float(hh))))
	l3.add_child(_bt(Lingua.t("Assaltar!"), func() -> void:
		Cidades.assaltar(m)
		fechar(), Cidades.pode_assaltar(m), Lingua.t("Precisas de escadas, de um aríete, de uma brecha ou de uma porta comprada.")))
	l3.add_child(_bt(Lingua.t("Levantar o cerco"), func() -> void: Cidades.levantar_cerco(m)))
	_corpo.add_child(l3)


## Deixa passar horas de cerco, até acontecer alguma coisa.
func _esperar(m: Mundo, horas: float) -> void:
	var t := 0.0
	while t < horas and m.encontro.is_empty() and not m.cerco.is_empty():
		m.passo(0.25)
		t += 0.25
	if not m.encontro.is_empty() or int(m.pov[_i]["lado"]) == 0:
		fechar()


## A conversa com o capitão do porto: viagens, navios à venda, arranjos.
var _assunto := ""


func _porto(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	match _assunto:
		"fora", "perto":
			_viagens(m, eu, _assunto == "fora")
		"comprar":
			_navios_a_venda(m, eu)
		"meus":
			_os_meus_navios(m, eu)
		_:
			var v := _fala(m, "porto")
			var aqui := m.massa_da_pov(_i)
			var todos := Comercio.destinos(m, _i)
			var fora := todos.filter(func(j: int) -> bool: return m.massa_da_pov(j) != aqui)
			var perto := todos.filter(func(j: int) -> bool: return m.massa_da_pov(j) == aqui)
			v.add_child(_diz("Leva-me para o outro lado do mar.", "fora", not fora.is_empty()))
			v.add_child(_diz("Leva-me a outro porto desta terra.", "perto", not perto.is_empty()))
			v.add_child(_diz("Quero comprar um navio.", "comprar"))
			if not eu.navios.is_empty():
				v.add_child(_diz("Trata dos meus navios.", "meus"))


func _diz(txt: String, assunto: String, pode: bool = true) -> Button:
	return Ui.resposta(Lingua.t(txt), func() -> void:
		_assunto = assunto
		refazer.call_deferred(), pode)


func _voltar() -> void:
	_corpo.add_child(_diz("Falemos de outra coisa.", ""))


## O capitão estende o mapa: escolhe-se o porto no mapa ou na lista.
func _viagens(m: Mundo, eu: Hoste, fora: bool) -> void:
	var aqui := m.massa_da_pov(_i)
	var ps := Comercio.destinos(m, _i).filter(func(j: int) -> bool: return (m.massa_da_pov(j) != aqui) == fora)
	ps.sort_custom(func(a: int, b: int) -> bool: return Comercio.preco_passagem(m, _i, a) < Comercio.preco_passagem(m, _i, b))
	var parte := func(j: int) -> void:
		if eu.ouro >= Comercio.preco_passagem(m, _i, j) and Comercio.embarcar(m, _i, j):
			fechar()
			jogo.mapa.seguir = true
			jogo.mapa.por_a_andar()
	_fala(m, "porto", Lingua.t("Do outro lado há gente que fala esquisito e cozinha bem. Vou a estes portos. Aponta com o dedo.") if fora else Lingua.t("Por esta costa vou de olhos fechados. Já fui, uma vez. Aponta para onde queres."))
	if not m.passagem.is_empty():
		_corpo.add_child(ui._paragrafo(Lingua.t("Já tens uma viagem paga."), 16, Tema.CARMIM_TINTA))
	var l := Ui.linha(16)
	_corpo.add_child(l)
	var realce := [-1]
	var mp := Ui.mapinha(m, m.porta(_i), Vector2.INF, Vector2(520, 380), PackedVector2Array(), ps, parte, realce)
	l.add_child(mp)
	var v := Ui.coluna(4)
	l.add_child(v)
	for j: int in ps.slice(0, 11):
		var c := Comercio.preco_passagem(m, _i, j)
		var d := maxf(1.0, Pessoas.dias_de_mar(m, _i, j))
		var b := Ui.resposta(Lingua.t(String(m.pov[j]["nome"])), func() -> void: parte.call(j), eu.ouro >= c and m.passagem.is_empty(), Lingua.t(String(Mundo.REINOS[int(m.pov[j]["lado"])]["nome"])), (Lingua.t("1 dia") if d < 1.5 else Lingua.t("%d dias") % roundi(d)) + "  ·  %d" % c, 440.0)
		b.mouse_entered.connect(func() -> void:
			realce[0] = j
			mp.queue_redraw())
		v.add_child(b)
	_voltar()


func _os_meus_navios(m: Mundo, eu: Hoste) -> void:
	_fala(m, "porto", Lingua.t("Os navios vão contigo: esperam ao largo e embarcam-te em qualquer praia, desde que haja lugar para todos. Tens %d homens e %d lugares.") % [eu.homens(), eu.lugares()])
	for n in eu.navios:
		var t: Dictionary = Navios.TABELA[n["tipo"]]
		var l := _linha()
		l.add_child(_celula("%s «%s»" % [Lingua.t(String(t["nome"])), Lingua.t(String(n["nome"]))], 280, 16, Tema.OSSO, Tema.texto_forte))
		l.add_child(_celula(Lingua.t("casco %d de %d") % [int(n["casco"]), int(t["casco"])], 140))
		l.add_child(_bt(Lingua.t("Vender por %d") % int(int(t["ouro"]) * 0.5), func() -> void:
			eu.ouro += int(int(t["ouro"]) * 0.5)
			eu.navios.erase(n), not n.get("alugado", false)))
		_corpo.add_child(l)
	var cc := Comercio.conserto(eu, m)
	if cc > 0:
		_corpo.add_child(_bt(Lingua.t("Consertar tudo por %d") % cc, func() -> void: Comercio.consertar(m), eu.ouro >= cc))
	_voltar()


func _navios_a_venda(m: Mundo, eu: Hoste) -> void:
	_fala(m, "porto", Lingua.t("Navio próprio? Boa escolha: nunca mais tens dinheiro, mas tens para onde ir. Com lugar para todos, embarcas em qualquer praia."))
	for tipo: String in Comercio.navios_de(m, _i):
		var t2: Dictionary = Navios.TABELA[tipo]
		var l2 := _linha()
		var ic := Quadro.new()
		ic.custom_minimum_size = Vector2(84, 58)
		ic.pintor = func(ci: Control) -> void: ci.draw_texture_rect_region(Mapa.tex("navio_" + tipo), Rect2(0, 0, 84, 58), Rect2(112 + 14, 30, 84, 58))
		l2.add_child(ic)
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(470, 0)
		v.add_child(ui._rotulo(Lingua.t(String(t2["nome"])), 18, Tema.OSSO, Tema.texto_forte))
		v.add_child(ui._paragrafo(Lingua.t("%d homens · %d de carga · casco %d") % [t2["homens"], t2["carga"], t2["casco"]] + " · " + Lingua.t(String(t2["descricao"])), 13, Tema.CINZA))
		l2.add_child(v)
		l2.add_child(_bt(Lingua.t("Comprar por %d") % Comercio.preco_navio(m, _i, tipo), func() -> void: Comercio.comprar_navio(m, _i, tipo), eu.ouro >= Comercio.preco_navio(m, _i, tipo) and eu.navios.size() < 6))
		_corpo.add_child(l2)
	_voltar()


## Cavalos, mulas e bombardas: o que se leva atrás decide quanto se anda.
func _estabulo(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	_fala(m, "estabulo")
	for k: String in Comercio.COMBOIO:
		var t: Dictionary = Comercio.COMBOIO[k]
		var tem := int(eu.comboio.get(k, 0))
		var c := Comercio.preco_comboio(m, _i, k)
		var cx := Ui.caixa("", 12.0, 6.0)
		_corpo.add_child(cx)
		var l := Ui.linha(14)
		cx.add_child(l)
		l.add_child(Ui.icone(String(t["ic"]), 44.0, Tema.CARMIM_TINTA))
		var v := Ui.coluna(1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(v)
		v.add_child(Ui.texto("%s · %s" % [Lingua.t(String(t["nome"])), Lingua.t("tens %d") % tem], 20, Tema.OSSO, Tema.pixel))
		v.add_child(Ui.par(Lingua.t(String(t["faz"])), 15, Tema.CLARO))
		for n: int in ([1, 5, 20] if k != "bombardas" else [1]):
			l.add_child(_bt("+%d · %d" % [n, c * n], func() -> void: Comercio.comprar_comboio(m, _i, k, n), eu.ouro >= c * n and tem + n <= int(t["max"])))
		l.add_child(_bt(Lingua.t("Vender 1"), func() -> void: Comercio.vender_comboio(m, _i, k), tem > 0))
	_corpo.add_child(ui._cabecalho(Lingua.t("A tua passada")))
	_corpo.add_child(passada(eu))


## A velocidade da companhia e de que é feita.
static func passada(eu: Hoste) -> Control:
	var l := HFlowContainer.new()
	l.add_theme_constant_override("h_separation", 14)
	var v := eu.velocidade()
	l.add_child(Ui.texto(Lingua.t("Velocidade: %d") % roundi(v), 18, Tema.CARMIM_TINTA, Tema.texto_forte))
	for p: Array in eu.passada():
		var x := roundi(float(p[1]) * 100.0)
		l.add_child(Ui.texto("%s %s%d%%" % [Lingua.t(String(p[0])), "+" if x > 0 else "−", absi(x)], 15, Tema.BOM if x > 0 else Tema.MAU, Tema.texto_medio))
	return l


func _trabalhos(m: Mundo, p: Dictionary, _eu: Hoste) -> void:
	_fala(m, "trabalhos")
	if not m.trabalho.is_empty():
		_em_maos(m)
	var bi: Array = Trabalhos.BISCATES[p["tipo"]]
	var cb := Ui.caixa("", 10.0, 6.0)
	_corpo.add_child(cb)
	var lb := Ui.linha(14)
	cb.add_child(lb)
	lb.add_child(Ui.icone("sprout", 38.0, Tema.OURO_TINTA))
	var vb := Ui.coluna(1)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb.add_child(vb)
	vb.add_child(Ui.texto(Lingua.t("Biscate: %s") % Lingua.t(bi[0]), 19, Tema.CARMIM_TINTA, Tema.pixel))
	vb.add_child(Ui.par(Lingua.t(bi[1]), 14, Tema.CLARO))
	var pode := Trabalhos.pode_biscate(m, _i)
	lb.add_child(_bt(Lingua.t("Trabalhar 5 horas (+%d)") % Trabalhos.biscate(m, _i), func() -> void: Trabalhos.fazer_biscate(m, _i), pode, Lingua.t("Uma vez por dia em cada terra. Paga por cabeça, até 60 homens.") if pode else Lingua.t("Por hoje já não há mais nada para carregar.")))
	if not m.trabalho.is_empty():
		return
	var ts := Comercio.trabalhos(m, _i)
	if ts.is_empty():
		_corpo.add_child(ui._paragrafo(Lingua.t("Já não há mais papéis na parede. Põem outros de três em três dias."), 16))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 20)
	_corpo.add_child(g)
	for t in ts:
		_anuncio(g, m, t)


## O trabalho que tens em mãos: para onde ir, como, e um botão para marchar já.
func _em_maos(m: Mundo) -> void:
	var w := m.trabalho
	var eu := m.jogador()
	var aqui := Vector2(eu.x, eu.y)
	var alvo := Trabalhos.onde(m, w)
	var cx := PanelContainer.new()
	cx.add_theme_stylebox_override("panel", Tema.papel(12.0, 10.0, true))
	_corpo.add_child(cx)
	var l := Ui.linha(18)
	cx.add_child(l)
	if alvo != Vector2.INF:
		var cam := m.caminho(aqui, alvo, Mundo._terra_g) if TerrenoMundo.massa(aqui.x, aqui.y) == TerrenoMundo.massa(alvo.x, alvo.y) else PackedVector2Array()
		l.add_child(Ui.mapinha(m, aqui, alvo, Vector2(380, 214), cam))
	var v := Ui.coluna(7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(v)
	v.add_child(Ui.texto(Lingua.t(String(Trabalhos.NOMES[w["tipo"]])), 26, Tema.CARMIM_TINTA, Tema.pixel))
	v.add_child(Ui.par(Trabalhos.descrever(m, w), 16, Tema.OSSO))
	v.add_child(Ui.par(Trabalhos.como(m, w, aqui), 15, Tema.CLARO))
	if alvo != Vector2.INF:
		v.add_child(Ui.texto(Lingua.t("Fica %s") % Objetivos.longe(m, alvo), 17, Tema.OURO_TINTA, Tema.texto_forte))
	var lb := Ui.linha(12)
	v.add_child(lb)
	if alvo != Vector2.INF and ir.is_valid():
		var bi := ui._botao_ouro(Lingua.t("Marchar para lá"))
		bi.pressed.connect(func() -> void:
			fechar()
			ir.call(alvo))
		lb.add_child(bi)
	lb.add_child(_bt(Lingua.t("Desistir do trabalho"), func() -> void:
		m.mudar_relacao(int(m.pov[int(m.trabalho["de"])]["lado"]), -4.0)
		m.trabalho = {}))


## Quem guarda esta cidade, se houver quem.
func _protetor(m: Mundo) -> void:
	var t := Protetores.dizer(m, _i)
	if t == "":
		return
	var cx := Ui.caixa("", 10.0, 4.0)
	_corpo.add_child(cx)
	var l := Ui.linha(14)
	cx.add_child(l)
	var e := Protetores.estado(m, _i)
	var b: String = Protetores.de(m, _i)["b"]
	if e["fim"] != "morto":
		l.add_child(Ui.soldados(b, int(m.pov[_i].get("terra", 0)), Vector2(210, 152)))
	var v := Ui.coluna(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(v)
	v.add_child(Ui.par(t, 17, Tema.OSSO))
	if e["fim"] != "morto":
		v.add_child(Ui.barra(float(e["vida"]) / Protetores.cheio(b), Tema.CARMIM, 320.0, 10.0))
		v.add_child(Ui.par(Lingua.t("Luta ao lado da guarnição. As feridas ficam de um assalto para o outro.") if e["fim"] == "" else Lingua.t("Guarda a cidade para ti."), 14, Tema.CINZA))


## Um trabalho é um papel pregado à porta da taberna: o desenho, o que é, quanto pagam e o lacre para aceitar.
func _anuncio(onde: Container, m: Mundo, t: Dictionary) -> void:
	var cx := PanelContainer.new()
	cx.add_theme_stylebox_override("panel", Tema.papel(8.0, 8.0, true))
	cx.custom_minimum_size = Vector2(326, 0)
	onde.add_child(cx)
	var v := Ui.coluna(6)
	cx.add_child(v)
	var tit := Ui.texto(Lingua.t(String(Trabalhos.NOMES[t["tipo"]])), 24, Tema.CARMIM_TINTA, Tema.pixel)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tit)
	# o papel traz um mapa: de onde estás até onde é preciso ir
	var aqui := m.porta(_i)
	var alvo := Trabalhos.onde(m, t)
	if t["tipo"] == "resgate":
		alvo = Vector2(t["x"], t["y"])
	if alvo != Vector2.INF:
		var cam := m.caminho(aqui, alvo, Mundo._terra_g) if TerrenoMundo.massa(aqui.x, aqui.y) == TerrenoMundo.massa(alvo.x, alvo.y) else PackedVector2Array()
		v.add_child(Ui.mapinha(m, aqui, alvo, Vector2(290, 140), cam))
	else:
		v.add_child(Ui.soldados("levas", 9, Vector2(290, 140), 5))
	var tx := Ui.par(Trabalhos.descrever(m, t), 15)
	tx.custom_minimum_size = Vector2(290, 0)
	v.add_child(tx)
	var cm := Ui.par(Trabalhos.como(m, t, aqui), 14, Tema.CARMIM_TINTA)
	cm.custom_minimum_size = Vector2(290, 0)
	cm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cm)
	var l := Ui.linha(8)
	v.add_child(l)
	l.add_child(Ui.icone("two-coins", 30.0, Color("b8801e")))
	var ouro := Ui.texto(str(roundi(int(t["ouro"]) * float(Mundo.DIF_MAPA[m.dif]["paga"]))), 24, Tema.OSSO, Tema.texto_forte)
	ouro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(ouro)
	var b := Ui.botao(Lingua.t("Aceitar"), func() -> void:
		m.aceitar(t)
		refazer.call_deferred(), true, "", "check-mark")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(b)


static func rumo(v: Vector2) -> String:
	return Lingua.t(["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"][posmod(roundi(v.angle() / (TAU / 8.0)), 8)])


func _senhor(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	var r := int(p["lado"])
	_fala(m, "senhor")
	var nome := Lingua.t(String(Mundo.REINOS[r]["nome"]))
	var inimigos: Array[String] = []
	for o in range(1, 8):
		if m.em_guerra(r, o):
			inimigos.append(Lingua.t(String(Mundo.REINOS[o]["nome"])))
	_corpo.add_child(ui._paragrafo(Lingua.t("Em guerra com: %s.") % (", ".join(inimigos) if not inimigos.is_empty() else Lingua.t("ninguém")), 16))
	if m.jurado == r:
		_corpo.add_child(ui._paragrafo(Lingua.t("Serves este reino. Pagam-te %d de ouro por dia e a tropa sai-te mais barata. Vitórias ao serviço: %d. Aldeias que te deram: %d.") % [30 + eu.homens(), m.feitos_por_reino, m.feudos.size()], 16))
		_corpo.add_child(_bt(Lingua.t("Deixar o serviço"), func() -> void: m.largar()))
	elif m.jurado > 0:
		_corpo.add_child(ui._paragrafo(Lingua.t("Já serves outro reino: %s.") % Lingua.t(String(Mundo.REINOS[m.jurado]["nome"])), 16))
	else:
		_corpo.add_child(ui._paragrafo(Lingua.t("Podes jurar serviço. As guerras deles passam a ser tuas, mas pagam-te todos os dias e, se venceres muito, dão-te uma aldeia. Só aceitam quem traga pelo menos 25 homens."), 16))
		_corpo.add_child(_bt(Lingua.t("Jurar serviço: %s") % nome, func() -> void: m.jurar(r), eu.homens() >= 25 and m.relacao[r] > -15.0))
	_corpo.add_child(ui._cabecalho(Lingua.t("Diplomacia")))
	var l := _linha()
	for o: int in [50, 200]:
		l.add_child(_bt(Lingua.t("Oferecer %d de ouro") % o, func() -> void: Cidades.oferta(m, _i, o), eu.ouro >= o, Lingua.t("Melhora o que pensam de ti. O bairro nobre faz valer mais.")))
	if m.relacao[r] < -30.0:
		var c := Cidades.custo_paz(m, r)
		l.add_child(_bt(Lingua.t("Comprar a paz por %d") % c, func() -> void: Cidades.pedir_paz(m, r), eu.ouro >= c))
	elif r in m.aliados:
		l.add_child(_bt(Lingua.t("Trair a aliança"), func() -> void: Cidades.declarar_guerra(m, r), true, Lingua.t("Ficam em guerra contigo, e os outros reinos deixam de confiar em ti.")))
	else:
		l.add_child(_bt(Lingua.t("Propor aliança"), func() -> void: Cidades.aliar(m, r), Cidades.pode_aliar(m, r), Lingua.t("Precisas de ter uma terra tua e de que gostem muito de ti. Quem te cercar terá de contar com eles.")))
		l.add_child(_bt(Lingua.t("Declarar guerra"), func() -> void: Cidades.declarar_guerra(m, r)))
	_corpo.add_child(l)
