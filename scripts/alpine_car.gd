extends VehicleBody3D
class_name AlpineCar

const CAR_SPECS := [
	{
		"name": "CUSTOM GT (THE CAR 02)",
		"body": "res://assets/models/user_car_body.glb",
		"wheel": "res://assets/models/user_car_wheel.glb",
		"front_z": 1.383, "rear_z": -1.383, "wheel_x": 0.78, "rad": 0.365,
		"engine": 920.0, "grip": 2.95, "brake": 38.0, "top_kmh": 245.0,
		"mass": 165.0, "stiffness": 98.0, "travel": 0.28, "comp": 4.8, "rel": 5.6, "clearance": 0.14,
		"color": Color(0.86, 0.14, 0.22)
	},
	{
		"name": "BRUISER BULLBAR 4x4 PICKUP",
		"body": "res://assets/models/lpcars/lp_bruiser_pickup_body.glb",
		"wheel": "res://assets/models/lpcars/lp_bruiser_pickup_wheel.glb",
		"front_z": 1.442, "rear_z": -1.393, "wheel_x": 0.798, "rad": 0.372,
		"engine": 1120.0, "grip": 3.05, "brake": 40.0, "top_kmh": 218.0,
		"mass": 195.0, "stiffness": 86.0, "travel": 0.36, "comp": 4.5, "rel": 5.2, "clearance": 0.24,
		"color": Color(0.24, 0.42, 0.66)
	},
	{
		"name": "VANGUARD SLANTBACK HUMVEE",
		"body": "res://assets/models/lpcars/lp_vanguard_humvee_body.glb",
		"wheel": "res://assets/models/lpcars/lp_vanguard_humvee_wheel.glb",
		"front_z": 1.464, "rear_z": -1.413, "wheel_x": 0.789, "rad": 0.379,
		"engine": 1180.0, "grip": 3.12, "brake": 42.0, "top_kmh": 210.0,
		"mass": 215.0, "stiffness": 82.0, "travel": 0.38, "comp": 4.4, "rel": 5.0, "clearance": 0.26,
		"color": Color(0.46, 0.50, 0.36)
	},
	{
		"name": "SAFARI CANOPY 4x4 WAGON",
		"body": "res://assets/models/lpcars/lp_safari_wagon_body.glb",
		"wheel": "res://assets/models/lpcars/lp_safari_wagon_wheel.glb",
		"front_z": 1.442, "rear_z": -1.393, "wheel_x": 0.777, "rad": 0.373,
		"engine": 1080.0, "grip": 3.08, "brake": 39.0, "top_kmh": 222.0,
		"mass": 198.0, "stiffness": 84.0, "travel": 0.36, "comp": 4.5, "rel": 5.1, "clearance": 0.24,
		"color": Color(0.24, 0.54, 0.34)
	},
	{
		"name": "VIPER FASTBACK GT",
		"body": "res://assets/models/lpcars/lp_viper_gt_body.glb",
		"wheel": "res://assets/models/lpcars/lp_viper_gt_wheel.glb",
		"front_z": 1.169, "rear_z": -1.502, "wheel_x": 0.768, "rad": 0.366,
		"engine": 1060.0, "grip": 3.05, "brake": 44.0, "top_kmh": 272.0,
		"mass": 156.0, "stiffness": 112.0, "travel": 0.24, "comp": 5.2, "rel": 5.8, "clearance": 0.12,
		"color": Color(0.88, 0.14, 0.20)
	},
	{
		"name": "APEX TWIN-STRIPE GT",
		"body": "res://assets/models/lpcars/lp_apex_stripe_gt_body.glb",
		"wheel": "res://assets/models/lpcars/lp_apex_stripe_gt_wheel.glb",
		"front_z": 1.169, "rear_z": -1.502, "wheel_x": 0.768, "rad": 0.366,
		"engine": 1090.0, "grip": 3.08, "brake": 44.0, "top_kmh": 278.0,
		"mass": 155.0, "stiffness": 114.0, "travel": 0.24, "comp": 5.3, "rel": 5.9, "clearance": 0.12,
		"color": Color(0.12, 0.48, 0.94)
	},
	{
		"name": "DOMINATOR SHAKER MUSCLE",
		"body": "res://assets/models/lpcars/lp_shaker_muscle_body.glb",
		"wheel": "res://assets/models/lpcars/lp_shaker_muscle_wheel.glb",
		"front_z": 1.197, "rear_z": -1.275, "wheel_x": 0.828, "rad": 0.360,
		"engine": 1140.0, "grip": 2.92, "brake": 41.0, "top_kmh": 260.0,
		"mass": 172.0, "stiffness": 98.0, "travel": 0.28, "comp": 4.9, "rel": 5.5, "clearance": 0.15,
		"color": Color(0.94, 0.46, 0.10)
	},
	{
		"name": "DRIFTMASTER RETRO SEDAN",
		"body": "res://assets/models/lpcars/lp_drift_sedan_body.glb",
		"wheel": "res://assets/models/lpcars/lp_drift_sedan_wheel.glb",
		"front_z": 1.144, "rear_z": -1.398, "wheel_x": 0.756, "rad": 0.363,
		"engine": 960.0, "grip": 2.86, "brake": 39.0, "top_kmh": 238.0,
		"mass": 162.0, "stiffness": 96.0, "travel": 0.28, "comp": 4.8, "rel": 5.4, "clearance": 0.15,
		"color": Color(0.92, 0.74, 0.16)
	},
	{
		"name": "RANGER STRIPED CREW TRUCK",
		"body": "res://assets/models/lpcars/lp_ranger_crew_body.glb",
		"wheel": "res://assets/models/lpcars/lp_ranger_crew_wheel.glb",
		"front_z": 1.485, "rear_z": -1.320, "wheel_x": 0.820, "rad": 0.397,
		"engine": 1160.0, "grip": 3.04, "brake": 40.0, "top_kmh": 215.0,
		"mass": 205.0, "stiffness": 84.0, "travel": 0.36, "comp": 4.5, "rel": 5.2, "clearance": 0.25,
		"color": Color(0.76, 0.24, 0.16)
	},
	{
		"name": "TITAN BOX CARGO SEMI",
		"body": "res://assets/models/lpcars/lp_titan_semi_body.glb",
		"wheel": "res://assets/models/lpcars/lp_titan_semi_wheel.glb",
		"front_z": 1.867, "rear_z": -2.255, "wheel_x": 0.620, "rad": 0.360,
		"engine": 1350.0, "grip": 3.15, "brake": 46.0, "top_kmh": 195.0,
		"mass": 245.0, "stiffness": 92.0, "travel": 0.32, "comp": 4.6, "rel": 5.4, "clearance": 0.22,
		"color": Color(0.88, 0.88, 0.90)
	},
	{
		"name": "IRONWORKS PIPE HAULER TRUCK",
		"body": "res://assets/models/lpcars/lp_pipe_hauler_body.glb",
		"wheel": "res://assets/models/lpcars/lp_pipe_hauler_wheel.glb",
		"front_z": 2.255, "rear_z": -1.867, "wheel_x": 0.620, "rad": 0.360,
		"engine": 1340.0, "grip": 3.12, "brake": 46.0, "top_kmh": 192.0,
		"mass": 245.0, "stiffness": 92.0, "travel": 0.32, "comp": 4.6, "rel": 5.4, "clearance": 0.22,
		"color": Color(0.28, 0.44, 0.56)
	},
	{
		"name": "BHARAT AGRO 4x4 TRACTOR",
		"body": "res://assets/models/lpcars/lp_agro_tractor_body.glb",
		"wheel": "res://assets/models/lpcars/lp_agro_tractor_wheel.glb",
		"front_z": 1.127, "rear_z": -0.918, "wheel_x": 0.880, "rad": 0.427,
		"engine": 1150.0, "grip": 3.25, "brake": 42.0, "top_kmh": 165.0,
		"mass": 220.0, "stiffness": 80.0, "travel": 0.36, "comp": 4.4, "rel": 5.0, "clearance": 0.28,
		"color": Color(0.22, 0.64, 0.26)
	},
]

const CAM_NAMES := ["CHASE", "VISTA PANORAMA", "COCKPIT VIEW", "HOOD CAM", "GRILLE CAM"]
const GEAR_TORQUE_MULT := [0.0, 1.55, 1.28, 1.08, 0.94, 0.84]
const GEAR_TOP_FRAC := [0.0, 0.24, 0.43, 0.62, 0.81, 1.06]
const MAX_FORWARD_GEAR := 5

