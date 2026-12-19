class_name UpgradeData
extends Resource
## Dados de um upgrade da loja.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Slot substituído: light, heavy, crouch_light, crouch_heavy ou special.
@export var slot: String = ""
@export var price: int = 250
## Recarga em segundos. Zero = sem recarga.
@export var cooldown: float = 10.0
@export var color: Color = Color("#ffb347")
## Texto curto usado no ícone do HUD e nas cutscenes.
@export var icon_text: String = "?"
@export var base_attack_name: String = ""
@export var base_input_hint: String = ""
@export_multiline var cutscene_text: String = ""
## Dados do ataque que substitui o golpe base.
@export var attack: AttackData


func is_utility() -> bool:
	return attack != null and attack.damage <= 0.0
