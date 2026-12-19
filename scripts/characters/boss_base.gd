class_name BossBase
extends Fighter
## Classe base de todos os bosses (as 10 matérias e o Boletim Escolar).
##
## Cada matéria herda deste script e só informa:
##   - o id do BossData (que traz vida, velocidade, arte, arena e textos);
##   - os dois ataques próprios (definidos no BossData em resources/bosses/).
##
## Todos os bosses compartilham os golpes básicos (jab, chute frontal, rasteira
## e chute lateral), têm 2 barras de vida e usam BossAI.

const BASIC_SLOTS := ["light", "heavy", "crouch_light", "crouch_heavy"]

var boss_data: BossData = null
var ai: BossAI = null
var ai_enabled: bool = true
var ai_move_dir: int = 0
var ai_block: bool = false
var _own_attacks: Array[AttackData] = []
var _special_cooldowns: Array[float] = []
var _boss_shot_index: int = 0
var _aura_particles: GPUParticles2D = null
var _phase: int = 1


## Id do BossData. Subclasses sobrescrevem.
func _boss_id() -> String:
	return "matematica"


## Lista de ataques próprios. O Boletim sobrescreve para juntar os de todas as matérias.
func _build_own_attacks() -> Array[AttackData]:
	var list: Array[AttackData] = []
	if boss_data != null:
		for attack in boss_data.special_attacks:
			if attack != null:
				list.append(attack)
	return list


func _ready() -> void:
	team = "enemy"
	boss_data = GameData.boss_data(_boss_id())
	if boss_data == null:
		push_warning("BossData não encontrado para '%s'." % _boss_id())
		boss_data = BossData.new()
		boss_data.id = _boss_id()
		boss_data.display_name = _boss_id().capitalize()
	fighter_name = boss_data.display_name
	max_health = boss_data.max_health
	total_lives = 2
	move_speed = boss_data.move_speed
	if boss_data.texture_path != "":
		sprite_texture = load(boss_data.texture_path) as Texture2D
	_own_attacks = _build_own_attacks()
	_special_cooldowns.clear()
	for i in range(_own_attacks.size()):
		_special_cooldowns.append(1.3 + 0.4 * float(i))
	super._ready()
	_init_ai()
	if not phase_started.is_connected(_on_phase_started):
		phase_started.connect(_on_phase_started)
	_phase = 1


func _init_ai() -> void:
	ai = BossAI.new()
	var diff := 1.0 + float(maxi(0, boss_data.ai_level - 1)) * 0.22
	var seed_value := hash(_boss_id()) + GameState.rng.randi()
	ai.setup(diff, boss_data.attack_range, seed_value)
	ai_move_dir = 0
	ai_block = false


func _get_known_attacks() -> Array[AttackData]:
	var list: Array[AttackData] = []
	for data in GameData.get_base_attacks():
		list.append(data)
	for data in _own_attacks:
		if data != null:
			list.append(data)
	return list


# ---------------------------------------------------------------------------
# IA: consultas usadas pelo BossAI
# ---------------------------------------------------------------------------

func can_start_defense() -> bool:
	return is_neutral() and input_enabled and not knocked_out and not _phase_breaking


## Chamado pela IA para acordar o corpo (o estado "defesa" é aplicado em _ground_control).
func ai_begin_defend() -> void:
	ai_block = true
	ai_move_dir = 0


func can_use_own_attack(index: int) -> bool:
	if index < 0 or index >= _own_attacks.size() or index >= _special_cooldowns.size():
		return false
	return _special_cooldowns[index] <= 0.0


func _own_attack_range(data: AttackData) -> float:
	if data == null:
		return 0.0
	var reach := 0.0
	match data.effect:
		"teleport":
			reach = maxf(reach, 430.0)
		"ground_aoe", "heal":
			reach = maxf(reach, 600.0)
		"shockwave":
			reach = maxf(reach, float(data.effect_params.get("radius", 200.0)) - 22.0)
	if data.projectile_count > 0:
		reach = maxf(reach, 600.0)
	if data.active_time > 0.0 and data.effect != "shockwave":
		reach = maxf(reach, data.hitbox_offset.x + data.hitbox_size.x * 0.5)
		if data.advance_speed > 0.0:
			reach += data.advance_speed * maxf(0.0, data.get_advance_end() - data.get_advance_start()) + 40.0
	return minf(reach, 640.0)


func _own_attack_in_range(index: int) -> bool:
	if index < 0 or index >= _own_attacks.size() or opponent == null or not is_instance_valid(opponent):
		return false
	var dist: float = absf(opponent.global_position.x - global_position.x)
	return dist <= _own_attack_range(_own_attacks[index]) + 16.0


