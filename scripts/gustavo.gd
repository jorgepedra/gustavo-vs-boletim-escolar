class_name Gustavo
extends Fighter
## Protagonista Gustavo.
##
## Entradas (InputMap):
##   Normal .............. attack_light
##   Pesado .............. attack_heavy
##   Normal + agachado ... attack_light + crouch
##   Pesado + agachado ... attack_heavy + crouch
##   Normal + pesado ..... attack_light + attack_heavy (juntos)
##
## Upgrades equipados substituem o golpe do slot correspondente:
##   light -> Golpe Lagado | heavy -> Suor Laser | crouch_light -> Pombo Médico
##   crouch_heavy -> Disparada | special -> Hambúrguer
##
## Golpes especiais e upgrades pedem uma cutscene ao Game (sinal cutscene_requested).
## O Game pausa a luta, mostra a cutscene e chama commit_special_execution().

signal cutscene_requested(slot: String, data: AttackData, upgrade_id: String)
signal lag_queue_changed(queue: Array, pending_light: bool)
signal upgrade_used(upgrade_id: String, slot: String)
signal action_denied(upgrade_id: String)

const CHORD_WINDOW := 0.16
const MAX_LAG_QUEUE := 12
const SLOT_ORDER := ["light", "heavy", "crouch_light", "crouch_heavy", "special"]

# Recargas (Timer) por id de upgrade.
var cooldown_timers: Dictionary = {}

# Cutscene pendente e fila do Golpe Lagado.
var _pending_cutscene: Dictionary = {}
var _lag_casting: bool = false
var _lag_queue: Array[String] = []
var _lag_sequence_active: bool = false
var _lag_pending_light_time: float = -1.0
var _button_press_times: Dictionary = {"light": -99.0, "heavy": -99.0}
var _sweat_shot_index: int = 0

# Buffs ativos.
var _hamburger_time_left: float = 0.0
var _pigeon_time_left: float = 0.0
var _pigeon_heal_rate: float = 3.5
var _pigeon_pool: float = 0.0
var _pigeon_node: Node = null
var _pigeon_tick: float = 0.0

# Barrigada.
var _barrigada_target: Fighter = null
var _barrigada_data: AttackData = null
var _barrigada_dir: int = 1
var _barrigada_phase: int = 0
var _barrigada_tween: Tween = null


func _ready() -> void:
	team = "player"
	fighter_name = "Gustavo"
	total_lives = 1
	default_totals()
	super._ready()
	_create_cooldown_timers()


func default_totals() -> void:
	# Vida inicial; o Game ajusta pelo nível antes de cada luta.
	if max_health <= 0.0:
		max_health = 100.0
	if move_speed <= 0.0:
		move_speed = 335.0


## Aplica a vida extra por nível (o Game chama antes de cada luta).
func apply_level_stats(level: int) -> void:
	max_health = 100.0 + float(maxi(0, level - 1)) * 6.0
	current_health = max_health
	health_changed.emit(current_health, max_health)


func _get_known_attacks() -> Array[AttackData]:
	var list: Array[AttackData] = []
	for data in GameData.get_base_attacks():
		list.append(data)
	for id in GameData.UPGRADE_IDS:
		var upgrade: UpgradeData = GameData.upgrade(id)
		if upgrade != null and upgrade.attack != null:
			list.append(upgrade.attack)
	return list


func _create_cooldown_timers() -> void:
	cooldown_timers.clear()
	for id in GameData.UPGRADE_IDS:
		var upgrade: UpgradeData = GameData.upgrade(id)
		if upgrade == null or upgrade.cooldown <= 0.0:
			continue
		var timer := Timer.new()
		timer.name = "Cooldown_" + id
		timer.one_shot = true
		timer.wait_time = upgrade.cooldown
		add_child(timer)
		cooldown_timers[id] = timer


# ---------------------------------------------------------------------------
# Entrada
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or knocked_out or state_machine == null:
		return
	if event.is_action_pressed("attack_light") and not event.is_echo():
		_on_attack_button("light")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack_heavy") and not event.is_echo():
		_on_attack_button("heavy")
		get_viewport().set_input_as_handled()


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _is_down_pressed() -> bool:
	return Input.is_action_pressed("crouch")


