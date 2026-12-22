class_name PainelMapa
extends Node
## Os painéis do mapa do mundo: a barra de cima (dia, hora, velocidade), a tua hoste, o que vai acontecendo,
## a etiqueta do que está debaixo do rato e a janela de quando duas hostes se encontram.
##
## Usa os pincéis da Interface (botões, papel, letras) para ficar igual ao resto do jogo.

const TECLAS := [
	["Clique direito no chão", "marchar para lá (pelas estradas anda-se mais depressa)."],
	["Clique direito numa hoste inimiga", "ir atrás dela e atacá-la."],
	["Clique direito numa povoação", "ir para lá: alistar gente, comerciar, arranjar trabalho ou navios."],
	["Clique esquerdo", "escolher a tua hoste. Duplo clique: ir até ela."],
	["Espaço  ·  1  2  3", "pausa · o tempo a andar devagar, depressa, muito depressa."],
	["B", "mandar batedores espreitar um sítio (depois clica no mapa)."],
	["M", "ver o mundo inteiro, com as rotas de comércio (ou afasta tudo com a roda do rato)."],
	["E", "entrar na povoação onde estás."],
	["Duplo clique numa terra tua", "governá-la de longe: erguer distritos e decidir nos cercos."],
	["C", "pôr a câmara em cima da tua hoste."],
	["W A S D, setas ou bordas do ecrã", "mover a câmara. Roda do rato: aproximar e afastar."],
	["Esc", "menu."],
]

