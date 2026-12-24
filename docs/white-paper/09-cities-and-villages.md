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
| The twelve small green buildings on the Forway sketch | The Lishin Ruins |
| Aldemeri | Ruins on the outskirts of Forway, with villages and bandits inside them. That's where the population estimate (6,200) comes from |

## The layout format (proposed)

One file per city, with the same seven parts: ground, ways, walls and gates, districts, places, exits and people. Every item carries:

- **Years:** a first year, and a last one if it was destroyed or replaced.
- **Basis:** *drawn* (in Deovandski's sketch), *stated* (in the lore or the novels) or *proposed* (waiting for him).
- **Source:** the picture or the line it comes from.

**The game keeps its own overlays apart,** such as who controls a district or where a loan office stands. It attaches them to a layout's districts and places by id, and never changes the layout.

**Scale:** each city is sized from its population, at about 150 people per hectare. Forway comes out about 2.9 km across.

## Where the layouts stand

| | Count | Which |
| --- | --- | --- |
| Drafted from his sketches | 5 | Forway, Sanbi, Tolerideme, Gandew, Freeish |
| Sketched, still to trace | 12 | Triangle, Flatland, Blood, Waterfall, Deltacross, Endlessfog, Sundeath, Sweetlake, Ganyrami, Old Fuhrair, Wingarest, Tastyleaf |
| No streets drawn yet | 6 | Cruro, Fuhrair, Bahyum, Aldemeri, Endlessboil, Hifuna |
| Villages | 49 | A few shared templates by region, with exceptions where the lore is specific |

Work is still going on in the [layouts draft](https://claude.ai/artifact/HGdskjyAuB1W3dSNc1BLgh), which opens for Deovandski only.

## What an isometric view still needs

- **Heights.** Gandew's three terraces and Waterfall's two halves sit above one another, and the lore doesn't say how high.
- **Dates for buildings.** Only about ten landmarks have any hint of when they were built. A game that starts in 700 needs to know what stood then, even if the layout stays the same.
