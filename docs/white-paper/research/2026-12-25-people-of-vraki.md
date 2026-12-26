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

## 22:21

> Instead of per town, can we do 10,000 people per region and they will have a property of where they live?

## 23:03

After reading the rules and trying the page with the first people of the Sanbi Region:

> Approved on Sanbi Region people. Only one thing. I believe we can track people moving around over the time? I assume it's not many people moving about but I believe we could

## 23:14

He chose to make the Sanbi people again, so as many leave the region as arrive, and wrote:

> Gandew people move far less. Freeish people leave more. Others are in between. Look up medieval history to help with calculations to make it livable and more grounded

## 23:30

He chose to make the people of the other three regions all at once, and wrote about the moves:

> Approved on vraki people moved . Feels natural.

## 01:32, December 26

After reading the rules and names and trying the page. His first sentence answers the names, and "that" is which villages are Blood and which are Soil:

> I'll make sense for the name rules and from the artifacts that I browsed through. I approve all three regions.
>
> In regards to the freeish villages, the blood ones are in the periphery of freeish, While the soil are in the center. You can tweak as needed, and then propose that again to make it official on the lore.
>
> Yes, for the 6 extra trades. If you also have additional professions, that makes sense for this world, feel free to propose... Also, we should have a percentage of the population be the " laying flat." Type. Homeless people, but also people who are just not motivated etc. Do some additional research on that, and make a proposal to tweak The population.... And since we already have several people, you can just go through and turn some into that " Lazy." Type... Making sure we have vice for laziness as well.

## 01:42, December 26

He picked "Yes, 6 in 100 don't work" for "Change the people so some lay flat, with the 14 new trades?", and "Yes, Carbeylands are Soil" for "Make the Blood and Soil villages official, with both Carbeylands as Soil?". A minute later he changed the second:

> Actually, a quick addition. Can you have carbeylands Be part of both? The reasoning here, is that these two villages that fight so much between them, also kinda is very competitive with everybody else.... It's in a sense a village of people with very strong will.... Too strong. At times..

## How Claude read it

- **"Around 5 thousand names for each city/kingdom"** was read as 5,000 people alive at any time. As 5,000 in all, over 710 years, a town would have about 470 alive. The 10,000 per region were read the same way.
- **"Region"** was read as the four economic regions, because the games' prices, loan sharks and ire go by them.
- **"Research"** means no population yet. The samples below were made to measure sizes, and aren't kept in this repository.
- **"Relative traits"** was read as traits that go with a profession.
- **"Part of both"** was read as: each Carbeyland is in both groups, not one in each.
- **Secrets are Claude's addition,** because blackmail needs something to know about a person.

## What was measured, by region

A test program made each region year by year from 680 to 1390 A.G.: births, deaths, couples, trades, homes, guilds, traits, vices and secrets. It started 460 years earlier, so the people of 680 have families too.

| Sample, 10,000 alive | People over 710 years | Full lists, compressed | One line each, compressed | Columns, compressed |
| --- | --- | --- | --- | --- |
| Sanbi Region | 105,830 | 38 MB | 3.2 MB | 1.6 MB |
| Tolerideme Region | 102,275 | 37 MB | 3.1 MB | 1.5 MB |
| Freeish Region | 105,965 | 38 MB | 3.2 MB | 1.6 MB |
| Gandew Region | 87,210 | 38 MB | 2.8 MB | 1.3 MB |

- **Full lists** were estimated from every twelfth list. The other sizes are of the whole file.
- **Speed:** a region takes about 4 seconds to make. Godot 4.7.2 on a computer opened the Sanbi Region in 27 ms and worked out who lives where in 1015 A.G. in 17 ms. A phone will be slower, and wasn't tried.
- **Checked in all four:** every town and village kept its number of people within 4%, and the mix of races stayed the same from 680 to 1390. Nobody was born before their mother was grown or after she died, nobody worked before 18, and nobody lived where their race may not.
- **Darfaries need a rule.** They live three times as long, and without one they slowly took over every mixed town. Births now keep each place's mix.

What the samples leave out: people from another region have no family there yet, couples are always of one race, the shares of each race are guesses from the lore's words ("mostly", "a few"), the names and guilds are stand-ins, and royals and courtesans have no people yet.

## What was measured first, by town

Before he asked for regions, the same was tried with 5,000 alive in one town.

| Sample | People over 710 years | Full lists, compressed | One line each, compressed | Columns, compressed |
| --- | --- | --- | --- | --- |
| Sanbi, 5,000 alive | 53,085 | 17.2 MB | 1.5 MB | 756 KB |
| Tolerideme, 5,000 alive | 53,017 | 14.9 MB | 1.3 MB | 654 KB |
| Gandew, 5,000 alive | 26,630 | 16.9 MB | 0.8 MB | 410 KB |

- **The whole map** would have been about a million people and 14 MB (worked out, not measured).
- **Reading the same people as lines of text** took Godot 385 ms instead of 12 ms for Sanbi.
- **The same rules gave the same file twice.**
- **Character has dice of its own.** Adding traits, vices and secrets later changed nobody's birth, parents or trade, so new lists can be added without making new people.

## How much people moved in history

People in the past moved often, but mostly not far.

