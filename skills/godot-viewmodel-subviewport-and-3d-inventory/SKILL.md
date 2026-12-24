---
name: godot-viewmodel-subviewport-and-3d-inventory
description: Use when implementing Godot 4 first-person arms, held tools, viewmodel SubViewport anti-wall-clip rendering, 3D physical backpacks/OBB packing, FOV-synced framing, or crisp native-resolution HUD text over low-res retro post-FX.
---

# Godot Viewmodel SubViewport & 3D Physical Inventory

Battle-tested patterns for clip-free first-person arms, tactile diegetic 3D backpacks, and sharp UI text over 480p retro pipelines.

## 1. Anti-Wall-Clip Viewmodel `SubViewport`

1. **Isolate rendering layer**: Render first-person arms, held tools, and open 3D backpacks inside a transparent viewmodel `SubViewport` (with its own camera + `cull_mask` layer) composited over the main world so arms/weapons never clip into walls, trailers, or furniture when standing close.
2. **Sync world light positions**: Handheld lights (flashlights, lanterns) still need to illuminate the **main world** with real shadows. Sync each main-world light's `global_transform` to the corresponding hand/grip bone's world transform every frame rather than trapping the light inside the viewmodel viewport.
3. **Always sync FOV BEFORE framing math**:
   - A classic bug: the viewmodel camera sits at gameplay FOV (`75°`), then organizer mode (`Tab`) narrows FOV to `50°` **after** computing bag distance — causing telephoto top/bottom cropping!
   - Extract a `_sync_vm_fov() -> bool` helper and call it **before** `_compute_fitted_pose()`. Also check FOV changes at the start of `_process()` and immediately recompute `_active_pose` + refresh `_pivot.transform` (including completing any active transition).

## 2. Tactile 3D Physical Backpack (No Rigid-Body Pile Explosions)

1. **Pure-math SAT OBB packing (no live rigid bodies)**:
   - Model the compartment as a volume-local box (`origin` at min corner, `x` right, `y` up, `z` front).
   - Use exact oriented bounding box containment + 15-axis Separating Axis Theorem (SAT) overlap tests, weight caps, and single-axis `45°` rotation (`R`) around the compartment depth axis. Avoid real-time physics stacking, which jitters and explodes.
2. **Strict back-wall Z anchoring (`back_z`)**:
   - Without an underlying overlapping item behind its XY footprint, an item MUST sit flush against the back panel (`center.z = half_extent.z`).
   - Only when its XY footprint genuinely overlaps another item (face-touching does not count) does it stack forward (`center.z = max(oc.z + ohe.z) + he.z`). Prevents identical items from sitting at random depths and looking weirdly scaled by perspective.
3. **Depth-ladder packing tiers**: Design bag depths intentionally against item sizes (small bag > can diameter, medium bag > can height so cans stow depth-first, large bag > book width so books slide vertically). When depth allows, orient longest axis into Z to save XY plane space.
4. **Fixed-shell framing (`Tab` vs `Q`)**:
   - **Organize (`Tab`)**: Frame the **fixed bag shell bounds** (never dynamic outer attachments or straps that shrink the bag!) to **`88%–92%` of viewport height** with `4%–6%` breathing margin. Hide drooping lower lid flaps so the cavity fills the screen.
   - **Quick-stash (`Q`)**: Tuck the bag into the lower-left corner (~`22%–28%` wide / `42%–48%` high), canted open toward the player so >`65%` of center/right view remains usable. Allow walking (block sprinting).
5. **Dedicated layer-isolated bag lamp**: Turn on an interior inspection light **only in `Tab` mode** (strictly off in `Q` mode), isolated via `light_cull_mask` so zero light leaks into dark rooms.
6. **Hard-edge drag feel**: Slide dragged items along compartment boundaries with `4mm` snap hysteresis, edge-highlight feedback, and damped clack audio — avoid ping-pong flicker in narrow gaps. Verify items fit in the cavity **before** `Q` quick-stashes them so `Tab` never crashes or drops items out of bounds.

## 3. First-Person Hands & Native-Resolution Text

1. **Hide empty hands & decouple L/R**: Hide arms by default when empty. Bind each item's grip pose strictly to its holding hand (never show a clenched off-hand fist when only the left hand holds a light). Hide both arms during heavy two-hand carries, parking bulky crates cleanly along the bottom ~`28%–35%` of screen.
2. **One-shot parametric grip poses**: Match held viewmodel scale to arm scale (`~1.0` relative) rather than shrinking items beneath oversized arms. Compute finger curls **once on item switch** from cached cylinder/handle/flat-box templates + item dimensions (zero per-frame physics reads).
3. **Atomic swaps & slot discipline**: Perform hand-to-hand item swaps atomically at the pure data level so items can never vanish mid-transition. Lock long two-handed/heavy tools strictly to the dominant hand; track `origin_slot` for side-ring quick-draws with short stow/draw transitions (`~0.20s / 0.22s`).
4. **Native-resolution high `CanvasLayer` for text**: Never let small tooltips, item descriptions, or CJK subtitles pass through a `480p` retro post-FX buffer (turns text mushy). Render them on a separate high-index `CanvasLayer` above the post-FX shader.
