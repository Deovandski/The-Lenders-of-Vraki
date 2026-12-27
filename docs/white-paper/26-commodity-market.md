# 26 — A commodity market

**Asked for by Deovandski on December 26, 2026** ([his words](research/2026-12-26-commodity-market.md)): "make it a commodity-driven market based on the current game state. Plus or minus some random factors." These are **decided**:

- **Prices come from the state of the game, plus chance.** They never repeat from one game to the next.
- **Vraki Atlas holds the ground rules:** the goods, the regions, and who has the comparative advantage.
- **Influence can win a client the comparative advantage,** alongside a loan: "you're still a loan shark, but you also become more influential and help steer things towards your way."
- **All of it is optional.** Spreadsheet nerds can go crazy with it, and nobody else has to worry about it.
- **Stewards do it too, once you paid to train them.**

**Since the same day there are two kinds of prices.** Six everyday foods have a steady one, and this chapter is about the twelve goods whose price moves. What is different for the six is in [chapter 27](27-dual-economy.md).

**How each of these works is proposed,** and playable. The numbers are in [market.json](../../game/data/market.json).

## What comes from the Atlas

[Its Trade page](https://deovandski.github.io/vraki-atlas/trade/) lists 18 goods, such as iron, copper, black honey, beer and tastyleaf leaves: the price, the season, who makes them, and which regions have the advantage. It also says what the way between two regions costs, and what the law allows. The Prosperity Treaty (Lore, Section 6) gives a region the right to make a good for all of Vraki, for five years, with a ceiling price and a quota. The game copies none of it: change it there, and the next build has it.

## A price

It moves once a month, a part of the way to where the reasons push it, and chance adds its own step. Each reason is a chip on the good's page:

| Reason | What it does |
| --- | --- |
| **The season** | Cheap while it's brought in, a little dearer the rest of the year |
| **Those who make it** | Calm people without debt make more. Where you squeezed them, it gets dear |
| **The buyers** | Regions that do well buy more |
| **Robbers** | Where factions who rob people are strong, less arrives |
| **Towns closed** | Forway's battalion sits where it's made |
| **More who make it** | Another region got the advantage in your game |
| **A word at court** | You spent influence to make it dearer or cheaper for a year |
| **Something happened** | A bad harvest, a new vein, sick animals, a fashion. Half a year to a year |
| **Your own deals** | Buying a lot makes it dearer, selling a lot makes it cheaper, for some months |

It never goes over twice the usual price, the treaty's ceiling, or under two fifths of it.

**The weather has no say in prices.** At first there was to be none: "Lenders of Vraki would not use weather system as the game time moved too fast". Since December 27 there is, but only to look at ([08](08-world-map.md)). A bad harvest is an event, not a rainy month.

## Trading

- **It opens after two years,** with a button beside the map.
- **Buy what is made where you have an office.** The bigger your offices there, the more your barns hold. Every deal costs a little, and food loses some every month.
- **The page says where a price is heading.** The skill is in when to buy, how much, and what else you know: you see a bad harvest come, and you know which region you are about to squeeze.
- An heir gets the same share of the goods as of the money.

## Comparative advantage for a client

The client is one of the people behind your counters, who already lives from the good: a miner for iron, a farmer for greenbread.

| | Under the region's | An exception |
| --- | --- | --- |
| **The region** | Has the advantage already | Doesn't have it. Forway makes an exception |
| **Influence** | 12 in Forway, 8 in the region | 25 in Forway, 15 in the region |
| **Every month** | Two fifths of what the town's loans come to, and 5% of what the house earns | As much as the town's loans come to, and 12% of what the house earns |
| **The price** | | Goes down a little, with one more region making it |

- **The loan** is eight times what the town's loans come to. It comes back after the five years, and until then the client pays every month by the price of the good. Fair terms pay less, shark terms more, with more debt in the town.
- **The quota** is the risk. A client who misses it once gets a warning, and you can send help. After a second time Forway takes the grant back, and half the loan is gone.
- **In the last year you can renew it** for half the influence. An exception that was renewed three times isn't one anymore: the region keeps the advantage, in that game. The Atlas stays as it is.
- **When the client dies,** the family goes on with it.
- **How many:** one, and one more for every five offices, up to four.

## Stewards who trade

You pay for the lessons on a steward's own page. Three levels:

| | Costs, in months of what their towns earn | Takes | What they do |
| --- | --- | --- | --- |
| **1** | 3 | Half a year | Fill a third of the barns, and only buy what is very cheap |
| **2** | 6 | A year | Fill more than half, and wait for less |
| **3** | 12 | Two years | Fill nearly all, and renew your clients' grants |

- **One trades for each region,** the one who learned the most, and only what that region makes.
- **They never touch the money the shops need,** and use two fifths of what is left at most.
- They keep and lose their usual part of the profit ([20](20-stewards-by-name.md)). Their heir learned most of it at home, one level less.
- A switch on their page keeps them out of the market.

**They follow gambits too** ([25](25-gambits.md)). A trained steward reads two more kinds of decision from the same list:

| Decision | What they can do | What they can look at |
| --- | --- | --- |
| **A good on the market** | Buy it, sell it, or leave it alone | How much cheaper or dearer than usual it is, your profit or loss on it, and the house's money |
| **A client's grant in its last year** | Renew it, or let it run out | The same prices, the town's debt, ire, signatures and the house's money |

- **Before the lessons** these show in the list of actions, but can't be picked. Goods take one lesson, grants all three. In the house's list one trained steward is enough, and the others pass over it.
- **Where no gambit fits,** they judge by themselves, as before. "Always: Leave the good alone" at the end stops that.
- **A gambit never goes past their lessons,** and never touches the money the shops need.
- **The switch on their page wins** over every gambit.
- **None of the six strategies has one of these.** Whoever doesn't trade never has to read about it.

## Optional, and how that is kept

**The market reads the game, and the game never reads the market.** A house that doesn't open it earns what it earned before, hears nothing about it, and loses nothing. A test checks that. The clock never stops for it either.

## Does it hold?

Eight test houses of about sixty years (680 to 740) for each row, run by stewards, with `game/tests/trade_trials.gd`. It was measured again with the two kinds of prices. Luck moves a house's total far more than the market does, so the table says what the market itself moved.

| Who trades | Brought, on average | Cost | Of all the house earned |
|---|---|---|---|
| Nobody | nothing | nothing | 0% |
| Stewards with lessons | 260,000 Pearls | 100,000 for the lessons | about 1% |
| Somebody who trades by hand every month | 440,000 | nothing | about 2% |
| Clients with the advantage, no trading | 2,940,000 | 1,900,000 for the influence | about 13%, or 5% after paying for the influence |

So trading is a pastime, and steering who has the advantage is where the money is, once you can pay for the influence. The first version of a grant paid only by the client's own town, and a big house lost money on every one, because influence costs more the more a house earns. That's why a part of it goes by the whole house now.

## With the other new parts

- **The books** have names for goods, grants, help and lessons, and the stats have a graph of what trade brought ([23](23-stats-and-graphs.md)).
- **Rivals and factions** change the price of what is made on their ground. Rivals don't trade themselves yet.
- **An idea for later:** a rival who wants the same grant for a client of theirs.
