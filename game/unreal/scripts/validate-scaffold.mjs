import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (relativePath) => readFile(path.join(root, relativePath), 'utf8');
const exists = async (relativePath) => access(path.join(root, relativePath));

const project = JSON.parse(await read('AFTERFALL.uproject'));
assert.equal(project.FileVersion, 3, 'Unexpected Unreal project file version.');
assert.ok(
  project.Modules.some((module) => module.Name === 'Afterfall' && module.Type === 'Runtime'),
  'AFTERFALL runtime module is missing.'
);

const requiredFiles = [
  'Source/Afterfall.Target.cs',
  'Source/AfterfallEditor.Target.cs',
  'Source/AfterfallServer.Target.cs',
  'Source/Afterfall/Afterfall.Build.cs',
  'Source/Afterfall/Afterfall.cpp',
  'Source/Afterfall/Player/AfterfallCharacter.h',
  'Source/Afterfall/Player/AfterfallCharacter.cpp',
  'Source/Afterfall/Player/AfterfallTestInfected.h',
  'Source/Afterfall/Player/AfterfallTestInfected.cpp',
  'Source/Afterfall/World/AfterfallGameMode.h',
  'Source/Afterfall/World/AfterfallGameMode.cpp',
  'Source/Afterfall/World/AfterfallGreyboxWorld.h',
  'Source/Afterfall/World/AfterfallGreyboxWorld.cpp',
  'Source/Afterfall/UI/AfterfallHUD.h',
  'Source/Afterfall/UI/AfterfallHUD.cpp',
  'Config/DefaultEngine.ini',
  'Config/DefaultInput.ini'
];
for (const file of requiredFiles) await exists(file);

const targetContracts = [
  ['Source/Afterfall.Target.cs', 'AfterfallTarget', 'TargetType.Game'],
  ['Source/AfterfallEditor.Target.cs', 'AfterfallEditorTarget', 'TargetType.Editor'],
  ['Source/AfterfallServer.Target.cs', 'AfterfallServerTarget', 'TargetType.Server']
];

for (const [file, className, targetType] of targetContracts) {
  const source = await read(file);
  assert.ok(source.includes(`public class ${className} : TargetRules`), `${file} has an unexpected target class.`);
  assert.ok(source.includes(`Type = ${targetType}`), `${file} must declare ${targetType}.`);
  assert.ok(source.includes('ExtraModuleNames.Add("Afterfall")'), `${file} must include the Afterfall module.`);
}

const buildRules = await read('Source/Afterfall/Afterfall.Build.cs');
for (const dependency of ['Core', 'CoreUObject', 'Engine', 'InputCore']) {
  assert.ok(buildRules.includes(`"${dependency}"`), `Unreal module dependency ${dependency} is missing.`);
}

const characterHeader = await read('Source/Afterfall/Player/AfterfallCharacter.h');
const characterSource = await read('Source/Afterfall/Player/AfterfallCharacter.cpp');
assert.ok(characterHeader.includes('AFTERFALL_API AAfterfallCharacter'), 'Exported character class declaration is missing.');
assert.ok(characterHeader.includes('UCLASS()'), 'Character must be a reflected Unreal class.');
assert.ok(characterHeader.includes('UPROPERTY(VisibleAnywhere'), 'Camera components must be exposed for editor inspection.');
assert.ok(characterHeader.includes('GetMaxHealth() const'), 'HUD-facing max health accessor is missing.');
assert.ok(characterSource.includes('ToggleCameraPerspective'), 'Camera perspective toggle implementation is missing.');
assert.ok(characterSource.includes('BindAction(TEXT("ToggleCamera")'), 'Camera perspective action binding is missing.');
assert.ok(characterSource.includes('CreateDefaultSubobject<USpringArmComponent>'), 'Third-person camera boom is missing.');
assert.ok(characterSource.includes('CreateDefaultSubobject<UCameraComponent>'), 'Follow camera is missing.');
assert.ok(characterSource.includes('ProxyTorso') && characterSource.includes('ProxyHead'), 'Visible placeholder survivor body is missing.');
assert.ok(characterSource.includes('BindAxis(TEXT("MoveForward")'), 'Forward movement input is missing.');
assert.ok(characterSource.includes('BindAxis(TEXT("MoveRight")'), 'Strafe movement input is missing.');
assert.ok(characterSource.includes('StartSprinting') && characterSource.includes('StopSprinting'), 'Sprint input implementation is missing.');
assert.ok(characterSource.includes('BindAction(TEXT("Jump")'), 'Jump input is missing.');
assert.ok(characterHeader.includes('TakeDamage(') && characterSource.includes('CurrentHealth - AppliedDamage'), 'Survivor health/damage handling is missing.');

const infectedSource = await read('Source/Afterfall/Player/AfterfallTestInfected.cpp');
assert.ok(infectedSource.includes('AddMovementInput') && infectedSource.includes('GetPlayerCharacter'), 'Test infected chase behavior is missing.');
assert.ok(infectedSource.includes('ApplyDamage'), 'Test infected attack behavior is missing.');

const inputConfig = await read('Config/DefaultInput.ini');
for (const key of ['Key=W', 'Key=A', 'Key=S', 'Key=D', 'Key=MouseX', 'Key=MouseY', 'Key=SpaceBar', 'Key=LeftShift', 'Key=V']) {
  assert.ok(inputConfig.includes(key), `Input mapping ${key} is missing.`);
}

const gameModeHeader = await read('Source/Afterfall/World/AfterfallGameMode.h');
const gameModeSource = await read('Source/Afterfall/World/AfterfallGameMode.cpp');
assert.ok(gameModeHeader.includes('AAfterfallGameMode'), 'Game mode class declaration is missing.');
assert.ok(gameModeSource.includes('DefaultPawnClass = AAfterfallCharacter::StaticClass()'), 'Game mode must use the AFTERFALL survivor character.');
assert.ok(gameModeSource.includes('HUDClass = AAfterfallHUD::StaticClass()'), 'Game mode must use the prototype HUD.');
assert.ok(gameModeSource.includes('ChoosePlayerStart_Implementation'), 'Game mode must create a runtime player start.');
assert.ok(gameModeSource.includes('SpawnActor<AAfterfallGreyboxWorld>'), 'Game mode must spawn the greybox world.');

const hudSource = await read('Source/Afterfall/UI/AfterfallHUD.cpp');
assert.ok(hudSource.includes('GetCurrentHealth') && hudSource.includes('GetMaxHealth'), 'HUD must display survivor health.');
assert.ok(hudSource.includes('OBJECTIVE: Survive the infected encounter'), 'Prototype objective text is missing.');

const greyboxSource = await read('Source/Afterfall/World/AfterfallGreyboxWorld.cpp');
assert.ok(greyboxSource.includes('BuildTestDistrict') && greyboxSource.includes('AddInstance'), 'Procedural greybox district is missing.');
assert.ok(greyboxSource.includes('SpawnActor<AAfterfallTestInfected>'), 'Greybox must spawn a test infected.');

const gameModeConfig = await read('Config/DefaultEngine.ini');
assert.ok(gameModeConfig.includes('GameDefaultMap=/Engine/Maps/Entry'), 'A valid engine fallback game map must be configured.');
assert.ok(gameModeConfig.includes('GlobalDefaultGameMode=/Script/Afterfall.AfterfallGameMode'), 'Default game mode configuration is missing.');

process.stdout.write('AFTERFALL first-playable source validation passed. This static check does not compile or launch Unreal C++.');
