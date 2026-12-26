class_name Chart
extends Control
## One graph, drawn in code. It knows nothing about the game: it gets numbers
## and draws them, and says which spot is being looked at. ChartCard puts the
## title and the names around it.
##
##   chart.data = {"form": "line", "days": [30, 60], "unit": "money",
##       "lines": [{"name": "Worth", "color": Ui.GOLD, "values": [700, 1071], "wash": true}]}
##
## Forms:
##   line      lines over time ("wash" fills the space under one)
##   columns   a column for each span of time, the lines stacked in it
##   heat      a row for each line, coloured by "heat" (value -> Color)
##   bars      a list, longest first: "items" [{"key", "name", "icon", "color", "value", "words"}]
##   strip     one whole in parts: "items" too
##   dots      "dots" [{"key", "name", "x", "y", "size", "color", "shape"}], with "x_most", "y_most"
##
## Also, all optional:
##   log       every step up the side is ten times as much
##   low, most   where the side begins and ends, instead of what fits
##   limits    [{"at", "name"}]: a dashed line across
##   marks     [days]: a thin line down, for the day something changed hands
##   open      0 to 1: how much of the last column's time has passed

signal looked(i: int)          ## a spot in time, or -1 when nobody looks
signal picked(key: String)     ## an item of "bars", or a dot

const SIDE := 46.0
const UNDER := 18.0
const ROW := 38.0
const SMALL := 11
const LINE := Color(1, 1, 1, 0.07)
const BASE := Color(1, 1, 1, 0.2)

var data := {}:
	set(v):
		data = v
		_measure()
		queue_redraw()
## Where somebody is looking: the same spot in time on every graph of a card.
var at := -1:
	set(v):
		if v != at:
			at = v
			queue_redraw()
var high := 150.0

var _pressed_at := Vector2.INF
var _low := 0.0
var _most := 1.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_PASS
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_exited.connect(func() -> void: _look(-1))
	resized.connect(queue_redraw)
	_measure()


func _measure() -> void:
	var h := high
	match str(data.get("form", "")):
		"bars": h = ROW * (data.items as Array).size()
		"strip": h = 28.0
		"heat": h = 26.0 * (data.lines as Array).size() + UNDER
	custom_minimum_size.y = h


func days() -> Array:
	return data.get("days", [])


func _plot() -> Rect2:
	return Rect2(SIDE, 8.0, maxf(10.0, size.x - SIDE - 6.0), maxf(10.0, size.y - UNDER - 8.0))


# ---------------------------------------------------------------- looking

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_look(_spot(e.position))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_pressed_at = e.position
			_look(_spot(e.position))
		elif e.position.distance_to(_pressed_at) < 12.0:
			var key := _key(e.position)
			if key != "":
				picked.emit(key)


func _look(i: int) -> void:
	if i != at:
		at = i
		looked.emit(i)


func _spot(p: Vector2) -> int:
	var n := days().size()
	match str(data.get("form", "")):
		"line":
			var best := -1
			for i in n:
				if best < 0 or absf(_x(i) - p.x) < absf(_x(best) - p.x):
					best = i
			return best
		"columns", "heat":
			var r := _plot()
			return clampi(int((p.x - r.position.x) / r.size.x * n), 0, n - 1) if n > 0 else -1
		"bars":
			return clampi(int(p.y / ROW), 0, (data.items as Array).size() - 1)
		"dots":
			var best := -1
			for i in (data.dots as Array).size():
				var d := _dot(data.dots[i]).distance_to(p)
				if d < 26.0 and (best < 0 or d < _dot(data.dots[best]).distance_to(p)):
					best = i
			return best
	return -1


func _key(p: Vector2) -> String:
	var i := _spot(p)
	if i < 0:
		return ""
	match str(data.get("form", "")):
		"bars": return str(data.items[i].get("key", ""))
		"dots": return str(data.dots[i].get("key", ""))
	return ""


# ---------------------------------------------------------------- the two sides

func _x(i: int) -> float:
	var r := _plot()
	var d := days()
	var first := float(d[0])
	var last := float(d[-1])
	return r.position.x + (r.size.x * (float(d[i]) - first) / (last - first) if last > first else 0.0)