var car_idx: int = 0
var cam_mode: int = 0
var speed_kmh: float = 0.0
var current_gear: int = 1
var manual_gear_mode: bool = false
var engine_rpm_norm: float = 0.08
var nitro: float = 100.0
var drift_score: int = 0
var total_score: int = 0
var live_drift_pts: int = 0
var air_time: float = 0.0
var is_drifting: bool = false
var is_boosting: bool = false
var is_parked: bool = false
var car_hp: float = 100.0
var driver_active: bool = true
var test_throttle: float = 0.0
var test_steer: float = 0.0
var test_nitro: bool = false

var _yaw_offset: float = 0.0
var _pitch_offset: float = -0.18
var _smoke_cd: float = 0.0
var _skid_cd: float = 0.0
var _flame_cd: float = 0.0
var _vox_cd: float = 0.0
var _orbit_reset_t: float = 0.0
var _flip_body: bool = false
var _brake_heat: float = 0.0
var _scrape_cd: float = 0.0
var _wheel_bump_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _prev_wheel_h: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wheel_spin_angles: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wheel_meshes: Array[Node3D] = []
var _rotor_mats: Array[StandardMaterial3D] = []
var _steering_wheel_pivot: Node3D = null
var _cockpit_rpm_bar: MeshInstance3D = null
var _taillight_mat: StandardMaterial3D = null
var _nitro_rig: Node3D = null
var _nitro_fire_l: GPUParticles3D = null
var _nitro_fire_r: GPUParticles3D = null
var _nitro_sparks_l: GPUParticles3D = null
var _nitro_sparks_r: GPUParticles3D = null
var _nitro_core_l: MeshInstance3D = null
var _nitro_core_r: MeshInstance3D = null
var _nitro_light: OmniLight3D = null
var _nitro_mat_core: ShaderMaterial = null
var _cockpit_group: Node3D = null
var _park_anchor_set: bool = false
var _park_anchor_xz: Vector2 = Vector2.ZERO
var _exit_handbrake: bool = false
var _was_handbraking: bool = false
var _shift_cut_t: float = 0.0
var _prev_vel: Vector3 = Vector3.ZERO
var _impact_cd: float = 0.0
var _shake_t: float = 0.0
var _shake_amp: float = 0.0
var _hood_smoke: GPUParticles3D = null
var _crash_sparks: GPUParticles3D = null

var _body_holder: Node3D
var _wheels: Array[VehicleWheel3D] = []
var _cam_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _headlights: SpotLight3D


func _ready() -> void:
	add_to_group("player_car")
	mass = 165.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	# Slightly forward-biased axle-level CoM prevents wheelie pitch-up and keeps 4 tires planted while gravity remains pure 9.81 m/s^2!
	center_of_mass = Vector3(0.0, -0.04, 0.12)
	angular_damp = 0.04
	linear_damp = 0.02
	collision_layer = 2
	collision_mask = 3
	contact_monitor = true
	max_contacts_reported = 6

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.56, 0.50, 3.88)
	col.shape = box
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	_body_holder = Node3D.new()
	_body_holder.name = "BodyHolder"
	add_child(_body_holder)

	_cam_pivot = Node3D.new()
	_cam_pivot.name = "CameraPivot"
	add_child(_cam_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 6.2
	_spring_arm.collision_mask = 1
	_spring_arm.add_excluded_object(get_rid())
	_cam_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.current = true
	_camera.far = 1600.0
	_camera.fov = 64.0
	_spring_arm.add_child(_camera)

	# Practical damage hood smoke (emits visibly when car_hp < 55%) + crisp collision sparks burst!
	_hood_smoke = GPUParticles3D.new()
	_hood_smoke.amount = 24; _hood_smoke.lifetime = 1.1; _hood_smoke.emitting = false
	_hood_smoke.position = Vector3(0.0, 0.95, 1.35)
	var hsm := ParticleProcessMaterial.new()
	hsm.direction = Vector3(0, 1, 0); hsm.spread = 22.0
	hsm.initial_velocity_min = 0.8; hsm.initial_velocity_max = 1.8
	hsm.gravity = Vector3(0, 0.4, 0); hsm.color = Color(0.22, 0.22, 0.24, 0.65)
	_hood_smoke.process_material = hsm
	var hs_mesh := SphereMesh.new(); hs_mesh.radius = 0.14; hs_mesh.height = 0.28
	_hood_smoke.draw_pass_1 = hs_mesh
	var hs_mat := StandardMaterial3D.new(); hs_mat.albedo_color = Color(0.24, 0.24, 0.26, 0.55); hs_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hood_smoke.material_override = hs_mat
	add_child(_hood_smoke)

	_crash_sparks = GPUParticles3D.new()
	_crash_sparks.amount = 38; _crash_sparks.lifetime = 0.48; _crash_sparks.one_shot = true; _crash_sparks.explosiveness = 0.95
	_crash_sparks.emitting = false
	var csm := ParticleProcessMaterial.new()
	csm.direction = Vector3(0, 0.6, 1); csm.spread = 80.0
	csm.initial_velocity_min = 5.5; csm.initial_velocity_max = 14.0
	csm.gravity = Vector3(0, -14.0, 0); csm.color = Color(1.0, 0.72, 0.20, 1.0)
	_crash_sparks.process_material = csm
	var cs_mesh := BoxMesh.new(); cs_mesh.size = Vector3(0.05, 0.05, 0.22)
	_crash_sparks.draw_pass_1 = cs_mesh
	var cs_mat := StandardMaterial3D.new(); cs_mat.albedo_color = Color(1.0, 0.85, 0.35); cs_mat.emission_enabled = true; cs_mat.emission = Color(1.0, 0.56, 0.12); cs_mat.emission_energy_multiplier = 4.5
	_crash_sparks.material_override = cs_mat
	add_child(_crash_sparks)

	_headlights = SpotLight3D.new()
	_headlights.position = Vector3(0.0, 0.65, 2.2)
	_headlights.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
	_headlights.spot_range = 52.0
	_headlights.spot_angle = 38.0
	_headlights.light_energy = 1.8
	_headlights.light_color = Color(1.0, 0.96, 0.88)
	_headlights.shadow_enabled = false
	_headlights.visible = false
	add_child(_headlights)

	# Subtle soft blurred ambient occlusion undercarriage contact shadow (no hard box edges!)
	var sh_blob := MeshInstance3D.new()
	sh_blob.name = "UnderbodyAO"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.1, 4.4)
	sh_blob.mesh = pm
	sh_blob.position = Vector3(0.0, 0.06, 0.0)
	sh_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ao_img := Image.create_empty(32, 64, false, Image.FORMAT_RGBA8)
	for py in 64:
		for px in 32:
			var nx := (float(px) / 31.0) * 2.0 - 1.0
			var ny := (float(py) / 63.0) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.8) * 0.62
			ao_img.set_pixel(px, py, Color(0.02, 0.03, 0.04, a))
	ao_img.generate_mipmaps()
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_texture = ImageTexture.create_from_image(ao_img)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh_blob.material_override = sh_mat
	add_child(sh_blob)

	apply_car_preset(0)


