class_name Conto
extends CanvasLayer
## As cenas curtas: um sítio pintado, gente e criaturas a mexer-se, e uma frase de cada vez.
## Contam de onde vem cada criatura e como começa e acaba cada vida. Espaço ou clique passa à frente; Esc salta tudo.
##
## Cada história é uma lista de planos: {onde, txt, cam: [de, até], quem: [...], ar, treme, ...}
## Também entram coisas: ["o", "mula" ou "mesa", x, y, o que faz, {vai}].
## "som" junta sons a um plano: [[quando, nome, volume, altura, repete de quanto em quanto]].
## Quem entra: ["b", criatura, x, y, o que faz, {esp, vai, cor}] ou ["t", reino, tropa, x, y, o que faz, {esp, vai, v}].
## "x" conta-se nos 640 pontos do sítio, "y" é o chão. "vai" é quantos pontos anda por segundo. O reino pode ser "meu" ou "deles".

const LARG := 640.0
const ALT := 224.0
const POR_LETRA := 0.022

const C := {
	"golem": {"nome": "Golem de brasa", "p": [
		{"onde": "forja", "txt": "Korvath precisava de mais uma mão para a forja. Fizeram uma de pedra.", "cam": [40, 90], "ar": "faiscas", "quem": [["b", "golem", 250, 218, "morto", {}], ["t", 1, "levas", 178, 210, "golpe", {}], ["t", 1, "machados", 330, 212, "golpe", {"esp": true}]]},
		{"onde": "forja", "txt": "Puseram-lhe brasa no peito. Ele abriu os olhos e levantou-se.", "cam": [90, 90], "ar": "faiscas", "treme": 1.4, "clarao": 0.2, "quem": [["b", "golem", 270, 206, "ergue", {}], ["t", 1, "levas", 178, 210, "foge", {"esp": true, "vai": -16.0}], ["t", 1, "machados", 356, 212, "foge", {"vai": 18.0}]]},
		{"onde": "forja", "txt": "Ninguém sabe apagá-lo. Por isso mandam-no para a guerra, que fica longe da forja.", "cam": [110, 190], "ar": "faiscas", "quem": [["b", "golem", 230, 206, "anda", {"vai": 13.0}]]}]},
	"troll": {"nome": "Troll da neve", "p": [
		{"onde": "neve", "txt": "Vivia numa ponte da serra e cobrava portagem a quem passava.", "cam": [110, 150], "ar": "neve", "quem": [["b", "troll", 300, 196, "parado", {}], ["t", 2, "levas", 420, 202, "parado", {"esp": true}], ["t", 2, "arqueiros", 446, 206, "parado", {"esp": true}]]},
		{"onde": "neve", "txt": "Num inverno a neve fechou o caminho e não passou ninguém. Ele esperou três meses.", "cam": [150, 150], "ar": "nevao", "quem": [["b", "troll", 320, 198, "parado", {"esp": true}]]},
		{"onde": "neve", "txt": "Desceu com fome. Em Skjold deram-lhe de jantar e ele ficou.", "cam": [130, 90], "ar": "neve", "quem": [["b", "troll", 330, 200, "anda", {"esp": true, "vai": -15.0}], ["t", 2, "machados", 150, 206, "brada", {}], ["t", 2, "pesada", 176, 210, "parado", {}]]}]},
	"minotauro": {"nome": "Minotauro", "p": [
		{"onde": "labirinto", "txt": "Um rei de Helara mandou fazer um labirinto só para o esconder.", "cam": [60, 80], "quem": [["t", 3, "falange", 206, 204, "parado", {}], ["t", 3, "falange", 330, 204, "parado", {"esp": true}], ["t", 3, "general", 384, 210, "parado", {"esp": true}]]},
		{"onde": "labirinto", "txt": "Ele demorou quatro dias a sair. Foi a direito.", "cam": [80, 80], "treme": 2.2, "ar": "po", "quem": [["b", "minotauro", 262, 204, "anda", {"vai": 22.0}], ["t", 3, "falange", 330, 206, "foge", {"vai": 26.0}], ["t", 3, "falange", 214, 208, "foge", {"esp": true, "vai": -22.0}]]},
		{"onde": "labirinto", "txt": "O rei pediu-lhe desculpa e ofereceu-lhe um machado. Ele aceitou o machado.", "cam": [80, 110], "quem": [["b", "minotauro", 250, 206, "ataca", {}], ["t", 3, "general", 384, 210, "parado", {"esp": true}]]}]},
	"escorpiao": {"nome": "Escorpião da areia", "p": [
		{"onde": "deserto", "txt": "Dormia debaixo da areia, à porta de um túmulo do Rio Dourado.", "cam": [70, 100], "ar": "areia", "quem": [["t", 4, "levas", 190, 210, "anda", {"vai": 9.0}], ["t", 4, "levas", 166, 214, "anda", {"vai": 9.0}], ["t", 4, "arqueiros", 140, 210, "anda", {"vai": 9.0}]]},
		{"onde": "deserto", "txt": "Uns ladrões acordaram-no. Nenhum voltou a casa.", "cam": [100, 110], "ar": "areia", "treme": 1.2, "quem": [["b", "escorpiao", 320, 206, "ataca", {"esp": true}], ["t", 4, "levas", 214, 210, "foge", {"esp": true, "vai": -28.0}], ["t", 4, "levas", 196, 214, "corpo", {}], ["t", 4, "arqueiros", 150, 212, "foge", {"esp": true, "vai": -30.0}]]},
		{"onde": "deserto", "txt": "Os sacerdotes puseram-lhe ouro na carapaça. Agora anda atrás deles para todo o lado.", "cam": [120, 170], "ar": "areia", "quem": [["b", "escorpiao", 260, 206, "anda", {"vai": 16.0}], ["t", 4, "retentores", 372, 210, "anda", {"vai": 16.0}], ["t", 4, "general", 418, 208, "anda", {"vai": 16.0}]]}]},
	"leao": {"nome": "Leão de jade", "p": [
		{"onde": "templo", "txt": "Era uma estátua à porta de um templo da Harmonia Eterna.", "cam": [60, 60], "ar": "petalas", "quem": [["b", "leao", 172, 180, "estatua", {}], ["b", "leao", 474, 180, "estatua", {"esp": true}], ["t", 5, "levas", 300, 206, "costas", {}]]},
		{"onde": "templo", "txt": "Numa noite de cerco, os monges pediram-lhe ajuda. Ninguém esperava resposta.", "cam": [70, 50], "ar": "petalas", "treme": 1.6, "clarao": 0.35, "escuro": 0.42, "quem": [["b", "leao", 172, 180, "ataca", {}], ["t", 5, "levas", 268, 206, "foge", {"vai": 20.0}], ["t", 1, "pesada", 372, 208, "foge", {"vai": 26.0}], ["t", 1, "pesada", 400, 212, "foge", {"vai": 28.0}]]},
		{"onde": "templo", "txt": "De manhã os inimigos tinham ido embora e um dos pedestais estava vazio.", "cam": [60, 120], "ar": "petalas", "quem": [["b", "leao", 260, 204, "anda", {"vai": 15.0}], ["b", "leao", 474, 180, "estatua", {"esp": true}], ["t", 5, "levas", 214, 208, "brada", {}]]}]},
	"grifo": {"nome": "Grifo", "p": [
		{"onde": "falesia", "txt": "Fez ninho nas falésias de Aldermar e roubava as ovelhas dos cavaleiros.", "cam": [170, 150], "ar": "vento", "quem": [["b", "grifo", 408, 192, "parado", {"esp": true}], ["t", 6, "cavalaria", 230, 206, "parado", {}]]},
		{"onde": "falesia", "txt": "Um escudeiro subiu até lá para o matar. O ovo estava a abrir-se.", "cam": [200, 200], "ar": "vento", "ovo": [420, 186], "quem": [["t", 6, "levas", 366, 204, "parado", {}]]},
		{"onde": "falesia", "txt": "Criou-o com as ovelhas do rei. O rei ainda não sabe.", "cam": [170, 120], "ar": "vento", "quem": [["b", "grifo", 330, 200, "ataca", {}], ["t", 6, "levas", 262, 208, "brada", {}]]}]},
	"canhao": {"nome": "Canhão de fogo", "p": [
		{"onde": "oficina", "txt": "Em Serenna, um fundidor de sinos ouviu falar de pólvora.", "cam": [10, 30], "ar": "faiscas", "quem": [["t", 7, "levas", 120, 206, "golpe", {}], ["t", 7, "besteiros", 176, 210, "parado", {"esp": true}]]},
		{"onde": "oficina", "txt": "Deitou um sino, pôs-lhe uma cabeça de dragão e acendeu o rastilho.", "cam": [60, 110], "quem": [["b", "canhao", 220, 208, "dispara", {}], ["t", 7, "besteiros", 140, 210, "foge", {"esp": true, "vai": -14.0}]], "treme": 0.8, "treme_em": 2.3},
		{"onde": "oficina", "txt": "A torre em frente já não tem relógio. Encomendaram-lhe mais doze.", "cam": [130, 130], "ar": "fumo", "quem": [["b", "canhao", 220, 208, "parado", {}], ["t", 7, "general", 380, 212, "parado", {"esp": true}]], "buraco": true}]},
	"lobo": {"nome": "Lobisomem", "p": [
		{"onde": "penumbra", "txt": "Era o guarda-lanternas da Mata da Penumbra. Acendia quarenta todas as noites.", "cam": [60, 100], "ar": "pirilampos", "quem": [["t", 6, "levas", 236, 206, "anda", {"vai": 9.0}]]},
		{"onde": "penumbra", "txt": "Numa noite de lua cheia faltou azeite e apagaram-se todas menos uma.", "cam": [160, 200], "escuro": 0.45, "treme": 0.9, "treme_em": 2.4, "quem": [["b", "lobo", 430, 208, "uiva", {}]]},
		{"onde": "penumbra", "txt": "De manhã estavam as quarenta acesas outra vez. Ele é que já não cabia em casa.", "cam": [110, 60], "ar": "pirilampos", "quem": [["b", "lobo", 330, 206, "anda", {"esp": true, "vai": -14.0}]]}]},
	"cogumelo": {"nome": "Cogumelo ancião", "p": [
		{"onde": "cogumelos", "txt": "Nasceu há trezentos anos debaixo de uma árvore. A árvore já morreu.", "cam": [130, 160], "ar": "esporos", "quem": [["b", "cogumelo", 370, 206, "parado", {}]]},
		{"onde": "cogumelos", "txt": "Um dia, uns lenhadores sentaram-se à sombra dele para almoçar. Ele espirrou.", "cam": [150, 150], "ar": "esporos", "treme": 0.8, "treme_em": 2.0, "quem": [["b", "cogumelo", 330, 204, "ataca", {}], ["t", 5, "levas", 420, 210, "cansado", {"esp": true}], ["t", 5, "machados", 448, 206, "cansado", {"esp": true}]]},
		{"onde": "cogumelos", "txt": "Acordaram três dias depois. Ele tinha-lhes guardado o almoço.", "cam": [150, 170], "ar": "esporos", "quem": [["b", "cogumelo", 340, 204, "parado", {}], ["t", 5, "levas", 424, 210, "corpo", {}], ["t", 5, "machados", 462, 208, "brada", {"esp": true}]]}]},
	"magos": {"nome": "Círculo de magos", "p": [
		{"onde": "torre", "txt": "Três aprendizes foram expulsos da mesma torre na mesma noite.", "cam": [100, 120], "ar": "pirilampos", "quem": [["b", "magos", 420, 206, "anda", {"vai": 9.0}]]},
		{"onde": "torre", "txt": "Um pegou fogo à biblioteca e outro congelou o poço. O terceiro estava só a ver.", "cam": [120, 120], "ar": "faiscas", "arde": [310, 86], "quem": [["b", "magos", 436, 208, "parado", {"esp": true}]]},
		{"onde": "torre", "txt": "Aprenderam a trabalhar juntos. Cobram por três.", "cam": [150, 170], "ar": "pirilampos", "clarao": 0.15, "quem": [["b", "magos", 400, 208, "ataca", {}]]}]},
}

