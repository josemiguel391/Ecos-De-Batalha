class_name PainelMapa
extends Node
## Os painéis do mapa do mundo: a barra de cima (dia, hora, velocidade), a tua hoste, o que vai acontecendo,
## a etiqueta do que está debaixo do rato e a janela de quando duas hostes se encontram.
##
## Usa os pincéis da Interface (botões, papel, letras) para ficar igual ao resto do jogo.

const TECLAS := [
	["W A S D", "levar a companhia. O tempo anda enquanto ela anda, e para quando ela para."],
	["Botão direito", "ir para um sítio, para uma povoação, ou atrás de uma hoste."],
	["F", "ir atrás do inimigo à vista mais perto."],
	["G", "ir para o objetivo com a seta de ouro."],
	["E  ·  N", "entrar na povoação onde estás · de noite, acampar."],
	["Espaço  ·  1  2  3", "esperar ou parar o tempo · devagar, depressa, muito depressa."],
	["B", "mandar batedores espreitar um sítio (depois clica no mapa)."],
	["M  ·  C", "ver o mundo inteiro · pôr a câmara em cima da companhia."],
	["F1 a F9", "companhia, terras, comércio, saber, leis, reinos, família, espiões, crónica."],
	["Setas, ou bordas do ecrã", "olhar à volta sem mexer a companhia. Roda do rato: aproximar e afastar."],
	["Duplo clique numa terra tua", "governá-la de longe."],
	["H  ·  Esc", "esta ajuda · menu."],
]

## Como funciona o mundo, assunto a assunto.
const LIVRO := [
	["O tempo", "sun", "O mundo só anda quando a companhia anda, ou quando mandas esperar com o Espaço. O dia dura dez minutos e a noite cinco. Todos os dias pagas soldos e recebes rendas. O ano tem quatro estações, e no inverno a neve atrasa a marcha e as cidades precisam de lenha."],
	["Ouro e soldos", "two-coins", "Nos primeiros três dias ninguém pede soldo. Depois paga-se todos os dias. Uma companhia pequena sai barata; acima dos trinta homens, cada um custa mais. Se o ouro acabar, começam a ir-se embora. No princípio vive-se de trabalhos, biscates, despojos e das notícias que levas de terra em terra. Mais tarde vive-se de terras, feitorias e comércio. O livro de contas (F3) diz para onde foi cada moeda."],
	["Trabalhos", "scroll-quill", "Cada povoação tem papéis na parede, e muda-os de três em três dias. O papel diz para onde ir e quanto pagam. Quem foge não fica à espera: a seta aponta o último sítio onde foram vistos. Se já lá não estiverem, as cinzas dizem para onde foram, e os pastores vão contando o que veem. Volta sempre a quem te deu o trabalho para receber."],
	["Batalhas", "crossed-swords", "Uma unidade foge quando a moral acaba, não quando morrem todos. Bater de lado ou por trás assusta muito mais do que bater de frente. Lanças paradas travam cavalos. Quem está num alto aguenta mais. Quem corre cansa-se. Podes sempre deixar os capitães decidir."],
	["A tua vida", "sword-clash", "Antes de começar escolhes quem és. Por agora há duas vidas: a de mercenário, que tem história e fim, e a campanha livre. Cada dia conta um ano. Quando a tua história acaba, ou a idade chega, alguém pega na bandeira: um filho, a pessoa com quem casaste, o Vasco ou um companheiro. O mundo continua igual, e quem se retirou dá-te conselhos em Vale Fundo."],
	["Bestas", "dragon-head", "Não se compram. Nas povoações ouves falar de pegadas grandes: segue os sinais no mapa até ao covil. Lá escolhes. Para domar uma besta há três provas, diferentes para cada uma, com meio dia de intervalo. Se a matares, ficas com um troféu que ajuda a companhia para sempre. Só levas duas, e nunca duas iguais. Cada uma tem um ataque especial na barra da batalha (F1 a F10): põe o rato no inimigo e carrega. Volta ao fim de meio minuto."],
	["Protetores", "shield", "Seis capitais têm uma besta que as guarda e luta na muralha. As feridas dela ficam de uma batalha para a outra, e saram devagar. Se morrer, ficas com o troféu. Se ainda estiver viva quando a cidade cai, pode aceitar-te e passar a guardar a cidade para ti, ou recusar e lutar até ao fim. Quanto mais ferida, mais depressa aceita."],
	["Canhões e magos", "fire", "Os canhões de fogo disparam de muito longe, mas de perto não valem nada. Os magos dão-te três feitiços por batalha: meteoro, geada e raio. Vê-se no chão onde vão cair, e quem for rápido ainda sai de lá. O meteoro não escolhe lados."],
	["A Outra Margem", "world", "A leste há um terceiro continente, e só lá chegas de navio. Tem o Bosque Lilás, onde os cogumelos fazem de árvores. Tem a Mata da Penumbra, onde nunca é dia e há lanternas que andam sozinhas. Tem as Cinzas Frias, cheias de cristais, ilhas de coral, uma selva e areias de prata."],
	["De noite e à chuva", "moon", "De noite, quem leva tochas vê-se de longe. Apaga-as (J) e o inimigo só dá por ti ao pé: quem é apanhado às escuras perde a cabeça. Quando encontras alguém de noite, podes tentar uma emboscada. Também ta podem fazer a ti; cada companheiro na companhia faz um turno e torna isso mais raro. Depois da chuva há lama: os cavalos atolam-se, e quem leva armadura anda devagar."],
	["Veteranos", "broadsword", "Quem se faz notar numa batalha ganha nome. Luta à frente, dá coragem à unidade dele e apanha armas melhores do campo. Também perde olhos, orelhas e dedos, e ganha alcunha. Vê-os na primeira página do livro (F1): lá passas armas de uns para os outros e mandas limpá-las. Quando um morre, a companhia espera que digas alguma coisa."],
	["Torneios", "laurels", "De vez em quando, uma cidade amiga abre uma liça e aparece um lacre de ouro por cima dela no mapa. São três voltas: a pé, a justa e a final. Na justa, escolhe o alvo e carrega em espaço quando a marca entrar na faixa dourada. Podes ir tu, um companheiro ou um veterano."],
	["Lealdade e poderes", "hearts", "Cada companheiro tem cinco corações. Com três, usa o seu poder uma vez por batalha (F1 a F10, ou clica no retrato). Com quatro, o poder é mais forte. Com cinco, usa-o duas vezes. Ganhas corações a beber com eles, a oferecer prendas, a fazer festas e a fazer aquilo de que cada um gosta. Se um coração chegar ao fim, vão-se embora."],
	["Os reinos e as fronteiras", "crown", "As linhas tracejadas mostram onde acaba cada reino. Só se veem nas terras que já exploraste, e mudam quando uma cidade muda de mãos. Cada reino tem uma opinião sobre ti: abaixo de menos trinta, está em guerra contigo. Atacar quem não te fez mal estraga tudo."],
	["A mesa dos reis", "shaking-hands", "Os reinos também têm opiniões uns dos outros. Na página dos Reinos (F6) está a mesa: clica num escudo e depois noutro para veres o que há entre os dois e porquê. Fronteiras, insultos e terras perdidas azedam as coisas; rotas, presentes e inimigos comuns aproximam. Daí saem guerras, tréguas, comércio e alianças, e quem tem aliados chama-os. Podes sentá-los à mesa e fazer a paz, dar-lhes uma festa, ou mandar a Xica pôr um boato a correr."],
	["A estrada", "walking-boot", "Há gente à beira do caminho com um balão por cima da cabeça: chega-te a ela para falar. Quem anda na estrada também te procura, sobretudo se levares muito ouro e poucos homens. Cavalos de reserva aligeiram a marcha. Mulas carregadas e bombardas atrasam-na."],
	["A noite", "campfire", "Quando escurece, podes acampar (N). Os homens descansam e acordam com mais ânimo, e os companheiros conversam, discutem e pedem-te que escolhas. O que respondes mexe nos corações deles."],
	["Cartas", "scroll-quill", "Os reis escrevem-te. Parte o lacre e decide: aceitar, recusar, queimar, ou deixar a Xica falsificar a resposta. Uma carta sem resposta durante cinco dias ofende. Uma promessa por cumprir ofende mais."],
	["Terras tuas", "castle", "Podes ganhar uma aldeia ao serviço de um reino, ou cercar uma cidade secundária. Numa cidade tua há uma Grande Fogueira, comida, lenha, esperança e zanga. Se a esperança acabar ou a zanga encher, há revolta. Os distritos dão renda, gente e armas."],
	["Comércio", "trade", "O mundo tem vinte zonas de comércio. A riqueza corre de umas para as outras pelas setas. A tua parte cresce com feitorias, terras e navios em cada zona. Vê tudo no separador Comércio (F3)."],
	["O mar", "sailboat", "Com navios que cheguem para todos, a companhia embarca em qualquer praia. Sem navios, pede transporte num porto: levam-te a outro continente pelo preço da viagem."],
	["Saber e leis", "open-book", "Há três árvores: técnica, cultura e governo. Os pontos chegam sozinhos todos os dias. As leis mudam a vida nas tuas cidades, e uma lei assinada não se rasga."],
	["O dragão", "dragon-head", "Não acorda sozinho. Primeiro tens de vencer quinze batalhas, ter duas terras tuas, visitar os Ossos de Vharn e chegar ao dia 20. Depois há lá um corno. Só se mata no covil, e sobretudo quando pousa: lanças no chão, arqueiros sempre."],
	["Como se ganha", "laurels", "Há quatro maneiras: conquista, comércio, cultura ou três mandatos como doge. Vê como vais na primeira página da crónica (F9)."],
]

