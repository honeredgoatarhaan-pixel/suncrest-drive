extends Node3D
class_name BlenderCityBuilder

# Loads the assembled LowPoly_City_01Ready two-island city GLB + manifest:
#   - West Island: 133 houses, beach, hot air balloons, farm, basketball courts, parks, coastal highway
#   - Red Golden-Gate Suspension Bridge linking West & East islands
#   - East Island: Downtown skyscrapers, apartments, business centers, bank, police, hospitals, schools,
#     hotels, cafes, shops, gas stations, factory, and National Stadium!
# Adds a seamless Outer Ring Causeway + North Harbor Bridge + South Coastal Bypass so there are ZERO DEAD ENDS!
# Every single building door, outdoor seat (bench/armchair/gaming chair/patio), mailbox, crate, gas pump,
# basketball court, and hot air balloon is 100% functional!

const CITY_GLB := "res://assets/models/lowpoly_city.glb"
const MANIFEST_PATH := "res://assets/osm_data/lowpoly_city_manifest.json"

var map_id: String = "manhattan"
var map_display_name: String = "Suncrest Twin Islands"
var spawn_pos: Vector3 = Vector3(0.0, 0.9, 0.0)
var spawn_yaw: float = -PI * 0.5
var half_x: float = 520.0
var half_z: float = 340.0

var road_waypoints: Array[Vector3] = []
var sidewalk_waypoints: Array[Vector3] = []
var avenue_xs: Array[float] = []
var street_zs: Array[float] = []
var broadway_pts: Array = []
var shoreline_poly: Array = []
var parks: Array = []
var road_names: Array = []
var roads: Array = []
var waters: Array = []
var hills: Array = []
var beach: Array = []
var bridge: Dictionary = {}
var ring_road_pts: Array = []
var buildings: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var benches: Array[Dictionary] = []
var props: Array[Dictionary] = []
var banks: Array[Dictionary] = []
var police_stations: Array[Dictionary] = []
var safehouse_pos: Vector3 = Vector3.ZERO
var landmarks: Array[Dictionary] = []
var bryant_park: Dictionary = {}

var _city_mesh: Node3D = null
var _static_body: StaticBody3D = null
var _door_labels: Array[Dictionary] = []
var _water_mats: Array[ShaderMaterial] = []
var _loaded: bool = false
var _door_pulse_t: float = 0.0
var _door_glow_mats: Array[StandardMaterial3D] = []


func _std(col: Color, rough: float = 0.72, met: float = 0.0, em_c: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em_c; m.emission_energy_multiplier = em_e
	return m


func _make_water_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 deep_c : source_color = vec3(0.03, 0.22, 0.42);
uniform vec3 shallow_c : source_color = vec3(0.09, 0.44, 0.64);
uniform vec3 sky_top : source_color = vec3(0.24, 0.58, 0.90);
uniform vec3 sky_hor : source_color = vec3(0.76, 0.89, 0.99);
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 V = normalize(VIEW);
	vec2 wp = world_pos.xz;
	float w1 = sin(wp.x * 0.20 + TIME * 1.3) * cos(wp.y * 0.18 - TIME * 1.0);
	float w2 = sin((wp.x * 0.48 - wp.y * 0.42) + TIME * 2.0) * 0.45;
	float rip = (w1 + w2) * 0.045;
	vec3 N = normalize(NORMAL + vec3(rip, 0.0, rip));
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 3.0);
	float glint = pow(max(dot(R, normalize(vec3(-0.35, 0.68, 0.64))), 0.0), 64.0);
	vec3 sky_c = mix(sky_hor, sky_top, clamp(R.y * 1.2 + 0.1, 0.0, 1.0));
	vec3 base_w = mix(deep_c, shallow_c, clamp(0.5 + 0.5 * w1, 0.0, 1.0));
	ALBEDO = mix(base_w, sky_c, clamp(fres * 0.65 + 0.12, 0.0, 0.82)) + vec3(1.0, 0.96, 0.88) * glint * 0.75;
	EMISSION = base_w * 0.16;
	ROUGHNESS = 0.08; METALLIC = 0.22; SPECULAR = 0.9;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	_water_mats.append(m)
	return m


