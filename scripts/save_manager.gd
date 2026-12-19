extends Node
## Autoload SaveManager.
##
## - Saves: user://saves/slot_0.json ... slot_2.json (JSON gerado a partir de SaveData).
## - Configurações: user://settings.cfg (ConfigFile) com áudio, skins e controles.
## - Salvamento automático: save_game() é chamado após cada vitória, compra,
##   equipamento e ao voltar ao menu.

const SAVE_DIR := "user://saves"
const SETTINGS_PATH := "user://settings.cfg"
const SLOT_COUNT: int = 3

const DEFAULT_MASTER := 0.9
const DEFAULT_MUSIC := 0.65
const DEFAULT_SFX := 0.85

var master_volume: float = DEFAULT_MASTER
var music_volume: float = DEFAULT_MUSIC
var sfx_volume: float = DEFAULT_SFX
var skin_id: String = "default"
## action -> {"key": descriptor, "joy": descriptor}
var bindings: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_save_dir()
	load_settings()


func _ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


# ---------------------------------------------------------------------------
# Saves
# ---------------------------------------------------------------------------

func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func has_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT and FileAccess.file_exists(slot_path(slot))


func build_save_data(slot: int = -1) -> SaveData:
	var target_slot: int = slot if slot >= 0 else GameState.current_slot
	var data := SaveData.new()
	data.version = 1
	data.slot = target_slot
	data.current_boss_index = GameState.current_boss_index
	data.player_level = GameState.player_level
	data.coins = GameState.coins
	data.campaign_completed = GameState.campaign_completed
	data.upgrades_bought = GameState.upgrades.bought.duplicate()
	data.upgrades_equipped = GameState.upgrades.equipped.duplicate()
	data.total_play_time = GameState.total_play_time
	data.total_victories = GameState.total_victories
	data.saved_unix = int(Time.get_unix_time_from_system())
	data.saved_at = Time.get_datetime_string_from_system(false, true)
	return data


## Salvamento automático do slot ativo.
func save_game() -> bool:
	if GameState.current_slot < 0:
		return false
	_ensure_save_dir()
	var data := build_save_data()
	var path := slot_path(GameState.current_slot)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: não foi possível gravar %s (erro %d)." % [path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data.to_dict(), "\t"))
	file.close()
	return true


## Lê e valida um slot. Retorna null se não existir ou estiver corrompido.
func load_slot(slot: int) -> SaveData:
	if not has_slot(slot):
		return null
	var file := FileAccess.open(slot_path(slot), FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("SaveManager: save inválido no slot %d." % slot)
		return null
	var data := SaveData.from_dict(parsed as Dictionary)
	data.slot = slot
	data.current_boss_index = clampi(data.current_boss_index, 0, GameData.BOSS_ORDER.size() - 1)
	data.player_level = maxi(1, data.player_level)
	data.coins = maxi(0, data.coins)
	return data


## Carrega o slot e aplica no GameState. Retorna true em caso de sucesso.
func load_into_game(slot: int) -> bool:
	var data := load_slot(slot)
	if data == null:
		return false
	GameState.load_from_save(data, slot)
	return true


## Exclui um slot. Se for o slot ativo, limpa a sessão do GameState.
func delete_slot(slot: int) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		var err := DirAccess.remove_absolute(path)
		if err != OK:
			push_warning("SaveManager: falha ao excluir %s (erro %d)." % [path, err])
			return false
	if GameState.current_slot == slot:
		GameState.clear_session()
	return true


func any_save_exists() -> bool:
	for slot in range(SLOT_COUNT):
		if has_slot(slot):
			return true
	return false


## Resumo para a tela de seleção de saves.
func get_slot_summary(slot: int) -> Dictionary:
	var summary := {
		"slot": slot, "exists": false, "boss_index": 0, "boss_name": "",
		"boss_number": 1, "total_bosses": GameData.BOSS_ORDER.size(),
		"level": 1, "coins": 0, "upgrades": 0, "completed": false,
		"saved_at": "", "play_time": 0.0, "victories": 0,
	}
	var data := load_slot(slot)
	if data == null:
		return summary
	var boss_id: String = GameData.BOSS_ORDER[data.current_boss_index]
	var boss: BossData = GameData.boss_data(boss_id)
	summary["exists"] = true
	summary["boss_index"] = data.current_boss_index
	summary["boss_name"] = boss.display_name if boss != null else boss_id
	summary["boss_number"] = data.current_boss_index + 1
	summary["level"] = data.player_level
	summary["coins"] = data.coins
	summary["upgrades"] = data.upgrades_equipped.size()
	summary["completed"] = data.campaign_completed
	summary["saved_at"] = data.saved_at
	summary["play_time"] = data.total_play_time
	summary["victories"] = data.total_victories
	return summary


# ---------------------------------------------------------------------------
# Configurações (user://settings.cfg)
# ---------------------------------------------------------------------------

func load_settings() -> void:
	master_volume = DEFAULT_MASTER
	music_volume = DEFAULT_MUSIC
	sfx_volume = DEFAULT_SFX
	skin_id = "default"
	bindings = {}
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", DEFAULT_MASTER)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", DEFAULT_MUSIC)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", DEFAULT_SFX)), 0.0, 1.0)
	skin_id = str(cfg.get_value("skins", "selected", "default"))
	for action in InputManager.ACTION_ORDER:
		var entry := {}
		for device in ["key", "joy"]:
			var raw = cfg.get_value("controls", "%s_%s" % [action, device], "")
			if raw is String and str(raw) != "":
				var parsed = JSON.parse_string(str(raw))
				if parsed is Dictionary:
					entry[device] = parsed
					continue
			entry[device] = null
		bindings[action] = entry


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("skins", "selected", skin_id)
	for action in InputManager.ACTION_ORDER:
		var entry: Dictionary = bindings.get(action, {})
		for device in ["key", "joy"]:
			var desc = entry.get(device, null)
			if desc is Dictionary and not (desc as Dictionary).is_empty():
				cfg.set_value("controls", "%s_%s" % [action, device], JSON.stringify(desc))
			else:
				cfg.set_value("controls", "%s_%s" % [action, device], "")
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("SaveManager: não foi possível gravar %s (erro %d)." % [SETTINGS_PATH, err])
		return false
	return true


func set_audio_volume(kind: String, linear: float) -> void:
	var value := clampf(linear, 0.0, 1.0)
	match kind:
		"master":
			master_volume = value
		"music":
			music_volume = value
		"sfx":
			sfx_volume = value
	save_settings()


## Lê o InputMap atual e grava os controles no settings.cfg.
func save_controls_from_input() -> bool:
	for action in InputManager.ACTION_ORDER:
		var entry: Dictionary = bindings.get(action, {})
		entry["key"] = InputManager.get_descriptor(action, "key")
		entry["joy"] = InputManager.get_descriptor(action, "joy")
		bindings[action] = entry
	return save_settings()


## Aplica os controles salvos no InputMap (chamado no início do jogo).
func apply_controls_to_input() -> void:
	InputManager.apply_saved_bindings(bindings)


## Restaura os controles padrão, aplica no InputMap e salva.
func reset_controls() -> void:
	InputManager.reset_to_defaults()
	save_controls_from_input()
