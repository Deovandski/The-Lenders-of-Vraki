extends Node
## The running game: its state (`g`, see Sim), the clock, and what happens
## around a council. Screens read `g`, call the rules in scripts/sim/, and
## redraw when `changed` or `day_passed` says so.
##
## The clock is the real one: one second is one day (decided, 2026-12-24).
## When the app was closed, asleep or in the background, the days that passed
## are played at once, but never past the next council, and the steward
## doesn't work then (decided the same day).

signal opened            ## another game was started or loaded, or closed
signal day_passed
signal changed           ## the player did something
signal council_began
signal came_back(report: Dictionary)
signal ended
signal medal(id: String)

## More real seconds than this between two frames counts as having been away.
const AWAY_AFTER := 5.0
const SAVE_EVERY := 30.0
const STEWARD_WAITS := 6.0

var g: Dictionary = {}
var paused := false
## Dev Mode's: how many days a second.
var speed := 1.0
## Seconds until the steward holds the council that's on, or -1.
var steward_in := -1.0

var _last := 0.0
var _part := 0.0
var _since_save := 0.0
var _council_shown := false
var _end_shown := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = Time.get_unix_time_from_system()


func playing() -> bool:
	return not g.is_empty()


# ---------------------------------------------------------------- opening and closing

## With the guide, unless it was finished or closed once on this device.
func start(name: String, backer: String) -> void:
	var state := House.new_game(name, backer)
	if Saves.settings().get("guide", "") == "":
		Tutorial.begin(state, true)
	_open(state)


## Opens a saved game. `catch_up`: play the days since it was left (only the
## running game; a save from the list goes on from its own day).
func open_save(state: Dictionary, catch_up := false) -> void:
	var left := float(state.get("saved_at", 0.0))
	_open(state)
	if catch_up and left > 0.0 and not paused:
		_away(Time.get_unix_time_from_system() - left)


## Dev Mode's: plays a test house (scripts/sim/test_houses.gd). The player's own
## is written down first and stays as it was: a test house never takes its
## place, saves itself or earns an achievement.
func try_out(state: Dictionary) -> void:
	keep()
	state.test = true
	speed = 1.0
	_open(state)


func testing() -> bool:
	return g.get("test", false)


func _open(state: Dictionary) -> void:
	g = state
	paused = bool(g.get("paused", false))
	steward_in = -1.0
	_part = 0.0
	_council_shown = false
	_end_shown = false
	_last = Time.get_unix_time_from_system()
	Mods.dirty()
	Ledger.of(g)
	# A save from before the borrowers had names gets them now.
	for id: String in g.towns:
		Borrowers.look_all(g, id)
	keep()
	opened.emit()


func close() -> void:
	keep()
	g = {}
	opened.emit()


## Writes the running game, so closing the app loses nothing. A finished game
## isn't kept: a game over is final. Neither is a test house.
func keep() -> void:
	if g.is_empty() or testing():
		return
	if g.over != "" or g.ending != "":
		Saves.clear_now()
		return
	g.paused = paused
	Saves.save_now(g)
	_since_save = 0.0


## The day with the part of it that has passed, for whoever is walking.
func today() -> float:
	return float(g.day) + (minf(_part, 1.0) if not g.is_empty() else 0.0)


## The guide is closed, or done. It doesn't come back by itself, in this house
## or the next.
func leave_guide() -> void:
	var held := Tutorial.holds(g)
	Tutorial.leave(g)
	if not testing():
		Saves.set_setting("guide", "seen")
	if held:
		paused = false
	changed.emit()


func set_paused(on: bool) -> void:
	paused = on
	changed.emit()


# ---------------------------------------------------------------- the clock

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST]:
		keep()


func _process(_delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	var real := clampf(now - _last, 0.0, 1e9)
	_last = now
	if g.is_empty():
		return
	g.seconds = float(g.seconds) + minf(real, AWAY_AFTER)
	_since_save += real
	if _since_save > SAVE_EVERY:
		keep()
	if House.waiting(g):
		_waiting(real)
		return
	_council_shown = false
	if paused:
		return
	if real > AWAY_AFTER:
		_away(real)
		return
	_part += real * speed
	var days := mini(int(_part), 400)
	if days <= 0:
		return
	_part = fmod(_part, 1.0)
	for i in days:
		if not Sim.step(g):
			break
		if int(g.day) % 10 == 0:
			Stewards.work(g)
			if g.steward.on:
				Steward.work(g)
	_medals()
	day_passed.emit()


## The clock is stopped: say so once, and let the steward count down.
func _waiting(real: float) -> void:
	if g.over != "" or g.ending != "":
		if not _end_shown:
			_end_shown = true
			_medals()
			keep()
			ended.emit()
		return
	if not _council_shown:
		_council_shown = true
		if not (g.council as Dictionary).is_empty() and not testing():
			Saves.save_as_new(g, true)
		keep()
		steward_in = STEWARD_WAITS if g.steward.on and Steward.dares(g) else -1.0
		council_began.emit()
	if steward_in >= 0.0:
		steward_in -= real * maxf(1.0, minf(speed, 20.0))
		if steward_in < 0.0:
			Steward.hold_council(g)
			_council_shown = false
			changed.emit()


## A long gap: the days pass at once, up to the next council.
func _away(real: float) -> void:
	var before := {"money": float(g.money), "lifetime": float(g.lifetime), "day": int(g.day), "news": (g.news as Array).size()}
	var days := Sim.run(g, int(minf(real, VrakiDate.next_council(int(g.day)) - int(g.day))), true)
	if days < 30:
		day_passed.emit()
		return
	_medals()
	keep()
	day_passed.emit()
	came_back.emit({"days": days, "real": real, "earned": float(g.lifetime) - before.lifetime, "stopped": House.waiting(g)})


func _medals() -> void:
	if testing():
		return
	for id: String in Saves.add_medals(Achievements.earned(g)):
		medal.emit(id)


# ---------------------------------------------------------------- what the player does

## Runs one of the rules and tells every screen. Returns what the rule did.
func act(what: Callable) -> Variant:
	var out: Variant = what.call()
	# Written down within two seconds: a closed tab doesn't undo a decision.
	_since_save = maxf(_since_save, SAVE_EVERY - 2.0)
	_medals()
	changed.emit()
	return out


## The council is over; the clock runs again.
func close_council() -> void:
	if House.end_council(g):
		_council_shown = false
		steward_in = -1.0
		keep()
		changed.emit()


func dismiss_notice() -> void:
	(g.notices as Array).pop_front()
	_council_shown = false
	changed.emit()
