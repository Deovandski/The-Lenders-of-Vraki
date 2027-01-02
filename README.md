# The Lenders of Vraki

[![Group](https://raw.githubusercontent.com/Deovandski/The-Lenders-of-Vraki/badges/group.svg)](https://github.com/Deovandski/Repo-Badges#who-uses-it) [![Tests](https://raw.githubusercontent.com/Deovandski/The-Lenders-of-Vraki/badges/tests.svg)](https://github.com/Deovandski/The-Lenders-of-Vraki/actions/workflows/ci.yml) [![TypeScript coverage](https://raw.githubusercontent.com/Deovandski/The-Lenders-of-Vraki/badges/coverage.svg)](https://github.com/Deovandski/The-Lenders-of-Vraki/actions/workflows/ci.yml)

An idle game about lending money across seven centuries of the [#HusbandOutWorld](https://www.husbandoutworld.com/) world. You run a guild of lenders from 700 to 1390 A.G.: lend fairly and grow slowly, or pile on the debt and draw ire, while factions rise and fall around you and Forway wants its share. It has an ending, and you can lose.

<p>
  <img src="docs/images/game-map.jpg" width="240" alt="The world map on a phone: lending offices as pins, with how many loans are ready and how many are late">
  <img src="docs/images/game-town.jpg" width="240" alt="Freeish, drawn from its real layout, with one shop per borrower and a late loan to deal with">
  <img src="docs/images/game-council.jpg" width="240" alt="A council, every five years: Forway's bill and one bigger question">
</p>

## The game

An early version is in [game/](game/), built in Godot. You can play all of it, from the first loan in 700 to the ending in 1390. The numbers, the town pictures and many of the words are first drafts that Deovandski hasn't ruled on ([what's proposed](docs/white-paper/10-open-questions.md)).

To run it on your computer (Node 22 or newer):

```
npm ci
node tools/godot.ts        # Godot, checked against its checksum
node tools/world.ts        # the map, zones, factions and town pictures, from the series' repositories
~/godot/godot --path game
```

`npm run game:test` runs its tests, and `npm run game:web` exports it for the browser. How it's put together is in [chapter 15](docs/white-paper/15-technical-architecture.md).

## The white paper

The foundation is the **[white paper](docs/white-paper/README.md)**:

- [What's decided and what's proposed](docs/white-paper/README.md)
- [The design direction](docs/white-paper/02-design-direction.md)
- [What's still open](docs/white-paper/10-open-questions.md)
- [Every idea so far, kept or cut, and why](docs/white-paper/05-ideas-log.md)

It contains spoilers for the series.

## The website

It's at **https://lenders.husbandoutworld.com/**, with the game to play in the browser. The code comes from [Deovandski-repo-template](https://github.com/Deovandski/Deovandski-repo-template) and the look from [Sinoi the Fisherman](https://github.com/Deovandski/Sinoi-the-fisherman). `npm ci`, `npm run build`, then `npm run preview` shows it on your computer; the rules are in [CLAUDE.md](CLAUDE.md).

## Disclosure

The concept and the world are Deovandski's. The white paper was researched and written with Claude (Anthropic) under his direction; see [AI-DISCLOSURE.md](AI-DISCLOSURE.md).

## License

[MIT](LICENSE) © 2026 Deovandski Skibinski Junior, for the code. The game's letters are [Alegreya and Alegreya Sans](game/assets/fonts/OFL.txt) by Juan Pablo del Peral, and Noto Sans for Chinese, Japanese, Korean, Arabic, Thai and Hindi, all under the SIL Open Font License. The #HusbandOutWorld series, its world and its lore are not covered; see the end of [LICENSE](LICENSE).
