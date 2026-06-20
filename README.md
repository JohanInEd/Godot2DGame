# Neon Éclat — starter project

A 2D character-action vertical slice. Design doc: [`GDD.md`](GDD.md). Code: `Assets/_Game/Scripts/Combat/`.

## Requirements
- Unity 2022.3 LTS (or newer)
- **URP** with the **2D Renderer** (for `Light2D` + bloom). Window ▸ Package Manager ▸ Universal RP.
- Player Settings ▸ Active Input Handling ▸ **Both** (the demo input uses the legacy Input Manager; swap `KeyboardCombatInput` for a new-Input-System class in production).

## Scene wiring (10 minutes)

1. **Render setup** — create a URP Asset + **2D Renderer**, assign in Project Settings ▸ Graphics. Add a **Global Light2D** to the scene. Add a **Volume** (Global) with **Bloom** (threshold ~0.9), **Color Adjustments**, **Vignette**. Enable **HDR** on the URP asset.

2. **Player object**
   - Sprite + `Rigidbody2D` (gravity scale ~4, freeze Z rotation) + `Collider2D` + `Animator`.
   - Empty child `GroundCheck` at the feet.
   - Empty child `Hitbox` with the `Hitbox` component; set its `targetMask` to the Enemy layer.
   - Add `KeyboardCombatInput`, `StyleMeter`, and `PlayerCombatController`.
   - On the controller, assign: Animator, Hitbox, StyleMeter, and **inputSource = the KeyboardCombatInput component**, plus `groundCheck` and `groundMask`.

3. **Managers** — one empty GameObject each with `HitStopManager` and `CombatVFX`.

4. **Enemy** — Sprite + `Rigidbody2D` + `Collider2D` + `Damageable`, placed on the Enemy layer.

5. **Author a combo** (Project ▸ Create ▸ **NeonEclat ▸ Attack Data**):
   - `Light_1` → set `nextOnLight = Light_2`, `nextOnHeavy = Launcher`.
   - `Light_2` → `nextOnLight = Light_3`.
   - `Launcher` → `isLauncher = true`, `canJumpCancel = true`, `launchForce = (2, 14)`.
   - `Air_1` → `isAerial = true`, `nextOnLight = Air_2`.
   - Fill one `WeaponLoadout` on the controller: `groundLight = Light_1`, `groundHeavy = …`, `launcher = Launcher`, `airLight = Air_1`. Add a second loadout to enable switch-cancels.
   - Give each move a `hitVfxPrefab` (additive particle burst) and a `signatureColor`.

6. **Play.** `J` light, `K` heavy, `I` launch, `L` dash, `Space` jump, `Tab` switch.
   Try: `J J` → `I` (launch) → `Space` (jump-cancel) → `J J` (air juggle) → `L` (dash-cancel) and repeat.

## Where to extend next
- **New Input System**: implement `ICombatInput` over `InputAction`s; assign it as `inputSource`.
- **Pooling**: replace `Instantiate/Destroy` in `CombatVFX` and hit-lights with a pool.
- **Per-character mechanics**: Vesper Overclock stacks, Nox Mourning Fields, Hotaru Iai charge, Ria on-beat — each hangs off `NotifyHit` / `StartAttack`.
- **Ultimate gauge**: accumulate in `NotifyHit` (`damage × style.ScoreMultiplier`); spend for a screen-clear.
- **HUD**: subscribe to `StyleMeter.RankChanged/PointsChanged` and `PlayerCombatController.ComboChanged`.

> Engine note: the scripts assume URP for `Light2D` (`CombatVFX.cs`). To prototype without URP, comment out the `using UnityEngine.Rendering.Universal;` and the `PulseLight` body — combos, cancels, hit-stop and style all still run. Porting to **Godot 4** is straightforward: the same data model maps to `Resource` (AttackData), `CharacterBody2D` (controller), `GPUParticles2D` + `PointLight2D` (VFX), and `WorldEnvironment` Glow (bloom).
