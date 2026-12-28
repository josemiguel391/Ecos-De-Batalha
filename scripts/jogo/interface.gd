class_name Interface
extends CanvasLayer
## Tudo o que não é o campo: menu, instruções, painéis da batalha, ajuda e resultado.
##
## Não tem regras nenhumas. Lê o estado do campo e da batalha (campo.b) algumas vezes por segundo
## e, quando se carrega num botão, chama a função certa do Campo ou do Jogo.

const COMO_JOGAR := [
	["Clique esquerdo", "escolhe uma unidade. Arrastar escolhe várias. Duplo clique: todas do mesmo tipo."],
	["Clique direito no chão", "marchar para lá. Arrastar: põe-nas em linha, viradas para onde arrastas."],
	["Clique direito num inimigo", "atacar. Duplo clique com o direito: a correr."],
	["Shift", "junta a ordem às que já deste (ou junta mais unidades à escolha)."],
	["Z  X  C  V", "formação: linha, parede de escudos, quadrado, cunha."],
	["Q  ·  E", "postura defensiva · agressiva. Outra vez para voltar à normal."],
	["F  ·  Shift F", "atacar o inimigo mais perto (ou o que está debaixo do rato) · carregar a correr."],
	["B  ·  N", "dar a volta e atacar de flanco · recuar sem virar costas."],
	["1 a 9  ·  Tab", "escolher a unidade com esse número (outra vez: ir ter com ela) · a seguinte."],
	["T  ·  R  ·  Y", "parar · correr · arqueiros: suster ou retomar o fogo."],
	["J", "de noite: acender ou apagar as tochas."],
	["Espaço", "pausa. Podes dar ordens em pausa (menos em Marechal)."],
	["+  ·  −", "mais depressa · mais devagar."],
	["Roda do rato", "aproximar e afastar."],
	["W A S D ou setas", "mover a câmara. Também com o botão do meio do rato, ou encostando o rato às bordas do ecrã."],
	["H  ·  Esc", "esta ajuda · largar a escolha, ou abrir o menu de pausa."],
	["L  ·  O", "o códice (o que é a moral, a disciplina, as formações...) · mostrar ou esconder as ordens dadas."],
	["F1 a F10  ·  F11  ·  F12  ·  K", "feitiços, monstros e poderes dos teus companheiros · ecrã inteiro · imagens por segundo · cores da hoste aos pés."],
]

const REGRAS_DE_OURO := [
	"Quem é apanhado de lado ou por trás perde homens e moral muito mais depressa. Prende de frente, bate de flanco.",
	"Lanças paradas travam cavalaria que venha de frente. A cavalaria é para flancos, retaguardas, arqueiros e quem já foge.",
	"Quem está no alto bate mais forte e aguenta mais. A linha castanha das colinas marca onde o terreno já conta como alto.",
	"Uma unidade não luta até ao último homem: quebra quando a moral acaba. Fugas ao lado e o general caído pesam.",
	"Parede de escudos aguenta mais mas quase não anda. Quadrado não tem flancos. Cunha é para a cavalaria romper.",
	"Os ecos são sítios com memória: os dourados dão firmeza a quem lá luta, os roxos tiram-na.",
]

## O que está no códice: [título, texto]. Explica para que serve cada coisa.
const CODICE := [
	["Moral", "Muda a toda a hora durante a batalha (é a barra). É a vontade de ficar e lutar. Quando chega a zero, a unidade quebra e foge. Cai com as baixas (muito mais se vierem pelo flanco ou por trás), com cargas, quando o general cai e quando uma unidade amiga foge ao lado. Quem está a ganhar a luta aguenta melhor as suas baixas. Recupera devagar fora de combate, mais depressa perto do general."],
	["Fôlego", "É o cansaço. Correr, lutar, subir colinas e atravessar água gastam-no; descansar devolve-o. Tropas cansadas batem e defendem pior e, exaustas, perdem moral. Guarda o correr para quando conta."],
	["Disciplina", "Não muda durante a batalha: é um número de 0 a 100 que diz quão treinada é a tropa. É o treino: quão bem a unidade cumpre ordens. Tropas disciplinadas reagem mais depressa, viram-se e mudam de formação sem se desfazer, sentem menos os sustos e voltam a formar depois de fugir. Indisciplinadas (as levas) atiram-se atrás de quem foge sem ordem e demoram a obedecer."],
	["Linha", "A formação de sempre: larga, com muita gente a lutar na frente. Boa para bater de frente, fraca dos lados e por trás."],
	["Parede de escudos", "Escudos juntos: aguenta muito mais de frente e protege das flechas, mas quase não anda e bate menos. Para segurar um sítio."],
	["Quadrado", "Todos virados para fora: deixa de ter flancos e retaguarda e trava cavalaria. Bate pouco e mal se mexe. Para não ser cercado."],
	["Cunha", "Ponta de lança para a cavalaria: a carga rompe muito mais, mas depois do choque defende pior. Usa-a contra o flanco ou contra quem já vacila."],
	["Postura defensiva", "Aguentam o sítio: defendem melhor parados, não perseguem ninguém e não saem da linha nem para ir atrás de quem foge."],
	["Postura normal", "Fazem o que lhes mandas e respondem a quem os ataca."],
	["Postura agressiva", "Batem mais forte e atiram-se sozinhos ao inimigo que estiver perto, mas defendem pior. Boa para quem tem de ganhar terreno."],
	["Flancos e retaguarda", "O mais importante do jogo. Prende o inimigo de frente com uma unidade e bate-lhe de lado ou por trás com outra: quebra em segundos."],
]

var jogo: Jogo
var campo: Campo
var raiz: Control

var _menu: Control
var _treino: PanelContainer
var _cartoes_campo: Array[Button] = []
var _botoes_dif: Array[Button] = []
var _txt_dif: Label
var _cronica: VBoxContainer
var _instr: Control
var _instr_corpo: VBoxContainer
var _hud: Control
var _nome_campo: Label
var _balanca: Quadro
var _relogio: Label
var _botoes_vel: Array[Button] = []
var _bt_pausa: Button
var _registo: VBoxContainer
var _ordens: PanelContainer
var _poderes: HBoxContainer               ## os retratos de quem tem um poder para usar
var _aulas: Aulas
var _ordens_lista: VBoxContainer
var _codice: Control
var _painel: PanelContainer
var _p_icone: Quadro
var _p_nome: Label
var _p_sub: Label
var _p_barras: Quadro
var _p_estados: HFlowContainer
var _p_desc: Label
var _p_ordens: VBoxContainer
var _bt_form: Array[Button] = []
var _bt_post: Array[Button] = []
var _bt_parar: Button
var _bt_correr: Button
var _bt_fogo: Button
var _bt_tochas: Button
var _p_vets: HBoxContainer              ## os veteranos da unidade escolhida
var _plantel: HBoxContainer
var _cartoes := {}                ## id da unidade -> Quadro
var _pilula: PanelContainer
var _pilula_txt: Label
var _aviso: Label
var _aviso_t := 0.0
var _dica: PanelContainer
var _dica_txt: Label
var _ajuda: Control
var _pausa_menu: Control
var _opcoes: Control
var painel_mapa: PainelMapa
var _bt_continuar: Button
var _bt_recomecar: Button
var _fim: Control
var _fim_corpo: VBoxContainer
var _bt_resultado: Button
var _prox := 0.0
var _medidor: Label
var _prox_medidor := 0.0
var _unidade_painel: Unidade = null
var _varias: Array[Unidade] = []
var _estados_vistos := ""
var _cx_estado := {}
var _cx_cartao: Array[StyleBox] = []


## A interface foi desenhada para 1440 x 810. Num ecrã muito maior cresce tudo de meio em meio
## (cada ponto do desenho tem 2 pixéis, e assim fica com 3, 4 ou 5 certos). Num mais pequeno
## encolhe só a interface, para nenhuma janela ficar com um bocado de fora.
func _caber_no_ecra() -> void:
	var w := get_window()
	var cabe := minf(w.size.x / 1384.0, w.size.y / 784.0)
	var f := maxf(1.0, floorf(cabe * 2.0) / 2.0)
	if not is_equal_approx(w.content_scale_factor, f):
		w.content_scale_factor = f
	var e := clampf(cabe, 0.5, 1.0)
	raiz.set_anchors_preset(Control.PRESET_TOP_LEFT)
	raiz.scale = Vector2(e, e)
	raiz.size = Vector2(w.size) / f / e
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if e >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	w.oversampling_override = 0.0 if e >= 1.0 else e


func ligar(o_jogo: Jogo, o_campo: Campo) -> void:
	jogo = o_jogo
	campo = o_campo
	Tema.usar("cronica")
	raiz = Control.new()
	raiz.theme = Tema.tema_de("cronica")
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	get_window().size_changed.connect(_caber_no_ecra)
	_caber_no_ecra()
	_fazer_menu()
	_fazer_opcoes()
	Tema.usar("salao")
	_cx_estado = {
		"bom": Tema.caixa(Color(Tema.BOM, 0.16), Color(Tema.BOM, 0.5), 9, 8.0, 1.0),
		"aviso": Tema.caixa(Color(Tema.AVISO, 0.16), Color(Tema.AVISO, 0.5), 9, 8.0, 1.0),
		"mau": Tema.caixa(Color(Tema.MAU, 0.18), Color(Tema.MAU, 0.55), 9, 8.0, 1.0),
		"": Tema.caixa(Color(Tema.OSSO, 0.08), Color(Tema.OSSO, 0.3), 9, 8.0, 1.0),
	}
	_cx_cartao = [
		Tema.placa("normal", 0.0, 0.0),
		Tema.placa("escolhido", 0.0, 0.0),
		Tema.placa("principal", 0.0, 0.0),
	]
	_fazer_instrucoes()
	_fazer_hud()
	_fazer_ajuda()
	_fazer_menu_pausa()
	_fazer_codice()
	_fazer_fim()
	for c: Control in [_hud, _pilula, _aviso, _dica, _bt_resultado]:
		c.theme = Tema.tema_de("salao")
	Tema.usar("cronica")
	painel_mapa = PainelMapa.new()
	add_child(painel_mapa)
	painel_mapa.fazer(self, jogo)
	campo.aviso.connect(_registar)
	campo.recusado.connect(_avisar)
	campo.pediu.connect(_pedido)
	campo.ordem_dada.connect(_registar_ordem)
	campo.selecao_mudou.connect(_atualizar_painel)
	_esconder_tudo()


# ---------- pequenas ajudas para montar painéis ----------

func _rotulo(txt: String, tam: int = 15, cor: Color = Tema.OSSO, fonte: Font = null) -> Label:
	return Ui.texto(txt, tam, cor, fonte)


