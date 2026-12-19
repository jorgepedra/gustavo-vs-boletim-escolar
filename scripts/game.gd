extends Node
## Controlador de uma luta (Game).
##
## Responsabilidades:
##  - carregar a arena do boss atual (GameState.current_boss_id());
##  - instanciar Gustavo e o boss, posicioná-los e ligar os sinais;
##  - tocar a cutscene de entrada (boss_intro para matérias, boletim para o chefe final);
##  - pausar a árvore para cutscenes de especiais/upgrades e chamar
##    gustavo.commit_special_execution() ao terminar;
##  - cuidar da pausa (PauseMenu + configurações) e do resultado (vitória/derrota);
##  - registrar a vitória em GameState.complete_current_boss() e salvar (SaveManager).
##
## O Main instancia esta cena e chama begin_stage().

signal exit_to_menu_requested

const GUSTAVO_SCENE := "res://scenes/characters/gustavo.tscn"
const BOSS_SCENE_DIR := "res://scenes/characters/bosses/"
const HUD_SCENE := "res://scenes/ui/hud.tscn"
const PAUSE_SCENE := "res://scenes/ui/pause_menu.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings.tscn"
const BOSS_INTRO_SCENE := "res://scenes/cutscenes/boss_intro.tscn"
const SPECIAL_CUTSCENE_SCENE := "res://scenes/cutscenes/special.tscn"
const BOLETIM_CUTSCENE_SCENE := "res://scenes/cutscenes/boletim.tscn"
const KO_DELAY := 1.7

var _arena: Node = null
var _gustavo: Gustavo = null
var _boss: BossBase = null
var _data: BossData = null

var _stage_active: bool = false
var _round_over: bool = false
var _intro_running: bool = false
var _cutscene_running: bool = false
var _paused_by_menu: bool = false
var _result_showing: bool = false
var _leaving: bool = false
var _settings_overlay: CanvasLayer = null

var _hud: CanvasLayer = null
var _pause_menu: CanvasLayer = null
var _boss_intro: CanvasLayer = null
var _special_cutscene: CanvasLayer = null
var _boletim_cutscene: CanvasLayer = null

# Overlay de resultado.
var _result_layer: CanvasLayer = null
var _result_root: Control = null
var _result_panel: PanelContainer = null
var _result_tag_panel: PanelContainer = null
var _result_tag_label: Label = null
var _result_title: Label = null
var _result_subtitle: Label = null
var _result_stats: VBoxContainer = null
var _result_buttons: HBoxContainer = null
var _result_note: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_overlays()


func _build_overlays() -> void:
	# HUD (layer 10).
	_hud = load(HUD_SCENE).instantiate() as CanvasLayer
	_hud.visible = false
	add_child(_hud)

	# Cutscenes (layer 62, process_mode ALWAYS).
	_boss_intro = load(BOSS_INTRO_SCENE).instantiate() as CanvasLayer
	add_child(_boss_intro)
	_special_cutscene = load(SPECIAL_CUTSCENE_SCENE).instantiate() as CanvasLayer
	add_child(_special_cutscene)
	_boletim_cutscene = load(BOLETIM_CUTSCENE_SCENE).instantiate() as CanvasLayer
	add_child(_boletim_cutscene)

	# Menu de pausa (layer 70, process_mode ALWAYS).
	_pause_menu = load(PAUSE_SCENE).instantiate() as CanvasLayer
	add_child(_pause_menu)
	_pause_menu.connect("resume_requested", _resume_from_pause)
	_pause_menu.connect("settings_requested", _open_settings_from_pause)
	_pause_menu.connect("menu_requested", _exit_to_menu_from_pause)

	_build_result_layer()


