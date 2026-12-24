// The backer tables of the white paper's chapter 04, written from data/backers.json, the one source.
//
//   node tools/backers.ts           write the tables into the chapter, between the "backers" markers
//   node tools/backers.ts --check   exit 1 if data/backers.json is malformed, or the chapter doesn't match it (CI)
//
// Deovandski reviews and edits the backers in Vraki Atlas (https://github.com/Deovandski/vraki-atlas). Its tools/apply.ts
// writes the edits into data/backers.json; run this afterwards.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

interface Backer { id: string; name: string; group: string; lane: string; lane_later?: string; faction?: string; place?: string; years?: string; lore: string; bonus_name: string; bonus: string; later_bonus_name?: string; later_bonus?: string; catch: string; ruling: string }

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const DATA = path.join(ROOT, 'data', 'backers.json'), CHAPTER = path.join(ROOT, 'docs', 'white-paper', '04-faction-backers.md');
const LANES = ['fair', 'neutral', 'shark', 'hidden', 'rival'], RULINGS = ['waiting', 'approved', 'change', 'rejected'];
/** Each group's table: its heading for the lore, and whether it has the years. */
const TABLES: Record<string, { lore: string; years: boolean }> = {
  opening: { lore: 'Lore', years: false },
  today: { lore: 'Lore', years: true },
  'before-novels': { lore: 'What it is', years: true },
  'after-novels': { lore: 'What it is', years: true },
};
const NOTES: Record<string, string> = { waiting: ' *Proposed.*', change: ' *Needs changes.*' };

const cell = (words: string) => words.replace(/\s*\n\s*/g, ' ').replaceAll('|', '\\|').trim();
const bonus = (name = '', words = '') => `${name ? `**${cell(name)}:** ` : ''}${cell(words)}`;

function problems(all: Backer[]): string[] {
  const out: string[] = [], seen = new Set<string>();
  for (const b of all) {
    const say = (words: string) => out.push(`data/backers.json: ${b.id ?? 'a backer with no id'}: ${words}`);
    if (seen.has(b.id)) say('is there twice');
    seen.add(b.id);
    for (const field of ['id', 'name', 'lore', 'bonus_name', 'bonus', 'catch'] as const) if (typeof b[field] !== 'string') say(`${field} is missing`);
    if (!(b.group in TABLES)) say(`group "${b.group}" isn't one of ${Object.keys(TABLES).join(', ')}`);
    if (!LANES.includes(b.lane)) say(`lane "${b.lane}" isn't one of ${LANES.join(', ')}`);
    if (!RULINGS.includes(b.ruling)) say(`ruling "${b.ruling}" isn't one of ${RULINGS.join(', ')}`);
  }
  return out;
}

function table(all: Backer[], group: string): string {
  const { lore, years } = TABLES[group];
  const head = ['Backer', ...(years ? ['Years'] : []), lore, 'Game bonus', 'Game catch'];
  const rows = all.filter((b) => b.group === group && b.ruling !== 'rejected').map((b) => [
    `**${cell(b.name)}** (${b.lane}${b.lane_later ? `, ${cell(b.lane_later)}` : ''})${NOTES[b.ruling] ?? ''}`,
    ...(years ? [cell(b.years ?? '')] : []),
    cell(b.lore),
    [bonus(b.bonus_name, b.bonus) || 'None.', bonus(b.later_bonus_name, b.later_bonus)].filter(Boolean).join(' '),
    cell(b.catch),
  ]);
  return [head, head.map(() => '---'), ...rows].map((r) => `| ${r.join(' | ')} |`).join('\n');
}

const all = (JSON.parse(fs.readFileSync(DATA, 'utf8')) as { backers: Backer[] }).backers;
const wrong = problems(all), before = fs.readFileSync(CHAPTER, 'utf8');
let after = before;
if (!wrong.length) for (const group of Object.keys(TABLES)) {
  const open = `<!-- backers:${group} (written by tools/backers.ts from data/backers.json) -->`, close = `<!-- /backers:${group} -->`;
  const from = after.indexOf(open), to = after.indexOf(close);
  if (from < 0 || to < from) wrong.push(`04-faction-backers.md: the markers of "${group}" are missing`);
  else after = `${after.slice(0, from + open.length)}\n\n${table(all, group)}\n\n${after.slice(to)}`;
}
const check = process.argv.includes('--check');
if (!wrong.length && check && after !== before) wrong.push('04-faction-backers.md doesn\'t match data/backers.json. Run: node tools/backers.ts');
if (wrong.length) {
  console.error(wrong.join('\n'));
  process.exit(1);
}
if (!check) fs.writeFileSync(CHAPTER, after);
console.log(`Backers OK: ${all.length} in data/backers.json, and chapter 04 ${check ? 'matches' : 'is written from it'}.`);
