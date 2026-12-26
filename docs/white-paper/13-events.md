# 13 — Events

Drafted December 24, 2026, with the first playable version. **All proposed**, and all Game: nobody and nothing named in these questions is canon. The words are in [game/data/](../../game/data/).

| When | What | File |
| --- | --- | --- |
| Every year, Paulin 14th | The gathering (Lore). Angry regions may sign for your exile. A small question lands in the book and waits there for a year; if nobody answers, the careful answer is taken | `gatherings.json` (16) |
| Every five years | The council. The clock stops: Forway's bill, an optional gift for the right desk, and one bigger question. The first, in 705, is about Forway taking over essential goods (Lore) | `councils.json` (12) |
| Every thirty years | The heir: a tradition out of three, and a new backer | `traditions.json` (12) |
| When a faction's history says so | News of what happened that year, from Vraki Atlas's approved events | gathered |
| Any month | A raid where ire is high, a loan bought by a rival, a backer's own surprise, or something a rival or a faction does for or against you ([19](19-rivals.md)) | `forway.json`, `backer_effects.json`, `rivals.json` |

## Losing

- **Exile to Hifuna:** four signatures. An angry region gives one at a gathering, and a calm year takes one back. A random event never brings the fourth.
- **Forway calls it in, the towns bled dry, nobody left to carry the name:** as in [chapter 06](06-clock-endings-game-over.md).
- **The game always warns first,** and stops the clock to do it: at three signatures, and when the debt is called in.

## The end

In 1390 the first ending that fits is the one you get (`endings.json`): One nation (only with the Black Sapphires behind you), Forway owes you, The last lender, A table for lenders, The trusted house, Never noticed. **Still here** is for when none of them fits, so the last council never ends on nothing.

## The steward

It works every ten days, and only while the game is open. It lends on the leaning you give it, goes back to fair terms where a town is in debt or a region is angry, buys what pays itself back first with half the money, and holds councils six seconds after they begin. If a choice could end the house, it leaves the council to you.
