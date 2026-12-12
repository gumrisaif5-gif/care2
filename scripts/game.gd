extends Node
## Global state: settings, race options, saving, theme, audio buses and input
## devices (autoload "Game").

signal settings_changed
signal input_mode_changed(mode: String)

const SAVE_PATH := "user://settings.cfg"
const RACE_SCENE := "res://scenes/race.tscn"
const STUDIO := "SAG9"
const TITLE := "سباق الحلبات"
const VERSION := "1.2"

## speed = top speed, accel = how fast it gets there, handling = steering.
const CARS := [
	{"name": "سيارة السباق", "model": "res://models/cars/race.glb", "scale": 0.56, "color": Color("dc643c"), "speed": 1.08, "accel": 1.0, "handling": 0.95},
	{"name": "سباق المستقبل", "model": "res://models/cars/race-future.glb", "scale": 0.55, "color": Color("648cdc"), "speed": 1.10, "accel": 0.95, "handling": 0.92},
	{"name": "الرياضية", "model": "res://models/cars/sedan-sports.glb", "scale": 0.56, "color": Color("e0563a"), "speed": 1.04, "accel": 1.05, "handling": 1.0},
	{"name": "الهاتشباك", "model": "res://models/cars/hatchback-sports.glb", "scale": 0.56, "color": Color("3cb48c"), "speed": 1.0, "accel": 1.12, "handling": 1.06},
	{"name": "كارت أوبي", "model": "res://models/cars/kart-oobi.glb", "scale": 0.95, "color": Color("8c64dc"), "speed": 0.95, "accel": 1.25, "handling": 1.15},
	{"name": "كارت أودي", "model": "res://models/cars/kart-oodi.glb", "scale": 0.95, "color": Color("d06aa0"), "speed": 0.95, "accel": 1.25, "handling": 1.15},
	{"name": "كارت أولي", "model": "res://models/cars/kart-ooli.glb", "scale": 0.95, "color": Color("c89a3c"), "speed": 0.95, "accel": 1.25, "handling": 1.15},
	{"name": "كارت أوبي ٢", "model": "res://models/cars/kart-oopi.glb", "scale": 0.95, "color": Color("3c9c9c"), "speed": 0.95, "accel": 1.25, "handling": 1.15},
	{"name": "كارت أوزي", "model": "res://models/cars/kart-oozi.glb", "scale": 0.95, "color": Color("e08c3c"), "speed": 0.95, "accel": 1.25, "handling": 1.15},
	{"name": "الشرطة", "model": "res://models/cars/police.glb", "scale": 0.5, "color": Color("5a6ad0"), "speed": 1.03, "accel": 1.0, "handling": 0.97},
	{"name": "التاكسي", "model": "res://models/cars/taxi.glb", "scale": 0.5, "color": Color("ffb43c"), "speed": 0.98, "accel": 1.0, "handling": 1.0},
	{"name": "الفاخرة", "model": "res://models/cars/suv-luxury.glb", "scale": 0.5, "color": Color("ffdc64"), "speed": 1.0, "accel": 0.95, "handling": 0.95},
	{"name": "السيدان", "model": "res://models/cars/sedan.glb", "scale": 0.52, "color": Color("dc643c"), "speed": 0.97, "accel": 1.0, "handling": 1.0},
	{"name": "الفان", "model": "res://models/cars/van.glb", "scale": 0.5, "color": Color("648cdc"), "speed": 0.92, "accel": 0.9, "handling": 0.9},
	{"name": "التوصيل", "model": "res://models/cars/delivery.glb", "scale": 0.5, "color": Color("64b48c"), "speed": 0.92, "accel": 0.9, "handling": 0.9},
	{"name": "الإطفاء", "model": "res://models/cars/firetruck.glb", "scale": 0.46, "color": Color("ff643c"), "speed": 0.94, "accel": 0.88, "handling": 0.88},
	{"name": "الإسعاف", "model": "res://models/cars/ambulance.glb", "scale": 0.48, "color": Color("f0f0f0"), "speed": 0.96, "accel": 0.92, "handling": 0.92},
	{"name": "الشاحنة الصفراء", "model": "res://models/vehicle-truck-yellow.glb", "scale": 1.0, "color": Color("ffc933"), "speed": 1.0, "accel": 1.0, "handling": 1.05},
	{"name": "الشاحنة الحمراء", "model": "res://models/vehicle-truck-red.glb", "scale": 1.0, "color": Color("ff5a4e"), "speed": 1.0, "accel": 1.0, "handling": 1.05},
	{"name": "الشاحنة الخضراء", "model": "res://models/vehicle-truck-green.glb", "scale": 1.0, "color": Color("4fd27a"), "speed": 1.0, "accel": 1.0, "handling": 1.05},
	{"name": "الشاحنة البنفسجية", "model": "res://models/vehicle-truck-purple.glb", "scale": 1.0, "color": Color("a67bff"), "speed": 1.0, "accel": 1.0, "handling": 1.05},
	{"name": "الدراجة النارية", "scene": "res://scenes/vehicle-motorcycle.tscn", "scale": 1.0, "color": Color("5ab4ff"), "speed": 1.06, "accel": 1.1, "handling": 1.1},
]

