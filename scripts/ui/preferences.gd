extends Node

enum Mode { WINDOWED, FULLSCREEN, BORDERLESS }
const BUSES := ["Master", "Music", "SFX"]

var config := ConfigFile.new()
var mode := Mode.WINDOWED
var vsync := true
var _path := "user://settings.cfg"

func _ready() -> void:
	if OS.is_debug_build() and "--test-settings" in OS.get_cmdline_user_args():
		_path = "res://.godot/test-settings.cfg"
	config.load(_path)
	for bus in BUSES:
		set_volume(bus, get_volume(bus))
	vsync = config.get_value("display", "vsync", true)
	# Honor the project's initial window mode until the player saves a choice.
	var initial := Mode.WINDOWED
	if DisplayServer.get_name() != "headless":
		match DisplayServer.window_get_mode():
			DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				initial = Mode.FULLSCREEN
			DisplayServer.WINDOW_MODE_FULLSCREEN:
				initial = Mode.BORDERLESS
	set_mode(clampi(int(config.get_value("display", "mode", initial)), 0, 2))
	set_vsync(vsync)

func get_volume(bus: String) -> float:
	return clampf(float(config.get_value("audio", bus, 0.8)), 0, 1)

func set_volume(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	value = clampf(value, 0, 1)
	AudioServer.set_bus_mute(index, is_zero_approx(value))
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
	config.set_value("audio", bus, value)

func set_vsync(enabled: bool) -> void:
	vsync = enabled
	config.set_value("display", "vsync", enabled)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)

func set_mode(index: int) -> void:
	mode = index as Mode
	config.set_value("display", "mode", mode)
	if DisplayServer.get_name() == "headless":
		return
	# Use Godot's native borderless fullscreen. A manually sized borderless
	# window can be promoted to exclusive fullscreen by the Windows driver.
	var modes := [
		DisplayServer.WINDOW_MODE_WINDOWED,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_FULLSCREEN,
	]
	if DisplayServer.window_get_mode() == modes[mode]:
		return
	DisplayServer.window_set_mode(modes[mode])
	set_vsync(vsync)

func save() -> void:
	var error := config.save(_path)
	if error != OK:
		push_error("Could not save settings (%s)" % error_string(error))
