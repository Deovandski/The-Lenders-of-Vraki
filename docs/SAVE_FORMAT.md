# Save format

A saved game is one JSON object: the whole state the rules work on (`g` in `game/scripts/sim/`). Version **2** (`SaveFile.VERSION`).

## Where saves are

| File | What it is |
| --- | --- |
| `user://now.json` | The running game. Written every 30 seconds, two seconds after anything you do, at every council, and when the app closes or goes to the background. Removed when a game is over or has ended |
| `user://saves/<time>-<id>.json` | A save the player made. As many as they like |
| `user://saves/auto-<time>-<id>.json` | Made by the game at every council. The newest three are kept |
| `user://achievements.json` | What was earned on this device, across every game |
| `user://settings.json` | Language, text size, how loud the sounds are, whether the map has its focus shadow, Dev Mode, and whether the guide for new players was closed or finished |

In a browser, `user://` is the browser's own storage (IndexedDB). Files are written to a `.tmp` first and then renamed, so a crash never leaves half a save.

**As text:** "Move a save" gives `VRAKI1:` and then the JSON, gzipped, in base64.

**Shared gambits** are a text of their own, `VRAKI-GAMBITS-1 …`, with one list and nothing else from the save (`game/scripts/sim/gambit_text.gd`). People keep these texts, so a change to how they look raises `GambitText.VERSION`, and the older ones go on opening.

## What's in it

