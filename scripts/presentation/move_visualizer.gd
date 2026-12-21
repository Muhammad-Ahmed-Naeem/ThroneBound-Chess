class_name MoveVisualizer
extends Node3D

const MARKER := preload("res://assets/board_marker.gdshader")
var _plane := PlaneMesh.new()
var _legal: Array[MeshInstance3D] = []
var _selected: MeshInstance3D
var _last: MeshInstance3D
var _dot := _style(2, Color("34c5ac"))
var _ring := _style(3, Color("ff503d"))

func _style(shape: int, color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MARKER
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("tint", color)
	mat.render_priority = 0 if shape == 0 else 1
	return mat

func _ready() -> void:
	_plane.size = Vector2.ONE
	_last = _marker(_style(0, Color("ffc44c61")))
	_selected = _marker(_style(1, Color("ffbf40")))
	for i in 27: # Queen on a central square
		_legal.append(_marker(_dot))

func _marker(mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _plane
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	add_child(node)
	return node

func _place(node: MeshInstance3D, square: Vector2i, size: float, y := 0.015) -> void:
	node.position = Vector3(square.x * size, y, square.y * size)
	node.scale = Vector3(size, 1, size)
	node.show()

func show_selection(square: Vector2i, size: float) -> void:
	_place(_selected, square, size)

func show_legal_moves(moves: Array[ChessMove], square_size: float) -> void:
	clear_visuals()
	var seen := {}
	for move in moves:
		if seen.has(move.to_position):
			continue # Promotion choices share a destination.
		var marker := _legal[seen.size()]
		seen[move.to_position] = true
		marker.material_override = _ring if move.is_capture() else _dot
		_place(marker, move.to_position, square_size)

func clear_visuals() -> void:
	_selected.hide()
	for marker in _legal:
		marker.hide()

func clear_last_move() -> void:
	_last.hide()

func show_last_move(move: ChessMove, square_size: float) -> void:
	_place(_last, move.to_position, square_size, 0.01)
