class_name StatsScreen
extends PanelContainer
## The books, as graphs: a screen over the map and the pages, under the line
## of money, while the clock goes on. Every number comes from Ledger; a graph
## with nothing to show isn't there. The words are few on purpose: pressing a
## graph's name says what it shows (white paper 23).
##
## A new graph is one `_graph()` in the page it belongs to: what it's called,
## the sentence behind it, and a function from the ledger's rows to what Chart
## draws.

signal go_to(town: String)
signal closed

const PAGES := {"worth": "chest", "money": "coins", "loans": "percent", "towns": "office", "anger": "flame", "family": "crown"}
const SPANS := ["5y", "60y", "all"]
const STATES := {"out": "6f93e0", "ready": "d28e05", "late": "e0574a", "rival": "a879e6", "shut": "8a6a5a", "idle": "8f8599"}
const REGIONS := ["338ced", "e76624", "00a888", "d28e05"]
const SHAPES := {"fair": "round", "neutral": "square", "shark": "point"}
const FIRST_TOWNS := 10

## Remembered while the game is open.
static var page := "worth"
static var span := "all"
static var tens := false
static var towns_by := "year"

var _tabs := {}
var _spans := HBoxContainer.new()
var _scroll: ScrollContainer
var _box := VBoxContainer.new()
var _feeds: Array[Callable] = []
var _tiles: Array = []
var _cards: Array = []
var _columns := 0
var _all_towns := false


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.box(Ui.ROOM, 0, Ui.EDGE, 0, 10))
	_scroll = Ui.scroll(_box)
	_box.add_theme_constant_override("separation", 10)
	_box.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(Ui.column([_make_tabs(), _spans, _scroll], 8))
	Game.day_passed.connect(refresh)
	Game.changed.connect(refresh)
	resized.connect(func() -> void:
		if _wanted_columns() != _columns:
			show_page.call_deferred(page))
	show_page(page)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


static func page_name(id: String) -> String:
	match id:
		# i18n: A page of graphs: what the house is worth
		"worth": return Words.say("Worth")
		# i18n: A page of graphs: money that comes in and goes out
		"money": return Words.say("Money")
		# i18n: A page of graphs
		"loans": return Words.say("Loans")
		# i18n: A page of graphs
		"towns": return Words.say("Towns")
		# i18n: A page of graphs: how angry people are
		"anger": return Words.say("Anger")
		# i18n: A page of graphs: every head of the family
		"family": return Words.say("Family")
	return id


# ---------------------------------------------------------------- the top

func _make_tabs() -> HBoxContainer:
	var row := Ui.row([], 2)
	for id: String in PAGES:
		var b := Ui.button("", func() -> void:
			Sound.play("page")
			show_page(id), Ui.NIGHT)
		b.custom_minimum_size.y = 48
		b.tooltip_text = page_name(id)
		var sign_ := Glyph.of(PAGES[id], 18.0)
		sign_.size_flags_horizontal = SIZE_SHRINK_CENTER
		var name_ := Ui.label(page_name(id), 12, Ui.INK_LIGHT, "bold")
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_.clip_text = true
		name_.resized.connect(func() -> void: Ui.fit(name_, 12, 9))
		var both := Ui.column([sign_, name_], 1)
		both.mouse_filter = MOUSE_FILTER_IGNORE
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		b.add_child(both)
		row.add_child(b)
		_tabs[id] = [b, sign_, name_]
	return row


