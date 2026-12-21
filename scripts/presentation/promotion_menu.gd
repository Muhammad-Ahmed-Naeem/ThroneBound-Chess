class_name PromotionMenu
extends CanvasLayer

const MenuStyle := preload("res://scripts/ui/menu_style.gd")
signal piece_selected(piece_type: int)
signal canceled

func _ready() -> void:
	layer = 100
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("08060bbb")
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	MenuStyle.panel(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Promote your pawn"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", MenuStyle.FONT)
	title.add_theme_color_override("font_color", MenuStyle.IVORY)
	title.add_theme_font_size_override("font_size", 30)
	column.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	for type in [ChessTypes.PieceType.QUEEN, ChessTypes.PieceType.ROOK, ChessTypes.PieceType.BISHOP, ChessTypes.PieceType.KNIGHT]:
		var piece := ChessTypes.PieceType.keys()[type].to_lower() as String
		var choice := Button.new()
		choice.name = piece.capitalize()
		choice.text = choice.name
		choice.custom_minimum_size = Vector2(112,110)
		choice.icon = load("res://assets/ui/%s_icon.svg" % piece)
		choice.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		choice.add_theme_constant_override("v_separation", 10)
		MenuStyle.button(choice)
		Soundscape.bind(choice)
		choice.pressed.connect(_choose.bind(type))
		row.add_child(choice)
	var back := Button.new()
	back.text = "Cancel"
	back.custom_minimum_size.y = 44
	MenuStyle.button(back)
	Soundscape.bind(back)
	back.pressed.connect(_cancel)
	column.add_child(back)
	row.get_child(0).grab_focus()
	MenuStyle.appear(panel)

func _choose(type: int) -> void:
	if is_queued_for_deletion(): return
	queue_free()
	piece_selected.emit(type)

func _cancel() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	canceled.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
