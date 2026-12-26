class_name Guide
extends Control
## The guide on the screen: a card with the quest that's on, and a gold ring
## around what to press for it. On a phone the card lies between the line of
## money and the page, so it covers nothing. Beside a page it's over the map.
## Which quest is on is Tutorial's; what it knows of the screen is all here.

## The ids of the quests about a piece of the Town page (TownSheet.spots).
const ON_PAGE := ["terms", "bigger", "steward"]
const WIDE := 350.0

var screen: PlayScreen
var _card := PanelContainer.new()
var _ring := Control.new()
var _bar: ProgressBar
var _count: Label
## The quest on the card.
var _id := ""
var _made: Array = []
var _t := 0.0
## Where the card ends when it's over the map, or 0.
var foot := 0.0
var _still := false


static func make(over: PlayScreen) -> Guide:
	var g := Guide.new()
	g.screen = over
	return g


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_still = DisplayServer.accessibility_should_reduce_animation() == 1
	_ring.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ring.mouse_filter = MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_card)
	add_child(_ring)
	_card.visible = false
	_card.add_theme_stylebox_override("panel", Ui.box(Ui.RAISED, 0, Ui.GOLD, 0, 8))
	_card.minimum_size_changed.connect(func() -> void: screen._fit.call_deferred())
	tree_exiting.connect(func() -> void: Toasts.under(Toasts.UNDER))


## Every day, and after everything the player does.
func refresh() -> void:
	var g := Game.g
	var fresh := Tutorial.look(g)
	var id := Tutorial.now(g)
	if Tutorial.on(g) and id == "":
		_goodbye()
	var made := [id, Tutorial.text(g, id) if id != "" else ""]
	if made != _made:
		_made = made
		_id = id
		_build()
		if not fresh.is_empty() and id != "" and not _still:
			_card.modulate = Color(1.7, 1.5, 1.1)
			create_tween().tween_property(_card, "modulate", Color.WHITE, 0.7)
	_count_up()


# ---------------------------------------------------------------- the card

func _build() -> void:
	Ui.empty(_card)
	_ring.queue_redraw()
	_bar = null
	_count = null
	if _card.visible != (_id != ""):
		_card.visible = _id != ""
		screen._fit.call_deferred()
	if _id == "":
		return
	var q := Tutorial.about(_id)
	var urgent: bool = _id == str(Tutorial.data().side.id)
	var color := Ui.BAD if urgent else Ui.GOLD
	var head := Ui.row([Glyph.of(q.icon, 17.0, color), Ui.text(Words.of(q.name), 15, color, "bold")], 6)
	if not urgent:
		var place := Tutorial.place(Game.g, _id)
		# i18n: Which quest of the guide this is: "3 of 7"
		head.add_child(Ui.label(Words.say("{n} of {all}", {"n": place[0], "all": place[1]}), 13, Ui.DIM))
	var pieces: Array = [head, Ui.text(Tutorial.text(Game.g, _id), 13)]
	# The button goes on a line of its own where words are long.
	var last := HFlowContainer.new()
	last.alignment = FlowContainer.ALIGNMENT_END
	last.add_theme_constant_override("h_separation", 8)
	last.add_theme_constant_override("v_separation", 4)
	if not Tutorial.progress(Game.g, _id).is_empty():
		_bar = Ui.bar(0.0, color)
		_bar.custom_minimum_size.x = 48.0
		_count = Ui.label("", 12, Ui.INK_LIGHT, "bold")
		last.add_child(_bar)
		last.add_child(_count)
	if not _id in ["clock", "idle"]:
		last.add_child(Chip.of({"icon": "eye", "name": Words.say("Show me"), "color": color, "press": show_me}))
	if last.get_child_count() > 0:
		pieces.append(last)
	# i18n: Closes the guide for new players, for good
	var away := _small("close", Words.say("Close the guide"), close)
	var all := _small("book", Words.say("All the quests"), func() -> void: GuideList.open(screen))
	var side := Ui.column([away, all], 4)
	side.size_flags_horizontal = SIZE_SHRINK_END
	_card.add_child(Ui.row([Ui.column(pieces, 4), side], 6))


## Gone at once, with no question asked.
static func close() -> void:
	Game.leave_guide()
	Toasts.say(Words.say("First steps is in the menu if you want it."))


static func _small(sign_: String, words: String, press: Callable) -> Button:
	var b := Glyph.button(sign_, words, press, Ui.ROOM)
	b.custom_minimum_size = Vector2(Ui.TAP, 38.0)
	return b


func _count_up() -> void:
	if _id == "" or _bar == null:
		return
	var p := Tutorial.progress(Game.g, _id)
	_bar.value = float(p.get("share", 0.0)) * 100.0
	if p.has("price"):
		_count.text = Words.say("{n} of {all}", {"n": Balls.number(float(p.share) * float(Balls.unit(p.price)[1])), "all": Balls.words(p.price)})
	elif p.has("left"):
		_count.text = VrakiDate.ahead(int(p.left))
	elif p.has("want"):
		_count.text = Words.count("{have} of {n} day", "{have} of {n} days", int(p.want), {"have": p.have})
	else:
		_count.text = ""


## How much room the card takes above a phone's page. PlayScreen puts
## everything else under it.
func high(width: float) -> float:
	if not _card.visible:
		return 0.0
	_card.size.x = width
	return _card.get_combined_minimum_size().y


