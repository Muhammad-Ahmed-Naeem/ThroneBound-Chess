extends RefCounted

# Batch the small metalwork and stone details by finish. Each finished mesh
# is built once and shared between all four sides of the room.
var _surfaces := {}
var _stone := _finish("43404b", 0.0, 0.86)
var _granite := _finish("23222d", 0.05, 0.72)
var _brass := _finish("b48a50", 0.56, 0.32)
var _steel := _finish("566275", 0.66, 0.43)
var _edge := _finish("97a7c0", 0.58, 0.39)
var _iron := _finish("30323c", 0.53, 0.42)
var _dark := _finish("0b090e", 0.05, 0.85)
var _cloak := _finish("531628", 0.0, 0.88)

func _finish(tint: String, metal: float, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.metallic = metal
	material.roughness = rough
	return material

func _append(mesh: PrimitiveMesh, mat: Material, at: Vector3, basis := Basis.IDENTITY) -> void:
	if not _surfaces.has(mat):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(mat)
		_surfaces[mat] = surface
	_surfaces[mat].append_from(mesh, 0, Transform3D(basis, at))

func _bake() -> ArrayMesh:
	var model := ArrayMesh.new()
	for surface: SurfaceTool in _surfaces.values():
		surface.commit(model)
	_surfaces.clear()
	return model

func _block(mat: Material, pos: Vector3, size: Vector3, angle := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_append(mesh, mat, pos, Basis(Vector3.BACK, angle))

func _plate(mat: Material, pos: Vector3, radius: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.radius = 1.0
	mesh.height = 2.0
	_append(mesh, mat, pos, Basis.from_scale(radius))

func _tube(mat: Material, a: Vector3, b: Vector3, bottom: float, top: float, depth := 1.0, sides := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.height = a.distance_to(b)
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.radial_segments = sides
	mesh.rings = 1
	var axis := (b - a).normalized()
	var across := axis.cross(Vector3.BACK).normalized()
	var basis := Basis(across, axis, across.cross(axis) * depth)
	_append(mesh, mat, (a + b) * 0.5, basis)

func _band(mat: Material, lo: float, hi: float, bottom: float, top: float, depth := 1.0, z := 0.0, sides := 16) -> void:
	_tube(mat, Vector3(0,lo,z), Vector3(0,hi,z), bottom, top, depth, sides)

func armour() -> ArrayMesh:
	# Octagonal plinth, mantle, flared faulds and a ridged cuirass.
	_band(_granite, 0.0, 0.42, 2.22, 2.12, 0.92, 0, 8)
	_band(_stone, 0.42, 1.37, 1.92, 1.92, 0.91, 0, 8)
	_band(_brass, 1.23, 1.31, 1.95, 1.95, 0.91, 0, 8)
	_band(_granite, 1.37, 1.63, 2.16, 2.10, 0.92, 0, 8)
	_band(_cloak, 2.0, 8.55, 1.63, 1.24, 0.37, -0.49)
	_band(_iron, 5.21, 6.32, 1.04, 0.82, 0.67)
	for j in 3:
		var y := 5.38 + j * 0.28
		_band(_steel, y, y + 0.32, 1.28 - 0.09*j, 1.12 - 0.09*j, 0.64)
	_band(_brass, 6.23, 6.41, 1.02, 0.99, 0.71)
	_band(_steel, 6.4, 7.78, 0.95, 1.48, 0.71)
	_band(_steel, 7.78, 8.56, 1.48, 1.12, 0.71)
	for side in [-1,1]:
		for rib in 3:
			var y := 7.02 + 0.24 * rib
			var root := Vector3(0, y, 0.86 + rib * 0.073)
			_tube(_iron, root, root + Vector3(side * 1.03, 0.48, -0.23), 0.053, 0.018)
		_plate(_brass, Vector3(side*0.85,8.12,0.71), Vector3(0.115,0.115,0.08))
	_band(_iron, 8.43, 8.95, 1.08, 0.64, 0.67)
	_band(_brass, 8.59, 8.66, 1.0, 0.94, 0.70)
	for sign_x in [-1.0, 1.0]:
		_limbs(sign_x)
	# Closed helm, dark eye slit and a projecting bevor.
	_plate(_iron, Vector3(0,9.55,0), Vector3(0.81,0.96,0.85))
	_band(_steel, 8.82, 9.52, 0.57, 0.83, 1.12, 0.19, 8)
	_band(_dark, 9.52, 9.69, 0.85, 0.86, 1.18, 0.15)
	_band(_brass, 9.69, 9.79, 0.89, 0.86, 1.12, 0.12)
	_band(_steel, 9.79, 10.16, 0.85, 0.66, 1.09, 0.09)
	_band(_steel, 10.16, 10.54, 0.66, 0.085, 1.09, 0.09)
	_plate(_brass, Vector3(0,10.12,0.04), Vector3(0.056,0.49,0.71))
	_block(_brass, Vector3(0,9.40,1.091), Vector3(0.10,0.8,0.13))
	for j in [-2, -1, 1, 2]:
		_block(_dark, Vector3(j * 0.16,9.28,1.04 - abs(j)*0.058), Vector3(0.056,0.27,0.09))
	# A two-handed point-down longsword with quillons, fuller and pommel.
	_band(_edge, 1.64, 2.29, 0.01, 0.26, 0.45, 1.57, 4)
	_band(_edge, 2.29, 5.83, 0.26, 0.32, 0.45, 1.57, 4)
	_block(_iron, Vector3(0,4.16,1.69), Vector3(0.06,2.95,0.062))
	_band(_dark, 5.84, 7.31, 0.145, 0.145, 1.0, 1.57)
	_plate(_brass, Vector3(0,7.42,1.57), Vector3(0.28,0.29,0.25))
	return _bake()

func _limbs(x: float) -> void:
	var ankle := Vector3(0.77*x,2.14,0)
	var knee := Vector3(0.68*x,4.05,0.11)
	_plate(_iron, ankle + Vector3(0,-0.19,0.33), Vector3(0.51,0.33,0.92))
	_tube(_steel, ankle, knee, 0.31, 0.49)
	_tube(_iron, knee, Vector3(x*0.54,5.82,0), 0.46, 0.61)
	_plate(_steel, knee + Vector3.BACK*0.28, Vector3(0.56,0.54,0.46))
	_plate(_brass, knee + Vector3.BACK*0.70, Vector3(0.11,0.11,0.07))
	var shoulder := Vector3(x*1.47,8.10,0)
	var elbow := Vector3(x*1.65,6.66,0.43)
	var hand := Vector3(0.17*x,6.55+0.26*x,1.56)
	_tube(_iron, elbow, shoulder, 0.36, 0.48)
	_plate(_iron, elbow, Vector3(0.46,0.46,0.5))
	_tube(_steel, elbow, hand, 0.42, 0.255)
	_plate(_steel, hand, Vector3(0.38,0.31,0.36))
	for j in 3:
		var level := shoulder - Vector3.UP*(0.54 - j*0.24)
		_tube(_brass if j == 2 else _iron, level, level+Vector3.UP*0.09, 0.64, 0.61, 1.18)
		_tube(_steel, level+Vector3.UP*0.09, level+Vector3.UP*0.29, 0.61, 0.53, 1.18)
	_tube(_steel, shoulder, shoulder+Vector3.UP*0.51, 0.77, 0.49, 1.16)
	_tube(_iron, shoulder-Vector3.UP*0.13, shoulder, 0.82, 0.77, 1.16)
	_tube(_brass, shoulder, shoulder+Vector3.UP*0.045, 0.79, 0.78, 1.16)
	_plate(_iron, shoulder+Vector3.UP*0.47, Vector3(0.50,0.15,0.58))
	_tube(_brass, elbow.lerp(hand, 0.67), elbow.lerp(hand, 0.71), 0.34, 0.33)
	for digit in 3:
		_plate(_iron, hand + Vector3((digit-1)*0.16,0,0.30), Vector3(0.079,0.20,0.10))
	_block(_brass, Vector3(0.67*x,5.77,1.57), Vector3(1.39,0.15,0.23), -0.16*x)
	_plate(_brass,Vector3(1.31*x,5.66,1.57),Vector3(0.14,0.18,0.15))

func arcade() -> ArrayMesh:
	# A central pointed arch with bundled shafts and stepped mouldings.
	for x in [-1.0, 1.0]:
		for offset in [0.0, 0.52, 1.05]:
			var foot := Vector3((4.75 + offset)*x, 0, 0)
			_tube(_stone, foot, foot+Vector3.UP*11, 0.41, 0.39)
			_tube(_granite, foot, foot+Vector3.UP*1.6, 0.62, 0.53)
			_tube(_brass, foot+Vector3.UP*10.45, foot+Vector3.UP*10.63, 0.47, 0.47)
			_tube(_stone, foot+Vector3.UP*10.63, foot+Vector3.UP*11, 0.47, 0.63)
			var last := foot + Vector3.UP*11
			for j in range(1, 14):
				var a := float(j)/13
				var next := Vector3(foot.x * (1.0 - a*a), 11 + a*(6.71 + offset), 0)
				_tube(_granite if offset == 0.52 else _stone, last, next, 0.39, 0.39)
				last = next
		for y in [0.4,1.6,10.8]:
			_block(_granite, Vector3(5.31*x,y,0), Vector3(2.48,0.32,1.47))
	return _bake()
