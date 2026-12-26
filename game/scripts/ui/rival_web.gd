class_name RivalWeb
extends Control
## The rivals around your house, and the lines between them: green for
## friends, red and broken for enemies, thicker the more they mean it. The
## lines to the house in the middle are what they think of you.
##
##   var web := RivalWeb.make(who); web.picked.connect(…)

signal picked(id: String)

## As tall as this, or half of a low screen.
const HIGH := 296.0
const LOW := 216.0
const NAME := 13

var who := ""
var _faces: Array[RivalFace] = []


static func make(chosen: String) -> RivalWeb:
	var w := RivalWeb.new()
	w.who = chosen
	w.size_flags_horizontal = SIZE_EXPAND_FILL
	for id: String in Rivals.alive(Game.g):
		var px := 44.0 + 6.0 * Rivals.power(Game.g, id)
		var f := RivalFace.of(id, px, func() -> void: w.picked.emit(id))
		f.chosen = id == chosen
		w._faces.append(f)
		w.add_child(f)
	w.resized.connect(w._place)
	return w


func _ready() -> void:
	custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.48, LOW, HIGH)


## On an oval, whoever is strongest on top.
func _place() -> void:
	var middle := _middle()
	var n := _faces.size()
	for i in n:
		var turn := -PI / 2.0 + TAU * i / maxf(1.0, n)
		var px := _faces[i].custom_minimum_size.x
		var reach := Vector2(size.x / 2.0 - px / 2.0 - 14.0, middle.y - px / 2.0 - 4.0)
		reach.x = minf(reach.x, 210.0)
		Ui.put(_faces[i], (middle + reach * Vector2.from_angle(turn) - Vector2(px, px) / 2.0).round(), Vector2(px, px))
	queue_redraw()


func _middle() -> Vector2:
	return Vector2(size.x / 2.0, (size.y - 16.0) / 2.0)


func _at(f: RivalFace) -> Vector2:
	return f.position + f.size / 2.0


func _draw() -> void:
	var g := Game.g
	var middle := _middle()
	var least := float(Rivals.rules().ties.friends_from)
	for i in _faces.size():
		for j in range(i + 1, _faces.size()):
			var t := Rivals.tie(g, _faces[i].id, _faces[j].id)
			if absf(t) >= least:
				line(self, _at(_faces[i]), _at(_faces[j]), t, 1.0 if who in ["", _faces[i].id, _faces[j].id] else 0.3)
	for f in _faces:
		if Rivals.owned(g, f.id):   # a chain of your own
			draw_line(middle, _at(f), Color(Ui.PAPER, 0.9 if who in ["", f.id] else 0.45), 4.0, true)
			continue
		var m := Rivals.mood(g, f.id)
		line(self, middle, _at(f), m, 0.9 if who in ["", f.id] else 0.45)
	# Your house.
	draw_circle(middle, 21.0, Ui.NIGHT, true, -1.0, true)
	draw_circle(middle, 19.0, Ui.GOLD, true, -1.0, true)
	draw_circle(middle, 17.0, Ui.ROOM, true, -1.0, true)
	Glyph.paint(self, "house", middle, 22.0, Ui.PAPER)
	for f in _faces:
		var words := Rivals.name_of(f.id)
		var font := Ui.font("bold")
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME).x
		var at := Vector2(clampf(_at(f).x - w / 2.0, 2.0, maxf(2.0, size.x - w - 2.0)), f.position.y + f.size.y + 14.0)
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, 5, Ui.ROOM)
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, Ui.GOLD if f.chosen else Ui.INK_LIGHT)


## A friendship is a whole line, a feud a broken one, so it doesn't take
## colours to tell them apart.
static func line(on: CanvasItem, a: Vector2, b: Vector2, feeling: float, strength := 1.0) -> void:
	var wide := 1.5 + 3.0 * absf(feeling) / 100.0
	var color := Color(Ui.DIM, 0.5 * strength)
	if feeling >= 15.0:
		color = Color(Ui.GOOD, 0.85 * strength)
	elif feeling <= -15.0:
		color = Color(Ui.BAD, 0.85 * strength)
		on.draw_dashed_line(a, b, color, wide, 7.0, true, true)
		return
	on.draw_line(a, b, color, wide, true)
