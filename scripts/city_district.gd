extends Node3D
class_name CityDistrict

# Real-world Suncrest / Westview / Suncrest Parkway Suncrest Metro reconstruction with:
# - Suncrest Residency (5-story crimson/cream multi-wing home complex + open lobby/shops)
# - Suncrest Central Park (fenced walking park directly opposite Suncrest Residency)
# - East Park & Westside Landmarks + real hospitals/schools/shops with true dimensions
# - 256x256 Procedural Indian Apartment Facade Atlases (balconies, shutters, AC units, Sintex tanks)
# - Authentic Indian Street Stalls (Thelas) with canopies, boilers, jars, bulbs, stools & vendors!

const SOCIETY_SCRIPT := preload("res://scripts/suncrest_society.gd")
const HUMAN_MESH_SCRIPT := preload("res://scripts/human_mesh_builder.gd")

const DOOR_WIDTH := 2.8
const DOOR_HEIGHT := 2.95

var buildings: Array = []
var total_buildings_rendered: int = 0
var thela_count: int = 0
var divider_count: int = 0
var flyover_count: int = 0
var bumper_count: int = 0
var pothole_count: int = 0
var shopkeepers: Array = []
var speed_breakers: Array[Dictionary] = []
var potholes: Array[Dictionary] = []
var society: Node3D = null
var _society_center_xz := Vector2(-41.0, -110.0)
var district_center := Vector3(-41.0, 33.5, -110.0) # Exact Suncrest Central Park / Suncrest Crimson Core
var synced_city_name := "SUNCREST CITY"
var home_spawn_pos := Vector3(-41.0, 34.0, -110.0)
var home_spawn_yaw := 0.0

var _buildings_root: Node3D
var _street_root: Node3D
var _bg_buildings_root: Node3D
var _pothole_mat: StandardMaterial3D
var _bumper_yellow_mat: StandardMaterial3D

var _mat_brick: StandardMaterial3D
var _mat_apt_facade: StandardMaterial3D
var _mat_lal_facade: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_dark_trim: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_tile: StandardMaterial3D
var _mat_ceil_glow: StandardMaterial3D
var _mat_pole: StandardMaterial3D
var _mat_lamp_glow: StandardMaterial3D
var _mat_awning: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_foliage: StandardMaterial3D
var _mat_tank_blue: StandardMaterial3D
var _mat_dome_white: StandardMaterial3D
var _mat_brass: StandardMaterial3D
var _mat_auto_yellow: StandardMaterial3D
var _mat_park_grass: StandardMaterial3D
var _mat_thela_canopy: StandardMaterial3D

var _unit_box: BoxMesh
var _terrain: Node3D = null
var _lod_range: float = 230.0

var _batch_xforms: Dictionary = {}
var _batch_colors: Dictionary = {}
var _osm_roads_cache: Array = []
var _osm_road_loop: Array = []
var _osm_sidewalk_pts: Array = []


func _ready() -> void:
	add_to_group("city_district")
	_build_shared_materials()
	_bg_buildings_root = Node3D.new()
	_bg_buildings_root.name = "RealOsmBuildingsBatch"
	add_child(_bg_buildings_root)
	_buildings_root = Node3D.new()
	_buildings_root.name = "HeroEnterableBuildings"
	add_child(_buildings_root)
	_street_root = Node3D.new()
	_street_root.name = "CityStreets"
	add_child(_street_root)


func _make_facade_material(base_wall: Color, trim_col: Color, include_shutters: bool = true) -> StandardMaterial3D:
	# High-detail 256x256 architectural Indian apartment/shop facade texture (6.4m x 6.4m = 2 floors tile!)
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	var nrm := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for py in 256:
		var floor_y := py % 128 # 128px per ~3.2m story!
		for px in 256:
			var bay_x := px % 64 # 64px per ~1.6m window bay!
			var col := base_wall
			var ncol := Color(0.5, 0.5, 0.96)
			var fine := (sin(float(px * 9 + py * 17)) * 0.5 + 0.5) * 0.03

			# Horizontal slab cornice & balcony chhajja shadow bands
			if floor_y < 12:
				col = trim_col * (0.94 + fine)
				ncol = Color(0.5, 0.62, 0.90)
			elif floor_y >= 114:
				col = trim_col.darkened(0.18)
				ncol = Color(0.5, 0.36, 0.88)
			# Vertical structural pilasters between bays
			elif bay_x < 7 or bay_x >= 57:
				col = base_wall.darkened(0.06) + Color(fine, fine, fine, 0.0)
			# Recessed Dark Reflective Apartment Window & Grille Frame
			elif floor_y >= 26 and floor_y <= 88 and bay_x >= 13 and bay_x <= 50:
				if floor_y < 32 or floor_y > 83 or bay_x < 17 or bay_x > 46:
					col = Color(0.24, 0.23, 0.22) # Aluminum/concrete window frame
					ncol = Color(0.5, 0.45, 0.84)
				elif bay_x == 31 or bay_x == 32:
					col = Color(0.22, 0.24, 0.26) # Center window mullion
				elif (floor_y % 14) <= 1:
					col = Color(0.20, 0.22, 0.25) # Safety window grille bars
				else:
					# Dark tinted sky reflection inside window glass
					var refl := float(88 - floor_y) / 60.0
					col = Color(0.09 + refl * 0.14, 0.17 + refl * 0.18, 0.26 + refl * 0.22)
					ncol = Color(0.5, 0.5, 1.0)
			# Exterior Split-AC Outdoor Compressor Unit mounted cleanly under right sill
			elif include_shutters and floor_y >= 91 and floor_y <= 107 and bay_x >= 38 and bay_x <= 53:
				col = Color(0.86, 0.87, 0.89) if (px % 4 > 0) else Color(0.28, 0.30, 0.32)
				ncol = Color(0.56, 0.5, 0.85)
			else:
				# Crisp plaster/brick texture micro-variation
				var br := sin(float((px / 16) * 19 + (py / 8) * 13)) * 0.025
				col = base_wall + Color(br + fine, br + fine, br * 0.8, 0.0)

			img.set_pixel(px, py, col)
			nrm.set_pixel(px, py, ncol)

	img.generate_mipmaps()
	nrm.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(nrm)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.15625, 0.15625, 0.15625) # 6.4m exact = 2 stories of 3.2m!
	mat.roughness = 0.62
	return mat


func _build_shared_materials() -> void:
	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE

	# 1. Cream & Terracotta Indian Apartment Facade (with balconies/ACs/windows/grilles!)
	_mat_apt_facade = _make_facade_material(Color(0.89, 0.83, 0.72), Color(0.74, 0.64, 0.52), true)
	# 2. Suncrest Crimson Crimson-Terracotta & Sandstone Signature Facade!
	_mat_lal_facade = _make_facade_material(Color(0.72, 0.25, 0.19), Color(0.92, 0.86, 0.74), true)
	# 3. Hero Storefront Facade
	_mat_brick = _make_facade_material(Color(0.76, 0.44, 0.34), Color(0.86, 0.82, 0.76), true)

	_mat_plaster = StandardMaterial3D.new()
	_mat_plaster.vertex_color_use_as_albedo = true
	_mat_plaster.albedo_texture = _mat_apt_facade.albedo_texture
	_mat_plaster.uv1_triplanar = true
	_mat_plaster.uv1_scale = Vector3(0.15625, 0.15625, 0.15625)
	_mat_plaster.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_plaster.roughness = 0.74

	# Striped Cloth Texture for Indian Street Stalls (Thelas!)
	var t_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var stripe := ((x / 8) % 2) == 0
			t_img.set_pixel(x, y, Color(0.94, 0.94, 0.96) if stripe else Color(0.86, 0.22, 0.18))
	t_img.generate_mipmaps()
	_mat_thela_canopy = StandardMaterial3D.new()
	_mat_thela_canopy.albedo_texture = ImageTexture.create_from_image(t_img)
	_mat_thela_canopy.vertex_color_use_as_albedo = true
	_mat_thela_canopy.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_thela_canopy.roughness = 0.85

	_mat_concrete = StandardMaterial3D.new()
	_mat_concrete.albedo_color = Color(0.70, 0.71, 0.73)
	_mat_concrete.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_concrete.roughness = 0.82

	_mat_stone = StandardMaterial3D.new()
	_mat_stone.albedo_color = Color(0.32, 0.34, 0.38)
	_mat_stone.roughness = 0.76

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.14, 0.34, 0.48, 0.48)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_glass.metallic = 0.85
	_mat_glass.roughness = 0.04
	_mat_glass.clearcoat_enabled = true
	_mat_glass.clearcoat = 0.90

	_mat_dark_trim = StandardMaterial3D.new()
	_mat_dark_trim.albedo_color = Color(0.10, 0.12, 0.15)
	_mat_dark_trim.metallic = 0.60
	_mat_dark_trim.roughness = 0.36

	_mat_awning = StandardMaterial3D.new()
	_mat_awning.vertex_color_use_as_albedo = true
	_mat_awning.roughness = 0.46

	_mat_wood = StandardMaterial3D.new()
	_mat_wood.albedo_color = Color(0.48, 0.30, 0.16)
	_mat_wood.roughness = 0.66

	_mat_tile = StandardMaterial3D.new()
	_mat_tile.albedo_color = Color(0.42, 0.39, 0.36)
	_mat_tile.roughness = 0.64

	_mat_ceil_glow = StandardMaterial3D.new()
	_mat_ceil_glow.albedo_color = Color(1.0, 0.96, 0.86)
	_mat_ceil_glow.emission_enabled = true
	_mat_ceil_glow.emission = Color(1.0, 0.94, 0.76)
	_mat_ceil_glow.emission_energy_multiplier = 1.55

	_mat_pole = StandardMaterial3D.new()
	_mat_pole.albedo_color = Color(0.18, 0.20, 0.24)
	_mat_pole.metallic = 0.75
	_mat_pole.roughness = 0.38

	_mat_lamp_glow = StandardMaterial3D.new()
	_mat_lamp_glow.albedo_color = Color(1.0, 0.94, 0.76)
	_mat_lamp_glow.emission_enabled = true
	_mat_lamp_glow.emission = Color(1.0, 0.88, 0.62)
	_mat_lamp_glow.emission_energy_multiplier = 2.65

	_mat_trunk = StandardMaterial3D.new()
	_mat_trunk.albedo_color = Color(0.32, 0.23, 0.15)
	_mat_trunk.roughness = 0.90

	var fol_sh := Shader.new()
	fol_sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying float v_h;
