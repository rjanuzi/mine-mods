# Minecraft Bedrock Add-On Development

These instructions apply throughout this repository. Minecraft: Bedrock Edition uses
Add-Ons (resource packs, behavior packs, and optional scripts), not Java Edition
mods or server-plugin APIs. Keep changes focused, preserve existing content, and
use the simplest data-driven solution that meets the requirement.

This guide summarizes the main practices from Microsoft's Creator Documentation.
It is a starting point, not a substitute for checking version-sensitive component
properties, API availability, and experimental status against the target release.
Prefer stable features; use preview or experimental features only when explicitly
requested and document their requirements.

## Plan the feature

- **Resource pack:** client-facing assets, including textures, models, materials,
  animations, sounds, UI, and localized text. It can override existing assets.
- **Behavior pack:** gameplay definitions, including items, blocks, entities,
  recipes, loot, spawn rules, and trade tables.
- **Both:** custom gameplay content with custom visuals normally needs a behavior
  definition and its matching resource assets. A PNG or texture atlas entry alone
  does not register a new item, block, or entity.
- **Commands/functions:** useful for simple world logic and testing. Use Bedrock
  syntax, not Java command syntax.
- **Script API:** use JavaScript when events, timing, or dynamic behavior exceed
  what content definitions and commands can express. Do not add a script engine
  dependency for a purely visual or data-driven change.

Before editing, identify the target game version, relevant pack(s), existing
identifiers, file references, deployment method, and in-game acceptance criteria.
Avoid replacing vanilla definitions unless overriding them is intentional.

## Pack layout

A typical add-on can contain these separate pack roots; only create folders and
files needed for the feature:

```text
resource pack/
  manifest.json
  pack_icon.png
  texts/en_US.lang
  textures/item_texture.json
  textures/terrain_texture.json
  textures/items/
  textures/blocks/
  entity/
  models/entity/
  animations/
  animation_controllers/
  render_controllers/
  attachables/

behavior pack/
  manifest.json
  items/
  blocks/
  entities/
  recipes/
  loot_tables/
  spawn_rules/
  functions/
  scripts/
```

- Each pack's `manifest.json` is at its own root. Resource and behavior packs
  are separate packs, not interchangeable directories.
- Follow the exact directory, filename, identifier, and JSON shape required by
  the content type. JSON references inside packs use forward slashes even on
  Windows; filesystem paths in Windows commands use backslashes.
- Use a project namespace such as `craftcity:example` for new identifiers.
  Keep IDs consistent across definitions and references. Reserve `minecraft:`
  for vanilla content or deliberate overrides.
- Content files often have their own `format_version`, separate from the pack
  manifest version. Select one supported by the target game and the components
  used; do not blindly copy the version from an older tutorial.
- Use valid JSON and validate applicable schemas. Check referenced files,
  capitalization, names, UUIDs, and identifiers as well as syntax.

## Manifests and dependencies

- Stable resource and behavior packs normally use manifest `format_version: 2`.
  Version 3 and its pack settings are documented as preview; do not assume they
  are stable. Skin packs and world templates have their own requirements.
- A pack header has a name, description, UUID, version, and
  `min_engine_version`. Resource and behavior packs require the latter.
  Microsoft's manifest reference recommends the highest available engine version
  when creating a pack; in all cases choose a version consistent with the
  intended target and features instead of copying a tutorial value.
- A resource module has type `resources`; a behavior module has type `data`.
  Each pack header and each module needs its own distinct UUID. Generate UUIDs
  locally, and preserve existing UUIDs when updating a pack.
- Pack versions and module versions in v2 use `[major, minor, patch]` arrays.
  Increase versions appropriately when publishing. For a pack imported again,
  Minecraft uses the header version to decide whether it replaces the previous
  imported pack; the documented replacement requires a higher version.
- A behavior pack that requires a resource pack may declare a dependency using
  the resource pack's **header** UUID and matching pack version. Update dependent
  version references when publishing a new version.
- A scripted behavior pack needs a `script` module with a unique UUID,
  `language: "javascript"`, and an `entry` path to the deployed JavaScript.
  Declare each built-in Script API dependency by `module_name` and a compatible
  version, such as `@minecraft/server`. Pack dependencies use a UUID instead.

## Resources, textures, and localization

- Place images in the expected resource-pack path, usually under `textures/`.
  Use valid PNG images, and use dimensions suited to the asset; 16 x 16 is the
  standard starting point for simple item icons and full-block textures.
- For a custom item icon, register a texture key under `texture_data` in
  `textures/item_texture.json`. The `textures` value is the resource-pack-relative
  path without `.png`, for example `textures/items/coin`. The item definition's
  `minecraft:icon` must refer to the **key**, not the image path. The current
  item component reference supports a `textures.default` key or a simple string.
  `textures.default` requires item `format_version` 1.20.60 or later; earlier
  item formats use different icon syntax. Set the behavior pack's minimum engine
  version consistently. The older `texture` property is deprecated in newer formats.
