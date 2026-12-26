import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (relativePath) => readFile(path.join(root, relativePath), 'utf8');
const exists = async (relativePath) => access(path.join(root, relativePath));

const project = JSON.parse(await read('AFTERFALL.uproject'));
assert.equal(project.FileVersion, 3, 'Unexpected Unreal project file version.');
assert.ok(project.Modules.some((module) => module.Name === 'Afterfall' && module.Type === 'Runtime'),
  'AFTERFALL runtime module is missing from the project descriptor.');

const requiredFiles = [
  'Source/Afterfall.Target.cs',
  'Source/AfterfallEditor.Target.cs',
  'Source/AfterfallServer.Target.cs',
  'Source/Afterfall/Afterfall.Build.cs',
  'Source/Afterfall/Afterfall.cpp',
  'Source/Afterfall/Player/AfterfallCharacter.h',
  'Source/Afterfall/Player/AfterfallCharacter.cpp',
  'Source/Afterfall/World/AfterfallGameMode.h',
  'Source/Afterfall/World/AfterfallGameMode.cpp',
  'Config/DefaultEngine.ini'
];
for (const file of requiredFiles) await exists(file);

const serverTarget = await read('Source/AfterfallServer.Target.cs');
assert.match(serverTarget, /Type\\s*=\\s*TargetType\\.Server/,
  'Dedicated server target must use TargetType.Server.');
const characterHeader = await read('Source/Afterfall/Player/AfterfallCharacter.h');
const characterSource = await read('Source/Afterfall/Player/AfterfallCharacter.cpp');
assert.match(characterHeader, /AFTERFALL_API AAfterfallCharacter/, 'Exported character class declaration is missing.');
assert.match(characterSource, /ToggleCameraPerspective/, 'Camera perspective toggle implementation is missing.');
const gameModeConfig = await read('Config/DefaultEngine.ini');
assert.match(gameModeConfig, /GlobalDefaultGameMode=\\/Script\\/Afterfall\\.AfterfallGameMode/, 'Default game mode configuration is missing.');
process.stdout.write('AFTERFALL Unreal project scaffold validation passed.\\n');