func _y(v: float) -> float:
	var r := _plot()
	var share := 0.0
	if data.get("log", false):
		share = inverse_lerp(log(_low), log(_most), log(maxf(v, _low)))
	else:
		share = inverse_lerp(_low, _most, v)
	return r.end.y - clampf(share, 0.0, 1.0) * r.size.y


func _dot(d: Dictionary) -> Vector2:
	var r := _plot()
	return Vector2(r.position.x + clampf(float(d.x) / float(data.x_most), 0.0, 1.0) * r.size.x, r.end.y - clampf(float(d.y) / float(data.y_most), 0.0, 1.0) * r.size.y)


## Finds a clean top and bottom, and draws the lines across.
func _sides(low: float, most: float) -> void:
	var r := _plot()
	var ticks: Array = []
	if data.get("log", false):
		_low = pow(10.0, floorf(_ten(maxf(1.0, low))))
		_most = pow(10.0, maxf(ceilf(_ten(maxf(1.0, most))), _ten(_low) + 1.0))
		var powers := roundi(_ten(_most / _low))
		for i in range(0, powers + 1, maxi(1, ceili(powers / 4.0))):
			ticks.append(_low * pow(10.0, i))
	else:
		_low = float(data.get("low", minf(0.0, low)))
		_most = float(data.get("most", most))
		if _most <= _low:
			_most = _low + 1.0
		# Whole balls on the side, in the ball the biggest number is written in.
		var ball := _ball(maxf(absf(_most), absf(_low)))
		var step := nice((_most - _low) / ball / 3.0) * ball
		if data.get("unit", "") == "count":
			step = maxf(1.0, step)
		if not data.has("low"):
			_low = floorf(_low / step) * step
		if not data.has("most"):
			_most = ceilf(_most / step - 0.001) * step
		var t := ceilf(_low / step) * step
		while t <= _most + step * 0.01:
			ticks.append(t)
			t += step
	for t: float in ticks:
		var y := roundf(_y(t)) + 0.5
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), BASE if t == 0.0 or t == _low else LINE, 1.0)
		_amount(Vector2(r.position.x - 5.0, y), t)
	for l: Dictionary in data.get("limits", []):
		if float(l.at) <= _most:
			var y := _y(float(l.at))
			draw_dashed_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(Ui.PAPER, 0.7), 1.5, 6.0)
			_words(str(l.name), Vector2(r.end.x, y - 4.0), Ui.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)


static func _ten(v: float) -> float:
	return log(v) / log(10.0)


## 1, 2 or 5 and as many zeros as it takes.
static func nice(rough: float) -> float:
	if rough <= 0.0:
		return 1.0
	var ten := pow(10.0, floorf(_ten(rough)))
	for n: float in [1.0, 2.0, 5.0]:
		if rough <= n * ten * 1.0001:
			return n * ten
	return 10.0 * ten


func _ball(v: float) -> float:
	return v / float(Balls.unit(v)[1]) if data.get("unit", "") == "money" and v > 0.0 else 1.0


## A number at the side, with its ball when it's money.
func _amount(end: Vector2, v: float) -> void:
	var words := ""
	var room := 0.0
	if data.get("unit", "") == "money":
		var biggest := maxf(absf(_most), absf(_low))
		words = Ui.short(v) if data.get("log", false) else Balls.number(v / _ball(biggest))
		if v != 0.0:
			BallDot.paint(self, end - Vector2(4.0, 0.0), 4.0, Balls.color(v if data.get("log", false) else biggest))
			room = 11.0
	else:
		words = say(v, str(data.get("unit", "")))
	_words(words, end + Vector2(-room, 4.0), Ui.DIM, HORIZONTAL_ALIGNMENT_RIGHT)


## An amount in words: "3.4", "12%".
static func say(v: float, unit: String) -> String:
	match unit:
		"money": return Ui.short(v)
		"percent": return Words.percent(v / 100.0)
		"times": return Ui.times(v)
	return Balls.number(roundf(v))


