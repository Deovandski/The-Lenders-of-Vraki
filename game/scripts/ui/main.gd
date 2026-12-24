extends Control
## The one scene: the title while there's no game, the game while there is.

var screen: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Game.opened.connect(_show)
	_show()


func _show() -> void:
	if screen != null:
		screen.queue_free()
	screen = PlayScreen.new() if Game.playing() else TitleScreen.new()
	add_child(screen)
