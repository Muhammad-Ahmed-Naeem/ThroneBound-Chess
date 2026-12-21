extends Control

const GOLD := Color("d4ab69")
const IVORY := Color("faebd2")
const FONT := preload("res://assets/fonts/Cinzel.ttf")

func _draw() -> void:
	var mid := size.x * 0.5
	# A small open coronet cut from two mirrored lines.
	var crest := Vector2(mid, 34)
	for side in [-1,1]:
		var points := PackedVector2Array()
		for pt in [Vector2(0,-22),Vector2(11,1),Vector2(21,-10),Vector2(23,2),Vector2(37,-6),Vector2(29,12),Vector2(0,12)]:
			points.append(crest + pt * Vector2(side,1))
		draw_polyline(points,GOLD,1.7,true)
		draw_line(crest+Vector2(0,17),crest+Vector2(29*side,17),GOLD,2,true)
		_diamond(crest + Vector2(38*side,-9),2)
		_diamond(crest + Vector2(21*side,-14),2)
		draw_line(Vector2(mid+side*91,159), Vector2(mid+side*196,159),Color("916f43"),1,true)
		_diamond(Vector2(mid+side*86,159),2.6)
	_diamond(crest+Vector2(0,-26),3.0)
	_diamond(crest+Vector2(0,2),4.0)
	draw_string(FONT, Vector2(0,122), "Thronebound", HORIZONTAL_ALIGNMENT_CENTER, size.x, 63, IVORY)
	draw_string(FONT, Vector2(0,167), "C  H  E  S  S", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GOLD)

func _diamond(center: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2.UP*r*1.35,center + Vector2.RIGHT*r,
		center + Vector2.DOWN*r*1.35,center + Vector2.LEFT*r]), GOLD)
