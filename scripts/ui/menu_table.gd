extends Node3D

# A close-up still life made from the same meshes and timber used in a match.
const Type := ChessTypes.PieceType
const Side := ChessTypes.PieceColor
var _camera := Camera3D.new()
var _environment: Environment
var _key: OmniLight3D
var _clock := 0.0
var _candles: Array[OmniLight3D] = []
var _focus := Vector3(0,1.17,0)

func _ready() -> void:
	var board := MeshInstance3D.new()
	board.mesh = PieceController.get_board_mesh()
	board.scale = Vector3.ONE * (16.0 / 278.513)
	board.position = Vector3(-0.16, -5.1487 * board.scale.y, 0.1)
	board.rotation.y = 0.24
	add_child(board)
	_place(Type.KING, Side.WHITE, Vector2(0.76,0.84))
	_place(Type.KING, Side.BLACK, Vector2(2.63,-0.65))
	_place(Type.PAWN, Side.BLACK, Vector2(-0.14,-2.95))
	_place(Type.BISHOP, Side.BLACK, Vector2(4.75,-2.15))
	_place(Type.KNIGHT, Side.WHITE, Vector2(-1.55,2.4))
	_place(Type.PAWN, Side.WHITE, Vector2(3.45,2.93))
	_lighting()

	add_child(_camera)
	_camera.current = true
	_camera.fov = 25
	_camera.far = 46
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 10.1
	lens.dof_blur_far_transition = 4.5
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = 7.65
	lens.dof_blur_near_transition = 2.0
	lens.dof_blur_amount = 0.13
	_camera.attributes = lens
	get_viewport().size_changed.connect(_frame)
	_frame()
	Preferences.quality_changed.connect(_apply_quality)
	_apply_quality()
	_process(0)

func _apply_quality() -> void:
	var high := Preferences.quality == Preferences.Quality.HIGH
	var performance := Preferences.quality == Preferences.Quality.PERFORMANCE
	_camera.attributes.dof_blur_far_enabled = high
	_camera.attributes.dof_blur_near_enabled = high
	_environment.ssao_enabled = high
	_environment.glow_enabled = not performance
	_key.shadow_enabled = not performance

func _place(type: ChessTypes.PieceType, color: ChessTypes.PieceColor, at: Vector2) -> void:
	var model := PieceController.new()
	add_child(model)
	model.setup(ChessPiece.new(type, color, Vector2i.ZERO), 2)
	model.position = Vector3(at.x,0,at.y)
	model.rotation.y = 0.33 if color == Side.WHITE else -0.4

func _frame() -> void:
	var screen := get_viewport().get_visible_rect().size
	var aspect := screen.x / screen.y
	var shade := get_parent().get_node("Shade") as TextureRect
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	shade.position = Vector2.ZERO
	shade.size = screen
	_focus.x = 1.68 - aspect * 0.85
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(12.5)) * maxf(1, 1.51 / aspect)))

func _process(delta: float) -> void:
	_clock += delta
	_camera.position = Vector3(_focus.x + 0.29 * sin(_clock * 0.14), 2.09 + 0.05 * sin(_clock * 0.16), 9.22)
	_camera.look_at(_focus)
	for i in _candles.size():
		_candles[i].light_energy = 4.8 + 0.31*sin(4.2*_clock+i) + 0.19*sin(7.1*_clock+2*i)

func _light(at: Vector3, tint: Color, power: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = power
	light.omni_range = radius
	add_child(light)
	return light

func _lighting() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("100e12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9b9cb")
	env.ambient_light_energy = 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.82
	env.tonemap_exposure = 0.84
	env.ssao_enabled = true
	env.ssao_radius = 0.55
	env.ssao_intensity = 2.0
	_environment = env
	world.environment = env
	add_child(world)
	var key := _light(Vector3(-1.6,4.4,3.25),Color("ffdfad"),8.5,11)
	_key = key
	key.light_size = 0.45
	_light(Vector3(4.55,4.3,-2.5),Color("9dcafa"),20,11)
	_light(Vector3(1.6,3.3,-4.0),Color("ffbd67"),7,8)
	_light(Vector3(4.2,1.9,3.8),Color("c1cefb"),2.5,7)

	# Distant candle flames and tapered pillars sit beyond the focus plane.
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color("c8a775")
	var flame := EnvironmentManager.flame_mesh()
	for at in [Vector3(-3.1,2.54,-7.5), Vector3(3.12,2.45,-10.0), Vector3(7.8,2.65,-12.5)]:
		_candles.append(_light(at + Vector3.UP*0.43,Color("ffa450"),4.8,6))
		for i in 3:
			var tip: Vector3 = at + Vector3(0.42*(i-1),[0.02,0.53,-0.22][i],0)
			var stem := CylinderMesh.new()
			stem.top_radius = 0.075
			stem.bottom_radius = 0.095
			stem.height = 3.5
			stem.material = wax
			_prop(stem,tip - Vector3.UP*1.75)
			var tongue := _prop(flame, tip)
			tongue.scale = Vector3(0.074, 0.46, 0.074)
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.96
	pillar.bottom_radius = 1.2
	pillar.height = 18
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("41333a")
	pillar.material = stone
	for x in [-6,-1,4,9]:
		_prop(pillar,Vector3(x,0,-14))

func _prop(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance
