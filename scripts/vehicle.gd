class_name Vehicle extends Node3D
## Arcade vehicle: a rolling physics sphere drives, the visible model follows it.
## Input comes from the player (keyboard, gamepad, touch, tilt) or from an AIDriver.

signal impact(strength: float)

# Nodes

@onready var sphere: RigidBody3D = $Sphere
@onready var raycast: RayCast3D = $Ground

# Vehicle elements

@onready var vehicle_model = $Container
@onready var vehicle_body = get_node_or_null("Container/Model/body")

# (Optional) wheels

@onready var wheel_fl = get_node_or_null("Container/Model/wheel-front-left")
@onready var wheel_fr = get_node_or_null("Container/Model/wheel-front-right")
@onready var wheel_bl = get_node_or_null("Container/Model/wheel-back-left")
@onready var wheel_br = get_node_or_null("Container/Model/wheel-back-right")

# Effects

@onready var trail_left = get_node_or_null("Container/TrailLeft")
@onready var trail_right = get_node_or_null("Container/TrailRight")

# Sounds

@onready var screech_sound: AudioStreamPlayer3D = $Container/ScreechSound
@onready var engine_sound: AudioStreamPlayer3D = $Container/EngineSound
@onready var impact_sound: AudioStreamPlayer3D = $Container/ImpactSound

# Tuning

const NITRO_BOOST := 1.42          # top speed multiplier while boosting
const NITRO_USE := 0.42            # tank per second
const NITRO_REGEN := 0.035         # tank per second, always
const NITRO_DRIFT_REGEN := 0.16    # extra tank per second while drifting
const GRIP := 5.0                  # tyre friction
const DRIFT_GRIP := 1.6            # tyre friction while drifting
const SPEED_TO_KMH := 11.0         # arcade speedometer scale

var stat_speed := 1.0
var stat_accel := 1.0
var stat_handling := 1.0
var top_speed := 1.0               # AI skill / rubber band changes this
var steer_rate := 4.0

var input: Vector3
var normal: Vector3

var acceleration: float
var angular_speed: float
var linear_speed: float

var colliding: bool

var linear_velocity: Vector3
var prev_position: Vector3

var calculated_lean: float

# Control

var is_player := false
var ai: AIDriver = null
var locked := true                 # true during the countdown
var want_nitro := false
var want_drift := false
var nitro := 1.0
var nitro_active := false
var drifting := false
var volume_offset := 0.0
var particles_enabled := true

# Race progress (owned by race.gd)

var car_name := ""
var color := Color.WHITE
var wp := 0
var lap := 0
var progress := 0.0
var finished := false
var finish_time := 0.0
var lap_start := 0.0
var best_lap := 0.0
var last_lap := 0.0
var place := 1
var stuck_time := 0.0
var wrong_way_time := 0.0
var safe_wp := 0

var _tyres: PhysicsMaterial

# Public Functions

func get_vehicle_position() -> Vector3: return vehicle_model.global_position

func forward() -> Vector3:
	var f: Vector3 = vehicle_model.global_basis.z
	f.y = 0.0
	return f.normalized()

func speed() -> float:
	return sphere.linear_velocity.length()

func speed_kmh() -> float:
	return speed() * SPEED_TO_KMH

## Put the vehicle at a position facing a direction, at rest.
func place_at(pos: Vector3, dir: Vector3) -> void:
	dir.y = 0.0
	dir = dir.normalized()
	sphere.linear_velocity = Vector3.ZERO
	sphere.angular_velocity = Vector3.ZERO
	sphere.global_position = pos + Vector3(0, 0.55, 0)
	linear_speed = 0.0
	angular_speed = 0.0
	acceleration = 0.0
	vehicle_model.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), sphere.global_position - Vector3(0, 0.65, 0))
	raycast.global_position = sphere.global_position
	prev_position = vehicle_model.position
	stuck_time = 0.0
	reset_physics_interpolation()

# Functions

func _ready() -> void:
	# Each vehicle gets its own tyre material so drifting does not affect the others
	_tyres = sphere.physics_material_override.duplicate()
	_tyres.friction = GRIP
	sphere.physics_material_override = _tyres
	sphere.collision_mask = 1 | 8      # collide with the world and with other cars
	sphere.can_sleep = false
	screech_sound.volume_db = -80.0
	screech_sound.stop()
	prev_position = vehicle_model.position

