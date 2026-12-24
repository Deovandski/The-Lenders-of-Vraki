// Makes the game's sound effects from code, into game/assets/sfx/.
//
//   node tools/sounds.ts            writes every sound (needs ffmpeg with libvorbis)
//   node tools/sounds.ts lend tap   only those
//   node tools/sounds.ts --wav DIR  also keeps the uncompressed ones there, to look at or listen to
//
// What each sound is for, how loud it plays and how often it may is in game/data/sounds.json. The idea comes from
// Sinoi the Fisherman's tools/sound_gen.py; the voices don't, because this game is ink, paper and glass, not pixels:
// money is glass balls, the book is paper and pen, Forway is stamps and bells, and trouble comes to a wooden door.
//
// Every random number is seeded by the sound's name, so the same code writes the same files, and changing one sound
// leaves the others as they were. To replace one with a recording, put it in game/assets/sfx/ under the same name and
// take its recipe out of here.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const OUT = path.join(ROOT, 'game', 'assets', 'sfx');
const RATE = 44100;
type Wave = Float64Array;
type Random = () => number;

// ---------------------------------------------------------------- basics

const samples = (seconds: number): number => Math.round(seconds * RATE);
const silence = (seconds: number): Wave => new Float64Array(samples(seconds));

/** Numbers from 0 to 1 that are the same every time for the same name. */
function seeded(name: string): Random {
  let a = 2166136261;
  for (const c of name) a = Math.imul(a ^ c.charCodeAt(0), 16777619);
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Puts sounds together: [when it starts, how loud, the sound]. */
function mix(...parts: [number, number, Wave][]): Wave {
  const out = new Float64Array(Math.max(...parts.map(([at, , w]) => samples(at) + w.length)));
  for (const [at, level, w] of parts) {
    const from = samples(at);
    for (let i = 0; i < w.length; i++) out[from + i] += w[i] * level;
  }
  return out;
}

const shape = (w: Wave, by: (t: number) => number): Wave => w.map((v, i) => v * by(i / RATE));
/** Rises over `rise` seconds and then dies away; `half` is how long it takes to halve. */
const hit = (rise: number, half: number) => (t: number): number => Math.min(1, t / rise) * 2 ** (-Math.max(0, t - rise) / half);
/** Rises and falls like a breath. */
const swell = (length: number, peak = 0.4) => (t: number): number => {
  const u = t / length;
  return u >= 1 ? 0 : Math.sin(Math.PI * u ** (Math.log(0.5) / Math.log(peak))) ** 1.5;
};

/** A filter with a corner that can move while it plays. */
function filter(w: Wave, kind: 'low' | 'high' | 'band', corner: number | ((t: number) => number), q = 0.7): Wave {
  const out = new Float64Array(w.length);
  let a = 0;
  let b = 0;
  for (let i = 0; i < w.length; i++) {
    const g = Math.tan(Math.PI * Math.min(typeof corner === 'number' ? corner : corner(i / RATE), RATE * 0.45) / RATE);
    const k = 1 / q;
    const h = 1 / (1 + g * (g + k));
    const v1 = h * (a + g * (w[i] - b));
    const v2 = b + g * v1;
    a = 2 * v1 - a;
    b = 2 * v2 - b;
    out[i] = kind === 'low' ? v2 : kind === 'band' ? v1 * k : w[i] - k * v1 - v2;
  }
  return out;
}

const noise = (seconds: number, r: Random): Wave => silence(seconds).map(() => r() * 2 - 1);

/** Something struck: each of its own notes rings and dies. [times the pitch, how loud, seconds to halve] */
function struck(pitch: number, notes: [number, number, number][], seconds: number, r: Random, rise = 0.0006): Wave {
  const out = silence(seconds);
  for (const [times, loud, half] of notes) {
    const f = pitch * times;
    if (f > RATE * 0.45) continue;
    const phase = r() * 0.6;
    const e = hit(rise, half);
    for (let i = 0; i < out.length; i++) out[i] += Math.sin(2 * Math.PI * f * (i / RATE) + phase) * loud * e(i / RATE);
  }
  return out;
}

/** A small room around it, so nothing sounds like it was made in a computer. */
function room(w: Wave, wet: number, size = 1, tail = 0.35): Wave {
  const input = new Float64Array(w.length + samples(tail));
  input.set(w);
  const sum = new Float64Array(input.length);
  for (const [ms, back] of [[29.7, 0.72], [37.1, 0.7], [41.1, 0.68], [43.7, 0.66]]) {
    const n = samples((ms * size) / 1000);
    const line = new Float64Array(n);
    let dull = 0;
    for (let i = 0; i < input.length; i++) {
      const y = line[i % n];
      dull = dull * 0.45 + y * 0.55;
      line[i % n] = input[i] + dull * back;
      sum[i] += y / 4;
    }
  }
  let out: Wave = sum;
  for (const ms of [5, 1.7]) {
    const n = samples(ms / 1000);
    const line = new Float64Array(n);
    out = out.map((v, i) => {
      const old = line[i % n];
      const now = v + old * 0.6;
      line[i % n] = now;
      return old - now * 0.6;
    });
  }
  return input.map((v, i) => v + out[i] * wet);
}

// ---------------------------------------------------------------- things in the lender's room

const semitones = (n: number): number => 2 ** (n / 12);

/** Two glass balls touching. The money of this world. */
const glass = (pitch: number, r: Random, ring = 1): Wave => {
  const p = pitch * (1 + (r() - 0.5) * 0.02);
  return mix(
    [0, 1, struck(p, [[1, 1, 0.045 * ring], [1.006, 0.6, 0.05 * ring], [2.31, 0.5, 0.022 * ring], [3.89, 0.28, 0.011 * ring], [5.6, 0.12, 0.006]], 0.42 * Math.max(1, ring), r)],
    [0, 0.35, shape(filter(noise(0.012, r), 'high', 3500), hit(0.0004, 0.0018))],
  );
};

/** Several balls, one after another, each rolling quieter. */
function balls(count: number, seconds: number, pitch: number, r: Random, bunch = 1): Wave {
  const steps = [0, 2, 4, 7, 9, 12];
  return mix(...Array.from({ length: count }, (_, i): [number, number, Wave] => {
    const at = seconds * (i / count) ** bunch + r() * 0.018;
    return [at, (0.55 + r() * 0.45) * (1 - (0.45 * i) / count), glass(pitch * semitones(steps[Math.floor(r() * steps.length)]), r)];
  }));
}

/** Knuckles or a hammer on wood. */
const wood = (pitch: number, r: Random, hard = 0.5): Wave => mix(
  [0, 1, struck(pitch, [[1, 1, 0.03], [1.58, 0.7, 0.022], [2.24, 0.55, 0.017], [3.4, 0.35, 0.01], [4.9, 0.2, 0.006]], 0.3, r)],
  [0, hard, shape(filter(noise(0.05, r), 'band', pitch * 5, 0.8), hit(0.0005, 0.005))],
);

const thud = (pitch: number, r: Random, half = 0.06): Wave => {
  const out = silence(half * 8);
  let phase = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / RATE;
    phase += (2 * Math.PI * pitch * (1 + 1.3 * Math.exp(-t * 45))) / RATE;
    // The octaves are for phones, whose speakers lose the lowest notes.
    out[i] = (Math.sin(phase) + 0.5 * Math.sin(2 * phase) + 0.28 * Math.sin(3 * phase)) * hit(0.001, half)(t);
  }
  return mix([0, 1, out], [0, 0.3, shape(filter(noise(0.04, r), 'low', 900), hit(0.0008, 0.008))]);
};

