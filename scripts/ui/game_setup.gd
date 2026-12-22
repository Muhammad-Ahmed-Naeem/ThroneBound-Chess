extends Control

const MenuStyle := preload("res://scripts/ui/menu_style.gd")

@onready var local_btn := %LocalBtn
@onready var ai_btn := %AiBtn
@onready var color_options := %ColorOptions
@onready var diff_options := %DiffOptions
@onready var back_btn := %BackBtn
@onready var start_btn := %StartBtn

var _config := GameConfiguration.new()

func _ready() -> void:
	MenuStyle.headline(%Heading)
	for label in [%ColorLabel, %DifficultyLabel, %LocalHint, %First, %EngineHint]:
		MenuStyle.caption(label)
	%Camera.add_theme_color_override("font_color", Color("d5c5ab"))
	%Camera.add_theme_font_size_override("font_size", 16)
	color_options.add_item("White", GameConfiguration.PlayerColor.WHITE)
	color_options.add_item("Black", GameConfiguration.PlayerColor.BLACK)
	diff_options.add_item("Easy", GameConfiguration.AIDifficulty.EASY)
	diff_options.add_item("Medium", GameConfiguration.AIDifficulty.MEDIUM)
	diff_options.add_item("Hard", GameConfiguration.AIDifficulty.HARD)
	diff_options.select(1)
	for option in [color_options, diff_options]:
		MenuStyle.option(option)
	MenuStyle.button(back_btn)
	MenuStyle.button(start_btn, true)
	var computer_available := not StockfishEngine.executable_path().is_empty()
	ai_btn.disabled = not computer_available
	%EngineHint.visible = not computer_available
	_select_mode(false)
	for action in [local_btn, ai_btn, color_options, diff_options, start_btn, back_btn]:
		Soundscape.bind(action)
	local_btn.pressed.connect(_select_mode.bind(false))
	ai_btn.pressed.connect(_select_mode.bind(true))
	back_btn.pressed.connect(_back)
	start_btn.pressed.connect(_on_start_pressed)
	MenuStyle.appear($Center)

func _select_mode(computer: bool) -> void:
	_config.game_mode = GameConfiguration.GameMode.VS_AI if computer else GameConfiguration.GameMode.LOCAL_2_PLAYER
	%Local.visible = not computer
	%Options.visible = computer
	MenuStyle.button(local_btn, not computer)
	MenuStyle.button(ai_btn, computer)
	(ai_btn if computer else local_btn).grab_focus()

func _back() -> void:
	SceneTransition.change_scene("res://scenes/ui/main_menu.tscn")

func _on_start_pressed() -> void:
	if _config.game_mode == GameConfiguration.GameMode.VS_AI:
		_config.player_color = color_options.get_selected_id()
		_config.ai_difficulty = diff_options.get_selected_id()
	SceneTransition.start_match(_config)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
