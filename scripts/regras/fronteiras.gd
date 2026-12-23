class_name Fronteiras
extends RefCounted
## De quem é cada pedaço de chão: manda ali quem manda na povoação mais perto (a pé, não em linha reta).
## imagens/fronteiras.png guarda, por cada quadrado de 40 passos, o número da povoação (255 = mar ou terra de ninguém).
## É feita por ferramentas/fronteiras.py; quem manda em cada povoação lê-se do mundo, por isso as fronteiras mexem-se com as guerras.

static var _img: Image


static func imagem() -> Image:
	if _img == null:
		_img = load("res://imagens/fronteiras.png") as Image
	return _img


static func povoacao_em(x: float, y: float) -> int:
	var im := imagem()
	var v := im.get_pixel(clampi(int(x / TerrenoMundo.C), 0, im.get_width() - 1), clampi(int(y / TerrenoMundo.C), 0, im.get_height() - 1)).r8
	return v if v < 255 else -1


## O reino que manda aqui (0 = tu), ou -1.
static func dono_em(m: Mundo, x: float, y: float) -> int:
	var i := povoacao_em(x, y)
	return int(m.pov[i]["lado"]) if i >= 0 and i < m.pov.size() else -1
