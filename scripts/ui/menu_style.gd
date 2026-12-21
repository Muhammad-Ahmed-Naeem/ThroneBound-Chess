extends RefCounted

const FONT := preload("res://assets/fonts/Cinzel.ttf")
const BRASS := Color("bf995b")
const IVORY := Color("f6e7ca")

static func box(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	return style

static func focus(control: Control) -> void:
	var ring := box(Color.TRANSPARENT, Color("ffd577"), 2)
	ring.set_expand_margin_all(3)
	ring.draw_center = false
	control.add_theme_stylebox_override("focus", ring)

static func panel(target: PanelContainer) -> void:
	var style := box(Color("161318fa"), BRASS, 2)
	style.set_content_margin_all(36)
	style.shadow_color = Color("0000009e")
	style.shadow_size = 24
	target.add_theme_stylebox_override("panel", style)

static func button(target: Button, primary := false) -> void:
	target.add_theme_font_override("font", FONT)
	target.add_theme_color_override("font_color", IVORY)
	target.add_theme_color_override("font_hover_color", Color.WHITE)
	target.add_theme_color_override("font_focus_color", IVORY)
	target.add_theme_color_override("font_disabled_color", Color("918782"))
	target.add_theme_stylebox_override("normal", box(Color("742927") if primary else Color("292228"), BRASS))
	target.add_theme_stylebox_override("hover", box(Color("903935") if primary else Color("463435"), IVORY))
	target.add_theme_stylebox_override("pressed", box(Color("401616"), BRASS, 2))
	target.add_theme_stylebox_override("disabled", box(Color("211e22"), Color("605446")))
	focus(target)

static func modal(content: VBoxContainer) -> void:
	var frame := PanelContainer.new()
	content.get_parent().add_child(frame)
	content.reparent(frame)
	panel(frame)
	content.add_theme_constant_override("separation", 14)
	for label in content.find_children("*", "Label", true, false):
		label.add_theme_font_override("font", FONT)
	var buttons := content.find_children("*", "Button", true, false)
	for i in buttons.size():
		var action := buttons[i] as Button
		action.custom_minimum_size = Vector2(336,52)
		action.add_theme_font_size_override("font_size", 21)
		button(action, i == 0)

static func appear(control: Control) -> void:
	control.modulate.a = 0
	control.create_tween().tween_property(control, "modulate:a", 1.0, 0.18)
