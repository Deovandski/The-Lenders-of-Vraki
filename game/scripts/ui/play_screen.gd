class_name PlayScreen
extends Control
## The game itself: the map, one page beside it (or over it, on an upright
## phone), the line of money on top and the pages' names at the bottom.

const TABS := ["map", "town", "house", "rivals", "forway", "book"]
## The sign over a tab's name.
const TAB_SIGNS := {"map": "pin", "town": "office", "house": "crown", "rivals": "fin", "forway": "tower", "book": "book"}
const TOP := 58.0
const BOTTOM := 54.0
const SIDE := 372.0
## How much of an upright screen the map keeps above a town's page.
const MAP_ABOVE := 0.46
## And while the guide takes some of the room.
const MAP_ABOVE_GUIDED := 0.4

var tab := "map"
var map := MapView.new()
var _pages := {}
var _panel := PanelContainer.new()
var _tabs := HBoxContainer.new()
var _top := PanelContainer.new()
var _over_map := HBoxContainer.new()
var _zoom := VBoxContainer.new()
## What is at work on the house, over the top of the map.
var _at_work := HFlowContainer.new()
var _shown: Array = []
var _ticker := Label.new()
var _collect: Button
var _buttons := {}
var _live: Array[Callable] = []
var _council: CouncilScreen
var _stats: StatsScreen
var _notice: Modal
var _guide: Guide
var _pause: Button
var _wide := false


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(map)
	map.picked.connect(func(id: String) -> void:
		Sound.play("page")
		show_town(id))
	map.traveller_picked.connect(func(_n: int) -> void: _show_adventurers())
	map.shop_picked.connect(_press_shop)
	map.rival_picked.connect(show_rival)
	map.chosen_shop = func() -> int: return _pages.town.shop()
	_panel.add_theme_stylebox_override("panel", Ui.box(Ui.ROOM, 0, Ui.EDGE, 0, 12))
	add_child(_panel)
	_make_pages()
	_make_over_map()
	_make_zoom()
	_make_top()
	_make_tabs()
	_guide = Guide.make(self)
	add_child(_guide)
	resized.connect(_fit)
	Game.day_passed.connect(refresh)
	Game.changed.connect(refresh)
	Game.council_began.connect(show_waiting)
	Game.came_back.connect(_came_back)
	Game.ended.connect(show_waiting)
	_wide = ScreenFit.landscape(size)
	var home: String = Game.g.towns.keys()[0]
	_pages.town.show_town(home)
	show_tab("town" if _wide else "map")
	# With the guide's card there, if it's wanted: it takes some of the map's room.
	refresh()
	_fit()
	# A house starts in its first town. The world is what's around it.
	map.enter(home)
	if House.waiting(Game.g):
		show_waiting()


## What a tab at the bottom is called.
static func tab_name(id: String) -> String:
	match id:
		"map": return Words.say("Map")
		"town": return Words.say("Town")
		# i18n: The family's house: a page about the player's own family of lenders
		"house": return Words.say("House")
		# i18n: The other loan sharks, a page about them
		"rivals": return Words.say("Rivals")
		"forway": return Words.named("Forway")
		# i18n: The book of days, with the news and the question of the year
		"book": return Words.say("Book")
	return id


func _make_pages() -> void:
	var town := TownSheet.new()
	town.go_to.connect(show_town)
	town.popped.connect(map.pop)
	town.on_map.connect(func(id: String) -> void:
		Sound.play("page")
		_see_town(id))
	var house := HouseSheet.new()
	house.open_medals.connect(func() -> void: Menus.medals(self))
	house.open_stats.connect(func() -> void: show_stats())
	var rivals := RivalsSheet.new()
	rivals.go_to.connect(func(id: String) -> void:
		Sound.play("page")
		_see_town(id))
	town.on_rival.connect(show_rival)
	for p: Array in [["town", town], ["house", house], ["rivals", rivals], ["forway", ForwaySheet.new()], ["book", BookSheet.new()]]:
		_pages[p[0]] = p[1]
		var s := Ui.scroll(p[1])
		s.name = p[0]
		s.visible = false
		_panel.add_child(s)


