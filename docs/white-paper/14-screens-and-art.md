# 14 — Screens and art

Drafted December 24, 2026, with the first playable version. **All proposed,** except what says decided. Chips and panels were added on December 26, from [what Deovandski said after playing](research/2026-12-26-chips-and-panels.md).

- **Upright (a phone):** the map, or one page over it: House, Rivals, Forway, Book. The Town page lies under the map instead, so the town stays in sight. **Landscape (a computer, a Steam Deck):** the map on the left, the page on the right.
- **The line on top** always shows the money, what a month brings in, the date and the time until the next council, in real minutes.
- **The map** is Deovandski's own world map. Your offices are pins with a roof in the colour of their terms, how many loans are ready (gold) and how many are late (red). It can be coloured by ire, by who holds each zone that year, or by your influence ([21](21-money-and-influence.md)). Each of its colours is a button with only a sign, because the words no longer fit on a phone; pressing one says its name. The rival sharks' faces stand beside their home towns, and "Rivals" shows where each of them lends ([19](19-rivals.md)).
- **A shadow** over the map's pictures makes what the game puts on them stand out. Settings turns it off ([08](08-world-map.md)).
- **A town** lies on the map, and zooming in goes into it (below). Your office is in the middle, with one shop per borrower. Shops grow taller where people trust you, get boarded up when they're seized or empty, and fly the rival's flag when one has them. Tap one to lend, collect or deal with it.
- **The weather** is a round sign over each city and kingdom, and a chip with how warm it is on the Town page. It rains or snows, lightly, only over the town one is in ([08](08-world-map.md)).
- **A borrower** is a row on top of a tapped shop: their name, trade and age, and a chip when their family remembers you. "Family" opens their tree, with what they're like, and "Who borrows here" lists the town ([17](17-people-of-vraki.md)).
- **A steward** has a card on the page of every town they run, and a page of their own: trust and its reasons, last year's money, who is next in line, the towns they run, and what they wrote down. The house's page lists them all ([20](20-stewards-by-name.md)). The strategy they follow is a card on both pages, and its gambits open in a list to change ([25](25-gambits.md)).
- **The stats** are a screen of graphs over everything but the line on top ([23](23-stats-and-graphs.md)).
- **The guide for new players** is one quest at a time, under the line on top on a phone and over the map on a computer ([24](24-first-steps.md)).
- **Letters somebody wrote** (questions, warnings, endings) are ink on paper. Everything else is the lender's room at night.
- **Text size** has three steps in Settings.

## From the world map into a town

**One map, from the whole world down to a single shop (decided).** "When the player is more zoomed out, they see the symbolic point and basically the word map as is. However, when they start to zoom in, the detailed view comes into view so that we have even more levels of zoom." His words are in a [research note](research/2026-12-26-zoom-into-the-towns.md).

**What the player changes shows on that map (decided),** not in a small picture on the right: "it makes more integrated, so to speak."

**Zooming in and out to run every town by hand is meant to be work (decided).** It "nudges them towards stewards more" ([16](16-depth-and-stewards.md)).

How it's done is proposed:

| How close | What you see |
| --- | --- |
| Far out | The world map with its points and your offices' pins, as before |
| Closer | The cities as they really look, each lying in its place under its pin. A little closer, the villages too |
| In a town | The pin gives way to your office with the town's name. The borrowers' shops stand around it, each showing how its loan is doing |

- **The detailed view** is the picture Vraki Atlas draws of each town ([15](15-technical-architecture.md)).
- **Lending and collecting happen there:** press a shop to lend, and press it once it can pay to collect. A late one opens on the Town page, with what can be done about it.
- **Getting around:** pinch, the wheel, a double press, or the + and − buttons. The + goes into the town that's nearest. Picking a town in a list flies to it.
- **A new house starts inside its first town,** where the first loan is made.
- **Going into a town shows the office and the shops that are open,** also on a phone, where the town's page takes half of the map. The map goes a little further back for that when it has to. A few towns are too wide for it on a small phone, such as Cruro. By the side of the screen, a town's name moves over to stay whole.
- **Zoomed in with no town in sight,** the map drifts back out until it's sharp again. It's one painting, and a blur that close.
- **Somebody who asked their device for less motion** gets there at once, without the flight.
- **Sundeath** shows its walls from afar and its streets close up. Gandew shows its three terraces.

## Chips

**Less text, more chips and status effects (decided).** "I think we could do much better by reducing the amount of text and be more chip., Status effects. Driven..." And everything that can be done in a town stays in sight (decided): "I love the ability to see all the city options, etc." How it's done is proposed:

- **A chip is a sign, a word and a number:** "Late payers -25%". If it ends by itself, it counts down and then goes away.
- **Pressing it says what it means,** in a sentence or two. So nobody has to learn the signs first.
- **Green is good for the house, red is bad, gold needs a look.** Fair, neutral and shark terms, Forway and rivals have their own colors. The sign, or the plus or minus, says the same without the color.
- **Every button shows what it will do** before it's pressed: what a knock brings in, what it does to the debt, the trust and the ire. The answers to a council's question do too.
- **What is at work right now** (a bonus with an end, raids, a debt that Forway called in) sits over the map, at the top left.
- **The tabs have signs** over their names.
- The kinds of chips, with their words, are in [game/data/chips.json](../../game/data/chips.json). Dev Mode has a page with all of them.

## Panels that open

**The long texts are kept, in panels that are closed until somebody wants them (decided).** "We should have history panels that are like fast tab or things like that, where somebody that wants to read that stuff can go into it rather than showing that by default." The rest is proposed:

- **A closed panel shows its title** and, where it helps, a few chips with the short version, like FastTab on his websites.
- **In a panel:** a town's history and what people there say, what stands behind a backer's bonus and catch, how the bill, the ire and the signatures work, and the book's older years.
- **The book** is one panel for each council's five years, and chips at the top narrow it to one kind of news.
- **"How it works" starts open** for somebody who has never played.
- **Not in a panel:** letters somebody wrote (questions, warnings, endings). They are the story, and there is one at a time.
- A panel stays as it was left until the game is closed. That isn't saved.

## What stands in for real art

The towns' pictures are drawn by Vraki Atlas from the layouts, and a picture made by hand there takes a drawn one's place, here too. The player's office and the shops are pixel art drawn in code after the Atlas's own houses ([pixel_art.gd](../../game/scripts/map/pixel_art.gd)). So are the pins and the icon. All of it stands in until Deovandski decides what they look like.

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
