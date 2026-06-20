# NEON ÉCLAT — Game Design Document

> **Working title:** *Neon Éclat* — *éclat* (Fr.): a brilliant burst, a flash, a splinter of light. Also: style, dazzle.
> **Genre:** 2D side-scrolling hack-and-slash / character action.
> **Logline:** Four fashion-icon vigilantes carve through a neon megacity, where every blade is a fashion statement and every combo paints the screen in light.
> **Engine:** Unity 2022 LTS + URP 2D Renderer (primary). Godot 4 equivalents noted where relevant.
> **References:** the readability of *Hollow Knight*, the run-feel and juice of *Dead Cells*, the painted spectacle of *Odin Sphere*, and the combo grammar / style grading of *Devil May Cry 5* & *Bayonetta*.

---

## 1. Design Pillars

| # | Pillar | What it means in practice |
|---|--------|---------------------------|
| 1 | **Fashion is function** | A character's silhouette *predicts* her moveset. Techwear reads as fast & electric; lolita reads as floaty & ranged. Read the outfit, read the playstyle. |
| 2 | **Light is language** | Every hit emits light in the attacker's signature color. Players parse the fight by color: your hits, enemy tells, and "this is punishable now" are all color-coded. |
| 3 | **Expression over execution** | The combo system is a *sandbox*, not a recital. Cancels let players invent routes. The game rewards variety and flair, not memorized one-true-combos. |
| 4 | **Style is the score** | The D→SSS grade is the central feedback loop: it gates the Ultimate, multiplies score, and intensifies the on-screen light show. Playing beautifully literally makes the game brighter. |

---

## 2. Character Roster

Four launch characters, each a distinct **fighting archetype** so the roster covers the standard action-game spread (rushdown / zoner / technical / control).

| Character | Fashion | Weapon | Archetype | Signature light |
|-----------|---------|--------|-----------|-----------------|
| **Vesper** | Cyberpunk techwear | Twin plasma tonfa + tether drone | Rushdown / speed | Electric cyan `#00E5FF` |
| **Nox** | Gothic lolita | Transforming parasol-scythe + thorn ribbons | Zoner / summoner | Violet-magenta `#C026D3` |
| **Hotaru** | Neo-traditional samurai | Iaido katana (sheath-draw) | Technical / counter | Amber-gold `#FFC247` |
| **Ria "Bass"** | Urban streetwear | Chained deck-blade + boombox shockwaves | Control / rhythm | Sunset orange `#FF6B35` |

### 2.1 Vesper — "Overclock the runway"
Asymmetric techwear: one LED-laced sleeve, a half-skirt over leggings, light-up sneakers, a holographic visor. She fights like her clothes look — strobing, fast, never still. Her dual tonfa leave cyan trails; a small drone tethers to enemies for tether-yanks and re-launches.
- **Mechanic — Overclock:** every dash-cancel adds an Overclock stack (caps at 5). Stacks raise her attack speed and shorten recovery, so the better you *dash-cancel*, the faster she gets — a skill flywheel. Stacks bleed off if she stops pressuring. Her Ultimate, **System Shock**, discharges all stacks as a screen-wide cyan EMP lattice.

### 2.2 Nox — "Mourning becomes her"
Layered black-and-violet lolita: bell skirt, cross chokers, a lace parasol. Demure silhouette, *vicious* zoning. The parasol blooms open into a scythe or collapses into a rapier; violet thorn-ribbons let her control space and tag launched enemies from afar.
- **Mechanic — Mourning Fields:** her Heavy attacks plant a violet gravity-well that holds floated enemies in place, extending juggles well past normal hang-time. Chaining through multiple fields is her path to SSS. Ultimate, **Requiem**, collapses every active field into one singularity that implodes the screen in petals of violet light.

### 2.3 Hotaru — "One cut, all light"
Modern take on samurai dress: cropped haori over a pleated techno-hakama, single shoulder-guard, glowing obi, geta-style boots. *Hotaru* means firefly — fitting, as her blade lives mostly in its sheath and reveals itself only in a flash of gold.
- **Mechanic — Iai (sheath state):** holding Heavy *charges in the sheath*; releasing performs a draw-cut whose power scales with charge and whose **perfect-frame release** (a tight timing window) detonates an amber crescent and grants an instant style spike. Highest skill ceiling of the cast: precise, punishing, gorgeous. Ultimate, **Thousand-Firefly Cut**, is a barrage of teleport-draws that paints golden afterimages across every enemy at once.

