extends CharacterBody3D
class_name PlayerWalker

const HumanMeshBuilderScript := preload("res://scripts/human_mesh_builder.gd")

# Articulated 3rd-person on-foot character controller ("Dave").
# Supports walking/sprinting, riding elevators, sitting on sofas/park benches,
# horizontal sleeping on beds, live shower water spray, gas-stove kettle tea sipping,
# visiting shops/thelas & re-entering cars cleanly with [E].

var active: bool = false
var context_prompt: String = ""
var speed_kmh: float = 0.0
var test_move: Vector2 = Vector2.ZERO
var riding_lift_cab: Node3D = null

var _sit_state: int = 0 # 0=free, 1=approaching, 2=sitting_down, 3=seated_relaxing, 4=standing_up
var _sit_is_bench: bool = false
var _sit_is_desk: bool = false
var _gesture_mode: String = ""
var _gesture_t: float = 0.0
var _balloon_active: bool = false
var _balloon_origin: Vector3 = Vector3.ZERO
var _balloon_t: float = 0.0
var _sit_seat_pos: Vector3 = Vector3.ZERO
var _sit_stand_pos: Vector3 = Vector3.ZERO
var _sit_yaw: float = 0.0
var _sit_t: float = 0.0
var _sit_tv_mat: Material = null

var _action_mode: String = "" # "", "sleep", "shower", "tea"
var _action_state: int = 0 # 0=idle, 1=approach, 2=enter/pose, 3=active, 4=exit
var _action_target_pos: Vector3 = Vector3.ZERO
var _action_stand_pos: Vector3 = Vector3.ZERO
var _action_yaw: float = 0.0
var _action_t: float = 0.0
var _action_fx: Node3D = null
var _action_label: String = ""

var _yaw: float = 0.0
var _pitch: float = -0.22
var _walk_phase: float = 0.0
var _interact_cd: float = 0.0

var _cam_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _rig: Dictionary = {}
var _body_rig: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _head: Node3D
var _tea_cup: MeshInstance3D = null
var _shadow_meshes: Array[GeometryInstance3D] = []


func _ready() -> void:
	add_to_group("player_walker")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.88, 0.0)
	add_child(col)

	_build_character_rig()

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(0.0, 1.48, 0.0)
	add_child(_cam_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 3.5
	_spring_arm.collision_mask = 1
	_spring_arm.add_excluded_object(get_rid())
	_cam_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.fov = 68.0
	_camera.far = 1400.0
	_spring_arm.add_child(_camera)

	set_active(false)


func _build_character_rig() -> void:
	_rig = HumanMeshBuilderScript.build_character_rig({
		"is_hero": true,
		"is_female": false,
		"has_jacket": true,
		"long_sleeve": true,
		"hair_style": 0,
		"skin": Color(0.84, 0.64, 0.49),
		"jacket": Color(0.14, 0.17, 0.24),
		"shirt": Color(0.88, 0.89, 0.92),
		"pants": Color(0.11, 0.13, 0.18),
		"accent": Color(0.92, 0.26, 0.22),
		"hair": Color(0.08, 0.06, 0.05),
		"shoe": Color(0.92, 0.94, 0.96),
		"iris": Color(0.18, 0.11, 0.06),
	})
	_body_rig = _rig.root
	add_child(_body_rig)
	_head = _rig.head
	_arm_l = _rig.arm_l; _arm_r = _rig.arm_r
	_elbow_l = _rig.elbow_l; _elbow_r = _rig.elbow_r
	_leg_l = _rig.leg_l; _leg_r = _rig.leg_r
	_knee_l = _rig.knee_l; _knee_r = _rig.knee_r
	for gi in _rig.shadow_meshes:
		_shadow_meshes.append(gi as GeometryInstance3D)

	# Handheld ceramic tea/chai cup shown only while sipping masala tea at the stove
	_tea_cup = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.042; cm.bottom_radius = 0.032; cm.height = 0.092; cm.radial_segments = 10
	_tea_cup.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.96, 0.93, 0.88)
	cmat.roughness = 0.22
	_tea_cup.material_override = cmat
	_tea_cup.position = Vector3(-0.14, 1.38, 0.34)
	_tea_cup.visible = false
	_body_rig.add_child(_tea_cup)


func _part_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_shadow_meshes.append(mi)
	return mi


