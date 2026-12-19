class_name GameFX
extends RefCounted
## Utilitários de efeitos visuais: partículas GPUParticles2D e explosões curtas.

static var _soft_texture: GradientTexture2D = null


## Textura radial branca com alpha, usada como draw_pass das partículas.
static func soft_texture() -> GradientTexture2D:
	if _soft_texture != null:
		return _soft_texture
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1),
		Color(1, 1, 1, 0.75),
		Color(1, 1, 1, 0),
	])
	var texture := GradientTexture2D.new()
	texture.width = 24
	texture.height = 24
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	_soft_texture = texture
	return texture


## Cria um emissor GPUParticles2D configurado.
static func make_particles(color: Color, amount: int = 24, lifetime: float = 0.55,
		one_shot: bool = true, explosiveness: float = 0.9, speed_min: float = 120.0,
		speed_max: float = 360.0, gravity: float = 500.0, size: float = 1.0,
		spread: float = 180.0) -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.amount = maxi(1, amount)
	particles.lifetime = maxf(0.05, lifetime)
	particles.one_shot = one_shot
	particles.explosiveness = clampf(explosiveness, 0.0, 1.0)
	particles.randomness = 0.4
	particles.local_coords = false
	particles.texture = soft_texture()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.z_index = 30

	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 8.0
	material.direction = Vector3(0, -1, 0)
	material.spread = spread
	material.initial_velocity_min = speed_min
	material.initial_velocity_max = speed_max
	material.gravity = Vector3(0, gravity, 0)
	material.damping_min = 20.0
	material.damping_max = 80.0
	material.scale_min = 0.55 * size
	material.scale_max = 1.25 * size
	material.color = color
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.15))
	var scale_texture := CurveTexture.new()
	scale_texture.curve = scale_curve
	material.scale_curve = scale_texture
	particles.process_material = material
	return particles


## Cria uma explosão curta de partículas em uma posição do mundo.
## parent deve ser um Node2D (por exemplo, a camada de efeitos da arena).
static func burst(parent: Node, global_pos: Vector2, color: Color, amount: int = 20,
		speed: float = 340.0, lifetime: float = 0.45, size: float = 1.0) -> GPUParticles2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var particles := make_particles(color, amount, lifetime, true, 0.88, speed * 0.35, speed, 480.0, size)
	if parent is Node2D:
		particles.position = parent.to_local(global_pos)
	parent.add_child(particles)
	particles.emitting = true
	var tree := parent.get_tree()
	if tree != null:
		tree.create_timer(lifetime + 0.7).timeout.connect(func() -> void:
			if is_instance_valid(particles):
				particles.queue_free()
		)
	return particles
