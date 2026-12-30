extends Node3D
class_name NpcManager

const HumanMeshBuilderScript = preload("res://scripts/human_mesh_builder.gd")

# Realistic "GTA-Style" Living Crowd & Pedestrian Manager:
# - Rich states: WALK (0), RAGDOLL/FALLEN (1), IDLE_CHAT pairs (2), PHONE_CHECK (3), PANIC_FLEE (4), DUCK_COVER (5)
# - Diverse Midtown Manhattan & Tokyo commuters (business suits, hoodies, jackets, casual, tourists, kids)
# - Real-time threat awareness: gunshots, bank heists, wanted stars, and speeding cars trigger duck-for-cover & frantic fleeing!
# - Full car launch / knockdown & on-foot tripping physics with bounce + recovery!

const NPC_NAMES := [
	"Marcus", "Elena", "Devon", "Maya", "Liam", "Sofia",
	"Noah", "Priya", "Ethan", "Chloe", "Zaid", "Hannah",
	"Lucas", "Aria", "Omar", "Zoya", "Jayden", "Neha",
	"Daniel", "Lina", "Aarav", "Grace", "Caleb", "Sana",
	"Mateo", "Amara", "Tyler", "Riya", "Julian", "Fatima",
]

const KID_NAMES := [
	"Leo", "Mila", "Ayaan", "Pari", "Sam", "Mahi",
]

const DIALOGUE_LINES := [
	"Traffic along 42nd Street moves quick — watch the crosswalks!",
	"Every tower lobby with a glowing awning is open. Press E to go inside and ride the elevator!",
	"Bryant Park fountain is the calmest spot in Midtown.",
	"Did you hear? Midtown Reserve Bank has a massive vault payout if you're brave enough.",
	"Take the elevator up to the roof terrace — crazy skyline view up there.",
	"Try hitting Tab for the garage, graphics mode, or jumping straight to Tokyo — Shibuya!",
	"If you hear sirens, clear the avenue — NYPD interceptors don't mess around.",
]

const PANIC_LINES := [
	"Whoa! Get down!",
	"Run! Call 911!",
	"Somebody stop them!",
	"Out of the way!",
]

var npcs: Array = []
var waypoints: Array = []
var society_loop: Array = []
var park_pts: Array = []
var knocked_events: int = 0
var launched_events: int = 0
var panic_events: int = 0

var _max_active: int = 34
var _terrain: Node3D = null
var _flat_ground_y: float = -9999.0
var _mat_phone: StandardMaterial3D
var _box_phone: BoxMesh


func _ready() -> void:
	add_to_group("npc_manager")
	_mat_phone = StandardMaterial3D.new()
	_mat_phone.albedo_color = Color(0.18, 0.22, 0.28)
	_mat_phone.emission_enabled = true
	_mat_phone.emission = Color(0.45, 0.78, 1.0)
	_mat_phone.emission_energy_multiplier = 2.0
	_box_phone = BoxMesh.new()
	_box_phone.size = Vector3(0.08, 0.15, 0.02)


func populate_pedestrians(sidewalk_pts: Array, terrain_node: Node3D, count: int = 18) -> void:
	_terrain = terrain_node
	_flat_ground_y = -9999.0
	for c in get_children():
		c.queue_free()
	npcs.clear()
	knocked_events = 0; launched_events = 0; panic_events = 0

	waypoints = sidewalk_pts.duplicate()
	var rng := RandomNumberGenerator.new(); rng.seed = 905
	if not waypoints.is_empty():
		for i in count:
			var wp_i := i % waypoints.size()
			var base_p: Vector3 = waypoints[wp_i] + Vector3(rng.randf_range(-1.8, 1.8), 0.0, rng.randf_range(-1.8, 1.8))
			base_p.y = _ground_y(base_p) + 0.06
			_spawn_npc(NPC_NAMES[i % NPC_NAMES.size()], base_p, false, wp_i, 1 if (i % 2) == 0 else -1, rng.randf_range(1.35, 2.25), false, -1.0, rng)
	_pair_chatting_citizens(rng)
	set_max_active_npcs(_max_active)


