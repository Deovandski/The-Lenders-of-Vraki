// Runs the game's tests (game/tests/), several at a time, and says which failed. CI runs it too.
//
//   node tools/game-tests.ts                the quick ones, about a minute
//   node tools/game-tests.ts --full         also plays all 690 years with each kind of steward, and with one hired in every city (about five minutes on four cores)
//   node tools/game-tests.ts saves house    only those
//
// Needs Godot (node tools/godot.ts) and the world (node tools/world.ts). GODOT names another Godot than ~/godot/godot.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const GAME = path.join(path.dirname(path.dirname(fileURLToPath(import.meta.url))), 'game');
const GODOT = process.env.GODOT ?? path.join(os.homedir(), 'godot', 'godot');
const args = process.argv.slice(2);

interface Test { name: string; run: string[]; says: string; minutes: number }
const unit = (name: string): Test => ({ name, run: ['-s', `res://tests/test_${name}.gd`], says: `${name.toUpperCase()} OK`, minutes: 2 });
const years = (leaning: string, until?: number): Test => ({
  name: `${leaning} until ${until ?? 1390}`, run: ['-s', 'res://tests/full_run.gd', '--', ...leaning.split(' '), ...(until ? [`until=${until}`] : [])], says: 'FULL RUN OK', minutes: until ? 4 : 20,
});
const all: Test[] = [
  ...['world', 'lending', 'house', 'saves', 'sounds', 'words', 'links', 'dev', 'borrowers', 'chips', 'debts', 'vault', 'influence', 'ledger', 'market', 'dual', 'grants', 'rivals', 'adventurers', 'faces', 'stewards', 'gambits', 'tutorial', 'skies'].map(unit),
  { name: 'smoke', run: ['res://tests/smoke.tscn'], says: 'SMOKE OK', minutes: 3 },
  { name: 'map', run: ['res://tests/map.tscn', '--fixed-fps', '60'], says: 'MAP OK', minutes: 3 },
  { name: 'screens of Dev Mode', run: ['res://tests/dev_screens.tscn'], says: 'DEV SCREENS OK', minutes: 3 },
  { name: 'guide', run: ['res://tests/guide.tscn', '--fixed-fps', '60'], says: 'GUIDE OK', minutes: 3 },
  ...['fair', 'neutral', 'shark', 'shark hired', 'shark hired way=squeeze'].map((l) => years(l, args.includes('--full') ? undefined : 760)),
];
const named = args.filter((a) => !a.startsWith('--'));
const tests = named.length ? all.filter((t) => named.some((n) => t.name.startsWith(n))) : all;

function godot(run: string[], minutes: number): Promise<{ code: number | null; out: string }> {
  return new Promise((resolve) => {
    const child = spawn(GODOT, ['--headless', '--path', GAME, ...run], { timeout: minutes * 60_000, killSignal: 'SIGKILL' });
    let out = '';
    child.stdout.on('data', (d: Buffer) => { out += d.toString(); });
    child.stderr.on('data', (d: Buffer) => { out += d.toString(); });
    child.on('error', (e) => resolve({ code: 1, out: e.message }));
    child.on('close', (code) => resolve({ code, out }));
  });
}

if (!fs.existsSync(path.join(GAME, 'world', 'world.json'))) throw new Error('No world yet. Run: node tools/world.ts');
const imported = await godot(['--import'], 5);
if (imported.out.includes('SCRIPT ERROR')) { console.log(imported.out); process.exit(1); }

let failed = 0;
const waiting = [...tests];
await Promise.all(Array.from({ length: Math.max(2, Math.min(os.cpus().length, tests.length)) }, async () => {
  for (let t = waiting.shift(); t; t = waiting.shift()) {
    const began = Date.now();
    const { code, out } = await godot(t.run, t.minutes);
    const good = code === 0 && out.includes(t.says) && !out.includes('SCRIPT ERROR');
    if (!good) { failed++; console.log(`\n---- ${t.name} ----\n${out.trimEnd()}\n`); }
    console.log(`${good ? 'ok  ' : 'FAIL'}  ${t.name} (${Math.round((Date.now() - began) / 1000)} s)`);
  }
}));
console.log(failed ? `${failed} of ${tests.length} failed.` : `All ${tests.length} passed.`);
// How many passed, for the badge at the top of README.md (the job "badges" in .github/workflows/ci.yml).
if (process.env.GITHUB_OUTPUT && !named.length) fs.appendFileSync(process.env.GITHUB_OUTPUT, `passed=${tests.length - failed}/${tests.length}\n`);
process.exit(failed ? 1 : 0);