func _paragrafo(txt: String, tam: int = 15, cor: Color = Tema.CLARO) -> Label:
	var l := _rotulo(txt, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _cabecalho(txt: String) -> Label:
	return _rotulo(txt, 20, Tema.OURO_TINTA, Tema.pixel)


## Um risco dourado com um losango ao meio, para pôr debaixo dos títulos.
func _ornamento(largura: float = 0.0) -> Control:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(largura, 12)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.pintor = func(ci: Control) -> void:
		var w := ci.size.x
		var y := 6.0
		var ouro := Tema.RISCO
		ci.draw_rect(Rect2(0, y - 1.0, w / 2.0 - 10.0, 2.0), ouro)
		ci.draw_rect(Rect2(w / 2.0 + 10.0, y - 1.0, w / 2.0 - 10.0, 2.0), ouro)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0, y - 6.0), Vector2(w / 2.0 + 6.0, y), Vector2(w / 2.0, y + 6.0), Vector2(w / 2.0 - 6.0, y)]), Tema.CARMIM)
		ci.draw_polyline(PackedVector2Array([Vector2(w / 2.0, y - 6.0), Vector2(w / 2.0 + 6.0, y), Vector2(w / 2.0, y + 6.0), Vector2(w / 2.0 - 6.0, y), Vector2(w / 2.0, y - 6.0)]), ouro, 2.0)
	return q


func _botao(txt: String, dica: String = "", alternar: bool = false) -> Button:
	var b := Button.new()
	b.text = txt
	b.tooltip_text = dica
	b.toggle_mode = alternar
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(jogo.som.tocar.bind("clique", 0.55, 1.0))
	return b


## Botão de ordem, com a tecla escrita num canto.
func _botao_tecla(txt: String, tecla: String, dica: String, alternar: bool) -> Button:
	var b := _botao(txt, dica, alternar)
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if tecla != "":
		var k := _rotulo(tecla, 11 if tecla.length() < 3 else 9, Tema.CINZA, Tema.texto)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		k.position = Vector2(-13 if tecla.length() < 3 else -20, 1)
		b.add_child(k)
	return b


func _botao_ouro(txt: String) -> Button:
	var b := _botao(txt)
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_stylebox_override("normal", Tema.placa("principal", 24.0, 8.0))
	b.add_theme_stylebox_override("hover", Tema.placa("principal", 24.0, 8.0))
	b.add_theme_stylebox_override("pressed", Tema.placa("escolhido", 24.0, 8.0))
	b.add_theme_font_override("font", Tema.pixel)
	b.add_theme_font_size_override("font_size", Tema.corpo(21, Tema.pixel))
	for c in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(c, Tema.BT[4])
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


