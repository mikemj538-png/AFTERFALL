import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
const html = await readFile(new URL('./index.html', import.meta.url), 'utf8');
assert.ok(html.includes('three.module.js'), '3D prototype must load Three.js.');
assert.ok(html.includes('new THREE.WebGLRenderer'), '3D renderer is required.');
assert.ok(html.includes('const survivor=new THREE.Group()'), 'Survivor model is required.');
for (const feature of ['function update(dt)', 'function interact()', 'infected', 'SUPPLY CRATE SECURED', 'PRESS E TO EXTRACT', 'requestPointerLock', 'player.stamina']) assert.ok(html.includes(feature), 'Missing 3D feature: '+feature);
process.stdout.write('AFTERFALL 3D prototype source validation passed.\n');
