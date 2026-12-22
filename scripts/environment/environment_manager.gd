class_name EnvironmentManager
extends Node3D

const CENTER := Vector3(7, 0, 7)
const TRAY_OFFSET := 11.5
const Fittings := preload("res://scripts/environment/hall_fittings.gd")

var _lights: Array[OmniLight3D] = []
var _elapsed := 0.0
var _environment: Environment
var _board_key: DirectionalLight3D
const STAND_X := 14.26
const STAND_Z := 10.75
const STAND_LENGTH := 7.0
const DAIS_Y := -9.475

static func graveyard_slot(white: bool, index: int) -> Vector3:
	assert(index >= 0 and index < 16)
	var distance := TRAY_OFFSET + (-1.0 if index < 8 else 1.0)
	return Vector3(CENTER.x + (-distance if white else distance), 0, (index % 8) * 2)

var _fittings: Fittings

func _ready() -> void:
	_fittings = Fittings.new(flame_mesh())
	_fittings.build(self, CENTER)
	_setup_lighting()
	Preferences.quality_changed.connect(_apply_quality)
	_apply_quality()

func _apply_quality() -> void:
	var high := Preferences.quality == Preferences.Quality.HIGH
	var performance := Preferences.quality == Preferences.Quality.PERFORMANCE
	_environment.ssao_enabled = high
	_environment.glow_enabled = not performance
	_board_key.directional_shadow_max_distance = 52.0 if high else 38.0
	_fittings.set_shadows(high)

func _material(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.metallic_specular = 0.12 if metal < 0.5 else 0.4
	mat.roughness = 0.88 if metal < 0.5 else 0.35
	return mat

func _place(mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)
	return node

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	_place(box, pos)

func build_table(board_bottom: float) -> void:
	var wood := _fittings.walnut()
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
	_build_candle_stands(_material(Color("82603b"), 0.78))

# A turned brass stem, foot and drip pan share one surface across all four stands.
func _turned_stem(brass: Material) -> ArrayMesh:
	var profile := [
		Vector2(.85,-STAND_LENGTH), Vector2(.85,-6.81), Vector2(.79,-6.75),
		Vector2(.72,-6.60), Vector2(.61,-6.46), Vector2(.47,-6.27),
		Vector2(.47,-6.09), Vector2(.36,-6.06), Vector2(.25,-1.35),
		Vector2(.42,-1.27), Vector2(.43,-1.15), Vector2(.29,-1.10),
		Vector2(.39,-.86), Vector2(.39,-.74), Vector2(.31,-.6),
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
	for x in [-1,1]:
		for z in [-1,1]:
			var foot := CENTER + Vector3(x * STAND_X, DAIS_Y + STAND_LENGTH - 0.012, z * STAND_Z)
			_fittings.candelabrum(self, _place(stem, foot))
			var glow := OmniLight3D.new()
			glow.light_cull_mask = 1
			glow.position = foot + Vector3.UP * 5.52
			glow.light_color = Color("ffad56")
			glow.light_energy = 7
			glow.omni_range = 10
			add_child(glow)
			_lights.append(glow)

static func flame_mesh() -> SphereMesh:
	var flame := SphereMesh.new()
	flame.radius = 1.0
	flame.height = 2.0
	flame.radial_segments = 12
	flame.rings = 12
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://assets/shaders/candle.gdshader")
	flame.material = fire
	return flame

func _process(delta: float) -> void:
	_elapsed += delta
	_fittings.flicker(delta)
	for i in _lights.size():
		var t := _elapsed + i * 1.79
		var draft := sin(t * 3.9) + 0.44 * sin(t * 8.2 + i)
		var flutter := sin(t * 11.7 + i) + 0.5 * sin(t * 19.9)
		var light := _lights[i]
		light.light_energy = 8.4 + 0.94 * draft + 0.72 * flutter
		light.position.y = DAIS_Y + STAND_LENGTH + 5.52 + 0.06 * flutter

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
	_environment = env
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	_board_key = key
	key.light_cull_mask = 1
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
	fill.light_cull_mask = 1
	fill.rotation_degrees = Vector3(-22, 121, 0)
	fill.light_color = Color("c1d8ff")
	fill.light_energy = 1.08
	fill.light_specular = 1.28
	add_child(fill)
	for side in [-1,1]:
		var torch := OmniLight3D.new()
		torch.light_cull_mask = 1
		torch.light_color = Color("ffad61")
		torch.light_energy = 4.0
		torch.light_specular = 0.0
		torch.omni_range = 11
		torch.position = CENTER + Vector3(side * TRAY_OFFSET,5,0)
		add_child(torch)