const SKIES := {
	"day":     {"name": "نهار", "file": "res://sky/skybox-day.png", "sun": Color(1, 1, 1), "energy": 1.0, "ambient": Color(0.61, 0.70, 0.82)},
	"morning": {"name": "صباح", "file": "res://sky/skybox-morning.png", "sun": Color(1.0, 0.86, 0.7), "energy": 0.95, "ambient": Color(0.72, 0.66, 0.66)},
	"night":   {"name": "ليل", "file": "res://sky/skybox-night.png", "sun": Color(0.62, 0.7, 1.0), "energy": 0.45, "ambient": Color(0.32, 0.38, 0.6)},
	"space":   {"name": "فضاء", "file": "res://sky/skybox-space.png", "sun": Color(0.85, 0.85, 1.0), "energy": 0.7, "ambient": Color(0.42, 0.4, 0.62)},
	"alien":   {"name": "كوكب غريب", "file": "res://sky/skybox-alien.png", "sun": Color(1.0, 0.8, 0.95), "energy": 0.85, "ambient": Color(0.6, 0.5, 0.7)},
}
const SKY_ORDER := ["random", "day", "morning", "night", "space", "alien"]

const CAMERA_NAMES := {"iso": "الكاميرا: علوية", "chase": "الكاميرا: منظور ثالث", "first": "الكاميرا: منظور أول"}

const DIFFICULTY_SKILL := [0.84, 0.93, 1.0]