func sync_weather(weather_idx: int) -> void:
	var tops := [Color(0.38, 0.26, 0.46), Color(0.24, 0.58, 0.90), Color(0.26, 0.31, 0.38)]
	var hors := [Color(0.98, 0.56, 0.28), Color(0.76, 0.89, 0.99), Color(0.46, 0.52, 0.58)]
	var wi := clampi(weather_idx, 0, 2)
	for wm in _water_mats:
		wm.set_shader_parameter("sky_top", tops[wi])
		wm.set_shader_parameter("sky_hor", hors[wi])


func _box(parent: Node3D, sb: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, yaw: float = 0.0, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide and sb:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs; cs.position = pos; cs.rotation.y = yaw; sb.add_child(cs)
	return mi


func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, segs: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func build_manhattan() -> bool:
	if _loaded:
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT
		if _static_body:
			_static_body.collision_layer = 1
		return true

	for c in get_children():
		c.queue_free()
	road_waypoints.clear(); sidewalk_waypoints.clear()
	avenue_xs.clear(); street_zs.clear(); broadway_pts.clear()
	shoreline_poly.clear(); parks.clear(); road_names.clear()
	roads.clear(); waters.clear(); hills.clear(); beach.clear()
	ring_road_pts.clear()
	buildings.clear(); doors.clear(); benches.clear(); props.clear()
	banks.clear(); police_stations.clear(); landmarks.clear()
	_door_labels.clear(); _water_mats.clear(); _door_glow_mats.clear()

	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("BlenderCityBuilder: missing manifest " + MANIFEST_PATH)
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not (data is Dictionary):
		push_warning("BlenderCityBuilder: invalid manifest JSON")
		return false

	map_display_name = str(data.get("name", "Suncrest Twin Islands"))
	half_x = 540.0
	half_z = 310.0
	roads = data.get("roads", [])
	waters = data.get("waters", [])
	parks = data.get("parks", [])
	hills = data.get("hills", [])
	beach = data.get("beach", [])
	bridge = data.get("bridge", {})

	_static_body = StaticBody3D.new()
	_static_body.name = "LowPolyCityColliders"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 3
	add_child(_static_body)

	# 1. Load the clean single-palette LowPoly_City_01Ready.glb AND wire SOLID colliders for EVERY solid object!
	if ResourceLoader.exists(CITY_GLB):
		var sc := load(CITY_GLB) as PackedScene
		if sc:
			_city_mesh = sc.instantiate() as Node3D
			_city_mesh.name = "LowPolyCityGLB"
			add_child(_city_mesh)
			var col_added := 0
			for mi in _city_mesh.find_children("*", "MeshInstance3D", true, false):
				var mn := mi as MeshInstance3D
				mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var nm := mn.name.to_lower()
				if mn.get_parent() and mn.get_parent() != _city_mesh:
					var pn := mn.get_parent().name.to_lower()
					if nm == "mesh" or nm.begins_with("cube") or nm.begins_with("plane") or nm.begins_with("cylinder"):
						nm = pn
				# Skip flat walkable surfaces / ocean / floating balloons from blocking movement!
				var is_walkable := false
				for skip_k in ["road_", "water_", "land.", "sand_", "park_", "parking_area", "basketballcourt", "airballoon", "factoryenterence"]:
					if skip_k in nm:
						is_walkable = true; break
				if nm == "land":
					is_walkable = true
				# Smart draw-distance culling for ultra-smooth FPS on mobile & PC!
				if "streetsign" in nm or "fence_" in nm or "barrel_" in nm or "cratebox" in nm or "bench_" in nm or "mailbox" in nm or "timber" in nm or "logs" in nm:
					mn.visibility_range_end = 155.0
				elif "tree" in nm or "car_" in nm or "jeep_" in nm or "truck" in nm or "props_" in nm or "plants" in nm:
					mn.visibility_range_end = 240.0
				if is_walkable or not mn.mesh:
					continue
				# Real trimesh collider for hills (landscape) & Red Bridge (deck + towers + rails)!
				if "landscape" in nm or "bridge_" in nm:
					var tri := mn.mesh.create_trimesh_shape()
					if tri:
						var tcs := CollisionShape3D.new(); tcs.shape = tri
						tcs.transform = global_transform.affine_inverse() * mn.global_transform
						_static_body.add_child(tcs); col_added += 1
				# Trees: tight solid trunk cylinder so leaves don't block the road but trunks ALWAYS stop cars!
				elif "tree" in nm:
					var cy := CollisionShape3D.new(); var cs_cyl := CylinderShape3D.new()
					cs_cyl.radius = 0.55; cs_cyl.height = 5.5
					cy.shape = cs_cyl
					var pos_l := global_transform.affine_inverse() * mn.global_position
					cy.position = Vector3(pos_l.x, 2.75, pos_l.z)
					_static_body.add_child(cy); col_added += 1
				# Parked cars, jeeps, trucks, fences, walls, gates, crates, barrels, benches, signs, factory props!
				elif any_solid_match(nm):
					var ab := mn.get_aabb()
					var sz := ab.size * mn.global_transform.basis.get_scale().abs()
					if sz.x > 0.35 and sz.z > 0.35 and sz.y > 0.35 and sz.x < 65.0 and sz.z < 65.0:
						var bcs := CollisionShape3D.new(); var bs := BoxShape3D.new()
						bs.size = Vector3(clampf(sz.x * 0.92, 0.4, 58.0), clampf(sz.y, 0.8, 36.0), clampf(sz.z * 0.92, 0.4, 58.0))
						bcs.shape = bs
						var ctr_w := mn.global_transform * ab.get_center()
						var ctr_l := global_transform.affine_inverse() * ctr_w
						bcs.position = ctr_l
						bcs.rotation.y = mn.global_rotation.y
						_static_body.add_child(bcs); col_added += 1
			print("SOLID_COLLIDERS_BUILT=%d" % col_added)

	# 2. Surrounding deep-blue ocean plane + rock-solid flat driving deck covering BOTH islands & bridge!
	var m_water := _make_water_mat()
	var ocean := MeshInstance3D.new()
	var opm := PlaneMesh.new(); opm.size = Vector2(3000.0, 3000.0)
	ocean.mesh = opm; ocean.material_override = m_water; ocean.position = Vector3(0.0, -1.35, 0.0)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)

	# Seamless flat ground collider so cars drive smoothly across every road, park, beach, and bridge!
	var g_cs := CollisionShape3D.new()
	var g_bs := BoxShape3D.new(); g_bs.size = Vector3(half_x * 2.55, 2.0, half_z * 2.55)
	g_cs.shape = g_bs; g_cs.position = Vector3(0.0, -0.96, 0.0)
	_static_body.add_child(g_cs)

	# 3. ZERO-DEAD-END Outer Ring Causeway Loop strictly OUTSIDE ROAD_BOUNDS (zero Z-fighting!)
	var p_nw := Vector2(-512.0, -278.0)
	var p_nb_w := Vector2(-72.0, -278.0)
	var p_nb_e := Vector2(28.0, -278.0)
	var p_ne := Vector2(512.0, -278.0)
	var p_se := Vector2(512.0, 282.0)
	var p_sb_e := Vector2(28.0, 282.0)
	var p_sb_w := Vector2(-72.0, 282.0)
	var p_sw := Vector2(-512.0, 282.0)
	ring_road_pts = [p_nw, p_nb_w, p_nb_e, p_ne, p_se, p_sb_e, p_sb_w, p_sw, p_nw]
	_build_zero_dead_end_ring(ring_road_pts)

	# 4. Solid low coastal safety walls just outside the Ring Highway so nobody drives off the map!
	var min_x := p_nw.x - 16.0; var max_x := p_ne.x + 16.0
	var min_z := p_nw.y - 16.0; var max_z := p_sw.y + 16.0
	for wdef in [
		[Vector3(0.5 * (min_x + max_x), 4.0, min_z), Vector3(max_x - min_x + 20.0, 12.0, 4.0)],
		[Vector3(0.5 * (min_x + max_x), 4.0, max_z), Vector3(max_x - min_x + 20.0, 12.0, 4.0)],
		[Vector3(min_x, 4.0, 0.5 * (min_z + max_z)), Vector3(4.0, 12.0, max_z - min_z + 20.0)],
		[Vector3(max_x, 4.0, 0.5 * (min_z + max_z)), Vector3(4.0, 12.0, max_z - min_z + 20.0)],
	]:
		_box(self, _static_body, wdef[0], wdef[1], _std(Color(0.2, 0.2, 0.2)), 0.0, true).visible = false

	# 5. Color-coded functional door portals + solid colliders for EVERY SINGLE building!
	var m_frame := _std(Color(0.14, 0.16, 0.20), 0.35, 0.80)
	var m_glass_d := _std(Color(0.22, 0.48, 0.66, 0.68), 0.08, 0.45)
	m_glass_d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var kind_colors := {
		"house": Color(0.32, 0.92, 0.54),
		"apartment": Color(0.24, 0.84, 1.0),
		"office": Color(0.36, 0.66, 1.0),
		"bank": Color(1.0, 0.84, 0.16),
		"police": Color(0.20, 0.48, 1.0),
		"hospital": Color(1.0, 0.32, 0.34),
		"school": Color(1.0, 0.72, 0.22),
		"hotel": Color(1.0, 0.62, 0.18),
		"cafe": Color(0.98, 0.52, 0.40),
		"shop": Color(0.36, 0.96, 0.76),
		"factory": Color(0.96, 0.58, 0.16),
		"stadium": Color(1.0, 0.88, 0.24),
		"gasstation": Color(0.24, 0.90, 0.86),
	}
	var glow_cache := {}
	for k in kind_colors.keys():
		var gm := _std(kind_colors[k], 0.2, 0.0, kind_colors[k], 1.75)
		glow_cache[k] = gm
		_door_glow_mats.append(gm)

	var door_root := Node3D.new(); door_root.name = "CityDoors"; add_child(door_root)
	var b_list: Array = data.get("buildings", [])
	for i in b_list.size():
		var b: Dictionary = b_list[i]
		var bx := float(b.get("cx", 0.0))
		var bz := float(b.get("cz", 0.0))
		var bw := maxf(4.0, float(b.get("w", 12.0)))
		var bd := maxf(4.0, float(b.get("d", 12.0)))
		var bh := maxf(4.0, float(b.get("height_m", 10.0)))
		var fl := int(b.get("floors", 1))
		var kind := str(b.get("kind", "house"))
		var bname := str(b.get("name", "Building"))

		# Inset collider so walkways & doors stay wide open!
		var col_cs := CollisionShape3D.new()
		var col_bs := BoxShape3D.new()
		col_bs.size = Vector3(maxf(2.5, bw - 1.1), bh, maxf(2.5, bd - 1.1))
		col_cs.shape = col_bs; col_cs.position = Vector3(bx, bh * 0.5, bz)
		_static_body.add_child(col_cs)

		var dpos_raw: Array = b.get("door_pos", [bx, bz + bd * 0.5 + 0.8])
		var dpos := Vector3(float(dpos_raw[0]), 0.08, float(dpos_raw[1]))
		var dyaw := float(b.get("door_yaw", 0.0))
		var pnode := Node3D.new(); pnode.position = dpos; pnode.rotation.y = dyaw; door_root.add_child(pnode)
		var gm: StandardMaterial3D = glow_cache.get(kind, glow_cache["house"])
		_box(pnode, null, Vector3(-1.1, 1.3, 0.0), Vector3(0.18, 2.6, 0.30), m_frame, 0.0, false)
		_box(pnode, null, Vector3( 1.1, 1.3, 0.0), Vector3(0.18, 2.6, 0.30), m_frame, 0.0, false)
		_box(pnode, null, Vector3(0.0, 2.65, 0.22), Vector3(2.8, 0.18, 1.0), m_frame, 0.0, false)
		_box(pnode, null, Vector3(0.0, 2.58, 0.68), Vector3(2.6, 0.10, 0.08), gm, 0.0, false)
		_box(pnode, null, Vector3(0.0, 1.25, -0.04), Vector3(2.0, 2.4, 0.06), m_glass_d, 0.0, false)
		_box(pnode, null, Vector3(0.0, 0.03, 0.72), Vector3(2.2, 0.04, 1.05), gm, 0.0, false)

		var lbl := Label3D.new()
		lbl.text = "%s\n%dF · [E]" % [bname.to_upper(), fl]
		lbl.font_size = 22; lbl.pixel_size = 0.0085
		lbl.modulate = Color(0.96, 0.98, 1.0); lbl.outline_size = 6
		lbl.position = Vector3(0.0, 3.35, 0.45)
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.visible = false
		pnode.add_child(lbl)

		var entry := {
			"id": str(b.get("id", "lp_%d" % i)),
			"name": bname, "kind": kind,
			"cx": bx, "cz": bz, "w": bw, "d": bd, "height_m": bh, "floors": fl,
			"door_pos": dpos, "door_yaw": dyaw, "label_node": lbl,
		}
		buildings.append(entry)
		doors.append(entry)
		_door_labels.append({"lbl": lbl, "pos": dpos})

	# 6. Every single outdoor seat (bench, armchair, gaming chair, patio chair) & interactive prop!
	for bn in data.get("benches", []):
		var sp_r: Array = bn.get("seat_pos", [0.0, 0.5, 0.0])
		benches.append({
			"seat_pos": Vector3(float(sp_r[0]), float(sp_r[1]), float(sp_r[2])),
			"seat_yaw": float(bn.get("seat_yaw", 0.0)),
			"kind": str(bn.get("kind", "bench")),
			"label": str(bn.get("label", "Bench")),
		})
	for pr in data.get("props", []):
		var pp_r: Array = pr.get("pos", [0.0, 0.0, 0.0])
		var pk := str(pr.get("kind", "crate"))
		var p_prompt := "[E] Interact"
		match pk:
			"mailbox": p_prompt = "[E] Check Mail (+$250)"
			"crate": p_prompt = "[E] Supply Crate (+$150)"
			"gas": p_prompt = "[E] Refuel & Repair (NOS + HP)"
			"court": p_prompt = "[E] Shoot Hoops (+100 PTS)"
			"balloon": p_prompt = "[E] Hot Air Balloon View"
		props.append({
			"kind": pk,
			"pos": Vector3(float(pp_r[0]), float(pp_r[1]), float(pp_r[2])),
			"label": str(pr.get("label", "Prop")),
			"prompt": p_prompt,
			"cd": 0.0,
		})

	for wp in data.get("road_waypoints", []):
		road_waypoints.append(Vector3(float(wp[0]), 0.08, float(wp[1])))
	for rpt in ring_road_pts:
		road_waypoints.append(Vector3(rpt.x, 0.08, rpt.y))

	for bd in data.get("banks", []):
		var bp_r: Array = bd.get("pos", [0.0, 0.0])
		banks.append({"id": str(bd.get("id", "lp_bank")), "name": str(bd.get("name", "City Reserve Bank")), "pos": Vector3(float(bp_r[0]), 0.3, float(bp_r[1])), "payout": int(bd.get("payout", 55000))})
	for pd in data.get("police_stations", []):
		var pp_r: Array = pd.get("pos", [0.0, 0.0])
		police_stations.append({"name": str(pd.get("name", "Police Station")), "pos": Vector3(float(pp_r[0]), 0.2, float(pp_r[1]))})
	var sh_r: Array = data.get("safehouse_pos", [0.0, 0.0])
	safehouse_pos = Vector3(float(sh_r[0]), 0.3, float(sh_r[1]))
	for lm in data.get("landmarks", []):
		var lp_r: Array = lm.get("pos", [0.0, 0.0])
		var lc_r: Array = lm.get("color", [0.24, 0.84, 1.0])
		landmarks.append({"name": str(lm.get("name", "Landmark")), "pos": Vector3(float(lp_r[0]), 0.0, float(lp_r[1])), "color": Color(float(lc_r[0]), float(lc_r[1]), float(lc_r[2]))})

	# Spawn cleanly in the open RIGHT asphalt lane of the wide East Downtown boulevard facing WEST toward the Red Bridge!
	spawn_pos = Vector3(64.0, 1.05, -39.2)
	spawn_yaw = PI * 0.5
	_loaded = true
	print("LOWPOLY_CITY_READY: buildings=%d doors=%d seats=%d props=%d roads=%d banks=%d" % [buildings.size(), doors.size(), benches.size(), props.size(), roads.size(), banks.size()])
	return true