func set_shadows_enabled(on: bool) -> void:
	for gi in _shadow_meshes:
		if is_instance_valid(gi):
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_active(on: bool, spawn_pos: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> void:
	active = on
	visible = on
	collision_layer = 2 if on else 0
	if on:
		riding_lift_cab = null
		_sit_state = 0
		_set_fx_active(_action_fx, false)
		_action_mode = ""
		_action_state = 0
		if _tea_cup: _tea_cup.visible = false
		global_position = spawn_pos
		_yaw = yaw
		velocity = Vector3.ZERO
		if _body_rig:
			_body_rig.position = Vector3.ZERO
			_body_rig.rotation = Vector3(0.0, yaw, 0.0)
			HumanMeshBuilderScript.pose_skeleton(_rig, "idle", 0.0)
		if _camera:
			_camera.current = true
	else:
		riding_lift_cab = null
		_sit_state = 0
		_set_fx_active(_action_fx, false)
		_action_mode = ""
		_action_state = 0
		if _tea_cup: _tea_cup.visible = false
		context_prompt = ""
		speed_kmh = 0.0
		if _camera:
			_camera.current = false


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("is_modal_open") and hud.is_modal_open():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.0028
		_pitch = clampf(_pitch - event.relative.y * 0.0022, -0.82, 0.38)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_trigger_primary_interact()


func _physics_process(delta: float) -> void:
	if not active:
		return
	_interact_cd = maxf(0.0, _interact_cd - delta)

	if is_instance_valid(riding_lift_cab):
		var cab_p: Vector3 = riding_lift_cab.global_position
		global_position.y = cab_p.y + 0.16
		var rel_xz := Vector2(global_position.x - cab_p.x, global_position.z - cab_p.z)
		if rel_xz.length() > 0.66:
			rel_xz = rel_xz.normalized() * 0.66
			global_position.x = cab_p.x + rel_xz.x
			global_position.z = cab_p.z + rel_xz.y
		velocity = Vector3.ZERO
		speed_kmh = 0.0
		_animate_limbs(delta, 0.0)
		if _cam_pivot:
			_cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
		context_prompt = "ELEVATOR IN MOTION — Please wait..."
		return

	var hud = get_tree().get_first_node_in_group("hud")
	var modal := bool(hud and hud.has_method("is_modal_open") and hud.is_modal_open())

	if _balloon_active:
		_step_balloon_flight(delta, hud)
		return

	if _sit_state > 0:
		_step_sitting_animation(delta, hud, modal)
		return

	if _action_state > 0:
		_step_functional_action(delta, hud, modal)
		return

	if _gesture_t > 0.0:
		_gesture_t = maxf(0.0, _gesture_t - delta)
		if _cam_pivot: _cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
		velocity = Vector3.ZERO
		if _gesture_mode == "reach" or _gesture_mode == "sip":
			if _arm_r: _arm_r.rotation.x = -1.35 + sin(_gesture_t * 9.0) * 0.18
			if _elbow_r: _elbow_r.rotation.x = -1.05 if _gesture_mode == "sip" else -0.35
			if _tea_cup: _tea_cup.visible = (_gesture_mode == "sip")
		elif _gesture_mode == "shoot_hoop":
			var p_up := sin(clampf(_gesture_t / 0.9, 0.0, 1.0) * PI)
			if _arm_l: _arm_l.rotation.x = -2.4 * p_up
			if _arm_r: _arm_r.rotation.x = -2.4 * p_up
			_body_rig.position.y = p_up * 0.48
		elif _gesture_mode == "crouch_loot":
			var p_dn := sin(clampf(_gesture_t / 0.75, 0.0, 1.0) * PI)
			_body_rig.position.y = -p_dn * 0.38
			if _arm_r: _arm_r.rotation.x = -1.2 * p_dn
		if _gesture_t <= 0.0:
			_gesture_mode = ""
			_body_rig.position.y = 0.0
			if _tea_cup: _tea_cup.visible = false
		return

	var mv := test_move
	var sprint := false
	var wants_jump := false
	if not modal:
		if mv.length_squared() < 0.01:
			mv.x = Input.get_axis("move_left", "move_right")
			mv.y = Input.get_axis("move_back", "move_forward")
		sprint = Input.is_action_pressed("nitro")
		wants_jump = Input.is_action_pressed("handbrake")

	var cam_fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var cam_right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var wish := cam_fwd * mv.y + cam_right * mv.x
	if wish.length() > 1.0:
		wish = wish.normalized()

	var max_spd := 9.4 if sprint else 5.4
	if wish.length() > 0.05:
		velocity.x = move_toward(velocity.x, wish.x * max_spd, delta * 34.0)
		velocity.z = move_toward(velocity.z, wish.z * max_spd, delta * 34.0)
		var tgt_yaw := atan2(wish.x, wish.z)
		_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, tgt_yaw, clampf(delta * 12.0, 0.0, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 28.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 28.0)

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif wants_jump:
		velocity.y = 7.4
	else:
		velocity.y = 0.0

	move_and_slide()

	# Solid-object bump response when sprinting into walls, cars, trees, fences, or buildings!
	if get_slide_collision_count() > 0 and wish.length() > 0.2 and sprint:
		var col := get_slide_collision(0)
		var cn := col.get_normal()
		if absf(cn.y) < 0.55:
			var cp := col.get_position()
			var vfx_w = get_tree().get_first_node_in_group("vfx_manager")
			if vfx_w and vfx_w.has_method("spawn_dust_puff") and _interact_cd <= 0.0:
				_interact_cd = 0.25
				vfx_w.spawn_dust_puff(cp)
			velocity += Vector3(cn.x, 0.0, cn.z).normalized() * 1.4

	var hspd := Vector2(velocity.x, velocity.z).length()
	speed_kmh = hspd * 3.6
	_animate_limbs(delta, hspd)

	if _cam_pivot:
		_cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)

	_update_context_prompt()