void vertex() {
	v_h = clamp(VERTEX.y * 0.4 + 0.5, 0.0, 1.0);
	float ph = float(INSTANCE_ID) * 0.63;
	VERTEX.x += sin(TIME * 1.65 + ph) * 0.09 * v_h;
	VERTEX.z += cos(TIME * 1.35 + ph) * 0.06 * v_h;
}
void fragment() {
	ALBEDO = mix(vec3(0.11, 0.36, 0.10), vec3(0.24, 0.56, 0.18), v_h);
	ROUGHNESS = 0.72;
}
"""
	_mat_foliage = StandardMaterial3D.new()
	_mat_foliage.albedo_color = Color(0.16, 0.45, 0.14)
	_mat_foliage.roughness = 0.74
	_mat_foliage.set_meta("wind_shader", fol_sh)

	_mat_tank_blue = StandardMaterial3D.new()
	_mat_tank_blue.albedo_color = Color(0.08, 0.34, 0.76)
	_mat_tank_blue.roughness = 0.42

	_mat_dome_white = StandardMaterial3D.new()
	_mat_dome_white.albedo_color = Color(0.94, 0.95, 0.96)
	_mat_dome_white.roughness = 0.45

	_mat_brass = StandardMaterial3D.new()
	_mat_brass.albedo_color = Color(0.84, 0.68, 0.24)
	_mat_brass.metallic = 0.85
	_mat_brass.roughness = 0.28

	_mat_auto_yellow = StandardMaterial3D.new()
	_mat_auto_yellow.albedo_color = Color(0.96, 0.78, 0.12)
	_mat_auto_yellow.metallic = 0.35
	_mat_auto_yellow.roughness = 0.35

	_mat_park_grass = StandardMaterial3D.new()
	_mat_park_grass.albedo_color = Color(0.19, 0.48, 0.18)
	_mat_park_grass.roughness = 0.88

	_pothole_mat = StandardMaterial3D.new()
	_pothole_mat.albedo_color = Color(0.08, 0.08, 0.09)
	_pothole_mat.roughness = 0.94

	_bumper_yellow_mat = StandardMaterial3D.new()
	_bumper_yellow_mat.albedo_color = Color(0.96, 0.76, 0.10)
	_bumper_yellow_mat.roughness = 0.58


func _sample_ground_y(pos: Vector3) -> float:
	if _terrain and _terrain.data:
		var h: float = float(_terrain.data.get_height(pos))
		if not is_nan(h):
			return h
	return 33.5


func populate_suncrest_city_osm(terrain_node: Node3D) -> void:
	_terrain = terrain_node
	synced_city_name = "SUNCREST CITY"
	if not FileAccess.file_exists("res://assets/osm_data/suncrest_city_baked.json"):
		return
	var txt := FileAccess.get_file_as_string("res://assets/osm_data/suncrest_city_baked.json")
	var osm = JSON.parse_string(txt)
	if osm is Dictionary:
		populate_from_osm_dict(synced_city_name, osm, terrain_node)


func populate_from_osm_dict(city_label: String, osm: Dictionary, terrain_node: Node3D) -> void:
	_terrain = terrain_node
	synced_city_name = city_label
	_osm_roads_cache = osm.get("roads", [])
	var osm_buildings: Array = osm.get("buildings", [])
	var pois: Array = osm.get("pois", [])

	for c in _bg_buildings_root.get_children(): c.queue_free()
	for c in _buildings_root.get_children(): c.queue_free()
	for c in _street_root.get_children(): c.queue_free()
	if is_instance_valid(society):
		society.queue_free()
		society = null
	buildings.clear()
	shopkeepers.clear()
	speed_breakers.clear()
	potholes.clear()
	_batch_xforms.clear()
	_batch_colors.clear()
	_osm_road_loop.clear()
	_osm_sidewalk_pts.clear()
	thela_count = 0
	divider_count = 0
	flyover_count = 0
	bumper_count = 0
	pothole_count = 0

	var hero_centers: Array[Vector2] = []
	var used_ids: Dictionary = {}
	var hero_specs: Array = []

	# 1. Place SUNCREST CENTRAL PARK right at exact GPS central core (-41, -110) snapped flush off OSM street
	var garden_street := _nearest_street_info(-41.0, -110.0)
	var garden_pos: Vector3 = _find_clear_lot(Vector2(-41.0, -110.0), 36.0, 28.0, hero_centers, 22.0)
	_build_suncrest_central_park(garden_pos, float(garden_street.yaw))
	hero_centers.append(Vector2(garden_pos.x, garden_pos.z))

	# 2. Place USER'S HOME: SUNCREST RESIDENCY SOCIETY (136m x 136m Concentric Square-in-Circle + Basement Parking + 5 Towers + 10 Duplexes + Park!)
	var opp_dir := Vector2(-sin(float(garden_street.yaw)), -cos(float(garden_street.yaw)))
	var desired_home := Vector2(garden_pos.x, garden_pos.z) + opp_dir * 96.0
	var home_pos: Vector3 = _find_clear_lot(desired_home, 84.0, 84.0, hero_centers, 40.0)
	_society_center_xz = Vector2(home_pos.x, home_pos.z)
	var home_st := _nearest_street_info(home_pos.x, home_pos.z)
	society = SOCIETY_SCRIPT.new() as Node3D
	society.name = "SuncrestResidency"
	add_child(society)
	society.setup_materials(_mat_lal_facade, _mat_apt_facade, _mat_concrete, _mat_dark_trim, _mat_glass, _mat_tile, _mat_wood, _mat_ceil_glow, _mat_tank_blue)
	society.build_society(home_pos, float(home_st.yaw), home_st.closest_pt, home_st.road_dir, _terrain)
	for lb in society.lobby_buildings:
		if str(lb.id) == "home_apex_towers":
			buildings.append(lb)
	for lb in society.lobby_buildings:
		if str(lb.id) != "home_apex_towers":
			buildings.append(lb)
	shopkeepers.append_array(society.shopkeepers)
	for sx_h in [-50.0, 0.0, 50.0]:
		for sz_h in [-50.0, 0.0, 50.0]:
			hero_centers.append(Vector2(home_pos.x + float(sx_h), home_pos.z + float(sz_h)))
	home_spawn_pos = society.home_spawn_pos
	home_spawn_yaw = society.home_spawn_yaw

	# 3. Add Authentic Suncrest Society Landmarks, Masjids, Shops & Schools outside Society Compound
	var local_venues := [
		{"name": "East Park Mosque", "cat": "masjid", "hint": Vector2(home_pos.x + 102.0, home_pos.z - 45.0), "w": 22.0, "d": 18.0, "floors": 2},
		{"name": "Westside Mosque", "cat": "masjid", "hint": Vector2(-175.0, -175.0), "w": 22.0, "d": 18.0, "floors": 2},
		{"name": "Suncrest Shopping Center", "cat": "store", "hint": Vector2(home_pos.x - 102.0, home_pos.z + 55.0), "w": 26.0, "d": 12.0, "floors": 2},
		{"name": "Corner Market Store", "cat": "store", "hint": Vector2(garden_pos.x + 56.0, garden_pos.z + 44.0), "w": 15.0, "d": 11.0, "floors": 2},
		{"name": "Midtown Provision Store", "cat": "store", "hint": Vector2(-175.0, -68.0), "w": 15.0, "d": 11.0, "floors": 2},
		{"name": "Crescent Cafe & Grill", "cat": "cafe", "hint": Vector2(-135.0, -245.0), "w": 18.0, "d": 12.0, "floors": 2},
		{"name": "Suncrest Public School", "cat": "bank", "hint": Vector2(115.0, -210.0), "w": 32.0, "d": 18.0, "floors": 3},
		{"name": "Sunrise Bakery & Dairy", "cat": "cafe", "hint": Vector2(home_pos.x + 96.0, home_pos.z + 78.0), "w": 14.0, "d": 10.0, "floors": 2},
		{"name": "Central Medical & Pharmacy", "cat": "bank", "hint": Vector2(-210.0, -215.0), "w": 16.0, "d": 12.0, "floors": 2},
		{"name": "City Barber & Tailor", "cat": "store", "hint": Vector2(garden_pos.x - 74.0, garden_pos.z - 48.0), "w": 13.0, "d": 10.0, "floors": 2},
	]
	for lv in local_venues:
		var lot := _find_clear_lot(lv.hint, float(lv.w), float(lv.d), hero_centers, 22.0)
		var st := _nearest_street_info(lot.x, lot.z)
		hero_centers.append(Vector2(lot.x, lot.z))
		var cat := str(lv.cat)
		if cat == "masjid":
			_build_masjid_landmark(str(lv.name), lot, float(st.yaw), float(lv.w), float(lv.d))
		else:
			hero_specs.append({
				"id": "local_" + str(lv.name).to_snake_case(),
				"name": "%s (%dm x %dm)" % [str(lv.name), roundi(float(lv.w)), roundi(float(lv.d))],
				"cat": cat,
				"pos": lot,
				"yaw": float(st.yaw),
				"w": float(lv.w), "d": float(lv.d), "floors": int(lv.floors),
				"accent": _accent_for_cat(cat),
				"addr": "Suncrest City",
			})

	# 4. Real Named OSM Clinics/Hospitals & Real-Length OSM Roadside Complex Buildings!
	var poi_cats := {"hospital": "bank", "clinic": "bank", "cafe": "cafe", "restaurant": "cafe"}
	for p in pois:
		var pname := str(p.get("name", ""))
		var pkind := str(p.get("kind", "landmark")).to_lower()
		var px := float(p.get("x", 0.0)); var pz := float(p.get("z", 0.0))
		if absf(px) > 435.0 or absf(pz) > 435.0 or pkind in ["suburb", "locality"] or _inside_society_footprint(px, pz):
			continue
		if _too_close_2d(Vector2(px, pz), hero_centers, 22.0):
			continue
		var st := _nearest_street_info(px, pz)
		hero_centers.append(Vector2(px, pz))
		var bw := 26.0 if pkind == "hospital" else 16.0
		var bd := 18.0 if pkind == "hospital" else 12.0
		hero_specs.append({
			"id": "poi_" + str(p.get("id", pname)),
			"name": "%s (%dm x %dm)" % [pname, roundi(bw), roundi(bd)],
			"cat": poi_cats.get(pkind, "bank"),
			"pos": Vector3(px, 0.0, pz),
			"yaw": float(st.yaw),
			"w": bw, "d": bd, "floors": 3 if pkind == "hospital" else 2,
			"accent": _accent_for_cat(poi_cats.get(pkind, "bank")),
			"addr": "Midtown / Suncrest Hwy",
		})

	# Named Real-Length OSM Apartment & Complex Buildings (Star City, Parkway Plaza, etc. — exact w x d!)
	var real_apt_names := [
		{"name": "Starline Apartments", "cat": "bank"},
		{"name": "Oasis Avenue Complex", "cat": "store"},
		{"name": "Apex Medical Plaza", "cat": "bank"},
		{"name": "Midtown Auto Works", "cat": "auto"},
		{"name": "Cornerstone Residency", "cat": "store"},
	]
	var apt_cands: Array = []
	for b in osm_buildings:
		var cx := float(b.get("cx", 0.0)); var cz := float(b.get("cz", 0.0))
		var area_est := float(b.get("w", 8.0)) * float(b.get("d", 8.0))
		if absf(cx) < 380.0 and absf(cz) < 390.0 and area_est > 240.0 and _nearest_road_dist(cx, cz) < 38.0:
			apt_cands.append({"b": b, "area": area_est})
	apt_cands.sort_custom(func(a, b): return a.area > b.area)

	for i in mini(apt_cands.size(), real_apt_names.size()):
		var b: Dictionary = apt_cands[i].b
		var cx := float(b.cx); var cz := float(b.cz)
		if _too_close_2d(Vector2(cx, cz), hero_centers, 28.0):
			continue
		used_ids[str(b.id)] = true
		hero_centers.append(Vector2(cx, cz))
		var rw := clampf(float(b.w), 14.0, 48.0)
		var rd := clampf(float(b.d), 12.0, 32.0)
		var st := _nearest_street_info(cx, cz)
		var tag_n := str(real_apt_names[i].name)
		var cat := str(real_apt_names[i].cat)
		hero_specs.append({
			"id": str(b.id),
			"name": "%s (%dm x %dm)" % [tag_n, roundi(float(b.w)), roundi(float(b.d))],
			"cat": cat,
			"pos": Vector3(cx, 0.0, cz),
			"yaw": float(st.yaw),
			"w": rw, "d": rd, "floors": 4 if area_ok(float(b.w), float(b.d)) else 3,
			"accent": _accent_for_cat(cat),
			"addr": "Midtown / Suncrest Hwy",
		})

	for hs in hero_specs:
		_spawn_enterable_building(hs)

	# 5. Synthesize North & South Suncrest Row Houses along the 39 actual OSM Suncrest Streets!
	var combined_buildings := osm_buildings.duplicate()
	var syn_houses := _generate_suncrest_row_houses(combined_buildings, hero_centers)
	combined_buildings.append_array(syn_houses)

	# 6. Extrude ALL Remaining Real + Suncrest Buildings with 3D Rooftop Water Tanks, Balconies & Parapets!
	var bg_count := _build_merged_osm_buildings(combined_buildings, used_ids, hero_centers)
	total_buildings_rendered = buildings.size() + bg_count

	# 7. Detailed Indian Street Stalls (THELAS), Dividers with Grass/Plants, Suncrest Parkway Flyover, Speed Bumpers, Sparse Potholes & Auto-Rickshaws
	_spawn_detailed_thelas(home_pos, garden_pos)
	_spawn_parked_autos(home_pos, garden_pos)
	_build_road_dividers_and_flyovers(home_pos)
	_build_speed_breakers(home_pos, garden_pos)
	_build_realistic_potholes()
	_build_osm_street_furniture_and_loops(_osm_roads_cache, combined_buildings, hero_specs)

	# Flush all batched architectural, thela & auto meshes in minimal draw calls!
	_flush_batch(_buildings_root, "brick", _mat_brick)
	_flush_batch(_buildings_root, "lal_brick", _mat_lal_facade)
	_flush_batch(_buildings_root, "apt_wall", _mat_apt_facade)
	_flush_batch(_buildings_root, "stone", _mat_stone)
	_flush_batch(_buildings_root, "glass", _mat_glass)
	_flush_batch(_buildings_root, "trim", _mat_dark_trim)
	_flush_batch(_buildings_root, "concrete", _mat_concrete)
	_flush_batch(_buildings_root, "awning", _mat_awning, true)
	_flush_batch(_buildings_root, "lamp_glow", _mat_lamp_glow)
	_flush_batch(_buildings_root, "wood", _mat_wood)


func area_ok(w: float, d: float) -> bool:
	return w * d > 600.0


func _nearest_street_info(px: float, pz: float) -> Dictionary:
	var best2 := 1e12
	var best_pt := Vector2(px, pz + 10.0)
	var best_dir := Vector2(1.0, 0.0)
	for r in _osm_roads_cache:
		var pts: Array = r.get("pts", [])
		for i in range(pts.size() - 1):
			var a: Array = pts[i]; var b: Array = pts[i + 1]
			var ax := float(a[0]); var az := float(a[1])
			var bx := float(b[0]); var bz := float(b[1])
			var dx := bx - ax; var dz := bz - az
			var l2 := dx * dx + dz * dz
			var t := clampf(((px - ax) * dx + (pz - az) * dz) / l2, 0.0, 1.0) if l2 > 0.001 else 0.0
			var q := Vector2(ax + dx * t, az + dz * t)
			var d2 := Vector2(px, pz).distance_squared_to(q)
			if d2 < best2:
				best2 = d2
				best_pt = q
				if l2 > 0.001:
					best_dir = Vector2(dx, dz).normalized()
	var face_v := best_pt - Vector2(px, pz)
	var yaw := atan2(face_v.x, face_v.y) if face_v.length_squared() > 0.01 else 0.0
	return {"dist": sqrt(best2), "closest_pt": best_pt, "road_dir": best_dir, "yaw": yaw}


func _find_clear_lot(target2: Vector2, bw: float, bd: float, used: Array[Vector2], min_clear_buildings: float) -> Vector3:
	# Spiral search around desired point until building corners stay safely clear of all OSM road centerlines!
	var half_diag := sqrt(bw * bw + bd * bd) * 0.42
	var best_p := Vector3(target2.x, 0.0, target2.y)
	var best_score := 1e9
	for ring in range(0, 95, 5):
		var steps := 1 if ring == 0 else 12
		for s in steps:
			var ang := float(s) * TAU / float(steps)
			var cx := target2.x + cos(ang) * float(ring)
			var cz := target2.y + sin(ang) * float(ring)
			var rd := _nearest_road_dist(cx, cz)
			var min_r := clampf(minf(bw, bd) * 0.45 + 3.0, 9.0, 28.0)
			if rd < min_r:
				continue
			if _too_close_2d(Vector2(cx, cz), used, min_clear_buildings):
				continue
			var score := float(ring) + absf(rd - (minf(bw, bd) * 0.5 + 9.0)) * 0.6
			if score < best_score:
				best_score = score
				best_p = Vector3(cx, 0.0, cz)
				if ring <= 15 and rd <= (half_diag + 16.0):
					return best_p
	return best_p


func _build_road_dividers_and_flyovers(home_pos: Vector3) -> void:
	# 1. Arterial Dual-Carriageway Dividers (Suncrest Parkway & Harborview / Westview Rd) with grass & planted shrubs!
	# Coordinates directly trace the midpoint between paired real OSM one-way carriageways (with open U-turn/junction cuts):
	var parkway_mid := [
		Vector2(-395.0, 348.5), Vector2(-335.0, 344.2), Vector2(-268.0, 340.5), Vector2(-225.0, 337.7),
		Vector2(28.0, 323.8), Vector2(68.0, 321.8),
		Vector2(95.0, 321.0), Vector2(165.0, 317.3), Vector2(215.0, 315.2),
		Vector2(248.0, 313.5), Vector2(326.0, 309.5), Vector2(405.0, 304.6),
	]
	var parkway_pairs := [[0, 3], [4, 5], [6, 8], [9, 11]]
	var westview_mid := [
		Vector2(-118.0, -370.0), Vector2(-114.0, -310.0), Vector2(-110.0, -245.0),
		Vector2(-106.0, -185.0), Vector2(-101.0, -110.0), Vector2(-99.0, -45.0),
		Vector2(-95.0, 25.0), Vector2(-90.5, 100.0), Vector2(-89.0, 175.0),
		Vector2(-88.0, 236.0), Vector2(-87.6, 298.0),
	]
	var westview_pairs := [[0, 2], [3, 5], [6, 7], [8, 10]]

	var shrub_xforms: Array[Transform3D] = []
	var curb_sb := StaticBody3D.new()
	curb_sb.collision_layer = 1
	curb_sb.collision_mask = 3
	_street_root.add_child(curb_sb)

	var build_median_run := func(pts: Array, idx_pair: Array) -> void:
		for i in range(int(idx_pair[0]), int(idx_pair[1])):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := b - a
			var slen := seg.length()
			if slen < 4.0:
				continue
			var mid := (a + b) * 0.5
			if _inside_society_footprint(mid.x, mid.y) or _inside_society_footprint(a.x, a.y) or _inside_society_footprint(b.x, b.y):
				continue
			var gh := _sample_ground_y(Vector3(mid.x, 0.0, mid.y))
			var yaw := atan2(seg.x, seg.y)
			var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, gh, mid.y))
			# Raised concrete kerb (1.35m wide) + green grass median bed on top!
			_push_batch_box("concrete", xf * Transform3D(Basis(), Vector3(0.0, 0.11, 0.0)), Vector3(1.38, 0.22, slen - 1.2))
			_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(0.0, 0.24, 0.0)), Vector3(1.06, 0.06, slen - 1.6), Color(0.16, 0.46, 0.15))
			# Sloped low divider collision curb so tires bounce/climb instead of catching!
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new(); bs.size = Vector3(1.28, 0.22, slen - 1.4)
			cs.shape = bs; cs.transform = xf * Transform3D(Basis(), Vector3(0.0, 0.11, 0.0))
			curb_sb.add_child(cs)
			divider_count += 1
			# Plant green median shrubs/bushes along the grass bed every 5.0m!
			var dir := seg.normalized()
			var p_cnt := maxi(1, int((slen - 4.0) / 5.0))
			for pk in p_cnt:
				var d_along := -slen * 0.5 + 2.5 + float(pk) * 5.0
				var p2 := mid + dir * d_along
				var py := _sample_ground_y(Vector3(p2.x, 0.0, p2.y))
				var sc := 0.72 + fmod(float(pk * 37 + divider_count * 13), 5.0) * 0.08
				shrub_xforms.append(Transform3D(Basis.from_scale(Vector3(sc * 1.12, sc * 0.92, sc * 1.12)), Vector3(p2.x, py + 0.44, p2.y)))
				shrub_xforms.append(Transform3D(Basis.from_scale(Vector3(sc * 0.72, sc * 0.68, sc * 0.72)), Vector3(p2.x + 0.34 * sc, py + 0.38, p2.y + 0.14 * sc)))
				shrub_xforms.append(Transform3D(Basis.from_scale(Vector3(sc * 0.70, sc * 0.65, sc * 0.70)), Vector3(p2.x - 0.32 * sc, py + 0.36, p2.y - 0.14 * sc)))

	for pair in parkway_pairs:
		build_median_run.call(parkway_mid, pair)
	for pair in westview_pairs:
		build_median_run.call(westview_mid, pair)

	if not shrub_xforms.is_empty():
		var sb_mesh := SphereMesh.new()
		sb_mesh.radius = 0.52; sb_mesh.height = 0.88; sb_mesh.radial_segments = 7; sb_mesh.rings = 4
		_flush_custom_mm(_street_root, "DividerPlantsMM", sb_mesh, _mat_foliage, Vector3.ONE, shrub_xforms)

	# 2. SUNCREST EXPRESS FLYOVER (Elevated Overbridge over Westview Crossroad!)
	# Ground carriageways on north/south sides & Harborview underpass stay completely clear & driveable!
	var fo_start := Vector2(-195.0, 336.0)
	var fo_end := Vector2(12.0, 324.5)
	var fo_mid := (fo_start + fo_end) * 0.5
	var fo_vec := fo_end - fo_start
	var fo_len := fo_vec.length() # ~207m total bridge
	var fo_yaw := atan2(fo_vec.x, fo_vec.y)
	var base_y := _sample_ground_y(Vector3(fo_mid.x, 0.0, fo_mid.y))
	var deck_h := 5.5
	var ramp_len := 46.0
	var span_len := fo_len - ramp_len * 2.0
	var ramp_slope := atan2(deck_h, ramp_len)
	var ramp_hyp := sqrt(ramp_len * ramp_len + deck_h * deck_h)
	var deck_w := 8.2

	var fo_root := Node3D.new()
	fo_root.name = "SuncrestFlyover"
	fo_root.position = Vector3(fo_mid.x, base_y, fo_mid.y)
	fo_root.rotation.y = fo_yaw
	_street_root.add_child(fo_root)
	var fo_xf := Transform3D(Basis(Vector3.UP, fo_yaw), fo_root.position)
	var fo_sb := StaticBody3D.new()
	fo_sb.collision_layer = 1; fo_sb.collision_mask = 3
	fo_root.add_child(fo_sb)

	# Elevated Center Deck (smooth +5.5m above Harborview Road!)
	_add_batched_wall("stone", fo_xf, fo_sb, Vector3(0.0, deck_h - 0.35, 0.0), Vector3(deck_w, 0.7, span_len))
	_push_batch_box("concrete", fo_xf * Transform3D(Basis(), Vector3(0.0, deck_h + 0.02, 0.0)), Vector3(deck_w - 0.8, 0.08, span_len))
	for side_x in [-deck_w * 0.5 + 0.22, deck_w * 0.5 - 0.22]:
		_add_batched_wall("concrete", fo_xf, fo_sb, Vector3(float(side_x), deck_h + 0.45, 0.0), Vector3(0.35, 0.9, span_len))
		# Flyover streetlamps every 28m
		for lz in range(-int(span_len * 0.4), int(span_len * 0.4) + 1, 28):
			_push_batch_box("trim", fo_xf * Transform3D(Basis(), Vector3(float(side_x), deck_h + 2.4, float(lz))), Vector3(0.16, 3.8, 0.16))
			_push_batch_box("lamp_glow", fo_xf * Transform3D(Basis(), Vector3(float(side_x) * 0.82, deck_h + 4.3, float(lz))), Vector3(0.85, 0.14, 0.32))

	# Support Concrete Piers clear of Harborview crossroad (leave center -22..+22m wide open!)
	for pz in [-52.0, -28.0, 28.0, 52.0]:
		for px in [-2.8, 2.8]:
			_add_batched_wall("concrete", fo_xf, fo_sb, Vector3(float(px), deck_h * 0.5 - 0.2, float(pz)), Vector3(1.1, deck_h - 0.2, 1.3))

	# Smooth West & East Approach Ramps + Side Barriers + Solid Ramp Underside
	for end_s in [-1.0, 1.0]:
		var sgn := float(end_s)
		var rc := Vector3(0.0, deck_h * 0.5 - 0.25, sgn * (span_len * 0.5 + ramp_len * 0.5))
		var r_basis := Basis(Vector3.RIGHT, sgn * ramp_slope)
		var r_xf := Transform3D(r_basis, rc)
		_push_batch_box("stone", fo_xf * r_xf, Vector3(deck_w, 0.6, ramp_hyp))
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new(); rbs.size = Vector3(deck_w, 0.6, ramp_hyp)
		rcs.shape = rbs; rcs.transform = r_xf
		fo_sb.add_child(rcs)
		for side_x in [-deck_w * 0.5 + 0.22, deck_w * 0.5 - 0.22]:
			var b_xf := Transform3D(r_basis, rc + Vector3(float(side_x), 0.72, 0.0))
			_push_batch_box("concrete", fo_xf * b_xf, Vector3(0.35, 0.85, ramp_hyp))
			var bcs := CollisionShape3D.new()
			var bbs := BoxShape3D.new(); bbs.size = Vector3(0.35, 0.85, ramp_hyp)
			bcs.shape = bbs; bcs.transform = b_xf
			fo_sb.add_child(bcs)

	var fo_lbl := Label3D.new()
	fo_lbl.text = "SUNCREST EXPRESS FLYOVER"
	fo_lbl.font_size = 36; fo_lbl.pixel_size = 0.011
	fo_lbl.modulate = Color(1.0, 0.96, 0.72); fo_lbl.outline_size = 8
	fo_lbl.position = Vector3(0.0, deck_h + 2.8, 0.0)
	fo_root.add_child(fo_lbl)
	flyover_count = 1


func _build_speed_breakers(home_pos: Vector3, garden_pos: Vector3) -> void:
	# 8 Realistic Convex Indian Speed Breakers ("Bumpers") near Society Gate, School, Hospital & Shopping Plaza!
	var hints := [
		Vector2(home_pos.x, home_pos.z + 24.0),          # Outside Suncrest Residency Gate
		Vector2(garden_pos.x - 16.0, garden_pos.z + 18.0), # Suncrest Central Park Crossing
		Vector2(95.0, -172.0),                           # Global Knowledge School Zone
		Vector2(-100.0, -120.0),                         # Harborview Rd North Crossing
		Vector2(-95.0, 95.0),                            # Westview Main Crossing
		Vector2(130.0, 324.0),                           # Parkway Hospital / Shopping Zone
		Vector2(-245.0, 344.0),                          # Parkway West Approach
		Vector2(290.0, 314.0),                           # Parkway East Approach
	]
	var sb_body := StaticBody3D.new()
	sb_body.collision_layer = 1; sb_body.collision_mask = 3
	_street_root.add_child(sb_body)

	for h2 in hints:
		var st := _nearest_street_info(float(h2.x), float(h2.y))
		var pt: Vector2 = st.closest_pt
		var yaw := atan2(st.road_dir.x, st.road_dir.y)
		var gy := _sample_ground_y(Vector3(pt.x, 0.0, pt.y))
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(pt.x, gy, pt.y))
		var bw := 6.6
		var bl := 1.45
		var bh := 0.115

		# Smooth 6-point rounded convex arch collision profile so wheels ride up & over realistically at any speed!
		var cv := ConvexPolygonShape3D.new()
		var hw := bw * 0.5
		cv.points = PackedVector3Array([
			Vector3(-hw, 0.0, -bl * 0.5), Vector3(hw, 0.0, -bl * 0.5),
			Vector3(-hw, 0.0,  bl * 0.5), Vector3(hw, 0.0,  bl * 0.5),
			Vector3(-hw, bh * 0.72, -bl * 0.24), Vector3(hw, bh * 0.72, -bl * 0.24),
			Vector3(-hw, bh * 0.72,  bl * 0.24), Vector3(hw, bh * 0.72,  bl * 0.24),
			Vector3(-hw, bh, 0.0), Vector3(hw, bh, 0.0),
		])
		var cs := CollisionShape3D.new()
		cs.shape = cv; cs.transform = xf
		sb_body.add_child(cs)

		# Yellow & black alternating Indian speed-breaker visual strips
		for seg_i in range(-3, 4):
			var key := "awning" if (absi(seg_i) % 2 == 0) else "trim"
			var col := Color(0.96, 0.78, 0.12)
			_push_batch_box(key, xf * Transform3D(Basis(), Vector3(float(seg_i) * 0.90, bh * 0.45, 0.0)), Vector3(0.86, bh * 0.9, bl * 0.92), col)

		speed_breakers.append({"pos": Vector3(pt.x, gy, pt.y), "radius": 2.2, "height": bh})
		bumper_count += 1


func _build_realistic_potholes() -> void:
	# Sparse, realistic monsoon-wear asphalt patches ONLY at 5 documented Westview/Parkway spots (NEVER spammed!)
	var ph_spots := [
		{"hint": Vector2(182.0, 323.0), "rx": 1.45, "rz": 1.15, "depth": 0.04},
		{"hint": Vector2(-218.0, 342.0), "rx": 1.65, "rz": 1.25, "depth": 0.045},
		{"hint": Vector2(-102.0, -52.0), "rx": 1.35, "rz": 1.05, "depth": 0.038},
		{"hint": Vector2(-65.0, -148.0), "rx": 1.25, "rz": 0.95, "depth": 0.035},
		{"hint": Vector2(58.0, 327.0),   "rx": 1.50, "rz": 1.10, "depth": 0.042},
	]
	for i in ph_spots.size():
		var sp: Dictionary = ph_spots[i]
		var st := _nearest_street_info(float(sp.hint.x), float(sp.hint.y))
		var pt: Vector2 = st.closest_pt
		var gy := _sample_ground_y(Vector3(pt.x, 0.0, pt.y))
		var rx := float(sp.rx); var rz := float(sp.rz)

		# Build irregular organic polygon ring pothole mesh (never a square!) flush on asphalt
		var sm := ArrayMesh.new()
		var st_tool := SurfaceTool.new()
		st_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring_pts := []
		for k in 9:
			var ang := float(k) * TAU / 9.0
			var j := 0.72 + 0.35 * sin(ang * 3.0 + float(i) * 1.7)
			ring_pts.append(Vector3(cos(ang) * rx * j, 0.014, sin(ang) * rz * j))
		var center_v := Vector3(0.0, -0.015, 0.0)
		for k in 9:
			var a: Vector3 = ring_pts[k]
			var b: Vector3 = ring_pts[(k + 1) % 9]
			st_tool.set_normal(Vector3.UP); st_tool.add_vertex(center_v)
			st_tool.set_normal(Vector3.UP); st_tool.add_vertex(a)
			st_tool.set_normal(Vector3.UP); st_tool.add_vertex(b)
		st_tool.commit(sm)

		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = _pothole_mat
		mi.position = Vector3(pt.x, gy, pt.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_street_root.add_child(mi)

		potholes.append({"pos": Vector3(pt.x, gy, pt.y), "radius": maxf(rx, rz), "depth": float(sp.depth)})
		pothole_count += 1


func query_road_bumper_at(pos: Vector3) -> Dictionary:
	for sb in speed_breakers:
		var sp: Vector3 = sb.pos
		if absf(pos.y - sp.y) < 1.2 and Vector2(pos.x - sp.x, pos.z - sp.z).length() < float(sb.radius):
			return {"kind": "bumper", "height": float(sb.height)}
	for ph in potholes:
		var pp: Vector3 = ph.pos
		if absf(pos.y - pp.y) < 1.2 and Vector2(pos.x - pp.x, pos.z - pp.z).length() < float(ph.radius):
			return {"kind": "pothole", "depth": float(ph.depth)}
	return {}


func _build_suncrest_central_park(pos: Vector3, yaw: float) -> void:
	# Authentic Fenced Neighborhood Park opposite Suncrest Residency (36m x 28m)
	var gh := _sample_ground_y(pos)
	var root := Node3D.new()
	root.position = Vector3(pos.x, gh, pos.z)
	root.rotation.y = yaw
	_buildings_root.add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, yaw), root.position)

	# Manicured Green Lawn + Brick Walking Perimeter Path
	var lawn := _make_vis_box(Vector3(34.0, 0.14, 26.0), _mat_park_grass)
	lawn.position = Vector3(0.0, 0.07, 0.0)
	root.add_child(lawn)
	_push_batch_box("concrete", xf * Transform3D(Basis(), Vector3(0.0, 0.16, 0.0)), Vector3(2.8, 0.08, 25.0))
	_push_batch_box("concrete", xf * Transform3D(Basis(), Vector3(0.0, 0.16, 0.0)), Vector3(33.0, 0.08, 2.8))

	# Low Ornamental Park Wall + Entry Gate Sign + Wooden Park Benches & Gazebo
	_push_batch_box("lal_brick", xf * Transform3D(Basis(), Vector3(-11.0, 0.65, 13.0)), Vector3(11.0, 1.3, 0.35))
	_push_batch_box("lal_brick", xf * Transform3D(Basis(), Vector3(11.0, 0.65, 13.0)), Vector3(11.0, 1.3, 0.35))
	_push_batch_box("trim", xf * Transform3D(Basis(), Vector3(0.0, 3.3, 13.0)), Vector3(6.5, 0.85, 0.3))
	var glbl := Label3D.new()
	glbl.text = "CENTRAL PARK GARDEN"
	glbl.font_size = 44
	glbl.pixel_size = 0.011
	glbl.modulate = Color(0.55, 1.0, 0.62)
	glbl.outline_size = 9
	glbl.position = Vector3(0.0, 3.3, 13.22)
	root.add_child(glbl)

	# Central Gazebo Canopy & 4 Park Benches
	_push_batch_box("concrete", xf * Transform3D(Basis(), Vector3(0.0, 0.25, 0.0)), Vector3(4.6, 0.3, 4.6))
	for gx in [-1.8, 1.8]:
		for gz in [-1.8, 1.8]:
			_push_batch_box("trim", xf * Transform3D(Basis(), Vector3(gx, 1.6, gz)), Vector3(0.16, 2.8, 0.16))
	_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(0.0, 3.05, 0.0)), Vector3(5.2, 0.25, 5.2), Color(0.16, 0.64, 0.32))
	for bx in [-9.0, 9.0]:
		for bz in [-6.0, 6.0]:
			_push_batch_box("wood", xf * Transform3D(Basis(), Vector3(bx, 0.45, bz)), Vector3(2.2, 0.42, 0.65))


func _build_masjid_landmark(mname: String, pos: Vector3, yaw: float, w: float, d: float) -> void:
	# Authentic White & Emerald Marble Masjid with Central Dome, Minaret & Enterable Courtyard Lobby
	var gh := _sample_ground_y(pos)
	var root := Node3D.new()
	root.position = Vector3(pos.x, gh, pos.z)
	root.rotation.y = yaw
	_buildings_root.add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, yaw), root.position)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; root.add_child(sb)

	_add_batched_wall("concrete", xf, sb, Vector3(0.0, 3.2, -2.0), Vector3(w, 6.4, d - 4.0))
	_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(0.0, 6.6, -2.0)), Vector3(w + 0.5, 0.45, d - 3.5), Color(0.12, 0.58, 0.36))
	# Dome + Minaret Spire
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 3.2; sm.height = 5.4; sm.radial_segments = 14; sm.rings = 8
	dome.mesh = sm; dome.material_override = _mat_dome_white
	dome.position = Vector3(0.0, 7.6, -2.0); dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dome)
	var minar := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.65; cm.bottom_radius = 0.95; cm.height = 13.0; cm.radial_segments = 10
	minar.mesh = cm; minar.material_override = _mat_dome_white
	minar.position = Vector3(w * 0.42, 6.5, d * 0.35); minar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(minar)

	var mlbl := Label3D.new()
	mlbl.text = "%s (%dm x %dm)" % [mname, roundi(w), roundi(d)]
	mlbl.font_size = 46; mlbl.pixel_size = 0.0115
	mlbl.modulate = Color(0.68, 1.0, 0.78); mlbl.outline_size = 10
	mlbl.position = Vector3(0.0, 5.5, d * 0.5 - 1.5)
	root.add_child(mlbl)


func _add_tank_prop(parent: Node3D, lpos: Vector3) -> void:
	var tm := MeshInstance3D.new()
	var cyl := CylinderMesh.new(); cyl.top_radius = 0.65; cyl.bottom_radius = 0.68; cyl.height = 1.35; cyl.radial_segments = 10
	tm.mesh = cyl; tm.material_override = _mat_tank_blue; tm.position = lpos
	tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tm)


func _spawn_detailed_thelas(home_pos: Vector3, garden_pos: Vector3) -> void:
	# Authentic Indian Street Food & Chai Stalls (Thelas!) with wheels, canopies, kettles, glass display & vendor NPCs!
	var stall_defs := [
		{"name": "Chai & Vada Pav Stall", "item": "Hot Masala Chai & Vada Pav", "col": Color(0.88, 0.22, 0.16), "hint": Vector2(home_pos.x + 22.0, home_pos.z + 21.0)},
		{"name": "Pani-Puri & Chaat Stall", "item": "Spicy Ragda Pani-Puri", "col": Color(0.18, 0.68, 0.34), "hint": Vector2(garden_pos.x + 20.0, garden_pos.z + 18.0)},
		{"name": "Fresh Fruit & Juice Stall", "item": "Fresh Cut Fruit & Juices", "col": Color(0.95, 0.66, 0.12), "hint": Vector2(home_pos.x - 32.0, home_pos.z + 22.0)},
		{"name": "Midtown Dabeli Stall", "item": "Butter Dabeli", "col": Color(0.20, 0.52, 0.88), "hint": Vector2(-120.0, -78.0)},
		{"name": "Highway Juice & Chai Stall", "item": "Sugarcane Juice", "col": Color(0.24, 0.78, 0.44), "hint": Vector2(-60.0, 295.0)},
		{"name": "Samosa & Snacks Stall", "item": "Crispy Samosa", "col": Color(0.86, 0.38, 0.18), "hint": Vector2(275.0, 305.0)},
		{"name": "Cold Coco & Lassi Stall", "item": "Chilled Cold Coco", "col": Color(0.58, 0.32, 0.16), "hint": Vector2(335.0, 302.0)},
		{"name": "Ice Dish & Bhel Stall", "item": "Bhel & Snow Cone", "col": Color(0.76, 0.28, 0.82), "hint": Vector2(40.0, -142.0)},
	]
	for sd in stall_defs:
		var st := _nearest_street_info(float(sd.hint.x), float(sd.hint.y))
		var sp2: Vector2 = st.closest_pt
		var perp := Vector2(-st.road_dir.y, st.road_dir.x)
		# Place cleanly on road shoulder curb (5.6m off road centerline) facing the street!
		var side_sign := 1.0 if ((sd.hint - sp2).dot(perp) >= 0.0) else -1.0
		var pos2 := sp2 + perp * (5.6 * side_sign)
		if _nearest_road_dist(pos2.x, pos2.y) < 4.3:
			pos2 = sp2 + perp * (6.2 * side_sign)
		var pos3 := Vector3(pos2.x, _sample_ground_y(Vector3(pos2.x, 0.0, pos2.y)), pos2.y)
		var face_yaw := atan2(-perp.x * side_sign, -perp.y * side_sign)
		_spawn_single_thela_cart(str(sd.name), str(sd.item), sd.col, pos3, face_yaw)
		thela_count += 1


func _spawn_single_thela_cart(tname: String, item: String, accent: Color, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	_buildings_root.add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)

	# Heavy Wooden & Steel Pushcart Bed (2.3m x 1.15m) + Side Push Handles
	_push_batch_box("wood", xf * Transform3D(Basis(), Vector3(0.0, 0.88, 0.0)), Vector3(2.35, 0.26, 1.15))
	_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(0.0, 0.65, 0.0)), Vector3(2.25, 0.28, 1.05), accent)
	_push_batch_box("wood", xf * Transform3D(Basis(), Vector3(-1.35, 0.90, 0.36)), Vector3(0.55, 0.06, 0.06))
	_push_batch_box("wood", xf * Transform3D(Basis(), Vector3(-1.35, 0.90, -0.36)), Vector3(0.55, 0.06, 0.06))

	# 4 Corner Steel Canopy Poles supporting Striped Cloth Canopy + Warm Glowing Hanging Bulb
	for px in [-1.08, 1.08]:
		for pz in [-0.50, 0.50]:
			_push_batch_box("trim", xf * Transform3D(Basis(), Vector3(px, 1.62, pz)), Vector3(0.05, 1.45, 0.05))
	var canopy := _make_vis_box(Vector3(2.55, 0.10, 1.45), _mat_thela_canopy)
	canopy.position = Vector3(0.0, 2.36, 0.0)
	root.add_child(canopy)
	_push_batch_box("lamp_glow", xf * Transform3D(Basis(), Vector3(0.0, 2.22, 0.0)), Vector3(0.18, 0.16, 0.18))

	# 4 Spoked Pushcart Wheels touching curb
	var w_mesh := CylinderMesh.new(); w_mesh.top_radius = 0.28; w_mesh.bottom_radius = 0.28; w_mesh.height = 0.08; w_mesh.radial_segments = 10
	for wx in [-0.82, 0.82]:
		for wz in [-0.58, 0.58]:
			var wm := MeshInstance3D.new(); wm.mesh = w_mesh; wm.material_override = _mat_dark_trim
			wm.rotation.x = PI * 0.5; wm.position = Vector3(wx, 0.28, wz)
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(wm)

	# Glass Showcase Display Box, Brass Chai Kettle & Colorful Ingredient Jars + 2 Stools!
	_push_batch_box("glass", xf * Transform3D(Basis(), Vector3(-0.45, 1.25, 0.12)), Vector3(0.85, 0.46, 0.55))
	var pot := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.18; pm.bottom_radius = 0.22; pm.height = 0.34; pm.radial_segments = 8
	pot.mesh = pm; pot.material_override = _mat_brass; pot.position = Vector3(0.45, 1.18, 0.0)
	pot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(pot)
	for jx in [0.80, 0.96]:
		_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(jx, 1.14, 0.15)), Vector3(0.12, 0.22, 0.12), Color(0.95, 0.42, 0.15))
	for sx in [-0.55, 0.55]:
		_push_batch_box("awning", xf * Transform3D(Basis(), Vector3(sx, 0.24, 0.92)), Vector3(0.32, 0.44, 0.32), accent)

	# Crisp Signboard & Standing Thela Vendor NPC
	var tlbl := Label3D.new()
	tlbl.text = "%s\n(%s)" % [tname, item]
	tlbl.font_size = 28; tlbl.pixel_size = 0.0082
	tlbl.modulate = Color(1.0, 0.96, 0.72); tlbl.outline_size = 7
	tlbl.position = Vector3(0.0, 2.75, 0.55)
	tlbl.visibility_range_end = 55.0
	root.add_child(tlbl)

	var vendor_local := Vector3(0.0, 0.0, -0.85)
	var vendor := _spawn_shopkeeper_mesh(root, vendor_local, accent)
	var vendor_w := xf * Vector3(0.0, 0.0, 1.0)
	shopkeepers.append({
		"id": "thela_" + tname.to_snake_case(),
		"shop_name": "%s (%s)" % [tname, item],
		"cat": "thela",
		"address": "Suncrest Street Stall",
		"rating": 4.9,
		"pos": vendor_w,
		"node": vendor.root,
		"rig": vendor.rig,
		"arm_r": vendor.arm_r,
		"phase": float(shopkeepers.size()) * 1.1,
	})


func _spawn_parked_autos(home_pos: Vector3, garden_pos: Vector3) -> void:
	# Authentic Indian Yellow & Black Auto-Rickshaws parked beside curbs!
	for i in 6:
		var pt_hint := Vector2(home_pos.x - 18.0 + float(i) * 14.0, home_pos.z + 20.0) if i < 3 else Vector2(garden_pos.x + float(i) * 28.0, garden_pos.z + 16.0)
		var st := _nearest_street_info(pt_hint.x, pt_hint.y)
		var sp2: Vector2 = st.closest_pt
		var perp := Vector2(-st.road_dir.y, st.road_dir.x)
		var ap2 := sp2 + perp * 6.2
		var ay := _sample_ground_y(Vector3(ap2.x, 0.0, ap2.y))
		var axf := Transform3D(Basis(Vector3.UP, atan2(st.road_dir.x, st.road_dir.y)), Vector3(ap2.x, ay, ap2.y))
		_push_batch_box("awning", axf * Transform3D(Basis(), Vector3(0.0, 0.55, 0.0)), Vector3(1.25, 0.65, 2.35), Color(0.96, 0.78, 0.12))
		_push_batch_box("trim", axf * Transform3D(Basis(), Vector3(0.0, 1.25, -0.1)), Vector3(1.28, 0.78, 2.2))
		_push_batch_box("glass", axf * Transform3D(Basis(), Vector3(0.0, 1.18, 1.02)), Vector3(1.05, 0.52, 0.08))


func _generate_suncrest_row_houses(existing_b: Array, hero_centers: Array[Vector2]) -> Array:
	# Populate Suncrest's actual 39 OSM street lanes around (-41, -110) with realistic 18.7x9.9m & 11.1x12.7m row houses!
	var out: Array = []
	var placed_pts: Array[Vector2] = hero_centers.duplicate()
	for eb in existing_b:
		placed_pts.append(Vector2(float(eb.cx), float(eb.cz)))

	var idx := 0
	for r in _osm_roads_cache:
		if str(r.get("type", "")) != "residential":
			continue
		var pts: Array = r.get("pts", [])
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			if a.distance_to(Vector2(-41.0, -110.0)) > 235.0:
				continue
			var seg := b - a
			var slen := seg.length()
			if slen < 14.0:
				continue
			var dir := seg.normalized()
			var perp := Vector2(-dir.y, dir.x)
			for side in [-1.0, 1.0]:
				var side_f: float = float(side)
				var steps := mini(4, int(slen / 16.0))
				for k in steps:
					var cand: Vector2 = a + dir * (float(k) * 16.0 + 8.0) + perp * (11.5 * side_f)
					if _inside_society_footprint(cand.x, cand.y):
						continue
					if _nearest_road_dist(cand.x, cand.y) < 7.8 or _too_close_2d(cand, placed_pts, 14.5):
						continue
					placed_pts.append(cand)
					var w := 11.1 if (idx % 2 == 0) else 15.2
					var d := 12.7 if (idx % 2 == 0) else 9.9
					var hw := w * 0.5; var hd := d * 0.5
					var ang := atan2(dir.x, dir.y)
					var poly := []
					for c2 in [Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)]:
						var c2_v: Vector2 = c2
						var rc: Vector2 = c2_v.rotated(-ang)
						poly.append([snappedf(rc.x, 0.05), snappedf(rc.y, 0.05)])
					idx += 1
					out.append({"id": "suncrest_house_%d" % idx, "cx": cand.x, "cz": cand.y, "w": w, "d": d, "kind": "house", "name": "", "poly": poly})
					if out.size() >= 65:
						return out
	return out


func _inside_society_footprint(px: float, pz: float) -> bool:
	return absf(px - _society_center_xz.x) < 78.0 and absf(pz - _society_center_xz.y) < 88.0


func _too_close_2d(p: Vector2, arr: Array[Vector2], min_d: float) -> bool:
	for o in arr:
		if p.distance_to(o) < min_d:
			return true
	return false


func _nearest_road_dist(px: float, pz: float, arterial_only: bool = false) -> float:
	var best2 := 1e12
	for r in _osm_roads_cache:
		if arterial_only and not (str(r.get("type", "")) in ["tertiary", "secondary", "primary"]):
			continue
		var pts: Array = r.get("pts", [])
		for i in range(pts.size() - 1):
			var a: Array = pts[i]; var b: Array = pts[i + 1]
			var ax := float(a[0]); var az := float(a[1])
			var bx := float(b[0]); var bz := float(b[1])
			var dx := bx - ax; var dz := bz - az
			var l2 := dx * dx + dz * dz
			var t := clampf(((px - ax) * dx + (pz - az) * dz) / l2, 0.0, 1.0) if l2 > 0.001 else 0.0
			var qx := ax + dx * t; var qz := az + dz * t
			var d2 := (px - qx) * (px - qx) + (pz - qz) * (pz - qz)
			if d2 < best2:
				best2 = d2
	return sqrt(best2)


func _build_merged_osm_buildings(osm_buildings: Array, used_ids: Dictionary, hero_centers: Array[Vector2]) -> int:
	var st_wall := SurfaceTool.new(); st_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_roof := SurfaceTool.new(); st_roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_glass := SurfaceTool.new(); st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var sb := StaticBody3D.new()
	sb.name = "OsmBuildingsPhysics"
	sb.collision_layer = 1
	sb.collision_mask = 3
	_bg_buildings_root.add_child(sb)

	var palettes := [
		Color(0.92, 0.88, 0.80),
		Color(0.88, 0.78, 0.68),
		Color(0.84, 0.86, 0.90),
		Color(0.90, 0.72, 0.64),
		Color(0.82, 0.88, 0.82),
	]
	var tank_xforms: Array[Transform3D] = []
	var ledge_xforms: Array[Transform3D] = []

	var count := 0
	for i in osm_buildings.size():
		var b: Dictionary = osm_buildings[i]
		var bid := str(b.get("id", ""))
		if used_ids.has(bid):
			continue
		var cx := float(b.get("cx", 0.0)); var cz := float(b.get("cz", 0.0))
		if absf(cx) > 485.0 or absf(cz) > 485.0 or _inside_society_footprint(cx, cz):
			continue
		if _too_close_2d(Vector2(cx, cz), hero_centers, 16.0):
			continue
		if _nearest_road_dist(cx, cz) < 5.5 or _nearest_road_dist(cx, cz, true) < 11.5:
			continue

		var poly: Array = b.get("poly", [])
		if poly.size() < 3:
			continue

		var pts2: Array[Vector2] = []
		var hit_art := false
		var signed_area := 0.0
		for v in poly:
			var vp := Vector2(float(v[0]), float(v[1]))
			if _nearest_road_dist(cx + vp.x, cz + vp.y, true) < 7.8:
				hit_art = true
				break
			pts2.append(vp)
		if hit_art:
			continue
		for k in pts2.size():
			var a2: Vector2 = pts2[k]; var b2: Vector2 = pts2[(k + 1) % pts2.size()]
			signed_area += (a2.x * b2.y - b2.x * a2.y)
		if signed_area < 0.0:
			pts2.reverse()

		var area := absf(signed_area) * 0.5
		var floors := clampi(int(round(1.5 + area / 180.0)), 2, 5) if str(b.get("kind", "")) == "apartments" else clampi(int(round(1.4 + area / 210.0)), 1, 3)
		var h_m := float(floors) * 3.2
		var base_y := _sample_ground_y(Vector3(cx, 0.0, cz)) - 0.15
		var col: Color = palettes[i % palettes.size()]

		var n := pts2.size()
		for k in n:
			var p0: Vector2 = pts2[k]; var p1: Vector2 = pts2[(k + 1) % n]
			var va := Vector3(cx + p0.x, base_y, cz + p0.y)
			var vb := Vector3(cx + p1.x, base_y, cz + p1.y)
			var vc := Vector3(cx + p1.x, base_y + h_m, cz + p1.y)
			var vd := Vector3(cx + p0.x, base_y + h_m, cz + p0.y)
			var edge_c := (vb - va).cross(Vector3.UP)
			var nrm := edge_c.normalized() if edge_c.length_squared() > 0.0001 else Vector3.FORWARD
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(va)
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(vb)
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(vc)
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(va)
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(vc)
			st_wall.set_normal(nrm); st_wall.set_color(col); st_wall.add_vertex(vd)

		# Roof Slab + Parapet Rim + Protruding Rooftop Stair Mumty & Sintex Water Tank!
		var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts2))
		for ti in range(0, tris.size(), 3):
			var r0 := pts2[tris[ti]]; var r1 := pts2[tris[ti + 1]]; var r2 := pts2[tris[ti + 2]]
			st_roof.set_normal(Vector3.UP); st_roof.add_vertex(Vector3(cx + r0.x, base_y + h_m, cz + r0.y))
			st_roof.set_normal(Vector3.UP); st_roof.add_vertex(Vector3(cx + r1.x, base_y + h_m, cz + r1.y))
			st_roof.set_normal(Vector3.UP); st_roof.add_vertex(Vector3(cx + r2.x, base_y + h_m, cz + r2.y))

		var bw := maxf(2.6, float(b.get("w", 8.0))); var bd := maxf(2.6, float(b.get("d", 8.0)))
		# Add protruding mid-floor chhajja balcony ledge & blue rooftop Sintex water tank!
		if floors >= 2:
			ledge_xforms.append(Transform3D(Basis.from_scale(Vector3(bw * 0.72, 0.20, bd * 0.72 + 0.65)), Vector3(cx, base_y + 3.25, cz)))
		tank_xforms.append(Transform3D(Basis(), Vector3(cx + 0.8, base_y + h_m + 0.65, cz - 0.6)))
		count += 1

	var wall_mesh: ArrayMesh = null
	for pair in [
		{"name": "OsmWallsMesh", "st": st_wall, "mat": _mat_plaster},
		{"name": "OsmRoofsMesh", "st": st_roof, "mat": _mat_concrete},
		{"name": "OsmGlassMesh", "st": st_glass, "mat": _mat_glass},
	]:
		var mesh: ArrayMesh = (pair.st as SurfaceTool).commit()
		if mesh and mesh.get_surface_count() > 0:
			if str(pair.name) == "OsmWallsMesh":
				wall_mesh = mesh
			var mi := MeshInstance3D.new()
			mi.name = pair.name; mi.mesh = mesh; mi.material_override = pair.mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 0.0
			_bg_buildings_root.add_child(mi)
	if wall_mesh != null:
		var exact_cs := CollisionShape3D.new()
		exact_cs.shape = wall_mesh.create_trimesh_shape()
		sb.add_child(exact_cs)

	_flush_custom_mm(_bg_buildings_root, "OsmLedgesMM", _unit_box, _mat_concrete, Vector3.ONE, ledge_xforms)
	var tank_cyl := CylinderMesh.new(); tank_cyl.top_radius = 0.62; tank_cyl.bottom_radius = 0.65; tank_cyl.height = 1.25; tank_cyl.radial_segments = 8
	_flush_custom_mm(_bg_buildings_root, "OsmWaterTanksMM", tank_cyl, _mat_tank_blue, Vector3.ONE, tank_xforms)

	return count


func _build_osm_street_furniture_and_loops(roads: Array, osm_buildings: Array, hero_specs: Array) -> void:
	var pole_xforms: Array[Transform3D] = []
	var lamp_xforms: Array[Transform3D] = []
	var cw_xforms: Array[Transform3D] = []

	for r in roads:
		var rtype := str(r.get("type", ""))
		var pts: Array = r.get("pts", [])
		if pts.size() < 2:
			continue
		if rtype in ["tertiary", "secondary", "primary"]:
			var a: Array = pts[0]; var b: Array = pts[pts.size() - 1]
			var ax := float(a[0]); var az := float(a[1]); var bx := float(b[0]); var bz := float(b[1])
			if absf(ax) < 420.0 and absf(az) < 420.0:
				var seg := Vector2(bx - ax, bz - az)
				if seg.length() > 14.0:
					var dir := seg.normalized()
					var perp := Vector2(-dir.y, dir.x)
					var steps := mini(8, int(seg.length() / 42.0))
					var gate_2d := Vector2(society.home_spawn_pos.x, society.home_spawn_pos.z) if society else _society_center_xz
					for s in steps:
						var mp := Vector2(ax, az) + dir * (float(s) * 42.0 + 12.0)
						if absf(mp.x) > 430.0 or absf(mp.y) > 430.0:
							continue
						var s_p := mp + perp * 6.5
						if _inside_society_footprint(s_p.x, s_p.y) or s_p.distance_to(gate_2d) < 18.0:
							continue
						var gh := _sample_ground_y(Vector3(s_p.x, 0.0, s_p.y))
						pole_xforms.append(Transform3D(Basis(), Vector3(s_p.x, gh + 2.4, s_p.y)))
						lamp_xforms.append(Transform3D(Basis(), Vector3(s_p.x, gh + 4.8, s_p.y)))
						if (s % 2) == 0:
							var yaw := atan2(dir.x, dir.y)
							for k in range(-2, 3):
								var cp := mp + perp * (float(k) * 1.4)
								cw_xforms.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(cp.x, gh + 0.03, cp.y)))
		elif rtype == "residential" and pts.size() >= 2 and pole_xforms.size() < 160:
			var ra: Array = pts[0]; var rb: Array = pts[pts.size() - 1]
			var mp_r := Vector2((float(ra[0]) + float(rb[0])) * 0.5, (float(ra[1]) + float(rb[1])) * 0.5)
			var gate_2d_r := Vector2(society.home_spawn_pos.x, society.home_spawn_pos.z) if society else _society_center_xz
			if not _inside_society_footprint(mp_r.x, mp_r.y) and absf(mp_r.x) < 360.0 and absf(mp_r.y) < 360.0:
				var rdir := Vector2(float(rb[0]) - float(ra[0]), float(rb[1]) - float(ra[1]))
				if rdir.length() > 16.0:
					var r_side := Vector2(-rdir.y, rdir.x).normalized() * 4.8
					var lp := mp_r + r_side
					if not _inside_society_footprint(lp.x, lp.y) and lp.distance_to(gate_2d_r) > 18.0:
						var lgh := _sample_ground_y(Vector3(lp.x, 0.0, lp.y))
						pole_xforms.append(Transform3D(Basis(), Vector3(lp.x, lgh + 2.4, lp.y)))
						lamp_xforms.append(Transform3D(Basis(), Vector3(lp.x, lgh + 4.8, lp.y)))

		# Prioritize sidewalk NPC waypoints around Suncrest core (-260..+200, -260..+120) & hero shops!
		if _osm_sidewalk_pts.size() < 26 and pts.size() >= 2:
			var p0: Array = pts[0]
			var px := float(p0[0]); var pz := float(p0[1])
			if absf(px - district_center.x) < 260.0 and absf(pz - district_center.z) < 260.0:
				var p1: Array = pts[1]
				var d2 := Vector2(float(p1[0]) - px, float(p1[1]) - pz)
				if d2.length_squared() > 1.0:
					var side := Vector2(-d2.y, d2.x).normalized() * 4.2
					_osm_sidewalk_pts.append(Vector3(px + side.x, _sample_ground_y(Vector3(px + side.x, 0.0, pz + side.y)), pz + side.y))

	for b in buildings:
		_osm_sidewalk_pts.append(Vector3(b.door_pos.x, _sample_ground_y(b.door_pos), b.door_pos.z + 2.0))
	for hs in hero_specs:
		var dp: Vector3 = hs.pos
		_osm_sidewalk_pts.append(Vector3(dp.x, _sample_ground_y(dp), dp.z + 7.5))

	var rng := RandomNumberGenerator.new()
	rng.seed = 482107
	var trunk_xforms: Array[Transform3D] = []
	var crown_xforms: Array[Transform3D] = []
	var blossom_xforms: Array[Transform3D] = []
	var tries := 0
	while trunk_xforms.size() < 165 and tries < 980:
		tries += 1
		var tx := rng.randf_range(-420.0, 420.0)
		var tz := rng.randf_range(-420.0, 420.0)
		if _nearest_road_dist(tx, tz) < 8.5 or _inside_society_footprint(tx, tz):
			continue
		var hit_b := false
		for b in osm_buildings:
			if absf(tx - float(b.get("cx", 0.0))) < (float(b.get("w", 8.0)) * 0.65 + 2.5) and absf(tz - float(b.get("cz", 0.0))) < (float(b.get("d", 8.0)) * 0.65 + 2.5):
				hit_b = true; break
		if hit_b:
			continue
		var gh := _sample_ground_y(Vector3(tx, 0.0, tz))
		var sc := rng.randf_range(0.88, 1.48)
		var is_blos := (rng.randi() % 4 == 0)
		trunk_xforms.append(Transform3D(Basis.from_scale(Vector3(1.0, sc, 1.0)), Vector3(tx, gh + 1.5 * sc, tz)))
		# Forked primary + secondary limbs
		var br_l := Transform3D(Basis(Vector3.FORWARD, 0.56).scaled(Vector3(0.45, 0.54 * sc, 0.45)), Vector3(tx - 0.46 * sc, gh + 2.85 * sc, tz + 0.12 * sc))
		var br_r := Transform3D(Basis(Vector3.FORWARD, -0.52).scaled(Vector3(0.45, 0.50 * sc, 0.45)), Vector3(tx + 0.44 * sc, gh + 2.75 * sc, tz - 0.10 * sc))
		trunk_xforms.append(br_l)
		trunk_xforms.append(br_r)
		var cr_ang := rng.randf_range(0.0, TAU)
		var target_arr: Array[Transform3D] = blossom_xforms if is_blos else crown_xforms
		target_arr.append(Transform3D(Basis(Vector3.UP, cr_ang).scaled(Vector3(sc * 0.90, sc * 0.62, sc * 0.90)), Vector3(tx, gh + 4.15 * sc, tz)))
		for lobe in 4:
			var la := cr_ang + float(lobe) * TAU / 4.0
			target_arr.append(Transform3D(Basis.from_scale(Vector3(sc * 0.64, sc * 0.48, sc * 0.64)), Vector3(tx + cos(la) * 1.32 * sc, gh + (3.38 + float(lobe % 2) * 0.36) * sc, tz + sin(la) * 1.32 * sc)))

	_flush_custom_mm(_street_root, "SuncrestPolesMM", _unit_box, _mat_pole, Vector3(0.16, 4.8, 0.16), pole_xforms)
	_flush_custom_mm(_street_root, "SuncrestLampsMM", _unit_box, _mat_lamp_glow, Vector3(0.75, 0.16, 0.42), lamp_xforms)
	_flush_custom_mm(_street_root, "SuncrestCrosswalkMM", _unit_box, _mat_concrete, Vector3(0.62, 0.03, 2.2), cw_xforms)

	var cyl := CylinderMesh.new(); cyl.top_radius = 0.20; cyl.bottom_radius = 0.34; cyl.height = 3.0; cyl.radial_segments = 8
	var sph := SphereMesh.new(); sph.radius = 2.3; sph.height = 3.4; sph.radial_segments = 9; sph.rings = 5
	var wind_mat := ShaderMaterial.new()
	wind_mat.shader = _mat_foliage.get_meta("wind_shader") as Shader
	var blos_sh := Shader.new()
	blos_sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying float v_h;
void vertex() {
	v_h = clamp(VERTEX.y * 0.4 + 0.5, 0.0, 1.0);
	float ph = float(INSTANCE_ID) * 0.71;
	VERTEX.x += sin(TIME * 1.7 + ph) * 0.09 * v_h;
	VERTEX.z += cos(TIME * 1.4 + ph) * 0.06 * v_h;
}
void fragment() {
	ALBEDO = mix(vec3(0.92, 0.46, 0.58), vec3(1.0, 0.84, 0.88), v_h);
	ROUGHNESS = 0.68;
}
"""
	var blos_mat := ShaderMaterial.new()
	blos_mat.shader = blos_sh
	_flush_custom_mm(_street_root, "NeemTrunksMM", cyl, _mat_trunk, Vector3.ONE, trunk_xforms)
	_flush_custom_mm(_street_root, "NeemCanopyMM", sph, wind_mat, Vector3.ONE, crown_xforms)
	_flush_custom_mm(_street_root, "CityBlossomsMM", sph, blos_mat, Vector3.ONE, blossom_xforms)