func populate_society_walkers_and_kids(footpath_pts: Array, park_play_pts: Array, podium_y: float) -> void:
	society_loop = footpath_pts.duplicate()
	park_pts = park_play_pts.duplicate()
	var rng := RandomNumberGenerator.new(); rng.seed = 482107
	if not society_loop.is_empty():
		for i in 6:
			var wp_i := (i * maxi(1, society_loop.size() / 6)) % society_loop.size()
			var bp: Vector3 = society_loop[wp_i]; bp.y = podium_y + 0.04
			_spawn_npc(NPC_NAMES[(i + 6) % NPC_NAMES.size()], bp, true, wp_i, 1 if (i % 2) == 0 else -1, rng.randf_range(1.35, 1.95), false, podium_y, rng)
	var play_src: Array = park_pts if not park_pts.is_empty() else society_loop
	if not play_src.is_empty():
		for k in 6:
			var kp_i := k % play_src.size()
			var kp: Vector3 = play_src[kp_i] + Vector3(rng.randf_range(-1.2, 1.2), 0.0, rng.randf_range(-1.2, 1.2))
			kp.y = podium_y + 0.04
			_spawn_npc("%s (Kid)" % KID_NAMES[k % KID_NAMES.size()], kp, true, kp_i, 1 if (k % 2) == 0 else -1, rng.randf_range(2.6, 3.6), true, podium_y, rng)
	set_max_active_npcs(_max_active)


func populate_flat_map_pedestrians(sidewalk_pts: Array, base_y: float, count: int = 24) -> void:
	_terrain = null
	_flat_ground_y = base_y
	for c in get_children():
		c.queue_free()
	npcs.clear()
	knocked_events = 0; launched_events = 0; panic_events = 0
	waypoints = sidewalk_pts.duplicate()
	society_loop = sidewalk_pts.duplicate()
	park_pts = []
	var rng := RandomNumberGenerator.new(); rng.seed = 40702
	if not sidewalk_pts.is_empty():
		for i in count:
			var wp_i := i % sidewalk_pts.size()
			var bp: Vector3 = sidewalk_pts[wp_i] + Vector3(rng.randf_range(-2.6, 2.6), 0.0, rng.randf_range(-2.6, 2.6))
			bp.y = base_y + 0.06
			_spawn_npc(NPC_NAMES[i % NPC_NAMES.size()], bp, true, wp_i, 1 if (i % 2) == 0 else -1, rng.randf_range(1.25, 2.35), false, base_y, rng)
	_pair_chatting_citizens(rng)
	set_max_active_npcs(_max_active)


func _pair_chatting_citizens(rng: RandomNumberGenerator) -> void:
	# Make a few pedestrians stand side-by-side chatting & a few browsing smartphones for authentic living sidewalks!
	var i := 0
	while i + 1 < npcs.size():
		if i % 6 == 2:
			var a: Dictionary = npcs[i]
			var b: Dictionary = npcs[i + 1]
			var na: Node3D = a.node; var nb: Node3D = b.node
			nb.position = na.position + Vector3(1.15, 0.0, 0.35)
			na.rotation.y = atan2(nb.position.x - na.position.x, nb.position.z - na.position.z)
			nb.rotation.y = atan2(na.position.x - nb.position.x, na.position.z - nb.position.z)
			a.state = 2; a.pause_t = rng.randf_range(6.0, 14.0); a.chat_partner = nb
			b.state = 2; b.pause_t = a.pause_t; b.chat_partner = na
		elif i % 6 == 4:
			var c: Dictionary = npcs[i]
			c.state = 3; c.pause_t = rng.randf_range(5.0, 12.0)
			if is_instance_valid(c.phone): (c.phone as Node3D).visible = true
		i += 2


