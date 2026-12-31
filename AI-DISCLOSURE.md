# AI Disclosure

This repository was built with an AI assistant, **Claude** (by Anthropic), working from Deovandski's originals and direction. This page says plainly which parts are human work, which parts the AI wrote, and how the two fit together. Keep it up to date as the project grows.

## The short version
- **The game's idea and the world it lives in are human-made.** They are Deovandski Skibinski Junior's: the concept, every decision marked "decided" in the [white paper](docs/white-paper/README.md), and the #HusbandOutWorld series with its World Lore.
- **The white paper is written by the AI, from his direction.** Claude did the research on other games, drafted the proposals (backers, bonuses, endings, faction dates, new factions) and wrote the chapters. Proposals are marked as such until he rules on them. His own words are quoted as he wrote or dictated them.
- **The game is coded by the AI.** Claude wrote the code in [game/](game/), its first numbers, and its words (the rival sharks, the questions, news, traditions, achievements and endings), from the white paper. They are proposals until Deovandski rules on them.
- **No AI-generated images.** The world map is the series' own, drawn by Mitsukiven and Feiourm. The game's small buildings, pins and icon are shapes drawn by code the AI wrote, and stand in until he decides on the art. The night town on the website and the main menu, and its title, are drawn the same way ([tools/hero_art.py](tools/hero_art.py)); he approved that picture.
- **The world map was drawn by people, and its seasons were made with AI.** Mitsukiven and Feiourm drew the original world map of the series. On top of it, AI was used to change the map's own layers, so that it has a spring, a fall, a winter and snowy days, and above all to turn one season into the next. No image model was used, and the original map is unchanged. How and why is in [The Writers' Room](https://www.husbandoutworld.com/writers-room/#seasons).
- **The sound effects are made by the AI, in code.** Claude wrote the program that makes them ([tools/sounds.ts](tools/sounds.ts)); no recordings and no AI sound generator were used. The music will be Deovandski's.
- **Some things are AI-written, and they're labeled.** The website's code and its own text (menus, buttons, help), its terms of service and privacy policy, the build and translation tools, and the docs.
- **The translations are AI-written, and every translated page says so.** The website is offered in Chinese, Japanese, Portuguese, Spanish, Arabic, Korean, Malay, Thai, German, Vietnamese, Italian, French, Hindi and Indonesian. Claude translated the English ahead of time (not machine translation on the fly), following the author's rules: names are written by sound, never translated. The game is translated into the same languages the same way, and its Settings say so. Each translated page carries a banner saying it was AI-translated from the original, with a link to the English. English is the source; if a translation and the English disagree, the English wins.
- **A human decides.** Deovandski directs the work, sets the rules and chooses what gets committed.

## Attribution statement
Modeled on the questions in IBM's [AI Attribution Toolkit](https://www.research.ibm.com/blog/AI-attribution-toolkit) (what AI was used, what it contributed, how much humans shaped it, and who is accountable):

> **AI system:** Claude, a large language model by Anthropic, used as an assistant with access to the repository files (December 2026).
> **Human contribution:** the series and its World Lore, the game's concept, every decision marked "decided", the rules, and review of every pull request.
> **AI contribution:** the white paper's research and drafts; coding the game, the website and their tools; the stand-in art and the sound effects, made in code; the translations; the docs.
> **Human modification:** Deovandski reviews and requests changes.
> **Accountability:** Deovandski Skibinski Junior.

## File by file

| Path | Where it comes from | What the AI did |
|---|---|---|
| [docs/white-paper/](docs/white-paper) | Deovandski's concept, decisions and messages; the World Lore of [HusbandOutWorld](https://github.com/Deovandski/HusbandOutWorld). | Researched and written by the AI, proposals included. The [research note in his own words](docs/white-paper/research/2026-12-24-direction-in-his-own-words.md) is his text, with headings by the AI. |
| [game/](game) | The white paper, the World Lore's numbers and Sinoi the Fisherman's structure. The map and its seasons, the zones, the faction history, the towns' pictures, the weather and the people of Vraki are gathered from Deovandski's other repositories and not kept here. | Code, first numbers and texts written by the AI. The office, the shops, the rival sharks' portraits ([tools/shark_portraits.py](tools/shark_portraits.py)) and the icon are drawn in code by the AI (the towns' pictures and the people's faces are Vraki Atlas's, where a program written by the AI draws them), and the sound effects are made in code by it. The fonts are Alegreya, Alegreya Sans and Noto Sans (SIL Open Font License); the AI wrote the program that cuts Noto Sans to the letters the game needs ([tools/game_fonts.py](tools/game_fonts.py)). |
| [src/](src) | Deovandski's direction, and the layout of Sinoi the Fisherman's website. | Designed and coded the layout, components, pages, the Settings menu (Language, Text size) and the styles. The site's text is AI-written, except the support note, which is Sinoi's. `src/assets/hero/` is drawn in code by the AI (the title in the series' own type), and `src/assets/screens/` are screenshots of the game. |
| [tools/](tools) | `i18n.ts` is a TypeScript port of [HusbandOutWorld's](https://github.com/Deovandski/HusbandOutWorld) `tools/i18n.py`. `game_fonts.py` is adapted from Sinoi the Fisherman's. | Written by the AI. |
| [assets/](assets) | The template's README banner, supplied by Deovandski (not used here yet). | Converted from PNG to JPEG by the AI (same size, metadata removed); the picture is unchanged. |
| [public/icons/](public/icons) | Rendered from `public/icon.svg`, a copy of the game's icon. | The icon is drawn in code by the AI, and stands in until Deovandski decides on the art. |
| [public/link-preview.jpg](public/link-preview.jpg) | The website's night town and title, from [tools/hero_art.py](tools/hero_art.py). | Drawn in code by the AI. |
| [game/i18n](game/i18n) | The game's English. Place names are spelled as in Vraki Atlas's glossaries. | **Translated by the AI**, text by text. |
| [content/i18n](content/i18n) | The website's English. | **Translated by the AI**, segment by segment. The rules and the spelling of names are [Vraki Atlas's](https://atlas.husbandoutworld.com/translations/), shared by all of Deovandski's #HusbandOutWorld projects. |
| [.github/](.github) | The workflows of Deovandski's other repositories. | Written by the AI. |
| [README.md](README.md), [CLAUDE.md](CLAUDE.md), [docs/](docs), [PRIVACY.md](PRIVACY.md), [TERMS.md](TERMS.md), [SECURITY.md](SECURITY.md), this page | Patterns from Deovandski's other repositories. | Written by the AI, from [Deovandski-repo-template](https://github.com/Deovandski/Deovandski-repo-template). |

## Contributing
PRs are welcome, with or without AI help. If you used AI for a contribution, say so in the PR description and add a line to the table above.

Every issue, pull request or suggested code from anyone other than Deovandski is flagged (the `needs-deo-interview` label) for him to talk with you first. Nobody, human or agent, runs its code until he has reviewed and approved it.

© Deovandski Skibinski Junior.