### 2.4 Ria "Bass" — "Drop the beat, drop the bodies"
Streetwear maximalist: oversized graffiti hoodie, cargo pants, chunky sneakers, a chained skate-deck that doubles as a blade, headphones that pulse with the soundtrack. She fights to a rhythm.
- **Mechanic — Hype (on-beat combat):** the HUD pulses with the track's BPM. Inputs landed *on the beat* gain bonus style and a small shockwave; off-beat still works but plain. She rewards musicality, turning the encounter into a playable drum-line. Ultimate, **Block Party**, drops a boombox that emits expanding orange sound-rings, ragdolling and damaging to the beat.

> **Roster expansion hook:** the "signature color" is a systemic slot, not art-only — it drives that character's particle palette, dynamic-light tint, and screen-flash hue at runtime (`AttackData.signatureColor`). New characters are a new color + a new `AttackData` graph + a new gameplay mechanic.

---

## 3. Combo System Mechanics

### 3.1 Inputs

| Action | Keyboard (demo) | Gamepad | Role |
|--------|-----------------|---------|------|
| Light attack | `J` | West / □ | Fast string starter, gap-closer |
| Heavy attack | `K` | North / △ | Slow, high-stagger, charge moves |
| Launch | `I` (or ↓+Heavy) | LB / L1 | Pops grounded enemies airborne |
| Dash / dodge | `L` | RT / R2 | Movement + **cancel** + i-frames |
| Jump | `Space` | South / ✕ | Movement + **jump-cancel** |
| Special / skill | `U` | RB / R1 | Character skill, **special-cancel** |
| Switch weapon | `Tab` | Y-hold / L2 | **Switch-cancel**, role change |
| Ultimate (*Éclat*) | `O` | LB+RB | Screen-clear, costs full gauge |

### 3.2 The combo engine — how it actually works

Attacks are **data, not code.** Each move is an `AttackData` asset with timing, motion, launch behavior, cancel permissions, VFX, and — crucially — two pointers: `nextOnLight` and `nextOnHeavy`. Wiring these pointers builds a **branching combo graph**:

```
groundLight ──L──► Light_2 ──L──► Light_3 ──L──► Light_Finisher
     │                 │
     └──H──► Smash      └──H──► Uppercut (launcher) ──jump-cancel──► AIR string
```

The `PlayerCombatController` never knows what "the combo" is. Each frame it:

1. **Buffers input** — presses stay valid for ~0.18 s (`inputBuffer`) so chains feel responsive even if you press slightly early.
2. **Runs the active move's clock** and opens/closes its hitbox over the authored active frames.
3. **Opens a cancel window** (authored per move, e.g. 30%→92% of the move). Inside it, the controller checks every legal cancel in **priority order** and takes the first match.

That priority order *is* the combo grammar:

| Priority | Cancel | What it enables |
|----------|--------|-----------------|
| 1 | **Special-cancel** | Burn a skill out of any normal |
| 2 | **Launcher-cancel** | Convert a ground string into a launch on demand |
| 3 | **Jump-cancel** | Chase a launched enemy up to start the **aerial juggle** |
| 4 | **Dash-cancel** | Erase recovery, reposition, keep pressure (the core flow tech) |
| 5 | **Switch-cancel** | Swap weapon to cancel recovery, then continue with a new role |
| 6 | **Normal chain** | Walk the graph (`nextOnHeavy` beats `nextOnLight` on a tie) |

**Launcher → juggle loop (the signature "amazing combo"):**
`Light, Light, Launch` → enemy pops up → **jump-cancel** to follow → `airLight ×3` → **air-dash-cancel** to delay the fall → `airHeavy` slam, *or* dash-cancel back to neutral to reset and do it again. Launched enemies get authored hang-time (`victimFloatTime`) so juggles connect; Nox's Mourning Fields and Vesper's tether extend that window further.

### 3.3 Two meters: Combo Counter vs. Style Grade