## `wide`: over the map, in its corner.
func stand(top: float, map: Rect2, wide: bool) -> void:
	_card.add_theme_stylebox_override("panel", Ui.box(Ui.RAISED, 10 if wide else 0, Ui.GOLD if wide else Ui.EDGE, 1, 8))
	foot = 0.0
	if not _card.visible:
		Toasts.under(Toasts.UNDER)
		return
	var w := minf(WIDE, map.size.x - 68.0) if wide else size.x
	var h := high(w)
	foot = top + 8.0 + h if wide else 0.0
	Ui.put(_card, Vector2(map.position.x + (60.0 if is_layout_rtl() else 8.0), top + 8.0) if wide else Vector2(0, top), Vector2(w, h))
	Toasts.under(top + h + 6.0 if not wide else Toasts.UNDER)


# ---------------------------------------------------------------- showing where

## Opens what the quest is about.
func show_me() -> void:
	var g := Game.g
	var town := Tutorial.town(g)
	Sound.play("page")
	if _id in ON_PAGE:
		screen.show_town(town)
		await get_tree().process_frame
		var what: Variant = screen._pages.town.spots.get(_id)
		if is_instance_valid(what):
			(screen._panel.get_node("town") as ScrollContainer).ensure_control_visible(what)
	elif _id == str(Tutorial.data().side.id):
		var at := Tutorial.late(g)
		if not at.is_empty():
			screen.show_town(at[0])
			if screen._pages.town.shop() != at[1]:
				screen._press_shop(at[0], at[1])
	else:
		screen._see_town(town)


## The card about a late loan goes to the top of what's left of a phone's page,
## or its buttons are out of sight.
func bring_late() -> void:
	if _id != str(Tutorial.data().side.id) or screen._wide:
		return
	await get_tree().process_frame
	var what: Variant = screen._pages.town.spots.get("late")
	if is_instance_valid(what):
		(screen._panel.get_node("town") as ScrollContainer).scroll_vertical = int((what as Control).position.y)


## Where the ring goes, on the screen. Empty when there's nothing to press yet.
func spot() -> Rect2:
	var g := Game.g
	match _id:
		"clock":
			return screen._pause.get_global_rect() if Game.paused else Rect2()
		"lend":
			return _shop(Tutorial.shop(g, "idle"))
		"collect":
			return _shop(Tutorial.shop(g, "ready"))
		"late":
			var at := Tutorial.late(g)
			return Rect2() if at.is_empty() or (screen.tab == "town" and screen._pages.town.shop() == at[1]) else _shop(at)
	if not _id in ON_PAGE or float(Tutorial.progress(g, _id).get("share", 1.0)) < 1.0:
		return Rect2()
	if screen.tab != "town":
		return screen._buttons.town.get_global_rect()
	var what: Variant = screen._pages.town.spots.get(_id)
	if screen._pages.town.town != Tutorial.town(g) or not is_instance_valid(what):
		return Rect2()
	var page: Rect2 = screen._panel.get_node("town").get_global_rect()
	var rect: Rect2 = (what as Control).get_global_rect()
	return rect if page.grow(4.0).encloses(rect) else Rect2()


func _shop(at: Array) -> Rect2:
	if at.is_empty() or not (screen._wide or screen.tab in ["map", "town"]):
		return Rect2()
	var here := screen.map.shop_at(at[0], at[1])
	if here.size == Vector2.ZERO:
		return here
	here.position += screen.map.global_position
	return here if screen.map.get_global_rect().encloses(here) else Rect2()


func _process(delta: float) -> void:
	_t += delta
	if _card.visible:
		_ring.queue_redraw()


func _draw_ring() -> void:
	if not Game.playing() or not Tutorial.on(Game.g) or not _card.visible or screen._stats != null:
		return
	var at := spot()
	if at.size == Vector2.ZERO:
		return
	at.position -= global_position
	var beat := 0.0 if _still else sin(_t * 4.0)
	# Dark on both sides of the gold, or it's lost on a town's yellow ground.
	_ring.draw_style_box(Ui.box(Color.TRANSPARENT, 14, Color(Ui.NIGHT, 0.75), 7, 0), at.grow(6.0 + 2.0 * beat))
	var box := Ui.box(Color(Ui.GOLD, 0.0), 12, Ui.GOLD.lightened(0.15 + 0.15 * beat), 3, 0)
	_ring.draw_style_box(box, at.grow(4.0 + 2.0 * beat))


# ---------------------------------------------------------------- the end

## A letter, once nothing else is open.
func _goodbye() -> void:
	if House.waiting(Game.g) or not get_tree().current_scene.find_children("*", "Modal", true, false).is_empty():
		return
	var bye: Dictionary = Tutorial.data().goodbye
	var pieces: Array = [Ui.text(Words.of(bye.title), 22, Ui.INK, "title"), Ui.text(Words.of(bye.text), 16, Ui.INK)]
	var earned := float(Game.g.lifetime) - float(Game.g.guide.get("earned", Game.g.lifetime))
	if earned >= 1.0:
		pieces.append(Ui.text(Words.say("While you did nothing, the house earned {money}.", {"money": Balls.words(earned)}), 16, Ui.INK))
	for n: Dictionary in bye.next:
		pieces.append(Ui.row([Glyph.of(n.icon, 18.0, Color("8a5a1c")), Ui.text(Words.of(n.text), 15, Ui.INK)], 10))
	var m := Modal.open(screen, pieces, false, false, true)
	m.body.add_child(Ui.main_button(Words.say("I'll take it from here"), func() -> void:
		m.close()
		Game.leave_guide()))
