class_name Moldura
extends Control
## A janela grande do jogo. Pode ser um livro aberto (duas páginas), uma folha do mesmo livro ou uma parede com
## vitrais. Os separadores saem do lado direito, como fitas de marcar a página.

signal escolheu(aba: String)
signal fechou

const LARG := 1236.0
const ALT := 772.0
const ABA := 166.0                       ## comprimento de uma fita na imagem

var corpo: VBoxContainer
var rodape: HBoxContainer
var direita: HBoxContainer
var esquerda_pag: VBoxContainer          ## as duas páginas, quando a janela é um livro aberto
var direita_pag: VBoxContainer
var _fundo: TextureRect
var _fitas: Control
var _cab: HBoxContainer
var _tit: Label
var _sub: Label
var _ic: Control
var _rol: ScrollContainer
var _livro: HBoxContainer
var _margem: MarginContainer
var _x: Button
var estilo := "cronica"
var aberto := false                      ## livro de duas páginas


func fazer(ui: Interface) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ui._cortina(0.62))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var tudo := Control.new()
	tudo.custom_minimum_size = Vector2(LARG + 134.0, ALT)
	tudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(tudo)
	_fitas = Control.new()
	_fitas.position = Vector2(LARG - 8.0, 62.0)
	_fitas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tudo.add_child(_fitas)
	_fundo = TextureRect.new()
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tudo.add_child(_fundo)
	_margem = MarginContainer.new()
	_margem.size = Vector2(LARG, ALT)
	_margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tudo.add_child(_margem)
	# um contentor cresce com o que leva dentro, mas não encolhe sozinho quando isso sai
	_margem.minimum_size_changed.connect(func() -> void: _margem.set_deferred("size", Vector2(LARG, ALT)))
	var v := Ui.coluna(8)
	_margem.add_child(v)
	_cab = Ui.linha(14)
	v.add_child(_cab)
	_ic = Control.new()
	_cab.add_child(_ic)
	var ts := Ui.coluna(-4)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tit = Label.new()
	_sub = Label.new()
	ts.add_child(_tit)
	ts.add_child(_sub)
	_cab.add_child(ts)
	direita = Ui.linha(16)
	_cab.add_child(direita)
	_rol = ScrollContainer.new()
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_rol)
	corpo = Ui.coluna(9)
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rol.add_child(corpo)
	_livro = Ui.linha(56)
	_livro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_livro)
	esquerda_pag = Ui.coluna(8)
	esquerda_pag.custom_minimum_size = Vector2(494, 0)
	_livro.add_child(esquerda_pag)
	direita_pag = Ui.coluna(8)
	direita_pag.custom_minimum_size = Vector2(530, 0)
	_livro.add_child(direita_pag)
	rodape = Ui.linha(10)
	rodape.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(rodape)
	_x = Ui.lacre("cancel", Lingua.t("Fechar") + " (Esc)", func() -> void: fechou.emit(), "vermelho", 1)
	_x.position = Vector2(LARG - 92.0, 18.0)
	tudo.add_child(_x)
	vestir("cronica")


## Muda o aspeto da janela: "cronica" ou "vitral"; "livro" abre-a em duas páginas.
func vestir(a_estilo: String, livro: bool = false) -> void:
	estilo = a_estilo
	aberto = livro
	Tema.usar(estilo)
	theme = Tema.tema_de(estilo)
	_fundo.texture = Tema.tx("vitral_muralha" if estilo == "vitral" else ("cronica_livro" if livro else "cronica_folha"))
	_rol.visible = not livro
	_livro.visible = livro
	_cab.visible = not livro
	var vit := estilo == "vitral"
	for a: Array in [["left", 58 if vit else 106], ["right", 58 if vit else (50 if livro else 106)], ["top", 50 if vit else 46], ["bottom", 54 if vit else 60]]:
		_margem.add_theme_constant_override("margin_" + String(a[0]), int(a[1]))
	_margem.size = Vector2(LARG, ALT)
	_x.position = Vector2(LARG - (84.0 if vit else 92.0), 22.0 if vit else 18.0)


