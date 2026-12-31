class_name Effects
extends RefCounted
## What is at work on something, as a list a screen can show: status effects,
## what an answer will do, a backer's bonus and catch, a tradition. Each one is
## what Chip.of() takes: {kind, value, tone, until, chance, pearls, more, …},
## with the kinds in data/chips.json. The rules themselves are elsewhere
## (mods.gd, choices.gd, forway.gd, lending.gd); this only reads them, so a
## chip can never say something the game doesn't do.

## Is more of it good? What isn't here is, when it goes up.
const WORSE := ["unpaid", "ire", "bill", "open", "level", "clerk", "strain", "seize_ire", "flee", "cut"]


static func _signed(n: float) -> String:
	# The sign of less than nothing is a real minus, as wide as the plus.
	return Words.say("+{n}", {"n": _bare(n)}) if n > 0.0 else Words.say("−{n}", {"n": _bare(-n)})


## A number of points with its sign: "+12", "−0.3" with two digits.
static func signed(n: float, digits := 0) -> String:
	if digits == 0:
		return _signed(roundf(n)) if roundf(n) != 0.0 else "0"
	var words := Words.number("%.*f" % [digits, absf(n)])
	return Words.say("+{n}", {"n": words}) if n > 0.0 else Words.say("−{n}", {"n": words})


static func _bare(n: float) -> String:
	return Words.number("%.1f" % n) if n < 10.0 and not is_equal_approx(n, roundf(n)) else str(roundi(n))


## "+25%", "−40%".
static func change(share: float) -> String:
	return Words.say("+{n}", {"n": Words.percent(share)}) if share > 0.0 else Words.say("−{n}", {"n": Words.percent(-share)})


static func _tone(name: String, up: bool) -> String:
	return "good" if up != (name in WORSE) else "bad"


static func _kind(before: String, name: String) -> String:
	return before + name.replace("_", "-")


# ---------------------------------------------------------------- numbers that bend others

## {"size": 1.25} as [Loans +25%]. `also` goes into each: until, more.
static func of_mods(mods: Dictionary, also := {}) -> Array:
	var out: Array = []
	for name: String in mods:
		if name in ["until", "years"]:
			continue
		if name == "inherit":
			out += of_adds({"inherit": mods.inherit}, also)
		elif not is_equal_approx(float(mods[name]), 1.0):
			var by := float(mods[name]) - 1.0
			out.append({"kind": _kind("mod-", name), "value": change(by), "tone": _tone(name, by > 0.0)}.merged(also))
	return out


static func of_adds(adds: Dictionary, also := {}) -> Array:
	var out: Array = []
	for name: String in adds:
		if float(adds[name]) != 0.0:
			out.append({"kind": _kind("add-", name), "value": change(float(adds[name])), "tone": _tone(name, float(adds[name]) > 0.0)}.merged(also))
	return out


## A tradition, as often as the family has it.
static func of_tradition(t: Dictionary, rank := 1) -> Array:
	var mods := {}
	for name: String in t.get("mods", {}):
		mods[name] = pow(float(t.mods[name]), rank)
	var adds := {}
	for name: String in t.get("add", {}):
		adds[name] = float(t.add[name]) * rank
	return of_mods(mods) + of_adds(adds)


# ---------------------------------------------------------------- what an answer does

## The effects of a question's answer or a backer's surprise (choices.gd says
## what each one is). With a house, what it costs is told in money.
static func of_answer(effects: Dictionary, g := {}) -> Array:
	var out: Array = []
	for key: String in effects:
		var v: Variant = effects[key]
		match key:
			"money_share", "stolen_share", "earn_share":
				var of_what := 0.0
				if not g.is_empty():
					of_what = Vault.all(g) if key == "money_share" else float(g.money) if key == "stolen_share" else Choices.year_worth(g)
				var e := {"kind": "money", "tone": "good" if float(v) > 0.0 else "bad", "value": change(float(v)),
					"about": Words.say("A share of all your money, at once.") if key == "money_share" else Words.say("A share of the money in the house, at once.") if key == "stolen_share" else Words.say("A share of what you earned last year, at once.")}
				if of_what > 0.0:
					e.more = [change(float(v))]
					e.pearls = of_what * float(v)
					e.value = Balls.change(e.pearls)
				out.append(e)
			"due_share":
				out.append({"kind": "bill", "value": change(float(v)), "tone": "bad" if float(v) > 0.0 else "good"})
			"ire":
				out.append({"kind": "ire", "value": _signed(float(v)), "tone": "bad" if float(v) > 0.0 else "good"})
			"strain":
				out.append({"kind": "debt", "value": change(float(v) / 100.0), "tone": "bad" if float(v) > 0.0 else "good"})
			"loyalty":
				out.append({"kind": "trust", "value": change(float(v)), "tone": "good" if float(v) > 0.0 else "bad"})
			"standing":
				out.append({"kind": "name-fair" if float(v) > 0.0 else "name-shark", "value": _signed(absf(float(v)))})
			"signatures":
				out.append({"kind": "exile", "value": _signed(float(v))})
			"mod":
				var years := int(v.get("years", 0))
				var also := {"until": int(g.day) + years * VrakiDate.YEAR} if not g.is_empty() and years > 0 else {"more": [VrakiDate.span(years * VrakiDate.YEAR) if years > 1 else VrakiDate.span(VrakiDate.YEAR)]}
				out += of_mods(v, also)
			"cancel_loans", "shut_shops":
				var where := str(effects.get("region", ""))
				out.append({"kind": key.replace("_", "-"), "value": str(int(v)), "more": [Vraki.region_name(where)] if where != "" else []})
			"lose_office", "lose_village", "lose_clerk", "free_village", "forgive_late":
				out.append({"kind": key.replace("_", "-")})
			"gamble":
				out.append({"kind": "gamble", "value": Words.say("×{n}", {"n": _bare(float(v.earn))}), "chance": float(v.chance)})
	return out if not out.is_empty() else [{"kind": "nothing"}]


