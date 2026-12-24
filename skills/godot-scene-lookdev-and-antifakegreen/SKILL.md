---
name: godot-scene-lookdev-and-antifakegreen
description: Use when building Godot 4 3D lighting, fog, shadows, flashlights, streetlamps, automated screenshot capture, or physics walk/step-up smoke tests, especially to prevent fake-bright debug screenshots and shadow acne.
---

# Godot Scene Look-Dev & Anti-Fake-Green Audit

Rules to ensure automated screenshots and smoke tests accurately reflect what players see and feel when pressing `F5`.

## 1. Anti-Fake-Green Screenshot Protocol

1. **Never mutate scene lighting in capture scripts**: `--capture-screenshots` must NOT alter `WorldEnvironment`, `Sun`, `tonemap_exposure`, fog, or any light energy. Assert before/after equality via an `_env_snapshot()` dictionary check (`env unchanged by capture: true`).
2. **Never capture in `--headless`**: Headless viewports produce empty/unusable images. Launch a real window:
   ```powershell
   & "<GODOT_EXECUTABLE>" --path . --resolution 1400x900 --log-file logs/capture.log -- --capture-screenshots
   ```
   Wait `await get_tree().process_frame` ×2 and `await RenderingServer.frame_post_draw`, then call `get_viewport().get_texture().get_image().save_png(out_path)`.
3. **Real camera, full coverage & COMBO-STATE visual review (Iron Law)**:
   - Use the real gameplay `fov` (e.g. `75°`) and capture every room, stairwell top/bottom, all exterior elevations/alleys, street landmarks, dead-end barricades, and dark-interior flashlight/no-flashlight checks.
   - **Never approve visual polish from isolated single-item studio shots alone.** Capture suites MUST include **real gameplay dual-wield and full-load inventory combinations** (e.g. left light + right long tool, open organizer with all strap/side-ring tools mounted, quick-stash corner view) — twisted wrists, off-screen flying hands, and tool-to-strap clipping almost always hide inside combinations.

## 2. Authentic Lighting & Shadow Rules (Neo-PSX / Moody 3D)

1. **Ban floating fake room lights**: Do not drop unshadowed `OmniLight3D` ceiling "white bombs" into rooms without physical light fixtures. Keep interiors moody using cold ambient skylight + very weak warm lights attached only to real fixture meshes (e.g. wall sconces `energy ~0.45, range ~5.5m`, table lamps `energy ~0.55, range ~6.0m`).
2. **True-shadow flashlight**: Set the main `SpotLight3D` to `shadow_enabled = true` (`shadow_bias = 0.08`, `shadow_normal_bias = 1.6`, `light_energy = 2.2~2.5`, `spot_angle = 24~26°`, `spot_angle_attenuation = 1.55`) so walls and furniture actually block the beam. Pair with an optional unshadowed weak `FlashlightSpill` (`energy ~0.20`, wider angle) for soft near-field bounce.
3. **Streetlamps must not bleed through walls**: Never use large unshadowed `OmniLight3D` (e.g. `13m`) for streetlamps — light leaks directly into dark indoor rooms. Use downward-pointing `SpotLight3D` (`shadow_enabled = true`, `spot_angle = 58°`, `spot_range = 12.5m`, `shadow_bias = 0.08`) plus a tiny glow omni (`range <= 2.0m`) at the bulb only. Verify with dark-room shots and occlusion probes.
4. **Kill diagonal sunlight shadow acne on single-sided walls**:
   - External single-plane wall/ceiling/roof meshes fail to block back-facing sun rays. Set `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED` on all non-glass structural meshes (keep glass at `SHADOW_CASTING_SETTING_OFF`).
   - Enable **PSSM 4 splits** on `DirectionalLight3D` (`directional_shadow_mode = 2`); tune `shadow_bias` / `shadow_normal_bias` tightly (start at `0.08 / 1.8`, tighten toward `0.04 / 0.75` for sun and `0.04 / 0.60` for shadowed flashlights once double-sided shadows are verified acne-free on stairs and halls).
5. **Ban `vertex_lighting` on large unsubdivided slabs**: Per-vertex lighting makes huge `32m–160m` road/plaza/floor slabs miss flashlight and streetlamp light pools completely. Use per-pixel diffuse shading (`diffuse_lambert`) in `psx_surface.gdshader`.
6. **Dynamic center-ray flashlight aim + wall retract**: Aim the flashlight spot beam toward the camera center raycast hit point so close targets align with the reticle, and retract the light origin backward slightly when hugging a wall to prevent beams leaking through.
7. **Strict `CanvasLayer` stack ordering**:
   - `Viewmodel SubViewport` (`layer = 99`) **below** `480p PostFX` (`layer = 100`) so held arms/tools share the exact retro pixel look.
   - Diegetic edge vignette (`layer = 101`), native subtitles (`layer = 102`), and interactive 3D bag UI/tooltips (`layer = 105`) **above** `PostFX` so text stays sharp.
8. **Fog tuning**: For a tight ~80m foggy urban block, `fog_depth_begin = 11.0~14.0` and `fog_depth_end = 44.0~54.0` preserves crisp nearby silhouettes while sealing distant voids (still place a far background block behind dead-end streets).

## 3. Physics Walk, Step-Up, Emission & Text Verification

1. **Diagonal fan intent step-up probes (no snagged curbs or wall-tangent gliding)**:
   - A single ankle ray at `0.16m` flies over `5cm` door thresholds and `14–16cm` curbs; probing only post-slide velocity slides diagonally along low steps instead of climbing them.
   - Cast a **fan of directions** (`[0°, +20°, -20°, +40°, -40°]`) around the movement **intent** vector (plus post-slide velocity when deflected), testing multi-height rays at `[0.03, 0.09, 0.17, 0.25]m`.
   - Filter with the collision normal: only treat faces where `inward.dot(intent) >= 0.20` as step candidates (never climb parallel walls brushed in passing).
   - Cast downward probes behind the face at inward offsets `[0.045, 0.09, 0.14]m` with `hit_from_inside = true` (automatically rejects solid full-height walls whose top sits above the probe origin) to find the true tread (`0.012m < step_h <= 0.32m`).
2. **Zero step-up speed bursts**: After lifting `global_position.y += step_h + 0.005`, do NOT execute an extra horizontal `move_and_collide(dir * 0.10)` before `move_and_slide()` — that stacks a teleport onto normal velocity. Instead, hold `y` with a short `_step_hold_timer = 0.22s` and let normal `move_and_slide()` carry the capsule across. Assert per-frame horizontal speed stays within `walk_speed ±10%` during smoke walks.
3. **Test real routes with `CharacterBody3D`**: Walk across asphalt -> curb -> threshold -> all stair risers -> landings -> every doorway, and sweep corridors laterally to catch invisible air walls or double-offset portal colliders.
4. **Global emission hygiene smoke gate**: Scan all `MeshInstance3D` materials in `--smoke-test` to ensure zero non-whitelisted `emission_enabled` / `SHADING_MODE_UNSHADED` surfaces (stops rogue glowing cardboard boxes in dark rooms).
5. **Native-resolution UI/subtitle `CanvasLayer`**: Render subtitles, tooltips, and prompts on a high-index native-res `CanvasLayer` above the `480p` post-FX shader so small/CJK text stays crisp.
6. **Reversible enemy/hazard mute switch**: Add a clean toggle on enemy spawners so playtesters can temporarily silence threats during bug hunts without deleting code/data or breaking `--smoke-test`.
