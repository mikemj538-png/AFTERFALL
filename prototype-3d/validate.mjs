import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
const html = await readFile(new URL('./index.html', import.meta.url), 'utf8');
const start = html.indexOf('<script type="module">');
const end = html.indexOf('</script>', start);
assert.ok(start >= 0 && end > start, '3D module script is required.');
let source = html.slice(start + '<script type="module">'.length, end);
assert.ok(source.trimStart().startsWith('import '), 'Three.js module imports are required.');
source = source.replace(/^import\s+.*?;\s*$/gm, '');
new Function(source);
for (const feature of ['three.module.js', 'new THREE.WebGLRenderer', 'const survivor=new THREE.Group()', 'function update(dt)', 'function interact()', 'infected', 'SUPPLY CRATE SECURED', 'PRESS E TO EXTRACT', 'requestPointerLock', 'player.stamina', 'const workbench=new THREE.Group()', 'FIELD MEDICAL KIT CRAFTED', '4 SCRAP REQUIRED', 'nearWorkbench', 'function renderInventory()', 'SURVIVOR LOADOUT', 'missionSlots', 'resourceSlots', 'gearSlots', "k==='i'", 'closeInventory', 'const gearCatalog=', 'function makeGearPickup(', 'gearInventory', 'equipped[slotKey]', 'staminaGear', 'const armor=', 'PRESS E TO RECOVER GEAR', 'GLTFLoader', 'MeshoptDecoder', 'https://cdn.3dassets.dev/assets/19362/v1/model.glb', 'https://3d.verdagris.com/assets/character-zombie/model.glb', 'new THREE.AnimationMixer(model)', 'model.rotation.y=0', 'gltf.animations.find(a=>/walk/i.test(a.name))', 'function applyVisibleGear()', 'const visualGear=new THREE.Group()', 'function applyVisibleGear()', 'jacketVisual.visible=outer===', 'helmetVisual.visible=headGear===', 'trailL.visible=feet===', 'player.crouched=false', 'player.crouched?\'CROUCHED\':\'STANDING\'', 'player.crouched?.78:1', 'player.crouched?5.5:13', 'CROUCHING · LOWER DETECTION RANGE', 'k===\'c\'', 'Enterable abandoned clinic', 'const clinicFloor=', 'clinicLamp', 'makePickup(3,48,\'medical\')]) {
  assert.ok(html.includes(feature), 'Missing 3D feature: ' + feature);
}
process.stdout.write('AFTERFALL 3D prototype syntax and feature validation passed.\\n');