func _words(words: String, spot: Vector2, color := Ui.DIM, side := HORIZONTAL_ALIGNMENT_LEFT, font_size := SMALL, face := "text") -> float:
	var f := Ui.font(face)
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if side == HORIZONTAL_ALIGNMENT_RIGHT:
		spot.x -= w
	elif side == HORIZONTAL_ALIGNMENT_CENTER:
		spot.x = clampf(spot.x - w / 2.0, 0.0, size.x - w)
	draw_string(f, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return w


## The years under a graph: as many as fit.
func _years(x_of: Callable) -> void:
	var d := days()
	var r := _plot()
	var from := VrakiDate.year(int(d[0]))
	var to := VrakiDate.year(int(d[-1]))
	var every := 1
	for n: int in [1, 2, 5, 10, 25, 50, 100, 200]:
		every = n
		if (to - from) / n <= int(r.size.x / 48.0):
			break
	var year := ceili(float(from) / every) * every
	var shown := false
	while year <= to:
		var day := VrakiDate.start_of(year)
		if day >= int(d[0]):
			var x: float = x_of.call(day)
			_words(str(year), Vector2(x, size.y - 3.0), Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER)
			shown = true
		year += every
	if not shown:
		_words(str(from), Vector2(r.position.x, size.y - 3.0))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	match str(data.get("form", "")):
		"line": _draw_lines()
		"columns": _draw_columns()
		"heat": _draw_heat()
		"bars": _draw_bars()
		"strip": _draw_strip()
		"dots": _draw_dots()


func _draw_lines() -> void:
	if days().size() < 2:
		_waiting()
		return
	var low := INF
	var most := -INF
	for l: Dictionary in data.lines:
		for v: Variant in l.values:
			low = minf(low, float(v))
			most = maxf(most, float(v))
	_sides(low, most)
	var r := _plot()
	var first := float(days()[0])
	var last := float(days()[-1])
	var x_of := func(day: float) -> float: return remap(day, first, last, r.position.x, r.end.x)
	_years(x_of)
	for m: Variant in data.get("marks", []):
		if float(m) > first and float(m) < last:
			var x: float = x_of.call(float(m))
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(Ui.GOLD, 0.22), 1.0)
	for l: Dictionary in data.lines:
		var points := PackedVector2Array()
		for i in days().size():
			points.append(Vector2(_x(i), _y(float(l.values[i]))))
		if l.get("wash", false):
			var ground := _y(0.0) if not data.get("log", false) else r.end.y
			for i in points.size() - 1:
				var a := points[i]
				var b := points[i + 1]
				if (a.y - ground) * (b.y - ground) < 0.0:   # crosses the ground: two triangles
					var c := Vector2(remap(ground, a.y, b.y, a.x, b.x), ground)
					draw_primitive([a, c, Vector2(a.x, ground)], [Color(l.color, 0.16)], [])
					draw_primitive([b, c, Vector2(b.x, ground)], [Color(l.color, 0.16)], [])
				elif b.x > a.x and maxf(absf(a.y - ground), absf(b.y - ground)) > 0.01:
					draw_primitive([a, b, Vector2(b.x, ground), Vector2(a.x, ground)], [Color(l.color, 0.16)], [])
		draw_polyline(points, l.color, 2.0, true)
		if at < 0:
			_end(points[-1], l.color)
	if at >= 0 and at < days().size():
		var x := _x(at)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(Ui.INK_LIGHT, 0.55), 1.0)
		for l: Dictionary in data.lines:
			_end(Vector2(x, _y(float(l.values[at]))), l.color)


func _end(p: Vector2, color: Color) -> void:
	draw_circle(p, 6.0, Ui.RAISED, true, -1.0, true)
	draw_circle(p, 4.0, color, true, -1.0, true)


