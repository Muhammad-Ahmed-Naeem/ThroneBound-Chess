extends Node

const Type := ChessTypes.PieceType
const ColorSide := ChessTypes.PieceColor
const STARTS := [Vector2i(2,3),Vector2i(2,2),Vector2i(1,2),Vector2i(3,1),Vector2i(3,2),Vector2i(3,3)]
var board: BoardView
var times: Array[int] = []
var last_tick := 0
var contacts: Array[AudioStream] = []

func _on_sound(player: Node) -> void:
	if player is AudioStreamPlayer3D and player.stream in board._audio_controller._contacts:
		assert(player.bus == "SFX")
		contacts.append(player.stream)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if last_tick:
		times.append(now - last_tick)
	last_tick = now

func _ready() -> void:
	if "--profile" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 120
	var ai := "--stockfish" in OS.get_cmdline_user_args()
	SceneTransition.current_config.game_mode = GameConfiguration.GameMode.VS_AI if ai else GameConfiguration.GameMode.LOCAL_2_PLAYER
	board = preload("res://scenes/chess/chess_board.tscn").instantiate()
	add_child(board)
	assert(board._audio_controller._contacts.size() == 3)
	board._audio_controller.child_entered_tree.connect(_on_sound)
	await get_tree().create_timer(0.7).timeout
	print("Viewport ", get_viewport().get_texture().get_size() if DisplayServer.get_name() != "headless" else Vector2.ZERO,
			" VSync ", DisplayServer.window_get_vsync_mode(), " frame limit ", Engine.max_fps)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	times.clear()
	for color in [ColorSide.WHITE, ColorSide.BLACK]:
		for type in STARTS.size():
			var target := _position(type, color)
			var count := contacts.size()
			if ai:
				board._stockfish.request_move(board._game, GameConfiguration.AIDifficulty.MEDIUM)
				await board._game.move_executed
			else:
				board._handle_square_click(_orient(STARTS[type], color))
				board._handle_square_click(target)
			assert(board._capture_manager._is_busy, "Expected queen capture")
			await board._capture_manager.capture_presentation_finished
			assert(contacts.size() == count + 1, "One contact per capture, including volleys")
			if count > 0:
				assert(contacts[-1] != contacts[-2])
			var piece: PieceController = board._pieces[target]
			assert(piece.logical_piece.type == type and piece.logical_piece.color == color)
			assert(piece.position.is_equal_approx(board.chess_to_world(target)))
			var tray := board._graveyard_black if color == ColorSide.WHITE else board._graveyard_white
			assert(tray.size() == 1)
			assert(tray[0].position.is_equal_approx(EnvironmentManager.graveyard_slot(color == ColorSide.BLACK, 0)))
			for model: PieceController in [piece, tray[0]]:
				var visual := model.get_mesh_instance()
				assert(visual.scale.is_equal_approx(model._rest_scale))
				assert(visual.basis.orthonormalized().is_equal_approx(Basis.from_euler(model.get_base_rotation())))
			print("Capture ", color, " ", Type.keys()[type])
			while board._is_animating:
				await get_tree().process_frame
	var elapsed := 0
	for sample in times:
		elapsed += sample
	print("Average FPS ", snappedf(1000000.0 * times.size() / elapsed, 0.1))
	times.sort()
	print("Frame samples ", times.size(), " median/p95/p99/max us ", [times[times.size()/2], times[int(times.size()*0.95)], times[int(times.size()*0.99)],times.back()])
	for type in [Type.ROOK, Type.BISHOP]:
		var target := _position(type, ColorSide.WHITE)
		board._game.try_move(STARTS[type], target)
		await get_tree().create_timer(0.43).timeout
		assert(board._vfx_controller.projectiles.any(func(p): return p._is_launched))
		board.start_match()
		board._stop_ai()
		await get_tree().create_timer(0.9).timeout
		assert(not board._is_animating and board._pieces.size() == 32)
		assert(not board._vfx_controller.projectiles.any(func(p): return p._is_launched))
		assert(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans)
	var end := _position(Type.ROOK, ColorSide.WHITE)
	board._game.try_move(STARTS[Type.ROOK], end)
	await get_tree().create_timer(0.43).timeout
	board.queue_free()
	await get_tree().create_timer(0.9).timeout
	assert(get_tree().get_processed_tweens().is_empty(), "A presentation tween survived scene exit")
	assert(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0)
	print("Combat checks complete, no orphan nodes or active tweens")
	Soundscape.request_quit()

func _orient(square: Vector2i, color: int) -> Vector2i:
	return square if color == ColorSide.WHITE else Vector2i(7,7) - square

func _position(type: int, color: int) -> Vector2i:
	SceneTransition.current_config.player_color = GameConfiguration.PlayerColor.BLACK if color == ColorSide.WHITE else GameConfiguration.PlayerColor.WHITE
	board.start_match()
	board._stop_ai()
	for piece in board._pieces.values():
		piece.free()
	board._pieces.clear()
	var game := board._game
	var state := game.get_board()
	state.clear()
	if color == ColorSide.BLACK:
		game._turn_manager.switch_turn()
	var enemy := ColorSide.BLACK if color == ColorSide.WHITE else ColorSide.WHITE
	var target := _orient(Vector2i(3,4), color)
	var pieces := [
		ChessPiece.new(type, color, _orient(STARTS[type], color)),
		ChessPiece.new(Type.QUEEN, enemy, target),
		ChessPiece.new(Type.KING, enemy, _orient(Vector2i(7,6), color)),
		ChessPiece.new(Type.PAWN, enemy, _orient(Vector2i(7,5), color))
	]
	if type != Type.KING:
		pieces.append(ChessPiece.new(Type.KING, color, _orient(Vector2i(0,0), color)))
	for piece in pieces:
		state.set_piece(piece.position, piece)
	var history := game._history
	history.white_can_castle_kingside = false
	history.white_can_castle_queenside = false
	history.black_can_castle_kingside = false
	history.black_can_castle_queenside = false
	board._generate_pieces()
	board._update_camera_for_turn(color, true)
	return target
