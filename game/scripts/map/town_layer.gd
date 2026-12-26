class_name TownLayer
extends Control
## The towns as they really look, lying on the world map. From afar there's
## nothing of them and the map has its pins. Closer, each town's picture comes
## into view under its pin. Closest, the office and the shops stand on it.
##
## The pictures are Vraki Atlas's, through HusbandOutWorld (tools/world.ts and
## tools/town-views.ts: where each lies and where its shops stand). A town with
## no picture keeps its pin at every zoom.
##
## This lies in the map's own units, so it moves and grows with the map.

## The map's zoom at which pictures begin to show, and are there. A village's
## picture is small on the map, so it waits until it can be made out.
const SHOWS := {"city": Vector2(0.72, 1.1), "village": Vector2(1.2, 2.0)}
## How wide a picture is on the screen when its shops begin to show, and do.
const OPENS := Vector2(330.0, 480.0)
## One dot of a picture is at most this big on the screen.
const DOT := 2.6
## So many pictures are kept; the ones not seen for longest go first.
const KEPT := 24
const AT_ONCE := 3

var _views: Dictionary = Db.world("world").get("views", {})
var _shown := {}     # id -> {near, far: TextureRect, since: when it was last looked at}
var _getting := {}   # picture -> true
var _failed := {}    # picture -> when
var _order := []     # what's on the screen now, the least wide last
var _k := 0.0
var _shader: ShaderMaterial


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = load("res://shaders/town.gdshader")


func has(id: String) -> bool:
	return _views.has(id)


## Where a town's picture lies on the map.
func area(id: String) -> Rect2:
	var v: Dictionary = _views[id]
	var size_ := Vector2(v.size[0], v.size[1])
	return Rect2(Vector2(v.at[0], v.at[1]) - size_ / 2.0, size_)


## Where the office (0) or a shop (1 and on) stands, on the map.
func spot(id: String, n: int) -> Vector2:
	var v: Dictionary = _views[id]
	var a := area(id)
	var s: Array = v.spots[mini(n, (v.spots as Array).size() - 1)]
	return a.position + a.size * Vector2(s[0], s[1]) / Vector2(v.units[0], v.units[1])


## How big one dot of the picture is on the screen.
func dot(id: String) -> float:
	return area(id).size.x * _k / float(_views[id].units[0])


## 0 to 1: how much of a town's picture there is at this zoom.
func seen(id: String) -> float:
	if not has(id):
		return 0.0
	var s: Vector2 = SHOWS["village" if Vraki.town(id).kind == "village" else "city"]
	return smoothstep(s.x, s.y, _k)


## 0 to 1: how much of what stands in the town there is. Nothing, until its
## picture has arrived.
func open(id: String) -> float:
	if seen(id) <= 0.0 or not _shown.has(id) or not _shown[id].has("near"):
		return 0.0
	return minf(seen(id), smoothstep(OPENS.x, OPENS.y, area(id).size.x * _k))


## The zoom that fills a view with the town.
func filling(id: String, view: Vector2) -> float:
	var a := area(id).size * 0.86
	return minf(maxf(view.x / a.x, view.y / a.y), nearest(id))


func nearest(id: String) -> float:
	return DOT * float(_views[id].units[0]) / area(id).size.x


## The towns whose picture is on the screen at this zoom, the widest first and
## the one in the middle of the view on top of those its size.
func order() -> Array:
	return _order


## The map moved. `part` is what's on the screen, in the map's units.
func look(part: Rect2, k: float) -> void:
	_k = k
	var now := []
	for id: String in _views:
		if seen(id) > 0.0 and area(id).intersects(part):
			now.append(id)
	var middle := part.get_center()
	var focus := ""
	for id: String in now:
		if focus == "" or area(id).get_center().distance_to(middle) < area(focus).get_center().distance_to(middle):
			focus = id
	now.sort_custom(func(a: String, b: String) -> bool:
		return area(a).size.x * (0.6 if a == focus else 1.0) > area(b).size.x * (0.6 if b == focus else 1.0))
	_order = now
	_place()


func _place() -> void:
	for id: String in _shown:
		if not id in _order:
			for t: String in ["near", "far"]:
				if _shown[id].has(t):
					_shown[id][t].visible = false
	for i in _order.size():
		var id: String = _order[i]
		if not _shown.has(id):
			_shown[id] = {}
		_shown[id].since = Time.get_ticks_msec()
		var outside: bool = _views[id].outside
		var opened := smoothstep(OPENS.x, OPENS.y, area(id).size.x * _k)
		if not outside or opened > 0.0:
			_show(id, "near", id, i, seen(id) * (opened if outside else 1.0))
		if outside:
			_show(id, "far", id + "-outside", i, seen(id) * (1.0 - opened * opened))
	_forget()


func _show(id: String, which: String, picture: String, at: int, alpha: float) -> void:
	if not _shown[id].has(which):
		_get(id, which, picture)
		return
	var t: TextureRect = _shown[id][which]
	t.visible = alpha > 0.0
	t.modulate.a = alpha
	move_child(t, mini(get_child_count() - 1, at * 2 + (1 if which == "far" else 0)))