func get_ready_own_attack_indices() -> Array:
	var result: Array = []
	for i in range(_own_attacks.size()):
		if can_use_own_attack(i) and _own_attack_in_range(i):
			result.append(i)
	return result


# ---------------------------------------------------------------------------
# Início de golpes
# ---------------------------------------------------------------------------

func start_basic_attack(slot: String) -> bool:
	if not is_neutral() or knocked_out or not input_enabled:
		return false
	if not BASIC_SLOTS.has(slot):
		return false
	var data: AttackData = GameData.base_attack(slot)
	if data == null:
		return false
	ai_move_dir = 0
	return execute_attack(slot, data)


func start_own_attack(index: int) -> bool:
	if not is_neutral() or knocked_out or not input_enabled:
		return false
	if index < 0 or index >= _own_attacks.size() or not can_use_own_attack(index):
		return false
	var data := _own_attacks[index]
	if data == null:
		return false
	ai_move_dir = 0
	ai_block = false

	# Alguns golpes próprios teleportam o boss antes de atacar (ex.: Alucinação).
	if data.effect == "teleport":
		_teleport_for_attack(data)

	var cd: float = maxf(data.cooldown, 0.8)
	cd *= lerpf(1.12, 0.8, clampf((ai.difficulty - 1.0) / 2.5, 0.0, 1.0))
	_special_cooldowns[index] = cd
	_boss_shot_index = 0
	return execute_attack("own_%d" % index, data, {"own_index": index})


func _teleport_for_attack(data: AttackData) -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	var bounds := get_arena_bounds()
	var target_x := opponent.global_position.x
	var behind: bool = bool(data.effect_params.get("behind", true))
	if behind:
		var side: int = opponent.facing
		target_x = opponent.global_position.x + float(side) * 78.0
	else:
		target_x = opponent.global_position.x - float(opponent.facing) * 160.0
	target_x = clampf(target_x, bounds.x + 30.0, bounds.y - 30.0)
	var fx := _fx_parent()
	if fx != null:
		GameFX.burst(fx, global_position + Vector2(0, -100), boss_data.theme_color, 22, 320.0, 0.45, 1.0)
	global_position.x = target_x
	global_position.y = get_arena_floor_y()
	velocity = Vector2.ZERO
	face_opponent()
	if fx != null:
		GameFX.burst(fx, global_position + Vector2(0, -100), boss_data.theme_color, 26, 380.0, 0.5, 1.1)
	AudioManager.play_sfx("blink")


# ---------------------------------------------------------------------------
# Física e controle neutro
# ---------------------------------------------------------------------------

func _pre_physics_hook(delta: float) -> void:
	for i in range(_special_cooldowns.size()):
		_special_cooldowns[i] = maxf(0.0, _special_cooldowns[i] - delta)
	if ai != null:
		if ai_enabled and input_enabled and not knocked_out and not _phase_breaking:
			ai.update(delta, self)
			ai_move_dir = ai.ai_move_dir
			ai_block = ai.ai_block
		else:
			ai_move_dir = 0
			ai_block = false


func _ground_control(state: String, delta: float) -> void:
	if knocked_out:
		return
	face_opponent()
	if not input_enabled or not ai_enabled or _phase_breaking:
		ai_move_dir = 0
		ai_block = false
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		if state != S_IDLE:
			state_machine.transition_to(S_IDLE, {}, true)
		return

	match state:
		S_IDLE, S_ANDAR:
			if ai_block:
				velocity.x = 0.0
				state_machine.transition_to(S_DEFESA, {}, true)
				return
			if ai_move_dir != 0:
				velocity.x = float(ai_move_dir) * move_speed
				if state == S_IDLE:
					state_machine.transition_to(S_ANDAR, {}, true)
			else:
				velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
				if state == S_ANDAR:
					state_machine.transition_to(S_IDLE, {}, true)
		S_AGACHAR:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if not ai_block:
				state_machine.transition_to(S_IDLE, {}, true)
		S_DEFESA:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if _blockstun_left > 0.0:
				return
			if not ai_block:
				state_machine.transition_to(S_IDLE, {}, true)


func _on_state_entered_extra(state: String, data: Dictionary) -> void:
	var atk: AttackData = data.get("attack", null) as AttackData
	if atk != null and atk.projectile_count > 0:
		_boss_shot_index = 0
	if state == S_NOCAUTE and bool(data.get("ko", false)):
		ai_move_dir = 0
		ai_block = false
		if _aura_particles != null and is_instance_valid(_aura_particles):
			_aura_particles.emitting = false


