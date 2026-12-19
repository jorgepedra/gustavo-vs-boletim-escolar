extends Control
## Seleção de saves: 3 espaços.
## Modos: "new" (novo jogo/sobrescrever), "continue" (continuar) e "shop" (abrir loja).
## Excluir e sobrescrever pedem confirmação.

signal slot_chosen(slot: int, mode: String)
signal back_requested

var mode: String = "continue"

var _cards: HBoxContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _hint_label: Label = null
var _confirm: ConfirmationDialog = null
var _pending_confirm: Callable = Callable()
var _hint_override: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_confirm = UIKit.make_confirm_dialog("Confirmar", "Tem certeza?")
	_confirm.confirmed.connect(_on_confirmed)
	_confirm.canceled.connect(_on_canceled)
	add_child(_confirm)
	UIKit.style_button(_confirm.get_ok_button(), UIKit.COL_ACCENT, 17)
	UIKit.style_button(_confirm.get_cancel_button(), Color("#5b6b92"), 17)
	_refresh()
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)


func _mode_title() -> String:
	match mode:
		"new":
			return "NOVO JOGO"
		"shop":
			return "LOJA DE UPGRADES"
		_:
			return "CONTINUAR CAMPANHA"


func _mode_subtitle() -> String:
	match mode:
		"new":
			return "Escolha um espaço para começar. O progresso é salvo automaticamente neste slot."
		"shop":
			return "Escolha um save para visitar a loja e equipar upgrades."
		_:
			return "Escolha um save para retomar a luta contra o Boletim Escolar."


func _build() -> void:
	UIKit.add_backdrop(self, "res://assets/ui/menu_bg.png", Color(0.015, 0.025, 0.075, 0.84))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root.add_child(header)
	var back := UIKit.make_button("← VOLTAR", Color("#5b6b92"), 17, 150, 44)
	back.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(back)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	header.add_child(title_box)
	_title_label = UIKit.make_title(_mode_title(), 34, UIKit.COL_TEXT, 8)
	title_box.add_child(_title_label)
	_subtitle_label = UIKit.make_label(_mode_subtitle(), 14, UIKit.COL_MUTED)
	title_box.add_child(_subtitle_label)

	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 4)
	root.add_child(top_spacer)

	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 16)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_cards)

	_hint_label = UIKit.make_label("", 13, UIKit.COL_GOLD)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint_label)


func _refresh() -> void:
	UIKit.clear_children(_cards)
	if _title_label != null:
		_title_label.text = _mode_title()
		_subtitle_label.text = _mode_subtitle()
	for slot in range(SaveManager.SLOT_COUNT):
		var summary := SaveManager.get_slot_summary(slot)
		_cards.add_child(_make_card(slot, summary))
	if _hint_override != "":
		_hint_label.text = _hint_override
		_hint_override = ""
	elif mode == "shop" and not SaveManager.any_save_exists():
		_hint_label.text = "Nenhum save encontrado. Crie um Novo Jogo antes de visitar a loja."
	elif mode == "continue" and not SaveManager.any_save_exists():
		_hint_label.text = "Nenhum save encontrado. Volte e escolha NOVO JOGO."
	else:
		_hint_label.text = "Os saves ficam em user://saves/ (slot_0.json, slot_1.json, slot_2.json)."


