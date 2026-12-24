class_name Balls
extends RefCounted
## Money in the lore's ball currency (data/balls.json): 1 Amethyst is 50
## Pearls, 1 Aquamarine 500, 1 Sapphire 5,000. The game counts in Pearls.
## From Sinoi the Fisherman's scripts/balls.gd, with short forms for the big
## amounts an idle game reaches.

const COLORS := {"sapphire": Color("4f7df0"), "aquamarine": Color("4fd6c8"), "amethyst": Color("b57bee"), "pearl": Color("f4ecdf")}
const NAMES := {"sapphire": "Sapphires", "aquamarine": "Aquamarines", "amethyst": "Amethysts", "pearl": "Pearls"}
const BIG := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc"]


## The ball an amount is best shown in, and how many of them: ["amethyst", 3.4].
static func unit(pearls: float) -> Array:
	for ball: Dictionary in Db.data("balls").get("balls", []):
		if absf(pearls) >= float(ball.pearls) * 2.0 or ball.name == "pearl":
			return [str(ball.name), pearls / float(ball.pearls)]
	return ["pearl", pearls]


## "3.4", "120", "12.5K": never more than five characters or so.
static func number(n: float) -> String:
	var size := absf(n)
	var step := 0
	while size >= 9999.5 and step < BIG.size() - 1 or (step > 0 and size >= 999.5 and step < BIG.size() - 1):
		size /= 1000.0
		step += 1
	var words := ""
	if step == 0 and size >= 1000.0:
		words = "%d,%03d" % [int(roundf(size)) / 1000, int(roundf(size)) % 1000]
	elif size >= 99.95 or is_equal_approx(size, roundf(size)):
		words = "%d" % roundi(size)
	else:
		words = "%.1f" % size
	return ("-" if n < 0 and words != "0" else "") + words + BIG[step]


## "3.4 Amethysts".
static func words(pearls: float) -> String:
	var u := unit(pearls)
	var amount := number(u[1])
	var name := str(TranslationServer.translate(NAMES[u[0]]))
	return "%s %s" % [amount, name.trim_suffix("s") if amount == "1" else name]


static func color(pearls: float) -> Color:
	return COLORS[unit(pearls)[0]]
