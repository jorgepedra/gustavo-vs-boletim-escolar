class_name Fighter
extends CharacterBody2D
## Classe base de todos os lutadores (Gustavo e bosses).
##
## Responsabilidades:
## - máquina de estados (idle, andar, pular, agachar, ataque, defesa, dano, nocaute, especial);
## - vida, barras (lives), defesa, dano, knocked down e quebra de fase;
## - animações procedurais no AnimationPlayer com tracks de método que ligam a Hitbox;
## - hitbox/hurtbox e efeitos visuais básicos.
##
## Subclasses (Gustavo, BossBase) configuram os dados e sobrescrevem os hooks.

signal health_changed(current: float, maximum: float)
signal lives_changed(remaining_lives: int, total_lives: int)
signal defeated(fighter: Node)
signal hit_landed(target: Node, data: AttackData)
signal was_hit(data: AttackData, amount: float, blocked: bool)
signal attack_started(data: AttackData, slot: String)
signal attack_finished(data: AttackData, slot: String)
signal phase_break_started(phase_number: int)
signal phase_started(phase_number: int)
signal camera_shake_requested(strength: float, duration: float)

const S_IDLE := "idle"
const S_ANDAR := "andar"
const S_PULAR := "pular"
const S_AGACHAR := "agachar"
const S_ATAQUE := "ataque"
const S_DEFESA := "defesa"
const S_DANO := "dano"
const S_NOCAUTE := "nocaute"
const S_ESPECIAL := "especial"

const NEUTRAL_STATES := [S_IDLE, S_ANDAR, S_AGACHAR, S_DEFESA]
const NEUTRAL_MOVE_STATES := [S_IDLE, S_ANDAR, S_AGACHAR]
const ATTACK_STATES := [S_ATAQUE, S_ESPECIAL]

const REST_POS := Vector2(0.0, -130.0)
const SPRITE_REST_ANGLE := 0.0

@export_group("Identidade")
@export var team: String = "player"
@export var fighter_name: String = "Lutador"
@export var sprite_texture: Texture2D
@export var sprite_scale: float = 1.0

@export_group("Atributos")
@export var max_health: float = 100.0
## Quantidade total de barras de vida. Gustavo = 1, bosses = 2.
@export var total_lives: int = 1
@export var move_speed: float = 330.0
@export var jump_velocity: float = 860.0
@export var gravity: float = 2300.0
@export var ground_friction: float = 2800.0

@export_group("Controle")
var input_enabled: bool = true

var current_health: float = 100.0
var remaining_lives: int = 1
var facing: int = 1
var opponent: Fighter = null
var arena: Node = null
var state_machine: StateMachine = null

# Nós da cena.
var visual: Node2D = null
var sprite: Sprite2D = null
var anim: AnimationPlayer = null
var hitbox: Hitbox = null
var hurtbox: Hurtbox = null

# Golpe atual.
var current_attack: AttackData = null
var current_slot: String = ""
var attack_elapsed: float = 0.0
var attack_options: Dictionary = {}
var last_attack: AttackData = null

# Estado geral.
var knocked_out: bool = false
var grabbed: bool = false
var invulnerable_time: float = 0.0
var hit_flash_time: float = 0.0
var _hitstun_left: float = 0.0
var _blockstun_left: float = 0.0
var _down_time_left: float = 0.0
var _phase_break_left: float = 0.0
var _phase_breaking: bool = false
var _hold_attack_state: bool = false
var _attack_hit_landed: bool = false
var _base_animations_built: bool = false
var _hp_before_attack_bar: float = 0.0


func _ready() -> void:
	_resolve_nodes()
	current_health = max_health
	remaining_lives = total_lives
	if state_machine == null:
		state_machine = get_node_or_null("StateMachine") as StateMachine
	if state_machine == null:
		state_machine = StateMachine.new()
		state_machine.name = "StateMachine"
		add_child(state_machine)
	state_machine.setup(self, S_IDLE)
	_setup_physics()
	_setup_visual_nodes()
	_build_base_animations()
	for data in _get_known_attacks():
		_ensure_attack_animation(data)
	if anim != null and not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)
	if hitbox != null:
		hitbox.source = self
		hitbox.deactivate()
	if hurtbox != null:
		hurtbox.fighter = self
		hurtbox.set_active(true)
	# O Fighter conduz a máquina de estados dentro do próprio _physics_process.
	state_machine.start_manual()
	health_changed.emit(current_health, max_health)
	lives_changed.emit(remaining_lives, total_lives)
	add_to_group("fighters")
	if team == "player":
		add_to_group("player_fighter")
	else:
		add_to_group("enemy_fighter")


func _resolve_nodes() -> void:
	visual = get_node_or_null("Visual") as Node2D
	if visual == null:
		visual = Node2D.new()
		visual.name = "Visual"
		add_child(visual)
	sprite = get_node_or_null("Visual/Sprite2D") as Sprite2D
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		visual.add_child(sprite)
		sprite.position = REST_POS
	anim = get_node_or_null("AnimationPlayer") as AnimationPlayer
	hitbox = get_node_or_null("Hitbox") as Hitbox
	hurtbox = get_node_or_null("Hurtbox") as Hurtbox
	if state_machine == null:
		state_machine = get_node_or_null("StateMachine") as StateMachine


func _setup_physics() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 10.0
	floor_max_angle = deg_to_rad(50.0)
	up_direction = Vector2.UP
	if team == "player":
		z_index = 6
	else:
		z_index = 5


func _setup_visual_nodes() -> void:
	if sprite_texture != null:
		sprite.texture = sprite_texture
	sprite.position = REST_POS
	sprite.centered = true
	visual.scale = Vector2(float(facing) * sprite_scale, sprite_scale)
	if anim != null:
		anim.root_node = NodePath("..")


