class_name Sombras
extends CanvasGroup
## Sombras compridas: a silhueta de cada coisa deitada no chão, para o lado de lá do sol.
## Junta-se tudo numa mancha só (por isso duas sombras cruzadas não ficam mais escuras) e pinta-se de uma vez.

const SOBE := Vector2(-0.60, 0.33)        ## para onde vai um passo de altura: para a direita e um pouco para trás
const COR := Color(0.07, 0.10, 0.20, 0.40)

var tela: Tela
var _mt := ShaderMaterial.new()
var _lotes := {}                           ## textura -> Lote
var _indices := PackedInt32Array()

const PINTOR := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ecra : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 cor : source_color = vec4(0.07, 0.10, 0.20, 0.40);
void fragment() {
	float a = textureLod(ecra, SCREEN_UV, 0.0).a;
	COLOR = vec4(cor.rgb, cor.a * smoothstep(0.35, 0.65, a));
}"
static var _shader: Shader


class Lote:
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PINTOR
	_mt.shader = _shader
	_mt.set_shader_parameter("cor", COR)
	material = _mt
	fit_margin = 4.0
	clear_margin = 4.0
	tela = Tela.new()
	add_child(tela)


func forca(k: float) -> void:
	_mt.set_shader_parameter("cor", Color(COR, COR.a * k))


func limpar() -> void:
	_lotes.clear()


## Uma imagem com os pés em "pe": destino no chão, pedaço da textura, e se está ao espelho.
func juntar(tex: Texture2D, dst: Rect2, src: Rect2, pe: Vector2, espelho: bool = false, sobe: Vector2 = SOBE) -> void:
	if not _lotes.has(tex):
		_lotes[tex] = Lote.new()
	var l: Lote = _lotes[tex]
	var t := tex.get_size()
	var x0 := dst.position.x
	var x1 := dst.position.x + dst.size.x
	var y0 := dst.position.y - pe.y
	var y1 := y0 + dst.size.y
	var u0 := src.position.x / t.x
	var u1 := (src.position.x + src.size.x) / t.x
	if espelho:
		var ut := u0
		u0 = u1
		u1 = ut
	var v0 := src.position.y / t.y
	var v1 := (src.position.y + src.size.y) / t.y
	# o que fica abaixo dos pés não se deita
	if y1 > 0.0 and y0 < 0.0:
		v1 = lerpf(v0, v1, -y0 / (y1 - y0))
		y1 = 0.0
	var a := sobe * y0
	var b := sobe * y1
	l.pts.append_array([Vector2(x0 + a.x, pe.y + a.y), Vector2(x1 + a.x, pe.y + a.y), Vector2(x1 + b.x, pe.y + b.y), Vector2(x0 + b.x, pe.y + b.y)])
	l.uv.append_array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])


## Uma textura inteira.
func inteira(tex: Texture2D, canto: Vector2, pe: Vector2) -> void:
	juntar(tex, Rect2(canto, tex.get_size()), Rect2(Vector2.ZERO, tex.get_size()), pe)


## Manda tudo para o ecrã. Chamar de dentro do pintor da tela.
func pintar(ci: CanvasItem) -> void:
	for tex: Texture2D in _lotes:
		var pts: PackedVector2Array = (_lotes[tex] as Lote).pts
		@warning_ignore("integer_division")
		var n := pts.size() / 4
		var k := _indices.size() / 6
		while k < n:
			var o := k * 4
			_indices.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
			k += 1
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _indices.slice(0, n * 6), pts, PackedColorArray([Color.BLACK]), (_lotes[tex] as Lote).uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
