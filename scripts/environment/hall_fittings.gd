extends RefCounted

# The GLBs share geometry and materials across all bays. Keep the gameplay
# lights on layer 1 and light the room (layer 2) independently.
const HALL := 2
const TORCH_POWER := 21.0
const ROOT := "res://assets/environments/keep/"
const MASONRY := preload("res://assets/shaders/hall.gdshader")
const HERALDRY := preload("res://assets/shaders/heraldry.gdshader")
const FLOOR_Y := -16.5
var _finishes := {}
var _scenes := {}
var _shadow_sources: Array[OmniLight3D] = []
var _sources: Array[OmniLight3D] = []
var _flame: Mesh
var _torch: ShaderMaterial
var _time := 0.0

func _init(flame: Mesh) -> void:
	_flame = flame
	_torch = flame.surface_get_material(0).duplicate()
	_torch.set_shader_parameter("flame_tint", Vector3(.62,.25,.071))
	var wick := flame.surface_get_material(0) as ShaderMaterial
	wick.set_shader_parameter("flame_tint", Vector3(2.32,1.34,.64))
	_finishes = {
		"Ashlar": _scan("medieval_blocks_03", 24.0, Vector3(.39,.39,.405)),
		"Carving": _scan("medieval_blocks_03", 39.0, Vector3(.53,.51,.48), .37),
		"Wall": _scan("medieval_blocks_03", 19.0, Vector3(.38,.395,.42)),
		"Paving": _scan("stone_floor", 18.5, Vector3(.36,.37,.39)),
		"Recess": _scan("medieval_blocks_03", 14.0, Vector3(.105,.1,.11)),
		"Oak": _scan("wood_table_large", 14.0, Vector3(.255,.239,.225),.46),
		"Bronze": _metal("886035", .73, .44),
		"Iron": _metal("3b3732", .78, .59),
		"Braid": _metal("947049", .54, .43),
		"Damask": _cloth(false, true),
		"Mantle": _cloth(false, false),
		"Shield": _cloth(true, true),
		"Glass": ShaderMaterial.new(),
	}
	_finishes.Paving.set_shader_parameter("flagstones", true)
	_finishes.Glass.shader = preload("res://assets/shaders/lancet.gdshader")

func _scan(id: String, span: float, tint: Vector3, depth := .86) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MASONRY
	mat.set_shader_parameter("stone", load(ROOT+id+"_diff.jpg"))
	mat.set_shader_parameter("arm", load(ROOT+id+"_arm.jpg"))
	mat.set_shader_parameter("relief", load(ROOT+id+"_nor_gl.jpg"))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("bump", depth)
	if id == "wood_table_large":
		mat.set_shader_parameter("planks", true)
		mat.set_shader_parameter("sheen", .27)
	return mat