- For custom blocks, `textures/terrain_texture.json` maps friendly texture keys
  to image paths. Reference those keys in the block's material instances and
  use the geometry and components required by the target version.
- Put localized strings in `texts/<locale>.lang`, one `key=value` per line.
  `en_US.lang` is a useful fallback. When a component uses a localization key,
  its value must match the key in the language file exactly; a name entry alone
  does not create an item. Entity names use keys such as
  `entity.<namespace>:<name>.name`; custom blocks can use
  `tile.<namespace>:<name>.name`.
- Resource packs stack. A higher-priority pack can override matching assets in
  lower-priority packs. If a texture appears unchanged, check activation, pack
  priority, atlas keys, paths, file format, and whether the content uses it.

## Gameplay definitions

### Items

1. Define the namespaced `minecraft:item` in a behavior-pack `items/` JSON file.
   Choose the supported format version and relevant components, such as
   `minecraft:icon`, `minecraft:display_name`, and `minecraft:max_stack_size`.
2. Add the icon image and the matching item atlas key in the resource pack.
   For a localized name, reference a language-file key from
   `minecraft:display_name.value`.
3. Configure the creative inventory category if needed. Add recipes or loot
   separately only when requested. A special held or worn 3D appearance may
   require an attachable, geometry, textures, and render definitions.
4. Activate both required packs and test with `/give @s namespace:item` in a
   cheats-enabled test world. Check the inventory icon, name, and intended use.

### Blocks

- Define `minecraft:block` in behavior-pack `blocks/` with a namespaced
  identifier and the appropriate components. Register textures in the resource
  pack and connect their atlas keys through material instances.
- Use explicit geometry appropriate to the target release; Microsoft's custom
  block tutorial states that custom blocks need explicit geometry from 1.21.80.
  Block visual components in the behavior pack can override visual settings in
  resource-pack `blocks.json`; that file may still be needed for sounds.
- Test giving, placing, breaking, collision, appearance, and drops as relevant.

### Entities

- A new entity uses a behavior-pack server definition in `entities/` and a
  resource-pack client definition in `entity/`, sharing the same identifier.
  Configure spawn/summon flags and behavior components deliberately.
- Link the client entity to its geometry, texture, material, render controller,
  animations, and optional spawn-egg appearance. Texture references typically
  omit the image extension; geometry references use geometry identifiers.
- Add entity and spawn-egg translations where needed. Test spawning/summoning,
  appearance, animations, and behavior in the appropriate game mode.

### Molang and commands

- Molang is a compact expression language embedded in supported content fields;
  it can query state and calculate animation or behavior values. It is not
  JavaScript, and available queries depend on their execution context.
- Commands run from chat start with `/`; arguments and selectors depend on the
  Bedrock command. Use in-game autocomplete and `/help` when testing. Commands
  generally require cheats and suitable permissions; enabling cheats disables
  achievements in that world. Test in a disposable world.

## Scripts and TypeScript

- Minecraft runs JavaScript from the behavior-pack script entry point. TypeScript
  is development source and must be compiled and deployed as JavaScript to the
  path in the manifest. Follow an existing build workflow rather than adding one
  for unrelated work.
- Match installed type definitions and manifest module dependencies to versions
  supported by the target game. Check each API's stable/preview status; a stable
  documentation view does not make every experimental API stable.
- Use supported event subscriptions and `system` scheduling. Before-events may
  run in read-only mode: perform cancellation in the before-event handler, and
  defer world mutations with `system.run` where appropriate.
- Avoid expensive work on every tick. Use intervals for periodic work and
  `system.runJob` for suitable long-running, incremental work. Handle expected
  failure cases and report errors rather than silently ignoring them.
- Reload scripts with `/reload` when supported, or leave and reopen the world.
  A reload is not a substitute for testing pack activation, resources, or
  initialization. Check the content log and script errors after exercising code.

## Install, package, and test

- Current Windows stable Bedrock development packs live under
  `%APPDATA%\Minecraft Bedrock\users\shared\games\com.mojang`, in
  `development_resource_packs` and `development_behavior_packs`. Current Preview
  uses `%APPDATA%\Minecraft Bedrock Preview\users\shared\games\com.mojang`.
  Older UWP installations used a different `LocalState` path. Confirm the
  actual installation and target before deploying.
- Install only the intended pack, then activate it in the world's Resource Packs
  and/or Behavior Packs settings. A pack appearing in a menu does not prove its
  content is working. Do not delete unrelated packs or worlds; warn before any
  deployment step that replaces existing files.
