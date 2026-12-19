extends CanvasLayer
## Cutscene curta dos especiais do Gustavo (Barrigada e upgrades da loja).
##
## Mostra o Gustavo em destaque, o nome do golpe/upgrade, o que ele substitui,
## a frase de efeito e a recarga. Usa AnimationPlayer (pulsação), GPUParticles2D
## e Tweens. Pode ser pulada a qualquer momento (PULAR, Esc, Enter, ataque...).
##
## Uso no Game:
##     await special_cutscene.play(slot, data, upgrade_id)
##     gustavo.commit_special_execution()

signal finished

const SKIP_ARM_DELAY := 0.15
const DURATION := 1.45

var _active: bool = false
var _closing: bool = false
var _skip_requested: bool = false
var _elapsed: float = 0.0
var _tween: Tween = null

# Nós.
var _overlay: Control = null
var _dim: ColorRect = null
var _glow: ColorRect = null
var _slash_a: ColorRect = null
var _slash_b: ColorRect = null
var _slash_c: ColorRect = null
var _art_holder: Control = null
var _art_wrap: Control = null
var _portrait: TextureRect = null
var _badge: PanelContainer = null
var _badge_label: Label = null
var _fx_layer: Node2D = null
var _particles: GPUParticles2D = null
var _text_box: VBoxContainer = null
var _slot_label: Label = null
var _emblem_panel: PanelContainer = null
var _emblem_label: Label = null
var _name_label: Label = null
var _input_label: Label = null
var _divider: ColorRect = null
var _quote_label: Label = null
var _desc_label: Label = null
var _cooldown_label: Label = null
var _flash: ColorRect = null
var _skip_row: HBoxContainer = null
var _skip_button: Button = null
var _anim_player: AnimationPlayer = null


func _ready() -> void:
	layer = 62
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)
	_build()


