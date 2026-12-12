extends Node3D
## Builds a random track, spawns the cars and runs the race.
## In "menu" mode it runs an AI-only race behind the main menu.

const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const ENVIRONMENT := preload("res://scenes/main-environment.tres")
const MESH_LIBRARY := preload("res://models/Library/mesh-library.tres")

var gen := TrackGen.new()
var vehicles: Array[Vehicle] = []
var player: Vehicle
var laps := 3
var race_time := 0.0
var state := "countdown"      # countdown, racing, finished
var countdown := 3.6
var menu_mode := false

var env: Environment
var sun: DirectionalLight3D
var gridmap: GridMap
var view: Node3D
var hud: CanvasLayer
var touch: CanvasLayer
var menu_ui: CanvasLayer

var sky_key := "day"
var _deco_cells := []         # [cell, roll, orient] for redrawing scenery

func _ready() -> void:
	menu_mode = Game.mode == "menu"
	var cfg := Game.race_config
	var track_seed: int = cfg.seed
	if menu_mode:
		track_seed = randi_range(1, 999999)
	laps = cfg.laps
	gen.generate(track_seed)

	_build_world()
	_spawn_vehicles()
	_build_camera()

	if menu_mode:
		menu_ui = preload("res://scripts/menu_ui.gd").new()
		add_child(menu_ui)
		state = "racing"
		for v in vehicles: v.locked = false
	else:
		hud = preload("res://scripts/hud.gd").new()
		hud.race = self
		add_child(hud)
		touch = preload("res://scripts/touch_controls.gd").new()
		add_child(touch)

	Game.settings_changed.connect(_apply_settings)
	_apply_settings()

# ------------------------------------------------------------------ world

func _build_world() -> void:
	env = ENVIRONMENT.duplicate()
	sky_key = Game.pick_sky()
	var img: Texture2D = load(Game.SKIES[sky_key].file)
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = img
	var sky := Sky.new()
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_light_color = Color(0.7, 0.8, 0.95)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.transform = Transform3D(Basis(Vector3(-0.422618, 0, -0.906308), Vector3(-0.694272, 0.642788, 0.323744), Vector3(0.582564, 0.766044, -0.271654)), Vector3.ZERO)
	sun.shadow_bias = 0.2
	sun.shadow_normal_bias = 1.0
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_pancake_size = 2.0
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)

	# Infinite ground for the physics, plus a large green plane for the looks
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.86, 0.73)
	mat.roughness = 1.0
	pm.material = mat
	plane.mesh = pm
	plane.position = Vector3(gen.bounds.get_center().x * TrackGen.TILE, -0.14, gen.bounds.get_center().y * TrackGen.TILE)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

	gridmap = GridMap.new()
	gridmap.mesh_library = MESH_LIBRARY
	gridmap.cell_size = Vector3(9.99, 1, 9.99)
	gridmap.transform = Transform3D(Basis.from_scale(Vector3(0.75, 0.75, 0.75)), Vector3(0, -0.5, 0))
	var pmat := PhysicsMaterial.new()
	pmat.friction = 0.0
	pmat.bounce = 0.1
	gridmap.physics_material = pmat
	add_child(gridmap)

	var track := {}
	for i in gen.cells.size():
		var c: Vector2i = gen.cells[i]
		track[c] = true
		gridmap.set_cell_item(Vector3i(c.x, 0, c.y), gen.items[i], gen.orients[i])

	# Scenery around the track (separate RNG so density does not change the track)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(gen.track_seed * 7 + 3)
	var margin := 4
	var r := gen.bounds.grow(margin)
	for x in range(r.position.x, r.end.x):
		for z in range(r.position.y, r.end.y):
			var c := Vector2i(x, z)
			if track.has(c):
				continue
			var near := false
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					if track.has(c + Vector2i(dx, dz)): near = true
			var roll := rng.randf()
			var tents := near and rng.randf() < 0.07
			var orient: int = [TrackGen.ROT_0, TrackGen.ROT_90, TrackGen.ROT_180, TrackGen.ROT_270][rng.randi_range(0, 3)]
			_deco_cells.append([c, roll, orient, tents])

func _draw_scenery() -> void:
	var density: float = [0.3, 0.6, 0.9][Game.settings.scenery]
	for d in _deco_cells:
		var c: Vector2i = d[0]
		var item := TrackGen.DECO_EMPTY
		if d[3]:
			item = TrackGen.DECO_TENTS
		elif d[1] < density:
			item = TrackGen.DECO_FOREST
		gridmap.set_cell_item(Vector3i(c.x, 0, c.y), item, d[2])

