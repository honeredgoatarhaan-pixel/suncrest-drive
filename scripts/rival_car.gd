extends CharacterBody3D
class_name RivalCar

const VARIANT_MODELS := [
	{"body": preload("res://assets/models/lpcars/lp_bruiser_pickup_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_bruiser_pickup_wheel.glb"), "wx": 0.798, "fz": 1.442, "rz": -1.393, "ry": 0.372, "idx": 1},
	{"body": preload("res://assets/models/lpcars/lp_vanguard_humvee_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_vanguard_humvee_wheel.glb"), "wx": 0.789, "fz": 1.464, "rz": -1.413, "ry": 0.379, "idx": 2},
	{"body": preload("res://assets/models/lpcars/lp_safari_wagon_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_safari_wagon_wheel.glb"), "wx": 0.777, "fz": 1.442, "rz": -1.393, "ry": 0.373, "idx": 3},
	{"body": preload("res://assets/models/lpcars/lp_viper_gt_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_viper_gt_wheel.glb"), "wx": 0.768, "fz": 1.169, "rz": -1.502, "ry": 0.366, "idx": 4},
	{"body": preload("res://assets/models/lpcars/lp_apex_stripe_gt_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_apex_stripe_gt_wheel.glb"), "wx": 0.768, "fz": 1.169, "rz": -1.502, "ry": 0.366, "idx": 5},
	{"body": preload("res://assets/models/lpcars/lp_shaker_muscle_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_shaker_muscle_wheel.glb"), "wx": 0.828, "fz": 1.197, "rz": -1.275, "ry": 0.360, "idx": 6},
	{"body": preload("res://assets/models/lpcars/lp_drift_sedan_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_drift_sedan_wheel.glb"), "wx": 0.756, "fz": 1.144, "rz": -1.398, "ry": 0.363, "idx": 7},
	{"body": preload("res://assets/models/lpcars/lp_ranger_crew_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_ranger_crew_wheel.glb"), "wx": 0.820, "fz": 1.485, "rz": -1.320, "ry": 0.397, "idx": 8},
	{"body": preload("res://assets/models/lpcars/lp_titan_semi_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_titan_semi_wheel.glb"), "wx": 0.620, "fz": 1.867, "rz": -2.255, "ry": 0.360, "idx": 9},
	{"body": preload("res://assets/models/lpcars/lp_pipe_hauler_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_pipe_hauler_wheel.glb"), "wx": 0.620, "fz": 2.255, "rz": -1.867, "ry": 0.360, "idx": 10},
	{"body": preload("res://assets/models/lpcars/lp_agro_tractor_body.glb"), "wheel": preload("res://assets/models/lpcars/lp_agro_tractor_wheel.glb"), "wx": 0.880, "fz": 1.127, "rz": -0.918, "ry": 0.427, "idx": 11},
]

var road_pts: Array = []
var wp_idx: int = 8
var wp_step: int = 2
var target_speed: float = 17.5
var lane_offset: float = 0.0
var car_variant: int = 0
var paint_color: Color = Color(0.98, 0.80, 0.16)
var is_city_traffic: bool = false

var _nav: NavigationAgent3D
var _body: Node3D
var _wheels_vis: Array[Node3D] = []


func _ready() -> void:
	add_to_group("rival_cars")
	collision_layer = 2
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.95
	cap.height = 2.4
	cs.shape = cap
	cs.position = Vector3(0, 1.1, 0)
	add_child(cs)

	var spec: Dictionary = VARIANT_MODELS[clampi(car_variant, 0, VARIANT_MODELS.size() - 1)]
	var body_sc: PackedScene = spec.body
	if body_sc:
		_body = body_sc.instantiate() as Node3D
		add_child(_body)
		for m in _body.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 190.0
			if mi.mesh:
				for s in mi.mesh.get_surface_count():
					var bm := mi.mesh.surface_get_material(s)
					if bm and ("CarPaintBody" in bm.resource_name or "body" == bm.resource_name):
						var mat := StandardMaterial3D.new()
						mat.albedo_color = paint_color
						mat.metallic = 0.85
						mat.roughness = 0.15
						mi.set_surface_override_material(s, mat)

	var w_sc: PackedScene = spec.wheel
	var wx: float = float(spec.wx)
	var fz: float = float(spec.fz)
	var rz: float = float(spec.get("rz", -fz))
	var ry: float = float(spec.ry)
	if w_sc:
		for cpos in [Vector3(wx, ry, fz), Vector3(-wx, ry, fz), Vector3(wx, ry, rz), Vector3(-wx, ry, rz)]:
			var wi := w_sc.instantiate() as Node3D
			wi.position = cpos
			if cpos.x < 0.0:
				wi.rotation.y = PI
			for ch in wi.find_children("*", "MeshInstance3D", true, false):
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ch.visibility_range_end = 160.0
			add_child(wi)
			_wheels_vis.append(wi)

	if not is_city_traffic:
		_nav = NavigationAgent3D.new()
		_nav.path_desired_distance = 4.5
		_nav.target_desired_distance = 6.0
		add_child(_nav)


