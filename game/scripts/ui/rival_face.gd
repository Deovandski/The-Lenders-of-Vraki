class_name RivalFace
extends Button
## A rival's portrait: young, grown or old, and glad, usual or cross, in a
## frame that says how they feel about the house. The pictures are drawn by
## tools/shark_portraits.py: a row for each shark, in the order of sharks.json.
##
##   RivalFace.of("genzo", 96.0)                   as they are today
##   RivalFace.of("genzo", 48.0, press)            one to press
##   RivalFace.paint(canvas, "genzo", at, 34.0)    on something that draws itself
##
## A faction has no face: its flag stands there instead.

const CELL := 48.0
## Young until here, old from here: shares of their own life.
const GROWN := 0.42
const OLD := 0.72

static var _sheet: Texture2D
static var _rows := {}

var id := ""
var chosen := false:
	set(v):
		chosen = v
		queue_redraw()
## The feeling is left out for somebody who is gone.
var past := false


static func of(who: String, px: float, press := Callable()) -> RivalFace:
	var f := RivalFace.new()
	f.id = who
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_horizontal = SIZE_SHRINK_BEGIN
	f.size_flags_vertical = SIZE_SHRINK_CENTER
	f.tooltip_text = Rivals.name_of(who)
	f.texture_filter = TEXTURE_FILTER_NEAREST if px >= CELL else TEXTURE_FILTER_LINEAR
	for state in ["normal", "hover", "pressed", "disabled"]:
		f.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	f.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, 6, Ui.GOLD, 2, 0))
	if press.is_valid():
		f.pressed.connect(press)
	else:
		f.mouse_filter = MOUSE_FILTER_IGNORE
		f.focus_mode = FOCUS_NONE
	return f


func _draw() -> void:
	paint(self, id, size / 2.0, minf(size.x, size.y), chosen, past)


static func stance_color(stance: String) -> Color:
	match stance:
		"yours": return Ui.PAPER
		"friend": return Ui.GOOD
		"friendly": return Ui.GOOD.lerp(Ui.DIM, 0.45)
		"unfriendly": return Ui.GOLD
		"enemy": return Ui.BAD
	return Ui.DIM


## The square of the sheet with somebody's face on it today.
static func part(g: Dictionary, who: String, gone := false) -> Rect2:
	if _rows.is_empty():
		for i in Rivals.all().size():
			_rows[Rivals.all()[i].id] = i
	var age := Rivals.age(g, who)
	var stance := "wary" if gone else Rivals.stance(g, who)
	var column := (0 if age < GROWN else (2 if age > OLD else 1)) * 3
	column += 0 if stance in ["friend", "friendly", "yours"] else (2 if stance in ["unfriendly", "enemy"] else 1)
	return Rect2(column * CELL, int(_rows[who]) * CELL, CELL, CELL)


static func paint(on: CanvasItem, who: String, at: Vector2, px: float, picked := false, gone := false) -> void:
	var g := Game.g
	var box := Rect2(at - Vector2(px, px) / 2.0, Vector2(px, px))
	var ring := Ui.EDGE if gone else stance_color(Rivals.stance(g, who))
	var wide := 3 if px >= 40.0 else 2
	if picked:
		on.draw_style_box(Ui.box(Ui.GOLD, 7, Ui.NIGHT, 1, 0), box.grow(3.0))
	if Rivals.is_shark(who):
		on.draw_style_box(Ui.box(Ui.NIGHT, 5, ring, 0, 0), box)
		if _sheet == null:
			_sheet = load("res://assets/sharks.png")
		on.draw_texture_rect_region(_sheet, box.grow(-1.0), part(g, who, gone), Color(0.62, 0.58, 0.66) if gone else Color.WHITE)
	else:
		on.draw_style_box(Ui.box(Rivals.color(who).darkened(0.55), 5, ring, 0, 0), box)
		Glyph.paint(on, "flag", at, px * 0.6, Rivals.color(who).lightened(0.2))
	on.draw_style_box(Ui.box(Color.TRANSPARENT, 5, ring, wide, 0), box)
