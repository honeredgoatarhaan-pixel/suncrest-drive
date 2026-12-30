extends Node3D
class_name BlenderCityBuilder

# Loads the aligned, leveled, single-atlas Midtown Manhattan city GLB (extracted from Untitled.blend)
# and upgrades street level with crisp roads, crosswalks, curbs, Bryant Park fountain/trees/benches,
# solid building footprint colliders, perimeter walls, and glowing enterable door portals on EVERY building!

const CITY_GLB := "res://assets/models/manhattan_city.glb"
const MANIFEST_PATH := "res://assets/osm_data/manhattan_city_manifest.json"

var map_id: String = "manhattan"
var map_display_name: String = "New York"
var spawn_pos: Vector3 = Vector3(0.0, 0.9, 20.0)
var spawn_yaw: float = PI
var half_x: float = 380.0
var half_z: float = 380.0

var road_waypoints: Array[Vector3] = []
var sidewalk_waypoints: Array[Vector3] = []
var avenue_xs: Array[float] = []
var street_zs: Array[float] = []
var buildings: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var benches: Array[Dictionary] = []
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


func _load_mm_pbr(name: String, fallback_col: Color, rough: float, met: float = 0.0, uv_scale: Vector3 = Vector3(1, 1, 1)) -> Material:
	var tres_p := "res://assets/materials/mm/%s.tres" % name
	if ResourceLoader.exists(tres_p):
		var res := load(tres_p)
		if res is StandardMaterial3D:
			var dup := (res as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.uv1_scale = uv_scale
			dup.uv1_triplanar = false
			return dup
	# Fallback if raw PNG maps were exported by Material Maker CLI
	var alb_p := "res://assets/materials/mm/%s_albedo.png" % name
	var m := StandardMaterial3D.new()
	m.albedo_color = fallback_col; m.roughness = rough; m.metallic = met
	m.uv1_scale = uv_scale
	if ResourceLoader.exists(alb_p):
		m.albedo_texture = load(alb_p) as Texture2D
		m.albedo_color = Color.WHITE.lerp(fallback_col, 0.25)
	var nrm_p := "res://assets/materials/mm/%s_normal.png" % name
	if ResourceLoader.exists(nrm_p):
		m.normal_enabled = true; m.normal_texture = load(nrm_p) as Texture2D; m.normal_scale = 0.85
	var rgh_p := "res://assets/materials/mm/%s_roughness.png" % name
	if ResourceLoader.exists(rgh_p):
		m.roughness_texture = load(rgh_p) as Texture2D; m.roughness = 1.0
	return m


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
uniform vec3 deep_c : source_color = vec3(0.04, 0.24, 0.36);
uniform vec3 sky_top : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_hor : source_color = vec3(0.76, 0.88, 0.98);
void fragment() {
	vec3 V = normalize(VIEW);
	float rip = sin(UV.x * 46.0 + TIME * 2.1) * cos(UV.y * 46.0 - TIME * 1.6);
	vec3 N = normalize(NORMAL + vec3(rip * 0.06, 0.0, rip * 0.06));
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 2.5);
	float glint = pow(max(dot(R, normalize(vec3(-0.35, 0.68, 0.64))), 0.0), 42.0);
	vec3 sky_c = mix(sky_hor, sky_top, clamp(R.y * 1.15 + 0.15, 0.0, 1.0));
	ALBEDO = mix(deep_c, sky_c, clamp(fres * 0.9 + 0.2, 0.0, 1.0)) + vec3(1.0, 0.95, 0.84) * glint * 1.1;
	EMISSION = sky_c * fres * 0.22;
	ROUGHNESS = 0.03; METALLIC = 0.42; SPECULAR = 1.0;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	_water_mats.append(m)
	return m


func sync_weather(weather_idx: int) -> void:
	var tops := [Color(0.38, 0.26, 0.46), Color(0.24, 0.56, 0.88), Color(0.26, 0.31, 0.38)]
	var hors := [Color(0.98, 0.56, 0.28), Color(0.76, 0.88, 0.98), Color(0.46, 0.52, 0.58)]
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
	avenue_xs.clear(); street_zs.clear()
	buildings.clear(); doors.clear(); benches.clear()
	banks.clear(); police_stations.clear(); landmarks.clear()
	_door_labels.clear(); _water_mats.clear(); _door_glow_mats.clear()

	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("BlenderCityBuilder: missing manifest " + MANIFEST_PATH)
		return false
	var raw := FileAccess.get_file_as_string(MANIFEST_PATH)
	var data = JSON.parse_string(raw)
	if not (data is Dictionary):
		push_warning("BlenderCityBuilder: invalid manifest JSON")
		return false

	half_x = float(data.get("half_x", 360.0))
	half_z = float(data.get("half_z", 360.0))

	_static_body = StaticBody3D.new()
	_static_body.name = "ManhattanColliders"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 3
	add_child(_static_body)

	# 1. Load the aligned, single-atlas Midtown Manhattan GLB!
	if ResourceLoader.exists(CITY_GLB):
		var sc := load(CITY_GLB) as PackedScene
		if sc:
			_city_mesh = sc.instantiate() as Node3D
			_city_mesh.name = "ManhattanGLB"
			for mi in _city_mesh.find_children("*", "MeshInstance3D", true, false):
				var mn := mi as MeshInstance3D
				mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if mn.mesh:
					for si in mn.mesh.get_surface_count():
						var sm := mn.mesh.surface_get_material(si)
						if sm is StandardMaterial3D:
							(sm as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			add_child(_city_mesh)

	# 2. Rock-solid flat street ground collider + Material Maker concrete sidewalk backing!
	var ground_cs := CollisionShape3D.new()
	var gbox := BoxShape3D.new(); gbox.size = Vector3(half_x * 2.15, 2.0, half_z * 2.15)
	ground_cs.shape = gbox; ground_cs.position = Vector3(0.0, -1.0, 0.0)
	_static_body.add_child(ground_cs)
	var m_sidewalk := _load_mm_pbr("sidewalk_concrete", Color(0.76, 0.77, 0.79), 0.88, 0.0, Vector3(48.0, 68.0, 1.0))
	_box(self, null, Vector3(0.0, -0.04, 0.0), Vector3(half_x * 2.05, 0.08, half_z * 2.05), m_sidewalk, 0.0, false)

	# Solid invisible perimeter walls so players never fall off the city boundary!
	var wh := 42.0; var wt := 4.0
	for def in [
		[Vector3(0.0, wh * 0.5, -half_z + 2.0), Vector3(half_x * 2.1, wh, wt)],
		[Vector3(0.0, wh * 0.5,  half_z - 2.0), Vector3(half_x * 2.1, wh, wt)],
		[Vector3(-half_x + 2.0, wh * 0.5, 0.0), Vector3(wt, wh, half_z * 2.1)],
		[Vector3( half_x - 2.0, wh * 0.5, 0.0), Vector3(wt, wh, half_z * 2.1)],
	]:
		_box(self, _static_body, def[0], def[1], _std(Color(0.2, 0.2, 0.2)), 0.0, true).visible = false

	# 3. Crisp Material Maker Asphalt Road Overlays, Lane Markings, Curbs & Traffic Waypoints!
	var m_asph := _load_mm_pbr("asphalt_road", Color(0.14, 0.15, 0.17), 0.78, 0.0, Vector3(3.0, 110.0, 1.0))
	var m_asph_st := _load_mm_pbr("asphalt_road", Color(0.14, 0.15, 0.17), 0.78, 0.0, Vector3(80.0, 2.5, 1.0))
	var m_line_y := _std(Color(0.95, 0.78, 0.22), 0.55)
	var m_line_w := _std(Color(0.92, 0.94, 0.96), 0.58)
	var m_curb := _load_mm_pbr("sidewalk_concrete", Color(0.54, 0.55, 0.58), 0.80, 0.0, Vector3(1.0, 90.0, 1.0))
	var m_pole := _std(Color(0.14, 0.16, 0.19), 0.45, 0.72)
	var m_lamp := _std(Color(1.0, 0.92, 0.76), 0.2, 0.0, Color(1.0, 0.88, 0.64), 2.4)

	for ax in data.get("avenue_xs", []):
		avenue_xs.append(float(ax))
	for sz in data.get("street_zs", []):
		street_zs.append(float(sz))

	for ax in avenue_xs:
		_box(self, null, Vector3(ax, 0.03, 0.0), Vector3(14.5, 0.04, half_z * 1.96), m_asph, 0.0, false)
		_box(self, null, Vector3(ax, 0.056, 0.0), Vector3(0.24, 0.015, half_z * 1.92), m_line_y, 0.0, false)
		_box(self, null, Vector3(ax - 7.6, 0.10, 0.0), Vector3(0.9, 0.16, half_z * 1.96), m_curb, 0.0, false)
		_box(self, null, Vector3(ax + 7.6, 0.10, 0.0), Vector3(0.9, 0.16, half_z * 1.96), m_curb, 0.0, false)
		# Crisp streetlamp pairs along major avenues
		for lz in range(-int(half_z) + 45, int(half_z) - 35, 68):
			_cyl(self, Vector3(ax + 8.1, 3.2, float(lz)), 0.07, 0.11, 6.4, 6, m_pole)
			_box(self, null, Vector3(ax + 7.4, 6.3, float(lz)), Vector3(1.4, 0.16, 0.34), m_lamp, 0.0, false)

	for sz in street_zs:
		_box(self, null, Vector3(0.0, 0.024, sz), Vector3(half_x * 1.96, 0.04, 11.2), m_asph_st, 0.0, false)
		for dx in range(-int(half_x) + 30, int(half_x) - 25, 22):
			_box(self, null, Vector3(float(dx), 0.054, sz), Vector3(5.5, 0.015, 0.18), m_line_w, 0.0, false)

	# White zebra crosswalks at every Avenue x Street intersection!
	for ax in avenue_xs:
		for sz in street_zs:
			for si in range(-2, 3):
				_box(self, null, Vector3(ax + float(si) * 2.1, 0.060, sz - 6.8), Vector3(0.95, 0.015, 2.8), m_line_w, 0.0, false)
				_box(self, null, Vector3(ax + float(si) * 2.1, 0.060, sz + 6.8), Vector3(0.95, 0.015, 2.8), m_line_w, 0.0, false)

	# Road & sidewalk waypoints
	for wp in data.get("road_waypoints", []):
		road_waypoints.append(Vector3(float(wp[0]), 0.05, float(wp[1])))
	for sw in data.get("sidewalk_waypoints", []):
		sidewalk_waypoints.append(Vector3(float(sw[0]), 0.05, float(sw[1])))

	# 4. Build Bryant Park Showcase (Lawn, Walkways, Fountain, Realistic Trees, Functional Benches!)
	var bp_raw = data.get("bryant_park", {})
	if bp_raw is Dictionary and not bp_raw.is_empty():
		bryant_park = bp_raw
		_build_bryant_park(float(bp_raw.get("cx", 0.0)), float(bp_raw.get("cz", 0.0)), float(bp_raw.get("w", 72.0)), float(bp_raw.get("d", 56.0)))

	# 5. Building Colliders + Crisp Street-Level Functional Door Portals for EVERY building!
	var m_frame := _std(Color(0.14, 0.16, 0.20), 0.35, 0.80)
	var m_glass_d := _std(Color(0.22, 0.42, 0.56), 0.08, 0.55)
	m_glass_d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_glass_d.albedo_color = Color(0.28, 0.56, 0.78, 0.72)

	var kind_colors := {
		"apartment": Color(0.24, 0.84, 1.0),
		"office": Color(0.56, 0.78, 1.0),
		"hotel": Color(1.0, 0.78, 0.28),
		"bank": Color(1.0, 0.84, 0.18),
		"police": Color(0.20, 0.54, 1.0),
		"library": Color(0.95, 0.68, 0.42),
		"safehouse": Color(0.26, 1.0, 0.56),
		"house": Color(0.42, 0.94, 0.68),
	}
	var glow_cache := {}
	for k in kind_colors.keys():
		var gm := _std(kind_colors[k], 0.2, 0.0, kind_colors[k], 1.85)
		glow_cache[k] = gm
		_door_glow_mats.append(gm)

	var door_root := Node3D.new(); door_root.name = "ManhattanDoors"; add_child(door_root)
	var b_list: Array = data.get("buildings", [])
	for i in b_list.size():
		var b: Dictionary = b_list[i]
		var bx := float(b.get("cx", 0.0))
		var bz := float(b.get("cz", 0.0))
		var bw := maxf(8.0, float(b.get("w", 16.0)))
		var bd := maxf(8.0, float(b.get("d", 16.0)))
		var bh := maxf(8.0, float(b.get("height_m", 24.0)))
		var fl := int(b.get("floors", clampi(int(round(bh / 3.4)), 2, 24)))
		var kind := str(b.get("kind", "apartment"))
		var bname := str(b.get("name", "Midtown Building %d" % (i + 1)))

		# Solid building BoxShape3D collider (slightly inset by 0.6m so sidewalks & doors feel roomy!)
		var col_cs := CollisionShape3D.new()
		var col_bs := BoxShape3D.new()
		col_bs.size = Vector3(maxf(4.0, bw - 1.2), bh, maxf(4.0, bd - 1.2))
		col_cs.shape = col_bs
		col_cs.position = Vector3(bx, bh * 0.5, bz)
		_static_body.add_child(col_cs)

		var dpos_raw: Array = b.get("door_pos", [bx, bz + bd * 0.5 + 0.6])
		var dpos := Vector3(float(dpos_raw[0]), 0.05, float(dpos_raw[1]))
		var dyaw := float(b.get("door_yaw", 0.0))

		# Architectural entrance portal frame + awning + glowing door beacon strip!
		var pnode := Node3D.new()
		pnode.position = dpos
		pnode.rotation.y = dyaw
		door_root.add_child(pnode)

		var gm: StandardMaterial3D = glow_cache.get(kind, glow_cache["apartment"])
		_box(pnode, null, Vector3(-1.35, 1.45, 0.0), Vector3(0.24, 2.9, 0.42), m_frame, 0.0, false)
		_box(pnode, null, Vector3( 1.35, 1.45, 0.0), Vector3(0.24, 2.9, 0.42), m_frame, 0.0, false)
		_box(pnode, null, Vector3(0.0, 2.95, 0.25), Vector3(3.4, 0.22, 1.35), m_frame, 0.0, false) # canopy
		_box(pnode, null, Vector3(0.0, 2.86, 0.90), Vector3(3.2, 0.12, 0.10), gm, 0.0, false) # glowing LED lip
		_box(pnode, null, Vector3(0.0, 1.40, -0.05), Vector3(2.45, 2.68, 0.08), m_glass_d, 0.0, false)
		# Crisp glowing floor welcome threshold mat on sidewalk
		_box(pnode, null, Vector3(0.0, 0.02, 0.85), Vector3(2.6, 0.03, 1.2), gm, 0.0, false)

		var lbl := Label3D.new()
		lbl.text = "%s\n%d Floors  ·  [E] ENTER" % [bname.to_upper(), fl]
		lbl.font_size = 24; lbl.pixel_size = 0.0085
		lbl.modulate = Color(0.96, 0.98, 1.0)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 3.65, 0.55)
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.visible = false
		pnode.add_child(lbl)

		var entry := {
			"id": str(b.get("id", "bldg_%d" % i)),
			"name": bname,
			"kind": kind,
			"cx": bx, "cz": bz, "w": bw, "d": bd, "height_m": bh, "floors": fl,
			"door_pos": dpos,
			"door_yaw": dyaw,
			"label_node": lbl,
		}
		buildings.append(entry)
		doors.append(entry)
		_door_labels.append({"lbl": lbl, "pos": dpos})

	# 6. Banks, Police HQ, Safehouse, Landmarks & Spawn
	for bd in data.get("banks", []):
		var bp_r: Array = bd.get("pos", [0.0, 0.0])
		banks.append({
			"id": str(bd.get("id", "m_bank")),
			"name": str(bd.get("name", "Midtown Reserve Bank")),
			"pos": Vector3(float(bp_r[0]), 0.3, float(bp_r[1])),
			"payout": int(bd.get("payout", 45000)),
		})
	for pd in data.get("police_stations", []):
		var pp_r: Array = pd.get("pos", [0.0, 0.0])
		police_stations.append({
			"name": str(pd.get("name", "NYPD Midtown Precinct")),
			"pos": Vector3(float(pp_r[0]), 0.2, float(pp_r[1])),
		})
	var sh_r: Array = data.get("safehouse_pos", [30.0, 30.0])
	safehouse_pos = Vector3(float(sh_r[0]), 0.3, float(sh_r[1]))
	var sh_lbl := Label3D.new()
	sh_lbl.text = "SAFEHOUSE [H]\nBANK HEIST LOOT HERE"
	sh_lbl.font_size = 32; sh_lbl.pixel_size = 0.012
	sh_lbl.modulate = Color(0.40, 1.0, 0.62); sh_lbl.outline_size = 8
	sh_lbl.position = safehouse_pos + Vector3(0.0, 5.8, 0.0)
	add_child(sh_lbl)

	for lm in data.get("landmarks", []):
		var lm_name := str(lm.get("name", "Landmark"))
		# Skip duplicating banks & police stations (NavMap already draws crisp $ and P markers for them!)
		var lml := lm_name.to_lower()
		if "bank" in lml or "trust" in lml or "precinct" in lml or "nypd" in lml:
			continue
		var lp_r: Array = lm.get("pos", [0.0, 0.0])
		var lc_r: Array = lm.get("color", [0.24, 0.84, 1.0])
		landmarks.append({
			"name": lm_name,
			"pos": Vector3(float(lp_r[0]), 0.0, float(lp_r[1])),
			"color": Color(float(lc_r[0]), float(lc_r[1]), float(lc_r[2])),
		})

	var sp_r: Array = data.get("spawn_pos", [0.0, 0.0])
	spawn_pos = Vector3(float(sp_r[0]), 0.90, float(sp_r[1]))
	spawn_yaw = float(data.get("spawn_yaw", PI))
	_loaded = true
	print("MANHATTAN_READY: buildings=%d doors=%d avenues=%d streets=%d banks=%d" % [buildings.size(), doors.size(), avenue_xs.size(), street_zs.size(), banks.size()])
	return true


func _build_bryant_park(pcx: float, pcz: float, pw: float, pd: float) -> void:
	var park := Node3D.new(); park.name = "BryantPark"; add_child(park)
	var m_lawn := _load_mm_pbr("park_lawn", Color(0.19, 0.48, 0.18), 0.90, 0.0, Vector3(12.0, 10.0, 1.0))
	var m_path := _load_mm_pbr("sidewalk_concrete", Color(0.66, 0.63, 0.58), 0.80, 0.0, Vector3(14.0, 12.0, 1.0))
	var m_stone := _load_mm_pbr("lobby_marble", Color(0.74, 0.72, 0.68), 0.60, 0.05, Vector3(4.0, 4.0, 1.0))
	var m_wood := _std(Color(0.42, 0.25, 0.14), 0.74)
	var m_iron := _std(Color(0.12, 0.16, 0.14), 0.40, 0.82)
	var m_bark := _std(Color(0.30, 0.21, 0.14), 0.92)
	var m_leaf1 := _std(Color(0.15, 0.45, 0.18), 0.76)
	var m_leaf2 := _std(Color(0.22, 0.54, 0.22), 0.74)
	var m_water := _make_water_mat()

	# Crisp park promenade & central lawn
	_box(park, null, Vector3(pcx, 0.05, pcz), Vector3(pw, 0.08, pd), m_path, 0.0, false)
	_box(park, null, Vector3(pcx, 0.08, pcz), Vector3(pw * 0.66, 0.06, pd * 0.62), m_lawn, 0.0, false)

	# Central ornate marble fountain with reflective moving water!
	_cyl(park, Vector3(pcx - pw * 0.24, 0.42, pcz), 4.8, 5.1, 0.74, 24, m_stone)
	_cyl(park, Vector3(pcx - pw * 0.24, 0.72, pcz), 4.2, 4.2, 0.12, 24, m_water)
	_cyl(park, Vector3(pcx - pw * 0.24, 1.35, pcz), 0.45, 0.72, 1.9, 14, m_stone)
	_cyl(park, Vector3(pcx - pw * 0.24, 2.25, pcz), 1.65, 0.55, 0.36, 18, m_stone)
	_cyl(park, Vector3(pcx - pw * 0.24, 2.40, pcz), 1.48, 1.48, 0.08, 18, m_water)

	# Lush London Plane-style trees ringing the park edges!
	var tree_offsets := [
		Vector2(-pw * 0.42, -pd * 0.38), Vector2(-pw * 0.20, -pd * 0.40), Vector2(0.0, -pd * 0.40), Vector2(pw * 0.20, -pd * 0.40), Vector2(pw * 0.42, -pd * 0.38),
		Vector2(-pw * 0.42,  pd * 0.38), Vector2(-pw * 0.20,  pd * 0.40), Vector2(0.0,  pd * 0.40), Vector2(pw * 0.20,  pd * 0.40), Vector2(pw * 0.42,  pd * 0.38),
		Vector2(-pw * 0.44, 0.0), Vector2(pw * 0.44, 0.0),
	]
	for ti in tree_offsets.size():
		var off: Vector2 = tree_offsets[ti]
		var tp := Vector3(pcx + off.x, 0.08, pcz + off.y)
		_cyl(park, tp + Vector3(0, 2.0, 0), 0.18, 0.30, 4.0, 8, m_bark)
		var lm := m_leaf1 if (ti % 2 == 0) else m_leaf2
		for co in [Vector3(0, 4.7, 0), Vector3(1.1, 4.1, 0.5), Vector3(-1.0, 4.2, -0.5)]:
			var sp := MeshInstance3D.new(); var sm := SphereMesh.new()
			sm.radius = 1.9 if co.x == 0.0 else 1.3; sm.height = sm.radius * 1.3; sm.radial_segments = 10; sm.rings = 6
			sp.mesh = sm; sp.material_override = lm; sp.position = tp + co
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			park.add_child(sp)

	# Functional park benches facing the central lawn ([E] Sit on Park Bench!)
	for bx_o in [-14.0, -4.0, 6.0, 16.0]:
		for side_z in [-1.0, 1.0]:
			var bpos := Vector3(pcx + bx_o, 0.09, pcz + side_z * (pd * 0.34))
			var byaw := 0.0 if side_z < 0.0 else PI
			var bn := Node3D.new(); bn.position = bpos; bn.rotation.y = byaw; park.add_child(bn)
			_box(bn, null, Vector3(0.0, 0.46, 0.0), Vector3(2.1, 0.09, 0.58), m_wood, 0.0, false)
			_box(bn, null, Vector3(0.0, 0.80, -0.24), Vector3(2.1, 0.46, 0.08), m_wood, 0.0, false)
			_box(bn, null, Vector3(-0.88, 0.24, 0.0), Vector3(0.10, 0.48, 0.54), m_iron, 0.0, false)
			_box(bn, null, Vector3( 0.88, 0.24, 0.0), Vector3(0.10, 0.48, 0.54), m_iron, 0.0, false)
			benches.append({
				"seat_pos": bpos + Vector3(0.0, 0.52, 0.0),
				"seat_yaw": byaw,
				"label": "Bryant Park Bench",
			})


func hide_city() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	if _static_body:
		_static_body.collision_layer = 0


func update_viewer_pos(pos: Vector3, delta: float) -> void:
	if not visible:
		return
	_door_pulse_t += delta
	var pulse := 1.45 + 0.55 * sin(_door_pulse_t * 2.8)
	for gm in _door_glow_mats:
		gm.emission_energy_multiplier = pulse
	# Show crisp building-door labels only within 20m so FPS & sightlines stay spotless!
	for dl in _door_labels:
		var lbl: Label3D = dl.lbl
		if is_instance_valid(lbl):
			lbl.visible = pos.distance_squared_to(dl.pos) < 400.0


func get_nearest_door(pos: Vector3, max_dist: float = 4.2) -> Dictionary:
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
