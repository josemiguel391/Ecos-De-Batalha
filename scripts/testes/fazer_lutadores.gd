extends SceneTree
## Desenha as folhas de combate (imagens/luta/REINO_TROPA.png). Correr quando se mexe em lutador.gd, figuras.gd ou nas cores.
##     godot --headless --path . -s res://scripts/testes/fazer_lutadores.gd -- [reino de] [reino até] [tropa]


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var de := int(arg[0]) if arg.size() > 0 else 0
	var ate := int(arg[1]) if arg.size() > 1 else Tema.EQUIPAS.size() - 1
	var so := String(arg[2]) if arg.size() > 2 else ""
	var pasta := String(arg[3]) if arg.size() > 3 else "res://imagens/luta"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	for r in range(de, ate + 1):
		for t: String in Figuras.TIPOS:
			if so == "" or t in so.split(","):
				Lutador.fazer_folha(r, t).save_png("%s/%d_%s.png" % [pasta, r, t])
		print("reino ", r)
	quit()