func _draw_columns() -> void:
	var n := days().size()
	if n == 0:
		_waiting()
		return
	var most := 0.0
	for i in n:
		var sum := 0.0
		for l: Dictionary in data.lines:
			sum += maxf(0.0, float(l.values[i]))
		most = maxf(most, sum)
	_sides(0.0, most)
	var r := _plot()
	var slot := r.size.x / n
	var wide := clampf(slot - (2.0 if slot > 6.0 else 1.0 if slot > 3.0 else 0.0), 1.0, 24.0)
	var span := float(data.get("every", 30))
	_years(func(day: float) -> float: return r.position.x + clampf((day - (float(days()[0]) - span)) / span, 0.0, n) * slot)
	for i in n:
		var x := r.position.x + slot * i + (slot - wide) / 2.0
		var y := r.end.y
		var part: bool = i == n - 1 and float(data.get("open", 0.0)) > 0.0
		for j in (data.lines as Array).size():
			var l: Dictionary = data.lines[j]
			var h := r.end.y - _y(maxf(0.0, float(l.values[i])))
			if h < 0.4:
				continue
			var gap := 1.0 if h > 3.0 and j > 0 and y < r.end.y else 0.0
			var c: Color = l.color
			if part:
				c = Color(c, 0.55)   # this one isn't over yet
			if at >= 0 and at != i:
				c = c.darkened(0.3)
			draw_rect(Rect2(x, y - h, wide, h - gap), c)
			y -= h