func _flush_custom_mm(parent: Node3D, mname: String, mesh_res: Mesh, mat: Material, scl: Vector3, xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mname
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 0.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh_res
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i] * Transform3D(Basis.from_scale(scl), Vector3.ZERO))
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)


func _accent_for_cat(cat: String) -> Color:
	match cat:
		"cafe": return Color(0.92, 0.50, 0.16)
		"auto": return Color(0.92, 0.20, 0.24)
		"bank": return Color(0.18, 0.54, 0.94)
		_: return Color(0.16, 0.78, 0.50)


func _push_batch_box(key: String, world_xf: Transform3D, size_v: Vector3, col: Color = Color.WHITE) -> void:
	if not _batch_xforms.has(key):
		_batch_xforms[key] = []
		_batch_colors[key] = []
	var scaled_xf := world_xf * Transform3D(Basis.from_scale(size_v), Vector3.ZERO)
	(_batch_xforms[key] as Array).append(scaled_xf)
	(_batch_colors[key] as Array).append(col)


func _flush_batch(parent: Node3D, key: String, mat: Material, use_colors: bool = false) -> void:
	var xforms: Array = _batch_xforms.get(key, [])
	if xforms.is_empty():
		return
	var cols: Array = _batch_colors.get(key, [])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CityBatch_" + key
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 0.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.mesh = _unit_box
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if use_colors and i < cols.size():
			mm.set_instance_color(i, cols[i])
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)


