class_name GroundStrike
extends Node2D
## Ataque de área no chão, com aviso visual (telegraph) antes de acertar.
## Usado por ataques de boss como "Erro 500" e ondas de choque.

var data: AttackData = null
var source: Node = null
var target: Node = null
var radius: float = 80.0
var delay: float = 0.55
var strike_color: Color = Color("#ff5d5d")
var age: float = 0.0
var _triggered: bool = false
var _done_age: float = 0.0
var arena: Node = null


func setup(p_source: Node, p_data: AttackData, p_target: Node, p_radius: float, p_delay: float,
		p_color: Color, p_arena: Node = null) -> void:
	source = p_source
	data = p_data
	target = p_target
	radius = p_radius
	delay = maxf(0.05, p_delay)
	strike_color = p_color
	arena = p_arena


func _ready() -> void:
	z_index = 9
	set_process(true)


func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if not _triggered and age >= delay:
		_triggered = true
		_done_age = age
		_strike()
	if _triggered and age >= _done_age + 0.38:
		queue_free()


func _strike() -> void:
	var world_pos := global_position
	GameFX.burst(get_parent(), world_pos + Vector2(0, -10), strike_color, 26, 420.0, 0.5, 1.2)
	GameFX.burst(get_parent(), world_pos + Vector2(0, -10), Color(1, 1, 1, 0.9), 10, 260.0, 0.35, 1.0)
	if data == null:
		return
	if target != null and is_instance_valid(target) and not target.knocked_out:
		var dx: float = target.global_position.x - world_pos.x
		# O alvo é atingido se o corpo dele estiver dentro do raio (com tolerância).
		if absf(dx) <= radius + 26.0:
			var dir := 1
			if source != null and is_instance_valid(source):
				dir = 1 if target.global_position.x >= source.global_position.x else -1
			else:
				dir = 1 if dx >= 0.0 else -1
			target.take_hit(data, source if (source != null and is_instance_valid(source)) else null, {
				"direction": dir,
				"area_attack": true,
				"damage_override": data.damage,
			})


func _draw() -> void:
	if not _triggered:
		var progress := clampf(age / delay, 0.0, 1.0)
		var pulse := 0.55 + 0.25 * sin(age * 22.0)
		# Círculo externo do aviso.
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(strike_color.r, strike_color.g, strike_color.b, 0.55 * pulse), 3.0, true)
		draw_arc(Vector2.ZERO, radius * progress, align_from_center(), align_from_center() + TAU, 48, Color(1, 1, 1, 0.75), 2.0, true)
		# Mira central.
		draw_line(Vector2(-18, 0), Vector2(18, 0), Color(strike_color.r, strike_color.g, strike_color.b, 0.8), 2.0, true)
		draw_line(Vector2(0, -18), Vector2(0, 18), Color(strike_color.r, strike_color.g, strike_color.b, 0.8), 2.0, true)
		# Faixa de impacto no chão.
		draw_rect(Rect2(-radius, -4, radius * 2.0, 8), Color(strike_color.r, strike_color.g, strike_color.b, 0.22), true)
	else:
		var t := clampf((age - _done_age) / 0.38, 0.0, 1.0)
		var alpha := 1.0 - t
		var r := radius * (0.55 + 0.65 * t)
		draw_circle(Vector2(0, -8), r, Color(strike_color.r, strike_color.g, strike_color.b, 0.28 * alpha))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1, 1, 1, 0.9 * alpha), 5.0 * alpha + 1.0, true)
		draw_arc(Vector2.ZERO, r * 0.7, 0.0, TAU, 40, Color(strike_color.r, strike_color.g, strike_color.b, alpha), 3.0, true)


func align_from_center() -> float:
	return -PI * 0.5