/** A sheet turning: a breath of noise with the paper's own crackle in it. */
function paper(seconds: number, r: Random, from = 1500, to = 4200, crackle = 1): Wave {
  const breath = shape(filter(noise(seconds, r), 'band', (t) => from + (to - from) * (t / seconds), 0.9), swell(seconds, 0.45));
  const bits = silence(seconds);
  for (let k = 0; k < seconds * 160; k++) {
    const at = Math.floor(r() * (bits.length - 60));
    const loud = r() ** 3 * crackle * swell(seconds, 0.45)(at / RATE);
    for (let i = 0; i < 60; i++) bits[at + i] += (r() * 2 - 1) * loud * 2 ** (-i / 9);
  }
  return mix([0, 1, breath], [0, 1.1, filter(bits, 'high', 1200)]);
}

/** A nib on paper: short strokes, each with its own speed. */
function pen(strokes: number, r: Random): Wave {
  let at = 0;
  return mix(...Array.from({ length: strokes }, (): [number, number, Wave] => {
    const length = 0.05 + r() * 0.07;
    const tone = 2600 + r() * 2200;
    const stroke = shape(filter(filter(noise(length, r), 'band', (t) => tone * (1 + 0.35 * Math.sin((t / length) * Math.PI)), 1.6), 'high', 1400), swell(length, 0.3));
    const start = at;
    at += length * (0.85 + r() * 0.5);
    return [start, 0.6 + r() * 0.4, stroke];
  }));
}

