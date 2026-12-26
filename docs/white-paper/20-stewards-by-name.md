# 20 — Stewards by name

Drafted December 26, 2026, from one of Deovandski's messages. It is word for word in the [research note](research/2026-12-26-stewards-by-name.md), with the sources and the measurements. It builds on "Handing over" and "A steward is somebody" in [chapter 16](16-depth-and-stewards.md). A first version is in the game: [what's playable](#whats-playable) says what it does today.

## What he asked for (decided)

- **A different steward for each city or kingdom,** in place of one for the whole house.
- **They behave differently,** by who they are and how much they trust you.
- **The game starts as micromanaging by hand.** As you hire people to help, you move on to macromanaging.
- **Different stewards have different prices,** and using one costs you.
- **Their children are next in line** and keep the business going.

- **They are real people, one per city.** He left this open in his message, and picked it the same day from three choices. The card said: "You hire somebody who lives there, with traits, trust and children, and they also run the villages nearby."

## What's playable

The first version, from December 26, 2026. All numbers and texts are proposed, and live in `game/data/stewards.json`.

- **Hiring.** A city or kingdom with an office has a "Hire a steward" button. It shows three people of the town: who they are, what they're like, what they keep, what they lose, the terms they lean to and the price. They stay the same until the year is over.
- **The work.** They collect, lend, deal with late loans and choose terms, in the city and in the villages of the region nearest to it. Terms you choose yourself stay until you let the steward choose again, and one press takes a town back. No clerk is needed.
- **The money.** They keep 8% to 30% of the profit, and lose 3% to 24% to mistakes. The price is one to six months of what the city brings in. What you collect by hand has no share in it.
- **Limits.** Before a town is too deep in debt or Forway too angry, they go back to fair terms. That differs from the first proposal below: your terms count when you set them, and their nature when you don't.
- **Trust,** 0 to 100, with the reasons beside it. A lot makes them cheaper and better. With little, money goes missing, and in the end they leave and the town hears why.
- **A raise.** At a council, one of them may ask for three points more.
- **Family.** At four fifths of their life a child takes over, or else a grandchild, brother, sister, niece or nephew. It happens by itself, with a line in the book, so the clock never stops for it. You can see who is next, and let anyone go.
- **What you tell them** is a strategy with its [gambits](25-gambits.md): when to change the terms, what to do with a late loan, and what to buy. Without one they go by their character, and buy nothing.
- **"Let a steward decide for you" stays,** for the whole house and its councils. Where you hired somebody, that person runs the town, and the house keeps no fifth there.

**Not yet:** a steward who opens a rival house, picking another child yourself, and stewards who tell you what they hear.

## Why real people, and how hard it is

**Hire real people from the [shared people of Vraki](17-people-of-vraki.md), and keep the job itself simple.** The rules of the job are the same work either way: who runs which town, what they cost, what they decide. An abstract steward needs all of that too. The names, the traits, the ages and the families already exist, so a real person adds little work, and gives a reason for everything a steward does.

| Piece | How hard | Why |
| --- | --- | --- |
| Reading a person: name, age, trade, traits, children | Done elsewhere | The borrowers' work in the same week brings this into the game |
| One steward per city, each with their own terms | Easy | Today's steward already goes town by town. It needs to ask the town's own steward |
| Hiring fee and share | Easy | The house steward's cut is one number today. It becomes a number per steward |
| The child who takes over | Easy | Mothers and fathers are in the people's files |
| Saving it | Easy | A person is a number, and about 60 letters of text per city |
| Trust | Medium | The rules are short. Finding numbers that feel fair takes playing |
| The screens: three people to choose from, a steward's page, the report | Medium | The biggest part of the work, on a phone above all |
| New texts, and their 14 translations | Medium | Every new line is translated again |
| Standing orders, and a steward who leaves to become a rival | Hard | They touch the most other parts, so they come last |

**It was tried.** Claude built a rough version in a throwaway copy of the game, without screens, and played all 690 years with it:

- **It holds together.** All four runs, three of them with named stewards, reached 1390 with money that stays readable.
- **It's light.** The stewards add about 1 KB to a save of 40 KB. Opening the people of all four regions took about a second, once.
- **There's always somebody to hire.** Every city and kingdom has at least four suitable people in every generation, except Cruro, whose people have no names. Somebody from another town can go there.
- **They cost about a quarter of the profit,** wages and mistakes together. Today's steward costs a fifth.

The rest of this chapter is the proposal as it was written before building.

## Who you can hire (proposed)

**Three people who live there,** with a trade that fits: accountants, moneylenders, merchants, teachers, innkeepers, clerks. In Sanbi in 721 A.G. they could be these three. The people are real ones from the files. Skill and prices are examples.

| | Nara Sanbi Salty-Knee | Manish Sanbi Small-Salt | Ibitunema Sanbi Clean-Stone |
| --- | --- | --- | --- |
| Is | 40, local merchant | 46, region merchant | 41, local merchant |
| Character | Forgiving, discreet | Ambitious, warm | Ambitious, vengeful |
| Leans | Fair | Neutral | Shark |
| Skill | Fair | Very good | Good |
| Price to hire | Low | High | Middle |
| Keeps of the profit | 15% | 25% | 20% |
| Next in line | Nobody | Five children, one an innkeeper later | Ubapua, who becomes a moneylender, and is greedy and fickle |

The player isn't told how the children turn out. That is what makes it a gamble.

## How they behave (proposed)

**Their traits decide what they do when you haven't said.** One line on their card says it in plain words.

| Trait | At work |
| --- | --- |
| Generous, forgiving, warm | Leans to fair terms and forgives late loans |
| Greedy, cold, vengeful | Leans to shark terms, sells every extension, takes shops |
| Clever, hardworking | Loses less money |
| Lazy, gullible | Loses more, and lets more loans run late |
| Careful | Stops well before a town is in trouble |
| Reckless | Goes on until Forway notices |
| Honest | The report is always true |
| Sly | The report is true while they trust you |
| Loyal, fickle | Trust falls slowly, or quickly |

A vice costs money now and then. A gambler's till comes up short.

**A steward left to their own nature can hurt you.** In two trial runs of 160 years, stewards who followed their own character lost one office each to Forway's battalion. Two runs in which they followed the player's terms lost none. That's a small sample, but it's why your terms are always a limit they keep to, until trust is low.

## Trust (proposed)

One number from 0 to 100, shown as a heart and a bar. The steward's own face is beside their name ([17](17-people-of-vraki.md#their-faces-decided)).

- **It rises** with every year together, when your name fits their nature, when you leave their decisions alone, and when you help their family.
- **It falls** when you undo what they did, make them work against their nature, refuse a fair raise, or ruin somebody in their family.

| Trust | What it means |
| --- | --- |
| High | Loses less money, keeps a smaller share, tells you what they hear, and their child takes over gladly |
| Middle | Does the job |
| Low | Keeps a little for themselves, and the report no longer adds up |
| Very low | Leaves, and may take borrowers along |

## What they cost (proposed)

- **A price to hire,** once. It grows with the town and with how good they are.
- **A share of what the town earns,** 10% to 30%. There's no fixed wage, so a poor month never ruins you. The Medici bank paid its branch managers this way.
- **A raise now and then.** Say no, and trust falls.
- **Cheap ones cost you in other ways.** They lose more money and make more mistakes.
- **Doing it yourself is free and still earns the most.**

## Their children (proposed)

- **At about four fifths of their life they want to stop,** and bring whoever should come next. You say yes, pick another child, or hire somebody new. Refusing the family costs you.
- **The child isn't the parent.** Other traits, other skill. They start with half of the trust their parent had earned.
- **Often there's no child.** Only 55 to 59 in 100 people with a fitting trade have a grown child alive when they die. A brother, a sister, a niece, a nephew or a grandchild can step in, and then nearly everyone has somebody.
- **A family lasts,** but not forever: about 85 years if only children count, about 215 if the wider family does. When a line ends, that's a page in the book of the house.
- **A steward can outlast you.** A human works about 45 years, and your own heirs change every 30. A Darfarie in Gandew works about 120, so one steward sees four or five heads of your house.

## One for each city, and the villages around it (decided)

He said city or kingdom, picked it with the villages nearby, and the numbers agree. There are 20 cities and kingdoms that borrow, and 49 villages.

| A steward for | Somebody new takes over |
| --- | --- |
| Every town and village | About every 12 minutes, late in the game |
| **Each city or kingdom, with the villages nearest to it** | **About every 40 minutes** |

Every 12 minutes would be the micromanaging you hired them to avoid. So a village without its own city follows the nearest one, and you can always run a single town yourself.

**From micro to macro:**

1. **You** do everything by hand in the first town.
2. **A clerk** collects in one town, as today.
3. **A steward** runs a city or kingdom and its villages.
4. **The house steward** holds the councils, as today. *Later,* this could be your most trusted steward.

What chapter 16 proposes still holds: what you set by hand stays set, and one press hands over or takes back.

## In what order (proposed)

1. **The borrowers' names and families.** *Playable.* Stewards use the same reader.
2. **One steward per city:** three to choose from, a price, a share, their own leaning, and a report. *Playable.*
3. **Trust and children.** *Playable.*
4. **Standing orders.** *Playable, as [gambits](25-gambits.md).*
5. **A steward who leaves** and opens a rival house.

Saves from before stay good: a house that has today's steward keeps it until you hire somebody.
