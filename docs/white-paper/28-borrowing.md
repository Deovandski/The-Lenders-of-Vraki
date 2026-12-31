# 28 — Small first loans, and borrowing for the house

Drafted December 31, 2026, and playable. Deovandski asked for it after his own house got stuck. That a house can borrow from Forway and from rivals, and that the game starts with smaller loans, is **decided**. How it works and every number are **proposed**.

## What was wrong

His house stood in Tolerideme with 345 Pearls. The cheapest loan there was 385, and nobody owed it anything. So there was nothing left to press, and time alone brought nothing.

- **The first loans were too big.** A new house starts with 700 Pearls, and a fair loan in Tolerideme was 354 of them. The office had two borrowers, and there was only enough for one. One loan that never came back was half of everything.
- **Forway's loan was there already,** at the bottom of its page, where nobody looks for it in trouble. It was also a trap: 3% a day grows faster than a fair house can earn, and after about three months it was called in.
- **No test had seen it.** The houses in the tests always chase a late loan. Now one kind of player in the trials forgives everybody: in eight houses in Tolerideme, one of them got stuck for good.

## Smaller first loans

- **A new office has four borrowers instead of two, and each borrows half as much.** Together they borrow what they did before, so a house grows as fast as it did, and one loan that goes wrong is a quarter of the round instead of half.
- **It evens out as the office grows.** Once a town is full, its loans are what they always were.
- **The last Pearls can always be lent.** When nobody owes the house anything and there isn't enough for a loan, one borrower takes what there is.

| | First loan, before | First loan, now | Money at the start |
| --- | --- | --- | --- |
| Tolerideme farm villages (fair) | 354 | 177 | 700 |
| Triangle Lovers | 252 | 126 | 700 |
| Freeish village leaders | 177 | 88 | 700 |
| Flatland bandit families | 167 | 83 | 700 |
| Sundeath's Pharaoh | 103 | 52 | 700 |
| Ganyrami ruins | 90 | 45 | 700 |

`game/tests/start_trials.gd` plays many young houses, with players who are careful, eager or soft. With the small loans none of them ran dry, and the first steward comes on about the same day as before.

## Two doors for a loan

| | Forway | A rival shark |
| --- | --- | --- |
| **How much** | A loan for every borrower you have, or three months of earnings if that's more | About a loan for every borrower. A friend lends more, an enemy half |
| **Rate** | 3% a day (Lore) | A part of the region's own rate: a fifth of it for a friend, half when they're wary, all of it for an enemy |
| **From what you earn** | 70% until it's paid (Lore) | Nothing |
| **When** | Whenever you like (Lore) | In 30 days (Lore), and they come ten days later |
| **At most** | Twice the loan, however long it takes | What you agreed on for the day. It doesn't grow after that |
| **If you don't** | A council calls it in once it's a year old, and then the old rules hold: nine tenths, and the end of the house if it's still owed one council later | They take what there is, but leave enough for one loan, and borrowers for what's missing: never more than half of them, for a year. The debt is over, and they remember it |

- **They are opposites on purpose.** Forway is slow and patient, and takes a part of every Pearl. A shark asks for nothing, until the day.
- **Another month** from a shark costs a fifth of what you owe, then two fifths, and so on. It's what your own borrowers pay (Lore).
- **Even an enemy lends.** They would love to see you miss the day. It also means there is always a way out.
- **Paying back is remembered too,** once a year at most, or borrowing would be a way to make friends.
- **Whoever is gone asks for nothing.** Ruin the shark you owe, or buy the whole business, and the debt is gone.
- **One of each at a time.** The lore allows one personal loan at a time.

## Where you see it

![The town's page with nothing to lend and the button Borrow money, the list of who lends to the house, and both loans once they are signed](img/borrowing.webp)

- **On the town's page,** a button "Borrow money" comes up as soon as somebody waits for a loan and there isn't enough. It opens a list with Forway, three sharks, and your own money that is put aside for the bill or stored with Forway.
- **On Forway's page and on each shark's.**
- **In the guide:** a quest "Nothing to lend" comes in between, as the late loan does, with the ring around the button ([24](24-first-steps.md)).
- **Over the map** a chip says "Nothing to lend", and another one whom you owe and when they come.
- **In Dev Mode,** the house "Nothing left to lend".

## Older saves

They open as before. A young office gets its new borrowers when the save is opened, and the next loans are the small ones. In a house like his, 345 Pearls are enough for a loan at once.

## Where it is

The rules are in `game/scripts/sim/debts.gd` and `forway.gd`, the numbers in [rivals.json](../../game/data/rivals.json) (`lends`), [forway.json](../../game/data/forway.json) (`loan`) and [economy.json](../../game/data/economy.json) (`first_borrowers`, `as_if`). `test_debts.gd` takes everything from a house for ten years, with each of the first six backers, and checks that there is always a way to go on.