## What dealing with a late loan does: "extend" (if they say yes), "knock",
## "seize" or "forgive". It's tried with the real rules on a copy, so a button
## never promises anything else than what happens.
static func of_deal(g: Dictionary, id: String, i: int, what: String) -> Array:
	var after := _copy(g, id)
	match what:
		"extend":
			Lending.grant(after, id, i)
		"knock":
			Lending.knock(after, id, i)
		"seize":
			Lending.seize(after, id, i)
		"forgive":
			Lending.forgive(after, id, i)
	var region := str(Vraki.town(id).region)
	var t: Dictionary = after.towns[id]
	var money := float(after.money) - float(g.money)
	if what == "knock" and t.shops[i].s == "out":
		money += float(t.shops[i].p)   # the last knock lends again at once, and that isn't a cost
	var kept_back := float(after.get("banked", 0.0)) - float(g.get("banked", 0.0))
	var ire := Forway.ire(after, region) - Forway.ire(g, region)
	var debt := float(t.strain) - float(g.towns[id].strain)
	var trust := float(t.loyalty) - float(g.towns[id].loyalty)
	var out: Array = []
	if money > 0.0:
		out.append({"kind": "money", "pearls": money, "value": Balls.change(money), "tone": "good"})
	if kept_back > 0.0:
		out.append({"kind": "banks", "pearls": kept_back, "value": Balls.change(kept_back)})
	if absf(ire) >= 0.05:
		out.append({"kind": "ire", "value": _signed(ire), "tone": "bad" if ire > 0.0 else "good"})
	if absf(debt) >= 0.5:
		out.append({"kind": "debt", "value": change(debt / 100.0), "tone": "bad" if debt > 0.0 else "good"})
	if absf(trust) >= 0.005:
		out.append({"kind": "trust", "value": change(trust), "tone": "good" if trust > 0.0 else "bad"})
	return out


## The house as it is, to try something on: its own copy of all that one town's
## deal can touch. The other towns are only read, and the book starts empty.
static func _copy(g: Dictionary, id: String) -> Dictionary:
	var out := {}
	for key: String in g:
		if key != "towns" and key != "news":
			out[key] = g[key].duplicate(true) if g[key] is Dictionary or g[key] is Array else g[key]
	out.news = []
	out.towns = (g.towns as Dictionary).duplicate()
	out.towns[id] = (g.towns[id] as Dictionary).duplicate(true)
	return out


# ---------------------------------------------------------------- the backer

