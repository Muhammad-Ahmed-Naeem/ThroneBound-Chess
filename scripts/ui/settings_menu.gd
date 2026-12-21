extends Control

const MenuStyle := preload("res://scripts/ui/menu_style.gd")

signal closed
var overlay := false
var _closing := false

func _ready() -> void:
	$Background.visible = not overlay
	%WinOption.select(Preferences.mode)
	%WinOption.item_selected.connect(Preferences.set_mode)
	%VsyncCheck.set_pressed_no_signal(Preferences.vsync)
	%VsyncCheck.toggled.connect(Preferences.set_vsync)
	%BackBtn.pressed.connect(_back)
	var sliders := [%MasterSlider, %MusicSlider, %SFXSlider]
	var diamond := preload("res://assets/textures/ui/diamond_grabber.png")
	for i in sliders.size():
		var slider: HSlider = sliders[i]
		var bus: String = Preferences.BUSES[i]
		slider.add_theme_icon_override("grabber", diamond)
		slider.add_theme_icon_override("grabber_highlight", diamond)
		slider.value = Preferences.get_volume(bus)
		_update_label(slider, bus, slider.value)
		slider.value_changed.connect(func(value: float):
			Preferences.set_volume(bus, value)
			_update_label(slider, bus, value)
		)
		slider.drag_ended.connect(func(_changed): $AudioClick.play())
	for control in sliders + [%BackBtn, %WinOption, %VsyncCheck]:
		control.mouse_entered.connect($AudioHover.play)
		if control is BaseButton:
			control.pressed.connect($AudioClick.play)
		MenuStyle.focus(control)
	%MasterSlider.grab_focus()
	MenuStyle.appear($PanelContainer)

func _update_label(slider: HSlider, bus: String, value: float) -> void:
	var label := slider.get_parent().get_node("Label") as Label
	label.text = "%s     %d%%" % ["Sound effects" if bus == "SFX" else bus, roundi(value * 100)]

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
