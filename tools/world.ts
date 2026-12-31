// Gathers the world the game is played on into game/world/ (never committed). Run it before opening or exporting the
// game; CI and the Website workflow do.
//
//   node tools/world.ts                             the newest commits on GitHub
//   node tools/world.ts --lore ../HusbandOutWorld   a clone on this computer, as it is right now
//   node tools/world.ts --atlas ../vraki-atlas      the same for the map's data, the faction history, the people and the names
//
// This repository never keeps a second copy of the map, the zones or the city layouts (CLAUDE.md, "The white paper"),
// so a border, a town or a layout that Deovandski changes is in the game at its next build:
//   map.webp       the map's picture without names, from HusbandOutWorld (the original in Legacy/ is only read)
//   zones.png      which zone each spot is in: the grey of a pixel is the zone's place in world.json's list, plus one
//   world.json     the zones, the towns (cities and villages) and the roads, cut down to what the game reads, from
//                  vraki-atlas's world/, the one home of the map's data (HusbandOutWorld's content/ has a copy)
//   calendar.json  the months and their days, from vraki-atlas's world/calendar.json
//   balls.json     what each ball is worth, from vraki-atlas's world/travel.json
//   factions.json  who holds which ground and when, and what happened, from vraki-atlas's drafts/factions.json
//   people/        the people of each region from vraki-atlas's people/made/, unchanged, and people.json: the words in them
//                  that the game shows (trades, traits, vices), once for all four
//   trade.json     what the regions trade and who has the comparative advantage in it, from vraki-atlas's
//                  trade/trade.json. Without that file there, the game has no market
//   adventurers.json  what is true about adventurers in every game (ranks, quests, notices), from vraki-atlas's
//                  people/adventurers.json. Without that file there, nobody in the game asks for an adventurer's loan
//   faces.vpfc.gz  the parts of the people's faces, from vraki-atlas's people/, unchanged, and faces-check.json and faces-check-citizens.json: some
//                  finished ones for game/tests/test_faces.gd. Without them nobody has a face
//   backers.json   data/backers.json of this repository, unchanged
//   towns/         each town's picture from above, for the map's closest zooms, from HusbandOutWorld's content/city-views/
//                  (tools/town-views.ts works out where they lie; world.json's `views` says it)
//   seasons/       the world map in spring, fall and winter, which tree turns when, and the steps, from HusbandOutWorld's
//                  content/seasons/, unchanged. Without them the map stays in summer
//   weather/       the weather of every day and the light way to show it, from vraki-atlas's weather/, unchanged. Without
//                  light.json there, the game has no weather
//   names.json     how each language spells the names the game shows, from vraki-atlas's translations/
//   index.json     which commits all of it came from
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';
import sharp from 'sharp';
import { speller, type Glossary, type Rules } from './translation-rules.ts';
import { townPicture, WANTED, type Layout, type TownPicture } from './town-views.ts';

type Point = [number, number];
interface Zone { id: string; name: string; region: string; kind: string; economy: string[]; label: Point; shapes: Point[][]; nature: number; bandits: number }
interface Levels { nature?: number; bandits?: number }
interface Place { id: string; name: string; kind: string; x: number; y: number; pop?: number; ruins?: boolean }
interface Hold { faction: string; ground: string; years: Point[] }
interface FactionEvent { faction: string; year: number | null; basis: string; text: string }

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const OUT = path.join(ROOT, 'game', 'world');
const LORE = 'Deovandski/HusbandOutWorld', ATLAS = 'Deovandski/vraki-atlas';
/** One pixel of zones.png is this many of the map's. */
const ZONE_STEP = 4;
/** How near salt water a town has to be, in the map's pixels, to count as on the coast. */
const COAST = 45;

const args = process.argv.slice(2);
const value = (name: string): string | undefined => (args.includes(name) ? args[args.indexOf(name) + 1] : undefined);
const git = (...words: string[]): string => execFileSync('git', words, { encoding: 'utf8' }).trim();

export interface Source { commit: string; read: (file: string) => Buffer; has: (file: string) => boolean; done: () => void }

/** A repository's files: a clone on this computer, or a small clone of the newest commit with only the wanted files. One
 *  clone and not a download per file: a hundred downloads in a row made GitHub answer "429 Too Many Requests". */