func _solto(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _espaco(expande: bool = true, tamanho: float = 0.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expande:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(tamanho, tamanho)
	return c


func _cortina(alfa: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.05, 0.03, 0.03, alfa)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Um painel ao centro do ecrã, por cima de uma cortina escura. Devolve [tudo, coluna onde pôr o conteúdo].
func _janela(largura: float, alfa: float) -> Array:
	var tudo := Control.new()
	tudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tudo.theme = Tema.tema_de(Tema.estilo)
	tudo.add_child(_cortina(alfa))
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tudo.add_child(centro)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.papel(14.0, 10.0))
	p.custom_minimum_size = Vector2(largura, 0)
	centro.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	p.add_child(col)
	raiz.add_child(tudo)
	return [tudo, col]


func _grelha_teclas(linhas: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	for l: Array in linhas:
		g.add_child(_rotulo(Lingua.t(l[0]), 14, Tema.OURO_TINTA, Tema.texto_forte))
		var d := _paragrafo(Lingua.t(l[1]), 14)
		d.custom_minimum_size = Vector2(430, 0)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(d)
	return g


func _esconder_tudo() -> void:
	if painel_mapa != null:
		painel_mapa.esconder()
	for c: Control in [_menu, _instr, _hud, _ajuda, _codice, _pausa_menu, _opcoes, _fim, _bt_resultado, _pilula, _aviso, _dica]:
		c.visible = false


# ---------- menu ----------

func _fazer_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_menu)
	_menu.add_child(_cortina(0.2))
	# mais escuro do lado esquerdo, para o texto se ler; à direita vê-se a batalha a decorrer
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.8])
	g.colors = PackedColorArray([Color(0.05, 0.03, 0.03, 0.85), Color(0.05, 0.03, 0.03, 0.6), Color(0.05, 0.03, 0.03, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var sombra := TextureRect.new()
	sombra.texture = gt
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(sombra)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	margem.custom_minimum_size = Vector2(640, 0)
	margem.add_theme_constant_override("margin_left", 40)
	margem.add_theme_constant_override("margin_top", 22)
	margem.add_theme_constant_override("margin_bottom", 22)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(margem)
	var folha := PanelContainer.new()
	folha.add_theme_stylebox_override("panel", Tema.papel(10.0, 6.0))
	folha.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margem.add_child(folha)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.add_child(col)

	var nome := Lingua.t("Ecos de Batalha")
	var lt := Ui.linha(4)
	lt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lt.add_child(Ui.inicial(nome.left(1), 1))
	var titulo := _rotulo(nome.substr(1), 50, Tema.OSSO, Tema.letreiro)
	titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lt.add_child(titulo)
	col.add_child(lt)
	col.add_child(_ornamento())
	var pc := _paragrafo(Lingua.t("Dois continentes, oito reinos e um mar de piratas. Começas com dez companheiros e uma bolsa pequena: aceita trabalhos, comercia, junta gente, compra navios e serve um reino, ou nenhum."), 17, Tema.CLARO)
	pc.custom_minimum_size = Vector2(560, 0)
	col.add_child(pc)
	col.add_child(_espaco(false, 4))
	col.add_child(_cabecalho(Lingua.t("Dificuldade")))
	var linha_d := HBoxContainer.new()
	linha_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(linha_d)
	var grupo_d := ButtonGroup.new()
	for i in Cenarios.DIFICULDADES.size():
		var d: Dictionary = Cenarios.DIFICULDADES[i]
		var bd := _botao(Lingua.t(String(d["nome"])), "", true)
		bd.button_group = grupo_d
		bd.custom_minimum_size = Vector2(120, 36)
		bd.pressed.connect(func() -> void: jogo.escolher_dificuldade(i))
		linha_d.add_child(bd)
		_botoes_dif.append(bd)
	_txt_dif = _paragrafo("", 15, Tema.CLARO)
	_txt_dif.custom_minimum_size = Vector2(560, 44)
	col.add_child(_txt_dif)

	var lc := HBoxContainer.new()
	lc.add_theme_constant_override("separation", 10)
	col.add_child(lc)
	var nova := _botao_ouro(Lingua.t("Nova campanha"))
	nova.custom_minimum_size = Vector2(230, 54)
	nova.pressed.connect(func() -> void:
		# havendo uma campanha guardada, pede-se um segundo clique
		if jogo.mundo != null and not nova.has_meta("certeza"):
			nova.set_meta("certeza", true)
			nova.text = Lingua.t("Apagar a guardada?")
			return
		var pv := PainelVidas.new()
		pv.abrir(self, jogo))
	_menu.visibility_changed.connect(func() -> void:
		nova.remove_meta("certeza")
		nova.text = Lingua.t("Nova campanha"))
	lc.add_child(nova)
	_bt_continuar = _botao(Lingua.t("Continuar"))
	_bt_continuar.custom_minimum_size = Vector2(0, 54)
	_bt_continuar.pressed.connect(func() -> void: jogo.continuar_campanha())
	lc.add_child(_bt_continuar)
	col.add_child(_ornamento())
	# as batalhas soltas ficam num papel à parte, que só se abre quando se pede: quem chega vê primeiro a campanha
	_treino = PanelContainer.new()
	_treino.add_theme_stylebox_override("panel", Tema.papel(12.0, 8.0))
	_treino.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_treino.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_treino.offset_left = -30.0
	_treino.offset_right = -30.0
	_treino.offset_top = 22.0
	_treino.custom_minimum_size = Vector2(610, 0)
	_treino.visible = false
	_menu.add_child(_treino)
	var ct := VBoxContainer.new()
	ct.add_theme_constant_override("separation", 6)
	_treino.add_child(ct)
	ct.add_child(_rotulo(Lingua.t("Batalhas soltas, para treinar"), 24, Tema.OSSO, Tema.pixel))
	ct.add_child(_ornamento())

	ct.add_child(_cabecalho(Lingua.t("Campo")))
	var grupo := ButtonGroup.new()
	for i in Cenarios.LISTA.size():
		var cen: Dictionary = Cenarios.LISTA[i]
		var b := _botao("", "", true)
		b.button_group = grupo
		b.custom_minimum_size = Vector2(560, 62)
		b.add_theme_stylebox_override("normal", Tema.cartao("", 0.0, 0.0))
		b.add_theme_stylebox_override("hover", Tema.cartao("sim", 0.0, 0.0))
		var escolhido := Tema.placa("hover", 0.0, 0.0)
		b.add_theme_stylebox_override("pressed", escolhido)
		b.add_theme_stylebox_override("hover_pressed", escolhido)
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.add_theme_constant_override("margin_left", 16)
		m.add_theme_constant_override("margin_right", 16)
		m.add_theme_constant_override("margin_top", 5)
		m.add_theme_constant_override("margin_bottom", 4)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(v)
		var linha := HBoxContainer.new()
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(linha)
		linha.add_child(_rotulo(Lingua.t(String(cen["nome"])), 20, Tema.OSSO, Tema.pixel))
		linha.add_child(_espaco())
		linha.add_child(_rotulo(Lingua.t("%s · %d contra %d") % [Lingua.t(String(cen["tipo"])), Cenarios.homens_de(cen, 0), Cenarios.homens_de(cen, 1)], 14, Tema.CARMIM_TINTA, Tema.texto_forte))
		var r := _paragrafo(Lingua.t(String(cen["resumo"])), 14, Tema.CLARO)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
		b.pressed.connect(func() -> void: jogo.escolher_campo(i))
		ct.add_child(b)
		_cartoes_campo.append(b)

	var entrar := _botao_ouro(Lingua.t("Entrar em batalha"))
	entrar.custom_minimum_size = Vector2(300, 50)
	entrar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	entrar.pressed.connect(func() -> void: jogo.ver_instrucoes())
	var linha_e := HBoxContainer.new()
	linha_e.add_theme_constant_override("separation", 14)
	linha_e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_e.add_child(entrar)
	ct.add_child(linha_e)

	ct.add_child(_espaco(false, 6))
	_cronica = VBoxContainer.new()
	_cronica.add_theme_constant_override("separation", 2)
	_cronica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ct.add_child(_cronica)
	var linha_f := HBoxContainer.new()
	linha_f.add_theme_constant_override("separation", 10)
	linha_f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(linha_f)
	var tr := _botao(Lingua.t("Batalhas soltas"))
	tr.custom_minimum_size = Vector2(0, 38)
	tr.pressed.connect(func() -> void: _treino.visible = not _treino.visible)
	linha_f.add_child(tr)
	var opc := _botao(Lingua.t("Opções"))
	opc.size_flags_vertical = Control.SIZE_SHRINK_END
	opc.custom_minimum_size = Vector2(0, 38)
	opc.pressed.connect(func() -> void: abrir_opcoes())
	linha_f.add_child(opc)
	var sair := _botao(Lingua.t("Sair do jogo"))
	sair.size_flags_vertical = Control.SIZE_SHRINK_END
	sair.custom_minimum_size = Vector2(0, 38)
	sair.pressed.connect(func() -> void: get_tree().quit())
	linha_f.add_child(sair)

	col.add_child(_rotulo("v" + String(ProjectSettings.get_setting("application/config/version", "")), 12, Tema.CINZA))


func mostrar_menu() -> void:
	Tema.usar("cronica")
	_esconder_tudo()
	_menu.visible = true
	_bt_continuar.visible = jogo.mundo != null
	if jogo.mundo != null:
		_bt_continuar.text = Lingua.t("Continuar · dia %d") % jogo.mundo.dia()
	for i in _cartoes_campo.size():
		_cartoes_campo[i].set_pressed_no_signal(i == jogo.cen_i)
	for i in _botoes_dif.size():
		_botoes_dif[i].set_pressed_no_signal(i == jogo.dif_i)
	_txt_dif.text = Lingua.t(String(Cenarios.DIFICULDADES[jogo.dif_i]["descricao"]))
	for c in _cronica.get_children():
		c.queue_free()
	if not jogo.cronica.is_empty():
		_cronica.add_child(_cabecalho(Lingua.t("Crónica")))
		var n := jogo.cronica.size()
		for k in range(n - 1, maxi(-1, n - 3), -1):
			var r: Dictionary = jogo.cronica[k]
			var linha := HBoxContainer.new()
			linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ganhou: bool = r.get("vitoria", false)
			linha.add_child(_rotulo(Lingua.t("Vitória") if ganhou else Lingua.t("Derrota"), 14, Tema.BOM if ganhou else Tema.MAU, Tema.texto_forte))
			linha.add_child(_rotulo(Lingua.t("%s · %s · %s · perdeste %d, eles %d") % [Lingua.t(String(r.get("nome", ""))), Lingua.t(String(r.get("dif", ""))),
				_relogio_txt(float(r.get("duracao", 0.0))), int(r.get("perdas_a", 0)), int(r.get("perdas_b", 0))], 14, Tema.CLARO))
			_cronica.add_child(linha)



# ---------- instruções antes da batalha ----------

func _fazer_instrucoes() -> void:
	var j := _janela(780.0, 0.5)
	_instr = j[0]
	_instr_corpo = j[1]


func mostrar_instrucoes() -> void:
	Tema.usar("salao")
	_esconder_tudo()
	_hud.visible = true
	_instr.visible = true
	_preparar_hud()
	for c in _instr_corpo.get_children():
		c.queue_free()
	var cen := campo.cen
	var dif: Dictionary = campo.b.dif
	_instr_corpo.add_child(_rotulo("%s · %s" % [Lingua.t(String(cen["tipo"])), Lingua.t(String(dif["nome"]))], 14, Tema.OURO_TINTA, Tema.texto_forte))
	_instr_corpo.add_child(_rotulo(Lingua.t(String(cen["nome"])), 32, Tema.OSSO, Tema.pixel))
	_instr_corpo.add_child(_ornamento())
	_instr_corpo.add_child(_paragrafo(Lingua.t(String(cen["intro"])), 16, Tema.OSSO))
	var dica := PanelContainer.new()
	var cx := Tema.cartao("sim", 16.0, 10.0)
	dica.add_theme_stylebox_override("panel", cx)
	dica.add_child(_paragrafo(Lingua.t(String(cen["dica"])), 15, Tema.OSSO))
	_instr_corpo.add_child(dica)
	for e in campo.b.terreno.ecos:
		if e["cronica"]:
			var meu: bool = int(e["lado"]) == 0
			_instr_corpo.add_child(_paragrafo(Lingua.t("Eco da tua última batalha aqui: «%s». %s") % [Lingua.t(String(e["nome"])), Lingua.t(String(e["desc"]))], 14, Tema.BOM if meu else Tema.MAU))
	_instr_corpo.add_child(_cabecalho(Lingua.t("Como se joga")))
	_instr_corpo.add_child(_grelha_teclas(COMO_JOGAR.slice(0, 7)))
	var ordens_em_pausa: bool = dif["ordens_em_pausa"]
	_instr_corpo.add_child(_paragrafo(Lingua.t("Podes olhar para o campo e dar as primeiras ordens antes de começar. A batalha arranca quando carregares em Espaço.")
		if ordens_em_pausa else Lingua.t("Em Marechal a batalha arranca logo e não se dão ordens em pausa."), 14, Tema.CINZA))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var voltar := _botao(Lingua.t("Voltar"))
	voltar.custom_minimum_size = Vector2(110, 46)
	voltar.pressed.connect(func() -> void: jogo.voltar_ao_menu())
	linha.add_child(voltar)
	var ir := _botao_ouro(Lingua.t("Ver o campo") if ordens_em_pausa else Lingua.t("Começar a batalha"))
	ir.custom_minimum_size = Vector2(230, 46)
	ir.pressed.connect(func() -> void: jogo.fechar_instrucoes())
	linha.add_child(ir)
	_instr_corpo.add_child(linha)


## "nova" = acabou de ser montada outra batalha (é preciso refazer os cartões das unidades).
func mostrar_mapa() -> void:
	Tema.usar("cronica")
	_esconder_tudo()
	painel_mapa.mostrar()


## O discurso: três cartas com uma frase; escolhe-se uma, e a hoste responde.
var _discurso: PanelContainer
func _fazer_discurso() -> void:
	if _discurso != null:
		_discurso.queue_free()
	_discurso = PanelContainer.new()
	_discurso.theme = Tema.tema_de("salao")
	_discurso.add_theme_stylebox_override("panel", Tema.cartao("", 14.0, 10.0))
	_discurso.visible = false
	raiz.add_child(_discurso)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_discurso.add_child(v)
	# à direita, por baixo das ordens: assim não tapa o campo onde se dão as primeiras ordens
	v.add_child(_rotulo(Lingua.t("O que dizes à tua gente?"), 19, Tema.OSSO, Tema.pixel))
	for id in Discurso.escolhas(campo.b):
		var f: Dictionary = Discurso.FALAS[id]
		var bt := _botao(Lingua.t(String(f["nome"])), Lingua.t(String(f["efeito"])))
		bt.custom_minimum_size = Vector2(290, 34)
		bt.pressed.connect(func() -> void:
			Discurso.dizer(campo.b, id)
			campo.bradar(0)
			_discurso.visible = false)
		v.add_child(bt)
		var fr := _paragrafo(Lingua.t(String(f["frase"])) + " " + Lingua.t(String(f["efeito"])), 14, Tema.CLARO)
		fr.custom_minimum_size = Vector2(290, 0)
		v.add_child(fr)


func mostrar_batalha(nova: bool) -> void:
	Tema.usar("salao")
	_esconder_tudo()
	_hud.visible = true
	if nova:
		_preparar_hud()
		_fazer_discurso()
	_atualizar_painel()


# ---------- painéis da batalha ----------

func _fazer_hud() -> void:
	var m := MarginContainer.new()
	_hud = m
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(lado, 12)
	raiz.add_child(m)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)

	# barra de cima
	var barra := PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.vidro(14.0, 4.0))
	col.add_child(barra)
	var hb := HBoxContainer.new()
	barra.add_child(hb)
	_nome_campo = _rotulo("", 20, Tema.OSSO, Tema.pixel)
	_nome_campo.custom_minimum_size = Vector2(0, 0)
	hb.add_child(_nome_campo)
	hb.add_child(_espaco())
	_balanca = Quadro.new()
	_balanca.custom_minimum_size = Vector2(380, 30)
	_balanca.pintor = _pintar_balanca
	_balanca.tooltip_text = Lingua.t("Homens de pé e em ordem em cada hoste. Uma hoste debanda quando lhe resta menos de um quarto.")
	hb.add_child(_balanca)
	hb.add_child(_espaco())
	_relogio = _rotulo("0:00", 17, Tema.CLARO, Tema.texto_forte)
	_relogio.custom_minimum_size = Vector2(48, 0)
	_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(_relogio)
	var grupo := ButtonGroup.new()
	var vels := [["½", 0.5], ["1×", 1.0], ["2×", 2.0], ["4×", 4.0]]
	for i in vels.size():
		var v: Array = vels[i]
		var bv := _botao(String(v[0]), Lingua.t("Velocidade (tecla %d)") % (i + 1), true)
		bv.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
		bv.button_group = grupo
		bv.custom_minimum_size = Vector2(38, 30)
		var vel: float = v[1]
		bv.pressed.connect(func() -> void: campo.por_velocidade(vel))
		hb.add_child(bv)
		_botoes_vel.append(bv)
	_bt_pausa = _botao(Lingua.t("Pausa"), Lingua.t("Espaço"), true)
	_bt_pausa.custom_minimum_size = Vector2(80, 30)
	_bt_pausa.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
	_bt_pausa.pressed.connect(func() -> void: campo.alternar_pausa())
	hb.add_child(_bt_pausa)
	var bt_livro := _botao(Lingua.t("Livro"), Lingua.t("O que é a moral, o fôlego, a disciplina, as formações e as posturas (L)"))
	bt_livro.custom_minimum_size = Vector2(0, 30)
	bt_livro.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
	bt_livro.pressed.connect(func() -> void: _pedido("codice"))
	hb.add_child(bt_livro)
	var bt_ajuda := _botao("?", Lingua.t("Ajuda (H)"))
	bt_ajuda.custom_minimum_size = Vector2(32, 30)
	bt_ajuda.pressed.connect(func() -> void: _pedido("ajuda"))
	hb.add_child(bt_ajuda)
	var bt_menu := _botao(Lingua.t("Menu"), "Esc")
	bt_menu.add_theme_font_size_override("font_size", Tema.corpo(16, Tema.pixel))
	bt_menu.custom_minimum_size = Vector2(0, 30)
	bt_menu.pressed.connect(func() -> void: _abrir_menu_pausa(true))
	hb.add_child(bt_menu)

	# meio: registo do que vai acontecendo, à esquerda
	var meio := HBoxContainer.new()
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	_registo = VBoxContainer.new()
	_registo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registo.add_theme_constant_override("separation", 1)
	meio.add_child(_registo)
	meio.add_child(_espaco())
	# à direita: as ordens que já foram dadas
	_ordens = PanelContainer.new()
	_ordens.add_theme_stylebox_override("panel", Tema.vidro(12.0, 8.0))
	_ordens.custom_minimum_size = Vector2(330, 0)
	_ordens.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_ordens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(_ordens)
	var oc := VBoxContainer.new()
	oc.add_theme_constant_override("separation", 2)
	_ordens.add_child(oc)
	var cab_o := HBoxContainer.new()
	cab_o.add_child(_rotulo(Lingua.t("Ordens dadas"), 20, Tema.CARMIM_TINTA, Tema.pixel))
	cab_o.add_child(_espaco())
	cab_o.add_child(_rotulo(Lingua.t("O esconde"), 12, Tema.CINZA))
	oc.add_child(cab_o)
	_ordens_lista = VBoxContainer.new()
	_ordens_lista.add_theme_constant_override("separation", 1)
	oc.add_child(_ordens_lista)
	_ordens_lista.add_child(_paragrafo(Lingua.t("Ainda não deste ordens."), 13, Tema.CINZA))

	# em baixo: painel da escolha à esquerda, cartões das unidades à direita
	var baixo := HBoxContainer.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(baixo)
	_painel = PanelContainer.new()
	_painel.custom_minimum_size = Vector2(440, 0)
	_painel.size_flags_vertical = Control.SIZE_SHRINK_END
	_painel.add_theme_stylebox_override("panel", Tema.vidro(16.0, 12.0))
	baixo.add_child(_painel)
	var pc := VBoxContainer.new()
	pc.add_theme_constant_override("separation", 7)
	_painel.add_child(pc)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 10)
	pc.add_child(cab)
	_p_icone = Quadro.new()
	_p_icone.custom_minimum_size = Vector2(42, 42)
	_p_icone.pintor = _pintar_icone_painel
	cab.add_child(_p_icone)
	var nomes := VBoxContainer.new()
	nomes.add_theme_constant_override("separation", -2)
	cab.add_child(nomes)
	_p_nome = _rotulo("", 20, Tema.OSSO, Tema.pixel)
	nomes.add_child(_p_nome)
	_p_sub = _rotulo("", 14, Tema.CLARO)
	nomes.add_child(_p_sub)
	_p_barras = Quadro.new()
	_p_barras.custom_minimum_size = Vector2(372, 66)
	_p_barras.pintor = _pintar_barras
	pc.add_child(_p_barras)
	_p_estados = HFlowContainer.new()
	pc.add_child(_p_estados)
	_p_vets = HBoxContainer.new()
	_p_vets.add_theme_constant_override("separation", 8)
	pc.add_child(_p_vets)
	_p_desc = _paragrafo("", 13, Tema.CINZA)
	_p_desc.visible = false
	_p_desc.custom_minimum_size = Vector2(372, 0)
	pc.add_child(_p_desc)

	_p_ordens = VBoxContainer.new()
	_p_ordens.add_theme_constant_override("separation", 5)
	pc.add_child(_p_ordens)
	var lf := HBoxContainer.new()
	lf.add_theme_constant_override("separation", 5)
	_p_ordens.add_child(lf)
	var formas := [[Lingua.t("Linha"), "Z", Lingua.t("A formação de sempre: larga, boa para bater de frente.")],
		[Lingua.t("Parede"), "X", Lingua.t("Parede de escudos: aguenta muito mais de frente e as flechas, mas quase não anda.")],
		[Lingua.t("Quadrado"), "C", Lingua.t("Todos virados para fora: não tem flancos nem retaguarda e trava cavalaria. Bate pouco e mal se mexe.")],
		[Lingua.t("Cunha"), "V", Lingua.t("Ponta de lança para a cavalaria: a carga rompe mais, mas defende pior.")]]
	for i in formas.size():
		var f: Array = formas[i]
		var bf := _botao_tecla(String(f[0]), String(f[1]), String(f[2]), true)
		bf.pressed.connect(func() -> void:
			campo.ordem_formacao(i)
			_atualizar_painel())
		lf.add_child(bf)
		_bt_form.append(bf)
	var lp := HBoxContainer.new()
	lp.add_theme_constant_override("separation", 5)
	_p_ordens.add_child(lp)
	var posturas := [[Lingua.t("Defensiva"), "Q", Unidade.DEFENSIVA, Lingua.t("Aguentam o sítio: defendem melhor parados, não perseguem ninguém e não saem da linha.")],
		[Lingua.t("Normal"), "", Unidade.NORMAL, Lingua.t("Fazem o que lhes mandas e respondem a quem os ataca.")],
		[Lingua.t("Agressiva"), "E", Unidade.AGRESSIVA, Lingua.t("Batem mais forte e atiram-se sozinhos ao inimigo que estiver perto. Defendem pior.")]]
	for p: Array in posturas:
		var bp := _botao_tecla(String(p[0]), String(p[1]), String(p[3]), true)
		var qual: int = p[2]
		bp.pressed.connect(func() -> void:
			campo.ordem_postura(qual)
			_atualizar_painel())
		lp.add_child(bp)
		_bt_post.append(bp)
	var lt := HBoxContainer.new()
	lt.add_theme_constant_override("separation", 5)
	_p_ordens.add_child(lt)
	for o: Array in [["Atacar", "F", "Vai ao inimigo mais perto, ou ao que estiver debaixo do rato.", func() -> void: campo.ordem_atacar_perto(false)],
			["Carregar", "Sh F", "O mesmo, mas a correr: o choque é maior e cansa mais.", func() -> void: campo.ordem_atacar_perto(true)],
			["Flanco", "B", "Dá a volta e entra de lado, onde dói mais.", func() -> void: campo.ordem_flanquear()],
			["Recuar", "N", "Anda para trás sem virar costas.", func() -> void: campo.ordem_recuar()]]:
		var bo := _botao_tecla(Lingua.t(String(o[0])), String(o[1]), Lingua.t(String(o[2])), false)
		bo.pressed.connect(o[3])
		lt.add_child(bo)
	var la := HBoxContainer.new()
	la.add_theme_constant_override("separation", 5)
	_p_ordens.add_child(la)
	_bt_parar = _botao_tecla(Lingua.t("Parar"), "T", Lingua.t("Largam o que estão a fazer e ficam onde estão."), false)
	_bt_parar.pressed.connect(func() -> void: campo.ordem_parar())
	la.add_child(_bt_parar)
	_bt_correr = _botao_tecla(Lingua.t("Correr"), "R", Lingua.t("Andam sempre a correr: chegam depressa mas cansados, e quem está cansado bate e aguenta pior."), true)
	_bt_correr.pressed.connect(func() -> void:
		campo.ordem_correr()
		_atualizar_painel())
	la.add_child(_bt_correr)
	_bt_fogo = _botao_tecla(Lingua.t("Suster fogo"), "Y", Lingua.t("Os arqueiros deixam de disparar até nova ordem (para poupar flechas ou não acertar nos teus)."), true)
	_bt_fogo.pressed.connect(func() -> void:
		campo.ordem_fogo()
		_atualizar_painel())
	la.add_child(_bt_fogo)
	_bt_tochas = _botao_tecla(Lingua.t("Tochas"), "J", Lingua.t("De noite: com tochas atiram e andam melhor, mas veem-se de longe. Apagadas, o inimigo só dá por eles ao pé, e quem é apanhado de surpresa perde a cabeça."), true)
	_bt_tochas.pressed.connect(func() -> void:
		campo.ordem_tochas()
		_atualizar_painel())
	la.add_child(_bt_tochas)

	baixo.add_child(_espaco())
	var dir_ := VBoxContainer.new()
	dir_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dir_.size_flags_vertical = Control.SIZE_SHRINK_END
	dir_.add_theme_constant_override("separation", 6)
	baixo.add_child(dir_)
	_poderes = HBoxContainer.new()
	_poderes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poderes.alignment = BoxContainer.ALIGNMENT_END
	_poderes.add_theme_constant_override("separation", 2)
	dir_.add_child(_poderes)
	_plantel = HBoxContainer.new()
	_plantel.alignment = BoxContainer.ALIGNMENT_END
	_plantel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plantel.size_flags_vertical = Control.SIZE_SHRINK_END
	_plantel.add_theme_constant_override("separation", 4)
	dir_.add_child(_plantel)

	# por cima: estado da pausa, avisos e a etiqueta que segue o rato
	_pilula = PanelContainer.new()
	_pilula.add_theme_stylebox_override("panel", Tema.vidro(12.0, 6.0))
	_pilula.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pilula_txt = _rotulo("", 15, Tema.CARMIM_TINTA, Tema.texto_forte)
	_pilula.add_child(_pilula_txt)
	raiz.add_child(_pilula)
	_aviso = _rotulo("", 18, Tema.MAU_VIVO, Tema.texto_extra)
	_aviso.add_theme_constant_override("outline_size", 6)
	_aviso.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.95))
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_aviso)
	_dica = PanelContainer.new()
	_dica.add_theme_stylebox_override("panel", Tema.vidro(10.0, 5.0, 6))
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica_txt = _rotulo("", 14, Tema.OSSO, Tema.texto_medio)
	_dica.add_child(_dica_txt)
	raiz.add_child(_dica)
	_aulas = Aulas.new()
	raiz.add_child(_aulas)
	_aulas.fazer(self, campo)
	_medidor = _rotulo("", 13, Tema.LUZ, Tema.texto_medio)
	_medidor.add_theme_constant_override("outline_size", 4)
	_medidor.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.9))
	_medidor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medidor.visible = false
	raiz.add_child(_medidor)
	_bt_resultado = _botao_ouro(Lingua.t("Ver o resultado"))
	_bt_resultado.pressed.connect(func() -> void:
		_fim.visible = true
		_bt_resultado.visible = false)
	raiz.add_child(_bt_resultado)


