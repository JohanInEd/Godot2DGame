# Neon Éclat — Godot 4 starter (2D platformer)

A runnable character-action vertical slice. Combos, the 4 girls, hit-stop, style
grading and neon hit-lights are all here — built in code so it runs with **zero**
editor wiring.

## Run it
1. Open **Godot 4.3+**, *Import* this `Godot/` folder (it has `project.godot`).
2. Press **F5** (main scene is `scenes/main.tscn`).
3. Punch the dummies. They respawn at 0 HP so you can practice forever.

Autoloads (`HitStop`, `CombatVFX`, `Boot`) and the input map are already configured;
`Boot` also re-registers the inputs at runtime as a safety net.

## Controls (keyboard)
| Move | Light | Heavy | Launch | Dash | Jump | Special | Switch girl |
|------|-------|-------|--------|------|------|---------|-------------|
| `A/D` `←/→` | `J` | `K` | `I` | `L` | `Space` | `U` | `Tab` |

Double-jump is on (`max_air_jumps = 1`).

## Try a real combo
`J J` (light string) → `I` (launch) → `Space` (jump-cancel, chase up) →
`J J` (air juggle) → `L` (air-dash-cancel to hang) → `K` (slam), or `Tab` mid-string
to **switch-cancel** into another girl and keep the chain alive. Watch the combo
counter climb and the style points build (mix moves — repeats earn less).

## Where things live
```
Godot/
  project.godot              autoloads, input map, HDR-2D + glow
  scenes/
    main.tscn                arena: ground, platform, player, two dummies, glow env
    player.tscn              CharacterBody2D + Hitbox + StyleMeter + Camera2D
    enemy.tscn  hit_vfx.tscn  combo dummy / additive neon particle burst
  scripts/combat/
    attack_data.gd           one move + combo-graph pointers (Resource)
    character_data.gd        one girl: identity, color, moveset
    character_library.gd     >>> the 4 girls and their combos, in code <<<
    player_combat_controller.gd   >>> centerpiece: platformer + cancel grammar <<<
    style_meter.gd           D..SSS grading
    hit_stop.gd              global frame-freeze (autoload)
    combat_vfx.gd            neon burst + dynamic PointLight2D (autoload)
    hitbox.gd / damageable.gd     swing overlap / launchable dummy
    input_setup.gd           registers actions (autoload "Boot")
```

## Tuning the look (the "amazing light")
- Glow lives on the `WorldEnvironment` in `main.tscn` + `rendering/viewport/hdr_2d`.
  Push colors **> 1.0** (the hit-flash and lights already do) so bloom catches them.
- `CanvasModulate` darkens the scene so neon pops — drop its value for more contrast.
- Hit feel: `HitStop.frozen_scale` (try `0.02`), per-move `hit_stop_frames`,
  `CombatVFX.light_energy` / `light_radius`.

## Editing combos & characters
Two paths:
- **In code (current):** edit `character_library.gd` — each girl is a small block of
  `_atk({...})` calls wired with `next_on_light` / `next_on_heavy`. Add moves, change
  numbers, re-run.
- **As assets (recommended next):** right-click in the FileSystem ▸ *New Resource* ▸
  `AttackData`, author moves visually, build a `CharacterData`, and assign the
  `roster` array on the Player node. The controller uses the editor roster if you set
  one, and only falls back to `CharacterLibrary` when it's empty.

## Notes
- Built/tested against the **Forward+** renderer (needed for 2D HDR glow). On
  Compatibility, glow may look flat — switch renderer or tune the Environment.
- Placeholder sprites are `PlaceholderTexture2D` (the checkerboard). Drop in your own
  `AnimatedSprite2D` and drive it from `_play_anim()` in the controller.