const SCALES := [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
## particles: 0 = none, 1 = player only, 2 = all cars
const PRESETS := {
	"low":    {"shadows": 0, "aa": 0, "scale": 0.6, "glow": false, "scenery": 0, "particles": 1, "fog": false},
	"medium": {"shadows": 1, "aa": 1, "scale": 0.8, "glow": false, "scenery": 1, "particles": 1, "fog": true},
	"high":   {"shadows": 2, "aa": 2, "scale": 0.9, "glow": true,  "scenery": 2, "particles": 2, "fog": true},
	"ultra":  {"shadows": 3, "aa": 3, "scale": 1.0, "glow": true,  "scenery": 2, "particles": 2, "fog": true},
}
const GRAPHICS_KEYS := ["shadows", "aa", "scale", "glow", "scenery", "particles", "fog"]

signal quality_lowered(text: String)

var settings := {}
var race_config := {
	"car": 0,
	"opponents": 3,
	"laps": 3,
	"difficulty": 1,
	"random_track": true,
	"seed": 1,
}
var best_laps := {}       # seed (String) -> seconds
var stats := {"races": 0, "wins": 0, "podiums": 0}

## "menu" shows an AI race behind the main menu, "race" is a real race.
var mode := "menu"
var splash_done := false
## "touch", "pad" or "keys": the last kind of device used.
var input_mode := "keys"

var font: Font
var theme: Theme

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = default_settings()
	_setup_audio()
	_setup_input()
	_load()
	input_mode = "touch" if is_mobile() else "keys"
	if Input.get_connected_joypads().size() > 0:
		input_mode = "pad"
	_build_theme()
	apply_settings()
	get_tree().root.theme = theme
	_build_fps_counter()
	Input.joy_connection_changed.connect(func(_d, connected): if connected: _set_input_mode("pad"))

# ---------------------------------------------------------------- fps counter

var _fps_layer: CanvasLayer
var _fps_label: Label
var _fps_t := 0.0

func _build_fps_counter() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 100
	add_child(_fps_layer)
	_fps_label = Label.new()
	_fps_label.add_theme_font_size_override("font_size", 22)
	_fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_fps_label.add_theme_constant_override("outline_size", 8)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps_label.offset_left = -320
	_fps_label.offset_right = -24
	_fps_label.offset_top = 228
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_layer.add_child(_fps_label)

# ---------------------------------------------------------------- auto quality
## If the frame rate stays low during a race, lower the graphics one step at a time
## (and keep it lowered), so weak phones and laptops end up with a smooth game.

var _gov_t := 0.0
var _gov_n := 0
var _gov_warm := 0

func _governor(delta: float) -> void:
	var sc := get_tree().current_scene
	if not settings.auto_quality or get_tree().paused or sc == null or not ("state" in sc) or sc.state != "racing":
		_gov_t = 0.0
		_gov_n = 0
		return
	_gov_t += delta
	_gov_n += 1
	if _gov_t < 2.0:
		return
	var fps := _gov_n / _gov_t
	_gov_t = 0.0
	_gov_n = 0
	if _gov_warm < 2:
		_gov_warm += 1
		return
	var cap: int = settings.max_fps if settings.max_fps > 0 else 60
	if fps < cap * 0.8 and _lower_quality():
		_gov_warm = 1   # wait a little before judging the new setting

func _lower_quality() -> bool:
	var s := settings
	var what := ""
	if s.glow:
		s.glow = false
		what = "التوهج"
	elif s.particles > 1:
		s.particles = 1
		what = "دخان المنافسين"
	elif s.shadows > 1:
		s.shadows -= 1
		what = "الظلال"
	elif s.aa > 1:
		s.aa = 1
		what = "تنعيم الحواف"
	elif _scale_index() > 2:
		s.scale = SCALES[_scale_index() - 1]
		what = "دقة العرض"
	elif s.scenery > 0:
		s.scenery = 0
		what = "الأشجار"
	elif s.shadows > 0:
		s.shadows = 0
		what = "الظلال"
	elif s.aa > 0:
		s.aa = 0
		what = "تنعيم الحواف"
	elif _scale_index() > 0:
		s.scale = SCALES[_scale_index() - 1]
		what = "دقة العرض"
	elif s.fog:
		s.fog = false
		what = "الضباب"
	elif s.particles > 0:
		s.particles = 0
		what = "الدخان"
	else:
		return false
	s.preset = "custom"
	apply_settings()
	save()
	quality_lowered.emit("خُفضت الرسوم تلقائيًا: " + what)
	return true

func _scale_index() -> int:
	var best := 0
	for i in SCALES.size():
		if absf(SCALES[i] - float(settings.scale)) < absf(SCALES[best] - float(settings.scale)):
			best = i
	return best

func _process(delta: float) -> void:
	_governor(delta)
	if _fps_label == null:
		return
	_fps_label.visible = settings.show_fps
	_fps_t -= delta
	if _fps_label.visible and _fps_t <= 0.0:
		_fps_t = 0.25
		var fps := Engine.get_frames_per_second()
		_fps_label.text = "FPS %d  ·  v%s\n%s · %s" % [fps, VERSION, renderer(), RenderingServer.get_video_adapter_name()]
		var col := Color("5df08a") if fps >= 50 else (Color("ffc933") if fps >= 30 else Color("ff5a4e"))
		_fps_label.add_theme_color_override("font_color", col)

# ---------------------------------------------------------------- platform

func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func renderer() -> String:
	return RenderingServer.get_current_rendering_method()

func show_touch() -> bool:
	match settings.touch_buttons:
		"always": return true
		"never": return false
	return input_mode == "touch"

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_set_input_mode("touch")
	elif event is InputEventJoypadButton and event.pressed:
		_set_input_mode("pad")
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		_set_input_mode("pad")
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_BACK:
		_set_input_mode("keys")

func _set_input_mode(m: String) -> void:
	if m == input_mode:
		return
	input_mode = m
	input_mode_changed.emit(m)

func vibrate(ms: int) -> void:
	if settings.vibration and is_mobile():
		Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- settings

func default_settings() -> Dictionary:
	var s := {
		"preset": "low" if is_mobile() else "medium",
		"auto_quality": true,
		"max_fps": 60,
		"vsync": true,
		"sky": "random",
		"show_fps": false,
		"show_minimap": true,
		"units": "kmh",
		"camera": "iso",
		"volume": 0.8,
		"engine_volume": 0.8,
		"effects_volume": 0.9,
		"steering": "buttons",
		"touch_buttons": "auto",
		"touch_size": 1.0,
		"touch_opacity": 0.7,
		"tilt_sensitivity": 1.0,
		"vibration": true,
	}
	s.merge(PRESETS[s.preset], true)
	return s

func apply_preset(preset: String) -> void:
	settings.preset = preset
	if PRESETS.has(preset):
		settings.merge(PRESETS[preset], true)

func apply_settings() -> void:
	var vp := get_tree().root
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][settings.aa]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if settings.aa == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = settings.scale
	if settings.scale < 0.99 and renderer() != "gl_compatibility":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var sizes := [1024, 1024, 2048, 4096]
	RenderingServer.directional_shadow_atlas_set_size(sizes[settings.shadows], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3][settings.shadows])
	Engine.max_fps = settings.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	_bus_volume("Master", settings.volume)
	_bus_volume("Engine", settings.engine_volume)
	_bus_volume("Effects", settings.effects_volume)
	settings_changed.emit()

