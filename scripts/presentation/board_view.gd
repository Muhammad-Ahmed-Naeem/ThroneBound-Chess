class_name BoardView
extends Node3D

const SQUARE_SIZE: float = 2.0

var _game: ChessGame
var _visualizer: MoveVisualizer

var _selected_pos: Vector2i = Vector2i(-1, -1)
var _legal_moves_cache: Array[ChessMove] = []
var _pieces: Dictionary = {} # Maps Vector2i -> PieceController

var _is_animating: bool = false
var _is_waiting_for_promotion: bool = false
var _animations_pending: int = 0
var _graveyard_white: Array[PieceController] = []
var _graveyard_black: Array[PieceController] = []
const CaptureManager = preload("res://scripts/presentation/capture_presentation_manager.gd")
var _capture_manager: CaptureManager

var _env_manager: EnvironmentManager
var _vfx_controller: VFXController
var _audio_controller: AudioController
var _camera_pivot: Node3D
var _turn_tween: Tween
var _inspecting := false
var _view_offset := Vector2.ZERO
var _return_view: Tween
var _view_yaw := 0.0
var _ai_delay: Tween

const StockfishAdapterClass = preload("res://scripts/ai/stockfish_adapter.gd")
var _stockfish: StockfishAdapterClass

@onready var game_hud = get_node_or_null("CanvasLayer/GameHUD")
@onready var pause_menu = get_node_or_null("CanvasLayer/PauseMenu")
@onready var result_screen = get_node_or_null("CanvasLayer/GameResultScreen")

func _ready() -> void:
	_game = ChessGame.new()
	_game.move_executed.connect(_on_move_executed)
	_visualizer = MoveVisualizer.new()
	add_child(_visualizer)
	
	_capture_manager = CaptureManager.new()
	add_child(_capture_manager)
	_capture_manager.capture_presentation_finished.connect(_on_piece_animation_done)
	
	_env_manager = EnvironmentManager.new()
	add_child(_env_manager)
	
	_vfx_controller = VFXController.new()
	add_child(_vfx_controller)
	
	_audio_controller = AudioController.new()
	add_child(_audio_controller)
	
	if SceneTransition.current_config.game_mode == GameConfigClass.GameMode.VS_AI:
		_stockfish = StockfishAdapterClass.new()
		add_child(_stockfish)
	
	_generate_board()
	
	# Position the camera for a better view using a pivot
	var camera = get_node_or_null("Camera3D")
	if camera:
		_camera_pivot = Node3D.new()
		_camera_pivot.position = Vector3(7.0, 0.0, 7.0)
		add_child(_camera_pivot)
		
		remove_child(camera)
		_camera_pivot.add_child(camera)
		
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.far = 76
		get_viewport().size_changed.connect(_fit_camera)
		_fit_camera()

		
		# Milestone 12: register pivot with VFXController for combat camera shake
		if _vfx_controller and _vfx_controller.has_method("set_camera_pivot"):
			_vfx_controller.set_camera_pivot(_camera_pivot)
	
	if pause_menu:
		if game_hud:
			game_hud.pause_requested.connect(_pause)
		pause_menu.restart_requested.connect(start_match)
		pause_menu.main_menu_requested.connect(func(): SceneTransition.change_scene("res://scenes/ui/main_menu.tscn"))
		pause_menu.visibility_changed.connect(_on_pause_menu_visibility_changed)
		
	if result_screen:
		result_screen.rematch_requested.connect(start_match)
		result_screen.main_menu_requested.connect(func(): SceneTransition.change_scene("res://scenes/ui/main_menu.tscn"))
		
	start_match()
	_vfx_controller.warm_up()

