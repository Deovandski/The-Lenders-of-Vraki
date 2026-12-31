// Takes the website's pictures of the game again: src/assets/screens/, eight screens on a phone (720 x 1560).
//
//   npm run site:screens
//
// Run it when a screen has changed a lot, look at every picture, and check that its words in src/pages/index.astro are
// still true. The house in them is always the same one (game/tests/website_shots.gd). Needs Godot (node tools/godot.ts),
// the world (node tools/world.ts) and, on a computer without a screen, xvfb-run.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const GAME = path.join(ROOT, 'game'), OUT = path.join(ROOT, 'src', 'assets', 'screens');
const GODOT = process.env.GODOT ?? path.join(os.homedir(), 'godot', 'godot');
const WANTED = ['council', 'factions', 'forway', 'house', 'late', 'map', 'over', 'town'];

if (!fs.existsSync(path.join(GAME, 'world', 'world.json'))) throw new Error('No world yet. Run: node tools/world.ts');
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'screens-'));
execFileSync(GODOT, ['--headless', '--path', GAME, '--import'], { stdio: 'ignore' });
const run = [GODOT, '--path', GAME, 'res://tests/website_shots.tscn', '--resolution', '720x1560', '--fixed-fps', '60', '--', dir];
const screen = process.platform !== 'linux' || process.env.DISPLAY || process.env.WAYLAND_DISPLAY;
const [program, ...args] = screen ? run : ['xvfb-run', '-a', '-s', '-screen 0 1600x1600x24', ...run];
execFileSync(program, args, { stdio: ['ignore', 'pipe', 'inherit'], timeout: 10 * 60_000 });
for (const id of WANTED) {
  const file = path.join(dir, `site-${id}.png`);
  if (!fs.existsSync(file)) throw new Error(`Godot took no picture of "${id}"`);
  const { size } = await sharp(file).webp({ quality: 84 }).toFile(path.join(OUT, `${id}.webp`));
  console.log(`${id.padEnd(9)} ${(size / 1000).toFixed(0)} KB`);
}
fs.rmSync(dir, { recursive: true });
