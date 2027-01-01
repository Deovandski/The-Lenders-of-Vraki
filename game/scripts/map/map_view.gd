class_name MapView
extends Control
## The world map: drag, pinch, wheel, tap a town. The picture, the zones, the
## towns and the roads all come from world/ (tools/world.ts); nothing about
## where things are is written here.
##
## Over it lie the pins, drawn at the screen's own size, and one overlay at a
## time: how angry each region is, or whose ground it is this year.
##
## Zooming in, the towns come into view as they look from above, and closest
## the office and the shops stand in them and can be tapped (TownLayer). The
## pins are for everything further out.

signal picked(town: String)
signal shop_picked(town: String, shop: int)
signal rival_picked(id: String)
signal traveller_picked(n: int)

const OVERLAYS := ["none", "ire", "factions", "rivals", "influence"]
## How close the map itself goes. Where a town is on the screen, it goes as
## close as the town's picture allows.
const NEAREST_ZOOM := 1.6
const FLIGHT := 0.55
## How dark the focus shadow is: from afar, where the seasons should still show,
## and in a town, where there's most to look past.
const SHADOW := Vector2(0.4, 0.55)
const REACH := 30.0
## Room around the office and the shops when a town is gone into: for the signs
## over the roofs, and a little at the other sides.
const ROOM_ABOVE := 30.0
const ROOM := 6.0
## Around a town's name: to the side of the screen, and for the weather's sign.
const EDGE := 3.0
const SIGN := 26.0

var overlay := "none"
var chosen := ""
## Asks which shop of the chosen town the page is about, or -1.
var chosen_shop := func() -> int: return -1
## How much of the view a panel covers on the right and at the bottom.
var covered := Vector2.ZERO

var _world: Vector2
var _k := 0.0
var _at := Vector2.ZERO   # the world point in the middle of the view
var _ground := Control.new()
var _picture := SeasonMap.new()
var _shadow := ColorRect.new()
var _zones := TextureRect.new()
var _pins := Control.new()
var _towns := TownLayer.new()
var _flight := {}         # {at, k, to_at, to_k, t}
var _pops: Array = []     # {town, shop, text, t, color}
var _touches := {}
var _drag := Vector2.INF
var _moved := 0.0
var _speed := Vector2.ZERO
var _t := 0.0
var _shown_year := -1


func _ready() -> void:
	clip_contents = true
	var size_: Variant = Db.world("world").get("size", 4000)
	_world = Vector2(float(size_[0]), float(size_[1])) if size_ is Array else Vector2(float(size_), float(size_) / 2.0)
	add_child(_ground)
	_ground.mouse_filter = MOUSE_FILTER_IGNORE
	_fill(_picture)
	_ground.add_child(_towns)
	# Over the pictures, and under everything the game puts on them.
	_ground.add_child(_shadow)
	_shadow.size = _world
	_shadow.color = Ui.NIGHT
	_shadow.mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group("map")
	show_focus(focused())
	_zones.texture = load("res://world/zones.png")
	_fill(_zones)
	_zones.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zones.gdshader")
	_zones.material = m
	_zones.visible = false
	add_child(_pins)
	_pins.mouse_filter = MOUSE_FILTER_IGNORE
	_pins.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pins.draw.connect(_draw_pins)
	resized.connect(func() -> void: look(_at, _k))
	Game.changed.connect(refresh)
	Game.day_passed.connect(func() -> void:
		if VrakiDate.year(int(Game.g.day)) != _shown_year:
			refresh()
		else:
			_sky())
	if _k == 0.0:
		_at = _world / 2.0
	if Game.playing():
		_sky()


func _fill(t: TextureRect) -> void:
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = _world
	t.mouse_filter = MOUSE_FILTER_IGNORE
	_ground.add_child(t)


# ---------------------------------------------------------------- looking

func least_zoom() -> float:
	return maxf(size.x / _world.x, size.y / _world.y)


