extends Node
## Teste de fluxo completo (headless):
## menu principal -> seleção de saves -> luta (cutscene de entrada, cutscene de especial,
## pausa, configurações, vitória com 2 barras, próxima etapa, derrota) -> loja ->
## configurações (abas e remapeamento) -> exclusão de save com confirmação.
## Faz backup dos saves e do settings.cfg reais e restaura tudo no final.

var _failures: int = 0
var _main: Node = null
var _saves_backup: Dictionary = {}
var _settings_backup: String = ""
var _settings_existed: bool = false

const TEST_SLOT := 2


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK: ", msg)
	else:
		_failures += 1
		print("  FALHOU: ", msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _frames(n: int = 2) -> void:
	for i in range(n):
		await get_tree().process_frame


func _wait_until(cond: Callable, max_sec: float = 4.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()):
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > int(max_sec * 1000.0):
			return false
	return true


func _send_key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = keycode as Key
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventKey.new()
	up.keycode = keycode as Key
	up.physical_keycode = keycode as Key
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)


func _send_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)


func _backup() -> void:
	for slot in range(SaveManager.SLOT_COUNT):
		var p := SaveManager.slot_path(slot)
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			_saves_backup[slot] = f.get_as_text()
			f.close()
	if FileAccess.file_exists(SaveManager.SETTINGS_PATH):
		_settings_existed = true
		var f2 := FileAccess.open(SaveManager.SETTINGS_PATH, FileAccess.READ)
		_settings_backup = f2.get_as_text()
		f2.close()


func _restore() -> void:
	DirAccess.make_dir_recursive_absolute(SaveManager.SAVE_DIR)
	for slot in range(SaveManager.SLOT_COUNT):
		var p := SaveManager.slot_path(slot)
		if _saves_backup.has(slot):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(str(_saves_backup[slot]))
			f.close()
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if _settings_existed:
		var f2 := FileAccess.open(SaveManager.SETTINGS_PATH, FileAccess.WRITE)
		f2.store_string(_settings_backup)
		f2.close()
	elif FileAccess.file_exists(SaveManager.SETTINGS_PATH):
		DirAccess.remove_absolute(SaveManager.SETTINGS_PATH)
	SaveManager.load_settings()
	SaveManager.apply_controls_to_input()
	AudioManager.apply_volumes(SaveManager.master_volume, SaveManager.music_volume, SaveManager.sfx_volume)


