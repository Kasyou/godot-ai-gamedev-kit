---
name: godot-psx-asset-pipeline
description: Use when importing, normalizing, batch-converting, or curating mixed third-party Neo-PSX / retro 3D asset packs (GLB/FBX/OBJ) in Godot 4 to eliminate plastic sheen, broken textures, glowing white glass, and bloated libraries.
---

# Godot Neo-PSX Asset Pipeline & Curation

Practical workflow for turning mismatched low-poly third-party packs into one cohesive, lightweight Godot 4 Neo-PSX asset library.

## 1. Cross-Pack "De-Plastic" Material Normalization

Mixing packs from different authors causes glossy plastic highlights, mismatched color temperatures, and blown-out white glass. Attach a reusable `@tool` normalizer script (see `templates/scripts/psx_asset_normalizer.gd`) to imported GLB/FBX roots so `.tscn` files stay compact without duplicating embedded meshes:

1. **Non-metal matte clamp**: Set `metallic = 0.0`, `metallic_specular = 0.25`, `roughness = clampf(maxf(roughness, 0.88), 0.88, 0.95)`, `texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST`.
2. **Real metals**: Only keep lower roughness (`0.60~0.85`) when `metallic >= 0.5` AND `metallic_texture != null`.
3. **Black `baseColorFactor` trap**: Some converted GLB/FBX materials leave `albedo_color` near `(0, 0, 0)` while binding a real `albedo_texture`, rendering pure black. Lift `(r+g+b) < 0.08` back to white before tinting.
4. **Cohesive cold/muted tint**: Multiply albedo slightly toward a unified palette (e.g. `Color(0.81, 0.86, 0.91)` or darker for `double_sided` assets).
5. **Kill glowing "lightbox" window/door glass**: Detect thin slab glass meshes (sorted AABB dims: `dims[0] <= 0.06`, `dims[1] >= 0.4`, `dims[2] >= 0.4`), override with dark semi-transparent dirty matte glass (`emission_enabled = false`, `cast_shadow = SHADOW_CASTING_SETTING_OFF`, `cull_mode = CULL_DISABLED`).
6. **Shader filter gotcha**: Do not use shaders hardcoding `filter_linear_mipmap_anisotropic` on 64–128px PSX textures; use `filter_nearest_mipmap_anisotropic` (`templates/shaders/psp_chunky/psp_chunky_nearest.gdshader`). Keep `affine_strength = 0.0` and `snap_resolution = 0.0` in `psx_surface.gdshader` to prevent motion sickness on large indoor planes.

## 2. Batch Import & Conversion Hygiene

1. **Delete `.blend` files before `--headless --import`**: Any `.blend` inside the Godot project triggers headless Blender configuration errors and aborts `.import` generation for surrounding GLBs. Keep source `.blend` files in an external archive.
2. **Remove `.unitypackage` / `UCX_` clutter** before moving packs into `assets/external/`.
3. **Batch Blender conversion & multi-asset splitting**:
   - Convert legacy packs to `.glb`; auto-relink disconnected image texture nodes before export so textures embed properly.
   - Split packed multi-prop FBX sheets into individual **bottom-centered** `.glb` files (`min_y = 0`, centered X/Z).
4. **Grey FBX texture fallback**: Many FBX files leave `albedo_texture` empty even though a matching `.png/.jpg` sits in the same folder with mismatched casing. Match case-insensitively by basename (and `basename_*` prefix).
5. **Preserve `CULL_DISABLED` on inverted roofs**: Inspect the source material's `cull_mode` before replacing it; roofs modeled with inward normals vanish under `CULL_BACK`.
6. **Serialization hygiene**: When baking imported GLBs into saved `.tscn`s via `PackedScene.pack()`, copy `MeshInstance3D` mesh/material/transform onto plain nodes and set `node.owner = scene_root` (do not nest modified GLB instance children inside the pack).
7. **Always check import logs**: Watch for missing `.mtl` on legacy `.obj` files and verify `0 ERROR` with the Godot Editor closed.

## 3. Asset Curation & Safe Pruning Workflow

When third-party packs grow to 1,000+ models:
1. Build a deduplicated JSON index grouping seasonal/color variants under one primary representative per category (plus a low-priority pre-filter bucket).
2. Render clean 3/4 thumbnails (e.g. via Blender batch script) into an **offline HTML review catalog** with keep / star / drop buttons and JSON export.
3. Optionally build a **1:1 Godot `F6` walkthrough showroom gallery** (`1` representative per category) to judge real scale and shader look in-engine.
4. Before deleting any `drop` file, cross-reference **all active `.tscn` and `.json` manifests** — protect referenced items in a report list and only remove unreferenced files + their `.import`/`.mtl` sidecars (keep originals backed up in an external archive).

## 4. Blender Hollow Cavities & Hero Prop Showroom Audits

1. **Hollow drawer cavities & split fronts**: For welded cabinets/dressers, split moving doors/drawers in Blender, build sealed **5-face hollow interior trays**, and assign matched-temperature `48×48` PSX grain textures (wood/aged steel) so interiors read cleanly under flashlight beams without bottom leak-through or handle ghosting.
2. **Programmatic Hero Prop Pipeline + 1:1 Showroom Gate**:
   - Generate hero props via scripted Blender builds into an isolated `assets/custom/<pack>/` directory (zero `.blend` left in Godot `assets/`).
   - Mount them in a dedicated 1:1 showroom scene with an automated smoke audit asserting: matte roughness `>= 0.86`, `metallic == 0.0` (non-metals), canonical **`-Z` forward axis**, target triangle budget, and practical world clearance (e.g. rainwater barrel spigots elevated on a plinth/block so buckets fit underneath).
   - Ensure emissive bulb/flame cores sit accurately inside glass housings (never floating near the base).
