extends CanvasLayer
## Opening screen: "SAG9 presents".

signal finished

func _ready() -> void:
	layer = 50
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	var logo := Label.new()
	logo.text = Game.STUDIO
	logo.add_theme_font_size_override("font_size", 150)
	logo.add_theme_color_override("font_color", Game.ACCENT)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(logo)
	var sub := Label.new()
	sub.text = "تقدّم"
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.6)
	tw.tween_interval(1.1)
	tw.tween_property(box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		finished.emit()
		queue_free())

func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		finished.emit()
		queue_free()