func _make_top() -> void:
	add_child(_top)
	_top.add_theme_stylebox_override("panel", Ui.box(Ui.NIGHT, 0, Ui.EDGE, 0, 7))
	var dot := Ui.ball(20)
	var money := Ui.label("", 20, Ui.INK_LIGHT, "bold")
	var month := Ui.label("", 13, Ui.GOOD)
	for l: Label in [money, month]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = SIZE_EXPAND_FILL
	var date := Ui.label("", 14, Ui.PAPER)
	var council := Ui.label("", 13, Ui.DIM)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	council.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# The date beside them decides how much room they get, a moment later.
	money.resized.connect(func() -> void: Ui.fit(money, 20, 13))
	month.resized.connect(func() -> void: Ui.fit(month, 13, 10))
	_live.append(func() -> void:
		var g := Game.g
		dot.pearls = float(g.money)
		money.text = Balls.words(float(g.money))
		var free := Lending.free_money(g)
		var monthly := Sim.monthly(g)
		if g.forway.called_in:
			month.text = Words.say("Forway takes nine tenths")
		elif monthly >= 1.0:
			month.text = Words.say("+{money} a month", {"money": Balls.words(monthly)})
		elif Lending.lent_out(g) >= 1.0:
			month.text = Words.say("{money} lent out", {"money": Balls.words(Lending.lent_out(g))})
		else:
			month.text = Words.say("Lend to somebody") if not Debts.short(g) else Words.say("Not enough for a loan")
		month.add_theme_color_override("font_color", Ui.BAD if g.forway.called_in or Debts.dry(g) or (free <= 0.0 and Forway.due(g) > 0.0) else Ui.GOOD)
		Ui.fit(money, 20, 13)
		Ui.fit(month, 13, 10)
		date.text = VrakiDate.short_words(int(g.day))
		var left := VrakiDate.next_council(int(g.day)) - int(g.day)
		# i18n: {time} is real time: "12 min"
		council.text = Words.say("Paused") if Game.paused else Words.say("Council in {time}", {"time": VrakiDate.real_time(left)}))
	# The money opens the graphs behind it.
	var left_side := Ui.column([Ui.row([dot, money], 6), month], 0)
	left_side.mouse_filter = MOUSE_FILTER_STOP
	left_side.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	left_side.tooltip_text = Words.say("Stats")
	left_side.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			show_stats(_stats == null))
	var right := Ui.column([date, council], 2)
	right.size_flags_horizontal = SIZE_SHRINK_END
	_pause = _square("pause", func() -> void:
		Game.set_paused(not Game.paused)
		Sound.play("pause" if Game.paused else "go"))
	_live.append(func() -> void: _pause.get_child(0).queue_redraw())
	_top.add_child(Ui.row([left_side, right, _pause, _square("menu", func() -> void: Menus.menu(self))], 6))


## A small square button with a drawn sign.
func _square(sign_: String, press: Callable) -> Button:
	var b := Ui.button("", press)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(38, Ui.TAP)
	b.tooltip_text = Words.say("Pause") if sign_ == "pause" else Words.say("Menu")
	var art := Control.new()
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.draw.connect(func() -> void:
		var c := art.size / 2.0
		if sign_ == "menu":
			for y in [-6, 0, 6]:
				art.draw_line(c + Vector2(-8, y), c + Vector2(8, y), Ui.INK_LIGHT, 2.5, true)
		elif Game.paused:
			art.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -8), c + Vector2(9, 0), c + Vector2(-6, 8)]), Ui.GOLD)
		else:
			art.draw_rect(Rect2(c + Vector2(-7, -8), Vector2(5, 16)), Ui.INK_LIGHT)
			art.draw_rect(Rect2(c + Vector2(2, -8), Vector2(5, 16)), Ui.INK_LIGHT))
	b.add_child(art)
	return b


func _make_tabs() -> void:
	add_child(_tabs)
	_tabs.add_theme_constant_override("separation", 2)
	for id: String in TABS:
		var b := Ui.button("", func() -> void:
			Sound.play("page")
			show_tab(id)
			if id == "town" and not _wide:
				map.settle(_pages.town.town), Ui.NIGHT)
		b.size_flags_vertical = SIZE_EXPAND_FILL
		b.tooltip_text = tab_name(id)
		_tabs.add_child(b)
		var sign_ := Glyph.of(TAB_SIGNS[id], 19.0)
		var name_ := Ui.label(tab_name(id), 12, Ui.INK_LIGHT, "bold")
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_.clip_text = true
		name_.resized.connect(func() -> void: Ui.fit(name_, 12, 9))
		var both := Ui.column([sign_, name_], 1)
		sign_.size_flags_horizontal = SIZE_SHRINK_CENTER
		both.mouse_filter = MOUSE_FILTER_IGNORE
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		b.add_child(both)
		_buttons[id] = b
		var dot := Control.new()
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		dot.draw.connect(func() -> void:
			if _wants(id):
				dot.draw_circle(Vector2(dot.size.x - 12, 12), 5.0, Ui.BAD if id == "forway" else Ui.GOLD, true, -1.0, true))
		b.add_child(dot)
		_live.append(func() -> void: dot.queue_redraw())