- **Combo Counter** — raw hit count. Resets if no hit lands within `comboDropTime` (1.4 s) or if you get hit. Drives the big bouncing "47 HITS" number.
- **Style Grade** — the *quality* score, the soul of the game. Separate from hit count: a 40-hit combo of the same move ranks lower than an 18-hit combo full of variety and cancels.

### 3.4 The grade ladder (D → SSS)

| Rank | On-theme name | Score × | Feel of the screen |
|------|---------------|---------|--------------------|
| **D** | Dim | 1.0 | Muted bloom, sparse particles |
| **C** | Casual | 1.33 | — |
| **B** | Bright | 1.66 | Trails brighten |
| **A** | Adored | 2.0 | Bloom ramps, light pulses on beat |
| **S** | Stylish! | 2.33 | Saturation up, screen edges glow |
| **SS** | Stunning!! | 2.66 | Full neon, dynamic lights everywhere |
| **SSS** | Supernova!!! | 3.0 | Screen is *drowning* in the character's color |

Style **points** accumulate from clean hits and feed the rank thresholds (see `StyleMeter`). Three forces shape the grade:

- **Variety bonus / repeat penalty.** Repeating a move inside the recent-move memory pays exponentially less (`repeatFalloff`). Mash one button → you stall at C. Mix normals, cancels, launchers, weapons → you climb.
- **Aggression decay.** Stop landing hits and points bleed (`decayPerSecond`) after a short grace. Style is a *now* statistic; you must keep dancing.
- **Damage penalty.** Taking a hit keeps only a fraction of your points (`damageKeepFraction`) — flair without defense collapses instantly.

Bonus sources: taunts (risk-for-reward style), perfect dodges, Hotaru perfect-frame draws, Ria on-beat hits.

**The grade is wired to the spectacle.** Higher rank → the controller hands a bigger `ScoreMultiplier` to bloom intensity, particle counts, and dynamic-light radius. *Playing well makes the game more beautiful*, closing the loop between Pillar 3 (expression) and Pillar 2 (light).