func _make_card(slot: int, summary: Dictionary) -> PanelContainer:
	var exists: bool = bool(summary["exists"])
	var active: bool = GameState.current_slot == slot
	var border := UIKit.COL_ACCENT if active else (UIKit.COL_BORDER if exists else Color("#26324f"))
	var bg := Color(0.055, 0.08, 0.15, 0.95) if exists else Color(0.04, 0.055, 0.10, 0.88)
	var card := UIKit.make_panel(bg, border, 16, 2, 18)
	card.custom_minimum_size = Vector2(382, 500)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	card.add_child(v)

	# Cabeçalho do cartão.
	var top := HBoxContainer.new()
	v.add_child(top)
	var slot_chip := UIKit.make_panel(Color("#1b2949"), UIKit.COL_BORDER, 8, 1, 5)
	slot_chip.add_child(UIKit.make_label("ESPAÇO %d" % (slot + 1), 13, UIKit.COL_TEXT, 0, true))
	top.add_child(slot_chip)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	if active:
		var active_chip := UIKit.make_panel(Color(1.0, 0.54, 0.24, 0.15), UIKit.COL_ACCENT, 8, 1, 5)
		active_chip.add_child(UIKit.make_label("SESSÃO ATUAL", 11, UIKit.COL_ACCENT))
		top.add_child(active_chip)
	elif bool(summary["completed"]):
		var done_chip := UIKit.make_panel(Color(0.26, 0.82, 0.48, 0.12), UIKit.COL_GREEN, 8, 1, 5)
		done_chip.add_child(UIKit.make_label("CONCLUÍDO", 11, UIKit.COL_GREEN))
		top.add_child(done_chip)
	elif not exists:
		var empty_chip := UIKit.make_panel(Color("#111a30"), Color("#2a3858"), 8, 1, 5)
		empty_chip.add_child(UIKit.make_label("VAZIO", 11, UIKit.COL_MUTED))
		top.add_child(empty_chip)

	# Título do save.
	if exists:
		var boss_name := str(summary["boss_name"]).to_upper()
		var boss_title := UIKit.make_label(boss_name, 23 if boss_name.length() <= 16 else 19, UIKit.COL_TEXT, 0, false)
		boss_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boss_title.custom_minimum_size = Vector2(0, 58)
		v.add_child(boss_title)
		var boss_index: int = int(summary["boss_index"])
		var stage_text := ""
		if boss_index >= 10:
			stage_text = "CHEFÃO FINAL  ·  BOLETIM ESCOLAR"
		else:
			stage_text = "MATÉRIA %d DE 10  ·  PRÓXIMO DESAFIO" % (boss_index + 1)
		if bool(summary["completed"]):
			stage_text = "CAMPANHA CONCLUÍDA  ·  REVANCHE LIBERADA"
		v.add_child(UIKit.make_label(stage_text, 12, UIKit.COL_GOLD))
		var divider := ColorRect.new()
		divider.color = Color(1, 1, 1, 0.08)
		divider.custom_minimum_size = Vector2(0, 2)
		v.add_child(divider)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 6)
		v.add_child(grid)
		grid.add_child(_stat("NÍVEL", "Nv %d" % int(summary["level"]), UIKit.COL_CYAN))
		grid.add_child(_stat("MOEDAS", str(int(summary["coins"])), UIKit.COL_GOLD))
		grid.add_child(_stat("UPGRADES EQUIPADOS", "%d / 5" % int(summary["upgrades"]), UIKit.COL_GREEN))
		grid.add_child(_stat("VITÓRIAS", str(int(summary["victories"])), UIKit.COL_TEXT))

		var info := UIKit.make_label("Salvo em: %s\nTempo de campanha: %s" % [str(summary["saved_at"]), UIKit.format_play_time(float(summary["play_time"]))], 12, UIKit.COL_MUTED)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(info)
	else:
		v.add_child(UIKit.make_label("ESPAÇO VAZIO", 25, Color(0.62, 0.69, 0.84, 0.75)))
		var desc := UIKit.make_label("Nenhum save neste espaço.\n\nComece uma nova campanha como Gustavo e derrote as 10 matérias antes de encarar o Boletim Escolar.", 14, UIKit.COL_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(desc)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)

	# Botão principal.
	var primary_text := ""
	var primary_accent := UIKit.COL_ACCENT
	var primary_enabled := true
	match mode:
		"new":
			primary_text = "SOBRESCREVER E JOGAR" if exists else "CRIAR NOVO JOGO"
			primary_accent = UIKit.COL_ACCENT
		"shop":
			primary_text = "ABRIR LOJA"
			primary_accent = UIKit.COL_GOLD
			primary_enabled = exists
		_:
			primary_text = "CONTINUAR"
			primary_accent = UIKit.COL_CYAN
			primary_enabled = exists
	var primary := UIKit.make_button(primary_text, primary_accent, 18, 0, 46)
	primary.disabled = not primary_enabled
	primary.pressed.connect(_on_primary_pressed.bind(slot, exists))
	v.add_child(primary)

	if exists and mode != "continue":
		var del := UIKit.make_button("EXCLUIR SAVE", Color("#b84a55"), 15, 0, 38)
		del.pressed.connect(_on_delete_pressed.bind(slot))
		v.add_child(del)
	return card


func _stat(title: String, value: String, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(UIKit.make_label(title, 10, Color(0.62, 0.69, 0.84, 0.85)))
	box.add_child(UIKit.make_label(value, 19, color))
	return box


func _on_primary_pressed(slot: int, exists: bool) -> void:
	if mode == "new":
		if exists:
			_ask("Sobrescrever o espaço %d?" % (slot + 1),
				"O save atual do espaço %d será apagado e uma nova campanha começará do zero.\nEssa ação não pode ser desfeita." % (slot + 1),
				"SOBRESCREVER", func() -> void: slot_chosen.emit(slot, "new"))
		else:
			slot_chosen.emit(slot, "new")
	elif exists:
		slot_chosen.emit(slot, mode)


func _on_delete_pressed(slot: int) -> void:
	_ask("Excluir o save do espaço %d?" % (slot + 1),
		"Todo o progresso deste espaço será apagado permanentemente.\nEssa ação não pode ser desfeita.",
		"EXCLUIR", func() -> void: _delete_slot(slot))


func _ask(title: String, text: String, ok_text: String, action: Callable) -> void:
	_pending_confirm = action
	_confirm.title = title
	_confirm.dialog_text = text
	_confirm.ok_button_text = ok_text
	_confirm.cancel_button_text = "CANCELAR"
	AudioManager.play_sfx("ui")
	_confirm.popup_centered(Vector2i(560, 240))
	_confirm.get_ok_button().grab_focus()


func _on_confirmed() -> void:
	var action := _pending_confirm
	_pending_confirm = Callable()
	if action.is_valid():
		action.call()


func _on_canceled() -> void:
	_pending_confirm = Callable()


func _delete_slot(slot: int) -> void:
	if SaveManager.delete_slot(slot):
		AudioManager.play_sfx("coin")
		_hint_override = "Save do espaço %d excluído." % (slot + 1)
	else:
		_hint_override = "Não foi possível excluir o save do espaço %d." % (slot + 1)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _confirm != null and _confirm.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()
