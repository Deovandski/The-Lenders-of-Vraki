// Where each town's picture lies on the world map, and where the office and the shops stand on it, for the map's closest
// zooms (game/scripts/map/town_layer.gd). tools/world.ts calls it; nothing here is typed in by hand.
//
// The pictures and what is on them come from HusbandOutWorld's content/city-views/ (Vraki Atlas draws them; its
// views/README.md says what the keys are). Where a picture goes on the map follows Vraki Atlas's own Detailed View
// (src/atlas/towns.ts there): a change to one goes to the other.
import type { Source } from './world.ts';

type Point = [number, number];
interface View { of?: string; side?: string; size: Point; frame: { space: string; from: Point; scale: number }; pictures: Record<string, { file: string }>; points: { id: string; kind: string; at: Point; tall: number }[]; walk: string[] }
interface Frame { space: string; on_map?: number[] }
export interface Layout { frame: Frame; buildings?: { kind: string; points: Point[] }[] }
type Box = { from: Point; to: Point };
export interface TownPicture {
  /** The picture's middle and its size on the world map, in the map's units. */
  at: Point; size: Point;
  /** The picture's own units: the spots are in them. */
  units: Point;
  /** Where the office stands, then the shops: the middle of each one's foot. The shops of the Atlas come first, in the
   *  order of its list, and then the spots that were picked here, the nearest to the office first. */
  spots: Point[];
  /** Has it another picture for from afar (a town inside its mountain)? */
  outside: boolean;
  /** The city whose picture this town is in, when it has none of its own (Bahyum's village). `at`, `size` and `units` are
   *  then its own part of that picture. */
  in?: string;
}

const FOLDER = 'content/city-views';
/** What world.ts asks HusbandOutWorld for. */
export const WANTED = [`/${FOLDER}/*.json`, `/${FOLDER}/pixel/`, `/${FOLDER}/sides/*.json`, `/${FOLDER}/sides/pixel/*-outside.png`];
/** A village is a dot on the world map (about 460 m on a map of 1.5 km a unit), so its picture gets a size that can be
 *  read instead of its true one, and less where villages stand close together. */
const VILLAGE = 44, CROWDED = 20;
/** One cell of `walk` is this many of the picture's units. */
const CELL = 4;
/** What belongs to a village in a city's picture: its houses, and this many units around them. */
const AROUND = 24;

/** `12s3f` is twelve cells of street, then three of town ground. */
const row = (packed: string): string => packed.replace(/(\d+)(\D)/g, (_, n: string, c: string) => c.repeat(Number(n)));

const within = ([x, y]: Point, { from, to }: Box): boolean => x >= from[0] && x <= to[0] && y >= from[1] && y <= to[1];

/** Two spots this close are too close for a thumb. */
const APART = 22;

/** Where the Atlas has them: the office at its loan shark's door, and a shop at each of its shops (`kinds`, its
 *  shops/shops.json, in that order). They have ids, so a shop that the player knows stays where it is when a street is
 *  drawn again. What the Atlas lacks is picked here: the office in the middle of the houses, and the shops spread over the
 *  town but near it. `village` is a village inside the picture: with its houses, the spots are for the village, and
 *  without them for the rest of the town. */
