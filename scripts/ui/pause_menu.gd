extends Control

@onready var resume_button = $CenterContainer/VBoxContainer/MarginContainer/ResumeButton
@onready var restart_button = $CenterContainer/VBoxContainer/RestartButton
@onready var settings_button = $CenterContainer/VBoxContainer/SettingsButton
@onready var main_menu_button = $CenterContainer/VBoxContainer/MainMenuButton

signal restart_requested
signal main_menu_requested

const SettingsMenu = preload("res://scenes/ui/settings_menu.tscn")
var _settings_instance

func _ready() -> void:
	preload("res://scripts/ui/menu_style.gd").modal($CenterContainer/VBoxContainer)
	for action in $CenterContainer.find_children("*", "Button", true, false):
		Soundscape.bind(action)
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	hide()

func open() -> void:
	get_tree().paused = true
	show()
	resume_button.grab_focus()

func close() -> void:
	get_tree().paused = false
	hide()
	$CenterContainer.show()
	if _settings_instance != null:
		_settings_instance.queue_free()
		_settings_instance = null

func _on_resume_pressed() -> void:
	close()

func _on_restart_pressed() -> void:
	close()
	restart_requested.emit()

func _on_settings_pressed() -> void:
	if _settings_instance == null:
		_settings_instance = SettingsMenu.instantiate()
		_settings_instance.overlay = true
		_settings_instance.closed.connect(_settings_closed)
		$CenterContainer.hide()
		add_child(_settings_instance)

func _settings_closed() -> void:
	_settings_instance = null
	$CenterContainer.show()
	settings_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if visible and _settings_instance == null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func _on_main_menu_pressed() -> void:
	# Keep the match paused until the transition removes the scene.
	main_menu_requested.emit()
