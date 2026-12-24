# 15 — Technical architecture, and testing it on people

Drafted December 24, 2026, with the first playable version. **All proposed,** the engine included: Deovandski said "See Sinoi for structure", and Claude read that as Godot.

## How it's put together

| Folder in [game/](../../game/) | What's in it |
| --- | --- |
| `data/` | The game's own numbers and words, as JSON |
| `assets/` | The letters, and the sound effects ([tools/sounds.ts](../../tools/sounds.ts) makes them) |
| `world/` | Gathered by [tools/world.ts](../../tools/world.ts), never committed: the map, zones, towns, roads and city layouts from HusbandOutWorld; the faction history from Vraki Atlas; the backers from [data/backers.json](../../data/backers.json) |
| `scripts/sim/` | The rules: functions over one Dictionary, which is also the save. They need no screen, so a test can play 690 years in about three minutes |
| `scripts/autoload/` | The clock, saves, the screen's size, short messages, sound |
| `scripts/map/`, `scripts/town/`, `scripts/ui/` | The screens. They read the state and ask the rules to change it |
| `tests/` | What's checked before a merge, and pictures of every screen |

## When the map or a layout changes

Nothing in the game's code knows where a town is or what it looks like. Deovandski moves a point, redraws a border or finishes a layout in Vraki Atlas, and the next build has it.

The layouts take the same way to every game (December 24, 2026):

```
Vraki Atlas drafts/layouts/  ->  HusbandOutWorld content/city-views/  ->  The Lenders of Vraki, Sinoi the Fisherman
```

HusbandOutWorld looks at Vraki Atlas several times a day and keeps one pull request open with what changed. Once Deovandski merges it, this game's next build reads it. Vraki Atlas also draws each named place as a finished picture (`pixel`, and other types later) for games that show one. This game doesn't use those: it draws its towns itself, isometric, from the layouts.
- A **new town** can be lent in at once if it has people. A **removed** one closes in old saves.
- A town **without a layout** gets a plain square, one with only streets gets its shops along them.
- The tests name anything that no longer fits, such as a backer who starts in a town that's gone.

## The clock

One real second is one day. The time since the last frame is measured, so days that passed while the game was closed or in the background are played at once when it comes back, and never past the next council.

## Where it runs

- **Browser:** the Website workflow exports it to `/play/`.
- **Steam and phones:** nothing yet. The achievements are in the game and still have to be tied to Steam.
- **Moving a save** works by copying it as text. Playing on across devices by itself would need a server or a store's cloud ([question 4](10-open-questions.md)).

## Testing it on people

1. **The first half hour,** up to the first council: does a new player understand lending, late loans and the bill without help?
2. **The first heir,** three hours in: does handing over feel like a gain?
3. **Fair against shark:** two players, one each. Is fair worth it when the game is left running, and shark when it's played?
4. **A week of short visits** on a phone: does coming back feel good?

Dev Mode (in Settings) makes days pass faster, to reach a later century without waiting.
