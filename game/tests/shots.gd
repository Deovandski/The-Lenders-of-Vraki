extends Node
## Takes a picture of every screen, to look at after a change. It never
## touches a real save.
##   xvfb-run -s "-screen 0 1600x1600x24" godot --path game res://tests/shots.tscn --resolution 720x1280 --fixed-fps 60 -- /tmp/shots phone
## In another language, add its code: … -- /tmp/shots phone-ar ar
## With bigger text, add the size after that: … -- /tmp/shots phone-big en larger
## With a made-up translation, to see what doesn't fit before anybody has
## translated it, make one first: node tools/game-i18n.ts pseudo --lang ar
## (it's used when it's in game/build/; delete it to see the real one).

var _dir := "/tmp/shots"
var _tag := "phone"
var _main: Control


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and _dir != "":
		_dir = args[0]
	if args.size() > 1:
		_tag = args[1]
	Saves.folder = "user://shots"
	Saves.now_path = "user://shots_now.json"
	Saves.medals_path = "user://shots_medals.json"
	Saves.settings_path = "user://shots_settings.json"
	Saves.clear_now()
	if args.size() > 2:
		await Language.choose(args[2])
		_made_up(args[2])
	if args.size() > 3:
		ScreenFitter.set_text_size(args[3])
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _shot("title")
	_main.screen._start()
	await _shot("new")
	Game.start("The Lenders", "flatland-bandit-families")
	Game.leave_guide()   # guide.gd is the one that looks at it
	Game.set_paused(true)
	Lending.lend(Game.g, "flatland", 0)
	Game.changed.emit()
	await _shot("first-map")
	_main.screen.show_town("flatland")
	Lending.lend_all(Game.g, "flatland")
	await _shot("first-town")
	await _borrowing()
	# Forty years on, with a steward.
	Game.g.steward.on = true
	Game.g.steward.leaning = "neutral"
	Check.play(Game.g, VrakiDate.start_of(741) + 170, func(g: Dictionary) -> void:
		if int(g.day) % 30 == 0:
			Steward.work(g))
	Game.g.steward.on = false
	for id: String in Game.g.towns:
		Game.g.towns[id].clerk = false
		Lending.set_terms(Game.g, id, "shark" if "shark" in Lending.terms_allowed(Game.g) else "neutral")
	Lending.set_terms(Game.g, "flatland", "neutral")
	Sim.run(Game.g, 47)
	for r: Dictionary in Vraki.regions():
		Game.g.ire[r.id] = float(str(r.id).length() * 9 % 70 + 12)
	Game.changed.emit()
	var big: Array = Game.g.towns.keys()
	big.sort_custom(func(a: String, b: String) -> bool: return Vraki.town(a).borrowers > Vraki.town(b).borrowers)
	_main.screen.show_tab("map")
	await _shot("map")
	_main.screen.map.show_overlay("ire")
	await _shot("map-ire")
	_main.screen.map.show_overlay("factions")
	_main.screen.map.look(Vector2(1700, 900), 0.4)
	await _shot("map-factions")
	_main.screen.map.show_overlay("none")
	for id: String in big.slice(0, 3) + [big[-1]]:
		_main.screen.show_town(id)
		await _shot("town-" + id)
	# From the whole world into a town, step by step, and into some of the others.
	_main.screen.show_tab("map")
	var home: String = big[0]
	var here := Vector2(Vraki.town(home).x, Vraki.town(home).y)
	for k: float in [0.0, 0.55, 0.95, 1.4]:
		await _zoomed("zoom-%.2f" % k, func(map: MapView) -> void: map.look(here, k))
	for id: String in [home, "gandew", "sundeath", "flatland", "sanbi-east", "cruro", "bahyum-village"]:
		await _zoomed("zoom-in-" + id, func(map: MapView) -> void: map.fly_to(id))
	MapView.set_focus(get_tree(), false)
	await _zoomed("zoom-in-no-shadow", func(map: MapView) -> void: map.enter(home))
	MapView.set_focus(get_tree(), true)
	await _zoomed("zoom-sundeath-outside", func(map: MapView) -> void: map.look(map._towns.area("sundeath").get_center(), 1.05))
	await _skies()
	_main.screen.map.look(here, 0.55)
	var late := -1
	for id: String in big:
		late = (Game.g.towns[id].shops as Array).find_custom(func(s: Dictionary) -> bool: return s.s == "late")
		if late >= 0:
			_main.screen.show_town(id)
			_main.screen._pages.town.press(late)
			Lending.forgive(Game.g, id, late)
			_main.screen._pages.town.press((Game.g.towns[id].shops as Array).find_custom(func(s: Dictionary) -> bool: return s.s == "late"))
			await _zoomed("town-late", func(map: MapView) -> void: map.enter(id))
			for face: Face in _main.screen._pages.town.find_children("*", "Face", true, false):
				(_main.screen._panel.get_node("town") as ScrollContainer).ensure_control_visible(face.get_parent().get_parent().get_parent().get_parent())
			await _shot("town-borrower")
			var list := BorrowersList.open(self, id)
			await _shot("borrowers")
			list.close()
			var family := FamilyWindow.open(self, People.of(People.region_of(id)), Borrowers.who(Game.g.towns[id].shops[late]))
			await _shot("family")
			family.close()
			break
	await _stewards()
	# What a chip says, and the panels that open.
	_main.screen.show_town("flatland")
	var chip: Chip = _main.screen._pages.town.find_children("*", "Chip", true, false).filter(func(c: Chip) -> bool: return c.data.get("kind", "") == "debt")[0]
	chip.pressed.emit()
	await _shot("chip-says")
	for m in _main.find_children("*", "Modal", true, false):
		m.close()
	var folds := ["town-history", "town-words", "house-numbers", "house-name", "forway-bill", "forway-ire", "backer-" + str(Game.g.backer)]
	Fold.open_all(folds)
	_main.screen._pages.town.rebuild()
	await _shot("town-open")
	(_main.screen._panel.get_node("town") as ScrollContainer).scroll_vertical = 9999
	await _shot("town-open-end")
	Fold.forget()
	for t: Dictionary in Vraki.lending_towns():
		if Lending.can_open(Game.g, t.id) == "":
			_main.screen.show_town(t.id)
			await _shot("town-closed")
			break
	# Money with Forway, and friends at two courts.
	Game.g.steward.on = false
	Vault.store(Game.g, float(Game.g.money) * 0.5)
	Vault.turn_page(Game.g)
	Vault.take(Game.g, Vault.stored(Game.g) * 0.2)
	for court: Array in [["sanbi", 62.0], ["gandew", 34.0], ["forway", 80.0]]:
		Influence.add(Game.g, court[0], court[1] - Influence.of(Game.g, court[0]))
	Influence.give(Game.g, "gandew")
	Game.changed.emit()
	_main.screen.show_tab("map")
	_main.screen.map._flight = {}
	_main.screen.map.look(Vector2(2400, 900), 0.4)
	_main.screen.map.show_overlay("influence")
	_main.screen.refresh()
	await _shot("map-influence")
	_main.screen.map.show_overlay("none")
	_main.screen.show_tab("forway")
	Fold.open_all(["court-gandew", "court-forway", "forway-vault"])
	await _shot("forway-vault")
	await _market()
	(_main.screen._pages.forway.find_children("*", "CourtsCard", true, false)[0] as Sheet).rebuild()
	await _wait(2)
	(_main.screen._panel.get_node("forway") as ScrollContainer).scroll_vertical = int((_main.screen._pages.forway.find_children("*", "CourtsCard", true, false)[0] as Control).position.y)
	await _shot("forway-courts")
	await _rivals()
	await _adventurers()
	for p in ["house", "forway", "book"]:
		_main.screen.show_tab(p)
		await _shot(p)
		Fold.open_all(folds)
		_main.screen._pages[p].rebuild()
		await _shot(p + "-open")
		(_main.screen._panel.get_node(p) as ScrollContainer).scroll_vertical = 9999
		await _shot(p + "-end")
		Fold.forget()
	_main.screen.show_stats()
	for p: String in StatsScreen.PAGES:
		_main.screen._stats.show_page(p)
		await _shot("stats-" + p)
		if p == "worth":   # what a finger on a graph shows
			_main.screen._stats._cards[0].chart._look(20)
			await _shot("stats-look")
		elif p == "anger":   # who is biggest stands lower on the page
			(_main.screen._stats.find_children("*", "ScrollContainer", true, false)[-1] as ScrollContainer).scroll_vertical = 700
			await _shot("stats-rivals")
	_main.screen.show_stats(false)
	Check.play(Game.g, VrakiDate.start_of(745) - 1)
	Sim.step(Game.g)
	Game.council_began.emit()
	await _shot("council")
	House.settle(Game.g, true)
	Game.changed.emit()
	await _shot("council-question")
	House.answer(Game.g, 0)
	Game.g.council.heir = true
	Game.g.council.offers = House.tradition_offers(Game.g)
	Game.changed.emit()
	await _shot("council-heir")
	Game.g.council = {}
	Game.changed.emit()
	Menus.menu(_main.screen)
	await _shot("menu")
	Saves.set_setting("dev", true)
	var settings := Menus.settings(_main.screen)
	await _shot("settings")
	(settings.body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 9999
	await _shot("settings-end")
	settings.close()
	var dev := DevMenu.open(_main.screen)
	await _shot("dev")
	for page: Array in [["dev-endings", DevMenu.endings], ["dev-houses", DevMenu.houses], ["dev-questions", DevMenu.questions], ["chips", DevMenu.chips], ["sounds", DevMenu.sounds]]:
		var m: Modal = page[1].call(dev)
		await _shot(page[0])
		m.close()
	for e: String in Db.data("endings").endings.map(func(x: Dictionary) -> String: return x.id) + Db.data("endings").game_overs.keys():
		var end := DevMenu.preview(dev, e)
		await _shot("end-" + e)
		end.done.emit()
	dev.close()
	Saves.set_setting("dev", false)
	for m: Modal in [Menus.saves(_main.screen), Menus.settings(_main.screen), Menus.medals(_main.screen)]:
		await _shot("modal")
		m.close()
	Game.g.over = "exile"
	Game.ended.emit()
	await _shot("game-over")
	await _after()
	Saves.clear_now()
	get_tree().quit()


## The map in each season, and Sanbi in the rain and in the snow. The day is
## put back afterwards.
func _skies() -> void:
	var day := int(Game.g.day)
	for at: Array in [["spring", 60], ["fall", 230], ["winter", 330]]:
		Game.g.day = day - day % VrakiDate.YEAR + int(at[1])
		await _zoomed("season-" + str(at[0]), func(map: MapView) -> void:
			map._sky()
			map.look(Vector2(1900, 900), 0.0))
	for kind: String in ["rain", "snow"]:
		for d in range(2, 40000, 5):
			Skies.look(d)
			if Skies.of("sanbi").get("kind", "") == kind:
				Game.g.day = d
				break
		await _zoomed("sanbi-" + kind, func(map: MapView) -> void:
			map._sky()
			map.enter("sanbi"))
	Game.g.day = day
	_main.screen.map._sky()


## Hiring one, forty years later their page, and a village they run.
func _stewards() -> void:
	var before: Dictionary = Game.g.duplicate(true)
	var seat: String = Game.g.towns.keys().filter(func(id: String) -> bool: return Vraki.town(id).kind != "village")[0]
	Game.g.money = 1e7
	_main.screen.show_town(seat)
	var hire := HireWindow.open(_main.screen, seat)
	await _shot("hire")
	hire.close()
	Stewards.hire(Game.g, seat, Stewards.candidates(Game.g, seat)[1])
	var b: Dictionary = Game.g.stewards[seat]
	b.report = [{"d": Game.g.day, "id": "year", "v": {"money": 5200.0, "kept": 800.0}}, {"d": Game.g.day, "id": "short", "v": {"money": 90.0}}]
	b.last = [5200.0, 800.0, 420.0]
	b.asks = float(b.share) + 0.03
	b.since = int(b.since) - 12 * VrakiDate.YEAR
	Game.changed.emit()
	await _shot("steward-town")
	(_main.screen._panel.get_node("town") as ScrollContainer).scroll_vertical = 9999
	await _shot("steward-town-end")
	Fold.open_all(["hired-towns", "hired-report"])
	var page := StewardWindow.open(_main.screen, seat)
	await _shot("steward")
	(page.body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 9999
	await _shot("steward-end")
	page.close()
	Fold.forget()
	_main.screen.show_tab("house")
	(_main.screen._panel.get_node("house") as ScrollContainer).scroll_vertical = 500
	await _shot("steward-house")
	await _gambits(seat)
	Game.g = before
	Mods.dirty()
	Game.changed.emit()


## The strategies, a list with every kind of gambit, one of them open, and the
## two lists to choose from.
func _gambits(seat: String) -> void:
	Gambits.choose(Game.g, Gambits.HOUSE, "squeeze")
	Gambits.choose(Game.g, seat, "save")
	var list: Array = Gambits.of(Game.g, seat).duplicate(true)
	list[1].off = true
	list.append(Gambits.make("always", "level"))
	Gambits.edit(Game.g, seat, list)
	Game.changed.emit()
	for card: Control in _main.screen._pages.house.find_children("*", "GridContainer", true, false):
		(_main.screen._panel.get_node("house") as ScrollContainer).ensure_control_visible(card.get_parent().get_parent())
	await _shot("gambits-house")
	for whose: String in [Gambits.HOUSE, seat]:
		var w := GambitWindow.open(_main.screen, whose)
		await _shot("gambits-" + ("list" if whose == Gambits.HOUSE else "city"))
		GambitWindow._open = 1
		Game.changed.emit()
		await _shot("gambits-open" if whose == Gambits.HOUSE else "gambits-city-open")
		(w.body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 9999
		await _shot("gambits-end")
		GambitWindow._add(w, self, whose)
		await _shot("gambits-do")
		GambitWindow._pick_when(self, "late", func(_id: String) -> void: pass)
		await _shot("gambits-when")
		for m in get_tree().root.find_children("*", "Modal", true, false):
			m.close()
		await _wait(2)
	GambitShare.export(self, seat)
	await _shot("gambits-export")
	for text: String in ["", "nothing here", "Mine: VRAKI-GAMBITS-1 save / signed 1 fair / debt-over 16 fair / always shark / always neutral / kin-bad forgive / extended 3 seize off / always extend / money-over 12 best / moon 3 dance / end"]:
		get_tree().root.find_children("*", "Modal", true, false)[-1].close()
		await _wait(2)
		GambitShare.import(self, seat, text)
		await _shot("gambits-import" + ("" if text == "" else "-bad" if text.length() < 20 else "-seen"))
	get_tree().root.find_children("*", "Modal", true, false)[-1].close()
	await _wait(2)
	var page := StewardWindow.open(_main.screen, seat)
	await _shot("gambits-steward")
	page.close()


## Adventurers in every state there is: asking, on the road, missing, looked
## for, found, and a body.
func _adventurers() -> void:
	var g := Game.g
	if Adventurers.ranks().is_empty():
		return
	g.adv = {}
	g.erase("adv")
	var adv := Adventurers.of(g)
	g.money = 1.0e7
	for turn in 60:
		if (adv.asks as Array).size() >= 9:
			break
		g.rng = int(g.rng) + 1
		Adventurers.ask(g)
	var asks: Array = (adv.asks as Array).duplicate()
	for e: Dictionary in asks.slice(0, 7):
		Adventurers.lend(g, int(e.n), Lending.terms_allowed(g)[0])
	for i in mini(4, (adv.out as Array).size()):
		var e: Dictionary = adv.out[0]
		e.h = ["ran", "dead", "ran", "ran"][i]
		adv.out.erase(e)
		Quests.missing(g, e)
	var shown: Array = ["missing", "body", "found", "hunt"]
	for i in (adv.gone as Array).size():
		var m: Dictionary = adv.gone[i]
		match shown[i]:
			"missing": m.tried = true
			"body": Quests._body(g, m)
			"found": m.merge({"s": "found", "hid": m.at}, true)
			"hunt":
				Quests.post(g, int(m.n), 1)
				Quests._hunt(g, m)
				m.q.since = int(g.day) - 3
	for e: Dictionary in adv.out:
		e.since = int(e.since) - 4
	# One of the famous ones asks too, before and after what they're known for.
	var known: Array = Adventurers.lore().get("famous", []).filter(func(f: Dictionary) -> bool: return People.of(f.region) != null and Adventurers.rank_in(People.of(f.region), int(f.who), VrakiDate.year(int(g.day))) >= 0)
	for i in mini(known.size(), (adv.asks as Array).size()):
		var all := People.of(known[i].region)
		adv.asks[i].merge({"region": known[i].region, "who": int(known[i].who), "rank": Adventurers.ranks()[Adventurers.rank_in(all, int(known[i].who), VrakiDate.year(int(g.day)))].id}, true)
	Game.changed.emit()
	_main.screen.show_tab("map")
	_main.screen.map.look(_main.screen.map._world / 2.0, 0.4)
	await _shot("adventurers-map")
	if not (adv.out as Array).is_empty():
		_main.screen.map.look(Adventurers.spot(adv.out[0], int(g.day)), 0.95)
		await _shot("adventurers-near")
	Fold.open_all(["adventurers"])
	var m := AdventurersSheet.open(_main.screen, func(_n: int) -> void: pass)
	await _shot("adventurers")
	for part in 3:
		(m.body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 1000 * (part + 1)
		await _shot("adventurers-%d" % (part + 2))
	m.close()
	if not (adv.asks as Array).is_empty():
		var family := FamilyWindow.open(_main.screen, People.of(adv.asks[0].region), int(adv.asks[0].who))
		await _shot("adventurers-family")
		family.close()


func _made_up(id: String) -> void:
	var text := FileAccess.get_file_as_string("res://build/pseudo-%s.json" % id)
	if text == "":
		return
	var t := Translation.new()
	t.locale = str(Words.about(id).locale)
	t.plural_rules_override = str(Words.about(id).plural)
	for item: Dictionary in JSON.parse_string(text).items:
		if item.many != "":
			t.add_plural_message(item.en, PackedStringArray(item.t))
		else:
			t.add_message(item.en, item.t[0])
	Words.show_translation(t)


## The other loan sharks: their page, on the map and in a town.
func _rivals() -> void:
	var g := Game.g
	var here := Rivals.alive(g)
	var near: String = here[0]
	for id: String in here:
		if not Rivals.shared(g, id).is_empty():
			near = id
	Rivals.remember(g, here[-1], "gift")
	Rivals.remember(g, near, "trouble")
	Rivals.remember(g, near, "told")
	var town: String = Rivals.shared(g, near)[0] if not Rivals.shared(g, near).is_empty() else g.towns.keys()[0]
	Rivals.of(g).trouble[town] = {"k": "bard", "from": near, "until": int(g.day) + 300}
	Rivals.take_shop(g, town, 0, 200, near)
	Game.changed.emit()
	for id: String in [near, here[-1]]:
		_main.screen.show_rival(id)
		await _shot("rivals-" + id)
	var list: ScrollContainer = _main.screen._panel.get_node("rivals")
	Fold.open_all(["rivals-gone", "rivals-how"])
	_main.screen._pages.rivals.rebuild()
	for i in 3:
		await _wait(2)
		list.scroll_vertical = (i + 1) * 900
		await _shot("rivals-down-%d" % i)
	_main.screen._pages.rivals._pick_trouble(near)
	await _shot("rivals-trouble")
	for m in _main.find_children("*", "Modal", true, false):
		m.close()
	_main.screen._pages.rivals._ask_tell(near)
	await _shot("rivals-tell")
	for m in _main.find_children("*", "Modal", true, false):
		m.close()
	_main.screen.show_rival(Rivals.factions_near(g).keys()[0])
	await _shot("rivals-faction")
	await _bought(here[0], here[1])
	_main.screen.show_town(town)
	_main.screen._pages.town.press(0)
	await _shot("rivals-town")
	_main.screen.show_tab("map")
	var home := Vraki.town(Rivals.shark(near).home)
	await _zoomed("rivals-map", func(map: MapView) -> void: map.look(Vector2(home.x, home.y), 0.6))
	_main.screen.map.show_overlay("rivals")
	await _zoomed("rivals-map-lines", func(map: MapView) -> void: map.look(Vector2(2000, 1000), 0.0))
	await _zoomed("rivals-map-near", func(map: MapView) -> void: map.look(Vector2(home.x, home.y), 0.5))
	_main.screen.map.show_overlay("none")
	await _zoomed("rivals-map-in", func(map: MapView) -> void: map.fly_to(town))


## A rival who's partly yours, one who's all yours, and what you changed.
func _bought(part: String, all: String) -> void:
	var g := Game.g
	var had := float(g.money)
	g.money = 1e12
	Rivals.buy_parts(g, part, 1)
	Rivals.buy_parts(g, all, 4)
	var near := Rivals.factions_near(g).keys()
	Rivals._sway(g, near[0], 1.2)
	if near.size() > 1:
		Rivals._sway(g, near[-1], -3.0)
	g.money = had
	Game.changed.emit()
	for id: String in [part, all]:
		_main.screen.show_rival(id)
		var list: ScrollContainer = _main.screen._panel.get_node("rivals")
		await _wait(2)
		list.scroll_vertical = 460
		await _shot("rivals-bought-" + ("part" if id == part else "all"))
	var list: ScrollContainer = _main.screen._panel.get_node("rivals")
	list.scroll_vertical = 900
	await _shot("rivals-changed")
	_main.screen._pages.rivals._ask_close(all)
	await _shot("rivals-close")
	for m in _main.find_children("*", "Modal", true, false):
		m.close()
	var last := EndingScreen.new()
	last.shown = TestHouses.build("last-lender")
	last.shown.ending = "last-lender"
	Rivals.of(last.shown).fate["pearl-tax"] = {"d": 0, "how": "kept"}
	_main.add_child(last)
	await _shot("rivals-ending")
	last.queue_free()


## A look at the map, once what's on it has arrived.
## A house with nothing to lend, and who lends to it.
func _borrowing() -> void:
	var held := Game.g
	Game.start("The Lenders", "tolerideme-farm-villages")
	Game.g = TestHouses.build("broke")
	Game.set_paused(true)
	Game.changed.emit()
	await _shot("broke-map")
	_main.screen.show_town("tolerideme")
	await _shot("broke-town")
	var m := BorrowCard.open(_main)
	await _shot("borrow")
	Forway.borrow(Game.g)
	Debts.borrow(Game.g, Debts.lenders(Game.g)[0])
	Game.g.day = int(Game.g.day) + 25
	Game.changed.emit()
	await _shot("borrowed")
	m.close()
	Fold.open_all(["rival-lends"])
	_main.screen.show_rival(Debts.now(Game.g).who)
	(_main.screen._panel.get_node("rivals") as ScrollContainer).scroll_vertical = 900
	await _shot("borrowed-rival")
	Game.g = held
	Game.leave_guide()
	Game.changed.emit()
	_main.screen.show_town("flatland")


func _zoomed(name_: String, look: Callable) -> void:
	look.call(_main.screen.map)
	await _wait(70 if _dir != "" else 3)
	await _shot(name_)


## Frames nobody sees aren't drawn: that's most of the work on a computer
## without a graphics card. It needs --fixed-fps 60, and has to go if the game
## ever gets GPU particles.
func _wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## smoke.gd's own checks.
func _after() -> void:
	pass


func _shot(name_: String) -> void:
	for i in 8:
		await get_tree().process_frame
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [_dir, _tag, name_])
	print("shot ", name_)


## The market, a good, a client's grant, and a steward's lessons.
func _market() -> void:
	if not Market.is_open(Game.g):
		return
	Fold.forget()
	Game.g.money = 2e8
	for c: String in ["forway", "freeish", "gandew", "sanbi", "tolerideme"]:
		Influence.add(Game.g, c, 60.0)
	for id: String in ["copper", "fanchaki", "black-honey"]:
		Market.buy(Game.g, id, 0.5)
	for e: Dictionary in Market.goods():
		var could := Grants.clients(Game.g, e.id)
		if not could.is_empty() and Grants.win(Game.g, e.id, could[0], Lending.terms_allowed(Game.g)[0]):
			break
	for i in 8:
		Game.g.day += 30
		Market.month(Game.g)
	if not Grants.all_of(Game.g).is_empty():
		Game.g.grants[0].missed = true
	Game.changed.emit()
	_main.screen.show_tab("map")
	await _shot("map-market-button")
	Fold.open_all(["market-could", "market-traders"])
	var m := MarketSheet.open(_main.screen)
	await _shot("market")
	(m.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 9999
	await _shot("market-end")
	m.close()
	Fold.open_all(["good-regions", "good-clients", "good-court"])
	for id: String in ["copper", "iron", "lonllow"]:
		m = GoodSheet.open(_main.screen, id)
		await _shot("good-" + id)
		(m.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 9999
		await _shot("good-%s-end" % id)
		m.close()
	var seat: String = Game.g.towns.keys().filter(func(id: String) -> bool: return Vraki.town(id).kind != "village")[0]
	if Stewards.hire(Game.g, seat, Stewards.candidates(Game.g, seat)[0]):
		Game.g.stewards[seat].trade = 1
		m = StewardWindow.open(_main.screen, seat)
		await _wait(2)
		(m.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 9999
		await _shot("steward-lessons")
		m.close()
		Gambits.edit(Game.g, seat, [{"if": "good-gain", "n": 20, "do": "sell"}, {"if": "good-cheap", "n": 10, "do": "buy"}, Gambits.make("always", "leave"), Gambits.make("ire-over", "let-end"), Gambits.make("always", "fair")])
		m = GambitWindow.open(_main.screen, seat)
		await _shot("gambits-trade")
		GambitWindow._pick_do(self, seat, func(_id: String) -> void: pass)
		var lists := get_tree().root.find_children("*", "ScrollContainer", true, false)
		await _wait(2)
		(lists[-1] as ScrollContainer).scroll_vertical = 9999
		await _shot("gambits-trade-do")
		for open: Modal in get_tree().root.find_children("*", "Modal", true, false):
			open.close()
	Fold.forget()
