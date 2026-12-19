extends Node2D
## Arena de luta.
## Contém ParallaxBackground (2 camadas), piso, limites laterais, pontos de spawn,
## câmera com tremor e camadas de projéteis/efeitos.
## Cada arena de boss herda de arena_base.tscn e só troca o boss_id.

@export var boss_id: String = "matematica"
@export var left_bound: float = 90.0
@export var right_bound: float = 1190.0
@export var floor_y: float = 560.0

var theme_color: Color = Color("#7b61ff")
var _drift_time: float = 0.0
var _parallax: ParallaxBackground = null
var _camera: Camera2D = null
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_strength: float = 0.0
var _ambient: GPUParticles2D = null


func _ready() -> void:
	add_to_group("arena")
	_parallax = get_node_or_null("ParallaxBackground") as ParallaxBackground
	_camera = get_node_or_null("Camera2D") as Camera2D
	var data: BossData = GameData.boss_data(boss_id)
	if data != null:
		theme_color = data.theme_color
		_apply_texture("ParallaxBackground/FarLayer/Background", data.arena_bg_path)
		_apply_texture("ParallaxBackground/NearLayer/Foreground", data.arena_fg_path)
	var lb := get_node_or_null("LeftBound") as Marker2D
	var rb := get_node_or_null("RightBound") as Marker2D
	if lb != null:
		left_bound = lb.position.x
	if rb != null:
		right_bound = rb.position.x
	_spawn_ambient_particles()


func _apply_texture(path: String, texture_path: String) -> void:
	if texture_path == "" or not ResourceLoader.exists(texture_path):
		return
	var node := get_node_or_null(path) as Sprite2D
	if node == null:
		return
	node.texture = load(texture_path) as Texture2D


func _spawn_ambient_particles() -> void:
	var tint := Color(theme_color.r, theme_color.g, theme_color.b, 0.55)
	_ambient = GameFX.make_particles(tint, 18, 6.0, false, 0.0, 8.0, 30.0, -14.0, 0.7, 85.0)
	_ambient.local_coords = false
	_ambient.position = Vector2(760, 430)
	_ambient.z_index = 11
	_ambient.emitting = true
	add_child(_ambient)


func get_fx_parent() -> Node:
	return get_node_or_null("Effects")


func get_projectile_parent() -> Node:
	return get_node_or_null("Projectiles")


func get_bounds() -> Vector2:
	return Vector2(left_bound, right_bound)


func get_floor_y() -> float:
	return floor_y


func get_spawn_player() -> Vector2:
	var marker := get_node_or_null("SpawnPlayer") as Marker2D
	return marker.position if marker != null else Vector2(350, floor_y)


func get_spawn_boss() -> Vector2:
	var marker := get_node_or_null("SpawnBoss") as Marker2D
	return marker.position if marker != null else Vector2(930, floor_y)


func shake(strength: float, duration: float) -> void:
	# Mantém o tremor mais forte se já houver um tremor em andamento.
	if strength >= _shake_strength * (_shake_time / maxf(_shake_duration, 0.01)):
		_shake_strength = strength
		_shake_duration = maxf(duration, 0.05)
		_shake_time = _shake_duration


func _process(delta: float) -> void:
	_drift_time += delta
	# Parallax: leve deriva + deslocamento suave conforme o centro da luta.
	var mid_x := 640.0
	if _parallax != null:
		_parallax.scroll_offset.x = sin(_drift_time * 0.22) * 30.0
		_parallax.scroll_offset.y = sin(_drift_time * 0.17) * 8.0
	if _camera != null:
		if _shake_time > 0.0:
			_shake_time = maxf(0.0, _shake_time - delta)
			var factor := _shake_time / maxf(_shake_duration, 0.01)
			var amp := _shake_strength * factor * factor
			_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amp
		else:
			_camera.offset = Vector2.ZERO
			_shake_strength = 0.0
	# Se a câmera não estiver ativa por algum motivo, usa o tremor via posição.
	mid_x = clampf(mid_x, 0.0, 1600.0)
