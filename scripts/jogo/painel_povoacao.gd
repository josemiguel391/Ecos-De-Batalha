class_name PainelPovoacao
extends Node
## A janela de uma povoação: alistar gente, comprar e vender, tratar dos navios, servir o reino e aceitar trabalhos.
## As contas estão em scripts/regras/comercio.gd.

var ui: Interface
var jogo: Jogo
var janela: Control
var _corpo: VBoxContainer
var _i := -1
var _aba := "gente"


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	var j := ui._janela(860.0, 0.35)
	janela = j[0]
	_corpo = j[1]


func abrir(i: int) -> void:
	_i = i
	_aba = "gente"
	jogo.mapa.pausa = true
	jogo.mundo.acertar_trabalho(i)
	refazer()
	janela.visible = true


func fechar() -> void:
	janela.visible = false


func _bt(txt: String, faz: Callable, pode: bool = true, dica: String = "") -> Button:
	var b := ui._botao(txt, dica)
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(0, 32)
	b.disabled = not pode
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
	var m := jogo.mundo
	var p := m.pov[_i]
	var eu := m.jogador()
	for c in _corpo.get_children():
		c.queue_free()
	var cab := _linha()
	cab.add_child(ui._rotulo(Lingua.t(String(p["nome"])), 36, Tema.OSSO, Tema.pixel))
	cab.add_child(ui._espaco())
	cab.add_child(ui._rotulo(Lingua.t("Ouro: %d") % eu.ouro, 20, Tema.OURO_TINTA, Tema.texto_forte))
	_corpo.add_child(cab)
	var tipo: String = {"cidade": Lingua.t("capital"), "vila": Lingua.t("cidade secundária"), "aldeia": Lingua.t("aldeia")}[p["tipo"]]
	var r := int(p["lado"])
	var sub := "%s · %s · %s" % [tipo, Lingua.t(String(Mundo.REINOS[r]["nome"])), humor(m.relacao[r]) if r != Mundo.PIRATAS or m.relacao[r] > 0 else Lingua.t("gente perigosa")]
	if _i in m.feudos:
		sub += " · " + Lingua.t("é tua")
	_corpo.add_child(ui._rotulo(sub, 15, Tema.CINZA))
	_corpo.add_child(ui._ornamento())
	var abas := _linha()
	var lista := [["gente", "Gente"], ["mercado", "Mercado"], ["trabalhos", "Trabalhos"]]
	if p.has("cais"):
		lista.insert(2, ["porto", "Porto"])
	if p["tipo"] != "aldeia" and r != Mundo.PIRATAS:
		lista.append(["senhor", "Senhor da terra"])
	for a: Array in lista:
		var id := String(a[0])
		var b := ui._botao(Lingua.t(String(a[1])), "", true)
		b.add_theme_font_size_override("font_size", 19)
		b.set_pressed_no_signal(id == _aba)
		b.pressed.connect(func() -> void:
			_aba = id
			refazer.call_deferred())
		abas.add_child(b)
	_corpo.add_child(abas)
	if float(p["saque"]) > 0.0:
		_corpo.add_child(ui._paragrafo(Lingua.t("Foi saqueada há pouco. Não há ninguém para te atender."), 16, Tema.CARMIM_TINTA))
	else:
		call("_" + _aba, m, p, eu)
	var fim := _linha()
	fim.alignment = BoxContainer.ALIGNMENT_END
	var sair := ui._botao_ouro(Lingua.t("Partir"))
	sair.pressed.connect(fechar)
	fim.add_child(sair)
	_corpo.add_child(fim)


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