function source(repo: string, local: string | undefined, wanted: string[]): Source {
  const dir = local ?? fs.mkdtempSync(path.join(os.tmpdir(), `${path.basename(repo)}-`));
  if (!local) {
    git('clone', '-q', '--depth', '1', '--filter=blob:none', '--sparse', `https://github.com/${repo}`, dir);
    git('-C', dir, 'sparse-checkout', 'set', '--no-cone', ...wanted);
  }
  const has = (file: string): boolean => fs.existsSync(path.join(dir, file));
  return {
    commit: git('-C', dir, 'rev-parse', 'HEAD'),
    has,
    // A file that isn't in the small clone is fetched by itself.
    read: (file) => (has(file) || local ? fs.readFileSync(path.join(dir, file)) : execFileSync('git', ['-C', dir, 'show', `HEAD:${file}`], { maxBuffer: 1 << 28 })),
    done: () => { if (!local) fs.rmSync(dir, { recursive: true, force: true }); },
  };
}

/** Is the point inside the rings (the outline, then its holes and other pieces)? */
function inside([x, y]: Point, rings: Point[][]): boolean {
  let hit = false;
  for (const ring of rings) {
    for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      const [ax, ay] = ring[i], [bx, by] = ring[j];
      if (ay > y !== by > y && x < ((bx - ax) * (y - ay)) / (by - ay) + ax) hit = !hit;
    }
  }
  return hit;
}

/** Every zone painted into one small grey picture, row by row. */
function paintZones(zones: Zone[], width: number, height: number): Buffer {
  const out = Buffer.alloc(width * height);
  zones.forEach((zone, n) => {
    for (let row = 0; row < height; row++) {
      const y = (row + 0.5) * ZONE_STEP, cuts: number[] = [];
      for (const ring of zone.shapes) {
        for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
          const [ax, ay] = ring[i], [bx, by] = ring[j];
          if (ay > y !== by > y) cuts.push(((bx - ax) * (y - ay)) / (by - ay) + ax);
        }
      }
      cuts.sort((a, b) => a - b);
      for (let i = 0; i + 1 < cuts.length; i += 2) {
        const from = Math.max(0, Math.ceil(cuts[i] / ZONE_STEP - 0.5)), to = Math.min(width - 1, Math.floor(cuts[i + 1] / ZONE_STEP - 0.5));
        for (let col = from; col <= to; col++) out[row * width + col] = n + 1;
      }
    }
  });
  return out;
}

const lore = source(LORE, value('--lore'), ['/content/city-views/layouts/', '/content/seasons/', ...WANTED]);
const atlas = source(ATLAS, value('--atlas'), ['/world/world-map.json', '/world/zones.json', '/world/calendar.json', '/world/travel.json', '/drafts/factions.json', '/people/made/', '/people/adventurers.json', '/shops/shops.json', '/trade/trade.json', '/people/faces.vpfc.gz', '/people/faces-check.json', '/people/faces-check-citizens.json', '/weather/', '/translations/rules.json', '/translations/glossary/']);
const mapFile = atlas.read('world/world-map.json'), zonesFile = atlas.read('world/zones.json');
const map = JSON.parse(mapFile.toString('utf8')) as { size: Point; scale: { km_per_px: number }; pictures: { plain: string }; places: Place[]; circles: { id: number; x: number; y: number }[]; danger: { places: Record<string, Levels>; circles: Record<string, Levels> }; routes: { from: string; to: string; ids: number[] }[]; economy: { id: string; name: string; color: string }[] };
const zones = (JSON.parse(zonesFile.toString('utf8')) as { zones: Zone[] }).zones;
if (zones.length > 60) throw new Error(`${zones.length} zones: the map's shader (game/shaders/zones.gdshader) has room for 60`);

fs.rmSync(OUT, { recursive: true, force: true });
fs.mkdirSync(OUT, { recursive: true });