var jogo: Jogo
## Personagens das cenas (imagens/lugares/g_NOME.png, feitas em ferramentas/moldes/lugares.py).
const FIGURAS := ["rei", "rainha", "lavadeira", "bastardo", "mercador", "aprendiz", "diplomata", "noivo", "noiva"]

## O que se ouve em cada sítio, e com que tempo.
const OUVE := {"forja": ["c_forja"], "neve": ["c_neve"], "labirinto": ["c_vento"], "deserto": ["c_deserto"], "templo": ["c_campo"], "falesia": ["c_mar"], "oficina": ["c_fogo"], "torre": ["c_noite"], "campo": ["c_vento"], "aldeia": ["c_campo"], "estrada": ["c_campo"], "fogueira": ["c_fogo", "c_noite"], "penumbra": ["c_noite"], "cogumelos": ["c_encanto"], "coral": ["c_mar"], "salao": ["c_sala"], "mercado": ["c_mar"], "biblioteca": ["c_sala"]}
const COM_VOZ := ["golem", "troll", "minotauro", "escorpiao", "leao", "grifo", "lobo", "cogumelo"]

var _sons: Array = []                  ## o que ainda falta tocar neste plano: [quando, nome, volume, altura, de quanto em quanto tempo]
var _tela: Control
var _planos: Array = []
var _k := 0
var _t := 0.0                          ## tempo deste plano
var _sai := -1.0                       ## a escurecer para o plano seguinte
var _fim := Callable()
var _dados := {}
var _titulo := ""
var _pausa_antes := false
var _graos: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
static var _tex := {}


