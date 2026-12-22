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

const CEUS := {"limpo": "sun", "nublado": "fog", "chuva": "heavy-rain", "trovoada": "lightning-storm", "nevoeiro": "fog", "neve": "snowing", "nevao": "snowflake-1", "cinza": "volcano", "areia": "sandstorm", "vento": "dust-cloud"}
const EVENTOS := {"chegou": "walking-boot", "saque": "fire", "ataque": "crossed-swords", "nova": "crossed-swords", "batalha": "crossed-swords", "cidade": "castle", "obra": "hammer-nails", "cerco": "catapult", "dinheiro": "coins", "trabalho": "scroll-quill", "dragao": "dragon-head", "familia": "hearts", "espia": "drama-masks", "missao": "open-book", "guerra": "crossed-swords", "paz": "shaking-hands"}

var ui: Interface
var jogo: Jogo
var tudo: Control
var _chips := {}                     ## nome -> HBoxContainer da barra de cima
var _bt_vel: Array[Button] = []
var _bt_pausa: Button
var reino: PainelReino
var _trilho: Control
var _papel_guia: PanelContainer
var _guia_col: VBoxContainer
var _guia_k := -1
var _h_nome: Label
var _h_homens: Label
var _h_estado: Label
var _lista: VBoxContainer
var _linhas := {}                    ## índice da tropa -> {"homens": Label, "barra": Quadro}
var _n_linhas := -1
var _registo: VBoxContainer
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
var _enc_corpo: VBoxContainer
var _menu: Control
var _ajuda: Control
var _prox := 0.0


