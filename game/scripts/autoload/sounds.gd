extends Node
## Plays the sound effects (data/sounds.json, assets/sfx/). Call it as
## Sound.play("lend") (scripts/ui/sound.gd), never by its autoload name.
##
## A screen plays the sounds of what the player does. What happens by itself
## (a late loan, a raid, a signature) is heard here, by comparing each day
## with the one before: the rules know nothing about sound.
##
## The buses are in default_bus_layout.tres, because on the web a bus that is
## added while the game runs never reaches the speakers (learned in Sinoi the
## Fisherman). "Music" is there for Deovandski's tracks.

const VOICES := 8
## The most that start in one frame.
const AT_ONCE := 3

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _files := {}
var _wanted: Array[String] = []
var _last := {}          # sound -> when it last played, in seconds
var _before := {}        # what the house looked like yesterday


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = Sound.BUS
		add_child(p)
		_voices.append(p)
	set_volume(volume())
	Game.opened.connect(func() -> void: _before = _look() if Game.playing() else {})
	Game.day_passed.connect(_listen)
	Game.changed.connect(func() -> void: _before = _look() if Game.playing() else {})
	Game.council_began.connect(func() -> void:
		if not (Game.g.notices as Array).is_empty():
			play("warning")
		else:
			play("council"))
	Game.came_back.connect(func(_r: Dictionary) -> void: play("back"))
	Game.ended.connect(func() -> void: play("over" if Game.g.over != "" else "ended"))
	Game.medal.connect(func(_id: String) -> void: play("medal"))


# ---------------------------------------------------------------- how loud

## The choice in Settings: a key of sounds.json's `volumes`.
func volume() -> String:
	var v: String = str(Saves.settings().get("sounds", "normal"))
	return v if Sound.data().volumes.has(v) else "normal"


func choose(id: String) -> void:
	Saves.set_setting("sounds", id)
	set_volume(id)


func set_volume(id: String) -> void:
	var level := float(Sound.data().volumes[id]) * float(Sound.data().overall)
	var bus := AudioServer.get_bus_index(Sound.BUS)
	AudioServer.set_bus_mute(bus, level <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(level, 0.001)))


# ---------------------------------------------------------------- playing

func play(id: String) -> void:
	if not id in _wanted:
		_wanted.append(id)


## Once a frame, so a button that does something is heard for what it does
## and not for being a button.
func _process(_delta: float) -> void:
	if _wanted.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var list := _wanted
	_wanted = []
	if list.size() > 1:
		list.erase("tap")
	if list.size() > 1:
		list.erase("page")
	for id in list.slice(0, AT_ONCE):
		var s: Dictionary = Sound.data().sounds[id]
		if now - float(_last.get(id, -1000.0)) < float(s.gap):
			continue
		_last[id] = now
		_start(id)


## One sound, now, instead of anything else this frame.
func hear(id: String) -> void:
	_wanted.clear()
	_start(id)


func _start(id: String) -> void:
	var s: Dictionary = Sound.data().sounds[id]
	if not _files.has(id):
		_files[id] = load(Sound.path(id))
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = _files[id]
	p.volume_db = linear_to_db(float(s.level))
	p.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * float(s.vary)
	p.play()


# ---------------------------------------------------------------- what happens by itself

func _look() -> Dictionary:
	var g := Game.g
	var shops := {"ready": 0, "late": 0, "rival": 0}
	for t: Dictionary in g.towns.values():
		for s: Dictionary in t.shops:
			if shops.has(s.s):
				shops[s.s] += 1
	return {
		"day": int(g.day), "ready": shops.ready, "late": shops.late, "rival": shops.rival,
		"raid": int(g.stats.get("raids", 0)), "battalion": int(g.stats.get("bled", 0)),
		"signature": int(g.forway.signatures), "question": int(g.yearly != "") + AdventurersSheet.waiting(),
		"missing": (g.get("adv", {}).get("gone", []) as Array).filter(func(m: Dictionary) -> bool: return m.kind == "adv" and m.s == "missing").size(),
	}


func _listen() -> void:
	if not Game.playing():
		return
	var now := _look()
	var before := _before
	_before = now
	# Months played at once while the game was away are told in words.
	if before.is_empty() or now.day - before.day > 30:
		return
	# The worst first, because only a few are heard at once.
	for id: String in ["battalion", "signature", "raid", "question", "rival"]:
		if now[id] > before[id]:
			play(id)
	# A steward sees to these, so there's nothing to call the player for.
	if not Game.g.steward.on:
		if now.missing > before.missing:
			play("late")
		for id: String in ["late", "ready"]:
			if now[id] > before[id]:
				play(id)