func _init(o_jogo: Jogo) -> void:
	jogo = o_jogo
	layer = 90
	visible = false
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.mouse_filter = Control.MOUSE_FILTER_STOP
	_tela.draw.connect(_pintar)
	add_child(_tela)


## Mostra uma história. "dados" troca "meu", "deles" e os %s das frases; "fim" é chamado quando acaba.
func abrir(id: String, fim: Callable = Callable(), dados: Dictionary = {}) -> void:
	var h: Dictionary = C[id] if C.has(id) else Vidas.CONTOS[id]
	_planos = h["p"]
	_titulo = String(h.get("nome", ""))
	_dados = dados
	_fim = fim
	_k = 0
	_t = 0.0
	_sai = -1.0
	_graos.clear()
	_pausa_antes = jogo.mapa.pausa
	jogo.mapa.pausa = true
	visible = true
	_entrar()


func aberto() -> bool:
	return visible


func _entrar() -> void:
	_t = 0.0
	_graos.clear()
	var p: Dictionary = _planos[_k]
	if p.has("treme") and not p.has("treme_em"):
		jogo.som.tocar("estrondo", 0.8)
	_preparar_sons(p)


## Os sons de um plano saem do que lá está: o sítio, o tempo, quem anda e o que cada um faz. "som" acrescenta outros.
func _preparar_sons(p: Dictionary) -> void:
	var ar: Array = (OUVE.get(String(p["onde"]), []) as Array).duplicate()
	if String(p.get("ar", "")) == "chuva":
		ar.append("c_chuva")
	if p.has("arde"):
		ar.append("c_fogo")
	jogo.som.cena(ar)
	_sons.clear()
	if p.get("porta", false):
		_sons.append([0.5, "x_porta", 0.9, 1.0, 0.0])
		_sons.append([float(p["treme_em"]), "x_magia", 0.9, 0.8, 0.0])
	var falou := false
	var passos := 0
	for q: Array in p.get("quem", []):
		var faz := String(q[5] if q[0] == "t" else q[4])
		if q[0] == "b":
			var voz: bool = String(q[1]) in COM_VOZ and not falou
			if faz == "anda" and String(q[1]) != "magos":
				_sons.append([0.2, "x_pesado", 0.42, 1.0, 0.4])
			match faz:
				"parado", "anda":
					if voz:
						_sons.append([1.5, "x_" + String(q[1]), 0.5, 0.94, 0.0])
						falou = true
				"ataca":
					if voz:
						_sons.append([1.2, "x_" + String(q[1]), 0.95, 1.0, 5.2])
						falou = true
					elif q[1] == "magos":
						_sons.append([1.0, "x_magia", 0.6, 1.0, 0.0])
				"uiva":
					_sons.append([1.6, "x_" + String(q[1]), 1.0, 1.0, 0.0])
				"ergue":
					_sons.append([0.6, "x_pesado", 1.0, 0.8, 0.0])
					_sons.append([1.7, "x_" + String(q[1]), 1.0, 1.0, 0.0])
				"dispara":
					_sons.append([0.3, "x_estala", 0.5, 1.4, 0.3])
					_sons.append([2.3, "estrondo", 1.0, 1.0, 0.0])
					_sons.append([2.35, "fogo", 0.8, 1.0, 0.0])
		elif q[1] is String and q[1] == "mula":
			_sons.append([1.0 if faz != "corre" else 0.3, "x_mula", 0.55, 1.0 if faz != "corre" else 1.15, 0.0])
			if faz != "parado":
				_sons.append([0.1, "x_passo", 0.8, 0.8, 0.17 if faz == "corre" else 0.3])
		else:
			if faz in ["anda", "corre", "foge"] and passos < 2:
				passos += 1
				_sons.append([passos * 0.13, "x_passo", 0.6 if str(q[2]) != "cavalaria" else 1.0, 0.9 + passos * 0.12, 0.38 if faz == "anda" else 0.22])
			elif faz == "golpe":
				_sons.append([0.4 + _rng.randf() * 0.5, "lamina" if p["onde"] != "forja" else "escudo", 0.45, 1.0, 1.5])
			elif faz == "brada" and not falou:
				_sons.append([0.5, "brado", 0.35, 1.0, 0.0])
				falou = true
	_sons.append_array((p.get("som", []) as Array).duplicate(true))