func fazer(a_ui: Interface, o_jogo: Jogo) -> void:
	ui = a_ui
	jogo = o_jogo
	jogo.mapa.painel = self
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

	# barra de cima: o que tens, o tempo que faz e as horas
	var barra := PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.papel(8.0, -2.0, true))
	col.add_child(barra)
	var hb := Ui.linha(18)
	barra.add_child(hb)
	for c0: Array in [["ouro", "coins", "Ouro, e o que entra ou sai por dia"], ["homens", "person", "Homens da companhia"], ["navios", "sailboat", "Navios e lugares a bordo"], ["carga", "wooden-crate", "Carga que levas"], ["terras", "castle", "Terras tuas"]]:
		var ch := Ui.chip(c0[1], Lingua.t(String(c0[2])))
		hb.add_child(ch)
		_chips[c0[0]] = ch
	hb.add_child(ui._espaco())
	for c1: Array in [["estacao", "sprout", "Estação do ano"], ["temp", "thermometer-scale", "Temperatura onde estás"], ["ceu", "sun", "O tempo que faz onde estás"], ["data", "hourglass", "Dia e hora"]]:
		var ch1 := Ui.chip(c1[1], Lingua.t(String(c1[2])), Color("a9c4dc"))
		hb.add_child(ch1)
		_chips[c1[0]] = ch1
	(_chips["data"].get_meta("l") as Label).custom_minimum_size = Vector2(104, 0)
	var vs := Ui.linha(4)
	hb.add_child(vs)
	_bt_pausa = Ui.so_icone("pause-button", Lingua.t("Pausa") + " (" + Lingua.t("Espaço") + ")", func() -> void: jogo.mapa.pausa = not jogo.mapa.pausa, 32.0, true)
	vs.add_child(_bt_pausa)
	var vels := [1.0, 3.0, 8.0]
	for i in 3:
		var vel: float = vels[i]
		var bv := Ui.so_icone("play-button" if i == 0 else "next-button", Lingua.t("Velocidade (tecla %d)") % (i + 1), func() -> void:
			jogo.mapa.velocidade = vel
			jogo.mapa.pausa = false, 32.0, true)
		if i == 1:
			(bv.get_meta("q") as Quadro).pintor = func(ci: Control) -> void: _setas(ci, 2, bv)
		elif i == 2:
			(bv.get_meta("q") as Quadro).pintor = func(ci: Control) -> void: _setas(ci, 3, bv)
		vs.add_child(bv)
		_bt_vel.append(bv)
	vs.add_child(ui._espaco(false, 6))
	vs.add_child(Ui.so_icone("help", Lingua.t("Ajuda (H)"), func() -> void: _ajuda.visible = not _ajuda.visible, 32.0))
	vs.add_child(Ui.so_icone("cog", Lingua.t("Menu") + " (Esc)", func() -> void: _abrir_menu(true), 32.0))

	# à esquerda: a coluna de botões. Ao lado, o que vai acontecendo
	var meio := Ui.linha(10)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	var tr := PanelContainer.new()
	tr.add_theme_stylebox_override("panel", Tema.papel(-2.0, 0.0, true))
	tr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_trilho = tr
	meio.add_child(tr)
	var tv := Ui.coluna(5)
	tr.add_child(tv)
	for b0: Array in [["companhia", "cavalry", "Companhia e heróis"], ["terras", "castle", "As tuas terras"], ["saber", "open-book", "Saber: técnica, cultura e governo"], ["leis", "scales", "Livro de leis"], ["reinos", "crown", "Os reinos"], ["familia", "family-tree", "A tua casa"], ["gloria", "laurels", "Glória: como se ganha"]]:
		var id := String(b0[0])
		tv.add_child(Ui.so_icone(b0[1], Lingua.t(String(b0[2])) + " (F%d)" % (tv.get_child_count() + 1), func() -> void: abrir_reino(id), 42.0, false, func() -> bool: return jogo.mundo != null and PainelReino.novidade(jogo.mundo, id)))
	tv.add_child(HSeparator.new())
	tv.add_child(Ui.so_icone("world", Lingua.t("Mundo (M)") + ": " + Lingua.t("Ver o mundo inteiro e as rotas de comércio."), func() -> void: jogo.mapa.ver_mundo(not jogo.mapa.mundo_todo), 42.0))
	_bt_bat = Ui.so_icone("binoculars", "", func() -> void: jogo.mapa.pedir_batedor(), 42.0)
	tv.add_child(_bt_bat)
	_bt_chamar = Ui.so_icone("return-arrow", Lingua.t("Os batedores que andam por fora voltam já à hoste."), func() -> void: jogo.mundo.chamar_batedores(), 42.0)
	tv.add_child(_bt_chamar)
	_registo = VBoxContainer.new()
	_registo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registo.add_theme_constant_override("separation", 4)
	meio.add_child(_registo)
	meio.add_child(ui._espaco())
	_papel_guia = PanelContainer.new()
	_papel_guia.add_theme_stylebox_override("panel", Tema.papel(4.0, 0.0, true))
	_papel_guia.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_guia_col = Ui.coluna(4)
	_papel_guia.add_child(_guia_col)
	meio.add_child(_papel_guia)

	# em baixo, à esquerda: a tua hoste
	var baixo := HBoxContainer.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(baixo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.papel(4.0, 0.0, true))
	p.custom_minimum_size = Vector2(330, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	_papel_hoste = p
	baixo.add_child(p)
	var pc := Ui.coluna(3)
	p.add_child(pc)
	_h_nome = ui._rotulo("", 16, Tema.OSSO, Tema.pixel)
	pc.add_child(_h_nome)
	_h_homens = ui._rotulo("", 13, Tema.CINZA)
	pc.add_child(_h_homens)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 0)
	pc.add_child(_lista)
	_h_estado = ui._paragrafo("", 14, Tema.CLARO)
	_h_estado.custom_minimum_size = Vector2(300, 0)
	pc.add_child(_h_estado)
	_h_trab = ui._paragrafo("", 13, Tema.OURO_TINTA)
	_h_trab.custom_minimum_size = Vector2(300, 0)
	pc.add_child(_h_trab)
	_bt_entrar = Ui.botao(Lingua.t("Entrar (E)"), entrar, true, "", "exit-door")
	pc.add_child(_bt_entrar)
	baixo.add_child(ui._espaco())

	# em baixo, à direita: o mapa em pequeno
	var pm := PanelContainer.new()
	pm.add_theme_stylebox_override("panel", Tema.papel(0.0, 2.0, true))
	pm.size_flags_vertical = Control.SIZE_SHRINK_END
	_papel_mini = pm
	baixo.add_child(pm)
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
	reino = PainelReino.new()
	add_child(reino)
	reino.fazer(ui, jogo)
	_fazer_menu()
	_fazer_ajuda()
	esconder()


