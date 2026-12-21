# OCAK: Last Janissary — Game Design Document (GDD)

> **Version:** 0.9 (Vertical Slice Tech-Test Milestone)
> **Last Updated:** 2026-12-12
> **Engine:** Godot 4.7+ (`GL Compatibility` / WebGL2 target, `Jolt Physics`)
> **Internal Resolution:** `960 × 540` (`canvas_items` stretch, `expand`)

---

## 1. Executive Overview & Design Pillars

### 1.1 High Concept
***OCAK: Last Janissary*** is a **2.5D Neo-Ottoman Cyberpunk parry-action platformer** where you play as the last rogue *Bölükbaşı* of the dissolved Janissary Corps (*Ocak*). Armed with a glowing turquoise *Yatağan* saber and an overdrive *Kazan* cyber-musket, you duel mechanized *Nizam-ı Cedid* enforcers across storm-lashed bazaar rooftops, Ottoman aqueducts, and neon-lit imperial citadels.

### 1.2 Target Genre, Audience & Inspirations
- **Genre:** 2.5D Side-Scrolling Deflection-Driven Action Platformer / Boss-Duel Action
- **Target Platforms:** PC (Steam / Windows first, WebGL2-safe `GL Compatibility` rendering path)
- **Core Inspirations:**
  - *Sekiro: Shadows Die Twice* — Posture breaking, rhythm-driven sword deflection, two-phase boss deathblows
  - *Nine Sols* — Crisp 2.5D side-scrolling deflection flow, energy charge payoff, high-stakes boss choreography
  - *Katana ZERO* — Lethal hit-stop, screen-slice detonation, snappy instant-restart momentum
  - *Guilty Gear* — `15 FPS` stepped 3D animation feel, anime ink outlines, bold silhouette readability

### 1.3 Design Pillars
1. **Parry-Driven Duels Over Button Mashing:** Defense fuels offense. Landing tight *Siper* parries builds *Kazan* meter, shatters enemy combos, creates real stagger openings for heavy *Guard Break* power attacks, and leads directly into cinematic executions.
2. **Diegetic Combat Readability (No Hand-Holding):** Players read enemy weapon posture, blade fuller heat, and subtle 4-point weapon glints (**Amber** = parryable, **Crimson** = unparryable dodge/dash) rather than giant floating UI warning banners.
3. **Zero Recycled Bosses & Archetypes:** Every chapter introduces new tactical enemy roles and a wholly unique boss moveset with distinct animation kits — never stat-scaled clones of earlier encounters.
4. **Neo-Ottoman Cyberpunk Identity:** Historical Ottoman silhouettes (*börk*, *kalkan*, *teber* halberd, *gürz* mace, *kemankeş* reflex bow, *humbara* grenade, Kapalıçarşı vaults) fused with glowing obsidian steel, antique brass filigree, plasma conduits, and Mehter-driven industrial audio.

---

## 2. World, Setting & Narrative Premise

### 2.1 Alternate-History Setting: Cyber-Istanbul (*Vaka-i Hayriye* Reimagined)
In an alternate 19th-century Constantinople powered by turquoise *Kazan* thermal-plasma reactors, the Imperial Court's abolishment of the Janissary Corps (*Vaka-i Hayriye*) became a cybernetic purge. The modernizing **Nizam-ı Cedid Directorate** replaced ancient oaths with clockwork surveillance drones, augmented halberdiers, and mechanized court turncoats — plunging the old guilds beneath Kapalıçarşı's rain-slick vaults into martial lockdown.

### 2.2 Factions & Visual Contrast
| Element | Protagonist — **The Last Bölükbaşı** | Antagonists — **Nizam Directorate** |
|---|---|---|
| **Signature Silhouette** | Tall white *börk* felt headdress + flowing cloak | Pointed steel *miğfer* helms, cowls, shields, horned *siyah* armor |
| **Armor Palette** | Crisp white cloth, dark slate tunic, teal/gold trim | Matte obsidian steel, antique brushed brass filigree, deep imperial crimson sashes |
| **Energy Signature** | Cool **Turquoise** (`#18D6D0`) & warm gold | Heated **Amber** (`#FFB224`) parryable / **Crimson** (`#FF1E42`) unparryable |