func _tocar_sons() -> void:
	for i in range(_sons.size() - 1, -1, -1):
		var s: Array = _sons[i]
		if _t < float(s[0]) or _sai >= 0.0:
			continue
		jogo.som.tocar(String(s[1]), float(s[2]), float(s[3]) * _rng.randf_range(0.96, 1.04))
		if float(s[4]) > 0.0:
			_sons[i] = [_t + float(s[4]), s[1], s[2], s[3], s[4]]
		else:
			_sons.remove_at(i)


func _texto(p: Dictionary) -> String:
	var s := Lingua.t(String(p["txt"]))
	for a: Variant in p.get("args", []):
		s = s.replacen("{%s}" % a, String(_dados.get(a, "")))
	return s


func _avancar() -> void:
	if _sai >= 0.0:
		return
	if _t < _texto(_planos[_k]).length() * POR_LETRA:
		_t = maxf(_t, 100.0) if _planos[_k].has("nada") else maxf(_t, _texto(_planos[_k]).length() * POR_LETRA)
		return
	_sai = 0.0


func fechar() -> void:
	visible = false
	_sons.clear()
	jogo.som.fim_da_cena()
	jogo.mapa.pausa = _pausa_antes
	var f := _fim
	_fim = Callable()
	if f.is_valid():
		f.call()


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if (ev as InputEventKey).keycode == KEY_ESCAPE:
			fechar()
		elif (ev as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_avancar()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton:
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if (ev as InputEventMouseButton).position.distance_to(Vector2(_tela.size.x - 70.0, 26.0)) < 60.0:
				fechar()
			else:
				_avancar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	var antes := _t
	_t += delta
	var p: Dictionary = _planos[_k]
	if p.has("treme_em") and antes < float(p["treme_em"]) and _t >= float(p["treme_em"]):
		jogo.som.tocar("estrondo", 1.0)
	if _sai >= 0.0:
		_sai += delta
		if _sai > 0.34:
			_sai = -1.0
			_k += 1
			if _k >= _planos.size():
				_k = _planos.size() - 1
				fechar()
				return
			_entrar()
	_tocar_sons()
	_mexer_graos(p, delta)
	_tela.queue_redraw()


# ---------- desenhar ----------

static func _im(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://imagens/%s.png" % nome)
	return _tex[nome]


func _pintar() -> void:
	var ci := _tela
	var ec := ci.size
	ci.draw_rect(Rect2(Vector2.ZERO, ec), Color("0b090d"))
	var p: Dictionary = _planos[_k]
	var barra := maxf(118.0, ec.y * 0.19)
	var alto := ec.y - barra - 22.0
	var z := maxf(ceilf(ec.x / 560.0), ceilf(alto / ALT))
	var vl := ec.x / z
	var va := minf(ALT, alto / z)
	var f := clampf(_t / 8.0, 0.0, 1.0)
	var cam: Array = p.get("cam", [100, 100])
	var cx := clampf(lerpf(float(cam[0]), float(cam[1]), f * (2.0 - f)), 0.0, LARG - vl)
	var treme := Vector2.ZERO
	var tq := _t - float(p.get("treme_em", 0.0))
	if p.has("treme") and tq > 0.0 and tq < float(p["treme"]):
		treme = Vector2(sin(_t * 61.0), cos(_t * 47.0)) * 2.4 * (1.0 - tq / float(p["treme"]))
	var y0 := ALT - va
	var org := Vector2(-roundf((cx + treme.x) * z), 22.0 - roundf((y0 + treme.y) * z))
	ci.draw_set_transform(org, 0.0, Vector2(z, z))
	ci.draw_texture_rect(_im("lugares/" + String(p["onde"])), Rect2(0, 0, LARG, ALT), false)
	if p.has("escuro"):
		ci.draw_rect(Rect2(0, 0, LARG, ALT), Color(0.04, 0.06, 0.22, float(p["escuro"])))
	if p.get("buraco", false):
		# o relógio da torre já lá não está
		ci.draw_circle(Vector2(310, 58), 10.0, Color("3a2c34"))
		ci.draw_circle(Vector2(309, 57), 7.0, Color("c8a49c"))
	if p.has("arde"):
		var o := Vector2(p["arde"][0], p["arde"][1])
		for k in 16:
			var fa := fposmod(_t * (0.9 + k % 4 * 0.2) + k * 0.37, 1.0)
			var tm := roundf(7.0 * (1.0 - fa) + 1.0)
			ci.draw_rect(Rect2((o + Vector2(sin(k * 4.1 + _t * 2.0) * 9.0, -fa * 30.0)).round(), Vector2(tm, tm)), [Color("ffe28a"), Color("f59a2e"), Color("d9481f"), Color("5a3a3a")][mini(3, int(fa * 4.0))])
	if p.get("porta", false) and tq > 0.0:
		# a porta do fundo da biblioteca, aberta
		var ab2 := minf(1.0, tq * 1.6)
		var lp := 24.0 * ab2
		ci.draw_rect(Rect2(320.0 - lp, 58, lp * 2.0, 106), Color("7c3cc8"))
		ci.draw_rect(Rect2(320.0 - lp * 0.7, 64, lp * 1.4, 100), Color("b478f0"))
		ci.draw_rect(Rect2(320.0 - lp * 0.35, 74, lp * 0.7, 90), Color("f0dcff"))
		for k3 in 2:
			var ox := -11.0 if k3 == 0 else 7.0
			ci.draw_rect(Rect2(320.0 + ox * ab2, 92, 5, 7), Color("180c28"))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(320.0 - lp, 164), Vector2(320.0 + lp, 164), Vector2(320.0 + lp * 5.0, 224), Vector2(320.0 - lp * 5.0, 224)]), Color(0.72, 0.5, 0.95, 0.28))
	if p.has("ovo"):
		var oo := Vector2(p["ovo"][0], p["ovo"][1])
		var ab := clampf((_t - 1.6) * 2.0, 0.0, 1.0)
		for f0: Array in [[10.0, 13.0, "1c2438"], [9.0, 12.0, "b8c8dc"], [7.0, 10.0, "e8f0f8"]]:
			for yy in range(-int(f0[1]), int(f0[1]) + 1):
				var mw := roundf(float(f0[0]) * sqrt(maxf(0.0, 1.0 - pow(yy / float(f0[1]), 2.0))))
				ci.draw_rect(Rect2(oo.x - mw + (-1.0 if f0[2] == "e8f0f8" else 0.0), oo.y + yy, mw * 2.0, 1), Color(String(f0[2])))
		if ab > 0.0:
			for q5 in 5:
				ci.draw_rect(Rect2(oo + Vector2(-8 + q5 * 4, [-3, -6, -2, -6, -3][q5]), Vector2(4, 2)), Color("1c2438"))
			ci.draw_rect(Rect2(oo + Vector2(-5, -6.0 - 9.0 * ab), Vector2(11, 9)), Color("1c2438"))
			ci.draw_rect(Rect2(oo + Vector2(-4, -5.0 - 9.0 * ab), Vector2(9, 8)), Color("f4f8ff"))
			ci.draw_rect(Rect2(oo + Vector2(4, -2.0 - 9.0 * ab), Vector2(5, 3)), Color("e09a2c"))
			ci.draw_rect(Rect2(oo + Vector2(1, -4.0 - 9.0 * ab), Vector2(2, 2)), Color("1c2438"))
	if p["onde"] == "fogueira":
		_fogueira(ci, Vector2(320, 198))
	var quem: Array = (p.get("quem", []) as Array).duplicate()
	quem.sort_custom(func(a: Array, b: Array) -> bool: return float(a[4 if a[0] == "t" else 3]) < float(b[4 if b[0] == "t" else 3]))
	for q: Array in quem:
		if q[0] == "b":
			_criatura(ci, q)
		elif q[0] == "o":
			_coisa(ci, q)
		else:
			_tropa(ci, q)
	_pintar_graos(ci, p, cx, vl, y0)
	# o que passa à frente anda um pouco mais depressa do que o fundo
	ci.draw_set_transform(org - Vector2(roundf((cx - 100.0) * 0.25 * z), 0.0), 0.0, Vector2(z, z))
	ci.draw_texture_rect(_im("lugares/" + String(p["onde"]) + "_f"), Rect2(-24, 0, LARG + 48, ALT), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if p.has("clarao") and tq >= 0.0 and tq < 0.5:
		ci.draw_rect(Rect2(0, 0, ec.x, ec.y), Color(1.0, 0.95, 0.8, float(p["clarao"]) * (1.0 - tq * 2.0) * 2.0))
	# as barras e a frase
	ci.draw_rect(Rect2(0, 0, ec.x, 22), Color("0b090d"))
	ci.draw_rect(Rect2(0, 22.0 + va * z, ec.x, ec.y), Color("0b090d"))
	ci.draw_rect(Rect2(0, 22.0 + va * z, ec.x, 2), Color("5a4020"))
	var s := _texto(p)
	var n := clampi(int(_t / POR_LETRA), 0, s.length())
	var tam := 25 if ec.y < 900 else 32
	var larg := minf(ec.x - 120.0, 1000.0 if tam == 25 else 1300.0)
	var fnt := Tema.texto_forte
	var alt_txt := fnt.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, larg, tam).y
	var base := 22.0 + va * z
	ci.draw_multiline_string(fnt, Vector2((ec.x - larg) / 2.0, base + (ec.y - base - alt_txt) / 2.0 + fnt.get_ascent(tam) - 4.0), s.left(n), HORIZONTAL_ALIGNMENT_CENTER, larg, tam, -1, Color("f4e6c4"))
	if n >= s.length() and fmod(_t, 1.0) < 0.7:
		ci.draw_string(fnt, Vector2(ec.x - 200.0, ec.y - 14.0), Lingua.t("Espaço"), HORIZONTAL_ALIGNMENT_RIGHT, 180, 15, Color("a08a5c"))
	if _k == 0 and _titulo != "":
		var a := clampf(_t * 1.6, 0.0, 1.0)
		ci.draw_string_outline(Tema.pixel, Vector2(34, 74), Lingua.t(_titulo), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(0.05, 0.04, 0.06, a))
		ci.draw_string(Tema.pixel, Vector2(34, 74), Lingua.t(_titulo), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1.0, 0.93, 0.74, a))
	ci.draw_string_outline(fnt, Vector2(ec.x - 200.0, 44.0), Lingua.t("Saltar (Esc)"), HORIZONTAL_ALIGNMENT_RIGHT, 180, 15, 5, Color("0b090d"))
	ci.draw_string(fnt, Vector2(ec.x - 200.0, 44.0), Lingua.t("Saltar (Esc)"), HORIZONTAL_ALIGNMENT_RIGHT, 180, 15, Color("e8d4a4"))
	# escurecer entre planos
	var esc := clampf(1.0 - _t / 0.34, 0.0, 1.0) if _sai < 0.0 else clampf(_sai / 0.30, 0.0, 1.0)
	if esc > 0.0:
		ci.draw_rect(Rect2(0, 22, ec.x, va * z), Color(0.04, 0.035, 0.05, esc))