## How far back to look. A young house has only one span, so no choice.
func _make_spans() -> void:
	Ui.empty(_spans)
	_spans.add_theme_constant_override("separation", 6)
	var age := int(Game.g.day) - int(Ledger.of(Game.g).since)
	var fits: Array = SPANS.filter(func(s: String) -> bool: return s == "all" or age > {"5y": 5, "60y": 60}[s] * VrakiDate.YEAR)
	if not span in fits:
		span = "all"
	for s: String in fits if fits.size() > 1 else []:
		# i18n: How far back a graph looks: all of it
		var words := Words.say("All") if s == "all" else VrakiDate.span(int(s.trim_suffix("y")) * VrakiDate.YEAR)
		_spans.add_child(_choice(words, s == span, func() -> void:
			span = s
			show_page(page, false)))
	_spans.add_child(Ui.gap())
	if page == "worth":
		var b := _choice("×10", tens, func() -> void:
			tens = not tens
			show_page(page, false))
		b.tooltip_text = Words.say("Every step up is ten times as much")
		_spans.add_child(b)
	var leave := Glyph.button("close", Words.say("Close"), func() -> void:
		Sound.play("page")
		closed.emit(), Ui.NIGHT)
	leave.custom_minimum_size = Vector2(44, 36)
	_spans.add_child(leave)


static func _choice(words: String, on: bool, press: Callable) -> Button:
	var b := Ui.button(words, press, Ui.GOLD if on else Ui.NIGHT, Ui.INK if on else Ui.INK_LIGHT)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(44, 36)
	b.add_theme_font_size_override("font_size", 14)
	return b


# ---------------------------------------------------------------- a page

func show_page(id: String, from_top := true) -> void:
	page = id
	for t: String in _tabs:
		var color := Ui.GOLD if t == id else Ui.INK_LIGHT
		Ui.paint(_tabs[t][0], Ui.RAISED if t == id else Ui.NIGHT)
		(_tabs[t][1] as Glyph).color = color
		(_tabs[t][2] as Label).add_theme_color_override("font_color", color)
	_make_spans()
	_feeds.clear()
	_tiles = []
	_cards = []
	match id:
		"worth": _worth()
		"money": _money()
		"loans": _loans()
		"towns": _towns()
		"anger": _anger()
		"family": _family()
	refresh()
	_lay_out()
	if from_top:
		_scroll.scroll_vertical = 0


func _wanted_columns() -> int:
	return clampi(int(size.x / 420.0), 1, 3)


## The numbers in a row, and the graphs in as many columns as fit: each one
## under the shortest.
func _lay_out() -> void:
	for c: Control in _cards + _tiles:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
	Ui.empty(_box)
	_columns = _wanted_columns()
	if not _tiles.is_empty():
		var grid := GridContainer.new()
		grid.columns = mini(_tiles.size(), 2 if _columns == 1 else 4)
		grid.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for t: Control in _tiles:
			grid.add_child(t)
		_box.add_child(grid)
	var row := Ui.row([], 10)
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	_box.add_child(row)
	var tall: Array = []
	for i in _columns:
		row.add_child(Ui.column([], 10))
		(row.get_child(i) as Control).size_flags_stretch_ratio = 1.0
		tall.append(0.0)
	for c: Control in _cards:
		var at := tall.find(tall.min())
		row.get_child(at).add_child(c)
		tall[at] += c.get_combined_minimum_size().y if c.visible else 0.0


func refresh() -> void:
	if not Game.playing() or not is_visible_in_tree():
		return
	var r := Ledger.rows(Game.g, span)
	r.every = int(Ledger.SCALES[r.scale][0])
	for feed in _feeds:
		feed.call(r)


## A graph: `draw_` gets the ledger's rows and returns what Chart draws, or {}
## when there's nothing to see.
func _graph(icon: String, title: String, about: String, draw_: Callable, high := 150.0) -> ChartCard:
	var c := ChartCard.make(icon, title, about, high)
	_cards.append(c)
	_feeds.append(func(r: Dictionary) -> void:
		var d: Dictionary = draw_.call(r)
		c.visible = not d.is_empty()
		if c.visible:
			c.show_data(d))
	return c


func _tile(icon: String, title: String, unit: String, feed: Callable) -> void:
	var t := StatTile.make(icon, title, unit)
	_tiles.append(t)
	_feeds.append(func(r: Dictionary) -> void: feed.call(t, r))


## What the whole span adds up to, and how the last full row differs from the
## first.
static func _show_sum(t: StatTile, r: Dictionary, values: Array, up_is_good: bool) -> void:
	var full := values.slice(0, -1) if float(r.open) > 0.0 and values.size() > 1 else values
	t.show_line(full, up_is_good, Ledger.total(values), full[-1] if not full.is_empty() else 0.0)


