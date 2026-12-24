# AI Disclosure

This repository was built with an AI assistant, **Claude** (by Anthropic), working from Deovandski's originals and direction. This page says plainly which parts are human work, which parts the AI wrote, and how the two fit together. Keep it up to date as the project grows.

## The short version
- **The game's idea and the world it lives in are human-made.** They are Deovandski Skibinski Junior's: the concept, every decision marked "decided" in the [white paper](docs/white-paper/README.md), and the #HusbandOutWorld series with its World Lore.
- **The white paper is written by the AI, from his direction.** Claude did the research on other games, drafted the proposals (backers, bonuses, endings, faction dates, new factions) and wrote the chapters. Proposals are marked as such until he rules on them. His own words are quoted as he wrote or dictated them.
- **The game is coded by the AI.** Claude wrote the code in [game/](game/), its first numbers, and its words (the questions, news, traditions, achievements and endings), from the white paper. They are proposals until Deovandski rules on them.
- **No AI-generated images.** The world map is Deovandski's own. The game's small buildings, pins and icon are shapes drawn by code the AI wrote, and stand in until he decides on the art.
- **The sound effects are made by the AI, in code.** Claude wrote the program that makes them ([tools/sounds.ts](tools/sounds.ts)); no recordings and no AI sound generator were used. The music will be Deovandski's.
- **Some things are AI-written, and they're labeled.** The website's code and its own text (menus, buttons, help), the build and translation tools, and the docs. _(List anything else.)_
- **The translations are AI-written, and every translated page says so.** The website is offered in Chinese, Japanese, Portuguese, Spanish, Arabic, Korean, Malay, Thai, German, Vietnamese, Italian, French, Hindi and Indonesian. Claude translated the English ahead of time (not machine translation on the fly), following the author's rules: names are written by sound, never translated. The game is ready for the same languages but isn't translated yet; when it is, its Settings say so. Each translated page carries a banner saying it was AI-translated from the original, with a link to the English. English is the source; if a translation and the English disagree, the English wins.
- **A human decides.** Deovandski directs the work, sets the rules and chooses what gets committed.

## Attribution statement
Modeled on the questions in IBM's [AI Attribution Toolkit](https://www.research.ibm.com/blog/AI-attribution-toolkit) (what AI was used, what it contributed, how much humans shaped it, and who is accountable):

> **AI system:** Claude, a large language model by Anthropic, used as an assistant with access to the repository files (_month year_).
> **Human contribution:** _(the originals, the concept, the rules, review and approval of every commit)_.
> **AI contribution:** _(e.g. designing and coding the website and its tools; translating the website; writing the docs)_.
> **Human modification:** Deovandski reviews and requests changes.
> **Accountability:** Deovandski Skibinski Junior.

## File by file

| Path | Where it comes from | What the AI did |
|---|---|---|
| [docs/white-paper/](docs/white-paper) | Deovandski's concept, decisions and messages; the World Lore of [HusbandOutWorld](https://github.com/Deovandski/HusbandOutWorld). | Researched and written by the AI, proposals included. The [research note in his own words](docs/white-paper/research/2026-12-24-direction-in-his-own-words.md) is his text, with headings by the AI. |
| [game/](game) | The white paper, the World Lore's numbers and Sinoi the Fisherman's structure. The map, zones, faction history and city layouts are gathered from Deovandski's other repositories and not kept here. | Code, first numbers and texts written by the AI. The isometric buildings and the icon are drawn in code by the AI, and the sound effects are made in code by it. The fonts are Alegreya, Alegreya Sans and Noto Sans (SIL Open Font License); the AI wrote the program that cuts Noto Sans to the letters the game needs ([tools/game_fonts.py](tools/game_fonts.py)). |
| [src/](src) | _(the author's content and design choices)_ | Designed and coded the layout, components, pages, the Settings menu (Language, Text size) and the styles. The site's own interface text is AI-written. |
| [tools/](tools) | `i18n.ts` is a TypeScript port of [HusbandOutWorld's](https://github.com/Deovandski/HusbandOutWorld) `tools/i18n.py`. `game_fonts.py` is adapted from Sinoi the Fisherman's. | Written by the AI. |
| [assets/](assets) | The template's README banner, supplied by Deovandski (not used here yet). | Converted from PNG to JPEG by the AI (same size, metadata removed); the picture is unchanged. |
| [public/icons/](public/icons) | Placeholders rendered from `public/icon.svg`. | Converted to app icons by the AI. Replace them with the project's own. |
| [public/link-preview.jpg](public/link-preview.jpg) | A placeholder made from `public/icon.svg` with `tools/link-preview.html`. | Laid out by the AI in HTML and CSS. Replace it with the project's own. |
| [content/i18n](content/i18n) | The website's English. | **Translated by the AI**, segment by segment. Name spellings in each `glossary.json` follow the author's rule (by sound, never translated) and match HusbandOutWorld's. |
| [.github/](.github) | The workflows of Deovandski's other repositories. | Written by the AI. |
| [README.md](README.md), [CLAUDE.md](CLAUDE.md), [docs/](docs), [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md), this page | Patterns from Deovandski's other repositories. | Written by the AI, from [Deovandski-repo-template](https://github.com/Deovandski/Deovandski-repo-template). |

## Contributing
PRs are welcome, with or without AI help. If you used AI for a contribution, say so in the PR description and add a line to the table above.

Every issue, pull request or suggested code from anyone other than Deovandski is flagged (the `needs-deo-interview` label) for him to talk with you first. Nobody, human or agent, runs its code until he has reviewed and approved it.

© Deovandski Skibinski Junior.
