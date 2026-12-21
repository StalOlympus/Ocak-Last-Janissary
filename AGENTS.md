# AGENTS.md — OCAK: Last Janissary

Guide for AI coding agents and contributors working on **OCAK: Last Janissary**.

## 1. Project Summary

- **Engine & Physics:** Godot `4.8-stable` (`GL Compatibility` renderer, `Jolt Physics`).
- **Resolution & Scaling:** `480x270` 3D `PixelViewport` (`SubViewport`) upscaled nearest-neighbor via `ViewportDisplay` to `960x540` (`canvas_items` window stretch).
- **Main Scene:** [scenes/main.tscn](scenes/main.tscn) orchestrates the post-process pipeline, HUD (`TechTestHUD`), and active stage ([scenes/stages/kapalicarsi_tech_test.tscn](scenes/stages/kapalicarsi_tech_test.tscn)).
- **Game Design Document:** See [docs/GDD.md](docs/GDD.md).
- **Important:** Never modify anything under `addons/` (`addons/godot_ai` tooling). Any backup zip created outside the workspace (e.g., in scratch folders) is not part of the project.

---

## 2. Architecture Principles (Component-Based Composition)

- **Composition over inheritance:** Entities (player, bosses, troopers, drones, props) are thin orchestrator scripts driving modular child `Node`/`Node3D` components.
- **Signals & exported `NodePath`s:** Components expose `@export` configuration and communicate via signals or exported paths rather than hardcoded deep-tree lookups.
- **Shared static `RefCounted` utilities:** Cross-cutting queries and procedural geometry/material builders belong in static helpers ([CombatQuery](scripts/core/combat_query.gd), [VFXFactory](scripts/vfx/vfx_factory.gd)).
- **No copy-paste duplication:** Whenever behavior (bars, pulsing markers, corpse physics, VFX builders, queries) appears in two or more scripts, extract a component or static helper.
- **Line budgets:** Keep entity controllers `<= 300 lines` and individual components, state scripts, and resource definitions `<= 150 lines`. Split state machines into `StateMachine` child `State` nodes rather than large `match` blocks.

---

## 3. Component & Utility Catalog

### Core & State Machine (`scripts/core/`, `scripts/stages/`)
- `combat_query.gd` (`CombatQuery`, `RefCounted`): Central group constants (`PLAYER_GROUP`, `ENEMY_GROUP`, `AUDIO_GROUP`) and static `get_player(from)`, `get_player_vfx(from)`, and `play_sfx(from, sfx_id, volume_db, pitch_jitter, base_pitch)`.
- `cel_material_applier.gd` (`CelMaterialApplier`, `Node`): Converts child `MeshInstance3D` surface materials into `cel_pixel_3band.gdshader` (`ambient_floor`, `shadow_lift`, `albedo_light_lift`, `rim_strength`, `specular_strength`, optional `outline_hull.gdshader` next pass).
- `state.gd` (`State`, `Node`): Base state class for `StateMachine` (`enter`, `exit`, `physics_update`, `update`).
- `state_machine.gd` (`StateMachine`, `Node`): Manages child `State` nodes; emits `state_changed(previous_state, new_state)`.
- `main.gd`: Root controller binding `PixelViewport` -> `ViewportDisplay` (`slowmo_impact_fx.gdshader`), `TimeScaleComponent` signals, `CameraRigComponent` pixel-snap scale syncing, and `F2`/`F3`/`F4`/`F5` preset hotkeys.
- `combat_room_controller.gd` (`CombatRoomController`, `Node`): Resets projectiles (`projectiles` group) and enemies (`enemies` group) when the player requests room restart.