// Towns: the cities and villages, each with its zone and whether the sea is close.
const [w, h] = map.size;
const gridW = Math.round(w / ZONE_STEP), gridH = Math.round(h / ZONE_STEP);
const grid = paintZones(zones, gridW, gridH);
const salt = new Set(zones.flatMap((z, i) => (z.kind === 'salt' ? [i + 1] : [])));
function coast(x: number, y: number): boolean {
  const r = Math.ceil(COAST / ZONE_STEP), cx = Math.floor(x / ZONE_STEP), cy = Math.floor(y / ZONE_STEP);
  for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
    const px = cx + dx, py = cy + dy;
    if (dx * dx + dy * dy <= r * r && px >= 0 && py >= 0 && px < gridW && py < gridH && salt.has(grid[py * gridW + px])) return true;
  }
  return false;
}
const towns = map.places.filter((p) => p.kind === 'city' || p.kind === 'village').map((p) => {
  const zone = zones.find((z) => inside([p.x, p.y], z.shapes));
  if (!zone) console.warn(`::warning::${p.id} (${p.x}, ${p.y}) is in no zone.`);
  return { id: p.id, name: p.name, kind: p.kind, x: p.x, y: p.y, pop: p.pop ?? 0, ruins: p.ruins ?? false, zone: zone?.id ?? '', economy: zone?.economy ?? [], coast: coast(p.x, p.y) };
}).sort((a, b) => a.id.localeCompare(b.id));

/** How dangerous a spot is, 0 to 3: the worse of its bandits and its nature. What a circle or a town says itself goes
 *  before what its zone says. */
function danger([x, y]: Point, own: Levels = {}): number {
  const zone = zones.find((z) => inside([x, y], z.shapes));
  return Math.max(own.nature ?? zone?.nature ?? 0, own.bandits ?? zone?.bandits ?? 0);
}
const circles = new Map(map.circles.map((c) => [c.id, [c.x, c.y] as Point]));
const circleAt = new Map([...circles].map(([id, p]) => [p, id]));
const at = new Map(map.places.map((p) => [p.id, [p.x, p.y] as Point]));
const roads = map.routes.filter((r) => at.has(r.from) && at.has(r.to)).map((r) => {
  const [a, b] = [at.get(r.from)!, at.get(r.to)!];
  const between = r.ids.flatMap((id) => (circles.has(id) ? [circles.get(id)!] : []));
  const far = (p: Point | undefined, q: Point): number => (p ? Math.hypot(p[0] - q[0], p[1] - q[1]) : 0);
  if (far(between[0], a) > far(between.at(-1), a)) between.reverse();
  const level = (p: Point): number => danger(p, map.danger.circles[String(circleAt.get(p))]);
  return { from: r.from, to: r.to, points: [a, ...between, b], danger: [level(a), ...between.map(level), level(b)] };
});
const world = {
  size: map.size, km_per_px: map.scale.km_per_px, zone_step: ZONE_STEP,
  regions: map.economy,
  zones: zones.map((z) => ({ id: z.id, name: z.name, region: z.region, kind: z.kind, economy: z.economy, label: z.label, danger: Math.max(z.nature, z.bandits) })),
  towns, roads,
};
await sharp(grid, { raw: { width: gridW, height: gridH, channels: 1 } }).png().toFile(path.join(OUT, 'zones.png'));
await sharp(lore.read(map.pictures.plain)).flatten({ background: '#3f62a0' }).webp({ quality: 80 }).toFile(path.join(OUT, 'map.webp'));
/** Smaller copies of a picture, so it doesn't shimmer when it's zoomed out. Godot fills in the rest of the file. */
function smaller(file: string, params: string[], mipmaps = true): void {
  fs.writeFileSync(path.join(OUT, `${file}.import`), ['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', '', '[deps]', '', `source_file="res://world/${file}"`, '', '[params]', '', ...params, `mipmaps/generate=${mipmaps}`, ''].join('\n'));
}
smaller('map.webp', ['compress/mode=1', 'compress/lossy_quality=0.85']);

/** Copies what another repository made for every game: its data, its steps for Godot and their examples. False, with a
 *  warning, when it isn't all there yet. `formats`: the files whose format the game has to know. */
function shared(from: Source, folder: string, to: string, files: string[], formats: string[], without: string): boolean {
  const gone = files.filter((f) => !from.has(`${folder}/${f}`));
  if (gone.length) {
    console.warn(`::warning::${folder}/ has no ${gone.join(', ')} yet: ${without}`);
    return false;
  }
  for (const f of formats) {
    const { format } = JSON.parse(from.read(`${folder}/${f}`).toString('utf8')) as { format: number };
    if (format !== 1) throw new Error(`${folder}/${f} is format ${format}, and game/scripts/map/skies.gd reads format 1`);
  }
  fs.mkdirSync(path.join(OUT, to));
  for (const f of files) fs.writeFileSync(path.join(OUT, to, f), from.read(`${folder}/${f}`));
  return true;
}

