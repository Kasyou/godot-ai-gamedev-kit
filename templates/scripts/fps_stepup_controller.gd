class_name FpsStepUpController
extends CharacterBody3D
## Reusable Godot 4 first-person controller with:
##   - Diagonal fan intent step-up probes (0 / +-20 / +-40 deg around movement intent,
##     multi-height 0.03 / 0.09 / 0.17 / 0.25 m, inward normal dot >= 0.20,
##     hit_from_inside down-probes) so diagonal approaches climb curbs/steps smoothly
##     without brushing up parallel walls.
##   - Short step-hold timer after lift (never stacks an extra horizontal move_and_collide,
##     eliminating step-up speed bursts).
##   - Camera vertical smoothing at 2.5 m/s.
##   - True-shadow main flashlight SpotLight3D + optional soft unshadowed spill cone.
##   - Test hooks for headless physics walk smoke tests.
##
## Expected child hierarchy:
##   Head (Node3D) -> Camera3D -> Flashlight (SpotLight3D) -> FlashlightSpill (SpotLight3D)
##   BodyShape (CollisionShape3D with CapsuleShape3D)

@export var walk_speed: float = 2.5
@export var sprint_speed: float = 4.6
@export var crouch_speed: float = 1.35
@export var ground_accel: float = 22.0
@export var air_accel: float = 5.0
@export var gravity: float = 24.0
@export var mouse_sensitivity: float = 0.0022
@export var step_height_m: float = 0.32
@export var camera_step_speed: float = 2.5
@export var stand_eye_height: float = 1.62
@export var crouch_eye_height: float = 0.96
@export var stand_capsule_height: float = 1.75
@export var crouch_capsule_height: float = 1.15
@export var capsule_radius: float = 0.35
@export var flashlight_energy: float = 2.3
@export var flashlight_range: float = 19.0
@export var flashlight_angle_deg: float = 24.5
@export var flashlight_angle_attenuation: float = 1.55
@export var flashlight_distance_attenuation: float = 1.2
@export var flashlight_spill_energy: float = 0.20
@export var flashlight_spill_angle_deg: float = 34.0
@export var flashlight_spill_range: float = 11.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var flashlight_spill: SpotLight3D = $Head/Camera3D/Flashlight/FlashlightSpill
@onready var body_shape_node: CollisionShape3D = $BodyShape

var _pitch: float = 0.0
var _crouching: bool = false
var _flashlight_on: bool = false
var _camera_height: float = 1.62
var _step_visual_offset: float = 0.0
var _test_mode: bool = false
var _test_forward: bool = false
var _test_crouch: bool = false
var _capsule: CapsuleShape3D
var _step_hold_timer: float = 0.0
var _step_hold_y: float = 0.0


func _ready() -> void:
	if body_shape_node.shape is CapsuleShape3D:
		_capsule = (body_shape_node.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		body_shape_node.shape = _capsule
	_apply_capsule(false)
	_camera_height = stand_eye_height
	head.position.y = _camera_height
	head.rotation.x = _pitch
	set_flashlight(false)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var automated: bool = args.has("--smoke-test") or args.has("--capture-screenshots") or DisplayServer.get_name().to_lower().contains("headless")
	if not automated and get_viewport() != null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _test_mode:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		rotation.y -= mm.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, deg_to_rad(-86.0), deg_to_rad(86.0))
		head.rotation.x = _pitch
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not _test_mode and Input.is_action_just_pressed("flashlight"):
		set_flashlight(not _flashlight_on)
	_update_crouch()

	var holding_step: bool = _step_hold_timer > 0.0
	if holding_step:
		_step_hold_timer = maxf(_step_hold_timer - delta, 0.0)
		velocity.y = 0.0
		if global_position.y < _step_hold_y:
			global_position.y = _step_hold_y
	elif not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.4

	var wish_world: Vector3 = _get_wish_direction()
	var target_speed: float = walk_speed
	if _crouching:
		target_speed = crouch_speed
	elif not _test_mode and Input.is_action_pressed("sprint"):
		target_speed = sprint_speed
	var target_h := Vector2(wish_world.x * target_speed, wish_world.z * target_speed)
	var cur_h := Vector2(velocity.x, velocity.z)
	var accel: float = ground_accel if is_on_floor() else air_accel
	var next_h: Vector2 = cur_h.move_toward(target_h, accel * delta)
	velocity.x = next_h.x
	velocity.z = next_h.y

	if Vector2(velocity.x, velocity.z).length() > 0.08 and (is_on_floor() or holding_step):
		_try_step_up(velocity, delta, wish_world)

	move_and_slide()

	_step_visual_offset = move_toward(_step_visual_offset, 0.0, camera_step_speed * delta)
	var target_eye: float = crouch_eye_height if _crouching else stand_eye_height
	_camera_height = lerpf(_camera_height, target_eye, 1.0 - exp(-12.0 * delta))
	head.position.y = _camera_height + _step_visual_offset


