# 12 — Economy

Drafted December 24, 2026, with the first playable version. **All proposed** unless a line says Lore. The numbers themselves are in [game/data/economy.json](../../game/data/economy.json) and [forway.json](../../game/data/forway.json), each explained at the top, so this chapter doesn't repeat them.

## A loan

- **30 days, growing every day** (Lore). Fair is 1% a day, neutral Forway's own 3% (Lore), shark 4% to 5.5% by region (Lore).
- **Fair** borrowers take bigger loans, nearly always pay, and bring the money themselves. The town comes to trust you, and trust makes loans bigger.
- **Neutral and shark** loans have to be collected: a tap, or a clerk who keeps a small wage.
- **A late loan** gives four choices. Sell another month for a fifth of the debt, then two, three and four fifths (Lore). Knock on the door. Take the shop, where belongings count at half their worth (Lore). Or forgive it.
- A rival shark buys loans left late too long, and that shop is theirs for a year. A friend pays the whole loan, an enemy a quarter of it ([19](19-rivals.md)).

- **The borrower is somebody** ([17](17-people-of-vraki.md)): a name, a trade and a family. A family you forgave misses the day less often (0.6 times as often), and one whose shop you took more often (1.5 times). The numbers are in [game/data/borrowers.json](../../game/data/borrowers.json).

## A town

- **Its population decides** how many people borrow and how much each can carry. A village has no population on the map, so one number stands in for all of them.
- **An office has levels.** Each brings a borrower until the town is full, and makes loans bigger. Every tenth level doubles them. A new office has four borrowers with small loans, so one that goes wrong is no disaster ([28](28-borrowing.md)).
- **Offices cost more** with each one you open and with distance from your nearest.
- **Debt:** profit past what a town can bear piles up as debt and drains away slowly. At half of what the town earns, Forway sends a battalion (Lore, the treaty's Section #5). The office is lost, and the town is closed to you for ten years.

## Forway

- **The bill** is the treaty's tax on what you earned: a tenth in kingdoms, a fifth in cities, 15% in villages (Lore). Ire adds to it. It's due at every council, and the game puts the money aside unless you turn that off.
- **Its loan to you** is 3% a day and takes 70% of what you earn until it's paid (Lore), and it never costs more than twice what you borrowed. Rivals lend too: [chapter 28](28-borrowing.md).
- **Unpaid,** the debt is called in and Forway takes nine tenths of everything (Lore). Still owing at the next council ends the house.
- **Money can be stored with Forway,** and influence bought there and in the kingdoms: [chapter 21](21-money-and-influence.md).

## The market

**Goods and grants** are money beside the loans, for whoever wants it: [chapter 26](26-commodity-market.md). Everyday food has a price that holds for a hundred years, and everything else has one that moves: [chapter 27](27-dual-economy.md).

## Seven centuries

- **Renown** is what the family name is worth. Each heir's loans are bigger, by the square root of everything ever earned.
- An heir pays a Sapphire to put the guild back in the book (Lore), gets half the money, and keeps the offices a little smaller.

## Does it hold?

`npm run game:test -- --full` plays all 690 years with a fair, a neutral and a shark steward, and once more with somebody hired in every city that can pay for one. All four reach 1390 and the money stays readable. That shows the numbers hold together. It doesn't show that they're fun: that takes a person playing.
