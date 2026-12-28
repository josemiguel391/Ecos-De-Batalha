class_name Olhar
extends RefCounted
## Liga o olhar final (olhar.gdshader) a um ecrã e muda-lhe o ar conforme a terra, a hora e o tempo que faz.

## Por região: cor do ar, saturação, contraste, calor.
const TERRA := [
	[Color(1.02, 1.01, 0.97), 1.07, 1.05, 0.0], [Color(0.95, 0.99, 1.06), 0.94, 1.04, 0.0], [Color(1.05, 0.95, 0.90), 0.96, 1.09, 0.45], [Color(1.06, 1.00, 0.90), 1.05, 1.05, 1.0],
	[Color(1.02, 1.00, 1.00), 1.11, 1.04, 0.0], [Color(1.04, 1.01, 0.94), 1.05, 1.05, 0.25], [Color(1.00, 1.03, 1.00), 1.14, 1.05, 0.0], [Color(1.04, 1.01, 0.93), 1.03, 1.05, 0.2],
	# a Outra Margem
	[Color(0.97, 1.02, 1.03), 1.08, 1.05, 0.0], [Color(0.95, 0.99, 1.06), 0.94, 1.04, 0.0], [Color(0.96, 0.98, 1.07), 1.05, 1.10, 0.0], [Color(1.01, 1.02, 1.04), 0.98, 1.06, 0.3],
	[Color(1.03, 0.98, 1.06), 1.12, 1.04, 0.0], [Color(0.90, 0.99, 1.04), 0.82, 1.14, 0.0], [Color(0.99, 1.03, 1.01), 1.14, 1.05, 0.0], [Color(1.05, 1.00, 0.98), 1.12, 1.03, 0.3],
]
const CEU := {"chuva": [0.84, 0.0], "trovoada": [0.74, 0.0], "neve": [0.88, 0.0], "nevao": [0.78, 0.0], "nevoeiro": [0.72, 0.0], "cinza": [0.80, 0.6], "areia": [0.90, 0.8]}

var mt := ShaderMaterial.new()
var _ar := Color(1, 1, 1)
var _sol := 0.0
var _v := Vector3(1, 1, 0)               ## saturação, contraste, calor


func _init(ecra: Sprite2D) -> void:
	mt.shader = preload("res://scripts/jogo/olhar.gdshader")
	mt.set_shader_parameter("liso", ecra.texture)
	ecra.material = mt


func atualizar(terra: int, ceu: String, noite: float, delta: float, mar: bool = false, hora: float = 15.0) -> void:
	Opcoes.ler()
	var e: Array = TERRA[0 if mar else clampi(terra, 0, 15)]
	var c: Array = CEU.get(ceu, [1.0, 1.0])
	var k := 1.0 - exp(-2.5 * delta)
	_ar = _ar.lerp(e[0], k)
	_v = _v.lerp(Vector3(float(e[1]) * float(c[0]), e[2], float(e[3]) * float(c[1]) * (1.0 - noite)), k)
	mt.set_shader_parameter("ar", Vector3(_ar.r, _ar.g, _ar.b))
	mt.set_shader_parameter("sat", _v.x)
	mt.set_shader_parameter("contraste", _v.y)
	mt.set_shader_parameter("calor", _v.z)
	mt.set_shader_parameter("brilho", lerpf(0.34, 0.95, noite))
	# ao fim da tarde a luz é baixa e laranja; com chuva quase não há
	var baixo := clampf(1.0 - absf(hora - 19.0) / 2.4, 0.0, 1.0) + clampf(1.0 - absf(hora - 6.4) / 1.8, 0.0, 1.0)
	var fs := (0.55 + 0.45 * baixo) * (1.0 - noite) * (1.0 if ceu in ["limpo", "areia"] else 0.12)
	_sol = lerpf(_sol, fs, k)
	var cs := Color(1.0, 0.88, 0.62).lerp(Color(1.0, 0.56, 0.30), minf(1.0, baixo))
	mt.set_shader_parameter("sol", Color(cs, _sol))
	mt.set_shader_parameter("ligado", 1.0 if Opcoes.efeitos else 0.0)


## As luzes da noite, em pontos do ecrã (x, y, raio). "noite" 0 desliga tudo.
func luzes(noite: float, ls: PackedVector3Array, ecra: Sprite2D = null, _tam: Vector2 = Vector2.ONE, ceu: String = "limpo") -> void:
	mt.set_shader_parameter("noite", noite * (1.0 if ceu in ["limpo", "nevoeiro"] else 1.12))
	if noite <= 0.0 or ecra == null:
		return
	var t := ecra.texture.get_size()
	var n := mini(64, ls.size())
	var a := PackedVector3Array()
	a.resize(64)
	for i in n:
		var p := (Vector2(ls[i].x, ls[i].y) - ecra.position) / ecra.scale
		a[i] = Vector3(p.x, p.y, ls[i].z / ecra.scale.x)
	mt.set_shader_parameter("n_luzes", n)
	mt.set_shader_parameter("luz", a)
	mt.set_shader_parameter("tam_ecra", t)
