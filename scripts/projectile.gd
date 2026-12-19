class_name Projectile
extends Area2D
## Projétil Area2D. Detecta hurtboxes na camada 2 e aplica o AttackData do golpe.
## Estilos visuais: sweat, math, word, ai, whistle, db, css, api, git, mobile, multi.

const STYLE_INFO := {
	"sweat": {"color": Color("#5fd7ff"), "glyph": "", "trail": 1},
	"math": {"color": Color("#ffd166"), "glyph": "=", "trail": 0},
	"word": {"color": Color("#ff8fa3"), "glyph": "Ab", "trail": 0},
	"ai": {"color": Color("#b388ff"), "glyph": "AI", "trail": 0},
	"whistle": {"color": Color("#7df9ff"), "glyph": "!", "trail": 0},
	"db": {"color": Color("#4ade80"), "glyph": "DB", "trail": 0},
	"css": {"color": Color("#ff6b9d"), "glyph": "{ }", "trail": 0},
	"api": {"color": Color("#ff5d5d"), "glyph": "500", "trail": 0},
	"git": {"color": Color("#ff9f43"), "glyph": "Git", "trail": 0},
	"mobile": {"color": Color("#60a5fa"), "glyph": "App", "trail": 0},
	"multi": {"color": Color("#f472b6"), "glyph": "*", "trail": 0},
}

var data: AttackData = null
var source: Node = null
var direction: int = 1
var speed: float = 600.0
var velocity: Vector2 = Vector2.ZERO
var lifetime: float = 3.5
var age: float = 0.0
var style: String = "sweat"
var radius: float = 20.0
var damage_scale: float = 1.0
var color: Color = Color.WHITE
var glyph: String = ""
var hit_targets: Array = []
var arena: Node = null
var _shape_node: CollisionShape2D = null
var _dead: bool = false
var _spin: float = 0.0


## Configura o projétil. Chame antes de add_child().
func setup(p_source: Node, p_data: AttackData, p_direction: int, p_velocity: Vector2 = Vector2.ZERO,
		opts: Dictionary = {}) -> void:
	source = p_source
	data = p_data
	direction = 1 if p_direction >= 0 else -1
	speed = float(opts.get("speed", data.projectile_speed if data != null else 600.0))
	radius = float(opts.get("radius", data.projectile_size if data != null else 20.0))
	style = str(opts.get("style", data.projectile_style if data != null else "sweat"))
	if not STYLE_INFO.has(style):
		style = "sweat"
	damage_scale = float(opts.get("damage_scale", data.projectile_damage_scale if data != null else 1.0))
	lifetime = float(opts.get("lifetime", 3.5))
	color = opts.get("color", STYLE_INFO[style]["color"])
	glyph = str(opts.get("glyph", STYLE_INFO[style]["glyph"]))
	if p_velocity != Vector2.ZERO:
		velocity = p_velocity
	else:
		velocity = Vector2(float(direction) * speed, 0.0)
	_spin = 0.0
	_ensure_shape()
	queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	input_pickable = false
	z_index = 12
	_ensure_shape()
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	queue_redraw()


func _ensure_shape() -> void:
	_shape_node = get_node_or_null("CollisionShape2D")
	if _shape_node == null:
		_shape_node = CollisionShape2D.new()
		_shape_node.name = "CollisionShape2D"
		add_child(_shape_node)
	if _shape_node.shape == null or not (_shape_node.shape is CircleShape2D):
		_shape_node.shape = CircleShape2D.new()
	(_shape_node.shape as CircleShape2D).radius = maxf(6.0, radius)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	age += delta
	global_position += velocity * delta
	_spin += delta * 5.0
	queue_redraw()
	if age >= lifetime:
		queue_free()
		return
	# Fora dos limites da arena: desaparece.
	var left := 60.0
	var right := 1220.0
	if source != null and is_instance_valid(source) and source.arena != null and source.arena.has_method("get_bounds"):
		var bounds: Vector2 = source.arena.get_bounds()
		left = bounds.x - 70.0
		right = bounds.y + 70.0
	if global_position.x < left or global_position.x > right or global_position.y > 650.0 or global_position.y < -80.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _dead or data == null or not (area is Hurtbox):
		return
	var hurtbox := area as Hurtbox
	var target = hurtbox.fighter
	if target == null or not is_instance_valid(target) or not hurtbox.is_active:
		return
	if source != null and is_instance_valid(target) and target == source:
		return
	if hit_targets.has(target):
		return
	var target_team := str(target.team)
	if source != null and is_instance_valid(source) and target_team == str(source.team):
		return
	hit_targets.append(target)
	var travel_dir := 1 if velocity.x >= 0.0 else -1
	if absf(velocity.x) < 1.0:
		travel_dir = direction
	var options := {
		"direction": travel_dir,
		"projectile": true,
		"damage_override": data.damage * damage_scale,
		"hitstun": data.hitstun,
	}
	var applied: bool = target.take_hit(data, source if (source != null and is_instance_valid(source)) else null, options)
	_explode(applied)


func _explode(_applied: bool) -> void:
	if _dead:
		return
	_dead = true
	var parent := get_parent()
	if parent != null:
		GameFX.burst(parent, global_position, color, 12, 230.0, 0.32, 0.9)
	queue_free()


func _draw() -> void:
	var c := color
	# Rastro.
	if STYLE_INFO.get(style, {}).get("trail", 0) == 1:
		var dir := velocity.normalized()
		for i in range(3):
			var offset := -dir * (radius * 0.9 + float(i) * radius * 0.7)
			var a := 0.35 - float(i) * 0.1
			draw_circle(offset, radius * (0.75 - float(i) * 0.15), Color(c.r, c.g, c.b, a))
	# Halo.
	draw_circle(Vector2.ZERO, radius * 1.45, Color(c.r, c.g, c.b, 0.16))
	draw_circle(Vector2.ZERO, radius * 1.12, Color(c.r, c.g, c.b, 0.30))
	if style == "sweat":
		# Gota de suor: círculo + ponta.
		draw_circle(Vector2.ZERO, radius, c)
		draw_circle(Vector2(radius * 0.25, -radius * 0.25), radius * 0.55, Color(1, 1, 1, 0.72))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-radius * 0.1, -radius * 1.9),
			Vector2(radius * 0.7, -radius * 0.4),
			Vector2(-radius * 0.75, -radius * 0.4),
		]), c)
	else:
		draw_circle(Vector2.ZERO, radius, Color(0.07, 0.08, 0.16, 0.96))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, c, 4.0, true)
		draw_arc(Vector2.ZERO, radius * 0.72, -_spin, -_spin + PI * 1.25, 16, Color(1, 1, 1, 0.35), 2.0, true)
		if glyph != "":
			var font := ThemeDB.fallback_font
			var font_size := int(maxf(11.0, radius * (1.0 if glyph.length() <= 2 else 0.72)))
			var text_size := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var baseline := Vector2(-text_size.x * 0.5, text_size.y * 0.30)
			draw_string(font, baseline, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.96))
