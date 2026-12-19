class_name UpgradeManager
extends RefCounted
## Guarda quais upgrades foram comprados e qual upgrade está equipado em cada slot.
## Slots: light, heavy, crouch_light, crouch_heavy, special.
## Um upgrade equipado substitui o ataque base do seu slot.

var bought: Array[String] = []
## slot -> upgrade_id (somente slots com upgrade equipado).
var equipped: Dictionary = {}


func reset() -> void:
	bought.clear()
	equipped.clear()


func is_bought(upgrade_id: String) -> bool:
	return bought.has(upgrade_id)


## Marca como comprado (a cobrança de moedas é feita por GameState.purchase_upgrade).
func buy(upgrade_id: String) -> bool:
	if not GameData.UPGRADE_IDS.has(upgrade_id) or is_bought(upgrade_id):
		return false
	var data: UpgradeData = GameData.upgrade(upgrade_id)
	if data == null:
		return false
	bought.append(upgrade_id)
	return true


## Equipa um upgrade comprado no slot dele, substituindo o que estiver lá.
func equip(upgrade_id: String) -> bool:
	if not is_bought(upgrade_id):
		return false
	var data: UpgradeData = GameData.upgrade(upgrade_id)
	if data == null or data.slot == "":
		return false
	if not GameData.SLOT_ORDER.has(data.slot):
		return false
	equipped[data.slot] = upgrade_id
	return true


## Remove o upgrade do slot (o ataque base volta a ser usado).
func unequip(slot: String) -> void:
	equipped.erase(slot)


## Equipa se estiver sem uso; desequipa se já estiver equipado.
func toggle_equip(upgrade_id: String) -> bool:
	var data: UpgradeData = GameData.upgrade(upgrade_id)
	if data == null:
		return false
	if get_equipped_id(data.slot) == upgrade_id:
		unequip(data.slot)
		return true
	return equip(upgrade_id)


func get_equipped_id(slot: String) -> String:
	return str(equipped.get(slot, ""))


func get_equipped_data(slot: String) -> UpgradeData:
	var id := get_equipped_id(slot)
	if id == "":
		return null
	return GameData.upgrade(id)


func is_equipped(upgrade_id: String) -> bool:
	return equipped.values().has(upgrade_id)


func equipped_count() -> int:
	return equipped.size()


func to_dict() -> Dictionary:
	return {
		"bought": bought.duplicate(),
		"equipped": equipped.duplicate(),
	}


func from_dict(source: Dictionary) -> void:
	reset()
	for id in source.get("bought", []):
		var upgrade_id := str(id)
		if GameData.UPGRADE_IDS.has(upgrade_id) and not bought.has(upgrade_id):
			bought.append(upgrade_id)
	var eq: Dictionary = source.get("equipped", {})
	for slot in GameData.SLOT_ORDER:
		if not eq.has(slot):
			continue
		var upgrade_id := str(eq[slot])
		var data: UpgradeData = GameData.upgrade(upgrade_id)
		if data != null and data.slot == slot and bought.has(upgrade_id):
			equipped[slot] = upgrade_id