func get_car_spec_idx() -> int:
	return int(VARIANT_MODELS[clampi(car_variant, 0, VARIANT_MODELS.size() - 1)].idx)


func _physics_process(delta: float) -> void:
	if not visible or road_pts.is_empty():
		return

	var prev_idx := (wp_idx - wp_step + road_pts.size()) % road_pts.size()
	var tgt: Vector3 = road_pts[wp_idx]
	if absf(lane_offset) > 0.1:
		var seg_d: Vector3 = tgt - (road_pts[prev_idx] as Vector3)
		seg_d.y = 0.0
		if seg_d.length_squared() > 0.1:
			var rside: Vector3 = seg_d.normalized().cross(Vector3.UP).normalized()
			tgt += rside * lane_offset

	var reach_d := 6.5 if is_city_traffic else 12.0
	if Vector2(global_position.x - tgt.x, global_position.z - tgt.z).length() < reach_d:
		wp_idx = (wp_idx + wp_step) % road_pts.size()
		var n_prev := (wp_idx - wp_step + road_pts.size()) % road_pts.size()
		tgt = road_pts[wp_idx]
		if absf(lane_offset) > 0.1:
			var n_seg: Vector3 = tgt - (road_pts[n_prev] as Vector3)
			n_seg.y = 0.0
			if n_seg.length_squared() > 0.1:
				tgt += n_seg.normalized().cross(Vector3.UP).normalized() * lane_offset
		if _nav:
			_nav.target_position = tgt

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0

	var next_pt := _nav.get_next_path_position() if (_nav and _nav.is_target_reachable()) else tgt
	if next_pt.distance_squared_to(global_position) < 2.0:
		next_pt = tgt

	var d := next_pt - global_position
	d.y = 0.0
	if d.length_squared() > 0.01:
		var dir := d.normalized()
		var desired_spd := target_speed

		# Polite city yield check: brake smoothly if player car or pedestrian walker is right ahead!
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm:
			var blockers: Array = []
			if wm.player_car and is_instance_valid(wm.player_car):
				blockers.append(wm.player_car.global_position)
			if wm.get("player_walker") and is_instance_valid(wm.player_walker) and wm.player_walker.active:
				blockers.append(wm.player_walker.global_position)
			for bp in blockers:
				var to_b := (bp as Vector3) - global_position
				var fwd_d := to_b.dot(dir)
				var side_d := absf(to_b.dot(dir.cross(Vector3.UP)))
				if fwd_d > 1.2 and fwd_d < 9.5 and side_d < 2.6:
					desired_spd = 0.0
					break

		var yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 5.2, 0.0, 1.0))
		velocity.x = move_toward(velocity.x, dir.x * desired_spd, delta * (24.0 if desired_spd < 0.5 else 18.0))
		velocity.z = move_toward(velocity.z, dir.z * desired_spd, delta * (24.0 if desired_spd < 0.5 else 18.0))
	move_and_slide()
	var w_spd := Vector2(velocity.x, velocity.z).length()
	if w_spd > 0.15 and not _wheels_vis.is_empty():
		var spec_ry := float(VARIANT_MODELS[clampi(car_variant, 0, VARIANT_MODELS.size() - 1)].ry)
		var spin_d := (w_spd / maxf(spec_ry, 0.25)) * delta
		for wm_n in _wheels_vis:
			if is_instance_valid(wm_n):
				wm_n.rotation.x = fmod(wm_n.rotation.x + spin_d, TAU)
