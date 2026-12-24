# Save format

A saved game is one JSON object: the whole state the rules work on (`g` in `game/scripts/sim/`). Version **1** (`SaveFile.VERSION`).

## Where saves are

| File | What it is |
| --- | --- |
| `user://now.json` | The running game. Written every 30 seconds, two seconds after anything you do, at every council, and when the app closes or goes to the background. Removed when a game is over or has ended |
| `user://saves/<time>-<id>.json` | A save the player made. As many as they like |
| `user://saves/auto-<time>-<id>.json` | Made by the game at every council. The newest three are kept |
| `user://achievements.json` | What was earned on this device, across every game |
| `user://settings.json` | Text size, how loud the sounds are, and Dev Mode |

In a browser, `user://` is the browser's own storage (IndexedDB). Files are written to a `.tmp` first and then renamed, so a crash never leaves half a save.

**As text:** "Move a save" gives `VRAKI1:` and then the JSON, gzipped, in base64.

## What's in it

| Key | What it is |
| --- | --- |
| `version`, `id`, `name`, `saved_at`, `seconds` | The format, the game's own id, the house's name, when it was written, and how long it has been played |
| `day`, `next`, `rng` | Days since Asa 1st, 700 A.G.; the next day something is due; the dice |
| `money`, `lifetime`, `council_earned`, `year_earned`, `month_earned`, `last_year`, `months` | In Pearls |
| `generation`, `backer`, `backed_since`, `traditions`, `standing`, `renown`, `terms` | The family |
| `ire` | Region id to 0 to 100 |
| `forway` | The bill's base per region, what's put aside, arrears, signatures, bribes, the loan from Forway, and what Forway owes the house |
| `towns` | Town id to an office: `level`, `terms`, `clerk`, `strain`, `loyalty`, `since`, `next`, `earned` and `shops` (the fields of a shop are at the top of `lending.gd`) |
| `closed` | Towns Forway closed, and until which day |
| `mods`, `asked`, `yearly`, `council`, `notices` | Choices still at work, questions asked lately, the question of the year, the council that's on, and warnings waiting to be read |
| `news`, `stats`, `steward` | The book, the counts achievements use, and the steward with its report |
| `over`, `ending` | How the game was lost, or how it ended |

Towns, regions and backers are saved by id. A town that is taken off the world map closes when the save is opened. Everything else about it (where it is, its people, its layout) is read fresh, so a changed map shows in old saves too.

## Changing it

Raise `SaveFile.VERSION` when an older save can't be read as it is, turn the old form into the new one in `SaveFile.checked()`, and add a line here. A new key that's read with a default (`g.get("key", …)`) needs no new version.