var ui: Interface
var jogo: Jogo
var tudo: Control
var _data: Label
var _bt_vel: Array[Button] = []
var _bt_pausa: Button
var _h_nome: Label
var _h_homens: Label
var _h_estado: Label
var _lista: VBoxContainer
var _linhas := {}                    ## índice da tropa -> {"homens": Label, "barra": Quadro}
var _n_linhas := -1
var _registo: VBoxContainer
var _placar: Label
var _bt_bat: Button
var _bt_chamar: Button
var _mini: Quadro
var _mini2: Quadro
var _dica: PanelContainer
var _dica_txt: Label
var _enc: Control
var cidade: PainelPovoacao
var _bt_entrar: Button
var _papel_hoste: Control
var _papel_mini: Control
var _h_trab: Label
var _tempo_txt: Label
var _enc_corpo: VBoxContainer
var _menu: Control
var _ajuda: Control
var _prox := 0.0


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	var m := MarginContainer.new()
	tudo = m
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(lado, 12)
	ui.raiz.add_child(m)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)

	# barra de cima
	var barra := PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.papel(6.0, 0.0, true))
	col.add_child(barra)
	var hb := HBoxContainer.new()
	barra.add_child(hb)
	hb.add_child(ui._rotulo(Lingua.t("O Mundo de Vharn"), 25, Tema.OSSO, Tema.pixel))
	hb.add_child(ui._espaco())
	_placar = ui._rotulo("", 15, Tema.CLARO, Tema.texto_forte)
	hb.add_child(_placar)
	hb.add_child(ui._espaco(false, 18))
	_tempo_txt = ui._rotulo("", 15, Tema.CLARO, Tema.texto_forte)
	hb.add_child(_tempo_txt)
	hb.add_child(ui._espaco(false, 12))
	_data = ui._rotulo("", 17, Tema.CLARO, Tema.texto_forte)
	_data.custom_minimum_size = Vector2(150, 0)
	_data.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(_data)
	var grupo := ButtonGroup.new()
	var vels := [["1×", 1.0], ["2×", 3.0], ["3×", 8.0]]
	for i in vels.size():
		var v: Array = vels[i]
		var bv := ui._botao(String(v[0]), Lingua.t("Velocidade (tecla %d)") % (i + 1), true)
		bv.add_theme_font_size_override("font_size", 18)
		bv.button_group = grupo
		bv.custom_minimum_size = Vector2(38, 30)
		var vel: float = v[1]
		bv.pressed.connect(func() -> void:
			jogo.mapa.velocidade = vel
			jogo.mapa.pausa = false)
		hb.add_child(bv)
		_bt_vel.append(bv)
	_bt_pausa = ui._botao(Lingua.t("Pausa"), Lingua.t("Espaço"), true)
	_bt_pausa.custom_minimum_size = Vector2(80, 30)
	_bt_pausa.add_theme_font_size_override("font_size", 18)
	_bt_pausa.pressed.connect(func() -> void: jogo.mapa.pausa = not jogo.mapa.pausa)
	hb.add_child(_bt_pausa)
	var bt_ajuda := ui._botao("?", Lingua.t("Ajuda (H)"))
	bt_ajuda.custom_minimum_size = Vector2(32, 30)
	bt_ajuda.pressed.connect(func() -> void: _ajuda.visible = not _ajuda.visible)
	hb.add_child(bt_ajuda)
	var bt_menu := ui._botao(Lingua.t("Menu"), "Esc")
	bt_menu.add_theme_font_size_override("font_size", 18)
	bt_menu.custom_minimum_size = Vector2(0, 30)
	bt_menu.pressed.connect(func() -> void: _abrir_menu(true))
	hb.add_child(bt_menu)

	# meio: o que vai acontecendo
	var meio := HBoxContainer.new()
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	_registo = VBoxContainer.new()
	_registo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registo.add_theme_constant_override("separation", 1)
	meio.add_child(_registo)

	# em baixo, à esquerda: a tua hoste
	var baixo := HBoxContainer.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(baixo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.papel(4.0, 2.0))
	p.custom_minimum_size = Vector2(380, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	_papel_hoste = p
	baixo.add_child(p)
	var pc := VBoxContainer.new()
	pc.add_theme_constant_override("separation", 2)
	p.add_child(pc)
	_h_nome = ui._rotulo("", 25, Tema.OSSO, Tema.pixel)
	pc.add_child(_h_nome)
	_h_homens = ui._rotulo("", 14, Tema.CINZA)
	pc.add_child(_h_homens)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 1)
	pc.add_child(_lista)
	_h_estado = ui._paragrafo("", 13, Tema.CLARO)
	_h_estado.custom_minimum_size = Vector2(340, 0)
	pc.add_child(_h_estado)
	_h_trab = ui._paragrafo("", 13, Tema.OURO_TINTA)
	_h_trab.custom_minimum_size = Vector2(340, 0)
	pc.add_child(_h_trab)
	_bt_entrar = ui._botao(Lingua.t("Entrar (E)"))
	_bt_entrar.add_theme_font_size_override("font_size", 20)
	_bt_entrar.custom_minimum_size = Vector2(0, 36)
	_bt_entrar.pressed.connect(entrar)
	pc.add_child(_bt_entrar)
	pc.add_child(ui._espaco(false, 6))
	baixo.add_child(ui._espaco())

	# em baixo, à direita: os batedores e o mapa em pequeno
	var dir := VBoxContainer.new()
	dir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dir.alignment = BoxContainer.ALIGNMENT_END
	baixo.add_child(dir)
	var lb := HBoxContainer.new()
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.alignment = BoxContainer.ALIGNMENT_END
	dir.add_child(lb)
	_bt_chamar = ui._botao(Lingua.t("Chamar"), Lingua.t("Os batedores que andam por fora voltam já à hoste."))
	_bt_chamar.add_theme_font_size_override("font_size", 18)
	_bt_chamar.custom_minimum_size = Vector2(0, 34)
	_bt_chamar.pressed.connect(func() -> void: jogo.mundo.chamar_batedores())
	lb.add_child(_bt_chamar)
	var bt_m := ui._botao(Lingua.t("Mundo (M)"), Lingua.t("Ver o mundo inteiro e as rotas de comércio."))
	bt_m.add_theme_font_size_override("font_size", 18)
	bt_m.custom_minimum_size = Vector2(0, 34)
	bt_m.pressed.connect(func() -> void: jogo.mapa.ver_mundo(not jogo.mapa.mundo_todo))
	lb.add_child(bt_m)
	_bt_bat = ui._botao("", Lingua.t("Manda cavaleiros espreitar um sítio (tecla B, depois clica no mapa). Veem longe, mas podem ser apanhados."))
	_bt_bat.add_theme_font_size_override("font_size", 18)
	_bt_bat.custom_minimum_size = Vector2(0, 34)
	_bt_bat.pressed.connect(func() -> void: jogo.mapa.pedir_batedor())
	lb.add_child(_bt_bat)
	var pm := PanelContainer.new()
	pm.add_theme_stylebox_override("panel", Tema.papel(1.0, 0.0, true))
	pm.size_flags_horizontal = Control.SIZE_SHRINK_END
	_papel_mini = pm
	dir.add_child(pm)
	_mini = Quadro.new()
	_mini.custom_minimum_size = Vector2(Mapa.MINI)
	_mini.mouse_filter = Control.MOUSE_FILTER_STOP
	_mini.pintor = _pintar_mini
	_mini.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT)):
			jogo.mapa.ir_para_mini((ev.position / _mini.size).clamp(Vector2.ZERO, Vector2.ONE)))
	pm.add_child(_mini)
	var nv := ColorRect.new()
	nv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.material = jogo.mapa.mini_mat
	_mini.add_child(nv)
	_mini2 = Quadro.new()
	_mini2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mini2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini2.pintor = _pintar_mini2
	_mini.add_child(_mini2)

	# etiqueta que segue o rato
	_dica = PanelContainer.new()
	_dica.add_theme_stylebox_override("panel", Tema.papel(4.0, 3.0, true))
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica_txt = ui._rotulo("", 14, Tema.CLARO, Tema.texto_medio)
	_dica.add_child(_dica_txt)
	ui.raiz.add_child(_dica)
	_dica.visible = false

	_fazer_encontro()
	cidade = PainelPovoacao.new()
	add_child(cidade)
	cidade.fazer(ui, jogo)
	_fazer_menu()
	_fazer_ajuda()
	esconder()


