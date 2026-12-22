extends SceneTree

func _init():
	print("Running Draw Rules tests...")
	
	test_insufficient_material()
	test_halfmove_clock()
	test_threefold_repetition()
	test_repetition_through_game()
	test_nested_history()
	test_repetition_rights()
	
	print("All Draw Rules tests passed successfully!")
	quit()

func test_insufficient_material():
	var board = BoardState.new()
	var rules = ChessRules.new()
	
	# K vs K
	board.set_piece(Vector2i(0, 0), ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.WHITE, Vector2i(0, 0)))
	board.set_piece(Vector2i(7, 7), ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.BLACK, Vector2i(7, 7)))
	assert(rules.is_insufficient_material(board) == true, "King vs King is insufficient")
	
	# K + B vs K
	board.set_piece(Vector2i(1, 1), ChessPiece.new(ChessTypes.PieceType.BISHOP, ChessTypes.PieceColor.WHITE, Vector2i(1, 1)))
	assert(rules.is_insufficient_material(board) == true, "King + Bishop vs King is insufficient")
	
	# Change B to N
	board.remove_piece(Vector2i(1, 1))
	board.set_piece(Vector2i(1, 1), ChessPiece.new(ChessTypes.PieceType.KNIGHT, ChessTypes.PieceColor.WHITE, Vector2i(1, 1)))
	assert(rules.is_insufficient_material(board) == true, "King + Knight vs King is insufficient")
	
	# Change N to P
	board.remove_piece(Vector2i(1, 1))
	board.set_piece(Vector2i(1, 1), ChessPiece.new(ChessTypes.PieceType.PAWN, ChessTypes.PieceColor.WHITE, Vector2i(1, 1)))
	assert(rules.is_insufficient_material(board) == false, "King + Pawn vs King is NOT insufficient (can promote)")

func test_halfmove_clock():
	var board = BoardState.new()
	var history = GameHistory.new()
	var exec = MoveExecutor.new()
	var rules = ChessRules.new()
	
	var wk = ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.WHITE, Vector2i(0, 0))
	var wp = ChessPiece.new(ChessTypes.PieceType.PAWN, ChessTypes.PieceColor.WHITE, Vector2i(0, 1))
	board.set_piece(wk.position, wk)
	board.set_piece(wp.position, wp)
	
	assert(history.halfmove_clock == 0, "Starts at 0")
	
	var m1 = ChessMove.new(Vector2i(0, 0), Vector2i(1, 0), wk)
	exec.execute_move(board, m1, history)
	assert(history.halfmove_clock == 1, "Quiet move increments clock")
	
	var m2 = ChessMove.new(Vector2i(0, 1), Vector2i(0, 2), wp)
	exec.execute_move(board, m2, history)
	assert(history.halfmove_clock == 0, "Pawn move resets clock")
	
	history.halfmove_clock = 99
	var m3 = ChessMove.new(Vector2i(1, 0), Vector2i(0, 0), wk)
	exec.execute_move(board, m3, history)
	assert(history.halfmove_clock == 100, "Reaches 100")
	assert(rules.is_draw_by_fifty_move_rule(history) == true, "50-move rule triggers at 100 halfmoves")

func test_threefold_repetition():
	var board = BoardState.new()
	var history = GameHistory.new()
	var exec = MoveExecutor.new()
	var rules = ChessRules.new()
	
	var wk = ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.WHITE, Vector2i(0, 0))
	var bk = ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.BLACK, Vector2i(7, 7))
	board.set_piece(wk.position, wk)
	board.set_piece(bk.position, bk)
	
	# Neither king is on its home square. Keep rights identical across cycles.
	history.white_can_castle_kingside = false
	history.white_can_castle_queenside = false
	history.black_can_castle_kingside = false
	history.black_can_castle_queenside = false
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	assert(rules.is_draw_by_repetition(history) == false)
	
	# Move 1: W King a1->b1
	var m1 = ChessMove.new(Vector2i(0, 0), Vector2i(1, 0), wk)
	exec.execute_move(board, m1, history)
	history.record_position(board, ChessTypes.PieceColor.BLACK)
	
	# Move 2: B King h8->g8
	var m2 = ChessMove.new(Vector2i(7, 7), Vector2i(6, 7), bk)
	exec.execute_move(board, m2, history)
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	
	# Move 3: W King b1->a1
	var m3 = ChessMove.new(Vector2i(1, 0), Vector2i(0, 0), wk)
	exec.execute_move(board, m3, history)
	history.record_position(board, ChessTypes.PieceColor.BLACK)
	assert(rules.is_draw_by_repetition(history) == false)
	
	# Move 4: B King g8->h8
	var m4 = ChessMove.new(Vector2i(6, 7), Vector2i(7, 7), bk)
	exec.execute_move(board, m4, history)
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	assert(rules.is_draw_by_repetition(history) == false, "Needs to happen 3 times with the exact same side to move")
	
	# Move 5: W King a1->b1
	exec.execute_move(board, m1, history)
	history.record_position(board, ChessTypes.PieceColor.BLACK)
	
	# Move 6: B King h8->g8
	exec.execute_move(board, m2, history)
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	
	# Move 7: W King b1->a1
	exec.execute_move(board, m3, history)
	history.record_position(board, ChessTypes.PieceColor.BLACK)
	
	# Move 8: B King g8->h8 (Position 3rd time for WHITE to move)
	exec.execute_move(board, m4, history)
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	
	assert(rules.is_draw_by_repetition(history) == true, "3-fold repetition detected")