## Chamado quando começa uma batalha nova: nomes, cartões das unidades, registo limpo.
func _preparar_hud() -> void:
	_nome_campo.text = Lingua.t(String(campo.cen["nome"]))
	for c in _registo.get_children():
		c.queue_free()
	for c in _ordens_lista.get_children():
		c.queue_free()
	_ordens_lista.add_child(_paragrafo(Lingua.t("Ainda não deste ordens."), 13, Tema.CINZA))
	for c in _plantel.get_children():
		c.queue_free()
	_cartoes.clear()
	for u in campo.b.unidades:
		if u.lado != 0:
			continue
		var q := Quadro.new()
		q.custom_minimum_size = Vector2(56, 54)
		q.pintor = _pintar_cartao.bind(u.id)
		q.tooltip_text = "%s (%s)" % [u.nome, Lingua.t(u.tipo.nome)]
		q.gui_input.connect(_clique_cartao.bind(u.id))
		_plantel.add_child(q)
		_cartoes[u.id] = q
	_botoes_vel[1].set_pressed_no_signal(true)
	_aviso_t = 0.0
	for c in _poderes.get_children():
		_poderes.remove_child(c)
		c.queue_free()
	for k in campo.b.poderes.size():
		_poderes.add_child(_medalha_poder(campo.b.poderes[k], k))
	if not Opcoes.aula_feita and not campo.montra and jogo._fotos == null:
		_aulas.comecar()
	else:
		_aulas.visible = false
	_atualizar_painel()


