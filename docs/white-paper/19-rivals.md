# 19 — Rival loan sharks

Drafted December 26, 2026, from [Deovandski's words that day](research/2026-12-26-constructor-and-rivals.md) and playable since. That there are rivals, that they and the factions react to the player, and that the player can bend the story are decided. Who they are and every number is **proposed**, and all of it is Game: no rival is anybody in the World Lore.

![The 34 rival loan sharks, each with a name](img/19-rivals.png)

*Everyone, as they look in their middle years. Drawn in code, not by an image generator.*

## Decided

- **There are rival loan sharks, as in Constructor.** "We should introduce rival loan sharks and have them show up throughout the map as well."
- **They have names and pictures, "throughout the ages".** They change as the centuries go by.
- **The game shows how they get on with each other.** "Have the ability to show amicability between loan sharks because factions are more than just loan sharks."
- **They rise and fall by themselves.** "Like factions, we should also have set ones go through a normal up and down behavior throughout the ages."
- **They and the factions act for or against the player, because of what the player did.** Their behavior is "based on their personality traits and the factions' moods and behavior profile or as one should call personality traits".
- **A game can drift from the story.** "It will drift from the story, so to speak, but because we can have multiple endings, the user has that impact on the story, which is an essential thing."
- **The facts still come from Vraki Atlas.** "The bases of the facts and the timelines, etc., that comes from vraki Atlas helps cement and make everything Vivid."

"AI mechanics" was read as rules inside the game. Nothing is sent to an AI model, and the game works without a connection.

## Who they are (proposed)

- **34 sharks over 690 years,** three to six at a time. Each has a home town, two of the Atlas's own personality traits, a few years of glory and a line of their own to say.
- **They age.** Everyone has a young, a grown and an old portrait, and each of those glad, as usual and cross. Darfaries stay for centuries, so some rivals outlive ten heads of your family.
- **Their strength follows a set course,** 0 to 3, written the way the Atlas writes a faction's. The stronger they are, the more towns they lend in.
- **29 friendships and feuds are written by hand,** with a reason ("He sent her flowers with an invoice"). The rest follow from their traits: opposites don't get on.

They are in [sharks.json](../../game/data/sharks.json), one to a line.

## What they think of you (proposed)

A mood runs from -100 to 100, and it is a sum of reasons. The game shows every one of them as a chip, with its points: what they're like by nature, what they like or can't stand about your house, how many towns you share, what you did, and what their friends say about you. **Nothing is hidden,** so a grudge is never a riddle.

| Stance | From | What it means |
| --- | --- | --- |
| Friend | 45 | They do things for you, and pay the full price for your late loans |
| Friendly | 15 | Now and then they help |
| Wary | -15 | They leave you alone |
| Unfriendly | -45 | Now and then they do something against you |
| Enemy | below | As often as they can |

- **Traits decide how.** A vengeful shark's grudge weighs nearly twice as much, a gossip finds out who sent the bard, a coward would rather tip off Forway than visit you.
- **Friends of friends count.** Be good to one, and their friends think better of you. Finish one, and their enemies do.
- **It fades.** A gift is remembered for six years, a broken truce for twenty. An heir inherits three fifths of it.
- **Factions have moods too,** with traits and tastes for all 27.

## What they do (proposed)

| Against you | For you |
| --- | --- |
| Take a borrower | Send borrowers your way |
| Talk about you, so ire rises | Speak up for you, so ire falls |
| Visit a shop, and it stays shut | Send a purse |
| Tip off Forway, so the bill grows | Lose a page of your file, so it shrinks |
| Send somebody to sit in your office | Guard your loans, or open doors (factions) |
| Ask for money (factions) | |

Two quiet years come first, and after that somebody does something two or three times a year at most. The late loans they used to buy anyway now go to a shark by name, and what they pay depends on what they think of you.

## What you can do (proposed)

| | |
| --- | --- |
| **Send a gift** | They think better of you for a while |
| **Shake hands** | Five years in which neither does anything to the other. Break it, and all of them hear of it |
| **Send trouble** | This world's answer to Constructor's undesirables: a bard who sings their rates, forty cousins with one question each, an honest accountant, three hundred wingas, a rumour of a curse, a painter who won't leave. Each works better on some people than on others, and the same joke twice in ten years works half as well |
| **Tell Forway** | It raids them. None of the others like a lender who talks |
| **Borrow from them** | A round of loans for thirty days, cheaper the better they like you ([28](28-borrowing.md)) |
| **Buy a quarter of them, or all** | See "Buying them up" below |
| **Pay for a faction's plans** | It stands a little stronger where it already is, for good |

When trouble sits in one of your own offices, you can pay it to go, or pay more and send it back. A clerk stops some of it at the door.

**Push a rival down to nothing and they are gone for good,** in that game.

## Buying them up

**Decided, December 26: the player can.** Deovandski: "we should allow the ability to buy up rivals". *How it works is proposed:*

- **Everybody has a price, a quarter at a time.** Before, only a weak rival sold. Now the strong do too, and it costs what a strong business costs. A friend asks less, an enemy more than twice as much, and everyone asks more for each rival you already own.
- **Each quarter pays its share of what they earn, every month.** At a fair price it takes about fifteen years to come back.
- **From two quarters on they do nothing against you.** With all four they work for you: they buy your late loans at the full price, and no longer count as a rival. Buy everybody, and "The last lender" is yours.
- **You can put money in.** A business that's partly yours grows a little stronger for it, for good.
- **You can close one that's all yours,** and take over its office in every town where you have none, for less than a new one costs.
- **It isn't safe.** If they're ruined, the quarters are worth nothing. When they stop by themselves, half the price comes back. A chip says when that's coming.
- **The others notice.** Their friends hold it against you, their enemies thank you, and everybody likes a lender who buys up lenders a little less.
- **A steward never buys a rival.** It's a big step, so it stays yours.

The numbers are under "shares" in [rivals.json](../../game/data/rivals.json).

## How far a game can drift

**Decided, December 26: as far as the player takes it.** Deovandski: "The idea of the atlas is that we're just putting checkpoints, so to speak, and having the game and the world play itself and just live it in and alive. But if the player is doing stuff and mucking with the [world], etc., then the [world] should alter and go alongside their save to whatever endpoint that goes."

So the Atlas's dates carry a world nobody touches, and what you change stays changed, in that save. The Atlas itself never changes because of a game. *Proposed,* how:

- **A push on a rival stays.** Trouble, a word to Forway and money put in move them for good. What rivals do to each other still fades, and so does what they lose to towns that trust you, once the trust is gone.
- **So does a push on a faction,** and there's no limit of one step any more. Tell Forway about one often enough and it's broken: it's gone from the map, it backs nobody, and its later history isn't told. That takes about 3 to 6 letters, three years apart.
- **Pay for a faction's plans twice, and it outlives its own history.** It keeps the ground it would have lost, and still backs a house.
- **Nobody turns up somewhere new.** You can break a faction, or keep it where it has been. You can't found one or move one.
- **The game shows what's different.** "What you changed in the world" on the Rivals page lists it, and so does the last page of the game.
- **Not covered yet:** the history the Atlas tells about somebody else can still name a faction you broke.

## Two endings (proposed)

| Ending | What you need in 1390 | What it says |
| --- | --- | --- |
| **The last lender** | No rival left who doesn't work for you, and 8 offices | The trade is yours for one winter. In spring a new sign goes up across the street |
| **A table for lenders** | Three rivals who are friends, and 8 offices | Once a year the lenders eat together, and argue about letting you pay |

## Where you see them

- **The Rivals page:** their portraits around your house, joined by a green line for a friendship and a broken red one for a feud. Press one for their reasons, and for what you can do.
- **The map:** their faces stand beside the towns they live in, framed by what they think of you. "Rivals" over the map shows every town they lend in, and the lines between them.
- **The graphs:** what your part of them brings in, and what it's worth ([23](23-stats-and-graphs.md)).
- **A town's page:** who else lends there, and who took which shop.

## What Constructor taught us

From [the research](research/2026-12-26-constructor-and-rivals.md):

| Constructor | Here |
| --- | --- |
| Rival teams had no name, face or character that we could find | Every rival has all three |
| Computer rivals left each other alone unless an option was on | They have friends and feuds from the start |
| Players said the computer cheats, and is only there to annoy | Rivals follow rules you can read, and some of them help |
| Both sides could send undesirables, and that is what people remember | Both sides can send trouble |
| The same jokes wore thin | A joke repeated too soon works half as well |

## Next, if he wants it

- **Rivals who act on a borrower's family,** as the lore says loan sharks do ([question 24](10-open-questions.md)).
- **Rivals who buy influence at Forway,** once that is in the game.
- **Rivals in the council's questions,** by name.