| Where | What was counted | Source |
| --- | --- | --- |
| Clayworth, England, 1676 to 1688 | 38 in 100 had moved away after 12 years, and 40 in 100 had moved in | [Cambridge](https://www.campop.geog.cam.ac.uk/blog/2024/08/22/stuck-in-the-mud/) |
| Cogenhoe, England, 1618 to 1628 | 38 in 100 had moved away after 10 years | [Cambridge](https://www.campop.geog.cam.ac.uk/blog/2024/08/22/stuck-in-the-mud/) |
| Four Essex parishes, early 1300s | Men over 12 came and went about as much as in the 1600s | [Cambridge](https://www.campop.geog.cam.ac.uk/blog/2024/08/22/stuck-in-the-mud/) |
| Three villages in north-east Japan, 1708 to 1870 | 5,201 departures in 113,759 years lived, so about 4.6 in 100 people a year | [Tsuya and Kurosu](https://iussp.org/sites/default/files/event_call_for_papers/IUSSPBusan2013_Tsuya%26Kurosu_ExtendedAbst%28Oct2012REVMarch2013%29.pdf) |
| Serfs who left two Essex manors, about 1291 to 1361 | Almost half stayed within ten miles, almost three quarters within twenty, and 31 in 100 went to towns | [Raven](https://doi.org/10.1017/S0268416024000183) |
| England, about 1440 | About 1 person in 100 came from abroad | [Medievalists.net](https://www.medievalists.net/2015/02/immigrants-made-1-population-medieval-england-researchers-find/) |

How that became the Sanbi Region's numbers:

1. About 3 to 5 in 100 people left a village each year.
2. Named places in Vraki lie 30 km apart or more, about 20 miles. Only a quarter of the moves went that far, so about 1 in 100 people a year would show. The shorter ones stay inside a place, and nothing is written about them.
3. People in Vraki live about twice as long. If they move about as often in a life, that is half as many a year: **50 in 10,000**. This step is a guess.
4. Between regions, 1,000 to 4,000 km apart, moves are rare. Eight people a year give a region where about 5 in 100 were born elsewhere. That is more than in England, because the four kingdoms share one badge and one money.
5. Freeish is set above that and Gandew far below, as Deovandski asked. How far is a guess.

Most of the counts are from the 1600s and later, because medieval villages kept no lists of everybody. Two more studies of Japanese villages couldn't be opened.

## How many people don't work, or have no home

| Where | What was counted | Source |
| --- | --- | --- |
| Hong Kong, 2024 | 27 in 100 of 990 students had already lain flat at some time | [The Standard](https://www.thestandard.com.hk/breaking-news/section/4/225375/Survey-reveals-over-60pc-of-students-don) |
| The world, 2025 | One in four people aged 15 to 24 had no work and no school | [ILO](https://www.ilo.org/resource/article/measuring-what-matters-neet-vs-youth-unemployment) |
| Japan, 2022 | About 2 in 100 people aged 15 to 64 stay home and away from others | [Inquirer](https://newsinfo.inquirer.net/1751676/1-46-million-working-age-people-socially-isolated-in-japan) |
| Colchester, England, 1572 | 6 in 100 people lived on help from the town | [British History Online](https://www.british-history.ac.uk/vch/essex/vol9/pp88-102) |
| Brittany, 1700s | 9 in 100 people begged | [Encyclopedia.com](https://www.encyclopedia.com/international/encyclopedias-almanacs-transcripts-and-maps/marginal-people) |
| France, before 1914 | Up to 1 in 100 people were vagabonds | [Encyclopedia.com](https://www.encyclopedia.com/international/encyclopedias-almanacs-transcripts-and-maps/marginal-people) |

"Laying flat" comes from China. In 2021 Luo Huazhong, who had left a factory job and lived on about 60 dollars a month, wrote "Lying Flat is Justice". ([Wikipedia](https://en.wikipedia.org/wiki/Tang_ping)) Four in 100 laying flat and two in 100 on the street is a guess between these counts. The count of the poor in Norwich in 1570, the best known one, couldn't be opened.

## What others do

- **Dwarf Fortress** keeps the full history of only a small part of its population, its "historical figures", with their family and deeds. The rest is a number and is forgotten when you leave. It can also drop the unimportant ones to save memory and load faster. ([historical figures](https://dwarffortresswiki.org/index.php/Historical_figure), [world settings](https://dwarffortresswiki.org/index.php/DF2014:Advanced_world_generation)) Forway's 6,000 out of 100,000 is the same idea.
- **Browsers** can open compressed files by themselves since Safari 16.4 and Firefox 113, so the website needs no extra library. ([web.dev](https://web.dev/blog/compressionstreams))
- **GitHub** refuses files over 100 MB and suggests keeping a repository under 1 GB. ([GitHub](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)) One file per region is far below that, but every new version of all of them adds about 6 MB for good. That's one more reason to fix a region once it's approved.

## Where the rules come from

HusbandOutWorld, read on December 25, 2026: Cities and Kingdoms (names, marriage, who lives there), World Map, Name (the badge), Embassies & Guilds, Professions, Education, Races (who counts as a child, too), Characters (strengths and flaws, for the traits), the Soul Energy spreadsheet (how long each race lives and when it's grown), and `content/world-map.json` (populations). Itanema's story is from Characters and Sinoi the Fisherman's chapter 10.