### 2.3 Protagonist Overview
- **Title:** *Bölükbaşı* (Veteran Janissary Company Commander)
- **Scene:** `res://scenes/player/bolukbasi.tscn` (`PlayerController`, Mixamo humanoid rig + `25` animation clips)
- **Weapons (`WeaponLoadoutComponent`):**
  - *Primary Melee:* Cyber-*Yatağan* (`weapon_yatagan.glb`, `RightHand` combat socket / `Hips` hip sheath)
  - *Overdrive Firearm:* Cyber-Musket *Tüfek* (`weapon_cyber_musket.glb`, `Spine2` back sling / `RightHand` aim socket)

### 2.4 Open Narrative Beats *(To Be Detailed)*
- Exact backstory of the *Ocak* cauldron rebellion (*Kazan Kaldırma*) and who leads the 5 Nizam chapters
- Pre-boss dialogue / cinematic intro cards & chapter-end relic/lore pickups
- Ending state depending on *Bölükbaşı*'s final choice in Chapter 5 (Topkapı Cyber-Citadel)

---

## 3. Core Gameplay Loop & Combat System

### 3.1 Combat Flow Diagram
```mermaid
flowchart LR
    Read["Read Weapon & Glint<br/>(Amber = Parryable / Crimson = Unparryable)"]
    Parry["Siper Parry (0.16s)<br/>or Dash Evade"]
    Stagger["Enemy Combo Interrupted<br/>+ Recoil Stagger"]
    Punish["Cancel into Attack,<br/>Guard-Break, or Musket"]
    Break["Posture Full -> POSTURE_BROKEN<br/>(ExecRing Active)"]
    Exec["ExecuteState<br/>(Melee Iaijutsu or Musket Shot)"]
    Reward["Heal 1 HP Pip or<br/>+40% Kazan Overdrive"]

    Read -->|Amber Strike| Parry
    Read -->|Crimson Strike| Dash["Dash (I-Frames)"] --> Punish
    Parry -->|Success| Stagger --> Punish --> Break
    Punish --> Break
    Break --> Exec --> Reward --> Read
```

### 3.2 Player Movement & Physics (`MovementComponent`)
Engineered for tight 2.5D platforming (`Z = 0` plane lock via `Jolt Physics`):
- **Run Speed:** `6.4 m/s` (`ground_accel = 68.0`, `ground_decel = 62.0`, `turn_accel_mult = 1.65`)
- **Jump & Gravity:** `jump_velocity = 12.6`, `gravity = 28.0` (`fall_gravity_mult = 1.55`, `apex_gravity_mult = 0.65`, variable jump height `jump_cut_mult = 0.45`, `coyote_time = 0.12s`)
- **Dash (`DashState`):** `15.0 m/s` for `0.17s` (`dash_cooldown = 0.85s`, `0.14s` skid recovery; includes **1 air dash** resetting on landing) with dash invulnerability frames
- **One-Way Platforms / Catwalks:** Holding `Crouch (S)` + `Jump (Space)` drops cleanly through layer-2 catwalks (`drop_through_duration = 0.22s`, e.g. Kapalıçarşı catwalk at `y = 2.095 m`)

### 3.3 Player Health, Offense & Defense Kit
- **Health (`HealthComponent`):** `3` crisp hit pips (`♥♥♥`), `max_posture = 0` (player takes direct HP hits or parries). Taking damage loses `1` HP pip and `-25%` *Kazan* capacitor charge (`musket_cap.lose_charge(0.25)`), triggering `0.36` camera trauma and `HurtState` (`DeathState` at `0` HP with room reset via `CombatRoomController`).
- **3-Hit Yatağan Combo (`AttackState`):**

| Combo Step | Animation | Damage | Posture Damage | Forward Impulse | Box Size / Offset | *Kazan* Gain on Hit |
|---|---|---|---|---|---|---|
| **1 — Slash** | `sword_attack` | `18` | `8` | `3.6` | `1.35 × 1.4` @ `+0.95x` | `+6%` |
| **2 — Cross** | `sword_heavy_combo` | `22` | `10` | `4.0` | `1.35 × 1.4` @ `+0.95x` | `+6%` |
| **3 — Heavy Finisher** | `sword_heavy_combo` | `36` | `22` | `5.6` | `1.70 × 1.6` @ `+1.15x` | `+12%` |

