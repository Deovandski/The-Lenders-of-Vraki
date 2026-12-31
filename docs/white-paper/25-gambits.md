# 25 — Gambits, or what you tell a steward to do

Written December 26, 2026, with the version it describes, from [Deovandski's answer](research/2026-12-26-gambits.md) about standing orders. It's playable.

## What he asked for (decided)

- **Stewards follow gambits, like in Final Fantasy XII:** a list of "if this, then that" that the player can change. Deovandski: "we can establish a gambit like system like Final Fantasy XII That allows the player to more customize the rules if they want."
- **Every overall strategy comes with a list of its own,** ready to use. "Which means we're going to build a gambit system by default for each overall strategy."
- **The player uses it as it is, or changes it.** "And then the user can just use that or customize to their liking."
- **It's how a player moves between micro and macro.** "Coming back to the allowing the player to switch between micro or macro."
- **Squeeze may bankrupt a house** (December 30, 2026). Asked whether it should sometimes do that, he said "Yes!" So it stays a gamble, and nobody makes it safe.
- **Players can export their gambits and import somebody else's** (December 31, 2026). "That way people can share whatever gambit system they created" ([his words](research/2026-12-31-sharing-gambits.md)).

Everything below is how Claude did it, so it's **proposed**. The strategies, the conditions, the numbers and the words are in `game/data/gambits.json`.

![Gambits on a phone: a strategy for the house, its list, one of them opened to change it, and what a steward can do](img/gambits.webp)

## The strategies

One press for the whole house, and one more to give a city a strategy of its own.

| Strategy | What the stewards do |
| --- | --- |
| **Their nature** | No gambits. They decide by character, as before. A new house starts with this |
| **Grow** | Buy whatever pays back first, with up to three quarters of the money |
| **Save** | Buy nothing until a year's earnings are in the chest, and then only what's cheap |
| **Calm down** | Fair terms everywhere, one more month and then forgive, and a gift to Forway when a region gets angry |
| **Squeeze** | Shark terms, every extension, and the shop when nobody pays. It lets go before Forway comes |
| **Hold** | Buy nothing, and keep the terms as they are |

Grow, Save, Squeeze and Hold all have the same safety at the top: back to fair terms, and forgiving late loans, when a town is deep in debt or its region is angry. A player can take it out.

**Squeeze can still go wrong, on purpose.** On December 27, a test played the same start 24 times, with hired stewards on Squeeze until 760, and one house went bankrupt, in 755. The other 23 reached 760. So its safety makes that rare, not impossible.

## A gambit

**A condition and an action,** such as "Ire over **40**: Fair terms". There are 14 conditions and 13 actions, for three kinds of decision (and more for a steward who learned to trade: [26](26-commodity-market.md), [27](27-dual-economy.md)):

| Decision | What a steward can do | What they can look at |
| --- | --- | --- |
| **The terms of a town** | Fair, neutral or shark terms, or keep what's there | Debt, trust, ire, signatures for your exile, the house's money |
| **A late loan** | Another month, forgive it, take the shop, or leave it to you | The same, how many extensions there were, and what the family remembers |
| **Money to spend** | Buy what pays back first, a bigger office, a new office, a gift to Forway, or nothing | Ire, signatures, the house's money, and the price |

- **The list is read from the top.** For each kind of decision, the first gambit that fits and can be done wins.
- **When none fits, the steward's own character decides** ([20](20-stewards-by-name.md)). So a list with a single line in it is fine.
- **Twelve gambits at most,** as in Final Fantasy XII. Each one can be moved, changed, switched off or taken out, and one press brings the strategy's own list back.
- **One that never gets a turn says so,** because an "Always" stands above it.
- **The page shows them working:** how many towns each one decides right now, and on a town's page which gambit chose its terms.

## From macro to micro

| How close | What you do |
| --- | --- |
| The whole house | Pick a strategy |
| The house's list | Change a number, or add a gambit |
| One city | Give it another strategy, or a list of its own |
| One town | Choose the terms by hand, or run it yourself |

**The closest one wins.** A city without a strategy follows the house's. Terms you set by hand win over every gambit until you let the steward choose again, and in a town you run yourself nobody reads them.

- **The gambits belong to the city,** not to the steward. Whoever takes over goes on with them.
- **The house's steward follows the house's list too.** What they do at the council stays as it was.
- **Trust notices.** A steward told to use terms against their nature trusts you less, as when you set them by hand. Going back to fair terms because of debt, ire or signatures costs nothing.
- **Stewards buy only when a gambit says so.** This replaces the button that let them make offices bigger. In a save where it was on, they get a gambit that does the same.
- **Only with the game open.** While you're away nobody takes a shop, spends money or changes terms, as before ([06](06-clock-endings-game-over.md)).

## Sharing them

![Sharing gambits on a phone: Export and Import under a list, the text to send, and what's in somebody else's text before it's used](img/gambits-share.webp)

**Export** and **Import** are under every list, the house's and each city's. Export gives a text to copy, and Import takes one. The game sends nothing by itself: people pass the text on however they like.

> VRAKI-GAMBITS-1 squeeze / debt-over 16 fair / always shark / extended 3 forgive / always extend / end

- **It holds one list,** and the strategy it was made from. Nothing about the house, its money or its cities goes with it.
- **A person can read it too,** and it's the same in every language. Words around it, line breaks and capitals do no harm, so a whole message can be pasted.
- **You see what's in it first,** as the same chips as in the list. Nothing changes until you press "Use these gambits".
- **It goes where you opened it.** On the house's page it becomes the house's list for that strategy, and on a city's page that city's. The strategy is picked along with it. If it takes the place of a list of your own, a chip says so before you use it.
- **"Undo my changes" works on it,** and gives back the strategy's own list.
- **Nothing in it is trusted.** What this version doesn't know is left out and counted, numbers stay inside their limits, and a text without its end is refused.

## What isn't there

- **Sharing a whole house at once,** with the lists of all its cities. Every game has other cities.
- **A name or a maker's name on a shared list,** and a place in the game to look for lists. Both would need somebody to watch over what people write.

- **A strategy for a region, or for one borrower.** [Chapter 16](16-depth-and-stewards.md) proposed both. Conditions about the family cover a part of the second.
- **Gambits you find or pay for.** In Final Fantasy XII they come one by one. Here all of them are there from the start.
- **Gambits for the council, for rivals and for adventurers.**
- **The queue** of [chapter 16](16-depth-and-stewards.md): "do this, then that" is a plan, and a gambit is a rule.
