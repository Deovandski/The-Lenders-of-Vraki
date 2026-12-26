extends CanvasLayer
## Short messages that fade by themselves, on top of every screen.

const STAY := 2.6
const UNDER := 64.0

var _box: VBoxContainer


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	under(UNDER)
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)
	Game.medal.connect(func(id: String) -> void:
		for a: Dictionary in Achievements.all():
			if a.id == id:
				say(Words.say("Achievement: {name}", {"name": Words.of(a.name)}), Ui.GOLD))


## How far from the top they start, so they don't cover the guide.
func under(y: float) -> void:
	_box.offset_top = y


func say(text: String, color := Ui.INK_LIGHT) -> void:
	if color == Ui.BAD:
		Sound.play("no")
	while _box.get_child_count() > 2:
		var old := _box.get_child(0)
		_box.remove_child(old)
		old.queue_free()
	var card := PanelContainer.new()
	card.theme = Ui.theme()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", Ui.box(Ui.NIGHT, 10, color, 1, 10))
	var label := Ui.label(text, 14, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(label)
	_box.add_child(card)
	var fade := card.create_tween()
	fade.tween_interval(STAY)
	fade.tween_property(card, "modulate:a", 0.0, 0.4)
	fade.tween_callback(card.queue_free)
