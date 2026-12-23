class_name Rosto
## O retrato de um veterano, montado com as folhas de imagens/veteranos.png: a cara, o que veste, o que perdeu e a lama que traz.

const L := 96
const A := 112
const CORPO := 16                ## três armaduras
const ELMO := 19                 ## três elmos
const PALA := 22
const CIC1 := 23
const CIC2 := 24
const LIGADURA := 25
const NARIZ := 26
const LAMA := 27                 ## duas folhas: pouca e muita

static var _folha: Image
static var _feitos := {}


static func _cel(k: int) -> Image:
	if _folha == null:
		_folha = (load("res://imagens/veteranos.png") as Texture2D).get_image()
		if _folha.is_compressed():
			_folha.decompress()
		_folha.convert(Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	return _folha.get_region(Rect2i(k % 8 * L, k / 8 * A, L, A))


static func textura(v: Dictionary) -> ImageTexture:
	var eq: Dictionary = v["eq"]
	var fer: Array = v["fer"]
	var suj := 2 if float(v["suj"]) > 0.66 else (1 if float(v["suj"]) > 0.3 else 0)
	var ch := "%d_%d_%d_%s_%d" % [v["cara"], eq["corpo"], eq["elmo"], str(fer), suj]
	if _feitos.has(ch):
		return _feitos[ch]
	var im := _cel(int(v["cara"]))
	var tudo := Rect2i(0, 0, L, A)
	if int(eq["corpo"]) > 0:
		im.blend_rect(_cel(CORPO + int(eq["corpo"]) - 1), tudo, Vector2i.ZERO)
	for q: Array in [["cicatriz", CIC1], ["cara", CIC2], ["olho", PALA], ["nariz", NARIZ]]:
		if q[0] in fer:
			im.blend_rect(_cel(q[1]), tudo, Vector2i.ZERO)
	if int(eq["elmo"]) > 0:
		im.blend_rect(_cel(ELMO + int(eq["elmo"]) - 1), tudo, Vector2i.ZERO)
	elif "orelha" in fer:
		im.blend_rect(_cel(LIGADURA), tudo, Vector2i.ZERO)
	if suj > 0:
		# a lama só pega onde há gente
		im.blend_rect_mask(_cel(LAMA + suj - 1), im.duplicate(), tudo, Vector2i.ZERO)
	if _feitos.size() > 60:
		_feitos.clear()
	_feitos[ch] = ImageTexture.create_from_image(im)
	return _feitos[ch]


## Moldura com o retrato. Quem já morreu fica a preto e branco.
static func pintar(ci: CanvasItem, v: Dictionary, r: Rect2) -> void:
	var morto: bool = not v["vivo"]
	ci.draw_rect(r, Color("2a1509"))
	ci.draw_rect(r.grow(-2), Color("8a7a5a") if morto else Color("c99532"))
	ci.draw_rect(r.grow(-4), Color("2c2a2a") if morto else Color("3a4a34"))
	ci.draw_circle(r.position + r.size * Vector2(0.42, 0.42), r.size.x * 0.36, Color("4a4644") if morto else Color("5f7048"))
	ci.draw_texture_rect(textura(v), r.grow(-4), false, Color(0.62, 0.60, 0.58) if morto else Color.WHITE)


static func quadro(v: Dictionary, tam: Vector2) -> Quadro:
	var q := Quadro.new()
	q.custom_minimum_size = tam
	q.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	q.pintor = func(ci: Control) -> void: pintar(ci, v, Rect2(Vector2.ZERO, tam))
	return q