func _build() -> void:
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	# Fundo semitransparente: a luta congelada aparece atrás.
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.03, 0.075, 0.74)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_dim)

	# Brilho na cor do golpe, atrás do Gustavo.
	_glow = ColorRect.new()
	_glow.position = Vector2(24, 96)
	_glow.size = Vector2(500, 560)
	_glow.color = Color(1.0, 0.54, 0.24, 0.18)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_glow)

	# Faixas diagonais de velocidade.
	_slash_a = ColorRect.new()
	_slash_a.position = Vector2(-80, 150)
	_slash_a.size = Vector2(1440, 9)
	_slash_a.rotation = -0.26
	_slash_a.pivot_offset = Vector2(720, 4)
	_slash_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_slash_a)
	_slash_b = ColorRect.new()
	_slash_b.position = Vector2(-80, 566)
	_slash_b.size = Vector2(1440, 12)
	_slash_b.rotation = -0.26
	_slash_b.pivot_offset = Vector2(720, 6)
	_slash_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_slash_b)
	_slash_c = ColorRect.new()
	_slash_c.position = Vector2(-80, 598)
	_slash_c.size = Vector2(1440, 4)
	_slash_c.rotation = -0.26
	_slash_c.pivot_offset = Vector2(720, 2)
	_slash_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_slash_c)

	# Gustavo em destaque (lado esquerdo).
	_art_holder = Control.new()
	_art_holder.name = "SpecialArt"
	_art_holder.position = Vector2(96, 126)
	_art_holder.size = Vector2(380, 480)
	_art_holder.pivot_offset = Vector2(190, 240)
	_art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_art_holder)

	_art_wrap = Control.new()
	_art_wrap.name = "ArtWrap"
	_art_wrap.size = Vector2(380, 480)
	_art_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_holder.add_child(_art_wrap)

	var texture_path := "res://assets/sprites/gustavo.svg"
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = Vector2(380, 480)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(texture_path):
		_portrait.texture = load(texture_path) as Texture2D
	_art_wrap.add_child(_portrait)

	_badge = PanelContainer.new()
	_badge.position = Vector2(290, 14)
	_badge.size = Vector2(84, 74)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_holder.add_child(_badge)
	_badge_label = UIKit.make_title("!", 27, Color.WHITE, 6)
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge.add_child(_badge_label)

	# Textos (lado direito).
	_text_box = VBoxContainer.new()
	_text_box.name = "TextBox"
	_text_box.position = Vector2(520, 160)
	_text_box.custom_minimum_size = Vector2(700, 0)
	_text_box.size = Vector2(700, 480)
	_text_box.add_theme_constant_override("separation", 8)
	_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_text_box)

	_slot_label = UIKit.make_label("GOLPE ESPECIAL", 14, UIKit.COL_GOLD, 0, true)
	_text_box.add_child(_slot_label)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 14)
	_text_box.add_child(title_row)
	_emblem_panel = PanelContainer.new()
	_emblem_panel.custom_minimum_size = Vector2(88, 88)
	_emblem_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_emblem_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(_emblem_panel)
	_emblem_label = UIKit.make_title("!", 30, Color.WHITE, 6)
	_emblem_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emblem_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_emblem_panel.add_child(_emblem_label)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 0)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_box)
	_name_label = UIKit.make_title("GOLPE", 48, UIKit.COL_TEXT, 10)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.custom_minimum_size = Vector2(560, 0)
	name_box.add_child(_name_label)
	_input_label = UIKit.make_label("ENTRADA: NORMAL + PESADO", 14, UIKit.COL_GOLD, 0, true)
	_input_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_input_label.custom_minimum_size = Vector2(560, 0)
	name_box.add_child(_input_label)

	_divider = ColorRect.new()
	_divider.custom_minimum_size = Vector2(0, 4)
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.add_child(_divider)

	_quote_label = UIKit.make_title("", 25, UIKit.COL_ACCENT, 6)
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_label.custom_minimum_size = Vector2(680, 0)
	_text_box.add_child(_quote_label)

	_desc_label = UIKit.make_label("", 16, Color(0.9, 0.92, 0.99, 0.95))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size = Vector2(680, 0)
	_desc_label.add_theme_constant_override("line_spacing", 3)
	_text_box.add_child(_desc_label)

	_cooldown_label = UIKit.make_label("", 13, UIKit.COL_CYAN, 0, true)
	_cooldown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cooldown_label.custom_minimum_size = Vector2(680, 0)
	_text_box.add_child(_cooldown_label)

	# Partículas e explosão.
	_fx_layer = Node2D.new()
	_fx_layer.name = "FxLayer"
	_overlay.add_child(_fx_layer)
	_particles = GameFX.make_particles(Color(1.0, 0.54, 0.24, 0.8), 36, 1.0, false, 0.0, 24.0, 110.0, 60.0, 1.3, 180.0)
	_particles.position = Vector2(286, 380)
	_particles.local_coords = false
	_particles.emitting = false
	_particles.z_index = 0
	_overlay.add_child(_particles)
	_overlay.move_child(_particles, _fx_layer.get_index())

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 1)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate = Color(1, 1, 1, 0)
	_overlay.add_child(_flash)

	# Rodapé / botão PULAR.
	var brand := UIKit.make_label("GUSTAVO  ·  GOLPES ESPECIAIS E UPGRADES", 12, Color(0.72, 0.78, 0.92, 0.72))
	brand.position = Vector2(54, 686)
	_overlay.add_child(brand)
	_skip_row = HBoxContainer.new()
	_skip_row.position = Vector2(956, 670)
	_skip_row.size = Vector2(284, 42)
	_skip_row.alignment = BoxContainer.ALIGNMENT_END
	_skip_row.add_theme_constant_override("separation", 10)
	_skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_skip_row)
	var skip_hint := UIKit.make_label("ESC / ENTER / ATAQUE", 12, Color(0.72, 0.78, 0.92, 0.68))
	skip_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip_row.add_child(skip_hint)
	_skip_button = UIKit.make_button("PULAR  ▶", Color("#6b7aa8"), 15, 130, 38)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_on_skip_pressed)
	_skip_row.add_child(_skip_button)

	# AnimationPlayer: pulsação do Gustavo (roda em paralelo aos Tweens).
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "SpecialAnim"
	_overlay.add_child(_anim_player)
	var lib := AnimationLibrary.new()
	var pulse := Animation.new()
	pulse.length = 1.5
	pulse.loop_mode = Animation.LOOP_LINEAR
	var track := pulse.add_track(Animation.TYPE_VALUE)
	pulse.track_set_path(track, NodePath("SpecialArt/ArtWrap:position"))
	pulse.track_insert_key(track, 0.0, Vector2(0, 0))
	pulse.track_insert_key(track, 0.75, Vector2(0, -9))
	pulse.track_insert_key(track, 1.5, Vector2(0, 0))
	lib.add_animation("pulse", pulse)
	_anim_player.add_animation_library("", lib)