func _animate_limbs(delta: float, hspd: float) -> void:
	if hspd > 0.3:
		_walk_phase += delta * (12.0 if hspd > 7.0 else 8.2)
		var amp := clampf(hspd / 6.0, 0.25, 0.85)
		var s := sin(_walk_phase)
		_leg_l.rotation.x = s * amp
		_leg_r.rotation.x = -s * amp
		if _knee_l: _knee_l.rotation.x = maxf(0.0, -s * amp * 0.92)
		if _knee_r: _knee_r.rotation.x = maxf(0.0, s * amp * 0.92)
		_arm_l.rotation.x = -s * amp * 0.72
		_arm_r.rotation.x = s * amp * 0.72
		if _elbow_l: _elbow_l.rotation.x = -0.24 - maxf(0.0, -s * amp * 0.45)
		if _elbow_r: _elbow_r.rotation.x = -0.24 - maxf(0.0, s * amp * 0.45)
		_body_rig.position.y = absf(s) * 0.025
		_body_rig.rotation.x = move_toward(_body_rig.rotation.x, 0.0, delta * 8.0)
		HumanMeshBuilderScript.pose_skeleton(_rig, "walk", hspd)
	else:
		_walk_phase += delta * 2.0
		_leg_l.rotation.x = move_toward(_leg_l.rotation.x, 0.0, delta * 8.0)
		_leg_r.rotation.x = move_toward(_leg_r.rotation.x, 0.0, delta * 8.0)
		if _knee_l: _knee_l.rotation.x = move_toward(_knee_l.rotation.x, 0.0, delta * 8.0)
		if _knee_r: _knee_r.rotation.x = move_toward(_knee_r.rotation.x, 0.0, delta * 8.0)
		_arm_l.rotation.x = sin(_walk_phase) * 0.03
		_arm_r.rotation.x = -sin(_walk_phase) * 0.03
		if _elbow_l: _elbow_l.rotation.x = move_toward(_elbow_l.rotation.x, -0.14, delta * 6.0)
		if _elbow_r: _elbow_r.rotation.x = move_toward(_elbow_r.rotation.x, -0.14, delta * 6.0)
		_body_rig.position.y = 0.0
		_body_rig.rotation.x = move_toward(_body_rig.rotation.x, 0.0, delta * 8.0)
		HumanMeshBuilderScript.pose_skeleton(_rig, "idle", 0.0)


func start_sitting_on_sofa(seat_pos: Vector3, face_tv_yaw: float, tv_mat: Material = null) -> void:
	if _sit_state > 0:
		_sit_state = 4
		_sit_t = 0.0
		return
	var fwd := Vector3(sin(face_tv_yaw), 0.0, cos(face_tv_yaw))
	_sit_is_bench = false
	_sit_seat_pos = seat_pos
	_sit_stand_pos = seat_pos + fwd * 0.62
	_sit_stand_pos.y = seat_pos.y - 0.36
	_sit_yaw = face_tv_yaw
	_sit_t = 0.0
	_sit_state = 1
	_sit_tv_mat = tv_mat
	if tv_mat and tv_mat is ShaderMaterial:
		var sm := tv_mat as ShaderMaterial
		sm.set_shader_parameter("power", 1.0)
		sm.set_shader_parameter("channel", float(randi() % 4))


func start_sitting_on_bench(seat_pos: Vector3, face_yaw: float, label: String = "Park Bench", is_desk: bool = false) -> void:
	if _sit_state > 0:
		_sit_state = 4
		_sit_t = 0.0
		return
	var fwd := Vector3(sin(face_yaw), 0.0, cos(face_yaw))
	_sit_is_bench = true
	_sit_is_desk = is_desk
	_action_label = label
	_sit_seat_pos = seat_pos
	_sit_stand_pos = seat_pos + fwd * 0.65
	_sit_stand_pos.y = seat_pos.y - 0.44
	_sit_yaw = face_yaw
	_sit_t = 0.0
	_sit_state = 1
	_sit_tv_mat = null


func play_action_gesture(mode: String, face_pos: Vector3 = Vector3.ZERO) -> void:
	_gesture_mode = mode
	_gesture_t = 0.9 if mode == "shoot_hoop" else (0.75 if mode == "crouch_loot" else 1.1)
	if face_pos != Vector3.ZERO:
		var d := face_pos - global_position
		if Vector2(d.x, d.z).length_squared() > 0.04:
			_body_rig.rotation.y = atan2(d.x, d.z)


func start_balloon_flight(origin: Vector3) -> void:
	_balloon_active = true
	_balloon_origin = origin
	_balloon_t = 0.0