## What a backer's bonus and catch do in a year, best things first. Some of
## them change with the years they have stood behind the house (`backed`).
static func of_backer(id: String, year: int, backed := 0.0) -> Array:
	var r := Backers.rules(id, year)
	var grows: Dictionary = r.get("grows", {})
	var adds: Dictionary = r.get("add", {}).duplicate()
	if grows.has("cut"):
		adds.cut = float(adds.get("cut", 0.0)) + float(grows.cut) * backed
	var out := of_mods(r.get("mods", {})) + of_adds(adds)
	for set_: String in ["near", "beyond"]:
		var there: Dictionary = r.get(set_, {})
		var here: Dictionary = there.get("mods", {}).duplicate()
		if set_ == "near" and grows.has("bill_near") and here.has("bill"):
			here.bill = minf(1.0, float(here.bill) + float(grows.bill_near) * backed)
		for e: Dictionary in of_mods(here):
			if e.kind == "mod-bill" and grows.has("bill_near"):
				e.more = [Words.say("It fades by {share} every year.", {"share": Words.percent(float(grows.bill_near))})]
			out.append(e.merged({"value": _where(there, set_ == "beyond", e.value)}, true))
		if there.get("safe", false):
			out.append({"kind": "no-raids", "more": [_place(there)]})
	for e: Dictionary in out:
		if e.kind == "add-cut" and grows.has("cut"):
			e.more = [Words.say("It grows by {share} every year.", {"share": Words.percent(float(grows.cut))})]
	for flag: String in ["no_extensions", "no_knocking", "no_seizing", "no_rivals", "late_by_hand", "ends_with"]:
		if r.get(flag, false):
			out.append({"kind": flag.replace("_", "-")})
	if r.get("all_by_itself", false):
		out.append({"kind": "runs-by-itself"})
	match r.get("terms", []):
		["fair"]: out.append({"kind": "only-fair"})
		["shark"]: out.append({"kind": "only-shark"})
		["fair", "neutral"]: out.append({"kind": "no-shark"})
	if r.has("per_village"):
		out.append({"kind": "per-village", "value": change(float(r.per_village))})
	if r.has("two_sides"):
		out.append({"kind": "two-sides"})
	if r.has("angry_after"):
		out.append({"kind": "no-threats"})
	if r.has("ends_after_extensions"):
		out.append({"kind": "ends-after", "value": str(int(r.ends_after_extensions))})
	if r.has("start_money"):
		out.append({"kind": "start-money", "value": Words.say("×{n}", {"n": _bare(float(r.start_money))})})
	if r.has("signatures"):
		out.append({"kind": "exile", "value": _signed(float(r.signatures))})
	if r.has("banks_until"):
		out.append({"kind": "banks", "value": Words.say("×{n}", {"n": _bare(float(r.banks_until.times))}), "more": [str(int(r.banks_until.year))]})
	for town: String in r.get("closed", []):
		out.append({"kind": "closed-town", "value": Vraki.town_name(town)})
	for y: Dictionary in r.get("yearly", []):
		for e: Dictionary in of_answer(y.effects):
			out.append(e.merged({"chance": float(y.chance), "more": [Words.say("It may happen once a year: {chance}.", {"chance": Words.percent(float(y.chance))}), Words.of(y.text)] + e.get("more", [])}, true))
	var bad := out.filter(func(e: Dictionary) -> bool: return tone_of(e) == "bad")
	return out.filter(func(e: Dictionary) -> bool: return tone_of(e) != "bad") + bad


# ---------------------------------------------------------------- at court

## What a step of influence does (data/influence.json, "does").
static func of_court(does: Dictionary) -> Array:
	var mods := does.duplicate()
	for own: String in ["shield", "bribe", "raids"]:
		mods.erase(own)
	var out := of_mods(mods)
	if does.get("shield", false):
		out += [{"kind": "no-raids"}, {"kind": "never-signs"}]
	if does.has("bribe"):
		out.append({"kind": "bribe-price", "value": change(float(does.bribe) - 1.0)})
	if does.has("raids"):
		out.append({"kind": "fewer-raids", "value": change(float(does.raids) - 1.0)})
	return out


## What a favour does, or how long it still works.
static func of_favour(g: Dictionary, court: String, f: Dictionary) -> Array:
	var until := Influence.until(g, court, f.id)
	match f.id:
		"calm": return [{"kind": "ire", "value": _signed(float(f.ire)), "tone": "good"}]
		"rivals-out": return [{"kind": "rivals-out", "until": until} if until > 0 else {"kind": "rivals-out", "value": VrakiDate.span(int(f.years) * VrakiDate.YEAR)}]
		"reopen": return [{"kind": "reopen", "value": str(Influence.closed_towns(g, court).size())}]
		"discount": return [{"kind": "bill", "value": change(float(f.bill)), "tone": "good"}.merged({"until": until} if until > 0 else {})]
		"unsign": return [{"kind": "exile", "value": _signed(-1.0), "tone": "good"}]
	return []


static func tone_of(e: Dictionary) -> String:
	return str(e.get("tone", about_kind(str(e.get("kind", ""))).get("tone", "")))


static func icon(e: Dictionary) -> String:
	return str(e.get("icon", about_kind(str(e.get("kind", ""))).get("icon", "")))


## A kind's own line in data/chips.json.
static func about_kind(kind: String) -> Dictionary:
	return Db.data("chips").chips.get(kind, {})


## "+30% in Triangle", "−65% on the coast".
static func _where(where: Dictionary, beyond: bool, value: String) -> String:
	if beyond:
		# i18n: {value} is "+150%": how much, everywhere but on the backer's own ground
		return Words.say("{value} elsewhere", {"value": value})
	if where.has("region"):
		return Words.say("{value} in {place}", {"value": value, "place": Vraki.region_short(where.region)})
	if (where.get("towns", []) as Array).size() == 1:
		return Words.say("{value} in {place}", {"value": value, "place": Vraki.town_name(where.towns[0])})
	if where.get("coast", false):
		return Words.say("{value} on the coast", {"value": value})
	# i18n: {value} is "+30%": how much, only on the backer's own ground
	return Words.say("{value} on their ground", {"value": value})


