class_name Glyph
extends Control
## The small signs on chips and buttons, drawn in code like the shops, so they
## stay sharp at any size and take any colour. One `match` line each, on a
## field that runs from -8 to 8 both ways.
##
##   Ui.row([Glyph.of("ire", 16.0, Ui.BAD), …])
##   Glyph.paint(canvas, "clock", at, 16.0, Ui.GOLD)     inside another drawing
##
## A sign never stands alone for something new: a chip has its word beside it.

var id := "":
	set(v):
		id = v
		queue_redraw()
var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()

## How big the sign is, where it doesn't fill its field.
var draw_size := 0.0


static func of(sign_: String, size_ := 16.0, tint := Ui.INK_LIGHT) -> Glyph:
	var g := Glyph.new()
	g.id = sign_
	g.color = tint
	g.custom_minimum_size = Vector2(size_, size_)
	g.size_flags_vertical = SIZE_SHRINK_CENTER
	g.mouse_filter = MOUSE_FILTER_IGNORE
	return g


## A small square button with only a sign on it. The words are its tooltip, and
## what a screen reader says.
static func button(sign_: String, words: String, press: Callable, fill := Ui.RAISED) -> Button:
	var b := Ui.button("", press, fill)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(Ui.TAP, Ui.TAP)
	b.tooltip_text = words
	b.accessibility_name = words
	var g := of(sign_, 18.0)
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	g.draw_size = 18.0
	b.add_child(g)
	return b


func _draw() -> void:
	paint(self, id, size / 2.0, draw_size if draw_size > 0.0 else minf(size.x, size.y), color)


