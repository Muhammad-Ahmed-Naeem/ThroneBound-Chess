class_name VFXController
extends Node3D

var _spark_mesh: QuadMesh
var _proc_mat: ParticleProcessMaterial

var _smoke_mesh: QuadMesh
var _smoke_proc: ParticleProcessMaterial

var _magic_proc: ParticleProcessMaterial
var _flares: Array[QuadMesh] = []
var _bursts: Array[Burst] = []
var _next := 0
var _shake: Tween
var _pivot_origin: Vector3
var projectiles: Array[ProjectileController] = []

class Burst:
	var root := Node3D.new()
	var light := OmniLight3D.new()
	var core := MeshInstance3D.new()
	var sparks := GPUParticles3D.new()
	var dust := GPUParticles3D.new()
	var animation: Tween

	func stop() -> void:
		if animation:
			animation.kill()
		root.hide()
		sparks.emitting = false
		dust.emitting = false

var _star_mat: StandardMaterial3D

func _ready() -> void:
	_init_resources()
	for type in [ProjectileController.ProjectileType.MAGICAL, ProjectileController.ProjectileType.PHYSICAL_ARROW]:
		var prototype := ProjectileController.prepare(self, type)
		projectiles.append(prototype)
		if type == ProjectileController.ProjectileType.PHYSICAL_ARROW:
			for i in 2:
				projectiles.append(ProjectileController.prepare(self, type, prototype))
	# Room for overlapping dust from two full volleys plus power-up.
	for i in 8:
		var burst := Burst.new()
		_bursts.append(burst)
		add_child(burst.root)
		for node in [burst.light, burst.core, burst.sparks, burst.dust]:
			burst.root.add_child(node)
		burst.core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_configure(burst.sparks, _spark_mesh, _proc_mat, 36, 0.45)
		_configure(burst.dust, _smoke_mesh, _smoke_proc, 12, 1.2)
		burst.stop()

# Submit the real particle and additive pipelines behind the opaque table
# during the scene fade. Lights stay off and the regular pool remains bounded.
func warm_up() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 2:
		var burst := _bursts[i]
		burst.root.position = Vector3(7,-6,7)
		burst.light.light_energy = 0
		burst.core.mesh = _flares[i]
		burst.sparks.process_material = _proc_mat if i == 0 else _magic_proc
		burst.root.show()
		burst.sparks.restart()
		burst.dust.restart()
	for shot in projectiles:
		shot.position = Vector3(7,-6,7)
		shot.show()
		shot._trail_particles.restart()
		if shot._glow_light:
			shot._glow_light.light_energy = 0
	await get_tree().process_frame
	await get_tree().process_frame
	for burst in _bursts:
		if not burst.animation:
			burst.stop()
	for shot in projectiles:
		if not shot._is_launched:
			shot.cancel()

func _load_tex(filename: String) -> Texture2D:
	var path = "res://assets/vfx/" + filename
	if ResourceLoader.exists(path): return load(path)
	if FileAccess.file_exists(path):
		var img = Image.load_from_file(path)
		if img: return ImageTexture.create_from_image(img)
	return null

func _init_resources() -> void:
	var tex_spark = _load_tex("spark_01.png")
	var tex_star = _load_tex("star_04.png")
	var tex_smoke = _load_tex("smoke_04.png")
	
	# 1. STAR CORE (The initial bright flare)
	_star_mat = StandardMaterial3D.new()
	if tex_star: _star_mat.albedo_texture = tex_star
	_star_mat.albedo_color = Color(3.0, 2.5, 2.0) # HDR White/Yellow
	_star_mat.emission_enabled = true
	_star_mat.emission = Color(1.0, 0.8, 0.5)
	_star_mat.emission_energy_multiplier = 4.0
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_star_mat.disable_receive_shadows = true
	
	# 2. SPARKS (High velocity, trailing sparks)
	var spark_mat = StandardMaterial3D.new()
	if tex_spark: spark_mat.albedo_texture = tex_spark
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark_mat.billboard_keep_scale = true
	spark_mat.vertex_color_use_as_albedo = true # Critical for color_ramp to work
	
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.15, 0.8) # Thin, long streaks
	_spark_mesh.material = spark_mat
	
	_proc_mat = ParticleProcessMaterial.new()
	_proc_mat.direction = Vector3(0, 1, 0)
	_proc_mat.spread = 180.0
	_proc_mat.initial_velocity_min = 12.0
	_proc_mat.initial_velocity_max = 24.0
	_proc_mat.gravity = Vector3(0, -25.0, 0)
	_proc_mat.particle_flag_align_y = true
	
	# Fade from White-Hot to Deep Red to Transparent
	var spark_grad = Gradient.new()
	spark_grad.set_color(0, Color(4.0, 3.5, 2.5, 1.0)) # Super bright core
	spark_grad.add_point(0.4, Color(2.0, 0.5, 0.0, 1.0)) # Cools down to orange
	spark_grad.set_color(2, Color(1.0, 0.1, 0.0, 0.0)) # Fades to red transparency
	var spark_tex = GradientTexture1D.new()
	spark_tex.gradient = spark_grad
	_proc_mat.color_ramp = spark_tex
	
	# 3. SMOKE/DUST (Lingering impact weight)
	var smoke_mat = StandardMaterial3D.new()
	if tex_smoke: smoke_mat.albedo_texture = tex_smoke
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke_mat.vertex_color_use_as_albedo = true
	
	_smoke_mesh = QuadMesh.new()
	_smoke_mesh.size = Vector2(1.5, 1.5)
	_smoke_mesh.material = smoke_mat
	
	_smoke_proc = ParticleProcessMaterial.new()
	_smoke_proc.direction = Vector3(0, 1, 0)
	_smoke_proc.spread = 90.0
	_smoke_proc.initial_velocity_min = 1.0
	_smoke_proc.initial_velocity_max = 3.5
	_smoke_proc.gravity = Vector3(0, 0.5, 0) # Slowly rises
	_smoke_proc.scale_min = 0.5
	_smoke_proc.scale_max = 1.5
	_smoke_proc.angle_min = 0.0
	_smoke_proc.angle_max = 360.0
	
	var smoke_grad = Gradient.new()
	smoke_grad.set_color(0, Color(0.1, 0.1, 0.1, 0.6))
	smoke_grad.set_color(1, Color(0.1, 0.1, 0.1, 0.0))
	var smoke_tex = GradientTexture1D.new()
	smoke_tex.gradient = smoke_grad
	_smoke_proc.color_ramp = smoke_tex


	_magic_proc = _proc_mat.duplicate()
	_magic_proc.initial_velocity_min = 8
	_magic_proc.initial_velocity_max = 18
	var ramp := GradientTexture1D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color(2,2.5,4), Color(0.2,0.2,1,0)])
	ramp.gradient.add_point(0.45, Color(0.5,0.5,2.5))
	_magic_proc.color_ramp = ramp
	for magical in [false, true]:
		var quad := QuadMesh.new()
		quad.size = Vector2(2.1,2.1)
		var material := _star_mat.duplicate() as StandardMaterial3D
		material.billboard_keep_scale = true
		if magical:
			material.albedo_color = Color(0.4,0.7,1)
			material.emission = Color(0.2,0.4,1)
		quad.material = material
		_flares.append(quad)

