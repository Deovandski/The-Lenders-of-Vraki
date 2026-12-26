# 23 — Stats and graphs

Written December 26, 2026, with the screen it describes, from [Deovandski's message](research/2026-12-26-stats-and-graphs.md). It's playable.

## What he asked for (decided)

- **A whole stats panel that shows things over time,** "with tons of visualizations and graphs", as Civilization and Factorio have.
- **It leans into money.** "This game goes deeper into finance stuff, so we should take advantage of that."

Everything below is how Claude did it, so it's **proposed**.

![Four pages of the stats on a phone: what the house is worth, where its money goes, how its loans do, and its towns](img/stats.webp)

## Six pages

| Page | What it answers | Graphs |
| --- | --- | --- |
| **Worth** | Is the house growing? | What it's worth, where the money is (the chest, borrowers, Forway, rivals), what it earned, what it owes Forway |
| **Money** | Where does it come from, and who takes it? | Of every ball that came in, who got it; money in by terms; money out by who it went to; both as lists; what each region earned |
| **Loans** | Is the lending any good? | How every loan stands today, the return in a year, late money, paid on the day or not, what became of the late ones, money that never came back |
| **Towns** | Which town is worth it, and which is in danger? | Every town in order (by last year, ever, lent out, debt or trust), a map of trust and debt with a dot for each town, both over time |
| **Anger** | Who is coming for you? | Each region's ire in colours over time, who is biggest (you and the five biggest [rivals](19-rivals.md)), the name from shark to fair, what Forway got, raids and closed towns |
| **Family** | How did each heir do? | What was earned under every head of the family, offices, borrowers, what the name is worth |

- **Three spans:** the last 5 years by month, the last 60 by year, and all of it by five years. A young house sees only the ones it has.
- **A finger on a graph** shows that day's numbers above it. A gold line is the day a new head took the chair.
- **Pressing a graph's name** says in a sentence what it shows. The sentence isn't there before that: less text, as [chapter 14](14-screens-and-art.md) has it.
- **Pressing a town** in the list or on the dots goes to that town.
- **×10** on the Worth page makes each step up ten times as much. A house grows from one Sapphire to thousands, and without it the first centuries are a flat line.
- **A graph with nothing to show isn't there.** Nobody who never owed Forway sees a page about debt.
- **The clock goes on** while the page is open, and the graphs with it.
- **To open it:** press the money at the top, the sign with a graph over the map, or "Stats" on the House page. At an ending, "See how it went" shows the whole game.

## The books behind it

- **Every Pearl that moves has a name.** Interest from fair loans, a clerk's wage, a raid: about 50 names, in [game/data/ledger.json](../../game/data/ledger.json). A test plays the game and fails when money moves without one, so the graphs always add up to the money in the chest.
- **Kept small.** The last 60 months, the last 90 years, and every five years since 700. After 690 years that is at most about 0.2 MB in a save.
- **A save from before** starts its books on the day it's opened. What happened earlier was never written down, so it can't be shown.
- **What Worth is:** the chest, what borrowers still have of the house's own money, what Forway owes back, and its part of rivals it bought into, at what they're worth today; less the loan from Forway, unpaid bills and the bill that is building up. Interest that hasn't been paid isn't in it.

## Colours

- **Fair is green, neutral blue and shark red on every graph,** as everywhere in the game. A region, or a kind of spending, keeps its colour on every graph.
- They were measured for the common kinds of colour blindness, on the cards' own background. The dots have a shape for each kind of terms as well.
- **One scale to a graph.** Two different things are two graphs.

## Ready for what comes next

- **Money kept with Forway** and **influence at the courts** have their graphs, which show up once there is something in them.
- **Adventurers** have names in the books for what they borrow, bring back and lose.
- **Stewards:** what each one costs and brings in, once there are several.

## Only an idea

- **A yearly letter:** one graph and one sentence at each council, about what changed most.
- **Your best game beside this one,** as a thin line behind the first graph.
- **A picture to share** of the whole game's graph at an ending ([18](18-stories-vices-blackmail.md)).
