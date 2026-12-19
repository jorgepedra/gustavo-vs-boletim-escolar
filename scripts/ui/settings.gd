extends CanvasLayer
## Tela de configurações (aberta pelo menu principal ou pela pausa).
##
## Abas:
##  - Controles: remapeamento de teclado e gamepad via InputMap/InputEvent.
##  - Áudio: volumes de Master, Música e Efeitos (barramentos da AudioServer).
##  - Skins: seleção de skins marcada como "Em desenvolvimento".
##
## Tudo é salvo automaticamente em user://settings.cfg (ConfigFile) via SaveManager.

signal closed

const TAB_NAMES := ["CONTROLES", "ÁUDIO", "SKINS"]
const TAB_ACCENTS := [UIKit.COL_CYAN, UIKit.COL_ACCENT, UIKit.COL_SECONDARY]

var _selected_tab: int = 0
var _tab_buttons: Array[Button] = []
var _tab_content: VBoxContainer = null
var _capture_overlay: Control = null
var _capture_title: Label = null
var _capture_desc: Label = null
var _capture_button: Button = null
var _capturing_action: String = ""
var _capturing_device: String = ""
var _status_message: String = ""


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("modal_overlay")
	_build()
	_select_tab(0)


func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.02, 0.055, 0.90)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 54)
	margin.add_theme_constant_override("margin_right", 54)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	root.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)

	# Cabeçalho.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	outer.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	header.add_child(title_box)
	title_box.add_child(UIKit.make_title("CONFIGURAÇÕES", 34, UIKit.COL_TEXT, 8))
	title_box.add_child(UIKit.make_label("Controles, áudio e skins  ·  alterações salvas automaticamente em user://settings.cfg", 13, UIKit.COL_MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back_button := UIKit.make_button("← VOLTAR", Color("#5b6b92"), 17, 150, 44)
	back_button.pressed.connect(_close)
	header.add_child(back_button)

	# Abas.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	outer.add_child(tabs)
	_tab_buttons.clear()
	for i in range(TAB_NAMES.size()):
		var tab_button := UIKit.make_button(TAB_NAMES[i], TAB_ACCENTS[i], 18, 190, 44)
		tab_button.pressed.connect(_select_tab.bind(i))
		tabs.add_child(tab_button)
		_tab_buttons.append(tab_button)

	# Conteúdo.
	var content_panel := UIKit.make_panel(Color(0.045, 0.065, 0.125, 0.96), UIKit.COL_BORDER, 16, 2, 22)
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content_panel)
	_tab_content = VBoxContainer.new()
	_tab_content.add_theme_constant_override("separation", 10)
	_tab_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_child(_tab_content)

	_build_capture_overlay(root)


func _refresh_tab_buttons() -> void:
	for i in range(_tab_buttons.size()):
		var selected := i == _selected_tab
		var prefix := "●  " if selected else "     "
		_tab_buttons[i].text = prefix + TAB_NAMES[i]
		_tab_buttons[i].add_theme_color_override("font_color", Color.WHITE if selected else Color(0.72, 0.78, 0.92))
		_tab_buttons[i].add_theme_color_override("font_hover_color", Color.WHITE)
		_tab_buttons[i].add_theme_color_override("font_focus_color", Color.WHITE)


func _select_tab(index: int) -> void:
	_selected_tab = clampi(index, 0, TAB_NAMES.size() - 1)
	_refresh_tab_buttons()
	UIKit.clear_children(_tab_content)
	match _selected_tab:
		0:
			_build_controls_tab()
		1:
			_build_audio_tab()
		2:
			_build_skins_tab()
	AudioManager.play_sfx("ui")


# ---------------------------------------------------------------------------
# Aba Controles
# ---------------------------------------------------------------------------

func _build_controls_tab() -> void:
	var intro := UIKit.make_label("Clique em uma entrada para remapear. Pressione uma tecla (coluna Teclado) ou um botão do gamepad (coluna Gamepad). Esc cancela a captura. Se a entrada já estiver em outra ação, as duas trocam de lugar.", 13, UIKit.COL_MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tab_content.add_child(intro)

	# Cabeçalho das colunas.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_tab_content.add_child(head)
	var h1 := UIKit.make_label("AÇÃO", 12, UIKit.COL_GOLD)
	h1.custom_minimum_size = Vector2(270, 0)
	head.add_child(h1)
	var h2 := UIKit.make_label("TECLADO", 12, UIKit.COL_CYAN)
	h2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h2)
	var h3 := UIKit.make_label("GAMEPAD", 12, UIKit.COL_SECONDARY.lightened(0.25))
	h3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h3)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)

	for action in InputManager.ACTION_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		rows.add_child(row)
		var info: Dictionary = InputManager.ACTION_INFO.get(action, {"label": action})
		var action_label := UIKit.make_label(str(info["label"]), 15, UIKit.COL_TEXT)
		action_label.custom_minimum_size = Vector2(270, 32)
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(action_label)

		var key_text := InputManager.describe_current(action, "key")
		var joy_text := InputManager.describe_current(action, "joy")
		var key_btn := UIKit.make_button(key_text, UIKit.COL_CYAN, 15, 0, 32)
		key_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_btn.tooltip_text = "Remapear a entrada de teclado de %s." % str(info["label"])
		key_btn.pressed.connect(_begin_capture.bind(action, "key"))
		row.add_child(key_btn)

		var joy_btn := UIKit.make_button(joy_text, UIKit.COL_SECONDARY, 15, 0, 32)
		joy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		joy_btn.tooltip_text = "Remapear a entrada de gamepad de %s. Pressione um botão (D-Pad, A, B, X, Y, LB, RB...)." % str(info["label"])
		joy_btn.pressed.connect(_begin_capture.bind(action, "joy"))
		row.add_child(joy_btn)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_tab_content.add_child(footer)
	var hint := UIKit.make_label("O analógico esquerdo continua funcionando nas entradas padrão de movimento. No gamepad, só botões são capturados no remapeamento (D-Pad, A, B, X, Y, LB, RB, Start...).", 12, UIKit.COL_MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	var reset := UIKit.make_button("RESTAURAR PADRÕES", Color("#b84a55"), 15, 220, 42)
	reset.pressed.connect(_on_reset_controls)
	footer.add_child(reset)

	if _status_message != "":
		_tab_content.add_child(UIKit.make_label(_status_message, 13, UIKit.COL_GREEN))


func _begin_capture(action: String, device: String) -> void:
	_capturing_action = action
	_capturing_device = device
	var info: Dictionary = InputManager.ACTION_INFO.get(action, {"label": action})
	_capture_title.text = "REMAPEAR  ·  %s" % str(info["label"]).to_upper()
	if device == "key":
		_capture_desc.text = "Pressione uma tecla para %s.\nEsc cancela." % str(info["label"])
	else:
		_capture_desc.text = "Pressione um botão do gamepad para %s.\n(D-Pad, A, B, X, Y, LB, RB, Start...)\nEsc cancela." % str(info["label"])
	_capture_overlay.visible = true
	_capture_button.grab_focus()
	AudioManager.play_sfx("ui")


func _end_capture() -> void:
	_capturing_action = ""
	_capturing_device = ""
	if _capture_overlay != null:
		_capture_overlay.visible = false


func _finish_capture(event: InputEvent) -> void:
	var action := _capturing_action
	var device := _capturing_device
	var label := str(InputManager.ACTION_INFO.get(action, {"label": action})["label"])
	var ok := InputManager.rebind(action, device, event)
	if ok:
		SaveManager.save_controls_from_input()
		var new_text := InputManager.describe_current(action, device)
		_status_message = "%s (%s): agora usa %s." % [label, InputManager.device_label(device), new_text]
		AudioManager.play_sfx("ui")
	else:
		_status_message = "Entrada inválida para %s." % label
		AudioManager.play_sfx("deny")
	_end_capture()
	_selected_tab = 0
	_refresh_tab_buttons()
	UIKit.clear_children(_tab_content)
	_build_controls_tab()


func _on_reset_controls() -> void:
	SaveManager.reset_controls()
	_status_message = "Controles restaurados para o padrão de teclado e gamepad."
	AudioManager.play_sfx("ui")
	_selected_tab = 0
	_refresh_tab_buttons()
	UIKit.clear_children(_tab_content)
	_build_controls_tab()


func _input(event: InputEvent) -> void:
	if _capturing_action == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		get_viewport().set_input_as_handled()
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_status_message = "Remapeamento cancelado."
			_end_capture()
			return
		_finish_capture(key)
		return
	if event is InputEventJoypadButton and event.pressed:
		var button := event as InputEventJoypadButton
		get_viewport().set_input_as_handled()
		_finish_capture(button)


# ---------------------------------------------------------------------------
# Aba Áudio
# ---------------------------------------------------------------------------

func _build_audio_tab() -> void:
	_tab_content.add_child(UIKit.make_label("VOLUMES", 18, UIKit.COL_GOLD, 0, true))
	var intro := UIKit.make_label("Os volumes usam os barramentos Master, Music e SFX da AudioServer e valem na hora. As alterações são salvas em user://settings.cfg.", 13, UIKit.COL_MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tab_content.add_child(intro)

	var entries := [
		{"kind": "master", "title": "Volume geral (Master)", "desc": "Controla todo o som do jogo.", "value": SaveManager.master_volume, "color": UIKit.COL_ACCENT},
		{"kind": "music", "title": "Música (Music)", "desc": "Músicas do menu, das batalhas e do chefe final.", "value": SaveManager.music_volume, "color": UIKit.COL_SECONDARY.lightened(0.2)},
		{"kind": "sfx", "title": "Efeitos sonoros (SFX)", "desc": "Golpes, defesa, cutscenes, compras e interface.", "value": SaveManager.sfx_volume, "color": UIKit.COL_CYAN},
	]
	for entry in entries:
		var panel := UIKit.make_panel(Color(0.06, 0.085, 0.16, 0.92), UIKit.COL_BORDER, 12, 1, 14)
		_tab_content.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		panel.add_child(row)
		var text_box := VBoxContainer.new()
		text_box.custom_minimum_size = Vector2(330, 0)
		text_box.add_theme_constant_override("separation", 2)
		row.add_child(text_box)
		text_box.add_child(UIKit.make_label(str(entry["title"]), 17, UIKit.COL_TEXT))
		text_box.add_child(UIKit.make_label(str(entry["desc"]), 12, UIKit.COL_MUTED))

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = float(entry["value"])
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(0, 28)
		slider.focus_mode = Control.FOCUS_ALL
		row.add_child(slider)

		var value_label := UIKit.make_label("%d%%" % int(round(float(entry["value"]) * 100.0)), 20, entry["color"])
		value_label.custom_minimum_size = Vector2(72, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)

		var kind := str(entry["kind"])
		slider.value_changed.connect(func(value: float) -> void:
			value_label.text = "%d%%" % int(round(value * 100.0))
			SaveManager.set_audio_volume(kind, value)
			AudioManager.apply_volumes(SaveManager.master_volume, SaveManager.music_volume, SaveManager.sfx_volume)
		)
		slider.drag_ended.connect(func(_changed: bool) -> void:
			if kind == "sfx" or kind == "master":
				AudioManager.play_sfx("hit")
		)

	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", 12)
	_tab_content.add_child(test_row)
	var test_label := UIKit.make_label("Testar o volume dos efeitos:", 13, UIKit.COL_MUTED)
	test_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	test_row.add_child(test_label)
	var test_button := UIKit.make_button("TOCAR EFEITO DE TESTE", UIKit.COL_CYAN, 15, 240, 40)
	test_button.pressed.connect(func() -> void: AudioManager.play_sfx("hit"))
	test_row.add_child(test_button)

	var note := UIKit.make_label("Volume em 0% silencia o barramento. O jogo não usa arquivos externos: as músicas e os efeitos são gerados e ficam em assets/audio/.", 12, Color(0.62, 0.69, 0.84, 0.8))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tab_content.add_child(note)


# ---------------------------------------------------------------------------
# Aba Skins
# ---------------------------------------------------------------------------

func _build_skins_tab() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_content.add_child(row)

	# Pré-visualização da skin padrão.
	var preview_panel := UIKit.make_panel(Color(0.07, 0.10, 0.19, 0.95), UIKit.COL_ACCENT.darkened(0.1), 16, 2, 14)
	preview_panel.custom_minimum_size = Vector2(290, 0)
	row.add_child(preview_panel)
	var preview_box := VBoxContainer.new()
	preview_box.add_theme_constant_override("separation", 6)
	preview_panel.add_child(preview_box)
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/sprites/gustavo.svg") as Texture2D
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(250, 300)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_box.add_child(portrait)
	var caption := UIKit.make_label("SKIN PADRÃO  ·  GUSTAVO VOLCOM", 13, UIKit.COL_GOLD)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_box.add_child(caption)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	right.add_child(UIKit.make_label("SELEÇÃO DE SKINS", 20, UIKit.COL_GOLD, 0, true))

	var dev_panel := UIKit.make_panel(Color(0.98, 0.74, 0.24, 0.10), UIKit.COL_GOLD, 14, 2, 14)
	right.add_child(dev_panel)
	var dev_box := VBoxContainer.new()
	dev_box.add_theme_constant_override("separation", 2)
	dev_panel.add_child(dev_box)
	dev_box.add_child(UIKit.make_label("EM DESENVOLVIMENTO", 17, UIKit.COL_GOLD, 0, true))
	var dev_text := UIKit.make_label("A seleção de skins ainda está em desenvolvimento. Por enquanto, só existe a skin padrão do Gustavo.", 14, UIKit.COL_TEXT)
	dev_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dev_box.add_child(dev_text)

	var selected_panel := UIKit.make_panel(Color(0.07, 0.12, 0.16, 0.95), UIKit.COL_GREEN.darkened(0.1), 14, 2, 14)
	right.add_child(selected_panel)
	var sel_box := VBoxContainer.new()
	sel_box.add_theme_constant_override("separation", 4)
	selected_panel.add_child(sel_box)
	var sel_top := HBoxContainer.new()
	sel_box.add_child(sel_top)
	var sel_title := UIKit.make_label("SKIN PADRÃO — GUSTAVO VOLCOM", 17, UIKit.COL_TEXT)
	sel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel_top.add_child(sel_title)
	var sel_badge := UIKit.make_panel(Color(0.26, 0.82, 0.48, 0.14), UIKit.COL_GREEN, 8, 1, 4)
	sel_badge.add_child(UIKit.make_label("SELECIONADA", 11, UIKit.COL_GREEN))
	sel_top.add_child(sel_badge)
	var sel_desc := UIKit.make_label("Jovem de cabelo preto curto e cavanhaque curto, moletom azul-marinho com capuz e a marca VOLCOM, faixa listrada cinza e branca, bolso canguru, calça jeans clara e tênis preto.", 14, UIKit.COL_MUTED)
	sel_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sel_box.add_child(sel_desc)
	var sel_btn := UIKit.make_button("SKIN PADRÃO (SELECIONADA)", Color("#40506e"), 15, 300, 42)
	sel_btn.disabled = true
	sel_box.add_child(sel_btn)

	var locked_panel := UIKit.make_panel(Color(0.045, 0.06, 0.11, 0.9), Color("#2a3654"), 14, 2, 14)
	right.add_child(locked_panel)
	var locked_box := VBoxContainer.new()
	locked_box.add_theme_constant_override("separation", 4)
	locked_panel.add_child(locked_box)
	locked_box.add_child(UIKit.make_label("NOVAS SKINS", 15, Color(0.62, 0.69, 0.84, 0.85)))
	locked_box.add_child(UIKit.make_label("EM DESENVOLVIMENTO — espaço reservado para futuras skins.", 14, UIKit.COL_MUTED))

	var note := UIKit.make_label("A skin selecionada fica registrada em user://settings.cfg (seção [skins]).", 12, Color(0.62, 0.69, 0.84, 0.7))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(note)


# ---------------------------------------------------------------------------
# Overlay de captura e fechamento
# ---------------------------------------------------------------------------

func _build_capture_overlay(root: Control) -> void:
	_capture_overlay = Control.new()
	_capture_overlay.name = "CaptureOverlay"
	_capture_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capture_overlay.visible = false
	_capture_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_capture_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.04, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capture_overlay.add_child(dim)
	var panel := UIKit.make_panel(Color(0.06, 0.09, 0.17, 0.99), UIKit.COL_GOLD, 18, 2, 26)
	panel.position = Vector2(330, 220)
	panel.size = Vector2(620, 270)
	_capture_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_capture_title = UIKit.make_title("REMAPEAR", 24, UIKit.COL_GOLD, 6)
	_capture_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_capture_title)
	_capture_desc = UIKit.make_label("Pressione uma entrada.", 16, UIKit.COL_TEXT)
	_capture_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_capture_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_capture_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_capture_desc)
	_capture_button = UIKit.make_button("CANCELAR CAPTURA", Color("#5b6b92"), 16, 220, 42)
	_capture_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_capture_button.pressed.connect(func() -> void:
		_status_message = "Remapeamento cancelado."
		_end_capture()
	)
	box.add_child(_capture_button)


func _close() -> void:
	_end_capture()
	AudioManager.play_sfx("ui")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _capturing_action != "":
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
