extends Control
## Track map that turns with the camera, with a dot for every car.

var race

var _t := 0.0

func _process(d: float) -> void:
	_t += d
	if _t >= 0.05:   # redraw 20 times a second, it is plenty for a map
		_t = 0.0
		queue_redraw()

func _draw() -> void:
	if race == null or race.gen.points.is_empty():
		return
	var cam: Camera3D = race.view.camera
	var right: Vector3 = cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := Vector3.UP.cross(right)   # camera forward on the ground
	var pts: PackedVector3Array = race.gen.points

	var proj := func(p: Vector3) -> Vector2: return Vector2(p.dot(right), -p.dot(fwd))
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	var flat := PackedVector2Array()
	for p in pts:
		var q: Vector2 = proj.call(p)
		flat.append(q)
		mn = mn.min(q)
		mx = mx.max(q)
	var pad := 14.0
	var area := size - Vector2(pad, pad) * 2
	var span := mx - mn
	var sc := minf(area.x / maxf(span.x, 1.0), area.y / maxf(span.y, 1.0))
	var off := Vector2(pad, pad) + (area - span * sc) * 0.5
	for i in flat.size():
		flat[i] = (flat[i] - mn) * sc + off
	flat.append(flat[0])

	draw_style_box(get_theme_stylebox("panel", "PanelContainer"), Rect2(Vector2.ZERO, size))
	draw_polyline(flat, Color(1, 1, 1, 0.25), 11.0, true)
	draw_polyline(flat, Color(0.92, 0.93, 0.97), 5.0, true)
	# finish line
	draw_circle(flat[1], 5.0, Color.BLACK)
	draw_circle(flat[1], 3.0, Color.WHITE)

	for v in race.vehicles:
		var q: Vector2 = (proj.call(v.get_vehicle_position()) - mn) * sc + off
		var r := 8.0 if v == race.player else 6.0
		draw_circle(q, r + 2.0, Color.WHITE)
		draw_circle(q, r, v.color)