func _on_attack_button(button: String) -> void:
	if not input_enabled or knocked_out:
		return
	var now := _now()
	var state := state_machine.current_state
	var other := "heavy" if button == "light" else "light"
	var other_time := float(_button_press_times.get(other, -99.0))
	var within_chord := (now - other_time) >= 0.0 and (now - other_time) <= CHORD_WINDOW

	# Durante o Golpe Lagado, tudo vira comando para a fila.
	if _lag_casting and state == S_ESPECIAL:
		_button_press_times[button] = now
		_buffer_button(button, now)
		return
	# Durante a execução da fila, novas entradas são ignoradas.
	if _lag_sequence_active:
		return

	# Cancelamento por chord: Normal + Pesado durante o começo de um golpe dos slots light/heavy.
	var chord_cancel_state := state == S_ATAQUE or (state == S_ESPECIAL and current_attack != null and current_attack.id == "suor_laser")
	if chord_cancel_state and SLOT_ORDER.has(current_slot) and (current_slot == "light" or current_slot == "heavy") \
			and attack_elapsed <= 0.14 and within_chord and not _is_down_pressed():
		_button_press_times[button] = now
		_try_slot("special", false, false)
		return

	if not can_act():
		return

	face_opponent()
	var crouching := _is_down_pressed()
	if crouching:
		_button_press_times[button] = now
		var crouch_slot := "crouch_light" if button == "light" else "crouch_heavy"
		_try_slot(crouch_slot, false, false)
		return

	if within_chord:
		_button_press_times[button] = now
		_try_slot("special", false, false)
		return

	_button_press_times[button] = now
	var slot := "light" if button == "light" else "heavy"
	_try_slot(slot, false, false)


# ---------------------------------------------------------------------------
# Fila do Golpe Lagado
# ---------------------------------------------------------------------------

func _buffer_button(button: String, now: float) -> void:
	var down := _is_down_pressed()
	if down:
		# Normal/Pesado + agachado entram direto na fila.
		_lag_pending_light_time = -1.0
		_enqueue_lag("crouch_light" if button == "light" else "crouch_heavy")
		return
	if button == "heavy":
		if _lag_pending_light_time >= 0.0 and (now - _lag_pending_light_time) <= CHORD_WINDOW:
			# Normal + Pesado juntos = especial.
			_lag_pending_light_time = -1.0
			_enqueue_lag("special")
		else:
			_enqueue_lag("heavy")
		return
	# Normal sem agachar: pode ser metade de um chord ou o próprio Golpe Lagado.
	# Fica pendente por CHORD_WINDOW; se não virar chord nem agachado, é ignorado.
	_lag_pending_light_time = now
	_emit_lag_queue()


func _resolve_pending_lag_light(now: float, force: bool = false) -> void:
	if _lag_pending_light_time < 0.0:
		return
	if not force and (now - _lag_pending_light_time) < CHORD_WINDOW:
		return
	_lag_pending_light_time = -1.0
	if _is_down_pressed():
		_enqueue_lag("crouch_light")
	else:
		_emit_lag_queue()


func _enqueue_lag(slot: String) -> void:
	if _lag_queue.size() < MAX_LAG_QUEUE:
		_lag_queue.append(slot)
	_emit_lag_queue()


func _emit_lag_queue() -> void:
	lag_queue_changed.emit(_lag_queue.duplicate(), _lag_pending_light_time >= 0.0)


func is_lag_casting() -> bool:
	return _lag_casting


func get_lag_queue() -> Array:
	return _lag_queue.duplicate()


func has_pending_lag_light() -> bool:
	return _lag_pending_light_time >= 0.0


func is_lag_sequence_active() -> bool:
	return _lag_sequence_active


func _lag_time_left() -> float:
	if not _lag_casting or current_attack == null or current_attack.id != "golpe_lagado":
		return 0.0
	return maxf(0.0, current_attack.animation_length() - attack_elapsed)


func _advance_lag_sequence() -> void:
	if knocked_out or not _lag_sequence_active:
		_lag_sequence_active = false
		_emit_lag_queue()
		return
	if not is_neutral():
		return
	if _lag_queue.is_empty():
		_lag_sequence_active = false
		_emit_lag_queue()
		return
	var slot: String = _lag_queue.pop_front()
	_emit_lag_queue()
	# ignore_cooldown = true e slot forçado: a fila ignora recargas e restrições de combinação.
	var started := _try_slot(slot, true, true)
	if not started:
		# Se algum comando não puder começar (ex.: nocaute), tenta o próximo.
		call_deferred("_advance_lag_sequence")


