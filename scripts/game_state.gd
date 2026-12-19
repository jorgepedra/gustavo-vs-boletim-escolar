extends Node
## Autoload GameState.
## Guarda a ordem e o estado da campanha: fase atual, nível, moedas e upgrades.
## O SaveManager lê estes campos para salvar e os repõe ao carregar.

signal session_loaded
signal boss_changed(boss_index: int)
signal coins_changed(coins: int)
signal level_changed(level: int)
signal upgrades_changed
signal campaign_completed_changed(completed: bool)

var current_slot: int = -1
var current_boss_index: int = 0
var player_level: int = 1
var coins: int = 0
var upgrades: UpgradeManager = UpgradeManager.new()
var campaign_completed: bool = false
var total_play_time: float = 0.0
var total_victories: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Resumo da última luta (usado pela tela de vitória).
var last_reward: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()


func _process(delta: float) -> void:
	if current_slot >= 0 and not get_tree().paused:
		total_play_time += delta


func clear_session() -> void:
	current_slot = -1
	current_boss_index = 0
	player_level = 1
	coins = 0
	campaign_completed = false
	total_play_time = 0.0
	total_victories = 0
	last_reward = {}
	upgrades.reset()


func start_new_game(slot: int) -> void:
	clear_session()
	current_slot = slot
	emit_signal("session_loaded")


func load_from_save(data: SaveData, slot: int) -> void:
	clear_session()
	current_slot = slot
	current_boss_index = clampi(data.current_boss_index, 0, GameData.BOSS_ORDER.size() - 1)
	player_level = maxi(1, data.player_level)
	coins = maxi(0, data.coins)
	campaign_completed = data.campaign_completed
	total_play_time = maxf(0.0, data.total_play_time)
	total_victories = maxi(0, data.total_victories)
	upgrades.from_dict({
		"bought": data.upgrades_bought,
		"equipped": data.upgrades_equipped,
	})
	emit_signal("session_loaded")


func current_boss_id() -> String:
	var index := clampi(current_boss_index, 0, GameData.BOSS_ORDER.size() - 1)
	return GameData.BOSS_ORDER[index]


func current_boss_data() -> BossData:
	return GameData.boss_data(current_boss_id())


func total_bosses() -> int:
	return GameData.BOSS_ORDER.size()


func is_final_stage() -> bool:
	return current_boss_id() == "boletim"


func stage_number() -> int:
	return current_boss_index + 1


func player_max_health() -> float:
	return 100.0 + float(maxi(0, player_level - 1)) * 6.0


# ---------------------------------------------------------------------------
# Moedas e upgrades
# ---------------------------------------------------------------------------

func add_coins(amount: int) -> void:
	if amount == 0:
		return
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


## Compra e já equipa o upgrade. Retorna true se a compra foi feita.
func purchase_upgrade(upgrade_id: String) -> bool:
	var data: UpgradeData = GameData.upgrade(upgrade_id)
	if data == null or upgrades.is_bought(upgrade_id):
		return false
	if not spend_coins(data.price):
		return false
	upgrades.buy(upgrade_id)
	upgrades.equip(upgrade_id)
	upgrades_changed.emit()
	return true


## Equipa (ou desequipa, se já estiver equipado) um upgrade comprado.
func toggle_equip_upgrade(upgrade_id: String) -> bool:
	if not upgrades.is_bought(upgrade_id):
		return false
	var ok := upgrades.toggle_equip(upgrade_id)
	if ok:
		upgrades_changed.emit()
	return ok


# ---------------------------------------------------------------------------
# Progressão da campanha
# ---------------------------------------------------------------------------

## Registra a vitória sobre o boss atual, sobe de nível, dá moedas e libera o próximo.
## Retorna um resumo com recompensas e o próximo boss.
func complete_current_boss(boss_id: String) -> Dictionary:
	last_reward = {"accepted": false}
	if current_slot < 0 or boss_id != current_boss_id():
		return last_reward
	var data: BossData = GameData.boss_data(boss_id)
	if data == null:
		return last_reward
	var was_completed := campaign_completed
	var is_final: bool = data.is_final_boss or boss_id == "boletim"
	total_victories += 1

	# Se a campanha já foi concluída, a luta final pode ser repetida sem novas recompensas.
	if was_completed and is_final:
		last_reward = {
			"accepted": true,
			"boss_id": boss_id,
			"boss_name": data.display_name,
			"reward_coins": 0,
			"reward_levels": 0,
			"final": true,
			"already_completed": true,
			"new_level": player_level,
			"total_coins": coins,
			"next_boss_id": "boletim",
			"next_boss_name": data.display_name,
		}
		return last_reward

	var reward_coins: int = maxi(0, data.coin_reward)
	var reward_levels: int = maxi(0, data.level_reward)
	coins += reward_coins
	player_level += reward_levels
	coins_changed.emit(coins)
	level_changed.emit(player_level)

	var next_boss_id := boss_id
	var next_boss_name := data.display_name
	if is_final:
		campaign_completed = true
		campaign_completed_changed.emit(true)
	else:
		current_boss_index = clampi(current_boss_index + 1, 0, GameData.BOSS_ORDER.size() - 1)
		next_boss_id = current_boss_id()
		var next_data: BossData = GameData.boss_data(next_boss_id)
		next_boss_name = next_data.display_name if next_data != null else next_boss_id
		boss_changed.emit(current_boss_index)

	last_reward = {
		"accepted": true,
		"boss_id": boss_id,
		"boss_name": data.display_name,
		"reward_coins": reward_coins,
		"reward_levels": reward_levels,
		"final": is_final,
		"already_completed": false,
		"new_level": player_level,
		"total_coins": coins,
		"next_boss_id": next_boss_id,
		"next_boss_name": next_boss_name,
	}
	return last_reward
