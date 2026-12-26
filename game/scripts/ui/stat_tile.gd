class_name StatTile
extends PanelContainer
## One number that matters, how it moved over the span, and its line in small.
##
##   var t := StatTile.make("coins", Words.say("Lent out"), "money")
##   t.show_line(values, true)      `up_is_good`: what colour a rise gets
##
## A rise is said in percent, so a number that's a percentage itself has none.

var _unit := ""
var _ball := Ui.ball(15)
var _value := Ui.label("", 19, Ui.INK_LIGHT, "bold")
var _change := Ui.label("", 12, Ui.DIM, "bold")
var _arrow := Glyph.of("up", 10.0, Ui.DIM)
var _line := Control.new()
var _values: Array = []


static func make(icon: String, title: String, unit: String) -> StatTile:
	var t := StatTile.new()
	t._unit = unit
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.add_theme_stylebox_override("panel", Ui.box(Ui.RAISED, 10, Ui.EDGE, 1, 9))
	var name_ := Ui.label(title, 13, Ui.DIM)
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	t._line.custom_minimum_size.y = 22
	t._line.mouse_filter = MOUSE_FILTER_IGNORE
	t._line.draw.connect(t._draw_line)
	t._line.resized.connect(t._line.queue_redraw)
	t._ball.visible = unit == "money"
	t.add_child(Ui.column([Ui.row([Glyph.of(icon, 14.0, Ui.GOLD), name_], 5), Ui.row([t._ball, t._value, Ui.gap(), t._arrow, t._change], 4), t._line], 3))
	return t


## `now` is the number to show, when it isn't the line's own end. `last` is what
## the line rose or fell to, when that isn't `now` (a sum over the span).
func show_line(values: Array, up_is_good := true, now: Variant = null, last: Variant = null) -> void:
	_values = values
	var v: float = float(now) if now != null else float(values[-1]) if not values.is_empty() else 0.0
	_ball.pearls = absf(v)
	_value.text = Chart.say(v, _unit)
	var from := 0.0
	for old: Variant in values:   # where it began, once there was something
		if float(old) > 0.0:
			from = float(old)
			break
	var by := ((float(last) if last != null else v) - from) / from if from > 0.0 else 0.0
	# From next to nothing to a fortune says nothing as a number.
	_change.visible = absf(by) >= 0.01 and by < 1000.0 and values.size() > 1 and _unit != "percent"
	_arrow.visible = _change.visible
	if _change.visible:
		var color := Ui.GOOD if (by > 0.0) == up_is_good else Ui.BAD
		_arrow.id = "up" if by > 0.0 else "down"
		_arrow.color = color
		# i18n: How many times bigger a number got: ×12
		_change.text = Words.percent(roundf(absf(by) * 100.0) / 100.0) if absf(by) < 10.0 else Words.say("×{n}", {"n": Balls.number(roundf(by + 1.0))})
	_line.queue_redraw()


func _draw_line() -> void:
	if _values.size() < 2:
		return
	var low := INF
	var most := -INF
	for v: Variant in _values:
		low = minf(low, float(v))
		most = maxf(most, float(v))
	var points := PackedVector2Array()
	for i in _values.size():
		points.append(Vector2(3.0 + (_line.size.x - 6.0) * i / (_values.size() - 1), _line.size.y - 4.0 - (inverse_lerp(low, most, float(_values[i])) if most > low else 0.0) * (_line.size.y - 8.0)))
	_line.draw_polyline(points, Color(Ui.INK_LIGHT, 0.45), 1.5, true)
	_line.draw_circle(points[-1], 3.0, Ui.GOLD, true, -1.0, true)
