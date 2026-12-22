extends SceneTree
## Desenha as folhas de bonecos de cada reino (imagens/gente_N.png). Correr quando se mexe em figuras.gd ou nas cores.
##     godot --headless --path . -s res://scripts/testes/fazer_folhas.gd


func _init() -> void:
	for r in Tema.EQUIPAS.size():
		Figuras.fazer_folha(r).save_png("res://imagens/gente_%d.png" % r)
		print("reino ", r)
	quit()