## Is there something new behind a tab?
func _wants(id: String) -> bool:
	if not Game.playing():
		return false
	match id:
		"book":
			return Game.g.yearly != ""
		"forway":
			return Game.g.forway.called_in or int(Game.g.forway.signatures) > 1 or Forway.most_ire(Game.g) >= float(Forway.rules().ire.worries_at)
	return false


## Built again only when something else is at work: the chips count down by
## themselves.
func _show_at_work() -> void:
	var now := Effects.house(Game.g)
	if now == _shown:
		return
	_shown = now
	Ui.empty(_at_work)
	for e: Dictionary in now.slice(0, 8):
		# A sign and a number are enough here, except for what is urgent.
		_at_work.add_child(Chip.of(e.merged({"small": Effects.tone_of(e) != "bad" or not e.has("kind")})))


func _make_over_map() -> void:
	_at_work.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_at_work)
	_live.append(_show_at_work)
	add_child(_over_map)
	_over_map.add_theme_constant_override("separation", 6)
	# i18n: Ire is how angry people are with the lender, from 0 to 100
	# Signs only: four words, the graphs and "Collect" don't fit next to each other on a phone. Which one is on is said when it's pressed.
	for o: Array in [["ire", "flame", Words.say("Ire")], ["factions", "flag", Words.say("Factions")], ["rivals", "fin", Words.say("Rivals")], ["influence", "crown", Words.say("Influence")]]:
		var b := Glyph.button(o[1], o[2], func() -> void:
			map.show_overlay("none" if map.overlay == o[0] else o[0])
			if map.overlay == o[0]:
				Toasts.say(o[2])
			refresh(), Color(Ui.NIGHT, 0.85))
		_over_map.add_child(b)
		_live.append(func() -> void:
			var on: bool = map.overlay == o[0]
			Ui.paint(b, Ui.GOLD if on else Color(Ui.NIGHT, 0.85), Ui.INK if on else Ui.INK_LIGHT)
			(b.get_child(0) as Glyph).color = Ui.INK if on else Ui.INK_LIGHT
			b.get_child(0).queue_redraw())
	# i18n: The graphs: how the house did over time
	var stats := Glyph.button("chart", Words.say("Stats"), func() -> void: show_stats(), Color(Ui.NIGHT, 0.85))
	_over_map.add_child(stats)
	_over_map.add_child(Ui.gap())
	_collect = Ui.main_button("", _collect_everywhere)
	_collect.autowrap_mode = TextServer.AUTOWRAP_OFF
	_collect.size_flags_horizontal = SIZE_SHRINK_END
	_over_map.add_child(_collect)
	_live.append(func() -> void:
		var n := 0
		for t: Dictionary in Game.g.towns.values():
			for s: Dictionary in t.shops:
				if s.s == "ready":
					n += 1
		_collect.visible = n > 0
		_collect.text = Words.count("Collect {n}", "Collect {n}", n))
	_ticker = Ui.label("", 13, Ui.PAPER)
	_ticker.clip_text = true
	_ticker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ticker.add_theme_stylebox_override("normal", Ui.box(Color(Ui.NIGHT, 0.85), 0, Ui.EDGE, 0, 5))
	_ticker.mouse_filter = MOUSE_FILTER_STOP
	_ticker.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sound.play("page")
			show_tab("book"))
	add_child(_ticker)
	_live.append(func() -> void:
		var news: Array = Game.g.news
		if not news.is_empty():
			_ticker.text = News.words(news[-1]))


func _make_zoom() -> void:
	add_child(_zoom)
	_zoom.add_theme_constant_override("separation", 6)
	var market := Glyph.button("crate", Words.say("Market"), func() -> void: MarketSheet.open(self), Color(Ui.NIGHT, 0.85))
	_live.append(func() -> void: _show_market(market))
	_zoom.add_child(market)
	_zoom.add_child(_adventurers())
	for closer: bool in [true, false]:
		_zoom.add_child(Glyph.button("plus" if closer else "minus", Words.say("Closer") if closer else Words.say("Further away"), func() -> void: map.step(closer), Color(Ui.NIGHT, 0.85)))


