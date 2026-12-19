extends SceneTree
## Utilitário de desenvolvimento: converte SVGs em PNGs para inspeção visual.

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/preview")
	var files := [
		["assets/sprites/gustavo.svg", "gustavo", 1.0],
		["assets/sprites/bosses/matematica.svg", "matematica", 1.0],
		["assets/sprites/bosses/portugues.svg", "portugues", 1.0],
		["assets/sprites/bosses/ia.svg", "ia", 1.0],
		["assets/sprites/bosses/edfisica.svg", "edfisica", 1.0],
		["assets/sprites/bosses/banco_dados.svg", "banco_dados", 1.0],
		["assets/sprites/bosses/frontend.svg", "frontend", 1.0],
		["assets/sprites/bosses/backend.svg", "backend", 1.0],
		["assets/sprites/bosses/versionamento.svg", "versionamento", 1.0],
		["assets/sprites/bosses/mobile.svg", "mobile", 1.0],
		["assets/sprites/bosses/multidisciplinar.svg", "multidisciplinar", 1.0],
		["assets/sprites/bosses/boletim.svg", "boletim", 1.0],
		["assets/backgrounds/arena_matematica.svg", "arena_matematica", 0.6],
		["assets/backgrounds/arena_boletim.svg", "arena_boletim", 0.6],
		["assets/backgrounds/arena_ia.svg", "arena_ia", 0.6],
	]
	for entry in files:
		var src: String = "res://" + str(entry[0])
		var dst: String = "res://tests/preview/" + str(entry[1]) + ".png"
		var bytes := FileAccess.get_file_as_bytes(src)
		if bytes.is_empty():
			print("vazio: ", src)
			continue
		var img := Image.new()
		var err := img.load_svg_from_buffer(bytes, float(entry[2]))
		if err != OK:
			print("erro ", err, " em ", src)
			continue
		img.save_png(dst)
	print("[svg_preview] PNGs gerados.")
	quit()