func test_repetition_through_game() -> void:
	var game := ChessGame.new()
	var cycle := [Vector2i(6, 0), Vector2i(6, 7), Vector2i(5, 2), Vector2i(5, 5)]
	for after_pawn in [false, true]:
		game.start_new_game()
		assert(game._history.position_keys.size() == 1)
		if after_pawn:
			assert(game.try_move(Vector2i(4, 1), Vector2i(4, 3)) == ChessTypes.MoveResult.SUCCESS)
			# No black pawn can capture e3. Black now starts the knight cycle.
			assert(game._history.en_passant_target == Vector2i(4, 2))
		var order := [cycle[1], cycle[0], cycle[3], cycle[2]] if after_pawn else cycle
		var initial := game._history.position_keys.duplicate()
		for ply in 8:
			var from: Vector2i = order[ply % 4]
			var to: Vector2i = order[(ply + 2) % 4]
			var before := game._history.position_keys.duplicate()
			game.get_legal_moves_for_square(from)
			game.get_all_legal_moves(game.get_current_turn())
			assert(game.try_move(from, from) == ChessTypes.MoveResult.ILLEGAL_MOVE)
			assert(game._history.position_keys == before, "Queries and rejected moves must preserve history")
			assert(game.try_move(from, to) == ChessTypes.MoveResult.SUCCESS)
			assert(game._history.position_keys.size() == initial.size() + ply + 1)
			assert(game.is_game_over() == (ply == 7), "Draw only on the third occurrence")
		assert(game.get_game_result() == ChessTypes.GameResult.DRAW_THREEFOLD_REPETITION)
		assert(game._history.position_keys.count(initial.back()) == 3)
		assert(game.try_move(cycle[0], cycle[2]) == ChessTypes.MoveResult.GAME_OVER)

func test_nested_history() -> void:
	var history := GameHistory.new()
	var board := BoardState.new()
	board.setup_initial_position()
	history.record_position(board, ChessTypes.PieceColor.WHITE)
	var start := history.position_keys.duplicate()
	history.push_state()
	history.record_position(board, ChessTypes.PieceColor.BLACK)
	history.push_state()
	history.pop_state()
	assert(history.position_keys.size() == 2)
	history.pop_state()
	assert(history.position_keys == start)

func test_repetition_rights() -> void:
	var history := GameHistory.new()
	var board := BoardState.new()
	var white := ChessTypes.PieceColor.WHITE
	var black := ChessTypes.PieceColor.BLACK
	for piece in [
		ChessPiece.new(ChessTypes.PieceType.KING, white, Vector2i(4, 0)),
		ChessPiece.new(ChessTypes.PieceType.KING, black, Vector2i(0, 7)),
		ChessPiece.new(ChessTypes.PieceType.PAWN, white, Vector2i(4, 4)),
		ChessPiece.new(ChessTypes.PieceType.PAWN, black, Vector2i(3, 4))
	]:
		board.set_piece(piece.position, piece)
	var key := history.generate_position_key(board, white)
	assert(history.generate_position_key(board, black) != key)
	history.white_can_castle_kingside = false
	assert(history.generate_position_key(board, white) != key)
	history.white_can_castle_kingside = true
	history.en_passant_target = Vector2i(3, 5)
	assert(history.generate_position_key(board, white) != key, "Legal en passant changes the position")
	var rook := ChessPiece.new(ChessTypes.PieceType.ROOK, black, Vector2i(4, 7))
	board.set_piece(rook.position, rook)
	var pinned := history.generate_position_key(board, white)
	history.en_passant_target = null
	assert(history.generate_position_key(board, white) == pinned, "Pinned pawn cannot capture en passant")
