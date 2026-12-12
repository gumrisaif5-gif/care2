class_name AIDriver
extends RefCounted
## Drives a Vehicle along the track centre line.

var points: PackedVector3Array
var skill := 0.93         # 0..1, scales top speed and cornering
var lane := 0.0           # sideways offset from the centre line (metres)
var rubber := 1.0         # set by the race to keep the pack together
var use_nitro := true
var _lane_target := 0.0
var _lane_timer := 0.0

func _init(p_points: PackedVector3Array, p_skill: float, rng: RandomNumberGenerator) -> void:
	points = p_points
	skill = p_skill
	lane = rng.randf_range(-1.0, 1.0)
	_lane_target = lane

func drive(v: Vehicle, delta: float) -> void:
	var n := points.size()
	var pos := v.get_vehicle_position()
	pos.y = 0.0
	var fwd := v.forward()

	# Slowly change lane so cars do not drive in a line
	_lane_timer -= delta
	if _lane_timer <= 0.0:
		_lane_timer = randf_range(2.0, 5.0)
		_lane_target = randf_range(-1.1, 1.1)
	lane = move_toward(lane, _lane_target, delta * 0.6)

	# Look further ahead at speed
	var ahead := 2 if v.speed() < 7.0 else 3
	var i := (v.wp + ahead) % n
	var seg := points[(i + 1) % n] - points[posmod(i - 1, n)]
	seg.y = 0.0
	var side := seg.normalized().cross(Vector3.UP)
	var target := points[i] + side * lane
	target.y = 0.0

	var to := (target - pos)
	if to.length() < 0.01:
		return
	to = to.normalized()
	var ang := atan2(fwd.cross(to).y, fwd.dot(to))
	v.input.x = clampf(-ang * 2.2, -1.0, 1.0)

	# How sharp is the road ahead?
	var d1 := points[(v.wp + 2) % n] - points[v.wp % n]
	var d2 := points[(v.wp + 6) % n] - points[(v.wp + 4) % n]
	var bend := absf(d1.normalized().signed_angle_to(d2.normalized(), Vector3.UP)) if d1.length() > 0.01 and d2.length() > 0.01 else 0.0

	var throttle := 1.0
	if absf(ang) > 0.9: throttle = 0.55
	elif absf(ang) > 0.5: throttle = 0.8
	v.input.z = throttle
	v.top_speed = lerpf(0.82, 1.0, skill) * rubber * (1.0 - bend * 0.06 * (1.0 - skill))

	v.want_nitro = use_nitro and bend < 0.2 and absf(ang) < 0.25 and v.nitro > 0.35
	v.want_drift = bend > 1.2 and v.speed() > 8.0 and skill > 0.9 and absf(ang) > 0.35
