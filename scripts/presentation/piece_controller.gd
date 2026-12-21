class_name PieceController
extends Node3D

signal move_completed
signal capture_completed

var logical_piece: ChessPiece
var _mesh_instance: MeshInstance3D
var _last_known_type: int = -1
var _is_selected: bool = false
var _rest_offset: Vector3
var _rest_scale: Vector3

func setup(p: ChessPiece, square_size: float) -> void:
	logical_piece = p
	_mesh_instance = MeshInstance3D.new()
	add_child(_mesh_instance)
	
	_update_mesh(square_size)
	position = Vector3(logical_piece.position.x * square_size, 0, logical_piece.position.y * square_size)

func update_visuals(square_size: float) -> void:
	if _last_known_type != logical_piece.type:
		_update_mesh(square_size)

func set_selected(selected: bool) -> void:
	# Selection is rendered on the board so the base stays planted.
	_is_selected = selected

func move_to(target_pos: Vector2i, square_size: float) -> Tween:
	var target_world = Vector3(target_pos.x * square_size, 0, target_pos.y * square_size)
	var t = create_tween()
	t.tween_property(self, "position", target_world, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func(): move_completed.emit())
	return t

# -- Capture Presentation API --

func get_mesh_instance() -> MeshInstance3D:
	return _mesh_instance

func get_base_rotation() -> Vector3:
	# Both raw knight meshes point along +Z (ears at -Z, muzzle at +Z).
	if _last_known_type == ChessTypes.PieceType.KNIGHT and logical_piece.color == ChessTypes.PieceColor.BLACK:
		return Vector3(0, PI, 0)
	return Vector3.ZERO

func reset_visual_transform() -> void:
	_mesh_instance.rotation = get_base_rotation()
	_mesh_instance.scale = _rest_scale
	_mesh_instance.position = _rest_offset

# --- Milestone 12: Combat Presentation Helpers ---

## World-space center of this piece. Convenience wrapper over global_position.
func get_world_position() -> Vector3:
	return global_position

## Suggested world-space origin for projectile spawning — slightly above piece center.
## Choreographies should use this rather than hardcoding Y offsets.
func get_projectile_origin() -> Vector3:
	return global_position + Vector3(0.0, 1.1, 0.0)

## Instantly rotate mesh to face a world-space direction (Y-axis only).
## Preserves existing X/Z rotation of the mesh (calibrated base offsets).
func face_direction(world_dir: Vector3) -> void:
	world_dir.y = 0.0
	if world_dir.length_squared() < 0.0001:
		return
	_mesh_instance.rotation.y = atan2(world_dir.x, world_dir.z)
	_mesh_instance.position = _rest_offset.rotated(Vector3.UP, _mesh_instance.rotation.y - get_base_rotation().y)

func trigger_impact_shake() -> Tween:
	var t = create_tween()
	var original_scale = _mesh_instance.scale
	t.tween_property(_mesh_instance, "scale", original_scale * 1.2, 0.05)
	t.tween_property(_mesh_instance, "scale", original_scale, 0.1)
	return t

func animate_capture(target_pos: Vector3) -> Tween:
	var t = create_tween()
	t.set_parallel(true)
	
	# Slide to the graveyard X/Z
	t.tween_property(self, "position:x", target_pos.x, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position:z", target_pos.z, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# Hop up in an arc (Y axis)
	t.tween_property(self, "position:y", 3.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.25)
	
	# Tumble wildly
	t.tween_property(_mesh_instance, "rotation", Vector3(PI*2, PI*2, 0), 0.5)
	
	# Finish and reset rotation
	t.chain().tween_callback(func():
		reset_visual_transform()
		capture_completed.emit()
	)
	
	return t

static var _ebony_finish: StandardMaterial3D
static var _mesh_cache_white: Dictionary = {}
static var _mesh_cache_black: Dictionary = {}

static func _load_meshes() -> void:
	if not _mesh_cache_white.is_empty(): return
	var scene = preload("res://assets/models/pieces/scene.gltf").instantiate()
	var names = {
		ChessTypes.PieceType.PAWN: "pawn",
		ChessTypes.PieceType.ROOK: "rook",
		ChessTypes.PieceType.KNIGHT: "knight",
		ChessTypes.PieceType.BISHOP: "bishop",
		ChessTypes.PieceType.QUEEN: "queen",
		ChessTypes.PieceType.KING: "king"
	}
	for type in names:
		var w_name = names[type] + "_white_low"
		var b_name = names[type] + "_black"
		
		var w_node = _find_child_recursive(scene, w_name)
		var b_node = _find_child_recursive(scene, b_name)
		
		if w_node: _mesh_cache_white[type] = _get_mesh(w_node)
		if b_node: _mesh_cache_black[type] = _get_mesh(b_node)
	# Gentle cool fill keeps the ebony silhouettes legible on dark squares.
	var ebony: Mesh = _mesh_cache_black[ChessTypes.PieceType.PAWN]
	_ebony_finish = ebony.surface_get_material(0).duplicate() as StandardMaterial3D
	_ebony_finish.emission_enabled = true
	_ebony_finish.emission = Color("24212b")
	_ebony_finish.rim_enabled = true
	_ebony_finish.rim = 0.48
	_ebony_finish.rim_tint = 0.18
	scene.free()

static func _find_child_recursive(node: Node, prefix: String) -> Node:
	if node.name.to_lower().begins_with(prefix.to_lower()): return node
	for c in node.get_children():
		var res = _find_child_recursive(c, prefix)
		if res: return res
	return null

static func _get_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D: return node.mesh
	for c in node.get_children():
		if c is MeshInstance3D: return c.mesh
	return null

func _update_mesh(_square_size: float) -> void:
	_last_known_type = logical_piece.type
	PieceController._load_meshes()
	
	var is_white = (logical_piece.color == ChessTypes.PieceColor.WHITE)
	var cache = _mesh_cache_white if is_white else _mesh_cache_black
	
	_mesh_instance.mesh = cache[logical_piece.type]
	_mesh_instance.material_override = null if is_white else _ebony_finish
	var bounds := _mesh_instance.mesh.get_aabb()
	# Preserve the sculptor's relative dimensions (including the smaller pawn).
	# The widest base is the rook, 26.506 model units across.
	var factor := 0.63 * _square_size / 26.506
	_rest_scale = Vector3.ONE * factor
	var anchor := bounds.get_center()
	anchor.y = bounds.position.y
	_rest_offset = (-anchor * factor).rotated(Vector3.UP, get_base_rotation().y)
	reset_visual_transform()
