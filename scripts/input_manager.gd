class_name InputManager
extends RefCounted
## Configuração e remapeamento de controles usando InputMap e InputEvent.
##
## Cada ação tem duas entradas: uma de teclado ("key") e uma de gamepad ("joy").
## Os eventos ficam no InputMap e podem ser trocados em tempo real.
## A persistência em user://settings.cfg é responsabilidade do SaveManager.

const ACTION_ORDER: Array[String] = [
	"move_left", "move_right", "jump", "crouch",
	"attack_light", "attack_heavy", "block", "pause",
]

const ACTION_INFO := {
	"move_left": {"label": "Mover para a esquerda"},
	"move_right": {"label": "Mover para a direita"},
	"jump": {"label": "Pular"},
	"crouch": {"label": "Agachar"},
	"attack_light": {"label": "Ataque Normal"},
	"attack_heavy": {"label": "Ataque Pesado"},
	"block": {"label": "Defesa"},
	"pause": {"label": "Pausa"},
}

## Entradas padrão. physical_keycode e botões/eixos seguem os enums da Godot.
const DEFAULTS := {
	"move_left": {
		"key": {"type": "key", "physical_keycode": KEY_A},
		"joy": {"type": "joy_axis", "axis": JOY_AXIS_LEFT_X, "axis_value": -1.0},
	},
	"move_right": {
		"key": {"type": "key", "physical_keycode": KEY_D},
		"joy": {"type": "joy_axis", "axis": JOY_AXIS_LEFT_X, "axis_value": 1.0},
	},
	"jump": {
		"key": {"type": "key", "physical_keycode": KEY_W},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_A},
	},
	"crouch": {
		"key": {"type": "key", "physical_keycode": KEY_S},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_B},
	},
	"attack_light": {
		"key": {"type": "key", "physical_keycode": KEY_J},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_X},
	},
	"attack_heavy": {
		"key": {"type": "key", "physical_keycode": KEY_K},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_Y},
	},
	"block": {
		"key": {"type": "key", "physical_keycode": KEY_L},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_RIGHT_SHOULDER},
	},
	"pause": {
		"key": {"type": "key", "physical_keycode": KEY_ESCAPE},
		"joy": {"type": "joy_button", "button_index": JOY_BUTTON_START},
	},
}

const JOY_BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-Pad ↑", JOY_BUTTON_DPAD_DOWN: "D-Pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-Pad ←", JOY_BUTTON_DPAD_RIGHT: "D-Pad →",
}


static func device_label(device: String) -> String:
	return "Teclado" if device == "key" else "Gamepad"


## Garante que todas as ações existem no InputMap com suas entradas padrão.
static func ensure_defaults() -> void:
	for action in ACTION_ORDER:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		if InputMap.action_get_events(action).is_empty():
			InputMap.action_add_event(action, _event_from_descriptor(DEFAULTS[action]["key"]))
			InputMap.action_add_event(action, _event_from_descriptor(DEFAULTS[action]["joy"]))


## Aplica entrada salva (vinda do settings.cfg). Entradas ausentes usam o padrão.
static func apply_saved_bindings(bindings: Dictionary) -> void:
	ensure_defaults()
	for action in ACTION_ORDER:
		var saved: Dictionary = bindings.get(action, {})
		for device in ["key", "joy"]:
			var desc = saved.get(device, null)
			if desc is Dictionary and not (desc as Dictionary).is_empty():
				var event := _event_from_descriptor(desc)
				if event != null:
					_set_action_event(action, device, event, false)


## Volta todas as ações para as entradas padrão.
static func reset_to_defaults() -> void:
	ensure_defaults()
	for action in ACTION_ORDER:
		for event in InputMap.action_get_events(action):
			InputMap.action_erase_event(action, event)
		InputMap.action_add_event(action, _event_from_descriptor(DEFAULTS[action]["key"]))
		InputMap.action_add_event(action, _event_from_descriptor(DEFAULTS[action]["joy"]))


## Retorna o InputEvent atual de uma ação/dispositivo (ou null).
static func get_event(action: String, device: String) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event in InputMap.action_get_events(action):
		if _event_matches_device(event, device):
			return event
	return null


## Retorna o descritor serializável (Dictionary) da entrada atual.
static func get_descriptor(action: String, device: String) -> Dictionary:
	var event := get_event(action, device)
	if event == null:
		return {}
	return event_to_descriptor(event, device)