## Toca a cutscene do especial/upgrade e retorna quando termina (ou é pulada).
func play(slot: String, data: AttackData, upgrade_id: String) -> void:
	if _active:
		return
	_fill(slot, data, upgrade_id)
	_reset_visual_state()
	_elapsed = 0.0
	_active = true
	_closing = false
	_skip_requested = false
	visible = true
	add_to_group("modal_overlay")
	set_process(true)
	AudioManager.play_sfx("special")
	_anim_player.play("pulse")
	_particles.restart()
	_particles.emitting = true
	GameFX.burst(_fx_layer, Vector2(286, 360), _glow.color.lightened(0.25), 26, 420.0, 0.5, 1.2)

	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_dim, "modulate:a", 1.0, 0.12).from(0.0)
	_tween.tween_property(_glow, "modulate:a", 1.0, 0.18).from(0.0)
	_tween.tween_property(_slash_a, "scale", Vector2(1, 1), 0.2).from(Vector2(0.05, 1)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slash_b, "scale", Vector2(1, 1), 0.24).from(Vector2(0.05, 1)).set_delay(0.04).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slash_c, "scale", Vector2(1, 1), 0.24).from(Vector2(0.05, 1)).set_delay(0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_art_holder, "modulate:a", 1.0, 0.16).set_delay(0.03).from(0.0)
	_tween.tween_property(_art_holder, "position", Vector2(96, 126), 0.3).set_delay(0.03).from(Vector2(-330, 140)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_art_holder, "scale", Vector2.ONE, 0.28).set_delay(0.03).from(Vector2(0.86, 0.86)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_text_box, "modulate:a", 1.0, 0.2).set_delay(0.2).from(0.0)
	_tween.tween_property(_text_box, "position", Vector2(520, 160), 0.26).set_delay(0.2).from(Vector2(568, 160)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_flash, "modulate:a", 0.0, 0.3).set_delay(0.1).from(0.42)
	_tween.tween_property(_overlay, "modulate:a", 0.0, 0.22).set_delay(DURATION - 0.26)

	while _active and not _skip_requested and _elapsed < DURATION:
		await get_tree().process_frame
	if not _active:
		return
	await _finish()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= SKIP_ARM_DELAY and not _closing and _skip_row.modulate.a < 1.0:
		_skip_row.modulate.a = 1.0


