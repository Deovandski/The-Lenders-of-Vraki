class_name ShopSigns
extends RefCounted
## The signs over the shops' roofs on the map: somebody who'd borrow, how far a
## loan is, what's ready, what's late, and the numbers that float up.

const POP_TIME := 1.3


## Shops grow with the town's trust, one after another.
static func floors(t: Dictionary, i: int) -> int:
	return clampi(1 + int(float(t.loyalty) * 2.4 + (i * 7 % 10) / 10.0 - float(t.strain) / 25.0), 1, 3)


## What a shop wants, over its roof.
static func over(on: CanvasItem, at: Vector2, s: Dictionary, i: int, day: int, time: float) -> void:
	match str(s.s):
		"idle":
			_disc(on, at, Ui.PAPER)
			Glyph.paint(on, "plus", at, 11.0, Ui.INK)
		"out":
			var left := clampf(float(int(s.d) - day) / float(Lending.eco().loan_days), 0.0, 1.0)
			_disc(on, at, Ui.ROOM)
			on.draw_arc(at, 5.5, -PI / 2, -PI / 2 + TAU * maxf(0.04, 1.0 - left), 24, Ui.lane_color(s.t), 4.0, true)
		"ready":
			at.y += sin(time * 5.0 + i) * 2.5
			tag(on, at, float(s.o), Ui.PAPER, Ui.INK)
		"late":
			at.x += sin(time * 22.0) * 1.2 if fmod(time + i, 2.2) < 0.35 else 0.0
			tag(on, at, Lending.owed(s, day), Ui.SHARK, Color.WHITE, "!")
		"rival":
			on.draw_line(at + Vector2(0, 10), at + Vector2(0, -8), Color("3a2a44"), 2.0, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(13, -4), at + Vector2(0, 1)]), Rivals.color(str(s.get("w", ""))) if str(s.get("w", "")) != "" else Color("9a5cc0"))


static func _disc(on: CanvasItem, at: Vector2, fill: Color) -> void:
	on.draw_circle(at, 10.0, Ui.NIGHT, true, -1.0, true)
	on.draw_circle(at, 9.0, fill, true, -1.0, true)


static func tag(on: CanvasItem, at: Vector2, pearls: float, fill_: Color, ink: Color, mark := "") -> void:
	var f := Ui.font("bold")
	var words := mark + Ui.short(pearls)
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var box := Rect2(at.x - w / 2.0 - 13.0, at.y - 10.0, w + 24.0, 19.0)
	on.draw_style_box(Ui.box(fill_, 9, Ui.NIGHT, 1, 0), box)
	on.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 4, box.end.y - 1), Vector2(at.x + 4, box.end.y - 1), Vector2(at.x, box.end.y + 5)]), fill_)
	BallDot.paint(on, Vector2(box.position.x + 10.0, at.y - 0.5), 5.5, Balls.color(pearls))
	on.draw_string(f, Vector2(box.position.x + 18.0, at.y + 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


## Numbers floating up: {at, text, t (seconds so far), color}.
static func draw_pops(on: CanvasItem, pops: Array) -> void:
	for q: Dictionary in pops:
		var f := Ui.font("bold")
		var w := f.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at: Vector2 = q.at + Vector2(-w / 2.0, -28.0 * ease(q.t / POP_TIME, 0.4))
		var fade := clampf((POP_TIME - q.t) * 2.5, 0.0, 1.0)
		on.draw_string_outline(f, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(Ui.NIGHT, fade))
		on.draw_string(f, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(q.color, fade))