func look(at: Vector2, zoom: float) -> void:
	_k = clampf(zoom, least_zoom(), maxf(nearest_zoom(at), minf(_k, zoom)))
	var half := size / 2.0 / _k
	# A panel over the map lets the edge come further in.
	_at = at.clamp(half, _world - half + covered / _k)
	_ground.scale = Vector2(_k, _k)
	_ground.position = size / 2.0 - _at * _k
	_towns.look(Rect2(_at - half, half * 2.0), _k)
	_shadow.modulate.a = lerpf(SHADOW.x, SHADOW.y, smoothstep(TownLayer.SHOWS.city.x, TownLayer.SHOWS.city.y, _k))
	_pins.queue_redraw()


## How close one can get here: closer where a town can be seen.
func nearest_zoom(at: Vector2) -> float:
	var most := NEAREST_ZOOM
	var half := size / 2.0 / maxf(_k, 0.01)
	var part := Rect2(at - half, half * 2.0)
	for id: String in Vraki.towns():
		if _towns.has(id):
			var a := _towns.area(id)
			if a.grow(-a.size.y * 0.15).intersects(part):
				most = maxf(most, _towns.nearest(id))
	return most


func go_to(town: String, zoom := 0.0) -> void:
	_flight = {}
	# It's all around already.
	if _open(town) and _towns.area(town).has_point(_at):
		return
	# From inside one town to inside the next.
	var k := maxf(_k, zoom)
	if _towns.has(town) and _inside():
		k = _towns.filling(town, size)
	var at := _town_at(town, k) + covered / 2.0 / maxf(k, 0.01)
	_k = k
	look(at, k)


## Is there a town around the middle of the view, close enough to see its shops?
func _inside() -> bool:
	return _towns.order().any(func(id: String) -> bool: return _towns.open(id) > 0.5 and _towns.area(id).has_point(_at))


## The point to look at for a town: its pin from afar, its picture close up.
func _town_at(town: String, k: float) -> Vector2:
	var t := Vraki.town(town)
	var point := Vector2(t.x, t.y)
	if not _towns.has(town):
		return point
	return point if _towns.wide(town, k) < TownLayer.OPENS.x else _towns.middle(town)


## Where a town's pin is on the map: inside the town, where the office is or
## would be.
func pin(t: Dictionary) -> Vector2:
	return _towns.spot(t.id, 0) if _open(t.id) else Vector2(t.x, t.y)


## How to look at a town from inside: it fills the view, and the house's office
## and shops there are all in sight. Where they don't fit, the shops are, and
## where those don't either, as many as a thumb can still tell apart. {at, k}.
func _framing(town: String) -> Dictionary:
	if not _towns.has(town):
		return {"at": _town_at(town, NEAREST_ZOOM), "k": NEAREST_ZOOM}
	var k := maxf(_towns.filling(town, size), _towns.least(town))
	var middle := _town_at(town, k)
	var room := size - Vector2(ROOM * 2.0, ROOM_ABOVE + ROOM)
	var stands := _stands(town)
	# As near to the middle of the town as leaves them in sight.
	for which: Array in stands:
		var all := _towns.ground(town, which)
		var fits := minf(k, minf(room.x / all.size.x, room.y / all.size.y))
		if fits < _towns.least(town):
			continue
		var from := all.end + (Vector2(ROOM, ROOM) - size / 2.0) / fits
		var to := all.position + (size / 2.0 - Vector2(ROOM, ROOM_ABOVE)) / fits
		return {"at": middle.clamp(from, to.max(from)), "k": fits}
	if stands.is_empty():
		return {"at": middle, "k": k}
	var close := maxf(_towns.least(town), _towns.nearest(town) * TownLayer.DOT_INSIDE / TownLayer.DOT)
	return {"at": middle, "k": minf(k, close)}


## What should be in sight in a town: the office with the shops that are open,
## or else those shops. Nothing where the house has no office.
func _stands(town: String) -> Array:
	if not Game.g.towns.has(town):
		return []
	var shops := range(1, mini((Game.g.towns[town].shops as Array).size(), (_towns._views[town].spots as Array).size() - 1) + 1)
	return [[0] + shops, shops] if not shops.is_empty() else [[0]]


## Glides into a town until it fills the view.
func fly_to(town: String) -> void:
	if _open(town) and _towns.area(town).has_point(_at) and _flight.is_empty():
		return
	var to := _framing(town)
	fly(to.at, to.k)