func titulo(ic: String, txt: String, sub: String = "") -> void:
	var letra := estilo == "cronica" and Ui._comeca_por_letra(txt)
	var novo: Control
	if letra:
		novo = Ui.inicial(txt.left(1), 0, 0.82)
	else:
		novo = Ui.icone(ic, 50.0, Tema.OURO_TINTA)
	_ic.get_parent().add_child(novo)
	_ic.get_parent().move_child(novo, 0)
	_ic.queue_free()
	_ic = novo
	_cab.add_theme_constant_override("separation", 6 if letra else 14)
	_tit.text = txt.substr(1) if letra else txt
	_tit.add_theme_font_override("font", Tema.pixel)
	_tit.add_theme_font_size_override("font_size", 40 if letra else 36)
	_tit.add_theme_color_override("font_color", Tema.OSSO if letra else Tema.OURO_TINTA)
	_sub.text = sub
	_sub.visible = sub != ""
	_sub.add_theme_font_override("font", Tema.texto_forte)
	_sub.add_theme_font_size_override("font_size", 18)
	_sub.add_theme_color_override("font_color", Tema.CARMIM_TINTA if letra else Tema.CINZA)
	direita.custom_minimum_size = Vector2(0, 0)
	direita.add_theme_constant_override("separation", 16)


func limpar() -> void:
	for c: Node in [corpo, rodape, direita, esquerda_pag, direita_pag]:
		for f in c.get_children():
			c.remove_child(f)
			f.queue_free()


## Separadores: [id, nome, ícone, (há novidade), (cor)].
func abas(lista: Array, ativa: String) -> void:
	for c in _fitas.get_children():
		_fitas.remove_child(c)
		c.queue_free()
	var espacos := Control.new()
	espacos.custom_minimum_size = Vector2(56, 0)
	direita.add_child(espacos)
	if lista.size() < 2:
		return
	var ordem := Ui.FITA.keys()
	for k in lista.size():
		var a: Array = lista[k]
		var id := String(a[0])
		var cor: int = Ui.FITA[a[4]] if a.size() > 4 else k % ordem.size()
		var sel := id == ativa
		var b := Ui._vazio("", Vector2(ABA - (0.0 if sel else 14.0), 50))
		b.position = Vector2(0, k * minf(58.0, 560.0 / lista.size()))
		b.size = b.custom_minimum_size
		b.pressed.connect(func() -> void: escolheu.emit(id))
		var q: Quadro = b.get_meta("q")
		var nome := String(a[1])
		var ic := String(a[2])
		var novo: bool = a.size() > 3 and bool(a[3])
		var vit := estilo == "vitral"
		q.pintor = func(ci: Control) -> void:
			var acesa := sel or b.is_hovered()
			ci.draw_texture_rect_region(Tema.tx("vidros" if vit else "fitas"), Rect2(0, 0, 168, 56), Rect2(168 if acesa else 0, cor * 56, 168, 56))
			var ci_ := Color("fff0cc") if acesa or not vit else Color("c9cbe0")
			var ri := Rect2(14, 13, 24, 24) if vit else Rect2(17, 13, 23, 23)
			Ui.desenhar_icone(ci, ic, Rect2(ri.position + Vector2(1, 1.5), ri.size), Color(0, 0, 0, 0.65))
			Ui.desenhar_icone(ci, ic, ri, ci_)
			var f := Tema.texto_forte
			var tam := 18
			var larg := 98.0 if not vit else 92.0
			while tam > 13 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
				tam -= 1
			var pt := Vector2(52 if vit else 45, 32)
			ci.draw_string(f, pt + Vector2(1, 1.5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.6))
			ci.draw_string(f, pt, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, ci_)
			if novo:
				Ui.rubi(ci, Vector2(ci.size.x - 20.0, 7.0))
		_fitas.add_child(b)


func ao_cimo() -> void:
	_rol.scroll_vertical = 0