| Key | What it is |
| --- | --- |
| `version`, `id`, `name`, `saved_at`, `seconds` | The format, the game's own id, the house's name, when it was written, and how long it has been played |
| `day`, `next`, `rng` | Days since Asa 1st, 700 A.G.; the next day something is due; the dice |
| `money`, `lifetime`, `council_earned`, `year_earned`, `month_earned`, `last_year`, `months` | In Pearls |
| `generation`, `backer`, `backed_since`, `traditions`, `standing`, `renown`, `terms` | The family |
| `ire` | Region id to 0 to 100 |
| `forway` | The bill's base per region, what's put aside, arrears, signatures, bribes, the loan from Forway (`loan`, `borrowed`, and since December 31, 2026 `paid` and `signed`, the day), and what Forway owes the house |
| `towns` | Town id to an office: `level`, `terms`, `clerk`, `strain`, `loyalty`, `since`, `next`, `earned` and `shops` (the fields of a shop are at the top of `lending.gd`). `gone` is the last people who fled or lost their shop there, `asked` the last stewards who left, `set` is true where you chose the terms yourself, and `mine` where you run a town without its steward |
| `deeds` | What families remember: `<region>/<person>` to what was done to them (`forgiven` or `seized`) and the year. The newest 500 |
| `vault` | Money stored with Forway: `in`, `out` (on its way back) and `ready` (the day it's there), `old` (the least stored since the last council) and `keep` (months of earnings a standing order leaves in the house) |
| `influence`, `gifted`, `favours` | Court id to 0 to 100; to the day of the last gift; and `<favour>:<court>` to the day it stops working |
| `adv` | Adventurers with your money: who `asks`, who is `out`, who is `gone` and looked for (borrowers who fled too), who you have `known`, and when you `handed` somebody to Forway in a region. Read with a default, so it needed no new version |
| `gambits` | What you tell the stewards: `house` or a city's id to its `way` (the strategy) and `lists`, the ones you changed, each a list of `if`, `n`, `do` and `off` (all fields are at the top of `gambits.gd`). A house without it has stewards who go by their nature, so it needed no new version. A gambit this version doesn't know is left out, and the old `grows` of a steward becomes a gambit |
| `guide` | The quests for new players: which are `done`, the day it began, and a few things the rules can't see by themselves (all fields are at the top of `tutorial.gd`). A house without it has no guide, so it needed no new version |
| `market` | The goods: `p` (each one's price against the usual one; for a steady good what it would be if Forway didn't hold it, which is how empty the shelves are), `past` (its last 60 months), `hold` (what you have, and what it cost), `push`, `words`, `events`, `holders` and `made` (all are explained at the top of `market.gd`). A save without it gets a market the first time one is needed |
| `grants`, `grant_n` | Clients with the comparative advantage in a good (the fields are at the top of `grants.gd`), and how many there have been. Read with a default, like `market`, so neither needed a new version |
| `closed` | Towns Forway closed, and until which day |
| `mods`, `asked`, `yearly`, `council`, `notices` | Choices still at work, questions asked lately, the question of the year, the council that's on, and warnings waiting to be read (see "Words" below) |
| `ledger` | The house's books, for the graphs (see "The books" below) |
| `news`, `stats`, `steward` | The book, the counts achievements use, and the steward with its report |
| `rivals` | What the rival sharks and the factions remember, and what changed about them in this game: `past`, `drift`, `gone`, `truce`, `busy`, `trouble`, `jokes`, `sway`, `ties`, `moved`, `since`, `fate`, `stake`, `got`, and `debt` while the house owes one of them (each is explained at the top of `rivals.gd`). An older save has none of it, and starts with none |
| `stewards` | The stewards you hired: a city's id to `who`, `since`, `till`, `skill`, `share`, `trust`, this year's money and a `report` (all fields are at the top of `stewards.gd`) |
| `over`, `ending` | How the game was lost, or how it ended |
| `test` | Only in a house made by Dev Mode: true. It's never written to `now.json`, isn't saved at a council and earns no achievements. One the player saves by hand stays a test house |

Towns, regions and backers are saved by id. A town that is taken off the world map closes when the save is opened. Everything else about it (where it is, its people, its layout) is read fresh, so a changed map shows in old saves too.

**Borrowers are saved by number.** A shop has `who`, the person's number in the file of its town's region; `till`, the day they're gone; and `kin`, what their family remembers. Vraki Atlas never changes a number once a region is approved. Their name, trade and family are read fresh. A shop without `who` (from an older save, in Cruro, or while a browser fetches the file) gets somebody as soon as there is one, so this needed no new version.

**Stewards are saved by number too.** A save without `stewards` has none, so this needed no new version either. A steward whose city closes, or whose number isn't in the file, is left out when the save is opened.

## The books

`ledger` is what `scripts/sim/ledger.gd` wrote down. A save without it starts its books on the day it's opened, so this needed no new version.

| Key | What it is |
| --- | --- |
| `since` | The day the books began |
| `month`, `year`, `five` | The closed rows: the last 60 months, the last 90 years, and every five years. `day` is a list of the days they closed; every other key is a name with a list just as long, in whole Pearls. A name starting with `in:`, `out:`, `lost:`, `n:` or `r:` (a region), and `earned`, is what happened in that time. Any other name is how things stood on that day |
| `sum` | What happened since the last row, for each of the three |
| `heads` | A line for each head of the family who is gone: `n`, `backer`, `from`, `to`, `earned` |
| `money`, `lent`, `done`, `counted` | What the books last counted, to notice money that moved without a name |

A town has `year`, what it earned last year, and `then`, what it had earned by the start of this one. **A name in the books is in people's saves:** never rename one.

## Words

No sentence of the game is saved, only which one it is and what goes into it. So a house can be read in any language, also one picked later, and a reworded sentence is reworded in old saves too.

| Where | What it looks like |
| --- | --- |
| `news` | `d` the day, `k` the kind (its colour), and `id` and `v`: a text in `game/data/news.json` and its values. The world's history has its English in `t` instead, and is translated by it |
| `steward.report`, `stewards.<city>.report` | `id` and `v`, the same way |
| `notices` | `id` and `v`, one of the `warnings` in `news.json` |

A value is a number, an amount of money, or the id or name of a town, region, backer, rival or kind of trouble. `who`, `before` and `relative` are people's names as they were that day. An id in `news.json` is in people's saves: **never rename or remove one**, only change its words.

## Versions

| Version | What changed | How an older one is opened |
| --- | --- | --- |
| 1 | The first | |
| 2 (December 24, 2026) | The book, the steward's report and the warnings keep ids and values instead of finished English | As it is. The finished sentences it already had stay in English, and everything written from then on is in the player's language. `game/tests/save_v1.txt` is a real one, and `test_saves.gd` opens it |

## Changing it

Raise `SaveFile.VERSION` when an older save can't be read as it is, turn the old form into the new one in `SaveFile.checked()`, and add a line here. A new key that's read with a default (`g.get("key", …)`) needs no new version.