func _step_balloon_flight(delta: float, hud) -> void:
	_balloon_t += delta
	velocity = Vector3.ZERO
	speed_kmh = 0.0
	if _cam_pivot: _cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	# Smooth 9-second scenic flight: rise 3.5s -> panoramic hover 3.0s -> descend 2.5s!
	var h := 0.0
	if _balloon_t < 3.5:
		h = smoothstep(0.0, 1.0, _balloon_t / 3.5) * 26.0
		context_prompt = "Ascending in Balloon"
	elif _balloon_t < 6.5:
		h = 26.0 + sin(_balloon_t * 1.8) * 0.8
		context_prompt = "Scenic Overlook · [E] Land"
	elif _balloon_t < 9.0:
		h = (1.0 - smoothstep(0.0, 1.0, (_balloon_t - 6.5) / 2.5)) * 26.0
		context_prompt = "Descending"
	else:
		_balloon_active = false
		global_position = _balloon_origin + Vector3(0.0, 0.25, 0.0)
		context_prompt = ""
		return
	var sway := sin(_balloon_t * 1.1) * 1.2
	global_position = _balloon_origin + Vector3(sway, h + 0.5, cos(_balloon_t * 0.9) * 0.9)
	if Input.is_action_just_pressed("handbrake") and _balloon_t > 1.2:
		_balloon_t = maxf(_balloon_t, 6.5)


func _step_sitting_animation(delta: float, hud, modal: bool) -> void:
	velocity = Vector3.ZERO
	speed_kmh = 0.0
	if _cam_pivot:
		_cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)

	if _sit_state == 3 and not modal:
		var mv_chk := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward"))
		if mv_chk.length() > 0.25 or Input.is_action_just_pressed("handbrake"):
			_sit_state = 4
			_sit_t = 0.0
			return

	var sit_y_off := 0.46 if _sit_is_bench else 0.72
	var target_pelvis := Vector3(_sit_seat_pos.x, _sit_seat_pos.y - sit_y_off, _sit_seat_pos.z)

	if _sit_state == 1:
		var to_stand := Vector2(_sit_stand_pos.x - global_position.x, _sit_stand_pos.z - global_position.z)
		if to_stand.length() > 0.14 and _sit_t < 1.1:
			_sit_t += delta
			var step_dir := to_stand.normalized()
			global_position.x += step_dir.x * minf(to_stand.length(), 3.2 * delta)
			global_position.z += step_dir.y * minf(to_stand.length(), 3.2 * delta)
			_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, atan2(step_dir.x, step_dir.y), clampf(delta * 10.0, 0.0, 1.0))
			_animate_limbs(delta, 3.2)
		else:
			_sit_state = 2
			_sit_t = 0.0
		context_prompt = "Sitting down on %s..." % ("Park Bench" if _sit_is_bench else "Sofa")
	elif _sit_state == 2:
		_sit_t = minf(1.0, _sit_t + delta * 1.95)
		var ease_t := smoothstep(0.0, 1.0, _sit_t)
		_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, _sit_yaw, clampf(delta * 9.0, 0.0, 1.0))
		global_position = _sit_stand_pos.lerp(target_pelvis, ease_t)
		_apply_seated_pose(ease_t, 0.0)
		if _sit_t >= 1.0:
			_sit_state = 3
			_sit_t = 0.0
			if hud and hud.has_method("show_toast"):
				if _sit_is_bench:
					hud.show_toast("Sitting on bench", 1.8)
				else:
					hud.show_toast("Watching TV", 1.8)
		context_prompt = "Stand up" if _sit_is_bench else "[E] Next channel"
	elif _sit_state == 3:
		_sit_t += delta
		_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, _sit_yaw, clampf(delta * 6.0, 0.0, 1.0))
		global_position = target_pelvis
		_apply_seated_pose(1.0, _sit_t)
		if _sit_is_desk:
			# Real typing animation on keyboard while seated at office/school/dispatch desks!
			if _arm_l: _arm_l.rotation.x = -1.05 + sin(_sit_t * 14.0) * 0.09
			if _arm_r: _arm_r.rotation.x = -1.05 + cos(_sit_t * 16.0) * 0.09
			if _elbow_l: _elbow_l.rotation.x = -0.82
			if _elbow_r: _elbow_r.rotation.x = -0.82
		context_prompt = "Stand up" if _sit_is_bench else "[E] Next channel"
	elif _sit_state == 4:
		_sit_t = minf(1.0, _sit_t + delta * 2.6)
		var ease_up := smoothstep(0.0, 1.0, _sit_t)
		global_position = target_pelvis.lerp(_sit_stand_pos, ease_up)
		_apply_seated_pose(1.0 - ease_up, 0.0)
		if _sit_t >= 1.0:
			_sit_state = 0
			_apply_seated_pose(0.0, 0.0)
			_body_rig.rotation.x = 0.0
			HumanMeshBuilderScript.pose_skeleton(_rig, "idle", 0.0)
		context_prompt = ""


