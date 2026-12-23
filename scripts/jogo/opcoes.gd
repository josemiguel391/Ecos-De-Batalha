class_name Opcoes
extends RefCounted
## As opções do jogador (som, câmara), guardadas no mesmo ficheiro que a língua.

const FICHEIRO := "user://opcoes.cfg"

static var vol_geral := 0.8        ## 0 a 1
static var vol_ambiente := 0.6
static var vol_efeitos := 0.85
static var rato_bordas := true     ## o rato encostado à borda do ecrã move a câmara
static var aula_feita := false          ## já viu a aula da primeira batalha
static var abrandar := true        ## as cargas e a queda de um general abrandam o tempo por um instante
static var dia := 4                ## quantos minutos dura um dia no mapa, à velocidade 1
static var efeitos := true         ## água viva, claridade e cor do ar (desligar em computadores fracos)
static var _lido := false


static func ler() -> void:
	if _lido:
		return
	_lido = true
	var cfg := ConfigFile.new()
	if cfg.load(FICHEIRO) != OK:
		return
	vol_geral = float(cfg.get_value("som", "geral", vol_geral))
	vol_ambiente = float(cfg.get_value("som", "ambiente", vol_ambiente))
	vol_efeitos = float(cfg.get_value("som", "efeitos", vol_efeitos))
	efeitos = bool(cfg.get_value("imagem", "efeitos", efeitos))
	aula_feita = bool(cfg.get_value("jogo", "aula_feita", aula_feita))
	abrandar = bool(cfg.get_value("jogo", "abrandar", abrandar))
	dia = clampi(int(cfg.get_value("jogo", "dia", dia)), 2, 10)
	acertar_dia()
	rato_bordas = bool(cfg.get_value("camara", "rato_bordas", rato_bordas))


static func gravar() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FICHEIRO)
	cfg.set_value("som", "geral", vol_geral)
	cfg.set_value("som", "ambiente", vol_ambiente)
	cfg.set_value("som", "efeitos", vol_efeitos)
	cfg.set_value("camara", "rato_bordas", rato_bordas)
	cfg.set_value("imagem", "efeitos", efeitos)
	cfg.set_value("jogo", "aula_feita", aula_feita)
	cfg.set_value("jogo", "abrandar", abrandar)
	cfg.set_value("jogo", "dia", dia)
	cfg.save(FICHEIRO)


## Um dia mais comprido não faz a companhia andar mais devagar: o que muda é quanto se faz num dia.
static func acertar_dia() -> void:
	Mapa.ritmo = 24.0 / (dia * 60.0)
	Mundo.marcha = 0.5 / Mapa.ritmo


## Move a câmara quando o rato está encostado a uma borda da janela. Devolve a direção (ou zero).
static func empurrao_das_bordas(vp: Viewport) -> Vector2:
	ler()
	if not rato_bordas or not DisplayServer.window_is_focused():
		return Vector2.ZERO
	var m := vp.get_mouse_position()
	var tam := vp.get_visible_rect().size
	if m.x < 0.0 or m.y < 0.0 or m.x > tam.x or m.y > tam.y:
		return Vector2.ZERO
	var borda := 10.0
	var d := Vector2.ZERO
	if m.x <= borda:
		d.x -= 1.0
	elif m.x >= tam.x - borda:
		d.x += 1.0
	if m.y <= borda:
		d.y -= 1.0
	elif m.y >= tam.y - borda:
		d.y += 1.0
	return d
