class_name Sign
extends RefCounted
## A small square button with a drawn sign instead of a word. The word is its
## tooltip, and what a screen reader says.


static func button(kind: String, words: String, press: Callable, fill := Ui.RAISED) -> Button:
	var b := Ui.button("", press, fill)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(Ui.TAP, Ui.TAP)
	b.tooltip_text = words
	b.accessibility_name = words
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(func() -> void: _paint(art, kind, Color(Ui.INK_LIGHT, 0.35) if b.disabled else Ui.INK_LIGHT))
	b.add_child(art)
	return b


static func _paint(on: Control, kind: String, ink: Color) -> void:
	var c := on.size / 2.0
	match kind:
		"closer", "further":
			on.draw_line(c - Vector2(7, 0), c + Vector2(7, 0), ink, 2.5, true)
			if kind == "closer":
				on.draw_line(c - Vector2(0, 7), c + Vector2(0, 7), ink, 2.5, true)
		"map":
			# A pin standing on the map.
			on.draw_circle(c - Vector2(0, 4), 6.0, ink, true, -1.0, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -1), c + Vector2(5, -1), c + Vector2(0, 9)]), ink)
			on.draw_circle(c - Vector2(0, 4), 2.2, Ui.NIGHT, true, -1.0, true)