## O mapa em pequeno: chão, nevoeiro, povoações, hostes à vista e o retângulo do que está no ecrã.
func _pintar_mini(ci: Control) -> void:
	var mp := jogo.mapa
	var m := jogo.mundo
	if m == null or mp.m != m:
		return
	var t := ci.size
	var r := Rect2(Vector2.ZERO, t)
	ci.draw_rect(r, Color("3e7a42"))
	ci.draw_texture_rect(mp._vista_tex, r, false, Mapa.cor_da_hora(m.hora_do_dia()))


## O que fica por cima do nevoeiro: povoações, hostes e o retângulo do ecrã.
func _pintar_mini2(ci: Control) -> void:
	var mp := jogo.mapa
	var m := jogo.mundo
	if m == null or mp.m != m:
		return
	var t := ci.size
	var r := Rect2(Vector2.ZERO, t)
	var esc := t / Vector2(Mundo.LARG, Mundo.ALT)
	for p in m.pov:
		if m.conhecido(p["x"], p["y"]):
			var q := (Vector2(p["x"], p["y"]) * esc).round()
			var lado := 7.0 if p["tipo"] == "cidade" else (5.0 if p["tipo"] != "aldeia" else 3.0)
			ci.draw_rect(Rect2(q - Vector2(lado, lado) / 2.0 - Vector2.ONE, Vector2(lado + 2, lado + 2)), Color("1a1418"))
			ci.draw_rect(Rect2(q - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), Mundo.REINOS[int(p["lado"])]["clara"])
	for b in m.batedores:
		ci.draw_circle(Vector2(b["x"], b["y"]) * esc, 2.0, Color(0.7, 0.9, 1.0))
	for h in m.hostes:
		if h.a_vista:
			ci.draw_circle(Vector2(h.x, h.y) * esc, 4.5, Color("1a1418"))
			ci.draw_circle(Vector2(h.x, h.y) * esc, 3.2, Color("ffd766") if h.lado == 0 else (Color("ff5a48") if m.em_guerra(0, h.lado) else Mundo.REINOS[h.lado]["clara"]))
	var jan := get_viewport().get_visible_rect().size
	var a := mp.ecra_para_arte(Vector2.ZERO) * Vector2(1.0, 1.0 / Mapa.KY) * esc
	var z := mp.ecra_para_arte(jan) * Vector2(1.0, 1.0 / Mapa.KY) * esc
	ci.draw_rect(Rect2(a, z - a).intersection(r), Color(1, 0.96, 0.82, 0.9), false, 1.0)


