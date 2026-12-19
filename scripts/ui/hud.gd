extends CanvasLayer
## HUD da luta.
## - Vida do Gustavo (1 barra) e do boss (2 barras).
## - 5 slots de golpe: mostra o ataque base ou o upgrade equipado, com recarga
##   (Timer do Gustavo), efeito ativo e fila do Golpe Lagado.
## - Dicas de controle (atualizadas se o jogador remapear).

var _player: Gustavo = null
var _boss: BossBase = null
var _data: BossData = null
var _stage_index: int = 0
var _total_stages: int = 10
var _is_final: bool = false

var _player_name_label: Label
var _player_level_label: Label
var _player_hp_label: Label
var _player_bar: ProgressBar
var _player_buff_label: Label

var _boss_name_label: Label
var _boss_bar_count_label: Label
var _boss_bar_label: Label
var _boss_bars: Array[ProgressBar] = []
var _boss_phase_label: Label
var _stage_label: Label
var _stage_sub_label: Label

var _slots: Dictionary = {}
var _queue_label: Label
var _hint_label: Label
var _hint_timer: float = 0.0
var _denied_timer: float = 0.0
var _denied_text: String = ""


func _ready() -> void:
	layer = 10
	_build()


func _build() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# ------------------------- Painel do jogador -------------------------
	var player_panel := UIKit.make_panel(Color(0.04, 0.065, 0.13, 0.92), UIKit.COL_ACCENT.darkened(0.15), 14, 2, 12)
	player_panel.position = Vector2(24, 16)
	player_panel.size = Vector2(448, 106)
	player_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(player_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	player_panel.add_child(pv)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	pv.add_child(prow)
	_player_name_label = UIKit.make_label("GUSTAVO", 22, UIKit.COL_TEXT, 0, true)
	prow.add_child(_player_name_label)
	_player_level_label = UIKit.make_label("NÍVEL 1", 13, UIKit.COL_CYAN)
	_player_level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(_player_level_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(spacer)
	_player_hp_label = UIKit.make_label("100 / 100", 15, UIKit.COL_TEXT)
	prow.add_child(_player_hp_label)
	_player_bar = UIKit.make_progress_bar(UIKit.COL_GREEN, Color("#081020"), 18.0)
	_player_bar.value = 100.0
	pv.add_child(_player_bar)
	_player_buff_label = UIKit.make_label("PRONTO PARA LUTAR", 12, UIKit.COL_MUTED)
	pv.add_child(_player_buff_label)

	# ------------------------- Painel central (etapa) -------------------------
	var stage_panel := UIKit.make_panel(Color(0.05, 0.075, 0.15, 0.92), UIKit.COL_BORDER, 12, 2, 8)
	stage_panel.position = Vector2(486, 16)
	stage_panel.size = Vector2(264, 70)
	stage_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage_panel)
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 0)
	stage_panel.add_child(sv)
	_stage_label = UIKit.make_label("MATÉRIA 1/10", 19, UIKit.COL_GOLD, 0, true)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(_stage_label)
	_stage_sub_label = UIKit.make_label("A BATALHA PELA APROVAÇÃO", 11, UIKit.COL_MUTED)
	_stage_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(_stage_sub_label)

	# ------------------------- Painel do boss -------------------------
	var boss_panel := UIKit.make_panel(Color(0.075, 0.04, 0.09, 0.92), UIKit.COL_RED.darkened(0.15), 14, 2, 12)
	boss_panel.position = Vector2(766, 16)
	boss_panel.size = Vector2(490, 132)
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	boss_panel.add_child(bv)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	bv.add_child(brow)
	_boss_name_label = UIKit.make_label("BOSS", 22, UIKit.COL_TEXT, 0, true)
	_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_label.clip_text = true
	brow.add_child(_boss_name_label)
	_boss_bar_label = UIKit.make_label("BARRA 1/2", 12, UIKit.COL_GOLD)
	_boss_bar_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brow.add_child(_boss_bar_label)
	# Duas barras de vida do boss.
	for i in range(2):
		var bar := UIKit.make_progress_bar(UIKit.COL_RED, Color("#120810"), 15.0)
		bar.value = 100.0
		bv.add_child(bar)
		_boss_bars.append(bar)
	var bfoot := HBoxContainer.new()
	bfoot.add_theme_constant_override("separation", 8)
	bv.add_child(bfoot)
	_boss_phase_label = UIKit.make_label("2 BARRAS DE VIDA", 11, UIKit.COL_MUTED)
	_boss_phase_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bfoot.add_child(_boss_phase_label)
	_boss_bar_count_label = UIKit.make_label("", 11, UIKit.COL_CYAN)
	bfoot.add_child(_boss_bar_count_label)

	# ------------------------- Slots de golpes -------------------------
	var skill_panel := UIKit.make_panel(Color(0.04, 0.06, 0.12, 0.92), UIKit.COL_BORDER, 14, 2, 10)
	skill_panel.position = Vector2(24, 594)
	skill_panel.size = Vector2(788, 108)
	skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(skill_panel)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 5)
	skill_panel.add_child(sh)
	for slot_id in GameData.SLOT_ORDER:
		var widget := SkillSlot.new()
		widget.name = "Slot_" + slot_id
		widget.setup(slot_id)
		sh.add_child(widget)
		_slots[slot_id] = widget

	# ------------------------- Dicas de controle -------------------------
	var hint_panel := UIKit.make_panel(Color(0.04, 0.06, 0.12, 0.92), UIKit.COL_BORDER, 14, 2, 10)
	hint_panel.position = Vector2(828, 616)
	hint_panel.size = Vector2(428, 86)
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_panel)
	_hint_label = UIKit.make_label("", 12, UIKit.COL_MUTED)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_panel.add_child(_hint_label)
	_update_hints()

	# ------------------------- Fila / mensagens -------------------------
	_queue_label = UIKit.make_label("", 16, UIKit.COL_GOLD, 6)
	_queue_label.position = Vector2(300, 552)
	_queue_label.size = Vector2(680, 32)
	_queue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_queue_label.visible = false
	root.add_child(_queue_label)