func _metal(color: String, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _cloth(enamel: bool, detail: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERALDRY
	mat.set_shader_parameter("enamel", enamel)
	mat.set_shader_parameter("embroidered", detail)
	return mat

func walnut() -> ShaderMaterial:
	return _finishes.Oak

func _part(parent: Node3D, id: String, pos: Vector3, yaw := 0.0, factor := 1.0, reverse := false) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(ROOT + id + ".glb")
	var root: Node3D = _scenes[id].instantiate()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = yaw
	root.scale = Vector3.ONE * factor
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = HALL
		var tag := String(mesh.name)
		if _finishes.has(tag):
			if reverse and tag in ["Shield","Damask","Mantle"]:
				var dark := tag + "Dark"
				if not _finishes.has(dark):
					_finishes[dark] = _finishes[tag].duplicate()
					_finishes[dark].set_shader_parameter("opposing",true)
				tag = dark
			mesh.material_override = _finishes[tag]
		elif id in ["suit", "helm", "halberd", "greatsword"]:
			if not _finishes.has(id):
				var steel := ShaderMaterial.new()
				steel.shader = preload("res://assets/shaders/plate.gdshader")
				steel.set_shader_parameter("paint",load(ROOT+id+"_diffuse.jpg"))
				steel.set_shader_parameter("tooling",load(ROOT+id+"_normal.jpg"))
				steel.set_shader_parameter("finish",load(ROOT+id+"_orm.jpg"))
				_finishes[id] = steel
			mesh.material_override = _finishes[id]
		elif id == "candles":
			if not _finishes.has(id):
				var mat := mesh.get_active_material(0).duplicate() as StandardMaterial3D
				mat.albedo_color = Color("bba88b")
				mat.roughness = 1.0
				mat.metallic = .87
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				_finishes[id] = mat
			mesh.material_override = _finishes[id]
	return root

func _light(parent: Node3D, pos: Vector3, power: float, radius: float, tint: String) -> OmniLight3D:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = pos
	light.light_cull_mask = HALL
	light.light_color = Color(tint)
	light.light_energy = power
	light.omni_range = radius
	light.light_specular = .38
	light.light_size = 1.1
	return light

func _fire(parent: Node3D, pos: Vector3, height: float) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	flame.mesh = _flame
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.layers = HALL
	if height >= 1.0:
		flame.material_override = _torch
	flame.position = pos
	flame.scale = Vector3(height * .165, height, height * .165)
	parent.add_child(flame)
	return flame

func _sconce(parent: Node3D, pos: Vector3, casts_shadows: bool) -> void:
	_part(parent, "torch", pos)
	for i in 5:
		var angle := i*TAU/5.0
		_fire(parent, pos + Vector3(.45*sin(angle),.38,.45*cos(angle)), 1.49 + .38*cos(angle))
	_fire(parent, pos + Vector3.UP*.39, 2.53)
	var light := _light(parent, pos + Vector3.UP*1.70, TORCH_POWER, 15.5, "ff994c")
	light.light_size = .63
	if casts_shadows:
		_shadow_sources.append(light)
	light.shadow_caster_mask = HALL
	light.shadow_blur = 1.2
	_sources.append(light)

func _armour(parent: Node3D, x: int, z: int) -> void:
	var stand := Node3D.new()
	stand.name = "Armour_%d_%d" % [x,z]
	parent.add_child(stand)
	stand.position = Vector3(18.55*x, FLOOR_Y, 8.73*z)
	stand.rotation.y = atan2(-x*.56,-z)
	_part(stand,"pedestal",Vector3.ZERO,0,1,z<0)
	# At 9.5 units per metre the boot-to-crest height is 1.8 m.
	_part(stand,"suit",Vector3(0,9.06,0),0,8.0)
	_part(stand,"helm",Vector3(0,16.85,-.33),0,1.88)
	var outside := -x*z
	var pole := _part(stand,"halberd",Vector3(outside*3.06,10.95,1.34),outside*PI*.5,10)
	pole.scale.z *= .69
	pole.scale.x *= .76
	_light(stand, Vector3(-outside*6.15,16,5.2), 10.0, 21, "ffbb7c").light_specular = .19
	_light(stand, Vector3(outside*4,18,-4), 10.0, 19, "c0d3ea").light_specular = .25

func build(parent: Node3D, center: Vector3) -> void:
	var room := Node3D.new()
	room.name = "GreatHall"
	parent.add_child(room)
	room.position = center
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(74,1,74)
	floor_mesh.material = _finishes.Paving
	var floor_node := MeshInstance3D.new()
	floor_node.layers = HALL
	floor_node.mesh = floor_mesh
	floor_node.position.y = FLOOR_Y - .5
	room.add_child(floor_node)
	_part(room,"dais",Vector3.ZERO)
	for i in 4:
		var side := Node3D.new()
		side.name = "Gallery%d" % i
		room.add_child(side)
		side.rotation.y = PI * i/2.0
		side.position = side.basis.z * -34.0
		_part(side,"gallery",Vector3.ZERO)
		_light(side, Vector3(0,1.7,4.5), 24, 25, "99b7cf")
		for sign_x in [-1, 1]:
			_part(side,"pennant",Vector3(sign_x*14.6,-4.6,2.0),0,1.0,i < 2)
			_sconce(side, Vector3(sign_x*7.85,.45,8.1), i % 2 == 0)
			_part(side,"trophy",Vector3(sign_x*26.35,.6,1.7))
			for blade in [-1,1]:
				var sword := _part(side,"greatsword",Vector3(sign_x*26.35,.6,1.93+.29*blade),PI*.5,6.75)
				sword.rotate(Vector3.BACK,blade*.76)
		# One pool grazes the adjacent trophy racks at each corner.
		_light(side, Vector3(26.9,4.6,7.1), 12, 15, "efb379")
	for x in [-1,1]:
		for z in [-1,1]:
			_armour(room,x,z)

func candelabrum(parent: Node3D, stem: MeshInstance3D) -> void:
	var base := stem.position + Vector3.UP * 1.32
	var holder := _part(parent, "candles", base, 0, 3.0)
	var assembly: Array[MeshInstance3D] = [stem]
	for branch: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		assembly.append(branch)
	for i in 6:
		var angle := i * PI / 3.0
		var wick := base + 3.0 * Vector3(.314*cos(angle),1.303,.314*sin(angle))
		assembly.append(_fire(parent, wick, .62))
	assembly.append(_fire(parent, base + Vector3.UP * 4.36, .73))

	# Give all parts the same bounds so a turn never leaves a burning wick
	# suspended in front of the camera after the holder has faded away.
	var bounds := AABB(stem.position - Vector3(1.5,7.0,1.5), Vector3(3,14,3))
	for part in assembly:
		part.custom_aabb = part.global_transform.affine_inverse() * (parent.global_transform * bounds)
		part.visibility_range_begin = 27.0
		part.visibility_range_begin_margin = 1.0
		part.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func set_shadows(enabled: bool) -> void:
	for light in _shadow_sources:
		light.shadow_enabled = enabled

func flicker(delta: float) -> void:
	_time += delta
	for i in _sources.size():
		var t := _time+i*1.91
		_sources[i].light_energy = TORCH_POWER * (1.0 + .055*sin(6.1*t) + .04*cos(13.7*t))
