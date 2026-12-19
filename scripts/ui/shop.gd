extends Control
## Loja: compra e equipa os 5 upgrades.
## - Compra: desconta moedas, equipa automaticamente e salva o jogo.
## - Equipar/Desequipar: alterna entre o upgrade e o golpe base do slot.
## - Tudo é salvo automaticamente em user://saves/slot_N.json.

signal back_requested

var _coins_label: Label = null
var _summary_label: Label = null
var _cards: HBoxContainer = null
var _message_label: Label = null
var _message: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)


func _build() -> void:
	UIKit.add_backdrop(self, "res://assets/ui/menu_bg.png", Color(0.015, 0.025, 0.07, 0.88))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	# Cabeçalho.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	header.add_child(title_box)
	title_box.add_child(UIKit.make_title("LOJA DO VESTIBULANDO", 32, UIKit.COL_TEXT, 8))
	title_box.add_child(UIKit.make_label("Cada upgrade substitui um ataque base e ativa uma cutscene curta ao ser usado.", 13, UIKit.COL_MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var coins_panel := UIKit.make_panel(Color(0.12, 0.09, 0.03, 0.95), UIKit.COL_GOLD.darkened(0.1), 12, 2, 10)
	header.add_child(coins_panel)
	var coins_box := HBoxContainer.new()
	coins_box.add_theme_constant_override("separation", 10)
	coins_panel.add_child(coins_box)
	var coin_tag := UIKit.make_label("MOEDAS", 12, UIKit.COL_MUTED)
	coin_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_box.add_child(coin_tag)
	_coins_label = UIKit.make_label("0", 25, UIKit.COL_GOLD)
	coins_box.add_child(_coins_label)

	var back := UIKit.make_button("← VOLTAR", Color("#5b6b92"), 16, 138, 44)
	back.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(back)

	# Linha de resumo.
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 12)
	root.add_child(info_row)
	var tip := UIKit.make_label("Dica: vença cada matéria para ganhar moedas. Você pode desequipar um upgrade para voltar ao golpe base.", 13, UIKit.COL_GOLD)
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(tip)
	_summary_label = UIKit.make_label("", 12, UIKit.COL_CYAN)
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_row.add_child(_summary_label)

	# Cartões.
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 11)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_cards)

	# Rodapé.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)
	_message_label = UIKit.make_label("Escolha um upgrade para comprar ou equipar. As alterações são salvas automaticamente.", 13, UIKit.COL_MUTED)
	_message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_message_label)
	footer.add_child(UIKit.make_label("SALVAMENTO AUTOMÁTICO ATIVO", 11, Color(0.55, 0.82, 0.66, 0.9)))


func _refresh() -> void:
	_coins_label.text = str(GameState.coins)
	var equipped_names: Array[String] = []
	for slot in GameData.SLOT_ORDER:
		var up: UpgradeData = GameState.upgrades.get_equipped_data(slot)
		if up != null:
			equipped_names.append(up.display_name)
	if equipped_names.is_empty():
		_summary_label.text = "EQUIPADOS: NENHUM  ·  GOLPES BASE ATIVOS"
	else:
		_summary_label.text = "EQUIPADOS (%d/5): %s" % [equipped_names.size(), ", ".join(equipped_names)]

	UIKit.clear_children(_cards)
	for id in GameData.UPGRADE_IDS:
		var data: UpgradeData = GameData.upgrade(id)
		if data != null:
			_cards.add_child(_make_card(data))

	if GameState.current_slot < 0:
		_message_label.text = "Nenhum save ativo. Volte ao menu e escolha um save."
		_message_label.add_theme_color_override("font_color", UIKit.COL_RED)
	elif _message != "":
		_message_label.text = _message
		_message_label.add_theme_color_override("font_color", UIKit.COL_GREEN)
	else:
		_message_label.text = "Escolha um upgrade para comprar ou equipar. As alterações são salvas automaticamente."
		_message_label.add_theme_color_override("font_color", UIKit.COL_MUTED)