func bind(player: Gustavo, boss: BossBase, data: BossData, stage_index: int, total_subjects: int = 10) -> void:
	if _player != null and is_instance_valid(_player) and _player.action_denied.is_connected(_on_action_denied):
		_player.action_denied.disconnect(_on_action_denied)
	_player = player
	_boss = boss
	_data = data
	_stage_index = stage_index
	_total_stages = total_subjects
	_is_final = data != null and (data.is_final_boss or data.id == "boletim")
	if _player != null and not _player.action_denied.is_connected(_on_action_denied):
		_player.action_denied.connect(_on_action_denied)
	if _data != null:
		_boss_name_label.text = _data.display_name.to_upper()
		_stage_label.text = "CHEFÃO FINAL" if _is_final else "MATÉRIA %d/%d" % [mini(_stage_index + 1, _total_stages), _total_stages]
		_stage_sub_label.text = "BOLETIM ESCOLAR" if _is_final else "A BATALHA PELA APROVAÇÃO"
		_boss_bar_count_label.text = "NÍVEL %d" % _data.ai_level
		# As barras do boss usam a cor do tema.
		var c := _data.theme_color.lightened(0.1)
		var c2 := _data.theme_color.lightened(0.35)
		_set_bar_color(_boss_bars[0], c)
		_set_bar_color(_boss_bars[1], c2)
	_update_hints()


func _set_bar_color(bar: ProgressBar, color: Color) -> void:
	var fill := bar.get_theme_stylebox("fill")
	if fill is StyleBoxFlat:
		(fill as StyleBoxFlat).bg_color = color


func _update_hints() -> void:
	var k_left := InputManager.describe_current("move_left", "key")
	var k_right := InputManager.describe_current("move_right", "key")
	var k_jump := InputManager.describe_current("jump", "key")
	var k_crouch := InputManager.describe_current("crouch", "key")
	var k_light := InputManager.describe_current("attack_light", "key")
	var k_heavy := InputManager.describe_current("attack_heavy", "key")
	var k_block := InputManager.describe_current("block", "key")
	var k_pause := InputManager.describe_current("pause", "key")
	_hint_label.text = "%s / %s MOVER  ·  %s PULAR  ·  %s AGACHAR  ·  %s DEFESA\n%s NORMAL  ·  %s PESADO  ·  %s + %s ESPECIAL  ·  %s PAUSA\nGAMEPAD: analógico move · X/Y golpes · RB defende · START pausa" % [
		k_left, k_right, k_jump, k_crouch, k_block, k_light, k_heavy, k_light, k_heavy, k_pause,
	]


