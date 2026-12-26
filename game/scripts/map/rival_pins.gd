class_name RivalPins
extends RefCounted
## The rival sharks on the map: a small portrait beside the town they live in,
## framed by what they think of the house. The map's "Rivals" button adds the
## towns each of them lends in, and the lines between them.

const PX := 34.0
const FAR := 26.0


static func _px(map: MapView) -> float:
	return lerpf(FAR, PX, smoothstep(0.3, 0.7, map._k))


## Where each one's face goes: [[id, middle], …]. Beside the pin, and next to
## each other where two share a town.
static func _faces(map: MapView) -> Array:
	var g := Game.g
	var px := _px(map)
	var view := Rect2(Vector2.ZERO, map.size).grow(px)
	var taken := {}
	var out: Array = []
	for id: String in Rivals.alive(g):
		var home := str(Rivals.shark(id).home)
		var at := map.to_screen(map.pin(Vraki.town(home))) + Vector2(px * 0.5 + 13.0, -px * 0.5 - 7.0)
		at.x += int(taken.get(home, 0)) * (px + 4.0)
		taken[home] = int(taken.get(home, 0)) + 1
		if view.has_point(at):
			out.append([id, at])
	return out


static func draw(map: MapView, on: CanvasItem) -> void:
	if map.overlay != "rivals" and map._k < 0.3:
		return
	# An office where somebody's trouble sits.
	var g := Game.g
	for town: String in Rivals.of(g).trouble:
		if g.towns.has(town):
			var at := map.to_screen(map.pin(Vraki.town(town))) + Vector2(0, -24.0 if map._open(town) else -20.0)
			on.draw_circle(at, 10.0, Ui.NIGHT, true, -1.0, true)
			Glyph.paint(on, "warning", at, 15.0, Ui.BAD)
	for f: Array in _faces(map):
		RivalFace.paint(on, f[0], f[1], _px(map))


## Every town they lend in, in their colour, and how they get on.
static func draw_ground(map: MapView, on: CanvasItem) -> void:
	var g := Game.g
	var homes := {}
	for id: String in Rivals.alive(g):
		homes[id] = map.to_screen(map.pin(Vraki.town(Rivals.shark(id).home)))
		for t: String in Rivals.towns(g, id):
			var at := map.to_screen(map.pin(Vraki.town(t)))
			on.draw_line(homes[id], at, Color(Rivals.color(id), 0.55), 2.0, true)
			on.draw_circle(at, 15.0 + 9.0 * minf(map._k, 1.0), Color(Rivals.color(id), 0.4), true, -1.0, true)
	var ids := homes.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var t := Rivals.tie(g, ids[i], ids[j])
			if absf(t) >= float(Rivals.rules().ties.friends_from):
				RivalWeb.line(on, homes[ids[i]], homes[ids[j]], t, 0.8)


## Whose face is under a finger, or "".
static func at(map: MapView, spot: Vector2) -> String:
	if map.overlay != "rivals" and map._k < 0.3:
		return ""
	var px := _px(map)
	for f: Array in _faces(map):
		if Rect2((f[1] as Vector2) - Vector2(px, px) / 2.0, Vector2(px, px)).grow(3.0).has_point(spot):
			return f[0]
	return ""