# ---------------------------------------------------------------- from rows to lines

static func _some(values: Array) -> bool:
	return values.any(func(v: Variant) -> bool: return absf(float(v)) > 0.0)


## Levels over time.
func _over_time(r: Dictionary, unit: String, lines: Array, more := {}) -> Dictionary:
	if not lines.any(func(l: Dictionary) -> bool: return _some(l.values)):
		return {}
	return {"form": "line", "days": r.day, "unit": unit, "lines": lines, "marks": (Game.g.ledger.heads as Array).map(func(h: Dictionary) -> int: return int(h.to))}.merged(more, true)


## What came or went, in columns.
func _columns_of(r: Dictionary, unit: String, lines: Array, more := {}) -> Dictionary:
	var some := lines.filter(func(l: Dictionary) -> bool: return _some(l.values))
	if some.is_empty():
		return {}
	return {"form": "columns", "days": r.day, "unit": unit, "lines": some, "every": r.every, "open": r.open, "total": true, "note": _by(r)}.merged(more, true)


## What a column stands for.
static func _by(r: Dictionary) -> String:
	match str(r.scale):
		# i18n: Each column of a graph is a month
		"month": return Words.say("by month")
		# i18n: Each column of a graph is a year
		"year": return Words.say("by year")
	# i18n: Each column of a graph is five years
	return Words.say("by 5 years")


static func _line(name: String, color: Color, values: Array, wash := false) -> Dictionary:
	return {"name": name, "color": color, "values": values, "wash": wash}


static func _color(hex: String) -> Color:
	return Color(hex)


static func _groups(start: String) -> Array:
	return (Db.data("ledger").groups as Dictionary).keys().filter(func(id: String) -> bool: return Ledger.names(id).any(func(n: String) -> bool: return n.begins_with(start)))


## What came in or went out, one line for each group. A name the data doesn't
## know goes with "other".
static func _by_group(r: Dictionary, start: String) -> Array:
	var out: Array = []
	for id: String in _groups(start):
		var names := Ledger.names(id)
		if id.ends_with("other"):
			names += Ledger.starting(r, start).filter(func(n: String) -> bool: return not Db.data("ledger").names.has(n))
		var about: Dictionary = Db.data("ledger").groups[id]
		out.append(_line(Words.of(about.name), _color(about.color), Ledger.sum(r, names)))
	return out


