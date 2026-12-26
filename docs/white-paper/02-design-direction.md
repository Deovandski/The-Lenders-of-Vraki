# 02 — Design direction

Recorded December 24, 2026 from Deovandski. Items marked **decided** are settled; the rest are proposals to refine.

## Core pillar: you lend, and the world shows it (decided)

- **You are a lender,** not a bandit chief. Both were on the table. Loan sharks won because the idle loop is already in the lore: loans run for 30 days and grow by themselves.
- **Mostly idle, but visible.** "You are a mostly idle game, but you can see the effects in the world, and you are gathering money over time and expanding business across the world Of the story."
- **An isometric kind of view of building stuff,** on top of the series' own world map, with overlays.
- **Halfway between a grinder and Civilization 5.** "Because I do want to have some strategy taking place."
- **As hands-on as you want.** Like Capitalism 2: "You can get very micromanaging if you want, but you can automate yourself with stewardness." You can queue actions, or give a direction, "and walk away for a bit while 'it cooks'". How is in [chapter 16](16-depth-and-stewards.md).

## Fair or shark (decided), and how it works (proposed)

The player can "go neutral to good, but slow growth, or actually go into really cranking out the [debt] but at the cost of drawing ire."

The proposal: the loan terms set the lane, and the lane sets which backers will have you. Forway's own rate is the dividing line.

|  | Fair | Neutral | Shark |
| --- | --- | --- | --- |
| Daily interest | 1% (Game) | 3%, the same as Forway (Lore) | 4% to 5.5%, by region (Lore) |
| 100 Pearls after 30 days unpaid | 135 | 243 | 324 to 498 |
| Extensions (Game) | Free, once | One, at a flat fee | Unlimited |
| Best when (Game) | Left running | Mixed | You're clicking |
| Ire (Game) | Falls slowly | Holds steady | Climbs with every extension |

- **Fair must not be only the slow option.** It earns best when the game is left running, has the fewest surprises, and brings loyalty and steady repayments. Realm Grinder does the opposite: there, the good side rewards active play.
- **The snowball, in the lore's own numbers:** a borrower takes 100 Pearls at 4% and buys another month three times, for a fifth, two fifths and three fifths of the debt. After 90 days they have paid 1,384 Pearls and still owe 655.
- That matches Deovandski's ruling on loan sharks for the World Lore: some give the impression that the loan isn't bad, "but things snowball with extensions."

## The loop (proposed)

1. Open an office in a town and lend.
2. The loan comes due after 30 days, which is 30 seconds.
3. Collect, or sell an extension. An extension pays more and raises ire.
4. The money buys the next office.
5. Ire gets too high: pay Forway to calm it, or lose the head of the house and carry on with the next heir.

## Ire (proposed)

- **It belongs to each region,** never to the whole map at once. Civilization 5's lead designer says its global happiness "didn't quite work out", because it punished expanding.
- **It is a price, not a wall.** High ire brings raids, higher Forway bills and borrowers who flee.

## Paying off Forway (decided), and how (proposed)

Deovandski: "But also having to pay off [Forway] and deal with all the stuff and having some events like that."

- **The regular bill** follows the Prosperity Treaty's taxes (Lore): 20% in cities, 15% in villages, 10% in kingdoms. Ire adds to it.
- **A bribe on top** calms the ire at once, and costs more each time. A fair lender rarely needs it. A shark budgets for it.
- **Contract abuse:** a contract holds only if it has near equal value for both sides (Lore), so sharks can be taken to court.
- **The yearly gathering in Paulin** (Lore) is when Forway can change the rules, such as capping rates or banning extensions.
- **The player can borrow too.** Forway's personal loan costs 3% a day and takes 70% of what you sell (Lore). A short boost with a painful tail shows the player how their own borrowers feel.

## You play a guild, not a person (decided)

In the lore, a guild is a registered household, and an embassy recognizes one for a Sapphire. The guild outlives everyone in it, so one player can cross seven centuries. When a generation ends, the heir picks a new backer on the same map, with different factions on it.

## The world shows it (proposed)

- Shops grow, get boarded up or change owners, depending on how you treated the town. A shark's town is boarded up around one very nice office.
- Rumors in the markets do the job of Cookie Clicker's news ticker.
- **Every choice is explained in the game:** what a backer does, what it costs, and why a raid came.
- Managers take over old towns, so each century brings a new problem and not more clicking.

## How dark it gets (decided)

In the lore, loan sharks hold a late borrower's family. **The game leaves that to rival sharks.** The player's own house doesn't do it. Vices and blackmail, added on December 25, are in [chapter 18](18-stories-vices-blackmail.md).

## Where it's played, and how it's paid for (decided)

- **Browser and mobile first.** It works best left open beside you.
- **Steam is wanted too.** Deovandski: "mostly would be nice to push on steam as I want to play it there and get the achivements too." So achievements are part of the plan. Working well on a Steam Deck is nice to have.
- **No ads, no timers to pay past, no purchases,** the same rule as Sinoi the Fisherman.
- **Built in Godot, like Sinoi,** which already runs in browsers and on Android and is aiming for Steam. Deovandski, December 25, after a [comparison with other engines](research/2026-12-25-game-engines.md): "yes, we will keep with Godot."

*Proposed:*

- **On a phone, expect short visits.** Phones stop an app you've left, so the pause at the next council will come up all the time.
- **Saves can move between devices.** Sinoi's export and import of a save is the simplest way.
- **Plan early for a controller and a small screen,** which keeps the Steam Deck possible.

## Rivals

**Rival loan sharks with names and faces, who act by their character (decided, December 26).** Who they are and how it works is in [chapter 19](19-rivals.md).

*Proposed:* two of the new factions do the player's job worse: **Fine Print** in the early centuries, and **Thirty Days** after the novels ([chapter 07](07-faction-history.md)). Both are approved as factions. Biny, who funds adventurers for 30% of every quest, was also suggested as a rival for the years of the novels.