func esconder() -> void:
	tudo.visible = false
	_dica.visible = false
	_enc.visible = false
	cidade.fechar()
	_menu.visible = false
	_ajuda.visible = false


func mostrar() -> void:
	tudo.visible = true
	_n_linhas = -1
	for l in _registo.get_children():
		l.queue_free()


# ---------- janelas ----------

func _fazer_encontro() -> void:
	var j := ui._janela(760.0, 0.5)
	_enc = j[0]
	_enc_corpo = j[1]


func _fazer_menu() -> void:
	var j := ui._janela(340.0, 0.5)
	_menu = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(ui._rotulo(Lingua.t("Pausa"), 41, Tema.OSSO, Tema.pixel))
	col.add_child(ui._ornamento())
	var cont := ui._botao_ouro(Lingua.t("Continuar"))
	cont.pressed.connect(func() -> void: _abrir_menu(false))
	col.add_child(cont)
	var aj := ui._botao(Lingua.t("Como se joga"))
	aj.custom_minimum_size = Vector2(0, 40)
	aj.pressed.connect(func() -> void:
		_menu.visible = false
		_ajuda.visible = true)
	col.add_child(aj)
	var op := ui._botao(Lingua.t("Opções"))
	op.custom_minimum_size = Vector2(0, 40)
	op.pressed.connect(func() -> void:
		_menu.visible = false
		ui.abrir_opcoes())
	col.add_child(op)
	var sai := ui._botao(Lingua.t("Voltar ao menu"))
	sai.custom_minimum_size = Vector2(0, 40)
	sai.pressed.connect(func() -> void: jogo.voltar_ao_menu())
	col.add_child(sai)


func _fazer_ajuda() -> void:
	var j := ui._janela(820.0, 0.55)
	_ajuda = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(ui._rotulo(Lingua.t("O mapa"), 41, Tema.OSSO, Tema.pixel))
	col.add_child(ui._ornamento())
	col.add_child(ui._grelha_teclas(TECLAS))
	for t: String in ["Korvath manda bandos saquear as tuas aldeias. Uma aldeia saqueada não recruta durante uns dias.",
			"Ao fim de uns dias, a hoste grande de Korvath sai da cidade e vem atrás da tua capital.",
			"Só vês o que está perto da tua hoste, das tuas povoações e dos teus batedores. Gente metida na mata vê-se a metade da distância.",
			"A campanha guarda-se sozinha: ao sair, antes e depois de cada batalha e de vez em quando pelo caminho.",
			"Quando duas hostes se encontram, escolhes: lutar a batalha tu mesmo, deixar os capitães decidir ou recuar.",
			"Os homens que perdes numa batalha ficam perdidos. Volta a uma povoação tua para recrutar."]:
		var pp := ui._paragrafo("·  " + Lingua.t(t), 14, Tema.CLARO)
		pp.custom_minimum_size = Vector2(740, 0)
		col.add_child(pp)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var fechar := ui._botao_ouro(Lingua.t("Fechar"))
	fechar.custom_minimum_size = Vector2(150, 42)
	fechar.pressed.connect(func() -> void: _ajuda.visible = false)
	linha.add_child(fechar)
	col.add_child(linha)


func _abrir_menu(abrir: bool) -> void:
	_menu.visible = abrir
	jogo.mapa.pausa = abrir or jogo.mapa.pausa


func _unhandled_input(ev: InputEvent) -> void:
	if not tudo.visible or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	match (ev as InputEventKey).keycode:
		KEY_ESCAPE:
			if jogo.mapa.a_mandar_batedor:
				jogo.mapa.a_mandar_batedor = false
			elif ui._opcoes.visible:
				ui._opcoes.visible = false
			elif _ajuda.visible:
				_ajuda.visible = false
			elif cidade.janela.visible:
				cidade.fechar()
			elif jogo.mapa.mundo_todo:
				jogo.mapa.ver_mundo(false)
			elif not _enc.visible:
				_abrir_menu(not _menu.visible)
		KEY_E:
			if not _enc.visible and not cidade.janela.visible:
				entrar()
		KEY_H:
			_ajuda.visible = not _ajuda.visible


