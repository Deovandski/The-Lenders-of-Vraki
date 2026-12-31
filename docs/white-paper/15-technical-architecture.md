# 15 — Technical architecture, and testing it on people

Drafted December 24, 2026, with the first playable version. **The engine is decided: Godot.** Deovandski said "yes, we will keep with Godot" on December 25, after a [comparison with other engines](research/2026-12-25-game-engines.md). The rest is proposed.

## How it's put together

| Folder in [game/](../../game/) | What's in it |
| --- | --- |
| `data/` | The game's own numbers and words, as JSON |
| `i18n/` | The translations, one file per language ([tools/game-i18n.ts](../../tools/game-i18n.ts) keeps them) |
| `assets/` | The letters, the sound effects ([tools/sounds.ts](../../tools/sounds.ts) makes them) and the main menu's picture ([tools/hero_art.py](../../tools/hero_art.py) draws it) |
| `world/` | Gathered by [tools/world.ts](../../tools/world.ts), never committed: the zones, towns, roads, the calendar and what each ball is worth from Vraki Atlas's `world/`; the map's picture, the towns' layouts and pictures from HusbandOutWorld; the faction history, the people of each region, the parts of their faces and what is true about adventurers from Vraki Atlas; the map's seasons from HusbandOutWorld and the weather from Vraki Atlas, with their steps for Godot; the backers from [data/backers.json](../../data/backers.json) |
| `scripts/sim/` | The rules: functions over one Dictionary, which is also the save. They need no screen, so a test can play 690 years in about three minutes |
| `scripts/autoload/` | The clock, saves, the screen's size, short messages, sound |
| `scripts/map/`, `scripts/ui/` | The screens. They read the state and ask the rules to change it |
| `tests/` | What's checked before a merge, and pictures of every screen |

## When the map or a layout changes

Nothing in the game's code knows where a town is or what it looks like. Deovandski moves a point, redraws a border or finishes a layout in Vraki Atlas, and the next build has it.

Points, borders, roads, the calendar and the balls are read straight from Vraki Atlas's `world/`, which became their one home on December 27, 2026. HusbandOutWorld keeps a copy, and this game doesn't wait for it. The build stops when a year isn't 365 days or a ball is missing, because every save counts in them.

The layouts take the same way to every game (December 24, 2026):

```
Vraki Atlas drafts/layouts/  ->  HusbandOutWorld content/city-views/  ->  The Lenders of Vraki, Sinoi the Fisherman
```

HusbandOutWorld looks at Vraki Atlas once a day and keeps one pull request open with what changed. Once Deovandski merges it, this game's next build reads it. Vraki Atlas also draws each named place as a finished picture (`pixel`, and other types later). Since December 26, 2026 this game lays those on its world map ([14](14-screens-and-art.md)), and no longer draws the towns itself.

- **Where a picture lies** and how big it is follow Vraki Atlas's Detailed View, from the layout's own frame. The picture fades at its border into the world map.
- **Where the office and the shops stand** is worked out by [tools/town-views.ts](../../tools/town-views.ts) from what the Atlas says about the picture. They are at the Atlas's own shops and loan sharks. Where a town has too few, the rest is picked near the houses, clear of water and of the places with a name.
- **A village inside a city's picture** has no picture of its own. Bahyum's is the one there is (Vraki Atlas, December 26, 2026). Its office and shops stand among its own houses in the city's picture, and zooming in goes to the village.
- **The seasons and the weather** ([skies.gd](../../game/scripts/map/skies.gd)) are the shared scripts of the series, gathered with the world and run as they are. Without them the map stays in summer and has no weather. The rules never read them, so a save knows nothing about them. The map's picture ([season_map.gd](../../game/scripts/map/season_map.gd)) keeps only the season it is and the one that comes, and the browser fetches each when its time comes.
- **In the browser** the pictures (about 70 of them, 3.4 MB) aren't in the first download. Each is a file next to the game, fetched when the player comes near its town. If one can't be fetched, the shops stand on the bare map and it's asked for again later.
- A **new town** can be lent in at once if it has people. A **removed** one closes in old saves.
- A town **without a picture** gets its office and shops on the bare map.
- The tests name anything that no longer fits, such as a backer who starts in a town that's gone, or a town with no room for its shops.

## The books add up

`scripts/sim/ledger.gd` writes down every Pearl that comes in, goes out or is lost, under a name, next to the line of the rules that moves it. At the end of a month, a year and a council it closes a row, with how things stood that day. The stats ([23](23-stats-and-graphs.md)) only read those rows. Money that moves without a name shows up as "other", and `tests/test_ledger.gd` fails on it. The graphs are drawn in code by one class, `scripts/ui/chart.gd`, with no library.

## Chips say what the rules do

`scripts/sim/effects.gd` turns a bonus, a tradition or an answer into a list of effects, from the same data the rules read. A deal with a late borrower is tried on a copy of the house with the real rules, so a button never promises anything else than what happens. The screens only draw that list as chips ([14](14-screens-and-art.md)). Each kind has one line in `data/chips.json`, and `tests/test_chips.gd` fails when an effect has none.