func _reino(r: Variant) -> int:
	return int(_dados.get(r, 0)) if r is String else int(r)


func _criatura(ci: CanvasItem, q: Array) -> void:
	var mais: Dictionary = q[5]
	var faz := String(q[4])
	var x := float(q[2]) + float(mais.get("vai", 0.0)) * _t
	var y := float(q[3])
	var k := 0
	match faz:
		"parado":
			k = int(_t * 1.6) & 1
		"anda":
			k = 2 + int(_t * 5.0) % 4
		"ataca":
			var c := fmod(_t, 2.6)
			k = 6 if c > 0.7 and c < 1.05 else (7 if c >= 1.05 and c < 1.4 else (8 if c >= 1.4 and c < 1.75 else (9 if c >= 1.75 and c < 2.1 else int(_t * 1.6) & 1)))
		"dispara":
			k = 6 if _t < 1.6 else (7 if _t < 2.3 else (8 if _t < 2.75 else (9 if _t < 3.4 else 0)))
		"morto":
			k = 11
		"uiva":
			k = 0 if _t < 1.6 else (10 if _t < 2.4 else 7)
		"ergue":
			k = 11 if _t < 0.7 else (10 if _t < 1.2 else (0 if _t < 2.0 else (7 if _t < 3.4 else int(_t * 1.6) & 1)))
	var cor := Color(String(mais["cor"])) if mais.has("cor") else Color.WHITE
	var esp: bool = mais.get("esp", false)
	ci.draw_rect(Rect2(roundf(x) - 34.0, y - 2.0, 68, 5), Color(0.02, 0.02, 0.06, 0.32))
	ci.draw_texture_rect_region(_im("colossos"), Rect2(roundf(x) - (116.0 if esp else 92.0), y - 148.0, -208.0 if esp else 208.0, 160.0), Rect2(k * 208, (Colossos.ORDEM.size() if faz == "estatua" else Colossos.linha(String(q[1]))) * 160, 208, 160), cor)


