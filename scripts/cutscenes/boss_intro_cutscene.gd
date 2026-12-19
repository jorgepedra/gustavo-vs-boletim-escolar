extends CanvasLayer
## Cutscene de entrada de cada mini boss (matéria).
##
## A cutscene "forma" o boss na arena: painel escuro, brilho na cor da matéria,
## retrato do boss deslizando com AnimationPlayer (pulsação), partículas
## GPUParticles2D e Tweens de entrada/saída. Pode ser pulada (botão PULAR,
## Esc, Enter, ataque ou qualquer botão do gamepad) depois de um pequeno atraso.
##
## Uso no Game:
##     await cutscene.play(boss_data, stage_index)
##     cutscene.finished.dispose ... (o await já espera o sinal)

signal finished

const SKIP_ARM_DELAY := 0.22

var _data: BossData = null
var _boss_index: int = 0
var _duration: float = 3.0
var _elapsed: float = 0.0
var _active: bool = false
var _closing: bool = false
var _skip_requested: bool = false
var _tween: Tween = null

# Nós visuais.
var _overlay: Control = null
var _dim: ColorRect = null
var _glow: ColorRect = null
var _flash: ColorRect = null
var _band_top: ColorRect = null
var _band_bottom: ColorRect = null
var _text_box: VBoxContainer = null
var _chip_panel: PanelContainer = null
var _chip_label: Label = null
var _stage_tag: Label = null
var _emblem_panel: PanelContainer = null
var _emblem_label: Label = null
var _name_label: Label = null
var _subject_label: Label = null
var _divider: ColorRect = null
var _desc_label: Label = null
var _intro_label: Label = null
var _ready_stamp: Label = null
var _boss_holder: Control = null
var _portrait_wrap: Control = null
var _portrait: TextureRect = null
var _boss_emblem: PanelContainer = null
var _boss_emblem_label: Label = null
var _skip_row: HBoxContainer = null
var _skip_button: Button = null
var _particles: GPUParticles2D = null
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

	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.015, 0.022, 0.055, 0.94)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_dim)

	# Brilho colorido atrás do retrato do boss.
	_glow = ColorRect.new()
	_glow.name = "Glow"
	_glow.position = Vector2(660, 60)
	_glow.size = Vector2(560, 600)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_glow)

	# Faixas decorativas (topo e base) na cor do tema.
	_band_top = ColorRect.new()
	_band_top.position = Vector2(0, 0)
	_band_top.size = Vector2(1280, 8)
	_band_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_band_top)

	_band_bottom = ColorRect.new()
	_band_bottom.position = Vector2(0, 648)
	_band_bottom.size = Vector2(1280, 72)
	_band_bottom.color = Color(0.02, 0.03, 0.07, 0.92)
	_band_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_band_bottom)

	# Retrato do boss (Node2D-like Control para o AnimationPlayer animar).
	_boss_holder = Control.new()
	_boss_holder.name = "BossArt"
	_boss_holder.position = Vector2(720, 120)
	_boss_holder.size = Vector2(440, 500)
	_boss_holder.pivot_offset = Vector2(220, 250)
	_boss_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_boss_holder)

	_portrait_wrap = Control.new()
	_portrait_wrap.name = "PortraitWrap"
	_portrait_wrap.position = Vector2(0, 0)
	_portrait_wrap.size = Vector2(440, 500)
	_portrait_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_holder.add_child(_portrait_wrap)

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = Vector2(440, 500)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_wrap.add_child(_portrait)

	# Emblema flutuante no canto do retrato.
	_boss_emblem = PanelContainer.new()
	_boss_emblem.position = Vector2(344, 16)
	_boss_emblem.size = Vector2(84, 76)
	_boss_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_holder.add_child(_boss_emblem)
	_boss_emblem_label = UIKit.make_title("?", 26, Color.WHITE, 6)
	_boss_emblem_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_emblem_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_emblem.add_child(_boss_emblem_label)

	# Texto da cutscene (lado esquerdo).
	_text_box = VBoxContainer.new()
	_text_box.name = "TextBox"
	_text_box.position = Vector2(64, 120)
	_text_box.custom_minimum_size = Vector2(600, 0)
	_text_box.size = Vector2(600, 500)
	_text_box.add_theme_constant_override("separation", 8)
	_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_text_box)

	_stage_tag = UIKit.make_label("A BATALHA PELA APROVAÇÃO  ·  PRÓXIMO DESAFIO", 13, UIKit.COL_MUTED)
	_text_box.add_child(_stage_tag)

	_chip_panel = UIKit.make_panel(Color(0.98, 0.54, 0.24, 0.14), UIKit.COL_ACCENT, 9, 1, 6)
	_chip_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.add_child(_chip_panel)
	_chip_label = UIKit.make_label("MATÉRIA 01 / 10", 14, UIKit.COL_GOLD, 0, true)
	_chip_panel.add_child(_chip_label)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 14)
	_text_box.add_child(title_row)
	_emblem_panel = PanelContainer.new()
	_emblem_panel.custom_minimum_size = Vector2(86, 86)
	_emblem_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_emblem_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(_emblem_panel)
	_emblem_label = UIKit.make_title("?", 28, Color.WHITE, 6)
	_emblem_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emblem_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_emblem_panel.add_child(_emblem_label)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 0)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_box)
	_subject_label = UIKit.make_label("MINI BOSS", 13, UIKit.COL_GOLD, 0, true)
	name_box.add_child(_subject_label)
	_name_label = UIKit.make_title("NOME", 46, UIKit.COL_TEXT, 10)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.custom_minimum_size = Vector2(480, 0)
	name_box.add_child(_name_label)

	_divider = ColorRect.new()
	_divider.custom_minimum_size = Vector2(0, 3)
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.add_child(_divider)

	_desc_label = UIKit.make_label("", 16, Color(0.88, 0.91, 0.99, 0.95))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size = Vector2(590, 0)
	_desc_label.add_theme_constant_override("line_spacing", 3)
	_text_box.add_child(_desc_label)

	_intro_label = UIKit.make_label("", 18, UIKit.COL_GOLD)
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_label.custom_minimum_size = Vector2(590, 0)
	_intro_label.add_theme_constant_override("line_spacing", 3)
	_text_box.add_child(_intro_label)

	# "PREPARE-SE" surge no fim da cutscene.
	_ready_stamp = UIKit.make_title("PREPARE-SE!", 34, UIKit.COL_ACCENT, 10)
	_ready_stamp.position = Vector2(64, 590)
	_ready_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_ready_stamp)

	# Cabeçalho fixo e rodapé com botão PULAR.
	var brand := UIKit.make_label("GUSTAVO  VS.  MATÉRIAS  ·  RUMO À APROVAÇÃO", 12, Color(0.7, 0.77, 0.92, 0.75))
	brand.position = Vector2(64, 684)
	_overlay.add_child(brand)

	_skip_row = HBoxContainer.new()
	_skip_row.position = Vector2(940, 670)
	_skip_row.size = Vector2(300, 46)
	_skip_row.alignment = BoxContainer.ALIGNMENT_END
	_skip_row.add_theme_constant_override("separation", 10)
	_skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_skip_row)
	var skip_hint := UIKit.make_label("ESC / ENTER / ATAQUE", 12, Color(0.7, 0.77, 0.92, 0.7))
	skip_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip_row.add_child(skip_hint)
	_skip_button = UIKit.make_button("PULAR  ▶", Color("#6b7aa8"), 15, 130, 40)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_on_skip_pressed)
	_skip_row.add_child(_skip_button)

	# Explosão de flash no momento em que o boss aparece.
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 1)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate.a = 0.0
	_overlay.add_child(_flash)

	# Partículas GPUParticles2D (poeira/energia na cor da matéria).
	_particles = GameFX.make_particles(Color(1.0, 0.7, 0.3, 0.8), 44, 1.4, false, 0.0, 14.0, 62.0, -22.0, 1.4, 70.0)
	_particles.name = "IntroParticles"
	_particles.position = Vector2(930, 470)
	_particles.emitting = false
	_particles.z_index = 0
	_overlay.add_child(_particles)
	_overlay.move_child(_particles, _flash.get_index())

	# AnimationPlayer: pulsação suave do retrato (roda junto com os Tweens).
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "IntroAnim"
	_overlay.add_child(_anim_player)
	var lib := AnimationLibrary.new()
	var pulse := Animation.new()
	pulse.length = 2.4
	pulse.loop_mode = Animation.LOOP_LINEAR
	var track := pulse.add_track(Animation.TYPE_VALUE)
	pulse.track_set_path(track, NodePath("BossArt/PortraitWrap:position"))
	pulse.track_insert_key(track, 0.0, Vector2(0, 0))
	pulse.track_insert_key(track, 1.2, Vector2(0, -10))
	pulse.track_insert_key(track, 2.4, Vector2(0, 0))
	lib.add_animation("pulse", pulse)
	_anim_player.add_animation_library("", lib)


