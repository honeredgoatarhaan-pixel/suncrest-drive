extends Node3D
class_name WorldMapsBuilder

# Switchable Iconic Secondary Map (built cleanly on flat safe world ground with containment walls!):
# - tokyo_shibuya — Diagonal Scramble Crossing, Shibuya-style cylindrical neon landmark, glowing billboards, sakura pond park, bank vault & Koban police box!

var map_id: String = "suncrest"
var map_display_name: String = "Suncrest City"
var spawn_pos: Vector3 = Vector3(0.0, 34.5, 42.0)
var spawn_yaw: float = PI
var road_waypoints: Array[Vector3] = []
var sidewalk_waypoints: Array[Vector3] = []
var banks: Array[Dictionary] = []
var police_stations: Array[Dictionary] = []
var safehouse_pos: Vector3 = Vector3.ZERO
var landmarks: Array[Dictionary] = []

var _water_mats: Array[ShaderMaterial] = []


func _make_mm_pbr(mm_name: String, col: Color, rough: float, uv_scale: Vector3 = Vector3(1, 1, 1)) -> Material:
	var tp := "res://assets/materials/mm/%s.tres" % mm_name
	if ResourceLoader.exists(tp):
		var r := load(tp)
		if r is StandardMaterial3D:
			var d := (r as StandardMaterial3D).duplicate() as StandardMaterial3D
			d.uv1_scale = uv_scale
			return d
	return _make_std(col, rough)