func _ready() -> void:
	InputManager.ensure_defaults()
	SaveManager.apply_controls_to_input()
	_backup()
	for slot in range(SaveManager.SLOT_COUNT):
		SaveManager.delete_slot(slot)
	GameState.clear_session()

	# ---- Recursos de todas as etapas ----
	print("[1] Recursos das 11 etapas")
	for boss_id in GameData.BOSS_ORDER:
		var data: BossData = GameData.boss_data(boss_id)
		_check(data != null, "BossData de %s" % boss_id)
		if data == null:
			continue
		_check(ResourceLoader.exists(data.arena_scene_path), "arena de %s (%s)" % [boss_id, data.arena_scene_path])
		_check(ResourceLoader.exists("res://scenes/characters/bosses/%s.tscn" % boss_id), "cena do boss %s" % boss_id)
		_check(data.texture_path != "" and ResourceLoader.exists(data.texture_path), "sprite de %s" % boss_id)
	_check(ResourceDataCount() == 5, "5 upgrades no catálogo")

	# ---- Menu principal ----
	print("[2] Menu principal")
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	_main = main_scene.instantiate()
	add_child(_main)
	await _frames(3)
	_check(_main.get("_current_screen") != null and _main.get("_current_screen").name == "MainMenu", "menu principal aberto na cena principal")
	var menu: Control = _main.get("_current_screen")
	_check(menu.get("_continue_button") != null and menu.get("_continue_button").disabled, "CONTINUAR desabilitado sem saves")

	# ---- Novo jogo pelo menu ----
	print("[3] Novo jogo + cutscene de entrada")
	_main.call("_open_save_select", "new")
	await _frames(3)
	_check(_main.get("_current_screen").name == "SaveSelect", "tela de seleção de saves (modo new)")
	var sel: Control = _main.get("_current_screen")
	_check(sel.get("mode") == "new", "modo new aplicado antes do _ready")
	_check(sel.get("_cards").get_child_count() == 3, "3 cartões de save")
	_main.call("_on_slot_chosen", TEST_SLOT, "new")
	await _wait(0.45)
	var game: Node = _main.get("_game")
	_check(game != null, "Game instanciado")
	_check(GameState.current_slot == TEST_SLOT, "sessão criada no slot de teste")
	_check(FileAccess.file_exists(SaveManager.slot_path(TEST_SLOT)), "save inicial gravado")
	var intro: CanvasLayer = game.get("_boss_intro")
	_check(intro.visible, "cutscene de entrada visível")
	_check(get_tree().paused, "árvore pausada durante a cutscene de entrada")
	_check(get_tree().get_first_node_in_group("modal_overlay") != null, "cutscene no grupo modal_overlay")
	# Espera o botão PULAR armar (0,22 s de cutscene).
	await _wait_until(func() -> bool: return intro.visible and float(intro.get("_elapsed")) >= 0.3)
	await _send_key(KEY_ENTER)
	await _wait_until(func() -> bool: return not intro.visible and not get_tree().paused)
	await _wait(0.1)
	var gustavo: Gustavo = game.get("_gustavo")
	var boss: BossBase = game.get("_boss")
	_check(not intro.visible, "cutscene de entrada pulada com ENTER")
	_check(not get_tree().paused, "árvore despausada depois da cutscene")
	_check(game.get("_stage_active") == true, "luta liberada")
	_check(gustavo.input_enabled and boss.ai_enabled and boss.input_enabled, "controles e IA liberados")
	_check(boss.name == "Matematica" or boss.boss_data.id == "matematica", "primeiro boss é Matemática")
	_check(boss.total_lives == 2 and boss.remaining_lives == 2, "boss com 2 barras")
	_check(gustavo.max_health == GameState.player_max_health(), "vida do Gustavo ajustada pelo nível")

	# ---- Cutscene de especial (Barrigada) + commit ----
	print("[4] Cutscene de especial (Barrigada) e execução")
	boss.ai_enabled = false
	boss.input_enabled = false
	gustavo.global_position = Vector2(500, 560)
	boss.global_position = Vector2(610, 560)
	gustavo.facing = 1
	await get_tree().physics_frame
	gustavo._pending_cutscene = {}
	var played: bool = gustavo._try_slot("special", false, false)
	await _frames(2)
	var special_cut: CanvasLayer = game.get("_special_cutscene")
	_check(played, "_try_slot(special) aceitou a Barrigada")
	_check(special_cut.visible, "cutscene curta do especial visível")
	_check(get_tree().paused, "árvore pausada durante o especial")
	await _wait_until(func() -> bool: return float(special_cut.get("_elapsed")) >= 0.25)
	await _send_key(KEY_SPACE)
	await _wait_until(func() -> bool: return not special_cut.visible and not get_tree().paused)
	_check(not special_cut.visible, "cutscene do especial pulada")
	_check(not get_tree().paused, "árvore despausada após o especial")
	_check(gustavo.state_machine.current_state in ["especial", "ataque"], "golpe executou após a cutscene (estado=%s)" % gustavo.state_machine.current_state)
	await _wait(1.6)

	# ---- Pausa + configurações ----
	print("[5] Pausa e configurações")
	await _send_action("pause")
	await _wait(0.1)
	var pause_menu: CanvasLayer = game.get("_pause_menu")
	_check(get_tree().paused, "pausa congela a árvore")
	_check(pause_menu.visible, "menu de pausa visível")
	await _wait(0.25)
	await _send_action("pause")
	await _wait(0.1)
	_check(not pause_menu.visible and not get_tree().paused, "pausa fecha com pause novamente")
	await _send_action("pause")
	await _wait(0.3)
	# A abertura é feita pelo sinal settings_requested do PauseMenu.
	pause_menu.emit_signal("settings_requested")
	await _frames(3)
	var overlay: CanvasLayer = game.get("_settings_overlay")
	_check(overlay != null, "configurações abertas a partir da pausa")
	_check(not pause_menu.visible, "menu de pausa escondido atrás das configurações")
	if overlay != null:
		overlay.call("_select_tab", 1)
		await _frames(2)
		overlay.call("_select_tab", 2)
		await _frames(2)
		_check(overlay.get("_tab_buttons").size() == 3, "3 abas nas configurações")
		overlay.call("_close")
		await _frames(3)
	_check(get_tree().paused, "jogo continua pausado ao fechar configurações")
	_check(pause_menu.visible, "menu de pausa volta depois das configurações")
	await _wait(0.25)
	await _send_action("pause")
	await _wait(0.15)
	_check(not get_tree().paused and not pause_menu.visible, "jogo retomado")

	# ---- Vitória com 2 barras ----
	print("[6] Vitória sobre Matemática (2 barras) e progressão")
	boss.ai_enabled = false
	boss.input_enabled = false
	var hp0: float = boss.current_health
	boss._handle_zero_health(null, null, {}, 1)
	await _wait(0.15)
	_check(boss.remaining_lives == 1, "primeira barra zerou -> resta 1 barra")
	await _wait(1.6)
	_check(boss.current_health == boss.max_health, "segunda barra recomeça cheia")
	boss.ai_enabled = false
	boss.input_enabled = false
	boss._handle_zero_health(null, null, {}, 1)
	await _wait(2.3)
	var result_layer: CanvasLayer = game.get("_result_layer")
	_check(boss.knocked_out, "boss nocauteado")
	_check(result_layer.visible, "overlay de vitória visível")
	_check(result_layer.can_process() and (game.get("_result_buttons") as Control).can_process(), "overlay de resultado processa entrada com a árvore pausada")
	var reward: Dictionary = GameState.last_reward
	_check(reward.get("accepted", false) == true, "recompensa registrada")
	_check(GameState.current_boss_index == 1, "próximo boss liberado (índice 1)")
	_check(GameState.player_level == 2, "Gustavo subiu para o nível 2")
	var saved := SaveManager.load_slot(TEST_SLOT)
	_check(saved != null and saved.current_boss_index == 1 and saved.player_level == 2, "save automático gravado com fase e nível")
	_check(str(game.get("_result_title").text).find("MATEMÁTICA") >= 0, "título de vitória mostra a matéria derrotada")
	# Próximo desafio.
	game.call("_on_next_stage")
	await _wait_until(func() -> bool: return intro.visible and float(intro.get("_elapsed")) >= 0.3)
	var intro2: CanvasLayer = game.get("_boss_intro")
	_check(intro2.visible and get_tree().paused, "cutscene de entrada do próximo boss")
	await _send_key(KEY_ESCAPE)
	await _wait_until(func() -> bool: return not intro2.visible and not get_tree().paused)
	_check(not intro2.visible and not get_tree().paused, "próxima etapa liberada")
	var game2: Node = _main.get("_game")
	_check(game2 != null and game2 == game, "mesmo Game continua para a próxima etapa")
	var boss2: BossBase = game.get("_boss")
	_check(boss2 != null and boss2.boss_data.id == "portugues", "próximo boss carregado: Português")
	_check(game.get("_hud").visible, "HUD visível na nova etapa")

	# ---- Derrota ----
	print("[7] Derrota e retorno ao menu")
	var gustavo2: Gustavo = game.get("_gustavo")
	boss2.ai_enabled = false
	boss2.input_enabled = false
	_gustavo_defeat(gustavo2)
	await _wait(2.3)
	_check((game.get("_result_layer") as CanvasLayer).visible, "overlay de derrota visível")
	_check(str(game.get("_result_title").text).find("DERROTADO") >= 0, "título de derrota correto")
	game.call("_on_result_menu")
	await _wait(0.4)
	_check(_main.get("_game") == null, "Game encerrado ao voltar ao menu")
	_check(_main.get("_current_screen").name == "MainMenu", "voltou ao menu principal")
	_check(not get_tree().paused, "árvore despausada no menu")
	_check(GameState.current_boss_index == 1, "derrota não perde progresso")

	# ---- Loja ----
	print("[8] Loja e upgrades")
	_main.call("_open_save_select", "shop")
	await _frames(3)
	_check(_main.get("_current_screen").name == "SaveSelect", "seleção de saves no modo loja")
	_main.call("_on_slot_chosen", TEST_SLOT, "shop")
	await _frames(4)
	_check(_main.get("_current_screen") != null and _main.get("_current_screen").name == "Shop", "loja aberta")
	var shop: Control = _main.get("_current_screen")
	GameState.coins = 5000
	shop.call("_refresh")
	await _frames(1)
	var coins_before: int = GameState.coins
	shop.call("_on_buy", "hamburguer")
	await _frames(2)
	var hb: UpgradeData = GameData.upgrade("hamburguer")
	_check(GameState.upgrades.is_bought("hamburguer") and GameState.upgrades.is_equipped("hamburguer"), "Hambúrguer comprado e equipado")
	_check(GameState.coins == coins_before - hb.price, "moedas descontadas (%d -> %d)" % [coins_before, GameState.coins])
	var saved_shop := SaveManager.load_slot(TEST_SLOT)
	_check(saved_shop != null and saved_shop.upgrades_equipped.get("special", "") == "hamburguer", "equipamento salvo automaticamente")
	shop.call("_on_buy", "suor_laser")
	shop.call("_on_buy", "disparada")
	shop.call("_on_buy", "golpe_lagado")
	shop.call("_on_buy", "pombo_medico")
	await _frames(2)
	_check(GameState.upgrades.bought.size() == 5, "todos os 5 upgrades comprados")
	shop.call("_on_toggle", "hamburguer")
	await _frames(2)
	_check(not GameState.upgrades.is_equipped("hamburguer"), "desequipar devolve o golpe base")
	shop.call("_on_toggle", "hamburguer")
	await _frames(1)
	shop.call("_unhandled_input", _cancel_event())
	await _frames(3)
	_check(_main.get("_current_screen").name == "MainMenu", "voltar da loja para o menu")
	# Saves comprados persistem ao recarregar.
	_check(SaveManager.load_into_game(TEST_SLOT), "carregar save da loja")
	_check(GameState.upgrades.is_equipped("golpe_lagado") and GameState.upgrades.is_bought("pombo_medico"), "upgrades persistem no save")

	# ---- Configurações pelo menu: remapeamento e abas ----
	print("[9] Configurações pelo menu e remapeamento")
	_main.call("_open_settings_menu")
	await _frames(3)
	var settings: CanvasLayer = _main.get("_settings_overlay")
	_check(settings != null, "configurações abertas pelo menu")
	if settings != null:
		_check(get_tree().get_first_node_in_group("modal_overlay") == settings, "configurações no grupo modal_overlay")
		settings.call("_select_tab", 1)
		await _frames(2)
		SaveManager.set_audio_volume("music", 0.5)
		_check(absf(SaveManager.music_volume - 0.5) < 0.001, "volume de música alterado")
		settings.call("_select_tab", 0)
		await _frames(2)
		# Captura de remapeamento: pula com F e depois restaura os padrões.
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_P
		ev.keycode = KEY_P
		ev.pressed = true
		settings.call("_begin_capture", "jump", "key")
		await _frames(1)
		_check(settings.get("_capture_overlay").visible, "overlay de captura visível")
		settings.call("_finish_capture", ev)
		await _frames(2)
		_check(InputManager.describe_current("jump", "key") == "P", "remapeamento aplicado no InputMap (Pular = P)")
		_check(FileAccess.file_exists(SaveManager.SETTINGS_PATH), "settings.cfg gravado")
		SaveManager.load_settings()
		SaveManager.apply_controls_to_input()
		_check(InputManager.describe_current("jump", "key") == "P", "remapeamento persiste após recarregar settings.cfg")
		settings.call("_on_reset_controls")
		await _frames(2)
		_check(InputManager.describe_current("jump", "key") == "W", "controles restaurados para o padrão")
		settings.call("_select_tab", 2)
		await _frames(2)
		settings.call("_close")
		await _frames(4)
	_check(_main.get("_settings_overlay") == null, "configurações fechadas")
	_check(_main.get("_current_screen").name == "MainMenu", "menu reconstruído e ativo")

	# ---- Excluir save com confirmação ----
	print("[10] Excluir save com confirmação")
	_main.call("_open_save_select", "continue")
	await _frames(3)
	var sel2: Control = _main.get("_current_screen")
	_check(sel2.name == "SaveSelect", "seleção de saves no modo continuar")
	sel2.call("_on_delete_pressed", TEST_SLOT)
	await _frames(2)
	_check(FileAccess.file_exists(SaveManager.slot_path(TEST_SLOT)), "save ainda existe antes de confirmar")
	sel2.call("_on_confirmed")
	await _frames(2)
	_check(not FileAccess.file_exists(SaveManager.slot_path(TEST_SLOT)), "save excluído após confirmação")
	_check(GameState.current_slot == -1, "sessão limpa ao excluir o save ativo")
	_main.call("show_main_menu")
	await _frames(3)
	_check(_main.get("_current_screen").name == "MainMenu", "menu principal após exclusão")

	# ---- Finalização ----
	if _main != null and is_instance_valid(_main):
		remove_child(_main)
		_main.queue_free()
	_restore()
	GameState.clear_session()
	get_tree().paused = false
	await _frames(2)
	print("UI_FLOW_TEST failures=", _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func ResourceDataCount() -> int:
	return GameData.get_all_upgrades().size()


func _cancel_event() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	return ev


func _gustavo_defeat(g: Gustavo) -> void:
	g._handle_zero_health(null, null, {}, -1)
