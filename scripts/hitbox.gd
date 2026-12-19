class_name Hitbox
extends Area2D
## Área de ataque. É ligada e desligada por tracks de método do AnimationPlayer,
## ou seja, pelos quadros da animação do golpe.
## Camada 4; monitora a camada 2 (hurtboxes).

@export var active: bool = false

var attack_data: AttackData = null
var source: Node = null
var hit_targets: Array = []
var _shape_node: CollisionShape2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = false
	monitorable = false
	input_pickable = false
	_shape_node = get_node_or_null("CollisionShape2D")
	if _shape_node != null and _shape_node.shape != null:
		_shape_node.shape = _shape_node.shape.duplicate()
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	set_process(false)


## Liga a hitbox com os dados do golpe atual.
## p_facing = 1 olha para a direita; -1 olha para a esquerda.
func activate(data: AttackData, p_source: Node, p_facing: int = 1, _options: Dictionary = {}) -> void:
	if data == null:
		return
	attack_data = data
	source = p_source
	hit_targets.clear()
	active = true
	position = Vector2(data.hitbox_offset.x * float(p_facing), data.hitbox_offset.y)
	if _shape_node == null:
		_shape_node = get_node_or_null("CollisionShape2D")
	if _shape_node != null:
		if _shape_node.shape == null or not (_shape_node.shape is RectangleShape2D):
			_shape_node.shape = RectangleShape2D.new()
		(_shape_node.shape as RectangleShape2D).size = data.hitbox_size
	# set_deferred evita erro se a ativação acontecer durante um callback de física.
	set_deferred("monitoring", true)


## Desliga a hitbox. Pode ser chamada de dentro de um sinal de área.
func deactivate() -> void:
	active = false
	attack_data = null
	hit_targets.clear()
	set_deferred("monitoring", false)


func _on_area_entered(area: Area2D) -> void:
	if not active or attack_data == null or source == null:
		return
	if not (area is Hurtbox):
		return
	var hurtbox := area as Hurtbox
	var target = hurtbox.fighter
	if target == null or target == source or not is_instance_valid(target):
		return
	if not hurtbox.is_active:
		return
	# Não bate no mesmo alvo duas vezes com a mesma ativação.
	if hit_targets.has(target):
		return
	if target.team == source.team:
		return
	hit_targets.append(target)
	if source.has_method("resolve_hit"):
		source.resolve_hit(target, attack_data)
