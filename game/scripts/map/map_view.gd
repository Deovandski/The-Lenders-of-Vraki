class_name MapView
extends Control
## The world map: drag, pinch, wheel, tap a town. The picture, the zones, the
## towns and the roads all come from world/ (tools/world.ts); nothing about
## where things are is written here.
##
## Over it lie the pins, drawn at the screen's own size, and one overlay at a
## time: how angry each region is, or whose ground it is this year.

signal picked(town: String)

const OVERLAYS := ["none", "ire", "factions"]
const NEAREST_ZOOM := 1.6
const REACH := 30.0

var overlay := "none"
var chosen := ""
## How much of the view a panel covers on the right and at the bottom.
var covered := Vector2.ZERO

var _world: Vector2
var _k := 0.0
var _at := Vector2.ZERO   # the world point in the middle of the view
var _ground := Control.new()
var _zones := TextureRect.new()
var _pins := Control.new()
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
	var picture := TextureRect.new()
	picture.texture = load("res://world/map.webp")
	_fill(picture)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
			refresh())
	if _k == 0.0:
		_at = _world / 2.0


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
	_k = clampf(zoom, least_zoom(), NEAREST_ZOOM)
	var half := size / 2.0 / _k
	# A panel over the map lets the edge come further in.
	_at = at.clamp(half, _world - half + covered / _k)
	_ground.scale = Vector2(_k, _k)
	_ground.position = size / 2.0 - _at * _k
	_pins.queue_redraw()


func go_to(town: String, zoom := 0.0) -> void:
	var t := Vraki.town(town)
	var k := maxf(_k, zoom)
	look(Vector2(t.x, t.y) + covered / 2.0 / maxf(k, 0.01), k)


func show_overlay(which: String) -> void:
	overlay = which
	refresh()


func to_screen(p: Vector2) -> Vector2:
	return size / 2.0 + (p - _at) * _k


func to_world(p: Vector2) -> Vector2:
	return _at + (p - size / 2.0) / _k


func _process(delta: float) -> void:
	_t += delta
	if _drag == Vector2.INF and _speed.length() > 8.0:
		look(_at - _speed * delta / _k, _k)
		_speed *= exp(-5.0 * delta)
	if is_visible_in_tree() and Game.playing():
		_pins.queue_redraw()


func _gui_input(event: InputEvent) -> void:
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
	look(_at, _k * times)
	look(_at + held - to_world(spot), _k)


func _tap(spot: Vector2) -> void:
	var best := REACH
	var id := ""
	for t: Dictionary in Vraki.towns().values():
		var d := to_screen(Vector2(t.x, t.y)).distance_to(spot)
		# Your own offices win a close call.
		if Game.g.towns.has(t.id):
			d -= 8.0
		if d < best:
			best = d
			id = t.id
	if id != "":
		picked.emit(id)


# ---------------------------------------------------------------- the overlay

func refresh() -> void:
	if not Game.playing():
		return
	_shown_year = VrakiDate.year(int(Game.g.day))
	_zones.visible = overlay != "none"
	if _zones.visible:
		var colors := PackedVector4Array()
		for z: Dictionary in Db.world("world").zones:
			var c := zone_color(Game.g, z, overlay)
			colors.append(Vector4(c.r, c.g, c.b, c.a))
		while colors.size() < 64:
			colors.append(Vector4.ZERO)
		(_zones.material as ShaderMaterial).set_shader_parameter("colors", colors)
	_pins.queue_redraw()


static func zone_color(g: Dictionary, z: Dictionary, which: String) -> Color:
	if which == "ire":
		if (z.economy as Array).is_empty():
			return Color.TRANSPARENT
		return Color(ire_color(Forway.ire(g, z.economy[0])), 0.42)
	var here := Vraki.holders(str(z.id), VrakiDate.year(int(g.day)))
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
	var names := _k > 0.42
	for t: Dictionary in Vraki.towns().values():
		var at := to_screen(Vector2(t.x, t.y))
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
		if view.has_point(at):
			_office(g, id, t, at, names)
	if chosen != "" and not Vraki.town(chosen).is_empty():
		var t := Vraki.town(chosen)
		_pins.draw_arc(to_screen(Vector2(t.x, t.y)), 17.0 + sin(_t * 4.0) * 1.5, 0, TAU, 40, Ui.GOLD, 2.5, true)


func _office(g: Dictionary, id: String, t: Dictionary, at: Vector2, names: bool) -> void:
	var town: Dictionary = g.towns[id]
	var ready_ := 0
	var late := 0
	for s: Dictionary in town.shops:
		if s.s == "ready":
			ready_ += 1
		elif s.s == "late":
			late += 1
	var r := 9.0 + minf(4.0, int(town.level) / 10.0)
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


func _badge(at: Vector2, n: int, fill: Color, ink: Color) -> void:
	_pins.draw_circle(at, 8.0, Ui.NIGHT, true, -1.0, true)
	_pins.draw_circle(at, 7.0, fill, true, -1.0, true)
	var words := str(n)
	var w := Ui.font("bold").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_pins.draw_string(Ui.font("bold"), at + Vector2(-w / 2.0, 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)


func _name(at: Vector2, words: String, px: int, color: Color) -> void:
	var f := Ui.font("bold")
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_pins.draw_string_outline(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(Ui.NIGHT, 0.9))
	_pins.draw_string(f, at - Vector2(w / 2.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## Between two offices of yours, money travels the lore's own roads.
func _draw_roads(g: Dictionary, view: Rect2) -> void:
	for road: Dictionary in Db.world("world").get("roads", []):
		if not (g.towns.has(road.from) and g.towns.has(road.to)):
			continue
		var line := PackedVector2Array()
		for p: Array in road.points:
			line.append(to_screen(Vector2(p[0], p[1])))
		if line.size() < 2 or not Rect2(line[0], Vector2.ZERO).expand(line[-1]).intersects(view):
			continue
		_pins.draw_polyline(line, Color(Ui.NIGHT, 0.35), 5.0, true)
		_pins.draw_polyline(line, Color(Ui.GOLD, 0.75), 2.0, true)
		var length := 0.0
		for i in line.size() - 1:
			length += line[i].distance_to(line[i + 1])
		var gone := fmod(_t * 26.0 + float(str(road.from).hash() % 90), maxf(length, 1.0))
		for i in line.size() - 1:
			var step := line[i].distance_to(line[i + 1])
			if gone <= step:
				_pins.draw_circle(line[i].lerp(line[i + 1], gone / maxf(step, 0.01)), 3.2, Ui.PAPER, true, -1.0, true)
				break
			gone -= step


func _draw_factions(g: Dictionary, view: Rect2) -> void:
	if _k < 0.3:
		return
	for z: Dictionary in Db.world("world").zones:
		var here := Vraki.holders(str(z.id), VrakiDate.year(int(g.day)))
		var at := to_screen(Vector2(z.label[0], z.label[1]))
		if not here.is_empty() and view.has_point(at):
			var f := Vraki.faction(here[0][0])
			_name(at, Words.named(f.name), 12, Color(str(f.color)).lightened(0.45))