### Entity & Combat Components (`scripts/components/`)
- `health_component.gd` (`HealthComponent`, `Node`): Tracks `current_hp`/`max_hp` and `current_posture`/`max_posture`; emits `damaged`, `posture_broken`, `died`, `health_changed`.
- `hurtbox_component.gd` (`HurtboxComponent`, `Area3D`): Layer `16` receiver calling `owner.try_block_incoming_hit(...)` before applying damage to `HealthComponent`; emits `hit_received`.
- `hitbox_component.gd` (`HitboxComponent`, `Area3D`): Mask `16` melee sweep collider (`activate`, `deactivate`); emits `hit_landed(hurtbox, hit_pos, damage)`.
- `enemy_bars_component.gd` (`EnemyBarsComponent`, `Node3D`): Attach to enemy `HPBar`; auto-connects to `HealthComponent` (`health_changed`, `damaged`, `refresh()`) and updates `Fill`/`PostureFill` transforms using `half_width` and optional `is_posture_broken_func`.
- `execution_marker_component.gd` (`ExecutionMarkerComponent`, `MeshInstance3D`): Attach to enemy `ExecRing`; pulses scale automatically while `visible == true`.
- `corpse_slide_component.gd` (`CorpseSlideComponent`, `Node`): Slides dead `Node3D` parents (`launch(vel_x)`, `stop()`), clamped to `[min_x, max_x]`, spawning skid sparks and corpse smoke via `CombatQuery.get_player_vfx(self)`.
- `combat_brain_component.gd` (`CombatBrainComponent`, `Node`): Boss/elite tactical combat AI (gap-closing, chase-on-evade, anti-kiting, Phase 2 thresholds, reactive guard/backstep).
- `enemy_coordinator_component.gd` (`EnemyCoordinatorComponent`, `Node`): Registers enemies in `enemy_coordinator` group and throttles simultaneous attacker tokens while letting solo duelists bypass throttling.
- `attack_token_component.gd` (`AttackTokenComponent`, `Node`): Handles per-enemy `enemy_coordinator` registration, token acquisition (`acquire()`), and release (`release()`).
- `arena_motion_component.gd` (`ArenaMotionComponent`, `Node`): 2.5D arena floor/gravity solver, X clamping, parabolic arcs (`launch_arc`, `land`), and `FacingMode` orientation (`ROTATE_Y` / `SCALE_X`).
- `melee_strike_component.gd` (`MeleeStrikeComponent`, `Node`): Manages `AttackArea` melee/parry windows (`begin_strike`, `open_parry_window`, `disable`), lunge deceleration (`advance_lunge`), and box/radius hit checks.
- `bone_weapon_mount_component.gd` (`BoneWeaponMountComponent`, `Node`): Attaches a `weapon_scene` to a skeleton `BoneAttachment3D`, applies `CelMaterialApplier`, and emits `weapon_equipped(weapon)`.
- `weapon_signal_glow_component.gd` (`WeaponSignalGlowComponent`, `Node`): Caches weapon blade/fuller and body cel materials from `BoneWeaponMountComponent` and drives amber/crimson telegraph shader glow.
- `enemy_telegraph_vfx_component.gd` (`EnemyTelegraphVFXComponent`, `Node3D`): Spawns amber/crimson telegraph glints (`spawn_telegraph`) and crescent slash VFX (`spawn_slash`).
- `posture_decay_component.gd` (`PostureDecayComponent`, `Node`): Decays enemy posture after out-of-combat delay (scaled in Phase 2) and refreshes `EnemyBarsComponent`.
- `hit_react_component.gd` (`HitReactComponent`, `Node`): Applies short directional `ModelPivot` flinch offsets on incoming damage and clears them on expiry.
- `combo_sequencer_component.gd` (`ComboSequencerComponent`, `Node`): Queues, weights/cycles, and pops categorized `BossMoveset` combos with Phase 2 variants and telegraph floors.
- `input_component.gd` (`InputComponent`, `Node`): Buffered player inputs (`jump`, `dash`, `attack`, `parry`, `musket`, `flask`, guard-break hold).
- `movement_component.gd` (`MovementComponent`, `Node`): 2.5D `CharacterBody3D` locomotion (run acceleration, jump/gravity shaping, dash timers/cooldowns).
- `stepped_animation_component.gd` (`SteppedAnimationComponent`, `Node`): Quantizes `AnimationPlayer` updates to `step_fps` (`12`/`15 FPS` Fighting-Game feel) with optional `mixamorig_Hips`/`Hips` XZ root clamping and `play_normalized_segment` / `play_windup` / `play_strike` helpers.
- `weapon_loadout_component.gd` (`WeaponLoadoutComponent`, `Node`): Swaps player glTF weapon sockets (`Yatağan` saber vs. cyber-musket) and updates `CelMaterialApplier` materials.
- `musket_capacitor_component.gd` (`MusketCapacitorComponent`, `Node`): Manages Kazan capacitor pips, tiers (`tier_changed`, `pips_changed`), and room-start charge snapshots.
- `combat_audio_component.gd` (`CombatAudioComponent`, `Node`): Joins `combat_audio` group and pools `AudioStreamPlayer` instances for quantized SFX playback (`play_sfx`).
- `combat_vfx_component.gd` (`CombatVFXComponent`, `Node3D`): Spawns player slashes, parry stars, musket charges/beams, dust puffs, dash afterimages, execution detonations, and skid/smoke bursts.
- `time_scale_component.gd` (`TimeScaleComponent`, `Node`): Drives hit-stop/slow-mo time dilation and emits `slowmo_visual_updated`, `shockwave_updated`, `screen_slice_updated`, `stage_cinema_updated`, and `execution_onebit_updated`.
- `camera_rig_component.gd` (`CameraRigComponent`, `Node3D`): Smoothed follow + look-ahead + trauma shake + blackout curtain, snapping camera coordinates to `viewport_pixel_height / pixel_scale_factor` (`pixel_snap_offset_updated`).
- `lantern_flicker_component.gd` (`LanternFlickerComponent`, `Node`): Modulates parent `Light3D.light_energy` with dual sine waves.
- `pixel_snap_object_component.gd` (`PixelSnapObjectComponent`, `Node`): Optional per-object visual texel-grid snapper (standby ProPixelizer helper; keep intact).