## Onde fica o que falta fazer numa história.
func sitio_da_missao(m: Mundo, id: String) -> Vector2:
	var e := Missoes.etapa(m, id)
	if e.is_empty() or not e.has("a"):
		return Vector2.INF
	var h := m.hoste(int(m.herois[id]["mis"]["h"])) if e["t"] == "luta" else null
	return Vector2(h.x, h.y) if h != null else Missoes.onde(m, e["a"])


## Uma notícia que merece parar tudo: a vitória, a morte de quem manda, o dragão.
func _grande(e: Dictionary) -> void:
	jogo.mapa.pausa = true
	reino.fechar()
	cidade.fechar()
	var m := jogo.mundo
	var fim: bool = e["tipo"] == "fim_campanha"
	var j := ui._janela(640.0, 0.62)
	var jan: Control = j[0]
	var col: VBoxContainer = j[1]
	col.add_theme_constant_override("separation", 14)
	var ic := Ui.icone(String(e.get("ic", "info")), 92.0, Color("e0634a") if int(e.get("lado", 0)) != 0 else Color("f0cd84"))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	var tit: String = {"vitoria": "Ganhaste!", "sucessao": "Quem manda agora", "fim_campanha": "Fim da campanha"}.get(e["tipo"], "O dragão de Vharn")
	var t := Ui.texto(Lingua.t(tit), 34, Tema.OSSO, Tema.pixel)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	col.add_child(ui._ornamento())
	var tx := String(e["texto"])
	if e["tipo"] == "vitoria":
		tx += "\n\n" + Lingua.t(String(Vitoria.M[m.gloria["ganhou"]]["fim"]))
	var p := Ui.par(tx, 18, Tema.OSSO)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(p)
	if e["tipo"] in ["vitoria", "fim_campanha"]:
		var c := Ui.par(Lingua.t("Dia %d. Batalhas ganhas: %d. Perdidas: %d. Terras: %d.") % [m.dia(), m.vencidas, m.derrotas, Cidades.minhas(m).size()], 15, Tema.CINZA)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(c)
	var l := Ui.linha(10)
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(l)
	if not fim:
		var b := ui._botao_ouro(Lingua.t("Continuar"))
		b.pressed.connect(jan.queue_free)
		l.add_child(b)
	if e["tipo"] in ["vitoria", "fim_campanha"]:
		var v := ui._botao(Lingua.t("Voltar ao menu"))
		v.custom_minimum_size = Vector2(0, 46)
		v.pressed.connect(func() -> void:
			jan.queue_free()
			if fim:
				jogo.apagar_campanha()
			jogo.voltar_ao_menu())
		l.add_child(v)
	jan.visible = true
	jan.move_to_front()