func _build_result_layer() -> void:
	_result_layer = CanvasLayer.new()
	_result_layer.name = "ResultLayer"
	_result_layer.layer = 80
	# Precisa processar sempre: o resultado aparece com a árvore pausada e os botões têm de funcionar.
	_result_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_result_layer.visible = false
	add_child(_result_layer)

	_result_root = Control.new()
	_result_root.name = "ResultRoot"
	_result_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_layer.add_child(_result_root)

	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.02, 0.055, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_root.add_child(dim)

	_result_panel = UIKit.make_panel(Color(0.05, 0.075, 0.145, 0.98), UIKit.COL_BORDER, 20, 2, 26)
	_result_panel.position = Vector2(310, 104)
	_result_panel.size = Vector2(660, 512)
	_result_root.add_child(_result_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	_result_panel.add_child(box)

	_result_tag_panel = PanelContainer.new()
	_result_tag_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_result_tag_panel)
	_result_tag_label = UIKit.make_label("VITÓRIA", 13, UIKit.COL_GREEN, 0, true)
	_result_tag_panel.add_child(_result_tag_label)

	_result_title = UIKit.make_title("VITÓRIA!", 38, UIKit.COL_TEXT, 10)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_title.custom_minimum_size = Vector2(600, 0)
	box.add_child(_result_title)

	_result_subtitle = UIKit.make_label("", 15, Color(0.88, 0.91, 0.99, 0.92))
	_result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_subtitle.custom_minimum_size = Vector2(600, 0)
	box.add_child(_result_subtitle)

	var divider := ColorRect.new()
	divider.color = Color(1, 1, 1, 0.09)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)

	_result_stats = VBoxContainer.new()
	_result_stats.add_theme_constant_override("separation", 7)
	_result_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_stats.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_result_stats)

	_result_note = UIKit.make_label("", 12, UIKit.COL_MUTED)
	_result_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_note.custom_minimum_size = Vector2(600, 0)
	box.add_child(_result_note)

	_result_buttons = HBoxContainer.new()
	_result_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_buttons.add_theme_constant_override("separation", 12)
	box.add_child(_result_buttons)


# ---------------------------------------------------------------------------
# Carregamento da etapa
# ---------------------------------------------------------------------------

## Carrega a etapa atual (arena, Gustavo, boss), toca a cutscene de entrada e
## libera a luta. Pode ser chamado de novo para a próxima etapa ou para repetir.
func begin_stage() -> void:
	if _leaving:
		return
	_leaving = false
	_cleanup_stage()
	_round_over = false
	_result_showing = false
	_result_layer.visible = false
	_stage_active = false

	var boss_id := GameState.current_boss_id()
	_data = GameState.current_boss_data()
	if _data == null:
		push_warning("Game: BossData ausente para '%s'." % boss_id)
		_exit_to_menu()
		return

	# 1) Arena (cena herdada com ParallaxBackground e limites).
	var arena_scene := load(_data.arena_scene_path) as PackedScene
	if arena_scene == null:
		push_warning("Game: arena não encontrada em '%s'." % _data.arena_scene_path)
		_exit_to_menu()
		return
	_arena = arena_scene.instantiate()
	add_child(_arena)

	# 2) Boss (cena herdada de boss_base.tscn).
	var boss_scene := load(BOSS_SCENE_DIR + boss_id + ".tscn") as PackedScene
	if boss_scene == null:
		push_warning("Game: cena do boss não encontrada para '%s'." % boss_id)
		_exit_to_menu()
		return
	_boss = boss_scene.instantiate() as BossBase
	add_child(_boss)

	# 3) Gustavo.
	var gustavo_scene := load(GUSTAVO_SCENE) as PackedScene
	_gustavo = gustavo_scene.instantiate() as Gustavo
	add_child(_gustavo)

	# Posições e referências cruzadas.
	_gustavo.global_position = _arena.get_spawn_player()
	_boss.global_position = _arena.get_spawn_boss()
	_gustavo.facing = 1
	_boss.facing = -1
	_gustavo.arena = _arena
	_boss.arena = _arena
	_gustavo.opponent = _boss
	_boss.opponent = _gustavo
	_gustavo.apply_level_stats(GameState.player_level)

	# Durante a cutscene de entrada ninguém age.
	_gustavo.input_enabled = false
	_boss.ai_enabled = false
	_boss.input_enabled = false

	# Sinais.
	_gustavo.cutscene_requested.connect(_on_gustavo_cutscene_requested)
	_gustavo.defeated.connect(_on_fighter_defeated)
	_gustavo.camera_shake_requested.connect(_on_camera_shake_requested)
	_boss.defeated.connect(_on_fighter_defeated)
	_boss.camera_shake_requested.connect(_on_camera_shake_requested)

	# HUD.
	_hud.call("bind", _gustavo, _boss, _data, GameState.current_boss_index, 10)
	_hud.visible = false

	# 4) Cutscene de entrada (árvore pausada; o overlay processa sempre).
	_intro_running = true
	AudioManager.stop_music()
	get_tree().paused = true
	await get_tree().process_frame
	if _leaving or not is_inside_tree():
		return
	if boss_id == "boletim":
		await _boletim_cutscene.call("play")
	else:
		await _boss_intro.call("play", _data, GameState.current_boss_index)
	if _leaving or not is_inside_tree():
		return

	# 5) Libera a luta.
	_intro_running = false
	_hud.visible = true
	if _gustavo != null and is_instance_valid(_gustavo):
		_gustavo.input_enabled = true
	if _boss != null and is_instance_valid(_boss):
		_boss.ai_enabled = true
		_boss.input_enabled = true
	get_tree().paused = false
	_stage_active = true
	AudioManager.play_music("boss" if boss_id == "boletim" else "battle")
	AudioManager.play_sfx("buff")