/** A seal pressed onto a page on a heavy desk. */
const stamp = (r: Random, weight = 1): Wave => mix(
  [0, 1 * weight, thud(118, r, 0.035)],
  [0, 0.75, wood(300, r, 0.6)],
  [0.004, 0.5, shape(filter(noise(0.09, r), 'band', 1900, 0.7), hit(0.001, 0.012))],
);

/** A bell, from a shop's to a council's: big ones ring longer and have the low hum under them. */
const bell = (pitch: number, ring: number, r: Random, hum = 0.5): Wave => mix(
  [0, 1, struck(pitch, [
    [0.5, hum, ring * 1.3], [1, 0.9, ring], [1.004, 0.4, ring * 0.95], [1.19, 0.5, ring * 0.7], [1.5, 0.3, ring * 0.5],
    [2, 0.75, ring * 0.45], [2.51, 0.3, ring * 0.28], [3.01, 0.28, ring * 0.2], [4.17, 0.18, ring * 0.11], [5.43, 0.1, ring * 0.06],
  ], ring * 6, r, 0.0012)],
  [0, 0.12, shape(filter(noise(0.02, r), 'high', 2500), hit(0.0005, 0.003))],
);

/** The little bell over a shop's door, swinging twice. */
const doorbell = (r: Random): Wave => mix(
  [0, 1, bell(1960, 0.11, r, 0.1)], [0.09, 0.55, bell(1960, 0.09, r, 0.1)], [0.2, 0.7, bell(2330, 0.12, r, 0.1)], [0.31, 0.3, bell(1960, 0.09, r, 0.1)]);

/** A coin purse landing: cloth, and what's in it. */
const purse = (r: Random): Wave => mix(
  [0, 0.8, shape(filter(noise(0.16, r), 'low', 1100), hit(0.004, 0.022))], [0, 0.6, thud(150, r, 0.025)], [0.006, 0.5, balls(5, 0.07, 1700, r)]);

// ---------------------------------------------------------------- the sounds

