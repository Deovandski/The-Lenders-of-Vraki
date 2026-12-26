class_name Ui
extends RefCounted
## The game's look, in one place: colours, letters, and the few pieces every
## screen is made of. Night ink for the room, warm paper for anything somebody
## wrote to you.

const NIGHT := Color("16121c")
const ROOM := Color("221b2b")
const RAISED := Color("33283f")
const EDGE := Color("4a3b59")
const PAPER := Color("f3e6cf")
const PAPER_EDGE := Color("cdb48a")
const INK := Color("2b1d22")
const INK_LIGHT := Color("f0e6da")
const DIM := Color("a899b0")
const GOLD := Color("f0b94d")
const GOOD := Color("86c98a")
const BAD := Color("ef7361")
const SHARK := Color("e0574a")
const NEUTRAL := Color("8fa3c9")
const FAIR := Color("77bd86")
const RIVAL := Color("c08be0")

## Wide enough for a thumb.
const TAP := 42.0

static var _theme: Theme
static var _fonts := {}
## What letters Alegreya doesn't have are taken from.
static var _others: Array[Font] = []


## Called by Language when the language changes: its letters come first, so
## Japanese and Chinese each get their own shapes.
static func use_letters(fonts: Array[Font]) -> void:
	_others = fonts
	for name: String in _fonts:
		_fonts[name].fallbacks = _letters_for(name)


static func _letters_for(name: String) -> Array[Font]:
	if name == "text":
		return _others
	# They come in one weight. The bold one is made from it.
	var out: Array[Font] = []
	for f in _others:
		var bold := FontVariation.new()
		bold.base_font = f
		bold.variation_embolden = 0.7
		out.append(bold)
	return out


static func font(name: String) -> Font:
	if not _fonts.has(name):
		match name:
			"title":
				var f := FontVariation.new()
				f.base_font = load("res://assets/fonts/Alegreya.ttf")
				f.variation_opentype = {"wght": 700}
				_fonts[name] = f
			_:
				# Numbers of one height and one width, so they don't dance as they count.
				var f := FontVariation.new()
				f.base_font = load("res://assets/fonts/AlegreyaSans-%s.ttf" % ("Bold" if name == "bold" else "Medium"))
				var server := TextServerManager.get_primary_interface()
				f.opentype_features = {server.name_to_tag("lnum"): 1, server.name_to_tag("tnum"): 1}
				_fonts[name] = f
		_fonts[name].fallbacks = _letters_for(name)
	return _fonts[name]