# ---------------------------------------------------------------------------
# Seleção e execução de golpes
# ---------------------------------------------------------------------------

## Retorna o AttackData e o id do upgrade equipado para um slot.
func get_attack_for_slot(slot: String) -> Dictionary:
	var upgrade_id: String = GameState.upgrades.get_equipped_id(slot)
	if upgrade_id != "":
		var upgrade: UpgradeData = GameData.upgrade(upgrade_id)
		if upgrade != null and upgrade.attack != null:
			return {"data": upgrade.attack, "upgrade_id": upgrade_id}
	return {"data": GameData.base_attack(slot), "upgrade_id": ""}


func _try_slot(slot: String, from_buffer: bool, lag_sequence: bool) -> bool:
	if knocked_out or not is_neutral():
		return false
	var info := get_attack_for_slot(slot)
	var data: AttackData = info["data"] as AttackData
	var upgrade_id: String = str(info["upgrade_id"])
	if data == null:
		return false
	# Recarga só bloqueia uso normal; comandos da fila do Golpe Lagado a ignoram.
	if upgrade_id != "" and not from_buffer and is_on_cooldown(upgrade_id):
		action_denied.emit(upgrade_id)
		AudioManager.play_sfx("deny")
		return false

	# Barrigada e todos os upgrades têm cutscene curta antes de executar.
	var needs_cutscene := data.id == "barrigada" or upgrade_id != ""
	if needs_cutscene:
		if is_action_state():
			_cancel_current_attack()
		_pending_cutscene = {
			"slot": slot,
			"data": data,
			"upgrade_id": upgrade_id,
			"from_buffer": from_buffer,
			"lag_sequence": lag_sequence,
		}
		cutscene_requested.emit(slot, data, upgrade_id)
		return true
	return _execute_slot(slot, data, upgrade_id, from_buffer, lag_sequence)


## O Game chama este método quando a cutscene do especial termina (ou é pulada).
func commit_special_execution() -> void:
	if _pending_cutscene.is_empty():
		return
	var pending := _pending_cutscene
	_pending_cutscene = {}
	if knocked_out:
		return
	_execute_slot(str(pending["slot"]), pending["data"] as AttackData, str(pending["upgrade_id"]),
		bool(pending["from_buffer"]), bool(pending["lag_sequence"]))


func _cancel_current_attack() -> void:
	if hitbox != null:
		hitbox.deactivate()
	if anim != null and anim.is_playing() and str(anim.current_animation).begins_with("atk_"):
		anim.stop()
	current_attack = null
	current_slot = ""
	_hold_attack_state = false
	if is_action_state():
		state_machine.transition_to(S_IDLE, {}, true)


func _execute_slot(slot: String, data: AttackData, upgrade_id: String, from_buffer: bool, lag_sequence: bool) -> bool:
	if knocked_out or data == null:
		return false
	if not is_neutral():
		_cancel_current_attack()
	if upgrade_id != "":
		# A recarga sempre reinicia no uso real, inclusive quando vem da fila.
		_start_cooldown(upgrade_id)
		upgrade_used.emit(upgrade_id, slot)
	if slot == "light" and data.id == "golpe_lagado":
		_lag_queue.clear()
		_lag_pending_light_time = -1.0
		_lag_sequence_active = false
	var ok := execute_attack(slot, data, {
		"upgrade_id": upgrade_id,
		"from_buffer": from_buffer,
		"lag_sequence": lag_sequence,
	})
	if ok and from_buffer and lag_sequence:
		_lag_sequence_active = true
	return ok


# ---------------------------------------------------------------------------
# Recargas
# ---------------------------------------------------------------------------

func _start_cooldown(upgrade_id: String) -> void:
	if not cooldown_timers.has(upgrade_id):
		return
	var timer: Timer = cooldown_timers[upgrade_id]
	timer.start(timer.wait_time)


func is_on_cooldown(upgrade_id: String) -> bool:
	if not cooldown_timers.has(upgrade_id):
		return false
	var timer: Timer = cooldown_timers[upgrade_id]
	return not timer.is_stopped()


func get_cooldown_remaining(upgrade_id: String) -> float:
	if not cooldown_timers.has(upgrade_id):
		return 0.0
	return maxf(0.0, (cooldown_timers[upgrade_id] as Timer).time_left)