func _spawn_npc(npc_name: String, base_p: Vector3, is_soc: bool, wp_i: int, d_sign: int, spd: float, is_kid: bool, podium_y: float, rng: RandomNumberGenerator) -> void:
	var idx := npcs.size()
	var fem := false
	for fn in ["Elena", "Maya", "Sofia", "Priya", "Chloe", "Hannah", "Aria", "Zoya", "Neha", "Lina", "Grace", "Sana", "Amara", "Riya", "Fatima", "Mila", "Pari", "Mahi"]:
		if fn in npc_name:
			fem = true
			break
	var skins := [Color(0.92, 0.75, 0.62), Color(0.84, 0.64, 0.49), Color(0.76, 0.54, 0.39), Color(0.60, 0.41, 0.28), Color(0.45, 0.30, 0.20)]
	# Mix of crisp Midtown business suits & vibrant casual NYC outfits!
	var suit_pal := [Color(0.14, 0.16, 0.22), Color(0.20, 0.22, 0.26), Color(0.16, 0.20, 0.28), Color(0.28, 0.25, 0.22)]
	var shirt_cols := [Color(0.88, 0.28, 0.26), Color(0.20, 0.54, 0.88), Color(0.24, 0.70, 0.46), Color(0.92, 0.64, 0.20), Color(0.66, 0.36, 0.80), Color(0.94, 0.42, 0.64), Color(0.94, 0.93, 0.88), Color(0.18, 0.20, 0.24)]
	var pant_cols := [Color(0.12, 0.14, 0.19), Color(0.22, 0.20, 0.18), Color(0.18, 0.26, 0.42), Color(0.10, 0.10, 0.12), Color(0.32, 0.28, 0.24)]
	var is_business := (not is_kid and (idx % 3 == 0))
	var rig: Dictionary = HumanMeshBuilderScript.build_character_rig({
		"is_hero": false,
		"is_female": fem,
		"is_kid": is_kid,
		"has_jacket": (not is_kid and (is_business or (idx % 4) == 0)),
		"long_sleeve": (is_business or (idx % 3) == 0),
		"hair_style": 3 if is_kid else (2 if fem else (idx % 2)),
		"skin": skins[idx % skins.size()],
		"shirt": Color(0.94, 0.95, 0.97) if is_business else shirt_cols[(idx + (2 if is_kid else 0)) % shirt_cols.size()],
		"jacket": suit_pal[idx % suit_pal.size()],
		"pants": suit_pal[idx % suit_pal.size()] if is_business else pant_cols[idx % pant_cols.size()],
		"hair": Color(0.08, 0.06, 0.05) if (idx % 5) != 0 else (Color(0.34, 0.22, 0.12) if idx % 2 == 0 else Color(0.28, 0.26, 0.25)),
		"shoe": Color(0.14, 0.12, 0.10) if is_business else (Color(0.92, 0.92, 0.94) if (idx % 2) == 0 else Color(0.24, 0.16, 0.12)),
		"vis_range": 105.0,
	})
	var root: Node3D = rig.root
	root.position = base_p
	add_child(root)

	# Glowing handheld smartphone mesh (visible only in PHONE_CHECK state!)
	var phone_mi := MeshInstance3D.new()
	phone_mi.mesh = _box_phone
	phone_mi.material_override = _mat_phone
	phone_mi.position = Vector3(-0.14, 1.24, 0.30)
	phone_mi.rotation.x = -0.55
	phone_mi.visible = false
	phone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(phone_mi)

	npcs.append({
		"name": npc_name,
		"node": root,
		"rig": rig,
		"head": rig.head,
		"arm_l": rig.arm_l,
		"arm_r": rig.arm_r,
		"elbow_l": rig.elbow_l,
		"elbow_r": rig.elbow_r,
		"leg_l": rig.leg_l,
		"leg_r": rig.leg_r,
		"knee_l": rig.knee_l,
		"knee_r": rig.knee_r,
		"phone": phone_mi,
		"is_soc": is_soc,
		"is_kid": is_kid,
		"podium_y": podium_y,
		"wp_idx": wp_i,
		"dir_sign": d_sign,
		"spd": spd,
		"phase": float(idx) * 0.9,
		"pause_t": 0.0,
		"state": 0, # 0=walk, 1=ragdoll, 2=idle_chat, 3=phone_check, 4=panic_flee, 5=duck_cover
		"chat_partner": null,
		"threat_pos": Vector3.ZERO,
		"panic_t": 0.0,
		"duck_t": 0.0,
		"rag_vel": Vector3.ZERO,
		"rag_spin": Vector3.ZERO,
		"down_t": 0.0,
		"hit_cd": 0.0,
		"behavior_cd": rng.randf_range(4.0, 11.0),
	})