const CEUS := {"limpo": "sun", "nublado": "fog", "chuva": "heavy-rain", "trovoada": "lightning-storm", "nevoeiro": "fog", "neve": "snowing", "nevao": "snowflake-1", "cinza": "volcano", "areia": "sandstorm", "vento": "dust-cloud"}
const EVENTOS := {"chegou": "walking-boot", "saque": "fire", "ataque": "crossed-swords", "nova": "crossed-swords", "batalha": "crossed-swords", "cidade": "castle", "obra": "hammer-nails", "cerco": "catapult", "dinheiro": "coins", "trabalho": "scroll-quill", "dragao": "dragon-head", "familia": "hearts", "espia": "drama-masks", "missao": "open-book", "guerra": "crossed-swords", "paz": "shaking-hands"}

var ui: Interface
var jogo: Jogo
var tudo: Control
var _fitas: Array[Control] = []
var _astro: Quadro
var _chips := {}                     ## nome -> HBoxContainer da barra de cima
var _bt_vel: Array[Button] = []
var _bt_pausa: Button
var reino: PainelReino
var _trilho: Control
var _papel_guia: PanelContainer
var _guia_col: VBoxContainer
var _guia_k := -1
var objetivos: Array = []            ## o que tens em mãos (ver objetivos.gd), refeito cinco vezes por segundo
var cartas: PainelCartas
var cena: PainelCena
var brasao: PainelBrasao
var _escudo: Quadro
var _bt_acampar: Button
var _envelope: Button
var _reino_aqui := -2
var _faixa: VBoxContainer
var _faixa_t := 0.0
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
	tudo = Control.new()
	tudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(tudo)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(lado, 12)
	tudo.add_child(m)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)

	# em cima: três pergaminhos. À esquerda o que tens, ao meio o tempo, à direita os lacres do relógio
	var cima := Control.new()
	cima.custom_minimum_size = Vector2(0, 58)
	cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cima)
	var barra := PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.vidro(14.0, 7.0))
	barra.position = Vector2(0, 0)
	cima.add_child(barra)
	var hb := Ui.linha(14)
	barra.add_child(hb)
	for c0: Array in [["ouro", "two-coins", "Ouro, e o que entra ou sai por dia", Tema.V_OURO], ["navios", "sailboat", "Navios e lugares a bordo", Tema.V_AZUL], ["carga", "wooden-crate", "Carga que levas", Tema.V_CINZA], ["terras", "castle", "Terras tuas", Color("a8d08a")]]:
		var ch := Ui.chip(c0[1], Lingua.t(String(c0[2])), c0[3], 22.0)
		hb.add_child(ch)
		_chips[c0[0]] = ch
	var ceu := PanelContainer.new()
	ceu.add_theme_stylebox_override("panel", Tema.vidro(14.0, 7.0))
	ceu.set_anchors_preset(Control.PRESET_TOP_RIGHT)     # encostado aos lacres, para a esquerda ficar livre
	ceu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ceu.offset_left = -282.0
	ceu.offset_right = -282.0
	cima.add_child(ceu)
	var hc := Ui.linha(14)
	ceu.add_child(hc)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(54, 26)
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hc.add_child(vao)
	hc.sort_children.connect(func() -> void: _por_astro.call_deferred(vao))
	for c1: Array in [["data", "hourglass", "Dia e hora"], ["ceu", "sun", "O tempo que faz onde estás"], ["temp", "thermometer-scale", "Temperatura onde estás"], ["estacao", "sprout", "Estação do ano"]]:
		var ch1 := Ui.chip(c1[1], Lingua.t(String(c1[2])), Tema.V_CINZA)
		hc.add_child(ch1)
		_chips[c1[0]] = ch1
	_astro = Quadro.new()
	_astro.size = Vector2(128, 128)
	_astro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_astro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_astro.pintor = _pintar_astro
	_astro.scale = Vector2(0.62, 0.62)
	cima.add_child(_astro)
	var vs := Ui.linha(5)
	vs.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cima.add_child(vs)
	_bt_pausa = _redondo("pause-button", Lingua.t("Pausa") + " (" + Lingua.t("Espaço") + ")", func() -> void:
		jogo.mapa.pausa = not jogo.mapa.pausa
		jogo.mapa._sozinho = false, true)
	vs.add_child(_bt_pausa)
	var vels := [1.0, 2.5, 6.0]
	for i in 3:
		var vel: float = vels[i]
		var bv := _redondo("", Lingua.t("Velocidade (tecla %d)") % (i + 1), func() -> void:
			jogo.mapa.velocidade = vel
			jogo.mapa._sozinho = false
			jogo.mapa.pausa = false, true)
		var ql: Quadro = bv.get_meta("q")
		var fundo := ql.pintor
		ql.pintor = func(ci: Control) -> void:
			fundo.call(ci)
			_setas(ci, i + 1, bv)
		vs.add_child(bv)
		_bt_vel.append(bv)
	vs.add_child(ui._espaco(false, 8))
	vs.add_child(_redondo("help", Lingua.t("Ajuda (H)"), func() -> void: _ajuda.visible = not _ajuda.visible))
	vs.add_child(_redondo("cog", Lingua.t("Menu") + " (Esc)", func() -> void: _abrir_menu(true)))

	# à esquerda: as fitas do livro. Ao lado, o que vai acontecendo
	var meio := Ui.linha(10)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	meio.add_child(ui._espaco(false, 58))
	var tv := Control.new()
	tv.position = Vector2(10, 84)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trilho = tv
	tudo.add_child(tv)
	for b0: Array in PainelReino.ABAS:
		if b0[0] == "espias":
			continue
		var id := String(b0[0])
		_fita(b0[2], Lingua.t(String(b0[1])) + "  F%d" % (PainelReino.ABAS.find(b0) + 1), "", b0[3], func() -> void: abrir_reino(id), func() -> bool: return jogo.mundo != null and PainelReino.novidade(jogo.mundo, id))
	_fita("world", Lingua.t("Mundo") + "  M", Lingua.t("Ver o mundo inteiro e as rotas de comércio."), "ferro", func() -> void: jogo.mapa.ver_mundo(not jogo.mapa.mundo_todo))
	_bt_bat = _fita("binoculars", Lingua.t("Batedores") + "  B", "", "ferro", func() -> void: jogo.mapa.pedir_batedor())
	_bt_chamar = _fita("return-arrow", Lingua.t("Chamar"), Lingua.t("Os batedores que andam por fora voltam já à hoste."), "negro", func() -> void: jogo.mundo.chamar_batedores())
	var esq := Ui.coluna(6)
	esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(esq)
	_envelope = Ui._vazio(Lingua.t("Tens cartas por abrir"), Vector2(118, 74))
	_envelope.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	(_envelope.get_meta("q") as Quadro).pintor = _pintar_envelope
	_envelope.pressed.connect(func() -> void:
		if not jogo.mundo.cartas.is_empty():
			cartas.mostrar(jogo.mundo.cartas[0]))
	esq.add_child(_envelope)
	_registo = VBoxContainer.new()
	_registo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registo.add_theme_constant_override("separation", 4)
	esq.add_child(_registo)
	meio.add_child(ui._espaco())
	_papel_guia = PanelContainer.new()
	_papel_guia.add_theme_stylebox_override("panel", Tema.papel(8.0, 4.0, true))
	_papel_guia.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_guia_col = Ui.coluna(4)
	_papel_guia.add_child(_guia_col)
	meio.add_child(_papel_guia)

	# em baixo, à esquerda: a tua hoste
	var baixo := HBoxContainer.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(baixo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.vidro(14.0, 10.0))
	p.custom_minimum_size = Vector2(318, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	_papel_hoste = p
	baixo.add_child(p)
	var pc := Ui.coluna(3)
	p.add_child(pc)
	var lt := Ui.linha(8)
	pc.add_child(lt)
	var es := Quadro.new()
	es.custom_minimum_size = Vector2(27, 32)
	es.tooltip_text = Lingua.t("O teu estandarte: carrega para o mudar.")
	es.mouse_filter = Control.MOUSE_FILTER_STOP
	es.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	es.pintor = func(ci: Control) -> void:
		if jogo.mundo != null:
			ci.draw_texture_rect(Brasao.textura(Brasao.de(jogo.mundo), 34, 40, "escudo"), Rect2(0, 0, 27, 32), false)
	es.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _enc.visible and not _janela_aberta():
			brasao.abrir())
	lt.add_child(es)
	_escudo = es
	_h_nome = ui._rotulo("", 20, Tema.V_CLARO, Tema.pixel)
	_h_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt.add_child(_h_nome)
	_h_homens = ui._rotulo("", 15, Tema.V_OURO, Tema.texto_forte)
	lt.add_child(_h_homens)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 0)
	pc.add_child(_lista)
	_h_estado = ui._paragrafo("", 14, Tema.V_CINZA)
	_h_estado.custom_minimum_size = Vector2(286, 0)
	pc.add_child(_h_estado)
	_h_trab = ui._paragrafo("", 13, Tema.V_OURO)
	_h_trab.custom_minimum_size = Vector2(300, 0)
	pc.add_child(_h_trab)
	_bt_entrar = Ui.botao(Lingua.t("Entrar (E)"), entrar, true, "", "exit-door")
	pc.add_child(_bt_entrar)
	_bt_acampar = Ui.botao(Lingua.t("Acampar até de manhã (N)"), acampar, true, Lingua.t("Uma noite à fogueira: descansa os homens, e os companheiros têm coisas para te dizer."), "campfire")
	pc.add_child(_bt_acampar)
	baixo.add_child(ui._espaco())

	# em baixo, à direita: o mapa em pequeno
	var pm := PanelContainer.new()
	pm.add_theme_stylebox_override("panel", Tema.vidro(4.0, 4.0, 5))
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
	_dica.add_theme_stylebox_override("panel", Tema.vidro(10.0, 4.0, 6))
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica_txt = ui._rotulo("", 14, Tema.V_CLARO, Tema.texto_medio)
	_dica.add_child(_dica_txt)
	ui.raiz.add_child(_dica)
	_dica.visible = false

	Tema.usar("salao")
	_fazer_encontro()
	Tema.usar("cronica")
	cidade = PainelPovoacao.new()
	add_child(cidade)
	cidade.fazer(ui, jogo)
	cidade.ir = ir_ao_objetivo
	reino = PainelReino.new()
	add_child(reino)
	reino.fazer(ui, jogo)
	cartas = PainelCartas.new()
	add_child(cartas)
	cartas.ui = ui
	cartas.jogo = jogo
	cena = PainelCena.new()
	cena.fazer(ui, jogo)
	brasao = PainelBrasao.new()
	brasao.fazer(ui, jogo)
	_faixa = Ui.coluna(0)
	_faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(_faixa)
	_faixa.visible = false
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
	Tema.usar("vitral")
	var j := ui._janela(860.0, 0.7)
	var jan: Control = j[0]
	var fora: VBoxContainer = j[1]
	var duas := Ui.linha(26)
	fora.add_child(duas)
	var vi := TextureRect.new()
	vi.texture = Tema.tx("vitral_" + String({"vitoria": "vitoria", "sucessao": "sucessao", "fim_campanha": "fim"}.get(e["tipo"], "dragao")))
	vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	duas.add_child(vi)
	var col := Ui.coluna(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	duas.add_child(col)
	var tit: String = {"vitoria": "Ganhaste!", "sucessao": "Quem manda agora", "fim_campanha": "Fim da campanha"}.get(e["tipo"], "O dragão de Vharn")
	var t := Ui.texto(Lingua.t(tit), 40, Tema.OURO_TINTA, Tema.pixel)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	col.add_child(ui._ornamento())
	var tx := String(e["texto"])
	if e["tipo"] == "vitoria":
		tx += "\n\n" + Lingua.t(String(Vitoria.M[m.gloria["ganhou"]]["fim"]))
	var p := Ui.par(tx, 19, Tema.OSSO)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(p)
	if e["tipo"] in ["vitoria", "fim_campanha"]:
		var c := Ui.par(Lingua.t("Dia %d. Batalhas ganhas: %d. Perdidas: %d. Terras: %d.") % [m.dia(), m.vencidas, m.derrotas, Cidades.minhas(m).size()], 16, Tema.CINZA)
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
	Tema.usar("cronica")


## O cartão dos primeiros passos.
func _ver_guia(m: Mundo) -> void:
	objetivos = Objetivos.lista(m)
	# enquanto o guia ensina o primeiro trabalho, não vale a pena dizê-lo duas vezes
	if not objetivos.is_empty() and objetivos[0]["id"] == "guia" and Guia.P[objetivos[0]["k"]]["id"] in ["vencer", "receber"]:
		objetivos = objetivos.filter(func(o: Dictionary) -> bool: return o["id"] != "trabalho")
	_papel_guia.visible = not objetivos.is_empty() and not _janela_aberta() and not jogo.mapa.mundo_todo
	if not _papel_guia.visible:
		return
	if _papel_guia.size.y > _papel_guia.get_combined_minimum_size().y + 1.0:
		_papel_guia.reset_size()
	var assin := ""
	for o: Dictionary in objetivos:
		assin += "%s|%s|%s|%s;" % [o["id"], o["txt"], o.get("como", ""), Objetivos.longe(m, o["onde"])]
	if assin == _assin_guia:
		return
	_assin_guia = assin
	Tema.usar("cronica")
	for c in _guia_col.get_children():
		_guia_col.remove_child(c)
		c.queue_free()
	for k in mini(4, objetivos.size()):
		var o: Dictionary = objetivos[k]
		if k > 0:
			var r := ColorRect.new()
			r.color = Color(Tema.RISCO, 0.6)
			r.custom_minimum_size = Vector2(0, 2)
			_guia_col.add_child(r)
		var l := Ui.linha(8)
		_guia_col.add_child(l)
		l.add_child(Ui.icone(o["ic"], 26.0, Tema.CARMIM if k == 0 else Tema.OURO_TINTA))
		var t := Ui.par(String(o["tit"]), 19 if k == 0 else 16, Tema.CARMIM_TINTA if k == 0 else Tema.OSSO)
		t.add_theme_font_override("font", Tema.pixel)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(t)
		if o["id"] == "guia":
			l.set_meta("guia", true)
			l.add_child(Ui.lacre("cancel", Lingua.t("Já sei jogar: esconder o guia"), func() -> void: m.gloria["sem_guia"] = true, "vermelho", 2))
		if o["id"] == "guia":
			_guia_col.add_child(Ui.texto(Guia.ponto(m, int(o["k"])), 14, Tema.CINZA, Tema.texto_forte))
		if k == 0 or objetivos.size() < 3:
			_guia_col.add_child(Ui.par(String(o["txt"]), 16, Tema.OSSO, 290.0))
			if String(o.get("como", "")) != "":
				_guia_col.add_child(Ui.par(String(o["como"]), 15, Tema.CLARO, 290.0))
		var onde: Vector2 = o["onde"]
		if onde != Vector2.INF:
			var l2 := Ui.linha(8)
			_guia_col.add_child(l2)
			var d := Ui.par(Objetivos.longe(m, onde), 15, Tema.OURO_TINTA)
			d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l2.add_child(d)
			l2.add_child(Ui.so_icone("compass", Lingua.t("Ver no mapa do mundo onde fica"), func() -> void:
				jogo.mapa.alvo_mundo = onde
				jogo.mapa.ver_mundo(true), 34.0))
			l2.add_child(Ui.botao(Lingua.t("Ir") + (" (G)" if k == 0 else ""), func() -> void: ir_ao_objetivo(onde), true, Lingua.t("Marchar para lá.")))
	_papel_guia.reset_size()


var _assin_guia := ""


## Marcha para um objetivo. Se for às portas de uma povoação, entra nela.
func ir_ao_objetivo(s: Vector2) -> void:
	var m := jogo.mundo
	var eu := m.jogador()
	for i in m.pov.size():
		if m.porta(i).distance_to(s) < 20.0:
			m.mandar_para_povoacao(eu, i)
			jogo.mapa.seguir = true
			jogo.mapa.por_a_andar()
			return
	for h in m.hostes:
		if h.lado != 0 and h.a_vista and Vector2(h.x, h.y).distance_to(s) < 5.0:
			m.mandar_perseguir(eu, h)
			jogo.mapa.seguir = true
			jogo.mapa.por_a_andar()
			return
	m.mandar(eu, s)
	jogo.mapa.seguir = true
	if eu.caminho.is_empty():
		ui._avisar(Lingua.t("Não há caminho até lá. Talvez por mar, num porto."))
	else:
		jogo.mapa.por_a_andar()


## O envelope com o lacre, ao canto, quando há cartas.
func _pintar_envelope(ci: Control) -> void:
	var m := jogo.mundo
	if m == null or m.cartas.is_empty():
		return
	var y := roundf(sin(Time.get_ticks_msec() * 0.004) * 2.0)
	var r := Rect2(6, 8 + y, 96, 56)
	ci.draw_rect(r.grow(3.0), Color("4a2c14"))
	ci.draw_rect(r, Color("f0dcab"))
	var meio := r.position + Vector2(48, 32)
	ci.draw_polyline(PackedVector2Array([r.position, meio, r.position + Vector2(96, 0)]), Color("a87c48"), 2.5)
	ci.draw_line(r.position + Vector2(0, 56), meio + Vector2(-8, -4), Color("c9a468"), 2.0)
	ci.draw_line(r.position + Vector2(96, 56), meio + Vector2(8, -4), Color("c9a468"), 2.0)
	var rei := int(m.cartas[0]["r"])
	Ui.pintar_lacre(ci, meio, PainelCartas.COR_LACRE[rei], 2, "crown", 17.0, 0.2 if _envelope.is_hovered() else 0.0, 1.0)
	if m.cartas.size() > 1:
		ci.draw_circle(Vector2(104, 12 + y), 11.0, Color("8e1b1b"))
		ci.draw_string(Tema.texto_forte, Vector2(100, 18 + y), str(m.cartas.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("fff0cc"))


## Entraste nas terras de outro: o nome do reino aparece ao cimo e desvanece-se.
func _ver_fronteira(m: Mundo, eu: Hoste, delta: float) -> void:
	_faixa_t -= delta
	_faixa.visible = _faixa_t > 0.0 and not _janela_aberta() and not jogo.mapa.mundo_todo
	_faixa.modulate.a = clampf(_faixa_t, 0.0, 1.0) * clampf(4.5 - _faixa_t, 0.0, 1.0)
	_faixa.position = Vector2((ui.raiz.size.x - _faixa.size.x) / 2.0, 138.0)
	var d := Fronteiras.dono_em(m, eu.x, eu.y)
	if d == _reino_aqui or d < 0:
		return
	var primeira := _reino_aqui == -2
	_reino_aqui = d
	if primeira:
		return
	for c in _faixa.get_children():
		_faixa.remove_child(c)
		c.queue_free()
	var cor: Color = Mundo.REINOS[d]["clara"]
	var rel := Lingua.t("Estas terras são tuas") if d == 0 else (Lingua.t("Estão em guerra contigo") if m.em_guerra(0, d) else PainelPovoacao.humor(m.relacao[d]))
	for q: Array in [[Lingua.t(String(Mundo.REINOS[d]["nome"])) if d > 0 else Lingua.t("As tuas terras"), 40, cor, Tema.pixel], [rel, 19, Color("efe6d0"), Tema.texto_forte]]:
		var l := Ui.texto(String(q[0]), q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.05, 0.9))
		_faixa.add_child(l)
	_faixa.reset_size()
	_faixa_t = 4.5


## A primeira coisa que se vê numa campanha nova.
func boas_vindas() -> void:
	var m := jogo.mundo
	if m.gloria.get("saudou", false) or m.gloria.has("conto"):
		return
	m.gloria["saudou"] = true
	jogo.mapa.pausa = true
	Tema.usar("cronica")
	var j := ui._janela(760.0, 0.6)
	var jan: Control = j[0]
	var col: VBoxContainer = j[1]
	var cab := Ui.linha(8)
	col.add_child(cab)
	var tit := Lingua.t("Bem-vindo a Vharn")
	cab.add_child(Ui.inicial(tit.left(1), 0, 0.95))
	var t := Ui.texto(tit.substr(1), 42, Tema.OSSO, Tema.pixel)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(t)
	col.add_child(ui._ornamento())
	for q: Array in [["cavalry", "Tens dez companheiros e uma bolsa pequena. Podes acabar rei, mercador, doge, ou debaixo de uma pedra."] if not Vidas.tem(m) else [Vidas.V["mercenario"]["ic"], "Tens a tua história para seguir. O primeiro papel à direita diz sempre em que ponto ela vai."],
			["walking-boot", "Leva a companhia com W A S D. O tempo só anda enquanto tu andas: não há pressa."],
			["flag-objective", "A seta de ouro mostra o próximo passo. O papel à direita diz o que fazer e porquê."],
			["open-book", "Não percebes alguma coisa? Carrega em H: o livro explica como tudo funciona."]]:
		var l := Ui.linha(14)
		col.add_child(l)
		l.add_child(Ui.icone(q[0], 38.0, Tema.OURO_TINTA))
		var p := Ui.par(Lingua.t(String(q[1])), 19, Tema.OSSO)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(p)
	var lb := Ui.linha(12)
	lb.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(lb)
	var sei := ui._botao(Lingua.t("Já sei jogar"))
	sei.custom_minimum_size = Vector2(0, 46)
	sei.pressed.connect(func() -> void:
		m.gloria["sem_guia"] = true
		Opcoes.aula_feita = true
		jan.queue_free())
	lb.add_child(sei)
	var vai := ui._botao_ouro(Lingua.t("Mostra-me como se joga"))
	vai.pressed.connect(jan.queue_free)
	lb.add_child(vai)


## As setas da velocidade, gravadas no lacre.
static var _vidro_b: StyleBoxFlat = Tema.vidro(0.0, 0.0, 8)
static var _vidro_b2: StyleBoxFlat = _aceso()


static func _aceso() -> StyleBoxFlat:
	var s := Tema.vidro(0.0, 0.0, 8)
	s.bg_color = Color(0.20, 0.14, 0.11, 0.92)
	s.border_color = Color(0.94, 0.78, 0.45, 0.9)
	return s


## Um botão pequeno de vidro, só com o ícone.
func _redondo(ic: String, dica: String, faz: Callable, prende: bool = false) -> Button:
	var b := Ui._vazio(dica, Vector2(40, 40))
	b.toggle_mode = prende
	b.pressed.connect(faz)
	var q: Quadro = b.get_meta("q")
	q.pintor = func(ci: Control) -> void:
		ci.draw_style_box(_vidro_b2 if b.is_hovered() or b.button_pressed else _vidro_b, Rect2(1, 1, 38, 38))
		if ic != "":
			Ui.desenhar_icone(ci, ic, Rect2(9, 9, 22, 22), Tema.V_OURO if b.button_pressed else Tema.V_CLARO)
	return b


func _setas(ci: Control, n: int, b: Button) -> void:
	var cor := Tema.V_OURO if b.button_pressed else (Color("e4e0ec") if b.is_hovered() else Color("a7a3b2"))
	var w := 8.0
	var x0 := (ci.size.x - w * n) / 2.0 + 1.0
	var y := ci.size.y / 2.0
	for p: Array in [[1.5, Color(0.05, 0.02, 0.04, 0.6)], [0.0, cor]]:
		for k in n:
			var o := Vector2(x0 + k * w + float(p[0]), y + float(p[0]))
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -7), o + Vector2(w, 0), o + Vector2(0, 7)]), p[1])


