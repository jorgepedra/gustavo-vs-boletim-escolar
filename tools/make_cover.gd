extends SceneTree
## Gera a arte de capa a partir da imagem oficial enviada pelo usuário:
##  - assets/ui/cover.png       capa original em PNG (1159 × 1358)
##  - assets/ui/menu_cover.png  fundo 1280 × 720 do menu principal, com a capa em
##                              destaque à direita e um fundo escuro vindo dela mesma
## Uso: godot --headless --path . -s res://tools/make_cover.gd

const SRC := "res://.cloud-attachments/ae079e9b189ab55cc0fe1090ef4370d2c108fccd71dea0c57cb23762b46912a0.webp"
const COVER_OUT := "res://assets/ui/cover.png"
const MENU_OUT := "res://assets/ui/menu_cover.png"

const MENU_W := 1280
const MENU_H := 720
const POSTER_X := 785
const POSTER_Y := 56
const POSTER_H := 540

const NAVY := Color(0.015, 0.025, 0.07)
const FRAME := Color(1.0, 0.54, 0.24, 0.85)


func _initialize() -> void:
	var src := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	if src == null:
		push_error("Capa não encontrada: %s" % SRC)
		quit(1)
		return
	src.convert(Image.FORMAT_RGBA8)

	# 1) Capa original em PNG (usada também em saves/loja e como referência).
	var cover_err := src.save_png(ProjectSettings.globalize_path(COVER_OUT))
	print("cover: %s (%dx%d) err=%d" % [COVER_OUT, src.get_width(), src.get_height(), cover_err])

	# 2) Fundo do menu: a própria capa ampliada para 1280 de largura, cortada,
	# escurecida e puxada para o azul-marinho da interface.
	var bg := src.duplicate() as Image
	var new_h := int(round(float(src.get_height()) * (float(MENU_W) / float(src.get_width()))))
	bg.resize(MENU_W, new_h, Image.INTERPOLATE_LANCZOS)
	var crop_y := int(round(float(new_h - MENU_H) * 0.42))
	bg = bg.get_region(Rect2i(0, crop_y, MENU_W, MENU_H))
	bg.adjust_bcs(0.42, 1.06, 0.82)
	var tint := Image.create(MENU_W, MENU_H, false, Image.FORMAT_RGBA8)
	tint.fill(Color(NAVY.r, NAVY.g, NAVY.b, 0.58))
	bg.blend_rect(tint, Rect2i(0, 0, MENU_W, MENU_H), Vector2i.ZERO)

	# 3) Capa em destaque à direita, inteira, acima do cartão de dica.
	var poster_h := POSTER_H
	var poster_w := int(round(float(src.get_width()) * float(poster_h) / float(src.get_height())))
	var poster := src.duplicate() as Image
	poster.resize(poster_w, poster_h, Image.INTERPOLATE_LANCZOS)

	var shadow := Image.create(poster_w, poster_h, false, Image.FORMAT_RGBA8)
	shadow.fill(Color(0.0, 0.0, 0.0, 0.50))
	bg.blend_rect(shadow, Rect2i(0, 0, poster_w, poster_h), Vector2i(POSTER_X + 10, POSTER_Y + 12))

	var frame := Image.create(poster_w + 6, poster_h + 6, false, Image.FORMAT_RGBA8)
	frame.fill(FRAME)
	bg.blend_rect(frame, Rect2i(0, 0, poster_w + 6, poster_h + 6), Vector2i(POSTER_X - 3, POSTER_Y - 3))
	bg.blit_rect(poster, Rect2i(0, 0, poster_w, poster_h), Vector2i(POSTER_X, POSTER_Y))

	var menu_err := bg.save_png(ProjectSettings.globalize_path(MENU_OUT))
	print("menu_cover: %s (%dx%d) poster=%dx%d at (%d,%d) err=%d" % [MENU_OUT, MENU_W, MENU_H, poster_w, poster_h, POSTER_X, POSTER_Y, menu_err])
	quit(0)
