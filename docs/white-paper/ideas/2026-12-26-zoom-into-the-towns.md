# Zooming from the world map into a town

| Date | Idea | From | Status | Why | Where |
| --- | --- | --- | --- | --- | --- |
| 2026-12-26 | Far out, the world map with its points as it is. Closer, the detailed view of each town comes in, with more levels of zoom | Deo | Decided | Deo: "This makes sense way more here than the other game sinoi because this game kind of has a bird's eye, god mode view" | [14](../14-screens-and-art.md) |
| 2026-12-26 | What the player changes in a town shows on the world map itself, not in a small picture on the right | Deo | Decided | Deo: "it makes more integrated, so to speak" | [14](../14-screens-and-art.md) |
| 2026-12-26 | Running many towns by hand means zooming in and out a lot, on purpose | Deo | Decided | Deo: it "nudges them towards stewards more" | [14](../14-screens-and-art.md), [16](../16-depth-and-stewards.md) |
| 2026-12-26 | The detailed view is the picture Vraki Atlas already draws of each town, laid on the map where the Atlas lays it | Claude | Proposed | One source for how a town looks. A layout he redraws there is redrawn here by the next build | [15](../15-technical-architecture.md) |
| 2026-12-26 | Turn the layouts to an isometric view, as the first playable version did | Claude | Cut | The world map is seen from above, so a turned town couldn't lie on it. Gandew, drawn from the front, also came out wrong | [09](../09-cities-and-villages.md) |
| 2026-12-26 | A city's picture shows from a zoom of 0.72 and a village's from 1.2. The shops come once the picture is about 500 dots wide on the screen | Claude | Proposed | Earlier, a picture is too small to make anything out, and shops are too close together for a thumb | [14](../14-screens-and-art.md) |
| 2026-12-26 | The office stands in the middle of the houses and the shops around it, nearest first, clear of water and of the places with a name (since 2026-12-31 only where the Atlas has no shop or loan shark) | Claude | Replaced | The layouts of most cities have streets and hardly any houses, so the game has to pick the spots | [09](../09-cities-and-villages.md) |
| 2026-12-26 | A new house starts inside its first town | Claude | Proposed | The first thing to do is to lend, and the shops are there | [14](../14-screens-and-art.md) |
| 2026-12-26 | On an upright phone the Town page opens under the map, and the town stays in sight above it | Claude | Proposed | The page would cover the shop it's about | [14](../14-screens-and-art.md) |
| 2026-12-26 | Two buttons, + and −, beside pinching and the wheel. + goes into the town that's nearest | Claude | Proposed | A mouse without a wheel and a single thumb can zoom too | [14](../14-screens-and-art.md) |
| 2026-12-26 | Zoomed in with no town in sight, the map drifts back out until it's sharp | Claude | Proposed | The world map is one painting, and it's a blur that close | [14](../14-screens-and-art.md) |
| 2026-12-26 | The browser fetches a town's picture only when the player comes near it | Claude | Proposed | All 73 are 3.4 MB, and most visits see a few | [15](../15-technical-architecture.md) |
| 2026-12-26 | Bahyum and its village are one picture | Deo | Decided | Deo: "merge bahyum and bahyum village into a single sprite/image to make it easier" | [15](../15-technical-architecture.md) |
| 2026-12-26 | The village's office and shops stand among its houses in that picture, and pressing the village goes there and not to the castle | Claude | Proposed | Nobody lends inside the castle, and the village's houses are in the Atlas's layout *(inferred)* | [15](../15-technical-architecture.md) |