func _get_sprite_tint() -> Color:
	if _phase >= 2 and boss_data != null:
		# Na segunda barra o boss ganha um tom da cor da matéria.
		var c := boss_data.theme_color.lightened(0.45)
		return Color(0.72 + c.r * 0.28, 0.72 + c.g * 0.28, 0.72 + c.b * 0.28, 1.0)
	return Color(1, 1, 1, 1)


func get_phase_color() -> Color:
	if boss_data != null:
		return boss_data.theme_color
	return Color("#ffb347")


func get_phase_break_duration() -> float:
	return 1.25


# ---------------------------------------------------------------------------
# Fase 2: mais difícil e com aura
# ---------------------------------------------------------------------------

func _on_phase_started(phase_number: int) -> void:
	_phase = phase_number
	if phase_number < 2:
		return
	if ai != null:
		ai.difficulty = minf(3.5, ai.difficulty + 0.32)
	move_speed *= 1.10
	for i in range(_special_cooldowns.size()):
		_special_cooldowns[i] = minf(_special_cooldowns[i], 1.2)
	if _aura_particles == null or not is_instance_valid(_aura_particles):
		_aura_particles = GameFX.make_particles(get_phase_color(), 16, 1.15, false, 0.15, 24.0, 78.0, -70.0, 0.7, 70.0)
		_aura_particles.local_coords = true
		_aura_particles.position = Vector2(0, -92)
		_aura_particles.z_index = -1
		add_child(_aura_particles)
		_aura_particles.emitting = true
	_on_phase_two_started()


func _on_phase_two_started() -> void:
	pass


# ---------------------------------------------------------------------------
# Efeitos dos golpes próprios (chamados por tracks de método da animação)
# ---------------------------------------------------------------------------

func _anim_spawn_projectile() -> void:
	if current_attack == null:
		return
	var data := current_attack
	var count: int = maxi(1, data.projectile_count)
	var muzzle_world := global_position + Vector2(float(facing) * 72.0, -118.0)
	var aim_world := muzzle_world + Vector2(float(facing) * 320.0, 0.0)
	if opponent != null and is_instance_valid(opponent):
		aim_world = opponent.global_position + Vector2(0, -104)
	var base_vec := aim_world - muzzle_world
	if base_vec.length() < 1.0:
		base_vec = Vector2(float(facing), 0.0)
	var base_angle := base_vec.angle()
	var spread_rad := deg_to_rad(data.projectile_spread)
	var offset := 0.0
	if count > 1:
		offset = -spread_rad * 0.5 + spread_rad * (float(_boss_shot_index) / float(count - 1))
	_boss_shot_index += 1
	var speed: float = maxf(120.0, data.projectile_speed)
	var velocity_vec := Vector2.from_angle(base_angle + offset) * speed
	_spawn_projectile(data, data.projectile_style, Vector2(74.0, -118.0), velocity_vec, data.projectile_damage_scale, facing)


func _anim_trigger_effect() -> void:
	if current_attack == null:
		return
	var data := current_attack
	var params: Dictionary = data.effect_params
	match data.effect:
		"shockwave":
			_spawn_ground_strike(global_position.x, data, params, get_phase_color())
		"ground_aoe":
			var center_x := global_position.x + float(facing) * 120.0
			if opponent != null and is_instance_valid(opponent):
				center_x = opponent.global_position.x
			_spawn_ground_strike(center_x, data, params, get_phase_color())
		"heal":
			var amount := max_health * float(params.get("heal_fraction", 0.08))
			amount = float(params.get("heal_amount", amount))
			current_health = minf(max_health, current_health + amount)
			health_changed.emit(current_health, max_health)
			AudioManager.play_sfx("heal")
			var fx := _fx_parent()
			if fx != null:
				GameFX.burst(fx, global_position + Vector2(0, -100), Color("#7ef7b0"), 26, 300.0, 0.6, 1.0)
		_:
			pass


func _spawn_ground_strike(center_x: float, data: AttackData, params: Dictionary, color: Color) -> void:
	var bounds := get_arena_bounds()
	center_x = clampf(center_x, bounds.x, bounds.y)
	var radius := float(params.get("radius", 86.0))
	var delay := float(params.get("delay", 0.5))
	var fx := _fx_parent()
	if fx == null:
		return
	var strike := GroundStrike.new()
	strike.name = "GroundStrike_" + data.id
	var tint: Color = params.get("color", color)
	strike.setup(self, data, opponent, radius, delay, tint, arena)
	fx.add_child(strike)
	strike.global_position = Vector2(center_x, get_arena_floor_y())
	GameFX.burst(fx, global_position + Vector2(0, -110), tint, 16, 260.0, 0.45, 1.0)
	AudioManager.play_sfx("cast")