func _physics_process(delta):

	handle_input(delta)

	var direction = sign(linear_speed)
	if direction == 0: direction = sign(input.z) if abs(input.z) > 0.1 else 1

	var steering_grip = clamp(abs(linear_speed), 0.2, 1.0)
	# A little less steering at nitro speed keeps the car stable, drifting turns tighter
	var steer_mult := 1.0
	if abs(linear_speed) > 1.05: steer_mult = 0.88
	if drifting: steer_mult *= 1.35

	var target_angular = -input.x * steering_grip * steer_rate * steer_mult * direction * stat_handling
	angular_speed = lerp(angular_speed, target_angular, delta * 4)

	vehicle_model.rotate_y(angular_speed * delta)

	# Ground alignment

	if raycast.is_colliding():
		if !colliding:
			if vehicle_body != null: vehicle_body.position = Vector3(0, 0.1, 0) # Bounce

		normal = raycast.get_collision_normal()

		# Orient model to colliding normal

		if normal.dot(vehicle_model.global_basis.y) > 0.5:
			var xform = align_with_y(vehicle_model.global_transform, normal)
			vehicle_model.global_transform = vehicle_model.global_transform.interpolate_with(xform, 0.2).orthonormalized()

	colliding = raycast.is_colliding()

	var boost := NITRO_BOOST if nitro_active else 1.0
	var target_speed = input.z * top_speed * boost * stat_speed

	if (target_speed < 0 and linear_speed > 0.01):
		linear_speed = lerp(linear_speed, 0.0, delta * 8)
	else:
		if (target_speed < 0):
			linear_speed = lerp(linear_speed, target_speed / 2, delta * 2)
		elif target_speed > linear_speed:
			linear_speed = lerp(linear_speed, target_speed, delta * (6.0 * stat_accel if not nitro_active else 4.0))
		else:
			linear_speed = lerp(linear_speed, target_speed, delta * 3.0)

	acceleration = lerpf(acceleration, linear_speed + (abs(sphere.angular_velocity.length() * linear_speed) / 100), delta * 1)

	# Tyre grip: slide while drifting, grip again when released
	var target_grip := DRIFT_GRIP if drifting else GRIP
	_tyres.friction = move_toward(_tyres.friction, target_grip, delta * 12.0)

	# Match vehicle model to physics sphere

	vehicle_model.position = sphere.position - Vector3(0, 0.65, 0)
	raycast.position = sphere.position

	# Calculate vehicle model linear velocity

	linear_velocity = (vehicle_model.position - prev_position) / delta
	prev_position = vehicle_model.position

	# Visual and audio effects

	effect_engine(delta)
	effect_body(delta)
	effect_wheels(delta)
	effect_trails()

# Read input (player or AI) and drive the sphere

func handle_input(delta):

	if raycast.is_colliding():
		if locked:
			input = Vector3.ZERO
			want_nitro = false
			want_drift = false
		elif ai != null:
			ai.drive(self, delta)
		elif is_player:
			read_player_input()

	# Nitro tank
	nitro_active = want_nitro and nitro > 0.02 and input.z > 0.1 and not locked
	if nitro_active:
		nitro = maxf(nitro - NITRO_USE * delta, 0.0)
	else:
		nitro = minf(nitro + NITRO_REGEN * delta, 1.0)

	# Drifting needs speed and steering
	drifting = want_drift and abs(linear_speed) > 0.45 and abs(input.x) > 0.2 and colliding
	if drifting:
		nitro = minf(nitro + NITRO_DRIFT_REGEN * delta, 1.0)

	sphere.angular_velocity += vehicle_model.get_global_transform().basis.x * (linear_speed * 100) * delta