// The seasons of the map. Its snow stays out: only the weather brings snow, and here the weather isn't on the world map.
const SEASONS = ['spring.webp', 'fall.webp', 'winter.webp'];
if (shared(lore, 'content/seasons', 'seasons', [...SEASONS, 'turn.webp', 'seasons.json', 'greens.json', 'examples.json', 'seasons.gd', 'season_map.gdshader'], ['seasons.json'], 'the map stays in summer.')) {
  for (const f of SEASONS) smaller(`seasons/${f}`, ['compress/mode=1', 'compress/lossy_quality=0.85']);
  // Every pixel of this one is a number, so nothing may smooth or squeeze it.
  smaller('seasons/turn.webp', ['compress/mode=0', 'process/fix_alpha_border=false'], false);
}

// The calendar and the money, which every game shares. A house counts its days and its Pearls by them, so a year that isn't
// 365 days, or a ball the game has no colour and no word for, stops here.
interface Calendar { format: number; months: { name: string; season: string; days: number }[] }
interface Ball { id: string; pearls: number }
const calendar = JSON.parse(atlas.read('world/calendar.json').toString('utf8')) as Calendar;
if (calendar.format !== 1) throw new Error(`vraki-atlas's world/calendar.json is format ${calendar.format}, and scripts/sim/vraki_date.gd reads format 1`);
const year = calendar.months.reduce((days, m) => days + m.days, 0);
if (year !== 365) throw new Error(`vraki-atlas's year has ${year} days, and the game and its saves count 365`);
fs.writeFileSync(path.join(OUT, 'calendar.json'), JSON.stringify({ months: calendar.months.map(({ name, season, days }) => ({ name, season, days })) }));
const balls = (JSON.parse(atlas.read('world/travel.json').toString('utf8')) as { balls: Ball[] }).balls.map(({ id, pearls }) => ({ id, pearls })).sort((a, b) => b.pearls - a.pearls);
if (balls.map((b) => b.id).join() !== 'sapphire,aquamarine,amethyst,pearl' || balls[3].pearls !== 1) throw new Error(`vraki-atlas's balls are ${balls.map((b) => `${b.id} ${b.pearls}`).join(', ')}, and scripts/sim/balls.gd knows a sapphire, an aquamarine, an amethyst and a pearl worth 1`);
fs.writeFileSync(path.join(OUT, 'balls.json'), JSON.stringify({ balls }));
// The weather, which every game shares.
shared(atlas, 'weather', 'weather', ['weather.json', 'weather.gd', 'light.json', 'light_weather.gd', 'examples.json'], ['light.json'], 'the game has no weather.');
// The faction history.
/** The history's notes to us ("The heist is written; the year is approved.") aren't news anyone in Vraki would tell. */
const spoken = (text: string): string => text.replace(/ [^.]*; the years? (?:is|are) approved\./g, '').replace(/ \(The notes [^)]*\)/g, '');
const factions = JSON.parse(atlas.read('drafts/factions.json').toString('utf8')) as { factions: { id: string; name: string; color: string; ruling: string; about: string }[]; holds: Hold[]; events: FactionEvent[]; world: { year: number; text: string }[] };
const kept = new Set(factions.factions.filter((f) => f.ruling === 'approved').map((f) => f.id));
fs.writeFileSync(path.join(OUT, 'factions.json'), JSON.stringify({
  factions: factions.factions.filter((f) => kept.has(f.id)).map(({ id, name, color, about }) => ({ id, name, color, about })),
  holds: factions.holds.filter((x) => kept.has(x.faction)).map(({ faction, ground, years }) => ({ faction, ground, years })),
  // What still waits for Deovandski's word stays out of the game.
  events: factions.events.filter((e) => e.year !== null && e.basis !== 'proposed' && kept.has(e.faction)).map(({ faction, year, text }) => ({ faction, year, text: spoken(text) })),
  world: factions.world.map(({ year, text }) => ({ year, text })),
}));
// The people (their README there says what's in a file). The game reads a region's file when its first office opens there.
interface Crowd { version: number; people: number; places: { id: string; in?: string }[]; trades: { name: string }[]; traits: string[]; vices: string[] }
const said = { trades: new Set<string>(), traits: new Set<string>(), vices: new Set<string>() }, housed = new Set<string>();
let everybody = 0;
fs.mkdirSync(path.join(OUT, 'people'));
for (const { id } of map.economy) {
  const file = atlas.read(`people/made/${id}.vppl.gz`), open = gunzipSync(file);
  if (open.toString('latin1', 0, 4) !== 'VPPL') throw new Error(`vraki-atlas's people/made/${id}.vppl.gz isn't a file of people`);
  const crowd = JSON.parse(open.toString('utf8', 8, 8 + open.readUInt32LE(4))) as Crowd;
  if (crowd.version !== 1) throw new Error(`The people of ${id} are version ${crowd.version}, and scripts/sim/people.gd reads version 1`);
  fs.writeFileSync(path.join(OUT, 'people', `${id}.vppl.gz`), file);
  crowd.trades.forEach((t) => said.trades.add(t.name));
  crowd.traits.forEach((t) => said.traits.add(t));
  crowd.vices.forEach((v) => said.vices.add(v));
  crowd.places.forEach((p) => housed.add(p.in ?? p.id));
  everybody += crowd.people;
}
fs.writeFileSync(path.join(OUT, 'people.json'), JSON.stringify(Object.fromEntries(Object.entries(said).map(([k, v]) => [k, [...v]]))));
for (const t of towns) if (t.pop && !housed.has(t.id)) console.warn(`::warning::${t.id} has nobody in vraki-atlas's people: its borrowers have no names.`);