# ------------------------------------------------------------------ vehicles

func _make_vehicle(car: int) -> Vehicle:
	var c: Dictionary = Game.CARS[car]
	var v: Vehicle
	if c.has("scene"):
		v = load(c.scene).instantiate()
	else:
		v = VEHICLE_SCENE.instantiate()
		var container := v.get_node("Container")
		var old := container.get_node("Model")
		container.remove_child(old)
		old.free()
		var model: Node3D = load(c.model).instantiate()
		model.name = "Model"
		model.scale = Vector3.ONE * c.scale
		container.add_child(model)
	v.stat_speed = c.speed
	v.stat_accel = c.accel
	v.stat_handling = c.handling
	v.car_name = c.name
	v.color = c.color
	return v

func _spawn_vehicles() -> void:
	var cfg := Game.race_config
	var count: int = (cfg.opponents + 1) if not menu_mode else 5
	var player_car: int = cfg.car
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(gen.track_seed + 11)

	# Car models: player's choice, then the other trucks
	var others := []
	for i in Game.CARS.size():
		if i != player_car: others.append(i)
	for i in range(others.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp

	var n := gen.points.size()
	var start := gen.points[1]               # middle of the finish tile
	var dir := gen.dir_at(1)
	var right := dir.cross(Vector3.UP)
	var skill: float = Game.DIFFICULTY_SKILL[cfg.difficulty]

	for slot in count:
		var row := slot / 2
		var col := slot % 2
		var pos := start - dir * (3.0 + row * 3.4) + right * (1.25 if col == 0 else -1.25) - dir * (col * 1.2)
		var is_player := (slot == count - 1) and not menu_mode
		var car: int = player_car if is_player else others[slot % others.size()]
		var v := _make_vehicle(car)
		add_child(v)
		v.place_at(pos, dir)
		v.wp = posmod(-1, n)
		v.safe_wp = v.wp
		v.is_player = is_player
		v.particles_enabled = Game.settings.particles >= (1 if is_player else 2)
		if is_player:
			player = v
			v.impact.connect(_on_player_impact)
		else:
			var s := clampf(skill + rng.randf_range(-0.04, 0.03), 0.6, 1.0)
			if menu_mode: s = rng.randf_range(0.88, 1.0)
			v.ai = AIDriver.new(gen.points, s, rng)
			v.ai.use_nitro = cfg.difficulty > 0 or menu_mode
			v.volume_offset = -7.0 if not menu_mode else -14.0
			v.engine_sound.max_distance = 30.0
			v.engine_sound.unit_size = 6.0
		vehicles.append(v)
	if player == null:
		player = vehicles[0]

func _build_camera() -> void:
	view = Node3D.new()
	view.set_script(preload("res://scripts/view.gd"))
	view.transform = Transform3D(Basis(Vector3(0.707107, 0, -0.707107), Vector3(-0.40558, 0.819152, -0.40558), Vector3(0.579228, 0.573576, 0.579228)), Vector3.ZERO)
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.position = Vector3(0, 0, 16)
	cam.fov = 40.0
	cam.far = 80.0
	cam.current = true
	view.add_child(cam)
	add_child(view)
	view.set_target(player)
	view.mode = "orbit" if menu_mode else Game.settings.camera

func _apply_settings() -> void:
	Game.apply_environment(env, sun, sky_key)
	_draw_scenery()
	for v in vehicles:
		v.particles_enabled = Game.settings.particles >= (1 if v == player else 2)
	if view and not menu_mode:
		view.mode = Game.settings.camera

func cycle_camera() -> void:
	var order := ["iso", "chase", "first"]
	var i := order.find(Game.settings.camera)
	Game.settings.camera = order[(i + 1) % order.size()]
	Game.save()
	view.mode = Game.settings.camera
	if hud: hud.message(Game.CAMERA_NAMES[Game.settings.camera], 1.2)

func _on_player_impact(strength: float) -> void:
	view.add_shake(clampf(strength / 10.0, 0.0, 0.6))
	if strength > 4.0:
		Game.vibrate(40)

# ------------------------------------------------------------------ race logic

func _physics_process(delta: float) -> void:
	match state:
		"countdown":
			countdown -= delta
			if countdown <= 0.0:
				state = "racing"
				for v in vehicles:
					v.locked = false
		"racing", "finished":
			race_time += delta

	for v in vehicles:
		_update_progress(v, delta)

	# Positions
	var order := vehicles.duplicate()
	order.sort_custom(func(a: Vehicle, b: Vehicle) -> bool:
		if a.finished and b.finished: return a.finish_time < b.finish_time
		if a.finished != b.finished: return a.finished
		return a.progress > b.progress)
	for i in order.size():
		order[i].place = i + 1

	# Keep the pack together a little
	if not menu_mode:
		for v in vehicles:
			if v.ai:
				var gap := (v.progress - player.progress) / gen.points.size() * gen.cells.size()  # in tiles
				v.ai.rubber = clampf(1.0 - gap * 0.012, 0.9, 1.06)

	if Input.is_action_just_pressed("respawn") and not menu_mode and state != "countdown":
		_respawn(player)
	if Input.is_action_just_pressed("camera") and not menu_mode:
		cycle_camera()

func _update_progress(v: Vehicle, delta: float) -> void:
	var n := gen.points.size()
	var pos := v.get_vehicle_position()
	pos.y = 0.0

	# Advance to the closest of the next few centre-line points
	var best := v.wp
	var best_d := INF
	for k in range(0, 6):
		var i := (v.wp + k) % n
		var d := pos.distance_squared_to(gen.points[i])
		if d < best_d:
			best_d = d
			best = i
	var passed := posmod(best - v.wp, n)
	for k in passed:
		var i := (v.wp + 1) % n
		v.wp = i
		if i == 1:
			_on_line_crossed(v)
	if best_d < 3.5 * 3.5:
		v.safe_wp = v.wp

	# Fraction to the next point for exact ordering
	var nxt := gen.points[(v.wp + 1) % n]
	var cur := gen.points[v.wp]
	var seg := cur.distance_to(nxt)
	var frac := clampf(1.0 - pos.distance_to(nxt) / maxf(seg, 0.01), 0.0, 1.0)
	v.progress = v.lap * n + posmod(v.wp - 1, n) + frac

	# Wrong way / stuck detection
	var road_dir := gen.dir_at(v.wp)
	if v.speed() > 2.0 and v.forward().dot(road_dir) < -0.4:
		v.wrong_way_time += delta
	else:
		v.wrong_way_time = maxf(v.wrong_way_time - delta * 2.0, 0.0)

	if state != "countdown" and not v.locked:
		var trying := absf(v.input.z) > 0.3
		if v.speed() < 1.2 and trying:
			v.stuck_time += delta
		else:
			v.stuck_time = maxf(v.stuck_time - delta, 0.0)
		var limit := 2.5 if v.ai else 4.0
		var off_track := best_d > (TrackGen.TILE * 1.2) * (TrackGen.TILE * 1.2) or v.sphere.global_position.y < -5.0
		if v.stuck_time > limit or off_track or (v.ai and v.wrong_way_time > 2.0):
			_respawn(v)

func _respawn(v: Vehicle) -> void:
	var i := v.safe_wp
	# Do not drop it on top of another car
	var pos := gen.points[i]
	for other in vehicles:
		if other != v and other.get_vehicle_position().distance_to(pos) < 2.0:
			pos += gen.dir_at(i).cross(Vector3.UP) * 1.8
	v.place_at(pos, gen.dir_at(i))
	v.wrong_way_time = 0.0
	if v == player:
		view.reset_physics_interpolation()

func _on_line_crossed(v: Vehicle) -> void:
	if v.finished:
		return
	if v.lap == 0:
		v.lap = 1
		v.lap_start = race_time
		return
	var lap_time := race_time - v.lap_start
	v.last_lap = lap_time
	if v.best_lap == 0.0 or lap_time < v.best_lap:
		v.best_lap = lap_time
	v.lap_start = race_time
	if v == player and not menu_mode:
		var record := Game.record_lap(gen.track_seed, lap_time)
		if hud: hud.lap_done(lap_time, record)
	if v.lap >= laps and not menu_mode:
		v.finished = true
		v.finish_time = race_time
		if v == player:
			_player_finished()
	else:
		v.lap += 1
	if menu_mode and v.lap > 50:
		v.lap = 1

func _player_finished() -> void:
	state = "finished"
	# Let the computer bring the player's car home
	var ai := AIDriver.new(gen.points, 0.85, RandomNumberGenerator.new())
	ai.use_nitro = false
	player.ai = ai
	if hud: hud.show_results()
