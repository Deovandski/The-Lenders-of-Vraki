extends Check
## A house is never stuck with nothing to lend: the last Pearls can always be lent, Forway and the rivals lend to the
## house, and neither loan can grow into something nobody could pay (scripts/sim/debts.gd, forway.gd).


func _init() -> void:
	_first_loans()
	_the_last_pearls()
	_an_old_save()
	_forway()
	_forway_calls()
	_a_rival()
	_they_come()
	_another_month()
	_nobody_left()
	_the_guide()
	_never_stuck()
	done("DEBTS")


func _house(backer := "tolerideme-farm-villages", money := 700.0) -> Dictionary:
	var g := House.new_game("Trial", backer, 5)
	g.money = money
	g.erase("ledger")
	return g


## Lends nothing any more, and has this much.
func _broke(money: float, backer := "tolerideme-farm-villages") -> Dictionary:
	var g := _house(backer, money)
	for t: Dictionary in g.towns.values():
		t.next = 2
	return g


func _first_loans() -> void:
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		var g := House.new_game("Trial", b.id, 5)
		var id: String = g.towns.keys()[0]
		ok(Lending.loan_size(g, id) * 3.0 <= float(g.money), "%s: the first money is enough for three loans (%d of %d)" % [b.id, Lending.loan_size(g, id), g.money])
	var g := _house()
	var id: String = g.towns.keys()[0]
	var full := float(Vraki.town(id).borrowers)
	for level in [1, 3, 6, 9, 20]:
		var together: float = Lending.young(id, level) * Lending.open_shops(id, level)
		ok(is_equal_approx(together, minf(full, 1.0 + level)), "at level %d they borrow what %d usual ones would" % [level, together])
	ok(is_equal_approx(Lending.young(id, 20), 1.0), "a full town borrows as before")


func _the_last_pearls() -> void:
	var g := _broke(60.0)
	var id: String = g.towns.keys()[0]
	ok(Debts.dry(g) and Lending.next_loan(g, id) == 60.0, "too little for a loan, so the next one is all there is")
	ok(Lending.lend_all(g, id) == 1 and float(g.money) < 1.0 and is_equal_approx(float(g.towns[id].shops[0].p), 60.0), "one borrower gets it")
	ok(not Debts.dry(g), "and then there's something to wait for")
	g.money = 60.0
	ok(not Lending.lend(g, id, 1), "with a loan out, a small rest stays in the chest")
	ok(not Lending.lend(_broke(0.4), id, 0), "nobody borrows half a Pearl")


## A save like the one Deovandski was stuck in on 2026-12-31: two borrowers, 345 Pearls, and loans of 385.
func _an_old_save() -> void:
	var g := _broke(345.0)
	var id: String = g.towns.keys()[0]
	g.towns[id].loyalty = 0.06
	g.towns[id].shops = (g.towns[id].shops as Array).slice(0, 2)
	g.forway.erase("paid")
	g.forway.erase("signed")
	var open := SaveFile.from_text(SaveFile.to_text(g))
	ok((open.towns[id].shops as Array).size() == 4, "an old office has four borrowers once it's opened again")
	ok(not Debts.dry(open) and Lending.lend(open, id, 0), "and enough money for a loan (%d of 345)" % Lending.loan_size(open, id))
	open = SaveFile.from_text(SaveFile.to_text(g))
	ok(Forway.borrow(open) and Lending.lend_all(open, id) == 4, "or it borrows, and lends to all of them")


func _forway() -> void:
	var g := _broke(0.0)
	var id: String = g.towns.keys()[0]
	ok(Forway.loan_offer(g) >= Lending.loan_size(g, id) * 4.0, "Forway lends enough for every borrower")
	ok(Forway.borrow(g) and not Forway.can_borrow(g), "one loan at a time")
	var got := float(g.forway.borrowed)
	g.money = 0.0
	# Nobody earns anything, for three years.
	play(g, 1080, func(_g: Dictionary) -> void: pass)
	ok(float(g.forway.loan) <= got * 2.0 + 1.0, "it stops growing at twice the loan (%d for %d)" % [g.forway.loan, got])
	g = _broke(0.0)
	Forway.borrow(g)
	for month in 24:
		Forway.earn(g, 10.0, "tolerideme", 0.0)
		Forway.month(g)
	ok(float(g.forway.paid) + float(g.forway.loan) <= got * 2.0 + 1.0, "and what was paid counts")


func _forway_calls() -> void:
	var g := _broke(0.0)
	Forway.borrow(g)
	g.money = 0.0
	g.day = VrakiDate.YEAR - 10
	Forway._settle(g, 0.0)
	ok(float(g.forway.loan) > 0.0 and not g.forway.called_in, "a council leaves a young loan alone")
	g.day = VrakiDate.YEAR * 5
	Forway._settle(g, 0.0)
	ok(float(g.forway.loan) == 0.0 and g.forway.called_in and (g.notices as Array).any(func(n: Dictionary) -> bool: return n.id == "called-in-loan"), "and calls in an old one, with a warning")
	g = _broke(0.0)
	Forway.borrow(g)
	g.money = 1e5
	g.day = VrakiDate.YEAR * 5
	Forway._settle(g, 0.0)
	ok(float(g.forway.loan) == 0.0 and not g.forway.called_in, "whoever has it just pays")