### Environment & VFX (`scripts/environment/`, `scripts/vfx/`)
- `bazaar_rain_component.gd` (`BazaarRainComponent`, `GPUParticles3D`): Falling storm rain streaks with `cast_shadow` disabled.
- `evident_light_glow_component.gd` (`EvidentLightGlowComponent`, `Node3D`): Spawns additive `light_cone_vfx.gdshader` quads (halo at `halo_z_offset`, optional cone/floor pool/plume) driven by parent light energy.
- `rain_ambience_player.gd`: Loops ambient rain WAV audio (`-14.0 dB`).
- `vfx_factory.gd` (`VFXFactory`, `RefCounted`): Static `make_unshaded_material(col, priority)` and `build_crescent_mesh(inner_r, outer_r, start_a, end_a, segs)`.
- `bouncing_spark_burst.gd` (`BouncingSparkBurst`, `Node3D`): Floor-bouncing directional spark needles with cooling color interpolation.
- `wreckage_shatter_burst.gd` (`WreckageShatterBurst`, `Node3D`): Flying/tumbling debri chunks for cyber-musket executions.

### Boss Architecture & Combo Data (`scripts/combat/`, `scripts/enemies/`, `scripts/enemies/boss_states/`)
- `combo_step.gd` (`ComboStep`, `Resource`), `combo_set.gd` (`ComboSet`, `Resource`), `boss_moveset.gd` (`BossMoveset`, `Resource`): Categorized, weight/probability-driven attack chains with Phase 2 overrides stored as `.tres` assets under `resources/bosses/`.
- `boss_controller.gd` (`BossController`, `Node3D`): Reusable component-driven boss orchestrator (`<= 300 lines`) wiring `HealthComponent`, `CombatBrainComponent`, `ComboSequencerComponent`, `StateMachine`, and enemy combat contracts (`is_executable`, `is_current_attack_parryable`, `on_parried_by`, `on_executed`, `try_block_incoming_hit`, `reset_enemy`).
- `turncoat_janissary.gd` (`TurncoatJanissary` extends `BossController`): Thin 3-line boss identity class configured by [scenes/bosses/turncoat_janissary.tscn](scenes/bosses/turncoat_janissary.tscn) and [turncoat_moveset.tres](resources/bosses/turncoat_janissary/turncoat_moveset.tres).
- `boss_states/` (`BossState` + 11 child `State` scripts): `Idle` (`boss_idle_state.gd`), `Dash` (`boss_dash_state.gd`), `Backstep` (`boss_backstep_state.gd`), `Guard` (`boss_guard_state.gd`), `Telegraph` (`boss_telegraph_state.gd`), `Strike` (`boss_strike_state.gd`), `Leap` (`boss_leap_state.gd`), `Traverse` (`boss_traverse_state.gd`), `Stagger` (`boss_stagger_state.gd`), `PostureBroken` (`boss_posture_broken_state.gd`), `Dead` (`boss_dead_state.gd`).

---

## 4. Groups, Contracts & Standby Assets

### Scene Groups
- `player` — Player root (`PlayerController`). Queried via `CombatQuery.get_player(self)`.
- `enemies` — All combat enemies/bosses. Queried by `PlayerController.find_executable_enemy()` and `CombatRoomController`.
- `projectiles` — Active `PlasmaProjectile` nodes cleared on room reset.
- `combat_audio` — `CombatAudioComponent`. Called via `CombatQuery.play_sfx(...)`.
- `enemy_coordinator` — `EnemyCoordinatorComponent` for attack token arbitration.

