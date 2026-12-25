# 17 — The people of Vraki

Drafted December 25, 2026, from two of Deovandski's messages, which are in the [research note](research/2026-12-25-people-of-vraki.md) with the measurements. **He asked for research, so no population has been made.** What he decided is marked. The rest is proposed.

## What he asked for (decided)

- **People with a name, an age, a profession, a gender and a family tree,** about 5,000 for each city or kingdom, by each kingdom's own rules, with people from other places mixed in.
- **Four generations,** so a debt can be followed through a family, and a loan shark can act against the family, like what happens to Itanema in Sinoi the Fisherman. In this game that has been left to rival sharks since December 24 ([02](02-design-direction.md)). Whether the player's house may do it too is a question of its own, asked with the stories and blackmail.
- **They live in Vraki Atlas,** every game reads the same people, and the Atlas website shows them.
- **Personality traits and vices** in lists beside the professions. "It produces stories", and lenders can use a vice, or blackmail. How this game uses them is researched separately.

His first thought for storing them was a snapshot every five years, like the factions.

## The short answer

**Store each person once, and work out the snapshot.** The factions already work this way: the file holds the steps, and the slider shows any fifth year. A person has a birth, a death, the years they changed trade and the year they moved. From that, any year's list takes a few thousandths of a second.

| How it's stored, for one town of 5,000 over 710 years | Size | Compressed |
| --- | --- | --- |
| A full list every five years (143 lists) | 122 MB | 17 MB |
| Each person once, one line of text each | 10 MB | 1.5 MB |
| **Each person once, as columns of numbers** | **2 MB** | **0.75 MB** |

Measured on a sample made for Sanbi. For every place on the map, that comes to about a million people over the centuries and **about 14 MB**, against more than 2 GB for the full lists (worked out from the samples, not measured).

- **A game loads one town at a time,** when it needs it: about 0.75 MB. All of them at once would double this game's first download.
- **It opens in Godot in 12 thousandths of a second,** and the list for one year takes 4 to 9 more.
- **Exact years cost almost nothing.** Rounding everything to five years saves 5%, so people keep their real age between two snapshots.

## How many people

- **5,000 alive at any time** in each city and kingdom. The map gives Tastyleaf 3,000, Wingarest 4,400 and Fuhrair 2,500, so there it's everybody.
- **In the big ones they're the people you can meet,** not the whole town. Forway has 100,000.
- **200 in each village.** The map gives villages no population.
- **None in Hifuna, Bahyum and Endlessboil,** which have no population on the map.
- **About one in ten moves** to another town, or came from one. In the full version a mover is one person known in both towns, so a debt can follow them.

## Each place's rules (Lore)

People have no last names. A badge says NAME PLACE GUILD, and a family shares a guild instead of a surname. A guild costs a Sapphire, so not everybody has one.

| Place | Names sound | What else changes |
| --- | --- | --- |
| Sanbi | Brazilian Indigenous or Indian, the most unique of all | People change their name as often as they like |
| Tolerideme | English, always an even number of letters, often 4 or 6 | No marriage. Both parents raise the child, by law |
| Gandew | Chinese and Japanese | Only Darfaries live there. The place is High-, Medium- (or Mid-) or Low-Gandew |
| Freeish | Brazilian | The place is their village, rarely Freeish |
| Blood, Deltacross, Sweetlake | Like Freeish | Blood has many Sorefaries |
| Tastyleaf, Triangle, Endlessfog | Like Sanbi | Only humans may live in Triangle. Endlessfog is mostly Bruntos |
| Flatland | Like Gandew and Forway | Mostly Wozefaries |
| Waterfall | Like Tolerideme and Sanbi | |
| Wingarest | Like Tolerideme | |
| Sundeath | Egyptian | Marriage needs the pharaoh's approval |
| Ganyrami | Anything | People name themselves, rarely use badges and don't talk about their past |
| Old Fuhrair | Mixed, leaning toward Gandew | More Darfaries than humans |
| Forway | Mixed | |
| Cruro | No names, except through the Half-Cruro guild | |

**How long people live** comes from Deovandski's Soul Energy spreadsheet, and it changes the game: humans 70 to 140 years, Wozefaries 50 to 150, Sorefaries 30 to 60, Darfaries **200 to 350**. Four generations span about a century in Sanbi and nearly four in Gandew, where one borrower can see up to nine heads of your house come and go.

**Professions** are the 58 the lore already has, in its six tiers. A child often takes a parent's trade, and children of the two lowest tiers start as apprentices instead of going to school.

## Character

### Traits (proposed)

Everyone has two, from sixteen pairs of opposites. Two thirds of the words describe characters in the lore already. A trait comes from a parent, from the trade, or by chance, about a third each.

