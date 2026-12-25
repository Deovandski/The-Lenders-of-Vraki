# Which engine: Godot against the others (December 25, 2026)

Research by Deovandski and Claude. It answers [question 5](../10-open-questions.md), which stays open until Deovandski rules on it.

> Also, in regards to it being on Godot, that was my default choice because of the pipeline that we currently have, But do some additional research. And see if another game engine makes more sense for what we're trying to do. But from what I can tell, it seems that we can achieve what we want through this engine

## The answer

**Stay with Godot (proposed).** It reaches every place the game has to run, it's free, and the game already runs in it. Its one real weakness is a heavy first download in the browser. That can be worked on without changing engines.

If this game stood alone and nothing were built yet, a web framework such as Phaser would be the strongest rival, because the browser comes first.

## What the game needs from an engine

- **Browser and phone first, then Steam with achievements** (decided, [02](../02-design-direction.md)). Steam Deck is nice to have.
- **2D only:** a map, small drawn towns, and many panels of text and buttons.
- **15 languages,** with Arabic, Thai and Hindi among them.
- **Builds without anyone pressing buttons,** because the website exports the game on every merge.
- **No ads and no purchases,** so an engine that costs money has little to be paid from.

## The engines compared

| Engine | Browser | Phones | Steam | Cost | What moving would take |
| --- | --- | --- | --- | --- | --- |
| **Godot** 4.7 (now) | Yes. Heavy first download | Yes | Yes, with the [GodotSteam](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/) add-on (free, updated this month) | Free | Nothing |
| **Phaser** 4 (web framework) | The best fit. The framework is [345 KB compressed](https://github.com/phaserjs/phaser) | Wrapped with [Capacitor](https://www.capacitorjs.com/docs/guides/games) | Wrapped with [Electron or similar](https://www.summerengine.com/make-great-games/threejs-game-on-steam), achievements through steamworks.js | Free | A full rewrite, and two wrappers to look after |
| **Defold** | Very small: [0.83 MB for an empty project, against 6.68 MB for Godot](https://defold.com/product) (Defold's own figures) | Yes, also very small | With an add-on | Free | A full rewrite in Lua |
| **Unity** 6 | Yes. Also [one big file that must load first](https://poki.com/blog/building-web-browser-games-2026) | Yes | Yes, with an [add-on](https://steamworks.github.io) | [Free under $200,000 a year](https://support.unity.com/hc/en-us/articles/30322080156692), then [from $2,310 a year](https://unity.com/en/products/pricing-updates) | A full rewrite in C# |
| **GameMaker** | Yes | Yes | Yes, with [its maker's add-on](https://github.com/YoYoGames/GMEXT-Steamworks/wiki/guides) | [$99.99 once to sell a game](https://www.gamemaker.io/de/get). Its new version is [free from January 2027, still in beta](https://www.gamingonlinux.com/2026/10/gamemaker-announce-their-next-gen-runtime-gmrt-will-be-free-for-commercial-use/) | A full rewrite in its own language |

## Why not switch

- **Nothing is gained that players would notice,** except a faster first load with Phaser or Defold.
- **All of the game's code would be written again:** about 6,000 lines of rules and screens, and the tests that play 690 years. The data, the words and the translations could come along.
- **The shared work with Sinoi the Fisherman would stop.** The font cutter, the touch scrolling and the screen fitting came from there, and both games use the same Godot download check. Its Android and Steam Deck builds are the next things to reuse.
- **Unity and GameMaker have changed their terms before.** Unity announced a fee per install and [cancelled it in 2024](https://unity.com/blog/unity-is-canceling-the-runtime-fee). Godot is open source, so nobody can do that to it.

## Godot's weak spots, honestly

- **The first download is about 13 MB.** Measured on today's build with gzip: 10.1 MB of engine and 2.8 MB of game. Godot's documentation says [GitHub Pages compresses files this way](https://docs.godotengine.org/fr/4.5/_sources/tutorials/export/exporting_for_web.rst.txt); the live page wasn't measured. The browser game site Poki says each extra megabyte [loses "a couple percent of players"](https://poki.com/blog/building-web-browser-games-2026).
- **iPhones are the shaky part.**
  - Godot's documentation says [Safari has several WebGL problems that other browsers don't](https://docs.godotengine.org/fr/4.5/_sources/tutorials/export/exporting_for_web.rst.txt). It also says the export without threads, which is the one we use, works very well on iOS.
  - A player with [iOS 15 couldn't open a Godot 4.7 game at all](https://forum.godotengine.org/t/html5-export-doesnt-work-on-ios-15-8/142529).
  - A [crash caused by sound](https://forum.godotengine.org/t/game-crashes-randomly-on-ios-devices-html-export/114043) was fixed in Godot 4.5.
- **A hidden browser tab pauses the game.** Ours already plays the missed days when the tab comes back.

## What to do about them (proposed)

1. **Build a smaller engine for the browser,** without 3D and the other parts the game never uses. One developer [went from 40 MB to 20 MB, and 4 MB compressed](https://forum.godotengine.org/t/wasm-de-compression-is-this-really-working-or-am-i-getting-it-wrong/71728), with stronger compression than GitHub Pages has. Ours must keep the part that shapes Arabic, Thai and Hindi letters, so expect less. It also adds an engine build to maintain.
2. **Try `/play/` on a real iPhone** before calling the browser version finished.

## What would change the answer

- Players leave at the loading screen, and a smaller engine doesn't fix it.
- iPhone browsers matter a lot, and the game doesn't run well there.
- Steam and the phone stores are dropped. Then the browser is all that counts, and Phaser wins.

## How sure this is

Prices, sizes and versions were read on December 25, 2026. Claude built and measured only our Godot game, and didn't build it in the other engines. The forum posts are single reports. The Steam page for web games is by a company that sells its own engine. The Steam add-ons for Unity and GameMaker were found, not tried.