func apply_car_preset(idx: int) -> void:
	is_parked = false
	_park_anchor_set = false
	car_idx = clampi(idx, 0, CAR_SPECS.size() - 1)
	var sp: Dictionary = CAR_SPECS[car_idx]
	mass = float(sp.get("mass", 165.0))
	center_of_mass = Vector3(0.0, -0.04, 0.12)
	_prev_wheel_h = [0.0, 0.0, 0.0, 0.0]

	for c in _body_holder.get_children():
		c.queue_free()
	var body_sc: PackedScene = load(sp.body)
	if body_sc:
		var inst := body_sc.instantiate() as Node3D
		if _flip_body:
			inst.rotation.y = PI
		_body_holder.add_child(inst)
		_upgrade_car_materials(inst, sp.color)
	_build_cockpit_and_lighting_kit(sp)

	var wheel_sc: PackedScene = load(sp.wheel)
	var fx: float = float(sp.front_z)
	var rx: float = float(sp.rear_z)
	var wx: float = float(sp.wheel_x)
	var rad: float = float(sp.rad)
	var grip: float = float(sp.grip)

	for old_w in _wheels:
		if is_instance_valid(old_w):
			remove_child(old_w)
			old_w.queue_free()
	_wheels.clear()
	_wheel_meshes.clear()
	_rotor_mats.clear()

	# FL (+X,+Z), FR (-X,+Z), RL (+X,-Z), RR (-X,-Z)
	var coords := [
		Vector3(wx, rad + 0.18, fx),
		Vector3(-wx, rad + 0.18, fx),
		Vector3(wx, rad + 0.18, rx),
		Vector3(-wx, rad + 0.18, rx),
	]
	for i in 4:
		var w := VehicleWheel3D.new()
		w.name = ["WheelFL", "WheelFR", "WheelRL", "WheelRR"][i]
		w.position = coords[i]
		w.use_as_steering = (i < 2)
		w.use_as_traction = true
		w.wheel_radius = rad
		w.wheel_rest_length = 0.28
		w.suspension_travel = float(sp.get("travel", 0.30))
		w.suspension_stiffness = float(sp.get("stiffness", 95.0))
		w.suspension_max_force = 15000.0
		w.damping_compression = float(sp.get("comp", 5.0))
		w.damping_relaxation = float(sp.get("rel", 5.6))
		w.wheel_roll_influence = 0.0
		w.wheel_friction_slip = grip if i < 2 else (grip * 0.92)
		var spin_pivot := Node3D.new()
		spin_pivot.name = "WheelSpinVisual"
		w.add_child(spin_pivot)
		_wheel_meshes.append(spin_pivot)
		if wheel_sc:
			var wm := wheel_sc.instantiate() as Node3D
			if i == 1 or i == 3:
				wm.rotation.y = PI
			for ch in wm.find_children("*", "MeshInstance3D", true, false):
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spin_pivot.add_child(wm)
		# Inner brake rotor disc that heats bright glowing orange under braking!
		var rotor := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = rad * 0.56
		cyl.bottom_radius = rad * 0.56
		cyl.height = 0.06
		cyl.radial_segments = 12
		rotor.mesh = cyl
		rotor.rotation.z = PI * 0.5
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.32, 0.34, 0.38)
		rmat.metallic = 0.85
		rmat.roughness = 0.25
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.32, 0.04)
		rmat.emission_energy_multiplier = 0.0
		rotor.material_override = rmat
		rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(rotor)
		_rotor_mats.append(rmat)
		add_child(w)
		_wheels.append(w)


func toggle_custom_car_facing() -> void:
	_flip_body = not _flip_body
	apply_car_preset(car_idx)


func _upgrade_car_materials(inst: Node3D, paint_col: Color) -> void:
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var bm := mi.mesh.surface_get_material(s)
			if not bm:
				continue
			var rname := bm.resource_name.to_lower()
			if "glass" in rname or "window" in rname or "canopy" in rname or (bm is StandardMaterial3D and (bm as StandardMaterial3D).albedo_color.b > (bm as StandardMaterial3D).albedo_color.r + 0.16 and (bm as StandardMaterial3D).albedo_color.b > 0.42):
				var gm := StandardMaterial3D.new()
				gm.albedo_color = Color(0.08, 0.18, 0.28, 0.34)
				gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				gm.roughness = 0.04
				gm.metallic = 0.18
				gm.cull_mode = BaseMaterial3D.CULL_DISABLED
				mi.set_surface_override_material(s, gm)
			elif "carpaint" in rname or "body" == rname:
				var pm := StandardMaterial3D.new()
				pm.albedo_color = paint_col
				pm.metallic = 0.86
				pm.roughness = 0.10
				pm.clearcoat_enabled = true
				pm.clearcoat = 0.90
				pm.clearcoat_roughness = 0.06
				mi.set_surface_override_material(s, pm)


func _build_cockpit_and_lighting_kit(sp: Dictionary) -> void:
	# Sleek detailed vehicle interior (visible through translucent glass & in COCKPIT VIEW) + LED lights & twin exhaust!
	_cockpit_group = Node3D.new()
	_cockpit_group.name = "CockpitAndDetails"
	_body_holder.add_child(_cockpit_group)

	var m_dash := _std_mat(Color(0.09, 0.10, 0.12), 0.72)
	var m_leather := _std_mat(Color(0.14, 0.15, 0.18), 0.56)
	var m_trim := _std_mat(sp.get("color", Color(0.86, 0.14, 0.22)), 0.35, 0.3)
	var m_chrome := _std_mat(Color(0.78, 0.82, 0.88), 0.16, 0.92)
	var m_screen := _std_mat(Color(0.06, 0.18, 0.28), 0.15, 0.0, Color(0.14, 0.68, 0.98), 1.4)
	var m_red_glow := _std_mat(Color(0.95, 0.14, 0.12), 0.25, 0.0, Color(1.0, 0.20, 0.12), 1.6)
	var m_head_led := _std_mat(Color(0.95, 0.98, 1.0), 0.15, 0.0, Color(0.92, 0.96, 1.0), 2.2)

	# 1. Dashboard Cowl, Center Console, Infotainment Map Screen & Shifter (fitted cleanly inside sleek sports cabins!)
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.78, 0.54), Vector3(1.02, 0.16, 0.36), m_dash)
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.64, 0.16), Vector3(0.22, 0.24, 0.88), m_leather)
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.86, 0.38), Vector3(1.00, 0.018, 0.04), m_trim)
	_add_cockpit_box(_cockpit_group, Vector3(-0.28, 0.90, 0.50), Vector3(0.30, 0.10, 0.16), m_dash) # gauge hood
	_add_cockpit_box(_cockpit_group, Vector3(-0.28, 0.88, 0.42), Vector3(0.26, 0.075, 0.02), _std_mat(Color(0.04, 0.06, 0.10), 0.1, 0.0, Color(0.08, 0.28, 0.45), 0.8))
	_cockpit_rpm_bar = _add_cockpit_box(_cockpit_group, Vector3(-0.28, 0.88, 0.408), Vector3(0.22, 0.024, 0.016), m_screen)
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.86, 0.38), Vector3(0.22, 0.12, 0.025), m_screen) # center nav display
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.78, 0.18), Vector3(0.045, 0.12, 0.045), m_chrome) # gear lever
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 1.15, 0.34), Vector3(0.18, 0.048, 0.025), m_chrome) # rear view mirror

	# 2. Twin Bolstered Sport Bucket Seats (Driver RHD -0.28 + Passenger +0.28)
	for sx in [-0.28, 0.28]:
		var x_f := float(sx)
		_add_cockpit_box(_cockpit_group, Vector3(x_f, 0.48, -0.05), Vector3(0.42, 0.12, 0.44), m_leather)
		_add_cockpit_box(_cockpit_group, Vector3(x_f, 0.78, -0.26), Vector3(0.38, 0.50, 0.11), m_leather)
		_add_cockpit_box(_cockpit_group, Vector3(x_f, 1.04, -0.26), Vector3(0.22, 0.16, 0.09), m_trim)

	# 3. Animated 3-Spoke Sport Steering Wheel on Column!
	var col_post := _add_cockpit_box(_cockpit_group, Vector3(-0.28, 0.86, 0.34), Vector3(0.055, 0.055, 0.22), m_dash)
	col_post.rotation.x = 0.22
	_steering_wheel_pivot = Node3D.new()
	_steering_wheel_pivot.position = Vector3(-0.28, 0.89, 0.24)
	_steering_wheel_pivot.rotation.x = 0.22
	_cockpit_group.add_child(_steering_wheel_pivot)
	_add_cockpit_box(_steering_wheel_pivot, Vector3.ZERO, Vector3(0.09, 0.09, 0.03), m_leather) # horn hub
	for seg_i in 10:
		var ang := float(seg_i) * TAU / 10.0
		var r_p := Vector3(sin(ang) * 0.145, cos(ang) * 0.145, 0.0)
		var seg := _add_cockpit_box(_steering_wheel_pivot, r_p, Vector3(0.095, 0.026, 0.026), m_red_glow if seg_i == 0 else m_dash)
		seg.rotation.z = -ang
	for spk_ang in [PI * 0.5, PI, -PI * 0.5]:
		var sa := float(spk_ang)
		var spk := _add_cockpit_box(_steering_wheel_pivot, Vector3(sin(sa) * 0.075, cos(sa) * 0.075, 0.0), Vector3(0.11, 0.022, 0.02), m_chrome)
		spk.rotation.z = -sa + PI * 0.5

	# 4. Crisp Front LED Headlight Strips + Dynamic Rear Taillight Bar + Dual Chrome Exhausts!
	var fz := float(sp.get("front_z", 1.44)) + 0.36
	var rz := float(sp.get("rear_z", -1.44)) - 0.36
	var hw := float(sp.get("wheel_x", 0.82)) * 0.68
	for hx in [-hw, hw]:
		_add_cockpit_box(_cockpit_group, Vector3(float(hx), 0.56, fz), Vector3(0.32, 0.06, 0.06), m_head_led)
		_add_cockpit_box(_cockpit_group, Vector3(float(hx) * 0.72, 0.28, rz), Vector3(0.11, 0.08, 0.14), m_chrome)
	_taillight_mat = _std_mat(Color(0.95, 0.08, 0.10), 0.15, 0.0, Color(1.0, 0.08, 0.08), 1.4)
	_add_cockpit_box(_cockpit_group, Vector3(0.0, 0.64, rz), Vector3(hw * 2.05, 0.065, 0.05), _taillight_mat)
	_build_nitro_afterburner_rig(hw, rz)