func start_match() -> void:
	_reset_inspection()
	_stop_ai()
	if _turn_tween:
		_turn_tween.kill()
	_capture_manager.cancel_sequence()
	_vfx_controller.cancel_effects()
	_audio_controller.stop_all()
	_is_animating = false
	_is_waiting_for_promotion = false
	_animations_pending = 0
	get_tree().paused = false
	_game.start_new_game()
	_visualizer.clear_last_move()
	_clear_selection()
	for child in get_children():
		if child is PieceController or child is PromotionMenu:
			remove_child(child)
			child.queue_free()
	_pieces.clear()
	_graveyard_white.clear()
	_graveyard_black.clear()

	_generate_pieces()
	
	if game_hud:
		if game_hud.has_method("reset_hud"):
			game_hud.reset_hud()
		game_hud.update_hud(_game.get_current_turn(), _game.is_current_player_in_check())
		
	if result_screen:
		result_screen.hide_result()
		
	_update_camera_for_turn(_game.get_current_turn(), true)
	_check_ai_turn()

func _on_pause_menu_visibility_changed() -> void:
	if pause_menu.visible:
		_stop_ai()
	else:
		_check_ai_turn()

func _is_ai_turn() -> bool:
	if SceneTransition.current_config.game_mode != GameConfigClass.GameMode.VS_AI: return false
	var ai_color = ChessTypes.PieceColor.BLACK if SceneTransition.current_config.player_color == GameConfigClass.PlayerColor.WHITE else ChessTypes.PieceColor.WHITE
	return _game.get_current_turn() == ai_color

func _pause() -> void:
	if not _is_waiting_for_promotion and not _game.is_game_over() and not get_tree().paused:
		_reset_inspection()
		pause_menu.open()

func _stop_ai() -> void:
	if game_hud:
		game_hud.set_thinking(false)
	if _ai_delay:
		_ai_delay.kill()
	if _stockfish:
		_stockfish.stop_search()

func _check_ai_turn() -> void:
	if _is_animating or not _is_ai_turn() or _game.is_game_over() or get_tree().paused:
		return
	if _ai_delay:
		_ai_delay.kill()
	if game_hud:
		game_hud.set_thinking(true)
	_ai_delay = create_tween()
	_ai_delay.tween_callback(func():
		_stockfish.request_move(_game, SceneTransition.current_config.ai_difficulty)
	).set_delay(0.35)

func _generate_board() -> void:
	# The inset playing bed is a single quad below the raised outer lip.
	# Its four vertices have their own UV island on the original glTF board.
	var board := MeshInstance3D.new()
	board.name = "PlayingSurface"
	board.mesh = PieceController.get_board_mesh()
	var arrays := board.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bed := AABB()
	var count := 0
	for i in vertices.size():
		if uvs[i].x < 0.431 and uvs[i].y > 0.5:
			bed = AABB(vertices[i], Vector3.ZERO) if count == 0 else bed.expand(vertices[i])
			count += 1
	assert(count == 4 and bed.size.y < 0.001)
	var span := 8 * SQUARE_SIZE
	board.scale = Vector3(span / bed.size.x, span / bed.size.x, span / bed.size.z)
	board.position = EnvironmentManager.CENTER - bed.get_center() * board.scale
	add_child(board)
	_env_manager.build_table((board.transform * board.mesh.get_aabb()).position.y)

func _generate_pieces() -> void:
	var all = _game.get_board().get_all_pieces()
	for p in all:
		var pc = PieceController.new()
		add_child(pc)
		pc.setup(p, SQUARE_SIZE)
		_pieces[p.position] = pc