## Uma fita que sai da borda do ecrã. Com o rato em cima, estica-se e mostra o nome.
func _fita(ic: String, nome: String, dica: String, cor: String, faz: Callable, sinal: Callable = Callable()) -> Button:
	var b := Ui._vazio(dica, Vector2(58, 41))
	b.position = Vector2(0, _fitas.size() * 41.0)
	b.size = b.custom_minimum_size
	b.pressed.connect(faz)
	_trilho.add_child(b)
	_fitas.append(b)
	b.set_meta("abre", 0.0)
	var q: Quadro = b.get_meta("q")
	var tom: Color = {"vermelho": Color("d8503e"), "verde": Color("6cb05a"), "turquesa": Color("4ab4b0"), "azul": Color("5a8ad0"), "roxo": Color("9a72c8"), "ambar": Color("e0a03a"), "vinho": Color("c05a86"), "couro": Color("b07a4a")}.get(cor, Color("9a9aa4"))
	q.pintor = func(ci: Control) -> void:
		var a := float(b.get_meta("abre"))
		var larg := 38.0
		if a > 0.01:
			larg += (Tema.texto_forte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0) * a
		ci.draw_style_box(_vidro_b if not b.is_hovered() else _vidro_b2, Rect2(0, 1, larg, 38))
		ci.draw_rect(Rect2(0, 10, 3, 20), Color(tom, 0.4 if b.disabled else 1.0))
		Ui.desenhar_icone(ci, ic, Rect2(8, 9, 23, 23), Color(Tema.V_CLARO, 0.35 if b.disabled else 1.0))
		if a > 0.5:
			ci.draw_string(Tema.texto_forte, Vector2(42, 26), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Tema.V_CLARO, (a - 0.5) * 2.0))
		if sinal.is_valid() and sinal.call():
			ci.draw_circle(Vector2(larg - 3.0, 4.0), 5.0, Color("2a120c"))
			ci.draw_circle(Vector2(larg - 3.0, 4.0), 3.8, Color("f2b13e"))
	return b