const recipes: Record<string, (r: Random) => Wave> = {
  // The room.
  tap: (r) => mix([0, 1, struck(720, [[1, 1, 0.009], [1.9, 0.5, 0.006], [3.1, 0.25, 0.004]], 0.09, r)], [0, 0.3, shape(filter(noise(0.02, r), 'band', 2400), hit(0.0005, 0.003))]),
  page: (r) => paper(0.24, r),
  letter: (r) => room(mix([0, 0.8, shape(filter(noise(0.05, r), 'band', 2600, 1.2), hit(0.0006, 0.006))], [0.05, 1, paper(0.34, r, 1100, 3600, 1.3)], [0.36, 0.6, paper(0.16, r, 2400, 1700)]), 0.12),
  no: (r) => mix([0, 1, wood(190, r, 0.2)], [0.095, 0.8, wood(165, r, 0.2)]),
  answer: (r) => room(pen(4, r), 0.12),
  save: (r) => room(mix([0, 0.55, paper(0.16, r, 2200, 1300)], [0.14, 1, thud(140, r, 0.03)], [0.14, 0.5, wood(260, r, 0.5)]), 0.15),
  pause: (r) => mix([0, 1, wood(620, r, 0.4)], [0.13, 0.7, wood(490, r, 0.3)]),
  go: (r) => mix([0, 0.7, wood(490, r, 0.3)], [0.13, 1, wood(660, r, 0.4)]),

  // Money.
  lend: (r) => room(mix([0, 1, purse(r)], [0.13, 0.35, pen(2, r)]), 0.1),
  collect: (r) => room(mix([0, 0.75, glass(1568, r, 1.2)], [0.065, 1, glass(2093, r, 1.7)]), 0.14),
  pour: (r) => room(mix([0, 1, balls(16, 0.62, 1396, r, 0.8)], [0, 0.2, shape(filter(noise(0.7, r), 'band', 900), swell(0.7, 0.3))], [0.66, 0.9, glass(2093, r, 1.8)]), 0.16),
  bigger: (r) => room(mix([0, 0.9, wood(330, r, 0.9)], [0.13, 0.8, wood(350, r, 0.9)], [0.26, 1, wood(300, r, 1)], [0.4, 0.5, glass(1568, r, 1.6)]), 0.2),
  open: (r) => room(mix([0, 0.7, wood(210, r, 0.4)], [0.07, 1, doorbell(r)]), 0.2),
  clerk: (r) => room(mix([0, 0.8, pen(5, r)], [0.52, 1, stamp(r, 0.7)]), 0.12),

  // A late loan.
  extend: (r) => room(mix([0, 0.8, pen(4, r)], [0.42, 0.8, glass(1396, r, 1.2)]), 0.1),
  knock: (r) => room(mix([0, 0.9, mix([0, 1, wood(172, r, 0.5)], [0, 0.8, thud(95, r, 0.03)])], [0.2, 0.95, mix([0, 1, wood(168, r, 0.5)], [0, 0.8, thud(93, r, 0.03)])], [0.42, 1, mix([0, 1, wood(160, r, 0.6)], [0, 1, thud(88, r, 0.04)])]), 0.3, 1.2),
  seize: (r) => room(mix([0, 0.7, shape(filter(noise(0.2, r), 'band', 480, 0.8), swell(0.2, 0.7))], [0.18, 1, wood(240, r, 1.2)], [0.36, 0.95, wood(262, r, 1.2)], [0.52, 1, wood(224, r, 1.3)], [0.52, 0.7, thud(100, r, 0.04)]), 0.26, 1.2),
  forgive: (r) => room(mix([0, 0.7, struck(523.3, [[1, 1, 0.22], [2, 0.3, 0.12], [3, 0.1, 0.05]], 1.2, r, 0.008)], [0.13, 0.7, struck(659.3, [[1, 1, 0.22], [2, 0.3, 0.12], [3, 0.1, 0.05]], 1.2, r, 0.008)], [0.27, 0.8, struck(784, [[1, 1, 0.3], [2, 0.3, 0.14], [3, 0.1, 0.05]], 1.5, r, 0.008)]), 0.35, 1.3, 0.6),

  // What the world does by itself.
  ready: (r) => room(glass(2637, r, 1.5), 0.2),
  late: (r) => room(mix([0, 1, wood(430, r, 0.2)], [0.17, 0.7, wood(362, r, 0.2)]), 0.2),
  rival: (r) => room(mix([0, 0.6, paper(0.2, r, 1000, 2400)], [0.18, 0.9, struck(311, [[1, 1, 0.11], [1.5, 0.35, 0.08], [2.76, 0.3, 0.04]], 0.7, r, 0.004)], [0.36, 1, struck(293.7, [[1, 1, 0.16], [1.5, 0.35, 0.1], [2.76, 0.3, 0.05]], 0.9, r, 0.004)]), 0.28, 1.1),
  question: (r) => room(mix([0, 0.7, pen(3, r)], [0.3, 0.7, doorbell(r)]), 0.18),
  back: (r) => room(mix([0, 0.6, wood(190, r, 0.3)], [0.1, 1, doorbell(r)], [0.62, 0.5, balls(4, 0.2, 1568, r)]), 0.22),

  // Forway.
  council: (r) => room(mix([0, 1, bell(392, 0.62, r)], [0.02, 0.5, thud(98, r, 0.05)]), 0.3, 1.5, 0.8),
  paid: (r) => room(mix([0, 0.7, balls(6, 0.24, 1318, r)], [0.33, 1, stamp(r)]), 0.16),
  gift: (r) => room(mix([0, 0.6, shape(filter(noise(0.34, r), 'band', (t) => 700 + 1800 * t, 0.8), swell(0.34, 0.6))], [0.3, 0.7, purse(r)]), 0.12),
  warning: (r) => room(mix([0, 1, bell(233.1, 0.5, r, 0.7)], [0.5, 0.85, bell(233.1, 0.55, r, 0.7)]), 0.3, 1.5, 0.8),
  raid: (r) => room(mix(...[0, 0.13, 0.27, 0.4].map((at, i): [number, number, Wave] => [at, 0.45 + 0.08 * i, thud(105 - i * 3, r, 0.025)]), [0.58, 1, mix([0, 1, wood(150, r, 1.5)], [0, 1, thud(80, r, 0.06)], [0.02, 0.7, shape(filter(noise(0.3, r), 'band', 1300, 0.6), hit(0.001, 0.035))])], [0.7, 0.35, balls(7, 0.35, 1244, r)]), 0.28, 1.3, 0.5),
  signature: (r) => room(mix([0, 0.8, pen(6, r)], [0.62, 1, stamp(r, 1.4)], [0.63, 0.35, bell(196, 0.3, r, 0.6)]), 0.24, 1.2, 0.6),
  battalion: (r) => room(mix(...[0, 0.24, 0.48, 0.6, 0.72, 0.96].map((at, i): [number, number, Wave] => [at, i === 5 ? 1.1 : 0.8, mix([0, 1, thud(i % 2 ? 124 : 104, r, 0.06)], [0, 0.35, shape(filter(noise(0.09, r), 'band', 2100, 0.6), hit(0.001, 0.014))])])), 0.28, 1.4, 0.6),

  // The family, and the end.
  heir: (r) => room(mix([0, 0.6, bell(523.3, 0.34, r, 0.3)], [0.2, 0.65, bell(659.3, 0.34, r, 0.3)], [0.4, 0.7, bell(784, 0.36, r, 0.3)], [0.6, 0.9, bell(1046.5, 0.5, r, 0.3)]), 0.34, 1.5, 0.9),
  medal: (r) => room(mix(...[1046.5, 1318.5, 1568, 2093].map((p, i): [number, number, Wave] => [i * 0.075, 0.7 + i * 0.1, glass(p, r, 2.4)])), 0.32, 1.2, 0.6),
  ended: (r) => room(mix([0, 0.8, bell(392, 0.7, r)], [0.55, 0.8, bell(493.9, 0.7, r)], [1.1, 1, bell(587.3, 0.9, r)], [1.1, 0.5, bell(293.7, 0.9, r)]), 0.36, 1.6, 1),
  over: (r) => room(mix([0, 1, mix([0, 1, thud(72, r, 0.11)], [0, 0.8, wood(120, r, 0.9)])], [0.09, 0.3, wood(210, r, 0.4)], [0.75, 0.8, bell(146.8, 0.9, r, 0.6)]), 0.4, 1.7, 1),
};

