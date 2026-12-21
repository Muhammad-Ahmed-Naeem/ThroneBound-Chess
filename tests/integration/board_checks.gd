extends Node

var board: BoardView

func _ready() -> void:
	board = preload("res://scenes/chess/chess_board.tscn").instantiate()
	add_child(board)
	await get_tree().process_frame
	_check_grid()
	_check_pieces()
	_check_trays()
	await get_tree().process_frame
	print("Board checks complete")
	get_tree().quit()

func _check_grid() -> void:
	var camera := get_viewport().get_camera_3d()
	var vertices: PackedVector3Array = board.get_node("PlayingSurface").mesh.get_faces()
	assert(vertices.size() == 384)
	for angle in [0.0, PI / 4, PI]:
		board._camera_pivot.rotation.y = angle
		for rank in 8:
			for file in 8:
				var square := Vector2i(file, rank)
				var center := board.chess_to_world(square)
				var first := (rank * 8 + file) * 6
				assert(vertices[first].is_equal_approx(center - Vector3(1,0,1)))
				assert(vertices[first+2].is_equal_approx(center + Vector3(1,0,1)))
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
	board._camera_pivot.rotation.y = 0
	board._visualizer.clear_visuals()
	board._visualizer.clear_last_move()

func _check_pieces() -> void:
	for piece: PieceController in board._pieces.values():
		var model := piece.get_mesh_instance()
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
