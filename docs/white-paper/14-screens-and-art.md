# 14 — Screens and art

Drafted December 24, 2026, with the first playable version. **All proposed,** except what says decided.

- **Upright (a phone):** the map, or one page over it: Town, House, Forway, Book. **Landscape (a computer, a Steam Deck):** the map on the left, the page on the right.
- **The line on top** always shows the money, what a month brings in, the date and the time until the next council, in real minutes.
- **The map** is Deovandski's own world map. Your offices are pins with a roof in the colour of their terms, how many loans are ready (gold) and how many are late (red). It can be coloured by ire or by who holds each zone that year.
- **A town** is its real layout turned to an isometric view, with your office in the middle and one shop per borrower. Shops grow taller where people trust you, get boarded up when they're seized or empty, and fly a purple flag when a rival has them. Tap one to lend, collect or deal with it.
- **A borrower** is a row on top of a tapped shop: a face-sized shape, their name, trade and age, and small chips for what they're like and what their family remembers. "Family" opens their tree, and "Who borrows here" lists the town ([17](17-people-of-vraki.md)).
- **Letters somebody wrote** (questions, warnings, endings) are ink on paper. Everything else is the lender's room at night.
- **Text size** has three steps in Settings.

## What stands in for real art

The buildings, trees, pins and the icon are simple shapes drawn in code ([shop_art.gd](../../game/scripts/town/shop_art.gd)), so there is something to look at until Deovandski decides what a town looks like.

## The website, and a picture for the main menu

- **The website looks like Sinoi the Fisherman's (decided),** in this game's own colours. "Can you get The Lenders of Vraki website in a similar look as the Sinoi?"
- **The game needs a picture of its own (decided).** "Sinoi has its thing, this needs one to."
- **It's a town at night, with a single bright office in the middle (decided).** "And yes for the night town pic." Left of the door, the borrowers got fair terms: their homes are lit, and people queue. Right of it they got the shark's: windows boarded up, trees bare. Balls roll to the same door from both sides, and more of them from the right. Forway's black tower watches from the hills, and the moon is a Pearl.
- **The same town is the main menu,** upright on a phone and wide on a computer, with the title in the sky (decided). The office moves to where the buttons leave room, and the town stands still for somebody who asked their device for less motion.
- It's pixel art drawn in code ([tools/hero_art.py](../../tools/hero_art.py)); the title is in the series' own type.

## Sound

- **The sound effects are made in code** ([tools/sounds.ts](../../tools/sounds.ts)), 34 of them. Money is glass balls, the book is paper and pen, Forway is stamps and bells, and trouble is somebody at a wooden door. *(proposed)*
- **What each one is for, how loud it is and how often it may play** is in [game/data/sounds.json](../../game/data/sounds.json). A loan that's ready or late makes a small sound at most every 12 and 20 seconds, and none while the steward is on. *(proposed)*
- **They're quiet on purpose,** to sit under the music. In Sinoi the Fisherman he asked for them to be turned down twice.
- **Settings has Off, Quiet, Normal and Loud.** Dev Mode lists every sound, to hear one at a time.
- **No sound is the only sign of anything.** What it says is also on the screen.
- **The music is Deovandski's (decided).** "I will generate music later." Nothing here writes music. A bus for it is ready, so it gets its own volume.
