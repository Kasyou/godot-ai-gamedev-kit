@tool
extends Node3D
## Generic Neo-PSX @tool material normalizer for instanced third-party GLB/FBX roots.
##
## Attach to imported model roots so saved .tscn files stay compact (no duplicated
## embedded meshes/materials) while keeping mixed asset packs visually cohesive:
##   - non-metal BaseMaterial3D: metallic = 0.0, roughness clamped 0.88..0.95, Nearest filter
##   - lifts near-black baseColorFactor when an albedo_texture is present
##   - replaces thin glass slabs with dark matte semi-transparent dirty glass (no shadow/emission)
##   - casts DOUBLE_SIDED shadows on non-glass structural meshes to stop sunlight leaking
##   - locks psx_surface affine_strength = 0.0 and snap_resolution = 0.0

@export var normalize_materials: bool = true
@export var double_sided: bool = false
@export var fixture_kind: String = ""
@export var door_leaf_rotation_deg: float = 0.0
@export var door_leaf_width_scale: float = 1.0
@export var hide_leaf_meshes: bool = false
@export var disable_emission: bool = false
@export var force_matte: bool = false
@export var fallback_texture_path: String = ""
@export var glass_texture_path: String = ""
@export var psx_surface_shader_path: String = "res://shaders/psx_480p_steady/psx_surface.gdshader"
@export var standard_tint: Color = Color(0.81, 0.86, 0.91, 1.0)
@export var double_sided_tint: Color = Color(0.72, 0.78, 0.84, 1.0)

var _mat_cache: Dictionary = {}
var _glass_mat: StandardMaterial3D
var _applied: bool = false


func _ready() -> void:
	apply_now()


func apply_now() -> void:
	if _applied:
		return
	_applied = true
	_mat_cache.clear()
	_process_node(self)


func _process_node(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var glass: bool = normalize_materials and fixture_kind != "" and _is_glass_mesh(mi)
		var is_leaf: bool = _is_leaf_mesh(mi)
		if is_leaf:
			if hide_leaf_meshes:
				mi.visible = false
			if absf(door_leaf_rotation_deg) > 0.001:
				mi.rotation_degrees.y = door_leaf_rotation_deg
			if absf(door_leaf_width_scale - 1.0) > 0.001:
				mi.scale = Vector3(door_leaf_width_scale, 1.0, 1.0)
		if glass:
			mi.material_override = _get_glass_material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("dirty_glass", true)
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			if normalize_materials:
				_normalise_mesh(mi)
	for child: Node in node.get_children():
		_process_node(child)


func _is_glass_mesh(mi: MeshInstance3D) -> bool:
	if mi.mesh == null:
		return false
	var bb: AABB = mi.mesh.get_aabb()
	var dims: Array[float] = [bb.size.x, bb.size.y, bb.size.z]
	dims.sort()
	return dims[0] <= 0.06 and dims[1] >= 0.4 and dims[2] >= 0.4


func _is_leaf_mesh(mi: MeshInstance3D) -> bool:
	if _is_glass_mesh(mi):
		return false
	var parent: Node = mi.get_parent()
	return parent is MeshInstance3D


func _normalise_mesh(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	if mi.material_override != null:
		var ov: Material = _normalise_one(mi.material_override)
		if ov != mi.material_override:
			mi.material_override = ov
		return
	var count: int = mi.mesh.get_surface_count()
	for i: int in count:
		var active: Material = mi.get_active_material(i)
		if active == null:
			active = mi.mesh.surface_get_material(i)
		var norm: Material = _normalise_one(active)
		if norm != active or active == null:
			mi.set_surface_override_material(i, norm)


func _normalise_one(src: Material) -> Material:
	if src == null:
		var fb := StandardMaterial3D.new()
		fb.albedo_color = Color(0.55, 0.55, 0.57)
		fb.roughness = 0.92
		fb.metallic = 0.0
		fb.metallic_specular = 0.25
		fb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		return fb
	var key: String = str(src.get_instance_id())
	if _mat_cache.has(key):
		return _mat_cache[key] as Material
	if src is BaseMaterial3D:
		var dup: BaseMaterial3D = (src as BaseMaterial3D).duplicate() as BaseMaterial3D
		var is_metal: bool = (not force_matte) and dup.metallic >= 0.5 and dup.metallic_texture != null
		if is_metal:
			dup.roughness = clampf(maxf(dup.roughness, 0.6), 0.6, 0.85)
		else:
			dup.metallic = 0.0
			if force_matte:
				dup.metallic_texture = null
			dup.roughness = clampf(maxf(dup.roughness, 0.88), 0.88, 0.95)
			dup.metallic_specular = 0.25
		if fixture_kind != "" or disable_emission:
			dup.emission_enabled = false
			dup.emission_energy_multiplier = 0.0
		if fallback_texture_path != "" and dup.albedo_texture == null and ResourceLoader.exists(fallback_texture_path):
			var fb_tex: Texture2D = load(fallback_texture_path) as Texture2D
			if fb_tex != null:
				dup.albedo_texture = fb_tex
		if dup.albedo_texture != null and (dup.albedo_color.r + dup.albedo_color.g + dup.albedo_color.b) < 0.08:
			dup.albedo_color = Color(1.0, 1.0, 1.0, dup.albedo_color.a)
		var tint: Color = double_sided_tint if double_sided else standard_tint
		dup.albedo_color = Color(dup.albedo_color.r * tint.r, dup.albedo_color.g * tint.g, dup.albedo_color.b * tint.b, dup.albedo_color.a)
		dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		if double_sided:
			dup.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_cache[key] = dup
		return dup
	if src is ShaderMaterial:
		var sm: ShaderMaterial = (src as ShaderMaterial).duplicate() as ShaderMaterial
		if sm.shader != null and sm.shader.resource_path == psx_surface_shader_path:
			sm.set_shader_parameter("affine_strength", 0.0)
			sm.set_shader_parameter("snap_resolution", 0.0)
		_mat_cache[key] = sm
		return sm
	return src


func _get_glass_material() -> StandardMaterial3D:
	if _glass_mat != null:
		return _glass_mat
	var g := StandardMaterial3D.new()
	g.resource_name = "DirtyGlass_Dark"
	g.albedo_color = Color(0.17, 0.20, 0.23, 0.72)
	if glass_texture_path != "" and ResourceLoader.exists(glass_texture_path):
		var tex: Texture2D = load(glass_texture_path) as Texture2D
		if tex != null:
			g.albedo_texture = tex
	g.roughness = 0.88
	g.metallic = 0.0
	g.metallic_specular = 0.20
	g.emission_enabled = false
	g.emission_energy_multiplier = 0.0
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.uv1_scale = Vector3(2.0, 2.0, 1.0)
	_glass_mat = g
	return g
