class_name VrakiDate
extends RefCounted
## The Vraki calendar: 365 days in 4 months, 73 weeks of 5. The months are
## Vraki Atlas's (world/calendar.json), the game's own years are in
## data/calendar.json. The game counts days from day 0, the first of Asa, 700
## A.G.

const YEAR := 365


static func config() -> Dictionary:
	return Db.data("calendar")


static func months() -> Array:
	return Db.world("calendar").months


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
	for m: Dictionary in months():
		if left < int(m.days):
			return [str(m.name), left + 1, str(m.season)]
		left -= int(m.days)
	return ["", 1, ""]


## English only: "14th". Texts with {nth} also get the plain number, for the
## other languages.
static func ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return "%d%s" % [n, {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]


## "Paulin 14th, 1039 A.G."
static func words(day: int) -> String:
	# i18n: A date. {day} is the plain number, for languages that don't say "14th".
	return Words.say("{month} {nth}, {year} {era}", _parts(day))


## The same without the era, where there's little room.
static func short_words(day: int) -> String:
	# i18n: A date. {day} is the plain number, for languages that don't say "14th".
	return Words.say("{month} {nth}, {year}", _parts(day))


static func _parts(day: int) -> Dictionary:
	var m := month(day)
	return {"month": Words.named(m[0]), "nth": ordinal(m[1]), "day": m[1], "year": year(day), "era": config().era}


## The day of the year the gathering in Paulin falls on.
static func gathering_day() -> int:
	var at: Dictionary = config().gathering
	var before := 0
	for m: Dictionary in months():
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


## "2 years", "40 days": how long something takes, in the game's own time.
static func span(days: int) -> String:
	if days >= YEAR * 2:
		# i18n: How long, as the {time} in "Forway's battalion is here for another {time}"
		return Words.count("{n} year", "{n} years", days / YEAR)
	if days >= 60:
		# i18n: How long
		return Words.count("{n} month", "{n} months", days / 30)
	# i18n: How long
	return Words.count("{n} day", "{n} days", days)


## "in 2 years", "in 40 days": when something happens. Its own words, because
## in many languages "in" changes the word after it.
static func ahead(days: int) -> String:
	if days >= YEAR * 2:
		# i18n: When, as the {when} in "Next loan due {when}"
		return Words.count("in {n} year", "in {n} years", days / YEAR)
	if days >= 60:
		# i18n: When
		return Words.count("in {n} month", "in {n} months", days / 30)
	# i18n: When
	return Words.count("in {n} day", "in {n} days", days)


## "2y", "3m", "12d": how long is left, as short as it gets, for a chip.
static func brief(days: int) -> String:
	if days >= YEAR:
		# i18n: Years left, as short as it gets: 2y
		return Words.say("{n}y", {"n": ceili(float(days) / YEAR)})
	if days >= 60:
		# i18n: Months left, as short as it gets: 3m
		return Words.say("{n}m", {"n": days / 30})
	# i18n: Days left, as short as it gets: 12d
	return Words.say("{n}d", {"n": days})


## Real time for a number of days: one second each.
static func real_time(days: int) -> String:
	if days >= 3600:
		# i18n: Hours and minutes, short
		return Words.say("{h} h {min} min", {"h": days / 3600, "min": days % 3600 / 60})
	if days >= 60:
		return Words.say("{min} min", {"min": days / 60})
	# i18n: Seconds, short
	return Words.say("{s} s", {"s": days})
