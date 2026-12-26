class_name TownView
extends Control
## A town, seen from above at an angle: your office in the middle, one shop
## for every borrower, and the real layout under them. How the town is doing
## shows: shops grow where loans are kind, and board up where they aren't.

signal tapped(shop: int)

const NEVER_SHOWN := -1
const POP_TIME := 1.3

var town := ""
var chosen := NEVER_SHOWN

var _plan: TownPlan
var _land := Control.new()
var _shops := Control.new()
var _bits: Array = []      # trees: [at, size]
var _pops: Array = []      # {at, text, t, color}
var _t := 0.0
var _pressed := Vector2.INF


static func of(id: String) -> TownView:
	var v := TownView.new()
	v.town = id
	return v


func _ready() -> void:
	clip_contents = true
	for c: Control in [_land, _shops]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_land.draw.connect(_draw_land)
	_shops.draw.connect(_draw_shops)
	resized.connect(_plan_it)
	_plan_it()


func _plan_it() -> void:
	if size.x < 80.0 or size.y < 80.0:
		return
	_plan = TownPlan.make(town, size, int(Vraki.town(town).borrowers))
	_bits.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = town.hash()
	for i in int(size.x * size.y / 1500.0):
		var at := Vector2(dice.randf() * size.x, dice.randf() * size.y)
		var s := dice.randf_range(9.0, 15.0)
		if _free(at):
			_bits.append([at, s])
	_bits.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	_land.queue_redraw()
	_shops.queue_redraw()


## Is there nothing here a tree would stand on?
func _free(at: Vector2) -> bool:
	for s in _plan.spots:
		if absf(s.x - at.x) < 34.0 and at.y > s.y - 46.0 and at.y < s.y + 30.0:
			return false
	for h: Dictionary in _plan.houses:
		if at.distance_to(h.at) < 12.0 + float(h.r):
			return false
	for w: Dictionary in _plan.ways:
		var line: PackedVector2Array = w.points
		for i in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]).distance_to(at) < 9.0:
				return false
	for g: Dictionary in _plan.grounds:
		if g.closed and Geometry2D.is_point_in_polygon(at, g.points):
			return false
		if not g.closed:
			for i in g.points.size() - 1:
				if Geometry2D.get_closest_point_to_segment(at, g.points[i], g.points[i + 1]).distance_to(at) < float(g.width) * 0.5 + 6.0:
					return false
	return true


func _state() -> Dictionary:
	return Game.g.towns.get(town, {}) if Game.playing() else {}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for p: Dictionary in _pops:
		p.t += delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p.t < POP_TIME)
	_shops.queue_redraw()


## A number that floats up from a shop.
func pop(shop: int, text: String, color := Ui.GOLD) -> void:
	if _plan != null and shop + 1 < _plan.spots.size():
		_pops.append({"at": _plan.spots[shop + 1] + Vector2(0, -44), "text": text, "t": 0.0, "color": color})


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_pressed = event.position
	elif _pressed.distance_to(event.position) < 10.0:
		var i := shop_at(event.position)
		if i >= 0:
			tapped.emit(i)


func shop_at(p: Vector2) -> int:
	if _plan == null:
		return -1
	var best := 42.0
	var found := -1
	for i in range(1, _plan.spots.size()):
		var d := p.distance_to(_plan.spots[i] + Vector2(0, -18))
		if d < best:
			best = d
			found = i - 1
	return found


# ---------------------------------------------------------------- drawing

