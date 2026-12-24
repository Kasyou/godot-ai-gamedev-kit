---
name: godot-performance-and-test-architecture
description: Use when structuring Godot 4 production entry scripts with on-demand smoke/capture suites, centralizing CLI automation flags, eliminating per-frame mesh/data bottlenecks, or enforcing lossless texture import and text encoding hygiene.
---

# Godot Performance & Test Architecture

Patterns to keep Godot 4 projects fast, maintainable, and free of bloated `main.gd` god-scripts as automated checks grow past hundreds of assertions.

## 1. Slim Entry Script + On-Demand Test Suites

Do NOT let smoke tests and screenshot runners bloat `scripts/main.gd` into a 10,000+ line file compiled on every `F5` launch.

- Keep `scripts/main.gd` as a **thin `<100`-line production entry**.
- Dynamically `load()` test suites **only** when CLI automation flags are present:
  - `scripts/tests/main_test_shared.gd` (shared assertions, helpers, AABB probes)
  - `scripts/tests/main_smoke_suite.gd` (headless regression assertions)
  - `scripts/tests/main_capture_suite.gd` (non-headless real-window screenshot shots)
- Normal `F5` gameplay loads and compiles **zero** test code.

## 2. Centralized `RuntimeMode` Detection

Divergent hardcoded flag checks (`--smoke-test`, `--capture-*`, `DisplayServer.get_name()`) across scripts cause subtle races — e.g. a subsystem's `_ready()` running automation defaults that overwrite an earlier `setup()` call.

- Centralize all checks in one static helper (see `templates/scripts/runtime_mode.gd`): `is_smoke_test()`, `is_capture_mode()` (matches `--capture*`), `is_headless()`, and `is_automated()`.
- Make `_ready()` respect prior explicit `setup()` calls rather than unconditionally re-initializing state.

## 3. Hot-Path Performance & State Hygiene

1. **Cache `Mesh` RID geometry**: Never call `mesh.surface_get_arrays()` every frame during drag/hover/raycast loops (especially in 3D inventory or organizer modes). Cache extracted vertex/triangle arrays keyed by `mesh.get_rid()`.
2. **Event-driven world persistence**: Avoid scanning `get_all_records()` every frame. Drive world item materialization via signals, deterministic path-based UIDs, and per-`part_id` toggle caches with low materialization thresholds (`~0.02`).
3. **Cross-instance shared material caches**: When normalizing third-party assets across hundreds of nodes, share normalized `StandardMaterial3D`/`ShaderMaterial` instances via a global/shared cache keyed by source resource/parameters rather than duplicating identical materials per node.
4. **Reset static state between runs**: Interactive containers and audio singletons that hold static node references must guard with `is_instance_valid()` and expose `reset_static_state()` so multi-scene tests do not leak stale refs.

## 4. Import & Encoding Hygiene Gates

1. **Lossless low-res pixel textures**: Assert `compress/mode=0` in `assets/custom/**/*.png.import` so crisp PSX/retro pixel textures never get crushed by VRAM lossy compression artifacts.
2. **Text & scene integrity**: Check `bom=False`, `crlf=0` (consistent LF), and `dup_uids=0` across generated `.tscn`/`.tres`/`.gd` files.
3. **Relative speed assertions**: Express physics walk smoke assertions as ratios of `walk_speed` (e.g. `±10%`), not brittle hardcoded numbers like `4.0 m/s`, so tuning locomotion pacing never causes false failures.