// What every game keeps to about adventurers.
interface Famous { region: string; who: number; year: number; says: string; basis: string; face?: object }
interface Adventurers { ranks: object[]; quests: object[]; notices: object[]; famous?: { made: Famous[] } }
if (atlas.has('people/adventurers.json')) {
  const { ranks, quests, notices, famous } = JSON.parse(atlas.read('people/adventurers.json').toString('utf8')) as Adventurers;
  // Only the famous ones Deovandski approved, and only what the game reads. The ones of the lore aren't among the people:
  // they do what the lore says, so they never borrow here.
  const known = (famous?.made ?? []).filter((f) => f.basis !== 'proposed').map(({ region, who, year, says, face }) => ({ region, who, year, says, face }));
  fs.writeFileSync(path.join(OUT, 'adventurers.json'), JSON.stringify({ ranks, quests, notices, famous: known }));
}
else console.warn("::warning::vraki-atlas has no people/adventurers.json yet: nobody asks for an adventurer's loan.");
// What the regions trade, and who has the comparative advantage in it.
interface Trade { format: number; goods: { id: string; name: string; price: number; unit: string; tier: number; holders: string[]; season?: string; makers: string[]; prices?: 'steady' | 'moving' }[]; routes: { from: string; to: string; costs: number[] }[]; prices?: { since: number; years: number; rise: number } }
let goods: string[] = [];
if (atlas.has('trade/trade.json')) {
  const trade = JSON.parse(atlas.read('trade/trade.json').toString('utf8')) as Trade;
  if (trade.format !== 1) throw new Error(`vraki-atlas's trade/trade.json is format ${trade.format}, and scripts/sim/market.gd reads format 1`);
  goods = trade.goods.map((x) => x.name);
  fs.writeFileSync(path.join(OUT, 'trade.json'), JSON.stringify({
    goods: trade.goods.map(({ id, name, price, unit, tier, holders, season, makers, prices }) => ({ id, name, price, unit, tier, holders, season, makers, prices })),
    routes: trade.routes.map(({ from, to, costs }) => ({ from, to, costs })),
    // Forway's price board: which year the prices are of, how often a new one goes up, and by how much.
    prices: trade.prices && { since: trade.prices.since, years: trade.prices.years, rise: trade.prices.rise },
  }));
}
else console.warn('::warning::vraki-atlas has no trade/trade.json yet: the game has no market.');
// Their faces.
if (atlas.has('people/faces.vpfc.gz')) for (const file of ['faces.vpfc.gz', 'faces-check.json', 'faces-check-citizens.json'].filter((f) => atlas.has(`people/${f}`))) fs.writeFileSync(path.join(OUT, file), atlas.read(`people/${file}`));
else console.warn('::warning::vraki-atlas has no people/faces.vpfc.gz yet: nobody has a face.');
// Each town from above, for the map's closest zooms.
const { towns: { most_borrowers: MOST } } = JSON.parse(fs.readFileSync(path.join(ROOT, 'game', 'data', 'economy.json'), 'utf8')) as { towns: { most_borrowers: number } };
// The types of shop that the Atlas gives a spot in its towns, in the order of its list.
let kinds: string[] = [];
if (atlas.has('shops/shops.json')) {
  const { format, types } = JSON.parse(atlas.read('shops/shops.json').toString('utf8')) as { format: number; types: { id: string }[] };
  if (format !== 1) throw new Error(`vraki-atlas's shops/shops.json is format ${format}, and tools/world.ts reads format 1`);
  kinds = types.map((t) => t.id);
}
else console.warn("::warning::vraki-atlas has no shops/shops.json: the game picks every shop's spot by itself.");
const views: Record<string, TownPicture> = {};
if (!lore.has('content/city-views/layouts')) throw new Error('HusbandOutWorld has no content/city-views/layouts/, so no town could be put on the map.');
const villages = towns.filter((t) => t.kind === 'village').map((t): Point => [t.x, t.y]);
const ids = new Set(towns.map((t) => t.id));
fs.mkdirSync(path.join(OUT, 'towns'));
for (const town of towns) {
  const file = `content/city-views/layouts/${town.id}.json`;
  const view = lore.has(file) ? townPicture(lore, town, villages, JSON.parse(lore.read(file).toString('utf8')) as Layout, MOST, kinds, ids) : null;
  if (!view) continue;
  views[town.id] = view.place;
  Object.assign(views, view.lodgers);
  for (const [name, picture] of [[town.id, view.near], [`${town.id}-outside`, view.far]] as const) {
    if (!picture) continue;
    fs.writeFileSync(path.join(OUT, 'towns', `${name}.png`), picture);
    smaller(`towns/${name}.png`, ['compress/mode=0']);
  }
}
for (const { id } of towns) if (!views[id]) console.warn(`::warning::${id} has no picture yet: its shops stand on the bare map.`);
fs.writeFileSync(path.join(OUT, 'world.json'), JSON.stringify({ ...world, views }));
fs.copyFileSync(path.join(ROOT, 'data', 'backers.json'), path.join(OUT, 'backers.json'));