func _bus_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0: return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)

## Sky key for a race: the chosen one, or a random one.
func pick_sky() -> String:
	if settings.sky == "random" or not SKIES.has(settings.sky):
		var keys := SKIES.keys()
		return keys[randi() % keys.size()]
	return settings.sky

## Per-scene graphics (environment effects, sky lighting, sun shadows).
func apply_environment(env: Environment, sun: DirectionalLight3D, sky_key: String) -> void:
	var sky: Dictionary = SKIES[sky_key]
	if env:
		env.glow_enabled = settings.glow
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.ambient_light_color = sky.ambient
		env.fog_enabled = settings.fog
	if sun:
		sun.shadow_enabled = settings.shadows > 0
		sun.directional_shadow_max_distance = [20.0, 16.0, 24.0, 38.0][settings.shadows]
		sun.light_color = sky.sun
		sun.light_energy = sky.energy

func save() -> void:
	var cfg := ConfigFile.new()
	for k in settings: cfg.set_value("settings", k, settings[k])
	for k in race_config: cfg.set_value("race", k, race_config[k])
	for k in best_laps: cfg.set_value("best", k, best_laps[k])
	for k in stats: cfg.set_value("stats", k, stats[k])
	cfg.save(SAVE_PATH)

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for k in settings:
		var v = cfg.get_value("settings", k, settings[k])
		if typeof(v) == typeof(settings[k]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(settings[k]) in [TYPE_INT, TYPE_FLOAT]):
			settings[k] = v
	for k in race_config:
		race_config[k] = cfg.get_value("race", k, race_config[k])
	for k in stats:
		stats[k] = cfg.get_value("stats", k, stats[k])
	if cfg.has_section("best"):
		for k in cfg.get_section_keys("best"):
			best_laps[k] = cfg.get_value("best", k)
	race_config.car = clampi(race_config.car, 0, CARS.size() - 1)

func reset_settings() -> void:
	settings = default_settings()
	apply_settings()
	save()

# ---------------------------------------------------------------- race flow