func _on_move_executed(move: ChessMove) -> void:
	_is_animating = true
	if game_hud:
		game_hud.set_thinking(false)
	_visualizer.show_last_move(move, SQUARE_SIZE)
	_clear_selection()
	
	# ChessGame has already moved the shared ChessPiece objects. The dictionary
	# still has their old keys, including the en passant defender's actual square.
	var attacker: PieceController = _pieces[move.from_position]
	var defender: PieceController
	if move.captured_piece:
		defender = _pieces[move.captured_piece.position]
		_pieces.erase(move.captured_piece.position)
		if game_hud:
			game_hud.record_capture(move.captured_piece, move.moving_piece.color)

	_animations_pending = 0
	# A single pass also picks up the rook in either castling direction.
	for source: Vector2i in _pieces.keys():
		var piece: PieceController = _pieces[source]
		var destination := piece.logical_piece.position
		if destination == source:
			continue
		_pieces.erase(source)
		_pieces[destination] = piece
		_animations_pending += 1
		if piece == attacker and defender:
			continue
		piece.move_completed.connect(_on_piece_animation_done, CONNECT_ONE_SHOT)
		piece.move_to(destination, SQUARE_SIZE)
		if piece == attacker:
			piece.move_completed.connect(_audio_controller.play_movement.bind(
					chess_to_world(destination)), CONNECT_ONE_SHOT)

	if defender:
		var white := defender.logical_piece.color == ChessTypes.PieceColor.WHITE
		var tray := _graveyard_white if white else _graveyard_black
		var slot := EnvironmentManager.graveyard_slot(white, tray.size())
		tray.append(defender)
		_capture_manager.play_capture_sequence(attacker, defender, move, SQUARE_SIZE,
				slot, _vfx_controller, _audio_controller)
	if _animations_pending == 0:
		_on_piece_animation_done()

func _on_piece_animation_done() -> void:
	if _animations_pending > 0:
		_animations_pending -= 1
	if _animations_pending == 0:
		for piece: PieceController in _pieces.values():
			piece.update_visuals(SQUARE_SIZE)
		_is_animating = false
		if game_hud:
			game_hud.update_hud(_game.get_current_turn(), _game.is_current_player_in_check())
			
		if _game.is_game_over():
			var winner = -1
			if _game.get_game_result() == ChessTypes.GameResult.CHECKMATE:
				winner = ChessTypes.PieceColor.WHITE if _game.get_current_turn() == ChessTypes.PieceColor.BLACK else ChessTypes.PieceColor.BLACK
			if result_screen:
				result_screen.display_result(_game.get_game_result(), winner)
		else:
			_update_camera_for_turn(_game.get_current_turn())
			_check_ai_turn()

# Track release even over a UI control. A drag only changes the camera,
# so it cannot select or move a piece while inspecting the table.
func _input(event: InputEvent) -> void:
	if not _inspecting:
		return
	if event is InputEventMouseMotion:
		var delta := (event as InputEventMouseMotion).relative
		_set_inspection((_view_offset + delta * 0.004).clamp(Vector2(-0.72,-0.48), Vector2(0.72,0.31)))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		_inspecting = false
		_return_view = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_return_view.tween_method(_set_inspection, _view_offset, Vector2.ZERO, 0.3)
	else:
		return
	get_viewport().set_input_as_handled()

func _set_inspection(offset: Vector2) -> void:
	_view_offset = offset
	_fit_camera()
	if game_hud:
		game_hud.queue_redraw()

func _reset_inspection() -> void:
	if _return_view:
		_return_view.kill()
	_inspecting = false
	_set_inspection(Vector2.ZERO)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready():
		_reset_inspection()

func _unhandled_input(event: InputEvent) -> void:
	if _is_waiting_for_promotion: return
	if event.is_action_pressed("ui_cancel") and pause_menu:
		get_viewport().set_input_as_handled()
		_pause()
		return
		
	if _is_animating or get_tree().paused or _game.is_game_over(): return
	if _is_ai_turn() or _inspecting: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _return_view:
			_return_view.kill()
		_inspecting = true
		return
	if _return_view and _return_view.is_running():
		return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_square_click(pick_square(event.position))

func pick_square(screen_pos: Vector2) -> Vector2i:
	# Invert the presentation-only reflection in board_view.gdshader.
	screen_pos.x = get_viewport().get_visible_rect().size.x - screen_pos.x
	var camera := get_viewport().get_camera_3d()
	var hit = Plane(Vector3.UP, 0).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	return world_to_chess(hit) if hit != null else Vector2i(-1, -1)

