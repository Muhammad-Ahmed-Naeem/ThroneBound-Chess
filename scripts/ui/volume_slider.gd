extends HSlider

# Keep Godot's native range, focus and drag behavior under the brass inlay.
func _ready() -> void:
	var blank := ImageTexture.create_from_image(Image.create_empty(16, 20, false, Image.FORMAT_RGBA8))
	for key in ["grabber", "grabber_highlight"]:
		add_theme_icon_override(key, blank)
	for key in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var active := has_focus() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	var left := Vector2(8, size.y * 0.5)
	var right := Vector2(size.x - 8, left.y)
	var center := left.lerp(right, ratio)
	var gold := Color("ffe2a3") if active else Color("cfa25b")
	draw_line(left, right, Color("615040"), 3)
	draw_line(left, center, gold, 3)
	var points := PackedVector2Array([center+Vector2.UP*10, center+Vector2.RIGHT*8,
		center+Vector2.DOWN*10, center+Vector2.LEFT*8, center+Vector2.UP*10])
	draw_colored_polygon(points.slice(0,4), Color("221715"))
	draw_polyline(points, gold, 2, true)
	if active:
		draw_circle(center, 3, gold, true, -1, true)
