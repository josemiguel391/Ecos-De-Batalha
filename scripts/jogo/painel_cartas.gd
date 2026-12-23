class_name PainelCartas
extends Node
## A carta fechada, o lacre que se parte e a resposta.

const COR_LACRE := {1: "vermelho", 2: "azul", 3: "azul", 4: "ouro", 5: "verde", 6: "azul", 7: "vermelho"}

var ui: Interface
var jogo: Jogo
var _jan: Control


func aberta() -> bool:
	return _jan != null and is_instance_valid(_jan) and not _jan.is_queued_for_deletion()


func fechar() -> void:
	if aberta():
		_jan.queue_free()
	_jan = null


func mostrar(c: Dictionary) -> void:
	fechar()
	jogo.mapa.pausa = true
	Tema.usar("cronica")
	var m := jogo.mundo
	var r := int(c["r"])
	var j := ui._janela(700.0, 0.6)
	_jan = j[0]
	var col: VBoxContainer = j[1]
	if not c["aberta"]:
		_fechada(col, c, r)
		return
	jogo.som.tocar("pagina", 0.6)
	var cab := Ui.linha(14)
	col.add_child(cab)
	var tit := Ui.texto(Lingua.t(String(Cartas.T[c["tipo"]]["tit"])), 34, Tema.CARMIM_TINTA, Tema.pixel)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	cab.add_child(Ui.lacre("cancel", Lingua.t("Responder mais tarde"), fechar, "negro", 2))
	col.add_child(ui._ornamento())
	var txt := Cartas.texto(m, c)
	var l := Ui.linha(12)
	col.add_child(l)
	l.add_child(Ui.inicial(txt.left(1), 0, 0.9))
	l.add_child(Ui.par(txt.substr(1), 21, Tema.OSSO))
	var ass := Ui.texto("— " + Lingua.t(String(Mundo.REINOS[r]["nome"])), 19, Tema.OURO_TINTA, Tema.texto_forte)
	ass.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(ass)
	var faz := func(f: Callable) -> Callable:
		return func() -> void:
			f.call()
			jogo.som.tocar("lacre", 0.7)
			fechar()
	var pode := Cartas.pode_aceitar(m, c)
	col.add_child(_op(Lingua.t(String(Cartas.T[c["tipo"]]["sim"])), Cartas.promete(m, c) if pode else Lingua.t("Falta-te ouro."), "verde", "check-mark", faz.call(func() -> void: Cartas.aceitar(m, c)), pode))
	col.add_child(_op(Lingua.t(String(Cartas.T[c["tipo"]]["nao"])), Lingua.t("Uma recusa com maneiras. Ficam um pouco tristes.") if c["tipo"] != "tributo" else Lingua.t("Não vão gostar nada."), "negro", "cancel", faz.call(func() -> void: Cartas.recusar(m, c))))
	col.add_child(_op(Lingua.t("Queimar a carta"), Lingua.t("O rei ofende-se. A tua gente gosta de ver."), "vermelho", "fire", faz.call(func() -> void:
		jogo.som.tocar("fogo", 0.35)
		Cartas.queimar(m, c))))
	var e := Cartas.vitima(m, c)
	if m.herois.has("xica") and e > 0:
		var livre := Espias.pode(m)
		col.add_child(_op(Lingua.t("Falsificar a resposta com a Xica"), (Lingua.t("%d%% de pôr %s e %s em guerra. Se falhar, zangam-se os dois contigo.") % [roundi(Cartas.hipotese(m) * 100.0), Lingua.t(String(Mundo.REINOS[r]["curto"])), Lingua.t(String(Mundo.REINOS[e]["curto"]))]) if livre else Lingua.t("A Xica está ocupada."), "ouro", "drama-masks", faz.call(func() -> void: Cartas.falsificar(m, c)), livre))


## O envelope: papel dobrado e um lacre com a cor de quem escreve.
func _fechada(col: VBoxContainer, c: Dictionary, r: int) -> void:
	var de := Ui.texto(Lingua.t("Uma carta de %s") % Lingua.t(String(Mundo.REINOS[r]["curto"])), 28, Tema.OSSO, Tema.pixel)
	de.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(de)
	var b := Ui._vazio(Lingua.t("Partir o lacre"), Vector2(620, 300))
	col.add_child(b)
	var cor: Color = Mundo.REINOS[r]["escura"]
	var papel := Tema.papel(0.0, 0.0, true)
	(b.get_meta("q") as Quadro).pintor = func(ci: Control) -> void:
		var t := ci.size
		ci.draw_style_box(papel, Rect2(8, 8, t.x - 16, t.y - 20))
		var meio := Vector2(t.x / 2.0, t.y * 0.54)
		for q: Array in [[Vector2(12, 12), Vector2(12, t.y - 16)], [Vector2(t.x - 12, 12), Vector2(t.x - 12, t.y - 16)]]:
			ci.draw_colored_polygon(PackedVector2Array([q[0], q[1], meio]), Color(0.45, 0.27, 0.10, 0.20))
			ci.draw_line(q[1], meio, Color(0.45, 0.27, 0.10, 0.7), 2.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(12, 12), Vector2(t.x - 12, 12), meio + Vector2(0, 26)]), Color(1.0, 0.95, 0.80, 0.35))
		ci.draw_polyline(PackedVector2Array([Vector2(12, 15), meio + Vector2(0, 30), Vector2(t.x - 12, 15)]), Color(0.25, 0.13, 0.04, 0.25), 6.0)
		ci.draw_polyline(PackedVector2Array([Vector2(12, 12), meio + Vector2(0, 26), Vector2(t.x - 12, 12)]), Color(0.42, 0.25, 0.10, 0.9), 2.5)
		ci.draw_rect(Rect2(14, t.y - 32, t.x - 28, 12), Color(cor, 0.85))
		Ui.pintar_lacre(ci, meio + Vector2(0, 16), COR_LACRE[r], 0, "crown", 40.0, 0.2 if b.is_hovered() else 0.0, 1.25)
	b.pressed.connect(func() -> void:
		jogo.som.tocar("lacre", 0.9)
		c["aberta"] = true
		mostrar.call_deferred(c))
	var d := Ui.texto(Lingua.t("Carrega no lacre para o partir."), 17, Tema.CINZA)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(d)


func _op(txt: String, sub: String, cor: String, ic: String, faz: Callable, pode: bool = true) -> Button:
	var b := Ui._vazio("", Vector2(620, 72))
	b.disabled = not pode
	b.pressed.connect(faz)
	var fundo := Tema.papel(0.0, 0.0, true)
	(b.get_meta("q") as Quadro).pintor = func(ci: Control) -> void:
		var al := Color(1, 1, 1, 1.0 if pode else 0.45)
		ci.draw_set_transform(Vector2.ZERO)
		ci.draw_style_box(fundo, Rect2(34, 2, ci.size.x - 38.0, 66))
		if pode and b.is_hovered():
			ci.draw_rect(Rect2(40, 7, ci.size.x - 50.0, 56), Color(Tema.OURO, 0.22))
		Ui.pintar_lacre(ci, Vector2(36, 35), cor if pode else "negro", 1, ic, 24.0, 0.15 if pode and b.is_hovered() else 0.0, 1.0)
		ci.draw_string(Tema.pixel, Vector2(82, 30), txt, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 96.0, 22, (Tema.CARMIM_TINTA if b.is_hovered() else Tema.OSSO) * al)
		var tm := 16
		while tm > 12 and Tema.texto.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x > ci.size.x - 100.0:
			tm -= 1
		ci.draw_string(Tema.texto, Vector2(82, 51), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tm, Tema.CINZA * al)
	return b
