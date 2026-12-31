# 24 — First steps, a guide for new players

Written December 26, 2026, with the guide it describes, from [Deovandski's message](research/2026-12-26-first-month-tutorial.md). It's playable.

## What he asked for (decided)

- **A tutorial through the first month,** to "handhold the player for just a little bit".
- **As quests,** in a list.
- **"All the way to hiring the first steward And letting the game go idle for a little bit."**
- **An X closes it,** for whoever doesn't want it.

Everything below is how Claude did it, so it's **proposed**.

![The guide on a phone: the first loan, somebody who didn't pay, the first steward, and the letter at the end](img/first-steps.webp)

## The quests

| | Quest | Done when |
| --- | --- | --- |
| 1 | **Your first loan** | Somebody has your money |
| 2 | **Start the clock** | It runs. In a new house it waits until here |
| 3 | **Get it back** | A loan was collected |
| 4 | **Fair, or a shark** | One of the terms was pressed, also the one that was on already |
| 5 | **A bigger office** | The first office is at level 2 |
| 6 | **Your first steward** | Somebody runs the first town |
| 7 | **Do nothing** | 60 days passed since, with the game open or away |
| | **Somebody didn't pay** | Comes in between when a loan is late, and goes when it's dealt with |
| | **Nothing to lend** | Comes in between when nobody owes the house anything and there isn't enough for a loan. Goes once there is ([28](28-borrowing.md)) |

- **The order isn't forced.** Whoever hires a steward first has that one ticked off already.
- **A quest that can't be done is left out.** The Tolerideme farm villages only allow fair terms, so there are six.
- **At the end** there's a letter: what the house earned in the time the player did nothing, and what comes next.
- **Quests pay nothing.** Closing the guide costs nothing.

## On the screen

- **One quest at a time,** in two lines, with how far along it is. On a phone it's a strip under the money, so it covers nothing. On a computer it's a card over the map.
- **A gold ring** is around what to press, when it can be pressed. "Show me" goes there.
- **The X closes it at the first press,** with no question. The clock starts if it was still waiting.
- **It doesn't come back by itself,** in this house or the next one on that device. "First steps" in the menu shows all the quests, and starts the guide again.
- **Nothing is locked.** Everything in the game can be done while the guide is there.
- **Dev Mode** has a house called "The first day", to see it at any time.

## How long it takes

The first four quests fit in the first month and a half. A steward costs two and a half to five times what a house starts with, so the sixth takes two to four minutes with five of the backers, and about eight with the Tolerideme farm villages. Fitting it in one month would need a cheaper first steward, or a backer who pays for part of it. **The price stays (decided):** Deovandski picked "Keep the price", so the guide goes on until the steward is there.

## Where it is

The words and the order are in [game/data/tutorial.json](../../game/data/tutorial.json), the rules in `game/scripts/sim/tutorial.gd`, and the card and the ring in `game/scripts/ui/guide.gd`.