func _spawn_enterable_building(sp: Dictionary) -> void:
	var bpos: Vector3 = sp.pos
	var gh := _sample_ground_y(bpos)
	var bnode := Node3D.new()
	bnode.position = Vector3(bpos.x, gh, bpos.z)
	bnode.rotation.y = float(sp.yaw)
	_buildings_root.add_child(bnode)

	var b_xf := Transform3D(Basis(Vector3.UP, float(sp.yaw)), bnode.position)

	var w: float = float(sp.w)
	var d: float = float(sp.d)
	var floors: int = int(sp.floors)
	var gf_h := 3.8
	var uf_h := float(floors - 1) * 3.2
	var wall_t := 0.35
	var accent: Color = sp.accent

	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 3
	bnode.add_child(sb)

	var hw := w * 0.5; var hd := d * 0.5
	var side_w := (w - DOOR_WIDTH) * 0.5

	_add_batched_wall("brick", b_xf, sb, Vector3(-hw + wall_t * 0.5, gf_h * 0.5, 0.0), Vector3(wall_t + 0.08, gf_h, d + 0.08))
	_add_batched_wall("brick", b_xf, sb, Vector3(hw - wall_t * 0.5, gf_h * 0.5, 0.0), Vector3(wall_t + 0.08, gf_h, d + 0.08))
	_add_batched_wall("brick", b_xf, sb, Vector3(0.0, gf_h * 0.5, -hd + wall_t * 0.5), Vector3(w + 0.08, gf_h, wall_t + 0.08))

	var front_z := hd - wall_t * 0.5
	for sgn_v in [-1.0, 1.0]:
		var sgn := float(sgn_v)
		var fx: float = sgn * (DOOR_WIDTH * 0.5 + side_w * 0.5)
		_add_batched_wall("stone", b_xf, sb, Vector3(fx, 0.45, front_z), Vector3(side_w, 0.9, wall_t))
		_add_batched_wall("glass", b_xf, sb, Vector3(fx, 2.0, front_z), Vector3(side_w - 0.1, 2.1, 0.12))
		_add_batched_wall("brick", b_xf, sb, Vector3(fx, 3.4, front_z), Vector3(side_w, 0.8, wall_t))

	_add_batched_wall("trim", b_xf, sb, Vector3(0.0, 3.4, front_z), Vector3(DOOR_WIDTH + 0.2, 0.85, wall_t))
	for dsgn_v in [-1.0, 1.0]:
		var dsgn := float(dsgn_v)
		_push_batch_box("trim", b_xf * Transform3D(Basis(), Vector3(dsgn * (DOOR_WIDTH * 0.5), DOOR_HEIGHT * 0.5, front_z)), Vector3(0.14, DOOR_HEIGHT, 0.22))

	var awn_xf := b_xf * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.0, 3.12, hd + 0.68))
	_push_batch_box("awning", awn_xf, Vector3(minf(w * 0.72, 11.5), 0.18, 1.45), accent)
	_push_batch_box("trim", b_xf * Transform3D(Basis(), Vector3(0.0, 4.18, hd + 0.12)), Vector3(minf(w - 0.8, 12.2), 0.98, 0.20))

	var slbl := Label3D.new()
	slbl.text = str(sp.name)
	slbl.font_size = 46; slbl.pixel_size = 0.0115
	slbl.modulate = Color(1.0, 0.97, 0.86); slbl.outline_size = 10
	slbl.outline_modulate = Color(0.02, 0.03, 0.06)
	slbl.position = Vector3(0.0, 4.18, hd + 0.28)
	bnode.add_child(slbl)

	if uf_h > 0.5:
		_add_batched_wall("apt_wall", b_xf, sb, Vector3(0.0, gf_h + uf_h * 0.5, 0.0), Vector3(w + 0.1, uf_h, d + 0.1))
		for f in range(1, floors):
			var fy := gf_h + float(f - 1) * 3.2
			_push_batch_box("concrete", b_xf * Transform3D(Basis(), Vector3(0.0, fy, hd + 0.55)), Vector3(w * 0.82, 0.20, 1.15))
		_push_batch_box("stone", b_xf * Transform3D(Basis(), Vector3(0.0, gf_h + uf_h + 0.18, 0.0)), Vector3(w + 0.45, 0.36, d + 0.45))
		_add_tank_prop(bnode, Vector3(2.0, gf_h + uf_h + 0.65, -1.5))

	_push_batch_box("concrete", b_xf * Transform3D(Basis(), Vector3(0.0, gf_h - 0.12, 0.0)), Vector3(w - 0.1, 0.25, d - 0.1))

	var interior := Node3D.new()
	interior.name = "InteriorRoom"; interior.visible = false
	bnode.add_child(interior)

	var ifloor := _make_vis_box(Vector3(w - wall_t * 2.0, 0.08, d - wall_t * 2.0), _mat_tile)
	ifloor.position = Vector3(0.0, 0.04, 0.0)
	interior.add_child(ifloor)

	for lx in [-minf(w * 0.24, 3.0), minf(w * 0.24, 3.0)]:
		var lstrip := _make_vis_box(Vector3(1.6, 0.06, minf(d * 0.55, 6.0)), _mat_ceil_glow)
		lstrip.position = Vector3(lx, gf_h - 0.26, 0.0)
		interior.add_child(lstrip)

	var wall_lbl := Label3D.new()
	wall_lbl.text = "%s\nPRESS [E] AT COUNTER" % str(sp.name).to_upper()
	wall_lbl.font_size = 30; wall_lbl.pixel_size = 0.0082
	wall_lbl.modulate = accent.lerp(Color.WHITE, 0.55); wall_lbl.outline_size = 6
	wall_lbl.position = Vector3(0.0, 2.55, -hd + 0.45)
	interior.add_child(wall_lbl)

	var cat := str(sp.cat)
	var clerk_local := Vector3(0.0, 0.0, -hd + 2.2)
	_populate_interior_by_cat(interior, w, d, cat, accent, clerk_local)
	var clerk := _spawn_shopkeeper_mesh(interior, clerk_local, accent)

	var world_door := b_xf * Vector3(0.0, 0.0, hd + 0.8)
	var world_clerk := b_xf * (clerk_local + Vector3(0.0, 0.0, 1.5))

	buildings.append({
		"id": str(sp.id), "name": str(sp.name), "cat": cat,
		"address": str(sp.get("addr", "")), "rating": 0.0,
		"pos": bnode.position, "door_pos": world_door, "clerk_pos": world_clerk,
		"root": bnode, "interior": interior, "sign_lbl": slbl,
	})
	shopkeepers.append({
		"id": str(sp.id), "shop_name": str(sp.name), "cat": cat,
		"address": str(sp.get("addr", "")), "rating": 0.0,
		"pos": world_clerk, "node": clerk.root, "rig": clerk.rig, "arm_r": clerk.arm_r,
		"phase": float(buildings.size()) * 1.3,
	})