- **Power Attack / Guard Break (`GuardBreakState`):** Hold `Attack` for `>= 0.30s` (`consume_guard_break`). Unleashes `sword_guard_break` with `6.8` forward lunge: **`32` HP damage / `45` Posture damage**, **shattering enemy `GUARDING` blocks** (`posture_damage >= 35` check in `HurtboxComponent` / `TurncoatJanissary`), pushing back staggered targets, and granting `+15%` *Kazan* charge.
- **Siper Parry (`ParryState`):**
  - **Active Window:** `0.16s` (`ACTIVE_WINDOW`), followed by `parry_whiff_cooldown = 0.65s` vulnerable whiff (`WHIFF_TOTAL_DURATION = 0.52s`) if missed.
  - **Success Payoff:** Resets parry cooldown to `0.0s` immediately (allowing multi-parry rhythms), adds `+22%` *Kazan* charge, triggers `0.22` slow-motion flash + shockwave, interrupts the attacker into **`STAGGERED`**, and lets the player cancel straight out of parry recovery into **`Execute`**, **`GuardBreak`**, **`Musket`**, **`Attack`**, **`Dash`**, or chained **`Parry`**.
- **Flask (`FlaskState`):** Uses `use_flask` (`consume` animation with holstered weapons & pulse VFX; charge/limit rules listed under Open Design Decisions).

### 3.4 Kazan Overdrive & Cyber-Musket (`MusketCapacitorComponent`)
Building momentum through parries and aggression fills the Janissary *Kazan* (cauldron) energy capacitor (`0.0` to `1.0` = `100%`), rewarding skilled play with faster melee swings and a devastating piercing *Tüfek* shot:

| Charge Threshold | HUD Tier Name | Melee Attack Speed Multiplier |
|---|---|---|
| `0% – 29%` | **SESSİZLİK** *(Silence)* | `1.00×` |
| `30% – 64%` | **İKİ İLERİ** *(Two Forward)* | `1.08×` |
| `65% – 99%` | **HÜCUM** *(Assault)* | `1.16×` |
| `100%` | **KAZAN OVERDRIVE ◆ TÜFEK READY** | `1.22×` + Unlocks Piercing Musket Shot |

- **Cyber-Musket (`MusketState`):** Consumes `100%` charge; fires a `14.5 m` piercing raycast (straight forward or angled upward with `aim_up` `W` held) dealing **`120` HP damage / `45` boss posture damage** across up to `8` targets in line.

### 3.5 Executions (`ExecuteState`)
When an enemy enters `POSTURE_BROKEN` within `2.6 m` (`1.4 m` vertical tolerance), pressing Attack or Fire Musket triggers a cinematic time-scaled execution:
- **Melee *Iaijutsu* Execution:** `0.14s` breath glint -> whip dash-through spawning 3 afterimages (`#18D6D0`, `#F5A623`, `#FFFDF5`) & freeze-cut line -> dead freeze (`0.05×` timescale) -> crimson screen-slice detonation (`0.72` camera trauma). Restores **`1` HP pip** if hurt, or **`+40%` Kazan charge** if at full HP.
- **Musket Execution:** Point-blank cyan piercing blast (`0.68` trauma).
- **Mob vs. Boss Rule:** Normal mobs (`NizamTrooper`) die in **1 execution** (`999` dmg). Bosses (`TurncoatJanissary`) require multi-phase pressure: executing above `execute_hp_threshold_ratio` (`34%` HP) triggers a **Critical Deathblow** (`32%` max HP melee / `12%` musket bonus + posture reset + stagger); executing at or below `34%` HP delivers the lethal finisher.

### 3.6 Diegetic Telegraphs & Post-Parry Stagger
- **Subtle Visual Language:** No intrusive giant rings, X-markers, or HUD popups over enemies. Combat cues live on the weapon and body:
  - **Amber (`#FFB224`)** subtle 4-point blade glint + glowing fuller = **Parryable**
  - **Crimson (`#FF1E42`)** blade heat + glint = **Unparryable** (must dash/reposition)
- **Anti-Overwhelm Guarantee:** Every successful melee parry immediately clears active enemy combo queues and transitions enemies into `STAGGERED` with damped horizontal recoil knockback (`3.8 m/s` on Boss `1.05s`, `3.6 m/s` on Mobs `1.15s`), preventing unfair counter-shoves and guaranteeing clean *Guard Break* punishes.