func get_cooldown_total(upgrade_id: String) -> float:
	if not cooldown_timers.has(upgrade_id):
		return 0.0
	return (cooldown_timers[upgrade_id] as Timer).wait_time


## Tempo restante do efeito ativo do upgrade equipado no slot (0 = nenhum).
func get_upgrade_active(slot: String) -> float:
	var upgrade_id: String = GameState.upgrades.get_equipped_id(slot)
	match upgrade_id:
		"hamburguer":
			return _hamburger_time_left
		"pombo_medico":
			return _pigeon_time_left
		"golpe_lagado":
			return _lag_time_left()
	return 0.0


# ---------------------------------------------------------------------------
# Controle neutro
# ---------------------------------------------------------------------------

func _on_state_entered_extra(state: String, data: Dictionary) -> void:
	var atk: AttackData = data.get("attack", null) as AttackData
	if atk != null and atk.effect == "sweat_shots":
		_sweat_shot_index = 0
	if state == S_ESPECIAL and atk != null and atk.id == "golpe_lagado":
		_lag_casting = true
		_lag_queue.clear()
		_lag_sequence_active = false
		_lag_pending_light_time = -1.0
		_emit_lag_queue()
	if state == S_PULAR:
		velocity.y = -jump_velocity
		AudioManager.play_sfx("jump")
	if state == S_NOCAUTE and bool(data.get("ko", false)):
		_stop_all_buffs()


func _start_jump(axis: float) -> void:
	velocity.x = axis * move_speed
	velocity.y = -jump_velocity
	state_machine.transition_to(S_PULAR, {"jump": true})


func _ground_control(state: String, delta: float) -> void:
	if knocked_out:
		return
	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		if state == S_ANDAR or state == S_DEFESA or state == S_AGACHAR:
			state_machine.transition_to(S_IDLE, {}, true)
		return
	face_opponent()
	var axis := Input.get_axis("move_left", "move_right")
	match state:
		S_IDLE, S_ANDAR:
			if Input.is_action_pressed("block"):
				state_machine.transition_to(S_DEFESA, {}, true)
				return
			if Input.is_action_just_pressed("jump"):
				_start_jump(axis)
				return
			if Input.is_action_pressed("crouch"):
				velocity.x = 0.0
				state_machine.transition_to(S_AGACHAR, {}, true)
				return
			if absf(axis) > 0.15:
				velocity.x = axis * move_speed
				if state == S_IDLE:
					state_machine.transition_to(S_ANDAR, {}, true)
			else:
				velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
				if state == S_ANDAR:
					state_machine.transition_to(S_IDLE, {}, true)
		S_AGACHAR:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if Input.is_action_pressed("block"):
				state_machine.transition_to(S_DEFESA, {}, true)
				return
			if Input.is_action_just_pressed("jump"):
				_start_jump(axis)
				return
			if not Input.is_action_pressed("crouch"):
				state_machine.transition_to(S_IDLE, {}, true)
		S_DEFESA:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if _blockstun_left > 0.0:
				return
			if not Input.is_action_pressed("block"):
				if Input.is_action_pressed("crouch"):
					state_machine.transition_to(S_AGACHAR, {}, true)
				else:
					state_machine.transition_to(S_IDLE, {}, true)


func _air_control(delta: float) -> void:
	velocity.x = move_toward(velocity.x, Input.get_axis("move_left", "move_right") * move_speed * 0.82, 1500.0 * delta)
	if velocity.y >= 0.0 and is_on_floor():
		velocity.x = 0.0
		state_machine.transition_to(S_IDLE, {}, true)


# ---------------------------------------------------------------------------
# Timers de buffs e cura
# ---------------------------------------------------------------------------