func _a_rival() -> void:
	var g := _broke(0.0)
	var all := Debts.lenders(g)
	ok(not all.is_empty(), "somebody lends to a small house")
	for id: String in Rivals.others(g):
		ok(Debts.offer(g, id) >= Lending.loan_size(g, g.towns.keys()[0]), "%s lends enough for one loan" % id)
	var who: String = all[0]
	var back := Debts.back(g, who)
	ok(Debts.borrow(g, who) and not Debts.can_borrow(g, who), "one of them at a time")
	ok(absf(Debts.owed_on_the_day(g) - back) <= 2.0, "what goes back is what they said")
	ok(Ledger.worth(g) < 1.0, "borrowed money is no wealth")
	g.money = 1e5
	var mood := Rivals.mood(g, who)
	Sim.run(g, 39)
	ok(not Debts.now(g).is_empty() and absf(Debts.owed(g) - back) <= 2.0, "it stops growing on the day")
	Sim.run(g, 1)
	ok(Debts.now(g).is_empty() and Rivals.mood(g, who) > mood, "ten days later they come, and like who pays")
	Ledger.settle(g)
	ok(float(g.ledger.sum.month.get("in:other", 0.0)) + float(g.ledger.sum.month.get("out:other", 0.0)) < 1.0, "all of it has a name in the books")


func _they_come() -> void:
	var g := _broke(0.0)
	var id: String = g.towns.keys()[0]
	var who: String = Debts.lenders(g)[0]
	Debts.borrow(g, who)
	g.money = 300.0
	var mood := Rivals.mood(g, who)
	g.towns[id].terms = "neutral"   # nobody lends by themselves
	Sim.run(g, 40)
	var theirs := (g.towns[id].shops as Array).filter(func(s: Dictionary) -> bool: return s.s == "rival").size()
	ok(Debts.now(g).is_empty() and theirs > 0 and theirs <= 2, "without enough they take borrowers, never more than half (%d)" % theirs)
	ok(float(g.money) >= Debts.smallest_loan(g) - 1.0, "and leave enough for one loan")
	ok(Rivals.mood(g, who) < mood and not (g.notices as Array).is_empty(), "they remember it, and the clock stops to say so")
	g.notices.clear()
	Rivals.dirty()
	ok(Debts.can_borrow(g, who), "but they'd do it again")
	ok(not SaveFile.from_text(SaveFile.to_text(g)).is_empty(), "and it can be saved")


func _another_month() -> void:
	var g := _broke(0.0)
	Debts.borrow(g, Debts.lenders(g)[0])
	g.money = 1e4
	ok(not Debts.can_extend(g), "no extra month before it's nearly due")
	g.day = 30
	var owed := Debts.owed(g)
	ok(Debts.extend(g) and absf(Debts.owed(g) - owed * 0.8) < 1.0 and int(Debts.now(g).d) == 60, "an extra month costs a fifth")


func _nobody_left() -> void:
	var g := _broke(0.0)
	var who: String = Debts.lenders(g)[0]
	Debts.borrow(g, who)
	Rivals._out(g, who, "ruined", true)
	Sim.run(g, 1)
	ok(Debts.now(g).is_empty(), "a shark that's ruined asks for nothing")


func _the_guide() -> void:
	var g := _broke(0.0)
	Tutorial.begin(g)
	ok(Tutorial.now(g) == "broke", "the guide says what to do with nothing to lend")
	Debts.borrow(g, Debts.lenders(g)[0])
	Tutorial.look(g)
	ok("broke" in g.guide.done and Tutorial.now(g) != "broke", "and goes on once there's money")


## Whatever a house has and owes, there's always something to do: nothing in the chest, every loan lost, and both
## loans taken, over ten years of never paying anybody by hand.
func _never_stuck() -> void:
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		var g := _broke(0.0, b.id)
		var stuck := 0
		var most := 0
		while int(g.day) < 3600 and g.over == "":
			g.notices.clear()
			if not (g.council as Dictionary).is_empty():
				House.settle(g, true)
				House.answer(g, 0)
				House.end_council(g)
			if Debts.dry(g) and Lending.free_money(g) < 1.0:
				Forway.borrow(g)
				if Lending.free_money(g) < 1.0:
					for id: String in Debts.lenders(g):
						if Debts.borrow(g, id):
							break
			stuck = stuck + 5 if Debts.dry(g) and Lending.free_money(g) < 1.0 else 0
			most = maxi(most, stuck)
			# Whatever comes in is gone at once.
			g.money = 0.0
			Sim.run(g, 5)
		ok(most <= 45, "%s: never more than a debt's length with no way out (%d days)" % [b.id, most])