func _get_wish_direction() -> Vector3:
	var input_vec := Vector2.ZERO
	if _test_mode:
		if _test_forward:
			input_vec.y = -1.0
	else:
		input_vec.x = Input.get_axis("move_left", "move_right")
		input_vec.y = Input.get_axis("move_forward", "move_backward")
	if input_vec.length_squared() < 0.0001:
		return Vector3.ZERO
	if input_vec.length_squared() > 1.0:
		input_vec = input_vec.normalized()
	return Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, rotation.y).normalized()


func _update_crouch() -> void:
	var want_crouch: bool = _test_crouch if _test_mode else Input.is_action_pressed("crouch")
	if want_crouch == _crouching:
		return
	if not want_crouch:
		var delta_h: float = stand_capsule_height - crouch_capsule_height
		if test_move(global_transform, Vector3.UP * delta_h):
			return
	_crouching = want_crouch
	_apply_capsule(_crouching)


func _apply_capsule(crouched: bool) -> void:
	var h: float = crouch_capsule_height if crouched else stand_capsule_height
	if _capsule != null:
		_capsule.radius = capsule_radius
		_capsule.height = h
	body_shape_node.position.y = h * 0.5


func _try_step_up(horiz_vel: Vector3, delta: float, intent_dir: Vector3 = Vector3.ZERO) -> bool:
	var horiz: Vector3 = Vector3(horiz_vel.x, 0.0, horiz_vel.z)
	var speed: float = horiz.length()
	var intent: Vector3 = Vector3(intent_dir.x, 0.0, intent_dir.z)
	if intent.length_squared() > 0.0001:
		intent = intent.normalized()
	elif speed >= 0.08:
		intent = horiz / speed
	else:
		return false
	if speed < 0.08 and intent_dir.length_squared() < 0.0001:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return false

	# Fan probes around movement INTENT (0 / +-20 / +-40 deg) plus post-slide velocity if deflected.
	var probe_dirs: Array[Vector3] = []
	for ang_deg: float in [0.0, 20.0, -20.0, 40.0, -40.0]:
		probe_dirs.append(intent.rotated(Vector3.UP, deg_to_rad(ang_deg)))
	if speed >= 0.08:
		var vel_dir: Vector3 = horiz / speed
		if vel_dir.dot(intent) < 0.985:
			probe_dirs.append(vel_dir)

	var probe_heights: Array[float] = [0.03, 0.09, 0.17, 0.25]
	var reach: float = capsule_radius + maxf(speed * delta, 0.12) + 0.06
	for d: Vector3 in probe_dirs:
		var blocker_dist: float = -1.0
		var hit_normal_h: Vector3 = Vector3.ZERO
		for h: float in probe_heights:
			var from: Vector3 = global_position + Vector3.UP * h + d * 0.02
			var to: Vector3 = global_position + Vector3.UP * h + d * reach
			var q1 := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
			q1.collide_with_areas = false
			q1.collide_with_bodies = true
			var hit1: Dictionary = space.intersect_ray(q1)
			if hit1.is_empty():
				continue
			var hit1_normal: Vector3 = hit1["normal"] as Vector3
			if hit1_normal.y > 0.45:
				continue
			var hit1_pos: Vector3 = hit1["position"] as Vector3
			var planar: float = Vector3(hit1_pos.x - global_position.x, 0.0, hit1_pos.z - global_position.z).dot(d)
			if planar < 0.0:
				continue
			if blocker_dist < 0.0 or planar < blocker_dist:
				blocker_dist = planar
				hit_normal_h = Vector3(hit1_normal.x, 0.0, hit1_normal.z)
		if blocker_dist < 0.0 or hit_normal_h.length_squared() < 0.04:
			continue
		var inward: Vector3 = -hit_normal_h.normalized()
		# Ignore parallel walls merely brushed while walking past.
		if inward.dot(intent) < 0.20:
			continue
		var face_xz: Vector3 = Vector3(global_position.x, 0.0, global_position.z) + d * blocker_dist
		for inward_off: float in [0.045, 0.09, 0.14]:
			var probe_xz: Vector3 = face_xz + inward * inward_off
			var down_from: Vector3 = Vector3(probe_xz.x, global_position.y + step_height_m + 0.06, probe_xz.z)
			var down_to: Vector3 = Vector3(probe_xz.x, global_position.y - 0.12, probe_xz.z)
			var q2 := PhysicsRayQueryParameters3D.create(down_from, down_to, 1, [get_rid()])
			q2.collide_with_areas = false
			q2.collide_with_bodies = true
			q2.hit_from_inside = true
			var hit2: Dictionary = space.intersect_ray(q2)
			if hit2.is_empty():
				continue
			var hit2_normal: Vector3 = hit2["normal"] as Vector3
			if hit2_normal.y < 0.7:
				continue
			var hit2_pos: Vector3 = hit2["position"] as Vector3
			var step_h: float = hit2_pos.y - global_position.y
			if step_h <= 0.012 or step_h > step_height_m + 0.004:
				continue
			var lift: float = step_h + 0.005
			if test_move(global_transform, Vector3.UP * lift):
				continue
			global_position.y += lift
			_step_visual_offset = maxf(_step_visual_offset - lift, -0.60)
			velocity.y = 0.0
			_step_hold_y = global_position.y
			_step_hold_timer = maxf(_step_hold_timer, 0.22)
			return true
	return false


