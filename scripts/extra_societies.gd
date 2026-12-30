extends Node3D
class_name ExtraSocieties

# Two genuinely distinct residential societies across Suncrest City (NOT copy-pasted!):
# 1) Emerald Courtyards (NE district): sage-green & limestone L-shaped 3 towers + 6 staggered villas + long reflecting lap pool!
# 2) Obsidian Heights (SE district): slate-charcoal & bronze diagonal twin high-rises + 4 radial townhomes + terraced plaza mirror pool!

var society_markers: Array[Dictionary] = []
var security_posts: Array[Dictionary] = []
var _water_mats: Array[ShaderMaterial] = []
var _glass_mat: ShaderMaterial = null
var _terrain: Node3D = null


func _ground_y(p: Vector3) -> float:
	if _terrain and _terrain.data:
		var h: float = float(_terrain.data.get_height(p))
		if not is_nan(h):
			return h
	return 33.5


func _make_std(col: Color, rough: float, met: float = 0.0, coat: float = 0.0, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	if coat > 0.0:
		m.clearcoat_enabled = true; m.clearcoat = coat; m.clearcoat_roughness = 0.08
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em_col; m.emission_energy_multiplier = em_e
	return m


func _make_reflective_pool_mat(tint_deep: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 deep_c : source_color = vec3(0.04, 0.24, 0.34);
uniform vec3 sky_top : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_hor : source_color = vec3(0.76, 0.88, 0.98);
void vertex() {
	VERTEX.y += sin(VERTEX.x * 2.2 + TIME * 2.4) * cos(VERTEX.z * 2.6 - TIME * 1.9) * 0.018;
}
void fragment() {
	vec3 V = normalize(VIEW);
	float w = sin(UV.x * 38.0 + TIME * 2.2) * cos(UV.y * 38.0 - TIME * 1.8);
	vec3 N = normalize(NORMAL + vec3(w * 0.08, 0.0, w * 0.08));
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 3.0);
	float glint = pow(max(dot(R, normalize(vec3(-0.35, 0.72, 0.58))), 0.0), 56.0);
	vec3 sky_c = mix(sky_hor, sky_top, clamp(R.y * 1.1 + 0.25, 0.0, 1.0));
	ALBEDO = mix(deep_c, sky_c, clamp(fres * 0.88 + 0.14, 0.0, 1.0)) + vec3(1.0, 0.96, 0.84) * glint * 1.2;
	EMISSION = sky_c * fres * 0.22 + vec3(1.0, 0.94, 0.80) * glint * 0.45;
	ROUGHNESS = 0.03;
	METALLIC = 0.35;
	SPECULAR = 1.0;
	ALPHA = 0.86;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("deep_c", tint_deep)
	_water_mats.append(m)
	return m


func _make_glass_mat() -> ShaderMaterial:
	if _glass_mat:
		return _glass_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 sky_top : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_hor : source_color = vec3(0.76, 0.88, 0.98);
void fragment() {
	vec3 V = normalize(VIEW);
	vec3 N = normalize(NORMAL);
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 2.6);
	vec3 sky_c = mix(sky_hor, sky_top, clamp(R.y * 0.9 + 0.3, 0.0, 1.0));
	ALBEDO = mix(vec3(0.08, 0.16, 0.24), sky_c, clamp(fres * 0.9 + 0.22, 0.0, 1.0));
	EMISSION = sky_c * fres * 0.22;
	METALLIC = 0.78;
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	ALPHA = clamp(0.55 + fres * 0.40, 0.0, 0.95);
}
"""
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = sh
	return _glass_mat


func sync_weather(weather_idx: int) -> void:
	var tops := [Color(0.38, 0.26, 0.46), Color(0.24, 0.56, 0.88), Color(0.26, 0.31, 0.38)]
	var hors := [Color(0.98, 0.56, 0.28), Color(0.76, 0.88, 0.98), Color(0.46, 0.52, 0.58)]
	var wi := clampi(weather_idx, 0, 2)
	for wm in _water_mats:
		wm.set_shader_parameter("sky_top", tops[wi])
		wm.set_shader_parameter("sky_hor", hors[wi])
	if _glass_mat:
		_glass_mat.set_shader_parameter("sky_top", tops[wi])
		_glass_mat.set_shader_parameter("sky_hor", hors[wi])


func _box(parent: Node3D, sb: StaticBody3D, lpos: Vector3, sz: Vector3, mat: Material, yaw: float = 0.0, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat
	mi.position = lpos; mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide and sb:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs; cs.position = lpos; cs.rotation.y = yaw
		sb.add_child(cs)
	return mi


func _add_blossom_tree(parent: Node3D, pos: Vector3, is_pink: bool, trunk_mat: Material, leaf_mat: Material, pink_mat: Material, sc: float = 1.0) -> void:
	var tr := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.14 * sc; cm.bottom_radius = 0.24 * sc; cm.height = 3.0 * sc; cm.radial_segments = 8
	tr.mesh = cm; tr.material_override = trunk_mat; tr.position = pos + Vector3(0, 1.5 * sc, 0)
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(tr)
	var m := pink_mat if is_pink else leaf_mat
	for off in [Vector3(0, 3.6, 0), Vector3(0.95, 3.05, 0.35), Vector3(-0.85, 3.1, -0.4), Vector3(0.15, 3.15, -0.95)]:
		var sp := MeshInstance3D.new(); var sm := SphereMesh.new()
		sm.radius = (1.35 if off.x == 0 else 0.92) * sc; sm.height = sm.radius * 1.3; sm.radial_segments = 9; sm.rings = 5
		sp.mesh = sm; sp.material_override = m; sp.position = pos + off * sc
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(sp)


func build_extra_societies(terrain_node: Node3D) -> void:
	_terrain = terrain_node
	for c in get_children():
		c.queue_free()
	society_markers.clear()
	security_posts.clear()
	_water_mats.clear()

	_build_emerald_courtyards(Vector3(215.0, 0.0, -175.0), 0.18)
	_build_obsidian_heights(Vector3(225.0, 0.0, 145.0), -0.35)


func _build_emerald_courtyards(pos2: Vector3, yaw: float) -> void:
	var gy := _ground_y(pos2)
	var root := Node3D.new(); root.name = "EmeraldCourtyards"
	root.position = Vector3(pos2.x, gy, pos2.z); root.rotation.y = yaw
	add_child(root)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; root.add_child(sb)
	var xf := Transform3D(Basis(Vector3.UP, yaw), root.position)

	var m_sage := _make_std(Color(0.24, 0.44, 0.36), 0.70)
	var m_lime := _make_std(Color(0.88, 0.86, 0.79), 0.74)
	var m_trim := _make_std(Color(0.18, 0.22, 0.20), 0.42, 0.55)
	var m_deck := _make_std(Color(0.68, 0.67, 0.62), 0.80)
	var m_grass := _make_std(Color(0.17, 0.48, 0.20), 0.88)
	var m_trunk := _make_std(Color(0.32, 0.22, 0.14), 0.90)
	var m_leaf := _make_std(Color(0.16, 0.50, 0.20), 0.76)
	var m_pink := _make_std(Color(0.96, 0.72, 0.80), 0.70)
	var m_glow := _make_std(Color(1.0, 0.94, 0.76), 0.2, 0.0, 0.0, Color(1.0, 0.90, 0.62), 2.2)
	var m_pool := _make_reflective_pool_mat(Color(0.05, 0.32, 0.38))
	var m_gl := _make_glass_mat()

	# Flush ground stone plaza (zero border pit!)
	_box(root, sb, Vector3(0.0, -0.10, 0.0), Vector3(92.0, 0.24, 82.0), m_deck)
	# Low perimeter garden hedges/walls with wide South & West archways
	for wdef in [
		[Vector3(0.0, 1.1, -40.5), Vector3(92.0, 2.2, 0.6)],
		[Vector3(45.5, 1.1, 0.0), Vector3(0.6, 2.2, 82.0)],
		[Vector3(-45.5, 1.1, -18.0), Vector3(0.6, 2.2, 46.0)],
		[Vector3(-25.0, 1.1, 40.5), Vector3(42.0, 2.2, 0.6)],
		[Vector3(25.0, 1.1, 40.5), Vector3(42.0, 2.2, 0.6)],
	]:
		_box(root, sb, wdef[0], wdef[1], m_lime)
	_box(root, sb, Vector3(0.0, 4.6, 40.5), Vector3(14.0, 1.4, 1.0), m_sage)
	var sign := Label3D.new()
	sign.text = "EMERALD COURTYARDS\nPRIVATE RESIDENCE & POOL"
	sign.font_size = 34; sign.pixel_size = 0.011; sign.modulate = Color(0.95, 0.98, 0.84); sign.outline_size = 8
	sign.position = Vector3(0.0, 4.6, 41.15); root.add_child(sign)

	# L-SHAPED 3-TOWER ARRANGEMENT (completely different from Suncrest's 5-tower square!)
	var t_defs := [
		[Vector3(-24.0, 0.0, -24.0), Vector3(20.0, 24.0, 14.0), 0.0],
		[Vector3(4.0, 0.0, -24.0),   Vector3(20.0, 20.0, 14.0), 0.0],
		[Vector3(26.0, 0.0, -4.0),   Vector3(14.0, 28.0, 22.0), 0.0],
	]
	for td in t_defs:
		var tp: Vector3 = td[0]; var ts: Vector3 = td[1]
		_box(root, sb, tp + Vector3(0.0, ts.y * 0.5, 0.0), ts, m_sage)
		var bands := int(ts.y / 3.4)
		for bi in range(1, bands):
			_box(root, sb, tp + Vector3(0.0, float(bi) * 3.4, 0.0), Vector3(ts.x + 0.35, 0.48, ts.z + 0.35), m_lime, 0.0, false)
			_box(root, sb, tp + Vector3(0.0, float(bi) * 3.4 + 1.5, ts.z * 0.5 + 0.08), Vector3(ts.x * 0.72, 1.8, 0.12), m_gl, 0.0, false)
		_box(root, sb, tp + Vector3(0.0, ts.y + 0.45, 0.0), Vector3(ts.x + 0.6, 0.9, ts.z + 0.6), m_trim)

	# Long Reflective Lap Pool Promenade + Wooden Pergola + Lawn strips
	_box(root, sb, Vector3(-10.0, 0.05, 8.0), Vector3(36.0, 0.14, 16.0), m_grass, 0.0, false)
	_box(root, sb, Vector3(-10.0, 0.18, 8.0), Vector3(26.0, 0.36, 9.6), m_lime)
	_box(root, sb, Vector3(-10.0, 0.38, 8.0), Vector3(24.0, 0.04, 7.6), m_pool, 0.0, false)
	for px in [-20.0, -10.0, 0.0]:
		_box(root, sb, Vector3(px, 1.9, 14.2), Vector3(0.28, 3.6, 0.28), m_trim)
	_box(root, sb, Vector3(-10.0, 3.7, 14.2), Vector3(24.0, 0.24, 2.8), m_sage, 0.0, false)

	# 6 Staggered Courtyard Villas along West & South edges
	for vi in 6:
		var vx := -34.0 + float(vi % 3) * 14.5
		var vz := 28.0 if vi < 3 else -2.0 + float(vi % 2) * 0.0
		if vi >= 3:
			vx = -34.0; vz = -4.0 + float(vi - 3) * 12.5
		_box(root, sb, Vector3(vx, 3.8, vz), Vector3(8.5, 7.6, 8.2), m_lime)
		_box(root, sb, Vector3(vx, 7.8, vz), Vector3(9.1, 0.6, 8.8), m_sage)
		_box(root, sb, Vector3(vx, 5.2, vz + 4.18), Vector3(4.2, 2.0, 0.10), m_gl, 0.0, false)

	for tpos in [Vector3(-28, 0.1, 6), Vector3(-2, 0.1, 18), Vector3(14, 0.1, 16), Vector3(18, 0.1, 26), Vector3(-14, 0.1, 22)]:
		_add_blossom_tree(root, tpos, (int(absf(tpos.x)) % 2 == 0), m_trunk, m_leaf, m_pink, 1.05)
	for lx in [-18.0, 0.0, 18.0]:
		_box(root, sb, Vector3(lx, 2.2, 22.0), Vector3(0.16, 4.4, 0.16), m_trim, 0.0, false)
		_box(root, sb, Vector3(lx, 4.45, 22.0), Vector3(0.55, 0.18, 0.55), m_glow, 0.0, false)

	society_markers.append({"name": "Emerald Courtyards", "pos": root.position, "color": Color(0.28, 0.78, 0.54)})
	security_posts.append({"pos": xf * Vector3(0.0, 0.1, 36.5), "label": "Emerald Courtyards Guard"})


func _build_obsidian_heights(pos2: Vector3, yaw: float) -> void:
	var gy := _ground_y(pos2)
	var root := Node3D.new(); root.name = "ObsidianHeights"
	root.position = Vector3(pos2.x, gy, pos2.z); root.rotation.y = yaw
	add_child(root)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; root.add_child(sb)
	var xf := Transform3D(Basis(Vector3.UP, yaw), root.position)

	var m_slate := _make_std(Color(0.16, 0.19, 0.24), 0.34, 0.52, 0.35)
	var m_bronze := _make_std(Color(0.76, 0.58, 0.32), 0.28, 0.85, 0.45)
	var m_plaza := _make_std(Color(0.32, 0.34, 0.38), 0.72)
	var m_grass := _make_std(Color(0.14, 0.42, 0.22), 0.88)
	var m_trunk := _make_std(Color(0.30, 0.20, 0.14), 0.90)
	var m_leaf := _make_std(Color(0.16, 0.48, 0.22), 0.76)
	var m_pink := _make_std(Color(0.98, 0.74, 0.84), 0.70)
	var m_glow := _make_std(Color(1.0, 0.84, 0.52), 0.2, 0.0, 0.0, Color(1.0, 0.80, 0.42), 2.5)
	var m_pool := _make_reflective_pool_mat(Color(0.05, 0.18, 0.30))
	var m_gl := _make_glass_mat()

	_box(root, sb, Vector3(0.0, -0.10, 0.0), Vector3(84.0, 0.24, 84.0), m_plaza)
	_box(root, sb, Vector3(0.0, 4.8, 39.5), Vector3(16.0, 1.4, 1.1), m_slate)
	_box(root, sb, Vector3(0.0, 5.55, 39.5), Vector3(16.4, 0.18, 1.3), m_bronze, 0.0, false)
	var sign := Label3D.new()
	sign.text = "OBSIDIAN HEIGHTS\nTWIN GLASS TOWERS"
	sign.font_size = 34; sign.pixel_size = 0.011; sign.modulate = Color(1.0, 0.86, 0.54); sign.outline_size = 8
	sign.position = Vector3(0.0, 4.8, 40.2); root.add_child(sign)

	# Diagonal Twin Glass High-Rises connected by Skybridge at Floor 6!
	for sx in [-18.0, 18.0]:
		var tp := Vector3(sx, 0.0, -14.0)
		_box(root, sb, tp + Vector3(0.0, 17.5, 0.0), Vector3(16.0, 35.0, 16.0), m_slate, PI * 0.25)
		_box(root, sb, tp + Vector3(0.0, 17.5, 0.0), Vector3(16.3, 32.0, 16.3), m_gl, PI * 0.25, false)
		for bi in range(1, 9):
			_box(root, sb, tp + Vector3(0.0, float(bi) * 4.0, 0.0), Vector3(16.8, 0.35, 16.8), m_bronze, PI * 0.25, false)
	# Reflective glass Skybridge linking Twin Towers
	_box(root, sb, Vector3(0.0, 22.0, -14.0), Vector3(24.0, 3.2, 4.6), m_gl)
	_box(root, sb, Vector3(0.0, 20.3, -14.0), Vector3(24.4, 0.4, 5.0), m_bronze, 0.0, false)

	# Radial Terraced Plaza Mirror Pool (circular stepped obsidian basin!)
	var p_ring := MeshInstance3D.new()
	var pc := CylinderMesh.new(); pc.top_radius = 9.5; pc.bottom_radius = 10.2; pc.height = 0.5; pc.radial_segments = 32
	p_ring.mesh = pc; p_ring.material_override = m_bronze; p_ring.position = Vector3(0.0, 0.25, 12.0); root.add_child(p_ring)
	var p_wat := MeshInstance3D.new()
	var pw := CylinderMesh.new(); pw.top_radius = 8.9; pw.bottom_radius = 8.9; pw.height = 0.08; pw.radial_segments = 32
	p_wat.mesh = pw; p_wat.material_override = m_pool; p_wat.position = Vector3(0.0, 0.50, 12.0); root.add_child(p_wat)

	# 4 Radial Townhomes positioned diagonally around the courtyard corners
	for ang_d in [45.0, 135.0, 225.0, 315.0]:
		var a := deg_to_rad(ang_d)
		var rp := Vector3(cos(a) * 28.0, 4.2, 12.0 + sin(a) * 22.0)
		_box(root, sb, rp, Vector3(8.5, 8.4, 7.6), m_slate, -a)
		_box(root, sb, rp + Vector3(0.0, 4.35, 0.0), Vector3(9.0, 0.35, 8.0), m_bronze, -a, false)
		_box(root, sb, rp + Vector3(0.0, 0.5, 0.0), Vector3(8.7, 2.2, 4.2), m_gl, -a, false)

	for tpos in [Vector3(-14, 0.1, 14), Vector3(14, 0.1, 14), Vector3(-16, 0.1, 28), Vector3(16, 0.1, 28)]:
		_add_blossom_tree(root, tpos, true, m_trunk, m_leaf, m_pink, 1.0)
	for lx in [-12.0, 12.0]:
		_box(root, sb, Vector3(lx, 2.2, 24.0), Vector3(0.16, 4.4, 0.16), m_bronze, 0.0, false)
		_box(root, sb, Vector3(lx, 4.45, 24.0), Vector3(0.50, 0.22, 0.50), m_glow, 0.0, false)
	_box(root, sb, Vector3(-24, 0.05, 12), Vector3(10.0, 0.10, 18.0), m_grass, 0.0, false)

	society_markers.append({"name": "Obsidian Heights", "pos": root.position, "color": Color(0.95, 0.72, 0.32)})
	security_posts.append({"pos": xf * Vector3(0.0, 0.1, 35.0), "label": "Obsidian Heights Guard"})