## The market's button is only there once the market is.
func _show_market(b: Button) -> void:
	var on := Game.playing() and Market.is_open(Game.g)
	if b.visible != on:
		b.visible = on
		_fit()


## Opens the page about adventurers. The number on it is how many wait for an
## answer.
func _adventurers() -> Button:
	var b := Glyph.button("boot", Words.say("Adventurers"), _show_adventurers, Color(Ui.NIGHT, 0.85))
	var badge := Control.new()
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	badge.draw.connect(func() -> void:
		var n := AdventurersSheet.waiting() if Game.playing() else 0
		if n > 0:
			MapView.badge(badge, Vector2(badge.size.x - 6, 6), n, Ui.GOLD, Ui.INK))
	b.add_child(badge)
	_live.append(func() -> void: badge.queue_redraw())
	return b


func _show_adventurers() -> void:
	AdventurersSheet.open(self, func(n: int) -> void:
		var at := JourneyPins.where(Game.g, n)
		if at != Vector2.INF:
			if not _wide:
				show_tab("map")
			map.fly(at, 0.9))


## A shop pressed on the map itself: lend and collect right there, and open
## the town's page only when there's something to decide.
func _press_shop(id: String, shop: int) -> void:
	_pages.town.show_town(id)
	# What was open before the page was put away is forgotten.
	if tab != "town":
		_pages.town.forget_shop()
	var decide: bool = _pages.town.press(shop)
	if decide:
		(_panel.get_node("town") as ScrollContainer).scroll_vertical = 0
	if decide or _wide:
		show_tab("town")
	if decide:
		map.bring(id, shop)
		_guide.bring_late()


## A town on the map itself, whatever page was open.
func _see_town(id: String) -> void:
	if not _wide:
		show_tab("map")
	map.fly_to(id)


## Somebody's face was pressed: their page.
func show_rival(id: String) -> void:
	Sound.play("page")
	_pages.rivals.choose(id)
	(_panel.get_node("rivals") as ScrollContainer).scroll_vertical = 0
	show_tab("rivals")


func _collect_everywhere() -> void:
	var before := float(Game.g.money)
	Game.act(func() -> void:
		for id: String in Game.g.towns:
			Lending.collect_all(Game.g, id))
	var more := float(Game.g.money) - before
	if more > 0.0:
		Sound.play("pour")
		Toasts.say(Words.say("+{money}, and lent again", {"money": Balls.words(more)}), Ui.GOLD)


# ---------------------------------------------------------------- where things go

func _fit() -> void:
	var wide := ScreenFit.landscape(size)
	if wide != _wide:
		_wide = wide
		show_tab(tab)
	var side := clampf(size.x * 0.36, SIDE, 460.0) if wide else 0.0
	_buttons.map.visible = not wide
	Ui.put(_top, Vector2.ZERO, Vector2(size.x, TOP))
	# The guide lies above a phone's page, and over the map beside one.
	var top := TOP + (0.0 if wide else _guide.high(size.x))
	var h := size.y - top - BOTTOM
	if wide:
		# The panel is on the right, or on the left where people read from the right.
		var mirrored := is_layout_rtl()
		var beside := 0.0 if mirrored else size.x - side
		Ui.put(map, Vector2(side if mirrored else 0.0, TOP), Vector2(size.x - side, size.y - TOP))
		Ui.put(_panel, Vector2(beside, TOP), Vector2(side, h))
		Ui.put(_tabs, Vector2(beside, size.y - BOTTOM), Vector2(side, BOTTOM))
	else:
		# A town's page lies under the map, where the town itself is.
		var above := roundf(h * (MAP_ABOVE if top == TOP else MAP_ABOVE_GUIDED)) if tab == "town" else 0.0
		Ui.put(map, Vector2(0, top), Vector2(size.x, above if above > 0.0 else h))
		Ui.put(_panel, Vector2(0, top + above), Vector2(size.x, h - above))
		Ui.put(_tabs, Vector2(0, size.y - BOTTOM), Vector2(size.x, BOTTOM))
	_guide.stand(TOP, Rect2(map.position, map.size), wide)
	if _stats != null:
		Ui.put(_stats, Vector2(0, TOP), Vector2(size.x, size.y - TOP))
	Ui.put(_ticker, Vector2(map.position.x, map.position.y + map.size.y - 26), Vector2(map.size.x, 26))
	# The right edge of the map stays free.
	Ui.put(_at_work, Vector2(map.position.x + (60.0 if is_layout_rtl() else 8.0), maxf(map.position.y, _guide.foot) + 8), Vector2(map.size.x - 68, 0))
	Ui.put(_over_map, Vector2(map.position.x + 8, _ticker.position.y - Ui.TAP - 8), Vector2(map.size.x - 16, Ui.TAP))
	var buttons := _zoom.get_children().filter(func(b: Control) -> bool: return b.visible).size()
	Ui.put(_zoom, Vector2(map.position.x + map.size.x - Ui.TAP - 8, _over_map.position.y - (Ui.TAP + 6) * buttons - 2), Vector2(Ui.TAP, (Ui.TAP + 6) * buttons - 6))