# ---------------------------------------------------------------------------
# Hooks para subclasses
# ---------------------------------------------------------------------------

## Lista de golpes cujas animações devem ser criadas no _ready.
func _get_known_attacks() -> Array[AttackData]:
	return []


## Chamado antes do tick da máquina de estados em cada quadro de física.
func _pre_physics_hook(_delta: float) -> void:
	pass


## Chamado depois de move_and_slide() em cada quadro de física.
func _post_physics_hook(_delta: float) -> void:
	pass


## Controle neutro no chão. Subclasses (Gustavo e BossBase) implementam.
func _ground_control(_state: String, _delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_friction * _delta)


## Controle no ar. Subclasses podem permitir movimento aéreo.
func _air_control(_delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * _delta)
	if velocity.y >= 0.0 and is_on_floor():
		state_machine.transition_to(S_IDLE, {}, true)


## Cor do tint quando o lutador está invulnerável por buff (ex.: Hambúrguer).
func _get_sprite_tint() -> Color:
	return Color(1, 1, 1, 1)


## Cor das partículas de quebra de fase.
func get_phase_color() -> Color:
	return Color("#ffb347")


## Duração da animação de quebra de barra.
func get_phase_break_duration() -> float:
	return 1.15


## Se verdadeiro, um golpe não interrompe o ataque atual mesmo sem "uninterruptible".
func _ignores_hitstun_now(_data: AttackData, _options: Dictionary) -> bool:
	return false


## Chamado depois que um golpe seu acerta. Ex.: Barrigada inicia o arremesso.
func _on_hit_confirmed(_target: Fighter, _data: AttackData) -> void:
	pass


## Chamado quando um ataque termina normalmente e o lutador volta ao neutro.
func _on_attack_completed(_data: AttackData, _slot: String) -> void:
	pass


## Chamado ao entrar em um novo estado, antes do comportamento padrão.
func _on_state_entered_extra(_state: String, _data: Dictionary) -> void:
	pass


## Chamado ao sair de um estado, antes do comportamento padrão.
func _on_state_exited_extra(_state: String) -> void:
	pass


# ---------------------------------------------------------------------------
# Consultas
# ---------------------------------------------------------------------------

func is_neutral() -> bool:
	return state_machine != null and NEUTRAL_STATES.has(state_machine.current_state)


func is_action_state() -> bool:
	return state_machine != null and ATTACK_STATES.has(state_machine.current_state)


func is_blocking() -> bool:
	return state_machine != null and state_machine.is_in(S_DEFESA) and not _phase_breaking


func is_invulnerable() -> bool:
	if knocked_out or _phase_breaking:
		return true
	if invulnerable_time > 0.0:
		return true
	if state_machine != null and state_machine.is_in(S_NOCAUTE) and not knocked_out:
		return true
	return false


func current_phase() -> int:
	return total_lives - remaining_lives + 1


func can_act() -> bool:
	return not knocked_out and not grabbed and input_enabled and state_machine != null \
		and NEUTRAL_STATES.has(state_machine.current_state)


func get_arena_floor_y() -> float:
	if arena != null and is_instance_valid(arena) and arena.has_method("get_floor_y"):
		return float(arena.get_floor_y())
	return 560.0


func get_arena_bounds() -> Vector2:
	if arena != null and is_instance_valid(arena) and arena.has_method("get_bounds"):
		return arena.get_bounds()
	return Vector2(88.0, 1192.0)


func face_opponent() -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	var dx: float = opponent.global_position.x - global_position.x
	if absf(dx) > 3.0:
		facing = 1 if dx > 0.0 else -1


func face_direction(dir: int) -> void:
	if dir != 0:
		facing = 1 if dir > 0 else -1


func _attack_animation_name(data: AttackData) -> String:
	return "atk_" + data.id


func _has_anim(anim_name: String) -> bool:
	return anim != null and anim.has_animation(anim_name)


func _play_anim(anim_name: String, restart: bool = true) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if restart and anim.current_animation == anim_name and anim.is_playing():
		anim.stop()
	anim.play(anim_name)


func _play_loop(anim_name: String) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if anim.current_animation == anim_name and anim.is_playing():
		return
	anim.play(anim_name)


# ---------------------------------------------------------------------------
# Laço principal de física
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state_machine == null or not state_machine._started:
		return
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	hit_flash_time = maxf(0.0, hit_flash_time - delta)
	_blockstun_left = maxf(0.0, _blockstun_left - delta)
	_pre_physics_hook(delta)
	state_machine.tick(delta)
	# Gravidade.
	if not is_on_floor():
		velocity.y += gravity * delta
	elif state_machine.current_state != S_PULAR:
		velocity.y = 0.0
	move_and_slide()
	_clamp_to_arena()
	_post_physics_hook(delta)
	_update_visuals()
	# Segurança: se algo tirar o lutador do chão, ele volta para o piso.
	var floor_y := get_arena_floor_y()
	if global_position.y > floor_y + 4.0 and state_machine.current_state != S_NOCAUTE:
		global_position.y = floor_y
		velocity.y = 0.0


func _clamp_to_arena() -> void:
	var bounds := get_arena_bounds()
	global_position.x = clampf(global_position.x, bounds.x, bounds.y)
	var floor_y := get_arena_floor_y()
	if knocked_out and global_position.y > floor_y:
		global_position.y = floor_y


