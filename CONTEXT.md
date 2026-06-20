# CONTEXT.md — Neon Éclat (project handoff)

> Read this first in a new chat. It's the token-efficient summary of the whole project.
> After this, you usually only need to open `Godot/scripts/combat/player_combat_controller.gd`
> and `Godot/scripts/combat/character_library.gd` to start working. Everything here is
> kept accurate to what actually exists — see the Status table for implemented vs. designed-only.

---

## 1. What this is
Working title **Neon Éclat**. A 2D side-scrolling **hack-and-slash / character-action platformer**
(feel: Hollow Knight readability + Dead Cells juice + Devil May Cry/Bayonetta combo depth).
Hook: an all-women roster where **fashion defines the fighting style**, and **every hit bursts
with neon light**. The style grade (D→SSS) drives both the score and the intensity of the light show.

**Design pillars:** (1) Fashion is function, (2) Light is language, (3) Expression over execution
(combos are a sandbox, not a recital), (4) Style is the score.

## 2. Status snapshot
- **Engine: Godot 4.3+ (GDScript) is PRIMARY.** Project lives in `Godot/`. Standard build, NOT .NET/Mono.
- The Unity/C# version (`Assets/`, `GDD.md`, `README.md`) is the original **reference port** — keep for design intent, not active.
- The Godot project **runs as-is** (F5): neon arena, platforms, 2 respawning dummies, working combos for all 4 girls, hit-stop, style grading, neon hit-lights.

| System | State |
|--------|-------|
| Platformer movement (gravity, jump + double-jump, dash) | ✅ implemented |
| Combo engine (AttackData graph + cancel grammar) | ✅ implemented |
| 4 playable girls with distinct base movesets | ✅ implemented (in code) |
| Hit-stop, neon particle burst, dynamic PointLight2D | ✅ implemented |
| Style meter D→SSS (variety, decay, damage penalty) | ✅ implemented |
| Character switch / switch-cancel | ✅ implemented |
| Per-girl **signature mechanics** (Overclock, Mourning Fields, Iai, Hype) | ❌ designed only (GDD), not coded |
| **Ultimate** gauge / screen-clear | ❌ designed only |
| **HUD** scene | ❌ not built (controller already emits the signals for it) |
| Enemy **AI** | ❌ dummy only (`damageable.gd` respawns at 0 HP) |
| Real art / animation, levels/TileMap, character-select, audio | ❌ not started (placeholder sprites) |

## 3. Repo map
```
D:\HackAndSlash\
  CONTEXT.md                 <- this file
  GDD.md                     full design doc (roster, combo theory, VFX guide) — engine-agnostic
  README.md                  Unity setup (reference)
  Assets/_Game/Scripts/Combat/*.cs   Unity/C# reference port (NeonEclat.Combat namespace)
  Godot/                     <<< ACTIVE PROJECT — open this folder in Godot >>>
    project.godot            autoloads, input map, HDR-2D + glow, main_scene=scenes/main.tscn
    README_GODOT.md          run + tuning guide
    scenes/
      main.tscn              arena: CanvasModulate, WorldEnvironment(glow), Ground, Platform, Player, Enemy x2
      player.tscn            CharacterBody2D + Sprite2D(placeholder) + Hitbox(Area2D) + StyleMeter + Camera2D
      enemy.tscn             CharacterBody2D combo dummy
      hit_vfx.tscn           CPUParticles2D additive neon burst
    scripts/combat/
      attack_data.gd         Resource: one move + combo-graph pointers
      character_data.gd      Resource: one girl (identity, color, moveset starters)
      character_library.gd   >>> the 4 girls + their combos, built in code <<<
      player_combat_controller.gd  >>> CENTERPIECE: platformer + state machine + cancel grammar <<<
      style_meter.gd         D..SSS grading
      hit_stop.gd            autoload "HitStop": global frame-freeze
      combat_vfx.gd          autoload "CombatVFX": burst + dynamic PointLight2D
      hitbox.gd              Area2D swing hitbox (single hit per target per swing)
      damageable.gd          CharacterBody2D dummy: take_damage / launch / juggle hang
      input_setup.gd         autoload "Boot": registers InputMap actions at runtime
```

## 4. Combat architecture (the core)
**Data-driven.** Attacks are `AttackData` resources; the controller never hardcodes a combo — it
walks the graph formed by each move's `next_on_light` / `next_on_heavy`.

**One-hit data flow:**
`Input → buffer → _tick_attack opens cancel window → _try_cancel (priority ladder) → _start_attack`
… and when the `Hitbox` (Area2D) overlaps a body with `take_damage()`:
`notify_hit → take_damage(dmg × style mult) + HitStop.freeze_frames + CombatVFX.spawn_hit + style.register_hit + (launch if launcher) + combo++`

**The cancel ladder** (`_try_cancel`, first legal wins — this IS the combo grammar):
1 special-cancel → 2 launcher-cancel → 3 jump-cancel (chase launched enemy = juggle start) →
4 dash-cancel → 5 switch-cancel (swap girl, keep chain) → 6 normal chain (`next_on_heavy` beats `next_on_light`).