### 3.7 Controls & Input Map (`project.godot`)
| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| **Move Left / Right** | `A` / `D` or `Left` / `Right` | Left Stick X / D-Pad |
| **Aim Up (Musket)** | `W` or `Up` | Left Stick Y- / D-Pad Up |
| **Crouch / Drop Catwalk** | `S` or `Down` (+ `Space`) | Left Stick Y+ / D-Pad Down |
| **Jump** | `Space` | South Face (`A` / `Cross`) |
| **Dash (Evade / Air Dash)** | `Shift` | East (`B`) / Right Shoulder (`RB`) |
| **Slash / Combo / Execute** | `LMB` or `J` | West (`X` / `Square`) |
| **Guard Break (Power Attack)** | **Hold** `LMB` or `J` (`>= 0.30s`) | **Hold** West |
| **Siper Parry** | `RMB` or `K` | Left Shoulder (`LB`) |
| **Fire Cyber-Musket** | `E` or `L` | North (`Y` / `Triangle`) |
| **Use Flask** | `Q` | Left Trigger (`LT`) |
| **Toggle HUD** | `F1` | — |

---

## 4. Enemy AI Architecture & 5-Chapter Campaign Roster

### 4.1 Native Godot Combat AI Architecture
- **`EnemyCoordinatorComponent` (`enemy_coordinator_component.gd`):** Registered per combat room (`&"enemy_coordinator"`). Uses single-enemy bypass for duels and strict attack-token pacing (`request_attack_token` / `release_attack_token`) during multi-mob skirmishes so groups flank and pressure without desynced dogpiling.
- **`CombatBrainComponent` (`combat_brain_component.gd`):** Adapted tactical melee brain featuring:
  - Anti-kite pursuit scaling (`stalk_speed = 3.4`, `chase_speed = 6.3`, `enraged_chase_speed = 6.9` when player retreats)
  - Chase-on-evade checks mid-combo (`dash_close_speed = 12.2`)
  - Catwalk counterplay (`catwalk_camp_time` triggers `leap_slam` or `vault_up`; `drop_down` when player drops)
  - Reactive defense (`guard_hit_threshold = 3` queues `guard`, `counter_shove`, or `backstep` after non-staggered pressure)

### 4.2 Complete 7-Mob Roster Across 5 Chapters
| Ch. | Zone Aesthetic | Mob Archetypes Introduced | Weapon GLB(s) | Animation & Asset Status |
|---|---|---|---|---|
| **1** | **Kapalıçarşı Vaults** *(Rainy Neon Bazaar)* | 1. **Nizam Swordsman** (Melee duelist; `55 HP / 45 Posture` prototype)<br/>2. **Kalkan Warden** (Shield wall + flanged *gürz*; breakable guard)<br/>3. **Gözcü Lantern Drone** (Hovering laser-sight plasma orb; `25 HP`) | `weapon_nizam_saber.glb`<br/>`weapon_kalkan_shield.glb` + `weapon_warden_mace.glb`<br/>Built-in laser/plasma | **Models Imported:** `nizam_swordsman.fbx`, `kalkan_warden.fbx`, `enemy_gozcu_drone.glb`<br/>**Anims Curated:** Pack `02` (14 clips), Pack `03` (12 clips) |
| **2** | **Tersane Foundry** *(Cyber Shipyard & Furnaces)* | 4. **Teberdar Juggernaut** (Heavy armored halberdier, wide sweeping arcs & armor-piercing beak strikes) + Ch. 1 mix | `weapon_teber_halberd.glb` | **Tripo Ref Ready:** Ch. 2 ref<br/>**Anims Curated:** Pack `04` (12 clips) |
| **3** | **Aqueduct Bridges** *(Valens Skyways & Wind)* | 5. **Kemankeş Marksman** (Agile sniper-archer holding high platforms & catwalks) + Kalkan Wardens | `weapon_kemankes_bow.glb` + `weapon_kemankes_arrow.glb` | **Tripo Ref Ready:** Ch. 3 ref<br/>**Anims Curated:** Pack `05` (14 clips) |
| **4** | **Galata Spire** *(High-Speed Rooftops & Towers)* | 6. **Deli Skirmisher** (Feral high-aggression flanker with rapid multi-hit *cleaver* rushes) + Gözcü Drones & Kemankeş | `weapon_deli_cleaver.glb` (dual-wield ready) | **Tripo Ref Ready:** Ch. 4 ref<br/>**Anims Curated:** Pack `06` (13 clips) |
| **5** | **Topkapı Cyber-Citadel** *(Imperial Throne Complex)* | 7. **Humbaracı Alchemist** (Blast-suited siege grenadier lobbing plasma-ember bombs) + Combined Elite Directorate Forces | `weapon_humbara_bomb.glb` | **Tripo Ref Ready:** Ch. 5 ref<br/>**Shared Hits/Deaths:** Pack `07` (8 clips) |

