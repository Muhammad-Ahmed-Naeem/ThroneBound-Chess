extends Button

const GOLD := Color("d4ab69")
var _illumination := 0.0:
	set(value):
		_illumination = value
		queue_redraw()
var _fade: Tween

func _ready() -> void:
	flat = true
	add_theme_font_override("font",preload("res://assets/fonts/Cinzel.ttf"))
	add_theme_font_size_override("font_size",26)
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_theme_color_override("font_color",Color("c8b9a1"))
	for state in ["font_focus_color","font_hover_color","font_pressed_color"]:
		add_theme_color_override(state,Color("ffebbb"))
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_light.bind(1.0))
	focus_exited.connect(_light.bind(0.0))
	button_down.connect(_light.bind(0.6))
	button_up.connect(_light.bind(1.0))

func _light(amount: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "_illumination", amount, 0.14)

func _draw() -> void:
	if _illumination <= 0.01:
		return
	var pivot := size * 0.5
	for side in [-1,1]:
		var p := pivot + Vector2(side * (112 - _illumination * 14), 0)
		var ink := Color(GOLD, _illumination)
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*4,p+Vector2.DOWN*5,p+Vector2.LEFT*4]),ink)
		for i in 32:
			var start := p + Vector2(side*(8+i*1.6),0)
			draw_line(start,start+Vector2(side*1.7,0),Color(GOLD,_illumination*(1-i/32.0)),1,false)
