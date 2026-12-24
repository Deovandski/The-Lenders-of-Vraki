extends Node
## Flick to scroll everywhere. From Sinoi the Fisherman's TouchScroll: a plain
## piece inside a list (a card, a label, a bar) that stops the touch would
## swallow the drag, so its mouse filter goes from STOP to PASS when it joins.
## Here buttons pass it on too, because most of a list is buttons: a button
## under a finger that starts to scroll lets go without being pressed.

const SLOP := 10.0

var _from := Vector2.ZERO
var _pressed: BaseButton = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Control:
			passes_touch(n))


static func in_list(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


static func passes_touch(c: Control) -> void:
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or c is ScrollContainer or c is LineEdit or c is TextEdit or c is ScrollBar or c is Slider:
		return
	if in_list(c):
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		if c is BaseButton:
			c.button_down.connect(_down.bind(c))


static func _down(b: BaseButton) -> void:
	var me: Node = b.get_tree().root.get_node("TouchScroll")
	me._pressed = b
	me._from = b.get_global_mouse_position()


## A finger that moved is scrolling, not pressing.
func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenDrag or event is InputEventMouseMotion) or not is_instance_valid(_pressed) or _pressed == null:
		return
	if not _pressed.button_pressed and not _pressed.is_pressed():
		_pressed = null
	elif DisplayServer.is_touchscreen_available() and _pressed.get_global_mouse_position().distance_to(_from) > SLOP and not _pressed.disabled:
		var b := _pressed
		_pressed = null
		b.disabled = true
		b.set_deferred("disabled", false)
