# 21 — Money with Forway, and influence

**Asked for by Deovandski on December 26, 2026:** "you need to allow the player to stash money away with Forway and to also be able to buy political influence on Forway Or other kingdoms as well" ([his words](research/2026-12-26-stash-and-influence.md)). That both are in the game is decided. **How they work is proposed,** and playable. The numbers are in [forway.json](../../game/data/forway.json) ("vault" and "thieves") and [influence.json](../../game/data/influence.json).

## Money stored with Forway

| | Lore | Game |
| --- | --- | --- |
| **What it pays** | Half a percent a month | Only on as much as two years of your earnings. Without that, a chest left alone for six centuries would own the world |
| **What it costs** | No fee, no limit | |
| **Taking it out** | Ready about two days later | |
| **Why** | Fewer balls for bandits to steal | Thieves find a big pile in the house: 1.5% a month, 15% of what is over half a year of earnings. Never in the first year |
| **The risk** | When a loan is called in, Forway takes the balls stored with it, and the embassies close to you | It takes them for an unpaid bill too |
| **The heir** | | What was stored through the whole last five years goes to the heir whole. The rest is shared like the money in the house |

- **The bill can lie there too.** What's stored counts as put aside for Forway's bill, and a council is paid out of the house first, then out of what's stored.
- **By itself:** keep 6 or 12 months of earnings in the house, and store the rest every month. The steward does the same. A loan for every shop always stays in the house, and comes back when it's missing.

The lore is in *Embassies & Guilds › Banking Services*.

## Influence

From 0 to 100 in five courts: Forway and the four kingdoms. A kingdom's court counts in its whole region, for the independent towns too.

**A gift** brings 10, and each court takes one a month. It costs a share of what you earn and of all you own, so it never becomes small change. No two courts are alike:

| Court | Lore | Game |
| --- | --- | --- |
| **Forway** | The palace behind the treaty | Works on the bill, the bribes and the raids everywhere |
| **Sanbi** | Four people share the power, and the King-Maid is frugal | Dear, but it fades slowest |
| **Tolerideme** | A Farm King and a Booze King. The price stated is the price | The price is the same for the first gift and the tenth |
| **Freeish** | Village leaders and a governor, voted in, with votes through the back door | Every office you have there makes it cheaper. It fades fastest |
| **Gandew** | The king is whoever won the duel at the King Fest | The cheapest, but a new king keeps a fifth of what you had |

**What it does,** from that much influence on:

| | In a kingdom | In Forway |
| --- | --- | --- |
| **25** | New offices cost less | A gift for the right desk costs less |
| **50** | Bigger loans, a smaller bill, ire grows slower | A smaller bill everywhere |
| **75** | No raids, and it never signs for your exile | Half the raids everywhere |

**Favours** are paid with influence. In a kingdom: calm the ire, keep rival lenders out for five years, or reopen towns Forway closed. In Forway: a smaller next bill, or a signature for your exile that gets lost.

**How it's lost:** it fades a little every year. From 25 on it can come out, and more easily where people are angry: a scandal takes most of it and brings ire. An heir keeps 60%.

## On the screen

Both are on Forway's page, in chips and bars ([14](14-screens-and-art.md)), with the explanations in panels that open. The map can be coloured by influence, next to ire and factions.

## Does it hold?

96 trial houses, each played by a steward for 60 years, on 24 starts (before the hired stewards and the rival sharks were in the game):

| Compared with | It earned |
| --- | --- |
| **The bank,** against the game before it | About a third more, and more in 18 of 24 |
| **Influence at 60 in one court,** against none | About the same: more in 9 of 24 |
| **Influence at 60 in all five,** against none | Roughly a fifth less, but too close to luck to be sure: more in 10 of 24 |

So influence buys calm and safety, not money, unless somebody uses it better than the trial did: it bought in every court, also where the house had no office. Whether that's fun takes a person playing.

**What the trials found:** a steward could store the last Pearl in a bad month and have nothing left to lend, for 30 years, until the house was lost. Now a loan for every shop always stays in the house. The test for it plays 24 houses.


## With the other new parts

- **Rival loan sharks** ask `Influence.keeps_rivals_out()` before they do anything in one of your towns.
- **The books** ([ledger](../../game/scripts/sim/ledger.gd)) keep what was stored, its interest, thefts, gifts and the influence in each court, for the graphs.
- **The stewards you hire** don't buy influence or store money; the one who decides for you stores it. That could be something to tell them later.
- **An idea for later:** a court could ask *you* for something, such as a loan to its king.