## O cartão dos primeiros passos.
func _ver_guia(m: Mundo) -> void:
	var k := Guia.atual(m)
	_papel_guia.visible = k >= 0 and not _janela_aberta() and not jogo.mapa.mundo_todo
	if k < 0 or k == _guia_k:
		return
	_guia_k = k
	for c in _guia_col.get_children():
		c.queue_free()
	var l := Ui.linha(8)
	_guia_col.add_child(l)
	l.add_child(Ui.icone("flag-objective", 20.0))
	var t := Ui.texto(Lingua.t("Primeiros passos") + "  %d/%d" % [k + 1, Guia.P.size()], 15, Tema.OURO_TINTA, Tema.pixel)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(t)
	l.add_child(Ui.so_icone("cancel", Lingua.t("Não mostrar mais"), func() -> void:
		m.gloria["sem_guia"] = true, 24.0))
	_guia_col.add_child(Ui.par(Lingua.t(String(Guia.P[k][1])), 16, Tema.OSSO, 270.0))
	_guia_col.add_child(Ui.par(Lingua.t(String(Guia.P[k][2])), 14, Tema.CINZA, 270.0))


func _setas(ci: Control, n: int, b: Button) -> void:
	var cor := Color("ffe2a0") if b.is_hovered() or b.button_pressed else Color("d9cdb4")
	var w := 7.0
	var x0 := (ci.size.x - w * n) / 2.0
	for k in n:
		var x := x0 + k * w
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 9), Vector2(x + w, 16), Vector2(x, 23)]), cor)


func abrir_reino(aba: String) -> void:
	if not _enc.visible and jogo.mundo != null:
		cidade.fechar()
		reino.abrir(aba)


func _janela_aberta() -> bool:
	return cidade.janela.visible or reino.janela.visible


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
	for id: String in m.herois:
		var sm := sitio_da_missao(m, id)
		if sm != Vector2.INF:
			ci.draw_circle(sm * esc, 4.0, Color("1a1418"))
			ci.draw_circle(sm * esc, 2.8, Color("fff0a8"))
	if Dragao.acordado(m) and m.conhecido(m.dragao["x"], m.dragao["y"]):
		Ui.desenhar_icone(ci, "dragon-head", Rect2(Vector2(m.dragao["x"], m.dragao["y"]) * esc - Vector2(8, 8), Vector2(16, 16)), Color("ff7a4a"))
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
	reino.fechar()
	_menu.visible = false
	_ajuda.visible = false