| Trait | Opposite | What it means | Trades that draw the first | Trades that draw the opposite |
| --- | --- | --- | --- | --- |
| generous | greedy | Gives, or counts every pearl | innkeeper, teacher | local merchant, region merchant |
| honest | sly | Says how it is, or leaves things out | teacher, farmer | travelling merchant, local merchant |
| hardworking | lazy | Up before the sun, or not | farmer, ore miner, blacksmith | bard, lighthouse keeper |
| brave | cowardly | Steps forward, or finds a back door | city guard, hunter, pearl adventurer | street cleaner, tailor |
| patient | quick-tempered | Waits it out, or snaps | fisherman, lighthouse keeper, winga tamer | city guard, butcher |
| careful | reckless | Reads the whole contract, or signs it | ink crafter, teacher, artisan tailor | pearl adventurer, Egua rider |
| loyal | fickle | Stays, or goes where it's better | city guard, maid | travelling merchant, bard |
| proud | humble | Would rather starve than ask, or asks | artisan blacksmith, city guard captain | waste manager, stable hand |
| warm | cold | Knows the whole street, or nobody | innkeeper, maid, bard | butcher, quarryman |
| discreet | gossip | Keeps it, or tells the tavern | maid, courtroom scientist | innkeeper, street cleaner |
| forgiving | vengeful | Lets go, or never does | teacher, wooly herder | hunter, city guard captain |
| ambitious | content | Wants the bigger shop, or has enough | region merchant, construction manager | fisherman, wooly herder |
| clever | gullible | Sees the catch, or walks into it | courtroom scientist, teacher | stable hand, lumberjack |
| cheerful | gloomy | Sings at work, or sighs | bard, cheesemaker | ore miner, tanner |
| stubborn | easily led | Never moves, or always does | quarryman, blacksmith | stable hand, fruit dryer |
| superstitious | down-to-earth | Touches the triangle first, or doesn't | fisherman, pearl adventurer | construction manager, butcher |

### Vices (proposed)

About three in ten grown people have one.

| Vice | Where it's at home |
| --- | --- |
| gambling | Old Fuhrair above all |
| drink | Everywhere: Bread beer, Black Mead, Lambic |
| Steen | Chewed all day, Sanbi and Freeish most |
| Magina | Smoked, sold by Black Magina |
| the courtesans' houses | Flatland and Forway |
| nari gels | A new look every month, Forway |
| fine food | Tolerideme, where nobody calls it a vice |
| showing off | Clothes and houses they can't pay for |
| duels | Gandew's pits, over anything |
| get-rich plans | Each one is the last one |
| stealing | Small things, and not from need |
| borrowing | From one lender to pay another |

### Secrets (proposed)

Blackmail needs something to know. About one in ten grown people have one secret:

- A child nobody knows about (names the other person)
- A lover (names the other person)
- A second family in another town
- A badge that isn't theirs
- Works for a faction
- A debt their family doesn't know of
- Signed away their freedom
- Cheated their guild
- Ran from another town's law
- Sells banned gels

### Two limits for every game (proposed)

- **Children have no vice, no secret and no courtesan's trade.** They get those at the age their race is grown.
- **A child can be taken to make a family pay,** as Sinoi's story already has it, and nothing more happens to them. No game puts a child to work in a courtesans' house.

## The family

- **Each person knows their mother, father and partner.** That is enough for the whole tree, and it costs almost nothing. The games and the website stop at four generations.
- **Nobody marries a first cousin or anyone closer.** In the samples, about 95 people in 100 can follow at least one side of the family back to a great-grandparent. The rest have family in another town.
- **What a player does stays in their own save.** It keeps only the difference: this person was taken, that one was forgiven. Children they would have had later are then never born in that game.

## Where it lives

```
Vraki Atlas: the rules, the name lists, the known people, his edits  ->  the people, one file per town  ->  every game
```

- **The rules are text he can edit,** one line per item like the factions: the names and habits of each place, the trades, the traits, the vices.
- **A program makes the people** from the rules. The same rules always give the same people, on any computer.
- **Once he approves a town, its people are fixed.** A changed rule would otherwise swap everybody, and a player's borrower would turn into a stranger. After that, changes are edits to single people.
- **Known characters go in by hand,** from the lore: Sinoi, Itanema, the royal families. The program never gives them relatives or uses their full names.
- **The games read them straight from the Atlas,** as they read the faction history today. Made-up people aren't World Lore, so they don't go through HusbandOutWorld, unless Deovandski makes one of them official.
- **Names come from fixed lists,** a few hundred for each place. The series writes names by sound in Chinese, Japanese, Korean, Arabic, Thai and Hindi, and a list can be spelled out once. Endless made-up names could not.

## On the Atlas website

A **People** panel beside Factions, with the same year slider: pick a town and a year, search by name, guild or trade, filter by trait, vice or secret, and open somebody to see four generations and their life year by year.

![The People panel sketched in the Atlas's dark colours: a list of people in Sanbi in 1015 A.G. on the left, and on the right Taiberé Sanbi Warm-Barrel with traits, a vice, a secret and a family tree from grandparents to children.](img/2026-12-25-people-panel.png)

A [working sketch](https://claude.ai/artifact/6SmU2gXfB6zqhvUdxeJw9M) with sample people from three towns is private to Deovandski. The town's file is fetched when the panel opens, so the map loads as fast as today.

## In what order

1. **Rules and name lists for Sanbi, Tolerideme and Gandew,** for him to read. They are the three most different ones.
2. **Those three towns, with the People panel** to look at them.
3. **The rest of the map,** once those feel right.
4. **The games:** a borrower here gets a name, an age, a trade and a family.
