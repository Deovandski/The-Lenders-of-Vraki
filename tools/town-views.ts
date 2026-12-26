// Where each town's picture lies on the world map, and where the office and the shops stand on it, for the map's closest
// zooms (game/scripts/map/town_layer.gd). tools/world.ts calls it; nothing here is typed in by hand.
//
// The pictures and what is on them come from HusbandOutWorld's content/city-views/ (Vraki Atlas draws them; its
// views/README.md says what the keys are). Where a picture goes on the map follows Vraki Atlas's own Detailed View
// (src/atlas/towns.ts there): a change to one goes to the other.
import type { Source } from './world.ts';

type Point = [number, number];
interface View { of?: string; side?: string; size: Point; frame: { space: string; from: Point; scale: number }; pictures: Record<string, { file: string }>; points: { at: Point; tall: number }[]; walk: string[] }
interface Frame { space: string; on_map?: number[] }
export interface TownPicture {
  /** The picture's middle and its size on the world map, in the map's units. */
  at: Point; size: Point;
  /** The picture's own units: the spots are in them. */
  units: Point;
  /** Where the office stands, then the shops, the nearest to the office first: the middle of each one's foot. */
  spots: Point[];
  /** Has it another picture for from afar (a town inside its mountain)? */
  outside: boolean;
}

const FOLDER = 'content/city-views';
/** What world.ts asks HusbandOutWorld for. */
export const WANTED = [`/${FOLDER}/*.json`, `/${FOLDER}/pixel/`, `/${FOLDER}/sides/*.json`, `/${FOLDER}/sides/pixel/*-outside.png`];
/** A village is a dot on the world map (about 460 m on a map of 1.5 km a unit), so its picture gets a size that can be
 *  read instead of its true one, and less where villages stand close together. */
const VILLAGE = 44, CROWDED = 20;
/** One cell of `walk` is this many of the picture's units. */
const CELL = 4;

/** `12s3f` is twelve cells of street, then three of town ground. */
const row = (packed: string): string => packed.replace(/(\d+)(\D)/g, (_, n: string, c: string) => c.repeat(Number(n)));

/** The office in the middle of the houses, and the shops spread over the town but near it. */
export function spots(view: View, shops: number): Point[] {
  const walk = view.walk.map(row), [w, h] = view.size, at = (x: number, y: number): string => walk[y]?.[x] ?? 'x';
  const every: { p: Point; ground: string }[] = [];
  for (let y = 0; y < walk.length; y++) for (let x = 0; x < walk[y].length; x++) every.push({ p: [(x + 0.5) * CELL, (y + 1) * CELL], ground: at(x, y) });
  // A shop is about 16 units wide and 14 high: it stands on dry land, not over a named place, and inside the part of the
  // picture that doesn't fade out.
  const free = ({ p: [px, py] }: { p: Point }): boolean => {
    if (Math.abs(px / w - 0.5) > 0.36 || Math.abs(py / h - 0.5) > 0.36) return false;
    const x = Math.floor(px / CELL), y = Math.floor(py / CELL) - 1;
    for (let dy = -1; dy <= 0; dy++) for (let dx = -2; dx <= 2; dx++) if ('wxp'.includes(at(x + dx, y + dy))) return false;
    return !view.points.some(({ at: [qx, qy], tall }) => Math.abs(px - qx) < 20 && py > qy - tall - 2 && py < qy + 18);
  };
  const town = every.filter((c) => c.ground === 'f' || c.ground === 's');
  const heart = town.length > 20 ? town.map((c) => c.p) : view.points.length ? view.points.map((p) => p.at) : [[w / 2, h / 2] as Point];
  const middle: Point = [heart.reduce((n, p) => n + p[0], 0) / heart.length, heart.reduce((n, p) => n + p[1], 0) / heart.length];
  const far = ([ax, ay]: Point, [bx, by]: Point): number => Math.hypot(ax - bx, (ay - by) * 1.2);
  const near = (c: { p: Point }): number => heart.reduce((n, p) => Math.min(n, far(c.p, p)), Infinity);
  // Among the houses. Where there are none, or hardly any (Cruro's tree houses, a village of ten huts), beside them.
  const pools = [
    town.filter((c) => c.ground === 'f' && free(c)),
    every.filter((c) => c.ground !== 's' && free(c) && near(c) < 26),
    every.filter((c) => free(c) && far(c.p, middle) < 130),
  ].filter((pool) => pool.length > shops).map((pool) => spread(pool.map((c) => c.p)));
  // As far from the others as is useful, and then as near to the middle as it gets.
  function spread(pool: Point[]): Point[] {
    const out: Point[] = [pool.reduce((a, b) => (far(b, middle) < far(a, middle) ? b : a))];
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
  const out = pools.find((all) => gap(all) >= 22) ?? pools.sort((a, b) => gap(b) - gap(a))[0];
  if (!out) throw new Error('no room for the shops');
  return [out[0], ...out.slice(1).sort((a, b) => far(a, out[0]) - far(b, out[0]))];
}

export function townPicture(lore: Source, town: { id: string; kind: string; x: number; y: number }, villages: Point[], frame: Frame, shops: number): { place: TownPicture; near: Buffer; far: Buffer | null } | null {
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
  return {
    place: { at, size, units: view.size, spots: spots(view, shops), outside: far !== undefined },
    near: lore.read(`${FOLDER}/${picture}`), far: far ? lore.read(`${FOLDER}/${far}`) : null,
  };
}
