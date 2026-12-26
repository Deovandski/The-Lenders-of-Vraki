# 27 — Two kinds of prices

**Asked for by Deovandski on December 26, 2026** ([his words](research/2026-12-26-dual-economy.md)): "take that into the play itself so that the player can understand this dual economy and take advantage of it."

**Decided,** and lore for every game:

- **Basic goods barely change in price.** Forway controls inflation, "similar to the way Japanese companies set prices".
- **Other goods move freely,** "so that Forway is not seen as too oppressive". Comparative advantage keeps the whole thing stable.
- **Six goods are steady:** greenbread, purplebread, lonllow, tenderthrough, domar flour and domar beer. The other twelve move. No good is ever both.
- **A tenth more every hundred years,** in whole Pearls, all on the same day: the gathering in the first Paulin of a century.
- **In a bad year the price stays and there is less of it.** When a steady good costs more to make than it sells for, Forway pays the rest with tax money.

**How the player deals with it is proposed,** and playable. The numbers are in [market.json](../../game/data/market.json). Which good is which, and how the board changes, comes from [Vraki Atlas](https://github.com/Deovandski/vraki-atlas/tree/main/trade). Until the Atlas says so, every price in the game moves, as before.

## What the player sees

The market's page has two lists, each with one line under its name:

| | Steady prices | Moving prices |
| --- | --- | --- |
| **What it says** | "Forway holds the price. Sell when the shelves are empty." | "The price goes up and down. Sell when it's dear." |
| **What to watch** | The shelves | The price |
| **Beside the price** | "Steady", or what Forway adds today | How far it is from the usual one |

## Shelves

**A steady good has a price that stays and shelves that don't.** 100% is enough for everybody. The same reasons that move a price ([26](26-commodity-market.md)) fill and empty them: a bad harvest, robbers, towns in debt, a word at court, your own deals, and chance.

- **When there is too little,** under 95%, Forway pays whoever brings some a little on top of the price: as much as what is missing, up to 35%. That is the tax money.
- **While Forway pays extra, nobody may buy it for their barns.** So a player can't empty the shelves and be paid for filling them.
- **The price can't fall.** What a trader can lose is the fee, and what rots while they wait. Steady foods rot slowly, a half percent a month.

So the trade is the oldest one there is: fill your barns while there is plenty, and bring it back when it runs short. The skill is in seeing the shortage come.

## A new board

**In 800, 900 and so on up to 1300,** at the gathering in Paulin. A good's page counts down to it, and says how much this one changes.

| In Pearls | 700s | 800s | 900s | 1000s | 1100s | 1200s | 1300s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Greenbread, a kilo | 1 | 1 | 1 | **1** | 1 | 1 | 1 |
| Tenderthrough, a kilo | 3 | 3 | 4 | **4** | 4 | 5 | 5 |
| Domar flour, a kilo | 5 | 5 | 5 | **6** | 7 | 7 | 8 |
| Domar beer, a liter | 5 | 6 | 6 | **7** | 8 | 8 | 9 |
| Lonllow, a kilo | 8 | 8 | 9 | **10** | 11 | 12 | 13 |
| Purplebread, a kilo | 14 | 15 | 16 | **18** | 20 | 22 | 24 |

The 1000s are the World Lore's own prices, and the rest is worked out from them. Because a price is in whole Pearls, a cheap good stays the same for centuries and then jumps: beer goes up by a fifth in 800 and not at all in 900. Whoever reads the board knows.

- **What is in your barns that day is worth the new price,** and your clients pay by it.
- **In the year before, everybody stocks up,** so the shelves of what gets dearer run short.

## Clients, courts and stewards

- **A client with the comparative advantage in a steady good** pays 15% less than one with a moving good, but the same every month, and misses the quota less often. When it's short, they pay more too.
- **A word at court** sends a steady good elsewhere for a year, or more of it here. Sending it elsewhere costs ire: people know who emptied the shelves.
- **A trained steward** buys a steady good before it runs short, and brings it back once Forway pays for it.
- **Two more gambits** ([25](25-gambits.md)): "Shelves over" and "Shelves under". They never fit a moving price.

## Does it hold?

`game/tests/price_trials.gd` plays ten houses for eighty years each, with offices in twenty towns and more. A steward's rules decide every trade:

| | Steady prices | Moving prices |
| --- | --- | --- |
| **Trades** | One in 19 years for each good | One a year for each good |
| **The middle one made** | 17% to 18% | 14% to 15% |
| **One in ten made less than** | −4% | −1% |
| **The worst** | −7% | −47% |
| **The best** | +30% | +162% |

So steady goods are the patient trade: few chances, and never much to lose. Moving goods are the busy one, with far more to win and to lose. Buying steady goods blindly whenever the shelves are full doesn't work. A third of those trades lost money, because the food rotted before a shortage came.

**The market is still optional.** A house that never opens it plays as before.

## Not built

- **Fares.** The Shared Wagon and Shared Boat are steady too, and Vraki Atlas has the numbers. Nobody in this game pays a fare: borrowers stay in town, and adventurers walk.
- **Loans that follow the two kinds of prices.** A baker could be a safe borrower and a miner a bold one. It would tie the loans to the market, and [question 58](10-open-questions.md) is still open.
- **A say in the next board,** for a house with enough influence in Forway. An idea for later.
