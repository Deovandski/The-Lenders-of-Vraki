class_name Act
extends Button
## A button that says what pressing it does: a sign, a few words, and under
## them the price or the effects as small signs with a number.
##
##   Act.make(Words.say("Take the shop"), press, Effects.of_deal(g, town, i, "seize"), Color("6b2f33"), "boards")
##   act.show_marks([{"pearls": cost}])        changes the line under the words
##
## The marks are what Chip.of() takes, without their words: there's no room for
## them on a button. Put a Chip beside it where a word is needed.

var _all := MarginContainer.new()
var _title: Label
var _marks := HBoxContainer.new()
var _shown: Array = []
var _color := Ui.INK_LIGHT


static func make(words: String, press: Callable, marks: Array = [], fill := Ui.RAISED, icon_ := "", color := Ui.INK_LIGHT) -> Act:
	var a := Act.new()
	a._color = color
	a._fill(words, marks, icon_)
	Ui.paint(a, fill, color)
	a.pressed.connect(func() -> void: Sound.play("tap"))   # not heard when `press` has a sound of its own
	a.pressed.connect(press)
	return a


func _fill(words: String, marks: Array, icon_: String) -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_stretch_ratio = 1.0
	_title = Ui.text("", 14, _color, "bold")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_marks.alignment = BoxContainer.ALIGNMENT_CENTER
	_marks.add_theme_constant_override("separation", 4)
	var both := Ui.column([_title, _marks], 1)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	var line := Ui.row([], 6)
	if icon_ != "":
		line.add_child(Glyph.of(icon_, 18.0, _color))
	line.add_child(both)
	for side in ["margin_left", "margin_right"]:
		_all.add_theme_constant_override(side, 9)
	for side in ["margin_top", "margin_bottom"]:
		_all.add_theme_constant_override(side, 5)
	_all.add_child(line)
	_all.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for c: Control in [_all, line, both, _marks, _title]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_all)
	_all.minimum_size_changed.connect(_measure)
	draw.connect(func() -> void: _all.modulate.a = 0.45 if disabled else 1.0)
	say(words)
	show_marks(marks)
	_measure()


func _measure() -> void:
	custom_minimum_size.y = maxf(Ui.TAP, _all.get_combined_minimum_size().y)


func say(words: String) -> void:
	if _title.text != words:
		_title.text = words
		tooltip_text = words


func show_marks(marks: Array) -> void:
	if marks == _shown and _marks.get_child_count() > 0:
		return
	_shown = marks
	Ui.empty(_marks)
	_marks.visible = not marks.is_empty()
	for m: Dictionary in marks:
		if _marks.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 3
			_marks.add_child(gap)
		if m.has("pearls"):
			var ball := Ui.ball(14)
			ball.pearls = absf(float(m.pearls))
			_marks.add_child(ball)
		else:
			_marks.add_child(Glyph.of(str(m.get("icon", Effects.about_kind(str(m.get("kind", ""))).get("icon", ""))), 13.0, Color(_color, 0.85)))
		if str(m.get("value", "")) != "":
			_marks.add_child(Ui.label(str(m.value), 13, Color(_color, 0.9), "bold"))