func _ground_y(pos: Vector3, podium_y: float = -1.0) -> float:
	if podium_y > -500.0:
		return podium_y
	if _flat_ground_y > -500.0:
		return _flat_ground_y
	if _terrain and _terrain.data:
		var h: float = float(_terrain.data.get_height(pos))
		if not is_nan(h):
			return h
	return 0.0


func set_max_active_npcs(limit: int) -> void:
	_max_active = maxi(limit, 22)
	for i in npcs.size():
		if is_instance_valid(npcs[i].node):
			npcs[i].node.visible = (i < _max_active)


func alert_panic(origin: Vector3, radius: float = 42.0, _reason: String = "") -> void:
	var r2 := radius * radius
	var triggered := 0
	for i in mini(npcs.size(), _max_active):
		var p: Dictionary = npcs[i]
		if int(p.state) == 1: continue
		var nd: Node3D = p.node
		if not is_instance_valid(nd): continue
		if nd.global_position.distance_squared_to(origin) <= r2:
			p.threat_pos = origin
			p.panic_t = randf_range(6.5, 11.0)
			if is_instance_valid(p.phone): (p.phone as Node3D).visible = false
			# Closest witnesses briefly duck for cover, others immediately sprint away!
			if nd.global_position.distance_to(origin) < 16.0:
				p.state = 5
				p.duck_t = randf_range(0.85, 1.55)
			else:
				p.state = 4
			triggered += 1
	if triggered > 0:
		panic_events += triggered


func _trigger_npc_fall(p: Dictionary, impulse_vel: Vector3, is_car_launch: bool) -> void:
	var nd: Node3D = p.node
	p.state = 1
	p.rag_vel = impulse_vel
	p.down_t = 3.2 if is_car_launch else 1.8
	p.hit_cd = 1.4
	if is_instance_valid(p.phone): (p.phone as Node3D).visible = false
	if is_car_launch:
		p.rag_spin = Vector3(randf_range(-9.5, 9.5), randf_range(-7.0, 7.0), randf_range(-9.5, 9.5))
		launched_events += 1
	else:
		p.rag_spin = Vector3(6.5, randf_range(-2.0, 2.0), 1.5)
		knocked_events += 1
	p.arm_l.rotation.z = -0.8
	p.arm_r.rotation.z = 0.8
	nd.position.y += 0.14
	# Witnessing a car hit or knockdown triggers nearby panic!
	alert_panic(nd.global_position, 26.0, "Collision")