static func _place(where: Dictionary) -> String:
	return Vraki.town_name(where.towns[0]) if (where.get("towns", []) as Array).size() == 1 else ""


# ---------------------------------------------------------------- at work now

## The house's status effects, the most urgent first: over the map and on the
## House page.
static func house(g: Dictionary) -> Array:
	var out: Array = []
	var f: Dictionary = g.forway
	if f.called_in:
		out.append({"kind": "called-in", "until": VrakiDate.next_council(int(g.day))})
	if int(f.signatures) > 0:
		out.append({"kind": "exile", "value": Words.say("{n} of {all}", {"n": int(f.signatures), "all": int(Forway.rules().signature.exile)})})
	if g.get("angry", false):
		out.append({"kind": "angry-backer"})
	for r: Dictionary in Vraki.regions():
		if Forway.offices_in(g, r.id) > 0:
			out += _region(g, r.id, Vraki.region_short(r.id))
	if float(f.loan) > 0.0:
		out.append({"kind": "forway-loan", "value": Words.percent(float(Forway.rules().loan.takes))})
	var debt := Debts.now(g)
	if not debt.is_empty():
		out.append({"kind": "rival-debt", "value": Rivals.name_of(str(debt.who)), "until": Debts.comes(g)})
	if Debts.dry(g):
		out.append({"kind": "nothing-to-lend"})
	for m: Dictionary in g.mods:
		out += of_mods(m, {"until": int(m.until)})
	for r: Dictionary in Vraki.regions():
		if Influence.keeps_rivals_out(g, r.id):
			out.append({"kind": "rivals-out", "value": Vraki.region_short(r.id), "until": Influence.until(g, r.id, "rivals-out")})
	if g.steward.on:
		out.append({"kind": "steward"})
	for id: String in g.get("rivals", {}).get("truce", {}):
		if Rivals.at_truce(g, id):
			out.append({"kind": "at-truce", "value": Rivals.name_of(id), "until": int(g.rivals.truce[id])})
	return out


static func _region(g: Dictionary, region: String, value := "") -> Array:
	var ire := Forway.ire(g, region)
	if Influence.shields(g, region):
		return []
	if ire >= float(Forway.rules().signature.at):
		return [{"kind": "signs", "value": value}]
	return [{"kind": "raids", "value": value}] if ire > float(Forway.rules().raid.from) else []


## What stands out about a town with an office.
static func town(g: Dictionary, id: String) -> Array:
	var t: Dictionary = g.towns.get(id, {})
	if t.is_empty():
		return []
	var out: Array = []
	var sits := Rivals.trouble_in(g, id)
	if not sits.is_empty():
		out.append({"kind": "trouble-here", "until": int(sits.until)})
	var st: Dictionary = Lending.eco().strain
	if float(t.strain) >= float(st.worries_at):
		out.append({"kind": "worries"})
	out += _region(g, Vraki.town(id).region)
	if Influence.shields(g, Vraki.town(id).region):
		out.append({"kind": "no-raids"})
	if Lending._other_side_angry(g, id):
		out.append({"kind": "unpaid-side"})
	if House.does_well(t):
		out.append({"kind": "doing-well"})
	if Mods.on_ground(g, id):
		out.append({"kind": "home-ground", "value": change(float(Lending.eco().ground_bonus))})
	if t.clerk and Stewards.of(g, id).is_empty():
		out.append({"kind": "clerk"})
	return out


## What lending on some terms in a town means.
static func terms(g: Dictionary, id: String, which: String) -> Array:
	var e: Dictionary = Lending.eco().terms[which]
	var out: Array = [
		{"kind": "loan", "pearls": Lending.loan_size(g, id, which), "value": Balls.number(Balls.unit(Lending.loan_size(g, id, which))[1])},
		{"kind": "pays", "value": Words.percent(roundf(Lending.pays(g, id, which) * 100.0) / 100.0), "tone": "good" if float(e.pays) > 0.8 else "bad"}]
	if e.by_itself:
		out.append({"kind": "runs-by-itself"})
	if which == "fair":
		out.append({"kind": "trust", "icon": "heart", "value": "", "tone": "good", "name": Words.say("Trust grows")})
	elif which == "shark":
		out.append({"kind": "ire", "name": Words.say("Ire grows"), "tone": "bad"})
		out.append({"kind": "debt", "name": Words.say("Debt grows"), "tone": "bad"})
	return out
