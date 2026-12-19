class_name SkillSlot
extends Control
## Slot de golpe do HUD, desenhado à mão.
## Mostra o golpe/upgrade equipado, a entrada, a recarga (Timer) e o efeito ativo.

var slot_id: String = "light"
var title: String = "Jab e Direto"
var input_hint: String = "Normal"
var icon_text: String = "JAB"
var accent: Color = UIKit.COL_MUTED
var is_upgrade: bool = false
var cooldown_left: float = 0.0
var cooldown_total: float = 0.0
var active_left: float = 0.0
var active_total: float = 0.0
var active_label: String = ""
var denied_flash: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(148, 84)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func setup(p_slot: String) -> void:
	slot_id = p_slot
	title = ""
	input_hint = GameData.slot_short(p_slot)
	icon_text = "?"
	accent = UIKit.COL_MUTED
	set_process(true)
	queue_redraw()


func set_state(p_title: String, p_icon: String, p_accent: Color, p_is_upgrade: bool) -> void:
	title = p_title
	icon_text = p_icon
	accent = p_accent
	is_upgrade = p_is_upgrade
	queue_redraw()


func set_cooldown(left: float, total: float) -> void:
	cooldown_left = left
	cooldown_total = total
	queue_redraw()


func set_active(left: float, total: float, label: String) -> void:
	active_left = left
	active_total = total
	active_label = label
	queue_redraw()


func flash_denied() -> void:
	denied_flash = 0.35
	queue_redraw()


func _process(delta: float) -> void:
	if denied_flash > 0.0:
		denied_flash = maxf(0.0, denied_flash - delta)
		queue_redraw()


func _rounded(rect: Rect2, bg: Color, border: Color, width: int = 2, radius: int = 10) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var body := Rect2(Vector2.ZERO, Vector2(w, h))
	var bg := Color("#0d1529")
	var border := Color("#2c3f6e")
	if is_upgrade:
		bg = accent.darkened(0.78)
		border = accent.darkened(0.15)
	if denied_flash > 0.0:
		border = UIKit.COL_RED
	if active_left > 0.0:
		border = UIKit.COL_GREEN
	_rounded(body, Color(bg.r, bg.g, bg.b, 0.94), border, 2, 12)

	# Ícone.
	var icon_rect := Rect2(8, 8, 42, 42)
	_rounded(icon_rect, accent.darkened(0.55) if is_upgrade else Color("#1b2744"), border if is_upgrade else Color("#31446e"), 2, 9)
	var font := ThemeDB.fallback_font
	var icon_size := 15 if icon_text.length() <= 2 else 12
	var isz := font.get_string_size(icon_text, HORIZONTAL_ALIGNMENT_LEFT, -1, icon_size)
	draw_string(font, icon_rect.position + Vector2((icon_rect.size.x - isz.x) * 0.5, icon_rect.size.y * 0.5 + isz.y * 0.30), icon_text, HORIZONTAL_ALIGNMENT_LEFT, -1, icon_size, Color.WHITE if is_upgrade else UIKit.COL_MUTED)

	# Coluna de texto à direita do ícone: título (linha 1), entrada (linha 2) e status (linha 3).
	var text_x := 55.0
	var text_w := w - text_x - 7.0
	var title_size := 12
	if title.length() > 12:
		title_size = 11
	draw_string(font, Vector2(text_x, 22), title, HORIZONTAL_ALIGNMENT_LEFT, text_w, title_size, Color.WHITE)
	draw_string(font, Vector2(text_x, 36), input_hint.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, text_w, 9, accent.lightened(0.25) if is_upgrade else Color("#8fa0c8"))

	# Informação de recarga/efeito (linha 3).
	if cooldown_left > 0.0:
		# Véu de recarga sobre o slot.
		var ratio := clampf(cooldown_left / maxf(cooldown_total, 0.01), 0.0, 1.0)
		draw_rect(Rect2(2, 2 + (h - 4) * (1.0 - ratio), w - 4, (h - 4) * ratio), Color(0.02, 0.03, 0.08, 0.55), true)
		draw_string(font, Vector2(text_x, 51), "RECARGA %.0fs" % ceilf(cooldown_left), HORIZONTAL_ALIGNMENT_LEFT, text_w, 11, UIKit.COL_GOLD)
		var bar_rect := Rect2(8, h - 12, w - 16, 5)
		_rounded(bar_rect, Color("#0a1020"), Color(0, 0, 0, 0), 0, 3)
		_rounded(Rect2(8, h - 12, (w - 16) * (1.0 - ratio), 5), accent, Color(0, 0, 0, 0), 0, 3)
	elif active_left > 0.0:
		var status_text := "%s %.1fs" % [active_label, active_left]
		draw_string(font, Vector2(text_x, 51), status_text, HORIZONTAL_ALIGNMENT_LEFT, text_w, 11, UIKit.COL_GREEN)
		var ratio2 := clampf(active_left / maxf(active_total, 0.01), 0.0, 1.0)
		_rounded(Rect2(8, h - 12, w - 16, 5), Color("#0a1020"), Color(0, 0, 0, 0), 0, 3)
		_rounded(Rect2(8, h - 12, (w - 16) * ratio2, 5), UIKit.COL_GREEN, Color(0, 0, 0, 0), 0, 3)
	else:
		draw_string(font, Vector2(text_x, 51), "PRONTO", HORIZONTAL_ALIGNMENT_LEFT, text_w, 11, accent.lightened(0.25) if is_upgrade else UIKit.COL_MUTED)

	# Rodapé: tipo do golpe.
	var footer := "UPGRADE EQUIPADO" if is_upgrade else "GOLPE BASE"
	draw_string(font, Vector2(10, h - 18), footer, HORIZONTAL_ALIGNMENT_LEFT, w - 20, 10, accent if is_upgrade else Color("#6f80a8"))
