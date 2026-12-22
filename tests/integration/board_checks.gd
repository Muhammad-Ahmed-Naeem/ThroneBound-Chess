extends Node

var board: BoardView

func _ready() -> void:
	board = preload("res://scenes/chess/chess_board.tscn").instantiate()
	add_child(board)
	await get_tree().process_frame
	_check_grid()
	_check_hall()
	await _check_candlelight()
	_check_pieces()
	_check_trays()
	await _check_camera()
	await get_tree().process_frame
	print("Board checks complete")
	Soundscape.request_quit()

func _check_hall() -> void:
	var hall := board._env_manager.get_node("GreatHall")
	var surface := board.get_node("PlayingSurface") as MeshInstance3D
	var stands := hall.find_children("Armour_*", "Node3D", false, false)
	assert(stands.size() == 4)
	var shared := {}
	for stand in stands:
		for tag in ["Suit", "Helm", "Halberd"]:
			var part := stand.find_child(tag, true, false) as MeshInstance3D
			assert(part and part.material_override != null)
			assert(shared.get(tag, part.mesh) == part.mesh)
			shared[tag] = part.mesh

	# No new scenery or light pools inside the playing area, even at tray height.
	var play_area := AABB(EnvironmentManager.CENTER - Vector3(13.65,0,8.3), Vector3(27.3,3,16.6))
	for mesh: MeshInstance3D in hall.find_children("*", "MeshInstance3D", true, false):
		assert((mesh.layers & surface.layers) == 0)
		assert(not play_area.intersects(mesh.global_transform * mesh.get_aabb()), str(mesh.get_path()))
	for light: Light3D in hall.find_children("*", "Light3D", true, false):
		assert((light.light_cull_mask & surface.layers) == 0)

func _check_candlelight() -> void:
	var lights := board._env_manager._lights
	assert(lights.size() == 4)
	var sconces := board._env_manager._fittings._sources
	assert(sconces.size() == 8)
	var torch_energy := sconces[0].light_energy
	var energy := lights[0].light_energy
	await get_tree().create_timer(0.17).timeout
	assert(not is_equal_approx(lights[0].light_energy, energy))
	assert(not is_equal_approx(sconces[0].light_energy, torch_energy))
	assert(not is_equal_approx(lights[0].light_energy, lights[1].light_energy))

func _check_grid() -> void:
	var camera := get_viewport().get_camera_3d()
	assert(camera.projection == Camera3D.PROJECTION_PERSPECTIVE)
	var model := board.get_node("PlayingSurface") as MeshInstance3D
	assert(model.mesh == PieceController.get_board_mesh())
	assert(model.material_override == null)
	var faces := model.mesh.get_faces()
	var corners: Array[Vector3] = []
	for vertex in faces:
		var point := model.transform * vertex
		if absf(point.y) < 0.0001:
			corners.append(point)
	for x in [-1,15]:
		for z in [-1,15]:
			var expected := Vector3(x, 0, z)
			assert(corners.any(func(point): return point.distance_to(expected) < 0.0001))
	assert((model.transform * model.mesh.get_aabb()).end.y > 0.18)
	for step in 37:
		board._rotate_view(PI * step / 36.0)
		for side in [-1,1]:
			for end in [-1,1]:
				var corner := EnvironmentManager.CENTER + Vector3(13.65 * side, 0, 8.3 * end)
				assert(get_viewport().get_visible_rect().has_point(camera.unproject_position(corner)), "Tray edge cropped at step %d" % step)
	for angle in [0.0, PI / 4, PI]:
		board._rotate_view(angle)
		for rank in 8:
			for file in 8:
				var square := Vector2i(file, rank)
				var center := board.chess_to_world(square)
				assert(center == Vector3(file * 2, 0, rank * 2))
				for offset in [Vector3.ZERO, Vector3(0.999,0,0.999), Vector3(-0.999,0,-0.999)]:
					var pixel := camera.unproject_position(center + offset)
					pixel.x = get_viewport().get_visible_rect().size.x - pixel.x
					assert(board.pick_square(pixel) == square)
				var move := ChessMove.new(Vector2i.ZERO, square, board._pieces[Vector2i.ZERO].logical_piece)
				board._visualizer.show_last_move(move, board.SQUARE_SIZE)
				board._visualizer.show_legal_moves([move], board.SQUARE_SIZE)
				assert(board._visualizer._legal[0].material_override == board._visualizer._dot)
				var capture := ChessMove.new(Vector2i.ZERO, square, move.moving_piece,
						board._pieces[Vector2i(0,7)].logical_piece)
				board._visualizer.show_legal_moves([capture], board.SQUARE_SIZE)
				assert(board._visualizer._legal[0].material_override == board._visualizer._ring)
				assert(board._visualizer._last.position.is_equal_approx(center + Vector3.UP * 0.01))
				assert(board._visualizer._legal[0].position.is_equal_approx(center + Vector3.UP * 0.015))
	board._rotate_view(0)
	board._visualizer.clear_visuals()
	board._visualizer.clear_last_move()

func _check_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	var center := get_viewport().get_visible_rect().get_center()
	for yaw in [0.0, PI]:
		board._rotate_view(yaw)
		var rest := camera.global_transform
		var drag := InputEventMouseButton.new()
		drag.button_index = MOUSE_BUTTON_RIGHT
		drag.position = center
		drag.pressed = true
		get_viewport().push_input(drag, true)
		var motion := InputEventMouseMotion.new()
		motion.position = center + Vector2(68, -52)
		motion.relative = motion.position - center
		get_viewport().push_input(motion, true)
		assert(board._inspecting and not camera.global_transform.is_equal_approx(rest))
		for file in [0, 7]:
			var pos := board.chess_to_world(Vector2i(file, 4))
			var speaker := board._audio_controller.to_global(pos)
			var expected := camera.to_local(pos) * Vector3(-1, 1, 1)
			assert(camera.to_local(speaker).distance_to(expected) < 0.0001)
		drag.pressed = false
		drag.position = Vector2(20, 20)
		get_viewport().push_input(drag, true)
		await get_tree().create_timer(0.4).timeout
		assert(not board._inspecting and camera.global_transform.is_equal_approx(rest))
		assert(board._selected_pos == Vector2i(-1, -1))

func _check_pieces() -> void:
	for piece: PieceController in board._pieces.values():
		var model := piece.get_mesh_instance()
		assert(model.material_override == null)
		var bounds := model.transform * model.mesh.get_aabb()
		var foot := bounds.get_center()
		foot.y = bounds.position.y
		assert(foot.length() < 0.0001)
		assert(maxf(bounds.size.x, bounds.size.z) < 1.3)
		if piece.logical_piece.type == ChessTypes.PieceType.KNIGHT:
			var forward := Vector3.BACK if piece.logical_piece.color == ChessTypes.PieceColor.WHITE else Vector3.FORWARD
			assert(model.basis.z.normalized().is_equal_approx(forward))
			piece.face_direction(Vector3.RIGHT)
			assert(model.basis.z.normalized().is_equal_approx(Vector3.RIGHT))
			piece.reset_visual_transform()

func _check_trays() -> void:
	var slots: Array[Vector3] = []
	for white in [true, false]:
		for index in 15:
			var slot := EnvironmentManager.graveyard_slot(white, index)
			assert(slot.y == 0 and absf(slot.z - 7) <= 7)
			assert(absf(absf(slot.x - 7) - EnvironmentManager.TRAY_OFFSET) == 1)
			for other in slots:
				assert(slot.distance_to(other) >= 2)
			slots.append(slot)
