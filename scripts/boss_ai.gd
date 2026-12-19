class_name BossAI
extends RefCounted
## IA simples dos bosses.
##
## Estados (brain_state):
##   APPROACH - aproxima até a distância de ataque;
##   ATTACK   - executa um golpe básico (compartilhado por todos os bosses);
##   DEFEND   - segura a defesa por um tempo, reagindo ao ataque do jogador;
##   SPECIAL  - executa um dos dois golpes próprios da matéria.
##
## A dificuldade cresce com o nível do boss: velocidade de decisão, chance de
## golpe próprio, chance/tempo de reação para defender e recargas menores.

enum State { APPROACH, ATTACK, DEFEND, SPECIAL }

const BASIC_SLOTS := ["light", "heavy", "crouch_light", "crouch_heavy"]

var brain_state: int = State.APPROACH
var difficulty: float = 1.0
var attack_range: float = 125.0
var ai_move_dir: int = 0
var ai_block: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _state_timer: float = 0.0
var _rest_timer: float = 1.1
var _defend_cooldown: float = 0.0
var _pending_block: float = -1.0
var _was_player_attacking: bool = false
var _last_blocked_attack_id: int = 0


func setup(p_difficulty: float, p_attack_range: float, p_seed: int = 1) -> void:
	difficulty = clampf(p_difficulty, 0.5, 3.5)
	attack_range = maxf(70.0, p_attack_range)
	rng.seed = p_seed
	brain_state = State.APPROACH
	ai_move_dir = 0
	ai_block = false
	_rest_timer = 1.0
	_defend_cooldown = 0.0
	_pending_block = -1.0
	_was_player_attacking = false


func reset() -> void:
	brain_state = State.APPROACH
	_state_timer = 0.0
	_rest_timer = 1.0
	_defend_cooldown = 0.0
	_pending_block = -1.0
	_was_player_attacking = false
	ai_move_dir = 0
	ai_block = false


## Progresso de dificuldade normalizado (0 = nível 1, 1 = nível ~5.5).
func _diff_t() -> float:
	return clampf((difficulty - 1.0) / 3.0, 0.0, 1.0)


# Curva de dificuldade (balanceamento): os primeiros bosses dão mais tempo de respiro
# e usam menos golpes próprios/defesa; os últimos (e o Boletim) ficam bem mais agressivos.
func _own_attack_chance() -> float:
	return lerpf(0.26, 0.62, _diff_t())


func _block_chance() -> float:
	return lerpf(0.12, 0.58, _diff_t())


func _reaction_time() -> float:
	return lerpf(0.40, 0.10, _diff_t())


func _rest_time() -> float:
	return lerpf(1.30, 0.38, _diff_t())


## Atualiza a IA. Deve ser chamado a cada quadro de física pelo BossBase.
func update(delta: float, boss) -> void:
	_rest_timer = maxf(0.0, _rest_timer - delta)
	_defend_cooldown = maxf(0.0, _defend_cooldown - delta)

	if not boss.ai_enabled or boss.knocked_out or boss.opponent == null or not is_instance_valid(boss.opponent):
		ai_move_dir = 0
		ai_block = false
		return

	var player = boss.opponent

	# Enquanto o boss está atacando, levando dano ou caído, a IA só espera.
	if not boss.is_neutral():
		ai_move_dir = 0
		if boss.state_machine.current_state == "defesa":
			ai_block = true
		else:
			ai_block = false
			# Se acabou de voltar de um ataque, reinicia o cérebro.
			if boss.is_neutral():
				pass
		return

	# Se o cérebro estava em ATTACK/SPECIAL e o boss já voltou ao neutro, o golpe terminou.
	if brain_state == State.ATTACK or brain_state == State.SPECIAL:
		brain_state = State.APPROACH
		_state_timer = 0.0
		_rest_timer = maxf(_rest_timer, _rest_time() * (0.82 + rng.randf() * 0.36))
		_pending_block = -1.0

	var dx: float = player.global_position.x - boss.global_position.x
	var dist: float = absf(dx)
	var dir_to_player: int = 1 if dx >= 0.0 else -1
	boss.face_direction(dir_to_player)

	if player.knocked_out:
		ai_move_dir = 0
		ai_block = false
		return

	# Reação à defesa: quando o jogador começa um ataque, o boss pode decidir defender.
	var player_attacking: bool = player.is_action_state()
	if player_attacking and not _was_player_attacking:
		if _defend_cooldown <= 0.0 and dist < 240.0 and boss.can_start_defense():
			if rng.randf() < _block_chance():
				_pending_block = _reaction_time() + rng.randf() * 0.07
	_was_player_attacking = player_attacking

	if _pending_block >= 0.0:
		_pending_block -= delta
		if _pending_block <= 0.0:
			_pending_block = -1.0
			if player.is_action_state() and dist < 260.0 and boss.is_neutral() and brain_state != State.DEFEND:
				brain_state = State.DEFEND
				_state_timer = 0.34 + rng.randf() * 0.34
				ai_block = true
				ai_move_dir = 0
				boss.ai_begin_defend()
				return

	# DEFEND: fica parado defendendo; sai quando o tempo acaba ou o ataque do jogador termina.
	if brain_state == State.DEFEND:
		_state_timer -= delta
		ai_move_dir = 0
		ai_block = true
		var keep_blocking: bool = _state_timer > 0.0 and (player.is_action_state() or _state_timer > 0.16)
		if not keep_blocking:
			brain_state = State.APPROACH
			ai_block = false
			_defend_cooldown = maxf(0.7, 1.3 - 0.45 * _diff_t())
			_rest_timer = maxf(_rest_timer, 0.22)
		return

	ai_block = false

	# Decide atacar quando estiver descansado e ao alcance.
	if _rest_timer <= 0.0:
		# 1) Golpes próprios (dois por matéria; o Boletim tem todos).
		var ready: Array = boss.get_ready_own_attack_indices()
		if ready.size() > 0 and rng.randf() < _own_attack_chance():
			var idx: int = int(ready[rng.randi_range(0, ready.size() - 1)])
			if boss.start_own_attack(idx):
				brain_state = State.SPECIAL
				ai_move_dir = 0
				return

		# 2) Golpes básicos, iguais para todos os bosses.
		if dist <= attack_range + 28.0:
			var candidates: Array = []
			if dist <= attack_range + 28.0:
				candidates.append("light")
				candidates.append("heavy")
			if dist <= attack_range * 0.95:
				candidates.append("crouch_light")
				candidates.append("crouch_heavy")
			# Embaralha para não repetir sempre o mesmo golpe.
			for i in range(candidates.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = candidates[i]
				candidates[i] = candidates[j]
				candidates[j] = tmp
			for slot in candidates:
				if boss.start_basic_attack(str(slot)):
					brain_state = State.ATTACK
					ai_move_dir = 0
					return

	# APPROACH: anda em direção ao jogador até a distância de ataque.
	if dist > attack_range * 0.82:
		ai_move_dir = dir_to_player
	else:
		ai_move_dir = 0
