extends Control

const MenuStyle := preload("res://scripts/ui/menu_style.gd")

@onready var background = $Background
@onready var play_btn = $Background/Hotspots/PlayBtn
@onready var settings_btn = $Background/Hotspots/SettingsBtn
@onready var quit_btn = $Background/Hotspots/QuitBtn

@onready var audio_hover = $AudioHover
@onready var audio_click = $AudioClick

@onready var quit_confirm_panel = $QuitConfirmPanel
@onready var quit_yes_btn = $QuitConfirmPanel/PanelContainer/Margin/VBox/HBox/YesBtn
@onready var quit_no_btn = $QuitConfirmPanel/PanelContainer/Margin/VBox/HBox/NoBtn

var _buttons: Array[Button] = []

func _ready() -> void:
	DisplayServer.window_set_title("Thronebound Chess")
	
	_buttons = [play_btn, settings_btn, quit_btn, quit_yes_btn, quit_no_btn]
	
	for btn in _buttons:
		btn.pressed.connect(_on_button_pressed.bind(btn))
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))
		btn.button_down.connect(_on_button_down.bind(btn))
		
		# Ensure glow is invisible initially (only main menu buttons have glow)
		var glow = btn.get_node_or_null("Glow")
		if glow:
			glow.modulate.a = 0.0
	
	background.resized.connect(_fit_hotspots)
	_fit_hotspots()
	_confirm_quit(false)
	play_btn.grab_focus()
	for button in _buttons:
		MenuStyle.focus(button)

	# Start with background completely dark, then fade in
	background.modulate = Color(0, 0, 0, 1)
	_play_intro_animation()

func _fit_hotspots() -> void:
	var art: Vector2 = background.texture.get_size()
	var ratio: Vector2 = background.size / art
	var hotspots := $Background/Hotspots
	hotspots.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hotspots.size = art * minf(ratio.x, ratio.y)
	hotspots.position = (background.size - hotspots.size) * 0.5

func _confirm_quit(active: bool) -> void:
	quit_confirm_panel.visible = active
	$Background/Hotspots.visible = not active
	if active:
		quit_no_btn.grab_focus()
	else:
		quit_btn.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if quit_confirm_panel.visible:
			_confirm_quit(false)
		else:
			_confirm_quit(true)

func _play_intro_animation() -> void:
	var tween = create_tween()
	tween.tween_property(background, "modulate", Color(1, 1, 1, 1), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_button_hover(btn: Button) -> void:
	audio_hover.play()
	var glow = btn.get_node_or_null("Glow")
	if glow:
		var tween = create_tween()
		tween.tween_property(glow, "modulate:a", 0.6, 0.2).set_trans(Tween.TRANS_SINE)

func _on_button_unhover(btn: Button) -> void:
	var glow = btn.get_node_or_null("Glow")
	if glow:
		var tween = create_tween()
		tween.tween_property(glow, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)

func _on_button_down(btn: Button) -> void:
	audio_click.play()
	var glow = btn.get_node_or_null("Glow")
	if glow:
		var tween = create_tween()
		# Pulse brighter on click
		tween.tween_property(glow, "modulate:a", 1.0, 0.05).set_trans(Tween.TRANS_SINE)
		tween.tween_property(glow, "modulate:a", 0.6, 0.1).set_trans(Tween.TRANS_SINE)

func _on_button_pressed(btn: Button) -> void:
	if btn == play_btn:
		SceneTransition.change_scene("res://scenes/ui/game_setup.tscn")
	elif btn == settings_btn:
		SceneTransition.change_scene("res://scenes/ui/settings_menu.tscn")
	elif btn == quit_btn:
		_confirm_quit(true)
	elif btn == quit_yes_btn:
		_request_quit()
	elif btn == quit_no_btn:
		_confirm_quit(false)

func _request_quit() -> void:
	# Stop playback before shutting down the mixer. A final mix cycle releases
	# the ambient WAV voice even if Quit is chosen just after returning here.
	quit_yes_btn.disabled = true
	for player in [$AudioAmbient, audio_click, audio_hover]:
		player.stop()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()
