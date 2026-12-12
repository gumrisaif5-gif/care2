extends CanvasLayer
## On-screen buttons for phones and tablets (multi-touch, slide between buttons).

class Pad extends Node2D:
	var radius := 80.0
	var kind := ""
	var text := ""
	var pressed := false
	func _draw() -> void:
		var bg := Color(1, 1, 1, 0.32 if pressed else 0.16)
		draw_circle(Vector2.ZERO, radius, bg)
		draw_arc(Vector2.ZERO, radius - 2, 0, TAU, 48, Color(1, 1, 1, 0.55), 3, true)
		var c := Color(1, 1, 1, 0.95)
		var r := radius * 0.38
		match kind:
			"left": draw_colored_polygon(PackedVector2Array([Vector2(-r, 0), Vector2(r * 0.7, -r), Vector2(r * 0.7, r)]), c)
			"right": draw_colored_polygon(PackedVector2Array([Vector2(r, 0), Vector2(-r * 0.7, -r), Vector2(-r * 0.7, r)]), c)
			"up": draw_colored_polygon(PackedVector2Array([Vector2(0, -r), Vector2(-r, r * 0.7), Vector2(r, r * 0.7)]), c)
			"down": draw_colored_polygon(PackedVector2Array([Vector2(0, r), Vector2(-r, -r * 0.7), Vector2(r, -r * 0.7)]), c)
		if text != "":
			var f := ThemeDB.fallback_font
			if Game.font: f = Game.font
			var fs := int(radius * 0.42)
			draw_string(f, Vector2(-radius, fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, fs, c)

var _buttons := {}   # name -> [TouchScreenButton, Pad]

func _ready() -> void:
	layer = 4
	_add("left", "left", "", 82.0, true)
	_add("right", "right", "", 82.0, true)
	_add("forward", "up", "", 92.0, false)
	_add("back", "down", "", 70.0, false)
	_add("nitro", "", "N2O", 62.0, false)
	_add("drift", "", "انجراف", 58.0, false)
	_add("respawn", "", "إعادة", 42.0, false)
	get_viewport().size_changed.connect(_layout)
	Game.settings_changed.connect(_layout)
	Game.input_mode_changed.connect(func(_m): _layout())
	_layout()

func _add(action: String, kind: String, text: String, radius: float, passby: bool) -> void:
	var b := TouchScreenButton.new()
	var shape := CircleShape2D.new()
	shape.radius = radius * 1.12
	b.shape = shape
	b.shape_centered = true
	b.action = action
	b.passby_press = passby
	b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	var pad := Pad.new()
	pad.radius = radius
	pad.kind = kind
	pad.text = text
	b.add_child(pad)
	b.pressed.connect(func(): pad.pressed = true; pad.queue_redraw())
	b.released.connect(func(): pad.pressed = false; pad.queue_redraw())
	add_child(b)
	_buttons[action] = [b, pad]

func _layout() -> void:
	visible = Game.show_touch()
	var s := get_viewport().get_visible_rect().size
	var k: float = Game.settings.touch_size
	for a in _buttons:
		_buttons[a][0].scale = Vector2(k, k)
		_buttons[a][0].modulate.a = Game.settings.touch_opacity
	var tilt: bool = Game.settings.steering == "tilt" and Game.is_mobile()
	_place("left", Vector2(120, s.y - 125), not tilt)
	_place("right", Vector2(315, s.y - 125), not tilt)
	_place("forward", Vector2(s.x - 125, s.y - 135), true)
	_place("back", Vector2(s.x - 320, s.y - 95), true)
	_place("nitro", Vector2(s.x - 135, s.y - 330), true)
	_place("drift", Vector2(s.x - 300, s.y - 255), true)
	_place("respawn", Vector2(s.x * 0.5 - 135, 52), true)

func _place(action: String, pos: Vector2, show: bool) -> void:
	var b: TouchScreenButton = _buttons[action][0]
	var k: float = Game.settings.touch_size
	var s := get_viewport().get_visible_rect().size
	# keep positions anchored to the corners when scaled
	if pos.x < s.x * 0.5 and action != "respawn": pos.x = 40 + (pos.x - 40) * k
	elif action != "respawn": pos.x = s.x - 40 - (s.x - 40 - pos.x) * k
	if action != "respawn": pos.y = s.y - 30 - (s.y - 30 - pos.y) * k
	b.position = pos
	b.visible = show
