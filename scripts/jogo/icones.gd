class_name Icones
extends RefCounted
## O símbolo de cada tipo de tropa, desenhado como polígonos numa grelha de 24 x 24.
## Serve nos estandartes do campo e nos painéis.

const FORMAS := {
	"lanceiros": [[Vector2(12, 1.5), Vector2(15.4, 8.5), Vector2(13, 8.5), Vector2(13, 22.5), Vector2(11, 22.5), Vector2(11, 8.5), Vector2(8.6, 8.5)]],
	"pesada": [[Vector2(12, 2), Vector2(20, 5), Vector2(20, 11), Vector2(19, 15), Vector2(16.5, 19), Vector2(12, 22), Vector2(7.5, 19), Vector2(5, 15), Vector2(4, 11), Vector2(4, 5)]],
	"levas": [
		[Vector2(11.1, 9.7), Vector2(12.9, 9.7), Vector2(12.9, 22.5), Vector2(11.1, 22.5)],
		[Vector2(6.6, 9.7), Vector2(17.4, 9.7), Vector2(17.4, 11.5), Vector2(6.6, 11.5)],
		[Vector2(6.6, 2.5), Vector2(8.4, 2.5), Vector2(8.4, 10), Vector2(6.6, 10)],
		[Vector2(11.1, 2.5), Vector2(12.9, 2.5), Vector2(12.9, 10), Vector2(11.1, 10)],
		[Vector2(15.6, 2.5), Vector2(17.4, 2.5), Vector2(17.4, 10), Vector2(15.6, 10)],
	],
	"arqueiros": [
		[Vector2(5.5, 2.5), Vector2(10, 4.3), Vector2(13.2, 7.6), Vector2(14.5, 12), Vector2(13.2, 16.4), Vector2(10, 19.7), Vector2(5.5, 21.5),
			Vector2(5.5, 19.6), Vector2(9, 18.1), Vector2(11.6, 15.4), Vector2(12.6, 12), Vector2(11.6, 8.6), Vector2(9, 5.9), Vector2(5.5, 4.4)],
		[Vector2(3, 11.1), Vector2(16.6, 11.1), Vector2(16.6, 12.9), Vector2(3, 12.9)],
		[Vector2(14.6, 8.8), Vector2(17, 8.8), Vector2(20.8, 12), Vector2(17, 15.2), Vector2(14.6, 15.2), Vector2(17.4, 12)],
	],
	"cavalaria": [[Vector2(5.5, 3), Vector2(9.2, 3), Vector2(9.2, 13), Vector2(9.6, 14.6), Vector2(10.6, 15.5), Vector2(12, 15.8), Vector2(13.4, 15.5), Vector2(14.4, 14.6),
		Vector2(14.8, 13), Vector2(14.8, 3), Vector2(18.5, 3), Vector2(18.5, 13), Vector2(17.9, 15.9), Vector2(16.4, 18.2), Vector2(14.3, 19.4), Vector2(12, 19.6),
		Vector2(9.7, 19.4), Vector2(7.6, 18.2), Vector2(6.1, 15.9), Vector2(5.5, 13)]],
	"machados": [
		[Vector2(11, 4), Vector2(13, 4), Vector2(13, 22), Vector2(11, 22)],
		[Vector2(13, 5), Vector2(17, 2.5), Vector2(20.5, 5), Vector2(21, 9), Vector2(18.5, 13), Vector2(13, 10)],
		[Vector2(11, 5), Vector2(7, 2.5), Vector2(3.5, 5), Vector2(3, 9), Vector2(5.5, 13), Vector2(11, 10)],
	],
	"general": [
		[Vector2(3, 17.5), Vector2(4.4, 6.5), Vector2(9, 11.6), Vector2(12, 4.5), Vector2(15, 11.6), Vector2(19.6, 6.5), Vector2(21, 17.5)],
		[Vector2(3, 19), Vector2(21, 19), Vector2(21, 21.5), Vector2(3, 21.5)],
	],
}


## Desenha o símbolo com o canto superior esquerdo em "pos"; escala 1 = 24 pontos de lado.
const IGUAIS := {"falange": "lanceiros", "carros": "cavalaria", "retentores": "pesada", "arqcav": "arqueiros", "besteiros": "arqueiros", "corsarios": "levas"}


static func desenhar(ci: CanvasItem, tipo: String, pos: Vector2, escala: float, cor: Color) -> void:
	tipo = IGUAIS.get(tipo, tipo)
	for forma: Array in FORMAS.get(tipo, []):
		var pts := PackedVector2Array()
		for q: Vector2 in forma:
			pts.append(pos + q * escala)
		ci.draw_colored_polygon(pts, cor)
