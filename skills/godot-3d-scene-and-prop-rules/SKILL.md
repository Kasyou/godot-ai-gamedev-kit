---
name: godot-3d-scene-and-prop-rules
description: Use when architecting modular 3D buildings, interior layouts, facades, roofs, windows, stairs, or placing furniture/props/trees/vehicles in Godot 4 with deterministic scripts and AABB validators.
---

# Godot 3D Scene & Prop Calibration Rules

Battle-tested geometric rules to prevent paper-thin walls, matchbox exteriors, Z-fighting, floating props, and fake-green validators.

## 1. Architecture & Anti-Matchbox Rules

1. **Human-scale modular rooms**: Raw `4.0m` modular kits often feel like empty warehouses. Scaling residential architectural modules to `0.80` (`3.2m × 3.2m × 3.2m` cell, door height `~2.03m`) feels grounded and lived-in while keeping real `1.0` scale furniture. **Never scale `CollisionShape3D` nodes** — bake the real dimensions directly into `BoxShape3D.size`.
2. **No `0.0m` paper walls & Z-fighting-free facades**:
   - External straight wall panels frequently measure `0.0m` thick. Build structural walls with solid thickness (`0.15m` interior / `0.30m` exterior) plus `wall_corner_fill` (`t/2 × h × t/2`) and `ceiling_edge`/`ceiling_corner` caps, and cover top floors with opaque double-sided roof slabs.
   - Do NOT non-uniformly stretch fixed-UV brick/stucco GLBs around doorways and windows (causes patchwork seams and clipped frames). Use world-UV tiled boxes (`use_world_uv = true` with Nearest filtering) cut cleanly to measured window/door frame bounds.
   - **Inner setback & outer overlap**: Push exterior facade boxes outward so their inner face sits `15–18mm` behind the interior wall face (kills Z-fighting bleed-through) and extend outer seams `+20–25mm` to hide vertical module edges.
3. **Break plinths at doors & avoid flat fake windows**:
   - Split exterior `BasePlinth` segments cleanly at every doorway opening — never run a plinth bar across a door bottom. Keep plinths low-contrast concrete, slightly protruding (`~4cm`).
   - Prefer 3D recessed window frames with real depth over flat texture-painted fake windows on enterable/mid-range buildings (reserve flat fake windows only for distant background shells).
4. **Anti-matchbox exteriors & solid stairs**:
   - Add parapets/coping, door awnings, dark corner pillars (avoid stark white pillars against dark brick), exterior AC units with correctly rotated exhaust grilles, pipes, and sloped roofs + solid triangular gables + chimneys for houses.
   - Stairwells need solid thick landing slabs (`>= 0.20m`), clipped planar handrails terminating cleanly inside corner posts (no angled bars poking into walkways), and `2F`-only guardrail colliders (`y >= 2F floor`, never blocking `1F` corridors).
5. **Avoid common layout traps**:
   - Separate kitchens and bathrooms with an inner wall and door.
   - Never overlap adjacent room wall colliders into double-thickness traps that pin doors shut.
   - Never duplicate a parent `WallBody` offset inside child portal `CollisionShape3D` positions (causes floating invisible pillars in the room center).
   - Keep outdoor background shells `>= 5.0m` clear of enterable buildings/rear exits and streetlamps `>= 1.5m` clear of walls. Raise interior floors `>= 0.02m` above `Ground`.

## 2. 11 Permanent Scene & Prop Placement Gates

1. **Trees & vegetation**: Never use the canopy AABB as a collider. Build narrow trunk-only colliders (`0.28~0.40m` wide, `2.4m` tall). Do not plant trees straight out of solid asphalt/concrete — seat them in sunken brick/soil tree pits or yard dirt.
2. **Open-door / concave vehicles**: Split colliders into main chassis box + separate rotated thin door box so invisible walls do not block empty space beside the hood/trunk.
3. **Wall lights clear of trim**: Mount `wallLight*` on solid wall plaster `>= 0.15m` away from door frame trim or high above the header; never embed into door wood or openings.
4. **Ergonomic walkways**: Keep door-to-door primary paths `>= 0.90m` clear (player capsule diameter is `0.70m`). Never jut fridges, stoves, or tables into swing corridors or door/drawer opening sweeps.
5. **Rigid support `0mm` flush contact**: Seat resting items (AC units on brackets, lamps/monitors/radios on tables, books on shelf planks) using measured support surface `AABB.end.y` — never guess Y offsets.
6. **Split pot + plant root alignment**: Align plants by the centroid of their **bottom stem vertices** (`y < min_y + 0.15m`) to the pot rim center and sink `0.08~0.12m` into the soil (not the tilted canopy AABB center).
7. **Match form factor & forbid toy shrinking**: Floor-standing machines (vending/coffee machines) stay full scale on the floor — never shrink onto desks. Keep standard crates/boxes at plausible real sizes (`0.40~0.65m`).
8. **Static decor vs interactable layer**: Explicitly separate `role: "static_decor"` from `role: "pickup_item"` / `"interactable"` in data manifests and place pickups under `Interactables/` with `item_id` metadata and no blocking static collider.
9. **Front-facing axis verification**: Never assume every model faces `+Z`. Measure real front/back vertices (doors, knobs, screens, speakers, STOP signs, AC fans) and assert `forward_dot_room_inward > 0.7`.
10. **Same-room zero-clipping AABB gate**: Enforce zero 3D AABB overlap (`min clearance >= 0.04m` or overlap `<= 0.006m`) among non-supporting props in the same room.
11. **Validator completeness**: Cover decorative nodes AND movable-part open sweeps; print per-category counts (`furniture / walls / windows / doors`) and treat `0` in any category as a broken selector, never a pass.

## 3. World AABB & Overlap Helper (GDScript)

```gdscript
func world_aabb(n: Node3D) -> AABB:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var found := false
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = c as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		lo = lo.min(b.position)
		hi = hi.max(b.end)
		found = true
	return AABB(lo, (hi - lo).max(Vector3.ZERO)) if found else AABB()

func overlap(a: AABB, b: AABB) -> Vector3:
	return (a.end.min(b.end) - a.position.max(b.position)).max(Vector3.ZERO)
```
