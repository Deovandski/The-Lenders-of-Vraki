# 22 — Adventurers, and whoever disappears

Drafted December 26, 2026, from one of Deovandski's messages. Its words are in the [research note](research/2026-12-26-adventurers.md). A first version is in the game. Every number is a first guess.

## What he asked for (decided)

- **Lending money to adventurers** is a mechanic of its own.
- **You see them move through the world.**
- **They're set up with Vraki Atlas,** in a way that makes sense for every game.
- **Some disappear, and you can post quests for them.**
- **Some never pay and disappear with a nari gel,** and you can try to find them. So do ordinary people.

How all of it works is proposed.

## Who they are (decided)

**The adventurers are the ones already among the people, plus famous ones by hand.** He picked that on December 26, 2026. Among the [people of Vraki](17-people-of-vraki.md) about 1,600 have the trade in any year: Pearls, Amethysts, Aquamarines and a few Sapphires. They have a name, a home, a family, traits and vices. So nobody new is made, and nobody who was approved changes.

**What's true about them in every game is on Vraki Atlas,** in `people/adventurers.json` and on its Adventurers page: the ranks, the kinds of quests, what a notice costs, how somebody disappears and what gives them away. Each line says if the lore wrote it, if Deovandski ruled it, or if it waits for him. **The famous ones** are known to every game: eight from the lore, and 28 of the people of Vraki with something they are known for. He approved those 28 on December 26, 2026.

What a loan costs and how many disappear is this game's own.

## Their faces (decided)

**Every adventurer has a pixel art face.** He asked for it on December 26, 2026. It is worked out from who they are, by rules on Vraki Atlas (`people/faces.json`), so it's never saved and is the same in every game: children look like their parents, hair turns grey, and the armour goes with the rank. The style is the one of the [rivals' portraits](19-rivals.md).

You see them on the adventurers' page, on the map once you're close enough to read names, and on top of an adventurer's family. Somebody who ran away, borrower or adventurer, has their face on the page too. The rules give a face to anybody grown, so shopkeepers and stewards could have theirs as well. That's for him to say.

## The famous ones in this game (proposed)

- **They ask for loans like anybody else,** when they live where you have an office that is well known enough. In a month when somebody asks, it's one of them 3 times in 10.
- **A star says what they're known for,** from that year on.
- **Before that year the star says they have a name to make, and they always come back.** Vraki Atlas keeps to it that they're alive and free in that year. After it, they're a risk like everybody.
- **The eight from the lore never borrow here.** They only do what the lore says.

## A loan is a quest (proposed)

1. **Somebody walks into an office and asks.** Pearls come to any office. The higher ranks only come to a bigger one, and they borrow more.
2. **You pick the terms,** fair, neutral or shark. The button shows the rate, and how likely they are to run off with the money. Or you turn them away.
3. **They walk.** A circle of the road is a day (Lore), there and back, with some days of work in between. You see them on the world map in the colour of their rank.
4. **They come back and pay.** Sometimes the quest brought nothing. Then they pay a part, rest, and go again.
5. **Or they don't come back.** Then you only know that they're missing. If they died or ran off, you find out by looking.

| What makes them run off | What gets them killed |
| --- | --- |
| Harder terms, a quest that brought nothing, and who they are: greedy, sly, fickle, gambling, get-rich plans | How dangerous the road is (the map's own levels), and who they are: reckless, brave, duels, drink |
| Less: honest, loyal, or somebody who paid you before | Less: careful, patient, cowardly |

The page shows the traits that matter. A vice counts in the chance too, but isn't shown: that waits for [chapter 18](18-stories-vices-blackmail.md)'s questions.

## Somebody is missing (proposed)

You post a quest at the embassy. The notices and their prices are the lore's. The reward is a share of the debt, and is only paid when they're found.

| Notice | Costs now (Lore) | Found | Reward |
| --- | --- | --- | --- |
| Local Warning | 50 Pearls | 50 in 100 | 10% |
| Kingdom Alert | 500 Pearls | 75 in 100 | 20% |
| Emergency | 5,000 Pearls | 96 in 100 | 35% |

- **A real adventurer takes it** and walks off to look. You see them in gold.
- **Every month makes it harder,** by 3 in 100.
- **Forway looks too,** for the body, as the lore says. It finds about one in three. After 120 days they are Presumed Soul Dead.

| Found | You can |
| --- | --- |
| **Alive, under a Fake Skin** | Make them pay (most of it), forgive them (the family remembers it well), or hand them to Forway (little money, the family remembers it badly, and fewer run from you there for five years) |
| **Dead, in time for a revival** | Pay for the revival, which goes on top of the debt, or let Forway pay. Then Forway takes half of what they earn (Lore), and you only see half |

**Ordinary borrowers work the same way.** One who flees from a late loan stays on the list for a year. When they're found, less of the money is left.

**The steward** lends only to those who are likely to come back, and posts only the cheapest notice, and only when it's worth it.

## Where it is on the screen

The boot on the map opens the page: who asks, who is on the road, who disappeared. A number on it says how many wait for you. Pressing somebody on the map opens the same page.

## Does it hold?

Measured over 30 years with the steward deciding:

| | Neutral | Shark |
| --- | --- | --- |
| Loans to adventurers | 202 | 188 |
| Went missing | 18 | 9 |
| Share of what the house earned | 10% | 7% |

The shark's steward has fewer missing because it turns away more people who look likely to run. A player who lends to everybody loses more than that.

## Left for later

- **Family ties as a clue:** somebody hiding writes home, or comes back for a birth.
- **A guild that vouches for its adventurers,** and takes its cut.
- **What people hide** ([18](18-stories-vices-blackmail.md)) as a way to find them.

What waits for Deovandski is in [chapter 10](10-open-questions.md), questions 36 to 40.
