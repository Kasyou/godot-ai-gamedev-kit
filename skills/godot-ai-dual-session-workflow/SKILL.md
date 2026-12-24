---
name: godot-ai-dual-session-workflow
description: Use when organizing multi-session AI-assisted Godot 4 game development with a planner/reviewer agent and short-context specialist builder agents, maintaining persistent project memory, protecting manual editor edits, or running headless imports safely.
---

# Godot AI Dual-Session Workflow

A practical, token-efficient collaboration pattern for solo developers building Godot 4 3D games with AI agents.

## 1. Role Split

| Role | Responsibility | Context Lifetime |
|---|---|---|
| **Planner / Art Reviewer** | Maintains `docs/PROJECT_MEMORY.md`, drafts scoped task prompts, reviews real screenshots, resolves design conflicts, never blind-edits unrelated code. | Long-lived (restored via `PROJECT_MEMORY.md` when rotating sessions). |
| **Specialist Builder (A/B/C/D)** | Executes one focused stage: **A** scene shell & look-dev, **B** physical interactions, **C** AI / day-night loop, **D** single bespoke 3D prop via Blender pipeline. | **Short-lived** — retire and close once its milestone passes acceptance. |
| **Human Producer** | Approves gameplay/visuals, hand-dresses small interior clutter & local accents inside Godot Editor, decides when to rotate sessions. | Continuous. |

### Optional Scaling Pattern: Orchestrator × CLI Worker Cluster

When using a stronger multimodal model alongside fast/cheap CLI coding workers (which often have weak vision):
- **Multimodal Orchestrator**: Runs read-only parallel code audits, generates visual reference images when needed, defines architecture & bounded implementation waves with explicit **"DO NOT touch"** lists (e.g. audio, balance formulas, untouched scenes), performs real screenshot inspection, and handles git commits.
- **CLI Coding Worker**: Implements one strictly scoped wave per dispatch, runs automated smoke/capture commands, and reports exit codes & log summaries without making unrequested design changes.
- Commit cleanly after every verified wave so any regression rolls back in one command.

## 2. Persistent Memory Anchor (`docs/PROJECT_MEMORY.md`)

Keep a single file under `docs/` containing:
- Quick-recovery prompt for spinning up a fresh planner session with zero context loss.
- Milestone status table (owner, state, key deliverables).
- Verified technical truths (exact Godot CLI path, confirmed asset paths, known missing placeholders).
- Dated decision log recording root causes and accepted fixes.

## 3. Non-Negotiable Safety & Anti-Overwrite Rules

1. **No concurrent Editor + headless runs**: Confirm the Godot Editor is closed before running `--headless --import` or scene generators. Concurrent writes corrupt `.godot/` caches and flood the error panel with `progress_dialog.cpp` assertions.
2. **Protect manual `.tscn` edits**:
   - In the root scene builder, call `root.set_editable_instance(node, true)` on instanced sub-scenes so the human can expand, select, and drag child props/buildings directly in the editor.
   - Never invoke an all-in-one `main()` generator to overwrite scenes the user has already hand-dressed. Support targeted single-scene/single-building regeneration and preserve user overrides.
3. **Verify disk truth, never stale docs**: Before planning or modifying assets/layouts, inspect the actual `.tscn`, `.glb`, `.png`, and `SceneTree` (do not rely on outdated READMEs or blame "editor cache" without reading source files and timestamps).
4. **Honest reporting & scope discipline**:
   - Treat questions as questions, not build authorizations.
   - Do not add unrequested global fill lights, emission hacks, demo scenes, or delete existing assets.
   - If the same approach fails twice, stop, revert, and re-diagnose instead of stacking patches.
5. **UTF-8 no-BOM & clean Git hygiene**:
   - Write `.tscn`/`.tres`/`.gd` with Python `encoding="utf-8", newline="\n"` (avoid PowerShell `Set-Content -Encoding utf8`, which writes BOM and breaks `.tscn` parsing).
   - Never use `git add -A` on a multi-session working tree; stage explicit paths only. Name temporary probes `tests/tmp_*` or `tools/_probe.gd` and delete them (plus `.gd.uid`) immediately after verification.
6. **Steam GUI Godot headless caveat**: On Windows, Steam builds ship without a separate `*_console.exe`. Always pass `--headless --path . --log-file logs/<name>.log -- <args>`, then inspect **both** `$LASTEXITCODE` and the log file.

## 4. Stage Exit Checklist

- Target scene(s) rebuilt cleanly with zero `SCRIPT ERROR`.
- Smoke test log checked and exit code is `0`.
- Temporary probe files and stale logs deleted.
- Real visual screenshots reviewed (see `godot-scene-lookdev-and-antifakegreen`).
- `docs/PROJECT_MEMORY.md` updated before closing the builder session.
