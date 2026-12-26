class_name BorrowerCard
extends RefCounted
## Who somebody is, in a line or two: the name on their badge, their trade and
## age, and a chip when the family remembers you. Used on a shop's card, in the
## list of a town's borrowers and in the family window.

const SIZE := 15


## What goes on top of a shop's card: the borrower, and a button to their
## family. Nothing when nobody knows who it is (Cruro has no names).
static func head(town: String, i: int) -> Array:
	var s: Dictionary = Game.g.towns[town].shops[i]
	var all := People.of(People.region_of(town))
	if all == null or not s.has("who"):
		return []
	var p := Borrowers.who(s)
	var year := VrakiDate.year(int(Game.g.day))
	var family := Ui.button(Words.say("Family"), func() -> void: FamilyWindow.open(Game.get_tree().current_scene, all, p))
	family.size_flags_horizontal = Control.SIZE_SHRINK_END
	family.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	family.autowrap_mode = TextServer.AUTOWRAP_OFF
	return [Ui.row([Ui.column([name_line(all, p, year), about_line(all, p, year)] + chips(all, p, year), 2), family])]


## What has to change before a card is drawn again.
static func shape(s: Dictionary) -> Array:
	return [s.get("who", -1), s.get("kin", "")]


static func name_line(all: People, p: int, year: int, size := SIZE, color := Ui.INK_LIGHT) -> Label:
	return Ui.text(all.badge(p, year), size, color, "bold")


static func about_line(all: People, p: int, year: int, color := Ui.DIM) -> Label:
	return Ui.text(about(all, p, year), 13, color)


## "Baker, aged 43", "Child, aged 7", "Died in 1003, aged 81".
static func about(all: People, p: int, year: int) -> String:
	if year >= all.died(p):
		# i18n: Somebody in a family tree who isn't alive any more. {n} is how old they became
		return Words.say("Died in {year}, aged {n}", {"year": all.died(p), "n": all.age(p, all.died(p))})
	var trade := all.trade(p, year)
	if trade == "" and not all.grown(p, year):
		# i18n: Somebody in a family tree, a girl or a boy
		return Words.say("Child, aged {n}", {"n": all.age(p, year)})
	if trade == "":
		# i18n: Somebody without a trade, a woman or a man
		return Words.say("Aged {n}", {"n": all.age(p, year)})
	# i18n: Somebody's trade and how old they are: "Baker, aged 43"
	return Words.say("{trade}, aged {n}", {"trade": Words.of(trade), "n": all.age(p, year)})


## What the family remembers, as a chip: none, or one. `own`: only what you did
## to this very person, for a family tree where everybody would say the same.
static func chips(all: People, p: int, year: int, own := false) -> Array:
	var why := Borrowers.remembers(Game.g, all.region, p, year)
	if why.is_empty() or (own and int(why[1]) != p):
		return []
	var good: bool = why[0] == "forgiven"
	var color := Ui.GOOD if good else Ui.BAD
	if int(why[1]) == p:
		var year_ := {"year": why[2]}
		match str(why[0]):
			"forgiven": return [chip(Words.say("You forgave them in {year}", year_), color)]
			"handed": return [chip(Words.say("You handed them to Forway in {year}", year_), color)]
		return [chip(Words.say("You took their shop in {year}", year_), color)]
	var values := {"name": all.called(int(why[1]), int(why[2])), "year": why[2]}
	match str(why[0]):
		"forgiven": return [chip(Words.say("You forgave {name} in {year}", values), color)]
		"handed": return [chip(Words.say("You handed {name} to Forway in {year}", values), color)]
	return [chip(Words.say("You took {name}'s shop in {year}", values), color)]


static func chip(words: String, color: Color) -> PanelContainer:
	var c := PanelContainer.new()
	var box := Ui.box(Color(color, 0.16), 9, Color(color, 0.7), 1, 0)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	c.add_theme_stylebox_override("panel", box)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(Ui.label(words, 13, color))
	return c
