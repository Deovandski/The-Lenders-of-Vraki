class_name Chip
extends Button
## One fact in a few letters: a sign, a word, a value, and sometimes how long
## it lasts. Pressing it says in a sentence what it means, so the sentence
## isn't on the screen the rest of the time (white paper 14, "Chips").
##
##   Chip.make("ire", "+12", "bad")            a kind of data/chips.json
##   Chip.of({"kind": "mod-size", "value": "+25%", "tone": "good", "until": day})
##   Chip.of({"icon": "person", "name": who, "tone": "rival", "about": words})
##   Chip.row([chip, chip, …])                 as many lines as they need
##   Chip.rows(Effects.house(Game.g))          what the rules say, as chips
##
## What a chip can be told, all of it optional:
##   kind    an id of data/chips.json, which has the sign, word, tone, sentence
##   icon, name, about, tone    instead of the kind's own (already translated)
##   value   "+25%", "2 of 12"
##   pearls  money: the ball in its colour, instead of the sign
##   chance  0 to 1: how likely it is
##   until   the day it ends. The chip counts down, and is gone afterwards
##   color   its own colour instead of the tone's (a faction's)
##   small   true: only the sign and the value. The word is in what it says
##   more    more sentences, under the first
##   values  what fills the {names} in the kind's sentence
##   press   a Callable instead of the sentence
##
## In a Sheet, `chip(kind, func() -> String: …)` keeps the value up to date.

const HIGH := 28.0
## Longer words than this end in dots: the whole name is one press away.
const WIDE := 210.0

var data := {}
var _box := HBoxContainer.new()
var _value: Label
var _left: Label
var _ball: BallDot

## The value alone, for what changes every day.
var value := "":
	set(v):
		if v == value:
			return
		value = v
		if _value != null:
			_value.text = v
			_value.visible = v != ""


static func make(kind: String, value_ := "", tone := "") -> Chip:
	return of({"kind": kind, "value": value_} if tone == "" else {"kind": kind, "value": value_, "tone": tone})


static func of(what: Dictionary) -> Chip:
	var c := Chip.new()
	c.data = what
	c._fill()
	return c


static func rows(list: Array, small := false) -> HFlowContainer:
	return row(list.map(func(e: Dictionary) -> Chip: return of(e.merged({"small": true}) if small else e)))


static func row(chips: Array) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	h.mouse_filter = MOUSE_FILTER_IGNORE
	for c: Control in chips:
		h.add_child(c)
	return h


# ---------------------------------------------------------------- what it is

func _kind() -> Dictionary:
	return Effects.about_kind(str(data.get("kind", "")))


func icon_id() -> String:
	return str(data.get("icon", _kind().get("icon", "")))


## Its word: "Ire".
func word() -> String:
	return str(data.name) if data.has("name") else Words.of(_kind().get("name", ""))


func sentence() -> String:
	return str(data.about) if data.has("about") else Words.of(_kind().get("about", ""), data.get("values", {}))


func tint() -> Color:
	return data.color if data.has("color") else tone_color(str(data.get("tone", _kind().get("tone", ""))))


static func tone_color(tone: String) -> Color:
	match tone:
		"good": return Ui.GOOD
		"bad": return Ui.BAD
		"warn", "forway": return Ui.GOLD
		"rival": return Ui.RIVAL
		"fair", "neutral", "shark": return Ui.lane_color(tone)
	return Ui.PAPER


# ---------------------------------------------------------------- how it looks

