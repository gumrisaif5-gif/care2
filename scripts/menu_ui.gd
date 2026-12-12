extends CanvasLayer
## Main menu shown over an AI race: home, race setup, garage, settings, about.

var _root: Control
var _seed_edit: LineEdit
var _preview_model: Node3D
var _preview_pivot: Node3D

func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	if not Game.splash_done:
		Game.splash_done = true
		var sp := preload("res://scripts/splash.gd").new()
		add_child(sp)
	_home()

func _clear() -> void:
	for c in _root.get_children():
		c.queue_free()

func _side_panel(width := 540) -> VBoxContainer:
	_clear()
	var panel := PanelContainer.new()
	_root.add_child(panel)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_right = -36
	panel.offset_left = -36
	panel.custom_minimum_size = Vector2(width, 0)
	var vb := VBoxContainer.new()
	vb.layout_direction = Control.LAYOUT_DIRECTION_RTL
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	return vb

func _title(vb: Node, text: String, size := 44) -> void:
	var t := Label.new()
	t.text = text
	t.add_theme_font_size_override("font_size", size)
	t.add_theme_color_override("font_color", Game.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

func _button(vb: Node, text: String, cb: Callable, h := 64, fs := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fs)
	b.pressed.connect(cb)
	vb.add_child(b)
	return b

func _row(parent: Node, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	parent.add_child(row)
	return row

func _option(parent: Node, label: String, items: Array, selected: int, cb: Callable) -> void:
	var row := _row(parent, label)
	var ob := OptionButton.new()
	for it in items: ob.add_item(it)
	ob.select(clampi(selected, 0, items.size() - 1))
	ob.custom_minimum_size = Vector2(300, 52)
	ob.item_selected.connect(cb)
	row.add_child(ob)

# ------------------------------------------------------------------ home

func _home() -> void:
	var vb := _side_panel(480)
	_title(vb, Game.TITLE, 54)
	var sub := Label.new()
	sub.text = "حلبة جديدة في كل سباق"
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var play := _button(vb, "سباق سريع", _race_setup, 80, 34)
	_button(vb, "المرآب", _garage)
	_button(vb, "الإعدادات", _settings)
	_button(vb, "عن اللعبة", _about)
	if not Game.is_mobile() and not OS.has_feature("web"):
		_button(vb, "خروج", func(): get_tree().quit(), 56)
	var st := Label.new()
	st.text = "سباقات %d  ·  فوز %d  ·  منصة %d" % [Game.stats.races, Game.stats.wins, Game.stats.podiums]
	st.add_theme_font_size_override("font_size", 18)
	st.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var by := Label.new()
	by.text = "%s  ·  v%s" % [Game.STUDIO, Game.VERSION]
	by.add_theme_font_size_override("font_size", 16)
	by.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(by)
	play.call_deferred("grab_focus")

# ------------------------------------------------------------------ race setup

func _race_setup() -> void:
	var cfg := Game.race_config
	var vb := _side_panel(560)
	_title(vb, "إعداد السباق")
	var start := _button(vb, "انطلق!", _start, 76, 34)
	var car_row := _row(vb, "السيارة")
	var car_name := Label.new()
	car_name.text = Game.CARS[cfg.car].name
	car_name.add_theme_color_override("font_color", Game.ACCENT)
	car_row.add_child(car_name)
	var change := Button.new()
	change.text = "تغيير"
	change.custom_minimum_size = Vector2(120, 52)
	change.pressed.connect(_garage)
	car_row.add_child(change)
	_option(vb, "المنافسون", ["1", "2", "3", "4", "5"], cfg.opponents - 1, func(i): cfg.opponents = i + 1)
	_option(vb, "اللفات", ["1", "2", "3", "4", "5", "8"], [1, 2, 3, 4, 5, 8].find(cfg.laps), func(i): cfg.laps = [1, 2, 3, 4, 5, 8][i])
	_option(vb, "الصعوبة", ["سهل", "عادي", "صعب"], cfg.difficulty, func(i): cfg.difficulty = i)
	var sky_txt := ["عشوائية"]
	for k in Game.SKY_ORDER.slice(1): sky_txt.append(Game.SKIES[k].name)
	_option(vb, "السماء", sky_txt, Game.SKY_ORDER.find(Game.settings.sky), func(i):
		Game.settings.sky = Game.SKY_ORDER[i]
		Game.save())
	var row := _row(vb, "الحلبة")
	var track := OptionButton.new()
	track.add_item("عشوائية")
	track.add_item("برقم محدد")
	track.select(0 if cfg.random_track else 1)
	track.custom_minimum_size = Vector2(170, 52)
	row.add_child(track)
	_seed_edit = LineEdit.new()
	_seed_edit.text = str(cfg.seed)
	_seed_edit.custom_minimum_size = Vector2(120, 52)
	_seed_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_seed_edit.editable = not cfg.random_track
	_seed_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_seed_edit)
	track.item_selected.connect(func(i):
		cfg.random_track = i == 0
		_seed_edit.editable = i == 1)
	_button(vb, "رجوع", _home, 56)
	start.call_deferred("grab_focus")

func _start() -> void:
	var cfg := Game.race_config
	if not cfg.random_track and _seed_edit:
		var s := _seed_edit.text.strip_edges()
		cfg.seed = int(s) if s.is_valid_int() and int(s) > 0 else 1
	Game.start_race(cfg.random_track)

# ------------------------------------------------------------------ garage

func _garage() -> void:
	var cfg := Game.race_config
	var st := {"idx": int(cfg.car)}   # a Dictionary, because lambdas copy plain variables

	var vb := _side_panel(520)
	# 3D preview in the left half
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	svc.anchor_right = 0.55
	svc.offset_top = 30
	svc.offset_bottom = -30
	svc.offset_left = 30
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(svc)
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X if Game.settings.aa >= 2 else Viewport.MSAA_DISABLED
	svc.add_child(sv)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.3, 4.2)
	cam.rotation_degrees = Vector3(-10, 0, 0)
	cam.fov = 38
	sv.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.2
	sv.add_child(light)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.9)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	_preview_pivot = Node3D.new()
	sv.add_child(_preview_pivot)

	_title(vb, "المرآب")
	var name_l := Label.new()
	name_l.add_theme_font_size_override("font_size", 34)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name_l)
	var bars := {}
	for k in [["speed", "السرعة"], ["accel", "التسارع"], ["handling", "التحكم"]]:
		var r := _row(vb, k[1])
		var pb := ProgressBar.new()
		pb.min_value = 0.8
		pb.max_value = 1.3
		pb.custom_minimum_size = Vector2(260, 14)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.show_percentage = false
		var fb := StyleBoxFlat.new()
		fb.bg_color = Game.ACCENT2
		fb.set_corner_radius_all(7)
		var bb := StyleBoxFlat.new()
		bb.bg_color = Color(1, 1, 1, 0.12)
		bb.set_corner_radius_all(7)
		pb.add_theme_stylebox_override("fill", fb)
		pb.add_theme_stylebox_override("background", bb)
		r.add_child(pb)
		bars[k[0]] = pb
	var counter := Label.new()
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vb.add_child(counter)

	var show := func():
		var c: Dictionary = Game.CARS[st.idx]
		name_l.text = c.name
		counter.text = "%d / %d" % [st.idx + 1, Game.CARS.size()]
		for k in bars: bars[k].value = c[k]
		if _preview_model: _preview_model.queue_free()
		if c.has("scene"):
			var v: Node = load(c.scene).instantiate()
			_preview_model = v.get_node("Container").duplicate()
			v.free()
		else:
			_preview_model = load(c.model).instantiate()
			_preview_model.scale = Vector3.ONE * c.scale * 1.25
		_preview_pivot.add_child(_preview_model)
		_preview_model.position = Vector3(0, -0.3, 0)
	var nav := HBoxContainer.new()
	vb.add_child(nav)
	var prev := _button(nav, "‹  السابقة", func():
		st.idx = posmod(st.idx - 1, Game.CARS.size())
		show.call(), 60)
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nxt := _button(nav, "التالية  ›", func():
		st.idx = posmod(st.idx + 1, Game.CARS.size())
		show.call(), 60)
	nxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pick := _button(vb, "اختيار هذه السيارة", func():
		cfg.car = st.idx
		Game.save()
		_race_setup(), 68, 28)
	_button(vb, "رجوع", _home, 56)
	show.call()
	pick.call_deferred("grab_focus")

