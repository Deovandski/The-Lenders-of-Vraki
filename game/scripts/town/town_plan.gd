class_name TownPlan
extends RefCounted
## Turns a town's layout (world/layouts.json, from Vraki Atlas's drafts) into
## the picture the town screen draws: everything turned to an isometric view
## and fitted to the screen, and a spot for the office and for each shop.
##
## The layouts are still being settled, so nothing depends on what's in one: a
## town with streets but no houses gets its shops along the streets, and a
## town with no layout yet gets them on a plain square.

## A shop's own room on the screen.
const ROOM := Vector2(74, 58)

var grounds: Array = []    # {kind, points, closed, width}
var ways: Array = []
var walls: Array = []
var houses: Array = []     # {at, r, kind}
var spots: PackedVector2Array = []   # the office first
var unit := 1.0            # how many pixels one of the layout's units is


static func iso(p: Vector2) -> Vector2:
	return Vector2(p.x - p.y, (p.x + p.y) * 0.5)


static func make(town: String, view: Vector2, shops: int) -> TownPlan:
	var plan := TownPlan.new()
	var raw: Dictionary = Db.world("layouts").get(town, {})
	var candidates := PackedVector2Array()
	for b: Dictionary in raw.get("buildings", []):
		candidates.append(iso(_middle(b.points)))
	for w: Dictionary in raw.get("ways", []):
		candidates.append_array(_along(w.points))
	var box := Rect2(Vector2(-200, -100), Vector2(400, 200))
	if candidates.size() > 3:
		box = _most_of(candidates)
	elif raw.has("bounds"):
		var b: Array = raw.bounds
		var middle := iso(Vector2(float(b[0]) + float(b[2]), float(b[1]) + float(b[3])) / 2.0)
		var half := (float(b[2]) - float(b[0])) * 0.45
		box = Rect2(middle - Vector2(half, half / 2.0), Vector2(half * 2.0, half))
	var room := view - Vector2(70, 100)
	plan.unit = minf(room.x / maxf(1.0, box.size.x), room.y / maxf(1.0, box.size.y)) * 1.12
	var put := func(p: Vector2) -> Vector2: return (p - box.get_center()) * plan.unit + view / 2.0 + Vector2(0, 22)
	for shape: Dictionary in raw.get("ground", []):
		plan.grounds.append(_shape(shape, put, plan.unit))
	for shape: Dictionary in raw.get("ways", []):
		plan.ways.append(_shape(shape, put, plan.unit))
	for shape: Dictionary in raw.get("walls", []):
		plan.walls.append(_shape(shape, put, plan.unit))
	for b: Dictionary in raw.get("buildings", []):
		var first := Vector2(b.points[0][0], b.points[0][1])
		plan.houses.append({"at": put.call(iso(_middle(b.points))), "r": first.distance_to(_middle(b.points)) * plan.unit, "kind": str(b.kind)})
	var on_screen := PackedVector2Array()
	for c in candidates:
		on_screen.append(put.call(c))
	plan.spots = _spread(on_screen, view, shops + 1)
	# A house where a shop stands would show through it.
	plan.houses = plan.houses.filter(func(h: Dictionary) -> bool:
		return not Array(plan.spots).any(func(s: Vector2) -> bool: return absf(s.x - h.at.x) < 30.0 and absf(s.y - 8.0 - h.at.y) < 26.0))
	plan.houses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.y < b.at.y)
	return plan


static func _middle(points: Array) -> Vector2:
	var sum := Vector2.ZERO
	for p: Array in points:
		sum += Vector2(p[0], p[1])
	return sum / maxf(1.0, points.size())


static func _along(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size():
		var p := Vector2(points[i][0], points[i][1])
		out.append(iso(p))
		if i + 1 < points.size():
			out.append(iso(p.lerp(Vector2(points[i + 1][0], points[i + 1][1]), 0.5)))
	return out


## Where nine tenths of the town is: one road leaving it doesn't make it tiny.
static func _most_of(points: PackedVector2Array) -> Rect2:
	var xs := Array(points).map(func(p: Vector2) -> float: return p.x)
	var ys := Array(points).map(func(p: Vector2) -> float: return p.y)
	xs.sort()
	ys.sort()
	var a := int(points.size() * 0.05)
	var b := points.size() - 1 - a
	return Rect2(xs[a], ys[a], maxf(1.0, xs[b] - xs[a]), maxf(1.0, ys[b] - ys[a]))


static func _shape(shape: Dictionary, put: Callable, scale: float) -> Dictionary:
	var line := PackedVector2Array()
	for p: Array in shape.points:
		var q: Vector2 = put.call(iso(Vector2(p[0], p[1])))
		if line.is_empty() or line[-1].distance_to(q) > 0.6:
			line.append(q)
	if line.size() > 3 and line[0].distance_to(line[-1]) < 0.6:
		line.remove_at(line.size() - 1)
	return {"kind": str(shape.kind), "points": line, "closed": bool(shape.closed), "width": float(shape.get("width", 0.0)) * scale}


## The office goes in the middle, every shop as far from the others as the
## town allows, and then they make room for each other.
static func _spread(from: PackedVector2Array, view: Vector2, n: int) -> PackedVector2Array:
	var least := Vector2(38, 80)
	var most := view - Vector2(38, 22)
	var pool := PackedVector2Array()
	for p in from:
		if p.x > least.x and p.y > least.y and p.x < most.x and p.y < most.y:
			pool.append(p)
	if pool.size() < n * 2:
		var across := maxi(2, int((most.x - least.x) / ROOM.x))
		var down := maxi(2, int((most.y - least.y) / ROOM.y))
		for y in down + 1:
			for x in across + 1:
				pool.append(least + Vector2((most.x - least.x) * x / across, (most.y - least.y) * y / down))
	var out := PackedVector2Array()
	var middle := (least + most) / 2.0
	var best := pool[0]
	for p in pool:
		if p.distance_to(middle) < best.distance_to(middle):
			best = p
	out.append(best)
	while out.size() < n:
		var far := -1.0
		for p in pool:
			var d := INF
			for o in out:
				d = minf(d, ((p - o) / ROOM).length())
			d = minf(d, 1.6) - p.distance_to(middle) / 4000.0
			if d > far:
				far = d
				best = p
		out.append(best)
	for turn in 60:
		for i in n:
			for j in range(i + 1, n):
				var gap := (out[j] - out[i]) / ROOM
				if gap.length() < 1.0:
					var way := gap.normalized() if gap.length() > 0.001 else Vector2(1, 0).rotated(i * 2.4 + j)
					var push := way * (1.0 - gap.length()) * 0.5 * ROOM
					out[i] = (out[i] - push).clamp(least, most)
					out[j] = (out[j] + push).clamp(least, most)
	return out
