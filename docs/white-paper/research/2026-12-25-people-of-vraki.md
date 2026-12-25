# The people of Vraki (December 25, 2026)

Research by Deovandski and Claude, for [chapter 17](../17-people-of-vraki.md). His messages are word for word. Times are UTC. The first part of the first message, about queues and directions, is researched separately.

## 22:09

> Also I believe we will need to interact with tons of people so start a research with the pipeline to create population names, ages etc. all of that info will live on the Vraki atlas so that all games share that info.
>
> You will generate around 5 thousand names for each city/kingdom based on the rules of each kingdoms plus have people from other places to. Have age, name, profession, gender, and family tree (keep to 4 generations for tracking debt for loan sharks tracking and taking actions against the family, like what happens to Itanema on Sinoi the game.)
>
> Do a research with the pipeline for an efficient way to store all of that and be able to visualize it on the atlas website.
>
> Currently thinking that we would have the same per 5 years "snapshot" of people like the factions because it's not a massive amount of data but enough to feed game systems.

## 22:14

> Discussing with friends there's something else... "It produces stories"
>
> That's a core thing between players. They share stories.
>
> Personality traits. That's something we need to add the people of vraki. Build a list alongside professions and relative traits.
>
> Also building vices too... That way it's something the lenders of vraki can tap into as well.
>
> Also blackmail as well. We need to give the option for blackmail

## How Claude read it

- **"Around 5 thousand names for each city/kingdom"** was read as 5,000 people alive at any time. As 5,000 in all, over 710 years, a town would have about 470 alive.
- **"Research"** means no population yet. The samples below were made to measure sizes, and aren't kept in this repository.
- **"Relative traits"** was read as traits that go with a profession.
- **Secrets are Claude's addition,** because blackmail needs something to know about a person.

## What was measured

A test program made towns year by year from 680 to 1390 A.G.: births, deaths, couples, trades, moves, guilds, traits, vices and secrets. It started two lifetimes earlier, so the people of 680 have families too.

| Sample | People over 710 years | Full lists, compressed | One line each, compressed | Columns, compressed |
| --- | --- | --- | --- | --- |
| Sanbi, 5,000 alive | 53,085 | 17.2 MB | 1.5 MB | 756 KB |
| Tolerideme, 5,000 alive | 53,017 | 14.9 MB | 1.3 MB | 654 KB |
| Gandew, 5,000 alive | 26,630 | 16.9 MB | 0.8 MB | 410 KB |
| Sanbi, 1,000 alive | 10,614 | | | 152 KB |
| Sanbi, 200 alive | 2,024 | | | 31 KB |

- **Full lists, compressed** were estimated from every twelfth list. The other sizes are of the whole file.
- **The whole map** is worked out from these: 16 places with 5,000 alive, Tastyleaf 3,000, Wingarest 4,400, Fuhrair 2,500 and 49 villages with 200 make 99,700 people alive, about a million over the years, and about 14 MB.
- **Speed:** a town takes about a second to make. Godot 4.7.2 on a computer opened Sanbi in 12 ms, listed 1015 A.G. in 4 ms, and needed 385 ms to read the same people as lines of text. A phone will be slower, and wasn't tried.
- **Checked:** the same rules gave the same file twice. In all three towns nobody was born before their mother was grown or after she died, and nobody worked before they were grown.
- **Character has dice of its own.** Adding traits, vices and secrets later changed nobody's birth, parents or trade, so new lists can be added without making new people.

What the sample leaves out: people from other towns have no family there yet, everyone is one race per town, the names, guilds and numbers are stand-ins, and royals and courtesans have no people yet.

## What others do

- **Dwarf Fortress** keeps the full history of only a small part of its population, its "historical figures", with their family and deeds. The rest is a number and is forgotten when you leave. It can also drop the unimportant ones to save memory and load faster. ([historical figures](https://dwarffortresswiki.org/index.php/Historical_figure), [world settings](https://dwarffortresswiki.org/index.php/DF2014:Advanced_world_generation)) Forway's 5,000 out of 100,000 is the same idea.
- **Browsers** can open compressed files by themselves since Safari 16.4 and Firefox 113, so the website needs no extra library. ([web.dev](https://web.dev/blog/compressionstreams))
- **GitHub** refuses files over 100 MB and suggests keeping a repository under 1 GB. ([GitHub](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)) One file per town is far below that, but every new version of all of them adds about 14 MB for good. That's one more reason to fix a town once it's approved.

## Where the rules come from

HusbandOutWorld, read on December 25, 2026: Cities and Kingdoms (names, marriage, who lives there), World Map, Name (the badge), Embassies & Guilds, Professions, Education, Races, Characters (strengths and flaws, for the traits), the Soul Energy spreadsheet (how long each race lives and when it's grown), and `content/world-map.json` (populations). Itanema's story is from Characters and Sinoi the Fisherman's chapter 10.
