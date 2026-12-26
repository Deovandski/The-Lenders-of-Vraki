# 09 — Cities and villages

Recorded December 24, 2026. The layouts are for the whole series, not only this game, so they live in [HusbandOutWorld](https://github.com/Deovandski/HusbandOutWorld) (`content/city-views/layouts/`), copied there from Vraki Atlas. This chapter says what the game needs from them.

## Decided

- **Every city and kingdom gets a formal layout.** Today only Sanbi opens a layout from the world map, and a rough one.
- **The layouts don't change** between 700 and 1390. Only factions do.
- **Villages get small layouts too,** around the cities and along the roads. Many of them are built around the road, so the map's own roads and circles can place them.
- **An internal map editor,** [vraki-atlas](https://github.com/Deovandski/vraki-atlas): Deovandski places points and shapes, exports a JSON file, and Claude makes it official. Names nobody can place yet go in as unplaced.
- **Rulings on single places:**

| Place | Ruling |
| --- | --- |
| Fish Gut Triage, Sanbi | The east side for now, because the novel has it there |
| Forway's badge line | The middle ring |
| Gandew's number 9 | Randy's Payupfront |
| Triangle Central and Triangle Hall | The same building, unless the World Lore says otherwise |
| The twelve small green buildings on the Forway sketch | The Lishin Ruins, which are around Forway. Villages and bandits live there too |
| Aldemeri | Just ruins, east of Sanbi, and bigger than the Lishin Ruins. Its population estimate (6,200) is the villages and bandits inside. He first placed it by Forway: "I confused it with the Lishin ruins around Forway" |

## The layout format (proposed)

One file per city, with the same seven parts: ground, ways, walls and gates, districts, places, exits and people. Every item carries:

- **Years:** a first year, and a last one if it was destroyed or replaced.
- **Basis:** *drawn* (in Deovandski's sketch), *stated* (in the lore or the novels) or *proposed* (waiting for him).
- **Source:** the picture or the line it comes from.

**The game keeps its own overlays apart,** such as who controls a district or where a loan office stands. It attaches them to a layout's districts and places by id, and never changes the layout.

**Scale:** each city is sized from its population, at about 150 people per hectare. Forway comes out about 2.9 km across.

## Where the layouts stand

Checked December 24, 2026. **All 126 are drafts,** until Deovandski approves them in vraki-atlas.

| | Count | Which |
| --- | --- | --- |
| Streets traced from his sketch | 17 | Forway, Sanbi, Tolerideme, Gandew, Freeish, Triangle, Flatland, Blood, Waterfall, Deltacross, Endlessfog, Sundeath, Sweetlake, Ganyrami, Old Fuhrair, Wingarest, Tastyleaf |
| A few shapes, no street plan | 4 | Cruro, Aldemeri, Bahyum, Fuhrair |
| Nothing drawn but the camp and, at Endlessboil, its lake | 2 | Endlessboil, Hifuna |
| Villages with a name | 49 | Claude's proposals, built along the map's roads |
| Villages with no name yet | 54 | The same |

## A town that changes with how you treat it

**The layout stays the same, and the game draws the change on top** *(proposed, and playable)*. The game lays the Atlas's picture of the town on its world map. Shops that grow, get boarded up or change hands are the game's own ([chapter 14](14-screens-and-art.md)), so the layouts don't need several versions of a town. What they do need for it:

- **Houses of their own.** The 17 traced cities have streets and hardly any houses. The game picks the spots for its shops by itself, among the houses in the picture, so a redrawn town can move a shop the player knows. Houses with ids in the layout would keep each shop in its place.
- **Heights.** Gandew's three terraces and Waterfall's two halves sit above one another, the layouts have no key for it, and the lore doesn't say how high.
- **Gandew stands the right way up since December 26, 2026.** Its layout is a mountainside seen from the front (`"view": "front"`), and the game used to turn it as if it were seen from above. The Atlas's picture shows it from the front.
- **Dates for buildings.** Every item has room for its years, and none is filled in. Only about ten landmarks have any hint of when they were built. A game that starts in 700 needs to know what stood then, even if the layout stays the same.
