extends SceneTree
## Guarda uma folha com todos os bonecos, ampliada, para se ver como ficaram sem abrir o jogo.
##
##   godot --headless --path . -s res://scripts/testes/ver_figuras.gd -- /caminho/para/pasta
##
## Cria "figuras_tropas.png" (as tropas das duas hostes sobre erva) e "figuras_atlas.png" (a imagem inteira).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := "user://" if args.is_empty() else String(args[0])
	var atlas := Figuras.imagem()
	var folha := Image.create(Figuras.CL * 13 + 4, Figuras.CA * 12 + 4, false, Image.FORMAT_RGBA8)
	folha.fill(Color("457a3e"))
	for lado in 2:
		for ti in Figuras.TIPOS.size():
			for vista in 3:
				for pose in 4:
					var o := Figuras.origem(ti, lado, (ti + vista) % 3, vista, pose)
					var x := 2 + (vista * 4 + pose) * Figuras.CL + (vista * 6)
					var y := 2 + (lado * 6 + ti) * Figuras.CA
					folha.blend_rect(atlas, Rect2i(int(o.x), int(o.y), Figuras.CL, Figuras.CA), Vector2i(x, y))
	folha.resize(folha.get_width() * 5, folha.get_height() * 5, Image.INTERPOLATE_NEAREST)
	folha.save_png(pasta.path_join("figuras_tropas.png"))
	var fundo := Image.create(atlas.get_width(), 220, false, Image.FORMAT_RGBA8)
	fundo.fill(Color("457a3e"))
	fundo.blend_rect(atlas, Rect2i(0, Figuras.ALT_CELULAS, atlas.get_width(), 200), Vector2i(0, 10))
	fundo.resize(fundo.get_width() * 3, fundo.get_height() * 3, Image.INTERPOLATE_NEAREST)
	fundo.save_png(pasta.path_join("figuras_aderecos.png"))
	print("Guardado em ", pasta)
	quit()
