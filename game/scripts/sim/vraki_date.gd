class_name VrakiDate
extends RefCounted
## The Vraki calendar (data/calendar.json): 365 days in 4 months, 73 weeks of
## 5. The game counts days from day 0, the first of Asa, 700 A.G.

const YEAR := 365


static func config() -> Dictionary:
	return Db.data("calendar")


static func first_year() -> int:
	return int(config().start_year)


static func year(day: int) -> int:
	return first_year() + day / YEAR


## The day a year begins.
static func start_of(which: int) -> int:
	return (which - first_year()) * YEAR


static func last_day() -> int:
	return start_of(int(config().end_year))


## [month name, day of the month], for a day of the game.
static func month(day: int) -> Array:
	var left := posmod(day, YEAR)
	for m: Dictionary in config().months:
		if left < int(m.days):
			return [str(m.name), left + 1, str(m.season)]
		left -= int(m.days)
	return ["", 1, ""]


static func ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return "%d%s" % [n, {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]


## "Paulin 14th, 1039 A.G."
static func words(day: int) -> String:
	var m := month(day)
	return "%s %s, %d %s" % [m[0], ordinal(m[1]), year(day), config().era]


## The day of the year the gathering in Paulin falls on.
static func gathering_day() -> int:
	var at: Dictionary = config().gathering
	var before := 0
	for m: Dictionary in config().months:
		if m.name == at.month:
			return before + int(at.day) - 1
		before += int(m.days)
	return 0


## The next council after a day (the first of Asa, every five years).
static func next_council(day: int) -> int:
	var every := int(config().council_years) * YEAR
	return (day / every + 1) * every


static func is_council(day: int) -> bool:
	return day > 0 and day % (int(config().council_years) * YEAR) == 0


static func is_succession(day: int) -> bool:
	return day > 0 and day % (int(config().generation_years) * YEAR) == 0 and day < last_day()


## "2 years", "40 days": how long until something, in the game's own time.
static func span(days: int) -> String:
	if days >= YEAR * 2:
		return "%d years" % (days / YEAR)
	if days >= 60:
		return "%d months" % (days / 30)
	return "1 day" if days == 1 else "%d days" % days


## Real time for a number of days: one second each.
static func real_time(days: int) -> String:
	if days >= 3600:
		return "%d h %d min" % [days / 3600, days % 3600 / 60]
	if days >= 60:
		return "%d min" % (days / 60)
	return "%d s" % days
