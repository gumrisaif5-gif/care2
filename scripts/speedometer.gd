extends Control
## Round speedometer with the nitro tank around it.

var vehicle: Vehicle
const MAX_KMH := 200.0

var _t := 0.0

func _process(d: float) -> void:
	_t += d
	if _t >= 0.033:   # 30 redraws a second
		_t = 0.0
		queue_redraw()

func _draw() -> void:
	if vehicle == null:
		return
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	draw_circle(c, r, Color(0.07, 0.08, 0.13, 0.85))
	var a0 := deg_to_rad(135)
	var a1 := deg_to_rad(405)
	var kmh := vehicle.speed_kmh()
	var f := clampf(kmh / MAX_KMH, 0.0, 1.0)
	draw_arc(c, r - 12, a0, a1, 48, Color(1, 1, 1, 0.15), 12, true)
	var col := Color("5ad7ff") if vehicle.nitro_active else Color("ffc933")
	if f > 0.005:
		draw_arc(c, r - 12, a0, lerpf(a0, a1, f), 48, col, 12, true)
	# nitro tank (inner ring)
	draw_arc(c, r - 28, a0, a1, 48, Color(1, 1, 1, 0.08), 6, true)
	if vehicle.nitro > 0.01:
		draw_arc(c, r - 28, a0, lerpf(a0, a1, vehicle.nitro), 48, Color("5ad7ff"), 6, true)
	var font := get_theme_default_font()
	var txt := Game.format_speed(kmh)
	draw_string(font, c + Vector2(-r, 14), txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 46, Color.WHITE)
	draw_string(font, c + Vector2(-r, 44), Game.speed_unit(), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 18, Color(1, 1, 1, 0.6))
	draw_string(font, c + Vector2(-r, r - 6), "NITRO", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 15, Color("5ad7ff"))
