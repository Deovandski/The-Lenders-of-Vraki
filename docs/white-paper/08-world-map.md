# 08 — The world map

Drafted by Claude, December 24, 2026. The idea of one shared zoning is Deovandski's, and he made the 53 zones the official zoning the same day.

## Decided

- **The game reuses the series' world map** for its whole timeline, with overlays on top. The map itself doesn't change between 700 and 1390 A.G. Only its season does (below).
- **One universal zoning** sits under fauna, beasts, factions, Hash and everything else. Its data lives in [Vraki Atlas](https://github.com/Deovandski/vraki-atlas/tree/main/world) since December 27, 2026, and this game reads it there.
- **The 53 zones are the official zoning.** They're being built into HusbandOutWorld first, then Sinoi and the campaign.
- **His rulings on the zones:**

| Question | Ruling |
| --- | --- |
| What the 24 split pieces are called | "North", "West" and the like are placeholders. He'll edit the names in [vraki-atlas](https://github.com/Deovandski/vraki-atlas) |
| Endlessboil | Its own highland |
| Flatland's Oasis, nature level | 1 |
| Nari Mountains, nature level | 2 |
| Where The Deep is | Not placed yet. It waits under "To place" in vraki-atlas |
| The strip by Bahyum | "Tolerideme but that's basically the village by it" |

- **No second copy.** The game reads the published zones and never draws its own.

## The 53 zones

The older layers draw 112 outlines by hand. About 10% of the land lies in two regions at once, and copies of the same region have drifted apart. The new zoning replaces them with 53 zones in 39 regions that fit together with no gaps and no overlaps. Every region name Deovandski approved stays. The [interactive map of the zones](https://claude.ai/artifact/7wNhegnwmiSnetpWKdpECY) opens for him only.

| Kind | Zones |
| --- | --- |
| Forest | 13 |
| Open land | 8 |
| Highland | 7 |
| Swamp | 1 |
| Fresh water | 10 |
| Salt water | 14 |

- **Merged (3):** Hifuna, the Cruro Swamps and Flatland's Oasis, each with its own waters.
- **Split (10):** Freeish Forests, the Gandew desert, the Plains, Sanbi Forests, Fuhrair Mountains, Buhraies Plains, Cruro Forests, Triangle Forests, Midwater and Fogwater.
- **Added (1):** Endlessboil, as its own highland.

## The rules it follows

1. Every spot is in exactly one zone, and neighbours share the same border.
2. A zone belongs to a region, and a region has a kind.
3. Layers never draw their own shapes. A layer says "this zone, this value".
4. The 23 cities sit on top, each with one round area. City layouts hang from the city, never from a zone.
5. A road circle names its zone, and keeps its own value where Deovandski ruled it.
6. Ids never change meaning.
7. **History is a dated value:** a zone, a first year, a last year and a strength.

## What the game gets from it *(proposed)*

- **Spreading from zone to zone.** Each zone already lists its neighbours, towns, population, dangers and factions in the draft data, which is enough for lending to spread across the map.
- **Factions that move.** Rule 7 is the faction overlay: the same zones in 700 and 1390, held by different factions.
- **Ire per zone or region** ([chapter 02](02-design-direction.md)).

## The focus shadow

Deovandski, December 31: "the map seems too visually busy, we should add a shadow mask layer and then plop the items the game does on top so that it gives that "focus" sensation" ([his words](research/2026-12-31-focus-shadow.md)).

- **A shadow lies over the map's pictures (decided),** the world map and the towns alike. What the game puts on them stays bright on top: offices, shops, free spots, signs, names, rivals, adventurers and roads.
- **It's on by itself, and the player can turn it off (decided),** in Settings. The device remembers it, not the save.
- **It's darker in a town than from afar (proposed):** 55% there and 40% out on the world map, so that the four seasons can still be told apart.
- **The map's colours lie over the shadow (proposed):** ire, factions and influence are the game's own, so they aren't darkened.

## Seasons and weather

Deovandski, December 27: "Yes for the seasons. Also yes for the weather..." ([his words](research/2026-12-27-seasons-and-weather.md)). Both come from the date alone, the same as in every game of the series, and nothing about them is saved.

- **The map goes through the four seasons (decided).** Leaves turn, fall and grow back tree by tree. A year is about six minutes. Mitsukiven and Feiourm drew the original world map. On top of it, AI was used to change its layers, for the seasons and above all for the transition between them.
- **From afar the weather is a sign over each city and kingdom (decided),** and nothing moves: sun, cloud, rain, storm, fog or snow.
- **Zoomed into a town, a light rain or snow falls over it (decided).** It's sparse and never flashes. Somebody who asked their device for less motion sees only the sign and a faint haze.
- **A sign stays for five days (proposed),** which is five seconds, and shows noon of the middle one.
- **Only for the eyes (proposed).** No loan, price or event depends on it.
- **No snow lies on the world map (proposed),** because only the weather brings snow, never the winter.
- **The odds aren't this game's.** How often it rains where is Vraki Atlas's, and most of it still waits for his ruling there. A change there is here at the next build.

The faction slider was drafted on the older zones and moves to the 53. A split zone starts with its parent's history, and then each piece gets corrected.