func _apply_seated_pose(blend: float, anim_t: float) -> void:
	var sway := sin(anim_t * 1.3) * 0.03 if blend > 0.9 else 0.0
	_leg_l.rotation.x = lerpf(0.0, -1.46, blend)
	_leg_r.rotation.x = lerpf(0.0, -1.46, blend)
	_knee_l.rotation.x = lerpf(0.0, 1.46, blend)
	_knee_r.rotation.x = lerpf(0.0, 1.46, blend)
	_arm_l.rotation.x = lerpf(0.0, -0.44 + sway, blend)
	_arm_r.rotation.x = lerpf(0.0, -0.44 - sway, blend)
	_elbow_l.rotation.x = lerpf(-0.14, -0.92, blend)
	_elbow_r.rotation.x = lerpf(-0.14, -0.92, blend)
	_body_rig.rotation.x = lerpf(0.0, -0.06 + sway * 0.4, blend)
	_head.rotation.y = sin(anim_t * 0.65) * 0.10 * blend
	HumanMeshBuilderScript.pose_skeleton(_rig, "sit" if blend > 0.45 else "idle", 0.0)


func start_sleeping_on_bed(bed_pos: Vector3, bed_dir_yaw: float, label: String = "Bed") -> void:
	if _action_state > 0:
		_action_state = 4
		_action_t = 0.0
		return
	var foot_fwd := Vector3(sin(bed_dir_yaw), 0.0, cos(bed_dir_yaw))
	var side_vec := Vector3(foot_fwd.z, 0.0, -foot_fwd.x)
	_action_mode = "sleep"
	_action_label = label
	_action_target_pos = bed_pos
	_action_stand_pos = bed_pos + side_vec * 0.95
	_action_stand_pos.y = bed_pos.y - 0.56
	_action_yaw = bed_dir_yaw
	_action_t = 0.0
	_action_fx = null
	_action_state = 1


func start_shower_action(shower_pos: Vector3, face_yaw: float, fx_node: Node3D) -> void:
	if _action_state > 0:
		_action_state = 4
		_action_t = 0.0
		return
	_action_mode = "shower"
	_action_label = "Luxury Rain Shower"
	_action_target_pos = shower_pos
	_action_stand_pos = global_position
	_action_yaw = face_yaw
	_action_t = 0.0
	_action_fx = fx_node
	_action_state = 1


func start_making_tea(stove_pos: Vector3, face_yaw: float, fx_node: Node3D) -> void:
	if _action_state > 0:
		_action_state = 4
		_action_t = 0.0
		return
	var away := Vector3(sin(face_yaw), 0.0, cos(face_yaw))
	_action_mode = "tea"
	_action_label = "Gas Stove Kettle & Masala Tea"
	_action_target_pos = stove_pos - away * 0.72
	_action_target_pos.y = stove_pos.y
	_action_stand_pos = global_position
	_action_yaw = face_yaw
	_action_t = 0.0
	_action_fx = fx_node
	_action_state = 1


func _set_fx_active(fx_node: Node3D, on: bool) -> void:
	if not is_instance_valid(fx_node):
		return
	for ch in fx_node.find_children("*", "", true, false):
		if ch is GPUParticles3D:
			(ch as GPUParticles3D).emitting = on
		elif ch.name == "Puddle" or ch.name == "BurnerFlame":
			(ch as Node3D).visible = on