## Uma mula ou uma mesa: ["o", nome, x, y, o que faz, {vai}].
func _coisa(ci: CanvasItem, q: Array) -> void:
	var x := float(q[2]) + float(q[5].get("vai", 0.0)) * _t
	var y := float(q[3])
	if String(q[1]) in FIGURAS:
		# parada, a respirar; ou a andar, em dois passos
		var qd := 0 if q[4] == "parado" else 1 + int(_t * (9.0 if q[4] == "corre" else 5.0)) % 2
		var esp: bool = q[5].get("esp", false)
		ci.draw_rect(Rect2(roundf(x) - 12.0, y - 2.0, 24, 4), Color(0.02, 0.02, 0.06, 0.32))
		ci.draw_texture_rect_region(_im("lugares/g_" + String(q[1])), Rect2(roundf(x) - 36.0, y - 60.0, -72.0 if esp else 72.0, 64.0), Rect2(qd * 72, 0, 72, 64))
		return
	var salta := absf(sin(_t * 12.0)) * 4.0 if q[4] == "corre" else (absf(sin(_t * 6.0)) * 1.6 if q[4] == "anda" else 0.0)
	ci.draw_rect(Rect2(roundf(x) - 26.0, y - 2.0, 52, 4), Color(0.02, 0.02, 0.06, 0.32))
	ci.draw_texture_rect(_im("lugares/x_" + String(q[1])), Rect2(roundf(x) - 36.0, roundf(y - 52.0 - salta), 72, 56), false)