## Abre a janela da povoação onde a companhia está.
func entrar() -> void:
	var eu := jogo.mundo.jogador()
	if eu == null or eu.em_pov < 0:
		return
	var pv := jogo.mundo.pov[eu.em_pov]
	if pv["tipo"] == "aldeia" and int(pv["lado"]) != Mundo.PIRATAS and jogo.mundo.em_guerra(0, int(pv["lado"])):
		ui._avisar(Lingua.t("Fecham-te as portas na cara: aqui és inimigo."))
		return
	cidade.abrir(eu.em_pov)


# ---------- encontro ----------

func _mostrar_encontro() -> void:
	var m := jogo.mundo
	var eu := m.hoste(int(m.encontro["a"]))
	var eles := m.hoste(int(m.encontro["b"]))
	for c in _enc_corpo.get_children():
		c.queue_free()
	_enc_corpo.add_child(ui._rotulo(Lingua.t("Encontro"), 14, Tema.OURO_TINTA, Tema.texto_forte))
	_enc_corpo.add_child(ui._rotulo(Lingua.t("%s à vista!") % Lingua.t(eles.nome), 37, Tema.MAU, Tema.pixel))
	_enc_corpo.add_child(ui._ornamento())
	var amigos := not m.em_guerra(0, eles.lado)
	var mar: bool = m.encontro.get("mar", false)
	var txt := Lingua.t("Alcançaste-os. Podes dar batalha ou deixá-los ir.") if int(m.encontro["quem"]) == 0 else Lingua.t("Apanharam-te no caminho. Se recuares, perdes alguns homens na retirada.")
	if amigos:
		txt = Lingua.t("Esta gente não te fez mal nenhum. Se a atacares, o reino dela não te perdoa: %s.") % Lingua.t(String(Mundo.REINOS[eles.lado]["nome"]))
	if mar:
		txt += " " + Lingua.t("É no mar: vais comandar os navios.")
	else:
		txt += " " + Lingua.t("O tempo: %s.") % Lingua.t(String(Mundo.TEMPOS[m.tempo_em(eu.x, eu.y)]["nome"])).to_lower()
	_enc_corpo.add_child(ui._paragrafo(txt, 15, Tema.OSSO))
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 40)
	_enc_corpo.add_child(g)
	g.add_child(_coluna_hoste(eu, false))
	g.add_child(_coluna_hoste(eles, true))
	var razao := eu.forca() / maxf(1.0, eles.forca())
	var palpite := Lingua.t("Parecem-te mais fortes do que tu.")
	if razao > 1.35:
		palpite = Lingua.t("És claramente mais forte.")
	elif razao > 0.9:
		palpite = Lingua.t("Forças parecidas: a batalha decide-se no campo.")
	_enc_corpo.add_child(ui._paragrafo(palpite, 15, Tema.AZUL_TINTA if razao > 0.9 else Tema.CARMIM_TINTA))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	linha.add_theme_constant_override("separation", 10)
	var rec := ui._botao(Lingua.t("Deixá-los ir") if amigos or int(m.encontro["quem"]) == 0 else Lingua.t("Recuar"))
	rec.custom_minimum_size = Vector2(0, 46)
	rec.pressed.connect(func() -> void:
		_enc.visible = false
		if amigos or int(m.encontro.get("quem", 1)) == 0:
			m.deixar_ir()
		else:
			m.recuar())
	linha.add_child(rec)
	var auto := ui._botao(Lingua.t("Os capitães decidem"), Lingua.t("Resolve a batalha sem a jogar."))
	auto.custom_minimum_size = Vector2(0, 46)
	auto.pressed.connect(func() -> void:
		_enc.visible = false
		var antes_eu := eu.homens()
		var antes_eles := eles.homens()
		var ganhou := m.resolver_sem_batalha()
		ui._avisar((Lingua.t("Vitória! Perdeste %d homens, eles %d.") if ganhou else Lingua.t("Derrota. Perdeste %d homens, eles %d.")) % [antes_eu - eu.homens(), antes_eles - eles.homens()]))
	linha.add_child(auto)
	var lutar := ui._botao_ouro(Lingua.t("Atacar") if amigos else Lingua.t("Dar batalha"))
	lutar.pressed.connect(func() -> void:
		_enc.visible = false
		jogo.batalha_do_mapa())
	linha.add_child(lutar)
	_enc_corpo.add_child(linha)
	_enc.visible = true