func any_solid_match(nm: String) -> bool:
	for k in ["car_", "jeep_", "truck", "fence_", "wall", "gate_", "cratebox", "barrel_", "bench_", "streetsign", "factorystructure", "farmstractures", "armchairs", "gamingchair", "table.chair", "mailbox", "timber", "logs", "cart_", "tractor", "lawn_mower"]:
		if k in nm:
			return true
	return false


func _build_zero_dead_end_ring(pts: Array) -> void:
	var m_asph := _std(Color(0.16, 0.17, 0.20), 0.82)
	var m_line_y := _std(Color(0.95, 0.78, 0.22), 0.55)
	var m_curb := _std(Color(0.56, 0.58, 0.62), 0.84)
	var m_pier := _std(Color(0.42, 0.44, 0.48), 0.86)
	var m_rail := _std(Color(0.84, 0.22, 0.20), 0.48, 0.42) # Matching Red Suspension accents!
	var m_lamp := _std(Color(1.0, 0.92, 0.72), 0.2, 0.0, Color(1.0, 0.88, 0.64), 2.0)

	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := b - a
		var slen := seg.length()
		if slen < 1.0:
			continue
		var mid := (a + b) * 0.5
		var yaw := atan2(seg.x, seg.y)
		var perp := Vector2(cos(yaw), -sin(yaw))
		# Solid elevated causeway road deck (zero dead ends — loops BOTH islands completely!)
		_box(self, _static_body, Vector3(mid.x, -0.02, mid.y), Vector3(16.0, 0.24, slen + 12.0), m_asph, yaw, true)
		_box(self, null, Vector3(mid.x, 0.11, mid.y), Vector3(0.28, 0.02, slen + 10.0), m_line_y, yaw, false)
		for side in [-1.0, 1.0]:
			var off: Vector2 = perp * (8.4 * float(side))
			_box(self, _static_body, Vector3(mid.x + off.x, 0.45, mid.y + off.y), Vector3(0.9, 1.1, slen + 10.0), m_curb, yaw, true)
			_box(self, null, Vector3(mid.x + off.x, 1.05, mid.y + off.y), Vector3(0.25, 0.22, slen + 10.0), m_rail, yaw, false)
		# Support piers & street lamps along causeway segments
		var n_piers := maxi(1, int(slen / 85.0))
		for pi in range(n_piers + 1):
			var t := float(pi) / float(n_piers)
			var pp := a.lerp(b, t)
			_cyl(self, Vector3(pp.x, -2.0, pp.y), 1.8, 2.2, 4.0, 8, m_pier)
			_cyl(self, Vector3(pp.x + perp.x * 8.4, 3.2, pp.y + perp.y * 8.4), 0.10, 0.14, 6.2, 6, m_pier)
			_box(self, null, Vector3(pp.x + perp.x * 7.8, 6.3, pp.y + perp.y * 7.8), Vector3(1.1, 0.16, 0.4), m_lamp, yaw, false)


