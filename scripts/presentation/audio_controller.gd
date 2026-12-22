class_name AudioController
extends Node3D

var _contacts: Array[AudioStream] = []
var _last_contact := 0
var _sfx_movement: AudioStream
var _sfx_spell_cast: AudioStream
var _sfx_arrow_launch: AudioStream
var _sfx_sword_swing: AudioStream
var _sfx_horse_charge: AudioStream

func _ready() -> void:
	for i in 3:
		var take := _safe_load("res://assets/audio/piece_contact_%d.wav" % i)
		if take:
			_contacts.append(take)
	_sfx_movement = _safe_load("res://assets/audio/piece_settle.wav")
	_sfx_spell_cast = _safe_load("res://assets/audio/spell_cast.ogg")
	_sfx_arrow_launch = _safe_load("res://assets/audio/arrow_launch.ogg")
	_sfx_sword_swing = _safe_load("res://assets/audio/sword_swing.ogg")
	_sfx_horse_charge = _safe_load("res://assets/audio/horse_charge.ogg")

# The board shader reverses screen X. Mirror positional cues in the same
# camera plane so a landing on the viewer's left also sounds to the left.
func align_listener(camera: Camera3D) -> void:
	var view := camera.global_transform
	var mirror := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	global_transform = view * mirror * view.affine_inverse()

func stop_all() -> void:
	for player: AudioStreamPlayer3D in get_children():
		player.stop()
		player.queue_free()

func _safe_load(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	push_warning("Audio file not found or not imported yet: ", path)
	return null

func play_movement(pos: Vector3) -> void:
	_play_3d(_sfx_movement, pos, "Movement", 1.5)

func play_capture_impact(pos: Vector3) -> void:
	# Avoid repeating the same take on consecutive captures.
	if _contacts.is_empty():
		play_movement(pos)
		return
	if _contacts.size() > 1:
		_last_contact = (_last_contact + randi_range(1, _contacts.size() - 1)) % _contacts.size()
	_play_3d(_contacts[_last_contact], pos, "PieceContact", 3.0)

func _play_3d(stream: AudioStream, pos: Vector3, event_name: String, volume_db: float = 0.0) -> void:
	if stream == null:
		print("[AudioController] Missing stream for event: ", event_name, " at ", pos)
		return
		
	var player = AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.position = pos
	player.autoplay = true
	
	player.pitch_scale = randf_range(0.94, 1.06)
	
	player.max_distance = 50.0
	player.unit_size = 12.0
	player.bus = "SFX"
	
	add_child(player)
	
	player.finished.connect(func():
		player.queue_free()
	)

# Approach cues stay below the physical contact transient.
func play_spell_cast(pos: Vector3) -> void:
	_play_3d(_sfx_spell_cast, pos, "SpellCast", -2.0)

func play_arrow_launch(pos: Vector3) -> void:
	_play_3d(_sfx_arrow_launch, pos, "ArrowLaunch", 9.0)

func play_sword_swing(pos: Vector3) -> void:
	_play_3d(_sfx_sword_swing, pos, "SwordSwing", -12.0)

func play_horse_charge(pos: Vector3) -> void:
	_play_3d(_sfx_horse_charge, pos, "HorseCharge", -5.0)