**Signature combo route:** `J J` (light string) → `I` (launch) → `Space` (jump-cancel) → `J J` (air
juggle) → `L` (air-dash-cancel to hang) → `K` (slam) — or `Tab` mid-string to switch-cancel.

**Controller state machine:** `LOCO ⇄ ATTACK ⇄ DASH`. Aerial moves zero gravity so juggles connect.

## 5. Characters & combos
Defined in code in `character_library.gd` via `CharacterLibrary.build_default_roster()`. The controller
uses the editor `roster` export if set, else falls back to this. Each girl is a distinct archetype.

| Girl | Fashion | Archetype | Color (hex) | Signature mechanic (NOT yet coded) |
|------|---------|-----------|-------------|------------------------------------|
| Vesper | Cyberpunk techwear | Rushdown | `#00E5FF` cyan | Overclock: dash-cancels stack attack speed |
| Nox | Gothic lolita | Zoner | `#C026D3` violet | Mourning Fields: gravity-wells extend juggles |
| Hotaru | Neo-traditional samurai | Technical/counter | `#FFC247` amber | Iai: sheath-charge, perfect-frame draw |
| Ria "Bass" | Urban streetwear | Control/rhythm | `#FF6B35` orange | Hype: on-beat inputs gain bonus |

To edit combos: change the `_atk({...})` blocks and `next_on_light/heavy` wiring per girl.

## 6. Style / grading
`style_meter.gd`. Ranks: D Dim, C Casual, B Bright, A Adored, S Stylish!, SS Stunning!!, SSS Supernova!!!
- Rises from clean hits, **exponential repeat penalty** (mash one move → stall), **decays** when idle, **collapses** on taking damage.
- `score_multiplier()` → 1.0 (D) … 3.0 (SSS); also intended to scale the light show + ult gain.
- API: `register_hit(attack)`, `register_taunt(amount)`, `on_damage_taken()`, `current_rank` (int enum), `StyleMeter.label(r)`.

## 7. Controls (keyboard; auto-registered by Boot)
move `A/D` `←/→` · light `J` · heavy `K` · launch `I` · dash `L` · jump `Space` (double-jump) · special `U` · switch girl `Tab` · ultimate `O`

## 8. VFX / light approach
- **Foundation:** HDR-2D (`rendering/viewport/hdr_2d=true`) + `WorldEnvironment` glow. Push colors **>1.0** so bloom catches them (hit-flash & lights already do).
- Per hit: additive `CPUParticles2D` burst (tinted to `signature_color`) + a code-generated `PointLight2D` (radial `GradientTexture2D`) that flashes and fades.
- `CanvasModulate` darkens the scene so neon pops.
- Hit-stop = the main "juice"; per-move `hit_stop_frames`, global via `HitStop.freeze_frames(n)`.

## 9. Conventions & gotchas
- GDScript, **tab** indentation. `class_name`s registered: `AttackData, CharacterData, CharacterLibrary, PlayerCombatController, StyleMeter, Hitbox, Damageable`. Autoload singletons (by name): `HitStop, CombatVFX, Boot`.
- **Godot Y-axis: up is NEGATIVE.** Launchers use `launch_force.y < 0` to send enemies up; slams use `> 0`.
- Needs **Forward+** renderer for 2D glow (preset in project.godot). Compatibility weakens bloom.
- Sprites are `PlaceholderTexture2D` (colored quads). Real art → swap to `AnimatedSprite2D`, drive from the `_play_anim()` hook in the controller.
- Hit-stop uses **wall-clock** (`Time.get_ticks_msec`) so it survives `Engine.time_scale = 0`.
- Combat data is built in code now; migrating to `.tres` assets later is the planned path (author in-editor, assign `roster`).
- Key signals to bind a HUD: controller `combo_changed(count)`, `character_switched(index)`, `style_rank_changed(rank)`; StyleMeter `rank_changed(rank)`, `points_changed(ratio)`.

## 10. How to run
Open Godot 4.3+ → Import → `D:\HackAndSlash\Godot\project.godot` → Import & Edit → press **F5**.

## 11. Roadmap / open threads (suggested next steps)
- [ ] HUD scene bound to the signals above (combo counter, D→SSS rank, health, ult gauge).
- [ ] Implement one signature mechanic in code (e.g. Vesper Overclock or Hotaru Iai) — hangs off `_start_attack` / `notify_hit`.
- [ ] Ultimate gauge: accumulate in `notify_hit` (`damage × style.score_multiplier()`), spend for a screen-clear.
- [ ] Enemy AI (patrol, attack, hitstun) replacing the dummy.
- [ ] Level via TileMap + hazards; character-select screen; audio (Ria's rhythm mechanic needs a beat clock).

## 12. How to collaborate (workflow)
User is building this in Godot and may write in **English or Spanish** (Spanglish is fine; offer Spanish).
Project path is `D:\HackAndSlash\Godot` (already the working dir — no need to re-state it).
Loop: user describes design/logic → agent edits `.gd`/`.tscn` directly → user runs **F5** to feel it → feedback → adjust.
Naming a specific file/move (e.g. "the launcher in `character_library.gd`") helps the agent go straight there.
