extends Node
## Teste de fumaça do núcleo: carrega cenas herdadas, posiciona lutadores,
## executa um golpe básico e verifica dano/estado.

var _failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK: ", msg)
	else:
		_failures += 1
		print("  FALHOU: ", msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _ready() -> void:
	InputManager.ensure_defaults()
	GameState.start_new_game(2)
	SaveManager.delete_slot(2)

	var arena = load("res://scenes/arenas/arena_matematica.tscn").instantiate()
	add_child(arena)
	await get_tree().process_frame
	_check(arena.boss_id == "matematica", "arena herdada carregou com boss_id")
	_check(arena.get_node_or_null("ParallaxBackground/FarLayer/Background") != null, "ParallaxBackground/FarLayer presente")
	var bg: Sprite2D = arena.get_node("ParallaxBackground/FarLayer/Background")
	_check(bg.texture != null, "textura de fundo carregada")
	_check(arena.get_bounds() == Vector2(90, 1190), "limites laterais da arena")

	var gustavo = load("res://scenes/characters/gustavo.tscn").instantiate()
	add_child(gustavo)
	var boss = load("res://scenes/characters/bosses/matematica.tscn").instantiate()
	add_child(boss)
	gustavo.global_position = Vector2(420, 560)
	boss.global_position = Vector2(520, 560)
	gustavo.arena = arena
	boss.arena = arena
	gustavo.opponent = boss
	boss.opponent = gustavo
	boss.ai_enabled = false
	await _wait(0.2)

	_check(gustavo.state_machine.current_state == "idle", "Gustavo inicia em idle")
	_check(boss.state_machine.current_state == "idle", "Boss inicia em idle")
	_check(boss.total_lives == 2 and boss.remaining_lives == 2, "Boss tem 2 barras de vida")
	_check(gustavo.sprite.texture != null, "Sprite do Gustavo carregado")
	_check(boss.sprite.texture != null, "Sprite do boss carregado")
	_check(gustavo.anim.has_animation("atk_barrigada"), "Animação da Barrigada registrada")
	_check(boss.anim.has_animation("atk_math_equacao"), "Animação do ataque próprio registrada")

	# Golpe básico: Jab.
	var hp_before: float = boss.current_health
	var ok: bool = gustavo.execute_attack("light", GameData.base_attack("light"))
	_check(ok, "execute_attack iniciou o Jab")
	await _wait(0.1)
	_check(gustavo.state_machine.current_state == "ataque", "Gustavo está no estado ataque")
	await _wait(0.45)
	print("  boss hp: ", hp_before, " -> ", boss.current_health, " estado: ", boss.state_machine.current_state)
	_check(boss.current_health < hp_before, "Jab causou dano no boss")
	_check(gustavo.state_machine.current_state == "idle", "Gustavo voltou para idle")

	# Barrigada: deve agarrar, levar até o limite e causar dano alto.
	await _wait(0.7)
	boss.current_health = 58.0
	boss.remaining_lives = 2
	boss.knocked_out = false
	boss.state_machine.transition_to("idle", {}, true)
	gustavo.global_position = Vector2(500, 560)
	boss.global_position = Vector2(610, 560)
	gustavo.facing = 1
	await get_tree().physics_frame
	var hp2: float = boss.current_health
	gustavo._pending_cutscene = {}
	gustavo._execute_slot("special", GameData.base_attack("special"), "", false, false)
	await _wait(1.2)
	print("  após Barrigada: boss x=", boss.global_position.x, " hp=", hp2, " -> ", boss.current_health, " lives=", boss.remaining_lives, " estado=", boss.state_machine.current_state)
	_check(boss.global_position.x > 1100.0, "Barrigada arremessou o boss até o limite da arena")
	_check(boss.current_health < hp2, "Barrigada causou dano")
	await _wait(1.5)
	_check(gustavo.state_machine.current_state == "idle", "Gustavo voltou ao idle depois da Barrigada")

	print("CORE_TEST failures=", _failures)
	GameState.clear_session()
	get_tree().quit(1 if _failures > 0 else 0)