## O retrato de um companheiro. Clicar (ou F1 a F10) usa o poder dele.
func _medalha_poder(p: Dictionary, k: int) -> Button:
	var id := String(p["id"])
	var o := Poderes.ficha(id)
	if Magia.e_um(id):
		return _medalha_feitico(p, o, k)
	if Especiais.e_um(id):
		return _medalha_bicho(id, o, k)
	var b := Ui._vazio("%s · F%d\n%s\n%s" % [Lingua.t(String(Herois.H[id]["nome"])), k + 1, Lingua.t(String(o["nome"])), Lingua.t(String(o["faz"]))], Vector2(68, 74))
	b.pressed.connect(func() -> void: usar_poder(k))
	var md := Ui.medalha(id)
	md.scale = Vector2(0.68, 0.68)
	b.add_child(md)
	var q: Quadro = b.get_meta("q")
	b.move_child(q, 1)
	q.pintor = func(ci: Control) -> void:
		var gasto := int(p["vezes"]) <= 0
		md.modulate = Color(0.4, 0.4, 0.45) if gasto else (Color(1.15, 1.12, 1.0) if b.is_hovered() else Color.WHITE)
		Ui.pintar_lacre(ci, Vector2(52, 52), "negro" if gasto else "vermelho", 2, o["ic"], 15.0, 0.0, 0.85)
		ci.draw_string_outline(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("120a08"))
		ci.draw_string(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff0cc"))
		if int(p["vezes"]) > 1:
			ci.draw_string_outline(Tema.texto_forte, Vector2(44, 14), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("120a08"))
			ci.draw_string(Tema.texto_forte, Vector2(44, 14), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd766"))
	return b


static func _tecla(k: int) -> String:
	return "F%d" % (k + 1) if k < 10 else ""


## Um feitiço dos magos: uma pedra redonda da cor dele.
func _medalha_feitico(p: Dictionary, o: Dictionary, k: int) -> Button:
	var b := Ui._vazio("%s · F%d\n%s\n%s" % [Lingua.t(String(o["nome"])), k + 1, Lingua.t(String(o["faz"])), Lingua.t("Põe o rato onde o queres e carrega na tecla.")], Vector2(68, 74))
	b.pressed.connect(func() -> void: usar_poder(k))
	var q: Quadro = b.get_meta("q")
	var cor := Color(String(o["cor"]))
	q.pintor = func(ci: Control) -> void:
		var gasto := int(p["vezes"]) <= 0
		var c := Vector2(34, 40)
		var viva := Color("6a7078") if gasto else cor
		ci.draw_circle(c, 30.0, Color("120e14"))
		ci.draw_circle(c, 28.0, Color("7a5a2a") if gasto else Color("d9a94a"))
		ci.draw_circle(c, 25.0, Color("120e14"))
		ci.draw_circle(c, 23.5, viva.darkened(0.62))
		ci.draw_circle(c + Vector2(-2, -3), 19.0, viva.darkened(0.42 if not b.is_hovered() or gasto else 0.25))
		Ui.desenhar_icone(ci, o["ic"], Rect2(c - Vector2(15, 15), Vector2(30, 30)), viva.lightened(0.55) if not gasto else Color("8a9098"))
		ci.draw_string_outline(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("120a08"))
		ci.draw_string(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff0cc"))
	return b


## Onde está a cabeça de cada monstro no primeiro quadro dele.
const CARAS := {"golem": Rect2(92, 2, 52, 52), "troll": Rect2(96, 34, 58, 58), "minotauro": Rect2(100, 0, 62, 62), "escorpiao": Rect2(98, 78, 66, 66), "leao": Rect2(92, 20, 78, 78), "grifo": Rect2(112, 26, 60, 60), "lobo": Rect2(96, 4, 62, 62), "cogumelo": Rect2(46, 38, 96, 96)}


## O ataque especial de um monstro: a cara dele, com o tempo que falta para poder outra vez.
func _medalha_bicho(id: String, o: Dictionary, k: int) -> Button:
	var b := Ui._vazio("%s · F%d\n%s\n%s" % [Lingua.t(String(o["nome"])), k + 1, Lingua.t(String(o["faz"])), Lingua.t("Põe o rato em cima do inimigo e carrega na tecla. Pode repetir-se.")], Vector2(68, 74))
	b.pressed.connect(func() -> void: usar_poder(k))
	var q: Quadro = b.get_meta("q")
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cor := Color(String(o["cor"]))
	var ch := id.trim_prefix("esp_")
	q.pintor = func(ci: Control) -> void:
		var u := Especiais.de_quem(campo.b, id) if campo.b != null else null
		var morto := u == null or u.estado != Unidade.OK
		var falta := 1.0 if morto else Especiais.descanso(campo.b, u)
		var ja := not morto and falta <= 0.0
		var r := Rect2(5, 11, 58, 58)
		var pulsa := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
		ci.draw_rect(r.grow(3.0), Color("120e14"))
		ci.draw_rect(r.grow(2.0), cor.lerp(Color.WHITE, pulsa * 0.5) if ja else Color("5a4a3a"))
		ci.draw_rect(r, cor.darkened(0.74))
		ci.draw_texture_rect_region(Mapa.tex("colossos"), r, Rect2(Vector2(0, Colossos.linha(ch) * 160) + (CARAS[ch] as Rect2).position, (CARAS[ch] as Rect2).size), Color(0.42, 0.42, 0.48) if not ja else (Color(1.15, 1.15, 1.1) if b.is_hovered() else Color.WHITE))
		if not morto and falta > 0.0:
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * falta)), Color(0.03, 0.03, 0.07, 0.55))
			var s := str(ceili(u.esp_prox - campo.b.tempo))
			ci.draw_string_outline(Tema.texto_forte, Vector2(5, 48), s, HORIZONTAL_ALIGNMENT_CENTER, 58, 22, 6, Color("120a08"))
			ci.draw_string(Tema.texto_forte, Vector2(5, 48), s, HORIZONTAL_ALIGNMENT_CENTER, 58, 22, Color("fff0cc"))
		ci.draw_string_outline(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("120a08"))
		ci.draw_string(Tema.texto_forte, Vector2(2, 14), _tecla(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff0cc"))
	return b


func usar_poder(k: int) -> void:
	var b := campo.b
	if k >= b.poderes.size() or int(b.poderes[k]["vezes"]) <= 0:
		return
	if not b.comecou:
		_avisar(Lingua.t("Espera que a batalha comece."))
		return
	var alvo: Unidade = b.unidades[campo.hover] if campo.hover >= 0 else null
	var id := String(b.poderes[k]["id"])
	if Poderes.usar(b, b.poderes[k], alvo, campo.ecra_para_mundo(campo.get_viewport().get_mouse_position())):
		if Especiais.e_um(id):
			_registar_ordem("%s: %s" % [Lingua.t(Tipos.de(id.trim_prefix("esp_")).nome), Lingua.t(String(Especiais.ficha(id)["nome"]))])
			return
		if Magia.e_um(id):
			_registar_ordem("%s: %s" % [Lingua.t("Magos"), Lingua.t(String(Magia.F[id]["nome"]))])
			return
		_registar_ordem("%s: %s" % [Lingua.t(String(Herois.H[id]["nome"])), Lingua.t(String(Poderes.P[id]["nome"]))])
	elif Especiais.e_um(id):
		var ub := Especiais.de_quem(b, id)
		_avisar(Lingua.t("Já não pode lutar.") if ub == null or ub.estado != Unidade.OK else (Lingua.t("Ainda está a descansar.") if not Especiais.pronto(b, ub) else Lingua.t("Não há ninguém ao alcance.")))
	else:
		_avisar(Lingua.t("Agora não há em quem o usar."))


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var kc := int((ev as InputEventKey).keycode)
		if kc == KEY_F12:
			_medidor.visible = not _medidor.visible
		elif kc >= KEY_F1 and kc <= KEY_F10 and _hud.visible and campo.b != null and not campo.montra:
			usar_poder(kc - KEY_F1)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if campo == null or campo.b == null:
		return
	if _medidor.visible:
		# F3: quanto custa cada imagem (para saber se o computador aguenta)
		_prox_medidor -= delta
		if _prox_medidor <= 0.0:
			_prox_medidor = 0.25
			_medidor.text = Lingua.t("%d imagens/s · regras %.1f ms · bonecos %.1f ms · desenho %.1f ms · %d bonecos à vista · zoom %d×") % [
				Engine.get_frames_per_second(), campo.custo_regras, campo.custo_bonecos, campo.custo_desenho, campo.n_desenhados, campo.zoom]
			_medidor.reset_size()
			_medidor.position = Vector2(raiz.size.x - _medidor.size.x - 16.0, raiz.size.y - 22.0 if not _hud.visible else 62.0)
	if not _hud.visible:
		return
	Tema.usar("salao")
	var b := campo.b
	var jan := raiz.size
	# etiqueta que segue o rato
	var mostra_dica := false
	if campo.hover >= 0 and not _instr.visible and not _fim.visible and not _ajuda.visible and not _pausa_menu.visible:
		var u := b.unidades[campo.hover]
		if u.estado != Unidade.FORA:
			mostra_dica = true
			var txt := Lingua.t("%s · %d homens · %s") % [u.nome, u.homens, b.palavra_moral(u)] if not u.tipo.colosso else Lingua.t("%s · vida: %d de %d") % [u.nome, u.homens, u.homens_max]
			if u.lado == 1:
				txt = Lingua.t("%s · cerca de %d · %s") % [u.nome, roundi(u.homens / 10.0) * 10, b.palavra_moral(u)]
			_dica_txt.text = txt
			var rato := raiz.get_local_mouse_position()
			_dica.reset_size()
			_dica.position = Vector2(clampf(rato.x + 18.0, 6.0, jan.x - _dica.size.x - 6.0), clampf(rato.y + 20.0, 6.0, jan.y - _dica.size.y - 6.0))
	_dica.visible = mostra_dica
	if _aviso_t > 0.0:
		_aviso_t -= delta
		_aviso.visible = _aviso_t > 0.0
		_aviso.modulate.a = clampf(_aviso_t / 0.5, 0.0, 1.0)
		_aviso.position = Vector2((jan.x - _aviso.size.x) / 2.0, 118.0)
	_prox -= delta
	if _prox > 0.0:
		return
	_prox = 0.1
	_relogio.text = _relogio_txt(b.tempo)
	_balanca.queue_redraw()
	for id: int in _cartoes:
		(_cartoes[id] as Quadro).queue_redraw()
	for bp in _poderes.get_children():
		(bp.get_meta("q") as Quadro).queue_redraw()
	_aulas.position = Vector2(14.0, 84.0)
	_aulas.modulate.a = 0.0 if _fim.visible or _ajuda.visible or _pausa_menu.visible else 1.0
	_discurso.visible = not b.comecou and b.discurso == "" and not campo.montra and not _instr.visible and not _ajuda.visible and not _pausa_menu.visible and not _aulas.visible and b.generais[0] != null
	if _discurso.visible:
		_discurso.reset_size()
		_discurso.position = Vector2(jan.x - _discurso.size.x - 14.0, 172.0)
	var vels := [0.5, 1.0, 2.0, 4.0]
	for i in _botoes_vel.size():
		_botoes_vel[i].set_pressed_no_signal(is_equal_approx(campo.velocidade, vels[i]))
	_bt_pausa.text = Lingua.t("Começar") if not b.comecou else Lingua.t("Pausa")
	_bt_pausa.set_pressed_no_signal(campo.pausa)
	# a pílula ao cimo: por começar, em pausa, acabada
	var txt_p := ""
	var com_ordens: bool = b.dif["ordens_em_pausa"]
	if _instr.visible or _fim.visible:
		txt_p = ""
	elif b.acabou:
		txt_p = Lingua.t("A batalha acabou")
	elif not b.comecou:
		txt_p = Lingua.t("Dá as primeiras ordens · Espaço para começar")
	elif campo.pausa:
		txt_p = Lingua.t("Em pausa · podes dar ordens") if com_ordens else Lingua.t("Em pausa · em Marechal não se dão ordens em pausa")
	_pilula.visible = txt_p != ""
	if txt_p != "":
		_pilula_txt.text = txt_p
		_pilula.reset_size()
		_pilula.position = Vector2((jan.x - _pilula.size.x) / 2.0, 66.0)
	_bt_resultado.position = Vector2((jan.x - _bt_resultado.size.x) / 2.0, 110.0)
	# o registo apaga-se sozinho
	for l in _registo.get_children():
		var idade := b.tempo - float(l.get_meta("t", 0.0))
		if campo.pausa:
			continue
		if idade > 16.0:
			l.queue_free()
		elif idade > 11.0:
			(l as Control).modulate.a = 1.0 - (idade - 11.0) / 5.0
	if _instr.visible and b.comecou:
		_instr.visible = false
	_refrescar_painel()


static func _relogio_txt(s: float) -> String:
	var t := int(s)
	@warning_ignore("integer_division")
	return "%d:%02d" % [t / 60, t % 60]


func _pintar_balanca(ci: Control) -> void:
	if campo == null or campo.b == null:
		return
	var b := campo.b
	var a := b.forca(0)
	var c := b.forca(1)
	var w := ci.size.x
	var h := ci.size.y
	var bw := 190.0
	var bx := (w - bw) / 2.0
	var by := h / 2.0 - 5.0
	var f := Tema.texto_forte
	var nome_a := Lingua.t(String(jogo.campo.cen["lados"][0]["nome"]))
	var nome_b := Lingua.t(String(jogo.campo.cen["lados"][1]["nome"]))
	var ta := "%s  %d" % [nome_a, a]
	var la := f.get_string_size(ta, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	ci.draw_string(f, Vector2(bx - 12.0 - la, h / 2.0 + 6.0), ta, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Tema.AZUL_TINTA)
	ci.draw_string(f, Vector2(bx + bw + 12.0, h / 2.0 + 6.0), "%d  %s" % [c, nome_b], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Tema.CARMIM_TINTA)
	var tot := maxf(1.0, float(a + c))
	ci.draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, 12.0), Tema.POCO)
	var meio := bw * a / tot
	Ui.pintar_barra(ci, Rect2(bx, by, bw, 10.0), 1.0, Tema.CARMIM)
	Ui.pintar_barra(ci, Rect2(bx, by, meio, 10.0), 1.0, Tema.AZUL)
	ci.draw_rect(Rect2(bx + bw / 2.0 - 0.5, by - 3.0, 1.0, 16.0), Color(Tema.OSSO, 0.7))


# ---------- painel da unidade escolhida ----------

## Quando a escolha muda: decide o que o painel mostra.
func _atualizar_painel() -> void:
	if campo == null or campo.b == null or _painel == null:
		return
	var b := campo.b
	_unidade_painel = null
	_varias.clear()
	for id in campo.sel:
		var u := b.unidades[id]
		if u.estado != Unidade.FORA:
			_varias.append(u)
	if _varias.size() == 1:
		_unidade_painel = _varias[0]
	elif _varias.is_empty() and campo.inspecionada >= 0:
		var ui := b.unidades[campo.inspecionada]
		if ui.estado != Unidade.FORA:
			_unidade_painel = ui
	_painel.visible = _unidade_painel != null or not _varias.is_empty()
	_refrescar_painel()


## Um veterano no painel da unidade: a cara, como lhe chamam e se ainda está de pé.
func _cartao_vet(q: Dictionary) -> Control:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 5)
	var ficha := q.duplicate()
	ficha["vivo"] = q["caiu"] != "morto"
	l.add_child(Rosto.quadro(ficha, Vector2(44, 50)))
	var n := _rotulo("%s\n%s" % [q["nome"], Lingua.t({"": "de pé", "morto": "caiu", "ferido": "ferido"}[q["caiu"]])], 14, Tema.OSSO if q["caiu"] == "" else Tema.MAU, Tema.texto_forte)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(n)
	return l


