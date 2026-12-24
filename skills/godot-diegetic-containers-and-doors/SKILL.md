---
name: godot-diegetic-containers-and-doors
description: Use when rigging interactive 3D containers (hinged cabinets, sliding drawers, hollow cavities), multi-mode doors with leaf-mounted latches, diegetic ghost item placement, or enforcing persistent lit state and emission hygiene in Godot 4.
---

# Godot Diegetic Containers, Doors & Placement

Patterns for physical "what you see is what you get" furniture, doors, and world placement without 2D inventory popups.

## 1. 3-Tier Physical Container Rigging

Before rigging any cabinet, desk, or chest, **inspect the actual vertex geometry** — never rig fake drawers onto solid decorative desks!

1. **Native multi-mesh (`hinge_node` / `slide_node`)**: Assets whose doors or drawers are already separate child meshes bind directly to hinge rotation or linear slide axes (`travel` measured from mesh depth, e.g. `0.42m` for deep file drawers).
2. **Avoid vanishing `swap_mesh` panels**: Swapping `closed.glb` ↔ `open.glb` often flickers textures or hides front faces abruptly. Prefer upgrading high-frequency cabinets (like multi-tier filing cabinets) to true `slide_node` independent drawers.
3. **Blender-carved hollow cavities for welded hero furniture**:
   - Split welded front panels into moving doors/drawers.
   - Build sealed **5-face hollow interior trays/cavities** (zero bottom leak-through, zero duplicate handle ghosting).
   - Coat interior walls with **matched-temperature low-res PSX grain textures** (`48×48` rough wood or aged steel) instead of pure unlit black voids so flashlights reveal believable depth.
   - Split collision strictly: the static frame wraps only non-moving sides; each door, drawer, or lid owns its own `StaticBody3D + BoxShape3D + Interactable` script so raycasts never hit an enclosing body box first.
   - Verify **zero Z-fighting** inside open ovens, fridges, and cabinets, and confirm open sweeps do not hit chairs or walls.

## 2. Multi-Mode Doors & Leaf-Mounted Latches

1. **Explicit swing modes**: Configure per door via data manifest (never guess from opening width):
   - `inward`: Single-leaf inward swing (`0° ↔ 95°`) pivoting around the measured hinge edge.
   - `sliding`: Linear lateral slide for shopfronts/glass doors.
   - `saloon_double`: Dual-leaf bidirectional push doors.
2. **Leaf-mounted latches + static catches**:
   - Never leave a door latch hovering in world space when a door opens!
   - Mount the **moving latch/bolt** as a child of the rotating door leaf node so it travels cleanly with the door.
   - Mount the **static strike plate / catch** on the non-moving wall/frame side.

## 3. Diegetic Item Placement, Lit Persistence & Emission Hygiene

1. **Ghost-preview placement (`G`)**:
   - Rather than overloaded long-press drop buttons that clash with melee actions, use a dedicated placement preview key (`G`): show a semi-transparent ghost mesh under the crosshair, allow switching hand (`X`), rotating `45°` (`R`), snapping (`Shift`), confirming (`LMB` or second `G` for quick-place), and cancelling (`RMB`).
   - When no table/shelf surface is aimed at, fall back gracefully to the safe floor spot in front of the player's feet.
2. **Persist `lit` state across the full item lifecycle**: Flashlights and lanterns must preserve their on/off `lit` boolean through pickup, hand swap, ground placement, and drop (reset `lit = false` only when stowing onto a belt/strap holster if desired by design).
3. **Global emission hygiene smoke gate**:
   - Some third-party FBX/GLB assets ship with rogue `emission_enabled = true` or `unshaded` materials, causing cardboard boxes or clutter to glow eerily in pitch-black rooms.
   - Scan every `MeshInstance3D` material in `--smoke-test`: zero out unexpected `emission` / `unshaded`, allow only an explicit whitelist (UI highlights, bulb cores/wicks, guide outlines), and assert `violations == 0`.
4. **Interaction targeting precision & tactile polish**:
   - Pickups sitting inside open drawers must win raycast priority over the container's back plate.
   - Inactive barricade colliders should yield to curtains behind them when the player holds no usable plank/hammer.
   - Add a `1px` dark outer outline around minimal white reticles so they stay legible over bright walls and sunlit windows.
   - Use cubic ease-out animation on doors, drawers, and curtains (update curtain vertices in place to avoid mesh reallocation spikes), and name placement yaw variables explicitly with `_deg` or `_rad` suffixes to eliminate unit-confusion bugs.