## Every name under a start, biggest first, for a list of bars.
static func _items(r: Dictionary, start: String, color := Color.TRANSPARENT, grouped := true) -> Array:
	var out: Array = []
	for n: String in Ledger.starting(r, start):
		var about: Dictionary = Db.data("ledger").names.get(n, {"icon": "ball", "name": "Other", "group": "in-other"})
		if grouped and not about.has("group"):
			continue   # lent money going round
		var v := Ledger.total(Ledger.line(r, n))
		if v >= 1.0:
			out.append({"name": Words.of(about.name), "icon": about.icon, "value": v, "color": color if color != Color.TRANSPARENT else _color(Db.data("ledger").groups[about.group].color)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.value > b.value)
	return out


func _list(r: Dictionary, start: String, unit: String, color := Color.TRANSPARENT, grouped := true) -> Dictionary:
	var items := _items(r, start, color, grouped)
	return {} if items.is_empty() else {"form": "bars", "unit": unit, "items": items}


## A share of something, in percent, row by row. Rows too small to say
## anything keep the number before them.
static func _share(part: Array, whole: Array, times := 1.0) -> Array:
	var out: Array = []
	for i in part.size():
		out.append(float(part[i]) / float(whole[i]) * times * 100.0 if float(whole[i]) >= 1.0 else (out[-1] if not out.is_empty() else 0.0))
	return out


## What the house's money brought in a year, in percent of what there was.
static func _brought(r: Dictionary) -> Array:
	var had := Ledger.sum(r, ["money", "lent"])
	var out := _share(Ledger.line(r, "earned"), had, float(VrakiDate.YEAR) / float(r.every))
	# The row that isn't over yet says as much as the one before.
	if float(r.open) > 0.0 and out.size() > 1:
		out[-1] = out[-2]
	return out


# ---------------------------------------------------------------- the pages

func _worth() -> void:
	_tile("chest", Words.say("Worth"), "money", func(t: StatTile, r: Dictionary) -> void: t.show_line(Ledger.line(r, "worth")))
	# i18n: What the house earns in a month
	_tile("ball", Words.say("A month"), "money", func(t: StatTile, r: Dictionary) -> void:
		var by := Ledger.line(r, "earned").map(func(v: Variant) -> float: return float(v) * 30.0 / float(r.every))
		if float(r.open) > 0.0 and by.size() > 1:
			by.pop_back()
		t.show_line(by, true, Sim.monthly(Game.g)))
	_tile("coins", Words.say("Lent out"), "money", func(t: StatTile, r: Dictionary) -> void: t.show_line(Ledger.line(r, "lent")))
	# i18n: What the house's money earns in a year, in percent of itself
	_tile("percent", Words.say("Return a year"), "percent", func(t: StatTile, r: Dictionary) -> void: t.show_line(_brought(r)))
	_graph("chest", Words.say("Worth"), Words.say("Everything the house has, less what it owes: the balls in the chest, what borrowers still have of yours, what Forway owes back, your part of other lenders and your goods, without Forway's next bill. A gold line is a new head of the family."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "money", [_line(Words.say("Worth"), Ui.GOLD, Ledger.line(r, "worth"), true)], {"log": tens}), 190.0)
	# i18n: Where the house's money is
	_graph("pin", Words.say("Where it is"), Words.say("The house's own money at the end of each month, year or five years: in the chest, out with borrowers, out with Forway, in the rivals it owns a part of, and in goods."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", [
			# i18n: Money that isn't lent out
			_line(Words.say("In the chest"), _color("d28e05"), Ledger.line(r, "money")),
			_line(Words.say("Lent out"), _color("338ced"), Ledger.line(r, "lent")),
			_line(Words.named("Forway"), _color("a879e6"), Ledger.sum(r, ["owed", "stash"])),
			_line(Words.say("Rivals"), _color("4fae6a"), Ledger.line(r, "shares"))]
			# i18n: Money that lies in barns, as goods to sell
			+ ([_line(Words.say("Goods"), _color("e24d8b"), Ledger.line(r, "goods"))] if _some(Ledger.line(r, "goods")) else []), {"total": false}))
	_graph("ball", Words.say("Earned"), Words.say("What the house earned, after its helpers took their part."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", [_line(Words.say("Earned"), _color("4fae6a"), Ledger.line(r, "earned"))]))
	_graph("weight", Words.say("Owed to Forway"), Words.say("Loans from Forway, and bills it called in."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "money", [_line(Words.say("Owed to Forway"), Ui.BAD, Ledger.line(r, "debt"), true)]
			+ ([_line(Words.say("Owed to rivals"), Ui.RIVAL, Ledger.line(r, "debt-rival"))] if _some(Ledger.line(r, "debt-rival")) else [])), 110.0)


func _money() -> void:
	var sums := func(r: Dictionary, start: String) -> Array:
		var lines := _by_group(r, start)
		var out := Ledger.line(r, "").duplicate()
		for l: Dictionary in lines:
			for i in out.size():
				out[i] = float(out[i]) + float(l.values[i])
		return out
	# i18n: Money that came in
	_tile("down", Words.say("In"), "money", func(t: StatTile, r: Dictionary) -> void:
		var v: Array = sums.call(r, "in:")
		_show_sum(t, r, v, true))
	# i18n: Money that went out
	_tile("up", Words.say("Out"), "money", func(t: StatTile, r: Dictionary) -> void:
		var v: Array = sums.call(r, "out:")
		_show_sum(t, r, v, false))
	_graph("scales", Words.say("Where it goes"), Words.say("Of everything that came in, the part each one took, and what was left for the house."), func(r: Dictionary) -> Dictionary:
		var items: Array = []
		var left := Ledger.total(sums.call(r, "in:"))
		for l: Dictionary in _by_group(r, "out:"):
			var v := Ledger.total(l.values)
			left -= v
			if v >= 1.0:
				items.append({"name": l.name, "color": l.color, "value": v})
		if left >= 1.0:
			# i18n: Money the house kept
			items.append({"name": Words.say("Kept"), "color": Color("e9dcc6"), "value": left})
		return {} if items.is_empty() else {"form": "strip", "unit": "money", "items": items})
	_graph("down", Words.say("Money in"), Words.say("What people paid on top of their loans, by the terms they had, and everything else that came in. The loans themselves aren't in it."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", _by_group(r, "in:")), 170.0)
	_graph("up", Words.say("Money out"), Words.say("What the house spent, and what others took. Money lent out isn't in it: that comes back."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", _by_group(r, "out:")), 170.0)
	_graph("down", Words.say("What came in"), Words.say("Everything that came in over the time shown, the most first."), func(r: Dictionary) -> Dictionary: return _list(r, "in:", "money"))
	_graph("up", Words.say("What went out"), Words.say("Everything that went out over the time shown, the most first."), func(r: Dictionary) -> Dictionary: return _list(r, "out:", "money"))
	_graph("crate", Words.say("Trade"), Words.say("What goods and your clients' grants brought, and what was lost on goods."), func(r: Dictionary) -> Dictionary:
		var lines: Array = [_line(Words.say("Goods"), _color("4fae6a"), Ledger.line(r, "in:goods")), _line(Words.say("Grants"), _color("d28e05"), Ledger.line(r, "in:grants")), _line(Words.say("Lost"), _color("e0574a"), Ledger.line(r, "out:goods-lost"))].filter(func(l: Dictionary) -> bool: return _some(l.values))
		return {} if lines.is_empty() else _columns_of(r, "money", lines))
	_graph("pin", Words.say("By region"), Words.say("What each region earned for the house."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", _regions(r, "r:")))


## A line for each region, always in the same colour.
static func _regions(r: Dictionary, start: String) -> Array:
	var all := Vraki.regions()
	var out: Array = []
	for i in all.size():
		out.append(_line(Vraki.region_short(all[i].id), _color(REGIONS[i % REGIONS.size()]), Ledger.line(r, start + str(all[i].id))))
	return out


static func state_name(id: String) -> String:
	match id:
		# i18n: Loans, in a graph: lent, and not due yet
		"out": return Words.say("Running")
		# i18n: Loans, in a graph: the money is on the counter
		"ready": return Words.say("Ready")
		"late": return Words.say("Late")
		# i18n: Shops, in a graph: a rival lends to them now
		"rival": return Words.say("With a rival")
		# i18n: Shops, in a graph: boarded up
		"shut": return Words.say("Shut")
		# i18n: Shops, in a graph: they aren't borrowing
		"idle": return Words.say("Without a loan")
	return id


func _loans() -> void:
	_tile("coins", Words.say("Loans made"), "count", func(t: StatTile, r: Dictionary) -> void:
		var v := Ledger.line(r, "n:lent")
		_show_sum(t, r, v, true))
	_tile("clock", Words.say("Late now"), "percent", func(t: StatTile, r: Dictionary) -> void:
		t.show_line(_share(Ledger.line(r, "late-loans"), Ledger.line(r, "loans")), false))
	_graph("people", Words.say("Today"), Words.say("Every shop that borrows from the house, and how its loan stands today."), func(_r: Dictionary) -> Dictionary:
		var n := {}
		for t: Dictionary in Game.g.towns.values():
			for s: Dictionary in t.shops:
				n[s.s] = int(n.get(s.s, 0)) + 1
		var items: Array = STATES.keys().filter(func(id: String) -> bool: return n.has(id)).map(func(id: String) -> Dictionary: return {"name": state_name(id), "color": _color(STATES[id]), "value": n[id]})
		return {} if items.is_empty() else {"form": "strip", "unit": "count", "items": items})
	_graph("percent", Words.say("Return a year"), Words.say("What the house earned in a year for every hundred Pearls it had, lent out or in the chest. A chest full of money that nobody borrows brings it down."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "percent", [_line(Words.say("Return a year"), _color("4fae6a"), _brought(r), true)]))
	_graph("warning", Words.say("Late money"), Words.say("How much of what's lent out is late. The higher it is, the more of it you may never see again."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "percent", [_line(Words.say("Late money"), Ui.BAD, _share(Ledger.line(r, "late"), Ledger.line(r, "lent")), true)]))
	_graph("clock", Words.say("On the day"), Words.say("Loans that were paid on the day, and loans that weren't."), func(r: Dictionary) -> Dictionary:
		var late := Ledger.line(r, "n:late")
		var paid := Ledger.line(r, "n:paid")
		return _columns_of(r, "count", [_line(Words.say("Paid back"), _color("6f93e0"), paid), _line(Words.say("Late"), _color("e0574a"), late)]))
	_graph("door", Words.say("After that"), Words.say("What became of the late ones, and how often you knocked."), func(r: Dictionary) -> Dictionary:
		var items := _items(r, "n:", Ui.NEUTRAL, false).filter(func(i: Dictionary) -> bool: return i.icon in ["clock", "door", "boards", "dove", "leave"] and i.name != Words.of(Db.data("ledger").names["n:late"].name))
		return {} if items.is_empty() else {"form": "bars", "unit": "count", "items": items})
	_graph("drop", Words.say("Never came back"), Words.say("Lent money the house lost for good, and why."), func(r: Dictionary) -> Dictionary: return _list(r, "lost:", "money", Ui.BAD, false))


func _towns() -> void:
	_tile("office", Words.say("Offices"), "count", func(t: StatTile, r: Dictionary) -> void: t.show_line(Ledger.line(r, "offices")))
	_tile("people", Words.say("Borrowers"), "count", func(t: StatTile, r: Dictionary) -> void: t.show_line(Ledger.line(r, "borrowers")))
	var list := _graph("star", Words.say("Every town"), Words.say("Your towns, the most first. Press one to go there. The colour is its terms."), func(_r: Dictionary) -> Dictionary:
		return _town_list())
	list.picked.connect(func(id: String) -> void: go_to.emit(id))
	var by := HFlowContainer.new()
	for m: String in ["year", "earned", "lent", "strain", "trust"]:
		by.add_child(_choice(_measure_name(m), m == towns_by, func() -> void:
			towns_by = m
			show_page(page, false)))
	list.over_chart(by)
	if not _all_towns and (Game.g.towns as Dictionary).size() > FIRST_TOWNS:
		var n := (Game.g.towns as Dictionary).size()
		list.under_chart(Ui.button(Words.count("Show all {n}", "Show all {n}", n), func() -> void:
			_all_towns = true
			show_page(page, false)))
	var dots := _graph("weight", Words.say("Trust and debt"), Words.say("Every town is a dot: to the right is more debt, up is more trust, and a bigger dot has more of your money. At half, on the right edge, Forway's battalion comes."), func(_r: Dictionary) -> Dictionary:
		return _town_dots(), 220.0)
	dots.picked.connect(func(id: String) -> void: go_to.emit(id))
	_graph("weight", Words.say("Debt"), Words.say("How deep your towns are in debt, on average, as a share of what they earn. A town at half is lost."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "percent", [_line(Words.say("Debt"), Ui.BAD, Ledger.line(r, "strain"), true)], {"low": 0.0, "most": 50.0}), 120.0)
	_graph("heart", Words.say("Trust"), Words.say("How much people trust the house, on average over your towns."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "percent", [_line(Words.say("Trust"), _color("4fae6a"), Ledger.line(r, "trust"), true)], {"low": 0.0, "most": 100.0}), 120.0)


static func _measure_name(m: String) -> String:
	match m:
		# i18n: What each town earned last year
		"year": return Words.say("Last year")
		# i18n: What each town earned since the office opened
		"earned": return Words.say("Ever")
		"lent": return Words.say("Lent out")
		"strain": return Words.say("Debt")
		"trust": return Words.say("Trust")
	return m


static func _lent_in(t: Dictionary) -> float:
	return (t.shops as Array).reduce(func(sum: float, s: Dictionary) -> float: return sum + float(s.get("p", 0.0)), 0.0)


func _town_list() -> Dictionary:
	var items: Array = []
	for id: String in Game.g.towns:
		var t: Dictionary = Game.g.towns[id]
		var v := 0.0
		match towns_by:
			# In the first year, what there is of it.
			"year": v = float(t.get("year", t.get("earned", 0.0)))
			"earned": v = float(t.get("earned", 0.0))
			"lent": v = _lent_in(t)
			"strain": v = float(t.strain)
			"trust": v = float(t.loyalty) * 100.0
		items.append({"key": id, "name": Vraki.town_name(id), "icon": "office", "value": v, "color": _color(Db.data("ledger").groups[t.terms].color)})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.value > b.value if a.value != b.value else a.name < b.name)
	return {"form": "bars", "unit": "percent" if towns_by in ["strain", "trust"] else "money", "items": items if _all_towns else items.slice(0, FIRST_TOWNS)}


func _town_dots() -> Dictionary:
	var most := 1.0
	for t: Dictionary in Game.g.towns.values():
		most = maxf(most, _lent_in(t))
	var dots: Array = []
	for id: String in Game.g.towns:
		var t: Dictionary = Game.g.towns[id]
		dots.append({"key": id, "name": Vraki.town_name(id), "x": float(t.strain), "y": float(t.loyalty) * 100.0, "size": 4.5 + 7.0 * sqrt(_lent_in(t) / most), "color": _color(Db.data("ledger").groups[t.terms].color), "shape": SHAPES[t.terms]})
	var items: Array = Lending.TERMS.filter(func(terms: String) -> bool: return Game.g.towns.values().any(func(t: Dictionary) -> bool: return t.terms == terms)).map(func(terms: String) -> Dictionary: return {"name": BackerCard.lane_name(terms), "color": _color(Db.data("ledger").groups[terms].color), "shape": SHAPES[terms]})
	return {"form": "dots", "unit": "percent", "x_most": float(Lending.eco().strain.most), "y_most": 100.0, "dots": dots, "items": items}


func _anger() -> void:
	_graph("flame", Words.say("Ire"), Words.say("How angry each region is, from 0 to 100. Raids may come from {raids} on, and at {exile} a region signs for your exile.", {"raids": int(Forway.rules().raid.from), "exile": int(Forway.rules().signature.at)}), func(r: Dictionary) -> Dictionary:
		var lines := _regions(r, "ire:").filter(func(l: Dictionary) -> bool: return _some(l.values))
		return {} if lines.is_empty() else {"form": "heat", "days": r.day, "every": r.every, "lines": lines, "heat": MapView.ire_color})
	_graph("scales", Words.say("The name"), Words.say("What the house is known as: up is fair, down is a shark. It decides who will back the next heir."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "points", [_line(Words.say("The name"), Ui.GOLD, Ledger.line(r, "standing"), true)], {"low": -100.0, "most": 100.0}))
	_graph("fin", Words.say("Who is biggest"), Words.say("What you have out on loan, in gold, and the five biggest of the other lenders."), func(r: Dictionary) -> Dictionary:
		var most := func(name: String) -> float: return float(Ledger.line(r, name).max())
		var others := Ledger.starting(r, "rival:").filter(func(name: String) -> bool: return most.call(name) > 0.0)
		others.sort_custom(func(a: String, b: String) -> bool: return most.call(a) > most.call(b) if most.call(a) != most.call(b) else a < b)
		if others.is_empty():
			return {}
		var lines: Array = [_line(Words.say("Your house"), Ui.GOLD, Ledger.line(r, "lent"))]
		for name: String in others.slice(0, 5):
			var id := name.trim_prefix("rival:")
			lines.append(_line(Rivals.name_of(id), Rivals.color(id), Ledger.line(r, name)))
		return _over_time(r, "money", lines))
	_graph("flag", Words.say("Influence"), Words.say("How much say the house has with Forway and at each court, from 0 to 100."), func(r: Dictionary) -> Dictionary:
		var courts := Ledger.starting(r, "influence:")
		courts.sort()
		var lines: Array = []
		for i in courts.size():
			lines.append(_line(Vraki.town_name(courts[i].trim_prefix("influence:")), _color((REGIONS + ["e24d8b"])[i % 5]), Ledger.line(r, courts[i])))
		return _over_time(r, "points", lines, {"low": 0.0, "most": 100.0}))
	_graph("tower", Words.say("To Forway"), Words.say("What Forway got: its bills, and gifts to keep it friendly."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "money", [_line(Words.say("Bills"), _color("d28e05"), Ledger.line(r, "out:forway")), _line(Words.say("Gifts"), _color("a879e6"), Ledger.line(r, "out:gifts"))]))
	_graph("sword", Words.say("Raids"), Words.say("Raids on your offices, and towns a battalion closed."), func(r: Dictionary) -> Dictionary:
		return _columns_of(r, "count", [_line(Words.say("Raids"), _color("e76624"), Ledger.line(r, "n:raids")), _line(Words.say("Towns closed"), _color("a879e6"), Ledger.line(r, "n:closed"))]), 120.0)


func _family() -> void:
	_tile("star", Words.say("The name's worth"), "times", func(t: StatTile, r: Dictionary) -> void:
		t.show_line(Ledger.line(r, "renown").map(func(v: Variant) -> float: return float(v) / 100.0)))
	# i18n: Everything the house ever earned
	_tile("ball", Words.say("Ever earned"), "money", func(t: StatTile, r: Dictionary) -> void:
		var sum := 0.0
		var line: Array = []
		for v: Variant in Ledger.line(r, "earned"):
			sum += float(v)
			line.append(sum)
		t.show_line(line, true, float(Game.g.lifetime), line[0] if not line.is_empty() else 0.0))
	_graph("crown", Words.say("Every head"), Words.say("What the house earned under each head of the family, the newest first. The colour is who stood behind them: fair, neutral or a shark."), func(_r: Dictionary) -> Dictionary:
		var heads: Array = (Game.g.ledger.heads as Array) + [Ledger.head_now(Game.g)]
		heads.reverse()
		return {"form": "bars", "unit": "money", "items": heads.map(func(h: Dictionary) -> Dictionary:
			var lane := Backers.lane(Backers.get_one(str(h.backer)), VrakiDate.year(int(h.from)))
			return {"icon": "crown", "value": float(h.earned), "color": _color(Db.data("ledger").groups[lane].color) if lane in Lending.TERMS else Ui.DIM,
				# i18n: A head of the family, and who stood behind them. {n} is the plain number, for languages that don't say "3rd".
				"name": Words.say("{nth}: {backer}", {"nth": VrakiDate.ordinal(int(h.n)), "n": int(h.n), "backer": Backers.name_of(str(h.backer))})})})
	_graph("office", Words.say("Offices"), Words.say("How many towns the house had an office in. A gold line is a new head of the family."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "count", [_line(Words.say("Offices"), _color("338ced"), Ledger.line(r, "offices"), true)]), 120.0)
	_graph("people", Words.say("Borrowers"), Words.say("How many people could borrow from the house."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "count", [_line(Words.say("Borrowers"), _color("00a888"), Ledger.line(r, "borrowers"), true)]), 120.0)
	_graph("star", Words.say("The name's worth"), Words.say("How many times bigger your loans are because of the family's name. It grows with every heir."), func(r: Dictionary) -> Dictionary:
		return _over_time(r, "times", [_line(Words.say("The name's worth"), Ui.GOLD, Ledger.line(r, "renown").map(func(v: Variant) -> float: return float(v) / 100.0), true)]), 120.0)