## Algumas vezes por segundo: números, barras e botões do painel.
func _refrescar_painel() -> void:
	if not _painel.visible:
		return
	var b := campo.b
	if _unidade_painel != null and _unidade_painel.estado == Unidade.FORA:
		_atualizar_painel()
		return
	var meus: Array[Unidade] = []
	for u in _varias:
		if u.lado == 0 and u.estado == Unidade.OK:
			meus.append(u)
	var um := _unidade_painel
	if um != null:
		_p_nome.text = um.nome
		var quantos := Lingua.t("%d de %d homens") % [um.homens, um.homens_max]
		if um.lado == 1:
			quantos = Lingua.t("cerca de %d homens") % (roundi(um.homens / 10.0) * 10)
		_p_sub.text = "%s · %s" % [Lingua.t(um.tipo.nome), quantos]
		_p_desc.text = Lingua.t(um.tipo.descricao)
		_p_desc.visible = false
		_p_icone.tooltip_text = Lingua.t(um.tipo.descricao)
		_p_barras.visible = true
		var lista := b.estados(um)
		var assinatura := str(um.id)
		for e in lista:
			assinatura += "|" + String(e["t"])
		for vq: Dictionary in um.vets:
			assinatura += "|" + str(vq["id"]) + String(vq["caiu"])
		if assinatura != _estados_vistos:
			_estados_vistos = assinatura
			for c in _p_estados.get_children():
				_p_estados.remove_child(c)
				c.queue_free()
			for c2 in _p_vets.get_children():
				_p_vets.remove_child(c2)
				c2.queue_free()
			_p_vets.visible = not um.vets.is_empty()
			for vq2: Dictionary in um.vets:
				_p_vets.add_child(_cartao_vet(vq2))
			for e in lista:
				var chip := PanelContainer.new()
				var tom := String(e["tom"])
				chip.add_theme_stylebox_override("panel", _cx_estado[tom])
				var cor := Tema.OSSO
				if tom == "bom":
					cor = Tema.BOM
				elif tom == "aviso":
					cor = Tema.AVISO
				elif tom == "mau":
					cor = Tema.MAU
				chip.add_child(_rotulo(String(e["t"]), 13, cor, Tema.texto_medio))
				_p_estados.add_child(chip)
		_p_estados.visible = not lista.is_empty()
	else:
		var homens := 0
		for u in _varias:
			homens += u.homens
		_p_nome.text = Lingua.t("%d unidades") % _varias.size()
		_p_sub.text = Lingua.t("%d homens ao todo") % homens
		_p_desc.visible = false
		_p_barras.visible = false
		_p_estados.visible = false
	_p_icone.queue_redraw()
	_p_barras.queue_redraw()
	_p_ordens.visible = not meus.is_empty()
	if meus.is_empty():
		return
	# o que cada botão mostra: aceso se todas as unidades escolhidas estiverem assim
	var pode := [true, false, false, false]
	var tem := [true, true, true, true]
	var post := [true, true, true]
	var corre := true
	var atira := false
	var susteve := true
	for u in meus:
		pode[1] = pode[1] or u.tipo.parede
		pode[2] = pode[2] or u.tipo.quadrado
		pode[3] = pode[3] or u.tipo.cunha
		for f in 4:
			if u.formacao != f:
				tem[f] = false
		post[0] = post[0] and u.postura == Unidade.DEFENSIVA
		post[1] = post[1] and u.postura == Unidade.NORMAL
		post[2] = post[2] and u.postura == Unidade.AGRESSIVA
		corre = corre and u.correr
		if u.atira:
			atira = true
			susteve = susteve and u.suster_fogo
	for f in 4:
		_bt_form[f].disabled = not pode[f]
		_bt_form[f].set_pressed_no_signal(tem[f] and pode[f])
	for p in 3:
		_bt_post[p].set_pressed_no_signal(post[p])
	_bt_correr.set_pressed_no_signal(corre)
	_bt_tochas.visible = b.noite > 0.5
	_bt_tochas.set_pressed_no_signal(not meus.is_empty() and meus[0].tochas)
	_bt_fogo.visible = atira
	_bt_fogo.set_pressed_no_signal(atira and susteve)


