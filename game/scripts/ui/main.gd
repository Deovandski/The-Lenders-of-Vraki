extends Control
## The one scene: the title while there's no game, the game while there is.

var screen: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Game.opened.connect(_show)
	# In another language every screen is made again, with Settings still open.
	Language.changed.connect(func() -> void:
		var picking := screen != null and screen.find_children("*", "Modal", true, false).size() > 0
		_show()
		if picking:
			Menus.settings(screen))
	_show()


func _show() -> void:
	if screen != null:
		screen.queue_free()
	screen = PlayScreen.new() if Game.playing() else TitleScreen.new()
	add_child(screen)