func _fill(slot: String, data: AttackData, upgrade_id: String) -> void:
	var accent := UIKit.COL_ACCENT
	var slot_text := GameData.slot_label(slot).to_upper()
	var display_name := "GOLPE ESPECIAL"
	var input_text := "ENTRADA: %s" % slot_text
	var quote_text := ""
	var desc_text := ""
	var cooldown_text := "GOLPE BASE  ·  NÃO PODE SER BLOQUEADO NEM CANCELADO"
	var emblem_text := "!"
	var badge_text := "!"

	if upgrade_id != "":
		var up: UpgradeData = GameData.upgrade(upgrade_id)
		if up != null:
			accent = up.color
			if accent.v < 0.45:
				accent = accent.lightened(0.25)
			slot_text = "UPGRADE EQUIPADO  ·  %s" % GameData.slot_label(slot).to_upper()
			display_name = up.display_name
			input_text = "SUBSTITUI %s  ·  ENTRADA: %s" % [up.base_attack_name.to_upper(), up.base_input_hint.to_upper()]
			quote_text = up.cutscene_text.strip_edges()
			desc_text = data.description if data != null and data.description != "" else up.description
			if up.cooldown >= 60.0:
				cooldown_text = "RECARGA: 1 MIN  ·  TEMPO MOSTRADO NO HUD"
			elif up.cooldown > 0.0:
				cooldown_text = "RECARGA: %d S  ·  TEMPO MOSTRADO NO HUD" % int(round(up.cooldown))
			else:
				cooldown_text = "SEM RECARGA"
			emblem_text = up.icon_text
			badge_text = up.icon_text
	if data != null:
		if upgrade_id == "":
			display_name = data.display_name
			desc_text = data.description
			quote_text = data.cutscene_text.strip_edges()
			input_text = "ENTRADA: %s" % slot_text
			emblem_text = "!!"
			badge_text = "!!"
		elif quote_text == "":
			quote_text = data.cutscene_text.strip_edges()
		if quote_text == "" and desc_text == "":
			desc_text = "O golpe especial do Gustavo."
	if quote_text == "":
		quote_text = "%s!" % display_name.to_upper()
	if desc_text == "":
		desc_text = "O golpe especial do Gustavo."

	_slot_label.text = slot_text
	_slot_label.add_theme_color_override("font_color", accent.lightened(0.3))
	_name_label.text = display_name.to_upper()
	_name_label.add_theme_font_size_override("font_size", 50 if display_name.length() <= 11 else 42)
	_input_label.text = input_text
	_input_label.add_theme_color_override("font_color", accent.lightened(0.35))
	_quote_label.text = quote_text
	_quote_label.add_theme_color_override("font_color", accent.lightened(0.35))
	_desc_label.text = desc_text
	_cooldown_label.text = cooldown_text
	_cooldown_label.add_theme_color_override("font_color", UIKit.COL_GOLD)
	_divider.color = accent
	_emblem_label.text = emblem_text
	_emblem_label.add_theme_color_override("font_color", accent.lightened(0.4))
	_emblem_panel.add_theme_stylebox_override("panel", UIKit.style_panel(accent.darkened(0.62), accent, 12, 3, 4))
	_badge_label.text = badge_text
	_badge_label.add_theme_color_override("font_color", accent.lightened(0.35))
	_badge.add_theme_stylebox_override("panel", UIKit.style_panel(accent.darkened(0.55), accent, 12, 3, 4))
	_glow.color = Color(accent.r, accent.g, accent.b, 0.20)
	_slash_a.color = Color(accent.r, accent.g, accent.b, 0.85)
	_slash_b.color = Color(accent.r, accent.g, accent.b, 0.55)
	_slash_c.color = Color(accent.r, accent.g, accent.b, 0.9)
	_flash.color = accent.lightened(0.6)
	var material := _particles.process_material as ParticleProcessMaterial
	if material != null:
		material.color = Color(accent.r, accent.g, accent.b, 0.85)


func _reset_visual_state() -> void:
	_overlay.modulate = Color(1, 1, 1, 1)
	_dim.modulate = Color(1, 1, 1, 1)
	_glow.modulate = Color(1, 1, 1, 0)
	_flash.modulate = Color(1, 1, 1, 0)
	_slash_a.scale = Vector2(0.05, 1)
	_slash_b.scale = Vector2(0.05, 1)
	_slash_c.scale = Vector2(0.05, 1)
	_art_holder.modulate = Color(1, 1, 1, 0)
	_art_holder.position = Vector2(-330, 140)
	_art_holder.scale = Vector2(0.86, 0.86)
	_text_box.modulate = Color(1, 1, 1, 0)
	_text_box.position = Vector2(568, 160)
	_skip_row.modulate = Color(1, 1, 1, 0)


func _on_skip_pressed() -> void:
	if _elapsed < SKIP_ARM_DELAY:
		return
	_skip_requested = true


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _closing or _skip_requested:
		return
	if _elapsed < SKIP_ARM_DELAY:
		return
	var wants_skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		wants_skip = true
	elif event is InputEventJoypadButton and event.pressed:
		wants_skip = true
	elif event is InputEventMouseButton and event.pressed:
		wants_skip = true
	if wants_skip:
		get_viewport().set_input_as_handled()
		_skip_requested = true


func _finish() -> void:
	if _closing:
		return
	_closing = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_anim_player.stop()
	if _skip_requested:
		AudioManager.play_sfx("skip")
		var ft := create_tween()
		ft.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ft.tween_property(_overlay, "modulate:a", 0.0, 0.12)
		await ft.finished
	_close_now()


func _close_now() -> void:
	_active = false
	_closing = false
	_skip_requested = false
	set_process(false)
	_particles.emitting = false
	visible = false
	remove_from_group("modal_overlay")
	_overlay.modulate = Color(1, 1, 1, 1)
	finished.emit()
