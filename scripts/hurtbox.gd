class_name Hurtbox
extends Area2D
## Área do corpo que pode receber golpes.
## Fica na camada 2; as hitboxes (camada 4) monitoram esta camada.

var fighter: Node = null
var is_active: bool = true


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	input_pickable = false
	set_process(false)
	if fighter == null:
		fighter = get_parent()


## Liga/desliga a hurtbox (usado no nocaute final e em invulnerabilidades especiais).
func set_active(value: bool) -> void:
	is_active = value
	set_deferred("monitorable", value)
