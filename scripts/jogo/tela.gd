class_name Tela
extends Node2D
## Uma camada de desenho. Quem a cria diz-lhe que função pinta ("pintor"), e ela chama-a quando for preciso.

var pintor := Callable()


func _draw() -> void:
	if pintor.is_valid():
		pintor.call(self)