## Mostra a cutscene de entrada e retorna quando ela termina (ou é pulada).
func play(data: BossData, boss_index: int) -> void:
	if _active:
		return
	if data == null:
		finished.emit()
		return
	_data = data
	_boss_index = boss_index
	_fill(data, boss_index)
	_reset_visual_state()
	_duration = 3.6 if data.is_final_boss else 3.0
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

	# Tweens de entrada (paralelos) + fade-out no fim do tempo total.
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_dim, "modulate:a", 1.0, 0.22).from(0.0)
	_tween.tween_property(_band_top, "modulate:a", 1.0, 0.3).from(0.0)
	_tween.tween_property(_glow, "modulate:a", 1.0, 0.45).from(0.0)
	_tween.tween_property(_boss_holder, "modulate:a", 1.0, 0.3).set_delay(0.1).from(0.0)
	_tween.tween_property(_boss_holder, "position", Vector2(720, 120), 0.55).set_delay(0.1).from(Vector2(850, 150)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_boss_holder, "scale", Vector2.ONE, 0.55).set_delay(0.1).from(Vector2(0.84, 0.84)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_text_box, "modulate:a", 1.0, 0.3).set_delay(0.34).from(0.0)
	_tween.tween_property(_text_box, "position", Vector2(64, 120), 0.36).set_delay(0.34).from(Vector2(16, 120)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_flash, "modulate:a", 0.0, 0.4).set_delay(0.44).from(0.5)
	_tween.tween_property(_ready_stamp, "modulate:a", 1.0, 0.25).set_delay(_duration - 0.95).from(0.0)
	_tween.tween_property(_ready_stamp, "position", Vector2(64, 580), 0.28).set_delay(_duration - 0.95).from(Vector2(64, 606)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_overlay, "modulate:a", 0.0, 0.3).set_delay(_duration - 0.34)

	# Espera em tempo real (funciona com a árvore pausada).
	while _active and not _skip_requested and _elapsed < _duration:
		await get_tree().process_frame
	if not _active:
		return
	await _finish()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	# O botão PULAR só aparece depois do atraso mínimo de segurança.
	if _elapsed >= SKIP_ARM_DELAY and not _closing and _skip_row.modulate.a < 1.0:
		_skip_row.modulate.a = 1.0


