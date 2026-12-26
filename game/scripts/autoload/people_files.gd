extends Node
## Fetches the people of a region in a browser. Four files of about 2 MB would
## make the game's own download half as big again, so they lie next to it, in
## people/ (tools/web-game.ts puts them there), and a region's file comes when
## the first office opens there. Until then its borrowers have no names, and
## nothing else is different. Everywhere else the files are in the game, and
## this does nothing.

## Seconds until it's tried again, doubled each time it fails.
const AGAIN := 20.0

var _busy := false
var _wait := 0.0
var _failed := 0


func _ready() -> void:
	set_process(OS.has_feature("web"))


func _process(delta: float) -> void:
	_wait -= delta
	if not _busy and _wait <= 0.0 and not People.wanted.is_empty():
		_fetch(People.wanted.keys()[0])


func _fetch(region: String) -> void:
	_busy = true
	var file := await Beside.fetch(self, "people/%s.vppl" % region)
	_busy = false
	if file.is_empty() or People.take(region, file) == null:
		_failed += 1
		_wait = AGAIN * pow(2.0, mini(_failed, 5) - 1)
		return
	_failed = 0
	if Game.playing():
		Game.act(func() -> void: Borrowers.arrived(Game.g, region))