## Texto amigável para mostrar na interface.
static func describe_descriptor(desc: Dictionary, device: String) -> String:
	if desc.is_empty():
		return "—"
	var kind := str(desc.get("type", ""))
	if kind == "key":
		var code := int(desc.get("physical_keycode", 0))
		if code == 0:
			code = int(desc.get("keycode", 0))
		return OS.get_keycode_string(code)
	if kind == "joy_button":
		var button := int(desc.get("button_index", -1))
		return str(JOY_BUTTON_NAMES.get(button, "Botão %d" % button))
	if kind == "joy_axis":
		var axis := int(desc.get("axis", 0))
		var value := float(desc.get("axis_value", 0.0))
		if axis == JOY_AXIS_LEFT_X:
			return "Analógico ←" if value < 0.0 else "Analógico →"
		if axis == JOY_AXIS_LEFT_Y:
			return "Analógico ↑" if value < 0.0 else "Analógico ↓"
		return "Eixo %d %s" % [axis, "(-)" if value < 0.0 else "(+)"]
	return "?"


static func describe_current(action: String, device: String) -> String:
	return describe_descriptor(get_descriptor(action, device), device)


## Converte um InputEvent em descritor serializável (JSON/ConfigFile).
static func event_to_descriptor(event: InputEvent, device: String = "") -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		var physical := int(key.physical_keycode)
		var logical := int(key.keycode)
		if physical == 0 and logical == 0:
			return {}
		return {"type": "key", "physical_keycode": physical, "keycode": logical}
	if event is InputEventJoypadButton:
		return {"type": "joy_button", "button_index": int((event as InputEventJoypadButton).button_index)}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < 0.5:
			return {}
		return {"type": "joy_axis", "axis": int(motion.axis), "axis_value": 1.0 if motion.axis_value > 0.0 else -1.0}
	return {}


static func _event_from_descriptor(desc: Dictionary) -> InputEvent:
	var kind := str(desc.get("type", ""))
	match kind:
		"key":
			var key := InputEventKey.new()
			var physical := int(desc.get("physical_keycode", 0))
			var logical := int(desc.get("keycode", 0))
			if physical != 0:
				key.physical_keycode = physical as Key
			else:
				key.keycode = logical as Key
			return key
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = int(desc.get("button_index", 0)) as JoyButton
			return button
		"joy_axis":
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(desc.get("axis", 0)) as JoyAxis
			motion.axis_value = 1.0 if float(desc.get("axis_value", 1.0)) >= 0.0 else -1.0
			return motion
	return null


## Remapeia uma ação/dispositivo para um novo evento.
## Se o evento já estiver em outra ação, as duas trocam de entrada (swap).
## Retorna true se o remapeamento foi aplicado.
static func rebind(action: String, device: String, event: InputEvent) -> bool:
	if not ACTION_ORDER.has(action) or not (device in ["key", "joy"]):
		return false
	if event == null:
		return false
	var desc := event_to_descriptor(event, device)
	if desc.is_empty():
		return false
	var new_event := _event_from_descriptor(desc)
	if new_event == null:
		return false
	ensure_defaults()
	_set_action_event(action, device, new_event, true)
	return true


static func _event_matches_device(event: InputEvent, device: String) -> bool:
	if device == "key":
		return event is InputEventKey
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func _same_event(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var pa := ka.physical_keycode if ka.physical_keycode != 0 else ka.keycode
		var pb := kb.physical_keycode if kb.physical_keycode != 0 else kb.keycode
		return pa == pb
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var ma := a as InputEventJoypadMotion
		var mb := b as InputEventJoypadMotion
		return ma.axis == mb.axis and signf(ma.axis_value) == signf(mb.axis_value)
	return false


static func _set_action_event(action: String, device: String, event: InputEvent, resolve_conflicts: bool) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	var old_event := get_event(action, device)
	# Remove as entradas antigas do mesmo dispositivo nesta ação.
	for existing in InputMap.action_get_events(action):
		if _event_matches_device(existing, device):
			InputMap.action_erase_event(action, existing)
	if resolve_conflicts:
		# Tira o evento novo de qualquer outra ação e devolve o evento antigo para ela.
		for other in ACTION_ORDER:
			if other == action:
				continue
			for existing in InputMap.action_get_events(other):
				if _event_matches_device(existing, device) and _same_event(existing, event):
					InputMap.action_erase_event(other, existing)
					if old_event != null and not _same_event(old_event, event) and get_event(other, device) == null:
						InputMap.action_add_event(other, old_event)
					break
	InputMap.action_add_event(action, event)