func _handle_square_click(pos: Vector2i) -> void:
	if pos.x < 0 or pos.x > 7 or pos.y < 0 or pos.y > 7:
		_clear_selection()
		return
		
	# Try to execute move if a piece is currently selected
	if _selected_pos != Vector2i(-1, -1):
		var target_move: ChessMove = null
		for m in _legal_moves_cache:
			if m.to_position == pos:
				target_move = m
				break
				
		if target_move != null:
			if target_move.move_type == ChessMove.MoveType.PROMOTION:
				_show_promotion_menu(_selected_pos, pos)
				return
				
			var res = _game.try_move(_selected_pos, pos, -1)
			if res == ChessTypes.MoveResult.SUCCESS:
				return
				
		_clear_selection()
	
	var clicked_piece = _game.get_board().get_piece(pos)
	if clicked_piece != null and clicked_piece.color == _game.get_current_turn():
		_selected_pos = pos
		_legal_moves_cache = _game.get_legal_moves_for_square(pos)
		_visualizer.show_legal_moves(_legal_moves_cache, SQUARE_SIZE)
		_visualizer.show_selection(pos, SQUARE_SIZE)

func _clear_selection() -> void:
	if _selected_pos != Vector2i(-1, -1):
		_selected_pos = Vector2i(-1, -1)
	_legal_moves_cache.clear()
	_visualizer.clear_visuals()

func _show_promotion_menu(from_pos: Vector2i, to_pos: Vector2i) -> void:
	_is_waiting_for_promotion = true
	var menu = PromotionMenu.new()
	menu.piece_selected.connect(func(piece_type: int):
		_on_promotion_selected(from_pos, to_pos, piece_type)
	)
	menu.canceled.connect(func():
		_is_waiting_for_promotion = false
		_clear_selection()
	)
	add_child(menu)

func _on_promotion_selected(from_pos: Vector2i, to_pos: Vector2i, piece_type: int) -> void:
	_is_waiting_for_promotion = false
	if _game.try_move(from_pos, to_pos, piece_type) != ChessTypes.MoveResult.SUCCESS:
		_clear_selection()

func chess_to_world(pos: Vector2i) -> Vector3:
	return Vector3(pos.x * SQUARE_SIZE, 0, pos.y * SQUARE_SIZE)

func world_to_chess(pos: Vector3) -> Vector2i:
	var x = round(pos.x / SQUARE_SIZE)
	var z = round(pos.z / SQUARE_SIZE)
	return Vector2i(x, z)

const GameConfigClass = preload("res://scripts/ui/game_configuration.gd")

func _fit_camera() -> void:
	var screen := get_viewport().get_visible_rect().size
	var camera := _camera_pivot.get_child(0) as Camera3D
	_camera_pivot.rotation.y = _view_yaw + _view_offset.x
	camera.position = Vector3(0, 17.5, -14).rotated(Vector3.RIGHT, _view_offset.y)
	camera.basis = Basis.looking_at(Vector3(0, 0, -1.65) - camera.position, Vector3.UP)
	var orbit := absf(sin(_view_yaw))
	# Pull back along the optical axis during a turn so the near tray
	# stays inside the perspective frustum as its outer corner swings past.
	camera.position += camera.basis.z * 14.0 * orbit
	camera.fov = rad_to_deg(2 * atan(maxf(0.493, 0.85 * screen.y / screen.x))) + 4 * orbit
	_audio_controller.align_listener(camera)

func _rotate_view(angle: float) -> void:
	_view_yaw = angle
	_fit_camera()

func _update_camera_for_turn(turn: int, instant: bool = false) -> void:
	if not _camera_pivot: return
	var config := SceneTransition.current_config
	var black := turn == ChessTypes.PieceColor.BLACK
	if config.game_mode == GameConfigClass.GameMode.VS_AI:
		black = config.player_color == GameConfigClass.PlayerColor.BLACK
		instant = true
	var target := PI if black else 0.0
	if instant:
		_rotate_view(target)
		if game_hud:
			game_hud.set_perspective(black)
		return
	_is_animating = true
	if game_hud:
		game_hud.set_perspective(black, true)
	_turn_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.tween_method(_rotate_view, _view_yaw, target, 0.72)
	_turn_tween.tween_callback(func():
		_is_animating = false
		if game_hud:
			game_hud.set_perspective(black)
	)