### 3.5 Weapon switching & the Ultimate
Switching mid-combo is a first-class cancel: it both swaps the active moveset (changing the character's role on the fly) and erases the previous move's recovery. The **Ultimate ("Éclat")** charges from style + damage dealt, scaled by current rank, so stylish play fills it faster. It spends the full gauge for a cinematic, screen-clearing, signature-colored blast — the single biggest light event in the game (brief slow-mo, full-screen flash, bloom spike).

---

## 4. VFX & Lighting Guidelines

The "amazing light effects" are not one feature — they're a stack of cheap tricks layered until the screen sings. Target stack (Unity URP 2D; Godot 4 equivalents in *italics*):

### 4.1 Pipeline & the emissive workflow (the foundation)
- **URP 2D Renderer** with the **2D Light** system (`Light2D`: Global, Point, Freeform, Sprite). *Godot: `CanvasModulate` + `PointLight2D`.*
- **HDR + Bloom is the whole trick.** Author sprites/particles with colors whose intensity is **> 1.0 (HDR)** so the post-process bloom selects and blooms only the glowing bits. Neon = "an emissive mask pushed past white, caught by bloom." Everything below keys off this.
- **Normal maps on sprites** so dynamic lights wrap around characters and the environment reacts when a hit-light spawns. *Godot: normal map slot on `Sprite2D`/`CanvasItem`.*

### 4.2 Post-processing (one global Volume)
- **Bloom** — threshold ~0.9 (in HDR), moderate intensity; scale intensity with the style rank so SSS visibly over-blooms.
- **Color Adjustments** — push saturation/post-exposure up with rank.
- **Vignette** — subtle, pulses inward on heavy hits to frame the action.
- **Chromatic Aberration** — near-zero at rest; punch to a spike for ~3 frames on launchers/finishers.
- **Lens flare / Bloom streaks** on the brightest hit cores. *Godot: `WorldEnvironment` → Glow (HDR threshold, bloom, several blend levels).*

### 4.3 Per-hit feedback — layered hit-sparks
Every contact spawns a 3-layer burst (all **additive**, all short-lived):
1. **Core flash** — tiny white-hot quad, 2–3 frames. Sells the *snap*.
2. **Neon burst** — radial particles in the attacker's `signatureColor`, additive, HDR. 8–20 particles.
3. **Shockwave + radial lines** — an expanding ring sprite (UV-scroll/scale shader) and a few speed-lines for direction.

Spawn a **dynamic `Light2D`** at the contact point, tinted to `signatureColor`, that flashes bright then fades over ~0.18 s (see `CombatVFX.PulseLight`) so the *whole scene* flickers with each blow. **Pool everything** — instantiate/destroy per hit will GC-stutter during a 60-hit combo.

### 4.4 Weapon trails
- A **mesh ribbon** (or `TrailRenderer`) parented to the blade, enabled **only during active frames**, with an **additive HDR material** and a scrolling-noise/fresnel `Shader Graph` for the glowing-gradient look. Tint = `signatureColor`; brightness = `AttackData.trailIntensity`. *Godot: `Line2D` with width curve + gradient + additive `CanvasItem` shader, or a trail mesh.*
- Add a faint **afterimage** (cheap: re-draw the sprite a few frames back at low additive alpha) on dashes and fast moves.

### 4.5 Impact "juice" (game-feel, not just VFX)
These sell impact more than any particle:
- **Hit-stop** — freeze 3–10 frames on contact, scaled by attack weight (`hitStopFrames`). Both attacker and victim halt. Single highest-ROI feel feature. (`HitStopManager`.)
- **Camera** — Cinemachine **Impulse** shake on hit; a quick **punch-zoom** on launchers/finishers; a beat of **slow-mo** (unscaled-time VFX keep animating through it). *Godot: `Camera2D` offset shake + `Engine.time_scale`.*
- **Screen flash** — a brief full-screen quad in `signatureColor` at low alpha on big hits/Ultimates.
- **Hit-pause + knockback + screen shake fire together** — the trinity of impact.

### 4.6 Performance budget
- **Pool** particles, hit-lights, afterimages, and damage numbers.
- **Cap simultaneous `Light2D`s** (e.g. ≤ 16 dynamic); they're the most expensive item. Fade-and-recycle oldest.
- **Atlas** sprites; keep additive draws on a dedicated sorting layer to limit overdraw.
- Author bloom at half-resolution; reserve full-res screen effects for Ultimates.

---

## 5. Starter Code Architecture

A runnable Unity vertical slice lives in `Assets/_Game/Scripts/Combat/`. Data-driven, decoupled, designer-authorable. See `README.md` for scene wiring.

| Script | Responsibility |
|--------|----------------|
| `AttackData.cs` | ScriptableObject — one move (timing, motion, launch, cancels, VFX) + combo-graph pointers. |
| `PlayerCombatController.cs` | **Centerpiece.** State machine + input buffer + cancel grammar (dash/jump/special/switch) + launcher→juggle + hit routing. |
| `CombatInput.cs` | `ICombatInput` abstraction + zero-setup keyboard impl. Swap for new Input System / AI / replays. |
| `StyleMeter.cs` | D→SSS grade ladder: variety, decay, damage penalty, score multiplier. |
| `HitStopManager.cs` | Global frame-freeze for impact. |
| `Hitbox.cs` / `Damageable.cs` | Per-swing overlap → single-hit-per-target; launch & juggle hang-time. |
| `CombatVFX.cs` | Neon burst + dynamic tinted `Light2D` per hit (pool in production). |

**Data flow of one hit:**
`Input → buffer → cancel check → StartAttack → Hitbox active frames → overlap → NotifyHit → { damage · hit-stop · neon light · style points · launch · combo++ }`.

---

## 6. Appendix — first-pass tuning values

| Knob | Value | Note |
|------|-------|------|
| Input buffer | 0.18 s | Lower = stricter, higher = mashier |
| Combo drop time | 1.4 s | Aerial extenders should refresh this |
| Light hit-stop | 3–4 frames | Snappy |
| Heavy / launcher hit-stop | 7–10 frames | Weighty |
| Dash duration / cooldown | 0.16 s / 0.25 s | i-frames cover the active dash |
| Style decay grace | 1.1 s | Then ~950 pts/s bleed |
| Damage keep fraction | 0.40 | Brutal on purpose |
| Bloom threshold | ~0.9 (HDR) | Only emissive > 1.0 blooms |
| Max dynamic lights | ≤ 16 | Fade-recycle oldest |

*Living document — combat tuning is iterative. Treat every number here as a starting hypothesis to be felt-tested.*