func _make_card(data: UpgradeData) -> PanelContainer:
	var bought: bool = GameState.upgrades.is_bought(data.id)
	var equipped: bool = GameState.upgrades.is_equipped(data.id)
	var can_afford: bool = GameState.coins >= data.price
	var accent := data.color
	var border := UIKit.COL_BORDER
	if equipped:
		border = accent
	elif bought:
		border = Color("#3c5f7a")
	var bg := Color(0.055, 0.08, 0.155, 0.96)
	if equipped:
		bg = Color(bg.r + accent.r * 0.04, bg.g + accent.g * 0.04, bg.b + accent.b * 0.04, 0.97)
	var card := UIKit.make_panel(bg, border, 14, 2, 12)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	# Ícone + nome.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	v.add_child(top)
	var icon_panel := PanelContainer.new()
	icon_panel.custom_minimum_size = Vector2(54, 48)
	var icon_style := UIKit.style_panel(accent.darkened(0.62), accent.darkened(0.1), 10, 2, 4)
	icon_panel.add_theme_stylebox_override("panel", icon_style)
	top.add_child(icon_panel)
	var icon_label := UIKit.make_label(data.icon_text, 20, Color.WHITE)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_panel.add_child(icon_label)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_box)
	var name_label := UIKit.make_label(data.display_name.to_upper(), 19 if data.display_name.length() <= 11 else 17, accent.lightened(0.25))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(name_label)
	var slot_label := UIKit.make_label("SUBSTITUI: %s" % data.base_attack_name.to_upper(), 10, UIKit.COL_GOLD)
	slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(slot_label)

	var input_label := UIKit.make_label("ENTRADA: %s" % data.base_input_hint.to_upper(), 11, UIKit.COL_MUTED)
	v.add_child(input_label)

	var divider := ColorRect.new()
	divider.color = Color(1, 1, 1, 0.08)
	divider.custom_minimum_size = Vector2(0, 2)
	v.add_child(divider)

	var desc := UIKit.make_label(data.description, 13, Color(0.88, 0.91, 0.98, 0.95))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)

	# Linha de recarga.
	var effect_text := _effect_summary(data.id)
	var effect_label := UIKit.make_label(effect_text, 11, accent.lightened(0.2))
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(effect_label)
	var cd_text := "SEM RECARGA" if data.cooldown <= 0.0 else ("RECARGA: 1 MIN" if data.cooldown >= 60.0 else "RECARGA: %d s" % int(round(data.cooldown)))
	var cd_label := UIKit.make_label(cd_text, 12, UIKit.COL_GOLD, 0, true)
	v.add_child(cd_label)

	# Estado.
	var state_row := HBoxContainer.new()
	v.add_child(state_row)
	if equipped:
		var chip := UIKit.make_panel(Color(0.26, 0.82, 0.48, 0.14), UIKit.COL_GREEN, 7, 1, 4)
		chip.add_child(UIKit.make_label("EQUIPADO", 11, UIKit.COL_GREEN))
		state_row.add_child(chip)
	elif bought:
		var chip2 := UIKit.make_panel(Color(0.30, 0.78, 0.94, 0.12), UIKit.COL_CYAN, 7, 1, 4)
		chip2.add_child(UIKit.make_label("COMPRADO", 11, UIKit.COL_CYAN))
		state_row.add_child(chip2)
	else:
		var chip3 := UIKit.make_panel(Color(1.0, 0.82, 0.4, 0.10), UIKit.COL_GOLD.darkened(0.15), 7, 1, 4)
		chip3.add_child(UIKit.make_label("PREÇO: %d MOEDAS" % data.price, 11, UIKit.COL_GOLD))
		state_row.add_child(chip3)

	# Botão de ação.
	if not bought:
		var buy := UIKit.make_button("COMPRAR  ·  %d" % data.price, UIKit.COL_GOLD, 17, 0, 46)
		buy.disabled = not can_afford or GameState.current_slot < 0
		if not can_afford:
			buy.tooltip_text = "Faltam %d moedas. Vença mais matérias para conseguir moedas." % (data.price - GameState.coins)
		buy.pressed.connect(_on_buy.bind(data.id))
		v.add_child(buy)
	elif equipped:
		var unequip := UIKit.make_button("DESEQUIPAR", Color("#b84a55"), 16, 0, 46)
		unequip.pressed.connect(_on_toggle.bind(data.id))
		v.add_child(unequip)
	else:
		var equip := UIKit.make_button("EQUIPAR", accent, 17, 0, 46)
		equip.pressed.connect(_on_toggle.bind(data.id))
		v.add_child(equip)
	return card


func _effect_summary(id: String) -> String:
	match id:
		"hamburguer":
			return "EFEITO: INVULNERÁVEL POR 10 s"
		"suor_laser":
			return "EFEITO: 2 TIROS DE SUOR · 7 DE DANO CADA"
		"disparada":
			return "EFEITO: ROLAGEM QUE ATROPELA E DERRUBA · 15 DE DANO"
		"golpe_lagado":
			return "EFEITO: FILA DE COMANDOS POR 2 s · IGNORA RECARGAS"
		"pombo_medico":
			return "EFEITO: CURA 35 DE VIDA AOS POUCOS EM 10 s"
	return ""


func _on_buy(id: String) -> void:
	var data: UpgradeData = GameData.upgrade(id)
	if data == null:
		return
	if GameState.current_slot < 0:
		_message = "Nenhum save ativo."
		AudioManager.play_sfx("deny")
		_refresh()
		return
	if GameState.purchase_upgrade(id):
		SaveManager.save_game()
		AudioManager.play_sfx("buy")
		_message = "%s comprado e equipado no lugar de %s! -%d moedas." % [data.display_name, data.base_attack_name, data.price]
	else:
		AudioManager.play_sfx("deny")
		if GameState.upgrades.is_bought(id):
			_message = "Você já possui %s." % data.display_name
		else:
			_message = "Moedas insuficientes para comprar %s. Faltam %d moedas." % [data.display_name, maxi(0, data.price - GameState.coins)]
	_refresh()


func _on_toggle(id: String) -> void:
	var data: UpgradeData = GameData.upgrade(id)
	if data == null:
		return
	var was_equipped: bool = GameState.upgrades.is_equipped(id)
	if GameState.toggle_equip_upgrade(id):
		SaveManager.save_game()
		AudioManager.play_sfx("ui")
		if was_equipped:
			_message = "%s desequipado. O golpe base (%s) voltou a ser usado." % [data.display_name, data.base_attack_name]
		else:
			_message = "%s equipado no slot %s, substituindo %s." % [data.display_name, GameData.slot_label(data.slot), data.base_attack_name]
	else:
		_message = "Não foi possível alterar %s." % data.display_name
		AudioManager.play_sfx("deny")
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()
