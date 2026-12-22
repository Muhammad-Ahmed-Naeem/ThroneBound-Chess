extends Node

# Run with -- --test-settings so preferences never touch the player's profile.
var board: BoardView

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Preferences._path != "res://.godot/test-settings.cfg":
		push_error("Supply -- --test-settings")
		get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(1.4).timeout
		assert(is_equal_approx(Soundscape._score.volume_db, -8.0))
	await get_tree().process_frame
	get_tree().current_scene = null
	SceneTransition.change_scene("res://scenes/ui/main_menu.tscn")
	var menu = await _scene("MainMenu")
	assert(get_viewport().get_camera_3d() != null)
	var shade := menu.get_node("Backdrop/Shade") as TextureRect
	assert(shade.size.is_equal_approx(get_viewport().get_visible_rect().size))
	assert(Soundscape._score.bus == "Music" and Soundscape._score.stream.loop)
	assert(Soundscape._focus.bus == "SFX" and Soundscape._confirm.bus == "SFX")
	if DisplayServer.get_name() != "headless":
		assert(Soundscape._score.playing)
	_escape()
	assert(menu.quit_confirm_panel.visible)
	_escape()
	assert(not menu.quit_confirm_panel.visible)
	menu.settings_btn.pressed.emit()
	var settings = await _scene("SettingsMenu")
	if "--reload" in OS.get_cmdline_user_args():
		assert(settings.get_node("%MasterSlider").value == 0.5)
		assert(settings.get_node("%MusicSlider").value == 0)
		assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
		assert(settings.get_node("%SFXSlider").value == 0.25)
		assert(not settings.get_node("%VsyncCheck").button_pressed)
		assert(settings.get_node("%WinOption").selected == Preferences.Mode.BORDERLESS)
		assert(settings.get_node("%QualityOption").selected == Preferences.Quality.PERFORMANCE)
		assert(is_equal_approx(get_viewport().scaling_3d_scale, 0.67))
		if DisplayServer.get_name() != "headless":
			assert(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
			assert(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED)
		print("Reloaded saved display and audio preferences")
		Soundscape.request_quit()
		return
	settings.get_node("%MasterSlider").value = 0.5
	settings.get_node("%MusicSlider").value = 0
	settings.get_node("%SFXSlider").value = 0.25
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	assert(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.5)))
	assert(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")), linear_to_db(0.25)))
	settings.get_node("%VsyncCheck").button_pressed = false
	# Reapply a saved Windowed mode after a project or OS fullscreen override.
	if DisplayServer.get_name() != "headless":
		Preferences.set_mode(Preferences.Mode.WINDOWED)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Preferences.set_mode(Preferences.Mode.WINDOWED)
		assert(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED)
	for mode in [1, 0, 2]:
		settings.get_node("%WinOption").select(mode)
		settings.get_node("%WinOption").item_selected.emit(mode)
		await get_tree().create_timer(0.3).timeout
		if DisplayServer.get_name() != "headless":
			var expected := [DisplayServer.WINDOW_MODE_WINDOWED,
				DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, DisplayServer.WINDOW_MODE_FULLSCREEN]
			assert(DisplayServer.window_get_mode() == expected[mode])
			assert(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED)
	var graphics := settings.get_node("%QualityOption") as OptionButton
	for preset in [Preferences.Quality.HIGH, Preferences.Quality.BALANCED, Preferences.Quality.PERFORMANCE]:
		graphics.select(preset)
		graphics.item_selected.emit(preset)
		assert(is_equal_approx(get_viewport().scaling_3d_scale, Preferences.SCALES[preset]))
	settings.get_node("%BackBtn").pressed.emit()
	menu = await _scene("MainMenu")
	menu.play_btn.pressed.emit()
	var setup = await _scene("GameSetupMenu")
	setup.local_btn.pressed.emit()
	setup.start_btn.pressed.emit()
	board = await _scene("ChessBoard")
	Engine.time_scale = 4
	await _moves("e2e4")
	var pause = board.pause_menu
	var camera := get_viewport().get_camera_3d()
	_escape()
	assert(pause.visible and get_tree().paused)
	for keyboard in [true, false]:
		pause.settings_button.pressed.emit()
		await get_tree().process_frame
		assert(get_viewport().get_camera_3d() == camera)
		if keyboard:
			_escape()
		else:
			pause._settings_instance.get_node("%BackBtn").pressed.emit()
		await get_tree().process_frame
		assert(pause._settings_instance == null and get_tree().paused and pause.visible)
	_escape()
	assert(not get_tree().paused and board._pieces.has(Vector2i(4,3)))
	await _moves("a7a6 e4e5 d7d5 e5d6")
	if DisplayServer.get_name() != "headless":
		assert(is_equal_approx(Soundscape._score.volume_db, -15.0))
	assert(board._graveyard_black.size() == 1 and not board._pieces.has(Vector2i(3,4)))
	board.start_match()
	await _moves("e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1")
	assert(board._pieces[Vector2i(5,0)].logical_piece.type == ChessTypes.PieceType.ROOK)
	board.start_match()
	await _moves("a2a4 h7h5 a4a5 h5h4 a5a6 h4h3 a6b7 h3g2")
	for cancel in [true, false]:
		_click(Vector2i(1,6))
		_click(Vector2i(0,7))
		await get_tree().process_frame
		assert(board._is_waiting_for_promotion)
		if cancel:
			_escape()
			assert(not board._is_waiting_for_promotion and not get_tree().paused)
			await get_tree().process_frame
		else:
			var choice := board.find_child("Knight", true, false) as Button
			choice.pressed.emit()
			await _settle()
			assert(board._pieces[Vector2i(0,7)]._last_known_type == ChessTypes.PieceType.KNIGHT)
	board.start_match()
	await _moves("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8")
	assert(board.result_screen.visible and board.result_screen.subtitle_label.text == "THREEFOLD REPETITION")
	board.result_screen.rematch_button.pressed.emit()
	assert(board._game._history.position_keys.size() == 1 and not board._game.is_game_over())
	await _moves("f2f3 e7e5 g2g4 d8h4")
	assert(board.result_screen.visible and board.result_screen.title_label.text == "CHECKMATE")
	board.result_screen.rematch_button.pressed.emit()
	# Kxb2 leaves bare kings, triggering the core's insufficient material result.
	var state := board._game.get_board()
	state.clear()
	for piece in board._pieces.values():
		piece.free()
	board._pieces.clear()
	for piece in [
		ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.WHITE, Vector2i.ZERO),
		ChessPiece.new(ChessTypes.PieceType.KING, ChessTypes.PieceColor.BLACK, Vector2i(7,7)),
		ChessPiece.new(ChessTypes.PieceType.ROOK, ChessTypes.PieceColor.BLACK, Vector2i.ONE)
	]:
		state.set_piece(piece.position, piece)
	board._generate_pieces()
	await _moves("a1b2")
	assert(board.result_screen.visible and board.result_screen.title_label.text == "DRAW")
	print("Local play, settings overlay, en passant, castling, promotion, checkmate and draw passed")
	Engine.time_scale = 1
	board.result_screen.main_menu_button.pressed.emit()
	menu = await _scene("MainMenu")
	menu.play_btn.pressed.emit()
	setup = await _scene("GameSetupMenu")
	setup.ai_btn.pressed.emit()
	setup.color_options.select(1)
	setup.start_btn.pressed.emit()
	board = await _scene("ChessBoard")
	assert(board.game_hud.turn_label.text == "AI thinking...")
	_escape()
	await get_tree().create_timer(0.5).timeout
	assert(board._game._move_history.is_empty())
	_escape()
	await board._game.move_executed
	await _settle()
	assert(board._game._move_history.size() == 1)
	assert(board.game_hud.turn_label.text == "Black to move")
	board.game_hud.get_node("PauseButton").pressed.emit()
	board.pause_menu.main_menu_button.pressed.emit()
	menu = await _scene("MainMenu")
	print("AI pause, resume, move and main menu passed")
	_escape()
	assert(menu.quit_confirm_panel.visible)
	# Shutdown must finish its fade even if simulation time slows down.
	Engine.time_scale = 0.1
	Soundscape._score.tree_exiting.connect(func():
		assert(Soundscape._score.stream == null and not Soundscape._score.playing)
		print("Music playback released before shutdown")
	)
	menu.quit_yes_btn.pressed.emit()

func _scene(expected: String) -> Node:
	while SceneTransition.transitioning:
		await get_tree().process_frame
	var scene := get_tree().current_scene
	assert(scene.name == expected)
	return scene

func _escape() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	get_viewport().push_input(event)

func _click(square: Vector2i) -> void:
	var pixel := get_viewport().get_camera_3d().unproject_position(board.chess_to_world(square))
	pixel.x = get_viewport().get_visible_rect().size.x - pixel.x
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pixel
	click.pressed = true
	get_viewport().push_input(click, true)
	click.pressed = false
	get_viewport().push_input(click, true)

func _moves(sequence: String) -> void:
	for code in sequence.split(" "):
		var move := StockfishAdapter.parse_uci_move(code)
		_click(move.from)
		_click(move.to)
		await _settle()
		var piece: PieceController = board._pieces[move.to]
		assert(piece.position.is_equal_approx(board.chess_to_world(move.to)))
		assert(board._visualizer._last.position.is_equal_approx(piece.position + Vector3.UP * 0.01))

func _settle() -> void:
	while board._is_animating:
		await get_tree().process_frame
	await get_tree().process_frame
