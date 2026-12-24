class_name Sound
extends RefCounted
## A sound effect from anywhere:
##
##   Sound.play("lend")
##
## It reaches the "Sounds" autoload by its path, so a script that uses it
## still loads in the headless tests, where there are no autoloads (then it
## does nothing).

const BUS := "SFX"


static func data() -> Dictionary:
	return Db.data("sounds")


static func path(id: String) -> String:
	return "res://assets/sfx/%s.ogg" % id


static func _player() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Sounds") if tree != null else null


static func play(id: String) -> void:
	var p := _player()
	if p != null:
		p.play(id)


## Now, however short ago it last played: Dev Mode's list.
static func hear(id: String) -> void:
	var p := _player()
	if p != null:
		p.hear(id)


static func volume() -> String:
	var p := _player()
	return p.volume() if p != null else "normal"


static func set_volume(id: String) -> void:
	var p := _player()
	if p != null:
		p.choose(id)