func _populate_interior_by_cat(interior: Node3D, w: float, d: float, cat: String, accent: Color, clerk_local: Vector3) -> void:
	var mat_accent := StandardMaterial3D.new(); mat_accent.albedo_color = accent; mat_accent.roughness = 0.42
	var counter := _make_vis_box(Vector3(minf(4.6, w * 0.45), 1.05, 0.85), _mat_wood if cat != "bank" else _mat_stone)
	counter.position = Vector3(clerk_local.x, 0.52, clerk_local.z + 1.05)
	interior.add_child(counter)

	var pos_screen := _make_vis_box(Vector3(0.45, 0.34, 0.14), _mat_ceil_glow)
	pos_screen.position = Vector3(clerk_local.x + 1.1, 1.24, clerk_local.z + 1.05)
	interior.add_child(pos_screen)

	if cat == "cafe":
		var espr := _make_vis_box(Vector3(0.95, 0.55, 0.55), _mat_dark_trim)
		espr.position = Vector3(clerk_local.x - 1.1, 1.32, clerk_local.z + 1.0)
		interior.add_child(espr)
		for tx in [-minf(w * 0.28, 3.6), minf(w * 0.28, 3.6)]:
			var tbl := _make_vis_box(Vector3(1.2, 0.78, 1.2), _mat_wood)
			tbl.position = Vector3(tx, 0.39, 1.2)
			interior.add_child(tbl)
			for cz in [-0.75, 0.75]:
				var ch := _make_vis_box(Vector3(0.48, 0.48, 0.48), mat_accent)
				ch.position = Vector3(tx, 0.24, 1.2 + cz)
				interior.add_child(ch)
	elif cat == "auto":
		for sx in [-minf(w * 0.30, 4.0), minf(w * 0.30, 4.0)]:
			var shelf := _make_vis_box(Vector3(1.1, 1.9, 3.6), _mat_dark_trim)
			shelf.position = Vector3(sx, 0.95, 0.2)
			interior.add_child(shelf)
			var stripe := _make_vis_box(Vector3(1.16, 0.22, 3.4), mat_accent)
			stripe.position = Vector3(sx, 1.65, 0.2)
			interior.add_child(stripe)
	elif cat == "bank":
		var glass_sec := _make_vis_box(Vector3(minf(4.6, w * 0.45), 1.15, 0.08), _mat_glass)
		glass_sec.position = Vector3(clerk_local.x, 1.62, clerk_local.z + 1.05)
		interior.add_child(glass_sec)
		var vault := _make_vis_box(Vector3(2.2, 2.5, 0.35), _mat_dark_trim)
		vault.position = Vector3(minf(w * 0.28, 4.2), 1.25, -d * 0.5 + 0.55)
		interior.add_child(vault)
	else:
		for ax in [-minf(w * 0.27, 3.5), minf(w * 0.27, 3.5)]:
			var aisle := _make_vis_box(Vector3(1.05, 1.75, 3.8), _mat_concrete)
			aisle.position = Vector3(ax, 0.88, 0.5)
			interior.add_child(aisle)
			var band := _make_vis_box(Vector3(1.10, 0.32, 3.6), mat_accent)
			band.position = Vector3(ax, 1.45, 0.5)
			interior.add_child(band)