func start_race(new_track: bool) -> void:
	if new_track and race_config.random_track:
		race_config.seed = randi_range(1, 999999)
	mode = "race"
	_gov_warm = 0
	save()
	get_tree().paused = false
	get_tree().change_scene_to_file(RACE_SCENE)

func go_to_menu() -> void:
	mode = "menu"
	_gov_warm = 0
	get_tree().paused = false
	get_tree().change_scene_to_file(RACE_SCENE)

func race_finished(place: int) -> void:
	stats.races += 1
	if place == 1: stats.wins += 1
	if place <= 3: stats.podiums += 1
	save()

func record_lap(track_seed: int, t: float) -> bool:
	var key := str(track_seed)
	if not best_laps.has(key) or t < best_laps[key]:
		best_laps[key] = t
		save()
		return true
	return false

func best_lap(track_seed: int) -> float:
	return best_laps.get(str(track_seed), 0.0)

static func format_time(t: float) -> String:
	if t <= 0.0:
		return "--:--.--"
	var m := int(t / 60.0)
	var s := fmod(t, 60.0)
	return "%02d:%05.2f" % [m, s]

func format_speed(kmh: float) -> String:
	if settings.units == "mph":
		return str(int(round(kmh * 0.621371)))
	return str(int(round(kmh)))

func speed_unit() -> String:
	return "mph" if settings.units == "mph" else "km/h"

# ---------------------------------------------------------------- audio