## The map got shorter over a town: what the house has there comes back into
## sight.
func settle(town: String) -> void:
	if not _open(town) or not _towns.area(town).has_point(_at) or not _flight.is_empty() or not Game.g.towns.has(town):
		return
	var seen := Rect2(to_world(Vector2(ROOM, ROOM_ABOVE)), (size - Vector2(ROOM * 2.0, ROOM_ABOVE + ROOM)) / _k)
	if not seen.grow(1.0 / _k).encloses(_towns.ground(town, _stands(town)[0])):
		var to := _framing(town)
		fly(to.at, to.k)


## The same, at once.
func enter(town: String) -> void:
	fly_to(town)
	if not _flight.is_empty():
		_flight.t = 1000.0
		_fly_on(0.0)


## Where a shop stands in the view, with the sign over its roof. Empty while
## its town isn't open.
func shop_at(town: String, shop: int) -> Rect2:
	if not _open(town) or not Game.g.towns.has(town):
		return Rect2()
	var foot := to_screen(_towns.spot(town, shop + 1))
	var top := _towns.bubble_at(town, Game.g.towns[town], shop, to_screen) - Vector2(0, 12)
	var wide := maxf(26.0 * _towns.dot(town), 44.0)
	return Rect2(foot.x - wide / 2.0, top.y, wide, foot.y - top.y + 4.0)


## Back into sight, when the page that opened for a shop covered it.
func bring(town: String, shop: int) -> void:
	var at := _towns.spot(town, shop + 1)
	if not Rect2(Vector2.ZERO, size).grow(-40.0).has_point(to_screen(at)):
		fly(at, _k)


## To a place far away it goes up, over and down again.
func fly(at: Vector2, k: float) -> void:
	_speed = Vector2.ZERO
	var to := maxf(k, least_zoom())
	var far := maxf(0.0, _at.distance_to(at) * minf(_k, to) / maxf(size.length(), 1.0) - 0.8)
	_flight = {"at": _at, "k": _k, "to_at": at, "to_k": to, "t": 0.0, "far": far, "time": FLIGHT * (1.0 if far == 0.0 else 1.7)}
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		_flight.t = 1000.0


func _open(town: String) -> bool:
	return _towns.open(town) > 0.5


## One step closer or further away, for the buttons over the map. Close to a
## town, a step closer goes into it.
func step(closer: bool) -> void:
	var from: Dictionary = {"at": _at, "k": _k} if _flight.is_empty() else {"at": _flight.to_at, "k": _flight.to_k}
	if not closer:
		fly(from.at, maxf(least_zoom(), float(from.k) / 2.0))
		return
	var k := float(from.k) * 2.0
	var near := _nearest_town(from.at, size.length() * 0.35 / float(from.k))
	if near == "" or k < TownLayer.SHOWS.city.y:
		fly(from.at, minf(k, maxf(NEAREST_ZOOM, float(from.k))))
	elif _towns.wide(near, k) > TownLayer.OPENS.y * 0.8 and float(from.k) < float(_framing(near).k) * 0.95:
		fly_to(near)
	else:
		k = minf(k, _towns.nearest(near))
		fly(from.at if _towns.area(near).has_point(from.at) else _town_at(near, k), k)


## The chosen town if it's near enough, or the nearest one with a picture.
func _nearest_town(at: Vector2, reach: float) -> String:
	var best := reach
	var found := ""
	for id: String in Vraki.towns():
		if not _towns.has(id):
			continue
		var d := maxf(0.0, at.distance_to(_towns.area(id).get_center()) - _towns.area(id).size.y / 2.0)
		if id == chosen and d < reach:
			return id
		if Game.g.towns.has(id):
			d *= 0.6
		# A village inside a city's picture goes before the city.
		if d < best or (d == best and found != "" and _towns.area(id).size.x < _towns.area(found).size.x):
			best = d
			found = id
	return found


## A number that floats up from a shop.
func pop(town: String, shop: int, text: String, color := Ui.GOLD) -> void:
	_pops.append({"town": town, "shop": shop, "text": text, "t": 0.0, "color": color})


func show_overlay(which: String) -> void:
	overlay = which
	refresh()


func to_screen(p: Vector2) -> Vector2:
	return size / 2.0 + (p - _at) * _k


func to_world(p: Vector2) -> Vector2:
	return _at + (p - size / 2.0) / _k