func _coluna_hoste(h: Hoste, inimiga: bool) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 1)
	c.custom_minimum_size = Vector2(320, 0)
	c.add_child(ui._rotulo(Lingua.t(h.nome), 20, Tema.CARMIM_TINTA if inimiga else Tema.AZUL_TINTA, Tema.pixel))
	var n := h.homens()
	c.add_child(ui._rotulo(Lingua.t("cerca de %d homens") % (roundi(n / 10.0) * 10) if inimiga else Lingua.t("%d homens ao todo") % n, 14, Tema.CLARO, Tema.texto_forte))
	var conta := {}
	for u in h.unidades:
		if int(u["homens"]) > 0:
			conta[u["tipo"]] = int(conta.get(u["tipo"], 0)) + 1
	for nv in h.navios:
		c.add_child(ui._rotulo("%s «%s»" % [Lingua.t(String(Navios.TABELA[nv["tipo"]]["nome"])), Lingua.t(String(nv["nome"]))], 13, Tema.CINZA))
	for tipo: String in conta:
		var l := HBoxContainer.new()
		var ic := Quadro.new()
		ic.custom_minimum_size = Vector2(22, 20)
		var tp := tipo
		var cor: Color = Tema.CARMIM_TINTA if inimiga else Tema.AZUL_TINTA
		ic.pintor = func(ci: Control) -> void: Icones.desenhar(ci, tp, Vector2(0, 0), 0.8, cor)
		l.add_child(ic)
		l.add_child(ui._rotulo("%d × %s" % [int(conta[tipo]), Lingua.t(Tipos.de(tipo).nome)], 14, Tema.CLARO))
		c.add_child(l)
	return c


# ---------- todos os dias ----------

func _saldo(m: Mundo, eu: Hoste) -> int:
	var s := -Comercio.soldos(eu) + (30 + eu.homens() if m.jurado > 0 else 0)
	for i in Cidades.minhas(m):
		s += Cidades.renda(m, i)
	for z in m.zonas:
		s += roundi(float(z["ganhas"]))
	return s