func _update_visuals() -> void:
	if visual != null:
		visual.scale = Vector2(float(facing) * sprite_scale, sprite_scale)
	if sprite == null:
		return
	if hit_flash_time > 0.0:
		sprite.self_modulate = Color(1.0, 0.38, 0.38, 1.0)
	else:
		sprite.self_modulate = _get_sprite_tint()
	if hitbox != null and hitbox.active:
		hitbox.position.x = absf(hitbox.position.x) * float(facing)


# ---------------------------------------------------------------------------
# Máquina de estados: entrada e saída
# ---------------------------------------------------------------------------

func can_transition_to(_new_state: String, _data: Dictionary = {}) -> bool:
	return true


func _on_state_exit(state: String) -> void:
	_on_state_exited_extra(state)
	if ATTACK_STATES.has(state):
		if hitbox != null:
			hitbox.deactivate()
		if anim != null and anim.is_playing() and str(anim.current_animation).begins_with("atk_"):
			anim.stop()


func _on_state_enter(state: String, data: Dictionary) -> void:
	_on_state_entered_extra(state, data)
	match state:
		S_IDLE:
			current_attack = null
			current_slot = ""
			attack_elapsed = 0.0
			_phase_breaking = false
			_hold_attack_state = false
			_play_anim("idle")
		S_ANDAR:
			_play_loop("walk")
		S_AGACHAR:
			velocity.x = 0.0
			_play_anim("crouch")
		S_DEFESA:
			velocity.x = 0.0
			_play_anim("block")
		S_PULAR:
			_play_anim("jump")
		S_ATAQUE, S_ESPECIAL:
			_enter_attack_state(state, data)
		S_DANO:
			_hitstun_left = float(data.get("duration", 0.3))
			if hitbox != null:
				hitbox.deactivate()
			if current_attack == null or not data.get("phase_break", false):
				_play_anim("hit")
		S_NOCAUTE:
			if bool(data.get("ko", false)):
				_play_anim("ko")
			else:
				_play_anim("knockdown")


func _on_state_physics(state: String, delta: float) -> void:
	match state:
		S_IDLE, S_ANDAR, S_AGACHAR, S_DEFESA:
			_ground_control(state, delta)
		S_PULAR:
			_air_control(delta)
		S_ATAQUE, S_ESPECIAL:
			_attack_physics(state, delta)
		S_DANO:
			_hitstun_physics(delta)
		S_NOCAUTE:
			_knockdown_physics(delta)


# ---------------------------------------------------------------------------
# Estados de ataque
# ---------------------------------------------------------------------------

func _enter_attack_state(_state: String, data: Dictionary) -> void:
	# Quebra de fase: estado especial sem AttackData.
	if bool(data.get("phase_break", false)):
		_start_phase_break()
		return
	var atk: AttackData = data.get("attack", current_attack) as AttackData
	if atk == null:
		atk = current_attack
	if atk == null:
		call_deferred("_force_idle")
		return
	current_attack = atk
	current_slot = str(data.get("slot", current_slot))
	attack_options = data.get("options", {})
	if not (attack_options is Dictionary):
		attack_options = {}
	attack_elapsed = 0.0
	_attack_hit_landed = false
	_hold_attack_state = false
	last_attack = atk
	if hitbox != null:
		hitbox.deactivate()
	_ensure_attack_animation(atk)
	attack_started.emit(atk, current_slot)
	_play_anim(_attack_animation_name(atk))
	AudioManager.play_sfx(atk.sfx if atk.id != "golpe_lagado" else "special")


## Inicia um golpe. Só funciona a partir de um estado neutro.
## Retorna true se o estado de ataque começou.
func execute_attack(slot: String, data: AttackData, options: Dictionary = {}) -> bool:
	if knocked_out or grabbed or data == null or state_machine == null:
		return false
	if not options.get("force", false) and not is_neutral():
		return false
	if not options.get("keep_facing", false):
		face_opponent()
	current_attack = data
	current_slot = slot
	attack_options = options
	var state_name := S_ESPECIAL if data.uses_special_state else S_ATAQUE
	return state_machine.transition_to(state_name, {"attack": data, "slot": slot, "options": options}, true)


func _force_idle() -> void:
	if not knocked_out and state_machine != null:
		state_machine.transition_to(S_IDLE, {}, true)


func _attack_physics(state: String, delta: float) -> void:
	if _phase_breaking:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.7 * delta)
		_phase_break_left -= delta
		if _phase_break_left <= 0.0:
			_finish_phase_break()
		return
	if _hold_attack_state:
		velocity.x = 0.0
		return
	if current_attack == null:
		return
	attack_elapsed += delta
	# Investida (Barrigada, Disparada, investidas de bosses).
	if current_attack.advance_speed > 0.0:
		var adv_start := current_attack.get_advance_start()
		var adv_end := current_attack.get_advance_end()
		if attack_elapsed >= adv_start and attack_elapsed <= adv_end:
			velocity.x = float(facing) * current_attack.advance_speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.65 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.65 * delta)
	# Guarda de segurança: se a animação não existe, termina pelo tempo.
	if anim == null or not anim.has_animation(_attack_animation_name(current_attack)):
		if attack_elapsed >= current_attack.animation_length():
			_finish_attack()
	# Se o estado é ataque e a animação foi substituída por engano, não trava.
	if state == S_ATAQUE and current_attack.uses_special_state:
		pass


func _on_animation_finished(anim_name: StringName) -> void:
	var finished_name := str(anim_name)
	if not finished_name.begins_with("atk_"):
		return
	if current_attack == null or finished_name != _attack_animation_name(current_attack):
		return
	if not ATTACK_STATES.has(state_machine.current_state):
		return
	if _phase_breaking or _hold_attack_state:
		return
	_finish_attack()


