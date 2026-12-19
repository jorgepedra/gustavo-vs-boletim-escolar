extends CanvasLayer
## Cutscene longa de entrada do chefão final: o Boletim Escolar.
##
## Sequência:
##  1) O boletim em branco surge no centro, com auras e partículas GPUParticles2D.
##  2) As 10 matérias (emblemas coloridos) são sugadas para dentro do boletim,
##     uma a uma, com Tweens, partículas e sons. O ticker mostra o progresso.
##  3) Transformação: flash, o Boletim assume o visual de chefe final, o título
##     e os dizeres finais aparecem. O AnimationPlayer mantém a flutuação.
##  4) Pode ser pulada (PULAR, Esc, Enter, ataque, botão do gamepad) após 0,8 s.

signal finished

const SKIP_ARM_DELAY := 0.8
const TOTAL_DURATION := 8.3
const ABSORB_START := 1.3
const ABSORB_STEP := 0.27
const ABSORB_TRAVEL := 0.55
const TRANSFORM_TIME := 4.6
const RING_CENTER := Vector2(640, 295)
const SHEET_CENTER := Vector2(640, 255)

var _active: bool = false
var _closing: bool = false
var _skip_requested: bool = false
var _transformed: bool = false
var _elapsed: float = 0.0
var _absorbed_count: int = 0
var _tweens: Array[Tween] = []
var _sheet_bump: Tween = null