func read_player_input():
	var steer := Input.get_axis("left", "right")
	if Game.settings.steering == "tilt" and Game.is_mobile():
		var sens: float = Game.settings.tilt_sensitivity
		var acc := Input.get_accelerometer()
		if acc.length() > 0.1:
			var tilt := clampf(acc.x * sens / 4.5, -1.0, 1.0)
			if abs(tilt) > abs(steer): steer = tilt
	input.x = steer
	input.z = Input.get_axis("back", "forward")
	want_nitro = Input.is_action_pressed("nitro")
	want_drift = Input.is_action_pressed("drift")

func effect_body(delta):

	calculated_lean = lerp_angle(calculated_lean, -input.x / 5 * linear_speed, delta * 5)

	# Slightly tilt (and move) body based on acceleration and steering

	if vehicle_body != null:

		vehicle_body.rotation.x = lerp_angle(vehicle_body.rotation.x, -(linear_speed - acceleration) / 6, delta * 10)
		vehicle_body.rotation.z = calculated_lean

		vehicle_body.position = vehicle_body.position.lerp(Vector3(0, 0.2, 0), delta * 5)

func effect_wheels(delta):

	# Rotate wheels based on acceleration

	for wheel in [wheel_fl, wheel_fr, wheel_bl, wheel_br]:
		if wheel != null:
			wheel.rotation.x += acceleration

	# Rotate front wheels based on steering direction

	if wheel_fl != null: wheel_fl.rotation.y = lerp_angle(wheel_fl.rotation.y, -input.x / 1.5, delta * 10)
	if wheel_fr != null: wheel_fr.rotation.y = lerp_angle(wheel_fr.rotation.y, -input.x / 1.5, delta * 10)

# Engine sounds

func effect_engine(delta):

	var speed_factor = clamp(abs(linear_speed), 0.0, 1.4)
	var throttle_factor = clamp(abs(input.z), 0.0, 1.0)

	var target_volume = remap(speed_factor + (throttle_factor * 0.5), 0.0, 1.5, -15.0, -5.0) + volume_offset
	engine_sound.volume_db = lerp(engine_sound.volume_db, target_volume, delta * 5.0)

	var target_pitch = remap(speed_factor, 0.0, 1.0, 0.5, 3)
	if throttle_factor > 0.1: target_pitch += 0.2
	if nitro_active: target_pitch += 0.3

	engine_sound.pitch_scale = clampf(lerp(engine_sound.pitch_scale, target_pitch, delta * 2.0), 0.3, 4.0)

# Show trails (and play skid sound)

func effect_trails():

	var drift_intensity = abs(linear_speed - acceleration) + (abs(calculated_lean) * 2.0)
	if drifting: drift_intensity += 0.6
	var should_emit = drift_intensity > 0.25 and colliding

	if trail_left != null: trail_left.emitting = should_emit and particles_enabled
	if trail_right != null: trail_right.emitting = should_emit and particles_enabled

	var target_volume = -80.0
	if should_emit: target_volume = remap(clamp(drift_intensity, 0.25, 2.0), 0.25, 2.0, -10.0, 0.0) + volume_offset

	# A silent looping sound still costs CPU on phones, so only play it while skidding
	if should_emit and not screech_sound.playing:
		screech_sound.play()
	elif not should_emit and screech_sound.playing and screech_sound.volume_db < -60.0:
		screech_sound.stop()
	screech_sound.pitch_scale = lerp(screech_sound.pitch_scale, clamp(abs(linear_speed), 1.0, 3.0), 0.1)
	screech_sound.volume_db = lerp(screech_sound.volume_db, target_volume, 10.0 * get_physics_process_delta_time())

# Align vehicle with normal

func align_with_y(xform, new_y):

	xform.basis.y = new_y
	xform.basis.x = -xform.basis.z.cross(new_y)
	xform.basis = xform.basis.orthonormalized()
	return xform

# Detect collisions and play impact sound

func _on_sphere_body_entered(_body: Node) -> void:

	if vehicle_body == null: return

	var impact_velocity := absf(linear_velocity.dot(vehicle_body.global_basis.z))
	if impact_velocity > 1.0:
		impact.emit(impact_velocity)
	if not impact_sound.playing:
		impact_sound.volume_db = clampf(remap(impact_velocity, 0.0, 6.0, -20.0, 0.0), -20.0, 0.0) + volume_offset
		impact_sound.play()