## The graphs, over everything but the line of money. The clock goes on.
func show_stats(on := true) -> void:
	if on == (_stats != null):
		return
	Sound.play("page")
	if on:
		_stats = StatsScreen.new()
		_stats.closed.connect(func() -> void: show_stats(false))
		_stats.go_to.connect(func(id: String) -> void:
			show_stats(false)
			show_town(id))
		add_child(_stats)
		_fit()
	else:
		_stats.queue_free()
		_stats = null


func show_tab(id: String) -> void:
	# Beside a panel, the map is always there.
	if _wide and id == "map":
		id = tab if tab != "map" else "town"
	tab = id
	_panel.visible = _wide or id != "map"
	_over_map.visible = _wide or id == "map"
	_ticker.visible = _over_map.visible
	_zoom.visible = _over_map.visible
	_at_work.visible = _over_map.visible
	for p: String in _pages:
		var page: Control = _panel.get_node(p)
		page.visible = p == id
		if p == id:
			_pages[p].tick()
	for b: String in _buttons:
		Ui.paint(_buttons[b], Ui.RAISED if b == id else Ui.NIGHT)
		var color := Ui.GOLD if b == id else Ui.INK_LIGHT
		var both: Node = _buttons[b].get_child(0)
		(both.get_child(0) as Glyph).color = color
		(both.get_child(1) as Label).add_theme_color_override("font_color", color)
	map.chosen = _pages.town.town if id == "town" else ""
	if not _wide:
		_fit()


func show_town(id: String) -> void:
	_pages.town.show_town(id)
	(_panel.get_node("town") as ScrollContainer).scroll_vertical = 0
	show_tab("town")
	if Game.g.towns.has(id):
		map.fly_to(id)
		if not _wide:
			map.settle(id)
	else:
		map.go_to(id)


func refresh() -> void:
	if not Game.playing():
		return
	if not Game.g.towns.has(_pages.town.town) and not Game.g.towns.is_empty() and Vraki.town(_pages.town.town).is_empty():
		_pages.town.show_town(Game.g.towns.keys()[0])
	for c in _live:
		c.call()
	_guide.refresh()
	# The steward held the council, or it's over.
	if _council != null and (Game.g.council as Dictionary).is_empty():
		_council.queue_free()
		_council = null


# ---------------------------------------------------------------- when the clock stops

func show_waiting() -> void:
	var g := Game.g
	if g.over != "" or g.ending != "":
		if _council != null:
			_council.queue_free()
			_council = null
		var end := EndingScreen.new()
		end.done.connect(func() -> void: Game.close())
		add_child(end)
	elif not (g.notices as Array).is_empty():
		if _notice == null or not is_instance_valid(_notice):
			var said := News.warning(g.notices[0])
			_notice = Modal.tell(self, said[0], said[1], Words.say("I understand"), func() -> void:
				_notice = null
				Game.dismiss_notice())
	elif not (g.council as Dictionary).is_empty() and _council == null:
		_council = CouncilScreen.new()
		add_child(_council)


func _came_back(r: Dictionary) -> void:
	# i18n: {time} is "40 days" or "3 months"
	var words := Words.say("{time} went by, and the house earned {money}.", {"time": VrakiDate.span(int(r.days)), "money": Balls.words(float(r.earned))})
	var chips: Array = [{"icon": "moon", "name": VrakiDate.span(int(r.days)), "about": words}, {"kind": "earned", "pearls": float(r.earned), "value": Balls.change(float(r.earned)), "about": words}]
	if r.stopped:
		chips.append({"icon": "clock", "name": Words.say("Council"), "tone": "warn", "about": Words.say("Then it was time for a council, so the clock stopped and waited for you.")})
	var m := Modal.open(self, [Ui.text(Words.say("While you were away"), 22, Ui.INK, "title"), Chip.rows(chips)], false, true, true)
	m.body.add_child(Ui.main_button(Words.say("All right"), func() -> void: m.close()))
