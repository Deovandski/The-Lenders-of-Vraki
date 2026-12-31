// The game's translations: game/i18n/<language>.po, which Godot reads. English is the source, and it isn't kept a second
// time: this tool collects it from the scripts, the data files and the world every time it runs. The same loop as the
// website's tools/i18n.ts:
//
//   node tools/game-i18n.ts status                    how much of each language is done
//   node tools/game-i18n.ts todo --lang ja [--max-words 3000] > work.json
//                                                     what still needs translating, with notes for the translator
//   node tools/game-i18n.ts apply work.json           save the "t" fields of a work file into game/i18n/ja.po
//   node tools/game-i18n.ts prune                     drop translations whose English no longer exists
//   node tools/game-i18n.ts pot [file]                every text as a gettext template (game/i18n/messages.pot, never committed)
//   node tools/game-i18n.ts pseudo --lang ar          a made-up translation, to look at the layout (game/tests/shots.tscn)
//   node tools/game-i18n.ts --check                   exit 1 when a text can't be collected or a translation is broken (CI)
//
// Needs the world (node tools/world.ts): the names of places and the history told in the book come from there.
//
// - A text with no translation shows in English, so a half-translated language still works.
// - A .po holds only what's translated, sorted by its English, and no notes: a change to the English never touches it.
// - In a work file, "t" is the translation, or a list with one form for each plural form of the language.
// - {name} is filled in by the game. A translation may put it anywhere, but has to have it.
// - The rules for translating and how each name is spelled are vraki-atlas's (tools/translation-rules.ts), and `todo` writes
//   their addresses into the work file. A place its glossary spells never shows up here (game/world/names.json). Write any
//   other as those rules say, and add it to that glossary: it wins as soon as it has the name.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { whereToLook } from './translation-rules.ts';

interface Text { en: string; many?: string; notes: string[]; from: string[]; name: boolean }
interface Language { id: string; name: string; locale: string; plural: string; font: string; done: number }
interface WorkItem { en: string; many?: string; note: string; t: string | string[] }
type Json = string | number | boolean | null | Json[] | { [key: string]: Json };

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const GAME = path.join(ROOT, 'game');
const STORE = path.join(GAME, 'i18n');
const LANGUAGES = path.join(GAME, 'data', 'languages.json');
/** Which fields of a data file the game shows. News has nothing but texts. */
const FIELDS: Record<string, string[] | 'all'> = {
  'game/data/achievements.json': ['name', 'about'],
  'game/data/backer_effects.json': ['text'],
  'game/data/chips.json': ['name', 'about'],
  'game/data/councils.json': ['title', 'text', 'label', 'note', 'won', 'lost'],
  'game/data/endings.json': ['name', 'text'],
  'game/data/gambits.json': ['name', 'about'],
  'game/data/gatherings.json': ['title', 'text', 'label', 'note', 'won', 'lost'],
  'game/data/influence.json': ['name', 'text'],
  'game/data/ledger.json': ['name'],
  'game/data/market.json': ['name', 'about'],
  'game/data/news.json': 'all',
  'game/data/rivals.json': ['name', 'about'],
  'game/data/sharks.json': ['name', 'about', 'calm', 'cross', 'why'],
  'game/data/sounds.json': ['for'],
  'game/data/stewards.json': ['work'],
  'game/data/traditions.json': ['name', 'about'],
  'game/data/tutorial.json': ['name', 'text', 'by_itself', 'title'],
  'data/backers.json': ['bonus_name', 'bonus', 'catch', 'lore', 'later_bonus_name', 'later_bonus'],
  'game/world/adventurers.json': ['name', 'does', 'says'],
  'game/world/factions.json': ['text'],
  'game/world/people.json': ['trades', 'traits'],
};
const ABOUT: Record<string, string> = {
  'game/data/chips.json': 'a chip: "name" is the word on it (as short as you can, it has to fit a phone), "about" the sentence it says when pressed',
  'game/data/gambits.json': 'a rule for a steward, "if this, then that". "name" is on a chip on a phone, as short as you can; a condition such as "Ire over" has its number right after it ("Ire over 40"). "about" says what it means',
  'game/data/ledger.json': 'a line in the graphs of money: what it came from or went to. One to three words, it stands beside a number on a phone',
  'game/data/market.json': 'something that makes a good dearer or cheaper: "name" is the word on a chip, "about" the sentence it says when pressed',
  'game/data/news.json': 'news, a warning or the steward\'s report. {nth} is "3rd"; {n} is the plain number, for languages that don\'t say it that way',
  'game/data/rivals.json': 'somebody who is sent to sit in an office and annoy everyone, with a line about them',
  'game/data/sharks.json': 'the rival loan sharks. "name" is a person: write it by sound, never by meaning. "about" introduces them, "calm" and "cross" are what they say to you, "why" is how two of them got on or fell out. Keep the jokes',
  'game/data/sounds.json': "Dev Mode's list: when a sound plays",
  'game/data/tutorial.json': 'the guide for new players: a small quest and what to do. Keep it as short as the English, it stands over the map on a phone',
  'game/world/adventurers.json': "a rank of adventurers and what it does, a kind of quest, a notice at an embassy, or what a famous adventurer is known for: names made of plain words are translated",
  'game/world/factions.json': 'the history of the world, told in the book in the year it happens',
  'game/world/people.json': "somebody's trade or what they're like, shown by itself; the same word for a woman and a man if the language has one",
};
/** Shown as it is in every language. */
const KEPT = ['The Lenders of Vraki'];