func _cleanup_stage() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_free_node(_settings_overlay)
	_settings_overlay = null
	if _pause_menu != null and is_instance_valid(_pause_menu):
		_pause_menu.call("close")
	_fix_tree_pause_off()
	_free_node(_gustavo)
	_free_node(_boss)
	_free_node(_arena)
	_gustavo = null
	_boss = null
	_arena = null
	_cutscene_running = false
	_paused_by_menu = false


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() == self:
		remove_child(node)
	node.queue_free()


func _fix_tree_pause_off() -> void:
	if is_inside_tree():
		get_tree().paused = false


# ---------------------------------------------------------------------------
# Cutscenes de especiais / upgrades
# ---------------------------------------------------------------------------

func _on_gustavo_cutscene_requested(slot: String, data: AttackData, upgrade_id: String) -> void:
	if _leaving or _round_over or _intro_running or _cutscene_running or not _stage_active:
		# Não deveria acontecer; garante que o golpe não fique pendente.
		if _gustavo != null and is_instance_valid(_gustavo):
			_gustavo.call_deferred("commit_special_execution")
		return
	_cutscene_running = true
	_stage_active = false
	get_tree().paused = true
	await _special_cutscene.call("play", slot, data, upgrade_id)
	if _leaving or not is_inside_tree():
		return
	_cutscene_running = false
	get_tree().paused = false
	if _round_over:
		return
	_stage_active = true
	# Executa o golpe/upgrade que pediu a cutscene (inclusive os comandos do Golpe Lagado).
	if _gustavo != null and is_instance_valid(_gustavo):
		_gustavo.commit_special_execution()


# ---------------------------------------------------------------------------
# Dano / fim de luta
# ---------------------------------------------------------------------------

func _on_camera_shake_requested(strength: float, duration: float) -> void:
	if _arena != null and is_instance_valid(_arena):
		_arena.call("shake", strength, duration)


func _on_fighter_defeated(fighter: Node) -> void:
	if _round_over or _leaving:
		return
	if fighter != _gustavo and fighter != _boss:
		return
	_round_over = true
	_stage_active = false
	var player_lost: bool = fighter == _gustavo
	if _gustavo != null and is_instance_valid(_gustavo):
		_gustavo.input_enabled = false
	if _boss != null and is_instance_valid(_boss):
		_boss.ai_enabled = false
		_boss.input_enabled = false
	AudioManager.play_sfx("defeat" if player_lost else "victory")

	# Espera o nocaute terminar antes de mostrar o resultado.
	await get_tree().create_timer(KO_DELAY, true, false, true).timeout
	if _leaving or not is_inside_tree() or not _round_over:
		return
	get_tree().paused = true
	AudioManager.stop_music()

	if player_lost:
		_show_defeat_result()
		return

	# Vitória: registra recompensa, libera próximo boss e salva automaticamente.
	var boss_id := GameState.current_boss_id()
	var reward: Dictionary = GameState.complete_current_boss(boss_id)
	SaveManager.save_game()
	_show_victory_result(reward)


# ---------------------------------------------------------------------------
# Overlay de resultado
# ---------------------------------------------------------------------------