func _setup_audio() -> void:
	for bus in ["Engine", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")

# ---------------------------------------------------------------- input

func _setup_input() -> void:
	_add_action("nitro", [KEY_SHIFT, KEY_N], [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("drift", [KEY_SPACE], [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER])
	_add_action("respawn", [KEY_R], [JOY_BUTTON_Y])
	_add_action("pause", [KEY_ESCAPE, KEY_P, KEY_BACK], [JOY_BUTTON_START])
	_add_action("camera", [KEY_C], [JOY_BUTTON_BACK])
	_add_action("left", [], [JOY_BUTTON_DPAD_LEFT])
	_add_action("right", [], [JOY_BUTTON_DPAD_RIGHT])
	# Android back button also closes menus
	var back := InputEventKey.new()
	back.keycode = KEY_BACK
	InputMap.action_add_event("ui_cancel", back)

func _add_action(action: String, keys: Array, buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		if k == KEY_BACK:
			e.keycode = k
		else:
			e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)

# ---------------------------------------------------------------- theme

const ACCENT := Color("ffc933")
const ACCENT2 := Color("5ad7ff")
const PANEL_BG := Color(0.06, 0.07, 0.12, 0.9)

func _build_theme() -> void:
	var latin: FontFile = load("res://fonts/cairo-latin-700-normal.woff2")
	var arabic: FontFile = load("res://fonts/cairo-arabic-700-normal.woff2")
	latin.fallbacks = [arabic]
	font = latin

	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 24

	var panel := _box(PANEL_BG, 24, 18)
	panel.border_color = Color(1, 1, 1, 0.08)
	panel.set_border_width_all(2)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 14
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	var normal := _box(Color(1, 1, 1, 0.08), 14, 10)
	normal.border_color = Color(1, 1, 1, 0.10)
	normal.set_border_width_all(2)
	var hover := _box(Color(1, 1, 1, 0.16), 14, 10)
	hover.border_color = Color(1, 1, 1, 0.25)
	hover.set_border_width_all(2)
	var pressed := _box(ACCENT, 14, 10)
	var focus := _box(Color(0, 0, 0, 0), 14, 10)
	focus.border_color = ACCENT
	focus.set_border_width_all(3)
	focus.draw_center = false
	for t in ["Button", "OptionButton", "CheckButton"]:
		theme.set_stylebox("normal", t, normal)
		theme.set_stylebox("hover", t, hover)
		theme.set_stylebox("pressed", t, pressed)
		theme.set_stylebox("hover_pressed", t, pressed)
		theme.set_stylebox("focus", t, focus)
		theme.set_stylebox("disabled", t, _box(Color(1, 1, 1, 0.03), 14, 10))
		theme.set_color("font_color", t, Color.WHITE)
		theme.set_color("font_hover_color", t, Color.WHITE)
		theme.set_color("font_pressed_color", t, Color(0.08, 0.08, 0.12))
		theme.set_color("font_hover_pressed_color", t, Color(0.08, 0.08, 0.12))
		theme.set_color("font_focus_color", t, Color.WHITE)
		theme.set_color("font_disabled_color", t, Color(1, 1, 1, 0.3))
	theme.set_stylebox("pressed", "CheckButton", normal)
	theme.set_stylebox("hover_pressed", "CheckButton", hover)
	theme.set_color("font_pressed_color", "CheckButton", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)

	# Tabs
	var tab_sel := _box(ACCENT, 12, 10)
	var tab_un := _box(Color(1, 1, 1, 0.07), 12, 10)
	theme.set_stylebox("tab_selected", "TabBar", tab_sel)
	theme.set_stylebox("tab_unselected", "TabBar", tab_un)
	theme.set_stylebox("tab_hovered", "TabBar", _box(Color(1, 1, 1, 0.16), 12, 10))
	theme.set_stylebox("tab_focus", "TabBar", focus)
	theme.set_color("font_selected_color", "TabBar", Color(0.08, 0.08, 0.12))
	theme.set_color("font_unselected_color", "TabBar", Color(1, 1, 1, 0.8))
	theme.set_color("font_hovered_color", "TabBar", Color.WHITE)
	theme.set_constant("h_separation", "TabBar", 8)
	theme.set_stylebox("tab_selected", "TabContainer", tab_sel)
	theme.set_stylebox("tab_unselected", "TabContainer", tab_un)
	theme.set_stylebox("tab_hovered", "TabContainer", _box(Color(1, 1, 1, 0.16), 12, 10))
	theme.set_stylebox("tab_focus", "TabContainer", focus)
	theme.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0), 0, 8))
	theme.set_color("font_selected_color", "TabContainer", Color(0.08, 0.08, 0.12))
	theme.set_color("font_unselected_color", "TabContainer", Color(1, 1, 1, 0.8))
	theme.set_color("font_hovered_color", "TabContainer", Color.WHITE)
	theme.set_constant("side_margin", "TabContainer", 0)

	var le := _box(Color(1, 1, 1, 0.08), 12, 10)
	theme.set_stylebox("normal", "LineEdit", le)
	theme.set_stylebox("focus", "LineEdit", focus)

	var popup := _box(Color(0.09, 0.1, 0.16, 0.98), 14, 8)
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_stylebox("hover", "PopupMenu", _box(ACCENT.darkened(0.15), 10, 6))
	theme.set_font_size("font_size", "PopupMenu", 24)
	theme.set_color("font_hover_color", "PopupMenu", Color(0.08, 0.08, 0.12))
	theme.set_constant("v_separation", "PopupMenu", 10)

	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(1, 1, 1, 0.18)
	slider.set_corner_radius_all(6)
	slider.content_margin_top = 6
	slider.content_margin_bottom = 6
	theme.set_stylebox("slider", "HSlider", slider)
	var fill := slider.duplicate()
	fill.bg_color = ACCENT
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)

	var bar_bg := _box(Color(1, 1, 1, 0.1), 6, 0)
	var bar_fill := _box(ACCENT, 6, 0)
	for b in [bar_bg, bar_fill]:
		b.content_margin_left = 0
		b.content_margin_right = 0
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)
	theme.set_font_size("font_size", "ProgressBar", 1)
	theme.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))

	theme.set_stylebox("scroll", "VScrollBar", _box(Color(1, 1, 1, 0.05), 6, 2))
	theme.set_stylebox("grabber", "VScrollBar", _box(Color(1, 1, 1, 0.3), 6, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _box(ACCENT, 6, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _box(ACCENT, 6, 2))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)

func _box(color: Color, radius: int, margin: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.content_margin_left = margin + 6
	b.content_margin_right = margin + 6
	b.content_margin_top = margin
	b.content_margin_bottom = margin
	b.anti_aliasing = true
	return b