## Termina o ataque atual e volta para idle (a menos que tenha sido nocauteado).
func _finish_attack() -> void:
	var data := current_attack
	var slot := current_slot
	if hitbox != null:
		hitbox.deactivate()
	if anim != null and anim.is_playing() and str(anim.current_animation).begins_with("atk_"):
		anim.stop()
	current_attack = null
	current_slot = ""
	attack_elapsed = 0.0
	_hold_attack_state = false
	if not knocked_out and state_machine != null and ATTACK_STATES.has(state_machine.current_state):
		state_machine.transition_to(S_IDLE, {}, true)
	if data != null:
		attack_finished.emit(data, slot)
		_on_attack_completed(data, slot)


# ---------------------------------------------------------------------------
# Receber dano
# ---------------------------------------------------------------------------

## Aplica um golpe. Retorna true se o golpe foi processado (mesmo bloqueado).
func take_hit(data: AttackData, attacker: Fighter, options: Dictionary = {}) -> bool:
	if knocked_out or grabbed or data == null:
		return false
	if is_invulnerable() and not options.get("ignore_invulnerability", false):
		return false
	if not options.get("ignore_invulnerability", false) and invulnerable_time > 0.0:
		return false

	# Direção de onde vem o atacante (-1 = atacante à esquerda; +1 = à direita).
	var from_dir := -facing
	if attacker != null and is_instance_valid(attacker):
		var dx: float = attacker.global_position.x - global_position.x
		if absf(dx) > 1.0:
			from_dir = 1 if dx > 0.0 else -1
	elif options.has("direction"):
		from_dir = -int(signf(float(options["direction"])))

	var blocked := false
	var can_block := data.blockable and not bool(options.get("unblockable", false))
	if can_block and is_blocking() and absf(global_position.x - (attacker.global_position.x if attacker != null and is_instance_valid(attacker) else global_position.x + float(from_dir) * 80.0)) >= 0.0:
		if attacker == null or not is_instance_valid(attacker) or from_dir == facing or absf(attacker.global_position.x - global_position.x) <= 1.0:
			blocked = true

	var amount: float = data.damage
	if options.has("damage_override"):
		amount = float(options["damage_override"])
	if blocked:
		amount *= clampf(data.block_damage_ratio, 0.0, 1.0)
	amount = maxf(0.0, amount)
	current_health = maxf(0.0, current_health - amount)
	hit_flash_time = 0.14
	health_changed.emit(current_health, max_health)
	was_hit.emit(data, amount, blocked)
	AudioManager.play_sfx("block" if blocked else "hit")
	if attacker != null and is_instance_valid(attacker):
		attacker.camera_shake_requested.emit(3.0 if blocked else (7.0 if data.knockdown else 4.0), 0.16)

	if current_health <= 0.0:
		_handle_zero_health(data, attacker, options, from_dir)
		return true

	if blocked:
		_blockstun_left = maxf(_blockstun_left, float(options.get("blockstun", data.blockstun)))
		# Empurrão pequeno para trás.
		velocity.x = -float(from_dir) * data.knockback.x * 0.25
		return true

	# Barrigada e Golpe Lagado não podem ser cancelados por dano.
	var uninterruptible := data.uninterruptible and is_action_state()
	if options.get("armor", false) or uninterruptible or _ignores_hitstun_now(data, options):
		return true

	_enter_hit_reaction(data, from_dir, options)
	return true


func _enter_hit_reaction(data: AttackData, from_dir: int, options: Dictionary) -> void:
	if hitbox != null:
		hitbox.deactivate()
	current_attack = null
	current_slot = ""
	_hold_attack_state = false
	var kb: Vector2 = data.knockback
	if options.has("knockback") and options["knockback"] is Vector2:
		kb = options["knockback"]
	var push_dir := -from_dir
	if options.has("direction"):
		push_dir = 1 if float(options["direction"]) >= 0.0 else -1
	velocity = Vector2(float(push_dir) * kb.x, kb.y)
	var force_knockdown := data.knockdown or bool(options.get("force_knockdown", false))
	if force_knockdown:
		_down_time_left = float(options.get("knockdown_time", data.knockdown_time))
		state_machine.transition_to(S_NOCAUTE, {"ko": false, "duration": _down_time_left}, true)
	else:
		_hitstun_left = float(options.get("hitstun", data.hitstun))
		state_machine.transition_to(S_DANO, {"duration": _hitstun_left}, true)


func _handle_zero_health(data: AttackData, attacker: Fighter, options: Dictionary, from_dir: int = -1) -> void:
	if hitbox != null:
		hitbox.deactivate()
	if remaining_lives > 1:
		# Ainda há outra barra: quebra a barra atual com uma animação curta.
		remaining_lives -= 1
		lives_changed.emit(remaining_lives, total_lives)
		_phase_break_left = get_phase_break_duration()
		_phase_breaking = true
		_hold_attack_state = false
		current_attack = null
		current_slot = ""
		velocity = Vector2.ZERO
		if grabbed:
			grabbed = false
		state_machine.transition_to(S_ESPECIAL, {"phase_break": true}, true)
		var phase_num := total_lives - remaining_lives
		phase_break_started.emit(phase_num)
		camera_shake_requested.emit(14.0, 0.55)
		AudioManager.play_sfx("phase")
		# Afasta o oponente para dar espaço à transformação.
		if attacker != null and is_instance_valid(attacker) and not attacker.grabbed:
			var push_dir := 1 if attacker.global_position.x >= global_position.x else -1
			attacker.apply_push(push_dir, 620.0)
		return
	# Última barra zerada: nocaute final.
	remaining_lives = 0
	knocked_out = true
	grabbed = false
	current_health = 0.0
	current_attack = null
	current_slot = ""
	_phase_breaking = false
	_hold_attack_state = false
	health_changed.emit(0.0, max_health)
	lives_changed.emit(0, total_lives)
	input_enabled = false
	if hurtbox != null:
		hurtbox.set_active(false)
	var kb: Vector2 = data.knockback if data != null else Vector2(360.0, -180.0)
	velocity = Vector2(-float(from_dir) * kb.x * 1.15, kb.y - 90.0)
	state_machine.transition_to(S_NOCAUTE, {"ko": true}, true)
	AudioManager.play_sfx("ko")
	camera_shake_requested.emit(12.0, 0.4)
	defeated.emit(self)