// How each language spells those names (vraki-atlas's translations/). A name that isn't in a glossary yet can be translated
// with the game's own words (tools/game-i18n.ts), and the glossary wins as soon as it has it.
const { languages } = JSON.parse(fs.readFileSync(path.join(ROOT, 'game', 'data', 'languages.json'), 'utf8')) as { languages: { id: string }[] };
const { backers } = JSON.parse(fs.readFileSync(path.join(ROOT, 'data', 'backers.json'), 'utf8')) as { backers: { name: string; ruling: string }[] };
const shown = [...new Set([
  'Forway', ...towns.map((t) => t.name), ...map.economy.flatMap((r) => [r.name, r.name.replace(/ Region$/, '')]), ...calendar.months.map((m) => m.name),
  ...factions.factions.filter((f) => kept.has(f.id)).map((f) => f.name), ...backers.filter((b) => b.ruling === 'approved').map((b) => b.name), ...goods,
])].sort();
const names: Record<string, Record<string, string>> = {}, townNames = new Set(towns.map((t) => t.name));
const rules = JSON.parse(atlas.read('translations/rules.json').toString('utf8')) as Rules;
for (const { id } of languages.filter((l) => l.id !== 'en')) {
  const spell = speller(rules, id, JSON.parse(atlas.read(`translations/glossary/${id}.json`).toString('utf8')) as Glossary);
  names[id] = Object.fromEntries(shown.flatMap((n) => { const t = spell(n, townNames.has(n)); return t ? [[n, t]] : []; }));
}
fs.writeFileSync(path.join(OUT, 'names.json'), JSON.stringify({ all: shown, ...names }));
fs.writeFileSync(path.join(OUT, 'index.json'), `${JSON.stringify({ lore: lore.commit, atlas: atlas.commit }, null, 1)}\n`);
lore.done();
atlas.done();
console.log(`game/world/: HusbandOutWorld ${lore.commit.slice(0, 7)} and vraki-atlas ${atlas.commit.slice(0, 7)}: ${zones.length} zones, ${towns.length} towns, ${roads.length} roads, ${Object.values(views).filter((v) => !v.in).length} town pictures, ${kept.size} factions, ${everybody.toLocaleString('en')} people, ${shown.length} names in ${Object.keys(names).length} other languages.`);
