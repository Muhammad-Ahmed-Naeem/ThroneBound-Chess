extends Control

const MenuStyle := preload("res://scripts/ui/menu_style.gd")

signal closed
var overlay := false
var _closing := false

func _ready() -> void:
	if overlay:
		$Center.anchor_right = 1.0
		MenuStyle.panel($Center/Panel)
	else:
		var backdrop := preload("res://scenes/ui/menu_backdrop.tscn").instantiate()
		add_child(backdrop)
		move_child(backdrop, 0)
	MenuStyle.headline(%Heading)
	for label in [%MasterLabel, %MusicLabel, %SFXLabel, %WindowLabel, %QualityLabel, %SyncLabel]:
		MenuStyle.caption(label)
	MenuStyle.option(%WinOption)
	for mode in ["Windowed", "Fullscreen", "Borderless"]:
		%WinOption.add_item(mode)
	%WinOption.select(Preferences.mode)
	%WinOption.item_selected.connect(Preferences.set_mode)
	MenuStyle.option(%QualityOption)
	for preset in ["Performance", "Balanced", "High"]:
		%QualityOption.add_item(preset)
	%QualityOption.select(Preferences.quality)
	%QualityOption.item_selected.connect(Preferences.set_quality)
	%QualityOption.tooltip_text = "Performance reduces rendering load. High restores cinematic lighting and anti-aliasing."
	MenuStyle.button(%VsyncCheck)
	%VsyncCheck.set_pressed_no_signal(Preferences.vsync)
	%VsyncCheck.text = "On" if Preferences.vsync else "Off"
	%VsyncCheck.toggled.connect(func(enabled: bool):
		Preferences.set_vsync(enabled)
		%VsyncCheck.text = "On" if enabled else "Off"
	)
	MenuStyle.button(%BackBtn)
	for button in [%WinOption, %QualityOption, %VsyncCheck, %BackBtn]:
		Soundscape.bind(button)
	%BackBtn.pressed.connect(_back)
	var sliders := [%MasterSlider, %MusicSlider, %SFXSlider]
	for i in sliders.size():
		_connect_volume(sliders[i], Preferences.BUSES[i])
	%MasterSlider.grab_focus()
	MenuStyle.appear($Center)

func _connect_volume(slider: HSlider, bus: String) -> void:
	var label := slider.get_parent().get_node("Value") as Label
	MenuStyle.caption(label, 17)
	slider.value = Preferences.get_volume(bus)
	label.text = "%d%%" % roundi(slider.value * 100)
	slider.value_changed.connect(func(value: float):
		Preferences.set_volume(bus, value)
		label.text = "%d%%" % roundi(value * 100)
	)
	slider.mouse_entered.connect(Soundscape.focus)
	slider.drag_ended.connect(func(changed: bool):
		if changed:
			Soundscape.confirm()
	)

func _back() -> void:
	if _closing:
		return
	_closing = true
	Preferences.save()
	if overlay:
		closed.emit()
		queue_free()
	else:
		SceneTransition.change_scene("res://scenes/ui/main_menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		Preferences.save()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
