class_name StateMachine
extends Node
## Máquina de estados finita e genérica.
##
## O dono (host) implementa os métodos:
##   _on_state_enter(state, data)
##   _on_state_exit(state)
##   _on_state_update(state, delta)      (opcional)
##   _on_state_physics(state, delta)     (opcional)
##   _on_state_input(state, event)       (opcional)
##   can_transition_to(state, data)      (opcional)
##
## Os estados usados pelos lutadores são:
## idle, andar, pular, agachar, ataque, defesa, dano, nocaute e especial.

signal state_changed(previous_state: String, new_state: String)

@export var initial_state: String = "idle"

var host: Node
var current_state: String = ""
var previous_state: String = ""
var time_in_state: float = 0.0
var transition_count: int = 0
var _started: bool = false
var _manual: bool = false


func setup(p_host: Node, p_initial_state: String = "idle") -> void:
	host = p_host
	initial_state = p_initial_state


func _ready() -> void:
	if host == null:
		host = get_parent()
	# O dono pode chamar start() manualmente depois de configurar tudo.
	if not _manual and not _started and host != null and is_node_ready():
		call_deferred("start")


## Modo manual: o dono (Fighter) chama tick() dentro do próprio _physics_process.
## Assim a ordem é sempre: timers -> estado -> gravidade -> move_and_slide.
func start_manual() -> void:
	_manual = true
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	start()


## Avança o tempo do estado e executa os callbacks do dono.
func tick(delta: float) -> void:
	if not _started or current_state.is_empty() or host == null:
		return
	time_in_state += delta
	if host.has_method("_on_state_update"):
		host._on_state_update(current_state, delta)
	if host.has_method("_on_state_physics"):
		host._on_state_physics(current_state, delta)


## Inicia a máquina no estado inicial.
func start() -> void:
	if _started or host == null:
		return
	_started = true
	current_state = ""
	transition_to(initial_state, {}, true)


## Troca de estado. Respeita can_transition_to() do dono, exceto se forced = true.
func transition_to(new_state: String, data: Dictionary = {}, forced: bool = false) -> bool:
	if host == null:
		return false
	if not forced and not current_state.is_empty() and host.has_method("can_transition_to"):
		if not host.can_transition_to(new_state, data):
			return false
	var old_state := current_state
	if not old_state.is_empty() and host.has_method("_on_state_exit"):
		host._on_state_exit(old_state)
	previous_state = old_state
	current_state = new_state
	time_in_state = 0.0
	transition_count += 1
	if host.has_method("_on_state_enter"):
		host._on_state_enter(new_state, data)
	state_changed.emit(old_state, new_state)
	return true


func _process(delta: float) -> void:
	if not _started or current_state.is_empty() or host == null:
		return
	time_in_state += delta
	if host.has_method("_on_state_update"):
		host._on_state_update(current_state, delta)


func _physics_process(delta: float) -> void:
	if not _started or current_state.is_empty() or host == null:
		return
	if host.has_method("_on_state_physics"):
		host._on_state_physics(current_state, delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _started or current_state.is_empty() or host == null:
		return
	if host.has_method("_on_state_input"):
		host._on_state_input(current_state, event)


func is_in(state_name: String) -> bool:
	return current_state == state_name
