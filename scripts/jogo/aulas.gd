class_name Aulas
extends PanelContainer
## A aula da primeira batalha: um passo de cada vez, com o que fazer e porquê. Risca-se sozinha.

const P := [
	["escolher", "Escolhe uma unidade", "Clica nela, ou carrega nas teclas 1 a 9. Ctrl e A escolhe todas."],
	["mandar", "Manda-a para algum lado", "Clica com o botão direito no chão. Se arrastares, ela forma em linha virada para onde arrastas."],
	["comecar", "Começa a batalha", "Carrega no Espaço. O Espaço também faz pausa, e em pausa podes dar ordens com calma."],
	["atacar", "Ataca", "Tecla F: vai ao inimigo mais perto. Com Shift e F, carrega a correr: o choque é maior, mas cansa."],
	["flanco", "Bate de lado", "Escolhe outra unidade e carrega em B: dá a volta e entra pelo flanco. De lado ou por trás, os homens deles assustam-se muito mais."],
	["moral", "Olha para a moral", "Ninguém luta até ao último homem. Quando a barra da moral acaba, a unidade foge. É assim que se ganha."],
]

var ui: Interface
var campo: Campo
var _k := -1
var _t := 0.0
var _col: VBoxContainer
var _ini := {}


func fazer(a_ui: Interface, o_campo: Campo) -> void:
	ui = a_ui
	campo = o_campo
	add_theme_stylebox_override("panel", Tema.papel(8.0, 6.0))
	custom_minimum_size = Vector2(400, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col = Ui.coluna(6)
	add_child(_col)
	visible = false


func comecar() -> void:
	_k = -1
	_ini.clear()
	for u in campo.b.unidades:
		_ini[u.id] = Vector2(u.x, u.y)
	visible = true
	_seguinte()


func acabar() -> void:
	visible = false
	_k = P.size()
	Opcoes.aula_feita = true
	Opcoes.gravar()


func _seguinte() -> void:
	_k += 1
	_t = 0.0
	if _k >= P.size():
		acabar()
		return
	Tema.usar("salao")
	for c in _col.get_children():
		c.queue_free()
	var l := Ui.linha(8)
	_col.add_child(l)
	var t := Ui.texto(Lingua.t(String(P[_k][1])), 24, Tema.OURO_TINTA, Tema.pixel)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(t)
	l.add_child(Ui.texto("%d/%d" % [_k + 1, P.size()], 16, Tema.CINZA, Tema.texto_forte))
	_col.add_child(Ui.par(Lingua.t(String(P[_k][2])), 17, Tema.OSSO, 380.0))
	var s := Ui.botao(Lingua.t("Já sei jogar"), acabar)
	s.size_flags_horizontal = Control.SIZE_SHRINK_END
	_col.add_child(s)
	reset_size()


func _process(delta: float) -> void:
	if not visible or campo.b == null:
		return
	var b := campo.b
	_t += delta
	if size.y > get_combined_minimum_size().y + 1.0:
		reset_size()
	if b.acabou:
		acabar()
		return
	var ja := false
	match String(P[_k][0]):
		"escolher":
			ja = not campo.sel.is_empty()
		"mandar":
			ja = b.unidades.any(func(u: Unidade) -> bool: return u.lado == 0 and (u.ordem != null or (_ini[u.id] as Vector2).distance_to(Vector2(u.x, u.y)) > 20.0))
		"comecar":
			ja = b.comecou and not campo.pausa
		"atacar":
			ja = b.unidades.any(func(u: Unidade) -> bool: return u.lado == 0 and ((u.ordem != null and u.ordem.tipo == Ordem.ATACAR) or u.em_combate))
		"flanco":
			ja = b.unidades.any(func(u: Unidade) -> bool: return u.lado == 0 and u.fila.any(func(o: Ordem) -> bool: return o.tipo == Ordem.ATACAR)) or _t > 40.0
		"moral":
			ja = _t > 16.0
	if ja and _t > 0.8:
		campo.som.emit("ordem", campo.centro.x, campo.centro.y / Campo.KY, 0.5)
		_seguinte()