func _start_phase_break() -> void:
	_phase_breaking = true
	_hold_attack_state = false
	current_attack = null
	current_slot = ""
	attack_elapsed = 0.0
	velocity = Vector2.ZERO
	if hitbox != null:
		hitbox.deactivate()
	_play_anim("phase_break")
	var color := get_phase_color()
	if arena != null and is_instance_valid(arena):
		GameFX.burst(arena, global_position + Vector2(0, -110), color, 42, 480.0, 0.7, 1.3)
		GameFX.burst(arena, global_position + Vector2(0, -110), Color(1, 1, 1, 0.9), 16, 280.0, 0.45, 1.0)


func _finish_phase_break() -> void:
	_phase_breaking = false
	current_health = max_health
	health_changed.emit(current_health, max_health)
	lives_changed.emit(remaining_lives, total_lives)
	if not knocked_out and state_machine != null:
		state_machine.transition_to(S_IDLE, {}, true)
	phase_started.emit(current_phase())
	var color := get_phase_color()
	if arena != null and is_instance_valid(arena):
		GameFX.burst(arena, global_position + Vector2(0, -110), color, 30, 380.0, 0.55, 1.1)


## Empurrão simples (usado na quebra de barra e em recuos).
func apply_push(direction: int, horizontal_speed: float) -> void:
	if knocked_out or grabbed:
		return
	velocity.x = float(direction) * horizontal_speed


## Usado pela Barrigada: coloca o alvo em atordoamento sem derrubar ainda.
func force_stun(duration: float, push_direction: int = 0) -> void:
	if knocked_out:
		return
	grabbed = true
	if hitbox != null:
		hitbox.deactivate()
	current_attack = null
	current_slot = ""
	_phase_breaking = false
	_hold_attack_state = false
	velocity = Vector2(float(push_direction) * 80.0, 0.0)
	_hitstun_left = duration
	state_machine.transition_to(S_DANO, {"duration": duration}, true)


func _hitstun_physics(delta: float) -> void:
	if grabbed:
		velocity.x = 0.0
		velocity.y = 0.0
		return
	_hitstun_left -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
	if _hitstun_left <= 0.0 and is_on_floor():
		state_machine.transition_to(S_IDLE, {}, true)


func _knockdown_physics(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
	if knocked_out:
		return
	if _down_time_left > 0.0:
		_down_time_left -= delta
		if _down_time_left <= 0.0 and is_on_floor():
			invulnerable_time = maxf(invulnerable_time, 0.3)
			state_machine.transition_to(S_IDLE, {}, true)


## Ponto de entrada dos golpes corpo a corpo (chamado pela Hitbox).
func resolve_hit(target: Fighter, data: AttackData) -> void:
	if target == null or not is_instance_valid(target) or data == null:
		return
	if target == self or target.team == team:
		return
	# Barrigada: não aplica dano na hora; agarra e arremessa até a parede.
	if data.effect == "barrigada":
		if _begin_barrigada_throw(target, data):
			return
		return
	var options := {
		"direction": facing,
		"damage_override": data.damage,
		"hitstun": data.hitstun,
	}
	var applied: bool = target.take_hit(data, self, options)
	_attack_hit_landed = true
	if applied:
		hit_landed.emit(target, data)
		_on_hit_confirmed(target, data)
		GameFX.burst(_fx_parent(), target.global_position + Vector2(0, -105), get_phase_color() if team == "enemy" else Color("#ffd166"), 10, 260.0, 0.3, 0.9)


## Barrigada: implementação genérica (Gustavo é quem usa).
func _begin_barrigada_throw(_target: Fighter, _data: AttackData) -> bool:
	return false


func _fx_parent() -> Node:
	if arena != null and is_instance_valid(arena) and arena.has_method("get_fx_parent"):
		return arena.get_fx_parent()
	return get_parent()


# ---------------------------------------------------------------------------
# Animações procedurais
# ---------------------------------------------------------------------------

func _ensure_default_library() -> void:
	if anim == null or anim.has_animation_library(""):
		return
	var library := AnimationLibrary.new()
	anim.add_animation_library("", library)


func _add_anim(anim_name: String, animation: Animation) -> void:
	if anim == null:
		return
	if anim.has_animation(anim_name):
		return
	_ensure_default_library()
	var library := anim.get_animation_library("")
	library.add_animation(anim_name, animation)


func _value_track(animation: Animation, node_path: String, keys: Array) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath(node_path))
	animation.value_track_set_update_mode(track, Animation.UPDATE_CONTINUOUS)
	animation.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for key in keys:
		var t := maxf(0.0, float(key[0]))
		var v = key[1]
		var replaced := false
		for i in range(animation.track_get_key_count(track)):
			if absf(animation.track_get_key_time(track, i) - t) < 0.0005:
				animation.track_set_key_value(track, i, v)
				replaced = true
				break
		if not replaced:
			animation.track_insert_key(track, t, v)