func hide_city() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	if _static_body:
		_static_body.collision_layer = 0


func update_viewer_pos(pos: Vector3, delta: float) -> void:
	if not visible:
		return
	_door_pulse_t += delta
	var pulse := 1.40 + 0.55 * sin(_door_pulse_t * 2.8)
	for gm in _door_glow_mats:
		gm.emission_energy_multiplier = pulse
	for dl in _door_labels:
		var lbl: Label3D = dl.lbl
		if is_instance_valid(lbl):
			lbl.visible = pos.distance_squared_to(dl.pos) < 400.0
	for pr in props:
		if float(pr.cd) > 0.0:
			pr.cd = maxf(0.0, float(pr.cd) - delta)


func get_nearest_door(pos: Vector3, max_dist: float = 4.4) -> Dictionary:
	var best := {}
	var bd := max_dist
	for d in doors:
		var dist := pos.distance_to(d.door_pos)
		if dist < bd:
			bd = dist
			best = d
	return best


func get_nearest_bench(pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	var best := {}
	var bd := max_dist
	for bn in benches:
		var dist := pos.distance_to(bn.seat_pos)
		if dist < bd:
			bd = dist
			best = bn
	return best


func get_nearest_prop(pos: Vector3, max_dist: float = 3.8) -> Dictionary:
	var best := {}
	var bd := max_dist
	for pr in props:
		if float(pr.cd) > 0.0:
			continue
		var dist := pos.distance_to(pr.pos)
		if dist < bd:
			bd = dist
			best = pr
	return best


func trigger_prop(pr: Dictionary, walker: Node3D) -> void:
	var kind := str(pr.get("kind", ""))
	var ppos: Vector3 = pr.get("pos", Vector3.ZERO)
	var hud = get_tree().get_first_node_in_group("hud")
	var acts = get_tree().get_first_node_in_group("action_systems")
	var wm = get_tree().get_first_node_in_group("world_manager")
	pr.cd = 6.0
	match kind:
		"mailbox":
			if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("reach", ppos)
			_spawn_pop_prop(ppos + Vector3(0, 1.1, 0), Vector3(0.42, 0.04, 0.28), Color(0.98, 0.96, 0.88), Vector3(0, 3.6, 0), true)
			_spawn_burst(ppos + Vector3(0, 1.2, 0), Color(1.0, 0.84, 0.22), 18)
			if acts: acts.cash += 250; acts.stats_changed.emit()
			if hud and hud.has_method("show_toast"): hud.show_toast("+$250", 1.8)
		"crate":
			if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("crouch_loot", ppos)
			for ci in 3:
				_spawn_pop_prop(ppos + Vector3(randf_range(-0.3, 0.3), 0.7, randf_range(-0.3, 0.3)), Vector3(0.28, 0.14, 0.16), Color(0.98, 0.80, 0.18), Vector3(randf_range(-1.4, 1.4), 3.4 + ci * 0.4, randf_range(-1.4, 1.4)), true)
			_spawn_burst(ppos + Vector3(0, 0.8, 0), Color(1.0, 0.86, 0.26), 22)
			if acts: acts.cash += 150; acts.health = minf(100.0, float(acts.health) + 15.0); acts.stats_changed.emit()
			if hud and hud.has_method("show_toast"): hud.show_toast("+$150  ·  +15 HP", 1.8)
		"gas":
			if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("reach", ppos)
			_spawn_burst(ppos + Vector3(0, 1.2, 0), Color(0.24, 0.96, 0.72), 28)
			if wm and is_instance_valid(wm.player_car):
				wm.player_car.nitro = 100.0
				if "car_hp" in wm.player_car: wm.player_car.car_hp = 100.0
				_spawn_burst(wm.player_car.global_position + Vector3(0, 1.0, 0), Color(0.32, 0.92, 1.0), 32)
			if acts: acts.health = 100.0; acts.stats_changed.emit()
			if hud and hud.has_method("show_toast"): hud.show_toast("Refueled & Repaired", 1.8)
		"court":
			if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("shoot_hoop", ppos)
			var start_p := (walker.global_position if walker else ppos) + Vector3(0, 1.5, 0)
			_spawn_basketball_arc(start_p, ppos + Vector3(0, 3.3, 0))
			if wm and is_instance_valid(wm.player_car): wm.player_car.total_score += 100
			if hud and hud.has_method("show_toast"): hud.show_toast("Swish! +100", 1.6)
		"balloon":
			if walker and walker.has_method("start_balloon_flight"):
				walker.start_balloon_flight(walker.global_position)
			elif walker:
				walker.global_position += Vector3(0.0, 22.0, 0.0)


func _spawn_burst(pos: Vector3, col: Color, amt: int = 20) -> void:
	var gp := GPUParticles3D.new()
	gp.position = pos; gp.amount = amt; gp.lifetime = 0.75; gp.one_shot = true; gp.explosiveness = 0.92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 65.0
	pm.initial_velocity_min = 2.6; pm.initial_velocity_max = 6.2
	pm.gravity = Vector3(0, -8.0, 0); pm.color = col
	gp.process_material = pm
	var bm := BoxMesh.new(); bm.size = Vector3(0.10, 0.10, 0.10); gp.draw_pass_1 = bm
	gp.material_override = _std(col, 0.2, 0.0, col, 3.2)
	add_child(gp); gp.emitting = true
	get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(gp): gp.queue_free())


