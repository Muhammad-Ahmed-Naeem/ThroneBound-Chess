extends Control

const MenuStyle := preload("res://scripts/ui/menu_style.gd")

@onready var play_btn := %Play
@onready var settings_btn := %Settings
@onready var quit_btn := %Quit
@onready var quit_confirm_panel := $QuitConfirmPanel
@onready var quit_yes_btn := %Exit
@onready var quit_no_btn := %Cancel

func _ready() -> void:
	MenuStyle.panel($QuitConfirmPanel/Center/Panel)
	MenuStyle.button(quit_no_btn)
	MenuStyle.button(quit_yes_btn, true)
	play_btn.grab_focus()
	for action in [play_btn,settings_btn,quit_btn,quit_yes_btn,quit_no_btn]:
		Soundscape.bind(action)
	play_btn.pressed.connect(SceneTransition.change_scene.bind("res://scenes/ui/game_setup.tscn"))
	settings_btn.pressed.connect(SceneTransition.change_scene.bind("res://scenes/ui/settings_menu.tscn"))
	quit_btn.pressed.connect(_confirm.bind(true))
	quit_no_btn.pressed.connect(_confirm.bind(false))
	quit_yes_btn.pressed.connect(_request_quit)
	MenuStyle.appear($Front)

func _confirm(active: bool) -> void:
	quit_confirm_panel.visible = active
	for button in [play_btn, settings_btn, quit_btn]:
		button.focus_mode = Control.FOCUS_NONE if active else Control.FOCUS_ALL
	if active:
		quit_no_btn.grab_focus()
	else:
		quit_btn.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_confirm(not quit_confirm_panel.visible)

func _request_quit() -> void:
	set_process_unhandled_input(false)
	quit_yes_btn.disabled = true
	quit_no_btn.disabled = true
	Soundscape.request_quit()
