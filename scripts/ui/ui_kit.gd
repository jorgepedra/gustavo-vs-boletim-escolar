class_name UIKit
extends RefCounted
## Kit visual compartilhado por todas as telas da interface.
## Tudo é montado por código para manter as cenas .tscn simples e fáceis de editar.

const COL_BG := Color("#070b17")
const COL_PANEL := Color("#111a31")
const COL_PANEL_SOFT := Color("#182342")
const COL_BORDER := Color("#2c3d68")
const COL_TEXT := Color("#f4f7ff")
const COL_MUTED := Color("#9aa8cb")
const COL_ACCENT := Color("#ff8a3d")
const COL_ACCENT_DARK := Color("#b8551c")
const COL_SECONDARY := Color("#7c5cff")
const COL_CYAN := Color("#4cc9f0")
const COL_GREEN := Color("#43d17a")
const COL_RED := Color("#ff5d6c")
const COL_GOLD := Color("#ffd166")


static func style_panel(bg: Color = COL_PANEL, border: Color = COL_BORDER, radius: int = 16, border_width: int = 2, padding: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 4)
	return box


static func style_button(button: Button, accent: Color = COL_ACCENT, font_size: int = 20) -> void:
	var normal := style_panel(Color("#141e38"), Color("#34497a"), 12, 2, 0)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	normal.shadow_size = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.darkened(0.45)
	hover.border_color = accent
	hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.25)
	hover.shadow_size = 8
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.2)
	pressed.border_color = accent.lightened(0.3)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = accent.lightened(0.25)
	focus.set_border_width_all(3)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("#0f1629")
	disabled.border_color = Color("#22304f")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", COL_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.72, 0.6))
	button.add_theme_font_size_override("font_size", font_size)


static func make_button(text: String, accent: Color = COL_ACCENT, font_size: int = 20, min_width: float = 240.0, min_height: float = 50.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, min_height)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(button, accent, font_size)
	button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui")
	)
	return button


static func make_label(text: String, size: int = 20, color: Color = COL_TEXT, outline: int = 0, uppercase: bool = false) -> Label:
	var label := Label.new()
	label.text = text.to_upper() if uppercase else text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_color_override("font_outline_color", Color("#050812"))
		label.add_theme_constant_override("outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func make_title(text: String, size: int = 44, color: Color = COL_TEXT, outline: int = 10) -> Label:
	var label := make_label(text, size, color, outline)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 5)
	label.add_theme_constant_override("shadow_outline_size", 4)
	return label


static func make_panel(bg: Color = COL_PANEL, border: Color = COL_BORDER, radius: int = 16, border_width: int = 2, padding: int = 18) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style_panel(bg, border, radius, border_width, padding))
	return panel


static func themed_panel(panel: PanelContainer, bg: Color, border: Color, radius: int = 16, border_width: int = 2, padding: int = 18) -> void:
	panel.add_theme_stylebox_override("panel", style_panel(bg, border, radius, border_width, padding))


static func make_progress_bar(fill: Color, bg: Color = Color("#0a1020"), height: float = 18.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.max_value = 100.0
	bar.value = 100.0
	var bg_box := StyleBoxFlat.new()
	bg_box.bg_color = bg
	bg_box.set_corner_radius_all(6)
	bg_box.border_color = Color(0, 0, 0, 0.6)
	bg_box.set_border_width_all(2)
	var fill_box := StyleBoxFlat.new()
	fill_box.bg_color = fill
	fill_box.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg_box)
	bar.add_theme_stylebox_override("fill", fill_box)
	return bar


static func full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func add_backdrop(parent: Control, texture_path: String = "", tint: Color = Color(0.02, 0.03, 0.07, 0.72)) -> void:
	var path := texture_path
	if path == "" or not ResourceLoader.exists(path):
		path = "res://assets/backgrounds/arena_boletim.svg"
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/menu_fallback.svg"
	var tex_rect := TextureRect.new()
	tex_rect.texture = load(path) as Texture2D
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(tex_rect)
	var overlay := ColorRect.new()
	overlay.color = tint
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(overlay)


static func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	var m := total / 60
	var s := total % 60
	return "%d:%02d" % [m, s]


static func format_play_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	var h := total / 3600
	var m := (total % 3600) / 60
	var s := total % 60
	if h > 0:
		return "%dh %02dmin" % [h, m]
	return "%dmin %02ds" % [m, s]


## Caixa de diálogo de confirmação (usada para excluir save e sobrescrever).
static func make_confirm_dialog(title: String, text: String, ok_text: String = "Confirmar", cancel_text: String = "Cancelar") -> ConfirmationDialog:
	var dialog := ConfirmationDialog.new()
	dialog.title = title
	dialog.dialog_text = text
	dialog.ok_button_text = ok_text
	dialog.cancel_button_text = cancel_text
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	dialog.add_theme_font_size_override("font_size", 18)
	dialog.add_theme_stylebox_override("panel", style_panel(Color("#111a31"), Color("#ff8a3d"), 14, 2, 22))
	return dialog