func _build_nitro_afterburner_rig(hw: float, rz: float) -> void:
	# Multi-layer AAA GPU Nitro Afterburner Rig:
	# 1) Volumetric high-frequency procedural plasma/fire cones (appears infinitely dense — "millions of sub-particles")
	# 2) Twin GPU fire plume emitters + twin high-velocity incandescent ember/spark swarms (scales cleanly across PC/Android!)
	# 3) Dynamic pulsing exhaust OmniLight3D illuminating asphalt & surrounding walls!
	_nitro_rig = Node3D.new()
	_nitro_rig.name = "NitroAfterburnerRig"
	_cockpit_group.add_child(_nitro_rig)

	var core_sh := Shader.new()
	core_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled;
uniform float boost_power = 0.0;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i+vec3(1,0,0)), f.x), mix(h3(i+vec3(0,1,0)), h3(i+vec3(1,1,0)), f.x), f.y),
	           mix(mix(h3(i+vec3(0,0,1)), h3(i+vec3(1,0,1)), f.x), mix(h3(i+vec3(0,1,1)), h3(i+vec3(1,1,1)), f.x), f.y), f.z);
}
void fragment() {
	float t = UV.y; // 0 = nozzle tip, 1 = tail fade
	float scroll = TIME * 28.0;
	float f1 = n3(vec3(UV.x * 14.0, t * 9.0 - scroll, TIME * 4.5));
	float f2 = n3(vec3(UV.x * 32.0 + 7.1, t * 22.0 - scroll * 1.45, TIME * 9.0));
	float micro = n3(vec3(UV.x * 78.0, t * 48.0 - scroll * 2.1, TIME * 15.0)); // millions-of-embers density illusion
	float turb = f1 * 0.50 + f2 * 0.32 + micro * 0.18;
	float diamond = 0.72 + 0.28 * sin(t * 28.0 - TIME * 42.0); // supersonic Mach shock diamonds
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.15);
	float tail_fade = smoothstep(0.0, 0.08, t) * pow(max(0.0, 1.0 - t), 1.45);
	vec3 c_white = vec3(1.0, 0.98, 0.92);
	vec3 c_blue  = vec3(0.22, 0.72, 1.0);
	vec3 c_gold  = vec3(1.0, 0.58, 0.10);
	vec3 c_red   = vec3(1.0, 0.14, 0.04);
	vec3 col = mix(c_white, c_blue, smoothstep(0.02, 0.26, t));
	col = mix(col, c_gold, smoothstep(0.20, 0.58, t + (turb - 0.5) * 0.35));
	col = mix(col, c_red, smoothstep(0.55, 0.92, t));
	float sparks = smoothstep(0.76, 0.95, micro) * 2.4;
	float alpha = clamp((turb * 1.35 * diamond + sparks * 0.5) * edge * tail_fade * boost_power, 0.0, 1.0);
	ALBEDO = col * (1.45 + sparks * 0.65) * boost_power;
	ALPHA = alpha * 0.85;
}
"""
	_nitro_mat_core = ShaderMaterial.new()
	_nitro_mat_core.shader = core_sh
	_nitro_mat_core.set_shader_parameter("boost_power", 0.0)

	var cone_m := CylinderMesh.new()
	cone_m.top_radius = 0.26; cone_m.bottom_radius = 0.065; cone_m.height = 2.65
	cone_m.radial_segments = 14; cone_m.rings = 8

	var fire_grad := Gradient.new()
	fire_grad.colors = PackedColorArray([
		Color(1.0, 0.98, 0.88, 1.0),
		Color(0.30, 0.78, 1.0, 0.95),
		Color(1.0, 0.62, 0.12, 0.88),
		Color(1.0, 0.18, 0.04, 0.55),
		Color(0.18, 0.04, 0.02, 0.0),
	])
	fire_grad.offsets = PackedFloat32Array([0.0, 0.14, 0.42, 0.75, 1.0])
	var fire_ramp := GradientTexture1D.new(); fire_ramp.gradient = fire_grad

	var spark_grad := Gradient.new()
	spark_grad.colors = PackedColorArray([Color(1.0, 0.98, 0.75, 1.0), Color(1.0, 0.58, 0.12, 1.0), Color(1.0, 0.14, 0.04, 0.0)])
	spark_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var spark_ramp := GradientTexture1D.new(); spark_ramp.gradient = spark_grad

	var flame_quad := QuadMesh.new(); flame_quad.size = Vector2(0.13, 0.13)
	var flame_draw := StandardMaterial3D.new()
	flame_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flame_draw.vertex_color_use_as_albedo = true
	flame_draw.albedo_color = Color(1.0, 0.88, 0.72, 0.46)
	flame_quad.material = flame_draw

	var spark_mesh := BoxMesh.new(); spark_mesh.size = Vector3(0.018, 0.018, 0.24)
	var spark_draw := StandardMaterial3D.new()
	spark_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_draw.vertex_color_use_as_albedo = true
	spark_mesh.material = spark_draw

	var ex_x := hw * 0.72
	for side_i in 2:
		var sx := -ex_x if side_i == 0 else ex_x
		var ex_pos := Vector3(sx, 0.28, rz - 0.10)

		var cone := MeshInstance3D.new()
		cone.mesh = cone_m; cone.material_override = _nitro_mat_core
		cone.position = ex_pos + Vector3(0.0, 0.0, -1.30)
		cone.rotation.x = -PI * 0.5
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.visible = false
		_nitro_rig.add_child(cone)

		# Roaring GPU Fire Plume (thousands of overlapping additive plasma/fire particles!)
		var fp := GPUParticles3D.new()
		fp.position = ex_pos; fp.amount = 1100; fp.lifetime = 0.26; fp.emitting = false
		fp.local_coords = false; fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fpm := ParticleProcessMaterial.new()
		fpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; fpm.emission_sphere_radius = 0.075
		fpm.direction = Vector3(0, 0.08, -1); fpm.spread = 11.0
		fpm.initial_velocity_min = 12.0; fpm.initial_velocity_max = 26.0
		fpm.gravity = Vector3(0, 1.8, 0)
		fpm.scale_min = 0.45; fpm.scale_max = 1.65
		fpm.color_ramp = fire_ramp
		fp.process_material = fpm; fp.draw_pass_1 = flame_quad
		_nitro_rig.add_child(fp)

		# Ultra-dense High-Velocity Incandescent Ember / Spark Jet!
		var sp_p := GPUParticles3D.new()
		sp_p.position = ex_pos; sp_p.amount = 900; sp_p.lifetime = 0.42; sp_p.emitting = false
		sp_p.local_coords = false; sp_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spm := ParticleProcessMaterial.new()
		spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; spm.emission_sphere_radius = 0.06
		spm.direction = Vector3(0, 0.14, -1); spm.spread = 22.0
		spm.initial_velocity_min = 18.0; spm.initial_velocity_max = 38.0
		spm.gravity = Vector3(0, -6.5, 0)
		spm.color_ramp = spark_ramp
		sp_p.process_material = spm; sp_p.draw_pass_1 = spark_mesh
		_nitro_rig.add_child(sp_p)

		if side_i == 0:
			_nitro_core_l = cone; _nitro_fire_l = fp; _nitro_sparks_l = sp_p
		else:
			_nitro_core_r = cone; _nitro_fire_r = fp; _nitro_sparks_r = sp_p

	_nitro_light = OmniLight3D.new()
	_nitro_light.position = Vector3(0.0, 0.36, rz - 1.45)
	_nitro_light.light_color = Color(1.0, 0.56, 0.18)
	_nitro_light.light_energy = 0.0
	_nitro_light.omni_range = 10.5
	_nitro_light.shadow_enabled = false
	_nitro_rig.add_child(_nitro_light)


func set_nitro_quality(preset_idx: int) -> void:
	# 0=Balanced (4,000 GPU particles), 1=High (6,400 GPU particles), 2=Performance/Android (1,400 GPU particles)
	var f_amt := 1100 if preset_idx == 0 else (1800 if preset_idx == 1 else 400)
	var s_amt := 900 if preset_idx == 0 else (1400 if preset_idx == 1 else 300)
	for n in [_nitro_fire_l, _nitro_fire_r]:
		if is_instance_valid(n): n.amount = f_amt
	for n in [_nitro_sparks_l, _nitro_sparks_r]:
		if is_instance_valid(n): n.amount = s_amt


func _std_mat(col: Color, rough: float, met: float = 0.0, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	if em_e > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_e
	return m


func _add_cockpit_box(parent_n: Node3D, lpos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = lpos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_n.add_child(mi)
	return mi


func apply_paint_color(col: Color) -> void:
	for m in _body_holder.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var bm := mi.mesh.surface_get_material(s)
				if bm and ("CarPaintBody" in bm.resource_name or "body" == bm.resource_name):
					var mat := StandardMaterial3D.new()
					mat.albedo_color = col
					mat.metallic = 0.86
					mat.roughness = 0.10
					mat.clearcoat_enabled = true
					mat.clearcoat = 0.90
					mat.clearcoat_roughness = 0.06
					mi.set_surface_override_material(s, mat)


func set_driver_active(on: bool) -> void:
	driver_active = on
	if _camera:
		_camera.current = on
	if not on:
		engine_force = 0.0
		brake = 280.0
		steering = 0.0
		is_drifting = false
		is_boosting = false
		live_drift_pts = 0
		if is_parked or _was_handbraking or linear_velocity.length() * 3.6 < 28.0:
			_exit_handbrake = true
			linear_velocity = Vector3(0.0, minf(0.0, linear_velocity.y), 0.0)
			angular_velocity = Vector3.ZERO
			_park_anchor_set = true
			_park_anchor_xz = Vector2(global_position.x, global_position.z)
	else:
		if not is_parked and not _exit_handbrake:
			_park_anchor_set = false


func set_manual_gear(g: int) -> void:
	var target_g := clampi(g, 1, MAX_FORWARD_GEAR)
	var changed := (not manual_gear_mode) or (current_gear != target_g)
	manual_gear_mode = true
	current_gear = target_g
	if changed:
		_shift_cut_t = 0.085
	var hud = get_tree().get_first_node_in_group("hud")
	if changed and hud and hud.has_method("show_toast"):
		hud.show_toast("GEAR %d  (0 = Auto)" % current_gear, 1.4)


func set_auto_gear() -> void:
	manual_gear_mode = false
	_shift_cut_t = 0.05
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("GEAR AUTO", 1.4)


func get_gear_label() -> String:
	if current_gear < 0:
		return "R"
	if manual_gear_mode:
		return str(current_gear)
	return "A%d" % clampi(current_gear, 1, MAX_FORWARD_GEAR)


func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()


func toggle_park_lock() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	is_parked = not is_parked
	_park_anchor_set = false
	if is_parked:
		engine_force = 0.0
		brake = 240.0
		is_boosting = false
		is_drifting = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Park Lock On" if is_parked else "Park Lock Off", 1.8)


func _unhandled_input(event: InputEvent) -> void:
	if not driver_active:
		return
	var hud = get_tree().get_first_node_in_group("hud")
	var modal := bool(hud and hud.has_method("is_modal_open") and hud.is_modal_open())
	if modal:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw_offset -= event.relative.x * 0.0026
		_pitch_offset = clampf(_pitch_offset - event.relative.y * 0.0022, -0.75, 0.28)
		_orbit_reset_t = 2.0
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			set_manual_gear(int(event.keycode) - int(KEY_0))
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_KP_1 and event.keycode <= KEY_KP_5:
			set_manual_gear(int(event.keycode) - int(KEY_KP_0))
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_0 or event.keycode == KEY_KP_0:
			set_auto_gear()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C:
			cycle_camera()
		elif event.keycode == KEY_K:
			get_viewport().set_input_as_handled()
			toggle_park_lock()
		elif event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			if speed_kmh < 28.0:
				var wm = get_tree().get_first_node_in_group("world_manager")
				if wm and wm.has_method("exit_vehicle"):
					wm.exit_vehicle()
			elif hud and hud.has_method("show_toast"):
				hud.show_toast("Slow below 28 km/h to exit car! [E]", 1.8)


func _physics_process(delta: float) -> void:
	if not driver_active:
		speed_kmh = linear_velocity.length() * 3.6
		engine_force = 0.0
		brake = 280.0
		if is_parked or _exit_handbrake:
			if not _park_anchor_set and Vector2(linear_velocity.x, linear_velocity.z).length() < 1.2:
				_park_anchor_set = true
				_park_anchor_xz = Vector2(global_position.x, global_position.z)
			if _park_anchor_set:
				global_position.x = _park_anchor_xz.x
				global_position.z = _park_anchor_xz.y
				linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)
				angular_velocity *= 0.15
			else:
				linear_velocity = Vector3(linear_velocity.x * maxf(0.0, 1.0 - delta * 24.0), linear_velocity.y, linear_velocity.z * maxf(0.0, 1.0 - delta * 24.0))
				angular_velocity *= maxf(0.0, 1.0 - delta * 18.0)
		return
	var sp: Dictionary = CAR_SPECS[car_idx]
	var max_eng := float(sp.engine)
	var base_grip := float(sp.grip)
	var top_kmh := float(sp.top_kmh)
	var brk_pwr := float(sp.brake)

	var v_mps := linear_velocity.length()
	speed_kmh = v_mps * 3.6
	_smoke_cd = maxf(0.0, _smoke_cd - delta)
	_skid_cd = maxf(0.0, _skid_cd - delta)
	_flame_cd = maxf(0.0, _flame_cd - delta)
	_vox_cd = maxf(0.0, _vox_cd - delta)
	_scrape_cd = maxf(0.0, _scrape_cd - delta)
	_shift_cut_t = maxf(0.0, _shift_cut_t - delta)
	for wi in 4:
		_wheel_bump_cd[wi] = maxf(0.0, _wheel_bump_cd[wi] - delta)

	var wm = get_tree().get_first_node_in_group("world_manager")
	if wm and wm.get("terrain") and wm.terrain.data:
		var gh: float = wm.terrain.data.get_height(global_position)
		if not is_nan(gh) and global_position.y < gh - 1.2:
			global_position.y = gh + 0.75
			linear_velocity.y = maxf(0.0, linear_velocity.y)
			angular_velocity = Vector3.ZERO
	var hud = get_tree().get_first_node_in_group("hud")
	var modal := bool(hud and hud.has_method("is_modal_open") and hud.is_modal_open())

	var thr_in := test_throttle
	var str_in := test_steer
	var hb := false
	var wants_nitro := false
	if not modal and not is_parked:
		if absf(thr_in) < 0.01:
			thr_in = Input.get_axis("move_back", "move_forward")
		if absf(str_in) < 0.01:
			str_in = Input.get_axis("move_right", "move_left")
		hb = Input.is_action_pressed("handbrake")
		wants_nitro = Input.is_action_pressed("nitro")
		if hb:
			_was_handbraking = true
		elif absf(thr_in) > 0.05 and speed_kmh > 3.0:
			_was_handbraking = false

	if _exit_handbrake and not is_parked:
		if absf(thr_in) > 0.05:
			_exit_handbrake = false
			_was_handbraking = false
			_park_anchor_set = false

	if is_parked or _exit_handbrake:
		engine_force = 0.0
		brake = 280.0
		steering = 0.0
		is_drifting = false
		is_boosting = false
		if not _park_anchor_set and Vector2(linear_velocity.x, linear_velocity.z).length() < 1.8:
			_park_anchor_set = true
			_park_anchor_xz = Vector2(global_position.x, global_position.z)
		if _park_anchor_set:
			global_position.x = _park_anchor_xz.x
			global_position.z = _park_anchor_xz.y
			linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)
			angular_velocity *= 0.2
		else:
			linear_velocity = Vector3(linear_velocity.x * maxf(0.0, 1.0 - delta * 24.0), linear_velocity.y, linear_velocity.z * maxf(0.0, 1.0 - delta * 24.0))
			angular_velocity *= maxf(0.0, 1.0 - delta * 18.0)
		_update_camera(delta)
		return
	else:
		_park_anchor_set = false

	# Auto-recover yaw camera slowly while moving
	if _orbit_reset_t > 0.0:
		_orbit_reset_t -= delta
	elif speed_kmh > 8.0:
		_yaw_offset = move_toward(_yaw_offset, 0.0, delta * 2.2)

	# Count grounded wheels first so stabilization + Asphalt 9 drift handling ONLY act when touching ground (pure real 9.81 gravity in air!)
	var wheels_touching := 0
	for w in _wheels:
		if w.is_in_contact():
			wheels_touching += 1

	# Asphalt 9 style progressive steering: punchy crisp turn-in at any speed, never hooks & flips!
	var spd_norm := pow(clampf(speed_kmh / 180.0, 0.0, 1.0), 0.72)
	var max_steer := lerpf(0.42, 0.14, spd_norm)
	if hb and speed_kmh > 35.0:
		max_steer *= 1.18
	var turn_rate := 3.8 if absf(str_in) > 0.05 else 6.4
	steering = move_toward(steering, str_in * max_steer, delta * turn_rate)

	# Balanced lateral tire grip + controllable rear power-slide (prevents sudden high-G barrel rolls)
	var surface := _detect_surface(wm)
	var surf_mult := 1.0 if surface == "TARMAC" else (0.94 if car_idx == 2 else 0.85)
	var front_slip := base_grip * surf_mult
	var rear_slip := (base_grip * 0.44) if hb else (base_grip * 0.90 * surf_mult)
	for i in 4:
		_wheels[i].wheel_friction_slip = front_slip if i < 2 else rear_slip

	# Grounded Anti-Roll Sway Bar + Asphalt-9 Dynamic Drift / Corner Carve Assist (pure physical forces/torques — ZERO velocity/rotation overwrite so Jolt VehicleConstraint stays 100% healthy!)
	var fwd_v := global_transform.basis.z
	var up_v := global_transform.basis.y
	if wheels_touching >= 2:
		# 1. Active Anti-Roll Stabilizer Torque solely around forward axis (caps max body roll cleanly without touching gravity!)
		var flat_up := (Vector3.UP - fwd_v * fwd_v.dot(Vector3.UP))
		if flat_up.length_squared() > 0.001:
			flat_up = flat_up.normalized()
			var roll_sin := clampf(up_v.cross(flat_up).dot(fwd_v), -1.0, 1.0)
			var roll_vel := angular_velocity.dot(fwd_v)
			var roll_torque := clampf(roll_sin * 1350.0 - roll_vel * 320.0, -1800.0, 1800.0)
			apply_torque(fwd_v * roll_torque)

		# 2. Asphalt 9 Responsive Corner Carving + Controlled Drift Yaw & Traction Transfer (pure horizontal forces/torques!)
		var horiz_v := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		var hspd := horiz_v.length()
		if hspd > 3.0 and up_v.y > 0.65:
			var lat_vec := global_transform.basis.x
			lat_vec.y = 0.0
			if lat_vec.length_squared() > 0.001:
				lat_vec = lat_vec.normalized()
				var fwd_raw := Vector3(fwd_v.x, 0.0, fwd_v.z)
				var fwd_flat := fwd_raw.normalized() if fwd_raw.length_squared() > 0.001 else Vector3.FORWARD
				var lat_vel := horiz_v.dot(lat_vec)
				var fwd_sign := 1.0 if horiz_v.dot(fwd_flat) >= 0.0 else -1.0
				var yaw_vel := angular_velocity.y
				if absf(str_in) > 0.05:
					var yaw_target := str_in * fwd_sign * (1.85 if hb else 1.08) * clampf(hspd / 22.0, 0.35, 1.0)
					var yaw_trq := clampf((yaw_target - yaw_vel) * 780.0, -1350.0, 1350.0)
					apply_torque(Vector3.UP * yaw_trq)
					# Horizontal cornering vectoring force: converts plow/slide into crisp forward arc without affecting Y!
					var lat_grip_f := -lat_vel * mass * (2.1 if hb else 4.6)
					var fwd_drive_f := absf(lat_vel) * mass * (0.75 if hb else 1.25) * fwd_sign
					apply_central_force(lat_vec * lat_grip_f + fwd_flat * fwd_drive_f)
				else:
					# Straight-line stability damping torque
					apply_torque(Vector3.UP * clampf(-yaw_vel * 380.0, -800.0, 800.0))
					apply_central_force(-lat_vec * (lat_vel * mass * 2.8))
	elif wheels_touching == 1 and up_v.y > 0.4:
		var flat_up1 := (Vector3.UP - fwd_v * fwd_v.dot(Vector3.UP))
		if flat_up1.length_squared() > 0.001:
			flat_up1 = flat_up1.normalized()
			var r_sin1 := clampf(up_v.cross(flat_up1).dot(fwd_v), -1.0, 1.0)
			apply_torque(fwd_v * clampf(r_sin1 * 720.0 - angular_velocity.dot(fwd_v) * 180.0, -1000.0, 1000.0))

	# Real-life Per-Wheel Speed Breaker ("Bumper") & Pothole Physics Reaction!
	# Depends on: wheel axle contact position (front hits first -> nose pitches, then rear hits -> rear kicks),
	# real forward speed, car spring stiffness, mass, and ground clearance (low GT scrapes if too fast; 4x4 glides)!
	var cd = wm.get("city_district") if wm else null
	var car_stiff := float(sp.get("stiffness", 95.0))
	var car_clear := float(sp.get("clearance", 0.14))
	var stiff_ratio := car_stiff / 88.0
	for i in mini(4, _wheels.size()):
		var w := _wheels[i]
		if not w.is_in_contact():
			_prev_wheel_h[i] = 0.0
			continue
		var cp: Vector3 = w.get_contact_point()
		var prev_h: float = _prev_wheel_h[i]
		var dy: float = (cp.y - prev_h) if prev_h > 0.1 else 0.0
		_prev_wheel_h[i] = cp.y
		var bump: Dictionary = cd.query_road_bumper_at(cp) if (cd and cd.has_method("query_road_bumper_at")) else {}
		if not bump.is_empty() and _wheel_bump_cd[i] <= 0.0 and v_mps > 2.0:
			_wheel_bump_cd[i] = 0.36
			var offset := w.global_position - global_position
			var fwd_raw2 := Vector3(fwd_v.x, 0.0, fwd_v.z)
			var fwd_flat := fwd_raw2.normalized() if fwd_raw2.length_squared() > 0.001 else Vector3.FORWARD
			if str(bump.kind) == "bumper":
				var spd_ratio := clampf(speed_kmh / 32.0, 0.15, 2.8)
				var lift_force := Vector3.UP * (mass * (1.2 + spd_ratio * 2.4) * stiff_ratio)
				var resist_force := -fwd_flat * (mass * (0.25 + spd_ratio * 0.65))
				apply_force((lift_force + resist_force), offset)
				# Low-clearance sports cars bottom out & scrape sparks if hitting speed bumper above 48 km/h!
				if speed_kmh > 48.0 and car_clear < 0.16 and i < 2 and _scrape_cd <= 0.0:
					_scrape_cd = 0.85
					var vfx_m = get_tree().get_first_node_in_group("vfx_manager")
					if vfx_m and vfx_m.has_method("spawn_drift_spark"):
						vfx_m.spawn_drift_spark(cp + Vector3(0, 0.08, 0), linear_velocity)
					if hud and hud.has_method("show_toast"):
						hud.show_toast("SPEED BREAKER SCRAPE! Slow down for bumpers in low cars!", 1.8)
			elif str(bump.kind) == "pothole":
				var spd_r := clampf(speed_kmh / 35.0, 0.2, 2.2)
				var dip_dir := Vector3.DOWN * (mass * (0.9 + spd_r * 1.4) * (1.15 - car_clear))
				apply_force(dip_dir, offset)
				var side_sgn := 1.0 if (i % 2 == 0) else -1.0
				apply_torque(Vector3.UP * (side_sgn * mass * 0.55 * spd_r))
		elif absf(dy) > 0.025 and v_mps > 4.0 and _wheel_bump_cd[i] <= 0.0:
			# General uneven terrain / curb micro-recoil proportional to wheel step rate & stiffness
			_wheel_bump_cd[i] = 0.22
			var step_imp := clampf(dy * 18.0, -0.8, 1.4) * mass * stiff_ratio * clampf(speed_kmh / 45.0, 0.2, 1.6)
			apply_force(Vector3.UP * step_imp, w.global_position - global_position)

	# Nitro resource & engine drive
	is_boosting = (wants_nitro or test_nitro) and nitro > 2.0 and (thr_in > 0.1 or test_nitro)
	if is_boosting:
		nitro = maxf(0.0, nitro - delta * 20.0)
	else:
		nitro = minf(100.0, nitro + delta * (6.5 + (14.0 if is_drifting else 0.0)))

	# Rollover safety (press [R] if upside down after extreme aerial crash)
	var fwd_dot := linear_velocity.dot(fwd_v)
	var effective_top := top_kmh * (1.22 if is_boosting else 1.0)
	if not manual_gear_mode:
		if thr_in < -0.1 and fwd_dot < 0.5:
			current_gear = -1
		else:
			var prev_g := clampi(current_gear, 1, MAX_FORWARD_GEAR)
			var spd_frac := speed_kmh / maxf(effective_top, 1.0)
			if prev_g < MAX_FORWARD_GEAR and spd_frac > float(GEAR_TOP_FRAC[prev_g]) * 0.90:
				current_gear = prev_g + 1
				_shift_cut_t = 0.06
			elif prev_g > 1 and spd_frac < float(GEAR_TOP_FRAC[prev_g - 1]) * 0.72:
				current_gear = prev_g - 1
			else:
				current_gear = prev_g
	elif thr_in < -0.1 and fwd_dot < 0.5:
		current_gear = -1
	elif current_gear < 1:
		current_gear = 1

	var active_g := clampi(current_gear, 1, MAX_FORWARD_GEAR)
	var g_top := maxf(24.0, effective_top * float(GEAR_TOP_FRAC[active_g]))
	var g_prev_top := 0.0 if active_g == 1 else (effective_top * float(GEAR_TOP_FRAC[active_g - 1]) * 0.48)
	if current_gear < 0:
		engine_rpm_norm = clampf(speed_kmh / 45.0, 0.08, 1.0)
	else:
		engine_rpm_norm = clampf((speed_kmh - g_prev_top) / maxf(g_top - g_prev_top, 10.0), 0.06, 1.0)
	if absf(thr_in) > 0.05 and _shift_cut_t > 0.0:
		engine_rpm_norm = maxf(0.18, engine_rpm_norm * 0.72)

	if global_transform.basis.y.y < 0.25:
		engine_force = 0.0
		brake = 10.0
	else:
		if hb:
			# Asphalt drift tap/hold: slight brake on rear without killing momentum cleanly so drifts stay blazing fast!
			engine_force = max_eng * 0.35 if thr_in > 0.2 else 0.0
			brake = brk_pwr * (0.28 if thr_in > 0.2 else 1.25)
		elif thr_in < -0.1 and fwd_dot > 2.0:
			engine_force = 0.0
			brake = brk_pwr
		elif thr_in > 0.1 and fwd_dot < -2.0:
			engine_force = 0.0
			brake = brk_pwr
		else:
			brake = 0.0
			var boost_f := 1.85 if is_boosting else 1.0
			var surf_f := 1.12 if (surface == "TARMAC" or car_idx == 2) else 0.90
			var g_mult := float(GEAR_TORQUE_MULT[active_g]) if current_gear > 0 else 1.15
			if manual_gear_mode and thr_in > 0.05:
				# Crisp manual gear redline limiting: Gear 1 tops out early, Gear 5 reaches full top speed!
				var ratio := speed_kmh / g_top
				var spd_lim := 1.0 if ratio < 0.94 else clampf((1.04 - ratio) / 0.10, 0.0, 1.0)
				# Slight torque penalty if lugging a very high gear at crawl speed
				var lug := 0.56 if (active_g >= 4 and speed_kmh < 22.0) else (0.72 if (active_g == 5 and speed_kmh < 42.0) else 1.0)
				var shift_f := 0.35 if _shift_cut_t > 0.0 else 1.0
				engine_force = thr_in * max_eng * boost_f * spd_lim * surf_f * g_mult * lug * shift_f
			else:
				var spd_lim := (1.0 if speed_kmh < 55.0 else 0.12) if thr_in < -0.1 else (1.0 if speed_kmh < effective_top else 0.15)
				var auto_shift_f := 0.65 if _shift_cut_t > 0.0 else 1.0
				var rev_mult := 1.35 if thr_in < -0.1 else lerpf(1.0, g_mult, 0.55)
				engine_force = thr_in * max_eng * boost_f * spd_lim * surf_f * rev_mult * auto_shift_f

	# Explicit visual tire rotation + brake rotor glowing heat + dynamic wheel camber + cockpit steering wheel & taillights!
	var is_braking := hb or (thr_in < -0.15 and linear_velocity.dot(global_transform.basis.z) > 2.0)
	_brake_heat = move_toward(_brake_heat, 2.8 if (is_braking and speed_kmh > 18.0) else 0.0, delta * (2.4 if is_braking else 0.8))
	if is_instance_valid(_steering_wheel_pivot):
		_steering_wheel_pivot.rotation.z = lerpf(_steering_wheel_pivot.rotation.z, -steering * 4.4, clampf(delta * 16.0, 0.0, 1.0))
	if is_instance_valid(_cockpit_rpm_bar):
		_cockpit_rpm_bar.scale.x = clampf(engine_rpm_norm, 0.12, 1.05)
	if _taillight_mat:
		_taillight_mat.emission_energy_multiplier = 4.2 if is_braking else 1.3
	for i in mini(_wheels.size(), _wheel_meshes.size()):
		var w := _wheels[i]
		var rpm := w.get_rpm()
		var omega := (rpm * TAU) / 60.0 if absf(rpm) > 1.0 else (linear_velocity.dot(global_transform.basis.z) / maxf(w.wheel_radius, 0.25))
		_wheel_spin_angles[i] = fmod(_wheel_spin_angles[i] + omega * delta, TAU)
		_wheel_meshes[i].rotation.z = str_in * 0.04 if i >= 2 else str_in * 0.06
		if i < _rotor_mats.size():
			_rotor_mats[i].emission_energy_multiplier = _brake_heat

	# Drift detection, volumetric MultiMesh smoke plumes, rubber skidmarks & sparks!
	var right_v := global_transform.basis.x
	var lat_spd := absf(linear_velocity.dot(right_v))

	var burnout := (wheels_touching >= 2 and hb and thr_in > 0.25)
	is_drifting = (wheels_touching >= 2 and ((speed_kmh > 22.0 and lat_spd > 3.6) or (speed_kmh > 20.0 and hb and absf(str_in) > 0.2)))
	if is_drifting or burnout:
		if is_drifting:
			var pts := int((lat_spd + speed_kmh * 0.16) * delta * 40.0)
			live_drift_pts += maxi(1, pts)
		var vfx = get_tree().get_first_node_in_group("vfx_manager")
		if vfx:
			if _smoke_cd <= 0.0:
				_smoke_cd = 0.032 # High-frequency dense volumetric cloud trail!
				var intensity := clampf(lat_spd / 9.0 + (0.6 if burnout else 0.0), 0.85, 1.5)
				vfx.spawn_drift_plume(_wheels[2].global_position, linear_velocity, right_v, surface, intensity)
				vfx.spawn_drift_plume(_wheels[3].global_position, linear_velocity, right_v, surface, intensity)
				if hb and surface == "TARMAC" and randf() < 0.45:
					vfx.spawn_drift_spark(_wheels[2 + (randi() % 2)].global_position, linear_velocity)
			if _skid_cd <= 0.0:
				_skid_cd = 0.025
				vfx.spawn_skidmark(_wheels[2].global_position - global_transform.basis.y * (_wheels[2].wheel_radius - 0.02), global_transform.basis, surface)
				vfx.spawn_skidmark(_wheels[3].global_position - global_transform.basis.y * (_wheels[3].wheel_radius - 0.02), global_transform.basis, surface)
	elif live_drift_pts > 0:
		drift_score += live_drift_pts
		total_score += live_drift_pts
		if hud and live_drift_pts >= 80 and hud.has_method("show_toast"):
			hud.show_toast("DRIFT BANKED: +%d PTS!" % live_drift_pts, 2.0)
		live_drift_pts = 0

	# Airborne tracking
	if wheels_touching == 0 and linear_velocity.length() > 8.0:
		air_time += delta
	elif air_time > 0.0:
		if air_time >= 0.45:
			var air_pts := roundi(air_time * 350.0)
			total_score += air_pts
			if hud and hud.has_method("show_toast"):
				hud.show_toast("BIG AIR %.2fs! +%d PTS!" % [air_time, air_pts], 2.2)
		air_time = 0.0

	# Layered Multi-Thousand GPU Nitro Afterburner Fire + Volumetric Plasma Cones + Exhaust Glow!
	var boost_on := is_boosting
	var _t_boost := 1.0 if boost_on else 0.0
	for cone in [_nitro_core_l, _nitro_core_r]:
		if is_instance_valid(cone):
			cone.visible = boost_on
			if boost_on:
				var fscale := 0.92 + 0.22 * sin(float(Time.get_ticks_msec()) * 0.06)
				cone.scale = Vector3(fscale, 0.95 + 0.28 * fscale, fscale)
	for em in [_nitro_fire_l, _nitro_fire_r, _nitro_sparks_l, _nitro_sparks_r]:
		if is_instance_valid(em) and em.emitting != boost_on:
			em.emitting = boost_on
	if _nitro_mat_core:
		var cur_p := float(_nitro_mat_core.get_shader_parameter("boost_power"))
		var tgt_p := 1.0 if boost_on else 0.0
		_nitro_mat_core.set_shader_parameter("boost_power", lerpf(cur_p, tgt_p, clampf(delta * 16.0, 0.0, 1.0)))
	if is_instance_valid(_nitro_light):
		var flicker := 0.85 + 0.30 * sin(float(Time.get_ticks_msec()) * 0.045)
		_nitro_light.light_energy = (3.6 * flicker) if boost_on else 0.0
		_nitro_light.light_color = Color(0.32, 0.72, 1.0).lerp(Color(1.0, 0.48, 0.12), 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.03))

	if is_boosting and _flame_cd <= 0.0:
		_flame_cd = 0.14
		var vfx = get_tree().get_first_node_in_group("vfx_manager")
		if vfx and vfx.has_method("spawn_exhaust_flame"):
			vfx.spawn_exhaust_flame(global_position - global_transform.basis.z * 2.3 + Vector3(0, 0.34, 0))

	# Voxel barrier / smash gate carving!
	if v_mps > 6.5 and _vox_cd <= 0.0:
		var vc = get_tree().get_first_node_in_group("voxel_obstacles")
		if vc and vc.has_method("carve_sphere"):
			var bumper := global_position + global_transform.basis.z * 2.25 + Vector3(0, 0.85, 0)
			var broken: int = vc.carve_sphere(bumper, 1.85, true)
			if broken > 0:
				_vox_cd = 0.15
				total_score += broken * 50
				nitro = minf(100.0, nitro + 18.0)
				if hud and hud.has_method("show_toast"):
					hud.show_toast("VOXEL SMASH! +%d PTS & +NITRO!" % (broken * 50), 1.8)

	# Engine sound update
	if wm and wm.get("engine_synth"):
		var synth = wm.get("engine_synth")
		synth.speed_kmh = speed_kmh
		synth.throttle_amt = thr_in
		synth.boosting = is_boosting
		synth.rpm_norm = engine_rpm_norm

	# === VISIBLE & PRACTICAL COLLISION DETECTION & EFFECTS ===
	_impact_cd = maxf(0.0, _impact_cd - delta)
	var dv_vec := Vector3(linear_velocity.x - _prev_vel.x, 0.0, linear_velocity.z - _prev_vel.z)
	var dv_spd := dv_vec.length()
	if _impact_cd <= 0.0 and dv_spd > 4.2 and get_contact_count() > 0:
		_impact_cd = 0.28
		var hit_pos := global_position + global_transform.basis.z * 1.9 + Vector3(0, 0.65, 0)
		var dmg := clampf(dv_spd * 1.5, 2.0, 26.0)
		car_hp = maxf(10.0, car_hp - dmg)
		_shake_t = 0.28
		_shake_amp = clampf(dv_spd * 0.025, 0.08, 0.36)
		if is_instance_valid(_crash_sparks):
			_crash_sparks.global_position = hit_pos
			_crash_sparks.restart()
			_crash_sparks.emitting = true
		var vfx_c = get_tree().get_first_node_in_group("vfx_manager")
		if vfx_c:
			if vfx_c.has_method("spawn_dust_puff"): vfx_c.spawn_dust_puff(hit_pos)
			if vfx_c.has_method("spawn_drift_spark"): vfx_c.spawn_drift_spark(hit_pos, linear_velocity)
		if wm and wm.get("npc_manager") and wm.npc_manager.has_method("alert_panic"):
			wm.npc_manager.alert_panic(hit_pos, 20.0)
		if dv_spd > 10.5:
			var acts = wm.get("action_systems") if wm else null
			var p_dmg := int(clampf((dv_spd - 8.0) * 1.1, 4.0, 22.0))
			if acts and acts.has_method("damage_player"):
				acts.damage_player(float(p_dmg), "Crash")
			if hud and hud.has_method("show_toast"):
				hud.show_toast("CRASH! Car %d%% · -%d HP" % [roundi(car_hp), p_dmg], 2.0)
	if is_instance_valid(_hood_smoke):
		_hood_smoke.emitting = (car_hp < 55.0)
	_prev_vel = linear_velocity

	_update_camera(delta)


func _detect_surface(wm) -> String:
	if not wm or not wm.has_method("get_surface_at"):
		return "TARMAC"
	return wm.get_surface_at(global_position)


func _update_camera(delta: float) -> void:
	if not _cam_pivot or not _spring_arm or not _camera:
		return
	var target_fov := lerpf(62.0, 82.0, clampf(speed_kmh / 180.0, 0.0, 1.0)) + (5.0 if is_boosting else 0.0)
	_camera.fov = lerpf(_camera.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))

	if cam_mode == 2: # COCKPIT VIEW
		_cam_pivot.position = Vector3(-0.28, 1.13, -0.04)
		_cam_pivot.rotation = Vector3(-0.10 + _pitch_offset * 0.25, PI + _yaw_offset * 0.45, 0.0)
		_spring_arm.spring_length = 0.01
	elif cam_mode == 3: # HOOD CAM
		_cam_pivot.position = Vector3(0.0, 1.18, 0.52)
		_cam_pivot.rotation = Vector3(-0.04, PI, 0.0)
		_spring_arm.spring_length = 0.01
	elif cam_mode == 4: # GRILLE CAM
		_cam_pivot.position = Vector3(0.0, 0.58, 2.25)
		_cam_pivot.rotation = Vector3(0.0, PI, 0.0)
		_spring_arm.spring_length = 0.01
	elif cam_mode == 1: # WIDE VISTA PANORAMA
		_cam_pivot.position = Vector3(0.0, 2.4, 0.0)
		_cam_pivot.rotation = Vector3(_pitch_offset - 0.10, PI + _yaw_offset, 0.0)
		_spring_arm.spring_length = 9.5
	else: # DYNAMIC CHASE (subtle velocity-aware chase feel; never mutates physics)
		_cam_pivot.position = _cam_pivot.position.lerp(Vector3(0.0, 1.55 + clampf(speed_kmh / 320.0, 0.0, 0.14), 0.0), clampf(delta * 10.0, 0.0, 1.0))
		_cam_pivot.rotation = Vector3(_pitch_offset, PI + _yaw_offset, 0.0)
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, 6.2 + clampf(speed_kmh / 180.0, 0.0, 0.65) + (0.35 if is_boosting else 0.0), clampf(delta * 6.0, 0.0, 1.0))

	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		var f := (_shake_t / 0.28) * _shake_amp
		_camera.h_offset = sin(float(Time.get_ticks_msec()) * 0.09) * f
		_camera.v_offset = cos(float(Time.get_ticks_msec()) * 0.12) * f * 0.7
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