static func box(fill: Color, radius := 8, edge := Color.TRANSPARENT, width := 0, pad := 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(radius)
	if width > 0:
		b.border_color = edge
		b.set_border_width_all(width)
	b.set_content_margin_all(pad)
	return b


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font("text")
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK_LIGHT)
	t.set_stylebox("panel", "PanelContainer", box(ROOM, 10, EDGE, 1))
	_button(t, "Button", RAISED, INK_LIGHT, EDGE)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 6)
	t.set_constant("v_separation", "HFlowContainer", 6)
	t.set_stylebox("normal", "LineEdit", box(NIGHT, 8, EDGE, 1))
	t.set_stylebox("focus", "LineEdit", box(NIGHT, 8, GOLD, 1))
	t.set_color("font_color", "LineEdit", INK_LIGHT)
	t.set_stylebox("normal", "TextEdit", box(NIGHT, 8, EDGE, 1))
	t.set_stylebox("focus", "TextEdit", box(NIGHT, 8, GOLD, 1))
	t.set_stylebox("background", "ProgressBar", box(NIGHT, 4, EDGE, 1, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, 4, EDGE, 0, 0))
	t.set_stylebox("scroll", "VScrollBar", box(Color.TRANSPARENT, 3, EDGE, 0, 2))
	t.set_stylebox("grabber", "VScrollBar", box(EDGE, 3, EDGE, 0, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(DIM, 3, EDGE, 0, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(DIM, 3, EDGE, 0, 2))
	_theme = t
	return t


static func _button(t: Theme, type: String, fill: Color, text: Color, edge: Color) -> void:
	t.set_stylebox("normal", type, box(fill, 8, edge, 1, 8))
	t.set_stylebox("hover", type, box(fill.lightened(0.08), 8, edge.lightened(0.15), 1, 8))
	t.set_stylebox("pressed", type, box(fill.darkened(0.2), 8, GOLD, 1, 8))
	t.set_stylebox("disabled", type, box(Color(fill, 0.35), 8, Color(edge, 0.4), 1, 8))
	t.set_stylebox("focus", type, box(Color.TRANSPARENT, 8, GOLD, 2, 8))
	t.set_color("font_color", type, text)
	t.set_color("font_hover_color", type, text)
	t.set_color("font_pressed_color", type, text)
	t.set_color("font_focus_color", type, text)
	t.set_color("font_disabled_color", type, Color(DIM, 0.75))


# ---------------------------------------------------------------- pieces

static func label(text: String, size := 15, color := INK_LIGHT, face := "text") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(face))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Makes one line's letters smaller until it fits the width it has, never under
## `least`. The names of the balls are longer in some languages.
static func fit(l: Label, size: int, least: int) -> void:
	var f := l.get_theme_font("font")
	while size > least and l.size.x > 0.0 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x:
		size -= 1
	if l.get_theme_font_size("font_size") != size:
		l.add_theme_font_size_override("font_size", size)


## Text that wraps to the width it gets.
static func text(words: String, size := 15, color := INK_LIGHT, face := "text") -> Label:
	var l := label(words, size, color, face)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func title(words: String, size := 22, color := INK_LIGHT) -> Label:
	return text(words, size, color, "title")


static func button(words: String, press: Callable, fill := RAISED, color := INK_LIGHT) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size.y = TAP
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", font("bold"))
	paint(b, fill, color)
	b.pressed.connect(func() -> void: Sound.play("tap"))   # not heard when `press` has a sound of its own
	b.pressed.connect(press)
	return b


## The one button on a screen that moves things on.
static func main_button(words: String, press: Callable) -> Button:
	return button(words, press, GOLD, INK)


static func paint(b: Button, fill: Color, color := INK_LIGHT) -> void:
	var edge := fill.lightened(0.18)
	b.add_theme_stylebox_override("normal", box(fill, 8, edge, 1, 8))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.07), 8, edge, 1, 8))
	b.add_theme_stylebox_override("pressed", box(fill.darkened(0.18), 8, GOLD, 1, 8))
	b.add_theme_stylebox_override("disabled", box(Color(fill.darkened(0.45), 0.55), 8, Color(edge, 0.25), 1, 8))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, color)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.8))


static func row(children: Array, gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for c: Control in children:
		h.add_child(c)
	return h


static func column(children: Array, gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	for c: Control in children:
		v.add_child(c)
	return v


static func card(children: Array, fill := RAISED, edge := EDGE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, 10, edge, 1, 10))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(column(children, 6))
	return p


## A letter: paper with ink on it.
static func paper(children: Array) -> PanelContainer:
	return card(children, PAPER, PAPER_EDGE)


static func gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func ball(size := 16.0) -> BallDot:
	var b := BallDot.new()
	b.custom_minimum_size = Vector2(size, size)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## The ball and the number: the shortest way to write money.
static func short(pearls: float) -> String:
	return Balls.number(Balls.unit(pearls)[1])


static func bar(value: float, color: Color, height := 8.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 100.0
	b.step = 0.1
	b.value = value
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("fill", box(color, 4, color, 0, 0))
	return b


## A bar with lines where something happens, such as raids at 60.
static func marked_bar(marks: Array, color: Color, height := 10.0) -> ProgressBar:
	var b := bar(0.0, color, height)
	b.draw.connect(func() -> void:
		for m: float in marks:
			var x := b.size.x * (1.0 - m / 100.0 if b.is_layout_rtl() else m / 100.0)
			b.draw_line(Vector2(x, -2), Vector2(x, b.size.y + 2), Color(INK_LIGHT, 0.7), 1.5))
	return b


## "Two gates: Open offices in both regions."
static func titled(name: String, words: String) -> String:
	# i18n: A name or a year, and what's said about it
	return Words.say("{title}: {text}", {"title": name, "text": words})


## "1.3", "24".
static func times(n: float) -> String:
	return Words.number("%.1f" % n) if n < 10.0 else "%d" % roundi(n)


static func lane_color(lane: String) -> Color:
	return {"fair": FAIR, "neutral": NEUTRAL, "shark": SHARK}.get(lane, DIM)


static func scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_child(child)
	s.add_child(pad)
	return s


## Places a control. The size goes first: in a language read from the right, a
## control keeps its right edge when its size changes, so a place set before
## the size would move.
static func put(what: Control, at: Vector2, size: Vector2) -> void:
	what.size = size
	what.position = at


## Everything out of a box, now.
static func empty(box_: Node) -> void:
	for c in box_.get_children():
		box_.remove_child(c)
		c.queue_free()
