class_name Quadro
extends Control
## Um bocado de painel desenhado à mão. Quem o cria diz-lhe que função pinta ("pintor").

var pintor := Callable()


func _draw() -> void:
	if pintor.is_valid():
		pintor.call(self)