const args = process.argv.slice(2);
const option = (name: string): string | undefined => (args.includes(name) ? args[args.indexOf(name) + 1] : undefined);
const read = (file: string): string => fs.readFileSync(path.join(ROOT, file), 'utf8');
const json = (file: string): Json => JSON.parse(read(file)) as Json;
const languages = (json('game/data/languages.json') as unknown as { languages: Language[] }).languages.filter((l) => l.id !== 'en');
const words = (s: string): number => s.split(/\s+/).filter(Boolean).length;
const key = (en: string, many?: string): string => (many === undefined ? en : `${en}\0${many}`);
const slots = (s: string): string[] => [...new Set([...s.matchAll(/\{(\w+)\}/g)].map((m) => m[1]))];
const byEnglish = (a: string, b: string): number => {
  const bare = (s: string): string => s.replace(/^[^\p{L}\p{N}]+/u, '').toLowerCase();
  const [x, y] = [bare(a), bare(b)];
  return x < y ? -1 : x > y ? 1 : a < b ? -1 : a > b ? 1 : 0;
};

// ---------------------------------------------------------------- the English

const problems: string[] = [];

function collect(): Map<string, Text> {
  if (!fs.existsSync(path.join(GAME, 'world', 'names.json'))) throw new Error('No world yet. Run: node tools/world.ts');
  const texts = new Map<string, Text>();
  const add = (en: string, from: string, note = '', many?: string, name = false): void => {
    if (en === '') return;
    const t = texts.get(key(en, many)) ?? { en, ...(many === undefined ? {} : { many }), notes: [], from: [], name };
    if (note && !t.notes.includes(note)) t.notes.push(note);
    if (!t.from.includes(from)) t.from.push(from);
    texts.set(key(en, many), t);
  };
  scripts(add);
  // vraki-atlas may not have its rules for adventurers yet.
  for (const [file, fields] of Object.entries(FIELDS)) if (file !== 'game/world/adventurers.json' || fs.existsSync(path.join(ROOT, file))) data(json(file), file, fields, add);
  for (const name of (json('game/world/names.json') as { all: string[] }).all) add(name, 'game/world/names.json', "a name from the World Lore: write it as the rules say", undefined, true);
  return texts;
}

type Add = (en: string, from: string, note?: string, many?: string) => void;

