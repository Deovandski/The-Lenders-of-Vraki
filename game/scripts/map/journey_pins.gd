class_name JourneyPins
extends RefCounted
## Adventurers with the house's money on the world map: a small figure in the
## colour of their rank, walking the roads there and back, with the way they
## take as a line of dots. Whoever looks for somebody who disappeared walks
## too, in gold, and a question mark stands where somebody was last seen.
##
## MapView calls draw() with its pins and at() with a press. Close to a town
## they fade, as the roads do.

const FADES := Vector2(1.4, 2.4)
const NAMES := 0.7
const REACH := 16.0
## Closer than NAMES, their face walks there.
const FACE := 30.0


## [[n, where on the map, color, sign or "", name, way], …]
static func all(g: Dictionary) -> Array:
	var out: Array = []
	var adv: Dictionary = g.get("adv", {})
	var today := Game.today()
	for e: Dictionary in adv.get("out", []):
		if e.s != "rest":
			out.append([int(e.n), Adventurers.spot(e, today), Balls.COLORS.get(e.rank, Ui.PAPER), "", e, Adventurers.way(e)])
	for m: Dictionary in adv.get("gone", []):
		if m.s == "missing" and m.kind == "adv":
			out.append([int(m.n), Roads._point(m.seen) + Vector2(14, -14), Ui.BAD, "?", m, PackedVector2Array()])
		elif m.s == "hunt" and m.q.s != "wait":
			out.append([int(m.n), Quests.hunter_spot(m, today), Ui.GOLD, "eye", m.q, Roads.way(m.town, m.q.to).points])
	return out


static func seen(k: float) -> float:
	return 1.0 - smoothstep(FADES.x, FADES.y, k)


static func draw(map: MapView, on: CanvasItem, g: Dictionary, k: float, t: float) -> void:
	var there := seen(k)
	if there <= 0.0:
		return
	var view := Rect2(Vector2.ZERO, map.size).grow(20.0)
	var walkers := all(g)
	for w: Array in walkers:
		var last := Vector2.INF
		for p: Vector2 in w[5]:
			var at := map.to_screen(p)
			if view.has_point(at) and at.distance_to(last) > 7.0:
				on.draw_circle(at, 3.0, Color(Ui.NIGHT, 0.55 * there), true, -1.0, true)
				on.draw_circle(at, 1.9, Color(w[2], 0.95 * there), true, -1.0, true)
				last = at
	for w: Array in walkers:
		var at := map.to_screen(w[1])
		if not view.has_point(at):
			continue
		if w[3] == "?":
			var f := Ui.font("bold")
			on.draw_circle(at, 9.0, Color(Ui.NIGHT, 0.9 * there), true, -1.0, true)
			on.draw_arc(at, 8.0, 0, TAU, 24, Color(w[2], there), 1.5, true)
			on.draw_string(f, at + Vector2(-f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2.0, 4.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(w[2], there))
		else:
			# A little hop while they walk.
			var hop := absf(sin(t * 5.0 + w[0])) * 1.6 if not Game.paused else 0.0
			var all_ := People.of(w[4].region) if k > NAMES and int(w[4].who) >= 0 else null
			if all_ != null and Face.draw_on(on, all_, int(w[4].who), at - Vector2(0, 6.0 + hop), FACE, Color(w[2]), there):
				_name(on, at + Vector2(0, 26), all_.called(int(w[4].who), VrakiDate.year(int(g.day))), Color(Color.WHITE, there))
				continue
			on.draw_circle(at + Vector2(0, 1), 9.0, Color(Ui.NIGHT, 0.88 * there), true, -1.0, true)
			on.draw_arc(at + Vector2(0, 1), 8.6, 0, TAU, 24, Color(w[2], 0.9 * there), 1.5, true)
			Glyph.paint(on, "person" if w[3] == "" else w[3], at - Vector2(0, hop - 0.5), 11.0, Color(w[2], there))
		if k > NAMES and int(w[4].who) >= 0:
			var people := People.of(w[4].region)
			if people != null:
				_name(on, at + Vector2(0, 21), people.called(int(w[4].who), VrakiDate.year(int(g.day))), Color(Color.WHITE, there))


static func _name(on: CanvasItem, at: Vector2, words: String, color: Color) -> void:
	var f := Ui.font("bold")
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	on.draw_string_outline(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 5, Color(Ui.NIGHT, 0.9 * color.a))
	on.draw_string(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)


## Who is under a finger: their number, or -1.
static func at(map: MapView, g: Dictionary, k: float, spot: Vector2) -> int:
	if seen(k) < 0.3:
		return -1
	var best := REACH
	var out := -1
	for w: Array in all(g):
		var d := map.to_screen(w[1]).distance_to(spot)
		if d < best:
			best = d
			out = w[0]
	return out


## Where somebody is, by their number. INF when they aren't on the map.
static func where(g: Dictionary, n: int) -> Vector2:
	for w: Array in all(g):
		if w[0] == n:
			return w[1]
	return Vector2.INF