- A `.mcpack` imports a pack; a `.mcaddon` imports an add-on's packs. Importing
  them does not create or start a flat world. A `.mcworld` imports a world,
  potentially with its add-ons, into the Play menu; select the imported world to
  play it. Reimporting a world can create another copy rather than updating an
  existing test world.
- For a reproducible test, create a flat world, activate the required packs,
  and use creative mode and cheats only when needed. Microsoft's Creator Tools
  tutorial also describes **Run > Flat World with Packs**, which generates a
  world for import; the imported world is then selected in Minecraft. Never send
  repository contents to an external service without authorization.
- Validate JSON and cross-file references, then run any relevant repository
  tests/builds. Load the pack in the target Minecraft version and exercise the
  actual feature, including both normal and relevant edge cases.
- Enable **Content Log File** and/or **Content Log GUI** in Minecraft's Creator
  settings. Inspect errors and warnings while loading and using the content;
  Windows stable logs are under `%APPDATA%\Minecraft Bedrock\logs\`. The profile
  screen shows the active log path. Report clearly when in-game testing was not
  possible rather than treating static validation as proof.
- For troubleshooting, check pack root layout, manifest UUIDs and versions,
  dependencies, activation, format versions, identifiers, texture keys and
  paths, pack priority, target game version, and the Content Log.

## Repository-specific notes

- `craftcity/` contains the resource pack at its root and a separate behavior
  pack in `craftcity/behavior_pack/`. The `craftcity:moeda_de_1_real` item
  references the resource pack's `moeda_de_1_real` texture key.
- `craftcity/install.bat` deploys both packs to the Windows stable development
  folders. It removes existing folders named `craftcity` from all three
  development pack directories before copying; inspect its effects and warn the
  user before running it against a real installation.

## References for details and version checks

- [Creator Documentation](https://learn.microsoft.com/en-us/minecraft/creator/?view=minecraft-bedrock-stable)
  and [Getting started](https://learn.microsoft.com/en-us/minecraft/creator/documents/gettingstarted?view=minecraft-bedrock-stable)
- [Resource packs](https://learn.microsoft.com/en-us/minecraft/creator/documents/resourcepack?view=minecraft-bedrock-stable),
  [behavior packs](https://learn.microsoft.com/en-us/minecraft/creator/documents/behaviorpack?view=minecraft-bedrock-stable),
  and [manifest reference](https://learn.microsoft.com/en-us/minecraft/creator/reference/content/addonsreference/packmanifest?view=minecraft-bedrock-stable)
- [Custom items](https://learn.microsoft.com/en-us/minecraft/creator/documents/addcustomitems?view=minecraft-bedrock-stable),
  [item icon component](https://learn.microsoft.com/en-us/minecraft/creator/reference/content/itemreference/examples/itemcomponents/minecraft_icon?view=minecraft-bedrock-stable),
  [custom blocks](https://learn.microsoft.com/en-us/minecraft/creator/documents/addcustomdieblock?view=minecraft-bedrock-stable),
  and [custom entities](https://learn.microsoft.com/en-us/minecraft/creator/documents/introductiontoaddentity?view=minecraft-bedrock-stable)
- [Molang](https://learn.microsoft.com/en-us/minecraft/creator/reference/content/molangreference/?view=minecraft-bedrock-stable),
  [commands](https://learn.microsoft.com/en-us/minecraft/creator/documents/commandsintroduction?view=minecraft-bedrock-stable),
  and [command reference](https://learn.microsoft.com/en-us/minecraft/creator/commands/?view=minecraft-bedrock-stable)
- [Scripting introduction](https://learn.microsoft.com/en-us/minecraft/creator/documents/scripting/introduction?view=minecraft-bedrock-stable),
  [TypeScript](https://learn.microsoft.com/en-us/minecraft/creator/documents/scripting/next-steps?view=minecraft-bedrock-stable),
  [scheduling](https://learn.microsoft.com/en-us/minecraft/creator/documents/scripting/system-run-guide?view=minecraft-bedrock-stable),
  and [Script API reference](https://learn.microsoft.com/en-us/minecraft/creator/scriptapi/?view=minecraft-bedrock-stable)
- [Schemas](https://learn.microsoft.com/en-us/minecraft/creator/reference/content/schemasreference/?view=minecraft-bedrock-stable),
  [vanilla content](https://learn.microsoft.com/en-us/minecraft/creator/reference/content/vanillalistingsreference/?view=minecraft-bedrock-stable),
  [Creator Tools](https://learn.microsoft.com/en-us/minecraft/creator/documents/mctoolsoverview?view=minecraft-bedrock-stable),
  and [Content Log](https://learn.microsoft.com/en-us/minecraft/creator/documents/contenterrorlog?view=minecraft-bedrock-stable)

Documentation reviewed: 2026-12-24.