func _on_action_denied(upgrade_id: String) -> void:
	var up: UpgradeData = GameData.upgrade(upgrade_id)
	if up != null and _slots.has(up.slot):
		(_slots[up.slot] as SkillSlot).flash_denied()
	_denied_text = "RECARGA EM ANDAMENTO"
	_denied_timer = 0.9


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _boss == null or not is_instance_valid(_boss):
		return
	_update_player()
	_update_boss()
	_update_slots()
	_update_queue(delta)
	_hint_timer -= delta
	if _hint_timer <= 0.0:
		_hint_timer = 0.4
		_update_hints()


func _update_player() -> void:
	var ratio := clampf(_player.current_health / maxf(_player.max_health, 1.0), 0.0, 1.0)
	_player_bar.value = ratio * 100.0
	if ratio > 0.5:
		_set_bar_color(_player_bar, UIKit.COL_GREEN)
	elif ratio > 0.25:
		_set_bar_color(_player_bar, UIKit.COL_GOLD)
	else:
		_set_bar_color(_player_bar, UIKit.COL_RED)
	_player_hp_label.text = "%d / %d" % [int(ceilf(_player.current_health)), int(_player.max_health)]
	_player_level_label.text = "NÍVEL %d" % GameState.player_level
	# Buffs ativos.
	var buffs: Array[String] = []
	var hamburger_left := _player.get_upgrade_active("special") if GameState.upgrades.get_equipped_id("special") == "hamburguer" else 0.0
	if hamburger_left > 0.0:
		buffs.append("INVULNERÁVEL %.1fs" % hamburger_left)
	var pombo_left := _player.get_upgrade_active("crouch_light") if GameState.upgrades.get_equipped_id("crouch_light") == "pombo_medico" else 0.0
	if pombo_left > 0.0:
		buffs.append("POMBO MÉDICO %.1fs" % pombo_left)
	if _player.is_lag_casting():
		buffs.append("GOLPE LAGADO")
	if _player.knocked_out:
		_player_buff_label.text = "NOCAUTEADO"
		_player_buff_label.add_theme_color_override("font_color", UIKit.COL_RED)
	elif buffs.size() > 0:
		_player_buff_label.text = "  ·  ".join(buffs)
		_player_buff_label.add_theme_color_override("font_color", UIKit.COL_GREEN)
	else:
		var bonus := int(maxf(0.0, _player.max_health - 100.0))
		_player_buff_label.text = "BÔNUS DE VIDA PELO NÍVEL: +%d" % bonus if bonus > 0 else "PRONTO PARA LUTAR"
		_player_buff_label.add_theme_color_override("font_color", UIKit.COL_MUTED)


func _update_boss() -> void:
	var total_lives: int = maxi(1, _boss.total_lives)
	var remaining: int = clampi(_boss.remaining_lives, 0, total_lives)
	var active_index: int = total_lives - remaining  # índice da barra que está sendo gasta
	if _boss.knocked_out:
		active_index = total_lives
	for i in range(_boss_bars.size()):
		var value := 0.0
		if i < active_index:
			value = 0.0
		elif i == active_index:
			value = clampf(_boss.current_health / maxf(_boss.max_health, 1.0), 0.0, 1.0) * 100.0
		elif i > active_index:
			value = 100.0
		# Barra reserva (quando há 2) fica cheia, mas com brilho menor.
		_boss_bars[i].value = value
		_boss_bars[i].modulate = Color(1, 1, 1, 1.0 if i <= active_index else 0.72)

	var bar_number: int = clampi(active_index + 1, 1, total_lives)
	_boss_bar_label.text = "BARRA %d/%d" % [bar_number, total_lives]
	if _boss.knocked_out:
		_boss_phase_label.text = "NOCAUTEADO!"
		_boss_phase_label.add_theme_color_override("font_color", UIKit.COL_GOLD)
	elif remaining == total_lives:
		_boss_phase_label.text = "%d BARRAS DE VIDA  ·  %d%%" % [total_lives, int(round(_boss.current_health / maxf(_boss.max_health, 1.0) * 100.0))]
		_boss_phase_label.add_theme_color_override("font_color", UIKit.COL_MUTED)
	elif _boss.current_health <= 0.0:
		_boss_phase_label.text = "QUEBRA DE BARRA! PREPARE-SE..."
		_boss_phase_label.add_theme_color_override("font_color", UIKit.COL_GOLD)
	else:
		var phase_text := "FORMA ABSORVIDA" if _boss.boss_data != null and _boss.boss_data.is_final_boss else "FASE 2  ·  MAIS AGRESSIVO"
		_boss_phase_label.text = "%s  ·  %d%%" % [phase_text, int(round(_boss.current_health / maxf(_boss.max_health, 1.0) * 100.0))]
		_boss_phase_label.add_theme_color_override("font_color", UIKit.COL_GOLD)