# Nós.
var _overlay: Control = null
var _dim: ColorRect = null
var _aura_left: ColorRect = null
var _aura_right: ColorRect = null
var _ambient: GPUParticles2D = null
var _tiles_layer: Control = null
var _tiles: Array[PanelContainer] = []
var _tile_starts: Array[Vector2] = []
var _sheet_holder: Control = null
var _portrait_frame: Control = null
var _portrait_glow: ColorRect = null
var _portrait: TextureRect = null
var _portrait_badge: PanelContainer = null
var _fx_layer: Node2D = null
var _kicker: Label = null
var _kicker_sub: Label = null
var _big_title: Label = null
var _subtitle: Label = null
var _quote: Label = null
var _ticker: Label = null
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

	_dim = ColorRect.new()
	_dim.color = Color(0.022, 0.012, 0.04, 0.96)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_dim)

	# Auras de fundo (mudam de cor conforme as matérias são absorvidas).
	_aura_left = ColorRect.new()
	_aura_left.position = Vector2(40, 40)
	_aura_left.size = Vector2(420, 500)
	_aura_left.color = Color(0.35, 0.05, 0.12, 0.35)
	_aura_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_aura_left)
	_aura_right = ColorRect.new()
	_aura_right.position = Vector2(820, 40)
	_aura_right.size = Vector2(420, 500)
	_aura_right.color = Color(0.35, 0.05, 0.12, 0.35)
	_aura_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_aura_right)

	# Partículas ambiente (brasis/energia subindo).
	_ambient = GameFX.make_particles(Color(1.0, 0.35, 0.45, 0.6), 42, 4.2, false, 0.0, 10.0, 44.0, -26.0, 1.3, 80.0)
	_ambient.position = Vector2(640, 580)
	_ambient.local_coords = false
	_ambient.emitting = false
	_ambient.z_index = 1
	_overlay.add_child(_ambient)

	# Camada dos emblemas das matérias.
	_tiles_layer = Control.new()
	_tiles_layer.name = "TilesLayer"
	_tiles_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tiles_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_tiles_layer)
	_build_tiles()

	# Boletim em branco (alvo da absorção).
	_sheet_holder = Control.new()
	_sheet_holder.name = "Sheet"
	_sheet_holder.position = Vector2(530, 110)
	_sheet_holder.size = Vector2(220, 290)
	_sheet_holder.pivot_offset = Vector2(110, 145)
	_sheet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_sheet_holder)
	var sheet_panel := PanelContainer.new()
	sheet_panel.position = Vector2.ZERO
	sheet_panel.size = Vector2(220, 290)
	sheet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_panel.add_theme_stylebox_override("panel", UIKit.style_panel(Color("#f4eedc"), Color("#8f2338"), 10, 3, 14))
	_sheet_holder.add_child(sheet_panel)
	var sheet_box := VBoxContainer.new()
	sheet_box.alignment = BoxContainer.ALIGNMENT_CENTER
	sheet_box.add_theme_constant_override("separation", 7)
	sheet_panel.add_child(sheet_box)
	var paper_title := UIKit.make_label("BOLETIM", 28, Color("#7a162a"), 0, true)
	paper_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_box.add_child(paper_title)
	var paper_sub := UIKit.make_label("ESCOLAR  ·  NOTAS", 11, Color("#8c7f6a"), 0, true)
	paper_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_box.add_child(paper_sub)
	for i in range(6):
		var line := ColorRect.new()
		line.color = Color("#b9ae96") if i % 2 == 0 else Color("#cfc5ae")
		line.custom_minimum_size = Vector2(0, 7)
		sheet_box.add_child(line)
	var paper_foot := UIKit.make_label("□ APROVADO   □ REPROVADO", 11, Color("#7a162a"))
	paper_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_box.add_child(paper_foot)

	# Boletim transformado (retrato do chefe final).
	_portrait_frame = Control.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.position = Vector2(470, 80)
	_portrait_frame.size = Vector2(340, 400)
	_portrait_frame.pivot_offset = Vector2(170, 200)
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_portrait_frame)
	_portrait_glow = ColorRect.new()
	_portrait_glow.position = Vector2(-36, -22)
	_portrait_glow.size = Vector2(412, 444)
	_portrait_glow.color = Color(0.92, 0.12, 0.3, 0.22)
	_portrait_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait_glow)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = Vector2.ZERO
	_portrait.size = Vector2(340, 400)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)
	_portrait_badge = PanelContainer.new()
	_portrait_badge.position = Vector2(252, 8)
	_portrait_badge.size = Vector2(78, 68)
	_portrait_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_badge.add_theme_stylebox_override("panel", UIKit.style_panel(Color("#3d0a17"), Color("#ff3d6e"), 12, 3, 4))
	_portrait_frame.add_child(_portrait_badge)
	var badge_label := UIKit.make_title("BOL", 23, Color("#ffd3dc"), 6)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_badge.add_child(badge_label)

	# Camada de partículas de explosão (acima dos emblemas e do retrato).
	_fx_layer = Node2D.new()
	_fx_layer.name = "FxLayer"
	_fx_layer.position = Vector2.ZERO
	_overlay.add_child(_fx_layer)

	# Textos.
	_kicker = UIKit.make_title("CHEFÃO FINAL  ·  O ANO INTEIRO EM UM SÓ PAPEL", 24, UIKit.COL_GOLD, 8)
	_kicker.position = Vector2(0, 22)
	_kicker.size = Vector2(1280, 36)
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_kicker)
	_kicker_sub = UIKit.make_label("GUSTAVO  VS.  BOLETIM ESCOLAR  ·  DECISÃO FINAL", 12, Color(0.82, 0.78, 0.9, 0.8))
	_kicker_sub.position = Vector2(0, 58)
	_kicker_sub.size = Vector2(1280, 20)
	_kicker_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_kicker_sub)

	_ticker = UIKit.make_label("ABSORVENDO AS DEZ MATÉRIAS...", 17, UIKit.COL_CYAN, 0, true)
	_ticker.position = Vector2(0, 624)
	_ticker.size = Vector2(1280, 28)
	_ticker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_ticker)

	_big_title = UIKit.make_title("BOLETIM ESCOLAR", 54, Color("#ff5470"), 12)
	_big_title.position = Vector2(0, 486)
	_big_title.size = Vector2(1280, 70)
	_big_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_big_title)
	_subtitle = UIKit.make_label("TRANSFORMAÇÃO CONCLUÍDA  ·  10 MATÉRIAS ABSORVIDAS", 18, UIKit.COL_GOLD, 0, true)
	_subtitle.position = Vector2(0, 556)
	_subtitle.size = Vector2(1280, 26)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(_subtitle)
	_quote = UIKit.make_label("“Matemática, Português, I.A, Educação Física, Banco de Dados, Front-End, Back-End, Versionamento de Código, Mobile e Multidisciplinar... tudo em um só golpe. Aprovação ou repetência: só um sai daqui.”", 14, Color(0.9, 0.88, 0.96, 0.92))
	_quote.position = Vector2(150, 590)
	_quote.size = Vector2(980, 44)
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(_quote)

	# Flash da transformação.
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.85, 0.9, 1.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate = Color(1, 1, 1, 0)
	_overlay.add_child(_flash)

	# Rodapé com botão PULAR.
	var brand := UIKit.make_label("A BATALHA PELA APROVAÇÃO  ·  CUTSCENE DE ENTRADA DO CHEFÃO FINAL", 12, Color(0.7, 0.68, 0.82, 0.75))
	brand.position = Vector2(54, 688)
	_overlay.add_child(brand)
	_skip_row = HBoxContainer.new()
	_skip_row.position = Vector2(944, 672)
	_skip_row.size = Vector2(296, 42)
	_skip_row.alignment = BoxContainer.ALIGNMENT_END
	_skip_row.add_theme_constant_override("separation", 10)
	_skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_skip_row)
	var skip_hint := UIKit.make_label("ESC / ENTER / ATAQUE", 12, Color(0.7, 0.68, 0.82, 0.7))
	skip_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip_row.add_child(skip_hint)
	_skip_button = UIKit.make_button("PULAR  ▶", Color("#6b7aa8"), 15, 130, 38)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_on_skip_pressed)
	_skip_row.add_child(_skip_button)

	# AnimationPlayer: flutuação do boletim em branco e do retrato.
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "FormAnim"
	_overlay.add_child(_anim_player)
	var lib := AnimationLibrary.new()
	var float_anim := Animation.new()
	float_anim.length = 2.8
	float_anim.loop_mode = Animation.LOOP_LINEAR
	var sheet_track := float_anim.add_track(Animation.TYPE_VALUE)
	float_anim.track_set_path(sheet_track, NodePath("Sheet:position"))
	float_anim.track_insert_key(sheet_track, 0.0, Vector2(530, 110))
	float_anim.track_insert_key(sheet_track, 1.4, Vector2(530, 102))
	float_anim.track_insert_key(sheet_track, 2.8, Vector2(530, 110))
	var portrait_track := float_anim.add_track(Animation.TYPE_VALUE)
	float_anim.track_set_path(portrait_track, NodePath("PortraitFrame:position"))
	float_anim.track_insert_key(portrait_track, 0.0, Vector2(470, 80))
	float_anim.track_insert_key(portrait_track, 1.4, Vector2(470, 70))
	float_anim.track_insert_key(portrait_track, 2.8, Vector2(470, 80))
	lib.add_animation("float", float_anim)
	_anim_player.add_animation_library("", lib)