## O relógio do dia: o sol e a lua a rodarem por trás das serras.
func _por_astro(vao: Control) -> void:
	_astro.global_position = Vector2(vao.global_position.x + vao.size.x / 2.0 - 42.0, (_astro.get_parent() as Control).global_position.y - 18.0).round()


## O relógio do sol. Quem tem navios vê ainda, no aro, para onde sopra o vento.
func _pintar_astro(ci: Control) -> void:
	var m := jogo.mundo
	if m == null:
		return
	var h := m.hora_do_dia()
	var c := Vector2(64, 64)
	var no := Mapa.noite(h)
	var ceu_a := Color("4a86d0").lerp(Color("0e1534"), no)
	var ceu_b := Color("bfe0f4").lerp(Color("2c3a70"), no)
	var tarde := clampf(1.0 - absf(h - 20.2) / 1.8, 0.0, 1.0) + clampf(1.0 - absf(h - 5.4) / 1.6, 0.0, 1.0)
	ceu_b = ceu_b.lerp(Color("f4a05a"), minf(1.0, tarde) * 0.75)
	for y in range(-40, 41, 2):
		var w := roundf(sqrt(maxf(0.0, 1600.0 - y * y)) / 2.0) * 2.0
		ci.draw_rect(Rect2(c.x - w, c.y + y, w * 2.0, 2), ceu_a.lerp(ceu_b, clampf((y + 40) / 58.0, 0.0, 1.0)))
	if no > 0.4:
		for k in 9:
			ci.draw_rect(Rect2(c + Vector2(-30 + (k * 23) % 60, -30 + (k * 17) % 34).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(1, 1, 1, (no - 0.4) * 1.2))
	var ast := Tema.tx("astros")
	for q: Array in [[(h - 12.0) / 24.0 * TAU, Rect2(2, 2, 60, 60)], [h / 24.0 * TAU, Rect2(84, 2, 60, 60)]]:
		var p := c + Vector2(sin(q[0]) * 27.0, -cos(q[0]) * 27.0 + 8.0)
		if p.y < c.y + 22.0:
			ci.draw_texture_rect_region(ast, Rect2((p - Vector2(15, 15)).snapped(Vector2(2, 2)), Vector2(30, 30)), q[1])
	var verde := Color("2f6b3d").lerp(Color("14251f"), no)
	for x in range(-40, 41, 2):
		var y0 := 12.0 + 5.0 * sin(x * 0.16) + 3.0 * sin(x * 0.37 + 1.0)
		var y1 := sqrt(maxf(0.0, 1600.0 - x * x))
		if y1 > y0:
			ci.draw_rect(Rect2(c.x + x, c.y + roundf(y0 / 2.0) * 2.0, 2, roundf((y1 - y0) / 2.0) * 2.0), verde if y1 - y0 < 30 else verde)
	ci.draw_texture(Tema.tx("relogio"), Vector2.ZERO)
	var eu := m.jogador()
	if eu != null and not eu.navios.is_empty():
		var d := Vector2.from_angle(m.vento())
		var pt := c + d * 58.0
		var lado := d.orthogonal() * 9.0
		ci.draw_colored_polygon(PackedVector2Array([pt + d * 9.0, pt - d * 9.0 + lado * 1.4, pt - d * 9.0 - lado * 1.4]), Color("1a0d06"))
		ci.draw_colored_polygon(PackedVector2Array([pt + d * 5.0, pt - d * 6.0 + lado * 0.9, pt - d * 6.0 - lado * 0.9]), Color("e0483c"))


func abrir_reino(aba: String) -> void:
	if not _enc.visible and jogo.mundo != null:
		cidade.fechar()
		reino.abrir(aba)


func _janela_aberta() -> bool:
	return cidade.janela.visible or reino.janela.visible or cartas.aberta() or cena.aberta() or brasao.aberta()


## O mapa em pequeno: chão, nevoeiro, povoações, hostes à vista e o retângulo do que está no ecrã.
func _pintar_mini(ci: Control) -> void:
	var mp := jogo.mapa
	var m := jogo.mundo
	if m == null or mp.m != m:
		return
	var t := ci.size
	var r := Rect2(Vector2.ZERO, t)
	ci.draw_texture_rect(Tema.tx("mapa_tinta_p"), r, false)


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
	for ob: Dictionary in objetivos:
		var sm: Vector2 = ob["onde"]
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
	if cena != null:
		cena.caixa.visible = false
		brasao.fechar()
	cidade.fechar()
	reino.fechar()
	_menu.visible = false
	_ajuda.visible = false


func mostrar() -> void:
	tudo.visible = true
	_n_linhas = -1
	_guia_k = -1
	_assin_guia = ""
	_reino_aqui = -2
	for l in _registo.get_children():
		l.queue_free()


# ---------- janelas ----------

func _fazer_encontro() -> void:
	var j := ui._janela(760.0, 0.55)
	_enc = j[0]
	_enc_corpo = j[1]
	ui._guardar_estatuas(_enc, 380.0)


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
	var j := ui._janela(1060.0, 0.55)
	_ajuda = j[0]
	var col: VBoxContainer = j[1]
	var cab := Ui.linha(10)
	col.add_child(cab)
	var t := Ui.texto(Lingua.t("Como funciona o mundo"), 34, Tema.OSSO, Tema.pixel)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	cab.add_child(Ui.lacre("cancel", Lingua.t("Fechar"), func() -> void: _ajuda.visible = false, "vermelho", 1))
	col.add_child(ui._ornamento())
	var duas := Ui.linha(22)
	col.add_child(duas)
	var indice := Ui.coluna(4)
	indice.custom_minimum_size = Vector2(270, 0)
	duas.add_child(indice)
	var pagina := Ui.coluna(12)
	pagina.custom_minimum_size = Vector2(0, 500)
	pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duas.add_child(pagina)
	var botoes: Array[Button] = []
	var ver := func(k: int) -> void:
		Tema.usar("cronica")
		for c in pagina.get_children():
			pagina.remove_child(c)
			c.queue_free()
		for q in botoes.size():
			botoes[q].set_pressed_no_signal(q == k)
		if k == 0:
			pagina.add_child(Ui.texto(Lingua.t("Teclas"), 28, Tema.CARMIM_TINTA, Tema.pixel))
			pagina.add_child(ui._grelha_teclas(TECLAS))
			return
		var a: Array = LIVRO[k - 1]
		var l := Ui.linha(14)
		pagina.add_child(l)
		l.add_child(Ui.icone(a[1], 56.0, Tema.OURO_TINTA))
		l.add_child(Ui.texto(Lingua.t(String(a[0])), 32, Tema.CARMIM_TINTA, Tema.pixel))
		pagina.add_child(Ui.par(Lingua.t(String(a[2])), 20, Tema.OSSO))
	for k2 in LIVRO.size() + 1:
		var b := Ui.botao(Lingua.t("Teclas") if k2 == 0 else Lingua.t(String(LIVRO[k2 - 1][0])), ver.bind(k2), true, "", "info" if k2 == 0 else String(LIVRO[k2 - 1][1]))
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		indice.add_child(b)
		botoes.append(b)
	ver.call(0)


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
			elif brasao.aberta():
				brasao.fechar()
			elif cartas.aberta():
				cartas.fechar()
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
		KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9:
			if not _enc.visible:
				cidade.fechar()
				abrir_reino(PainelReino.ABAS[int((ev as InputEventKey).keycode) - KEY_F1][0])
			get_viewport().set_input_as_handled()
		KEY_G:
			for o: Dictionary in objetivos:
				if o["onde"] != Vector2.INF and not _enc.visible and not _janela_aberta():
					ir_ao_objetivo(o["onde"])
					break
		KEY_N:
			acampar()
		KEY_H:
			_ajuda.visible = not _ajuda.visible


## Montar o acampamento, se for de noite.
func acampar() -> void:
	if _enc.visible or _janela_aberta():
		return
	if Acampamento.pode(jogo.mundo):
		Acampamento.montar(jogo.mundo)
		jogo.som.tocar("feito", 0.4)
	else:
		ui._avisar(Lingua.t("Só se acampa de noite, em terra e fora das muralhas."))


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
	Tema.usar("salao")
	ui._estatuas(_enc, "cavaleiro", "morte")
	var m := jogo.mundo
	var eu := m.hoste(int(m.encontro["a"]))
	var eles := m.hoste(int(m.encontro["b"]))
	for c in _enc_corpo.get_children():
		c.queue_free()
	_enc_corpo.add_child(ui._rotulo(Lingua.t("Encontro"), 17, Tema.OURO_TINTA, Tema.texto_forte))
	_enc_corpo.add_child(ui._rotulo(Lingua.t("%s à vista!") % Lingua.t(eles.nome), 29, Tema.MAU, Tema.pixel))
	_enc_corpo.add_child(ui._ornamento())
	if Rival.e_dele(m, eles):
		Ui.conversa(_enc_corpo, Rival.cara(m), Lingua.t(Rival.NOME), Rival.grito(m), 520.0, Vector2(120, 140))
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
	if int(m.encontro.get("emboscada", -1)) == 1:
		txt = Lingua.t("Saíram do escuro! A companhia estava a dormir: alguns ainda procuram as botas.")
		if m.vigias() > 0:
			txt += " " + Lingua.t("Os teus companheiros faziam o turno e gritaram a tempo.")
	elif m.noite_agora() > 0.5 and not mar and not defesa:
		txt += " " + Lingua.t("É de noite: leva tochas, ou apaga-as e apanha-os de surpresa.")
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
	var hip := m.hipotese_emboscada()
	if hip > 0.0:
		var emb := ui._botao(Lingua.t("Emboscada (%d%%)") % roundi(hip * 100.0), Lingua.t("Apagar as tochas e cair-lhes em cima enquanto dormem. Quanto mais gente e mais cavalos levas, mais barulho fazes. Se derem por ti, lutam acordados e atacam primeiro."))
		emb.custom_minimum_size = Vector2(0, 46)
		emb.pressed.connect(func() -> void:
			_enc.visible = false
			if m.tentar_emboscada():
				ui._avisar(Lingua.t("Ninguém deu por vocês. Avancem com as tochas apagadas."))
			else:
				ui._avisar(Lingua.t("Alguém pisou um galho. Já estão acordados."))
			jogo.batalha_do_mapa())
		linha.add_child(emb)
	var lutar := ui._botao_ouro(Lingua.t("Defender") if defesa else (Lingua.t("Atacar") if amigos else Lingua.t("Dar batalha")))
	lutar.pressed.connect(func() -> void:
		_enc.visible = false
		jogo.batalha_do_mapa())
	linha.add_child(lutar)
	_enc_corpo.add_child(linha)
	_enc.visible = true
	Tema.usar("cronica")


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

func _saldo(m: Mundo, _eu: Hoste) -> int:
	return Contas.certo(m)


func _process(delta: float) -> void:
	if not tudo.visible or jogo.mundo == null:
		return
	Tema.usar("cronica")
	for f in _fitas:
		var alvo := 1.0 if (f as Button).is_hovered() else 0.0
		var a := float(f.get_meta("abre"))
		if not is_equal_approx(a, alvo):
			f.set_meta("abre", move_toward(a, alvo, delta * 7.0))
			(f.get_meta("q") as Quadro).queue_redraw()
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
			jogo.som.tocar("rugido" if e["tipo"] == "dragao" else "trompa_longe", 0.5)
		elif e["tipo"] == "carta":
			jogo.som.tocar("pagina", 0.8)
		elif e["tipo"] in ["trabalho", "missao", "feudo", "embarque"]:
			jogo.som.tocar("feito", 0.6)
	m.eventos.clear()
	cena.ver(delta)
	brasao.ver()
	if not m.encontro.is_empty() and not _enc.visible:
		jogo.som.tocar("trompa_inicio", 0.6)
		_mostrar_encontro()
	if m.jogador() != null:
		_ver_fronteira(m, m.jogador(), delta)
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
	_registo.visible = not _janela_aberta() and not mapa.mundo_todo
	_ver_guia(m)
	_envelope.visible = not m.cartas.is_empty() and not _janela_aberta() and not mapa.mundo_todo
	_envelope.get_meta("q").queue_redraw()
	var livres := m.batedores_livres()
	_bt_bat.tooltip_text = Lingua.t("Escolhe o sítio...") if mapa.a_mandar_batedor else Lingua.t("Batedores (%d)") % livres + ": " + Lingua.t("Manda cavaleiros espreitar um sítio (tecla B, depois clica no mapa). Veem longe, mas podem ser apanhados.")
	_bt_bat.disabled = livres <= 0
	_bt_chamar.visible = not m.batedores.is_empty()
	_trilho.visible = not _janela_aberta()
	_astro.queue_redraw()
	for bt in _fitas:
		(bt.get_meta("q") as Quadro).queue_redraw()
	var eu0 := m.jogador()
	if eu0 != null:
		var sd := _saldo(m, eu0)
		_chip("ouro", "%d  (%s%d)" % [eu0.ouro, "+" if sd >= 0 else "−", absi(sd)], Tema.V_CLARO if sd >= 0 or eu0.ouro > -sd * 5 else Tema.V_MAU)
		_chip("navios", "%d (%d)" % [eu0.navios.size(), eu0.lugares()] if not eu0.navios.is_empty() else "")
		_chip("carga", "%d/%d" % [eu0.carregado(), eu0.porao()] if eu0.carregado() > 0 else "")
		var nt := Cidades.minhas(m).size()
		_chip("terras", str(nt) if nt > 0 else "")
		var es := Vida.estacao(m)
		_chip("estacao", Lingua.t(String(Vida.ESTACOES[es])), Tema.V_CLARO, ["sprout", "sun", "falling-leaf", "snowflake-1"][es])
		var tp := Vida.temperatura(m, eu0.x, eu0.y)
		_chip("temp", "%d°" % roundi(tp), Tema.V_CLARO if tp > 0.0 else Tema.V_AZUL)
		var ceu := m.tempo_em(eu0.x, eu0.y)
		_chip("ceu", Lingua.t(String(Mundo.TEMPOS[ceu]["nome"])), Tema.V_CLARO, CEUS.get(ceu, "sun"))
		(_chips["ceu"] as Control).tooltip_text = Lingua.t("O tempo que faz onde estás") + ": " + Lingua.t("vento para %s") % PainelPovoacao.rumo(Vector2.from_angle(m.vento()))
	_chip("data", Lingua.t("Dia %d · %02d:00") % [m.dia(), int(m.hora_do_dia())])
	var vels := [1.0, 2.5, 6.0]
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
		var l: Dictionary = _linhas[i]
		var q := _soma(l["grupo"])
		(l["homens"] as Label).text = "%d/%d" % [int(q.x), int(q.y)]
		(l["barra"] as Quadro).queue_redraw()
	var estado := ""
	_h_trab.text = Lingua.t("Trabalho: ") + Trabalhos.descrever(m, m.trabalho) if not m.trabalho.is_empty() else ""
	_h_trab.visible = false
	_bt_entrar.visible = eu.em_pov >= 0 and not _janela_aberta()
	_bt_acampar.visible = Acampamento.pode(m) and not _janela_aberta()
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
		estado = Lingua.t("Parada. W A S D ou botão direito para andar.")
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
	# até seis linhas, uma por companhia. Com mais do que isso, juntam-se as do mesmo género
	var grupos := []
	for u: Dictionary in eu.unidades:
		var ja := grupos.filter(func(g: Array) -> bool: return eu.unidades.size() > 5 and g[0]["tipo"] == u["tipo"] and g[0]["nome"] == u["nome"])
		if ja.is_empty():
			grupos.append([u])
		else:
			(ja[0] as Array).append(u)
	for i in grupos.size():
		var g: Array = grupos[i]
		var u: Dictionary = g[0]
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 6)
		var ic := Quadro.new()
		ic.custom_minimum_size = Vector2(20, 18)
		var tp := String(u["tipo"])
		ic.pintor = func(ci: Control) -> void: Icones.desenhar(ci, tp, Vector2(0, 0), 0.72, Tema.V_CINZA)
		l.add_child(ic)
		var nome := ui._rotulo(("%d × " % g.size() if g.size() > 1 else "") + Lingua.t(String(u["nome"])), 14, Tema.V_CLARO)
		nome.custom_minimum_size = Vector2(142, 0)
		nome.clip_text = true
		l.add_child(nome)
		var barra := Quadro.new()
		barra.custom_minimum_size = Vector2(62, 18)
		barra.pintor = func(ci: Control) -> void:
			var q := _soma(g)
			var f := q.x / maxf(1.0, q.y)
			Ui.pintar_barra(ci, Rect2(1, 8, 60, 4), f, Tema.VERDE if f > 0.65 else (Tema.OURO if f > 0.35 else Tema.CARMIM))
		l.add_child(barra)
		var hm := ui._rotulo("", 13, Tema.V_CINZA, Tema.texto_forte)
		l.add_child(hm)
		_lista.add_child(l)
		_linhas[i] = {"homens": hm, "barra": barra, "grupo": g}