func _configure(particles: GPUParticles3D, quad: QuadMesh, process_mat: ParticleProcessMaterial, count: int, duration: float) -> void:
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.96
	particles.amount = count
	particles.lifetime = duration
	particles.process_material = process_mat
	particles.draw_pass_1 = quad
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3.ONE * -10, Vector3.ONE * 20)

func _flash(pos: Vector3, color: Color, energy: float, duration: float) -> Burst:
	var burst := _bursts[_next]
	_next = (_next + 1) % _bursts.size()
	burst.stop()
	burst.root.position = pos
	burst.root.show()
	burst.core.hide()
	burst.light.light_color = color
	burst.light.light_energy = energy
	burst.light.omni_range = 7
	burst.animation = create_tween().set_parallel()
	burst.animation.tween_property(burst.light, "light_energy", 0.0, duration)
	return burst

func _impact(pos: Vector3, magical: bool, flare: bool) -> void:
	var color := Color(0.4,0.65,1) if magical else Color(1,0.8,0.45)
	var burst := _flash(pos, color, 9 if magical else 7, 0.21)
	burst.sparks.process_material = _magic_proc if magical else _proc_mat
	burst.sparks.restart()
	burst.dust.restart()
	if flare:
		burst.core.mesh = _flares[int(magical)]
		burst.core.transparency = 0
		burst.core.scale = Vector3.ONE
		burst.core.show()
		burst.animation.tween_property(burst.core, "scale", Vector3.ONE * 2.4, 0.18)
		burst.animation.tween_property(burst.core, "transparency", 1.0, 0.2)
		burst.animation.chain().tween_callback(burst.core.hide)
	burst.animation.chain().tween_interval(1.35)
	burst.animation.chain().tween_callback(burst.root.hide)

func play_impact_vfx(pos: Vector3) -> void:
	_impact(pos, false, true)

func play_magical_impact_vfx(pos: Vector3) -> void:
	_impact(pos, true, true)

func play_physical_impact_vfx(pos: Vector3) -> void:
	_impact(pos, false, false)

func play_power_up_flash(pos: Vector3) -> void:
	var burst := _flash(pos, Color(0.6,0.8,1), 5, 0.3)
	burst.animation.chain().tween_callback(burst.root.hide)

func cancel_effects() -> void:
	for shot in projectiles:
		shot.cancel()
	for burst in _bursts:
		burst.stop()
	if _shake:
		_shake.kill()
	if is_instance_valid(_camera_pivot_ref):
		_camera_pivot_ref.position = _pivot_origin

## Subtle camera shake — drives the scene camera pivot if available.
## strength: 0.0–1.0; max physical displacement is intentionally tiny (chess readability preserved).
var _camera_pivot_ref: Node3D = null

func set_camera_pivot(pivot: Node3D) -> void:
	_camera_pivot_ref = pivot
	_pivot_origin = pivot.position

func play_camera_shake(strength: float) -> void:
	if not is_instance_valid(_camera_pivot_ref):
		return
	var max_offset := clampf(strength * 0.06, 0.0, 0.12)
	var origin := _pivot_origin
	var rand_x := randf_range(-max_offset, max_offset)
	var rand_z := randf_range(-max_offset, max_offset)
	if _shake:
		_shake.kill()
	_shake = create_tween()
	_shake.tween_property(_camera_pivot_ref, "position",
		origin + Vector3(rand_x, 0.0, rand_z), 0.04
	).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_shake.tween_property(_camera_pivot_ref, "position", origin, 0.14
	).set_trans(Tween.TRANS_SPRING).set_ease(Tween.EASE_OUT)
