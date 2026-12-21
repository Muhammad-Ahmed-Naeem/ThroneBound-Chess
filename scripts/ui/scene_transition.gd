extends CanvasLayer

const GameConfig = preload("res://scripts/ui/game_configuration.gd")
var current_config: GameConfig = GameConfig.new()
var transitioning := false
var _veil := ColorRect.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color("08070b")
	_veil.hide()
	set_process_input(false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func change_scene(path: String) -> void:
	if transitioning:
		return
	transitioning = true
	set_process_input(true)
	_veil.show()
	_veil.modulate.a = 0
	await create_tween().tween_property(_veil, "modulate:a", 1.0, 0.16).finished
	var error := get_tree().change_scene_to_file(path)
	if error == OK:
		get_tree().paused = false
		await get_tree().scene_changed
	else:
		push_error("Could not open %s" % path)
	await create_tween().tween_property(_veil, "modulate:a", 0.0, 0.22).finished
	_veil.hide()
	transitioning = false
	set_process_input(false)

func start_match(config: GameConfig) -> void:
	if transitioning:
		return
	current_config = config
	change_scene("res://scenes/chess/chess_board.tscn")