### Duck-Typed Combat Contracts
- **Enemies (called by player/parry/execute/hurtbox/room systems):**
  - `is_executable() -> bool`
  - `reset_enemy() -> void`
  - `is_current_attack_parryable() -> bool`
  - `on_parried_by(player: Node3D, p_facing: int) -> void` and `on_parried() -> void`
  - `on_execution_pierced(p_facing: int) -> void`
  - `on_execution_tremble(phase_t: float) -> void`
  - `on_executed(mode: StringName, p_facing: int) -> void`
  - `try_block_incoming_hit(damage: int, posture_damage: int, hit_pos: Vector3, from_dir: Vector3) -> bool`
- **Player (called by enemies/projectiles):**
  - `apply_enemy_hit(damage: int, unparryable: bool, from_dir: Vector3) -> bool`
  - `request_camera_trauma(amount: float) -> void`

### Standby / Tooling Files (Keep Intact)
- [scripts/enemies/training_dummy.gd](scripts/enemies/training_dummy.gd) & [scenes/enemies/training_dummy.tscn](scenes/enemies/training_dummy.tscn)
- [scenes/enemies/nizam_trooper.tscn](scenes/enemies/nizam_trooper.tscn) & [scenes/enemies/nizam_drone.tscn](scenes/enemies/nizam_drone.tscn) (currently instantiated dynamically or for test rooms rather than placed in `kapalicarsi_tech_test.tscn`)
- [scripts/components/pixel_snap_object_component.gd](scripts/components/pixel_snap_object_component.gd)
- [scripts/tools/export_retargeted_glb.gd](scripts/tools/export_retargeted_glb.gd) & [scenes/bosses/turncoat_janissary_retarget_test.tscn](scenes/bosses/turncoat_janissary_retarget_test.tscn)

---

## 5. Recipe: Adding a New Enemy

1. Create a scene (`Node3D` root) with child nodes:
   - `HealthComponent` (configure `max_hp`, `max_posture`)
   - `HurtboxComponent` (`Area3D` + `CollisionShape3D`, pointing `health_path = ^"../HealthComponent"`)
   - `HPBar` (`Node3D` with `EnemyBarsComponent` attached, setting `half_width` to match `BG`/`Fill` width, plus optional `PostureFill`)
   - `ExecRing` (`MeshInstance3D` with `ExecutionMarkerComponent` attached if executable)
   - `CorpseSlideComponent` (`Node` with `min_x`/`max_x` arena bounds if corpse skids)
   - `CelMaterialApplier` targeting the enemy visual root
   - Optional `CombatBrainComponent` + `SteppedAnimationComponent` for tactical/rigged enemies
2. Attach a thin AI script that:
   - Calls `add_to_group(CombatQuery.ENEMY_GROUP)` in `_ready()` and wires `hp_bars.is_posture_broken_func`.
   - Uses `CombatQuery.get_player(self)`, `CombatQuery.get_player_vfx(self)`, and `CombatQuery.play_sfx(...)` rather than custom lookups.
   - Implements the enemy combat contract (`is_executable`, `reset_enemy`, `is_current_attack_parryable`, `on_parried_by`, `on_execution_*`, `on_executed`).

### Recipe: Adding a New Boss
1. Create a `BossMoveset` `.tres` resource under `resources/bosses/<boss_name>/` containing categorized `ComboSet` / `ComboStep` chains (`combo`, `close_punish`, `crimson_lunge`, `dash_followup_crimson`, `dash_followup_amber`, `riposte`, `guard_expire`, `counter_shove`).
2. Assemble a `Node3D` boss scene (using [scenes/bosses/turncoat_janissary.tscn](scenes/bosses/turncoat_janissary.tscn) as template):
   - Set root script to `BossController` (or a tiny subclass) and configure exported clip names (`clip_idle`, `clip_walk`, ..., `clip_death`) plus combat tunings.
   - Wire `ArenaMotionComponent` and `HitReactComponent` **before** `StateMachine` (with the 11 `BossState` child nodes `Idle`..`Dead`), and `PostureDecayComponent` **after** `StateMachine`.
   - Attach `BoneWeaponMountComponent` (with weapon `PackedScene` and bone transform), `WeaponSignalGlowComponent`, `EnemyTelegraphVFXComponent`, `MeleeStrikeComponent`, `AttackTokenComponent`, and `ComboSequencerComponent` (pointing `moveset` to the `.tres` asset).
   - Zero monolithic boss scripts needed; only add a new `BossState` child script if a boss introduces a genuinely new mechanic.

---

## 6. Rendering & Post-Process Pipeline