func _draw_heat() -> void:
	var n := days().size()
	if n == 0:
		_waiting()
		return
	var r := _plot()
	r.position = Vector2(0.0, 0.0)
	r.size = Vector2(size.x, size.y - UNDER)
	var side := 0.0
	for l: Dictionary in data.lines:
		side = maxf(side, Ui.font("text").get_string_size(str(l.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0)
	r = Rect2(SIDE, 0.0, size.x - SIDE - 6.0, size.y - UNDER)
	var row := r.size.y / (data.lines as Array).size()
	var slot := r.size.x / n
	var span := float(data.get("every", 30))
	_years(func(day: float) -> float: return r.position.x + clampf((day - (float(days()[0]) - span)) / span, 0.0, n) * slot)
	for j in (data.lines as Array).size():
		var l: Dictionary = data.lines[j]
		for i in n:
			var c: Color = data.heat.call(float(l.values[i]))
			draw_rect(Rect2(r.position.x + slot * i, row * j + 1.0, slot + 0.5, row - 2.0), c)
		# On the colours, with a dark edge, so the row needs no room of its own.
		var spot := Vector2(r.position.x + 6.0, row * (j + 0.5) + 5.0)
		draw_string_outline(Ui.font("bold"), spot, str(l.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(Ui.NIGHT, 0.85))
		_words(str(l.name), spot, Ui.INK_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, 13, "bold")
		_words(say(float(l.values[at if at >= 0 else -1]), ""), Vector2(SIDE - 8.0, row * (j + 0.5) + 5.0), Ui.INK_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT, 13, "bold")
	if at >= 0:
		draw_rect(Rect2(r.position.x + slot * at, 0.0, maxf(slot, 2.0), r.size.y), Ui.INK_LIGHT, false, 1.0)


func _draw_bars() -> void:
	var most := 0.0
	for item: Dictionary in data.items:
		most = maxf(most, absf(float(item.value)))
	most = float(data.get("most", most))
	var mirrored := is_layout_rtl()
	for i in (data.items as Array).size():
		var item: Dictionary = data.items[i]
		var y := ROW * i
		if at == i and item.get("key", "") != "":
			draw_rect(Rect2(0, y, size.x, ROW), Color(Ui.INK_LIGHT, 0.06))
		var x := 2.0
		if str(item.get("icon", "")) != "":
			Glyph.paint(self, item.icon, Vector2(size.x - 9.0 if mirrored else 9.0, y + 14.0), 15.0, (item.color as Color).lerp(Ui.INK_LIGHT, 0.25))
			x = 22.0
		# The value at the far end, and the name in what's left.
		var words := str(item.get("words", say(float(item.value), str(data.get("unit", "")))))
		var f := Ui.font("bold")
		var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var ball := 16.0 if data.get("unit", "") == "money" else 0.0
		var base := y + 19.0
		var name_wide := size.x - x - w - ball - 12.0
		if mirrored:
			draw_string(f, Vector2(2.0, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.INK_LIGHT)
			if ball > 0.0:
				BallDot.paint(self, Vector2(w + 11.0, base - 5.0), 5.5, Balls.color(float(item.value)))
			draw_string(Ui.font("text"), Vector2(w + ball + 10.0, base), str(item.name), HORIZONTAL_ALIGNMENT_RIGHT, name_wide, 14, Ui.INK_LIGHT)
		else:
			draw_string(f, Vector2(size.x - 2.0 - w, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.INK_LIGHT)
			if ball > 0.0:
				BallDot.paint(self, Vector2(size.x - w - 11.0, base - 5.0), 5.5, Balls.color(float(item.value)))
			_short_name(str(item.name), Vector2(x, base), name_wide)
		var track := Rect2(2.0, y + 27.0, size.x - 4.0, 5.0)
		draw_style_box(_round(Color(1, 1, 1, 0.06)), track)
		var long := track.size.x * clampf(absf(float(item.value)) / most, 0.0, 1.0) if most > 0.0 else 0.0
		if long >= 1.0:
			draw_style_box(_round(item.color), Rect2(track.end.x - long if mirrored else track.position.x, track.position.y, long, 5.0))


func _short_name(words: String, spot: Vector2, wide: float) -> void:
	var line := TextLine.new()
	line.add_string(words, Ui.font("text"), 14)
	line.width = wide
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(get_canvas_item(), spot - Vector2(0.0, line.get_line_ascent()), Ui.INK_LIGHT)


static func _round(color: Color) -> StyleBoxFlat:
	return Ui.box(color, 3, color, 0, 0)


func _draw_strip() -> void:
	var all := 0.0
	for item: Dictionary in data.items:
		all += float(item.value)
	if all <= 0.0:
		return
	var x := 0.0
	for item: Dictionary in data.items:
		var share := float(item.value) / all
		var w := size.x * share
		if w >= 1.0:
			draw_style_box(Ui.box(item.color, 4, item.color, 0, 0), Rect2(x, 0.0, maxf(1.0, w - 2.0), 28.0))
			var words := Words.percent(roundf(share * 100.0) / 100.0)
			if Ui.font("bold").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0 < w:
				_words(words, Vector2(x + 6.0, 19.0), Color("16121c"), HORIZONTAL_ALIGNMENT_LEFT, 13, "bold")
		x += w


func _draw_dots() -> void:
	_low = 0.0
	_most = float(data.y_most)
	var r := _plot()
	for k in 5:
		var y := r.end.y - r.size.y * k / 4.0
		var x := r.position.x + r.size.x * k / 4.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), BASE if k == 0 else LINE, 1.0)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), BASE if k == 0 else LINE, 1.0)
		_words(say(_most * k / 4.0, str(data.get("unit", ""))), Vector2(r.position.x - 5.0, y + 4.0), Ui.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		if k > 0:
			_words(say(float(data.x_most) * k / 4.0, str(data.get("unit", ""))), Vector2(x, size.y - 3.0), Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	for i in (data.dots as Array).size():
		var d: Dictionary = data.dots[i]
		var p := _dot(d)
		var rad := float(d.size)
		var color: Color = d.color if at < 0 or at == i else (d.color as Color).darkened(0.45)
		shape(self, str(d.shape), p, rad + 1.5, Ui.RAISED)
		shape(self, str(d.shape), p, rad, color)
	if at >= 0 and at < (data.dots as Array).size():
		var d: Dictionary = data.dots[at]
		shape(self, str(d.shape), _dot(d), float(d.size) + 2.0, Ui.INK_LIGHT)
		shape(self, str(d.shape), _dot(d), float(d.size), d.color)


## Fair is round, neutral square, and a shark pointed: nobody has to tell the
## colours apart.
static func shape(on: CanvasItem, which: String, p: Vector2, r: float, color: Color) -> void:
	match which:
		"square": on.draw_rect(Rect2(p - Vector2(r, r) * 0.88, Vector2(r, r) * 1.76), color)
		"point": on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.2), p + Vector2(r * 1.1, r * 0.8), p + Vector2(-r * 1.1, r * 0.8)]), color)
		_: on.draw_circle(p, r, color, true, -1.0, true)


func _waiting() -> void:
	_words(Words.say("The first month isn't over yet."), Vector2(size.x / 2.0, size.y / 2.0), Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER, 13)
