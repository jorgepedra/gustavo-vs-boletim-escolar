extends CanvasLayer
## Menu de pausa (Retomar, Configurações, Voltar ao Menu).
## Fica sobre a luta congelada (get_tree().paused = true) e processa sempre.

signal resume_requested
signal settings_requested
signal menu_requested

var _root: Control = null
var _panel: PanelContainer = null
var _info_label: Label = null
var _input_lock_until: int = 0


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.name = "PauseRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.02, 0.055, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	_panel = UIKit.make_panel(Color(0.045, 0.068, 0.13, 0.98), UIKit.COL_ACCENT.darkened(0.1), 20, 2, 26)
	_panel.position = Vector2(380, 142)
	_panel.size = Vector2(520, 436)
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)

	var chip := UIKit.make_panel(Color(0.98, 0.54, 0.24, 0.14), UIKit.COL_ACCENT, 8, 1, 5)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.add_child(UIKit.make_label("JOGO PAUSADO", 12, UIKit.COL_GOLD, 0, true))
	box.add_child(chip)

	var title := UIKit.make_title("PAUSA", 44, UIKit.COL_TEXT, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_info_label = UIKit.make_label("", 14, UIKit.COL_MUTED)
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info_label)

	var divider := ColorRect.new()
	divider.color = Color(1, 1, 1, 0.08)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 2)
	box.add_child(spacer_top)

	var resume := UIKit.make_button("RETOMAR", UIKit.COL_GREEN, 20, 0, 50)
	resume.pressed.connect(func() -> void: resume_requested.emit())
	box.add_child(resume)

	var settings := UIKit.make_button("CONFIGURAÇÕES", UIKit.COL_SECONDARY, 20, 0, 50)
	settings.pressed.connect(func() -> void: settings_requested.emit())
	box.add_child(settings)

	var menu := UIKit.make_button("VOLTAR AO MENU", Color("#b84a55"), 20, 0, 50)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	box.add_child(menu)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)

	var hint := UIKit.make_label("O progresso é salvo automaticamente ao voltar ao menu.\nEsc / Start: retomar  ·  Configurações também pausa a luta.", 12, Color(0.62, 0.69, 0.84, 0.8))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


## Abre o menu de pausa. p_info é um texto opcional com a fase atual.
func open(p_info: String = "") -> void:
	_info_label.text = p_info if p_info != "" else "A luta está congelada. Escolha uma opção."
	visible = true
	_input_lock_until = Time.get_ticks_msec() + 180
	_root.modulate.a = 0.0
	_panel.pivot_offset = Vector2(260, 218)
	_panel.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_root, "modulate:a", 1.0, 0.14)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Enquanto a tela de configurações estiver aberta por cima, não reage.
	if get_tree().get_first_node_in_group("modal_overlay") != null:
		return
	if Time.get_ticks_msec() < _input_lock_until:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()
