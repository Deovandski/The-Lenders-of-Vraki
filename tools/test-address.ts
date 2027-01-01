// Moving the website to another address and back (tools/address.ts), in a copy in the temp folder. Run with `npm test`.
// From Deovandski-repo-template (tools/test-new-repo.ts).
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';

const ROOT = path.join(import.meta.dirname, '..');
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'address-'));
// While coverage is measured (npm run test:report) the copy stays: Node reads it again once every test is done.
if (!process.env.NODE_V8_COVERAGE) after(() => fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 }));

const files = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard'], { cwd: ROOT, encoding: 'utf8' })
  .split('\0').filter((f) => /\.(json|md|ts)$/.test(f) && fs.existsSync(path.join(ROOT, f)));
for (const f of files) fs.cpSync(path.join(ROOT, f), path.join(temp, f));
fs.symlinkSync(path.join(ROOT, 'node_modules'), path.join(temp, 'node_modules'), 'junction');

const read = (dir: string, file: string): string => fs.readFileSync(path.join(dir, file), 'utf8');
const move = (to: string): string => execFileSync(process.execPath, [path.join(temp, 'tools', 'address.ts'), to], { cwd: temp, encoding: 'utf8' });

test('a move to another address and back leaves everything as it was', () => {
  const { site, base } = JSON.parse(read(ROOT, 'site.config.json')) as { site: string; base: string };
  const changed = (): string[] => files.filter((f) => read(temp, f) !== read(ROOT, f));
  move('https://somewhere.example.com/game/');
  const moved = JSON.parse(read(temp, 'site.config.json')) as { site: string; base: string };
  assert.deepEqual([moved.site, moved.base], ['https://somewhere.example.com', '/game']);
  for (const file of ['PRIVACY.md', 'game/data/links.json']) {
    assert.ok(changed().includes(file), file);
    assert.ok(!read(temp, file).includes(`${site}${base}/`), `${file} still has the old address`);
  }
  move(`${site}${base}/`);
  assert.deepEqual(changed(), []);
});

test('what is no address of a website is refused', () => {
  assert.throws(() => move('ftp://somewhere.example.com/'), /Not a website's address/);
});