func _make_std(col: Color, rough: float, met: float = 0.0, coat: float = 0.0, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	if coat > 0.0:
		m.clearcoat_enabled = true; m.clearcoat = coat; m.clearcoat_roughness = 0.06
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em_col; m.emission_energy_multiplier = em_e
	return m


func _make_refl_water(deep_col: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 deep_c : source_color = vec3(0.04, 0.22, 0.34);
uniform vec3 sky_top : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_hor : source_color = vec3(0.76, 0.88, 0.98);
void vertex() {
	VERTEX.y += sin(VERTEX.x * 1.4 + TIME * 1.9) * cos(VERTEX.z * 1.6 - TIME * 1.5) * 0.015;
}
void fragment() {
	vec3 V = normalize(VIEW);
	float rip = sin(UV.x * 52.0 + TIME * 1.8) * cos(UV.y * 52.0 - TIME * 1.4);
	vec3 N = normalize(NORMAL + vec3(rip * 0.06, 0.0, rip * 0.06));
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 2.5);
	float glint = pow(max(dot(R, normalize(vec3(-0.35, 0.68, 0.64))), 0.0), 48.0);
	vec3 sky_c = mix(sky_hor, sky_top, clamp(R.y * 1.15 + 0.15, 0.0, 1.0));
	ALBEDO = mix(deep_c, sky_c, clamp(fres * 0.92 + 0.18, 0.0, 1.0)) + vec3(1.0, 0.95, 0.82) * glint * 1.3;
	EMISSION = sky_c * fres * 0.24 + vec3(1.0, 0.92, 0.78) * glint * 0.45;
	ROUGHNESS = 0.025;
	METALLIC = 0.45;
	SPECULAR = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh; m.set_shader_parameter("deep_c", deep_col)
	_water_mats.append(m)
	return m


func _make_glass() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
void fragment() {
	vec3 V = normalize(VIEW); vec3 N = normalize(NORMAL); vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 2.6);
	vec3 sky_c = mix(vec3(0.76, 0.86, 0.98), vec3(0.20, 0.48, 0.82), clamp(R.y + 0.25, 0.0, 1.0));
	ALBEDO = mix(vec3(0.08, 0.15, 0.24), sky_c, clamp(fres * 0.9 + 0.2, 0.0, 1.0));
	EMISSION = sky_c * fres * 0.18;
	METALLIC = 0.82; ROUGHNESS = 0.03; SPECULAR = 1.0;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	return m


func sync_weather(weather_idx: int) -> void:
	var tops := [Color(0.38, 0.26, 0.46), Color(0.24, 0.56, 0.88), Color(0.26, 0.31, 0.38)]
	var hors := [Color(0.98, 0.56, 0.28), Color(0.76, 0.88, 0.98), Color(0.46, 0.52, 0.58)]
	var wi := clampi(weather_idx, 0, 2)
	for wm in _water_mats:
		wm.set_shader_parameter("sky_top", tops[wi])
		wm.set_shader_parameter("sky_hor", hors[wi])


func _box(sb: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, yaw: float = 0.0, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if collide and sb:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs; cs.position = pos; cs.rotation.y = yaw; sb.add_child(cs)
	return mi


func _cyl(sb: StaticBody3D, pos: Vector3, r_top: float, r_bot: float, h: float, segs: int, mat: Material, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r_top; cm.bottom_radius = r_bot; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if collide and sb:
		var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = maxf(r_top, r_bot); cy.height = h
		cs.shape = cy; cs.position = pos; sb.add_child(cs)
	return mi


func _tree(pos: Vector3, pink: bool, sc: float = 1.0) -> void:
	var tr_m := _make_std(Color(0.32, 0.22, 0.14), 0.90)
	var lf_m := _make_std(Color(0.98, 0.72, 0.82) if pink else Color(0.16, 0.48, 0.20), 0.72)
	_cyl(null, pos + Vector3(0, 1.6 * sc, 0), 0.14 * sc, 0.24 * sc, 3.2 * sc, 8, tr_m, false)
	for off in [Vector3(0, 3.7, 0), Vector3(0.9, 3.1, 0.4), Vector3(-0.85, 3.15, -0.35)]:
		var sp := MeshInstance3D.new(); var sm := SphereMesh.new()
		sm.radius = (1.45 if off.x == 0 else 0.95) * sc; sm.height = sm.radius * 1.28; sm.radial_segments = 9; sm.rings = 5
		sp.mesh = sm; sp.material_override = lf_m; sp.position = pos + off * sc
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sp)


func clear_map() -> void:
	for c in get_children():
		c.queue_free()
	road_waypoints.clear(); sidewalk_waypoints.clear()
	banks.clear(); police_stations.clear(); landmarks.clear()
	_water_mats.clear()


func build_tokyo_shibuya(base_y: float = 60.0) -> void:
	clear_map()
	map_id = "tokyo_shibuya"
	map_display_name = "Tokyo — Shibuya Crossing"
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; add_child(sb)

	var m_asph := _make_mm_pbr("asphalt_road", Color(0.11, 0.12, 0.14), 0.62, Vector3(4.0, 26.0, 1.0))
	var m_side := _make_mm_pbr("sidewalk_concrete", Color(0.42, 0.44, 0.47), 0.80, Vector3(28.0, 28.0, 1.0))
	var m_white := _make_std(Color(0.95, 0.96, 0.98), 0.55)
	var m_dark := _make_std(Color(0.14, 0.16, 0.20), 0.36, 0.48)
	var m_gl := _make_glass()
	var m_pond := _make_refl_water(Color(0.03, 0.20, 0.30))
	var m_gold := _make_std(Color(0.98, 0.78, 0.22), 0.24, 0.88, 0.4, Color(1.0, 0.78, 0.20), 1.2)
	var neons := [
		_make_std(Color(1.0, 0.18, 0.52), 0.2, 0.0, 0.0, Color(1.0, 0.20, 0.56), 2.8),
		_make_std(Color(0.14, 0.88, 1.0), 0.2, 0.0, 0.0, Color(0.14, 0.88, 1.0), 2.6),
		_make_std(Color(1.0, 0.68, 0.14), 0.2, 0.0, 0.0, Color(1.0, 0.68, 0.14), 2.4),
		_make_std(Color(0.28, 1.0, 0.58), 0.2, 0.0, 0.0, Color(0.28, 1.0, 0.58), 2.4),
	]

	# Solid wide plateau deck + containment barriers (ZERO fall-off!)
	_box(sb, Vector3(0.0, base_y - 0.5, 0.0), Vector3(440.0, 1.0, 440.0), m_side)
	for edge_w in [
		[Vector3(0, base_y + 12, -218), Vector3(440, 26, 4)],
		[Vector3(0, base_y + 12,  218), Vector3(440, 26, 4)],
		[Vector3(-218, base_y + 12, 0), Vector3(4, 26, 440)],
		[Vector3( 218, base_y + 12, 0), Vector3(4, 26, 440)],
	]:
		_box(sb, edge_w[0], edge_w[1], m_dark, 0.0, true).visible = false

	# Iconic Cross Roads + Diagonal Shibuya Scramble Intersection!
	_box(sb, Vector3(0.0, base_y + 0.02, 0.0), Vector3(420.0, 0.05, 32.0), m_asph, 0.0, false)
	_box(sb, Vector3(0.0, base_y + 0.02, 0.0), Vector3(32.0, 0.05, 420.0), m_asph, 0.0, false)
	_box(sb, Vector3(0.0, base_y + 0.025, 0.0), Vector3(48.0, 0.05, 48.0), m_asph, 0.0, false)
	# Scramble Zebra Crosswalks (N, S, E, W + 2 iconic diagonal X crossings!)
	for si in range(-5, 6):
		_box(sb, Vector3(float(si) * 2.2, base_y + 0.055, -20.0), Vector3(1.1, 0.02, 5.5), m_white, 0.0, false)
		_box(sb, Vector3(float(si) * 2.2, base_y + 0.055,  20.0), Vector3(1.1, 0.02, 5.5), m_white, 0.0, false)
		_box(sb, Vector3(-20.0, base_y + 0.055, float(si) * 2.2), Vector3(5.5, 0.02, 1.1), m_white, 0.0, false)
		_box(sb, Vector3( 20.0, base_y + 0.055, float(si) * 2.2), Vector3(5.5, 0.02, 1.1), m_white, 0.0, false)
		_box(sb, Vector3(float(si) * 2.6, base_y + 0.058, float(si) * 2.6), Vector3(1.2, 0.02, 4.4), m_white, -PI * 0.25, false)
		_box(sb, Vector3(float(si) * 2.6, base_y + 0.058, -float(si) * 2.6), Vector3(1.2, 0.02, 4.4), m_white, PI * 0.25, false)

	# Shibuya 109 Cylindrical Landmark Tower (NW Corner!)
	_cyl(sb, Vector3(-42.0, base_y + 28.0, -44.0), 11.5, 11.5, 56.0, 24, m_dark)
	_cyl(sb, Vector3(-42.0, base_y + 28.0, -44.0), 11.8, 11.8, 44.0, 24, m_gl, false)
	_cyl(sb, Vector3(-42.0, base_y + 52.0, -44.0), 12.2, 12.2, 5.0, 24, neons[0], false)
	var lbl109 := Label3D.new(); lbl109.text = "SHIBUYA\n109"; lbl109.font_size = 54; lbl109.pixel_size = 0.06
	lbl109.modulate = Color(1.0, 0.92, 0.96); lbl109.outline_size = 10
	lbl109.position = Vector3(-31.0, base_y + 42.0, -33.0); lbl109.rotation.y = PI * 0.25; add_child(lbl109)

	# Dense Neon Skyscrapers lining all 4 corners + glowing billboard screens
	var rng := RandomNumberGenerator.new(); rng.seed = 109001
	var block_centers := [
		[-95, -52], [-48, -108], [48, -48], [105, -52], [48, -108],
		[-52, 52], [-108, 52], [52, 52], [108, 52], [-52, 112], [52, 112],
		[-155, -52], [155, -52], [-155, 52], [155, 52], [0, -155], [0, 155],
	]
	for i in block_centers.size():
		var bc: Array = block_centers[i]
		var bh := rng.randf_range(34.0, 74.0)
		var bw := rng.randf_range(22.0, 32.0)
		var bd := rng.randf_range(22.0, 32.0)
		var bp := Vector3(float(bc[0]), base_y + bh * 0.5, float(bc[1]))
		_box(sb, bp, Vector3(bw, bh, bd), m_dark)
		_box(sb, bp, Vector3(bw + 0.3, bh * 0.88, bd + 0.3), m_gl, 0.0, false)
		var nmat: StandardMaterial3D = neons[i % neons.size()]
		_box(sb, Vector3(float(bc[0]), base_y + bh * 0.62, float(bc[1]) + (bd * 0.5 + 0.4) * (-1.0 if float(bc[1]) > 0 else 1.0)), Vector3(bw * 0.72, bh * 0.24, 0.5), nmat, 0.0, false)
		_box(sb, Vector3(float(bc[0]) + (bw * 0.5 + 0.4) * (-1.0 if float(bc[0]) > 0 else 1.0), base_y + bh * 0.36, float(bc[1])), Vector3(0.5, bh * 0.42, 4.2), neons[(i + 1) % neons.size()], 0.0, false)

	# Elevated Train Viaduct across South-West edge
	_box(sb, Vector3(0.0, base_y + 11.5, -72.0), Vector3(360.0, 2.2, 12.0), m_side)
	for vx in range(-160, 161, 32):
		if absf(float(vx)) < 22.0: continue
		_box(sb, Vector3(float(vx), base_y + 5.5, -72.0), Vector3(2.8, 11.0, 3.2), m_side)

	# Sakura Park & Reflective Shrine Pond (East District)
	_box(sb, Vector3(88.0, base_y + 0.06, 0.0), Vector3(44.0, 0.14, 42.0), _make_std(Color(0.18, 0.48, 0.20), 0.88), 0.0, false)
	_box(sb, Vector3(88.0, base_y + 0.16, 0.0), Vector3(24.0, 0.08, 18.0), m_pond, 0.0, false)
	for tp in [Vector3(72, base_y, -14), Vector3(104, base_y, -14), Vector3(72, base_y, 14), Vector3(104, base_y, 14), Vector3(-26, base_y, 26), Vector3(26, base_y, 26)]:
		_tree(tp, true, 1.15)

	# Functional Enterable Shibuya Trust Bank (Vault Heist!)
	var bank_p := Vector3(-84.0, base_y, 28.0)
	_box(sb, bank_p + Vector3(0, 7.0, 0), Vector3(22.0, 14.0, 18.0), _make_std(Color(0.20, 0.22, 0.26), 0.4, 0.5))
	_box(sb, bank_p + Vector3(0, 14.2, 0), Vector3(22.6, 0.6, 18.6), m_gold, 0.0, false)
	var b_lbl := Label3D.new(); b_lbl.text = "SHIBUYA TRUST BANK\nVAULT HEIST [E]"; b_lbl.font_size = 34; b_lbl.pixel_size = 0.012
	b_lbl.modulate = Color(1.0, 0.86, 0.28); b_lbl.outline_size = 8; b_lbl.position = bank_p + Vector3(0, 6.2, -9.3); b_lbl.rotation.y = PI; add_child(b_lbl)
	banks.append({"id": "tokyo_bank", "name": "Shibuya Trust Bank", "pos": bank_p + Vector3(0, 0.4, -10.5), "payout": 35000})

	# Koban Police Box + Safehouse
	var cop_p := Vector3(36.0, base_y, 32.0)
	_box(sb, cop_p + Vector3(0, 3.0, 0), Vector3(10.0, 6.0, 8.0), _make_std(Color(0.92, 0.94, 0.96), 0.5))
	_box(sb, cop_p + Vector3(0, 6.2, 0), Vector3(10.4, 0.8, 8.4), neons[1], 0.0, false)
	police_stations.append({"name": "Shibuya Koban HQ", "pos": cop_p + Vector3(0, 0.2, -6.5)})
	safehouse_pos = Vector3(140.0, base_y + 0.3, 120.0)
	_box(sb, safehouse_pos + Vector3(0, 3.5, 0), Vector3(16.0, 7.0, 14.0), _make_std(Color(0.22, 0.54, 0.38), 0.6))
	var sh_lbl := Label3D.new(); sh_lbl.text = "SAFEHOUSE [H]\nBANK LOOT HERE"; sh_lbl.font_size = 30; sh_lbl.pixel_size = 0.012
	sh_lbl.modulate = Color(0.4, 1.0, 0.62); sh_lbl.outline_size = 7; sh_lbl.position = safehouse_pos + Vector3(0, 8.0, 0); add_child(sh_lbl)

	# Road & sidewalk waypoints for traffic, police & pedestrians
	for wp in [Vector3(0, base_y, 130), Vector3(0, base_y, 40), Vector3(0, base_y, -40), Vector3(0, base_y, -130), Vector3(-120, base_y, 0), Vector3(-40, base_y, 0), Vector3(40, base_y, 0), Vector3(120, base_y, 0)]:
		road_waypoints.append(wp)
	for sp in [Vector3(-18, base_y, -26), Vector3(18, base_y, -26), Vector3(18, base_y, 26), Vector3(-18, base_y, 26), Vector3(76, base_y, 0)]:
		sidewalk_waypoints.append(sp)
	landmarks = [
		{"name": "Shibuya Scramble", "pos": Vector3(0, base_y, 0), "color": Color(1.0, 0.24, 0.58)},
		{"name": "Shibuya 109", "pos": Vector3(-42, base_y, -44), "color": Color(0.18, 0.88, 1.0)},
		{"name": "Sakura Pond Park", "pos": Vector3(88, base_y, 0), "color": Color(1.0, 0.72, 0.82)},
	]
	spawn_pos = Vector3(0.0, base_y + 0.9, 54.0)
	spawn_yaw = PI