func _prepare_result(tag: String, tag_color: Color, title: String, title_color: Color, subtitle: String, panel_border: Color) -> void:
	_result_showing = true
	_result_layer.visible = true
	UIKit.clear_children(_result_stats)
	UIKit.clear_children(_result_buttons)
	_result_tag_label.text = tag
	_result_tag_label.add_theme_color_override("font_color", tag_color)
	_result_tag_panel.add_theme_stylebox_override("panel", UIKit.style_panel(Color(tag_color.r, tag_color.g, tag_color.b, 0.14), tag_color, 9, 1, 6))
	_result_title.text = title
	_result_title.add_theme_color_override("font_color", title_color)
	_result_title.add_theme_font_size_override("font_size", 38 if title.length() <= 26 else 31)
	_result_subtitle.text = subtitle
	_result_note.text = ""
	UIKit.themed_panel(_result_panel, Color(0.05, 0.075, 0.145, 0.98), panel_border, 20, 2, 26)
	# Transição de entrada do overlay.
	_result_root.modulate.a = 0.0
	_result_panel.scale = Vector2(0.96, 0.96)
	_result_panel.pivot_offset = Vector2(330, 256)
	var tw := create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_result_root, "modulate:a", 1.0, 0.2)
	tw.tween_property(_result_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add_result_stat(label_text: String, value_text: String, value_color: Color = UIKit.COL_TEXT) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var left := UIKit.make_label(label_text, 15, UIKit.COL_MUTED)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := UIKit.make_label(value_text, 18, value_color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(right)
	_result_stats.add_child(row)


func _add_result_buttons(primary_text: String, primary_accent: Color, primary_action: Callable,
		secondary_text: String, secondary_action: Callable) -> void:
	var primary := UIKit.make_button(primary_text, primary_accent, 19, 286, 50)
	primary.pressed.connect(primary_action)
	_result_buttons.add_child(primary)
	var secondary := UIKit.make_button(secondary_text, Color("#5b6b92"), 17, 246, 50)
	secondary.pressed.connect(secondary_action)
	_result_buttons.add_child(secondary)


func _show_victory_result(reward: Dictionary) -> void:
	if _data == null or not bool(reward.get("accepted", false)):
		# Fallback raro (ex.: vitória sem sessão ativa).
		_prepare_result("VITÓRIA", UIKit.COL_GREEN, "VITÓRIA!", UIKit.COL_GREEN, "Luta concluída.", UIKit.COL_GREEN)
		_add_result_stat("Boss", _data.display_name if _data != null else "?", UIKit.COL_TEXT)
		_result_note.text = "Não foi possível registrar a recompensa nesta sessão."
		_add_result_buttons("VOLTAR AO MENU", UIKit.COL_ACCENT, _on_result_menu, "TENTAR DE NOVO", _on_retry_stage)
		return

	var is_final: bool = bool(reward.get("final", false))
	var already: bool = bool(reward.get("already_completed", false))
	var reward_coins: int = int(reward.get("reward_coins", 0))
	var reward_levels: int = int(reward.get("reward_levels", 0))
	var new_level: int = int(reward.get("new_level", GameState.player_level))
	var total_coins: int = int(reward.get("total_coins", GameState.coins))
	var boss_name: String = _data.display_name

	if is_final:
		var title := "APROVADO!" if not already else "APROVADO NOVAMENTE!"
		_prepare_result("CAMPANHA CONCLUÍDA", UIKit.COL_GOLD, title, UIKit.COL_GOLD,
			"Você derrotou o Boletim Escolar e passou de ano!", UIKit.COL_GOLD)
		_add_result_stat("Boss final", boss_name, UIKit.COL_TEXT)
		if already:
			_add_result_stat("Recompensas", "Nenhuma (revanche)", UIKit.COL_MUTED)
			_result_note.text = "A campanha já estava concluída. Esta revanche não gera novas recompensas."
		else:
			_add_result_stat("Moedas ganhas", "+%d" % reward_coins, UIKit.COL_GOLD)
			_add_result_stat("Nível alcançado", "Nv %d  (+%d)" % [new_level, reward_levels], UIKit.COL_CYAN)
			_add_result_stat("Vida máxima do Gustavo", "%d" % int(GameState.player_max_health()), UIKit.COL_GREEN)
			_result_note.text = "Parabéns, Gustavo! A aprovação é sua. Você pode voltar ao menu, visitar a loja ou repetir a luta final."
		_add_result_stat("Total de moedas", str(total_coins), UIKit.COL_GOLD)
		_add_result_stat("Vitórias na campanha", str(GameState.total_victories), UIKit.COL_TEXT)
		_add_result_buttons("VOLTAR AO MENU", UIKit.COL_GOLD, _on_result_menu, "REVANCHE CONTRA O BOLETIM", _on_retry_stage)
		return

	# Vitória sobre uma matéria.
	var defeated_number: int = clampi(GameState.current_boss_index, 1, 10)
	var next_name: String = str(reward.get("next_boss_name", "?"))
	var old_level: int = new_level - reward_levels
	_prepare_result("VITÓRIA", UIKit.COL_GREEN, "%s DERROTADO!" % boss_name.to_upper(), UIKit.COL_GREEN,
		"Matéria %d de 10 concluída. O próximo desafio foi liberado!" % defeated_number, UIKit.COL_GREEN)
	_add_result_stat("Recompensa em moedas", "+%d" % reward_coins, UIKit.COL_GOLD)
	_add_result_stat("Nível", "Nv %d  →  Nv %d  (+%d)" % [old_level, new_level, reward_levels], UIKit.COL_CYAN)
	_add_result_stat("Vida máxima do Gustavo", "%d" % int(GameState.player_max_health()), UIKit.COL_GREEN)
	_add_result_stat("Próximo desafio", next_name, UIKit.COL_TEXT)
	_add_result_stat("Total de moedas", str(total_coins), UIKit.COL_GOLD)
	_result_note.text = "Dica: passe na LOJA pelo menu principal para gastar suas moedas em upgrades. O progresso já foi salvo."
	_add_result_buttons("PRÓXIMO DESAFIO  →", UIKit.COL_ACCENT, _on_next_stage, "VOLTAR AO MENU", _on_result_menu)


func _show_defeat_result() -> void:
	var stage_text := ""
	if _data != null and _data.is_final_boss:
		stage_text = "Chefão final  ·  Boletim Escolar"
	elif _data != null:
		stage_text = "Matéria %d de 10  ·  %s" % [GameState.current_boss_index + 1, _data.display_name]
	_prepare_result("DERROTA", UIKit.COL_RED, "VOCÊ FOI DERROTADO!", UIKit.COL_RED,
		"O %s venceu esta luta. Respire fundo e tente de novo." % (_data.display_name if _data != null else "boss"), Color("#b84a55"))
	_add_result_stat("Etapa", stage_text, UIKit.COL_TEXT)
	_add_result_stat("Seu nível", "Nv %d  ·  Vida máxima %d" % [GameState.player_level, int(GameState.player_max_health())], UIKit.COL_CYAN)
	_add_result_stat("Moedas guardadas", str(GameState.coins), UIKit.COL_GOLD)
	_add_result_stat("Dica de luta", "Segure a defesa e ataque nas aberturas.", UIKit.COL_MUTED)
	_result_note.text = "Seu progresso está salvo. Você pode tentar de novo agora ou visitar a LOJA pelo menu."
	_add_result_buttons("TENTAR DE NOVO", UIKit.COL_ACCENT, _on_retry_stage, "VOLTAR AO MENU", _on_result_menu)


func _on_next_stage() -> void:
	if _leaving:
		return
	_result_layer.visible = false
	_result_showing = false
	await begin_stage()


func _on_retry_stage() -> void:
	if _leaving:
		return
	_result_layer.visible = false
	_result_showing = false
	await begin_stage()


func _on_result_menu() -> void:
	SaveManager.save_game()
	_exit_to_menu()


# ---------------------------------------------------------------------------
# Pausa e configurações
# ---------------------------------------------------------------------------

func _stage_info() -> String:
	if _data == null:
		return "Luta em andamento."
	if _data.is_final_boss:
		return "Chefão final  ·  Boletim Escolar  ·  Nível %d" % _data.ai_level
	return "Matéria %d de 10  ·  %s  ·  Nível %d" % [GameState.current_boss_index + 1, _data.display_name, _data.ai_level]


func _open_pause() -> void:
	if _paused_by_menu or _result_showing:
		return
	_paused_by_menu = true
	get_tree().paused = true
	_pause_menu.call("open", _stage_info())
	AudioManager.play_sfx("ui")


func _resume_from_pause() -> void:
	_paused_by_menu = false
	_pause_menu.call("close")
	get_tree().paused = false
	AudioManager.play_sfx("ui")


func _open_settings_from_pause() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		return
	_pause_menu.visible = false
	_settings_overlay = load(SETTINGS_SCENE).instantiate() as CanvasLayer
	add_child(_settings_overlay)
	_settings_overlay.connect("closed", _on_settings_closed_from_pause)


func _on_settings_closed_from_pause() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_free_node(_settings_overlay)
	_settings_overlay = null
	if _leaving or not _paused_by_menu:
		return
	_pause_menu.call("open", _stage_info())


func _exit_to_menu_from_pause() -> void:
	SaveManager.save_game()
	_exit_to_menu()


func _exit_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	_stage_active = false
	_round_over = false
	_intro_running = false
	_cutscene_running = false
	_paused_by_menu = false
	_result_showing = false
	_result_layer.visible = false
	if _pause_menu != null and is_instance_valid(_pause_menu):
		_pause_menu.call("close")
	_fix_tree_pause_off()
	_hud.visible = false
	exit_to_menu_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or _intro_running or _cutscene_running or _round_over or _result_showing:
		return
	if not _stage_active or _paused_by_menu:
		return
	if get_tree().get_first_node_in_group("modal_overlay") != null:
		return
	# Durante a luta, só a ação "pause" abre a pausa (crouch no gamepad usa o botão B).
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_open_pause()