func _process(delta: float) -> void:
	if not tudo.visible or jogo.mundo == null:
		return
	var m := jogo.mundo
	var mapa := jogo.mapa
	# o que aconteceu no mundo vai para o registo
	for e in m.eventos:
		_registar(String(e["texto"]), int(e.get("lado", 0)))
		if e["tipo"] == "chegou":
			entrar()
		if e["tipo"] == "saque" or e["tipo"] == "ataque" or e["tipo"] == "nova":
			jogo.som.tocar("trompa_longe", 0.5)
	m.eventos.clear()
	if not m.encontro.is_empty() and not _enc.visible:
		jogo.som.tocar("trompa_inicio", 0.6)
		_mostrar_encontro()
	# etiqueta do rato
	var mostra := false
	var pb := mapa.por_baixo
	if not _enc.visible and not cidade.janela.visible and not _menu.visible and not _ajuda.visible and not ui._opcoes.visible:
		if pb.has("hoste"):
			var h := m.hoste(int(pb["hoste"]))
			if h != null:
				mostra = true
				_dica_txt.text = Lingua.t("%s · %d homens") % [Lingua.t(h.nome), h.homens()] if h.lado == 0 else Lingua.t("%s · cerca de %d homens") % [Lingua.t(h.nome), maxi(5, roundi(h.homens() / 5.0) * 5)]
				if h.lado > 0:
					_dica_txt.text += " · " + Lingua.t(String(Mundo.REINOS[h.lado]["nome"])) + " · " + (Lingua.t("inimigo") if m.em_guerra(0, h.lado) else Lingua.t("em paz contigo"))
					if h.rota >= 0:
						_dica_txt.text += " · " + Lingua.t(String(Mundo.ROTAS[h.rota]["nome"]))
					_dica_txt.text += " · " + Lingua.t("clique direito para ir atrás")
		elif pb.has("pov"):
			var p: Dictionary = m.pov[int(pb["pov"])]
			mostra = true
			var tipo := {"cidade": Lingua.t("cidade"), "vila": Lingua.t("cidade secundária"), "aldeia": Lingua.t("aldeia")}[p["tipo"]] as String
			var dono := Lingua.t(String(Mundo.REINOS[int(p["lado"])]["nome"]))
			_dica_txt.text = "%s · %s · %s" % [Lingua.t(String(p["nome"])), tipo, dono]
			if float(p["saque"]) > 0.0:
				_dica_txt.text += " · " + Lingua.t("saqueada")
			elif m.em_guerra(0, int(p["lado"])):
				_dica_txt.text += " · " + Lingua.t("inimigo")
			if p.has("cais"):
				_dica_txt.text += " · " + Lingua.t("tem porto")
			if Cidades.e_tua(m, int(pb["pov"])):
				_dica_txt.text += " · " + Lingua.t("duplo clique para governar")
	_dica.visible = mostra
	if mostra:
		var jan := ui.raiz.size
		var rato := ui.raiz.get_local_mouse_position()
		_dica.reset_size()
		_dica.position = Vector2(clampf(rato.x + 18.0, 6.0, jan.x - _dica.size.x - 6.0), clampf(rato.y + 20.0, 6.0, jan.y - _dica.size.y - 6.0))
	_prox -= delta
	if _prox > 0.0:
		return
	_prox = 0.2
	_papel_hoste.visible = not mapa.mundo_todo
	_papel_mini.visible = not mapa.mundo_todo
	_mini.queue_redraw()
	_mini2.queue_redraw()
	var livres := m.batedores_livres()
	_bt_bat.text = Lingua.t("Escolhe o sítio...") if mapa.a_mandar_batedor else Lingua.t("Batedores (%d)") % livres
	_bt_bat.disabled = livres <= 0
	_bt_chamar.visible = not m.batedores.is_empty()
	var hh := int(m.hora_do_dia())
	_data.text = Lingua.t("Dia %d · %02d:00") % [m.dia(), hh]
	var eu0 := m.jogador()
	if eu0 != null:
		_placar.text = Lingua.t("Ouro: %d  (%s%d por dia)") % [eu0.ouro, "+" if _saldo(m, eu0) >= 0 else "−", absi(_saldo(m, eu0))]
		var ve := m.vento()
		_tempo_txt.text = Lingua.t(String(Mundo.TEMPOS[m.tempo_em(eu0.x, eu0.y)]["nome"])) + (" · " + Lingua.t("vento para %s") % PainelPovoacao.rumo(Vector2.from_angle(ve)) if not eu0.navios.is_empty() else "")
	var vels := [1.0, 3.0, 8.0]
	for i in _bt_vel.size():
		_bt_vel[i].set_pressed_no_signal(is_equal_approx(mapa.velocidade, vels[i]) and not mapa.pausa)
	_bt_pausa.set_pressed_no_signal(mapa.pausa)
	var eu := m.jogador()
	if eu == null:
		return
	_h_nome.text = Lingua.t(eu.nome)
	_h_homens.text = Lingua.t("%d homens") % eu.homens() + (Lingua.t(" · %d navios (%d lugares)") % [eu.navios.size(), eu.lugares()] if not eu.navios.is_empty() else "") + (Lingua.t(" · carga %d de %d") % [eu.carregado(), eu.porao()] if eu.carregado() > 0 else "") + (" · " + Lingua.t(String(Mundo.REINOS[m.jurado]["nome"])) if m.jurado > 0 else "")
	if _n_linhas != eu.unidades.size():
		_refazer_lista(eu)
	for i: int in _linhas:
		var u: Dictionary = eu.unidades[i]
		var l: Dictionary = _linhas[i]
		(l["homens"] as Label).text = "%d/%d" % [int(u["homens"]), int(u["max"])]
		(l["barra"] as Quadro).queue_redraw()
	var estado := ""
	_h_trab.text = Lingua.t("Trabalho: ") + PainelPovoacao.descrever(m, m.trabalho) if not m.trabalho.is_empty() else ""
	_h_trab.visible = not m.trabalho.is_empty()
	_bt_entrar.visible = eu.em_pov >= 0 and not cidade.janela.visible
	if eu.descanso > 0.0:
		estado = Lingua.t("A refazer-se da batalha: não pode dar batalha por umas horas.")
	elif eu.alvo_hoste >= 0:
		var alvo := m.hoste(eu.alvo_hoste)
		estado = Lingua.t("Vai atrás de %s.") % Lingua.t(alvo.nome) if alvo != null else ""
	elif eu.a_andar:
		estado = (Lingua.t("A navegar.") if eu.no_mar else Lingua.t("A marchar.")) if eu.destino_pov < 0 else Lingua.t("A caminho de %s.") % Lingua.t(String(m.pov[eu.destino_pov]["nome"]))
	elif eu.em_pov >= 0:
		var p2: Dictionary = m.pov[eu.em_pov]
		estado = Lingua.t("Parada em %s.") % Lingua.t(String(p2["nome"]))
	else:
		estado = Lingua.t("Parada. Clique direito no mapa para marchar.")
	if not m.cerco.is_empty():
		estado = Lingua.t("A cercar %s. Tecla E para dar ordens.") % Lingua.t(String(m.pov[int(m.cerco["pov"])]["nome"]))
	for bq: String in m.bencaos:
		if Cidades.abencoado(m, bq):
			estado += "\n✦ " + Lingua.t("%s: mais %d horas") % [Lingua.t(String(Cidades.NOMES_B[bq])), ceili(float(m.bencaos[bq]) - m.hora)]
	_h_estado.text = estado
	# o registo apaga-se sozinho
	for l2 in _registo.get_children():
		var idade := Time.get_ticks_msec() / 1000.0 - float(l2.get_meta("t", 0.0))
		if idade > 14.0:
			l2.queue_free()
		elif idade > 10.0:
			(l2 as Control).modulate.a = 1.0 - (idade - 10.0) / 4.0


