class_name TrackGen
extends RefCounted
## Generates a random closed race track from the kit's tiles.
## A random blob of blocks is grown on a small grid, its outline is traced
## and turned into a loop of straight and corner tiles. The same seed always
## gives the same track.

const TILE := 9.99 * 0.75   # world size of one GridMap cell
const DECO_EMPTY := 0
const DECO_FOREST := 1
const DECO_TENTS := 2
const CORNER := 3
const FINISH := 4
const RAMP := 5
const STRAIGHT := 6

# Track size / interest limits
const MIN_TILES := 44
const MAX_TILES := 84
const MIN_CORNERS := 10
const MAX_RUN := 6          # longest allowed run of straight tiles

# GridMap orientation indices for 0/90/180/270 degrees around Y
const ROT_0 := 0
const ROT_90 := 16
const ROT_180 := 10
const ROT_270 := 22

var rng := RandomNumberGenerator.new()
var track_seed := 0
var cells: Array[Vector2i] = []      # track tiles in driving order, finish line first
var items: PackedInt32Array = []
var orients: PackedInt32Array = []
var points := PackedVector3Array()   # centre line, two points per tile (tile entry, tile middle)
var bounds := Rect2i()

func generate(p_seed: int) -> void:
	track_seed = p_seed
	rng.seed = hash(p_seed)
	for attempt in 600:
		if _try():
			return
	push_error("Track generation failed, using fallback")
	_fallback()

static func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * TILE, 0.0, (c.y + 0.5) * TILE)

func is_corner(i: int) -> bool:
	return items[posmod(i, items.size())] == CORNER

## Direction of travel at centre-line point i.
func dir_at(i: int) -> Vector3:
	var n := points.size()
	return (points[posmod(i + 1, n)] - points[posmod(i - 1, n)]).normalized()

# ------------------------------------------------------------------ internals

func _try() -> bool:
	var bw := rng.randi_range(4, 7)
	var bh := rng.randi_range(4, 6)
	var grid := {}
	var start := Vector2i(rng.randi_range(0, bw - 1), rng.randi_range(0, bh - 1))
	grid[start] = true
	var target := clampi(int(bw * bh * rng.randf_range(0.5, 0.78)), 4, bw * bh)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var tries := 0
	while grid.size() < target and tries < 800:
		tries += 1
		var keys := grid.keys()
		var from: Vector2i = keys[rng.randi_range(0, keys.size() - 1)]
		var n: Vector2i = from + dirs[rng.randi_range(0, 3)]
		if n.x < 0 or n.y < 0 or n.x >= bw or n.y >= bh or grid.has(n):
			continue
		grid[n] = true
		if not _valid(grid, bw, bh):
			grid.erase(n)
	if grid.size() < 3:
		return false

	# Random column / row widths give straights of different lengths
	var xs := [0]
	for i in bw: xs.append(xs[-1] + (2 if rng.randf() < 0.6 else 3))
	var zs := [0]
	for i in bh: zs.append(zs[-1] + (2 if rng.randf() < 0.6 else 3))

	# Trace the outline (blob kept on the right-hand side)
	var nxt := {}
	for c in grid:
		var x: int = c.x
		var z: int = c.y
		if not grid.has(Vector2i(x, z - 1)): nxt[Vector2i(x, z)] = Vector2i(x + 1, z)
		if not grid.has(Vector2i(x + 1, z)): nxt[Vector2i(x + 1, z)] = Vector2i(x + 1, z + 1)
		if not grid.has(Vector2i(x, z + 1)): nxt[Vector2i(x + 1, z + 1)] = Vector2i(x, z + 1)
		if not grid.has(Vector2i(x - 1, z)): nxt[Vector2i(x, z + 1)] = Vector2i(x, z)
	var v0: Vector2i = nxt.keys()[0]
	var verts: Array[Vector2i] = [v0]
	var v: Vector2i = nxt[v0]
	while v != v0:
		verts.append(v)
		v = nxt[v]
		if verts.size() > 400:
			return false

	var path: Array[Vector2i] = []
	for k in verts.size():
		var a := Vector2i(xs[verts[k].x], zs[verts[k].y])
		var bv: Vector2i = verts[(k + 1) % verts.size()]
		var b := Vector2i(xs[bv.x], zs[bv.y])
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var p := a
		while p != b:
			path.append(p)
			p += step
	if path.size() < MIN_TILES or path.size() > MAX_TILES:
		return false
	if rng.randf() < 0.5:
		path.reverse()

	# Pick the finish line on the longest straight
	var n := path.size()
	var straight := []
	for i in n:
		var pa := path[posmod(i - 1, n)] - path[i]
		var pb := path[(i + 1) % n] - path[i]
		straight.append(pa == -pb)
	var best_start := -1
	var best_len := 0
	for i in n:
		if straight[i] and not straight[posmod(i - 1, n)]:
			var l := 0
			while straight[(i + l) % n] and l < n: l += 1
			if l > best_len or (l == best_len and rng.randf() < 0.5):
				best_len = l
				best_start = i
	if best_len < 3:
		return false
	# Reject boring layouts: too few turns, or very long straights
	var turns := 0
	for i in n:
		if not straight[i]: turns += 1
	if turns < MIN_CORNERS:
		return false
	var run := 0
	var max_run := 0
	for i in n * 2:
		if straight[i % n]:
			run += 1
			max_run = maxi(max_run, run)
		else:
			run = 0
	if max_run > MAX_RUN:
		return false
	var finish := (best_start + clampi(best_len / 2, 2, best_len - 1)) % n

	cells.clear()
	for i in n:
		cells.append(path[(finish + i) % n])
	_build_tiles()
	_build_points()
	return true

