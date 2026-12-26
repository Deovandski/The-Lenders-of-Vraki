# 17 — The people of Vraki

Drafted December 25, 2026, from three of Deovandski's messages, which are in the [research note](research/2026-12-25-people-of-vraki.md) with the measurements. The same evening he chose to start with the Sanbi Region, and later that day he **approved its 10,000 people**. Then he said yes to the other three regions, read their rules and names, and **approved all three**. What he decided is marked. The rest is proposed.

## What he asked for (decided)

- **People with a name, an age, a profession, a gender and a family tree,** by each kingdom's own rules, with people from other places mixed in.
- **10,000 for each region, and each person says where they live.** This replaced 5,000 for each city or kingdom, the same evening.
- **Four generations,** so a debt can be followed through a family, and a loan shark can act against the family, like what happens to Itanema in Sinoi the Fisherman. In this game that has been left to rival sharks since December 24 ([02](02-design-direction.md)). Whether the player's house may do it too is a question of its own ([18](18-stories-vices-blackmail.md), and [open question](10-open-questions.md) 14).
- **They live in Vraki Atlas,** every game reads the same people, and the Atlas website shows them.
- **Personality traits and vices** in lists beside the professions. "It produces stories", and lenders can use a vice, or blackmail. How this game uses them is [chapter 18](18-stories-vices-blackmail.md). Borrowers whose families remember you are in [chapter 16](16-depth-and-stewards.md).

His first thought for storing them was a snapshot every five years, like the factions.

## The short answer

**Store each person once, and work out the snapshot.** The factions already work this way: the file holds the steps, and the slider shows any fifth year. A person has a birth, a death, the years they changed trade and the years they moved. From that, any year's list takes a few hundredths of a second.

| How it's stored, for all four regions over 710 years | Size | Compressed |
| --- | --- | --- |
| A full list every five years (143 lists for each region) | 1.1 GB | 151 MB |
| Each person once, one line of text each | | 12 MB |
| **Each person once, as columns of numbers** | **15 MB** | **6 MB** |

Measured on samples of all four regions, about 400,000 people over the centuries.

- **One file per region.** The samples came to 1.4 to 1.6 MB each, and the ones really made, with every move and more names, to 1.4 to 2 MB, about 7 MB for all four. A game loads the region it needs.
- **It opens in Godot in 27 thousandths of a second,** and who lives where in one year takes 17 more.
- **Exact years cost almost nothing.** Rounding everything to five years saves about 5%, so people keep their real age between two snapshots.

## Why a region works better than a town

- **A family stays together when it spreads out.** The daughter who moved from Sanbi to Triangle is in the same file as her parents, so a debt can follow her. In the samples, one in five people lives in more than one place in their life.
- **Villages get real people** without needing thousands each.
- **It's less than half the data:** 6 MB for the map, where 5,000 for each city came to about 14 MB.
- **It fits this game,** where ire, interest and the loan sharks go by region already.
- **What it costs:** a city has fewer people you can meet. Sanbi has about 3,000 of the 10,000 instead of 5,000.

## How many people, and where they live (decided)

**10,000 alive at any time** in each of the four economic regions, 40,000 in all. Where a town lies in two regions or in none, it goes where this game already puts it.

- **1,500 from each region live in Forway,** so it has 6,000 people from everywhere. The lore calls it mixed, and each of them has family back home.
- **100 in each village.** The map gives villages no population.
- **The towns share the rest** by their population on the map, with 200 at least.

| Region | Towns | Villages | Forway |
| --- | --- | --- | --- |
| Sanbi | Sanbi 3,032, Triangle 2,351, Endlessfog 1,110, Aldemeri 405, Tastyleaf 200 | 14 with 100 each, and Rich Island with the 2 the lore gives it | 1,500 |
| Tolerideme | Tolerideme 4,583, Waterfall 2,029, Wingarest 288 | 16 with 100 each | 1,500 |
| Freeish | Freeish 3,195 in its 12 villages, Blood 1,506, Deltacross 1,141, Sweetlake 502, Ganyrami 456 | 17 with 100 each | 1,500 |
| Gandew | Gandew 3,483 (Low 1,500, Medium 1,200, High 783), Flatland 2,835, Sundeath 1,215, Old Fuhrair 664, Fuhrair 203 | 1 with 100 | 1,500 |

