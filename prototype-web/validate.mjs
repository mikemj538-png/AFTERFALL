import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const html = await readFile(new URL('./index.html', import.meta.url), 'utf8');
const scriptStart = html.indexOf('<script>');
const scriptEnd = html.indexOf('</script>', scriptStart + 8);
assert.ok(scriptStart >= 0 && scriptEnd > scriptStart, 'Playable prototype must include its game loop script.');
new Function(html.slice(scriptStart + 8, scriptEnd));

for (const feature of [
  'AFTERFALL', 'ASHEN DISTRICT', 'Locate 3 supply caches',
  'OBJECTIVE: Survive the infected encounter', 'function update(dt)',
  'function draw()', 'function interact()', 'addEventListener("keydown"',
  'PRESS E TO SCAVENGE', 'function finish(win)'
]) {
  assert.ok(html.includes(feature), `Browser prototype is missing: ${feature}`);
}

process.stdout.write('AFTERFALL browser field test syntax and feature validation passed.\n');