func _spawn_shopkeeper_mesh(parent: Node3D, pos: Vector3, accent: Color) -> Dictionary:
	var rig: Dictionary = HUMAN_MESH_SCRIPT.build_character_rig({
		"is_hero": false,
		"is_female": false,
		"has_jacket": false,
		"long_sleeve": true,
		"hair_style": 1,
		"skin": Color(0.84, 0.64, 0.49),
		"shirt": accent.lerp(Color.WHITE, 0.25),
		"pants": Color(0.14, 0.16, 0.22),
		"accent": accent,
		"vis_range": 65.0,
	})
	var n: Node3D = rig.root
	n.position = pos
	parent.add_child(n)
	return {"root": n, "rig": rig, "arm_r": rig.arm_r}


func _add_batched_wall(batch_key: String, b_xf: Transform3D, sb: StaticBody3D, pos: Vector3, sz: Vector3) -> void:
	_push_batch_box(batch_key, b_xf * Transform3D(Basis(), pos), sz)
	if sb:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz; cs.shape = bs; cs.position = pos
		sb.add_child(cs)


func _make_vis_box(sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm
	mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = _lod_range
	return mi


func set_lod_profile(preset_idx: int) -> void:
	_lod_range = 360.0 if preset_idx == 1 else (230.0 if preset_idx == 0 else 150.0)


func update_viewer_pos(viewer_pos: Vector3, delta: float) -> void:
	var occ_dist := 18.0 if _lod_range < 160.0 else 28.0
	for b in buildings:
		if is_instance_valid(b.interior):
			var show_in: bool = viewer_pos.distance_to(b.pos) < occ_dist and viewer_pos.y < b.pos.y + 4.4
			if b.interior.visible != show_in:
				b.interior.visible = show_in
	if is_instance_valid(society):
		society.update_lobby_visibility(viewer_pos)
	for sk in shopkeepers:
		if is_instance_valid(sk.node) and sk.node.get_parent() and sk.node.get_parent().visible:
			sk.phase += delta * 2.2
			sk.arm_r.rotation.x = sin(sk.phase) * 0.15
			if sk.has("rig"):
				HUMAN_MESH_SCRIPT.pose_skeleton(sk.rig, "idle", 0.0)


func get_road_waypoints() -> Array:
	if not _osm_road_loop.is_empty():
		return _osm_road_loop
	var loop: Array = []
	for r in _osm_roads_cache:
		if str(r.get("type", "")) in ["tertiary", "secondary"]:
			var pts: Array = r.get("pts", [])
			for pt in pts:
				var px := float(pt[0]); var pz := float(pt[1])
				if absf(px) < 380.0 and absf(pz) < 380.0:
					var wp := Vector3(px, _sample_ground_y(Vector3(px, 0.0, pz)), pz)
					if loop.is_empty() or wp.distance_to(loop[loop.size() - 1]) > 35.0:
						loop.append(wp)
						if loop.size() >= 18: break
		if loop.size() >= 18: break
	if loop.size() < 4:
		loop = [
			Vector3(-120.0, _sample_ground_y(Vector3(-120, 0, -100)), -100.0),
			Vector3(40.0, _sample_ground_y(Vector3(40, 0, -140)), -140.0),
			Vector3(180.0, _sample_ground_y(Vector3(180, 0, 290)), 290.0),
			Vector3(-90.0, _sample_ground_y(Vector3(-90, 0, 140)), 140.0),
		]
	_osm_road_loop = loop
	return _osm_road_loop


func get_sidewalk_waypoints() -> Array:
	if _osm_sidewalk_pts.is_empty():
		return [Vector3(-41, _sample_ground_y(Vector3(-41, 0, -110)), -110)]
	return _osm_sidewalk_pts


func get_nearest_shopkeeper(pos: Vector3, max_dist: float = 3.5) -> Dictionary:
	var best: Dictionary = {}; var best_d := max_dist
	for sk in shopkeepers:
		var sp: Vector3 = sk.pos
		if absf(pos.y - sp.y) > 2.2:
			continue
		var d := Vector2(pos.x - sp.x, pos.z - sp.z).length()
		if d < best_d: best_d = d; best = sk
	return best


func get_nearest_entrance(pos: Vector3, max_dist: float = 4.6) -> Dictionary:
	var best: Dictionary = {}; var best_d := max_dist
	for b in buildings:
		var dp: Vector3 = b.door_pos
		if absf(pos.y - dp.y) > 2.2:
			continue
		var d := Vector2(pos.x - dp.x, pos.z - dp.z).length()
		if d < best_d: best_d = d; best = b
	return best


func get_nearest_interactable(pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	if is_instance_valid(society):
		return society.get_nearest_interactable(pos, max_dist)
	return {}