export function spots(view: View, shops: number, kinds: string[], village?: { box: Box; houses?: Point[] }): Point[] {
  const walk = view.walk.map(row), [w, h] = view.size, at = (x: number, y: number): string => walk[y]?.[x] ?? 'x';
  const every: { p: Point; ground: string }[] = [];
  for (let y = 0; y < walk.length; y++) for (let x = 0; x < walk[y].length; x++) every.push({ p: [(x + 0.5) * CELL, (y + 1) * CELL], ground: at(x, y) });
  const mine = (p: Point): boolean => !village || within(p, village.box) === (village.houses !== undefined);
  // A shop is about 16 units wide and 14 high: it stands on dry land, not over a named place, and inside the part of the
  // picture that doesn't fade out.
  const inSight = ([px, py]: Point): boolean => mine([px, py]) && Math.abs(px / w - 0.5) <= 0.36 && Math.abs(py / h - 0.5) <= 0.36;
  const free = ({ p: [px, py] }: { p: Point }): boolean => {
    if (!inSight([px, py])) return false;
    const x = Math.floor(px / CELL), y = Math.floor(py / CELL) - 1;
    for (let dy = -1; dy <= 0; dy++) for (let dx = -2; dx <= 2; dx++) if ('wxp'.includes(at(x + dx, y + dy))) return false;
    return !view.points.some(({ at: [qx, qy], tall }) => Math.abs(px - qx) < 20 && py > qy - tall - 2 && py < qy + 18);
  };
  const town = every.filter((c) => (c.ground === 'f' || c.ground === 's') && mine(c.p));
  const heart = village?.houses ? village.houses : town.length > 20 ? town.map((c) => c.p) : view.points.length ? view.points.map((p) => p.at) : [[w / 2, h / 2] as Point];
  const middle: Point = [heart.reduce((n, p) => n + p[0], 0) / heart.length, heart.reduce((n, p) => n + p[1], 0) / heart.length];
  const far = ([ax, ay]: Point, [bx, by]: Point): number => Math.hypot(ax - bx, (ay - by) * 1.2);
  const near = (c: { p: Point }): number => heart.reduce((n, p) => Math.min(n, far(c.p, p)), Infinity);
  // The Atlas's own. Its picture already keeps them apart, and what it hasn't got room for in the middle is left out.
  const told = (kind: string): Point[] => view.points.filter((p) => p.kind === kind && inSight(p.at)).map((p) => p.at);
  const office = told('lender')[0], known: Point[] = [];
  for (const p of kinds.flatMap(told)) if (known.length < shops && [...known, ...(office ? [office] : [])].every((o) => Math.hypot(o[0] - p[0], o[1] - p[1]) >= APART)) known.push(p);
  // Among the houses. Where there are none, or hardly any (Cruro's tree houses, a village of ten huts), beside them.
  const pools = [
    town.filter((c) => c.ground === 'f' && free(c)),
    every.filter((c) => c.ground !== 's' && free(c) && near(c) < 26),
    every.filter((c) => free(c) && far(c.p, middle) < 130),
  ].filter((pool) => pool.length > shops).map((pool) => fill(pool.map((c) => c.p)));
  // The office, then what is known, and then as far from the others as is useful, as near to the middle as it gets.
  function fill(pool: Point[]): Point[] {
    // An office that is picked here keeps well away from the shops that are known, when there is room for that.
    const clear = (gap: number): Point[] => pool.filter((p) => known.every((o) => Math.hypot(o[0] - p[0], o[1] - p[1]) >= gap));
    const from = [clear(36), clear(APART), pool].find((places) => places.length)!;
    const out: Point[] = [office ?? from.reduce((a, b) => (far(b, middle) < far(a, middle) ? b : a)), ...known];
    while (out.length <= shops) {
      // Right over the office is where the town's name goes.
      const under = ([x, y]: Point): number => (Math.abs(x - out[0][0]) < 44 && y < out[0][1] && y > out[0][1] - 76 ? 30 : 0);
      const worth = (p: Point): number => Math.min(46, ...out.map((o) => far(o, p))) - far(p, middle) / 40 - under(p);
      out.push(pool.reduce((a, b) => (worth(b) > worth(a) ? b : a)));
    }
    return out;
  }
  const gap = (all: Point[]): number => Math.min(...all.flatMap((p, i) => all.slice(i + 1).map((q) => Math.hypot(p[0] - q[0], p[1] - q[1]))));
  // The first one where a thumb can tell the shops apart.
  const out = pools.find((all) => gap(all) >= APART) ?? pools.sort((a, b) => gap(b) - gap(a))[0];
  if (!out) throw new Error('no room for the shops');
  const picked = out.slice(1 + known.length).sort((a, b) => far(a, out[0]) - far(b, out[0]));
  return [out[0], ...known, ...picked];
}