func _pre_physics_hook(delta: float) -> void:
	var now := _now()
	# Resolve o "Normal" pendente durante o Golpe Lagado.
	if _lag_casting:
		_resolve_pending_lag_light(now, false)

	# Hambúrguer: invulnerabilidade por 10 s.
	if _hamburger_time_left > 0.0:
		_hamburger_time_left = maxf(0.0, _hamburger_time_left - delta)
		invulnerable_time = maxf(invulnerable_time, _hamburger_time_left)

	# Pombo Médico: cura aos poucos por 10 s.
	if _pigeon_time_left > 0.0:
		if knocked_out:
			_stop_all_buffs()
		else:
			_pigeon_time_left = maxf(0.0, _pigeon_time_left - delta)
			if current_health < max_health and current_health > 0.0:
				_pigeon_pool += _pigeon_heal_rate * delta
				_pigeon_tick += delta
				# Aplica em pequenos passos para o HUD mostrar a cura "aos poucos".
				while _pigeon_pool >= 0.5 and current_health < max_health:
					_pigeon_pool -= 0.5
					current_health = minf(max_health, current_health + 0.5)
					health_changed.emit(current_health, max_health)
			if _pigeon_time_left <= 0.0:
				_stop_pigeon()
	else:
		_pigeon_tick = 0.0

	# Se a animação de ataque atual não existe mais (ex.: cena reiniciada), volta ao neutro.
	if not knocked_out and _lag_sequence_active and is_neutral() and _lag_queue.is_empty():
		_lag_sequence_active = false


func _post_physics_hook(_delta: float) -> void:
	# Segurança: se o alvo da Barrigada sumir, libera o estado.
	if _barrigada_phase == 1 and (_barrigada_target == null or not is_instance_valid(_barrigada_target)):
		_barrigada_phase = 0
		_hold_attack_state = false
		if not knocked_out:
			_finish_attack()


func _ignores_hitstun_now(data: AttackData, _options: Dictionary) -> bool:
	if _lag_casting:
		# Golpe Lagado: pode levar dano, mas não pode ser cancelado.
		return true
	if current_attack != null and current_attack.id == "golpe_lagado":
		return true
	if current_attack != null and current_attack.effect == "barrigada":
		return true
	return false


func _get_sprite_tint() -> Color:
	if _hamburger_time_left > 0.0:
		return Color(1.0, 0.87, 0.52, 1.0)
	if _pigeon_time_left > 0.0:
		return Color(0.84, 1.0, 0.9, 1.0)
	return Color(1, 1, 1, 1)


# ---------------------------------------------------------------------------
# Fim de ataque
# ---------------------------------------------------------------------------

func _on_attack_completed(data: AttackData, _slot: String) -> void:
	if data == null:
		return
	if data.id == "golpe_lagado":
		_lag_casting = false
		var now := _now()
		_resolve_pending_lag_light(now, true)
		_lag_sequence_active = not _lag_queue.is_empty()
		_emit_lag_queue()
		if _lag_sequence_active:
			call_deferred("_advance_lag_sequence")
		return
	if _lag_sequence_active:
		call_deferred("_advance_lag_sequence")


# ---------------------------------------------------------------------------
# Efeitos dos upgrades (chamados por tracks de método da animação)
# ---------------------------------------------------------------------------

func _anim_spawn_projectile() -> void:
	if current_attack == null:
		return
	if current_attack.effect == "sweat_shots":
		# Dois tiros de suor: um na altura da cabeça, outro no peito.
		var y_offset := -124.0 if (_sweat_shot_index % 2) == 0 else -88.0
		_sweat_shot_index += 1
		_spawn_projectile(current_attack, "sweat", Vector2(58.0, y_offset), Vector2.ZERO, 1.0, facing)


func _anim_trigger_effect() -> void:
	if current_attack == null:
		return
	match current_attack.effect:
		"hamburguer":
			_activate_hamburguer()
		"pombo":
			_activate_pombo()


func _activate_hamburguer() -> void:
	var duration := 10.0
	if current_attack != null:
		duration = float(current_attack.effect_params.get("duration", 10.0))
	_hamburger_time_left = maxf(_hamburger_time_left, duration)
	invulnerable_time = maxf(invulnerable_time, _hamburger_time_left)
	AudioManager.play_sfx("buff")
	var fx := _fx_parent()
	if fx != null:
		GameFX.burst(fx, global_position + Vector2(0, -100), Color("#ffd166"), 30, 340.0, 0.6, 1.15)
		GameFX.burst(fx, global_position + Vector2(0, -100), Color("#fff3c4"), 12, 200.0, 0.45, 0.9)


