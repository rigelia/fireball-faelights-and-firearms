# Project Specification

## Overview

This repository is a Godot 4.6 2D platformer / Metroidvania prototype written in GDScript. The current game concept is an amnesiac wizard in a hostile semi-futuristic city who uses an elemental gun after losing their spellcasting ability.

The intended core loop is:

1. Traverse a level and reach its endpoint with more than 0 HP.
2. Avoid terrain hazards, traps, holes, puzzles, and hostile encounters.
3. Fight enemies for loot or currency.
4. Progress through gated Metroidvania-style upgrades and boss defeats.

The current implementation is an early gameplay foundation. It includes player movement, mouse aiming, a hitscan elemental gun, ammo / reload behavior, muzzle particles, a drawn gun HUD, health / shield / elemental damage infrastructure, status effect infrastructure, and tilemap level scenes.

## Technology

- Engine: Godot 4.6
- Renderer: Forward Plus
- Windows rendering driver: D3D12
- Physics: Jolt Physics, with physics interpolation enabled
- Language: GDScript
- Art source: imported pixel-art assets, including "Another Metroidvania Asset Pack Vol. 1 ver. 1.7" and custom player sprites
- Enabled plugin: `res://addons/godot_ai/plugin.cfg`

## Project Layout

- `project.godot`: Godot project settings, input map, autoloads, plugin settings, physics, and rendering settings.
- `gameDesignDocument.txt`: preliminary game requirements and story outline.
- `CLAUDE.md`: existing project notes and conventions. Some values in this file appear stale compared with the current code.
- `autoloads/element_system.gd`: global element enum and damage multiplier lookup.
- `resources/status_effect.gd`: base `StatusEffect` resource contract.
- `entities/entity.gd`: base entity class for health, shield, elemental damage, status effects, and death signals.
- `entities/player.gd`: player movement, aiming, camera offset, shooting, ammo, reload, element selection, effects, and HUD updates.
- `entities/player.tscn`: player scene hierarchy, sprites, collision, camera, gun HUD, and gun particle nodes.
- `scripts/gun_hud.gd`: custom Node2D drawing code for ammo/reload/element indicator.
- `scripts/camera.gd`: currently an empty Camera2D script attached to the player's Camera2D.
- `scenes/dungeonTiles.tscn`: reusable TileMapLayer scene with tile set sources and collision polygons.
- `scenes/level_1.tscn`: sample level using background/foreground tile layers and the player instance.
- `scenes/main.tscn`: empty Node2D scene.
- `testZone.tscn`: small test scene containing the player and a tilemap instance.
- `assets/`: player sprites and a large imported Metroidvania asset pack.

## Runtime Entry Points

No `run/main_scene` is configured in `project.godot`. The existing playable scenes appear to be:

- `res://scenes/level_1.tscn`
- `res://testZone.tscn`

`res://scenes/main.tscn` currently contains only an empty `Node2D`.

## Input Map

Configured actions in `project.godot`:

| Action | Binding |
| --- | --- |
| `move_left` | A, Left Arrow |
| `move_right` | D, Right Arrow |
| `jump` | Space |
| `shoot` | Left Mouse Button |
| `reload` | R |

Additional element selection is handled directly in `entities/player.gd` through raw key codes:

| Key | Queued element |
| --- | --- |
| 1 | None |
| 2 | Fire |
| 3 | Water |
| 4 | Ice |
| 5 | Lightning |
| 6 | Earth |

Element selection changes `_next_element`. The gun switches `_current_element` to `_next_element` only when reload finishes.

## Autoloads

`project.godot` registers:

- `ElementSystem`: `res://autoloads/element_system.gd`
- `_mcp_game_helper`: `res://addons/godot_ai/runtime/game_helper.gd`

`ElementSystem` is required by `Entity`, `Player`, and `GunHUD`.

## Element System

`ElementSystem.Element` defines:

- `NONE`
- `FIRE`
- `WATER`
- `ICE`
- `LIGHTNING`
- `EARTH`

Damage multipliers are resolved through:

```gdscript
ElementSystem.get_multiplier(attacker, defender)
```

Rules currently implemented:

| Attacker | Defender | Multiplier |
| --- | --- | --- |
| Fire | Ice | 2.0 |
| Fire | Water | 0.5 |
| Water | Fire | 2.0 |
| Water | Ice | 0.5 |
| Ice | Water | 2.0 |
| Ice | Fire | 0.5 |
| Lightning | Water | 2.0 |
| Lightning | Earth | 0.5 |
| Earth | Lightning | 2.0 |