### 4.3 Five Unique Bosses *(Distinct Movesets, Zero Stat-Preset Clones)*
Each chapter culminates in an original duel with custom timings, phase-2 behaviors, and dedicated animation packs (`C:\Users\furka\Desktop\Assets\ActionForge_5_Bosses`):

| Ch. | Boss Name | Core Fighting Identity & Mechanics | Implementation Status |
|---|---|---|---|
| **1** | **Turncoat Janissary** *(Hain Bölükbaşı)* | Agile sword duelist with 3-hit amber/crimson mixes, fencing pokes, leap-slams onto catwalks, reactive guard-ripostes (`TryBlock`), and Phase 2 fury (`<= 55%` HP). **`580 HP / 150 Posture`**. | **Playable in Tech Test** (`turncoat_janissary.tscn`, `22` retargeted clips, `weapon_turncoat_kilic.glb`) |
| **2** | **Teber Executioner** | Heavy *teber* crescent-halberd boss controlling entire floor lanes with delayed sweeping cleaves, ground shockwaves, and hyper-armored overhead slams. | **Anim Pack Curated** (`Boss_02_Teber_Executioner`, `18` clips) |
| **3** | **Kalkan Bastion** | Immovable imperial shield-juggernaut forcing aggressive *Guard Break* timings, shield-charge crushes across platforms, and retaliatory *gürz* shock-strikes. | **Anim Pack Curated** (`Boss_03_Kalkan_Bastion`, `18` clips) |
| **4** | **Kemankeş Phantom** | High-mobility sniper-duelist dashing between perches, pinning the arena with curving arrow volleys, feint shots, and close-quarters dagger/bow sweeps. | **Anim Pack Curated** (`Boss_04_Kemankes_Phantom`, `20` clips) |
| **5** | **Deli Berserker** | Relentless multi-phase imperial apex boss blending unhinged dual-blade flurries, wall-leap ambushes, and Phase-2 overdrive overdrive storms. | **Anim Pack Curated** (`Boss_05_Deli_Berserker`, `20` clips) |

---

## 5. Art Direction, Shader Pipeline & Asset Workflow

### 5.1 Stylized 3D Pixel-Cel Rendering Pipeline
- **Viewport & Downsampling:** Native `960 × 540` crisp pixel-art aesthetic (`default_texture_filter = 0`) paired with `texture_lod = 2.8` and `albedo_darken` / `albedo_desaturate` differentiation (`CelMaterialApplier`) so environments read darker (`ambient_floor = 0.09`, `albedo_darken = 0.65`) while characters pop clearly (`ambient_floor = 0.16`, `rim_strength = 0.42–0.45`).
- **3-Band Cel & Anime Ink Shaders:**
  - `res://shaders/cel_pixel_3band.gdshader` — Quantized 3-band lighting with `light_wrap = 0.45` and capped emission energy (`1.2` actors / `0.38` props) to eliminate noisy specular pixel flicker.
  - `res://shaders/outline_hull.gdshader` — `0.85 px` crisp dark navy ink outline (`#070914`) applied to dynamic actors and weapons.
  - `res://shaders/slash_vfx.gdshader`, `ring_vfx.gdshader`, `tapered_cut_vfx.gdshader`, `slowmo_impact_fx.gdshader`, `light_cone_vfx.gdshader` — Custom anime ink crescent slashes, radial slow-mo shockwaves, iaijutsu freeze-cuts, and lantern volumetric cones.
- **Stepped `15 FPS` Animation:** `SteppedAnimationComponent` quantizes humanoid rigs (`mixamorig_Hips` / `Hips` root-motion XY clamped, smooth crossfade blending) for tactile 2D-fighter keyframe snap.
- **Diegetic Lighting:** Low directional moonlight key (`0.22`) paired with warm flickering oil/plasma lanterns (`LanternFlickerComponent`, `EvidentLightGlowComponent`), cauldron glows, and Bazaar rain (`BazaarRainComponent`).

