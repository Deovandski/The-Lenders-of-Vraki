class_name Roads
extends RefCounted
## The way from one town to another, by the world map's own roads and boats: a
## point for every day, because a circle of the road is a day (Lore). A town
## that no road reaches is a walk from the nearest one that has a road.
##
##   var w := Roads.way("forway", "blood")
##   w.points[3]     where somebody is on the third day
##   w.danger        how dangerous it is, 1 to 3, the whole way taken together

## A day off the roads is as long as a usual circle, in the map's pixels.
const DAY := 72.0
const KEEPS := 300

static var _next := {}    # town -> [[other town, days, points, danger], …]
static var _ways := {}


static func _point(id: String) -> Vector2:
	var t := Vraki.town(id)
	return Vector2(float(t.x), float(t.y))


static func _join(a: String, b: String, points: PackedVector2Array, danger: float) -> void:
	_next.get_or_add(a, []).append([b, points.size() - 1, points, danger])
	var back := points.duplicate()
	back.reverse()
	_next.get_or_add(b, []).append([a, points.size() - 1, back, danger])


static func _open() -> void:
	var level := {}
	for road: Dictionary in Db.world("world").get("roads", []):
		var points := PackedVector2Array()
		for p: Array in road.points:
			points.append(Vector2(p[0], p[1]))
		var sum := 0.0
		for d: float in road.get("danger", [2.0]):
			sum += d
		var mean := sum / maxf(1.0, (road.get("danger", [2.0]) as Array).size())
		_join(road.from, road.to, points, mean)
		level[road.from] = mean
		level[road.to] = mean
	# Every group of towns that isn't reached yet is joined where it's nearest.
	var reached := _around("forway")
	while true:
		var best := INF
		var pair: Array = []
		for id: String in Vraki.towns():
			if not reached.has(id):
				for other: String in reached:
					var d := _point(id).distance_squared_to(_point(other)) if not Vraki.town(other).is_empty() else INF
					if d < best:
						best = d
						pair = [other, id]
		if pair.is_empty():
			break
		_join(pair[0], pair[1], straight(_point(pair[0]), _point(pair[1])), float(level.get(pair[0], 2.0)))
		level[pair[1]] = level.get(pair[0], 2.0)
		reached.merge(_around(pair[1]))


static func _around(id: String) -> Dictionary:
	var out := {id: true}
	var left: Array = [id]
	while not left.is_empty():
		for j: Array in _next.get(left.pop_back(), []):
			if not out.has(j[0]):
				out[j[0]] = true
				left.append(j[0])
	return out


## A walk where there's no road, a point a day.
static func straight(a: Vector2, b: Vector2) -> PackedVector2Array:
	var days := maxi(1, ceili(a.distance_to(b) / DAY))
	var out := PackedVector2Array()
	for i in days + 1:
		out.append(a.lerp(b, float(i) / days))
	return out


## {"points", "danger"}: the shortest way, one point a day, the first one
## being the town they leave from.
static func way(from: String, to: String) -> Dictionary:
	if _next.is_empty():
		_open()
	var key := from + ">" + to
	if _ways.has(key):
		return _ways[key]
	var days := {from: 0}
	var came := {}
	var open := {from: true}
	while not open.is_empty():
		var at := ""
		for id: String in open:
			if at == "" or int(days[id]) < int(days[at]):
				at = id
		open.erase(at)
		if at == to:
			break
		for j: Array in _next.get(at, []):
			var d := int(days[at]) + int(j[1])
			if d < int(days.get(j[0], 1 << 30)):
				days[j[0]] = d
				came[j[0]] = [at, j]
				open[j[0]] = true
	var parts: Array = []
	var here := to
	while came.has(here) and here != from:
		parts.push_front(came[here][1])
		here = came[here][0]
	var points := PackedVector2Array([_point(from)])
	var danger := 0.0
	for j: Array in parts:
		points.append_array((j[2] as PackedVector2Array).slice(1))
		danger += float(j[3]) * int(j[1])
	var out := {"points": points, "danger": danger / maxf(1.0, points.size() - 1)}
	if _ways.size() > KEEPS:
		_ways.clear()
	_ways[key] = out
	return out


static func days(from: String, to: String) -> int:
	return (way(from, to).points as PackedVector2Array).size() - 1
