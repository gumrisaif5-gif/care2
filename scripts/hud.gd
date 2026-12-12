extends CanvasLayer
## In-race interface: position, laps, times, minimap, speedometer, messages,
## pause menu and results.

var race

var _place: Label
var _place_of: Label
var _lap: Label
var _time: Label
var _best: Label
var _center: Label
var _msg: Label
var _wrong: Label
var _pause_btn: Button
var _overlay: Control
var _msg_time := 0.0
var _last_count := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left: position, lap, time
	var info := PanelContainer.new()
	info.position = Vector2(20, 20)
	root.add_child(info)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	info.add_child(hb)
	var pbox := HBoxContainer.new()
	pbox.add_theme_constant_override("separation", 2)
	hb.add_child(pbox)
	_place = _label(pbox, "1", 72, Color("ffc933"))
	_place_of = _label(pbox, "/4", 30, Color.WHITE)
	_place_of.size_flags_vertical = Control.SIZE_SHRINK_END
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	_lap = _label(vb, "اللفة 1/3", 28, Color.WHITE)
	_time = _label(vb, "00:00.00", 26, Color.WHITE)
	_best = _label(vb, "أفضل: --:--.--", 18, Color("8fe3a3"))

	# Top-right: minimap
	var mm := Control.new()
	mm.set_script(preload("res://scripts/minimap.gd"))
	mm.race = race
	mm.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mm.size = Vector2(230, 200)
	mm.position = Vector2(-250, 20)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.visible = Game.settings.show_minimap
	root.add_child(mm)
	mm.anchor_left = 1.0
	mm.anchor_right = 1.0
	mm.offset_left = -250
	mm.offset_right = -20
	mm.offset_top = 20
	mm.offset_bottom = 220

	# Bottom-centre: speedometer + nitro
	var sp := Control.new()
	sp.set_script(preload("res://scripts/speedometer.gd"))
	sp.vehicle = race.player
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sp)
	sp.anchor_left = 0.5
	sp.anchor_right = 0.5
	sp.anchor_top = 1.0
	sp.anchor_bottom = 1.0
	sp.offset_left = -95
	sp.offset_right = 95
	sp.offset_top = -200
	sp.offset_bottom = -10

	# Pause button (top centre, mostly for touch screens)
	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.custom_minimum_size = Vector2(70, 60)
	root.add_child(_pause_btn)
	_pause_btn.anchor_left = 0.5
	_pause_btn.anchor_right = 0.5
	_pause_btn.offset_left = -35
	_pause_btn.offset_right = 35
	_pause_btn.offset_top = 16
	_pause_btn.offset_bottom = 76
	_pause_btn.pressed.connect(toggle_pause)

	# Camera button next to pause (touch friendly)
	var cam_btn := Button.new()
	cam_btn.text = "CAM"
	cam_btn.focus_mode = Control.FOCUS_NONE
	root.add_child(cam_btn)
	cam_btn.anchor_left = 0.5
	cam_btn.anchor_right = 0.5
	cam_btn.offset_left = 45
	cam_btn.offset_right = 135
	cam_btn.offset_top = 16
	cam_btn.offset_bottom = 76
	cam_btn.pressed.connect(func(): race.cycle_camera())

	# Messages
	_center = _label(root, "", 140, Color.WHITE)
	_center_box(_center, 0.38)
	_center.add_theme_constant_override("outline_size", 18)
	_center.add_theme_color_override("font_outline_color", Color(0.07, 0.08, 0.13))
	_msg = _label(root, "", 40, Color("ffc933"))
	_center_box(_msg, 0.22)
	_msg.add_theme_constant_override("outline_size", 12)
	_msg.add_theme_color_override("font_outline_color", Color(0.07, 0.08, 0.13))
	_wrong = _label(root, "اتجاه خاطئ!", 48, Color("ff5a4e"))
	_center_box(_wrong, 0.3)
	_wrong.add_theme_constant_override("outline_size", 12)
	_wrong.add_theme_color_override("font_outline_color", Color.WHITE)
	_wrong.visible = false


	Game.quality_lowered.connect(_on_quality_lowered)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_overlay)

func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _center_box(l: Label, y: float) -> void:
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_top = -80
	l.offset_bottom = 80
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

var _hud_t := 0.0

func _process(delta: float) -> void:
	_hud_t += delta
	if _hud_t >= 0.066:   # text is rebuilt ~15 times a second (cheaper on phones)
		_hud_t = 0.0
		_update_texts()
	_update_state(delta)