func _update_slots() -> void:
	for slot_id in GameData.SLOT_ORDER:
		if not _slots.has(slot_id):
			continue
		var widget: SkillSlot = _slots[slot_id]
		var upgrade: UpgradeData = GameState.upgrades.get_equipped_data(slot_id)
		if upgrade != null and upgrade.attack != null:
			widget.set_state(upgrade.display_name, upgrade.icon_text, upgrade.color, true)
			widget.set_cooldown(_player.get_cooldown_remaining(upgrade.id), upgrade.cooldown)
			var active_left := _player.get_upgrade_active(slot_id)
			var active_total := 1.0
			var active_label := "ATIVO"
			match upgrade.id:
				"hamburguer":
					active_total = float(upgrade.attack.effect_params.get("duration", 10.0))
					active_label = "IMUNE"
				"pombo_medico":
					active_total = float(upgrade.attack.effect_params.get("duration", 10.0))
					active_label = "CURA"
				"golpe_lagado":
					active_total = 2.0
					active_label = "LAG"
				_:
					active_label = "ATIVO"
			widget.set_active(active_left, active_total, active_label)
		else:
			var base: AttackData = GameData.base_attack(slot_id)
			var base_icons := {"light": "JAB", "heavy": "CHT", "crouch_light": "RAS", "crouch_heavy": "LAT", "special": "BAR"}
			var base_accent := Color("#7f95c7")
			if slot_id == "special":
				base_accent = UIKit.COL_GOLD
			widget.set_state(base.display_name if base != null else "—", str(base_icons.get(slot_id, "?")), base_accent, false)
			widget.set_cooldown(0.0, 0.0)
			widget.set_active(0.0, 0.0, "")


func _slot_display_name(slot_id: String) -> String:
	var upgrade: UpgradeData = GameState.upgrades.get_equipped_data(slot_id)
	if upgrade != null:
		return upgrade.display_name
	var base: AttackData = GameData.base_attack(slot_id)
	return base.display_name if base != null else slot_id


func _update_queue(delta: float) -> void:
	if _denied_timer > 0.0:
		_denied_timer -= delta
		_queue_label.visible = true
		_queue_label.text = _denied_text
		_queue_label.add_theme_color_override("font_color", UIKit.COL_RED)
		return
	var casting := _player.is_lag_casting()
	var executing := _player.is_lag_sequence_active()
	if not casting and not executing:
		_queue_label.visible = false
		return
	var queue: Array = _player.get_lag_queue()
	var names: Array[String] = []
	for item in queue:
		names.append(_slot_display_name(str(item)))
	if _player.has_pending_lag_light():
		names.append("…")
	_queue_label.visible = true
	_queue_label.add_theme_color_override("font_color", UIKit.COL_GOLD if casting else UIKit.COL_GREEN)
	if casting:
		var left := _player.get_upgrade_active("light")
		var prefix := "GOLPE LAGADO %.1fs" % left
		if names.is_empty():
			_queue_label.text = prefix + "  ·  DIGITE ATAQUES E COMBOS!"
		else:
			_queue_label.text = prefix + "  ·  FILA: " + "  ›  ".join(names)
	else:
		if names.is_empty():
			_queue_label.text = "FILA EM EXECUÇÃO..."
		else:
			_queue_label.text = "FILA: " + "  ›  ".join(names) + "  (IGNORANDO RECARGAS)"