func _spawn_pop_prop(start_p: Vector3, sz: Vector3, col: Color, vel: Vector3, spin: bool = false) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = _std(col, 0.35, 0.3, col, 0.6); mi.position = start_p
	add_child(mi)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "position", start_p + vel * 0.45 + Vector3(0, 0.8, 0), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if spin: tw.tween_property(mi, "rotation", Vector3(2.8, 5.2, 1.4), 0.75)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.45)
	tw.chain().tween_callback(func(): if is_instance_valid(mi): mi.queue_free())


func _spawn_basketball_arc(start_p: Vector3, hoop_p: Vector3) -> void:
	var ball := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.19; sm.height = 0.38
	ball.mesh = sm; ball.material_override = _std(Color(0.92, 0.42, 0.10), 0.62); ball.position = start_p
	add_child(ball)
	var mid := (start_p + hoop_p) * 0.5 + Vector3(0, 2.8, 0)
	var tw := create_tween()
	tw.tween_property(ball, "position", mid, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ball, "position", hoop_p, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _spawn_burst(hoop_p, Color(0.28, 0.96, 0.48), 16))
	tw.tween_property(ball, "position", Vector3(hoop_p.x, 0.25, hoop_p.z), 0.52).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): if is_instance_valid(ball): ball.queue_free())