func _build_tiles() -> void:
	_tiles.clear()
	_tile_starts.clear()
	var count := GameData.SUBJECT_IDS.size()
	for i in range(count):
		var subject: BossData = GameData.boss_data(GameData.SUBJECT_IDS[i])
		if subject == null:
			continue
		var accent := subject.theme_color
		var tile := PanelContainer.new()
		tile.size = Vector2(96, 74)
		tile.pivot_offset = Vector2(48, 37)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_theme_stylebox_override("panel", UIKit.style_panel(accent.darkened(0.62), accent, 12, 3, 4))
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 0)
		tile.add_child(box)
		var glyph := UIKit.make_title(subject.emblem_text, 21, accent.lightened(0.4), 5)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(glyph)
		var index_label := UIKit.make_label("%d/10" % (i + 1), 10, Color(0.9, 0.9, 0.96, 0.75))
		index_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(index_label)
		var angle := -PI * 0.5 + TAU * float(i) / float(count)
		var pos := RING_CENTER + Vector2(cos(angle) * 505.0, sin(angle) * 225.0) - Vector2(48, 37)
		pos.x = clampf(pos.x, 30.0, 1280.0 - 96.0 - 30.0)
		pos.y = clampf(pos.y, 92.0, 562.0)
		tile.position = pos
		tile.modulate = Color(1, 1, 1, 0)
		tile.scale = Vector2(0.55, 0.55)
		_tiles_layer.add_child(tile)
		_tiles.append(tile)
		_tile_starts.append(pos)


