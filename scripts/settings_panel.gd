extends PanelContainer
## Full settings screen (tabs: graphics, controls, audio, game). Used by the main menu and pause menu.

signal closed

var _rows := {}      # key -> [control, values]

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vp := get_viewport_rect().size
	custom_minimum_size = Vector2(minf(900, vp.x - 60), minf(640, vp.y - 50))

	var outer := VBoxContainer.new()
	add_child(outer)
	var title := Label.new()
	title.text = "الإعدادات"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Game.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(tabs)

	var g := _tab(tabs, "الرسوم")
	_option(g, "preset", "جودة الرسوم", ["low", "medium", "high", "ultra", "custom"], ["منخفضة", "متوسطة", "عالية", "فائقة", "مخصصة"])
	_option(g, "shadows", "الظلال", [0, 1, 2, 3], ["بدون", "منخفضة", "متوسطة", "عالية"])
	_option(g, "aa", "تنعيم الحواف", [0, 1, 2, 3], ["بدون", "FXAA", "MSAA 2x", "MSAA 4x"])
	_option(g, "scale", "دقة العرض", [0.5, 0.6, 0.7, 0.8, 0.9, 1.0], ["50%", "60%", "70%", "80%", "90%", "100%"])
	_check(g, "glow", "التوهج")
	_check(g, "fog", "الضباب")
	_option(g, "scenery", "كثافة الأشجار", [0, 1, 2], ["قليلة", "متوسطة", "كثيفة"])
	_option(g, "particles", "دخان الإطارات", [0, 1, 2], ["بدون", "سيارتي فقط", "كل السيارات"])
	_check(g, "auto_quality", "خفض الرسوم تلقائيًا عند بطء اللعبة")
	_option(g, "max_fps", "حد الإطارات", [30, 60, 90, 120, 0], ["30", "60", "90", "120", "بلا حد"])
	_check(g, "show_fps", "عدّاد الإطارات (FPS)")
	_check(g, "vsync", "المزامنة العمودية (V-Sync)")
	var sky_vals := Game.SKY_ORDER
	var sky_txt := ["عشوائية"]
	for k in Game.SKY_ORDER.slice(1): sky_txt.append(Game.SKIES[k].name)
	_option(g, "sky", "السماء", sky_vals, sky_txt)

	var c := _tab(tabs, "التحكم")
	_option(c, "touch_buttons", "أزرار اللمس", ["auto", "always", "never"], ["تلقائي (تختفي مع اليد أو الكيبورد)", "دائمًا", "مخفية"])
	_slider(c, "touch_size", "حجم الأزرار", 0.7, 1.4)
	_slider(c, "touch_opacity", "شفافية الأزرار", 0.3, 1.0)
	_option(c, "steering", "التوجيه", ["buttons", "tilt"], ["أزرار", "إمالة الهاتف"])
	_slider(c, "tilt_sensitivity", "حساسية الإمالة", 0.5, 2.0)
	_check(c, "vibration", "الاهتزاز")
	_info(c, "لوحة المفاتيح: W A S D أو الأسهم، Shift نيترو، Space انجراف، R إعادة للمسار، C الكاميرا، Esc إيقاف.")
	_info(c, "يد التحكم: العصا للتوجيه، الزنادان للبنزين والفرامل، A نيترو، X انجراف، Y إعادة، Start إيقاف.")
	_info(c, "عند وصل لوحة مفاتيح أو يد تحكم بالهاتف تختفي أزرار اللمس تلقائيًا، وتعود بلمس الشاشة.")

	var a := _tab(tabs, "الصوت")
	_slider(a, "volume", "الصوت العام", 0.0, 1.0)
	_slider(a, "engine_volume", "صوت المحركات", 0.0, 1.0)
	_slider(a, "effects_volume", "المؤثرات (انزلاق وتصادم)", 0.0, 1.0)

	var p := _tab(tabs, "اللعب")
	_option(p, "camera", "الكاميرا", ["iso", "chase", "first"], ["علوية", "منظور ثالث (خلف السيارة)", "منظور أول (من داخل السيارة)"])
	_option(p, "units", "وحدة السرعة", ["kmh", "mph"], ["كم/س", "ميل/س"])
	_check(p, "show_minimap", "إظهار الخريطة")
	var reset := Button.new()
	reset.text = "استعادة الإعدادات الافتراضية"
	reset.custom_minimum_size = Vector2(0, 56)
	reset.pressed.connect(func():
		Game.reset_settings()
		_refresh())
	p.add_child(reset)

	var close := Button.new()
	close.text = "رجوع"
	close.custom_minimum_size = Vector2(0, 64)
	close.pressed.connect(func(): closed.emit())
	outer.add_child(close)
	_refresh()
	close.call_deferred("grab_focus")

func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tabs.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list

func _info(list: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	l.custom_minimum_size = Vector2(300, 0)
	list.add_child(l)

func _row(list: VBoxContainer, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	list.add_child(row)
	return row

func _option(list, key: String, label: String, values: Array, texts: Array) -> void:
	var row := _row(list, label)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(300, 52)
	for t in texts: ob.add_item(t)
	ob.item_selected.connect(func(idx: int): _changed(key, values[idx]))
	row.add_child(ob)
	_rows[key] = [ob, values]

func _check(list, key: String, label: String) -> void:
	var row := _row(list, label)
	var cb := CheckButton.new()
	cb.custom_minimum_size = Vector2(90, 52)
	cb.toggled.connect(func(on: bool): _changed(key, on))
	row.add_child(cb)
	_rows[key] = [cb, null]

func _slider(list, key: String, label: String, lo: float, hi: float) -> void:
	var row := _row(list, label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.custom_minimum_size = Vector2(300, 52)
	s.value_changed.connect(func(v: float): _changed(key, v))
	row.add_child(s)
	_rows[key] = [s, null]

func _changed(key: String, value) -> void:
	if key == "preset":
		if value == "custom":
			Game.settings.preset = "custom"
		else:
			Game.apply_preset(value)
	else:
		Game.settings[key] = value
		if key in Game.GRAPHICS_KEYS:
			Game.settings.preset = "custom"
	Game.apply_settings()
	Game.save()
	_refresh()

func _refresh() -> void:
	for key in _rows:
		var ctrl = _rows[key][0]
		var values = _rows[key][1]
		var val = Game.settings.get(key)
		ctrl.set_block_signals(true)
		if ctrl is OptionButton:
			var idx := 0
			for i in values.size():
				if typeof(values[i]) in [TYPE_FLOAT, TYPE_INT] and typeof(val) in [TYPE_FLOAT, TYPE_INT]:
					if absf(float(values[i]) - float(val)) < 0.01: idx = i
				elif values[i] == val:
					idx = i
			ctrl.select(idx)
		elif ctrl is CheckButton:
			ctrl.button_pressed = bool(val)
		elif ctrl is HSlider:
			ctrl.value = float(val)
		ctrl.set_block_signals(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