Unlisted interactions, `NONE` attackers, and `NONE` defenders default to `1.0`.

## Entity Contract

`entities/entity.gd` defines `class_name Entity` and extends `CharacterBody2D`.

Exported stats:

- `max_health: float = 100.0`
- `entity_element: ElementSystem.Element = ElementSystem.Element.NONE`

Runtime state:

- `current_health`
- `current_shield`
- `max_shield`
- `shield_element`
- `active_effects`
- `is_dead`

Signals:

- `health_changed(new_val: float, maximum: float)`
- `shield_changed(new_val: float, maximum: float)`
- `died`
- `effect_applied(effect: StatusEffect)`
- `effect_removed(effect: StatusEffect)`

Behavior:

- `_ready()` initializes `current_health` from `max_health`.
- `_physics_process(delta)` processes active status effects.
- `take_damage(amount, element)` applies damage to shield first, then health.
- Shield damage uses the incoming attack element against `shield_element`.
- Health damage uses the incoming attack element against `entity_element`.
- Shield overflow bleeds through to health after reversing the shield multiplier.
- `heal(amount)` clamps health to `max_health`.
- `apply_shield(amount, element)` replaces shield amount and element.
- `apply_effect(effect)` appends and applies a `StatusEffect`.
- `remove_effect(effect)` removes and calls its cleanup hook.
- `_die()` sets `is_dead` and emits `died`.

Important integration rule: anything that should receive gun damage must implement `take_damage(amount, element)`.

## Status Effects

`resources/status_effect.gd` defines `class_name StatusEffect` and extends `Resource`.

Exported fields:

- `effect_name: String`
- `duration: float = 3.0`; `-1` means permanent until manually removed.
- `tick_interval: float = 1.0`

Lifecycle hooks intended for subclasses:

- `on_apply(entity)`
- `on_tick(entity)`
- `on_remove(entity)`

`process(delta, entity)` tracks elapsed time, calls `on_tick` on each tick interval, and returns `true` when the effect has expired.

No concrete status effect subclasses are currently present.

## Player

`entities/player.gd` defines `class_name Player` and extends `Entity`.

### Scene Hierarchy

`entities/player.tscn`:

```text
Player (CharacterBody2D, Player script)
|-- Body (Sprite2D)
|   `-- Arm (Sprite2D)
|       `-- Pistol (Sprite2D)
|           |-- BulletTrail (GPUParticles2D)
|           `-- MuzzleFlash (GPUParticles2D)
|-- CollisionShape2D
|-- Camera2D
`-- GunHUD (Node2D, gun_hud.gd)
```

### Tunable Values

Constants:

- `SPEED = 120.0`
- `JUMP_VELOCITY = -250.0`
- `PISTOL_FLIP_OFFSET_Y = 1.50`
- `CAMERA_MAX_OFFSET = 90`
- `CAMERA_LOOK_STRENGTH = 0.30`
- `CAMERA_SMOOTH_SPEED = 8.0`
- `CAMERA_MOUSE_DEADZONE = 40.0`
- `LASER_TRAIL_DURATION = 0.3`

Exported fields:

- `camera_zoom: float = 1.0`
- `clip_size: int = 10`
- `reload_time: float = 1.5`
- `base_damage: float = 10.0`

The player scene overrides `camera_zoom` to `4.0`. `testZone.tscn` overrides it to `3.0`.

### Movement

Movement is processed in `_physics_process(delta)`:

- Gravity is read from `ProjectSettings.physics/2d/default_gravity`.
- Jumping applies `JUMP_VELOCITY` when `jump` is pressed and the player is on the floor.
- Horizontal movement uses `Input.get_axis("move_left", "move_right") * SPEED`.
- Movement is finalized with `move_and_slide()`.

### Aiming and Facing

Each `_process` frame:

- The arm rotates toward `get_global_mouse_position()`.
- The body flips horizontally when the mouse is left of the player.
- The pistol flips vertically when facing left.
- Muzzle particle offsets are adjusted for left/right facing.

### Camera

The player's Camera2D uses two layers of behavior:

- Inspector settings in `player.tscn`: position smoothing enabled, drag margins enabled.
- Runtime camera offset in `player.gd`: offset is based on mouse direction, deadzone, look strength, max offset, and exponential smoothing.