func _update_texts() -> void:
	var p: Vehicle = race.player
	_place.text = str(p.place)
	_place_of.text = "/%d" % race.vehicles.size()
	_lap.text = "اللفة %d/%d" % [clampi(p.lap, 1, race.laps), race.laps]
	var lap_time: float = race.race_time - p.lap_start if p.lap > 0 and not p.finished else 0.0
	_time.text = Game.format_time(race.race_time)
	var best: float = Game.best_lap(race.gen.track_seed)
	_best.text = "اللفة: %s   الرقم: %s" % [Game.format_time(lap_time), Game.format_time(best)]

	# Countdown
	if race.state == "countdown":
		var n := int(ceil(race.countdown))
		if n != _last_count:
			_last_count = n
			_center.text = str(n) if n <= 3 else ""
			_pop(_center)
	elif _last_count != 0:
		_last_count = 0
		_center.text = "انطلق!"
		_pop(_center)
		get_tree().create_timer(0.9, true).timeout.connect(func(): if _center.text == "انطلق!": _center.text = "")

	_wrong.visible = p.wrong_way_time > 1.0 and not p.finished

func _update_state(delta: float) -> void:
	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time <= 0.0: _msg.text = ""
	if Input.is_action_just_pressed("pause"):
		toggle_pause()

func _on_quality_lowered(text: String) -> void:
	message(text, 2.5)

func _pop(l: Control) -> void:
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(1.6, 1.6)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func message(text: String, seconds := 2.0) -> void:
	_msg.text = text
	_msg_time = seconds
	_pop(_msg)

func lap_done(t: float, record: bool) -> void:
	var p: Vehicle = race.player
	if record:
		message("رقم قياسي جديد! %s" % Game.format_time(t), 2.5)
	elif p.lap == race.laps - 1:
		message("اللفة الأخيرة!", 2.0)
	else:
		message("زمن اللفة %s" % Game.format_time(t), 2.0)
	if p.lap == race.laps - 1 and record:
		pass

# ------------------------------------------------------------------ pause

func toggle_pause() -> void:
	if race.state == "finished":
		return
	if get_tree().paused:
		_clear_overlay()
		get_tree().paused = false
	else:
		get_tree().paused = true
		_show_pause()

func _clear_overlay() -> void:
	for c in _overlay.get_children():
		c.queue_free()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _dim() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

func _menu_panel(title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_overlay.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	panel.custom_minimum_size = Vector2(460, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.resized.connect(func(): panel.position = (_overlay.size - panel.size) * 0.5)
	return vb

func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _show_pause() -> void:
	_clear_overlay()
	_dim()
	var vb := _menu_panel("إيقاف مؤقت")
	var first := _button(vb, "متابعة", toggle_pause)
	_button(vb, "إعادة السباق", func(): Game.start_race(false))
	_button(vb, "حلبة جديدة", func(): Game.start_race(true))
	_button(vb, "الإعدادات", _show_settings)
	_button(vb, "القائمة الرئيسية", func(): Game.go_to_menu())
	first.call_deferred("grab_focus")

func _show_settings() -> void:
	_clear_overlay()
	_dim()
	var sp := PanelContainer.new()
	sp.set_script(preload("res://scripts/settings_panel.gd"))
	_overlay.add_child(sp)
	sp.closed.connect(_show_pause)
	sp.resized.connect(func(): sp.position = (_overlay.size - sp.size) * 0.5)

# ------------------------------------------------------------------ results

func show_results() -> void:
	await get_tree().create_timer(1.2).timeout
	_clear_overlay()
	_dim()
	var p: Vehicle = race.player
	var title := "المركز %d" % p.place
	if p.place == 1: title = "فزت بالمركز الأول!"
	var vb := _menu_panel(title)
	vb.get_parent().custom_minimum_size = Vector2(620, 0)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 28)
	vb.add_child(grid)
	var order: Array = race.vehicles.duplicate()
	order.sort_custom(func(a, b): return a.place < b.place)
	for v in order:
		var col: Color = Color("ffc933") if v == p else Color.WHITE
		_label(grid, str(v.place), 26, col)
		_label(grid, ("أنت" if v == p else v.car_name), 26, col)
		_label(grid, Game.format_time(v.finish_time) if v.finished else "...", 26, col)
	_label(vb, "أفضل لفة لك: %s" % Game.format_time(p.best_lap), 22, Color("8fe3a3"))
	_label(vb, "رقم الحلبة: %d" % race.gen.track_seed, 18, Color(1, 1, 1, 0.6))

	var first := _button(vb, "إعادة نفس الحلبة", func(): Game.start_race(false))
	_button(vb, "حلبة جديدة", func(): Game.start_race(true))
	_button(vb, "القائمة الرئيسية", func(): Game.go_to_menu())
	first.call_deferred("grab_focus")
	_pause_btn.visible = false
