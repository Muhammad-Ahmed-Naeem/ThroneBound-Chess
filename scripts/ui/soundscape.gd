extends Node

# One playback cursor spans the whole session, including paused overlays.
var _score := AudioStreamPlayer.new()
var _focus := AudioStreamPlayer.new()
var _confirm := AudioStreamPlayer.new()
var _fade: Tween
var _last_focus := 0
var _closing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_voice(_score, preload("res://assets/audio/royal_chamber.ogg"), "Music", -60)
	_voice(_focus, preload("res://assets/audio/ui/focus.wav"), "SFX", -21)
	_voice(_confirm, preload("res://assets/audio/ui/confirm.wav"), "SFX", -12)
	if DisplayServer.get_name() != "headless":
		get_tree().auto_accept_quit = false
		_score.play()
		# Initial startup does not emit scene_changed. Wait for current_scene.
		_mix.call_deferred()
	get_tree().scene_changed.connect(_mix)

func _voice(player: AudioStreamPlayer, stream: AudioStream, bus: String, db: float) -> void:
	player.stream = stream
	player.bus = bus
	player.volume_db = db
	add_child(player)

func _mix() -> void:
	if _closing or not _score.playing:
		return
	var match_active := get_tree().current_scene is BoardView
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_score, "volume_db", -15.0 if match_active else -8.0, 1.1)

func bind(button: BaseButton) -> void:
	button.mouse_entered.connect(focus)
	button.focus_entered.connect(focus)
	button.pressed.connect(confirm)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func focus() -> void:
	var now := Time.get_ticks_msec()
	if _closing or now - _last_focus < 120 or SceneTransition.transitioning:
		return
	_last_focus = now
	_focus.pitch_scale = randf_range(0.97, 1.03)
	_focus.play()

func confirm() -> void:
	if _closing:
		return
	_confirm.pitch_scale = randf_range(0.97, 1.03)
	_confirm.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		request_quit()

func request_quit() -> void:
	if _closing:
		return
	_closing = true
	if _fade:
		_fade.kill()
	if _score.playing:
		_fade = create_tween().set_ignore_time_scale(true)
		_fade.tween_property(_score, "volume_db", -60, 0.26)
		await _fade.finished
	# The mixer releases the Vorbis playback asynchronously. Start the
	# drain interval after stopping, even if a long frame delayed the fade.
	for voice in [_score, _focus, _confirm]:
		voice.stop()
		voice.stream = null
	await get_tree().process_frame
	await get_tree().create_timer(0.20, true, false, true).timeout
	get_tree().quit()
