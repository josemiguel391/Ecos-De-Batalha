class_name Quadro
extends Control
## Um bocado de painel desenhado à mão. Quem o cria diz-lhe que função pinta ("pintor").
## Lembra-se do estilo que estava em uso quando nasceu, para se pintar sempre com as mesmas cores.

var pintor := Callable()
var estilo := ""


func _init() -> void:
	estilo = Tema.estilo


func _draw() -> void:
	if pintor.is_valid():
		var antes := Tema.estilo
		Tema.usar(estilo)
		pintor.call(self)
		Tema.usar(antes)