func _step_functional_action(delta: float, hud, modal: bool) -> void:
	velocity = Vector3.ZERO
	speed_kmh = 0.0
	if _cam_pivot:
		_cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)

	if _action_state == 3 and not modal:
		var mv_chk := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward"))
		if mv_chk.length() > 0.25 or Input.is_action_just_pressed("handbrake"):
			_action_state = 4
			_action_t = 0.0
			return

	var wm = get_tree().get_first_node_in_group("world_manager")

	if _action_state == 1:
		var dest := _action_stand_pos if _action_mode == "sleep" else _action_target_pos
		var to_dest := Vector2(dest.x - global_position.x, dest.z - global_position.z)
		if to_dest.length() > 0.14 and _action_t < 1.2:
			_action_t += delta
			var step_d := to_dest.normalized()
			global_position.x += step_d.x * minf(to_dest.length(), 3.2 * delta)
			global_position.z += step_d.y * minf(to_dest.length(), 3.2 * delta)
			_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, atan2(step_d.x, step_d.y), clampf(delta * 10.0, 0.0, 1.0))
			_animate_limbs(delta, 3.2)
		else:
			_action_state = 2
			_action_t = 0.0
			if _action_mode in ["shower", "tea"]:
				_set_fx_active(_action_fx, true)
		context_prompt = "Preparing %s..." % _action_label
	elif _action_state == 2:
		_action_t = minf(1.0, _action_t + delta * 1.9)
		var et := smoothstep(0.0, 1.0, _action_t)
		_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, _action_yaw, clampf(delta * 9.0, 0.0, 1.0))
		if _action_mode == "sleep":
			# Lower cleanly ON TOP of bed duvet & center torso along _action_yaw (head on pillows, feet at footboard!)
			var head_fwd := Vector3(sin(_action_yaw), 0.0, cos(_action_yaw))
			var bed_supine := Vector3(_action_target_pos.x, _action_target_pos.y + 0.01, _action_target_pos.z) - head_fwd * 0.78
			global_position = _action_stand_pos.lerp(bed_supine, et)
			_body_rig.rotation.x = lerpf(0.0, PI * 0.48, et)
			_body_rig.position = Vector3(0.0, lerpf(0.0, 0.18, et), 0.0)
			HumanMeshBuilderScript.pose_skeleton(_rig, "sleep", 0.0)
		elif _action_mode == "shower":
			global_position = global_position.lerp(_action_target_pos, et)
			_arm_r.rotation.x = lerpf(0.0, -0.85, et)
			_elbow_r.rotation.x = lerpf(-0.14, -0.65, et)
			HumanMeshBuilderScript.pose_skeleton(_rig, "shower", 0.0)
		elif _action_mode == "tea":
			global_position = global_position.lerp(_action_target_pos, et)
			if _tea_cup:
				_tea_cup.visible = (et > 0.35)
				_tea_cup.position = Vector3(-0.18, 1.24 + et * 0.18, 0.34)
			_arm_r.rotation.x = lerpf(0.0, -0.82, et)
			_elbow_r.rotation.x = lerpf(-0.14, -1.05, et)
			HumanMeshBuilderScript.pose_skeleton(_rig, "tea", 0.0)
		if _action_t >= 1.0:
			_action_state = 3
			_action_t = 0.0
			if wm and is_instance_valid(wm.player_car):
				wm.player_car.nitro = 100.0
				wm.player_car.total_score += 150
			if hud and hud.has_method("show_toast"):
				if _action_mode == "sleep":
					hud.show_toast("Resting — HP & Stamina restored (+150)", 2.2)
				elif _action_mode == "shower":
					hud.show_toast("Shower active (+150)", 2.2)
				elif _action_mode == "tea":
					hud.show_toast("Hot Masala Chai (+150)", 2.2)
		context_prompt = "[E] Stop"
	elif _action_state == 3:
		_action_t += delta
		_body_rig.rotation.y = lerp_angle(_body_rig.rotation.y, _action_yaw, clampf(delta * 6.0, 0.0, 1.0))
		if _action_mode == "sleep":
			_body_rig.rotation.x = PI * 0.48 + sin(_action_t * 1.4) * 0.015
			_body_rig.position = Vector3(0.0, 0.18, 0.0)
			HumanMeshBuilderScript.pose_skeleton(_rig, "sleep", 0.0)
			context_prompt = "[E] / WASD / Space to Wake Up from Bed"
		elif _action_mode == "shower":
			var wash := sin(_action_t * 3.0)
			_arm_l.rotation.x = -0.55 + wash * 0.22
			_arm_r.rotation.x = -0.55 - wash * 0.22
			_elbow_l.rotation.x = -0.85
			_elbow_r.rotation.x = -0.85
			HumanMeshBuilderScript.pose_skeleton(_rig, "shower", 0.0)
			context_prompt = "[E] / WASD / Space to Turn Off Shower"
		elif _action_mode == "tea":
			var sip := sin(_action_t * 2.2) * 0.5 + 0.5 # 0..1 raise cup toward lips!
			_arm_r.rotation.x = lerpf(-0.68, -0.98, sip)
			_elbow_r.rotation.x = lerpf(-0.88, -1.32, sip)
			_arm_l.rotation.x = -0.18
			if _tea_cup:
				_tea_cup.visible = true
				_tea_cup.position = Vector3(-0.14, lerpf(1.28, 1.48, sip), lerpf(0.38, 0.26, sip))
			HumanMeshBuilderScript.pose_skeleton(_rig, "tea", 0.0)
			context_prompt = "[E] / WASD / Space to Put Down Tea Cup"
	elif _action_state == 4:
		_action_t = minf(1.0, _action_t + delta * 2.6)
		var eu := smoothstep(0.0, 1.0, _action_t)
		if _action_mode == "sleep":
			var head_fwd := Vector3(sin(_action_yaw), 0.0, cos(_action_yaw))
			var bed_supine := Vector3(_action_target_pos.x, _action_target_pos.y + 0.01, _action_target_pos.z) - head_fwd * 0.78
			global_position = bed_supine.lerp(_action_stand_pos, eu)
			_body_rig.rotation.x = lerpf(PI * 0.48, 0.0, eu)
			_body_rig.position = Vector3(0.0, lerpf(0.18, 0.0, eu), 0.0)
		else:
			if _tea_cup: _tea_cup.visible = false
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, eu)
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, eu)
			_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, -0.14, eu)
			_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, -0.14, eu)
		if _action_t >= 1.0:
			_set_fx_active(_action_fx, false)
			_action_mode = ""
			_action_state = 0
			_action_fx = null
			_body_rig.position = Vector3.ZERO
			_body_rig.rotation.x = 0.0
			HumanMeshBuilderScript.pose_skeleton(_rig, "idle", 0.0)
		context_prompt = ""