`scripts/camera.gd` is attached but currently does not implement behavior.

### Gun, Ammo, Reload, and Elements

The gun is hitscan:

- `shoot` calls `_try_shoot()`.
- Shooting is blocked during reload or when ammo is empty.
- Each shot decrements ammo by 1.
- `_fire_hitscan()` raycasts from the pistol/arm toward the mouse up to 2000 px.
- The ray excludes the player's RID.
- If the hit collider has `take_damage`, it receives `base_damage` and `_current_element`.
- A temporary `Line2D` trail is spawned in the current scene and fades out over `LASER_TRAIL_DURATION`.
- `MuzzleFlash` and `BulletTrail` particles restart on each shot.

Reload behavior:

- Manual reload uses `reload`.
- Empty ammo automatically starts reload.
- Reload progress is tracked by `_reload_timer`.
- When reload finishes, ammo returns to `clip_size` and `_current_element` becomes `_next_element`.

Element color mapping exists for laser trails and HUD indicators.

## Gun HUD

`scripts/gun_hud.gd` draws an in-world HUD above the player.

Displayed states:

- When not reloading: one small rectangle per round in the clip.
- Loaded bullets use the current element color.
- Empty bullet slots use a dark color.
- When reloading: a horizontal reload bar drains based on reload progress.
- A small dot to the right shows the queued next element.

The HUD is refreshed from the player through:

```gdscript
refresh(ammo, max_ammo, reloading, reload_progress, current_elem, next_elem)
```

## Scenes and Levels

### `scenes/dungeonTiles.tscn`

Reusable TileMapLayer scene with a TileSet containing:

- Dungeon tileset
- Garden tileset
- Library tileset
- Library background
- Dungeon background

Several tile atlas entries include physics collision polygons.

### `scenes/level_1.tscn`

Current level prototype:

- Root: `Level1` Node2D
- `Background`: instance of `dungeonTiles.tscn`
- `Foreground`: instance of `dungeonTiles.tscn`
- `Player`: instance of `player.tscn` at `Vector2(11, -57)`

### `testZone.tscn`

Small test scene:

- Root: Node2D
- Player instance
- TileMapLayer instance
- Player camera zoom override: `3.0`

### `scenes/main.tscn`

Currently empty. It is not configured as the project main scene.

## Implemented Feature Status

| Feature | Status |
| --- | --- |
| Player platforming movement | Implemented |
| Mouse aiming and sprite facing | Implemented |
| Camera look-ahead toward cursor | Implemented |
| Health and death base class | Implemented |
| Shield with elemental damage | Implemented |
| Elemental damage multipliers | Implemented |
| Hitscan gun | Implemented |
| Ammo and reload | Implemented |
| Queued elemental ammo switching | Implemented |
| Muzzle flash / bullet trail particles | Implemented |
| Laser trail visual | Implemented |
| Gun HUD | Implemented |
| Status effect base contract | Implemented |
| Concrete status effects | Not implemented |
| Enemies | Not implemented |
| Loot / currency | Not implemented |
| Boss fight | Not implemented |
| Dialogue system | Not implemented |
| Level endpoint / win condition | Not implemented |
| Player health HUD | Not implemented |
| Main scene boot flow | Not implemented |

## Conventions to Preserve

- Use GDScript for gameplay logic.
- Prefer one scene per major feature or entity type.
- Use `Entity` as the shared base for damageable moving actors.
- Damageable objects should expose `take_damage(amount, element)`.
- Use `ElementSystem.Element` instead of raw integers for element values.
- Use Godot input actions for player controls where possible.
- Keep physics movement in `_physics_process`.
- Keep aiming, camera offset, visual particles, and HUD redraw updates in frame/update paths.
- Do not manually edit imported `.import` files unless intentionally changing Godot import settings.

## Known Issues and Gaps

- `project.godot` does not configure a main scene.
- `scenes/main.tscn` is empty.
- `CLAUDE.md` contains stale player constant values and mojibake characters; the current source of truth is the GDScript and `.tscn` files.
- `scripts/camera.gd` is an empty script attached to Camera2D.
- `Player._fire_hitscan()` declares `facing_left` but does not use it.
- There are temporary scene files under `scenes/level_1.tscn*.tmp`.
- The repo includes Godot editor cache files under `.godot/`; those are usually local generated files rather than source assets.
- No automated tests are present.
- No enemy, boss, dialogue, loot, progression, or win-condition implementation exists yet.
