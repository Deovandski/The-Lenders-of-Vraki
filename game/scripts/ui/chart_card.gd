class_name ChartCard
extends PanelContainer
## A graph with its name, what each colour stands for and how much it is: on
## the day somebody points at, or else today. Pressing the name says in a
## sentence what the graph shows, so the sentence isn't there all the time.
##
##   var c := ChartCard.make("chest", Words.say("Worth"), Words.say("Everything …"))
##   c.show_data({"form": "line", …})        see Chart
##
## "total": true in the data makes the names say what the whole span adds up
## to while nobody points at a day.

signal picked(key: String)

var chart := Chart.new()
var _title := ""
var _icon := ""
var _all: VBoxContainer
var _head := HBoxContainer.new()
var _value := HBoxContainer.new()
var _names := HFlowContainer.new()
var _when := Ui.label("", 12, Ui.DIM)
var _shape: Array = []
var _numbers: Array = []


static func make(icon: String, title: String, about: String, high := 150.0) -> ChartCard:
	var c := ChartCard.new()
	c._title = title
	c._icon = icon
	c.chart.high = high
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.add_theme_stylebox_override("panel", Ui.box(Ui.RAISED, 10, Ui.EDGE, 1, 10))
	var name_ := Button.new()
	name_.flat = true
	name_.focus_mode = FOCUS_ALL
	name_.text = title
	name_.alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	name_.custom_minimum_size.y = 30
	name_.add_theme_font_override("font", Ui.font("bold"))
	name_.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed"]:
		name_.add_theme_stylebox_override(state, Ui.box(Color.TRANSPARENT, 4, Ui.EDGE, 0, 0))
	name_.pressed.connect(func() -> void:
		Chip.tell(c, title, [about], icon, Ui.GOLD))
	c._head.add_child(Glyph.of(icon, 16.0, Ui.GOLD))
	c._head.add_child(name_)
	c._when.size_flags_vertical = SIZE_SHRINK_CENTER
	c._value.size_flags_vertical = SIZE_SHRINK_CENTER
	c._value.add_theme_constant_override("separation", 4)
	c._head.add_child(c._when)
	c._head.add_child(c._value)
	c._names.add_theme_constant_override("h_separation", 12)
	c._names.add_theme_constant_override("v_separation", 2)
	c._all = Ui.column([c._head, c._names, c.chart], 6)
	c.add_child(c._all)
	c.chart.looked.connect(func(_i: int) -> void: c._say())
	c.chart.picked.connect(func(key: String) -> void: c.picked.emit(key))
	return c


func show_data(data: Dictionary) -> void:
	chart.data = data
	if chart.at >= maxi(chart.days().size(), maxi((data.get("items", []) as Array).size(), (data.get("dots", []) as Array).size())):
		chart.at = -1
	_say()


## Buttons that choose what the graph shows, or show more of it.
func over_chart(what: Control) -> void:
	_all.add_child(what)
	_all.move_child(what, 1)


func under_chart(what: Control) -> void:
	_all.add_child(what)


## The names, and their numbers on the day that's pointed at.
func _say() -> void:
	var d := chart.data
	var form := str(d.get("form", ""))
	var list: Array = d.get("lines", [])
	if form == "strip" or form == "dots":
		list = d.get("items", [])
	elif form == "bars" or form == "heat":
		list = []
	var one: bool = list.size() == 1 and form != "strip"
	var shape: Array = [form, list.map(func(l: Dictionary) -> String: return str(l.name) + (l.color as Color).to_html())]
	if shape != _shape:
		_shape = shape
		_numbers.clear()
		Ui.empty(_names)
		Ui.empty(_value)
		_names.visible = not one and not list.is_empty()
		for l: Dictionary in list:
			var amount := Ui.label("", 14 if one else 13, Ui.INK_LIGHT, "bold")
			var ball := Ui.ball(13)
			_numbers.append([ball, amount])
			if one:
				_value.add_child(ball)
				_value.add_child(amount)
			else:
				var swatch := Control.new()
				swatch.custom_minimum_size = Vector2(10, 10)
				swatch.size_flags_vertical = SIZE_SHRINK_CENTER
				swatch.mouse_filter = MOUSE_FILTER_IGNORE
				var color: Color = l.color
				var form_ := str(l.get("shape", "round" if form == "line" else "square"))
				swatch.draw.connect(func() -> void: Chart.shape(swatch, form_, Vector2(5, 5), 5.0, color))
				_names.add_child(Ui.row([swatch, Ui.label(str(l.name), 13, Ui.DIM), ball, amount], 4))
	var unit := str(d.get("unit", ""))
	var at := chart.at
	for i in _numbers.size():
		var l: Dictionary = list[i]
		var v: Variant = l.get("value")
		if l.has("values"):
			var values: Array = l.values
			v = null if values.is_empty() else values[at] if at >= 0 and at < values.size() else Ledger.total(values) if d.get("total", false) else values[-1]
		(_numbers[i][0] as BallDot).visible = v != null and unit == "money"
		(_numbers[i][0] as BallDot).pearls = 0.0 if v == null else absf(float(v))
		(_numbers[i][1] as Label).text = "" if v == null else Chart.say(float(v), unit)
	_when.text = str(d.get("note", ""))
	if at >= 0:
		if form == "dots" and at < (d.dots as Array).size():
			_when.text = str(d.dots[at].name)
		elif at < chart.days().size():
			_when.text = str(d.words[at]) if d.has("words") else VrakiDate.short_words(int(chart.days()[at]))
	_when.add_theme_color_override("font_color", Ui.INK_LIGHT if at >= 0 else Ui.DIM)
