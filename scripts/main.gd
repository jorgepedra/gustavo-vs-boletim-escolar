extends Node
## Cena principal do jogo.
##
## Cuida do InputMap (InputManager + configurações salvas), da música e da troca
## de telas: menu principal, seleção de saves, loja, configurações e a luta (Game).

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const SAVE_SELECT_SCENE := "res://scenes/ui/save_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings.tscn"
const SHOP_SCENE := "res://scenes/ui/shop.tscn"
const GAME_SCENE := "res://scenes/game.tscn"

var _ui_layer: CanvasLayer = null
var _current_screen: Control = null
var _settings_overlay: CanvasLayer = null
var _game: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# InputMap: garante as ações padrão e aplica os controles salvos em user://settings.cfg.
	InputManager.ensure_defaults()
	SaveManager.apply_controls_to_input()
	AudioManager.apply_volumes(SaveManager.master_volume, SaveManager.music_volume, SaveManager.sfx_volume)
	get_tree().paused = false

	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	_ui_layer.layer = 1
	add_child(_ui_layer)

	show_main_menu()


# ---------------------------------------------------------------------------
# Menu principal
# ---------------------------------------------------------------------------

func show_main_menu() -> void:
	get_tree().paused = false
	_free_game()
	_clear_screen()
	if AudioManager.current_music != "menu":
		AudioManager.play_music("menu")
	var screen := _set_screen(MENU_SCENE)
	if screen == null:
		return
	screen.connect("new_game_requested", _open_save_select.bind("new"))
	screen.connect("continue_requested", _open_save_select.bind("continue"))
	screen.connect("shop_requested", _open_save_select.bind("shop"))
	screen.connect("settings_requested", _open_settings_menu)
	screen.connect("quit_requested", _quit_game)


# ---------------------------------------------------------------------------
# Seleção de saves
# ---------------------------------------------------------------------------

func _open_save_select(mode: String) -> void:
	_clear_screen()
	var packed := load(SAVE_SELECT_SCENE) as PackedScene
	if packed == null:
		return
	var screen := packed.instantiate() as Control
	# Define o modo ANTES do _ready para a tela já montar os cartões certos.
	screen.set("mode", mode)
	_ui_layer.add_child(screen)
	_current_screen = screen
	screen.connect("slot_chosen", _on_slot_chosen)
	screen.connect("back_requested", show_main_menu)


func _on_slot_chosen(slot: int, mode: String) -> void:
	match mode:
		"new":
			# Novo jogo: cria a sessão no slot escolhido e grava o save inicial.
			GameState.start_new_game(slot)
			SaveManager.save_game()
			_start_game()
		"continue":
			if SaveManager.load_into_game(slot):
				_start_game()
			else:
				_open_save_select("continue")
		"shop":
			if SaveManager.load_into_game(slot):
				_show_shop()
			else:
				_open_save_select("shop")


# ---------------------------------------------------------------------------
# Loja
# ---------------------------------------------------------------------------

func _show_shop() -> void:
	if GameState.current_slot < 0:
		_open_save_select("shop")
		return
	get_tree().paused = false
	_clear_screen()
	var screen := _set_screen(SHOP_SCENE)
	if screen == null:
		return
	screen.connect("back_requested", show_main_menu)


# ---------------------------------------------------------------------------
# Configurações (abertas pelo menu principal)
# ---------------------------------------------------------------------------

func _open_settings_menu() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		return
	_settings_overlay = load(SETTINGS_SCENE).instantiate() as CanvasLayer
	add_child(_settings_overlay)
	_settings_overlay.connect("closed", _on_settings_closed)


func _on_settings_closed() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		remove_child(_settings_overlay)
		_settings_overlay.queue_free()
	_settings_overlay = null
	# As dicas do menu podem ter mudado; reconstrói a tela atual do menu.
	if _game == null and _current_screen != null and _current_screen.scene_file_path == MENU_SCENE:
		show_main_menu()


# ---------------------------------------------------------------------------
# Jogo
# ---------------------------------------------------------------------------

func _start_game() -> void:
	_clear_screen()
	_free_game()
	get_tree().paused = false
	var game_scene := load(GAME_SCENE) as PackedScene
	if game_scene == null:
		push_warning("Main: cena do jogo não encontrada.")
		show_main_menu()
		return
	_game = game_scene.instantiate()
	add_child(_game)
	_game.connect("exit_to_menu_requested", _on_game_exit_to_menu)
	_game.call("begin_stage")


func _on_game_exit_to_menu() -> void:
	_free_game()
	show_main_menu()


func _free_game() -> void:
	if _game != null and is_instance_valid(_game):
		if _game.get_parent() == self:
			remove_child(_game)
		_game.queue_free()
	_game = null
	if is_inside_tree():
		get_tree().paused = false


# ---------------------------------------------------------------------------
# Utilitários
# ---------------------------------------------------------------------------

func _set_screen(scene_path: String) -> Control:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("Main: tela não encontrada em '%s'." % scene_path)
		return null
	var screen := packed.instantiate() as Control
	_ui_layer.add_child(screen)
	_current_screen = screen
	return screen


func _clear_screen() -> void:
	if _current_screen != null and is_instance_valid(_current_screen):
		if _current_screen.get_parent() == _ui_layer:
			_ui_layer.remove_child(_current_screen)
		_current_screen.queue_free()
	_current_screen = null


func _quit_game() -> void:
	AudioManager.stop_music()
	get_tree().quit()