export function townPicture(lore: Source, town: { id: string; kind: string; x: number; y: number }, villages: Point[], layout: Layout, shops: number, kinds: string[], all: ReadonlySet<string>): { place: TownPicture; lodgers: Record<string, TownPicture>; near: Buffer; far: Buffer | null } | null {
  const { frame } = layout;
  if (!lore.has(`${FOLDER}/${town.id}.json`)) return null;
  const view = JSON.parse(lore.read(`${FOLDER}/${town.id}.json`).toString('utf8')) as View;
  const picture = view.pictures.pixel?.file;
  if (!picture) return null;
  const { from, scale } = view.frame, [w, h] = view.size;
  let at: Point, size: Point;
  if (frame.space === 'local') {
    const next = Math.min(...villages.map(([x, y]) => Math.hypot(x - town.x, y - town.y)).filter((d) => d > 0));
    const wide = Math.max(CROWDED, Math.min(VILLAGE, next * 1.6));
    [at, size] = [[town.x, town.y], [wide, (wide * h) / w]];
  } else {
    [at, size] = [[from[0] + w / 2 / scale, from[1] + h / 2 / scale], [w / scale, h / scale]];
    if (frame.space === 'picture') {
      // Traced over a picture that is turned and stretched onto the map. It stays upright here, at the same size.
      const m = frame.on_map;
      if (!m) return null;
      const by = Math.sqrt(Math.abs(m[0] * m[4] - m[1] * m[3]));
      [at, size] = [[m[0] * at[0] + m[1] * at[1] + m[2], m[3] * at[0] + m[4] * at[1] + m[5]], [size[0] * by, size[1] * by]];
    }
  }
  const outside = `${FOLDER}/sides/${town.id}-outside.json`;
  const far = lore.has(outside) ? (JSON.parse(lore.read(outside).toString('utf8')) as View).pictures.pixel?.file : undefined;
  const unit = size[0] / w, lodgers: Record<string, TownPicture> = {};
  let village: Box | undefined;
  for (const { id } of view.points) {
    // A town on the map that the Atlas draws in this one's picture, and not by itself.
    if (id === town.id || !all.has(id) || lore.has(`${FOLDER}/${id}.json`)) continue;
    if (village) throw new Error(`${town.id}'s picture has more than one village in it, and tools/town-views.ts can't tell whose houses are whose`);
    const houses = (layout.buildings ?? []).filter((b) => b.kind === 'house').map(({ points }): Point => {
      const xs = points.map((p) => p[0]), ys = points.map((p) => p[1]);
      return [((Math.min(...xs) + Math.max(...xs)) / 2 - from[0]) * scale, (Math.max(...ys) - from[1]) * scale];
    });
    if (!houses.length) throw new Error(`${id} is in ${town.id}'s picture, but its layout has no houses for it`);
    const xs = houses.map((p) => p[0]), ys = houses.map((p) => p[1]);
    village = {
      from: [Math.max(0, Math.floor(Math.min(...xs)) - AROUND), Math.max(0, Math.floor(Math.min(...ys)) - AROUND)],
      to: [Math.min(w, Math.ceil(Math.max(...xs)) + AROUND), Math.min(h, Math.ceil(Math.max(...ys)) + AROUND)],
    };
    const { from: [x, y], to } = village, units: Point = [to[0] - x, to[1] - y];
    lodgers[id] = {
      at: [at[0] + (x + units[0] / 2 - w / 2) * unit, at[1] + (y + units[1] / 2 - h / 2) * unit],
      size: [units[0] * unit, units[1] * unit], units,
      spots: spots(view, shops, kinds, { box: village, houses }).map((p): Point => [p[0] - x, p[1] - y]),
      outside: false, in: town.id,
    };
  }
  return {
    place: { at, size, units: view.size, spots: spots(view, shops, kinds, village && { box: village }), outside: far !== undefined }, lodgers,
    near: lore.read(`${FOLDER}/${picture}`), far: far ? lore.read(`${FOLDER}/${far}`) : null,
  };
}