### 5.2 3D Model & Rigging Pipeline
1. **Humanoid Characters (Player + 6 Humanoid Mobs + 5 Bosses):** Symmetrical A-pose front Tripo 3D reference (empty hands, flat `#CCCCCC` studio background) -> Tripo 3D mesh -> Mixamo auto-rig (`mixamorig:Hips`) -> Godot 4.7+ native `BoneMap` retargeting (`mixamo_bonemap.tres` for characters; `synty_polygon_bonemap.tres` / `kevin_iglesias_humanm_bonemap.tres` for animation FBX packs with `fix_silhouette/enable = true`).
2. **Hard-Surface Drones & Weapons:** Rapid spatial prototyping & WebGL hologram audit (`0 errors, 0 warnings`) via `/construct`, followed by hero beveling, Neo-Ottoman Seljuk filigree, two-material edge contrast, and non-clipping diagonal leather grip wraps in **Blender 5.2.3 LTS** (`blender` MCP), exported as `+Y`-up grip-origin `.glb` files.

---

## 6. Audio & Music Direction

### 6.1 Music Aesthetic & Adaptive Structure
- **Sonic Identity:** Ottoman *Mehter* war instrumentation (*davul*, *kös* bass drums, piercing *zurna* / brass fanfare in *Hicaz* and *Hüseyni* makams) fused with dark cyberpunk synthwave basslines and distorted industrial percussion.
- **Interactive Layering:**
  - *Exploration / Platforming:* Moody atmospheric synth pulse + rain + sparse distant *zurna* motif (~105–112 BPM).
  - *Combat / Boss Encounters:* Full *davul/kös* driving march + industrial bass + aggressive brass hooks (~130–140 BPM).

### 6.2 Legal & Licensing Strategy for Mehter Themes
- **Style & Historical Melodies:** The Mehter genre and centuries-old historical compositions like ***Ceddin Deden*** (İsmail Hakkı Bey, d. 1927; Ahmet Muhtar, d. 1922) are in the public domain as underlying compositions — only modern third-party recordings carry master copyright.
- **Safe Production Path:** Never sample third-party YouTube/Mehteran recordings. Either compose original Mehter-inspired tracks in a DAW or synthesize fresh arrangements from scratch using public-domain melody ABC notation via **YuE2** (verifying individual-creator terms in YuE2's `MODEL_LICENSE`, and completing Steam's AI-generated audio disclosure if AI tracks ship in the commercial build).

### 6.3 SFX & Environmental Audio
- **Combat (`CombatAudioComponent`):** Layered steel parries, whiff cues, heavy *Guard Break* impact bass, *Iaijutsu* slash + explosion, musket capacitor charge & crack, amber/crimson telegraph chimes, footsteps/landings.
- **Environment (`RainAmbiencePlayer`):** Continuous Kapalıçarşı storm & bazaar ambience loop.

---

## 7. Technical Architecture & Production Roadmap

### 7.1 Component-Based Godot Architecture
All gameplay entities compose focused single-responsibility components under `res://scripts/`:

```
Player (Bolukbasi - CharacterBody3D)
 ├── InputComponent               (0.14s input buffering + hold guard-break detection)
 ├── MovementComponent            (Jolt 2.5D run/jump/dash/catwalk physics)
 ├── SteppedAnimationComponent    (15 FPS stepped playback + root clamp)
 ├── WeaponLoadoutComponent       (BoneAttachment3D sword/musket socket swap)
 ├── MusketCapacitorComponent     (4-tier Kazan meter + speed buffs)
 ├── CombatVFXComponent / TimeScaleComponent / CombatAudioComponent
 ├── HealthComponent / HurtboxComponent / HitboxComponent / ParrySensor
 └── StateMachine                 (Idle, Run, Jump, Fall, Dash, Attack, Parry,
                                   GuardBreak, Musket, Flask, Execute, Hurt, Death)

Enemies (TurncoatJanissary / NizamTrooper / NizamDrone)
 ├── HealthComponent / HurtboxComponent
 ├── CombatBrainComponent         (anti-kite, catwalk leap/vault, reactive defense)
 ├── EnemyCoordinatorComponent    (room-level multi-enemy attack token manager)
 ├── SteppedAnimationComponent + CelMaterialApplier
 └── BoneAttachment3D Weapon Mount (weapon_*.glb)
```