func _gente(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	_corpo.add_child(ui._paragrafo(Lingua.t("Há %d homens prontos a alistar-se. Tens %d homens; os soldos custam %d de ouro por dia.") % [int(p["mocos"]), eu.homens(), Comercio.soldos(eu)], 15))
	for tipo: String in Comercio.tropas_de(m, _i):
		var t := Tipos.de(tipo)
		var c := Comercio.custo_de(m, _i, tipo)
		var l := _linha()
		var ic := Quadro.new()
		ic.custom_minimum_size = Vector2(26, 26)
		ic.pintor = func(ci: Control) -> void: Icones.desenhar(ci, tipo, Vector2.ZERO, 1.0, Tema.AZUL_TINTA)
		l.add_child(ic)
		var nome := _celula(Lingua.t(t.nome), 170, 17, Tema.OSSO, Tema.texto_forte)
		l.add_child(nome)
		l.add_child(_celula(Lingua.t("%d de ouro cada") % c, 130))
		for n: int in [1, 5, 20]:
			l.add_child(_bt("+%d" % n, func() -> void: Comercio.alistar(m, _i, tipo, n), eu.ouro >= c and int(p["mocos"]) > 0))
		_corpo.add_child(l)
		_corpo.add_child(ui._paragrafo(Lingua.t(t.descricao), 13, Tema.CINZA))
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


func _mercado(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	_corpo.add_child(ui._paragrafo(Lingua.t("Levas %d de %d de carga. Compra onde há de sobra, vende onde faz falta: cada reino faz coisas diferentes.") % [eu.carregado(), eu.porao()], 15))
	for bem: String in Comercio.BENS:
		var c := Comercio.preco(m, _i, bem)
		var v := Comercio.preco_venda(m, _i, bem)
		var tenho := int(eu.carga.get(bem, 0))
		var rz := c / float(Comercio.BENS[bem])
		var l := _linha()
		l.add_child(_celula(Lingua.t(String(Comercio.NOMES[bem])), 140, 17, Tema.OSSO, Tema.texto_forte))
		l.add_child(_celula("%d" % c, 50, 17, Color("2f6b3d") if rz < 0.8 else (Tema.CARMIM_TINTA if rz > 1.25 else Tema.CLARO), Tema.texto_forte))
		l.add_child(_celula(Lingua.t("barato") if rz < 0.8 else (Lingua.t("caro") if rz > 1.25 else ""), 60, 14, Tema.CINZA))
		for n: int in [1, 10]:
			l.add_child(_bt(Lingua.t("Comprar %d") % n, func() -> void: Comercio.comprar(m, _i, bem, n), eu.ouro >= c and eu.carregado() < eu.porao()))
		l.add_child(_celula(Lingua.t("tens %d") % tenho, 70))
		for n2: int in [1, 10]:
			l.add_child(_bt(Lingua.t("Vender %d") % n2, func() -> void: Comercio.vender(m, _i, bem, n2), tenho > 0, Lingua.t("A %d cada") % v))
		_corpo.add_child(l)


func _porto(m: Mundo, _p: Dictionary, eu: Hoste) -> void:
	_corpo.add_child(ui._paragrafo(Lingua.t("Os navios vão contigo: esperam ao largo e embarcam-te em qualquer praia, desde que haja lugar para todos. Tens %d homens e %d lugares.") % [eu.homens(), eu.lugares()], 15, Tema.CLARO if eu.lugares() >= eu.homens() or eu.navios.is_empty() else Tema.CARMIM_TINTA))
	for n in eu.navios:
		var t: Dictionary = Navios.TABELA[n["tipo"]]
		var l := _linha()
		l.add_child(_celula("%s «%s»" % [Lingua.t(String(t["nome"])), Lingua.t(String(n["nome"]))], 280, 16, Tema.OSSO, Tema.texto_forte))
		l.add_child(_celula(Lingua.t("casco %d de %d") % [int(n["casco"]), int(t["casco"])], 140))
		l.add_child(_bt(Lingua.t("Vender por %d") % int(int(t["ouro"]) * 0.5), func() -> void:
			eu.ouro += int(int(t["ouro"]) * 0.5)
			eu.navios.erase(n)))
		_corpo.add_child(l)
	var cc := Comercio.conserto(eu)
	if cc > 0:
		_corpo.add_child(_bt(Lingua.t("Consertar tudo por %d") % cc, func() -> void: Comercio.consertar(m), eu.ouro >= cc))
	_corpo.add_child(ui._cabecalho(Lingua.t("À venda")))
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
		l2.add_child(_bt(Lingua.t("Comprar por %d") % int(t2["ouro"]), func() -> void: Comercio.comprar_navio(m, tipo), eu.ouro >= int(t2["ouro"]) and eu.navios.size() < 6))
		_corpo.add_child(l2)


func _trabalhos(m: Mundo, _p: Dictionary, _eu: Hoste) -> void:
	if not m.trabalho.is_empty():
		_corpo.add_child(ui._paragrafo(Lingua.t("Já tens um trabalho em mãos: ") + descrever(m, m.trabalho), 16))
		_corpo.add_child(_bt(Lingua.t("Desistir do trabalho"), func() -> void:
			m.mudar_relacao(int(m.pov[int(m.trabalho["de"])]["lado"]), -4.0)
			m.trabalho = {}))
		return
	var ts := Comercio.trabalhos(m, _i)
	if ts.is_empty():
		_corpo.add_child(ui._paragrafo(Lingua.t("Hoje não há trabalho para ti. Volta daqui a uns dias."), 16))
	for t in ts:
		var l := _linha()
		var tx := ui._paragrafo(descrever(m, t), 16)
		tx.custom_minimum_size = Vector2(560, 0)
		l.add_child(tx)
		l.add_child(_bt(Lingua.t("Aceitar"), func() -> void: m.aceitar(t)))
		_corpo.add_child(l)


static func descrever(m: Mundo, t: Dictionary) -> String:
	var paga := roundi(int(t["ouro"]) * float(Mundo.DIF_MAPA[m.dif]["paga"]))
	if t["tipo"] == "caca":
		if t.get("feito", false):
			return Lingua.t("Venceste: %s. Volta a %s para receber %d de ouro.") % [Lingua.t(String(t["nome"])), Lingua.t(String(m.pov[int(t["de"])]["nome"])), paga]
		var h := m.hoste(int(t["hoste"]))
		var onde := ""
		if h != null:
			var de := m.pov[int(t["de"])]
			onde = " " + Lingua.t("Andam a %s daqui, com cerca de %d homens.") % [rumo(Vector2(h.x, h.y) - Vector2(de["x"], de["y"])), maxi(10, roundi(h.homens() / 5.0) * 5)]
		return Lingua.t("Acabar com: %s. Pagam %d de ouro.") % [Lingua.t(String(t["nome"])), paga] + onde
	var q := m.pov[int(t["para"])]
	var de2 := m.pov[int(t["de"])]
	var dias: float = (float(t["ate"]) - m.hora) / 24.0 if t.has("ate") else float(t["prazo"]) / 24.0
	return Lingua.t("Levar uma encomenda a %s, a %s de %s. Tens %d dias. Pagam %d de ouro.") % [Lingua.t(String(q["nome"])), rumo(Vector2(q["x"], q["y"]) - Vector2(de2["x"], de2["y"])), Lingua.t(String(de2["nome"])), maxi(1, int(dias)), paga]


static func rumo(v: Vector2) -> String:
	return Lingua.t(["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"][posmod(roundi(v.angle() / (TAU / 8.0)), 8)])


func _senhor(m: Mundo, p: Dictionary, eu: Hoste) -> void:
	var r := int(p["lado"])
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
