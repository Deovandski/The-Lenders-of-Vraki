class_name Modal
extends Control
## A card over the screen, with the rest darkened.

signal closed

var body := VBoxContainer.new()
var _wide := 420.0
var _tall := false
var _card := PanelContainer.new()
var _can_leave := true


## `tall`: takes the height there is, for long lists.
static func open(over: Node, pieces: Array, tall := false, can_leave := true, paper := false) -> Modal:
	var m := Modal.new()
	m._tall = tall
	m._can_leave = can_leave
	m._card.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER if paper else Ui.ROOM, 12, Ui.PAPER_EDGE if paper else Ui.EDGE, 1, 14))
	for p: Control in pieces:
		m.body.add_child(p)
	over.add_child(m)
	Sound.play("letter" if paper else "page")
	return m


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(Ui.NIGHT, 0.78)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dark.gui_input.connect(func(e: InputEvent) -> void:
		if _can_leave and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close.call_deferred())
	add_child(dark)
	add_child(_card)
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	_card.add_child(Ui.scroll(body))
	resized.connect(_fit)
	body.minimum_size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var w := minf(_wide, size.x - 24.0)
	var most := size.y - 32.0
	var h := most if _tall else minf(most, body.get_combined_minimum_size().y + 32.0)
	_card.size = Vector2(w, h)
	_card.position = ((size - _card.size) / 2.0).round()


func _unhandled_key_input(event: InputEvent) -> void:
	if _can_leave and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


static func tell(over: Node, title: String, words: String, button := "", then := Callable()) -> Modal:
	var m := open(over, [Ui.text(title, 22, Ui.INK, "title"), Ui.text(words, 16, Ui.INK)], false, not then.is_valid(), true)
	m.body.add_child(Ui.main_button(button if button != "" else Words.say("All right"), func() -> void:
		m.close()
		if then.is_valid():
			then.call()))
	return m


static func ask(over: Node, title: String, words: String, yes: String, then: Callable, no := "") -> Modal:
	var m := open(over, [Ui.title(title), Ui.text(words)])
	m.body.add_child(Ui.row([Ui.button(no if no != "" else Words.say("Not now"), func() -> void: m.close()), Ui.main_button(yes, func() -> void:
		m.close()
		then.call())]))
	return m
