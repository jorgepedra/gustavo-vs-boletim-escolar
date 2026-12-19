class_name BossData
extends Resource
## Dados de um boss (matéria ou Boletim Escolar).
## Cada script em scripts/bosses/ só informa o id; o resto vem deste Resource.

@export var id: String = ""
@export var display_name: String = ""
@export var subject_name: String = ""
@export_multiline var description: String = ""
@export_multiline var intro_text: String = ""

@export_group("Arte e arena")
@export var texture_path: String = ""
@export var arena_scene_path: String = ""
@export var arena_bg_path: String = ""
@export var arena_fg_path: String = ""
@export var theme_color: Color = Color("#7b61ff")
@export var emblem_text: String = "?"

@export_group("Combate")
## Vida de CADA barra. O boss tem duas barras.
@export var max_health: float = 60.0
@export var move_speed: float = 220.0
@export var attack_range: float = 125.0
## Nível de dificuldade da IA (1 a 11).
@export var ai_level: int = 1
## Os dois ataques próprios da matéria (o Boletim guarda todos).
@export var special_attacks: Array[AttackData] = []

@export_group("Recompensa")
@export var coin_reward: int = 150
@export var level_reward: int = 1
@export var is_final_boss: bool = false


func hp_percent_for_bar(bar_index_from_zero: int) -> float:
	return float(bar_index_from_zero) / 2.0