function scripts(add: Add): void {
  const literal = '"((?:[^"\\\\]|\\\\.)*)"';
  const say = new RegExp(`Words\\.say\\(\\s*${literal}\\s*[,)]`, 'g');
  const count = new RegExp(`Words\\.count\\(\\s*${literal}\\s*,\\s*${literal}\\s*,`, 'g');
  const text = (s: string): string => JSON.parse(`"${s}"`) as string;
  const files = (fs.readdirSync(path.join(GAME, 'scripts'), { recursive: true }) as string[]).filter((f) => f.endsWith('.gd')).map((f) => `scripts/${f.replaceAll('\\', '/')}`).sort();
  for (const file of files) {
    let note = '';
    read(`game/${file}`).split('\n').forEach((line, i) => {
      const where = `game/${file}:${i + 1}`;
      const comment = line.match(/^\s*#\s*i18n:\s*(.*)$/);
      if (comment) { note = comment[1]; return; }
      if (/^\s*#/.test(line)) return;
      let rest = line, found = 0;
      for (const m of line.matchAll(say)) { add(text(m[1]), file, note); found++; }
      for (const m of line.matchAll(count)) { add(text(m[1]), file, note, text(m[2])); found++; }
      if (found !== [...line.matchAll(/Words\.(?:say|count)\(/g)].length) problems.push(`${where}: Words.say() and Words.count() need the English itself, on the same line, or it can't be collected`);
      if (note && !found) problems.push(`${where}: a "# i18n:" note stands right above the line with the text`);
      note = '';
      rest = rest.replace(say, 'Words(').replace(count, 'Words(');
      for (const m of rest.matchAll(/(?:Ui\.(?:text|label|title|button|main_button)|Toasts\.say|Modal\.(?:ask|tell))\(\s*"([^"]*[A-Za-z]{2}[^"]*)"/g)) {
        if (!KEPT.includes(m[1])) problems.push(`${where}: "${m[1]}" is shown without Words.say(), so it can't be translated`);
      }
      if (!/push_error|push_warning|print/.test(rest)) for (const m of rest.matchAll(/"([A-Z][a-z']+ [^"]*)"/g)) {
        if (!KEPT.includes(m[1])) problems.push(`${where}: "${m[1]}" looks like a text for the player. Put it in Words.say()`);
      }
    });
  }
}

function data(value: Json, file: string, fields: string[] | 'all', add: Add, at: string[] = []): void {
  if (Array.isArray(value)) { value.forEach((v) => data(v, file, fields, add, at)); return; }
  if (typeof value !== 'object' || value === null) return;
  if (value.ruling !== undefined && value.ruling !== 'approved') return;
  const here = typeof value.id === 'string' ? [value.id] : at;
  const note = (name: string): string => `${ABOUT[file] ?? `${path.basename(file, '.json')}: ${[...here, name].join(' › ')}`}`;
  if (typeof value.one === 'string' && typeof value.many === 'string') { add(value.one, file, note(''), value.many); return; }
  for (const [name, v] of Object.entries(value)) {
    if (name === '_about') continue;
    if (typeof v === 'string' && (fields === 'all' || fields.includes(name))) add(v, file, note(name));
    else if (Array.isArray(v) && Array.isArray(fields) && fields.includes(name) && v.every((x) => typeof x === 'string')) v.forEach((x) => add(x as string, file, note(name)));
    else data(v, file, fields, add, fields === 'all' ? [name] : [...here, name]);
  }
}

// ---------------------------------------------------------------- the translations

const forms = (l: Language): number => Number(l.plural.match(/nplurals=(\d+)/)![1]);
const quote = (s: string): string => JSON.stringify(s);

/** A .po as this tool writes it: one line per string. */
function load(l: Language): Map<string, string | string[]> {
  const out = new Map<string, string | string[]>();
  const file = path.join(STORE, `${l.id}.po`);
  if (!fs.existsSync(file)) return out;
  for (const entry of fs.readFileSync(file, 'utf8').split(/\n\s*\n/).slice(1)) {
    const part = (name: string): string | undefined => { const m = entry.match(new RegExp(`^${name} (".*")$`, 'm')); return m ? JSON.parse(m[1]) as string : undefined; };
    const en = part('msgid'), many = part('msgid_plural');
    if (!en) continue;
    const t = many === undefined ? part('msgstr') : Array.from({ length: forms(l) }, (_, i) => part(`msgstr\\[${i}\\]`) ?? '');
    if (t && (typeof t === 'string' || t.every(Boolean))) out.set(key(en, many), t);
  }
  return out;
}

function save(l: Language, done: Map<string, string | string[]>, texts: Map<string, Text>): void {
  const out = [
    `# The Lenders of Vraki in ${l.name}. Written by tools/game-i18n.ts: translate with its todo and apply.`,
    'msgid ""', 'msgstr ""', `"Language: ${l.locale}\\n"`, '"MIME-Version: 1.0\\n"', '"Content-Type: text/plain; charset=UTF-8\\n"',
    '"Content-Transfer-Encoding: 8bit\\n"', `"Plural-Forms: ${l.plural}\\n"`, '',
  ];
  for (const [k, t] of [...done].sort(([a], [b]) => byEnglish(a, b))) {
    const [en, many] = k.split('\0');
    out.push(`msgid ${quote(en)}`);
    if (typeof t === 'string') out.push(`msgstr ${quote(t)}`);
    else out.push(`msgid_plural ${quote(many)}`, ...t.map((form, i) => `msgstr[${i}] ${quote(form)}`));
    out.push('');
  }
  fs.mkdirSync(STORE, { recursive: true });
  fs.writeFileSync(path.join(STORE, `${l.id}.po`), out.join('\n'));
  // The game asks languages.json how far along a language is.
  const percent = Math.floor((100 * [...texts.values()].filter((t) => has(l, done, t)).length) / texts.size);
  const list = fs.readFileSync(LANGUAGES, 'utf8');
  fs.writeFileSync(LANGUAGES, list.replace(new RegExp(`("id": "${l.id}".*"done": )\\d+`), `$1${percent}`));
}

const spelled = json('game/world/names.json') as Record<string, Record<string, string>>;
const has = (l: Language, done: Map<string, string | string[]>, t: Text): boolean => done.has(key(t.en, t.many)) || (t.name && spelled[l.id]?.[t.en] !== undefined);

/** What's wrong with a translation, or "". */
function broken(l: Language, t: Text, given: string | string[]): string {
  if (Array.isArray(given) !== (t.many !== undefined)) return t.many === undefined ? 'one text, not a list' : `a list of ${forms(l)} forms`;
  if (Array.isArray(given) && given.length !== forms(l)) return `${forms(l)} forms, not ${given.length}`;
  const own = slots(t.en), all = new Set([...own, ...slots(t.many ?? ''), ...t.notes.flatMap(slots)]);
  // {nth} is English ("14th"); a form for one or two may leave the number out.
  const needed = own.filter((s) => s !== 'nth' && !(t.many !== undefined && s === 'n') && (t.many === undefined || slots(t.many).includes(s)));
  for (const form of [given].flat()) {
    const mine = slots(form);
    const extra = mine.find((s) => !all.has(s)), missing = needed.find((s) => !mine.includes(s));
    if (extra) return `{${extra}} isn't something the game fills in here`;
    if (missing) return `{${missing}} is missing`;
    if (own.includes('nth') && !mine.some((s) => s === 'nth' || s === 'n' || s === 'day')) return '{nth} is missing, or the plain number instead of it';
  }
  return '';
}

function language(): Language {
  const l = languages.find((x) => x.id === option('--lang'));
  if (!l) throw new Error(`--lang needs one of ${languages.map((x) => x.id).join(', ')}`);
  return l;
}

// ---------------------------------------------------------------- commands

function status(texts: Map<string, Text>): void {
  const all = [...texts.values()];
  console.log(`The game in English: ${all.length} texts, ${all.reduce((n, t) => n + words(t.en), 0).toLocaleString('en')} words`);
  for (const l of languages) {
    const done = load(l), n = all.filter((t) => has(l, done, t)).length, gone = [...done.keys()].filter((k) => !texts.has(k)).length;
    console.log(`${l.id}: ${Math.floor((100 * n) / all.length)}% (${n}/${all.length})${gone ? `, ${gone} whose English is gone` : ''}`);
  }
}

function todo(texts: Map<string, Text>): void {
  const l = language(), done = load(l), most = Number(option('--max-words') ?? Infinity), items: WorkItem[] = [];
  let n = 0;
  for (const t of [...texts.values()].filter((x) => !has(l, done, x)).sort((a, b) => a.from[0].localeCompare(b.from[0]))) {
    n += words(t.en);
    if (items.length && n > most) break;
    items.push({ en: t.en, ...(t.many === undefined ? {} : { many: t.many }), note: [...t.notes, `(${t.from.join(', ')})`].join(' '), t: t.many === undefined ? '' : Array.from({ length: forms(l) }, () => '') });
  }
  console.log(JSON.stringify({ lang: l.id, plural: l.plural, ...whereToLook(l.id), items }, null, 1));
}

function apply(texts: Map<string, Text>, file: string): void {
  const work = JSON.parse(fs.readFileSync(file, 'utf8')) as { lang: string; items: WorkItem[] };
  const l = languages.find((x) => x.id === work.lang);
  if (!l) throw new Error(`Unknown language ${work.lang}`);
  const done = load(l);
  let saved = 0, refused = 0;
  for (const item of work.items) {
    if (!item.t || (Array.isArray(item.t) && !item.t.some(Boolean))) continue;
    const t = texts.get(key(item.en, item.many));
    const why = !t ? 'the game no longer says this' : Array.isArray(item.t) && !item.t.every(Boolean) ? 'a form is empty' : broken(l, t, item.t);
    if (why) { refused++; console.error(`refused: ${why}: ${item.en.slice(0, 70)}`); continue; }
    done.set(key(item.en, item.many), item.t);
    saved++;
  }
  save(l, done, texts);
  console.log(`${l.id}: saved ${saved}${refused ? `, refused ${refused}` : ''}`);
  if (refused) process.exitCode = 1;
}

function prune(texts: Map<string, Text>): void {
  for (const l of languages) {
    const done = load(l), kept = new Map([...done].filter(([k]) => texts.has(k)));
    if (!done.size) continue;
    save(l, kept, texts);
    console.log(`${l.id}: dropped ${done.size - kept.size}`);
  }
}

function pot(texts: Map<string, Text>, file: string): void {
  const out = ['# The Lenders of Vraki: every text of the game, in English. Written by tools/game-i18n.ts.', 'msgid ""', 'msgstr ""', '"Content-Type: text/plain; charset=UTF-8\\n"', '"Content-Transfer-Encoding: 8bit\\n"', ''];
  for (const [, t] of [...texts].sort(([a], [b]) => byEnglish(a, b))) {
    out.push(...t.notes.map((n) => `#. ${n}`), ...t.from.map((f) => `#: ${f}`), `msgid ${quote(t.en)}`);
    out.push(...(t.many === undefined ? ['msgstr ""'] : [`msgid_plural ${quote(t.many)}`, 'msgstr[0] ""', 'msgstr[1] ""']), '');
  }
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, out.join('\n'));
  console.log(`${path.relative(ROOT, file)}: ${texts.size} texts`);
}

/** Letters of the language's own script (or accents and a third more of them), so a text nobody passed through Words, a
 *  label that's cut off and a letter without a font all show at once. */
function pseudo(texts: Map<string, Text>): void {
  const l = language();
  const letters: Record<string, string> = { ar: 'ابتثجحخدذرزسشصضطظعغفقكلمنهوي', th: 'กขคงจฉชซญดตถทธนบปผฝพฟมยรลวสหอ', hi: 'कखगघचछजझटठडढतथदधनपफबभमयरलवशसह', zh: '的一是不了人我在有他这中大来上国', ja: 'あいうえおかきくけこさしすせそたち', ko: '가나다라마바사아자차카타파하거너더' };
  const latin: Record<string, string> = { a: 'ä', e: 'é', i: 'ï', o: 'ø', u: 'ü', A: 'Å', E: 'É', I: 'Î', O: 'Ö', U: 'Û' };
  const dense = ['zh', 'ja', 'ko'].includes(l.id);
  const fake = (s: string): string => s.split(/(\{\w+\})/).map((part, i) => {
    if (i % 2) return part;
    if (letters[l.id]) return part.replace(dense ? /[A-Za-z']+/g : /[A-Za-z]/g, (w) => Array.from({ length: dense ? Math.ceil(w.length / 3) : 1 }, (_, n) => letters[l.id][(w.charCodeAt(0) + n) % letters[l.id].length]).join(''));
    return part.replace(/[aeiouAEIOU]/g, (c) => latin[c]).replace(/[A-Za-zÀ-ÿ]{4,}/g, (w) => w + w.slice(-Math.ceil(w.length / 3)));
  }).join('');
  const items = [...texts.values()].map((t) => ({ en: t.en, many: t.many ?? '', t: t.many === undefined ? [fake(t.en)] : Array.from({ length: forms(l) }, () => fake(t.many!)) }));
  const file = path.join(GAME, 'build', `pseudo-${l.id}.json`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify({ lang: l.id, locale: l.locale, items }));
  console.log(path.relative(ROOT, file));
}

/** Every character a font file has (its cmap table, formats 4 and 12). */
function letters(file: string): Set<number> {
  const b = fs.readFileSync(path.join(GAME, 'assets', 'fonts', file)), out = new Set<number>();
  const tables = Array.from({ length: b.readUInt16BE(4) }, (_, i) => 12 + 16 * i);
  const cmap = b.readUInt32BE(tables.find((t) => b.toString('latin1', t, t + 4) === 'cmap')! + 8);
  for (let i = 0; i < b.readUInt16BE(cmap + 2); i++) {
    const at = cmap + b.readUInt32BE(cmap + 4 + 8 * i + 4), format = b.readUInt16BE(at);
    if (format === 12) for (let g = 0; g < b.readUInt32BE(at + 12); g++) {
      for (let c = b.readUInt32BE(at + 16 + 12 * g); c <= b.readUInt32BE(at + 20 + 12 * g); c++) out.add(c);
    }
    if (format === 4) for (let seg = 0, n = b.readUInt16BE(at + 6); seg < n; seg += 2) {
      for (let c = b.readUInt16BE(at + 16 + n + seg); c <= b.readUInt16BE(at + 14 + seg); c++) if (c !== 0xffff) out.add(c);
    }
  }
  return out;
}

function check(texts: Map<string, Text>): void {
  const site = (json('site.config.json') as { languages: string[] }).languages.join(' '), game = languages.map((l) => l.id).join(' ');
  if (site !== game) problems.push(`game/data/languages.json has "${game}", and the website "${site}"`);
  for (const l of languages) for (const [k, t] of load(l)) {
    const text = texts.get(k), why = text ? broken(l, text, t) : '';
    if (why) problems.push(`game/i18n/${l.id}.po: ${why}: ${k.split('\0')[0].slice(0, 70)}`);
  }
  const latin = letters('AlegreyaSans-Medium.ttf');
  for (const l of languages) {
    const own = l.font ? letters(l.font) : latin;
    const lacks = (s: string): string => [...new Set(s)].filter((c) => !/[\s\p{Cf}]/u.test(c) && !latin.has(c.codePointAt(0)!) && !own.has(c.codePointAt(0)!)).join(' ');
    const fix = l.font ? ' Run python3 tools/game_fonts.py' : '';
    const said = lacks([...load(l).values()].flat().join('')), names = lacks(Object.values(spelled[l.id] ?? {}).join(''));
    if (said) problems.push(`game/i18n/${l.id}.po: the game's font has no ${said}.${fix}`);
    // The names come from HusbandOutWorld, whose changes shouldn't stop a pull request here.
    if (names) console.log(`::warning::${l.id}: the names use letters the game's font lacks: ${names}.${fix}`);
  }
  if (problems.length) { console.error(problems.join('\n')); process.exit(1); }
  console.log(`The game's ${texts.size} texts can all be translated, and no translation is broken.`);
}

const texts = collect();
switch (args[0]) {
  case 'status': status(texts); break;
  case 'todo': todo(texts); break;
  case 'apply': if (!args[1]) throw new Error('Which work file?'); apply(texts, args[1]); break;
  case 'prune': prune(texts); break;
  case 'pot': pot(texts, path.resolve(args[1] ?? path.join(STORE, 'messages.pot'))); break;
  case 'pseudo': pseudo(texts); break;
  case '--check': check(texts); break;
  default: console.error('status, todo --lang <code>, apply <file>, prune, pot, pseudo --lang <code> or --check'); process.exitCode = 1;
}