// ---------------------------------------------------------------- writing them

/** No rumble under it, a quiet end, and every sound as loud as the next: how loud one plays is sounds.json's to say. */
function finish(w: Wave): Wave {
  let out = filter(w, 'high', 55);
  let end = out.length;
  const top = out.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  while (end > 1 && Math.abs(out[end - 1]) < top * 0.0015) end--;
  out = out.slice(0, end);
  const fade = Math.min(samples(0.03), out.length >> 1);
  for (let i = 0; i < fade; i++) out[out.length - 1 - i] *= i / fade;
  // Loudness is what the ear hears: the loudest 60 ms, with the low notes counting less.
  const heard = filter(out, 'high', 250);
  const span = samples(0.06);
  let sum = 0;
  let most = 0;
  for (let i = 0; i < heard.length; i++) {
    sum += heard[i] ** 2 - (i >= span ? heard[i - span] ** 2 : 0);
    most = Math.max(most, sum / span);
  }
  let gain = 0.16 / Math.sqrt(most);
  const peak = out.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  gain = Math.min(gain, 0.89 / peak);
  return out.map((v) => v * gain);
}

function wav(w: Wave): Buffer {
  const b = Buffer.alloc(44 + w.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + w.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28);
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(w.length * 2, 40);
  w.forEach((v, i) => b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2));
  return b;
}

const args = process.argv.slice(2);
const keep = args.includes('--wav') ? path.resolve(args.splice(args.indexOf('--wav'), 2)[1]) : '';
for (const a of args) if (!recipes[a]) throw new Error(`No sound called ${a}. There are: ${Object.keys(recipes).join(', ')}`);
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'sounds-'));
fs.mkdirSync(OUT, { recursive: true });
if (keep) fs.mkdirSync(keep, { recursive: true });
let total = 0;
for (const [name, make] of Object.entries(recipes)) {
  if (args.length && !args.includes(name)) continue;
  const w = finish(make(seeded(name)));
  const from = path.join(keep || tmp, `${name}.wav`);
  const to = path.join(OUT, `${name}.ogg`);
  fs.writeFileSync(from, wav(w));
  // bitexact: no dates and no random stream number, so the same sound is the same file.
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', from, '-map_metadata', '-1', '-flags:a', '+bitexact', '-fflags', '+bitexact', '-c:a', 'libvorbis', '-q:a', '3', to]);
  total += fs.statSync(to).size;
  console.log(`${name.padEnd(10)} ${(w.length / RATE).toFixed(2)} s`);
}
fs.rmSync(tmp, { recursive: true, force: true });
console.log(`game/assets/sfx/: ${Math.round(total / 1024)} KB`);
