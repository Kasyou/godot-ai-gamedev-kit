# Changelog

All notable updates to this personal reusable Godot AI gamedev notebook will be documented in this file.

## [0.3.0] - 2026-12-24

### Added
- **New Reusable Agent Skill**: `skills/godot-performance-and-test-architecture/SKILL.md` — slim `<100`-line `main.gd` with on-demand dynamically loaded smoke/capture suites, centralized `RuntimeMode`, `Mesh` RID vertex/triangle caching, event-driven persistence, shared normalized material caches, `reset_static_state()`, `compress/mode=0` lossless PSX PNG gate, and relative-speed assertions.
- **New Template**: `templates/scripts/runtime_mode.gd` — single-source CLI/automation flag helper preventing `_ready()` vs `setup()` races.

### Changed
- **Upgraded 4 Skills** from full conversation transcript audit:
  - `godot-ai-dual-session-workflow`: added Orchestrator × CLI Worker Cluster bounded-wave pattern.
  - `godot-scene-lookdev-and-antifakegreen`: added **Combo-State Visual Review Iron Law** (never approve from isolated single-item shots alone), `CanvasLayer` ordering (`Viewmodel 99 < PostFX 100 < Vignette 101 / Subtitles 102 / UI 105`), banning `vertex_lighting` on large unsubdivided slabs, dynamic center-ray flashlight aim + wall retract, and tightened shadow biases (`0.04/0.75`, `0.04/0.60`).
  - `godot-viewmodel-subviewport-and-3d-inventory`: added layer ordering + ambient/held-light sync, low/peripheral held composition, realistic indoor locomotion baseline (`2.5 / 4.6 / 1.35 m/s`), `Vector2.move_toward` smoothing, `0.55s` hold guard for destructive bare-hand drops, and mouse-DOWN melee triggers.
  - `godot-diegetic-containers-and-doors`: added interaction targeting precision (open-drawer pickups over back plates, inactive barricades yielding to curtains, 1px dark reticle outline, cubic ease-out, explicit `_deg`/`_rad` naming).
- **Updated Templates**:
  - `templates/shaders/psx_480p_steady/psx_surface.gdshader`: per-pixel lighting (removed `vertex_lighting` so large slabs keep flashlight & streetlamp pools).
  - `templates/shaders/diegetic/vital_vignette.gdshader`: separate-channel tinting (blood-red health only, cool slate fatigue, cool grey hunger).
  - `templates/scripts/fps_stepup_controller.gd`: realistic indoor pacing (`2.5 / 4.6 / 1.35 m/s`) and `Vector2.move_toward` diagonal smoothing.
- Synced all newly mined pitfalls into `knowledge/EXPERIENCE.md` and `knowledge/lessons/*.md`.

## [0.2.0] - 2026-12-24

### Added
- **3 New Reusable Agent Skills (`skills/`)**:
  - `godot-git-worktree-parallel-dev`: Safe sibling `git worktree` multi-session workflow, independent physical `.godot/imported/` cache seeding, strict branch file-ownership whitelists, and clean merge/remove lifecycle.
  - `godot-viewmodel-subviewport-and-3d-inventory`: Transparent viewmodel `SubViewport` anti-wall-clip setup, mandatory FOV sync before fitted pose math (`75° ↔ 50°` crop fix), pure-math 15-axis SAT OBB packing with strict back-wall Z anchoring, depth-ladder bag tiers, fixed-shell framing, isolated bag inspection lamp, native-resolution high `CanvasLayer` text, and parametric one-shot FPS hand grip poses.
  - `godot-diegetic-containers-and-doors`: 3-tier physical container rigging (`hinge_node`/`slide_node` & Blender-carved sealed 5-face PSX-grain cavities replacing flickering `swap_mesh` panels), explicit door swing modes (`inward`/`sliding`/`saloon_double`), leaf-mounted moving door latches with static catches, ghost-preview placement, `lit` persistence, and global emission hygiene smoke gate.
- **New Generic Templates & Shaders (`templates/`)**:
  - `templates/tools/worktree_helper.ps1`: Repo-agnostic Godot 4 `git worktree` helper (auto sibling `<repo>_worktrees`, running-process guard, `robocopy /MIR` cache seed).
  - `templates/scripts/world_noise_bus.gd`: Decoupled timed 3D world noise event bus with TTL pruning and configurable radii.
  - `templates/shaders/diegetic/vital_vignette.gdshader`: Diegetic HUD-free health/fatigue/hunger vignette overlay.

### Changed
- Upgraded `godot-scene-lookdev-and-antifakegreen` with diagonal fan intent step-up probes, global emission hygiene smoke gate, native-res text `CanvasLayer` rule, and reversible enemy mute switch pattern.
- Upgraded `godot-psx-asset-pipeline` with Blender hollow cavity/drawer splitting and 1:1 hero-prop showroom audit gates.
- Upgraded `templates/scripts/fps_stepup_controller.gd` with diagonal fan intent step-up (`0/±20/±40°`, inward normal dot `>= 0.20`, `hit_from_inside = true` down-probes).
- Synced all new pitfalls & workflow lessons into `knowledge/EXPERIENCE.md` and `knowledge/lessons/*.md`.

## [0.1.0] - 2026-12-19

### Added
- **4 Reusable Agent Skills (`skills/`)**:
  - `godot-ai-dual-session-workflow`: Planner/reviewer + short-context specialist builder workflow, persistent `PROJECT_MEMORY.md`, editor edit protection, and clean git habits.
  - `godot-scene-lookdev-and-antifakegreen`: Anti-fake-green screenshot capture rules (no environment/exposure tampering, non-headless window capture), double-sided shadows to eliminate sunlight shadow acne, true-shadow flashlights/streetlamps, and multi-height step-up physics verification.
  - `godot-3d-scene-and-prop-rules`: Human-scale modular rooms (`3.2m` / `0.80x`), solid wall thickness + facade setback/seam overlap rules, anti-matchbox exterior details, 3D recessed windows, and 11 permanent scene/prop placement & AABB calibration gates.
  - `godot-psx-asset-pipeline`: Cross-pack matte Neo-PSX material normalization, dirty glass replacement, black `baseColorFactor` fix, Blender batch conversion/splitting hygiene, and offline HTML curation catalog workflow.
- **Sanitized Knowledge Base (`knowledge/`)**:
  - `EXPERIENCE.md`, `build_rules.md`, and `lessons/{godot4_pitfalls,scene_and_art_pitfalls,ai_collab_pitfalls}.md`.
- **Decoupled Templates, Scripts & Shaders (`templates/`)**:
  - `AGENTS.md.template`, `PROJECT_MEMORY.md.template`.
  - `scripts/{psx_asset_normalizer,fps_stepup_controller,procedural_sfx}.gd`.
  - `shaders/psx_480p_steady/` and `shaders/psp_chunky/`.