func update_pedestrians(viewer_pos: Vector3, car_pos: Vector3, delta: float, car_vel: Vector3 = Vector3.ZERO, walker_pos: Vector3 = Vector3.ZERO, walker_vel: Vector3 = Vector3.ZERO, on_foot: bool = false) -> void:
	var car_spd := car_vel.length()
	var w_spd := Vector2(walker_vel.x, walker_vel.z).length()
	for i in mini(npcs.size(), _max_active):
		var p: Dictionary = npcs[i]
		var nd: Node3D = p.node
		if not is_instance_valid(nd):
			continue
		var floor_y := _ground_y(nd.position, float(p.podium_y))
		p.hit_cd = maxf(0.0, float(p.hit_cd) - delta)

		# 1. Car Knockdown / Blow-Away Physics
		if float(p.hit_cd) <= 0.0 and car_spd > 2.2:
			var dc := Vector2(nd.position.x - car_pos.x, nd.position.z - car_pos.z)
			if dc.length() < 2.35 and absf(nd.position.y - car_pos.y) < 1.9:
				var away := Vector3(dc.x, 0.0, dc.y).normalized() if dc.length() > 0.05 else Vector3.FORWARD
				var launch_v := car_vel * 1.25 + away * 3.8 + Vector3(0.0, clampf(car_spd * 0.44, 4.4, 13.5), 0.0)
				_trigger_npc_fall(p, launch_v, true)

		# 2. High-speed close car scare -> jump/flee away from danger!
		if int(p.state) in [0, 2, 3] and car_spd > 13.0 and nd.position.distance_squared_to(car_pos) < 81.0:
			p.state = 4
			p.threat_pos = car_pos
			p.panic_t = 3.2
			if is_instance_valid(p.phone): (p.phone as Node3D).visible = false

		# 3. On-Foot Walk-Over Tripping & Falling
		if int(p.state) in [0, 2, 3] and on_foot and float(p.hit_cd) <= 0.0 and w_spd > 1.3:
			var dw := Vector2(nd.position.x - walker_pos.x, nd.position.z - walker_pos.z)
			if dw.length() < 0.72 and absf(nd.position.y - walker_pos.y) < 1.5:
				var push_d := Vector3(dw.x, 0.0, dw.y).normalized() if dw.length() > 0.04 else Vector3(walker_vel.x, 0.0, walker_vel.z).normalized()
				_trigger_npc_fall(p, push_d * clampf(w_spd * 0.75, 2.2, 5.2) + Vector3(0.0, 1.8, 0.0), false)

		# 4. RAGDOLL / FALLEN Physics & Recovery
		if int(p.state) == 1:
			var rv: Vector3 = p.rag_vel
			rv.y -= 9.81 * delta
			nd.position += rv * delta
			var cur_g := _ground_y(nd.position, float(p.podium_y))
			if nd.position.y <= cur_g + 0.16:
				nd.position.y = cur_g + 0.16
				if rv.y < -1.8:
					rv.y = -rv.y * 0.32; rv.x *= 0.55; rv.z *= 0.55
				else:
					rv = Vector3(rv.x * maxf(0.0, 1.0 - delta * 6.5), 0.0, rv.z * maxf(0.0, 1.0 - delta * 6.5))
					p.rag_spin = Vector3.ZERO
					nd.rotation.x = lerpf(nd.rotation.x, PI * 0.46, clampf(delta * 10.0, 0.0, 1.0))
			else:
				nd.rotation += (p.rag_spin as Vector3) * delta
			p.rag_vel = rv
			p.down_t = float(p.down_t) - delta
			if float(p.down_t) <= 0.0 and Vector2(rv.x, rv.z).length() < 0.45:
				p.state = 0
				nd.rotation = Vector3(0.0, nd.rotation.y, 0.0)
				nd.position.y = cur_g + 0.06
				for lm in ["arm_l", "arm_r", "elbow_l", "elbow_r", "leg_l", "leg_r", "knee_l", "knee_r"]:
					(p[lm] as Node3D).rotation = Vector3.ZERO
				HumanMeshBuilderScript.pose_skeleton(p.rig, "idle", 0.0)
			continue

		var d_view := nd.global_position.distance_to(viewer_pos)
		if d_view > 125.0:
			continue

		# 5. DUCK FOR COVER (brief crouch shielding head, then PANIC_FLEE!)
		if int(p.state) == 5:
			p.duck_t = float(p.duck_t) - delta
			p.leg_l.rotation.x = lerpf(p.leg_l.rotation.x, -0.85, delta * 10.0)
			p.leg_r.rotation.x = lerpf(p.leg_r.rotation.x, -0.85, delta * 10.0)
			p.knee_l.rotation.x = lerpf(p.knee_l.rotation.x, 1.25, delta * 10.0)
			p.knee_r.rotation.x = lerpf(p.knee_r.rotation.x, 1.25, delta * 10.0)
			p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, -2.15, delta * 10.0)
			p.arm_r.rotation.x = lerpf(p.arm_r.rotation.x, -2.15, delta * 10.0)
			p.elbow_l.rotation.x = -1.25; p.elbow_r.rotation.x = -1.25
			nd.position.y = floor_y - 0.14
			if float(p.duck_t) <= 0.0:
				nd.position.y = floor_y + 0.06
				p.state = 4
			continue

		# 6. PANIC FLEE (arms raised high, fast sprint directly away from threat!)
		if int(p.state) == 4:
			p.panic_t = float(p.panic_t) - delta
			var away := Vector2(nd.position.x - (p.threat_pos as Vector3).x, nd.position.z - (p.threat_pos as Vector3).z)
			if away.length_squared() < 0.1: away = Vector2(1.0, 0.0)
			away = away.normalized()
			var flee_spd := float(p.spd) * 2.15
			nd.position.x += away.x * flee_spd * delta
			nd.position.z += away.y * flee_spd * delta
			nd.position.y = floor_y + 0.06
			nd.rotation.y = lerp_angle(nd.rotation.y, atan2(away.x, away.y), clampf(delta * 10.0, 0.0, 1.0))
			p.phase = float(p.phase) + delta * flee_spd * 5.2
			var fs := sin(float(p.phase))
			p.leg_l.rotation.x = fs * 0.92; p.leg_r.rotation.x = -fs * 0.92
			p.knee_l.rotation.x = maxf(0.0, -fs * 1.05); p.knee_r.rotation.x = maxf(0.0, fs * 1.05)
			p.arm_l.rotation.x = -2.4 + fs * 0.25; p.arm_r.rotation.x = -2.4 - fs * 0.25
			p.elbow_l.rotation.x = -0.35; p.elbow_r.rotation.x = -0.35
			if float(p.panic_t) <= 0.0:
				p.state = 0
				p.arm_l.rotation.x = 0.0; p.arm_r.rotation.x = 0.0
			continue

		# 7. IDLE CHAT (expressive face-to-face talking gesture!)
		if int(p.state) == 2:
			p.pause_t = float(p.pause_t) - delta
			p.phase = float(p.phase) + delta * 3.1
			var nod := sin(float(p.phase) * 0.9) * 0.08
			if is_instance_valid(p.head): (p.head as Node3D).rotation.x = nod
			p.leg_l.rotation.x = move_toward(p.leg_l.rotation.x, 0.0, delta * 6.0)
			p.leg_r.rotation.x = move_toward(p.leg_r.rotation.x, 0.0, delta * 6.0)
			p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, -0.45 + sin(float(p.phase)) * 0.24, delta * 6.0)
			p.arm_r.rotation.x = lerpf(p.arm_r.rotation.x, -0.35 + cos(float(p.phase) * 1.3) * 0.22, delta * 6.0)
			p.elbow_l.rotation.x = -0.95; p.elbow_r.rotation.x = -0.85
			if float(p.pause_t) <= 0.0:
				p.state = 0
				p.behavior_cd = randf_range(8.0, 18.0)
				if is_instance_valid(p.head): (p.head as Node3D).rotation.x = 0.0
			continue

		# 8. PHONE CHECK (stops & scrolls glowing smartphone!)
		if int(p.state) == 3:
			p.pause_t = float(p.pause_t) - delta
			p.phase = float(p.phase) + delta * 2.2
			p.leg_l.rotation.x = move_toward(p.leg_l.rotation.x, 0.0, delta * 6.0)
			p.leg_r.rotation.x = move_toward(p.leg_r.rotation.x, 0.0, delta * 6.0)
			p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, -0.78, delta * 7.0)
			p.elbow_l.rotation.x = -1.02
			p.arm_r.rotation.x = lerpf(p.arm_r.rotation.x, -0.70 + sin(float(p.phase) * 3.0) * 0.05, delta * 7.0)
			p.elbow_r.rotation.x = -1.10
			if is_instance_valid(p.head): (p.head as Node3D).rotation.x = 0.26
			if is_instance_valid(p.phone): (p.phone as Node3D).visible = true
			if float(p.pause_t) <= 0.0:
				p.state = 0
				p.behavior_cd = randf_range(10.0, 22.0)
				if is_instance_valid(p.phone): (p.phone as Node3D).visible = false
				if is_instance_valid(p.head): (p.head as Node3D).rotation.x = 0.0
			continue

		# 9. Natural Idle Pause (after dialogue)
		if float(p.pause_t) > 0.0:
			p.pause_t = float(p.pause_t) - delta
			p.leg_l.rotation.x = move_toward(p.leg_l.rotation.x, 0.0, delta * 6.0)
			p.leg_r.rotation.x = move_toward(p.leg_r.rotation.x, 0.0, delta * 6.0)
			p.arm_l.rotation.x = move_toward(p.arm_l.rotation.x, 0.0, delta * 6.0)
			p.arm_r.rotation.x = move_toward(p.arm_r.rotation.x, 0.0, delta * 6.0)
			HumanMeshBuilderScript.pose_skeleton(p.rig, "idle", 0.0)
			continue

		# Periodically check phone briefly while walking along Midtown sidewalks
		p.behavior_cd = float(p.behavior_cd) - delta
		if float(p.behavior_cd) <= 0.0 and not bool(p.is_kid):
			p.state = 3
			p.pause_t = randf_range(3.5, 6.5)
			continue

		# 10. Normal Sidewalk Lane Walking
		var wps: Array = (park_pts if bool(p.is_kid) and not park_pts.is_empty() else (society_loop if bool(p.is_soc) and not society_loop.is_empty() else waypoints))
		if wps.is_empty():
			continue
		var cur_p := nd.position
		var wpi := clampi(int(p.wp_idx), 0, wps.size() - 1)
		var tgt: Vector3 = wps[wpi]
		var delta_v := Vector2(tgt.x - cur_p.x, tgt.z - cur_p.z)
		if delta_v.length() < 2.2:
			p.wp_idx = (wpi + int(p.dir_sign) + wps.size()) % wps.size()
			tgt = wps[int(p.wp_idx)]
			delta_v = Vector2(tgt.x - cur_p.x, tgt.z - cur_p.z)

		var d_car := Vector2(cur_p.x - car_pos.x, cur_p.z - car_pos.z)
		if d_car.length() < 3.6 and d_car.length() > 0.05 and car_spd > 0.8 and car_spd < 13.0:
			delta_v += d_car.normalized() * 3.6

		if delta_v.length_squared() > 0.001:
			var dir2 := delta_v.normalized()
			var step_spd := float(p.spd)
			cur_p.x += dir2.x * step_spd * delta
			cur_p.z += dir2.y * step_spd * delta
			cur_p.y = floor_y + 0.06
			nd.position = cur_p
			nd.rotation.y = lerp_angle(nd.rotation.y, atan2(dir2.x, dir2.y), clampf(delta * 8.0, 0.0, 1.0))

			if d_view < 80.0:
				p.phase = float(p.phase) + delta * step_spd * (4.6 if bool(p.is_kid) else 3.8)
				var s := sin(float(p.phase))
				var amp := 0.72 if bool(p.is_kid) else 0.56
				p.leg_l.rotation.x = s * amp; p.leg_r.rotation.x = -s * amp
				p.knee_l.rotation.x = maxf(0.0, -s * amp * 0.85); p.knee_r.rotation.x = maxf(0.0, s * amp * 0.85)
				p.arm_l.rotation.x = -s * amp * 0.68; p.arm_r.rotation.x = s * amp * 0.68
				p.elbow_l.rotation.x = -0.22 - maxf(0.0, -s * amp * 0.35)
				p.elbow_r.rotation.x = -0.22 - maxf(0.0, s * amp * 0.35)
				HumanMeshBuilderScript.pose_skeleton(p.rig, "walk", step_spd)