Render order in [scenes/main.tscn](scenes/main.tscn):
1. `PixelViewport` (`480x270` 3D pass with `cel_pixel_3band.gdshader` + `light_cone_vfx.gdshader`)
2. `ViewportDisplay` (`slowmo_impact_fx.gdshader`: subpixel offset, shockwave, screen-slice, execution bloom)
3. `ArtisticPostProcessStack` (`TonemapperRect` → `ProPixelizerRect` → `OneBitRect`)

- **Single source of truth:** All preset profiles live in `.tres` files under `resources/postprocess/{tonemapper,propixelizer,onebit}/` and are loaded in exact UI enum order via `PRESET_PATHS` in `artistic_tonemapper_profile.gd`, `propixelizer_profile.gd`, and `artistic_onebit_profile.gd`. Only dynamic execution presets (`create_execution_style`, `create_impact_cut_preset`, `create_execution_slowmo_preset`) are constructed procedurally.
- **Hotkeys:** `F1` HUD toggle, `F2` cycle Tonemapper, `F3` cycle OneBit, `F4` Preset Picker overlay, `F5` cycle ProPixelizer.
- **Camera Sync:** Switching `ProPixelizer` presets emits `presets_changed` -> `Main._sync_camera_pixel_scale()` -> `CameraRigComponent.set_pixel_scale(...)` so camera snapping matches the macro-pixel grid.

---

## 7. Art, Lighting & Shader Rules

- **No dithering:** Keep `dither_band_width = 0.0` (`cel_pixel_3band.gdshader`), `dither_strength = 0.0`, and `use_lut_dither = false` (`ProPixelizerProfile`).
- **Execution-only One-Bit:** `onebit_preset` defaults to `"Exec Only"` (`intensity = 0.0` during normal play; drives active silhouettes only during slow-mo/executions via `TimeScaleComponent`).
- **GL Compatibility `OmniLight3D` cap:** Maximum **8 `OmniLight3D` nodes per mesh** in `GL Compatibility` (`kapalicarsi_tech_test.tscn` uses all 8 slots). Add extra fills using `SpotLight3D` or `DirectionalLight3D` only.
- **Environment `EnvCelApplier`:** Keep `specular_strength = 0.0` and `rim_strength = 0.0` on architectural geometry so camera movement does not slide view-dependent highlights along the catwalk rail.
- **Bronze + Cyan rule:** Never overlap cyan (`#18D6D0`) fill/stall lights or `rim_color` onto `Mat_AntiqueBronze` surfaces — cyan + amber-gold snaps to lime green in `ProP NES 8-Bit`.
- **No transient VFX `OmniLight3D`s or CA splits:** Combat VFX must not spawn transient `OmniLight3D`s (which evict stage lanterns under the 8-omni `GL Compatibility` cap and turn `Mat_AntiqueBronze` lime green when cyan), and `slowmo_impact_fx.gdshader` must avoid RGB chromatic-aberration splitting and additive cyan over warm surfaces.
- **Lantern glow depth:** Keep `EvidentLightGlowComponent` halos behind lantern cages (`halo_z_offset <= -0.08`, priority `0`) with oversized additive cones/floor pools disabled so glowing glass stays crisp.

---

## 8. Coding & File Conventions

- **GDScript:** Use static typing everywhere (`:=` or explicit `: Type`), tabs for indentation, `snake_case.gd` filenames matching `PascalCase` `class_name` declarations.
- **Windows PowerShell `.tres` hazard:** Godot `.tres` files **must** be UTF-8 **without BOM**. Never write `.tres` files with PowerShell `Set-Content -Encoding UTF8` (which writes a BOM in PowerShell 5.1); use Godot `ResourceSaver`, `edit_file`/`write_file`, or `.NET` `UTF8Encoding($false)`.

---

## 9. Verification Workflow (`godot-ai`)

1. After creating new `class_name` scripts or `.tres` files, call `filesystem_manage(op="scan")`.
2. Reload edited scenes (`scene_open(path=..., force_reload=true)`) and run the main scene (`project_run(mode="main", autosave=false)`).
3. Check `logs_read(source="editor", since_cursor=...)` and `logs_read(source="game")` — both must show **0 errors / warnings / parse failures**.
4. Capture `editor_screenshot(source="game", max_resolution=960)` and inspect via `read_file` to verify fighters, lanterns, bars, and lighting.
5. Use `editor_manage(op="game_eval")` for deterministic combat/component assertions, and always call `project_manage(op="stop")` when done.