- **Freeish and Gandew are split** the way the lore splits them, so a home there is Carbeyland or High Gandew. How many live in each part is a guess he approved with the regions. Inside Freeish, the Blood villages hunt, the Soil villages farm or fish, and the two Carbeylands do both ([below](#blood-soil-and-the-carbeylands-decided)).
- **About one in twenty came from another region.** They keep their number from home, so their family can be found there.
- **None in Hifuna, Endlessboil and Bahyum's castle,** which have no population on the map, and none in Cruro, whose people have no names (see [the open questions](10-open-questions.md)).

## Each place's rules (Lore)

People have no last names. A badge says NAME PLACE GUILD, and a family shares a guild instead of a surname. A guild costs a Sapphire, so not everybody has one.

| Place | Names sound | What else changes |
| --- | --- | --- |
| Sanbi | Brazilian Indigenous or Indian, the most unique of all | People change their name as often as they like. About one grown person in five has *(proposed)* |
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

**Goodbye Cliff.** Gandew launches its Wozefaries and Sorefaries babies from it, and Flatland rescues and raises many who live (Lore). In the draft that is about one a year, and each keeps their Gandew parents in the family tree, so a game can find them again.

**Professions** are the 58 the lore already has, in its six tiers, and six more that its towns name but its list doesn't (decided): brewer, honey gatherer, miller, finger cake baker, elevator hand and FoodShare carrier. A child often takes a parent's trade, and children of the two lowest tiers start as apprentices instead of going to school.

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

### Limits for every game (proposed)

- **Children have no vice, no secret and no courtesan's trade.** They get those when their race is grown, and never before 18.
- **Sorefaries count as children all their lives** here. The lore gives them the mind of a 5-year-old.
- **A child can be taken to make a family pay,** as Sinoi's story already has it, and nothing more happens to them. No game puts a child to work in a courtesans' house.

## Laying flat, and the street (decided)

Deovandski: "we should have a percentage of the population be the 'laying flat' Type. Homeless people, but also people who are just not motivated". He picked 6 in 100 over 3 or 10, together with the 14 trades. The rules are in `people/changes.json` in Vraki Atlas.

- **The people stay who they are.** He asked to "just go through and turn some into" it, so nobody is made again. Only work and vice changed (and traits in the Carbeylands), never a name, an age, a family or a home.
- **Laying flat:** about 4 in 100 grown people at any time. They have a home and do as little as they can. In Wingarest it's 15, because the lore says people there are too lazy to do anything, and in Gandew 1.
- **On the street:** about 2 in 100, most in Forway and least in Gandew. They lost their home, often after gambling, drinking or borrowing.
- **Most go back** after 2 to 12 years, so about one person in four lays flat at some time in their life.
- **Nobody takes a child to the street.** Only people of 21 or more, without a living partner or a child at home, lose their home.
- **Laziness is the 13th vice.** About 5 in 100 grown people have it.
- **14 more trades:** healer, accountant, moneylender, embassy clerk, nari gel maker, perfumer, bed maker, cook, courier, baker, glassmaker, boatman, fish dryer and salt maker. The lore names a place, a guild or a product for each.

## Blood, Soil and the Carbeylands (decided)

These are lore now, and HusbandOutWorld's *Kingdoms.md* is their home.

- **Blood villages lie at the edge of Freeish:** Farplace, Treetop, Crossroads and Lishies Eater.
- **Soil villages lie in the center:** Peaceful Life, Endland, The Mill, Sweet Siguash and Big Gyut.
- **Both Carbeylands are both.** Deovandski: they "fight so much between them", and are "very competitive with everybody else.... It's in a sense a village of people with very strong will.... Too strong. At times.."
- **Their people show it.** About as many hunt as farm, and 9 in 10 of those who grew up there are stubborn, proud, ambitious or quick-tempered. It was 5 in 10 before. The four traits and the numbers are Claude's reading of his words (proposed).

## The family

- **Each person knows their mother, father and partner.** That is enough for the whole tree, and it costs almost nothing. The games and the website stop at four generations.
- **Nobody marries a first cousin or anyone closer.** In the samples, about 9 people in 10 can follow at least one side of the family back to a great-grandparent. The rest have family in another region.
- **What a player does stays in their own save.** It keeps only the difference: this person was taken, that one was forgiven. Children they would have had later are then never born in that game.

## Where it lives

```
Vraki Atlas: the rules, the name lists, the known people, his edits  ->  the people, one file per region  ->  every game
```

- **The rules are text he can edit,** one line per item like the factions: the names and habits of each place, the trades, the traits, the vices.
- **A program makes the people** from the rules. The same rules always give the same people, on any computer.
- **Once he approves a region, its people are fixed.** A changed rule would otherwise swap everybody, and a player's borrower would turn into a stranger. After that, changes are edits to single people.
- **Known characters go in by hand,** from the lore: Sinoi, Itanema, the royal families. The program never gives them relatives or uses their full names.
- **The games read them straight from the Atlas,** as they read the faction history today. Made-up people aren't World Lore, so they don't go through HusbandOutWorld, unless Deovandski makes one of them official.
- **Names come from fixed lists:** 1,237 first names for the Sanbi Region, and 2,857 more for the other three, with Egyptian names for Sundeath. In Tolerideme every name has an even number of letters. Of Sanbi's, 782 are built from two Tupi words, the way Itanema means "stinking stone". The series writes names by sound in Chinese, Japanese, Korean, Arabic, Thai and Hindi, and a list can be spelled out once. Endless made-up names could not.

## On the Atlas website

A **People** panel beside Factions, with the same year slider: pick a region and a year, search by name, guild or trade, filter by home, trait, vice or secret, and open somebody to see four generations and their life year by year.

![The People panel sketched in the Atlas's dark colours: a list of people in the Sanbi Region in 1015 A.G. on the left, each with a trade and a home, and on the right Arabu Triangle Wet-Chimney with two traits, a vice and a family tree from grandparents to children.](img/2026-12-25-people-panel.png)

The [People page](https://claude.ai/artifact/6SmU2gXfB6zqhvUdxeJw9M) with the people of all four regions is private to Deovandski. So are the rules and names, which he can change: [Sanbi](https://claude.ai/artifact/2hurX9KVx38RodNwyG8Zay), and [Freeish, Tolerideme and Gandew](https://claude.ai/artifact/F5h3Rn4Yj2Lr6Ch4yyH845). A region's file is fetched when the panel opens, so the map loads as fast as today.

## Who moved where (decided)

Deovandski, on approving the Sanbi Region: "I believe we can track people moving around over the time?" The people already keep it: each home has the year it began, so every move says who, from where, to where and when.

- **How much each region moves:** "Gandew people move far less. Freeish people leave more. Others are in between." The numbers below come from [what medieval people did](research/2026-12-25-people-of-vraki.md#how-much-people-moved-in-history), and he approved them: "Feels natural."

| Region | Move inside it, a year | Leave it, a year | Arrive, a year |
| --- | --- | --- | --- |
| Freeish | 80 | 12 | 8 |
| Sanbi | 50 | 8 | 8 |
| Tolerideme | 45 | 6 | 9 |
| Gandew | 8 | 2 | 3 |

Each number is people out of the 10,000 alive. What leaves one region arrives in another, so nobody comes from nowhere.

- **Who moves:** young people without a partner most, then young families, and old people hardly ever. Children go with their parents. Many move for work and take up a new trade.
- **Where to:** near and big places most. A village by Sanbi swaps about 2 in 100 people a year, and Triangle, far to the south, 3 in 1,000.
- **In a life:** 38 in 100 people who reach 60 have lived in more than one place.
- **The People page has a Moves side:** a small map with a thicker line where more people went, how many came to and left each place in the last 5, 25 or 100 years, and the list of who it was.
- **A game gets it for free,** so a borrower who moves away can still be found.

## Who borrows from you (playable)

Deovandski said to go ahead on December 26, 2026. **That every borrower is one of these people is decided.** How the game picks them and what they remember is proposed, and in [game/data/borrowers.json](../../game/data/borrowers.json).

- **One person behind every counter.** The same person borrows again and again until they die, move away, stop working, or lose the shop. That's 26 years in the middle, 6 to 60 for most, and up to two centuries for a Darfaries in Gandew.
- **They're picked from the town they live in:** somebody grown, with a trade, and rather one with a counter, a workshop or land of their own. Never a child, a Sorefaries, a courtesan, a moneylender, or anybody laying flat or on the street.
- **The family takes over.** First a child, then the partner, then a brother or sister, as long as they live in town. Measured over 690 years in every town, about two times out of three it stays in the family.
- **The family remembers.** When you forgive a loan or take a shop yourself, they know it, back to the great-grandparents. A forgiven family misses the day less often, and a wronged one more often. What a clerk does by the rules isn't remembered. The book writes it down: "Tess Tobame Cold-Dimple borrows from you in Tobame now. You forgave Amie in 700, and the family knows it."
- **A shop you took is opened again** by their family half of the time, and then they know exactly who took it.
- **On the screen:** a tapped shop says who it is, "Family" opens the tree from grandparents to grandchildren, and "Who borrows here" lists the whole town. Pressing a relative goes on to theirs.
- **Traits are shown.** They change nothing about a shop's loan yet. For an adventurer, traits and vices change who runs off and who dies ([22](22-adventurers.md)). Vices and secrets aren't shown at all: those wait for [chapter 18](18-stories-vices-blackmail.md)'s questions.
- **Nothing can be done to the family** ([open question](10-open-questions.md) 14).
- **Goodbye Cliff stays a secret.** The tree of somebody who was thrown says that nobody here knows their parents.
- **Cruro has no names** (Lore), so its borrowers have none. Rich Island has two people (Lore), so an office with more borrowers has some nobody knows.

## Their faces (decided)

On December 26, 2026, Deovandski asked for faces "for all the stewards", and for "enough generic faces that we can use to give a little bit of spice", for whoever isn't "explicitly given a face". His words are in the [research note](research/2026-12-26-adventurers.md).

**Everybody has a face, and it's the same in every game.** A fixed set of pictures would repeat: ten thousand people live in a region at a time. So a face is put together from shared parts by who somebody is, by rules on Vraki Atlas (`people/faces.json`), and never saved. Children look like their parents, and hair turns grey. Out of 79,114 people in two years, two had the face of somebody else in their town.

- **Dressed for their trade (proposed):** a farmer has a straw hat, a baker a chef's hat, a miner a lamp, and many carry a tool.
- **Guards** wear the armour of their kingdom or of Forway, after the illustration by Mitsukiven and Feiourm. Nothing says what Sundeath's and Flatland's look like, so a sash and a spear are proposed.
- **Adventurers** have the armour of their rank ([22](22-adventurers.md)).
- **Sorefaries have none.** Nobody asked for theirs yet.

**In the game** you see them beside stewards (the ones to hire, the ones you have, and who comes next), on a shop's card, in the list of a town's borrowers, and all through a family.

## In what order

1. **Rules and name lists for the Sanbi Region (decided),** for him to read. Sinoi and Itanema live there, so both games can use it first.
2. **Its 10,000 people, with the People page (decided)** to look at them. Approved by Deovandski on December 25, 2026.
3. **The other three regions, all at once (decided).** Approved by Deovandski the same day. They go into Vraki Atlas with the People page.
4. **Laying flat, the street, laziness, the 14 trades and the Carbeylands (decided),** as a change to the people who are there. Made on December 25, 2026.
5. **The games:** a borrower here gets a name, an age, a trade, a home and a family. **Done in this game** on December 26, 2026.
