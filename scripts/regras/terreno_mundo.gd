class_name TerrenoMundo
extends Terreno
## O chão do mundo, lido das imagens feitas por ferramentas/mundo.py.
##
## mundo.png: um ponto por cada 8 passos (costa, região e mata, rio) · caminhos.png: um ponto por cada 40 (custo, bocado de terra, marcas)

const P := 8.0
const C := 40.0
const NX := 640
const NY := 360
const LX := 3200
const LY := 1800

## Marcas de cada quadrado
const MAR := 1
const ESTRADA := 2
const MATA := 4
const PONTE := 8
const SERRA := 16
const MONTE := 32
const PRAIA := 64

## Daqui para nascente é a Outra Margem: outra erva, outras árvores, outros bichos.
const ALEM := 19300.0

static var _img: Image
static var _a: PackedByteArray           ## mundo.png, 3 bytes por ponto
static var _g: PackedByteArray           ## caminhos.png, 3 bytes por quadrado


static func imagem() -> Image:
	_ler()
	return _img


static func _ler() -> void:
	if _img != null:
		return
	_img = load("res://imagens/mundo.png") as Image
	_img.convert(Image.FORMAT_RGB8)
	_a = _img.get_data()
	var c := load("res://imagens/caminhos.png") as Image
	c.convert(Image.FORMAT_RGB8)
	_g = c.get_data()


static func _i(x: float, y: float) -> int:
	return (clampi(int(y / P), 0, LY - 1) * LX + clampi(int(x / P), 0, LX - 1)) * 3


static func quadrado(x: float, y: float) -> int:
	return (clampi(int(y / C), 0, NY - 1) * NX + clampi(int(x / C), 0, NX - 1)) * 3


## Distância à costa, em passos: positiva em terra, negativa no mar.
static func costa(x: float, y: float) -> float:
	return (_a[_i(x, y)] - 128) * 4.0


static func regiao(x: float, y: float) -> int:
	@warning_ignore("integer_division")
	return (_a[_i(x, y) + 1] / 15) & 7


static func rio_em(x: float, y: float) -> int:
	return _a[_i(x, y) + 2] - 128


static func marcas(x: float, y: float) -> int:
	return _g[quadrado(x, y) + 2]


static func massa(x: float, y: float) -> int:
	return _g[quadrado(x, y) + 1]


static func alem(x: float) -> bool:
	return x > ALEM


## Quanto custa andar por aqui (1 = estrada; mais é mais lento). 0 = não se passa a pé.
static func custo(x: float, y: float) -> float:
	return _g[quadrado(x, y)] / 20.0


func altura(_x: float, _y: float) -> float:
	return 0.0


func na_floresta(x: float, y: float) -> bool:
	return _a[_i(x, y) + 1] >= 120


func agua(x: float, y: float) -> int:
	if _a[_i(x, y) + 2] <= 128:
		return 0
	return 1 if marcas(x, y) & PONTE else 2


func _dist_ao_rio(x: float, y: float) -> float:
	return maxf(0.0, -float(rio_em(x, y)))