func _process(delta: float) -> void:
	_t += delta
	if not _flight.is_empty():
		_fly_on(delta)
	elif _drag == Vector2.INF and _speed.length() > 8.0:
		look(_at - _speed * delta / _k, _k)
		_speed *= exp(-5.0 * delta)
	elif _drag == Vector2.INF and _touches.is_empty() and _k > nearest_zoom(_at) * 1.001:
		# The town went out of sight: back up, until the map is sharp again.
		look(_at, maxf(nearest_zoom(_at), _k * exp(-4.0 * delta)))
	for p: Dictionary in _pops:
		p.t += delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p.t < ShopSigns.POP_TIME)
	if is_visible_in_tree() and Game.playing():
		_towns.rain(delta)
		_pins.queue_redraw()


func _fly_on(delta: float) -> void:
	var f := _flight
	f.t += delta
	var e := smoothstep(0.0, 1.0, minf(1.0, f.t / f.time))
	var k: float = exp(lerpf(log(f.k), log(f.to_k), e)) / (1.0 + f.far * sin(PI * e))
	k = maxf(k, least_zoom())
	# Evenly over the screen, not over the map: the town stays in sight.
	var gone := e
	if f.far == 0.0 and absf(f.to_k / f.k - 1.0) > 0.01:
		gone = 1.0 - (1.0 / k - 1.0 / f.to_k) / (1.0 / f.k - 1.0 / f.to_k)
	_k = k
	# What's flown over isn't worth fetching.
	_towns.passing = f.far > 0.0 and e < 0.8
	look((f.at as Vector2).lerp(f.to_at, gone), k)
	if f.t >= f.time:
		_flight = {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventMagnifyGesture or event is InputEventPanGesture:
		_flight = {}
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() > 1:
			_moved = 1000.0
	elif event is InputEventScreenDrag:
		if _touches.size() == 2 and _touches.has(event.index):
			var other: Vector2 = _touches[_touches.keys().filter(func(i: int) -> bool: return i != event.index)[0]]
			var before: float = maxf(1.0, other.distance_to(_touches[event.index]))
			zoom_at((other + event.position) / 2.0, event.position.distance_to(other) / before)
		_touches[event.index] = event.position
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, event.factor)
	elif event is InputEventPanGesture:
		look(_at + event.delta * 12.0 / _k, _k)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_at(event.position, 1.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_at(event.position, 1.0 / 1.12)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = event.position
				_moved = 0.0
				_speed = Vector2.ZERO
				if event.double_click and _under(event.position).is_empty():
					_moved = 1000.0
					var k := minf(_k * 2.2, nearest_zoom(to_world(event.position)))
					fly(to_world(event.position), maxf(_k, k))
			else:
				_drag = Vector2.INF
				if _moved < 10.0:
					_tap(event.position)
	elif event is InputEventMouseMotion and _drag != Vector2.INF and _touches.size() < 2:
		var by: Vector2 = event.position - _drag
		_drag = event.position
		_moved += by.length()
		_speed = _speed.lerp(event.velocity, 0.4) if _moved > 10.0 else Vector2.ZERO
		look(_at - by / _k, _k)


func zoom_at(spot: Vector2, times: float) -> void:
	var held := to_world(spot)
	_speed = Vector2.ZERO
	_flight = {}
	look(_at, _k * times)
	look(_at + held - to_world(spot), _k)


func _tap(spot: Vector2) -> void:
	var who := JourneyPins.at(self, Game.g, _k, spot)
	if who >= 0:
		traveller_picked.emit(who)
		return
	var rival := RivalPins.at(self, spot)
	if rival != "":
		rival_picked.emit(rival)
		return
	var what := _under(spot)
	if what.is_empty():
		return
	if what[1] >= 0:
		shop_picked.emit(what[0], what[1])
	else:
		picked.emit(what[0])


## What's under a finger: [town, shop], with shop -1 for the town itself.
func _under(spot: Vector2) -> Array:
	var stands := _towns.hit(spot, Game.g.towns, to_screen)
	if not stands.is_empty():
		return stands
	var best := REACH
	var id := ""
	for t: Dictionary in Vraki.towns().values():
		if Game.g.towns.has(t.id) and _open(t.id):
			continue
		var d := to_screen(pin(t)).distance_to(spot)
		# Your own offices win a close call.
		if Game.g.towns.has(t.id):
			d -= 8.0
		if d < best:
			best = d
			id = t.id
	if id == "":
		# The town's picture itself, until its shops can be tapped.
		for t: String in _towns.order():
			if _towns.seen(t) > 0.5 and _towns.open(t) < 0.5 and _towns.area(t).grow(-_towns.area(t).size.y * 0.15).has_point(to_world(spot)):
				id = t
	return [] if id == "" else [id, -1]


# ---------------------------------------------------------------- the focus shadow

## Whether the pictures lie in a shadow, so that what the game puts on them
## stands out (Deovandski, 2026-12-31). A setting of the device, on until
## somebody turns it off.
static func focused() -> bool:
	return bool(Saves.settings().get("focus", true))


## Every map on the screen follows: Settings lies over the game.
static func set_focus(tree: SceneTree, on: bool) -> void:
	Saves.set_setting("focus", on)
	tree.call_group("map", "show_focus", on)


func show_focus(on: bool) -> void:
	_shadow.visible = on


# ---------------------------------------------------------------- the overlay

func refresh() -> void:
	if not Game.playing():
		return
	_shown_year = VrakiDate.year(int(Game.g.day))
	_sky()
	_zones.visible = not overlay in ["none", "rivals"]
	if _zones.visible:
		var colors := PackedVector4Array()
		for z: Dictionary in Db.world("world").zones:
			var c := zone_color(Game.g, z, overlay)
			colors.append(Vector4(c.r, c.g, c.b, c.a))
		while colors.size() < 64:
			colors.append(Vector4.ZERO)
		(_zones.material as ShaderMaterial).set_shader_parameter("colors", colors)
	_pins.queue_redraw()


## The season on the map and in the towns, and which day's weather the signs
## show.
func _sky() -> void:
	var day := int(Game.g.day)
	_picture.show_day(day)
	_towns.show_season(Skies.season(day))
	Skies.look(day, 1.0 / maxf(Game.speed, 0.01))


static func zone_color(g: Dictionary, z: Dictionary, which: String) -> Color:
	if which == "ire":
		if (z.economy as Array).is_empty():
			return Color.TRANSPARENT
		return Color(ire_color(Forway.ire(g, z.economy[0])), 0.42)
	if which == "influence":
		var points := 0.0 if (z.economy as Array).is_empty() else Influence.of(g, z.economy[0])
		return Color(CourtsCard.color(points), 0.12 + 0.45 * points / 100.0) if points >= 1.0 else Color.TRANSPARENT
	var here := Rivals.holders(g, str(z.id))
	if here.is_empty():
		return Color.TRANSPARENT
	return Color(Color(str(Vraki.faction(here[0][0]).get("color", "#888888"))), 0.32 + 0.13 * float(here[0][1]))


static func ire_color(ire: float) -> Color:
	if ire < 50.0:
		return Color("4fae6a").lerp(Color("e8b23f"), ire / 50.0)
	return Color("e8b23f").lerp(Color("d8372f"), (ire - 50.0) / 50.0)


# ---------------------------------------------------------------- the pins

func _draw_pins() -> void:
	var g := Game.g
	if g.is_empty() or _k <= 0.0:
		return
	var view := Rect2(Vector2.ZERO, size).grow(40.0)
	_draw_roads(g, view)
	if overlay == "factions":
		_draw_factions(g, view)
	elif overlay == "rivals":
		RivalPins.draw_ground(self, _pins)
	var names := _k > 0.42
	for t: Dictionary in Vraki.towns().values():
		var at := to_screen(pin(t))
		if g.towns.has(t.id) or not view.has_point(at):
			continue
		var r := 6.5 if t.kind == "kingdom" else (5.5 if t.kind == "city" else 4.0)
		_pins.draw_circle(at, r + 1.5, Color(Ui.NIGHT, 0.75), true, -1.0, true)
		_pins.draw_circle(at, r, Ui.PAPER if t.lends else Ui.DIM, true, -1.0, true)
		if (names and t.kind != "village") or _k > 0.7 or t.kind == "kingdom" or t.id == chosen:
			_name(at + Vector2(0, r + 11), Words.named(t.name), 12, Ui.INK_LIGHT)
	for id: String in g.towns:
		var t := Vraki.town(id)
		var at := to_screen(Vector2(t.x, t.y))
		if _towns.open(id) <= 0.5 and view.has_point(at):
			_office(g, id, t, at, names)
	for id: String in _towns.order():
		if g.towns.has(id) and _towns.open(id) > 0.0:
			_towns.draw_town(_pins, id, g.towns[id], to_screen, chosen_shop.call() if id == chosen else -1, _t)
	_towns.draw_rain(_pins, to_screen, view)
	for id: String in _towns.order():
		if g.towns.has(id) and _towns.open(id) > 0.0:
			_towns.draw_signs(_pins, id, g.towns[id], to_screen, int(g.day), _t)
			if _towns.open(id) > 0.5:
				_plate(_towns.name_at(id, g.towns[id], to_screen), id)
	if overlay == "none":
		_draw_weather(g, view)
	RivalPins.draw(self, _pins)
	JourneyPins.draw(self, _pins, g, _k, _t)
	_draw_pops(g)
	if chosen != "" and not Vraki.town(chosen).is_empty():
		var t := Vraki.town(chosen)
		if not (g.towns.has(chosen) and _open(chosen)):
			_pins.draw_arc(to_screen(pin(t)), 17.0 + sin(_t * 4.0) * 1.5, 0, TAU, 40, Ui.GOLD, 2.5, true)


func _draw_pops(g: Dictionary) -> void:
	var here: Array = _pops.filter(func(p: Dictionary) -> bool: return g.towns.has(p.town) and _towns.open(p.town) > 0.5)
	ShopSigns.draw_pops(_pins, here.map(func(p: Dictionary) -> Dictionary: return p.merged({"at": _towns.bubble_at(p.town, g.towns[p.town], p.shop, to_screen) - Vector2(0, 8)})))


func _office(g: Dictionary, id: String, t: Dictionary, at: Vector2, names: bool) -> void:
	var town: Dictionary = g.towns[id]
	var ready_ := 0
	var late := 0
	for s: Dictionary in town.shops:
		if s.s == "ready":
			ready_ += 1
		elif s.s == "late":
			late += 1
	var r := _office_size(town)
	var roof := Ui.lane_color(town.terms)
	_pins.draw_circle(at, r + 3.0, Color(Ui.NIGHT, 0.85), true, -1.0, true)
	_pins.draw_circle(at, r + 1.5, Ui.GOLD, true, -1.0, true)
	_pins.draw_circle(at, r, Ui.ROOM, true, -1.0, true)
	var w := r * 0.55
	_pins.draw_rect(Rect2(at.x - w, at.y - w * 0.1, w * 2.0, w * 1.1), Ui.PAPER)
	_pins.draw_colored_polygon(PackedVector2Array([at + Vector2(-w * 1.35, 0), at + Vector2(0, -w * 1.25), at + Vector2(w * 1.35, 0)]), roof)
	if float(town.strain) >= float(Lending.eco().strain.worries_at):
		_pins.draw_arc(at, r + 5.0, -PI / 2, -PI / 2 + TAU * float(town.strain) / 50.0, 32, Ui.BAD, 2.5, true)
	if ready_ > 0:
		_badge(at + Vector2(r + 1, -r - 1), ready_, Ui.GOLD, Ui.INK)
	if late > 0:
		_badge(at + Vector2(-r - 1, -r - 1), late, Ui.SHARK, Color.WHITE)
	if names or id == chosen or g.towns.size() < 6:
		_name(at + Vector2(0, r + 14), Words.named(t.name), 13, Color.WHITE)


static func _office_size(town: Dictionary) -> float:
	return 9.0 + minf(4.0, int(town.level) / 10.0)


func _badge(at: Vector2, n: int, fill: Color, ink: Color) -> void:
	badge(_pins, at, n, fill, ink)


## A small round number, on the map or on a button.
static func badge(on: CanvasItem, at: Vector2, n: int, fill: Color, ink: Color) -> void:
	on.draw_circle(at, 8.0, Ui.NIGHT, true, -1.0, true)
	on.draw_circle(at, 7.0, fill, true, -1.0, true)
	var words := str(n)
	var w := Ui.font("bold").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	on.draw_string(Ui.font("bold"), at + Vector2(-w / 2.0, 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)


func _name(at: Vector2, words: String, px: int, color: Color) -> void:
	var f := Ui.font("bold")
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_pins.draw_string_outline(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(Ui.NIGHT, 0.9))
	_pins.draw_string(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## The name of the town one is in, over its office.
func _plate(at: Vector2, town: String) -> void:
	var now := Skies.of(town)
	var r := _plate_box(at, town, not now.is_empty())
	if not now.is_empty():
		Skies.sky().chip(_pins, now.kind, r.position + Vector2(-13.0, 10.0))
	_pins.draw_style_box(Ui.box(Color(Ui.NIGHT, 0.88), 5, Ui.GOLD, 1, 0), r)
	_pins.draw_string(Ui.font("bold"), r.position + Vector2(7.0, 15.0), Vraki.town_name(town), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


## Where that name goes, with its bottom in the middle at `at`. By the side of
## the screen it moves over to stay whole, but never off its office. `weather`
## leaves room for the sign on its left.
func _plate_box(at: Vector2, town: String, weather: bool) -> Rect2:
	var wide := Ui.font("bold").get_string_size(Vraki.town_name(town), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14.0
	var left := at.x - wide / 2.0
	var least := EDGE + (SIGN if weather else 0.0)
	var whole := clampf(left, least, maxf(least, size.x - EDGE - wide))
	return Rect2(clampf(whole, left - wide / 2.0, left + wide / 2.0), at.y - 20.0, wide, 20.0)


## The weather over every city and kingdom: a sign, and nothing that moves
## (Deovandski, 2026-12-27). A town one is in has it beside its name.
func _draw_weather(g: Dictionary, view: Rect2) -> void:
	if Skies.sky() == null:
		return
	for t: Dictionary in Vraki.towns().values():
		if t.kind == "village" or (g.towns.has(t.id) and _open(t.id)):
			continue
		var at := to_screen(pin(t))
		if not view.has_point(at):
			continue
		var up := float(Skies.sky().rules.chip.above)
		if g.towns.has(t.id):
			up = maxf(up, _office_size(g.towns[t.id]) + 16.0)
			if Rivals.of(g).trouble.has(t.id):
				up += 22.0
		Skies.sky().chip(_pins, Skies.of(t.id).kind, at - Vector2(0, up))


## Between two offices of yours, money travels the lore's own roads. Close up
## the pictures have streets of their own.
func _draw_roads(g: Dictionary, view: Rect2) -> void:
	var there := 1.0 - smoothstep(1.4, 2.4, _k)
	if there <= 0.0:
		return
	for road: Dictionary in Db.world("world").get("roads", []):
		if not (g.towns.has(road.from) and g.towns.has(road.to)):
			continue
		var line := PackedVector2Array()
		for p: Array in road.points:
			line.append(to_screen(Vector2(p[0], p[1])))
		if line.size() < 2 or not Rect2(line[0], Vector2.ZERO).expand(line[-1]).intersects(view):
			continue
		_pins.draw_polyline(line, Color(Ui.NIGHT, 0.35 * there), 5.0, true)
		_pins.draw_polyline(line, Color(Ui.GOLD, 0.75 * there), 2.0, true)
		var length := 0.0
		for i in line.size() - 1:
			length += line[i].distance_to(line[i + 1])
		var gone := fmod(_t * 26.0 + float(str(road.from).hash() % 90), maxf(length, 1.0))
		for i in line.size() - 1:
			var step := line[i].distance_to(line[i + 1])
			if gone <= step:
				_pins.draw_circle(line[i].lerp(line[i + 1], gone / maxf(step, 0.01)), 3.2, Color(Ui.PAPER, there), true, -1.0, true)
				break
			gone -= step


func _draw_factions(g: Dictionary, view: Rect2) -> void:
	if _k < 0.3:
		return
	for z: Dictionary in Db.world("world").zones:
		var here := Rivals.holders(g, str(z.id))
		var at := to_screen(Vector2(z.label[0], z.label[1]))
		if not here.is_empty() and view.has_point(at):
			var f := Vraki.faction(here[0][0])
			_name(at, Words.named(f.name), 12, Color(str(f.color)).lightened(0.45))