func _tropa(ci: CanvasItem, q: Array) -> void:
	var mais: Dictionary = q[6]
	var x := float(q[3]) + float(mais.get("vai", 0.0)) * _t
	var y := float(q[4])
	var de := x * 0.13                                 # cada um ao seu tempo
	var k := 0
	var vista := 2
	match String(q[5]):
		"parado":
			k = int(_t * 1.3 + de) & 1
		"frente":
			k = int(_t * 1.3 + de) & 1
			vista = 1
		"costas":
			k = int(_t * 1.3 + de) & 1
			vista = 0
		"anda":
			k = Lutador.ANDAR + int(_t * 8.0 + de) % 6
		"golpe":
			var c := fmod(_t + de, 1.5)
			k = Lutador.GOLPE_A + int(c * 6.0) if c < 0.66 else Lutador.GUARDA
		"brada":
			k = Lutador.BRADO + (int(_t * 4.0 + de) & 1)
		"corre":
			k = Lutador.CORRER + int(_t * 11.0 + de) % 6
		"foge":
			k = Lutador.FUGA + int(_t * 10.0 + de) % 4
		"corpo":
			k = Lutador.CORPO
		"cansado":
			k = Lutador.CANSADO
	var cel := int(mais.get("v", 0)) * 108 + vista * 36 + k
	var esp: bool = mais.get("esp", false)
	if String(q[5]) != "corpo":
		ci.draw_rect(Rect2(roundf(x) - 11.0, y - 2.0, 24, 4), Color(0.02, 0.02, 0.06, 0.32))
	@warning_ignore("integer_division")
	ci.draw_texture_rect_region(_im("luta/%d_%s" % [_reino(q[1]), q[2]]), Rect2(roundf(x) - 64.0, y - 90.0, -128.0 if esp else 128.0, 104.0), Rect2(cel % 18 * 128, cel / 18 * 104, 128, 104))