func mostrar() -> void:
	tudo.visible = true
	_n_linhas = -1
	_guia_k = -1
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
	col.add_child(ui._rotulo(Lingua.t("Pausa"), 32, Tema.OSSO, Tema.pixel))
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
	col.add_child(ui._rotulo(Lingua.t("O mapa"), 32, Tema.OSSO, Tema.pixel))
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
			elif reino.janela.visible:
				reino.fechar()
			elif cidade.janela.visible:
				cidade.fechar()
			elif jogo.mapa.mundo_todo:
				jogo.mapa.ver_mundo(false)
			elif not _enc.visible:
				_abrir_menu(not _menu.visible)
		KEY_E:
			if not _enc.visible and not _janela_aberta():
				entrar()
		KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7:
			var k := int((ev as InputEventKey).keycode) - KEY_F1
			abrir_reino(["companhia", "terras", "saber", "leis", "reinos", "familia", "gloria"][k])
			get_viewport().set_input_as_handled()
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
	_enc_corpo.add_child(ui._rotulo(Lingua.t("%s à vista!") % Lingua.t(eles.nome), 29, Tema.MAU, Tema.pixel))
	_enc_corpo.add_child(ui._ornamento())
	var amigos := not m.em_guerra(0, eles.lado)
	var mar: bool = m.encontro.get("mar", false)
	var txt := Lingua.t("Alcançaste-os. Podes dar batalha ou deixá-los ir.") if int(m.encontro["quem"]) == 0 else Lingua.t("Apanharam-te no caminho. Se recuares, perdes alguns homens na retirada.")
	var defesa := m.encontro.has("defesa")
	if defesa:
		txt = Lingua.t("Vêm com aríete e escadas. Tens a muralha, os arqueiros em cima dela e óleo a ferver.")
	elif Dragao.e_covil(m, eles):
		txt = Lingua.t("O dragão ouviu-te chegar. Leva arqueiros, e ataca-o com lanças quando pousar.")
	elif amigos:
		txt = Lingua.t("Esta gente não te fez mal nenhum. Se a atacares, o reino dela não te perdoa: %s.") % Lingua.t(String(Mundo.REINOS[eles.lado]["nome"]))
	if defesa:
		pass
	elif mar:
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
	rec.visible = not defesa
	var auto := ui._botao(Lingua.t("Os capitães decidem"), Lingua.t("Resolve a batalha sem a jogar."))
	auto.custom_minimum_size = Vector2(0, 46)
	auto.pressed.connect(func() -> void:
		_enc.visible = false
		var antes_eu := eu.homens()
		var antes_eles := eles.homens()
		var ganhou := m.resolver_sem_batalha()
		ui._avisar((Lingua.t("Vitória! Perdeste %d homens, eles %d.") if ganhou else Lingua.t("Derrota. Perdeste %d homens, eles %d.")) % [antes_eu - eu.homens(), antes_eles - eles.homens()]))
	linha.add_child(auto)
	var lutar := ui._botao_ouro(Lingua.t("Defender") if defesa else (Lingua.t("Atacar") if amigos else Lingua.t("Dar batalha")))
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
	var s := -Comercio.soldos(eu, m) + (30 + eu.homens() if m.jurado > 0 else 0)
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
		_registar(e)
		if e["tipo"] == "chegou":
			entrar()
		if e["tipo"] in ["vitoria", "sucessao", "fim_campanha"] or e.get("grande", false):
			_grande(e)
		if e["tipo"] in ["saque", "ataque", "nova", "sismo", "vulcao", "revolta", "dragao", "vitoria"]:
			jogo.som.tocar("trompa_longe", 0.5)
	m.eventos.clear()
	if not m.encontro.is_empty() and not _enc.visible:
		jogo.som.tocar("trompa_inicio", 0.6)
		_mostrar_encontro()
	# etiqueta do rato
	var mostra := false
	var pb := mapa.por_baixo
	if not _enc.visible and not _janela_aberta() and not _menu.visible and not _ajuda.visible and not ui._opcoes.visible:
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
	_registo.visible = not _janela_aberta()
	_ver_guia(m)
	var livres := m.batedores_livres()
	_bt_bat.tooltip_text = Lingua.t("Escolhe o sítio...") if mapa.a_mandar_batedor else Lingua.t("Batedores (%d)") % livres + ": " + Lingua.t("Manda cavaleiros espreitar um sítio (tecla B, depois clica no mapa). Veem longe, mas podem ser apanhados.")
	_bt_bat.disabled = livres <= 0
	_bt_chamar.visible = not m.batedores.is_empty()
	for bt in _trilho.get_child(0).get_children():
		if bt.has_meta("q"):
			(bt.get_meta("q") as Quadro).queue_redraw()
	var eu0 := m.jogador()
	if eu0 != null:
		var sd := _saldo(m, eu0)
		_chip("ouro", "%d  (%s%d)" % [eu0.ouro, "+" if sd >= 0 else "−", absi(sd)], Tema.OSSO if sd >= 0 or eu0.ouro > -sd * 5 else Tema.CARMIM_TINTA)
		_chip("homens", str(eu0.homens()))
		_chip("navios", "%d (%d)" % [eu0.navios.size(), eu0.lugares()] if not eu0.navios.is_empty() else "")
		_chip("carga", "%d/%d" % [eu0.carregado(), eu0.porao()] if eu0.carregado() > 0 else "")
		var nt := Cidades.minhas(m).size()
		_chip("terras", str(nt) if nt > 0 else "")
		var es := Vida.estacao(m)
		_chip("estacao", Lingua.t(String(Vida.ESTACOES[es])), Tema.OSSO, ["sprout", "sun", "falling-leaf", "snowflake-1"][es])
		var tp := Vida.temperatura(m, eu0.x, eu0.y)
		_chip("temp", "%d°" % roundi(tp), Tema.OSSO if tp > 0.0 else Color("a9d4ff"))
		var ceu := m.tempo_em(eu0.x, eu0.y)
		_chip("ceu", Lingua.t(String(Mundo.TEMPOS[ceu]["nome"])) + (", " + Lingua.t("vento para %s") % PainelPovoacao.rumo(Vector2.from_angle(m.vento())) if not eu0.navios.is_empty() else ""), Tema.OSSO, CEUS.get(ceu, "sun"))
	_chip("data", Lingua.t("Dia %d · %02d:00") % [m.dia(), int(m.hora_do_dia())])
	var vels := [1.0, 3.0, 8.0]
	for i in _bt_vel.size():
		_bt_vel[i].button_pressed = is_equal_approx(mapa.velocidade, vels[i]) and not mapa.pausa
	_bt_pausa.button_pressed = mapa.pausa
	var eu := m.jogador()
	if eu == null:
		return
	_h_nome.text = Lingua.t(eu.nome)
	_h_homens.text = Lingua.t("%d homens") % eu.homens() + (" · " + Lingua.t(String(Mundo.REINOS[m.jurado]["nome"])) if m.jurado > 0 else "")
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
	_bt_entrar.visible = eu.em_pov >= 0 and not _janela_aberta()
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
			estado += "\n" + Lingua.t("%s: mais %d horas") % [Lingua.t(String(Cidades.NOMES_B[bq])), ceili(float(m.bencaos[bq]) - m.hora)]
	_h_estado.text = estado
	# o registo apaga-se sozinho
	for l2 in _registo.get_children():
		var idade := Time.get_ticks_msec() / 1000.0 - float(l2.get_meta("t", 0.0))
		if idade > 16.0:
			l2.queue_free()
		elif idade > 12.0:
			(l2 as Control).modulate.a = 1.0 - (idade - 12.0) / 4.0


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


