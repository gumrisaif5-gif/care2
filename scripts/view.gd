extends Node3D
## Follow camera. "iso" keeps the kit's fixed angle, "chase" sits behind the car.
## "orbit" slowly circles the target (used behind the main menu).

@export_group("Properties")
@export var target: Vehicle

@onready var camera: Camera3D = $Camera

var mode := "iso"
var shake := 0.0
var _orbit := 0.0
var _iso_basis: Basis

func _ready() -> void:
	_iso_basis = basis
	if target:
		position = target.get_vehicle_position()

func _exit_tree() -> void:
	if target and is_instance_valid(target):
		target.vehicle_model.visible = true

func set_target(v: Vehicle) -> void:
	target = v
	position = v.get_vehicle_position()
	reset_physics_interpolation()

func _physics_process(delta):
	if target == null:
		return

	var speed_factor = clamp(abs(target.linear_speed), 0.0, 1.4)
	var vel: Vector3 = target.sphere.linear_velocity
	vel.y = 0.0
	var focus: Vector3 = target.get_vehicle_position() + vel * 0.18

	var is_first := mode == "first"
	camera.fov = lerpf(camera.fov, 78.0 if is_first else (55.0 if mode == "chase" else 40.0), minf(delta * 6.0, 1.0))
	camera.near = 0.05 if is_first else 0.3
	target.vehicle_model.visible = not is_first
	match mode:
		"chase":
			var fwd: Vector3 = target.forward()
			var yaw := atan2(-fwd.x, -fwd.z)
			var cur := basis.get_euler()
			var new_yaw := lerp_angle(cur.y, yaw, delta * 3.0)
			basis = Basis.from_euler(Vector3(deg_to_rad(-22), new_yaw, 0))
			position = position.lerp(focus, delta * 6)
			camera.position.z = lerp(camera.position.z, remap(speed_factor, 0.0, 1.4, 8.0, 11.0), delta * 1.5)
			camera.far = 140.0
		"first":
			var f1: Vector3 = target.forward()
			var yaw1 := atan2(-f1.x, -f1.z)
			var cur1 := basis.get_euler()
			basis = Basis.from_euler(Vector3(deg_to_rad(-4), lerp_angle(cur1.y, yaw1, minf(delta * 12.0, 1.0)), 0))
			position = target.get_vehicle_position() + Vector3(0, 0.95, 0) + f1 * 0.35
			camera.position = Vector3.ZERO
			camera.far = 140.0
		"orbit":
			_orbit += delta * 0.12
			basis = Basis.from_euler(Vector3(deg_to_rad(-30), _orbit, 0))
			position = position.lerp(focus, delta * 2)
			camera.position.z = lerp(camera.position.z, 24.0, delta * 0.5)
			camera.far = 140.0
		_:
			basis = basis.slerp(_iso_basis, minf(delta * 4.0, 1.0))
			position = position.lerp(focus, delta * 4)
			var target_z = remap(speed_factor, 0.0, 1.4, 10, 21)
			camera.position.z = lerp(camera.position.z, target_z, delta * 0.5)
			camera.far = 80.0

	# Screen shake after impacts
	if shake > 0.0:
		shake = maxf(shake - delta * 2.5, 0.0)
		camera.h_offset = randf_range(-1, 1) * shake * 0.25
		camera.v_offset = randf_range(-1, 1) * shake * 0.25
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func add_shake(amount: float) -> void:
	shake = clampf(shake + amount, 0.0, 1.0)