func set_flashlight(on: bool) -> void:
	_flashlight_on = on
	if flashlight == null:
		return
	flashlight.visible = on
	flashlight.light_energy = flashlight_energy
	flashlight.spot_range = flashlight_range
	flashlight.spot_angle = flashlight_angle_deg
	flashlight.spot_angle_attenuation = flashlight_angle_attenuation
	flashlight.spot_attenuation = flashlight_distance_attenuation
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.08
	flashlight.shadow_normal_bias = 1.6
	flashlight.light_color = Color(1.0, 0.89, 0.70)
	if flashlight_spill != null:
		flashlight_spill.visible = on
		flashlight_spill.light_energy = flashlight_spill_energy
		flashlight_spill.spot_angle = flashlight_spill_angle_deg
		flashlight_spill.spot_range = flashlight_spill_range
		flashlight_spill.spot_angle_attenuation = 1.0
		flashlight_spill.spot_attenuation = 1.25
		flashlight_spill.light_color = Color(0.88, 0.85, 0.80)
		flashlight_spill.shadow_enabled = false


func set_test_mode(enabled: bool) -> void:
	_test_mode = enabled
	_test_forward = false
	_test_crouch = false
	if enabled:
		velocity = Vector3.ZERO


func set_test_forward(forward: bool) -> void:
	_test_forward = forward


func set_test_crouch(crouch: bool) -> void:
	_test_crouch = crouch


func teleport_feet(feet_pos: Vector3, yaw_rad: float, pitch_rad: float = 0.0) -> void:
	global_position = feet_pos
	rotation = Vector3(0.0, yaw_rad, 0.0)
	velocity = Vector3.ZERO
	_step_hold_timer = 0.0
	_step_hold_y = feet_pos.y
	_pitch = clampf(pitch_rad, deg_to_rad(-86.0), deg_to_rad(86.0))
	if head != null:
		head.rotation.x = _pitch
	_step_visual_offset = 0.0
	_crouching = false
	if _capsule != null:
		_apply_capsule(false)
	_camera_height = stand_eye_height
	if head != null:
		head.position.y = _camera_height