static func paint(on: CanvasItem, sign_: String, at: Vector2, size_: float, c: Color) -> void:
	var k := size_ / 16.0
	var p := func(points: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, points.size(), 2):
			out.append(at + Vector2(points[i], points[i + 1]) * k)
		return out
	var fill := func(points: Array) -> void: on.draw_colored_polygon(p.call(points), c)
	var line := func(points: Array, w := 1.8) -> void: on.draw_polyline(p.call(points), c, w * k, true)
	var dot := func(x: float, y: float, r: float) -> void: on.draw_circle(at + Vector2(x, y) * k, r * k, c, true, -1.0, true)
	var ring := func(x: float, y: float, r: float, w := 1.8, from := 0.0, to := TAU) -> void: on.draw_arc(at + Vector2(x, y) * k, r * k, from, to, 24, c, w * k, true)
	match sign_:
		"ball":
			ring.call(0, 0, 5.8)
			ring.call(0, 0, 3.0, 1.4, PI, PI * 1.5)
		"coins":
			ring.call(-2.5, 1.5, 4.6)
			ring.call(3.2, -2.2, 3.4)
		"clock":
			ring.call(0, 0, 6.2)
			line.call([0, -3.6, 0, 0, 2.8, 1.6])
		"person":
			dot.call(0, -3.8, 3.0)
			fill.call([-5.5, 7, -4.6, 1.8, -2.2, 0.4, 2.2, 0.4, 4.6, 1.8, 5.5, 7])
		"people":
			dot.call(-3, -3, 2.5)
			dot.call(4, -4, 2.1)
			fill.call([-7.4, 6.5, -6.6, 1.8, -4.6, 0.6, -1.4, 0.6, 0.6, 1.8, 1.4, 6.5])
			fill.call([2.8, 5, 2.2, 0.8, 1.6, -0.6, 5.6, -0.6, 7, 0.6, 7.6, 5])
		"percent":
			line.call([5, -6, -5, 6])
			ring.call(-4, -4, 2.1, 1.7)
			ring.call(4, 4, 2.1, 1.7)
		"tower":
			fill.call([-3.4, 7, -2.4, -3, 2.4, -3, 3.4, 7])
			fill.call([-3.8, -3, -3.8, -5.4, 0, -8, 3.8, -5.4, 3.8, -3])
		"bill":
			line.call([-4.6, 6.6, -4.6, -6.6, 2, -6.6, 4.8, -3.8, 4.8, 6.6, -4.6, 6.6], 1.6)
			line.call([-2, -1.6, 2.4, -1.6], 1.5)
			line.call([-2, 1.6, 2.4, 1.6], 1.5)
		"flame":
			fill.call([0, -8, 3.6, -3.6, 5.4, 0.6, 5, 4, 2.6, 6.8, -2.6, 6.8, -5, 4, -5.2, 0.8, -3.2, -2, -1.6, -0.4])
		"heart":
			dot.call(-2.9, -2.2, 3.3)
			dot.call(2.9, -2.2, 3.3)
			fill.call([-5.8, -0.6, 0, -2.4, 5.8, -0.6, 0, 6.8])
		"weight":
			ring.call(0, -4.6, 2.3, 1.7)
			fill.call([-4, -2, 4, -2, 6.4, 6.8, -6.4, 6.8])
		"door":
			line.call([-4.2, 7, -4.2, -7, 4.2, -7, 4.2, 7], 1.8)
			line.call([-6.6, 7, 6.6, 7], 1.6)
			dot.call(1.7, 0.6, 1.2)
		"boot":
			fill.call([-4.4, -7.4, 1.2, -7.4, 1.2, 0.2, 6.6, 2.4, 6.9, 4.6, -4.4, 4.6])
			line.call([-4.6, 6.6, 7.0, 6.6], 1.7)
		"boards":
			line.call([-5.4, 6.4, -5.4, -6.4, 5.4, -6.4, 5.4, 6.4, -5.4, 6.4], 1.5)
			line.call([-7, -4.6, 7, 0.4], 2.2)
			line.call([-7, 4.4, 7, 0.6], 2.2)
		"dove":
			fill.call([-7.4, -2.6, -1.4, -0.6, 2.4, -6.8, 3.6, -1.6, 7.6, -1.2, 4.6, 1, 3, 4.4, -1.6, 5.4, -5.6, 7, -3.4, 3])
		"office", "house":
			fill.call([-7.4, -0.4, 0, -7, 7.4, -0.4])
			fill.call([-5, 0.4, 5, 0.4, 5, 6.8, 1.6, 6.8, 1.6, 3, -1.6, 3, -1.6, 6.8, -5, 6.8])
		"up":
			fill.call([0, -7, 6.4, 0, 2.4, 0, 2.4, 6.6, -2.4, 6.6, -2.4, 0, -6.4, 0])
		"down":
			fill.call([0, 7, -6.4, 0, -2.4, 0, -2.4, -6.6, 2.4, -6.6, 2.4, 0, 6.4, 0])
		"plus":
			line.call([-6.4, 0, 6.4, 0], 2.2)
			line.call([0, -6.4, 0, 6.4], 2.2)
		"minus":
			line.call([-6.4, 0, 6.4, 0], 2.2)
		"pen":
			fill.call([-6.8, 6.8, -5.6, 2.4, 3.4, -6.6, 6.6, -3.4, -2.4, 5.6])
		"key":
			ring.call(-3.6, 0, 3.0, 2.0)
			line.call([-0.6, 0, 7, 0, 7, 3.4], 2.0)
			line.call([3.8, 0, 3.8, 2.8], 2.0)
		"moon":
			fill.call([1.6, -7, -2.8, -5.6, -5.8, -1.8, -5.8, 2.6, -2.8, 6, 1.8, 7, 5.6, 5, 2, 4, -0.6, 1.2, -1, -2.6])
		"star":
			fill.call([0, -7.4, 2.1, -2.5, 7.2, -2.2, 3.3, 1.2, 4.6, 6.4, 0, 3.5, -4.6, 6.4, -3.3, 1.2, -7.2, -2.2, -2.1, -2.5])
		"crown":
			fill.call([-7, -4.4, -3.4, -0.6, 0, -6.4, 3.4, -0.6, 7, -4.4, 5.6, 5.6, -5.6, 5.6])
		"shield":
			fill.call([0, -7.2, 6, -5, 5.6, 1.6, 0, 7.2, -5.6, 1.6, -6, -5])
		"fin":
			fill.call([-6.4, 4.4, -3.6, -1.4, 0.4, -5, 4.6, -6.6, 3.2, -1.4, 4.4, 4.4])
			line.call([-7.6, 6.8, -3.8, 5.8, 0, 6.8, 3.8, 5.8, 7.6, 6.8], 1.5)
		"scales":
			line.call([0, -7, 0, 6.6], 1.6)
			line.call([-6, -4.6, 6, -4.6], 1.6)
			line.call([-3.4, 6.6, 3.4, 6.6], 1.8)
			fill.call([-7.6, 0.4, -2.8, 0.4, -3.8, 2.8, -6.6, 2.8])
			fill.call([2.8, 0.4, 7.6, 0.4, 6.6, 2.8, 3.8, 2.8])
			line.call([-7.2, 0.4, -5.2, -4.4, -3.2, 0.4], 1.0)
			line.call([3.2, 0.4, 5.2, -4.4, 7.2, 0.4], 1.0)
		"flag":
			line.call([-4.8, 7.4, -4.8, -7], 1.8)
			fill.call([-4, -6.8, 6.6, -4.4, 3.8, -1.8, 6.6, 0.8, -4, 1.6])
		"warning":
			line.call([0, -6.4, 7, 6, -7, 6, 0, -6.4, 0.6, -5.4], 1.7)
			line.call([0, -2.2, 0, 1.8], 1.8)
			dot.call(0, 3.9, 1.1)
		"pin":
			ring.call(0, -2.4, 3.4, 2.4)
			fill.call([-4, 0.2, 4, 0.2, 0, 7.4])
		"dice":
			line.call([-5.8, -5.8, 5.8, -5.8, 5.8, 5.8, -5.8, 5.8, -5.8, -5.8, -5, -5.8], 1.7)
			for d in [-2.7, 0.0, 2.7]:
				dot.call(d, d, 1.2)
		"chest":
			fill.call([-6.6, -0.8, -6.6, -3.4, -4.4, -5.8, 4.4, -5.8, 6.6, -3.4, 6.6, -0.8])
			line.call([-5.8, 0.8, -5.8, 5.8, 5.8, 5.8, 5.8, 0.8], 1.7)
			line.call([0, 0.6, 0, 3.2], 2.4)
		"crate":
			line.call([-6.4, -6, 6.4, -6, 6.4, 6.4, -6.4, 6.4, -6.4, -6, -5.6, -6], 1.7)
			line.call([-6.4, -2, 6.4, -2], 1.5)
			line.call([-6.4, 2.4, 6.4, 2.4], 1.5)
		"grain":
			line.call([0, 7.4, 0, -4], 1.5)
			for y in [-3.4, 0.0, 3.4]:
				fill.call([-0.4, y + 2.4, -4.8, y + 0.4, -5, y - 2.8, -1.4, y - 0.8])
				fill.call([0.4, y + 2.4, 4.8, y + 0.4, 5, y - 2.8, 1.4, y - 0.8])
			fill.call([0, -8, 1.7, -5.4, 0, -3, -1.7, -5.4])
		"ingot":
			fill.call([-7.4, 5.6, -5.2, -0.2, 5.2, -0.2, 7.4, 5.6])
			fill.call([-3.6, -1.6, -2.4, -5.6, 2.4, -5.6, 3.6, -1.6])
		"horns":
			line.call([-6.6, -6.6, -6.4, -3, -3.4, -1.4], 2.2)
			line.call([6.6, -6.6, 6.4, -3, 3.4, -1.4], 2.2)
			fill.call([-3.8, -2.6, 3.8, -2.6, 3, 3, 1.8, 6.8, -1.8, 6.8, -3, 3])
		"fish":
			fill.call([-7.2, 0.2, -3.4, -3.6, 0.6, -4, 4, -0.8, 7.4, -4, 7.4, 4.4, 4, 1.2, 0.6, 4.2, -3.4, 3.8])
		"leaf":
			fill.call([6.4, -6.6, 6, 0.6, 2.4, 4.6, -2.8, 4.6, -4.6, 1.4, -3.4, -2.8, 0.6, -5.6])
			line.call([-7, 7, -3.6, 3.2], 1.7)
		"cut":
			ring.call(-4, 4.4, 2.2, 1.6)
			ring.call(4, 4.4, 2.2, 1.6)
			line.call([-2.8, 2.6, 4, -7], 1.7)
			line.call([2.8, 2.6, -4, -7], 1.7)
		"book":
			line.call([0, -4.6, -2.4, -6, -7, -6, -7, 5, -2.4, 5, 0, 6.6, 2.4, 5, 7, 5, 7, -6, 2.4, -6, 0, -4.6, 0, 6], 1.6)
		"hat":
			fill.call([-4, 2.4, -3.6, -5.8, 3.6, -5.8, 4, 2.4])
			line.call([-7.4, 4, 7.4, 4], 2.2)
		"drop":
			fill.call([0, -7.4, 4, -1, 4.8, 2.4, 3, 5.8, 0, 7, -3, 5.8, -4.8, 2.4, -4, -1])
		"leave":
			line.call([-0.6, -6.4, -6, -6.4, -6, 6.4, -0.6, 6.4], 1.7)
			line.call([-2.4, 0, 6.6, 0], 1.9)
			line.call([3.4, -3.4, 6.8, 0, 3.4, 3.4], 1.9)
		"in", "out":
			# A tray, and an arrow into it or out of it.
			line.call([-6.6, 2, -6.6, 6.4, 6.6, 6.4, 6.6, 2], 1.8)
			line.call([0, -6.8, 0, 2.6], 1.9)
			line.call([-3.4, -0.6, 0, 2.8, 3.4, -0.6] if sign_ == "in" else [-3.4, -3.6, 0, -7, 3.4, -3.6], 1.9)
		"sword":
			line.call([6.4, -6.8, -3, 3], 2.2)
			line.call([-5.6, 0.6, -0.4, 5.4], 1.8)
			line.call([-3.4, 3.4, -6.6, 6.8], 2.2)
		"ban":
			ring.call(0, 0, 6.0, 2.0)
			line.call([-4, 4, 4, -4], 2.0)
		"again":
			ring.call(0, 0, 5.4, 1.9, -PI * 0.35, PI * 1.35)
			fill.call([-6.4, -7.2, -5.6, -1.4, -0.4, -4.4])
		"list":
			for y in [-5.0, 0.0, 5.0]:
				dot.call(-5.6, y, 1.3)
				line.call([-2.4, y, 7, y], 1.8)
		"eye":
			line.call([-7.4, 0, -4, -3.6, 0, -4.8, 4, -3.6, 7.4, 0, 4, 3.6, 0, 4.8, -4, 3.6, -7.4, 0, -6.8, -0.6], 1.5)
			dot.call(0, 0, 2.2)
		"chart":
			line.call([-6.6, -6.8, -6.6, 6.6, 7, 6.6], 1.6)
			line.call([-4, 3, -0.8, -1.4, 2, 1, 6.4, -5.4], 2.0)
		"close":
			line.call([-5, -5, 5, 5], 2.2)
			line.call([5, -5, -5, 5], 2.2)
		"check":
			line.call([-5.6, 0.4, -1.6, 4.6, 5.8, -4.8], 2.5)
		"info":
			ring.call(0, 0, 6.2, 1.6)
			line.call([0, -0.8, 0, 3.4], 1.9)
			dot.call(0, -3.2, 1.2)
		"weather-clear", "weather-cloudy", "weather-fog", "weather-rain", "weather-snow", "weather-storm":
			# The same signs as over the towns on the map, in their own colours.
			if Skies.sky() != null:
				Skies.sky().sign_of(on, sign_.trim_prefix("weather-"), at, size_, c.a)
		_:
			dot.call(0, 0, 4.0)