### 7.2 Current Asset & System Readiness Matrix
| Category | Ready / Implemented | Remaining Production Work |
|---|---|---|
| **Player Kit** | Full 13-state `StateMachine`, Yatağan + Musket loadout, Parry + GuardBreak + Dual Executions, VFX/Shaders | Final Flask refill/charge rules, checkpoint save hooks |
| **Ch. 1 Boss** | **Turncoat Janissary** (`580/150`, 22 clips, sword, full AI/platforming, post-parry stagger) | Final arena gate & defeat reward trigger |
| **Ch. 1 Mobs** | `nizam_swordsman.fbx`, `kalkan_warden.fbx`, `enemy_gozcu_drone.glb` imported; `nizam_saber`, `kalkan_shield`, `warden_mace` GLBs exported; Pack `02` & `03` anims curated | Wire `NizamSwordsman`, `KalkanWarden`, and `GozcuDrone` scenes/scripts (`EnemyCoordinatorComponent` ready); replace prototype `nizam_trooper` boxes |
| **Ch. 2–5 Mobs** | Tripo reference images generated & verified; Weapons (`halberd`, `bow`, `arrow`, `cleaver`, `humbara`) exported; Packs `04–07` anims curated | Convert refs in Tripo -> Mixamo rig -> import FBX -> author mob scripts/scenes |
| **Bosses 2–5** | Animation packs curated (`Boss_02`–`Boss_05`, `18–20` clips each) | Concept refs / Tripo models / dedicated boss AI scripts per chapter |
| **Environment** | `kapalicarsi_env.glb`, `kapalicarsi_props.glb`, playable `kapalicarsi_tech_test.tscn` | Full Chapter 1 multi-room progression + Ch. 2–5 environment modules |
| **Audio & UI** | `CombatAudioComponent`, `RainAmbiencePlayer`, `TechTestHUD` (`F1` toggle) | Custom *Mehter* cyberpunk soundtrack, Stylized Ottoman HUD (HP, Kazan cauldron gauge, Boss bar), Title/Pause menus |

### 7.3 Phased Milestone Roadmap
1. **Milestone 1 — Chapter 1 Complete Vertical Slice *(Immediate Next)*:**
   - Replace `NizamDrone` placeholder meshes with `enemy_gozcu_drone.glb`
   - Wire `NizamSwordsman` & `KalkanWarden` scenes with BoneMap animation libraries (`Packs 02/03`) and their Blender weapons
   - Expand `kapalicarsi_tech_test` into a 3–4 encounter Kapalıçarşı gauntlet ending in the Turncoat Janissary boss arena
   - Ship stylized Ottoman Combat HUD + main title/restart menu
2. **Milestone 2 — Chapters 2–5 Content Pipeline:**
   - Tripo convert + rig Ch. 2–5 mobs & Bosses 2–5; implement distinct projectile/shield/halberd/berserker enemy behaviors and chapter environment kits
3. **Milestone 3 — Audio, Progression & Polish:**
   - Integrate adaptive Mehter-cyberpunk BGM (`Ceddin Deden` remix + original tracks), checkpoint shrines/braziers, tutorialization without hand-holding, and controller vibration/polish
4. **Milestone 4 — Steam Demo & QA:**
   - Playtest balancing across all bosses, performance profiling (`>= 120+ FPS` target on `GL Compatibility`), Steam store page & Steamworks achievements

---

## 8. Open Design Decisions *(For Team Sign-Off)*
- [ ] **Flask Mechanics:** How many Flask charges per room/checkpoint (`3` uses resetting at checkpoints? Recharge via executions or kills?) and exact HP heal amount (`1` pip per use?).
- [ ] **Checkpoints & Death Loop:** Save-brazier / *Ocak* shrine placement between encounters vs. restarting current room cleanly (`CombatRoomController` already supports instant room reset).
- [ ] **Meta-Progression / Upgrades:** Linear skill unlocks across the 5 chapters (e.g., boss relics modifying Parry/Musket/Dash) vs. currency (*Akçe* / plasma shards) spent at friendly guild *Esnaf* shrines?
- [ ] **Narrative Delivery:** Brief dialogue boxes / stylized comic panels before each chapter boss vs. purely environmental storytelling?
