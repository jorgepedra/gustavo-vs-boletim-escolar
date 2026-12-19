extends Node
## Teste de cutscenes e upgrades em jogo (headless):
## - Boletim Escolar: cutscene longa NÃO pulada (absorção + transformação) e chefe final com 20 golpes;
## - cutscene de especial NÃO pulada (Barrigada);
## - os 5 upgrades equipados: cutscene pulável, recarga, efeitos e fila do Golpe Lagado.
## Faz backup dos saves/settings reais e restaura no final.

var _failures: int = 0
var _game: Node = null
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


func _wait_until(cond: Callable, max_sec: float = 5.0) -> bool:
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
		DirAccess.remove_absolute(SettingsPath())
	SaveManager.load_settings()
	SaveManager.apply_controls_to_input()


func SettingsPath() -> String:
	return SaveManager.SETTINGS_PATH


func _ready() -> void:
	InputManager.ensure_defaults()
	SaveManager.apply_controls_to_input()
	_backup()
	for slot in range(SaveManager.SLOT_COUNT):
		SaveManager.delete_slot(slot)
	GameState.clear_session()
	GameState.start_new_game(TEST_SLOT)
	GameState.current_boss_index = 10
	SaveManager.save_game()

	print("[1] Cutscene longa do Boletim Escolar (não pulada)")
	var game_scene := load("res://scenes/game.tscn") as PackedScene
	_game = game_scene.instantiate()
	add_child(_game)
	_game.call("begin_stage")
	var bol: CanvasLayer = _game.get("_boletim_cutscene")
	var intro: CanvasLayer = _game.get("_boss_intro")
	await _wait_until(func() -> bool: return bol.visible, 3.0)
	_check(bol.visible, "cutscene do Boletim visível")
	_check(not intro.visible, "cutscene comum não aparece no Boletim")
	_check(get_tree().paused, "árvore pausada na cutscene do Boletim")
	_check(get_tree().get_first_node_in_group("modal_overlay") == bol, "cutscene do Boletim no grupo modal_overlay")
	_check(bol.get("_tiles").size() == 10, "10 emblemas das matérias criados")
	# Espera a absorção e a transformação acontecerem naturalmente.
	var transformed: bool = await _wait_until(func() -> bool: return bool(bol.get("_transformed")), 7.5)
	_check(transformed, "transformação do Boletim aconteceu (4,6 s)")
	await _wait(0.5)
	_check(bol.visible, "cutscene ainda visível após a transformação")
	_check(int(bol.get("_absorbed_count")) == 10, "10 matérias absorvidas (contador=%s)" % str(bol.get("_absorbed_count")))
	var finished: bool = await _wait_until(func() -> bool: return not bol.visible and not get_tree().paused, 4.0)
	_check(finished, "cutscene do Boletim termina sozinha (8,3 s)")
	await _frames(3)
	var gustavo: Gustavo = _game.get("_gustavo")
	var boss: BossBase = _game.get("_boss")
	_check(_game.get("_stage_active") == true, "luta contra o Boletim liberada")
	_check(gustavo.input_enabled and boss.ai_enabled, "controles e IA liberados após a cutscene")
	_check(boss.boss_data.id == "boletim" and boss.boss_data.is_final_boss, "chefe final carregado")
	_check(boss.remaining_lives == 2 and boss.total_lives == 2, "Boletim tem 2 barras de vida")
	_check(boss._own_attacks.size() == 20, "Boletim usa os 20 golpes próprios das 10 matérias (%d)" % boss._own_attacks.size())
	_check(_game.get("_hud").visible, "HUD visível")
	_check(AudioManager.current_music == "boss", "música de chefe final tocando")

	# Boss passivo e resistente para os testes de golpes.
	boss.ai_enabled = false
	boss.input_enabled = false
	boss.max_health = 99999.0
	boss.current_health = 99999.0
	gustavo.max_health = 9999.0
	gustavo.current_health = 9999.0

	print("[2] Cutscene de especial natural (Barrigada)")
	var special: CanvasLayer = _game.get("_special_cutscene")
	await _place(gustavo, boss)
	gustavo._pending_cutscene = {}
	var started: bool = gustavo._try_slot("special", false, false)
	await _frames(2)
	_check(started and special.visible, "cutscene da Barrigada iniciada")
	_check(get_tree().paused, "árvore pausada na cutscene da Barrigada")
	var sp_finished: bool = await _wait_until(func() -> bool: return not special.visible and not get_tree().paused, 4.0)
	_check(sp_finished, "cutscene curta termina sozinha (1,45 s)")
	await _frames(2)
	_check(gustavo.state_machine.current_state in ["especial", "ataque"], "Barrigada executou após a cutscene natural (estado=%s)" % gustavo.state_machine.current_state)
	await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 5.0)
	await _wait(0.2)

	print("[3] Os 5 upgrades em jogo")
	GameState.coins = 9999
	for id in GameData.UPGRADE_IDS:
		var ok_buy: bool = GameState.purchase_upgrade(id)
		if not ok_buy:
			print("    aviso: falha ao comprar ", id)
	await _frames(2)
	_check(GameState.upgrades.equipped_count() == 5, "5 upgrades equipados")
	_check(GameState.upgrades.get_equipped_id("light") == "golpe_lagado", "Normal -> Golpe Lagado")
	_check(GameState.upgrades.get_equipped_id("heavy") == "suor_laser", "Pesado -> Suor Laser")
	_check(GameState.upgrades.get_equipped_id("crouch_light") == "pombo_medico", "Normal + agachado -> Pombo Médico")
	_check(GameState.upgrades.get_equipped_id("crouch_heavy") == "disparada", "Pesado + agachado -> Disparada")
	_check(GameState.upgrades.get_equipped_id("special") == "hamburguer", "Normal + Pesado -> Hambúrguer")

	# 3.1 Hambúrguer
	await _place(gustavo, boss)
	var ok: bool = gustavo._try_slot("special", false, false)
	await _wait_until(func() -> bool: return special.visible)
	_check(ok and special.visible and get_tree().paused, "cutscene do Hambúrguer")
	await _skip_special(special)
	# O efeito do Hambúrguer liga no gatilho do golpe (pouco depois do commit).
	await _wait_until(func() -> bool: return gustavo.get_upgrade_active("special") > 0.0, 1.0)
	_check(gustavo.get_upgrade_active("special") > 8.5, "Hambúrguer: invulnerável por 10 s ativo (%.1f s)" % gustavo.get_upgrade_active("special"))
	_check(gustavo.is_on_cooldown("hamburguer"), "Hambúrguer: recarga de 15 s iniciada")
	var blocked: bool = gustavo._try_slot("special", false, false)
	_check(not blocked, "Hambúrguer: recarga bloqueia novo uso")
	await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 3.0)

	# 3.2 Suor Laser
	await _place(gustavo, boss)
	ok = gustavo._try_slot("heavy", false, false)
	await _wait_until(func() -> bool: return special.visible)
	_check(ok and special.visible, "cutscene do Suor Laser")
	await _skip_special(special)
	await _frames(2)
	_check(gustavo.is_on_cooldown("suor_laser"), "Suor Laser: recarga de 10 s iniciada")
	var proj_parent: Node = _game.get("_arena").get_projectile_parent()
	var has_proj: bool = await _wait_until(func() -> bool: return proj_parent != null and proj_parent.get_child_count() > 0, 1.5)
	_check(has_proj, "Suor Laser: projétil(éis) criado(s) (Area2D)")
	await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 4.0)
	await _wait(0.2)
	await _place(gustavo, boss)
	blocked = gustavo._try_slot("heavy", false, false)
	_check(not blocked, "Suor Laser: recarga bloqueia novo uso")

	# 3.3 Disparada
	await _place(gustavo, boss)
	ok = gustavo._try_slot("crouch_heavy", false, false)
	await _wait_until(func() -> bool: return special.visible)
	_check(ok and special.visible, "cutscene da Disparada")
	await _skip_special(special)
	await _frames(2)
	_check(gustavo.is_on_cooldown("disparada"), "Disparada: recarga de 30 s iniciada")
	await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 4.0)
	await _wait(0.2)

	# 3.4 Pombo Médico
	await _place(gustavo, boss)
	ok = gustavo._try_slot("crouch_light", false, false)
	await _wait_until(func() -> bool: return special.visible)
	_check(ok and special.visible, "cutscene do Pombo Médico")
	await _skip_special(special)
	await _wait_until(func() -> bool: return gustavo.get_upgrade_active("crouch_light") > 0.0, 1.0)
	_check(gustavo.get_upgrade_active("crouch_light") > 8.5, "Pombo Médico: cura ativa por 10 s (%.1f s)" % gustavo.get_upgrade_active("crouch_light"))
	_check(gustavo.is_on_cooldown("pombo_medico"), "Pombo Médico: recarga de 30 s iniciada")
	var hp_before: float = gustavo.current_health - 50.0
	gustavo.current_health = hp_before
	await _wait(0.8)
	_check(gustavo.current_health > hp_before, "Pombo Médico: vida aumentou (%.1f -> %.1f)" % [hp_before, gustavo.current_health])
	await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 3.0)

	# 3.5 Golpe Lagado
	await _place(gustavo, boss)
	gustavo._pending_cutscene = {}
	ok = gustavo._try_slot("light", false, false)
	await _wait_until(func() -> bool: return special.visible)
	_check(ok and special.visible, "cutscene do Golpe Lagado")
	await _skip_special(special)
	await _frames(3)
	_check(gustavo.is_lag_casting(), "Golpe Lagado: parado por 2 s (lag casting ativo)")
	_check(gustavo.is_on_cooldown("golpe_lagado"), "Golpe Lagado: recarga de 1 min iniciada")
	var remaining_cd: float = gustavo.get_cooldown_remaining("golpe_lagado")
	_check(remaining_cd > 55.0 and remaining_cd <= 60.0, "Golpe Lagado: recarga perto de 60 s (%.1f s)" % remaining_cd)
	# Durante o lag, os comandos entram na fila (o próprio Golpe Lagado não conta).
	gustavo._on_attack_button("heavy")
	await _frames(2)
	gustavo._on_attack_button("light")
	await _frames(2)
	var queue: Array = gustavo.get_lag_queue()
	_check(queue.size() >= 1, "Golpe Lagado: comandos entraram na fila (%s)" % str(queue))
	# Não pode cancelar: continua no estado especial até o fim dos 2 s.
	_check(gustavo.state_machine.current_state == "especial", "Golpe Lagado: não cancelou durante a captura")
	await _wait(2.35)
	_check(not gustavo.is_lag_casting(), "Golpe Lagado: captura terminou após 2 s")
	var executed: bool = await _wait_until(func() -> bool: return gustavo.is_neutral() and boss.is_neutral(), 5.0)
	_check(executed, "Golpe Lagado: fila executada e Gustavo voltou ao neutro")
	await _frames(2)

	# Finalização: fecha o jogo sem derrotar o Boletim e restaura os dados reais.
	_game.call("_exit_to_menu")
	await _frames(2)
	if _game != null and is_instance_valid(_game):
		remove_child(_game)
		_game.queue_free()
	_game = null
	get_tree().paused = false
	_restore()
	GameState.clear_session()
	await _frames(2)
	print("CUTSCENE_TEST failures=", _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _place(gustavo: Gustavo, boss: BossBase) -> void:
	gustavo.global_position = Vector2(430, 560)
	boss.global_position = Vector2(590, 560)
	gustavo.velocity = Vector2.ZERO
	boss.velocity = Vector2.ZERO
	gustavo.facing = 1
	boss.facing = -1
	if not boss.knocked_out and boss.is_neutral():
		pass
	await get_tree().physics_frame
	await get_tree().physics_frame


func _skip_special(special: CanvasLayer) -> void:
	await _wait_until(func() -> bool: return float(special.get("_elapsed")) >= 0.22, 2.0)
	await _send_key(KEY_ENTER)
	await _wait_until(func() -> bool: return not special.visible and not get_tree().paused, 2.0)
	await _frames(1)
