// Exports the game for the browser into the built site, at /play/.
//
//   node tools/web-game.ts              into _site/play/, after npm run build
//   node tools/web-game.ts build/web    somewhere else, to try it (serve the folder with any web server)
//
// It runs after npm run build and not before: everything in public/ is copied once per language (15 of them), and the
// game is about 40 MB. Needs Godot with its web templates (node tools/godot.ts --templates web) and the world
// (node tools/world.ts).
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const GODOT = process.env.GODOT ?? path.join(os.homedir(), 'godot', 'godot');
const out = path.resolve(ROOT, process.argv[2] ?? '_site/play');
const game = path.join(ROOT, 'game');

if (!fs.existsSync(path.join(game, 'world', 'world.json'))) throw new Error('No world yet. Run: node tools/world.ts');
fs.mkdirSync(out, { recursive: true });
const godot = (...args: string[]): string => execFileSync(GODOT, ['--headless', '--path', game, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'] });
godot('--import');
godot('--export-release', 'Web', path.join(out, 'index.html'));

// Godot can say it's done and still have skipped a file.
for (const file of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  const size = fs.statSync(path.join(out, file), { throwIfNoEntry: false })?.size ?? 0;
  if (size < 1000) throw new Error(`The export has no ${file}`);
  console.log(`${file.padEnd(12)} ${(size / 1e6).toFixed(1)} MB`);
}

// The letters of Chinese, Japanese, Korean, Arabic, Thai and Hindi stay out of the game's own download (export_presets.cfg
// leaves them out). Each is a file next to it, fetched when somebody picks that language (scripts/autoload/language.gd).
const letters = path.join(out, 'fonts');
fs.mkdirSync(letters, { recursive: true });
for (const file of fs.readdirSync(path.join(game, 'assets', 'fonts')).filter((f) => /^noto_sans_\w+\.ttf$/.test(f))) {
  fs.copyFileSync(path.join(game, 'assets', 'fonts', file), path.join(letters, file));
  console.log(`fonts/${file} ${(fs.statSync(path.join(letters, file)).size / 1e3).toFixed(0)} KB`);
}

// So do the pictures of the towns (3.4 MB): each is fetched when somebody comes close enough to see it
// (scripts/map/town_layer.gd).
const from = path.join(game, 'world', 'towns');
const towns = path.join(out, 'towns');
fs.mkdirSync(towns, { recursive: true });
let bytes = 0;
const pictures = fs.readdirSync(from).filter((f) => f.endsWith('.png'));
for (const file of pictures) {
  fs.copyFileSync(path.join(from, file), path.join(towns, file));
  bytes += fs.statSync(path.join(towns, file)).size;
}
if (!pictures.length) throw new Error('No pictures of the towns. Run: node tools/world.ts');
console.log(`towns/ ${pictures.length} pictures, ${(bytes / 1e6).toFixed(1)} MB`);

// And the map in its other seasons (2 MB): fetched when a season comes (scripts/map/season_map.gd).
const seasons = path.join(game, 'world', 'seasons');
if (fs.existsSync(seasons)) {
  fs.mkdirSync(path.join(out, 'seasons'), { recursive: true });
  for (const file of fs.readdirSync(seasons).filter((f) => f.endsWith('.webp'))) {
    fs.copyFileSync(path.join(seasons, file), path.join(out, 'seasons', file));
    console.log(`seasons/${file} ${(fs.statSync(path.join(seasons, file)).size / 1e3).toFixed(0)} KB`);
  }
}

// The people of each region, 2 MB each, are fetched when the first office opens there (scripts/autoload/people_files.gd).
// Without the .gz in their names, so no server unpacks them on the way.
const people = path.join(out, 'people');
fs.mkdirSync(people, { recursive: true });
for (const file of fs.readdirSync(path.join(game, 'world', 'people'))) {
  const to = path.join(people, file.replace(/\.gz$/, ''));
  fs.copyFileSync(path.join(game, 'world', 'people', file), to);
  console.log(`people/${path.basename(to)} ${(fs.statSync(to).size / 1e6).toFixed(1)} MB`);
}
console.log(`The game is in ${path.relative(ROOT, out)}/`);
