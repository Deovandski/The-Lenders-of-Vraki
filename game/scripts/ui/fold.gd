class_name Fold
extends PanelContainer
## A panel that is one line until somebody wants to read it: a title, a few
## chips that sum it up, and the text inside. After the FastTab of
## Deovandski's websites (white paper 14, "Panels that open").
##
##   add_child(Fold.make("town-history", Words.say("History"), func() -> Array: return [Ui.text(…)], chips))
##
## `inside` makes its pieces only once it's opened, so a long history costs
## nothing while it's closed. A panel that was opened stays open while the
## page is built again, and on the next town: `id` says which panel it is.

static var _open := {}

var _id := ""
var _inside: Callable
var _head := Button.new()
var _line := HBoxContainer.new()
var _box := VBoxContainer.new()
var _arrow := Control.new()
var _body: VBoxContainer = null


static func make(id: String, title: String, inside: Callable, chips: Array = [], icon := "", open_first := false) -> Fold:
	var f := Fold.new()
	f._id = id
	f._inside = inside
	if not _open.has(id):
		_open[id] = open_first
	f._fill(title, chips, icon)
	return f


## The tests open every one.
static func open_all(ids: Array) -> void:
	for id: String in ids:
		_open[id] = true


static func forget() -> void:
	_open.clear()


func is_open() -> bool:
	return _open.get(_id, false)


func _fill(title: String, chips: Array, icon: String) -> void:
	add_theme_stylebox_override("panel", Ui.box(Color(Ui.RAISED, 0.55), 10, Color(Ui.EDGE, 0.7), 1, 0))
	size_flags_horizontal = SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 0)
	add_child(_box)
	for state in ["normal", "hover", "pressed", "disabled"]:
		_head.add_theme_stylebox_override(state, Ui.box(Color(Ui.INK_LIGHT, {"hover": 0.05, "pressed": 0.09}.get(state, 0.0)), 10, Ui.EDGE, 0, 0))
	_head.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, 10, Ui.GOLD, 2, 0))
	_head.size_flags_horizontal = SIZE_EXPAND_FILL
	_line.add_theme_constant_override("separation", 7)
	_line.mouse_filter = MOUSE_FILTER_IGNORE
	_line.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_line.offset_left = 10
	_line.offset_right = -10
	_head.add_child(_line)
	if icon != "":
		_line.add_child(Glyph.of(icon, 16.0, Ui.DIM))
	var name_ := Ui.text(title, 14, Ui.INK_LIGHT, "bold")
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_.size_flags_vertical = SIZE_SHRINK_CENTER
	name_.mouse_filter = MOUSE_FILTER_IGNORE
	_line.add_child(name_)
	for c: Control in chips:
		if c is Chip:
			(c as Chip).quiet()
		_line.add_child(c)
	_arrow.custom_minimum_size = Vector2(12, 12)
	_arrow.size_flags_vertical = SIZE_SHRINK_CENTER
	_arrow.mouse_filter = MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void:
		var c := _arrow.size / 2.0
		var up := -1.0 if is_open() else 1.0
		_arrow.draw_polyline(PackedVector2Array([c + Vector2(-5, -2.5 * up), c + Vector2(0, 2.5 * up), c + Vector2(5, -2.5 * up)]), Ui.DIM, 2.0, true))
	_line.add_child(_arrow)
	_line.minimum_size_changed.connect(_measure)
	_measure()
	_head.pressed.connect(func() -> void:
		Sound.play("page")
		_open[_id] = not is_open()
		_show())
	_box.add_child(_head)
	_show()


func _measure() -> void:
	_head.custom_minimum_size.y = maxf(Ui.TAP, _line.get_combined_minimum_size().y + 10.0)


func _show() -> void:
	_arrow.queue_redraw()
	if _body != null:
		_box.remove_child(_body)
		_body.queue_free()
		_body = null
	if not is_open():
		return
	var pad := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		pad.add_theme_constant_override(side, 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	pad.add_child(Ui.column(_inside.call(), 8))
	_body = Ui.column([pad], 0)
	_box.add_child(_body)