func _method_track(animation: Animation, time: float, method: String) -> void:
	var track := animation.add_track(Animation.TYPE_METHOD)
	animation.track_set_path(track, NodePath("."))
	var t := clampf(time, 0.0, maxf(0.0, animation.length - 0.002))
	animation.track_insert_key(track, t, {"method": StringName(method), "args": []})


func _build_base_animations() -> void:
	if _base_animations_built or anim == null:
		return
	_base_animations_built = true
	_ensure_default_library()
	var p := "Visual/Sprite2D:"
	var rp := REST_POS
	# idle: respiração suave.
	var idle := Animation.new()
	idle.length = 1.25
	idle.loop_mode = Animation.LOOP_LINEAR
	_value_track(idle, p + "position", [[0.0, rp], [0.62, rp + Vector2(0, -5)], [1.25, rp]])
	_value_track(idle, p + "scale", [[0.0, Vector2(1, 1)], [0.62, Vector2(1.02, 1.03)], [1.25, Vector2(1, 1)]])
	_value_track(idle, p + "rotation", [[0.0, -0.015], [0.62, 0.02], [1.25, -0.015]])
	_add_anim("idle", idle)
	# andar: balanço mais rápido.
	var walk := Animation.new()
	walk.length = 0.48
	walk.loop_mode = Animation.LOOP_LINEAR
	_value_track(walk, p + "position", [[0.0, rp], [0.12, rp + Vector2(0, -7)], [0.24, rp], [0.36, rp + Vector2(0, -5)], [0.48, rp]])
	_value_track(walk, p + "rotation", [[0.0, 0.06], [0.24, -0.05], [0.48, 0.06]])
	_value_track(walk, p + "scale", [[0.0, Vector2(1, 1)], [0.24, Vector2(0.99, 1.025)], [0.48, Vector2(1, 1)]])
	_add_anim("walk", walk)
	# agachar.
	var crouch := Animation.new()
	crouch.length = 0.25
	_value_track(crouch, p + "position", [[0.0, rp], [0.14, Vector2(0, -98)]])
	_value_track(crouch, p + "scale", [[0.0, Vector2(1, 1)], [0.14, Vector2(1.08, 0.78)]])
	_value_track(crouch, p + "rotation", [[0.0, 0.0], [0.14, 0.07]])
	_add_anim("crouch", crouch)
	# pular.
	var jump := Animation.new()
	jump.length = 0.45
	_value_track(jump, p + "position", [[0.0, rp], [0.12, rp + Vector2(0, -6)], [0.3, rp], [0.45, rp]])
	_value_track(jump, p + "rotation", [[0.0, 0.0], [0.14, 0.12], [0.3, -0.06], [0.45, 0.0]])
	_value_track(jump, p + "scale", [[0.0, Vector2(1, 1)], [0.14, Vector2(0.94, 1.06)], [0.3, Vector2(1.05, 0.95)], [0.45, Vector2(1, 1)]])
	_add_anim("jump", jump)
	# defesa.
	var block := Animation.new()
	block.length = 0.28
	_value_track(block, p + "position", [[0.0, rp], [0.12, rp + Vector2(-9, -2)]])
	_value_track(block, p + "rotation", [[0.0, 0.0], [0.12, -0.10]])
	_value_track(block, p + "scale", [[0.0, Vector2(1, 1)], [0.12, Vector2(0.95, 0.97)]])
	_add_anim("block", block)
	# dano.
	var hit := Animation.new()
	hit.length = 0.3
	_value_track(hit, p + "position", [[0.0, rp], [0.07, rp + Vector2(-14, -3)], [0.2, rp + Vector2(-5, 0)], [0.3, rp]])
	_value_track(hit, p + "rotation", [[0.0, 0.0], [0.07, -0.24], [0.2, -0.08], [0.3, 0.0]])
	_value_track(hit, p + "scale", [[0.0, Vector2(1, 1)], [0.07, Vector2(0.95, 0.96)], [0.3, Vector2(1, 1)]])
	_add_anim("hit", hit)
	# derrubado (knockdown).
	var down := Animation.new()
	down.length = 0.32
	_value_track(down, p + "position", [[0.0, rp], [0.18, Vector2(-18, -62)], [0.32, Vector2(-22, -58)]])
	_value_track(down, p + "rotation", [[0.0, 0.0], [0.18, -1.15], [0.32, -1.4]])
	_value_track(down, p + "scale", [[0.0, Vector2(1, 1)], [0.32, Vector2(1.06, 0.92)]])
	_add_anim("knockdown", down)
	# nocaute final (KO).
	var ko := Animation.new()
	ko.length = 0.5
	_value_track(ko, p + "position", [[0.0, rp], [0.22, Vector2(-20, -66)], [0.5, Vector2(-28, -56)]])
	_value_track(ko, p + "rotation", [[0.0, 0.0], [0.22, -1.2], [0.5, -1.48]])
	_value_track(ko, p + "scale", [[0.0, Vector2(1, 1)], [0.5, Vector2(1.05, 0.9)]])
	_add_anim("ko", ko)
	# quebra de fase.
	var phase := Animation.new()
	phase.length = 0.8
	phase.loop_mode = Animation.LOOP_LINEAR
	_value_track(phase, p + "position", [[0.0, rp], [0.2, rp + Vector2(0, -12)], [0.4, rp], [0.6, rp + Vector2(0, -8)], [0.8, rp]])
	_value_track(phase, p + "scale", [[0.0, Vector2(1.06, 0.95)], [0.4, Vector2(0.96, 1.08)], [0.8, Vector2(1.06, 0.95)]])
	_value_track(phase, p + "rotation", [[0.0, -0.07], [0.4, 0.07], [0.8, -0.07]])
	_add_anim("phase_break", phase)


