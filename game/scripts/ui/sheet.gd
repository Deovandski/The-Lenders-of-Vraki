class_name Sheet
extends VBoxContainer
## A page of the side panel. `build()` puts the pieces in; the small ones that
## change every day are kept up to date by `live()` without being replaced, so
## a button never disappears under a finger.

var _live: Array[Callable] = []
var _shape: Variant = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	Game.day_passed.connect(tick)
	Game.changed.connect(tick)
	rebuild()


func rebuild() -> void:
	if not Game.playing():
		return
	_live.clear()
	Ui.empty(self)
	_shape = shape()
	build()
	_run()


## Override: put the pieces in.
func build() -> void:
	pass


## Override: what has to change before the page is built again.
func shape() -> Variant:
	return null


## Runs `what` now and every day.
func live(what: Callable) -> void:
	_live.append(what)


## A label whose words are worked out every day.
func said(words: Callable, size := 15, color := Ui.INK_LIGHT, face := "text", wraps := false) -> Label:
	var l := Ui.text("", size, color, face) if wraps else Ui.label("", size, color, face)
	live(func() -> void: l.text = words.call())
	return l


## A chip whose value is worked out every day.
func chip(kind: String, value: Callable, tone := "") -> Chip:
	var c := Chip.make(kind, "", tone)
	live(func() -> void: c.value = value.call())
	return c


## A chip with money that changes every day.
func money_chip(kind: String, amount: Callable, tone := "") -> Chip:
	var about := {"kind": kind, "pearls": 0.0}
	if tone != "":
		about.tone = tone
	var c := Chip.of(about)
	live(func() -> void: c.money(amount.call()))
	return c


## Money: the ball and the number.
func money(amount: Callable, size := 15, color := Ui.INK_LIGHT) -> HBoxContainer:
	var dot := Ui.ball(size)
	var l := Ui.label("", size, color, "bold")
	live(func() -> void:
		var n: float = amount.call()
		dot.pearls = n
		l.text = Ui.short(n))
	return Ui.row([dot, l], 4)


## A button that costs money: grey until there's enough.
func buy(words: Callable, cost: Callable, press: Callable, fill := Ui.RAISED, icon := "") -> Act:
	var b := Act.make("", func() -> void: Game.act(press), [], fill, icon)
	live(func() -> void:
		var price: float = cost.call()
		b.say(words.call())
		b.show_marks([{"pearls": price, "value": Ui.short(price)}])
		b.disabled = Lending.free_money(Game.g) < price
		b.queue_redraw())
	return b


func tick() -> void:
	if not is_visible_in_tree() or not Game.playing():
		return
	if shape() != _shape:
		rebuild()
	else:
		_run()


func _run() -> void:
	for c in _live:
		c.call()