func _find_nearest_vehicle() -> Dictionary:
	var best := {}
	var best_d := 4.8
	var wm = get_tree().get_first_node_in_group("world_manager")
	if wm and is_instance_valid(wm.player_car):
		var cp: Vector3 = wm.player_car.global_position
		if absf(global_position.y - cp.y) < 2.2:
			var d := Vector2(global_position.x - cp.x, global_position.z - cp.z).length()
			if d < best_d:
				best_d = d
				best = {"type": "player", "node": wm.player_car, "name": AlpineCar.CAR_SPECS[wm.player_car.car_idx].name}
	if not best.is_empty():
		return best
	for rv in get_tree().get_nodes_in_group("rival_cars"):
		var rp: Vector3 = rv.global_position
		if absf(global_position.y - rp.y) < 2.2:
			var d := Vector2(global_position.x - rp.x, global_position.z - rp.z).length()
			if d < best_d:
				best_d = d
				best = {"type": "traffic", "node": rv, "name": "Street Vehicle"}
	return best


func _update_context_prompt() -> void:
	var ist = get_tree().get_first_node_in_group("interior_streamer")
	if ist and bool(ist.get("is_inside")):
		var ipr: Dictionary = ist.get_nearest_interactable(global_position, 2.7)
		context_prompt = str(ipr.prompt) if not ipr.is_empty() else ("Inside %s — %s" % [str(ist.current_building.get("name", "Building")), str(ist._floor_name(int(ist.current_floor)))])
		return

	var veh := _find_nearest_vehicle()
	if not veh.is_empty():
		context_prompt = "[E] Enter %s" % str(veh.name)
		return

	var acts = get_tree().get_first_node_in_group("action_systems")
	if acts and acts.has_method("get_nearest_heist_prompt"):
		var hp: String = acts.get_nearest_heist_prompt(global_position)
		if not hp.is_empty():
			context_prompt = hp
			return

	var wm_m = get_tree().get_first_node_in_group("world_manager")
	if wm_m and str(wm_m.get("current_map_id")) == "manhattan":
		var mc = wm_m.get("manhattan_city")
		if mc:
			var bn: Dictionary = mc.get_nearest_bench(global_position, 2.4)
			if not bn.is_empty():
				context_prompt = "[E] Sit · %s" % str(bn.label)
				return
			if mc.has_method("get_nearest_prop"):
				var pr_lp: Dictionary = mc.get_nearest_prop(global_position, 3.6)
				if not pr_lp.is_empty():
					context_prompt = str(pr_lp.prompt)
					return
			var dr: Dictionary = mc.get_nearest_door(global_position, 4.4)
			if not dr.is_empty():
				context_prompt = "[E] %s (%dF)" % [str(dr.name), int(dr.floors)]
				return

	var cd = get_tree().get_first_node_in_group("city_district")
	if cd and cd.has_method("get_nearest_interactable"):
		var pr: Dictionary = cd.get_nearest_interactable(global_position, 2.5)
		if not pr.is_empty():
			context_prompt = str(pr.prompt)
			return

	if cd and cd.has_method("get_nearest_shopkeeper"):
		var sk: Dictionary = cd.get_nearest_shopkeeper(global_position, 3.4)
		if not sk.is_empty():
			var extra := " (★%.1f)" % float(sk.rating) if float(sk.rating) > 0.1 else ""
			context_prompt = "[E] %s%s — Visit Counter & Refill" % [str(sk.shop_name), extra]
			return

	var nm = get_tree().get_first_node_in_group("npc_manager")
	if nm and nm.has_method("get_nearest_npc"):
		var npc: Dictionary = nm.get_nearest_npc(global_position, 2.8)
		if not npc.is_empty():
			context_prompt = "[E] Talk to %s" % str(npc.name)
			return

	if cd and cd.has_method("get_nearest_entrance"):
		var ent: Dictionary = cd.get_nearest_entrance(global_position, 4.4)
		if not ent.is_empty():
			context_prompt = "OPEN ENTRANCE: %s — Walk Inside!" % str(ent.name)
			return

	context_prompt = ""


func trigger_interact_action() -> void:
	_trigger_primary_interact()