func _get(id: String, which: String, picture: String) -> void:
	if _getting.has(picture) or _getting.size() >= AT_ONCE or Time.get_ticks_msec() < int(_failed.get(picture, 0)):
		return
	_getting[picture] = true
	var image := await _picture(picture)
	_getting.erase(picture)
	if not is_inside_tree():
		return
	if image == null:
		# The connection may be back in a while.
		_failed[picture] = Time.get_ticks_msec() + 15000
		return
	var t := TextureRect.new()
	t.texture = image
	t.material = _shader
	t.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = MOUSE_FILTER_IGNORE
	var a := area(id)
	t.position = a.position
	t.size = a.size
	add_child(t)
	_shown[id][which] = t
	# It comes into view, also when it arrives late.
	t.self_modulate.a = 0.0
	create_tween().tween_property(t, "self_modulate:a", 1.0, 0.25)
	_place()


func _picture(name_: String) -> Texture2D:
	var file := "res://world/towns/%s.png" % name_
	if ResourceLoader.exists(file):
		# One at a time, so the map doesn't stutter.
		await get_tree().process_frame
		return load(file)
	var bytes := await Beside.fetch(self, "towns/%s.png" % name_)
	var i := Image.new()
	if bytes.is_empty() or i.load_png_from_buffer(bytes) != OK:
		return null
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _forget() -> void:
	if _shown.size() <= KEPT:
		return
	var old: Array = _shown.keys().filter(func(id: String) -> bool: return not id in _order)
	old.sort_custom(func(a: String, b: String) -> bool: return int(_shown[a].since) < int(_shown[b].since))
	for id: String in old.slice(0, _shown.size() - KEPT):
		if _getting.has(id) or _getting.has(id + "-outside"):
			continue
		for which: String in ["near", "far"]:
			if _shown[id].has(which):
				_shown[id][which].queue_free()
		_shown.erase(id)


# ---------------------------------------------------------------- what stands there

## The office and the shops of one town, drawn on `on`, which has the screen's
## own size. `to_screen` turns a point of the map into one of the screen.
func draw_town(on: CanvasItem, id: String, t: Dictionary, to_screen: Callable, chosen: int, time: float) -> void:
	var alpha := open(id)
	var big := dot(id)
	var n: int = mini(int(Vraki.town(id).borrowers), (_views[id].spots as Array).size() - 1)
	var feet: Array = range(n + 1).map(func(i: int) -> Vector2: return to_screen.call(spot(id, i)))
	var order_ := range(n + 1)
	order_.sort_custom(func(a: int, b: int) -> bool: return feet[a].y < feet[b].y)
	var worn := clampf(float(t.strain) / 50.0, 0.0, 1.0)
	for i: int in order_:
		if i > 0 and i == chosen + 1:
			on.draw_arc(feet[i] + Vector2(0, -6.0 * big), 12.0 * big, 0, TAU, 40, Color(Ui.GOLD, alpha), 2.5, true)
		if i == 0:
			var house := PixelArt.office(int(t.level))
			PixelArt.put(on, house, feet[0], big, alpha)
			_flag(on, feet[0] - Vector2(0, (house.get_height() - 1) * big), big, Color(Ui.lane_color(t.terms), alpha), time)
		elif i > (t.shops as Array).size():
			PixelArt.put(on, PixelArt.lot(), feet[i], big, alpha * 0.8)
		else:
			PixelArt.put(on, PixelArt.shop(TownView.floors(t, i - 1), worn, t.shops[i - 1].s, i + id.hash() % 7), feet[i], big, alpha)
	if alpha < 0.6:
		return
	for i: int in order_:
		if i > 0 and i <= (t.shops as Array).size():
			TownView.bubble(on, bubble_at(id, t, i - 1, to_screen), t.shops[i - 1], i - 1, time)


## Where the sign over a shop's roof goes.
func bubble_at(id: String, t: Dictionary, shop: int, to_screen: Callable) -> Vector2:
	return to_screen.call(spot(id, shop + 1)) - Vector2(0, (10.0 + 5.0 * TownView.floors(t, shop)) * dot(id) + 9.0)


static func _flag(on: CanvasItem, top: Vector2, big: float, color: Color, time: float) -> void:
	on.draw_rect(Rect2(top + Vector2(-0.5, -8) * big, Vector2(1, 8) * big), Color(PixelArt.DARK, color.a))
	for x in 5:
		var wave := roundf(sin(time * 4.0 + x)) * 0.5
		on.draw_rect(Rect2(top + Vector2(0.5 + x, -8.0 + wave) * big, Vector2(1.02, 4) * big), color)


## Which shop of which open town is at a point of the screen: [town, shop], and
## shop -1 for the office. Empty when there's none.
func hit(at: Vector2, towns: Dictionary, to_screen: Callable) -> Array:
	var best := 30.0
	var found := []
	for id: String in _order:
		if not towns.has(id) or open(id) < 0.6:
			continue
		var n: int = mini(int(Vraki.town(id).borrowers), (_views[id].spots as Array).size() - 1)
		for i in n + 1:
			# From the foot up to the sign over the roof, any of it counts.
			var foot: Vector2 = to_screen.call(spot(id, i))
			var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, foot, foot - Vector2(0, 15.0 * dot(id) + 6.0)))
			if d < best:
				best = d
				found = [id, i - 1]
	return found