func _valid(grid: Dictionary, bw: int, bh: int) -> bool:
	# No two blocks touching only at a corner
	for x in range(-1, bw):
		for z in range(-1, bh):
			var a := grid.has(Vector2i(x, z))
			var b := grid.has(Vector2i(x + 1, z))
			var c := grid.has(Vector2i(x, z + 1))
			var d := grid.has(Vector2i(x + 1, z + 1))
			if (a and d and not b and not c) or (b and c and not a and not d):
				return false
	# No holes: every empty cell must reach the outside
	var seen := {}
	var stack := [Vector2i(-1, -1)]
	seen[Vector2i(-1, -1)] = true
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if q.x < -1 or q.y < -1 or q.x > bw or q.y > bh: continue
			if seen.has(q) or grid.has(q): continue
			seen[q] = true
			stack.append(q)
	var empty_total := (bw + 2) * (bh + 2) - grid.size()
	return seen.size() == empty_total

func _build_tiles() -> void:
	var n := cells.size()
	items.resize(n)
	orients.resize(n)
	var minp := cells[0]
	var maxp := cells[0]
	for i in n:
		var c := cells[i]
		minp = Vector2i(mini(minp.x, c.x), mini(minp.y, c.y))
		maxp = Vector2i(maxi(maxp.x, c.x), maxi(maxp.y, c.y))
		var sa := cells[posmod(i - 1, n)] - c
		var sb := cells[(i + 1) % n] - c
		if sa == -sb:
			items[i] = FINISH if i == 0 else STRAIGHT
			orients[i] = ROT_0 if sa.x == 0 else ROT_90
		else:
			items[i] = CORNER
			var has := func(v: Vector2i) -> bool: return sa == v or sb == v
			if has.call(Vector2i(0, 1)) and has.call(Vector2i(-1, 0)): orients[i] = ROT_0
			elif has.call(Vector2i(0, 1)) and has.call(Vector2i(1, 0)): orients[i] = ROT_90
			elif has.call(Vector2i(0, -1)) and has.call(Vector2i(1, 0)): orients[i] = ROT_180
			else: orients[i] = ROT_270
	bounds = Rect2i(minp, maxp - minp + Vector2i.ONE)

	# Ramps on some straights that have straights on both sides
	var last_ramp := -10
	for i in range(3, n - 2):
		if items[i] == STRAIGHT and items[i - 1] == STRAIGHT and items[i + 1] == STRAIGHT and i - last_ramp > 4 and rng.randf() < 0.35:
			items[i] = RAMP
			last_ramp = i

func _build_points() -> void:
	points.clear()
	var n := cells.size()
	for i in n:
		var c := cell_to_world(cells[i])
		var sa := cells[posmod(i - 1, n)] - cells[i]
		var sb := cells[(i + 1) % n] - cells[i]
		var a3 := Vector3(sa.x, 0, sa.y)
		var b3 := Vector3(sb.x, 0, sb.y)
		points.append(c + a3 * TILE * 0.5)          # entry edge
		if items[i] == CORNER:
			var s := a3 + b3                        # towards the inner corner
			points.append(c + s * TILE * 0.5 - s.normalized() * TILE * 0.5)
		else:
			points.append(c)

func _fallback() -> void:
	cells.clear()
	for x in range(0, 6): cells.append(Vector2i(x, 0))
	for z in range(1, 4): cells.append(Vector2i(5, z))
	for x in range(4, -1, -1): cells.append(Vector2i(x, 3))
	for z in range(2, 0, -1): cells.append(Vector2i(0, z))
	# finish at the middle of the first straight
	var rot := 3
	var c2: Array[Vector2i] = []
	for i in cells.size(): c2.append(cells[(i + rot) % cells.size()])
	cells = c2
	_build_tiles()
	_build_points()