func _pintar_icone_painel(ci: Control) -> void:
	var u := _unidade_painel
	var lado := 0
	var tipo := ""
	if u != null:
		lado = u.lado
		tipo = u.tipo.chave
	elif not _varias.is_empty():
		lado = _varias[0].lado
	var eq: Dictionary = Tema.equipa(lado)
	var cx := Tema.caixa(eq["escura"], eq["clara"], 6, 0.0, 0.0)
	ci.draw_style_box(cx, Rect2(Vector2.ZERO, ci.size))
	if tipo != "":
		Icones.desenhar(ci, tipo, Vector2(6, 6), 30.0 / 24.0, Tema.LUZ)
	else:
		var f := Tema.texto_extra
		var t := str(_varias.size())
		var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		ci.draw_string(f, Vector2((ci.size.x - l) / 2.0, 29.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Tema.LUZ)


func _barra(ci: Control, y: float, nome: String, frac: float, cor: Color, direita: String) -> void:
	var f := Tema.texto_medio
	ci.draw_string(f, Vector2(0, y + 10.0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.CLARO)
	var bx := 72.0
	var bw := 170.0
	Ui.pintar_barra(ci, Rect2(bx, y + 1.0, bw, 9.0), frac, cor)
	ci.draw_string(Tema.texto_forte, Vector2(bx + bw + 10.0, y + 10.0), direita, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cor)


func _pintar_barras(ci: Control) -> void:
	var u := _unidade_painel
	if u == null or campo == null or campo.b == null:
		return
	var b := campo.b
	var palavra := b.palavra_moral(u)
	if u.lado == 1:
		# do inimigo só se sabe o que se vê de longe
		var cor_i := Tema.tom(u.moral, 55.0, 30.0)
		ci.draw_string(Tema.texto_medio, Vector2(0, 14.0), Lingua.t("Moral"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.CLARO)
		ci.draw_string(Tema.texto_forte, Vector2(62.0, 14.0), palavra, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor_i)
		return
	_barra(ci, 2.0, Lingua.t("Moral"), u.moral / 100.0, Tema.tom(u.moral, 55.0, 30.0), palavra)
	var cansaco := Lingua.t("Frescos")
	if u.folego < 35.0:
		cansaco = Lingua.t("Exaustos")
	elif u.folego < 65.0:
		cansaco = Lingua.t("Cansados")
	var direita := cansaco
	if u.atira:
		direita = Lingua.t("%s · %d flechas") % [cansaco, u.flechas]
	_barra(ci, 24.0, Lingua.t("Fôlego"), u.folego / 100.0, Tema.tom(u.folego, 65.0, 35.0), direita)
	# a disciplina não é uma barra: é o treino da tropa, um número fixo que não muda na batalha
	var d := u.tipo.disciplina
	ci.draw_string(Tema.texto_medio, Vector2(0, 56.0), Lingua.t("Disciplina"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.CLARO)
	var caixa := Rect2(72.0, 44.0, 40.0, 16.0)
	ci.draw_rect(caixa, Tema.POCO)
	ci.draw_rect(caixa.grow(-1.0), Color(Tema.AZUL_TINTA, 0.25))
	ci.draw_string(Tema.texto_forte, Vector2(caixa.position.x, 57.0), str(roundi(d * 100.0)), HORIZONTAL_ALIGNMENT_CENTER, caixa.size.x, 15, Tema.AZUL_TINTA)
	var pal := Lingua.t("Obedientes") if d >= 0.7 else (Lingua.t("Treinados") if d >= 0.5 else Lingua.t("Indisciplinados"))
	ci.draw_string(Tema.texto_forte, Vector2(122.0, 56.0), pal + Lingua.t(" · de 0 a 100, não muda em batalha"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.AZUL_TINTA)
	var motivo := b.motivo_moral(u)
	if motivo != "":
		ci.draw_string(Tema.texto_forte, Vector2(0, 76.0), Lingua.t("A moral caiu: ") + motivo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.MAU)


# ---------- cartões das unidades do jogador ----------

func _pintar_cartao(ci: Control, id: int) -> void:
	if campo == null or campo.b == null or id >= campo.b.unidades.size():
		return
	var u := campo.b.unidades[id]
	var r := Rect2(Vector2.ZERO, ci.size)
	var fora := u.estado == Unidade.FORA
	var foge := u.estado == Unidade.FUGA
	var estilo := 0
	if campo.sel.has(id):
		estilo = 1
	elif foge and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.4:
		estilo = 2
	ci.draw_style_box(_cx_cartao[estilo], r)
	var cor := Color(Tema.LUZ, 0.3) if fora else Tema.LUZ
	Icones.desenhar(ci, u.tipo.chave, Vector2((ci.size.x - 24.0) / 2.0, 5.0), 1.0, cor)
	if fora:
		ci.draw_line(Vector2(12, 10), Vector2(ci.size.x - 12, 30), Color(Tema.MAU, 0.8), 2.0)
		return
	var bx := 6.0
	var bw := ci.size.x - 12.0
	Ui.pintar_barra(ci, Rect2(bx, 34.0, bw, 5.0), float(u.homens) / u.homens_max, Tema.AZUL)
	Ui.pintar_barra(ci, Rect2(bx, 42.0, bw, 4.0), u.moral / 100.0, Tema.tom(u.moral, 55.0, 30.0))
	var num := 1
	for o in campo.b.unidades:
		if o.lado == 0 and o.id < id:
			num += 1
	ci.draw_string(Tema.texto_forte, Vector2(6, 15), str(num), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.OURO_TINTA)
	if u.em_combate:
		ci.draw_circle(Vector2(ci.size.x - 8.0, 8.0), 3.0, Tema.AVISO)


func _clique_cartao(ev: InputEvent, id: int) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var u := campo.b.unidades[id]
			if u.estado == Unidade.FORA:
				return
			campo.escolher(id, mb.shift_pressed)
			if mb.double_click:
				campo.centrar_em(u)


# ---------- registo e avisos ----------

func _registar(texto: String, lado: int) -> void:
	if campo.montra:
		return
	var l := _rotulo(texto, 15, Tema.AZUL_CLARO if lado == 0 else Tema.CARMIM_CLARO, Tema.texto_medio)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.9))
	l.set_meta("t", campo.b.tempo)
	_registo.add_child(l)
	while _registo.get_child_count() > 7:
		var velho := _registo.get_child(0)
		_registo.remove_child(velho)
		velho.queue_free()


func _avisar(texto: String) -> void:
	_aviso.text = texto
	_aviso.reset_size()
	_aviso_t = 2.6
	_aviso.visible = true


func _registar_ordem(texto: String) -> void:
	if campo.montra:
		return
	var vazio := _ordens_lista.get_child_count() == 1 and _ordens_lista.get_child(0) is Label      # o aviso de que ainda não há ordens
	if vazio:
		var c0 := _ordens_lista.get_child(0)
		_ordens_lista.remove_child(c0)
		c0.queue_free()
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	linha.add_child(_rotulo(_relogio_txt(campo.b.tempo), 13, Tema.OURO_TINTA, Tema.texto_forte))
	var t := _paragrafo(texto, 13, Tema.OSSO)
	t.custom_minimum_size = Vector2(260, 0)
	linha.add_child(t)
	_ordens_lista.add_child(linha)
	_ordens_lista.move_child(linha, 0)
	while _ordens_lista.get_child_count() > 9:
		var velho := _ordens_lista.get_child(_ordens_lista.get_child_count() - 1)
		_ordens_lista.remove_child(velho)
		velho.queue_free()


func _pedido(o_que: String) -> void:
	if o_que == "codice":
		_codice.visible = not _codice.visible
		if _codice.visible and campo.b != null and campo.b.comecou and not campo.pausa and not campo.b.acabou and bool(campo.b.dif["ordens_em_pausa"]):
			campo.pausa = true
		return
	if o_que == "ordens":
		_ordens.visible = not _ordens.visible
		return
	if o_que == "ajuda":
		_ajuda.visible = not _ajuda.visible
		if _ajuda.visible and campo.b.comecou and not campo.pausa and not campo.b.acabou and bool(campo.b.dif["ordens_em_pausa"]):
			campo.pausa = true
	elif o_que == "menu":
		if _opcoes.visible:
			_opcoes.visible = false
		elif _codice.visible:
			_codice.visible = false
		elif _ajuda.visible:
			_ajuda.visible = false
		elif _instr.visible:
			jogo.voltar_ao_menu()
		else:
			_abrir_menu_pausa(not _pausa_menu.visible)


# ---------- ajuda ----------

func _fazer_ajuda() -> void:
	var j := _janela(820.0, 0.55)
	_ajuda = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(_rotulo(Lingua.t("Como se comanda"), 32, Tema.OSSO, Tema.pixel))
	col.add_child(_ornamento())
	col.add_child(_grelha_teclas(COMO_JOGAR))
	col.add_child(_cabecalho(Lingua.t("O que decide uma batalha")))
	for r: String in REGRAS_DE_OURO:
		var p := _paragrafo("·  " + Lingua.t(r), 14, Tema.CLARO)
		p.custom_minimum_size = Vector2(740, 0)
		col.add_child(p)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var fechar := _botao_ouro(Lingua.t("Fechar"))
	fechar.custom_minimum_size = Vector2(150, 42)
	fechar.pressed.connect(func() -> void: _ajuda.visible = false)
	linha.add_child(fechar)
	col.add_child(linha)


# ---------- códice: para que serve cada coisa ----------

func _fazer_codice() -> void:
	var j := _janela(980.0, 0.55)
	_codice = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(_rotulo(Lingua.t("Códice de guerra"), 32, Tema.OSSO, Tema.pixel))
	col.add_child(_ornamento())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 8)
	col.add_child(g)
	for item: Array in CODICE:
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 0)
		caixa.add_child(_rotulo(Lingua.t(String(item[0])), 20, Tema.CARMIM_TINTA, Tema.pixel))
		var p := _paragrafo(Lingua.t(String(item[1])), 13, Tema.CLARO)
		p.custom_minimum_size = Vector2(440, 0)
		caixa.add_child(p)
		g.add_child(caixa)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var fechar := _botao_ouro(Lingua.t("Fechar"))
	fechar.custom_minimum_size = Vector2(150, 42)
	fechar.pressed.connect(func() -> void: _codice.visible = false)
	linha.add_child(fechar)
	col.add_child(linha)


# ---------- menu de pausa ----------

func _fazer_menu_pausa() -> void:
	var j := _janela(340.0, 0.5)
	_pausa_menu = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(_rotulo(Lingua.t("Pausa"), 32, Tema.OSSO, Tema.pixel))
	col.add_child(_ornamento())
	var continuar := _botao_ouro(Lingua.t("Continuar"))
	continuar.pressed.connect(func() -> void: _abrir_menu_pausa(false))
	col.add_child(continuar)
	var ajuda := _botao(Lingua.t("Como se joga"))
	ajuda.custom_minimum_size = Vector2(0, 40)
	ajuda.pressed.connect(func() -> void:
		_pausa_menu.visible = false
		_ajuda.visible = true)
	col.add_child(ajuda)
	var opc := _botao(Lingua.t("Opções"))
	opc.custom_minimum_size = Vector2(0, 40)
	opc.pressed.connect(func() -> void:
		_pausa_menu.visible = false
		abrir_opcoes())
	col.add_child(opc)
	_bt_recomecar = _botao(Lingua.t("Recomeçar esta batalha"))
	var outra := _bt_recomecar
	outra.custom_minimum_size = Vector2(0, 40)
	outra.pressed.connect(func() -> void: jogo.comecar_batalha())
	col.add_child(outra)
	var sair := _botao(Lingua.t("Voltar ao menu"))
	sair.custom_minimum_size = Vector2(0, 40)
	sair.pressed.connect(func() -> void: jogo.voltar_ao_menu())
	col.add_child(sair)


func _abrir_menu_pausa(abrir: bool) -> void:
	if jogo.estado != "batalha" and jogo.estado != "fim":
		return
	_pausa_menu.visible = abrir
	_bt_recomecar.visible = not jogo.em_campanha
	if abrir and campo.b.comecou and not campo.b.acabou:
		campo.pausa = true


# ---------- opções: língua, som, câmara e controlos ----------

func _fazer_opcoes() -> void:
	var j := _janela(1060.0, 0.6)
	_opcoes = j[0]
	var col: VBoxContainer = j[1]
	col.add_child(_rotulo(Lingua.t("Opções"), 32, Tema.OSSO, Tema.pixel))
	col.add_child(_ornamento())
	var duas := HBoxContainer.new()
	duas.add_theme_constant_override("separation", 34)
	col.add_child(duas)
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 10)
	esq.custom_minimum_size = Vector2(380, 0)
	duas.add_child(esq)
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duas.add_child(dir)

	col.add_child(_rotulo("Icons: Lorc, Delapouite and others, game-icons.net (CC BY 3.0)", 12, Tema.CINZA))
	# língua
	esq.add_child(_cabecalho(Lingua.t("Língua")))
	var linha_l := HBoxContainer.new()
	linha_l.add_theme_constant_override("separation", 8)
	esq.add_child(linha_l)
	var grupo_l := ButtonGroup.new()
	for l: String in Lingua.LINGUAS:
		var bl := _botao(String(Lingua.NOMES[l]), "", true)
		bl.button_group = grupo_l
		bl.custom_minimum_size = Vector2(150, 34)
		bl.button_pressed = Lingua.atual == l
		bl.pressed.connect(func() -> void:
			if Lingua.atual != l:
				Lingua.escolher(l)
				if jogo.estado == "menu":
					get_tree().reload_current_scene()
				else:
					_avisar(Lingua.t("A língua muda quando voltares ao menu.")))
		linha_l.add_child(bl)

	# som
	esq.add_child(_cabecalho(Lingua.t("Som")))
	Opcoes.ler()
	esq.add_child(_deslizador(Lingua.t("Volume geral"), Opcoes.vol_geral, func(v: float) -> void: Opcoes.vol_geral = v))
	esq.add_child(_deslizador(Lingua.t("Música"), Opcoes.vol_musica, func(v: float) -> void: Opcoes.vol_musica = v))
	esq.add_child(_deslizador(Lingua.t("Ambiente (vento, pássaros)"), Opcoes.vol_ambiente, func(v: float) -> void: Opcoes.vol_ambiente = v))
	esq.add_child(_deslizador(Lingua.t("Batalha (golpes, trompas, cascos)"), Opcoes.vol_efeitos, func(v: float) -> void: Opcoes.vol_efeitos = v))
	esq.add_child(_paragrafo(Lingua.t("A tecla M tira e põe o som a qualquer momento."), 13, Tema.CINZA))

	# câmara
	esq.add_child(_cabecalho(Lingua.t("Câmara")))
	var bordas := CheckBox.new()
	bordas.text = Lingua.t("Mover a câmara com o rato nas bordas do ecrã")
	bordas.button_pressed = Opcoes.rato_bordas
	bordas.add_theme_font_override("font", Tema.texto_medio)
	bordas.add_theme_font_size_override("font_size", 14)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		bordas.add_theme_color_override(k, Tema.CLARO)
	for k2 in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		bordas.add_theme_stylebox_override(k2, StyleBoxEmpty.new())
	bordas.toggled.connect(func(v: bool) -> void:
		Opcoes.rato_bordas = v
		Opcoes.gravar())
	esq.add_child(bordas)
	var ef: CheckBox = bordas.duplicate(0)
	ef.text = Lingua.t("Efeitos de luz e água (desliga se o jogo andar aos soluços)")
	ef.button_pressed = Opcoes.efeitos
	ef.toggled.connect(func(v: bool) -> void:
		Opcoes.efeitos = v
		Opcoes.gravar())
	esq.add_child(ef)
	var ab: CheckBox = bordas.duplicate(0)
	ab.text = Lingua.t("Abrandar o tempo nos grandes momentos da batalha")
	ab.button_pressed = Opcoes.abrandar
	ab.toggled.connect(func(v: bool) -> void:
		Opcoes.abrandar = v
		Opcoes.gravar())
	esq.add_child(ab)

	# controlos
	dir.add_child(_cabecalho(Lingua.t("Controlos")))
	var g := _grelha_teclas(COMO_JOGAR)
	g.add_theme_constant_override("v_separation", 4)
	for c in g.get_children():
		if c is Label and (c as Label).custom_minimum_size.x > 0.0:
			(c as Label).custom_minimum_size = Vector2(400, 0)
			(c as Label).add_theme_font_size_override("font_size", 13)
	dir.add_child(g)

	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var fechar := _botao_ouro(Lingua.t("Fechar"))
	fechar.custom_minimum_size = Vector2(150, 42)
	fechar.pressed.connect(func() -> void:
		Opcoes.gravar()
		_opcoes.visible = false)
	linha.add_child(fechar)
	col.add_child(linha)