func _refazer_lista(eu: Hoste) -> void:
	for c in _lista.get_children():
		c.queue_free()
	_linhas.clear()
	_n_linhas = eu.unidades.size()
	for i in eu.unidades.size():
		var u: Dictionary = eu.unidades[i]
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 6)
		var ic := Quadro.new()
		ic.custom_minimum_size = Vector2(20, 18)
		var tp := String(u["tipo"])
		ic.pintor = func(ci: Control) -> void: Icones.desenhar(ci, tp, Vector2(0, 0), 0.72, Tema.AZUL_TINTA)
		l.add_child(ic)
		var nome := ui._rotulo(Lingua.t(String(u["nome"])), 14, Tema.CLARO)
		nome.custom_minimum_size = Vector2(190, 0)
		l.add_child(nome)
		var barra := Quadro.new()
		barra.custom_minimum_size = Vector2(80, 18)
		var uu := u
		barra.pintor = func(ci: Control) -> void:
			var f := float(uu["homens"]) / maxf(1.0, float(uu["max"]))
			ci.draw_rect(Rect2(0, 6, 80, 7), Color(0.02, 0.03, 0.04, 0.85))
			ci.draw_rect(Rect2(1, 7, 78 * f, 5), Tema.tom(f * 100.0, 65.0, 35.0))
		l.add_child(barra)
		var hm := ui._rotulo("", 13, Tema.CLARO, Tema.texto_forte)
		l.add_child(hm)
		_lista.add_child(l)
		_linhas[i] = {"homens": hm, "barra": barra}


func _registar(texto: String, lado: int) -> void:
	var l := ui._rotulo(texto, 15, Tema.LUZ if lado == 0 else Tema.MAU_VIVO, Tema.texto_forte)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.set_meta("t", Time.get_ticks_msec() / 1000.0)
	_registo.add_child(l)
	while _registo.get_child_count() > 7:
		_registo.get_child(0).free()