func _process(delta: float) -> void:
	if _preview_pivot and is_instance_valid(_preview_pivot):
		_preview_pivot.rotate_y(delta * 0.8)

# ------------------------------------------------------------------ settings / about

func _settings() -> void:
	_clear()
	var sp := PanelContainer.new()
	sp.set_script(preload("res://scripts/settings_panel.gd"))
	_root.add_child(sp)
	sp.closed.connect(_home)
	sp.resized.connect(func(): sp.position = (_root.size - sp.size) * 0.5)

func _about() -> void:
	var vb := _side_panel(620)
	_title(vb, Game.TITLE, 46)
	var by := Label.new()
	by.text = "من تطوير %s" % Game.STUDIO
	by.add_theme_font_size_override("font_size", 34)
	by.add_theme_color_override("font_color", Color.WHITE)
	by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(by)
	var t := Label.new()
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(540, 0)
	t.add_theme_font_size_override("font_size", 20)
	t.text = "الإصدار %s\n\nالنماذج ثلاثية الأبعاد والسماء والأصوات: Kenney (kenney.nl) برخصة CC0.\nالخط: Cairo (رخصة SIL OFL).\nالمحرّك: Godot Engine (رخصة MIT).\n\nشكرًا للعب!" % Game.VERSION
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var b := _button(vb, "رجوع", _home, 60)
	b.call_deferred("grab_focus")