## Cria (se ainda não existe) a animação de ataque com poses e tracks de método.
func _ensure_attack_animation(data: AttackData) -> void:
	if data == null or anim == null:
		return
	var anim_name := _attack_animation_name(data)
	if anim.has_animation(anim_name):
		return
	_ensure_default_library()
	var a := _build_attack_animation(data)
	anim.get_animation_library("").add_animation(anim_name, a)


func _build_attack_animation(data: AttackData) -> Animation:
	var a := Animation.new()
	var length: float = data.animation_length()
	a.length = length
	a.loop_mode = Animation.LOOP_NONE
	var p := "Visual/Sprite2D:"
	var rp := REST_POS
	var startup: float = maxf(0.0, data.startup_time)
	var active: float = maxf(0.0, data.active_time)
	var total: float = data.total_time()
	var style := data.anim_style

	# Poses: repouso -> preparação (windup) -> golpe (strike) -> repouso.
	var windup_pos := rp + Vector2(-8, 0)
	var windup_rot := -0.12
	var windup_scale := Vector2(0.98, 1.02)
	var strike_pos := rp + Vector2(20, -4)
	var strike_rot := 0.22
	var strike_scale := Vector2(1.03, 0.98)
	var windup_t := startup * 0.55
	var hold := maxf(active, 0.08)

	match style:
		"jab":
			windup_pos = rp + Vector2(-7, 0); windup_rot = -0.10
			strike_pos = rp + Vector2(24, -3); strike_rot = 0.18; strike_scale = Vector2(1.04, 0.97)
		"heavy":
			windup_pos = rp + Vector2(-16, -2); windup_rot = -0.28; windup_scale = Vector2(0.95, 1.05)
			strike_pos = rp + Vector2(32, -8); strike_rot = 0.36; strike_scale = Vector2(1.08, 0.95)
		"sweep":
			windup_pos = Vector2(-4, -102); windup_rot = 0.16; windup_scale = Vector2(1.08, 0.82)
			strike_pos = Vector2(24, -68); strike_rot = 0.42; strike_scale = Vector2(1.2, 0.68)
		"side":
			windup_pos = rp + Vector2(-10, -2); windup_rot = -0.18; windup_scale = Vector2(0.97, 1.02)
			strike_pos = rp + Vector2(30, -8); strike_rot = 0.14; strike_scale = Vector2(1.09, 0.94)
		"belly":
			windup_pos = rp + Vector2(-12, 0); windup_rot = -0.12; windup_scale = Vector2(1.08, 1.04)
			strike_pos = rp + Vector2(26, -2); strike_rot = 0.04; strike_scale = Vector2(1.18, 0.9)
		"cast":
			windup_pos = rp + Vector2(-7, 0); windup_rot = -0.10; windup_scale = Vector2(0.97, 1.03)
			strike_pos = rp + Vector2(10, -3); strike_rot = 0.12; strike_scale = Vector2(1.04, 1.0)
		"sweat":
			windup_pos = rp + Vector2(-8, -1); windup_rot = -0.16; windup_scale = Vector2(0.97, 1.03)
			strike_pos = rp + Vector2(12, -4); strike_rot = 0.12; strike_scale = Vector2(1.05, 0.99)
		"summon":
			windup_pos = rp + Vector2(-6, 2); windup_rot = -0.08
			strike_pos = rp + Vector2(8, -8); strike_rot = 0.10; strike_scale = Vector2(1.05, 1.04)
		"roll":
			# Rolamento: agacha e gira 360 graus durante a investida.
			windup_pos = Vector2(-2, -108); windup_rot = 0.25; windup_scale = Vector2(1.08, 0.76)
			strike_pos = Vector2(8, -76); strike_rot = 0.6; strike_scale = Vector2(1.12, 0.7)
		"dash":
			windup_pos = rp + Vector2(-16, 0); windup_rot = -0.22; windup_scale = Vector2(0.96, 0.96)
			strike_pos = rp + Vector2(24, -5); strike_rot = 0.42; strike_scale = Vector2(1.1, 0.92)
		"lag":
			windup_pos = rp + Vector2(0, -3); windup_rot = -0.06; windup_scale = Vector2(1.02, 1.02)
			strike_pos = rp + Vector2(0, 2); strike_rot = -0.10; strike_scale = Vector2(1.04, 0.98)
		_:
			pass

	# Se o startup for zero, o golpe já começa na pose de ataque.
	if startup <= 0.001:
		windup_t = 0.0
		windup_pos = rp
		windup_rot = 0.0
		windup_scale = Vector2(1, 1)

	var pos_keys: Array = [[0.0, rp]]
	var rot_keys: Array = [[0.0, SPRITE_REST_ANGLE]]
	var scale_keys: Array = [[0.0, Vector2(1, 1)]]

	if style == "lag":
		# Golpe Lagado: 2 segundos parado, com leve vibração.
		var keys_times := [0.0, 0.15, 0.5, 0.85, 1.2, 1.55, 1.85, length]
		for i in range(1, keys_times.size()):
			var t: float = keys_times[i]
			var wobble := 0.035 if i % 2 == 1 else -0.035
			pos_keys.append([t, rp + Vector2(wobble * 26.0, -3.0 + float(i % 2) * 5.0)])
			rot_keys.append([t, wobble * 1.5])
			scale_keys.append([t, Vector2(1.03, 0.985 + 0.015 * float(i % 2))])
		# Termina exatamente na pose de repouso para voltar ao idle sem solavanco.
		pos_keys.append([length, rp])
		rot_keys.append([length, 0.0])
		scale_keys.append([length, Vector2(1, 1)])
	else:
		if windup_t > 0.0:
			pos_keys.append([windup_t, windup_pos])
			rot_keys.append([windup_t, windup_rot])
			scale_keys.append([windup_t, windup_scale])
		var strike_t2: float = 0.03 if startup <= 0.001 else startup
		if style == "roll":
			# Giro completo durante a parte ativa.
			var spin_end := minf(total, startup + maxf(active, 0.12))
			var spin_start := strike_t2
			pos_keys.append([spin_start, windup_pos + Vector2(0, 10)])
			rot_keys.append([spin_start, 0.35])
			scale_keys.append([spin_start, Vector2(1.1, 0.74)])
			for i in range(1, 5):
				var f := float(i) / 4.0
				var t := lerpf(spin_start, spin_end, f)
				pos_keys.append([t, Vector2(10.0 * f, -80.0 - 8.0 * sin(f * PI))])
				rot_keys.append([t, 0.35 + TAU * f])
				scale_keys.append([t, Vector2(1.1, 0.74 + 0.08 * sin(f * PI))])
		else:
			pos_keys.append([strike_t2, strike_pos])
			rot_keys.append([strike_t2, strike_rot])
			scale_keys.append([strike_t2, strike_scale])
			var hold_end := startup + hold
			if hold_end > strike_t2 + 0.005:
				var hold_pos := strike_pos
				var hold_rot := strike_rot
				var hold_scale := strike_scale
				if active > 0.0:
					# Pequeno avanço visual durante o tempo ativo.
					hold_pos = strike_pos + Vector2(5, 0)
					hold_rot = strike_rot + 0.04
				pos_keys.append([hold_end, hold_pos])
				rot_keys.append([hold_end, hold_rot])
				scale_keys.append([hold_end, hold_scale])
		# Volta ao repouso no fim do tempo total.
		var end_t := maxf(total, 0.08)
		if end_t > 0.0:
			if style == "roll":
				# Fecha o giro em 2π (visualmente igual a 0).
				pos_keys.append([end_t, rp])
				rot_keys.append([end_t, TAU])
				scale_keys.append([end_t, Vector2(1, 1)])
			else:
				pos_keys.append([end_t, rp])
				rot_keys.append([end_t, 0.0])
				scale_keys.append([end_t, Vector2(1, 1)])
		if length > end_t + 0.002:
			pos_keys.append([length, rp])
			rot_keys.append([length, 0.0])
			scale_keys.append([length, Vector2(1, 1)])

	_value_track(a, p + "position", pos_keys)
	_value_track(a, p + "rotation", rot_keys)
	_value_track(a, p + "scale", scale_keys)

	# Track de hitbox: liga no startup e desliga no fim do tempo ativo.
	if active > 0.0:
		_method_track(a, startup, "_anim_hitbox_on")
		_method_track(a, startup + active, "_anim_hitbox_off")

	# Tracks de projéteis: um método por tiro.
	if data.projectile_count > 0:
		for i in range(data.projectile_count):
			var spawn_t: float = startup + float(i) * data.projectile_interval
			_method_track(a, spawn_t, "_anim_spawn_projectile")

	# Track de efeito extra (Hambúrguer, Pombo, ondas de choque, cura...).
	var needs_trigger := false
	if data.effect != "":
		needs_trigger = true
	if data.effect in ["sweat_shots", "barrigada", "teleport"]:
		needs_trigger = false
	if needs_trigger:
		_method_track(a, data.get_trigger_time(), "_anim_trigger_effect")

	return a