func _trigger_primary_interact() -> void:
	if _interact_cd > 0.0:
		return
	_interact_cd = 0.25
	var wm = get_tree().get_first_node_in_group("world_manager")
	var hud = get_tree().get_first_node_in_group("hud")

	if _balloon_active:
		_balloon_t = maxf(_balloon_t, 6.5)
		return

	if _sit_state == 3:
		if _sit_is_bench:
			_sit_state = 4
			_sit_t = 0.0
			return
		if is_instance_valid(_sit_tv_mat) and _sit_tv_mat is ShaderMaterial:
			var sm := _sit_tv_mat as ShaderMaterial
			var cur_ch: int = int(sm.get_shader_parameter("channel"))
			sm.set_shader_parameter("channel", float((cur_ch + 1) % 4))
			if hud and hud.has_method("show_toast"):
				hud.show_toast("Switched TV to Channel %d!" % (((cur_ch + 1) % 4) + 1), 1.8)
		return

	if _action_state == 3:
		_action_state = 4
		_action_t = 0.0
		return

	var veh := _find_nearest_vehicle()
	if not veh.is_empty() and wm:
		if veh.type == "player" and wm.has_method("enter_vehicle"):
			wm.enter_vehicle()
		elif veh.type == "traffic" and wm.has_method("commandeer_traffic_car"):
			wm.commandeer_traffic_car(veh.node)
		return

	var ist = get_tree().get_first_node_in_group("interior_streamer")
	if ist and bool(ist.get("is_inside")):
		var ipr: Dictionary = ist.get_nearest_interactable(global_position, 2.7)
		if not ipr.is_empty():
			ist.trigger_interact(ipr, self)
		return

	var acts = get_tree().get_first_node_in_group("action_systems")
	if acts and acts.has_method("try_interact_heist") and acts.try_interact_heist(global_position):
		return

	if wm and str(wm.get("current_map_id")) == "manhattan":
		var mc = wm.get("manhattan_city")
		if mc:
			var bn: Dictionary = mc.get_nearest_bench(global_position, 2.4)
			if not bn.is_empty():
				start_sitting_on_bench(bn.seat_pos, float(bn.seat_yaw), str(bn.label))
				return
			if mc.has_method("get_nearest_prop"):
				var pr_lp: Dictionary = mc.get_nearest_prop(global_position, 3.6)
				if not pr_lp.is_empty() and mc.has_method("trigger_prop"):
					mc.trigger_prop(pr_lp, self)
					return
			var dr: Dictionary = mc.get_nearest_door(global_position, 4.4)
			if not dr.is_empty() and ist:
				ist.enter_building(dr, self)
				return

	var cd = get_tree().get_first_node_in_group("city_district")
	if cd and cd.has_method("get_nearest_interactable"):
		var pr: Dictionary = cd.get_nearest_interactable(global_position, 2.5)
		if not pr.is_empty():
			var kind := str(pr.get("kind", ""))
			var soc = cd.get("society")
			if kind == "elevator":
				if soc and soc.has_method("summon_lift_doors"):
					soc.summon_lift_doors(int(pr.tower_idx), int(pr.floor_num))
				return
			elif kind == "elevator_cab":
				if hud and hud.has_method("open_elevator_ui"):
					hud.open_elevator_ui(int(pr.tower_idx), int(pr.floor_num))
				return
			elif kind == "door":
				if soc and soc.has_method("toggle_door_by_id"):
					var d_msg: String = soc.toggle_door_by_id(str(pr.get("door_id", "")))
					if hud and hud.has_method("show_toast") and not d_msg.is_empty():
						hud.show_toast(d_msg, 1.8)
				return
			elif kind == "sofa":
				if pr.has("seat_pos"):
					start_sitting_on_sofa(pr.seat_pos, float(pr.get("seat_yaw", 0.0)), pr.get("tv_mat", null))
				return
			elif kind == "bench":
				if pr.has("seat_pos"):
					start_sitting_on_bench(pr.seat_pos, float(pr.get("seat_yaw", 0.0)), str(pr.get("label", "Park Bench")))
				return
			elif kind == "bed":
				if pr.has("bed_pos"):
					start_sleeping_on_bed(pr.bed_pos, float(pr.get("bed_yaw", 0.0)), str(pr.get("label", "Bed")))
				return
			elif kind == "shower":
				if pr.has("shower_pos"):
					start_shower_action(pr.shower_pos, float(pr.get("face_yaw", 0.0)), pr.get("fx_node", null))
				return
			elif kind == "kitchen":
				if pr.has("stove_pos"):
					start_making_tea(pr.stove_pos, float(pr.get("face_yaw", 0.0)), pr.get("fx_node", null))
				return
			if wm and is_instance_valid(wm.player_car):
				wm.player_car.nitro = 100.0
				wm.player_car.total_score += 150
			if hud and hud.has_method("show_toast"):
				hud.show_toast(str(pr.get("toast", "Interacted! +150 PTS")), 3.2)
			return

	if cd and cd.has_method("get_nearest_shopkeeper"):
		var sk: Dictionary = cd.get_nearest_shopkeeper(global_position, 3.4)
		if not sk.is_empty():
			if wm and is_instance_valid(wm.player_car):
				wm.player_car.nitro = 100.0
				wm.player_car.total_score += 250
				wm.player_car.apply_paint_color(wm.player_car.CAR_SPECS[wm.player_car.car_idx].color)
			if hud and hud.has_method("show_toast"):
				var addr_txt := (" (%s)" % str(sk.address)) if not str(sk.address).is_empty() else ""
				hud.show_toast("WELCOME TO %s%s! Nitro 100%% +250 PTS!" % [str(sk.shop_name), addr_txt], 3.4)
			return

	var nm = get_tree().get_first_node_in_group("npc_manager")
	if nm and nm.has_method("talk_to_nearest_npc"):
		var line: String = nm.talk_to_nearest_npc(global_position)
		if not line.is_empty() and hud and hud.has_method("show_toast"):
			hud.show_toast(line, 3.2)
