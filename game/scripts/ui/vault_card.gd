class_name VaultCard
extends Sheet
## Money stored with Forway, on Forway's page: how much, what it brings, how to
## store more and how to get it back (scripts/sim/vault.gd).

const PARTS := [0.25, 0.5, 1.0]


func _ready() -> void:
	super()
	size_flags_vertical = SIZE_SHRINK_BEGIN


func shape() -> Variant:
	var v := Vault.of(Game.g)
	return [Vault.open(Game.g), float(v.out) > 0.0, int(v.ready), Vault.stored(Game.g) >= 1.0, float(v.old) >= 1.0, Vault.idle(Game.g) >= 1.0, int(v.keep)]


func build() -> void:
	var v := Vault.of(Game.g)
	var pieces: Array = [Ui.row([Glyph.of("chest", 18.0, Ui.GOLD), Ui.text(Words.say("Stored with Forway"), 14, Ui.DIM), money(func() -> float: return Vault.stored(Game.g), 20)])]
	var chips: Array = []
	if Vault.stored(Game.g) >= 1.0:
		chips.append(money_chip("stored-interest", func() -> float: return Vault.interest(Game.g)))
	if float(v.old) >= 1.0:
		chips.append(money_chip("stored-whole", func() -> float: return float(Vault.of(Game.g).old)))
	if float(v.out) > 0.0:
		chips.append(Chip.of({"kind": "stored-coming", "pearls": float(v.out), "value": Ui.short(float(v.out)), "until": int(v.ready)}))
	if Vault.idle(Game.g) >= 1.0:
		chips.append(money_chip("thieves", func() -> float: return Vault.idle(Game.g)))
	if not chips.is_empty():
		pieces.append(Chip.row(chips))
	if Vault.open(Game.g):
		pieces.append(_move(Words.say("Store"), "down", func() -> float: return Lending.free_money(Game.g), Vault.store))
		if Vault.stored(Game.g) >= 1.0:
			pieces.append(_move(Words.say("Take out"), "up", func() -> float: return float(Vault.of(Game.g)["in"]), Vault.take))
		pieces.append(_by_itself(int(v.keep)))
	pieces.append(Fold.make("forway-vault", Words.say("How storing works"), func() -> Array:
		var r := Vault.rules()
		return [Ui.text(Words.join([
			Words.say("Forway pays {rate} a month on what you store with it, on as much as {n} years of your earnings. There is no fee and no limit, and it takes {days} days to come back.", {"rate": Words.percent(float(r.rate)), "n": int(r.pays_on_years), "days": int(r.days)}),
			Words.say("Thieves only find what's in the house. But Forway helps itself when you owe it, and the courts know what you have."),
			Words.say("What was there for the whole last five years goes to the heir whole.")]), 14)], [], "info"))
	add_child(Ui.card(pieces))


## A quarter, a half, all of it: each button says how much that is.
func _move(words: String, icon: String, of_what: Callable, how: Callable) -> Control:
	var name_ := Ui.label(words, 14, Ui.DIM)
	name_.custom_minimum_size.x = 64
	var row := Ui.row([name_], 6)
	for part: float in PARTS:
		var b := Act.make(Words.percent(part) if part < 1.0 else Words.say("All"), func() -> void:
			Sound.play("paid" if icon == "down" else "gift")
			Game.act(func() -> void: how.call(Game.g, float(of_what.call()) * part)))
		live(func() -> void:
			var n: float = float(of_what.call()) * part
			b.show_marks([{"pearls": n, "value": Ui.short(n)}])
			b.disabled = n < 1.0
			b.queue_redraw())
		row.add_child(b)
	return row


## A standing order: so many months of earnings stay here, the rest is stored.
func _by_itself(now: int) -> Control:
	var row := Ui.row([], 6)
	for months: int in [0, 6, 12]:
		var b := Ui.button(Words.say("Off") if months == 0 else VrakiDate.span(180 if months == 6 else VrakiDate.YEAR), func() -> void:
			Game.act(func() -> void: Vault.of(Game.g).keep = months), Color("2f5a41") if months == now and months > 0 else (Ui.EDGE if months == now else Ui.RAISED))
		row.add_child(b)
	return Ui.column([Chip.make("stored-by-itself"), row], 6)
