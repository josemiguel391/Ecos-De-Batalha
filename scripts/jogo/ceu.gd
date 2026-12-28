class_name Ceu
extends ColorRect
## A camada do tempo que faz (chuva, neve, areia...). O mapa e a batalha têm cada um a sua.

const TIPOS := ["limpo", "chuva", "trovoada", "neve", "nevao", "areia", "cinza", "nevoeiro"]

var cheio := 1.0                      ## para o tempo se ver mais leve do que é (a neblina da Mata da Penumbra)
var _agora := "limpo"
var _f := 0.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/jogo/ceu.gdshader")
	material = m


## Chamar em cada imagem: que tempo faz, quantos pixels do ecrã tem um de arte e onde está a câmara.
func atualizar(tempo: String, zoom: float, canto: Vector2, delta: float, ja: bool = false) -> void:
	_t += delta
	if tempo != _agora:
		_f = 0.0 if ja else maxf(0.0, _f - delta * 0.9)
		if _f <= 0.0:
			_agora = tempo
	else:
		_f = 1.0 if ja else minf(1.0, _f + delta * 0.6)
	visible = _agora != "limpo" and _f > 0.0
	if not visible:
		return
	size = get_viewport_rect().size
	var m := material as ShaderMaterial
	m.set_shader_parameter("tamanho", size)
	m.set_shader_parameter("ponto", zoom)
	m.set_shader_parameter("desvio", canto.floor())
	m.set_shader_parameter("tempo", fmod(_t, 600.0))
	m.set_shader_parameter("forca", _f * cheio)
	m.set_shader_parameter("tipo", TIPOS.find(_agora))
