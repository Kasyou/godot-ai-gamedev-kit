---
name: godot-git-worktree-parallel-dev
description: Use when running multiple parallel AI coding sessions on the same Godot 4 repository using git worktree, isolating .godot/imported caches, defining branch file-ownership whitelists, or merging feature worktrees safely.
---

# Godot 4 Git Worktree Parallel Development

Safe workflow for running multiple short-context AI sessions concurrently on one Godot 4 repository without `.godot/` cache corruption or `.tscn` merge disasters.

## 1. Directory & Cache Isolation Rules

1. **Sibling root, never nested**: Place worktrees in a **sibling** folder `<repo>_worktrees/<slug>` — NEVER inside the main Godot project folder (Godot would recursively scan and double-import the copy).
2. **Independent physical `.godot/imported/` copy (no symlinks)**:
   - Never share `.godot/` via symlinks or directory junctions when two Godot processes may run at once.
   - Seed each new worktree with a one-way physical copy (`robocopy /MIR`) of `.godot/imported/` so each session can run `--headless --import`, `--smoke-test`, and window captures independently without paying a full multi-minute re-import.
3. **Close Godot before seeding**: Abort `-SeedCache` if any `godot` process is running, avoiding partial/corrupt cache copies.
4. **Ignore transient artifacts**: Ensure `.gitignore` ignores `.godot/`, `logs/`, `*.blend`, `tests/tmp_*`, and thumbnail caches so branches stay clean.

## 2. Strict File-Ownership Whitelists

Before spawning parallel sessions, assign mutually exclusive write paths:

| Parallel Scenario | Branch Allowed Paths | Strictly Reserved for Integration Branch (`main`) |
|---|---|---|
| **Multiple buildings / levels** | `data/<area>_props.json`, `scenes/<area>.tscn`, `assets/custom/<area>/` | `scenes/main.tscn`, `scripts/main.gd`, shared floorplan JSON, shell builders, player controller |
| **Independent modules** (e.g. 3D inventory sandbox, AI prototype) | `scripts/<module>/`, `scenes/tests/<module>_sandbox.tscn`, `assets/custom/<module>/` | `scenes/main.tscn`, `scripts/player/`, `docs/PROJECT_MEMORY.md`, `docs/build_rules.md` |
| **Hero 3D prop packs** (pure Blender pipeline) | `assets/custom/<pack>/`, `scripts/tools/<pack>/`, `scripts/tests/<pack>_showcase.*` | Active gameplay scripts and protected map `.tscn` files |

## 3. Standard Lifecycle (see `templates/tools/worktree_helper.ps1`)

1. **Create & seed**:
   ```powershell
   .\scripts\tools\worktree_helper.ps1 -Action create -Branch feat/<topic> -SeedCache
   ```
2. **Run one focused AI session per worktree**, explicitly stating its allowed write whitelist in the prompt.
3. **Verify inside the worktree**: Check zero `.blend` files, zero temporary probe scripts, smoke test green, and real window screenshots verified. Commit only explicit task paths on the feature branch.
4. **Integrate on `main`**:
   ```powershell
   git merge --no-ff feat/<topic>
   ```
   Re-run the **full** master `--smoke-test` (and sandbox tests if touched) before closing the milestone.
5. **Clean up**:
   ```powershell
   .\scripts\tools\worktree_helper.ps1 -Action remove -Branch feat/<topic>
   ```
   The helper refuses removal if uncommitted changes exist and safely leaves the branch ref intact until you explicitly delete it.