## The clock

One real second is one day. The time since the last frame is measured, so days that passed while the game was closed or in the background are played at once when it comes back, and never past the next council.

## The people

The borrowers are people from Vraki Atlas ([17](17-people-of-vraki.md)), about 409,000 of them over the centuries.
- **The files come along unchanged,** one per region, about 2 MB each. A region opens in about a tenth of a second.
- **In a browser they stay out of the game's own download.** They lie next to it, and a region's file is fetched when the first office opens there. Until it arrives its borrowers have no names, and the loans run the same.
- **A save keeps a person's number,** and everything about them is read fresh.
- **A version for Steam or phones** has to pack the files: add `world/people/*.vppl.gz` to its export.

## In other languages

The game is in the website's 14 languages, translated by the AI while its English was still a draft. A text that is reworded shows in English until it's translated again.
- **The English is the key,** so there is no second copy of it. A text that isn't translated shows in English.
- **Whole sentences,** with the number and the names filled in, because other languages put them in another order and have other plurals.
- **The book is saved as facts, not as sentences** ([SAVE_FORMAT.md](../SAVE_FORMAT.md)), so an old house reads in a language picked later.
- **Names** come spelled from [Vraki Atlas's glossaries](https://atlas.husbandoutworld.com/translations/), which every project of #HusbandOutWorld shares, and so do the rules for translating. A name they don't have yet is translated here until they do. A town's name is never translated, also where a bay or a landmark is called the same. **People's names** show in Latin letters everywhere for now: spelling about 4,000 first names and thousands of guild names by sound in six scripts is a job of its own, done once for every game *(proposed)*.
- **Letters:** [tools/game_fonts.py](../../tools/game_fonts.py) cuts each script's font to what the game needs. The browser downloads the letters of Chinese, Japanese, Korean, Arabic, Thai or Hindi only when somebody picks that language (up to 1.3 MB). In Arabic the screens are mirrored, and the map isn't.
- **Which languages show:** a language is in Settings once some of it is translated, and is picked by itself on a device in that language from 90%. Dev Mode lists them all.

## Where it runs

- **Browser:** the Website workflow exports it to `/play/`, at the address GitHub Pages has at that moment (`tools/address.ts`).
- **Without a connection:** once somebody has opened the game in a browser, it starts again with no signal. The website's worker ([public/sw.js](../../public/sw.js)) keeps the files the game asked for, about 48 MB, and one copy of each. With a signal the newest version always comes first, however slow it is, because its files are made together. Without one, a town, a season, a region's people or a script's letters that this browser never fetched stay away until the signal is back, and the loans run the same.
- **Steam and phones:** nothing yet. The achievements are in the game and still have to be tied to Steam.
- **What Google Play asks for:** a terms of service page and a privacy policy page, and the policy linked inside the game too. They are [TERMS.md](../../TERMS.md) and [PRIVACY.md](../../PRIVACY.md), shown at `/terms/` and `/privacy/`, and Settings opens both in the player's language. Their addresses must not change once a store links to them. An Android version has to check the policy again: what it asks the phone for, and whether Android backs up the saves. ([trader rules](https://support.google.com/googleplay/android-developer/answer/17594752), [privacy rules](https://support.google.com/googleplay/android-developer/answer/10144311))
- **Moving a save** works by copying it as text. Playing on across devices by itself would need a server or a store's cloud ([question 4](10-open-questions.md)).

## Testing it on people

1. **The first half hour,** up to the first council: does a new player understand lending, late loans and the bill without help?
2. **The first heir,** three hours in: does handing over feel like a gain?
3. **Fair against shark:** two players, one each. Is fair worth it when the game is left running, and shark when it's played?
4. **A week of short visits** on a phone: does coming back feel good?

## Dev Mode

Turn it on in Settings, then press "Open Dev Mode" there or "Dev Mode" in the game's menu. It's built after Sinoi the Fisherman's.

- **Days a second:** up to 365, to reach a later century without waiting.
- **Endings and game overs:** "See it" shows an ending's screen at once. "10 days before" opens a ready-made house that gets there by itself, so the last council and the way in can be tried too.
- **The house that's running, checked against every ending:** what each one asks for, what the house has today, and which one it would get. "Take a copy of this house to 1390" plays its last ten days.
- **Ready-made houses:** before a council, before an heir, one signature from exile, with Forway taking nine tenths, and rich in 1039.
- **Every question** the game can ask, to read or to answer.
- **Every sound.**
- **Every chip,** with its sign and what it says.

A house opened from Dev Mode is a **test house**: it never replaces the player's own, isn't saved by itself and earns no achievements. The ready-made ones are built in code from today's rules (`scripts/sim/test_houses.gd`), so they always fit the save format, and `tests/test_dev.gd` checks that each reaches the ending it's named after.