func _fill(data: BossData, boss_index: int) -> void:
	var accent := data.theme_color
	if accent.v < 0.45:
		accent = accent.lightened(0.25)
	var is_final := data.is_final_boss or boss_index >= 10
	if is_final:
		_chip_label.text = "CHEFÃO FINAL  ·  BOLETIM ESCOLAR"
	else:
		_chip_label.text = "MATÉRIA %02d / 10  ·  MINI BOSS" % (boss_index + 1)
	_chip_label.add_theme_color_override("font_color", accent.lightened(0.35))
	UIKit.themed_panel(_chip_panel, Color(accent.r, accent.g, accent.b, 0.16), accent, 9, 1, 6)
	_stage_tag.text = "A BATALHA PELA APROVAÇÃO  ·  %s" % ("DECISÃO FINAL" if is_final else "PRÓXIMO DESAFIO")

	_emblem_panel.add_theme_stylebox_override("panel", UIKit.style_panel(accent.darkened(0.62), accent, 12, 3, 4))
	_emblem_label.text = data.emblem_text
	_emblem_label.add_theme_color_override("font_color", accent.lightened(0.35))
	_boss_emblem.add_theme_stylebox_override("panel", UIKit.style_panel(accent.darkened(0.55), accent, 12, 3, 4))
	_boss_emblem_label.text = data.emblem_text

	_subject_label.text = "MINI BOSS  ·  %s" % data.subject_name.to_upper() if not is_final else "CHEFÃO FINAL  ·  TODAS AS MATÉRIAS"
	_subject_label.add_theme_color_override("font_color", accent.lightened(0.2))
	_name_label.text = data.display_name.to_upper()
	_divider.color = accent
	_desc_label.text = data.description if data.description != "" else "Derrote %s para liberar o próximo desafio." % data.display_name
	if data.intro_text.strip_edges() != "":
		_intro_label.text = "“%s”" % data.intro_text.strip_edges()
	else:
		_intro_label.text = "“Mostre o que aprendeu. A aprovação não vai esperar.”"
	_intro_label.add_theme_color_override("font_color", accent.lightened(0.35))

	_glow.color = Color(accent.r, accent.g, accent.b, 0.13)
	_band_top.color = accent
	_flash.color = accent.lightened(0.55)
	_ready_stamp.add_theme_color_override("font_color", accent.lightened(0.25))
	_boss_holder.modulate = Color.WHITE

	if data.texture_path != "" and ResourceLoader.exists(data.texture_path):
		_portrait.texture = load(data.texture_path) as Texture2D
	else:
		_portrait.texture = null

	var material := _particles.process_material as ParticleProcessMaterial
	if material != null:
		material.color = Color(accent.r, accent.g, accent.b, 0.85)


func _reset_visual_state() -> void:
	_overlay.modulate = Color(1, 1, 1, 1)
	_dim.modulate = Color(1, 1, 1, 1)
	_glow.modulate = Color(1, 1, 1, 0)
	_band_top.modulate = Color(1, 1, 1, 0)
	_flash.modulate = Color(1, 1, 1, 0)
	_boss_holder.modulate = Color(1, 1, 1, 0)
	_boss_holder.position = Vector2(850, 150)
	_boss_holder.scale = Vector2(0.84, 0.84)
	_text_box.modulate = Color(1, 1, 1, 0)
	_text_box.position = Vector2(16, 120)
	_ready_stamp.modulate = Color(1, 1, 1, 0)
	_ready_stamp.position = Vector2(64, 606)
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
		ft.tween_property(_overlay, "modulate:a", 0.0, 0.16)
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