## Homens que restam e homens que cabem, somados.
func _soma(g: Array) -> Vector2:
	var v := Vector2.ZERO
	for u: Dictionary in g:
		v += Vector2(float(u["homens"]), float(u["max"]))
	return v


func _chip(nome: String, txt: String, cor: Color = Tema.V_CLARO, ic: String = "") -> void:
	var c: HBoxContainer = _chips[nome]
	c.visible = txt != ""
	var l: Label = c.get_meta("l")
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	if ic != "" and c.get_meta("ic", "") != ic:
		c.set_meta("ic", ic)
		var q: Quadro = c.get_child(0)
		q.pintor = func(ci: Control) -> void: Ui.desenhar_icone(ci, ic, Rect2(0, 0, 20, 20), Tema.V_CINZA)
		q.queue_redraw()


## Uma tira com ícone, que se apaga sozinha. Se falar de uma terra tua, um clique leva-te lá.
func _registar(e: Dictionary) -> void:
	var lado := int(e.get("lado", 0))
	var mau: bool = lado != 0 or e["tipo"] in ["revolta", "vulcao", "sismo", "frio", "cheia"]
	var cx := PanelContainer.new()
	cx.add_theme_stylebox_override("panel", Tema.vidro(12.0, 6.0, 7))
	cx.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := Ui.linha(9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cx.add_child(h)
	h.add_child(Ui.icone(String(e.get("ic", EVENTOS.get(e["tipo"], "info"))), 22.0, Tema.V_MAU if mau else Tema.V_OURO))
	var l := Ui.texto(String(e["texto"]), 16, Tema.V_MAU.lightened(0.25) if mau else Tema.V_CLARO)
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
