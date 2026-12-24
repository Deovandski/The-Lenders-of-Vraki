class_name Check
extends SceneTree
## What every headless test shares: `ok()` counts failures, `done()` prints
## the line CI looks for and sets the exit code.

var failures := 0


func ok(good: bool, what: String) -> void:
	if good:
		print("  ok  ", what)
	else:
		failures += 1
		print("  FAIL  ", what)


func done(name: String) -> void:
	print("%s %s" % [name, "OK" if failures == 0 else "FAILED (%d)" % failures])
	quit(1 if failures > 0 else 0)


## Holds every council the careful way, until `day` or the end.
static func play(g: Dictionary, day: int, each := Callable()) -> void:
	while int(g.day) < day and g.over == "" and g.ending == "":
		if not (g.notices as Array).is_empty():
			g.notices.clear()
		elif not (g.council as Dictionary).is_empty():
			if not Steward.hold_council(g):
				House.settle(g, true)
				if not g.council.answered:
					House.answer(g, 0)
				if g.council.heir:
					var offers := Backers.offers(g, VrakiDate.year(int(g.day)), int(g.generation) + 1)
					House.succeed(g, offers[0].id, str(g.council.offers[0]))
				House.end_council(g)
		else:
			Sim.step(g)
			if each.is_valid():
				each.call(g)
