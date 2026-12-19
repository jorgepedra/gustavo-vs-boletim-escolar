class_name GameData
extends RefCounted
## Catálogo central de dados do jogo.
## Carrega e guarda em cache os Resources criados em res://resources/.

const SUBJECT_IDS: Array[String] = [
	"matematica", "portugues", "ia", "edfisica", "banco_dados",
	"frontend", "backend", "versionamento", "mobile", "multidisciplinar",
]
const BOSS_ORDER: Array[String] = [
	"matematica", "portugues", "ia", "edfisica", "banco_dados",
	"frontend", "backend", "versionamento", "mobile", "multidisciplinar",
	"boletim",
]
const UPGRADE_IDS: Array[String] = [
	"hamburguer", "suor_laser", "disparada", "golpe_lagado", "pombo_medico",
]
const SLOT_ORDER: Array[String] = ["light", "heavy", "crouch_light", "crouch_heavy", "special"]
const SLOT_TO_BASE_ID := {
	"light": "jab",
	"heavy": "chute_frontal",
	"crouch_light": "rasteira",
	"crouch_heavy": "chute_lateral",
	"special": "barrigada",
}
const SLOT_BASE_FILE := {
	"light": "jab",
	"heavy": "chute_frontal",
	"crouch_light": "rasteira",
	"crouch_heavy": "chute_lateral",
	"special": "barrigada",
}
const SLOT_INFO := {
	"light": {"label": "Normal", "short": "Normal"},
	"heavy": {"label": "Pesado", "short": "Pesado"},
	"crouch_light": {"label": "Normal + agachado", "short": "Normal + Baixo"},
	"crouch_heavy": {"label": "Pesado + agachado", "short": "Pesado + Baixo"},
	"special": {"label": "Normal + Pesado", "short": "Normal + Pesado"},
}

static var _cache: Dictionary = {}


static func _load_resource(path: String) -> Resource:
	if _cache.has(path):
		return _cache[path]
	var res: Resource = null
	if ResourceLoader.exists(path):
		res = load(path)
	_cache[path] = res
	return res


static func clear_cache() -> void:
	_cache.clear()


static func base_attack(slot: String) -> AttackData:
	if not SLOT_BASE_FILE.has(slot):
		return null
	return _load_resource("res://resources/attacks/base/%s.tres" % SLOT_BASE_FILE[slot]) as AttackData


static func get_base_attacks() -> Array[AttackData]:
	var list: Array[AttackData] = []
	for slot in SLOT_ORDER:
		var atk := base_attack(slot)
		if atk != null:
			list.append(atk)
	return list


static func boss_data(boss_id: String) -> BossData:
	return _load_resource("res://resources/bosses/%s.tres" % boss_id) as BossData


static func upgrade(upgrade_id: String) -> UpgradeData:
	return _load_resource("res://resources/upgrades/%s.tres" % upgrade_id) as UpgradeData


static func get_all_upgrades() -> Array[UpgradeData]:
	var list: Array[UpgradeData] = []
	for id in UPGRADE_IDS:
		var up := upgrade(id)
		if up != null:
			list.append(up)
	return list


static func get_all_bosses() -> Array[BossData]:
	var list: Array[BossData] = []
	for id in BOSS_ORDER:
		var data := boss_data(id)
		if data != null:
			list.append(data)
	return list


static func slot_label(slot: String) -> String:
	if SLOT_INFO.has(slot):
		return str(SLOT_INFO[slot]["label"])
	return slot


static func slot_short(slot: String) -> String:
	if SLOT_INFO.has(slot):
		return str(SLOT_INFO[slot]["short"])
	return slot


static func subject_index(boss_id: String) -> int:
	return SUBJECT_IDS.find(boss_id)
