class_name EnvironmentManager
extends Node3D

const CENTER := Vector3(7, 0, 7)
const TRAY_OFFSET := 11.5

static func graveyard_slot(white: bool, index: int) -> Vector3:
	assert(index >= 0 and index < 16)
	var distance := TRAY_OFFSET + (-1.0 if index < 8 else 1.0)
	return Vector3(CENTER.x + (-distance if white else distance), 0, (index % 8) * 2)

func _ready() -> void:
	_build_room()
	_build_table()
	_setup_lighting()

func _material(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.metallic_specular = 0.12 if metal < 0.5 else 0.4
	mat.roughness = 0.88 if metal < 0.5 else 0.35
	return mat

func _place(mesh: Mesh, pos: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	_place(box, pos)

func _build_room() -> void:
	var stone := _material(Color("11111b"))
	_box(Vector3(7,-10,7), Vector3(80,1,80), stone)
	_box(Vector3(7,5,-24), Vector3(80,30,2), stone)
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.5
	pillar.bottom_radius = 1.7
	pillar.height = 30
	pillar.material = stone
	for x in [-12, 26]:
		for z in [-11, 25]:
			_place(pillar, Vector3(x,-5,z))

func _build_table() -> void:
	var wood := _material(Color("362018"))
	var brass := _material(Color("d5a759"), 0.6)
	var slate := ShaderMaterial.new()
	slate.shader = preload("res://assets/tray.gdshader")
	_box(CENTER + Vector3.DOWN * 2, Vector3(28,2,19), wood)
	_box(CENTER + Vector3.DOWN * 1.16, Vector3(28.04,0.08,19.04), brass)
	# Frame below the exact playing plane. A narrow brass reveal outlines the inlay.
	_box(CENTER + Vector3.DOWN * 0.56, Vector3(18.4,0.88,18.4), wood)
	_box(CENTER + Vector3.DOWN * 0.1, Vector3(18.24,0.04,18.24), brass)
	_box(CENTER + Vector3.DOWN * 0.06, Vector3(18.12,0.04,18.12), wood)
	_box(CENTER + Vector3.DOWN * 0.03, Vector3(16.14,0.04,16.14), brass)
	for side in [-1, 1]:
		var center: Vector3 = CENTER + Vector3.RIGHT * side * TRAY_OFFSET
		_box(center + Vector3.DOWN * 0.54, Vector3(4.3,0.92,16.6), wood)
		_box(center + Vector3.DOWN * 0.06, Vector3(4.3,0.04,16.6), brass)
		_box(center + Vector3.DOWN * 0.02, Vector3(4.18,0.04,16.48), slate)

func _setup_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("10101a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a3adce")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.001
	env.fog_light_color = Color("444661")
	env.glow_enabled = true
	env.tonemap_exposure = 0.92
	env.glow_intensity = 0.45
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.light_color = Color("fff2d7")
	key.light_energy = 1.1
	key.light_specular = 0.5
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 45
	key.rotation_degrees = Vector3(-65,-53,0)
	add_child(key)
	# Grazing, shadowless fill separates the ebony silhouettes from the dark inlay.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-22, 121, 0)
	fill.light_color = Color("c1d8ff")
	fill.light_energy = 0.58
	add_child(fill)
	for side in [-1,1]:
		var torch := OmniLight3D.new()
		torch.light_color = Color("ffad61")
		torch.light_energy = 2.5
		torch.light_specular = 0.0
		torch.omni_range = 11
		torch.position = CENTER + Vector3(side * TRAY_OFFSET,5,0)
		add_child(torch)