func get_nearest_npc(pos: Vector3, max_dist: float = 3.2) -> Dictionary:
	var best := {}
	var best_d := max_dist
	for i in mini(npcs.size(), _max_active):
		var nd: Node3D = npcs[i].node
		if is_instance_valid(nd) and nd.visible and int(npcs[i].state) in [0, 2, 3]:
			var d := pos.distance_to(nd.global_position)
			if d < best_d:
				best_d = d
				best = npcs[i]
	return best


func talk_to_nearest_npc(pos: Vector3) -> String:
	var npc := get_nearest_npc(pos, 3.4)
	if npc.is_empty():
		return ""
	if int(npc.state) == 4 or int(npc.state) == 5:
		return "%s: \"%s\"" % [str(npc.name), PANIC_LINES[randi() % PANIC_LINES.size()]]
	npc.state = 0
	if is_instance_valid(npc.phone): (npc.phone as Node3D).visible = false
	npc.pause_t = 3.6
	var nd: Node3D = npc.node
	var look_v := pos - nd.global_position
	nd.rotation.y = atan2(look_v.x, look_v.z)
	var line: String = DIALOGUE_LINES[absi(hash(npc.name)) % DIALOGUE_LINES.size()]
	return "%s: \"%s\"" % [str(npc.name), line]
