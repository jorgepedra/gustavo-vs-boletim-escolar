class_name SaveData
extends Resource
## Conteúdo de um slot de save.
## O SaveManager grava estes campos em JSON dentro de user://saves/.

@export var version: int = 1
@export var slot: int = 0
@export var current_boss_index: int = 0
@export var player_level: int = 1
@export var coins: int = 0
@export var upgrades_bought: Array[String] = []
@export var upgrades_equipped: Dictionary = {}
@export var campaign_completed: bool = false
@export var saved_at: String = ""
@export var saved_unix: int = 0
@export var total_play_time: float = 0.0
@export var total_victories: int = 0


func to_dict() -> Dictionary:
	return {
		"version": version,
		"slot": slot,
		"current_boss_index": current_boss_index,
		"player_level": player_level,
		"coins": coins,
		"upgrades_bought": upgrades_bought,
		"upgrades_equipped": upgrades_equipped,
		"campaign_completed": campaign_completed,
		"saved_at": saved_at,
		"saved_unix": saved_unix,
		"total_play_time": total_play_time,
		"total_victories": total_victories,
	}


static func from_dict(source: Dictionary) -> SaveData:
	var data := SaveData.new()
	data.version = int(source.get("version", 1))
	data.slot = int(source.get("slot", 0))
	data.current_boss_index = int(source.get("current_boss_index", 0))
	data.player_level = int(source.get("player_level", 1))
	data.coins = int(source.get("coins", 0))
	data.campaign_completed = bool(source.get("campaign_completed", false))
	data.saved_at = str(source.get("saved_at", ""))
	data.saved_unix = int(source.get("saved_unix", 0))
	data.total_play_time = float(source.get("total_play_time", 0.0))
	data.total_victories = int(source.get("total_victories", 0))
	data.upgrades_bought.clear()
	for item in source.get("upgrades_bought", []):
		data.upgrades_bought.append(str(item))
	data.upgrades_equipped.clear()
	var equipped: Dictionary = source.get("upgrades_equipped", {})
	for key in equipped.keys():
		data.upgrades_equipped[str(key)] = str(equipped[key])
	return data