func _fogueira(ci: CanvasItem, o: Vector2) -> void:
	for r: Array in [[70.0, 0.06], [48.0, 0.08], [28.0, 0.12]]:
		ci.draw_circle(o + Vector2(0, -6), float(r[0]) + sin(_t * 7.0) * 1.5, Color(1.0, 0.62, 0.25, r[1]))
	for k in 22:
		var f := fposmod(_t * (1.1 + k % 5 * 0.16) + k * 0.31, 1.0)
		var tm := roundf(9.0 * (1.0 - f) + 1.0)
		ci.draw_rect(Rect2((o + Vector2(sin(k * 5.3) * 9.0 * (1.0 - f * 0.6) - tm / 2.0, -f * 32.0 - 4.0)).round(), Vector2(tm, tm)), [Color("fff2b0"), Color("ffc04a"), Color("f2752a"), Color("b8341c")][mini(3, int(f * 4.0))])


# ---------- o que anda no ar ----------

const AR := {"neve": [70, "f4faff"], "nevao": [240, "f4faff"], "faiscas": [34, "ffb040"], "petalas": [36, "f8b4c4"], "areia": [60, "f6d494"], "po": [40, "d8bc94"], "vento": [16, "ffffff"], "pirilampos": [22, "d8ff8c"], "chuva": [190, "a8bccc"], "fumo": [26, "8a8088"], "esporos": [54, "f0d8ff"]}


func _mexer_graos(p: Dictionary, delta: float) -> void:
	var ar := String(p.get("ar", ""))
	if ar == "":
		return
	var n: int = AR[ar][0]
	while _graos.size() < n:
		_graos.append({"x": _rng.randf_range(0.0, LARG), "y": _rng.randf_range(0.0, ALT), "s": _rng.randf() * 100.0, "g": _rng.randi() % 3})
	for g in _graos:
		var s := float(g["s"])
		var v := Vector2.ZERO
		match ar:
			"neve":
				v = Vector2(sin(_t + s) * 8.0 - 6.0, 16.0 + g["g"] * 7.0)
			"nevao":
				v = Vector2(-150.0 - g["g"] * 50.0, 46.0 + g["g"] * 16.0)
			"faiscas":
				v = Vector2(sin(_t * 2.0 + s) * 9.0, -20.0 - g["g"] * 12.0)
			"petalas":
				v = Vector2(-16.0 + sin(_t * 1.6 + s) * 14.0, 13.0 + g["g"] * 4.0)
			"areia":
				v = Vector2(70.0 + g["g"] * 30.0, sin(_t * 2.0 + s) * 5.0)
			"po", "fumo":
				v = Vector2(sin(s) * 12.0, -9.0)
			"vento":
				v = Vector2(130.0 + g["g"] * 30.0, sin(_t + s) * 6.0)
			"esporos":
				v = Vector2(sin(_t * 0.8 + s) * 9.0, -7.0 - g["g"] * 3.0)
			"pirilampos":
				v = Vector2(sin(_t * 0.9 + s) * 10.0, cos(_t * 0.7 + s * 2.0) * 7.0)
			"chuva":
				v = Vector2(-70.0, 330.0 + g["g"] * 50.0)
		g["x"] = fposmod(float(g["x"]) + v.x * delta, LARG)
		g["y"] = fposmod(float(g["y"]) + v.y * delta, ALT)


func _pintar_graos(ci: CanvasItem, p: Dictionary, _cx: float, _vl: float, _y0: float) -> void:
	var ar := String(p.get("ar", ""))
	if ar == "":
		return
	var cor := Color(String(AR[ar][1]))
	for g in _graos:
		var o := Vector2(roundf(g["x"]), roundf(g["y"]))
		var k := int(g["g"])
		match ar:
			"chuva":
				ci.draw_line(o, o + Vector2(-2.0, 9.0), Color(cor, 0.42 + 0.1 * k), 1.0)
			"nevao":
				ci.draw_rect(Rect2(o, Vector2(2 + k, 1 + (k & 1))), Color(cor, 0.85))
			"vento":
				ci.draw_rect(Rect2(o, Vector2(16 + 8 * k, 1)), Color(cor, 0.35))
			"areia":
				ci.draw_rect(Rect2(o, Vector2(4 + 3 * k, 1)), Color(cor, 0.6))
			"petalas":
				ci.draw_rect(Rect2(o, Vector2(3, 2) if int(_t * 3.0 + float(g["s"])) & 1 else Vector2(2, 3)), cor if k > 0 else cor.darkened(0.14))
			"pirilampos":
				var b := 0.5 + 0.5 * sin(_t * 2.4 + float(g["s"]))
				ci.draw_rect(Rect2(o - Vector2(1, 1), Vector2(4, 4)), Color(cor, 0.2 * b))
				ci.draw_rect(Rect2(o, Vector2(2, 2)), Color(cor, b))
			"po", "fumo":
				ci.draw_rect(Rect2(o, Vector2(3 + 2 * k, 3 + 2 * k)), Color(cor, 0.26))
			_:
				ci.draw_rect(Rect2(o, Vector2(2, 2) if k > 0 else Vector2(1, 1)), Color(cor, 0.9))