# ---------------------------------------------------------------------------
# Callbacks chamados pelos tracks de método do AnimationPlayer
# ---------------------------------------------------------------------------

func _anim_hitbox_on() -> void:
	if current_attack == null or knocked_out or grabbed or hitbox == null:
		return
	hitbox.activate(current_attack, self, facing, attack_options)


func _anim_hitbox_off() -> void:
	if hitbox != null:
		hitbox.deactivate()


func _anim_spawn_projectile() -> void:
	pass


func _anim_trigger_effect() -> void:
	pass


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

## Cria e adiciona um projétil na camada de projéteis da arena.
func _spawn_projectile(data: AttackData, style: String, offset: Vector2, velocity_override: Vector2 = Vector2.ZERO,
		damage_scale: float = 1.0, owner_facing: int = 0, delay: float = 0.0) -> Projectile:
	if data == null:
		return null
	var dir := facing if owner_facing == 0 else owner_facing
	var projectile := Projectile.new()
	projectile.name = "Projectile_" + data.id
	projectile.setup(self, data, dir, velocity_override, {
		"style": style,
		"damage_scale": damage_scale,
	})
	var parent: Node = _fx_parent()
	if arena != null and is_instance_valid(arena) and arena.has_method("get_projectile_parent"):
		parent = arena.get_projectile_parent()
	if parent == null:
		parent = get_parent()
	if parent == null:
		projectile.queue_free()
		return null
	var world_pos := global_position + Vector2(offset.x * float(dir), offset.y)
	parent.add_child(projectile)
	projectile.global_position = world_pos
	if velocity_override == Vector2.ZERO:
		projectile.velocity = Vector2(float(dir) * data.projectile_speed, 0.0)
	else:
		projectile.velocity = velocity_override
	projectile.queue_redraw()
	if delay > 0.0 and not knocked_out:
		var timer := get_tree().create_timer(delay)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(projectile) and not knocked_out:
				projectile.velocity = Vector2(float(dir) * data.projectile_speed, 0.0)
				projectile.set_physics_process(true)
		)
		projectile.set_physics_process(false)
	return projectile
