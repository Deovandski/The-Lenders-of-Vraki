class_name Balls
extends RefCounted
## Money in the lore's ball currency (Vraki Atlas's, world/balls.json, the
## biggest first): 1 Amethyst is 50 Pearls, 1 Aquamarine 500, 1 Sapphire 5,000.
## The game counts in Pearls.
## From Sinoi the Fisherman's scripts/balls.gd, with short forms for the big
## amounts an idle game reaches.

const COLORS := {"sapphire": Color("4f7df0"), "aquamarine": Color("4fd6c8"), "amethyst": Color("b57bee"), "pearl": Color("f4ecdf")}
## How many thousands of thousands number() can shorten: see _short().
const STEPS := 9


## The ball an amount is best shown in, and how many of them: ["amethyst", 3.4].
static func unit(pearls: float) -> Array:
	for ball: Dictionary in Db.world("balls").get("balls", []):
		if absf(pearls) >= float(ball.pearls) * 2.0 or ball.id == "pearl":
			return [str(ball.id), pearls / float(ball.pearls)]
	return ["pearl", pearls]


## "3.4", "120", "12.5K": never more than five characters or so.
static func number(n: float) -> String:
	var size := absf(n)
	var step := 0
	while size >= 9999.5 and step < STEPS or (step > 0 and size >= 999.5 and step < STEPS):
		size /= 1000.0
		step += 1
	var words := ""
	if step == 0 and size >= 1000.0:
		words = "%d,%03d" % [int(roundf(size)) / 1000, int(roundf(size)) % 1000]
	elif size >= 99.95 or is_equal_approx(size, roundf(size)):
		words = "%d" % roundi(size)
	else:
		words = "%.1f" % size
	return _short(step, ("-" if n < 0 and words != "0" else "") + Words.number(words))


static func _short(step: int, n: String) -> String:
	match step:
		# i18n: 12.5K: thousands, as short as it gets. Keep K, M, B and the rest where players of idle games know them.
		1: return Words.say("{n}K", {"n": n})
		# i18n: millions
		2: return Words.say("{n}M", {"n": n})
		# i18n: thousands of millions (10 to the 9th)
		3: return Words.say("{n}B", {"n": n})
		# i18n: 10 to the 12th
		4: return Words.say("{n}T", {"n": n})
		# i18n: 10 to the 15th
		5: return Words.say("{n}Qa", {"n": n})
		# i18n: 10 to the 18th
		6: return Words.say("{n}Qi", {"n": n})
		# i18n: 10 to the 21st
		7: return Words.say("{n}Sx", {"n": n})
		# i18n: 10 to the 24th
		8: return Words.say("{n}Sp", {"n": n})
		# i18n: 10 to the 27th
		9: return Words.say("{n}Oc", {"n": n})
	return n


## "3.4 Amethysts".
static func words(pearls: float) -> String:
	var u := unit(pearls)
	var values := {"n": number(u[1])}
	# As it's written: 1.04 is shown as "1", so it's one Pearl.
	var n := snappedf(float(u[1]), 0.1)
	match str(u[0]):
		# i18n: Money. The four balls are names from the World Lore: write them as HusbandOutWorld's glossary does.
		"sapphire": return Words.count("{n} Sapphire", "{n} Sapphires", n, values)
		"aquamarine": return Words.count("{n} Aquamarine", "{n} Aquamarines", n, values)
		"amethyst": return Words.count("{n} Amethyst", "{n} Amethysts", n, values)
	return Words.count("{n} Pearl", "{n} Pearls", n, values)


## "+3.4", "−107": a number of balls that comes or goes. Its ball is drawn
## beside it.
static func change(pearls: float) -> String:
	var n := number(unit(absf(pearls))[1])
	return Words.say("+{n}", {"n": n}) if pearls >= 0.0 else Words.say("−{n}", {"n": n})


static func color(pearls: float) -> Color:
	return COLORS[unit(pearls)[0]]
