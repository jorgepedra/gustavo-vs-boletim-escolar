class_name Pigeon
extends Node2D
## Pombo Médico: pombo de terno branco que acompanha o Gustavo durante a cura.
## Desenhado proceduralmente para combinar com a arte em SVG do jogo.

var target: Fighter = null
var _time: float = 0.0
var _wobble: float = 0.0


func setup(p_target: Fighter, start_global_pos: Vector2) -> void:
	target = p_target
	global_position = start_global_pos
	z_index = 26
	_wobble = randf() * TAU
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if target != null and is_instance_valid(target):
		var dir := 1.0 if target.facing >= 0 else -1.0
		var desired := target.global_position + Vector2(-dir * 68.0 + sin(_time * 2.1 + _wobble) * 16.0, -212.0 + sin(_time * 3.2 + _wobble) * 11.0)
		global_position = global_position.lerp(desired, 1.0 - exp(-6.5 * delta))
	queue_redraw()


func _draw() -> void:
	var bob := sin(_time * 9.0) * 3.0
	var wing := sin(_time * 15.0) * 0.55
	var coat_white := Color("#f7fbff")
	var coat_shadow := Color("#cdd9ea")
	var beak := Color("#ffbf47")
	var red := Color("#ef4444")
	var ink := Color("#1c2233")

	# Sombra/aura de cura.
	draw_circle(Vector2(0, 4), 30.0 + 2.0 * sin(_time * 5.0), Color(0.55, 1.0, 0.78, 0.10))
	draw_arc(Vector2(0, 4), 34.0 + 3.0 * sin(_time * 4.0), 0.0, TAU, 28, Color(0.62, 1.0, 0.82, 0.28), 2.0, true)

	# Asas (abertas, batendo). Usa triângulos simples para nunca haver autointerseção.
	var wing_tip := Vector2(-24.0 - 8.0 * wing, -6.0 - 15.0 * wing)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7, 0 + bob), Vector2(-27, 10 + bob), wing_tip + Vector2(6, 20),
	]), coat_shadow)
	draw_colored_polygon(PackedVector2Array([
		Vector2(7, 0 + bob), Vector2(27, 10 + bob), Vector2(21.0 - 8.0 * wing, 26.0 - 15.0 * wing),
	]), coat_white)
	# Patinhas.
	draw_line(Vector2(-5, 21 + bob), Vector2(-7, 31 + bob), beak, 2.5, true)
	draw_line(Vector2(5, 21 + bob), Vector2(7, 31 + bob), beak, 2.5, true)
	# Corpo com terno branco.
	draw_circle(Vector2(0, 8 + bob), 18.0, coat_white)
	draw_arc(Vector2(0, 8 + bob), 18.0, 0.3, 2.8, 20, coat_shadow, 2.0, true)
	# Lapelas e gravata.
	draw_line(Vector2(-7, 0 + bob), Vector2(0, 15 + bob), coat_shadow, 2.0, true)
	draw_line(Vector2(7, 0 + bob), Vector2(0, 15 + bob), coat_shadow, 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-3, 3 + bob), Vector2(3, 3 + bob), Vector2(1.5, 16 + bob), Vector2(-1.5, 16 + bob),
	]), Color("#38bdf8"))
	# Cruz vermelha de médico no peito.
	draw_rect(Rect2(7, 6 + bob, 3.5, 11), red, true)
	draw_rect(Rect2(3.25, 9.75 + bob, 11, 3.5), red, true)
	# Cabeça.
	draw_circle(Vector2(0, -14 + bob), 11.5, coat_white)
	draw_circle(Vector2(-2, -17 + bob), 6.0, Color("#e8f0fb"))
	# Bico.
	draw_colored_polygon(PackedVector2Array([
		Vector2(9, -15 + bob), Vector2(20, -11 + bob), Vector2(9, -8 + bob),
	]), beak)
	draw_line(Vector2(10, -11 + bob), Vector2(18, -11 + bob), Color("#c8861b"), 1.5, true)
	# Olho.
	draw_circle(Vector2(5.5, -17 + bob), 2.6, ink)
	draw_circle(Vector2(6.3, -17.8 + bob), 0.9, Color.WHITE)
	# Espelho de médico na testa.
	draw_circle(Vector2(0, -25 + bob), 4.8, Color("#94a3b8"))
	draw_circle(Vector2(0, -25 + bob), 3.3, Color("#dbeafe"))
	draw_arc(Vector2(0, -25 + bob), 4.8, 0.0, TAU, 16, Color("#475569"), 1.5, true)
	draw_line(Vector2(-4.5, -26 + bob), Vector2(-2.5, -28 + bob), Color.WHITE, 1.2, true)
	# Brilhos de cura.
	for i in range(3):
		var a := _time * 1.7 + float(i) * TAU / 3.0
		var spark := Vector2(cos(a) * 27.0, sin(a * 1.3) * 22.0 - 10.0)
		_draw_plus(spark, 4.0, Color(0.62, 1.0, 0.8, 0.8))


func _draw_plus(center: Vector2, arm: float, color: Color) -> void:
	draw_rect(Rect2(center.x - arm * 0.33, center.y - arm, arm * 0.66, arm * 2.0), color, true)
	draw_rect(Rect2(center.x - arm, center.y - arm * 0.33, arm * 2.0, arm * 0.66), color, true)
