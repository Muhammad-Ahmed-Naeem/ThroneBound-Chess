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
	_setup_lighting()

func _material(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.metallic_specular = 0.12 if metal < 0.5 else 0.4
	mat.roughness = 0.88 if metal < 0.5 else 0.35
	return mat

func _place(mesh: Mesh, pos: Vector3, near_limit := 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if near_limit > 0.0:
		# Fade foreground furnishings before the orbit crosses them.
		node.visibility_range_begin = near_limit
		node.visibility_range_begin_margin = 1.0
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	node.position = pos
	add_child(node)

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	_place(box, pos)

func _build_room() -> void:
	var stone := _material(Color("353139"))
	var slabs := ShaderMaterial.new()
	slabs.shader = preload("res://assets/shaders/stone_floor.gdshader")
	_box(Vector3(7,-10,7), Vector3(80,1,80), slabs)
	var hall := ShaderMaterial.new()
	hall.shader = preload("res://assets/shaders/hall.gdshader")
	for side in [-1, 1]:
		_box(CENTER + Vector3(0, 4, 28 * side), Vector3(54, 30, 2), hall)
		_box(CENTER + Vector3(28 * side, 4, 0), Vector3(2, 30, 54), hall)
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.5
	pillar.bottom_radius = 1.7
	pillar.height = 30
	pillar.material = stone
	for x in [-16, 30]:
		for z in [-14, 28]:
			_place(pillar, Vector3(x,-5,z), 24)

func build_table(board_bottom: float) -> void:
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://assets/shaders/mahogany.gdshader")
	var brass := _material(Color("b68649"), 0.72)
	var velvet := ShaderMaterial.new()
	velvet.shader = preload("res://assets/tray.gdshader")
	_box(CENTER + Vector3.UP * (board_bottom - 0.83), Vector3(28,1.66,19.1), wood)
	for depth in [0.14, 1.24]:
		_box(CENTER + Vector3.UP * (board_bottom - depth), Vector3(28.04,0.055,19.14), brass)
	for side in [-1, 1]:
		var center: Vector3 = CENTER + Vector3.RIGHT * side * TRAY_OFFSET
		_box(center + Vector3.UP * (board_bottom - 0.06) * 0.5, Vector3(4.30,-board_bottom - 0.06,16.6), wood)
		_box(center + Vector3.DOWN * 0.03, Vector3(4.04,0.06,16.3), velvet)
		for edge in [-1, 1]:
			var long_rail: Vector3 = center + Vector3.RIGHT * edge * 2.095
			var short_rail: Vector3 = center + Vector3.BACK * edge * 8.225
			_box(long_rail, Vector3(0.15,0.18,16.6), wood)
			_box(short_rail, Vector3(4.04,0.18,0.15), wood)
			_box(long_rail + Vector3.UP * 0.09, Vector3(0.036,0.018,16.5), brass)
			_box(short_rail + Vector3.UP * 0.09, Vector3(4.22,0.018,0.036), brass)
	var leg := CylinderMesh.new()
	leg.material = wood
	leg.top_radius = 1.04
	leg.bottom_radius = 0.72
	leg.height = 8
	for x in [-12,12]:
		for z in [-8,8]:
			_place(leg, CENTER + Vector3(x,-5.6,z))
	_build_candle_stands(brass)

# A turned brass stem, foot and drip pan share one surface across all four stands.
func _turned_stem(brass: Material) -> ArrayMesh:
	var profile := [
		Vector2(0.5,-9.5), Vector2(0.5,-0.6), Vector2(0.32,-0.48),
		Vector2(0.21,-0.12), Vector2(0.35,0), Vector2(0.35,0.1),
		Vector2(0.17,0.2), Vector2(0.12,0.6), Vector2(0.26,0.86),
		Vector2(0.18,1.04), Vector2(0.81,1.22), Vector2(0.81,1.32),
		Vector2(0.001,1.32)
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size() - 1:
		for i in 32:
			for corner in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.DOWN]:
				var point: Vector2 = profile[j + corner.y]
				var angle: float = TAU * (i + corner.x) / 32.0
				tool.add_vertex(Vector3(cos(angle)*point.x, point.y, sin(angle)*point.x))
	tool.generate_normals()
	tool.set_material(brass)
	return tool.commit()

func _build_candle_stands(brass: Material) -> void:
	var stem := _turned_stem(brass)
	var wax := _material(Color("edcb99"))
	var fire := _material(Color("ffdc89"))
	fire.emission_enabled = true
	fire.emission = Color("ffae42")
	fire.emission_energy_multiplier = 8.0
	var flame := SphereMesh.new()
	flame.radius = 0.085
	flame.height = 0.4
	flame.material = fire
	var candles: Array[CylinderMesh] = []
	for height in [0.69, 1.26, 0.92]:
		var candle := CylinderMesh.new()
		candle.top_radius = 0.165
		candle.bottom_radius = 0.18
		candle.height = height
		candle.material = wax
		candles.append(candle)
	for x in [-1,1]:
		for z in [-1,1]:
			var foot := CENTER + Vector3(x * 14.6, 0, z * 10.75)
			_place(stem, foot, 27.5)
			for i in 3:
				var base := foot + Vector3(0.42 * (i - 1), 1.32, 0.23 if i == 1 else -0.16)
				_place(candles[i], base + Vector3.UP * candles[i].height * 0.5, 23.0)
				_place(flame, base + Vector3.UP * (candles[i].height + 0.19), 23.0)
			var glow := OmniLight3D.new()
			glow.position = foot + Vector3.UP * 2.98
			glow.light_color = Color("ffad56")
			glow.light_energy = 7
			glow.omni_range = 10
			add_child(glow)

func _setup_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("10101a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a3adce")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_light_color = Color("373649")
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.tonemap_exposure = 0.92
	env.glow_intensity = 0.82
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.light_color = Color("fff2d7")
	key.light_energy = 0.97
	key.light_specular = 0.5
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 52
	key.rotation_degrees = Vector3(-65,-53,0)
	add_child(key)
	# Grazing, shadowless fill separates the ebony silhouettes from the dark inlay.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-22, 121, 0)
	fill.light_color = Color("c1d8ff")
	fill.light_energy = 0.9
	add_child(fill)
	for side in [-1,1]:
		var torch := OmniLight3D.new()
		torch.light_color = Color("ffad61")
		torch.light_energy = 4.0
		torch.light_specular = 0.0
		torch.omni_range = 11
		torch.position = CENTER + Vector3(side * TRAY_OFFSET,5,0)
		add_child(torch)