## Toca a cutscene longa do Boletim Escolar. Retorna quando termina (ou é pulada).
func play() -> void:
	if _active:
		return
	_reset_visual_state()
	_elapsed = 0.0
	_absorbed_count = 0
	_transformed = false
	_active = true
	_closing = false
	_skip_requested = false
	visible = true
	add_to_group("modal_overlay")
	set_process(true)
	AudioManager.play_sfx("cast")
	_anim_player.play("float")
	_ambient.restart()
	_ambient.emitting = true
	_tweens.clear()

	# Linha do tempo principal (Tweens paralelos com atrasos).
	var tl := _make_tween()
	tl.tween_property(_dim, "modulate:a", 1.0, 0.3).from(0.0)
	tl.tween_property(_kicker, "modulate:a", 1.0, 0.35).set_delay(0.1).from(0.0)
	tl.tween_property(_kicker_sub, "modulate:a", 1.0, 0.35).set_delay(0.25).from(0.0)
	tl.tween_property(_sheet_holder, "modulate:a", 1.0, 0.35).set_delay(0.2).from(0.0)
	tl.tween_property(_sheet_holder, "scale", Vector2.ONE, 0.5).set_delay(0.2).from(Vector2(0.55, 0.55)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tl.tween_property(_ticker, "modulate:a", 1.0, 0.25).set_delay(0.55).from(0.0)
	tl.tween_callback(Callable(self, "_begin_transformation")).set_delay(TRANSFORM_TIME)
	tl.tween_property(_overlay, "modulate:a", 0.0, 0.42).set_delay(TOTAL_DURATION - 0.45)

	# Um Tween por emblema: aparece no anel, é sugado para o boletim e dispara o callback.
	var count := _tiles.size()
	for i in range(count):
		var tile := _tiles[i]
		var appear_at := 0.75 + float(i) * 0.05
		var pull_at := ABSORB_START + float(i) * ABSORB_STEP
		var arrive_at := pull_at + ABSORB_TRAVEL
		var tw := _make_tween()
		tw.tween_property(tile, "modulate:a", 1.0, 0.22).set_delay(appear_at).from(0.0)
		tw.tween_property(tile, "scale", Vector2.ONE, 0.25).set_delay(appear_at).from(Vector2(0.45, 0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(tile, "position", SHEET_CENTER - Vector2(48, 37), ABSORB_TRAVEL).set_delay(pull_at).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(tile, "scale", Vector2(0.2, 0.2), ABSORB_TRAVEL).set_delay(pull_at)
		tw.tween_property(tile, "rotation", 0.9, ABSORB_TRAVEL).set_delay(pull_at)
		tw.tween_property(tile, "modulate:a", 0.25, ABSORB_TRAVEL).set_delay(pull_at)
		tw.tween_callback(_on_tile_absorbed.bind(i)).set_delay(arrive_at)

	while _active and not _skip_requested and _elapsed < TOTAL_DURATION:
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


func _make_tween() -> Tween:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tweens.append(tw)
	return tw


## Callback de cada emblema absorvido: atualiza ticker, cor, partículas e som.
func _on_tile_absorbed(index: int) -> void:
	if not _active or _closing or _skip_requested or _transformed:
		return
	if index < 0 or index >= _tiles.size():
		return
	_tiles[index].visible = false
	_absorbed_count += 1
	var subject: BossData = GameData.boss_data(GameData.SUBJECT_IDS[index])
	var accent: Color = subject.theme_color if subject != null else Color("#ff3d6e")
	_ticker.text = "ABSORVENDO  ·  %d/10  ·  %s" % [_absorbed_count, subject.display_name.to_upper() if subject != null else "MATÉRIA"]
	_ticker.add_theme_color_override("font_color", accent.lightened(0.3))
	_aura_left.color = Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 0.34)
	_aura_right.color = Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 0.34)
	GameFX.burst(_fx_layer, SHEET_CENTER, accent.lightened(0.2), 18, 300.0, 0.45, 0.9)
	AudioManager.play_sfx("cast")
	# Pequeno "pulso" no boletim em branco a cada matéria absorvida.
	if _sheet_bump != null and _sheet_bump.is_valid():
		_sheet_bump.kill()
	_sheet_bump = _make_tween()
	_sheet_bump.tween_property(_sheet_holder, "scale", Vector2(1.10, 1.10), 0.08).from(Vector2.ONE)
	_sheet_bump.tween_property(_sheet_holder, "scale", Vector2.ONE, 0.16).set_delay(0.08)


## Transformação do Boletim (chamada na linha do tempo e também ao pular).
func _begin_transformation() -> void:
	if not _active or _closing or _skip_requested or _transformed:
		return
	_transformed = true
	_show_final_state()
	AudioManager.play_sfx("slam")
	AudioManager.play_sfx("phase")

	# Flash e explosão da transformação.
	var tw := _make_tween()
	tw.tween_property(_flash, "modulate:a", 0.85, 0.06).from(0.0)
	tw.tween_property(_flash, "modulate:a", 0.0, 0.45).set_delay(0.08)
	GameFX.burst(_fx_layer, Vector2(640, 250), Color("#ff3d6e"), 56, 560.0, 0.7, 1.5)
	GameFX.burst(_fx_layer, Vector2(640, 250), Color("#ffd166"), 30, 360.0, 0.6, 1.1)

	# O boletim em branco se expande e some; o retrato do chefe final cresce.
	_sheet_holder.visible = true
	_sheet_holder.modulate = Color(1, 1, 1, 1)
	_sheet_holder.scale = Vector2.ONE
	tw.tween_property(_sheet_holder, "scale", Vector2(1.45, 1.45), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sheet_holder, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func() -> void:
		if not _transformed:
			return
		# Só esconde se esta transformação ainda for a atual (e não tiver sido reiniciada).
		if _sheet_holder.scale.x >= 1.4:
			_sheet_holder.visible = false
	).set_delay(0.3)

	_portrait_frame.visible = true
	tw.tween_property(_portrait_frame, "modulate:a", 1.0, 0.28).from(0.0)
	tw.tween_property(_portrait_frame, "scale", Vector2(1.10, 1.10), 0.38).from(Vector2(0.4, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_portrait_frame, "rotation", 0.0, 0.42).from(-0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_portrait_frame, "scale", Vector2.ONE, 0.3).set_delay(0.38)

	tw.tween_property(_big_title, "modulate:a", 1.0, 0.3).set_delay(0.18).from(0.0)
	tw.tween_property(_big_title, "position", Vector2(0, 486), 0.36).set_delay(0.18).from(Vector2(0, 524)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_subtitle, "modulate:a", 1.0, 0.3).set_delay(0.42).from(0.0)
	tw.tween_property(_quote, "modulate:a", 1.0, 0.35).set_delay(0.62).from(0.0)


## Coloca a cena no estado final da transformação (usado ao transformar e ao pular).
func _show_final_state() -> void:
	_transformed = true
	for tile in _tiles:
		tile.visible = false
	_ticker.visible = false
	_sheet_holder.visible = false
	if _sheet_bump != null and _sheet_bump.is_valid():
		_sheet_bump.kill()
	_aura_left.color = Color(0.49, 0.06, 0.15, 0.36)
	_aura_right.color = Color(0.49, 0.06, 0.15, 0.36)
	_flash.modulate.a = 0.0
	_portrait_frame.visible = true
	_portrait_frame.modulate = Color(1, 1, 1, 1)
	_portrait_frame.scale = Vector2.ONE
	_portrait_frame.rotation = 0.0
	_big_title.modulate.a = 1.0
	_big_title.position = Vector2(0, 486)
	_subtitle.modulate.a = 1.0
	_quote.modulate.a = 1.0
	_kicker.modulate.a = 1.0
	_kicker_sub.modulate.a = 1.0
	_overlay.modulate.a = 1.0


func _reset_visual_state() -> void:
	_kill_tweens()
	if _sheet_bump != null and _sheet_bump.is_valid():
		_sheet_bump.kill()
	_overlay.modulate = Color(1, 1, 1, 1)
	_dim.modulate = Color(1, 1, 1, 1)
	_kicker.modulate = Color(1, 1, 1, 0)
	_kicker_sub.modulate = Color(1, 1, 1, 0)
	_aura_left.color = Color(0.35, 0.05, 0.12, 0.35)
	_aura_right.color = Color(0.35, 0.05, 0.12, 0.35)
	_sheet_holder.visible = true
	_sheet_holder.modulate = Color(1, 1, 1, 0)
	_sheet_holder.scale = Vector2(0.55, 0.55)
	_sheet_holder.position = Vector2(530, 110)
	_portrait_frame.visible = true
	_portrait_frame.modulate = Color(1, 1, 1, 0)
	_portrait_frame.scale = Vector2(0.4, 0.4)
	_portrait_frame.rotation = -0.28
	_portrait_frame.position = Vector2(470, 80)
	var tex_path := "res://assets/sprites/bosses/boletim.svg"
	var boletim_data: BossData = GameData.boss_data("boletim")
	if boletim_data != null and boletim_data.texture_path != "" and ResourceLoader.exists(boletim_data.texture_path):
		tex_path = boletim_data.texture_path
	_portrait.texture = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
	_big_title.modulate = Color(1, 1, 1, 0)
	_big_title.position = Vector2(0, 524)
	_subtitle.modulate = Color(1, 1, 1, 0)
	_quote.modulate = Color(1, 1, 1, 0)
	_ticker.visible = true
	_ticker.modulate = Color(1, 1, 1, 0)
	_ticker.text = "ABSORVENDO AS DEZ MATÉRIAS..."
	_ticker.add_theme_color_override("font_color", UIKit.COL_CYAN)
	_flash.modulate = Color(1, 1, 1, 0)
	_skip_row.modulate = Color(1, 1, 1, 0)
	for i in range(_tiles.size()):
		var tile := _tiles[i]
		tile.visible = true
		tile.modulate = Color(1, 1, 1, 0)
		tile.scale = Vector2(0.55, 0.55)
		tile.rotation = 0.0
		tile.position = _tile_starts[i]


func _kill_tweens() -> void:
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()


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
	_kill_tweens()
	_anim_player.stop()
	if _skip_requested:
		AudioManager.play_sfx("skip")
		_show_final_state()
		var ft := create_tween()
		ft.set_parallel(true)
		ft.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ft.tween_property(_overlay, "modulate:a", 0.0, 0.18)
		await ft.finished
	_close_now()


func _close_now() -> void:
	_active = false
	_closing = false
	_skip_requested = false
	_transformed = false
	set_process(false)
	_ambient.emitting = false
	visible = false
	remove_from_group("modal_overlay")
	_overlay.modulate = Color(1, 1, 1, 1)
	finished.emit()