func _activate_pombo() -> void:
	var duration := 10.0
	_pigeon_heal_rate = 3.5
	if current_attack != null:
		duration = float(current_attack.effect_params.get("duration", 10.0))
		_pigeon_heal_rate = float(current_attack.effect_params.get("heal_per_second", 3.5))
	_pigeon_time_left = maxf(_pigeon_time_left, duration)
	_pigeon_pool = 0.0
	_pigeon_tick = 0.0
	if _pigeon_node != null and is_instance_valid(_pigeon_node):
		_pigeon_node.queue_free()
		_pigeon_node = null
	var pigeon := Pigeon.new()
	pigeon.name = "PomboMedico"
	var parent := _fx_parent()
	if parent != null:
		parent.add_child(pigeon)
		pigeon.setup(self, global_position + Vector2(-float(facing) * 64.0, -205.0))
		_pigeon_node = pigeon
		GameFX.burst(parent, global_position + Vector2(0, -150), Color("#c8ffe0"), 26, 300.0, 0.55, 1.0)
	AudioManager.play_sfx("heal")


func _stop_pigeon() -> void:
	_pigeon_time_left = 0.0
	_pigeon_pool = 0.0
	if _pigeon_node != null and is_instance_valid(_pigeon_node):
		_pigeon_node.queue_free()
	_pigeon_node = null


func _stop_all_buffs() -> void:
	_hamburger_time_left = 0.0
	_stop_pigeon()
	_lag_casting = false
	_lag_queue.clear()
	_lag_pending_light_time = -1.0
	_lag_sequence_active = false
	_pending_cutscene = {}
	if _barrigada_tween != null and _barrigada_tween.is_valid():
		_barrigada_tween.kill()
	_barrigada_target = null
	_barrigada_phase = 0


# ---------------------------------------------------------------------------
# Barrigada: agarra, arremessa até o limite da arena e causa dano alto
# ---------------------------------------------------------------------------

func _begin_barrigada_throw(target: Fighter, data: AttackData) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.knocked_out or target.grabbed or target.is_invulnerable():
		return false
	if _barrigada_phase != 0:
		return false
	_barrigada_target = target
	_barrigada_data = data
	_barrigada_dir = facing
	_barrigada_phase = 1
	_hold_attack_state = true
	if hitbox != null:
		hitbox.deactivate()
	velocity = Vector2.ZERO
	target.force_stun(1.4, 0)

	var bounds := get_arena_bounds()
	var floor_y := get_arena_floor_y()
	var slam_dir := 1 if facing > 0 else -1
	var wall_x := bounds.y if slam_dir > 0 else bounds.x
	var target_slam_x := wall_x - float(slam_dir) * 34.0
	var self_slam_x := wall_x - float(slam_dir) * 86.0

	# Se o alvo estiver no ar, garante que o arremesso termine no chão.
	if target.global_position.y > floor_y:
		target.global_position.y = floor_y
	AudioManager.play_sfx("dash")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position:x", self_slam_x, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "global_position:x", target_slam_x, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position:y", floor_y - 28.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(self, "global_position:y", floor_y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_barrigada_slam)
	_barrigada_tween = tw
	return true


func _barrigada_slam() -> void:
	_barrigada_phase = 2
	var target := _barrigada_target
	var data := _barrigada_data
	_barrigada_target = null
	if target == null or not is_instance_valid(target) or data == null:
		_finish_barrigada_aftermath()
		return
	target.grabbed = false
	var slam_dir := _barrigada_dir
	var knock_dir := -slam_dir
	# Dano alto, impossível de bloquear, com queda e empurrão para o centro da arena.
	target.take_hit(data, self, {
		"direction": knock_dir,
		"force_knockdown": true,
		"unblockable": true,
		"knockback": Vector2(210.0, -330.0),
		"knockdown_time": 1.15,
		"damage_override": data.damage,
		"force_hitstun": true,
	})
	target.grabbed = false
	camera_shake_requested.emit(20.0, 0.5)
	AudioManager.play_sfx("slam")
	var fx := _fx_parent()
	if fx != null:
		var impact_pos := Vector2(global_position.x + float(slam_dir) * 46.0, get_arena_floor_y() - 72.0)
		GameFX.burst(fx, impact_pos, Color("#ffd166"), 38, 560.0, 0.6, 1.3)
		GameFX.burst(fx, impact_pos, Color(1, 1, 1, 0.92), 16, 360.0, 0.42, 1.05)
	hit_landed.emit(target, data)
	# Pequena pausa dramática antes de voltar ao neutro.
	var timer := get_tree().create_timer(0.36)
	timer.timeout.connect(_finish_barrigada_aftermath)


func _finish_barrigada_aftermath() -> void:
	_barrigada_phase = 0
	_barrigada_data = null
	_hold_attack_state = false
	if not knocked_out and is_action_state():
		_finish_attack()