static func fill(on: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	if points.size() > 2 and not Geometry2D.triangulate_polygon(points).is_empty():
		on.draw_colored_polygon(points, color)


func _draw_land() -> void:
	if _plan == null:
		return
	var p := ShopArt.palette(Vraki.town(town))
	_land.draw_rect(Rect2(Vector2.ZERO, size), p.land)
	var half := Vector2(size.x * 0.62, size.y * 0.62)
	fill(_land, PackedVector2Array([size / 2 - Vector2(half.x, 0), size / 2 + Vector2(0, half.y), size / 2 + Vector2(half.x, 0), size / 2 - Vector2(0, half.y)]), (p.land as Color).lightened(0.06))
	for g: Dictionary in _plan.grounds:
		var c: Color = p.water if g.kind in ["water", "river"] else ((p.land as Color).lightened(0.14) if g.kind != "green" else p.land_far)
		if g.closed:
			fill(_land, g.points, c)
			if g.kind in ["water", "river"]:
				_land.draw_polyline(g.points, c.lightened(0.25), 2.0, true)
		elif g.points.size() > 1:
			_land.draw_polyline(g.points, c.lightened(0.25), maxf(4.0, g.width * 0.8 + 3.0), true)
			_land.draw_polyline(g.points, c, maxf(3.0, g.width * 0.8), true)
	for w: Dictionary in _plan.ways:
		if w.points.size() < 2:
			continue
		var c: Color = {"canal": p.water, "bridge": ShopArt.WOOD.lightened(0.2), "dock": ShopArt.WOOD.lightened(0.1), "quay": Color("b7aea0"), "stairs": Color("a59c90")}.get(w.kind, p.road)
		var wide: float = {"main-street": 8.0, "main-road": 8.0, "ring-road": 7.0, "trail": 3.0, "lane": 4.0, "stairs": 4.0, "canal": 7.0}.get(w.kind, 5.0)
		_land.draw_polyline(w.points, c.darkened(0.18), wide + 2.0, true)
		_land.draw_polyline(w.points, c, wide, true)
	for w: Dictionary in _plan.walls:
		if w.points.size() > 1:
			_land.draw_polyline(w.points, Color("6f675f"), 5.0, true)
	var things: Array = _bits.map(func(b: Array) -> Array: return [b[0].y, 0, b])
	for h: Dictionary in _plan.houses:
		things.append([h.at.y, 1, h])
	things.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for t: Array in things:
		if t[1] == 0:
			ShopArt.tree(_land, t[2][0], t[2][1], p)
		else:
			var w := clampf(float(t[2].r) * 1.1, 6.0, 13.0)
			var ruin: bool = "ruin" in t[2].kind
			ShopArt.shadow(_land, t[2].at, w)
			ShopArt.house(_land, t[2].at, w, w * (0.4 if ruin else 0.75), (p.wall as Color).darkened(0.08), (p.roof as Color).lerp(p.land_far, 0.35 if not ruin else 0.8))


func _draw_shops() -> void:
	var t := _state()
	if _plan == null or t.is_empty():
		return
	var p := ShopArt.palette(Vraki.town(town))
	var order := range(_plan.spots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _plan.spots[a].y < _plan.spots[b].y)
	var worn := clampf(float(t.strain) / 50.0, 0.0, 1.0)
	for i: int in order:
		var at := _plan.spots[i]
		if chosen >= 0 and i == chosen + 1:
			var ring := PackedVector2Array()
			for a in 33:
				ring.append(at + Vector2(cos(TAU * a / 32.0) * 30.0, 2.0 + sin(TAU * a / 32.0) * 17.0))
			_shops.draw_polyline(ring, Ui.GOLD, 2.5, true)
		if i == 0:
			ShopArt.office(_shops, at, int(t.level), Ui.lane_color(t.terms), _t)
		elif i - 1 >= (t.shops as Array).size():
			ShopArt.lot(_shops, at)
		else:
			ShopArt.shop(_shops, at, floors(t, i - 1), worn, t.shops[i - 1].s, p, i + town.hash() % 7)
	for i: int in order:
		if i > 0 and i - 1 < (t.shops as Array).size():
			bubble(_shops, _plan.spots[i] + Vector2(0, -36.0 - 12.0 * (floors(t, i - 1) - 1)), t.shops[i - 1], i - 1, _t)
	draw_pops(_shops, _pops)


## Shops grow with the town's trust, one after another.
static func floors(t: Dictionary, i: int) -> int:
	return clampi(1 + int(float(t.loyalty) * 2.4 + (i * 7 % 10) / 10.0 - float(t.strain) / 25.0), 1, 3)


## What a shop wants, over its roof. The world map draws the same ones
## (scripts/map/town_layer.gd).
static func bubble(on: CanvasItem, at: Vector2, s: Dictionary, i: int, time: float) -> void:
	var day := int(Game.g.day)
	match str(s.s):
		"idle":
			on.draw_circle(at, 9.0, Color(Ui.NIGHT, 0.55), true, -1.0, true)
			on.draw_line(at - Vector2(4, 0), at + Vector2(4, 0), Color(1, 1, 1, 0.9), 2.0, true)
			on.draw_line(at - Vector2(0, 4), at + Vector2(0, 4), Color(1, 1, 1, 0.9), 2.0, true)
		"out":
			var left := clampf(float(int(s.d) - day) / float(Lending.eco().loan_days), 0.0, 1.0)
			on.draw_circle(at, 7.0, Color(Ui.NIGHT, 0.6), true, -1.0, true)
			on.draw_arc(at, 6.0, 0, TAU, 24, Color(1, 1, 1, 0.25), 3.0, true)
			on.draw_arc(at, 6.0, -PI / 2, -PI / 2 + TAU * (1.0 - left), 24, Ui.lane_color(s.t), 3.0, true)
		"ready":
			at.y += sin(time * 5.0 + i) * 2.5
			tag(on, at, float(s.o), Ui.PAPER, Ui.INK)
		"late":
			at.x += sin(time * 22.0) * 1.2 if fmod(time + i, 2.2) < 0.35 else 0.0
			tag(on, at, Lending.owed(s, day), Ui.SHARK, Color.WHITE, "!")
		"rival":
			on.draw_line(at + Vector2(0, 10), at + Vector2(0, -8), Color("3a2a44"), 2.0, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(13, -4), at + Vector2(0, 1)]), Color("9a5cc0"))


static func tag(on: CanvasItem, at: Vector2, pearls: float, fill_: Color, ink: Color, mark := "") -> void:
	var f := Ui.font("bold")
	var words := mark + Ui.short(pearls)
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var box := Rect2(at.x - w / 2.0 - 13.0, at.y - 10.0, w + 24.0, 19.0)
	on.draw_style_box(Ui.box(fill_, 9, Ui.NIGHT, 1, 0), box)
	on.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 4, box.end.y - 1), Vector2(at.x + 4, box.end.y - 1), Vector2(at.x, box.end.y + 5)]), fill_)
	BallDot.paint(on, Vector2(box.position.x + 10.0, at.y - 0.5), 5.5, Balls.color(pearls))
	on.draw_string(f, Vector2(box.position.x + 18.0, at.y + 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


## Numbers floating up: {at, text, t (seconds so far), color}.
static func draw_pops(on: CanvasItem, pops: Array) -> void:
	for q: Dictionary in pops:
		var f := Ui.font("bold")
		var w := f.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at: Vector2 = q.at + Vector2(-w / 2.0, -28.0 * ease(q.t / POP_TIME, 0.4))
		var fade := clampf((POP_TIME - q.t) * 2.5, 0.0, 1.0)
		on.draw_string_outline(f, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(Ui.NIGHT, fade))
		on.draw_string(f, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(q.color, fade))