func _fill() -> void:
	var color := tint()
	var small: bool = data.get("small", false)
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	size_flags_vertical = SIZE_SHRINK_CENTER
	_paint(color)
	_box.add_theme_constant_override("separation", 5)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box.offset_left = 9
	_box.offset_right = -9
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_box)
	if data.has("pearls"):
		_ball = Ui.ball(15)
		_ball.pearls = absf(float(data.pearls))
		_box.add_child(_ball)
	elif icon_id() != "":
		_box.add_child(Glyph.of(icon_id(), 15.0, color))
	if word() != "" and not small:
		var l := Ui.label(word(), 13, color.lerp(Ui.INK_LIGHT, 0.45))
		if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > WIDE:
			l.custom_minimum_size.x = WIDE
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_box.add_child(l)
	_value = Ui.label("", 13, color.lerp(Ui.INK_LIGHT, 0.15), "bold")
	_value.visible = false
	_box.add_child(_value)
	value = str(data.get("value", ""))
	if data.has("chance"):
		_box.add_child(Glyph.of("dice", 12.0, Color(color, 0.8)))
		_box.add_child(Ui.label(Words.percent(float(data.chance)), 12, Color(Ui.INK_LIGHT, 0.75)))
	if data.has("until"):
		_box.add_child(Glyph.of("clock", 12.0, Color(color, 0.8)))
		_left = Ui.label("", 12, Color(Ui.INK_LIGHT, 0.75))
		_box.add_child(_left)
	for c in _box.get_children():
		if c is Label:
			c.size_flags_vertical = SIZE_SHRINK_CENTER
			c.mouse_filter = MOUSE_FILTER_IGNORE
	_box.minimum_size_changed.connect(_measure)
	_measure()
	tooltip_text = word()
	pressed.connect(_tell)


func _paint(color: Color) -> void:
	var fill := Ui.NIGHT.lerp(color, 0.2)
	for state: Array in [["normal", fill, 0.55], ["hover", fill.lightened(0.07), 0.8], ["pressed", fill.darkened(0.2), 1.0], ["disabled", fill, 0.55]]:
		add_theme_stylebox_override(state[0], Ui.box(state[1], int(HIGH / 2.0), Color(color, state[2]), 1, 0))
	add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, int(HIGH / 2.0), Ui.GOLD, 2, 0))


## A button only measures its own text, and this one has none.
func _measure() -> void:
	custom_minimum_size = Vector2(_box.get_combined_minimum_size().x + 18.0, HIGH)


func _ready() -> void:
	if data.has("until"):
		Game.day_passed.connect(_count)
		_count()


func _count() -> void:
	if not Game.playing():
		return
	var left := int(data.until) - int(Game.g.day)
	visible = left > 0
	_left.text = VrakiDate.brief(maxi(1, left))


## Money that changes every day, on a chip made with `pearls`.
func money(pearls: float) -> void:
	_ball.pearls = pearls
	value = Ui.short(pearls)


## For a chip inside something that is pressed as a whole.
func quiet() -> Chip:
	mouse_filter = MOUSE_FILTER_IGNORE
	focus_mode = FOCUS_NONE
	return self


# ---------------------------------------------------------------- what it says

func _tell() -> void:
	if data.has("press"):
		Sound.play("tap")
		(data.press as Callable).call()
		return
	var pieces: Array = [sentence()] + data.get("more", [])
	if data.has("until"):
		pieces.append(Words.say("Until {date}.", {"date": VrakiDate.words(int(data.until))}))
	Chip.tell(self, word(), pieces, icon_id(), tint(), value if _ball == null else _money_words())


## On the chip there's only the ball. Here there's room for its name.
func _money_words() -> String:
	return Balls.words(_ball.pearls) if float(data.pearls) >= 0.0 else Words.say("−{n}", {"n": Balls.words(_ball.pearls)})


## A small card with the whole story of one thing, over whatever screen `from`
## is on.
static func tell(from: Control, title: String, sentences: Array, icon_ := "", color := Ui.INK_LIGHT, value_ := "") -> Modal:
	var over := from
	while over.get_parent() is Control:
		over = over.get_parent()
	var head := Ui.row([])
	if icon_ != "":
		head.add_child(Glyph.of(icon_, 22.0, color))
	head.add_child(Ui.title(title, 20))
	if value_ != "":
		var v := Ui.label(value_, 17, color, "bold")
		v.size_flags_vertical = SIZE_SHRINK_CENTER
		head.add_child(v)
	var m := Modal.open(over, [head])
	for s: Variant in sentences:
		if s is Control:
			m.body.add_child(s)
		elif str(s) != "":
			m.body.add_child(Ui.text(str(s), 15))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))
	return m