func _chip(nome: String, txt: String, cor: Color = Tema.OSSO, ic: String = "") -> void:
	var c: HBoxContainer = _chips[nome]
	c.visible = txt != ""
	var l: Label = c.get_meta("l")
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	if ic != "" and c.get_meta("ic", "") != ic:
		c.set_meta("ic", ic)
		var q: Quadro = c.get_child(0)
		q.pintor = func(ci: Control) -> void: Ui.desenhar_icone(ci, ic, Rect2(0, 0, 20, 20), Color("a9c4dc"))
		q.queue_redraw()


## Uma tira com ícone, que se apaga sozinha. Se falar de uma terra tua, um clique leva-te lá.
func _registar(e: Dictionary) -> void:
	var lado := int(e.get("lado", 0))
	var mau: bool = lado != 0 or e["tipo"] in ["revolta", "vulcao", "sismo", "frio", "cheia"]
	var cx := PanelContainer.new()
	cx.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.09, 0.12, 0.88), Color("a8503c") if mau else Color(0.55, 0.47, 0.32, 0.7), 5, 10.0, 5.0))
	cx.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := Ui.linha(9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cx.add_child(h)
	h.add_child(Ui.icone(String(e.get("ic", EVENTOS.get(e["tipo"], "info"))), 22.0, Color("ff9a80") if mau else Tema.OURO_TINTA))
	var l := Ui.texto(String(e["texto"]), 15, Tema.OSSO, Tema.texto_medio)
	if l.get_minimum_size().x > 560.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(560, 0)
	h.add_child(l)
	var i := int(e.get("pov", -1))
	if i >= 0 and Cidades.e_tua(jogo.mundo, i):
		h.add_child(Ui.botao(Lingua.t("Ver"), func() -> void: cidade.abrir(i, true)))
	cx.set_meta("t", Time.get_ticks_msec() / 1000.0)
	_registo.add_child(cx)
	while _registo.get_child_count() > 6:
		_registo.get_child(0).free()