func _deslizador(nome: String, valor: float, muda: Callable) -> Control:
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 2)
	var cima := HBoxContainer.new()
	caixa.add_child(cima)
	var r := _rotulo(nome, 14, Tema.CLARO, Tema.texto_medio)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cima.add_child(r)
	var pct := _rotulo("%d%%" % roundi(valor * 100.0), 14, Tema.OURO_TINTA, Tema.texto_forte)
	cima.add_child(pct)
	var d := HSlider.new()
	d.min_value = 0.0
	d.max_value = 1.0
	d.step = 0.05
	d.value = valor
	d.custom_minimum_size = Vector2(360, 20)
	d.add_theme_stylebox_override("slider", Tema.caixa(Tema.POCO, Tema.RISCO, 2, 0.0, 3.0))
	d.add_theme_stylebox_override("grabber_area", Tema.caixa(Tema.CARMIM, Tema.RISCO, 2, 0.0, 3.0))
	d.add_theme_stylebox_override("grabber_area_highlight", Tema.caixa(Tema.CARMIM.lightened(0.15), Tema.RISCO, 2, 0.0, 3.0))
	for g: String in ["grabber", "grabber_highlight"]:
		d.add_theme_icon_override(g, _pega())
	d.value_changed.connect(func(v: float) -> void:
		muda.call(v)
		pct.text = "%d%%" % roundi(v * 100.0))
	d.drag_ended.connect(func(_m: bool) -> void: Opcoes.gravar())
	caixa.add_child(d)
	return caixa


static var _tex_pega: ImageTexture


## A pega dos deslizadores: um botãozinho de ouro.
static func _pega() -> ImageTexture:
	if _tex_pega == null:
		var im := Image.create(18, 18, false, Image.FORMAT_RGBA8)
		for y in 18:
			for x in 18:
				var d := Vector2(x - 8.5, y - 8.5).length()
				if d < 8.6:
					var l := clampf(0.5 - (x + y - 17) * 0.045, 0.0, 1.0)
					im.set_pixel(x, y, Color("3a1f0c") if d > 7.4 else (Color("8c1430").lightened(l * 0.4) if d < 3.0 else Color("9c6a1e").lerp(Color("f8df86"), l)))
		_tex_pega = ImageTexture.create_from_image(im)
	return _tex_pega


func abrir_opcoes() -> void:
	_opcoes.move_to_front()
	_opcoes.visible = true
	if jogo.estado == "batalha" and campo.b != null and campo.b.comecou and not campo.b.acabou and not campo.pausa:
		campo.pausa = true


# ---------- fim da batalha ----------

func _fazer_fim() -> void:
	var j := _janela(700.0, 0.5)
	_fim = j[0]
	_fim_corpo = j[1]
	_guardar_estatuas(_fim, 350.0)


## Duas estátuas de pedra, uma de cada lado de uma janela da guerra. Em "estatuas" escolhe-se quem lá está.
func _guardar_estatuas(tudo: Control, meia_largura: float) -> void:
	for lado in 2:
		var t := TextureRect.new()
		t.texture = Tema.tx("estatua_cavaleiro")
		t.flip_h = lado == 1
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		var w := float(t.texture.get_width())
		var x := -meia_largura - w - 14.0 if lado == 0 else meia_largura + 14.0
		t.offset_left = x
		t.offset_right = x + w
		t.offset_top = -float(t.texture.get_height()) + 8.0
		t.offset_bottom = 8.0
		tudo.add_child(t)
		tudo.move_child(t, 1)
		tudo.set_meta("estatua_%d" % lado, t)


func _estatuas(tudo: Control, esquerda: String, direita: String, luz: Color = Color.WHITE) -> void:
	for lado in 2:
		var t: TextureRect = tudo.get_meta("estatua_%d" % lado)
		t.texture = Tema.tx("estatua_" + (esquerda if lado == 0 else direita))
		t.modulate = luz


## A palavra grande por cima de um pano: vermelho e ouro na vitória, negro na derrota.
func _estandarte(txt: String, ganhou: bool) -> Control:
	var q := Quadro.new()
	q.custom_minimum_size = Vector2(0, 92)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.pintor = func(ci: Control) -> void:
		var w := ci.size.x
		var cor := Color("7f141a") if ganhou else Color("1c1a24")
		var orla := Color("e8bd4e") if ganhou else Color("6d6779")
		for lado: float in [-1.0, 1.0]:           # as pontas dobradas para trás
			var x := w / 2.0 + lado * (w * 0.40)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 22), Vector2(x + lado * w * 0.10, 22), Vector2(x + lado * w * 0.075, 52), Vector2(x + lado * w * 0.10, 82), Vector2(x, 82)]), cor.darkened(0.4))
		var r := Rect2(w * 0.07, 8, w * 0.86, 64)
		for k in 16:                              # o pano faz pregas
			var f := 0.5 + 0.5 * sin(k * 1.35)
			ci.draw_rect(Rect2(r.position.x + r.size.x * k / 16.0, r.position.y, r.size.x / 16.0 + 1.0, r.size.y), cor.lightened(0.10 * f).darkened(0.16 * (1.0 - f)))
		ci.draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, 2)), orla)
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 6), Vector2(r.size.x, 2)), orla)
		for lado2: float in [-1.0, 1.0]:
			Ui.desenhar_icone(ci, "laurels" if ganhou else "tombstone", Rect2(w / 2.0 + lado2 * w * 0.34 - 22.0, 18, 44, 44), orla)
		var fo := Tema.pixel
		var tam := 58
		while tam > 30 and fo.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w * 0.54:
			tam -= 2
		var tw := fo.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var o := Vector2((w - tw) / 2.0, 40.0 + tam * 0.34)
		ci.draw_string(fo, o + Vector2(2, 3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.6))
		ci.draw_string(fo, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("fff0cc") if ganhou else Color("c9c4d4"))
	return q


## "d" vem do Jogo: título, texto, contas, unidades e o eco que ficou.
func mostrar_fim(d: Dictionary) -> void:
	Tema.usar("salao")
	_pausa_menu.visible = false
	_ajuda.visible = false
	_bt_resultado.visible = false
	for c in _fim_corpo.get_children():
		c.queue_free()
	var ganhou: bool = d["vitoria"]
	_estatuas(_fim, "cavaleiro" if ganhou else "morte", "cavaleiro" if ganhou else "morte", Color(1.12, 1.04, 0.9) if ganhou else Color(0.78, 0.74, 0.84))
	var campo_t := _rotulo(String(d["campo"]), 17, Tema.OURO_TINTA, Tema.texto_forte)
	campo_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fim_corpo.add_child(campo_t)
	_fim_corpo.add_child(_estandarte(String(d["titulo"]), ganhou))
	var pt := _paragrafo(String(d["texto"]), 17, Tema.OSSO)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fim_corpo.add_child(pt)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 34)
	for l: Array in d["contas"]:
		var cab: bool = l[3]
		g.add_child(_rotulo(String(l[0]), 14, Tema.CINZA if cab else Tema.CLARO))
		g.add_child(_rotulo(String(l[1]), 15, Tema.AZUL_TINTA, Tema.texto_forte))
		g.add_child(_rotulo(String(l[2]), 15, Tema.CARMIM_TINTA, Tema.texto_forte))
	_fim_corpo.add_child(g)
	_fim_corpo.add_child(_cabecalho(Lingua.t("As tuas unidades")))
	var gu := GridContainer.new()
	gu.columns = 4
	gu.add_theme_constant_override("h_separation", 18)
	gu.add_theme_constant_override("v_separation", 2)
	for u: Array in d["unidades"]:
		var mal: bool = u[2]
		gu.add_child(_rotulo(String(u[0]), 14, Tema.CLARO))
		gu.add_child(_rotulo(String(u[1]), 14, Tema.MAU if mal else Tema.OSSO, Tema.texto_forte))
	_fim_corpo.add_child(gu)
	if not (d.get("vets", []) as Array).is_empty():
		_fim_corpo.add_child(_cabecalho(Lingua.t("Os que têm nome")))
		var gv := HFlowContainer.new()
		gv.add_theme_constant_override("h_separation", 16)
		gv.add_theme_constant_override("v_separation", 6)
		_fim_corpo.add_child(gv)
		for x: Array in d["vets"]:
			var hv := HBoxContainer.new()
			hv.add_theme_constant_override("separation", 6)
			hv.add_child(Rosto.quadro(x[0], Vector2(48, 55)))
			var lv := _rotulo("%s\n%s" % [Veteranos.curto(jogo.mundo, x[0]), x[1]], 14, Tema.MAU if x[2] else Tema.OSSO, Tema.texto_forte)
			lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hv.add_child(lv)
			gv.add_child(hv)
	if String(d["eco"]) != "":
		var eco := PanelContainer.new()
		var cx := Tema.cartao("sim" if ganhou else "alerta", 16.0, 10.0)
		eco.add_theme_stylebox_override("panel", cx)
		var pe := _paragrafo(String(d["eco"]), 15, Tema.OSSO)
		pe.custom_minimum_size = Vector2(600, 0)
		eco.add_child(pe)
		_fim_corpo.add_child(eco)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	var ver := _botao(Lingua.t("Ver o campo"))
	ver.custom_minimum_size = Vector2(0, 46)
	ver.pressed.connect(func() -> void:
		_fim.visible = false
		_bt_resultado.visible = true)
	linha.add_child(ver)
	if d.get("campanha", false):
		var volta := _botao_ouro(Lingua.t("Voltar ao mapa"))
		volta.pressed.connect(func() -> void: jogo.voltar_ao_mapa())
		linha.add_child(volta)
	else:
		var menu := _botao(Lingua.t("Voltar ao menu"))
		menu.custom_minimum_size = Vector2(0, 46)
		menu.pressed.connect(func() -> void: jogo.voltar_ao_menu())
		linha.add_child(menu)
		var outra := _botao_ouro(Lingua.t("Lutar outra vez"))
		outra.pressed.connect(func() -> void: jogo.comecar_batalha())
		linha.add_child(outra)
	_fim_corpo.add_child(linha)
	_fim.visible = true
