extends Node3D
class_name SuncrestSociety

# Suncrest Residency Society (Ground-Level Campus + True Underground Cemented Basement):
# - Street-level Society Gate & Courtyard (y = ground_y) leading straight to Park, 10 Duplexes & 5 Towers.
# - TWO wide Underground Parking Slopes (SW Corner Entry IN & SE Corner Exit OUT) descending into
#   a 100% cemented Underground Basement Parking Lot (y = ground_y - 4.2m) with bays, lights & pillars.
# - 5 Outer Square Towers (A..E), Basement (B) + Ground (G) + Floors 1..7 + Roof Terrace:
#     * Tight zero-hole Lift Shaft & Marble Stairwell cutouts across B, G, 1..7 & Roof Terrace
#     * Aligned per-tower Elevators (B..Roof), 4 vertical steel hoist cables, smooth 2-door portals
#     * Fully functional Marble Step Staircases with Carved Wooden Handrails & Corner Potted Plants
#     * Solid non-pass-through walls, bathrooms, balcony railings & live animated TV Screens with [E] Couch Sitting
# - Center Circle Park: Grass lawn, benches, 3D Multi-Stage Water Fountain Particles & Articulated Birds.

const TOWER_NAMES := ["Tower A", "Tower B", "Tower C", "Tower D", "Tower E"]
const NUM_FLOORS := 7
const FLOOR_H := 3.35
const TOWER_W := 28.0
const TOWER_D := 18.0
const BASEMENT_DEPTH := 4.20
const DOOR_W := 3.4

const BASEMENT_CAR_SPECS := [
	{"body": "res://assets/models/lpcars/lp_bruiser_pickup_body.glb", "wheel": "res://assets/models/lpcars/lp_bruiser_pickup_wheel.glb", "wx": 0.798, "fz": 1.442, "rz": -1.393, "ry": 0.372, "col": Color(0.24, 0.42, 0.66)},
	{"body": "res://assets/models/lpcars/lp_viper_gt_body.glb", "wheel": "res://assets/models/lpcars/lp_viper_gt_wheel.glb", "wx": 0.768, "fz": 1.169, "rz": -1.502, "ry": 0.366, "col": Color(0.88, 0.14, 0.20)},
	{"body": "res://assets/models/lpcars/lp_safari_wagon_body.glb", "wheel": "res://assets/models/lpcars/lp_safari_wagon_wheel.glb", "wx": 0.777, "fz": 1.442, "rz": -1.393, "ry": 0.373, "col": Color(0.24, 0.54, 0.34)},
	{"body": "res://assets/models/lpcars/lp_drift_sedan_body.glb", "wheel": "res://assets/models/lpcars/lp_drift_sedan_wheel.glb", "wx": 0.756, "fz": 1.144, "rz": -1.398, "ry": 0.363, "col": Color(0.92, 0.74, 0.16)},
	{"body": "res://assets/models/lpcars/lp_shaker_muscle_body.glb", "wheel": "res://assets/models/lpcars/lp_shaker_muscle_wheel.glb", "wx": 0.828, "fz": 1.197, "rz": -1.275, "ry": 0.360, "col": Color(0.94, 0.46, 0.10)},
	{"body": "res://assets/models/lpcars/lp_apex_stripe_gt_body.glb", "wheel": "res://assets/models/lpcars/lp_apex_stripe_gt_wheel.glb", "wx": 0.768, "fz": 1.169, "rz": -1.502, "ry": 0.366, "col": Color(0.12, 0.48, 0.94)},
]

const LIFT_X := -11.6
const LIFT_Z := 0.0
const LIFT_SPEED_SUMMON := 5.4
const LIFT_SPEED_RIDE := 5.2

const LIFT_IDLE := 0
const LIFT_CLOSING_SUMMON := 1
const LIFT_MOVING_SUMMON := 2
const LIFT_CLOSING_RIDE := 3
const LIFT_MOVING_RIDE := 4

var society_center: Vector3 = Vector3.ZERO
var society_yaw: float = 0.0
var podium_world_y: float = 33.5
var basement_world_y: float = 29.3
var home_spawn_pos: Vector3 = Vector3.ZERO
var home_spawn_yaw: float = 0.0

var towers: Array[Dictionary] = []
var duplexes: Array[Dictionary] = []
var interactive_props: Array[Dictionary] = []
var animated_doors: Array[Dictionary] = []
var lobby_buildings: Array[Dictionary] = []
var shopkeepers: Array[Dictionary] = []
var footpath_waypoints: Array[Vector3] = []
var park_play_waypoints: Array[Vector3] = []

var active_tower_idx: int = -1
var active_floor_num: int = 0
var _active_floor_root: Node3D = null
var _active_roof_root: Node3D = null

var _tower_lifts: Array[Dictionary] = []
var _lift_tower_idx: int = 0
var _lift_cur_floor: int = 0
var _lift_door_open: float = 0.0
var _lift_moving: bool = false
var _lift_cab: Node3D = null

var _birds: Array[Dictionary] = []
var _koi_fish: Array[Dictionary] = []
var _water_jets: Array[Dictionary] = []
var _water_ripples: Array[Dictionary] = []
var _anim_time: float = 0.0

var _terrain: Node3D = null
var _mat_lal: Material
var _mat_cream: Material
var _mat_concrete: Material
var _mat_trim: Material
var _mat_glass: Material
var _mat_tile: Material
var _mat_wood: Material
var _mat_sofa: Material
var _mat_bed: Material
var _mat_kitchen: Material
var _mat_bath_tile: Material
var _mat_white_porcelain: Material
var _mat_tank: Material
var _mat_glow: Material
var _mat_roof_terrace: Material
var _mat_interior_wall: StandardMaterial3D
var _mat_cement_floor: StandardMaterial3D
var _mat_rug: StandardMaterial3D
var _mat_yellow_line: StandardMaterial3D
var _mat_grass: StandardMaterial3D
var _mat_bush: StandardMaterial3D
var _mat_water: StandardMaterial3D
var _mat_water_shader: ShaderMaterial
var _mat_caustics_floor: ShaderMaterial
var _mat_foliage_wind: ShaderMaterial
var _mat_blossom_wind: ShaderMaterial
var _mat_glass_pbr: ShaderMaterial
var _mat_roof_tiles: StandardMaterial3D
var _mat_lamp_halo: StandardMaterial3D
var _mat_door_wood: StandardMaterial3D
var _mat_steel_lift: StandardMaterial3D
var _mat_steel_cable: StandardMaterial3D
var _mat_mirror: StandardMaterial3D
var _mat_art_blue: StandardMaterial3D
var _mat_art_gold: StandardMaterial3D
var _mat_pot: StandardMaterial3D
var _mat_bird_body: StandardMaterial3D
var _mat_bird_wing: StandardMaterial3D
var _mat_bird_beak: StandardMaterial3D
var _tex_droplet: ImageTexture
var _tv_shader: Shader

var _unit_box: BoxMesh
var _batch_xforms: Dictionary = {}
var _batch_root: Node3D
var _shells_mmi: MultiMeshInstance3D
var _shell_records: Array = []
var _shell_pending_xfs: Array[Transform3D] = []
var _foliage_trunks: Array[Transform3D] = []
var _foliage_canopies: Array[Transform3D] = []
var _foliage_shrubs: Array[Transform3D] = []
var _foliage_blossoms: Array[Transform3D] = []
var _foliage_leaves: Array[Transform3D] = []
var _foliage_petals: Array[Transform3D] = []
var _ao_discs: Array[Transform3D] = []
var _lamp_halos: Array[Transform3D] = []


func setup_materials(lal_m: Material, cream_m: Material, conc_m: Material, trim_m: Material, glass_m: Material, tile_m: Material, wood_m: Material, glow_m: Material, tank_m: Material) -> void:
	_mat_lal = lal_m
	_mat_cream = cream_m
	_mat_concrete = conc_m
	_mat_trim = trim_m
	_mat_glass = glass_m
	var tile_tex := _make_tile_tex()
	var tile_nrm := _make_normal_from_tex(tile_tex, 2.2)
	var wood_tex := _make_wood_tex()
	var wood_nrm := _make_normal_from_tex(wood_tex, 2.4)
	var conc_tex := _make_concrete_tex()
	var conc_nrm := _make_normal_from_tex(conc_tex, 2.0)
	var roof_tex := _make_roof_tile_tex()
	var roof_nrm := _make_normal_from_tex(roof_tex, 3.0)

	_mat_tile = _textured_pbr(Color(0.94, 0.93, 0.90), 0.22, 0.05, tile_tex, tile_nrm, Vector3(2.2, 2.2, 2.2))
	_mat_wood = _textured_pbr(Color(0.56, 0.34, 0.18), 0.56, 0.0, wood_tex, wood_nrm, Vector3(1.5, 1.5, 1.5))
	_mat_glow = glow_m
	_mat_tank = tank_m
	_mat_roof_tiles = _textured_pbr(Color(0.76, 0.36, 0.26), 0.72, 0.04, roof_tex, roof_nrm, Vector3(2.8, 2.8, 2.8))

	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE

	var weave_tex := _make_weave_tex()
	_mat_sofa = _textured_std(Color(0.24, 0.36, 0.52), 0.82, 0.0, weave_tex, Vector3(3.0, 3.0, 3.0))
	_mat_bed = _textured_std(Color(0.84, 0.32, 0.30), 0.80, 0.0, weave_tex, Vector3(3.0, 3.0, 3.0))
	_mat_rug = _textured_std(Color(0.68, 0.24, 0.20), 0.90, 0.0, weave_tex, Vector3(4.0, 4.0, 4.0))
	_mat_kitchen = _make_std(Color(0.14, 0.16, 0.19), 0.24, 0.38)
	_mat_bath_tile = _textured_pbr(Color(0.74, 0.90, 0.96), 0.16, 0.06, tile_tex, tile_nrm, Vector3(3.0, 3.0, 3.0))
	_mat_white_porcelain = _make_std(Color(0.98, 0.98, 0.99), 0.12, 0.04)
	_mat_roof_terrace = _textured_pbr(Color(0.64, 0.62, 0.59), 0.84, 0.0, conc_tex, conc_nrm, Vector3(6.0, 6.0, 6.0))
	_mat_interior_wall = _make_std(Color(0.89, 0.85, 0.79), 0.88)
	_mat_cement_floor = _textured_pbr(Color(0.46, 0.48, 0.50), 0.84, 0.0, conc_tex, conc_nrm, Vector3(10.0, 10.0, 10.0))
	_mat_yellow_line = _make_std(Color(0.96, 0.80, 0.10), 0.50)
	_mat_grass = _textured_std(Color(0.18, 0.54, 0.18), 0.88, 0.0, weave_tex, Vector3(6.0, 6.0, 6.0))
	_mat_bush = _make_std(Color(0.12, 0.44, 0.12), 0.74)
	_mat_pot = _make_std(Color(0.62, 0.30, 0.16), 0.76)
	_mat_water = _make_std(Color(0.22, 0.78, 0.96, 0.82), 0.06, 0.18)
	_mat_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_water_shader = _make_fountain_water_shader()
	_mat_caustics_floor = _make_caustics_floor_shader()
	_mat_foliage_wind = _make_wind_foliage_shader(Color(0.18, 0.50, 0.19), Color(0.32, 0.68, 0.24), 0.08)
	_mat_blossom_wind = _make_wind_foliage_shader(Color(0.98, 0.72, 0.80), Color(1.0, 0.92, 0.94), 0.11)
	_mat_glass_pbr = _make_glass_transmission_shader()
	_mat_lamp_halo = StandardMaterial3D.new()
	_mat_lamp_halo.albedo_color = Color(1.0, 0.88, 0.56, 0.18)
	_mat_lamp_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_lamp_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_lamp_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_lamp_halo.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_door_wood = _textured_pbr(Color(0.46, 0.26, 0.13), 0.50, 0.0, wood_tex, wood_nrm, Vector3(1.0, 2.0, 1.0))
	_mat_steel_lift = _textured_std(Color(0.80, 0.84, 0.90), 0.12, 0.94, _make_brushed_tex(), Vector3(2.0, 2.0, 2.0))
	_mat_steel_lift.clearcoat_enabled = true
	_mat_steel_lift.clearcoat = 0.65
	_mat_steel_cable = _make_std(Color(0.32, 0.35, 0.40), 0.32, 0.92)
	_mat_mirror = _make_std(Color(0.90, 0.95, 1.0), 0.02, 1.0)
	_mat_art_blue = _make_std(Color(0.18, 0.48, 0.76), 0.45)
	_mat_art_gold = _make_std(Color(0.92, 0.74, 0.26), 0.35, 0.45)
	_mat_bird_body = _make_std(Color(0.92, 0.90, 0.86), 0.72)
	_mat_bird_wing = _make_std(Color(0.36, 0.42, 0.48), 0.68)
	_mat_bird_beak = _make_std(Color(0.96, 0.66, 0.14), 0.50)
	_tex_droplet = _make_water_droplet_tex()
	_tv_shader = _make_tv_screen_shader()


func _make_std(col: Color, rough: float, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	return m


func _textured_std(col: Color, rough: float, met: float, tex: Texture2D, uv_sc: Vector3) -> StandardMaterial3D:
	var m := _make_std(col, rough, met)
	m.albedo_texture = tex; m.uv1_triplanar = true; m.uv1_scale = uv_sc
	return m


func _textured_pbr(col: Color, rough: float, met: float, tex: Texture2D, nrm_tex: Texture2D, uv_sc: Vector3) -> StandardMaterial3D:
	var m := _textured_std(col, rough, met, tex, uv_sc)
	m.normal_enabled = true
	m.normal_texture = nrm_tex
	m.normal_scale = 0.85
	return m


func _make_normal_from_tex(tex: ImageTexture, strength: float = 2.0) -> ImageTexture:
	var src := tex.get_image()
	if not src:
		return tex
	var w := src.get_width(); var h := src.get_height()
	var nrm := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var hl := src.get_pixel((x - 1 + w) % w, y).get_luminance()
			var hr := src.get_pixel((x + 1) % w, y).get_luminance()
			var hu := src.get_pixel(x, (y - 1 + h) % h).get_luminance()
			var hd := src.get_pixel(x, (y + 1) % h).get_luminance()
			var v := Vector3((hl - hr) * strength, (hu - hd) * strength, 1.0).normalized()
			nrm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1.0))
	nrm.generate_mipmaps()
	return ImageTexture.create_from_image(nrm)


func _make_roof_tile_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var row := y % 16
		var shift := 8 if ((y / 16) % 2 == 1) else 0
		for x in 64:
			var col_i := (x + shift) % 16
			var seam := (row <= 1 or col_i == 0)
			var arch := sin((float(col_i) / 16.0) * PI) * 0.14
			var base := Color(0.76, 0.34, 0.24) if not seam else Color(0.42, 0.18, 0.14)
			img.set_pixel(x, y, Color(clampf(base.r + arch, 0.0, 1.0), clampf(base.g + arch * 0.65, 0.0, 1.0), clampf(base.b + arch * 0.45, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_fountain_water_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform vec3 sky_refl_top : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_refl_hor : source_color = vec3(0.72, 0.84, 0.96);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.82);
void vertex() {
	float r = length(VERTEX.xz);
	float w1 = sin(r * 5.2 - TIME * 3.8) * 0.022;
	float w2 = sin(VERTEX.x * 3.6 + TIME * 2.1) * cos(VERTEX.z * 3.9 - TIME * 1.9) * 0.015;
	VERTEX.y += w1 + w2;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float wave = sin(r * 22.0 - TIME * 4.4) * 0.5 + 0.5;
	float rip = sin(p.x * 16.0 + TIME * 2.8) * cos(p.y * 16.0 - TIME * 2.5);
	NORMAL = normalize(NORMAL + vec3(rip * 0.14, 0.0, wave * 0.16 - 0.08));
	vec3 V = normalize(VIEW);
	vec3 R = reflect(-V, normalize(NORMAL));
	float fres = pow(1.0 - clamp(abs(dot(normalize(NORMAL), V)), 0.0, 1.0), 3.0);
	float glint = pow(max(dot(R, normalize(vec3(-0.4, 0.72, 0.56))), 0.0), 48.0);
	vec3 deep_c = vec3(0.03, 0.24, 0.36);
	vec3 sky_c = mix(sky_refl_hor, sky_refl_top, clamp(R.y * 1.2 + 0.2, 0.0, 1.0));
	vec3 water_c = mix(deep_c, sky_c, fres * 0.82 + wave * 0.10) + sun_tint * glint * 1.25;
	float foam_outer = smoothstep(0.84, 0.96, r) * (0.65 + 0.35 * sin(atan(p.y, p.x) * 18.0 + TIME * 3.2));
	float foam_inner = (1.0 - smoothstep(0.19, 0.32, r)) * (0.60 + 0.40 * wave);
	float foam = clamp(foam_outer + foam_inner, 0.0, 1.0);
	ALBEDO = mix(water_c, vec3(0.86, 0.94, 0.98), foam * 0.78);
	EMISSION = sky_c * fres * 0.18 + sun_tint * glint * 0.45;
	ROUGHNESS = mix(0.04, 0.48, foam);
	SPECULAR = 0.95;
	METALLIC = 0.18;
	ALPHA = clamp(0.32 + fres * 0.42 + foam * 0.44, 0.0, 0.90);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _make_caustics_floor_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
void fragment() {
	vec2 uv = UV * 10.0;
	float w1 = sin(uv.x * 2.1 + TIME * 1.4) * cos(uv.y * 2.3 - TIME * 1.1);
	float w2 = sin((uv.x + uv.y) * 1.7 - TIME * 1.6) * cos((uv.x - uv.y) * 1.9 + TIME * 1.2);
	float caustic = pow(clamp(0.5 + 0.28 * (w1 + w2), 0.0, 1.0), 3.2);
	float tile_line = step(0.92, fract(UV.x * 16.0)) + step(0.92, fract(UV.y * 16.0));
	vec3 mosaic = mix(vec3(0.04, 0.22, 0.34), vec3(0.02, 0.12, 0.20), clamp(tile_line, 0.0, 1.0));
	ALBEDO = mosaic + vec3(0.24, 0.68, 0.82) * caustic * 0.72;
	EMISSION = vec3(0.14, 0.44, 0.56) * caustic * 0.36;
	ROUGHNESS = 0.26;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _make_wind_foliage_shader(col_a: Color, col_b: Color, sway_amt: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 c_dark : source_color = vec3(0.18, 0.50, 0.19);
uniform vec3 c_light : source_color = vec3(0.32, 0.68, 0.24);
uniform float sway = 0.08;
varying float v_tip;
void vertex() {
	v_tip = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float ph = NODE_POSITION_WORLD.x * 0.35 + NODE_POSITION_WORLD.z * 0.35 + float(INSTANCE_ID) * 0.47;
	VERTEX.x += sin(TIME * 1.85 + ph) * sway * v_tip;
	VERTEX.z += cos(TIME * 1.55 + ph * 1.1) * sway * 0.65 * v_tip;
}
void fragment() {
	ALBEDO = mix(c_dark, c_light, clamp(v_tip * 0.85 + 0.15, 0.0, 1.0));
	ROUGHNESS = 0.66;
	SPECULAR = 0.25;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("c_dark", col_a)
	m.set_shader_parameter("c_light", col_b)
	m.set_shader_parameter("sway", sway_amt)
	return m


func _make_glass_transmission_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 refl_top : source_color = vec3(0.32, 0.62, 0.94);
uniform vec3 refl_hor : source_color = vec3(0.84, 0.90, 0.98);
void fragment() {
	vec3 V = normalize(VIEW);
	vec3 N = normalize(NORMAL);
	vec3 R = reflect(-V, N);
	float fres = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 2.8);
	vec3 tint = vec3(0.10, 0.26, 0.40);
	vec3 refl = mix(refl_hor, refl_top, clamp(R.y * 0.8 + 0.4, 0.0, 1.0));
	float spec_band = smoothstep(0.75, 0.98, abs(sin(UV.x * 2.4 + R.y * 2.0)));
	ALBEDO = mix(tint, refl + vec3(0.10) * spec_band, clamp(fres * 0.92 + 0.15, 0.0, 1.0));
	EMISSION = refl * fres * 0.20;
	METALLIC = 0.68;
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	ALPHA = clamp(0.30 + fres * 0.62, 0.0, 0.90);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _make_tv_screen_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float channel = 0.0;
uniform float power = 0.35;
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float ch = mod(floor(channel + 0.2), 4.0);
	vec3 c = vec3(0.06, 0.09, 0.15);
	if (ch < 0.5) {
		// Channel 1: Racing Neon Wave Show
		float lane = abs(fract(uv.y * 6.0 - t * 2.2) - 0.5);
		float glow = 1.0 - smoothstep(0.02, 0.18, abs(uv.y - (0.5 + 0.25 * sin(uv.x * 8.0 + t * 4.5))));
		c = mix(vec3(0.08, 0.04, 0.24), vec3(0.98, 0.22, 0.52), glow) + vec3(0.15, 0.85, 0.96) * (1.0 - smoothstep(0.0, 0.1, lane));
	} else if (ch < 1.5) {
		// Channel 2: Cricket / Sports Broadcast
		c = vec3(0.12, 0.48, 0.18);
		float ball = 1.0 - smoothstep(0.02, 0.07, length(uv - vec2(0.5 + 0.35 * sin(t * 2.4), 0.5 + 0.22 * cos(t * 3.7))));
		c = mix(c, vec3(0.98, 0.95, 0.30), ball);
		if (uv.y < 0.18) { c = vec3(0.08, 0.18, 0.58); }
	} else if (ch < 2.5) {
		// Channel 3: Live City News Ticker & Anchor
		float bar = step(uv.y, 0.20);
		float scroll = fract(uv.x * 3.0 + t * 0.9);
		c = mix(vec3(0.14, 0.24, 0.42), vec3(0.86, 0.12, 0.14), bar);
		if (uv.y < 0.12 && scroll < 0.6) { c = vec3(1.0, 0.88, 0.22); }
		float fig = 1.0 - smoothstep(0.12, 0.16, length(vec2(uv.x - 0.5, (uv.y - 0.55) * 0.8)));
		c = mix(c, vec3(0.86, 0.68, 0.54), fig * (1.0 - bar));
	} else {
		// Channel 4: Music Equalizer Bars & Sunset
		float bars = floor(uv.x * 10.0);
		float h = 0.25 + 0.55 * abs(sin(bars * 1.9 + t * 5.2));
		float on = step(uv.y, h);
		c = mix(vec3(0.04, 0.05, 0.10), vec3(uv.y, 0.88 - uv.y * 0.4, 0.98), on);
	}
	float scan = 0.90 + 0.10 * sin(uv.y * 120.0 + t * 12.0);
	ALBEDO = c * scan * power;
}
"""
	return sh


func _make_tile_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var edge := (x < 2 or y < 2)
			var vein := sin(float(x) * 0.22 + cos(float(y) * 0.16) * 2.0) * 0.03
			var c := Color(0.76, 0.74, 0.70) if edge else Color(0.97 + vein, 0.96 + vein, 0.93 + vein)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_wood_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var w := sin(float(x) * 0.45 + sin(float(y) * 0.18) * 1.6) * 0.10
			var v := clampf(0.92 + w, 0.74, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.92))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_weave_tex() -> ImageTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var v := 0.96 if ((x / 2 + y / 2) % 2 == 0) else 0.88
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_brushed_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 409
	for y in 64:
		var streak := rng.randf_range(0.86, 1.0)
		for x in 64:
			var v := clampf(streak + rng.randf_range(-0.03, 0.03), 0.78, 1.0)
			img.set_pixel(x, y, Color(v, v, v * 1.02))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_concrete_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 992
	for y in 64:
		for x in 64:
			var v := clampf(0.92 + rng.randf_range(-0.09, 0.07), 0.74, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_water_droplet_tex() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var u := (float(x) / 63.0) * 2.0 - 1.0
			var v := (float(y) / 63.0) * 2.0 - 1.0
			var d := sqrt(u * u + v * v)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.35)
			var spec := clampf(1.0 - Vector2(u + 0.22, v + 0.22).length() * 2.1, 0.0, 1.0)
			var col := Color(0.18, 0.68, 0.98, a * 0.96).lerp(Color(0.92, 0.99, 1.0, a), spec * 0.88)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func sync_reflection_weather(weather_idx: int) -> void:
	var tops := [Color(0.38, 0.26, 0.46), Color(0.24, 0.56, 0.88), Color(0.26, 0.31, 0.38)]
	var hors := [Color(0.98, 0.56, 0.28), Color(0.76, 0.88, 0.98), Color(0.46, 0.52, 0.58)]
	var suns := [Color(1.0, 0.72, 0.38), Color(1.0, 0.96, 0.86), Color(0.68, 0.74, 0.82)]
	var wi := clampi(weather_idx, 0, 2)
	if _mat_water_shader:
		_mat_water_shader.set_shader_parameter("sky_refl_top", tops[wi])
		_mat_water_shader.set_shader_parameter("sky_refl_hor", hors[wi])
		_mat_water_shader.set_shader_parameter("sun_tint", suns[wi])
	if _mat_glass_pbr:
		_mat_glass_pbr.set_shader_parameter("refl_top", tops[wi])
		_mat_glass_pbr.set_shader_parameter("refl_hor", hors[wi])


func _ground_y(p: Vector3) -> float:
	if _terrain and _terrain.data:
		var h: float = float(_terrain.data.get_height(p))
		if not is_nan(h):
			return h
	return 33.5


func build_society(center_pos: Vector3, yaw: float, _street_pt: Vector2, _street_dir: Vector2, terrain_node: Node3D) -> void:
	_terrain = terrain_node
	var base_g := _ground_y(center_pos)
	society_center = Vector3(center_pos.x, base_g, center_pos.z)
	society_yaw = yaw
	# Ground courtyard sits FLUSH at street ground_y (`podium_world_y = base_g`), Basement sits TRUE UNDERGROUND (`base_g - BASEMENT_DEPTH`)!
	podium_world_y = base_g
	basement_world_y = base_g - BASEMENT_DEPTH

	for c in get_children():
		c.queue_free()
	towers.clear(); duplexes.clear(); interactive_props.clear(); animated_doors.clear()
	lobby_buildings.clear(); shopkeepers.clear(); footpath_waypoints.clear(); park_play_waypoints.clear()
	_birds.clear(); _koi_fish.clear(); _water_jets.clear(); _water_ripples.clear(); _tower_lifts.clear()
	_batch_xforms.clear(); _shell_records.clear(); _shell_pending_xfs.clear()
	_foliage_trunks.clear(); _foliage_canopies.clear(); _foliage_shrubs.clear(); _foliage_blossoms.clear()
	_foliage_leaves.clear(); _foliage_petals.clear(); _ao_discs.clear(); _lamp_halos.clear()
	active_tower_idx = -1; active_floor_num = 0
	_lift_tower_idx = 0; _lift_cur_floor = 0; _lift_moving = false; _lift_door_open = 0.0; _lift_cab = null

	_batch_root = Node3D.new()
	_batch_root.name = "SocietyBatchedShells"
	add_child(_batch_root)

	var soc_xf := Transform3D(Basis(Vector3.UP, yaw), society_center)
	var pod_xf := soc_xf # Street-level Ground Courtyard!

	# Wide Entrance directly in front of the 22m Ground Gate (z = +82.0) on natural street elevation!
	var gate_apron: Vector3 = soc_xf * Vector3(0.0, 0.0, 82.0)
	home_spawn_pos = Vector3(gate_apron.x, _ground_y(gate_apron) + 0.85, gate_apron.z)
	home_spawn_yaw = yaw + PI

	var tower_defs := [
		{"pos": Vector3(-34.0, 0.0, -52.0), "yaw": yaw},
		{"pos": Vector3(0.0,   0.0, -54.0), "yaw": yaw},
		{"pos": Vector3(34.0,  0.0, -52.0), "yaw": yaw},
		{"pos": Vector3(-54.0, 0.0, -2.0),  "yaw": yaw + PI * 0.5},
		{"pos": Vector3(54.0,  0.0, -2.0),  "yaw": yaw - PI * 0.5},
	]

	# 1. TRUE UNDERGROUND CEMENTED BASEMENT PARKING (-4.2m) + TWO CORNER DRIVE SLOPES (SW IN & SE OUT!) + GROUND DECK WITH EXACT CUTOUTS!
	_build_underground_basement_and_courtyard(soc_xf, tower_defs, yaw)

	# 2. Outer Compound Walls (136m x 136m) with wide 22m Ground Entrance + Perimeter Lamp Posts
	_build_society_perimeter_gate(soc_xf)

	# 3. Outer Square Ring: 5 Tall Towers (A..E), Basement (-4.2m) + Ground (0.0) + 7 Floors + Roof + Aligned Lift + Marble Stairs!
	for t_i in 5:
		var td: Dictionary = tower_defs[t_i]
		var tw_p: Vector3 = pod_xf * (td.pos as Vector3)
		_build_single_tower(t_i, tw_p, float(td.yaw))

	# 4. Square Footpath Ring (±34.5m) with Bushes, Trees & Lamp Posts
	_build_square_footpath_and_lamps(pod_xf)

	# 5. Middle Square Ring: 10 Furnished 3-Floor + Roof Duplexes
	var duplex_defs := [
		{"p": Vector3(-13.5, 0.0, -22.5), "ry": 0.0},
		{"p": Vector3( 13.5, 0.0, -22.5), "ry": 0.0},
		{"p": Vector3(-13.5, 0.0,  22.5), "ry": PI},
		{"p": Vector3( 13.5, 0.0,  22.5), "ry": PI},
		{"p": Vector3(-22.5, 0.0, -11.5), "ry": PI * 0.5},
		{"p": Vector3(-22.5, 0.0,   0.0), "ry": PI * 0.5},
		{"p": Vector3(-22.5, 0.0,  11.5), "ry": PI * 0.5},
		{"p": Vector3( 22.5, 0.0, -11.5), "ry": -PI * 0.5},
		{"p": Vector3( 22.5, 0.0,   0.0), "ry": -PI * 0.5},
		{"p": Vector3( 22.5, 0.0,  11.5), "ry": -PI * 0.5},
	]
	for d_i in duplex_defs.size():
		var dd: Dictionary = duplex_defs[d_i]
		_build_furnished_duplex(d_i, pod_xf * (dd.p as Vector3), yaw + float(dd.ry))

	# 6. Center Circle Park: Lush Grass, Park Benches, 3D Detailed Water Fountain Particles, Birds
	_build_center_circle_park(pod_xf)

	_flush_batch("lal", _mat_lal)
	_flush_batch("cream", _mat_cream)
	_flush_batch("conc", _mat_concrete)
	_flush_batch("cement", _mat_cement_floor)
	_flush_batch("trim", _mat_trim)
	_flush_batch("glass", _mat_glass_pbr)
	_flush_batch("roof", _mat_roof_terrace)
	_flush_batch("rooftile", _mat_roof_tiles)
	_flush_batch("wood", _mat_wood)
	_flush_batch("tile", _mat_tile)
	_flush_batch("sofa", _mat_sofa)
	_flush_batch("bed", _mat_bed)
	_flush_batch("kitchen", _mat_kitchen)
	_flush_batch("bath", _mat_bath_tile)
	_flush_batch("porc", _mat_white_porcelain)
	_flush_batch("glow", _mat_glow)
	_flush_batch("yellow", _mat_yellow_line)
	_flush_batch("grass", _mat_grass)
	_flush_batch("bush", _mat_bush)
	_flush_batch("pot", _mat_pot)
	_flush_batch("rug", _mat_rug)
	_flush_batch("iwall", _mat_interior_wall)
	_flush_batch("steel", _mat_steel_lift)
	_flush_organic_foliage()

	if not _shell_pending_xfs.is_empty():
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.mesh = _unit_box
		smm.instance_count = _shell_pending_xfs.size()
		for i in _shell_pending_xfs.size():
			smm.set_instance_transform(i, _shell_pending_xfs[i])
		_shells_mmi = MultiMeshInstance3D.new()
		_shells_mmi.name = "SocietyTowerFloorShellsMM"
		_shells_mmi.multimesh = smm
		_shells_mmi.material_override = _mat_lal
		_shells_mmi.visibility_range_end = 0.0
		_shells_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_batch_root.add_child(_shells_mmi)

	_active_floor_root = Node3D.new(); _active_floor_root.name = "ActiveTowerFloorStream"; add_child(_active_floor_root)
	_active_roof_root = Node3D.new(); _active_roof_root.name = "ActiveTowerRoofStream"; add_child(_active_roof_root)

	if not _tower_lifts.is_empty():
		_lift_cab = _tower_lifts[0].cab


func _subtract_hole_from_rects(rects: Array[Array], h: Array) -> Array[Array]:
	var out: Array[Array] = []
	var hx0: float = float(h[0]); var hx1: float = float(h[1])
	var hz0: float = float(h[2]); var hz1: float = float(h[3])
	for r in rects:
		var rx0: float = float(r[0]); var rx1: float = float(r[1])
		var rz0: float = float(r[2]); var rz1: float = float(r[3])
		if rx1 <= hx0 + 0.01 or rx0 >= hx1 - 0.01 or rz1 <= hz0 + 0.01 or rz0 >= hz1 - 0.01:
			out.append(r)
			continue
		if rx0 < hx0: out.append([rx0, hx0, rz0, rz1])
		if hx1 < rx1: out.append([hx1, rx1, rz0, rz1])
		var cx0 := maxf(rx0, hx0); var cx1 := minf(rx1, hx1)
		if cx1 > cx0 + 0.01:
			if rz0 < hz0: out.append([cx0, cx1, rz0, hz0])
			if hz1 < rz1: out.append([cx0, cx1, hz1, rz1])
	return out


func _add_tower_slab_with_holes(mat_key: String, world_xf: Transform3D, sb: StaticBody3D, vis_parent: Node3D, fy: float, thick: float, holes: Array[Array]) -> void:
	# Emits exact gap-free [-14..14] x [-9..9] floor/ceiling/terrace rectangles excluding ONLY shaft & stairwell pits!
	var rects: Array[Array] = [[-TOWER_W * 0.5, TOWER_W * 0.5, -TOWER_D * 0.5, TOWER_D * 0.5]]
	for h in holes:
		rects = _subtract_hole_from_rects(rects, h)
	var use_mat: Material = _mat_roof_terrace if mat_key == "roof" else (_mat_interior_wall if mat_key == "iwall" else _mat_tile)
	for pr in rects:
		var pw: float = float(pr[1]) - float(pr[0])
		var pd: float = float(pr[3]) - float(pr[2])
		if pw > 0.04 and pd > 0.04:
			var cx: float = (float(pr[0]) + float(pr[1])) * 0.5
			var cz: float = (float(pr[2]) + float(pr[3])) * 0.5
			if vis_parent != null:
				_add_local_wall(use_mat, sb, vis_parent, Vector3(cx, fy, cz), Vector3(pw + 0.04, thick, pd + 0.04))
			else:
				_add_static_box(mat_key, world_xf, sb, Vector3(cx, fy, cz), Vector3(pw + 0.04, thick, pd + 0.04))


func _build_underground_basement_and_courtyard(soc_xf: Transform3D, tower_defs: Array, soc_yaw: float) -> void:
	var sb := StaticBody3D.new()
	sb.name = "UndergroundBasementAndCourtyard"
	sb.collision_layer = 1; sb.collision_mask = 3
	sb.transform = soc_xf
	add_child(sb)

	var by := -BASEMENT_DEPTH
	# 1. ALL-CEMENTED UNDERGROUND BASEMENT FLOOR (132m x 132m solid cemented bottom + retaining walls enclosing underground!)
	_add_static_box("cement", soc_xf, sb, Vector3(0.0, by - 0.14, 0.0), Vector3(132.0, 0.28, 132.0))
	for rw in [
		[Vector3(-63.8, by * 0.5, 0.0), Vector3(0.6, BASEMENT_DEPTH, 128.0)],
		[Vector3( 63.8, by * 0.5, 0.0), Vector3(0.6, BASEMENT_DEPTH, 128.0)],
		[Vector3(0.0, by * 0.5, -63.8), Vector3(128.0, BASEMENT_DEPTH, 0.6)],
		[Vector3(0.0, by * 0.5,  63.8), Vector3(128.0, BASEMENT_DEPTH, 0.6)],
	]:
		_add_static_box("cement", soc_xf, sb, rw[0], rw[1])

	# 2. GROUND-LEVEL COURTYARD DECK (y = 0.0 flush with street gate!) cutting ONLY:
	#    - SW Entry Underground Slope Well (x: -55.8..-46.2, z: +23.5..+56.5)
	#    - SE Exit Underground Slope Well  (x: +46.2..+55.8, z: +23.5..+56.5)
	#    - Exact 5 Tower Elevator Shafts + Exact 5 Tower Stairwell Flight Openings!
	var deck_rects: Array[Array] = [[-68.0, 68.0, -68.0, 68.0]]
	deck_rects = _subtract_hole_from_rects(deck_rects, [-55.8, -46.2, 23.5, 56.5]) # SW Down Slope
	deck_rects = _subtract_hole_from_rects(deck_rects, [ 46.2,  55.8, 23.5, 56.5]) # SE Up Slope

	var tower_boxes: Array[Array] = []
	for td in tower_defs:
		var tpos: Vector3 = td.pos
		var rel_b := Basis(Vector3.UP, float(td.yaw) - soc_yaw)
		# Subtract BOTH the Tower Lift Pit AND Stairwell Flight Hole (leaving EVERY area in front/left of Elevator SOLID!)
		for loc_hole in [[-12.82, -10.38, -1.24, 1.24], [-13.55, -10.40, 2.48, 7.02]]:
			var x0 := float(loc_hole[0]); var x1 := float(loc_hole[1])
			var z0 := float(loc_hole[2]); var z1 := float(loc_hole[3])
			var min_x := 1e9; var max_x := -1e9; var min_z := 1e9; var max_z := -1e9
			for c3 in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1)]:
				var wc: Vector3 = tpos + rel_b * (c3 as Vector3)
				min_x = minf(min_x, wc.x); max_x = maxf(max_x, wc.x)
				min_z = minf(min_z, wc.z); max_z = maxf(max_z, wc.z)
			deck_rects = _subtract_hole_from_rects(deck_rects, [min_x, max_x, min_z, max_z])
		# Record outer Tower clearance so NO parking pillar spawns inside any Tower Annex or Lobby!
		var tmin_x := 1e9; var tmax_x := -1e9; var tmin_z := 1e9; var tmax_z := -1e9
		for tc3 in [Vector3(-14.5, 0, -9.5), Vector3(14.5, 0, -9.5), Vector3(-14.5, 0, 9.5), Vector3(14.5, 0, 9.5)]:
			var wt: Vector3 = tpos + rel_b * (tc3 as Vector3)
			tmin_x = minf(tmin_x, wt.x); tmax_x = maxf(tmax_x, wt.x)
			tmin_z = minf(tmin_z, wt.z); tmax_z = maxf(tmax_z, wt.z)
		tower_boxes.append([tmin_x, tmax_x, tmin_z, tmax_z])

	for pr in deck_rects:
		var pw: float = float(pr[1]) - float(pr[0]); var pd: float = float(pr[3]) - float(pr[2])
		if pw > 0.04 and pd > 0.04:
			var cx: float = (float(pr[0]) + float(pr[1])) * 0.5; var cz: float = (float(pr[2]) + float(pr[3])) * 0.5
			_add_static_box("conc", soc_xf, sb, Vector3(cx, -0.14, cz), Vector3(pw + 0.02, 0.28, pd + 0.02))
	# Flush Street Gate Threshold Apron connecting South Road seamlessly onto Ground Courtyard
	_add_static_box("cement", soc_xf, sb, Vector3(0.0, -0.10, 74.0), Vector3(24.0, 0.22, 16.0))
	# Solid Ground-Level Perimeter Apron Collar sealing the entire ±62..±72m society border (zero pit/trench around walls!)
	for edge_c in [
		[Vector3(0.0, -0.14, -67.5), Vector3(144.0, 0.34, 9.5)],
		[Vector3(0.0, -0.14,  67.5), Vector3(144.0, 0.34, 9.5)],
		[Vector3(-67.5, -0.14, 0.0), Vector3(9.5, 0.34, 144.0)],
		[Vector3( 67.5, -0.14, 0.0), Vector3(9.5, 0.34, 144.0)],
	]:
		_add_static_box("cement", soc_xf, sb, edge_c[0], edge_c[1])

	# 3. TWO WIDE UNDERGROUND CORNER DRIVE SLOPES:
	#    SW Corner (-51, z=+56.5 -> +23.5): Slope DOWN from Ground (0.0) into Underground Basement (-4.20)
	#    SE Corner (+51, z=+23.5 -> +56.5): Slope UP from Underground Basement (-4.20) back to Ground (0.0)
	#    Solid gray cement wedge all the way to y = -4.25 (zero hollow underside!) + sloped cement side railings!
	var r_len := 33.0
	var r_ang := atan2(BASEMENT_DEPTH, r_len)
	var r_hyp := sqrt(r_len * r_len + BASEMENT_DEPTH * BASEMENT_DEPTH)
	for slope_x in [-51.0, 51.0]:
		var sx := float(slope_x)
		_build_solid_ramp_wedge(soc_xf, sb, sx, 9.2, 23.5, 56.5, -BASEMENT_DEPTH, 0.0)
		# Yellow center guideline strips flush atop ramp surface
		_push_box("yellow", soc_xf * Transform3D(Basis(Vector3.RIGHT, -r_ang), Vector3(sx, -BASEMENT_DEPTH * 0.5 + 0.025, 40.0)), Vector3(0.24, 0.03, r_hyp - 0.8))
		# Sloped Solid Cement Side Railings hugging BOTH tilted edges so vehicles cannot fall sideways!
		for r_side in [-4.72, 4.72]:
			_add_static_box("conc", soc_xf, sb, Vector3(sx + float(r_side), -BASEMENT_DEPTH * 0.5 + 0.50, 40.0), Vector3(0.28, 1.10, r_hyp), Basis(Vector3.RIGHT, -r_ang))
		# Courtyard ground-level protective parapets bordering ramp cutout (left/right + far north edge)
		_add_static_box("lal", soc_xf, sb, Vector3(sx - 4.82, 0.48, 39.5), Vector3(0.26, 0.96, 33.5))
		_add_static_box("lal", soc_xf, sb, Vector3(sx + 4.82, 0.48, 39.5), Vector3(0.26, 0.96, 33.5))
		_add_static_box("lal", soc_xf, sb, Vector3(sx, 0.48, 23.3), Vector3(9.8, 0.96, 0.28))
		# Arch gantry sign at Top Courtyard entrance of each ramp!
		_push_box("trim", soc_xf * Transform3D(Basis(), Vector3(sx, 2.75, 56.2)), Vector3(9.8, 0.65, 0.35))
		var glbl := Label3D.new()
		glbl.text = "SW BASEMENT SLOPE [DRIVE DOWN IN]" if sx < 0.0 else "SE BASEMENT EXIT [DRIVE UP OUT]"
		glbl.font_size = 30; glbl.pixel_size = 0.0085; glbl.modulate = Color(1.0, 0.92, 0.36); glbl.outline_size = 7
		glbl.position = Vector3(sx, 2.75, 56.45)
		var gh := Node3D.new(); gh.transform = soc_xf; gh.add_child(glbl); add_child(gh)

	# 4. Underground Basement Support Columns & Tube Lights (strictly outside Tower footprints & Drive Ramps!)
	for px in [-38.0, -22.0, -8.0, 8.0, 22.0, 38.0]:
		for pz in [-36.0, -16.0, 4.0, 24.0, 44.0]:
			var in_tower := false
			for tb in tower_boxes:
				if float(px) > float(tb[0]) - 2.0 and float(px) < float(tb[1]) + 2.0 and float(pz) > float(tb[2]) - 2.0 and float(pz) < float(tb[3]) + 2.0:
					in_tower = true; break
			if in_tower:
				continue
			_add_static_box("conc", soc_xf, sb, Vector3(float(px), -BASEMENT_DEPTH * 0.5, float(pz)), Vector3(0.85, BASEMENT_DEPTH, 0.85))
			_push_box("glow", soc_xf * Transform3D(Basis(), Vector3(float(px), -0.34, float(pz))), Vector3(2.2, 0.08, 0.22))

	# 5. Yellow Painted Parking Bays & Real Low-Poly Resident Cars inside the Underground Cemented Basement!
	var car_k := 0
	for bx in [-30.0, -15.0, 15.0, 30.0]:
		for bz in [-26.0, -6.0, 14.0, 34.0]:
			for sub in [-2.6, 2.6]:
				var cx := float(bx) + float(sub); var cz := float(bz)
				_push_box("yellow", soc_xf * Transform3D(Basis(), Vector3(cx - 1.35, by + 0.02, cz)), Vector3(0.12, 0.02, 5.2))
				_push_box("yellow", soc_xf * Transform3D(Basis(), Vector3(cx + 1.35, by + 0.02, cz)), Vector3(0.12, 0.02, 5.2))
				_push_box("yellow", soc_xf * Transform3D(Basis(), Vector3(cx, by + 0.02, cz - 2.6)), Vector3(2.8, 0.02, 0.12))
				if (car_k % 2) == 0:
					_spawn_basement_parked_car(soc_xf * Transform3D(Basis(), Vector3(cx, by + 0.02, cz)), (car_k / 2) % BASEMENT_CAR_SPECS.size())
				car_k += 1


func _build_solid_ramp_wedge(soc_xf: Transform3D, sb: StaticBody3D, sx: float, rw: float, z_bot: float, z_top: float, y_bot: float, y_top: float) -> void:
	var hw := rw * 0.5
	var y_base := y_bot - 0.12
	var pts := PackedVector3Array([
		Vector3(sx - hw, y_base, z_bot), Vector3(sx + hw, y_base, z_bot),
		Vector3(sx - hw, y_base, z_top), Vector3(sx + hw, y_base, z_top),
		Vector3(sx - hw, y_bot,  z_bot), Vector3(sx + hw, y_bot,  z_bot),
		Vector3(sx - hw, y_top,  z_top), Vector3(sx + hw, y_top,  z_top),
	])
	var cs := CollisionShape3D.new()
	var cvx := ConvexPolygonShape3D.new()
	cvx.points = pts
	cs.shape = cvx
	sb.add_child(cs)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	# Top flush slope deck (facing up-back toward -Z/+Y)
	add_quad.call(pts[4], pts[5], pts[7], pts[6])
	# Left & Right solid cement wedge side walls down to basement slab
	add_quad.call(pts[0], pts[2], pts[6], pts[4])
	add_quad.call(pts[1], pts[5], pts[7], pts[3])
	# Back high vertical cement end face (under courtyard threshold)
	add_quad.call(pts[2], pts[3], pts[7], pts[6])
	# Bottom cap
	add_quad.call(pts[0], pts[1], pts[3], pts[2])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "BasementRampWedge_%d" % roundi(sx)
	mi.mesh = st.commit()
	mi.material_override = _mat_cement_floor
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = soc_xf
	add_child(mi)


func _spawn_basement_parked_car(wxf: Transform3D, spec_idx: int) -> void:
	var sp: Dictionary = BASEMENT_CAR_SPECS[clampi(spec_idx, 0, BASEMENT_CAR_SPECS.size() - 1)]
	var car_h := Node3D.new()
	car_h.transform = wxf
	add_child(car_h)
	var bsc := ResourceLoader.load(str(sp.body)) as PackedScene
	if bsc:
		var binst := bsc.instantiate() as Node3D
		if binst:
			car_h.add_child(binst)
			for m in binst.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 56.0
				if mi.mesh:
					for s in mi.mesh.get_surface_count():
						var bm := mi.mesh.surface_get_material(s)
						if bm and ("CarPaintBody" in bm.resource_name or "CarPaintBody" in mi.mesh.surface_get_name(s)):
							var pm := StandardMaterial3D.new()
							pm.albedo_color = sp.col; pm.metallic = 0.72; pm.roughness = 0.24
							mi.set_surface_override_material(s, pm)
	var wsc := ResourceLoader.load(str(sp.wheel)) as PackedScene
	if wsc:
		var wx: float = float(sp.wx); var fz: float = float(sp.fz); var rz: float = float(sp.rz); var ry: float = float(sp.ry)
		for wp in [Vector3(wx, ry, fz), Vector3(-wx, ry, fz), Vector3(wx, ry, rz), Vector3(-wx, ry, rz)]:
			var wi := wsc.instantiate() as Node3D
			if wi:
				wi.position = wp
				if wp.x < 0.0: wi.rotation.y = PI
				for ch in wi.find_children("*", "MeshInstance3D", true, false):
					(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					(ch as MeshInstance3D).visibility_range_end = 48.0
				car_h.add_child(wi)


func _build_society_perimeter_gate(soc_xf: Transform3D) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1; sb.collision_mask = 3
	sb.transform = soc_xf
	add_child(sb)

	for sgn_v in [-1.0, 1.0]:
		var sgn := float(sgn_v)
		_add_static_box("lal", soc_xf, sb, Vector3(sgn * 40.0, 1.6, 68.0), Vector3(58.0, 3.2, 0.55))
		_add_static_box("cream", soc_xf, sb, Vector3(sgn * 11.8, 3.6, 68.0), Vector3(1.4, 7.2, 1.4))
		_add_static_box("cream", soc_xf, sb, Vector3(sgn * 14.5, 1.5, 65.5), Vector3(2.8, 3.0, 2.8))
	_add_static_box("lal", soc_xf, sb, Vector3(0.0, 6.8, 68.0), Vector3(25.2, 1.5, 1.1))
	_add_static_box("lal", soc_xf, sb, Vector3(-68.0, 2.6, 0.0), Vector3(0.55, 5.2, 136.0))
	_add_static_box("lal", soc_xf, sb, Vector3(68.0, 2.6, 0.0), Vector3(0.55, 5.2, 136.0))
	_add_static_box("lal", soc_xf, sb, Vector3(0.0, 2.6, -68.0), Vector3(136.0, 5.2, 0.55))

	var arch_lbl := Label3D.new()
	arch_lbl.text = "SUNCREST RESIDENCY\nMAIN GATE • UNDERGROUND PARKING"
	arch_lbl.font_size = 48; arch_lbl.pixel_size = 0.0125
	arch_lbl.modulate = Color(1.0, 0.92, 0.52); arch_lbl.outline_size = 12; arch_lbl.outline_modulate = Color(0.18, 0.03, 0.02)
	arch_lbl.position = Vector3(0.0, 6.85, 68.75)
	var sign_h := Node3D.new(); sign_h.transform = soc_xf; sign_h.add_child(arch_lbl); add_child(sign_h)

	for lx in [-58.0, -34.0, -16.0, 16.0, 34.0, 58.0]:
		_spawn_lamp_post(soc_xf * Transform3D(Basis(), Vector3(float(lx), 0.0, 64.0)))
		_spawn_lamp_post(soc_xf * Transform3D(Basis(), Vector3(float(lx), 0.0, -64.0)))
	for lz in [-42.0, -14.0, 14.0, 42.0]:
		_spawn_lamp_post(soc_xf * Transform3D(Basis(), Vector3(-64.0, 0.0, float(lz))))
		_spawn_lamp_post(soc_xf * Transform3D(Basis(), Vector3( 64.0, 0.0, float(lz))))


func _spawn_lamp_post(wxf: Transform3D) -> void:
	# Beveled stone plinth + tapered post + arm + emissive globe + soft additive bloom halo
	_push_box("conc", wxf * Transform3D(Basis(), Vector3(0.0, 0.14, 0.0)), Vector3(0.42, 0.28, 0.42))
	_push_box("trim", wxf * Transform3D(Basis(), Vector3(0.0, 2.35, 0.0)), Vector3(0.14, 4.45, 0.14))
	_push_box("trim", wxf * Transform3D(Basis(), Vector3(0.0, 4.65, 0.35)), Vector3(0.16, 0.12, 0.85))
	_push_box("glow", wxf * Transform3D(Basis(), Vector3(0.0, 4.55, 0.68)), Vector3(0.38, 0.14, 0.42))
	_lamp_halos.append(wxf * Transform3D(Basis(), Vector3(0.0, 4.46, 0.68)))
	_ao_discs.append(wxf * Transform3D(Basis.from_scale(Vector3(0.85, 1.0, 0.85)), Vector3(0.0, 0.115, 0.0)))


func _spawn_corner_plant(wxf: Transform3D) -> void:
	# Organic rounded terracotta-potted ornamental fern/shrub (zero cube boxes!)
	var pot := MeshInstance3D.new(); var pm := CylinderMesh.new()
	pm.top_radius = 0.22; pm.bottom_radius = 0.16; pm.height = 0.42; pm.radial_segments = 10
	pot.mesh = pm; pot.material_override = _mat_pot; pot.transform = wxf * Transform3D(Basis(), Vector3(0.0, 0.21, 0.0))
	pot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _batch_root.add_child(pot)
	_foliage_shrubs.append(wxf * Transform3D(Basis.from_scale(Vector3(0.56, 0.48, 0.56)), Vector3(0.0, 0.58, 0.0)))
	_foliage_canopies.append(wxf * Transform3D(Basis.from_scale(Vector3(0.22, 0.18, 0.22)), Vector3(0.04, 0.78, -0.04)))


func _build_square_footpath_and_lamps(pod_xf: Transform3D) -> void:
	var fp_r := 34.5; var fp_w := 4.4; var full_span := fp_r * 2.0 + fp_w
	for edge_def in [
		{"p": Vector3(0.0, 0.05, -fp_r), "s": Vector3(full_span, 0.10, fp_w)},
		{"p": Vector3(0.0, 0.05,  fp_r), "s": Vector3(full_span, 0.10, fp_w)},
		{"p": Vector3(-fp_r, 0.05, 0.0), "s": Vector3(fp_w, 0.10, fp_r * 2.0 - fp_w)},
		{"p": Vector3( fp_r, 0.05, 0.0), "s": Vector3(fp_w, 0.10, fp_r * 2.0 - fp_w)},
	]:
		_push_box("tile", pod_xf * Transform3D(Basis(), edge_def.p), edge_def.s)

	for pt2 in [
		Vector2(-fp_r, -fp_r), Vector2(0.0, -fp_r), Vector2(fp_r, -fp_r),
		Vector2(fp_r, 0.0), Vector2(fp_r, fp_r), Vector2(0.0, fp_r),
		Vector2(-fp_r, fp_r), Vector2(-fp_r, 0.0),
	]:
		footpath_waypoints.append(pod_xf * Vector3(pt2.x, 0.10, pt2.y))

	var rng := RandomNumberGenerator.new(); rng.seed = 7711
	for side_i in range(-32, 33, 8):
		var s_f := float(side_i)
		for edge_pt in [Vector3(s_f, 0.0, -37.2), Vector3(s_f, 0.0, 37.2), Vector3(-37.2, 0.0, s_f), Vector3(37.2, 0.0, s_f)]:
			if edge_pt.z > 35.0 and absf(edge_pt.x) < 7.5:
				continue
			_spawn_society_bush(pod_xf * Transform3D(Basis(), edge_pt), rng.randf_range(0.85, 1.15))
			if (absi(side_i) % 16) == 0:
				_spawn_lamp_post(pod_xf * Transform3D(Basis(), edge_pt + Vector3(0.0, 0.0, 0.4 if edge_pt.z < 0 else -0.4)))
			elif (absi(side_i) % 16) == 8:
				_spawn_society_tree(pod_xf * Transform3D(Basis(), edge_pt + Vector3(0.0, 0.0, -1.2 if edge_pt.z < 0 else 1.2)), rng.randf_range(0.95, 1.32))


func _spawn_society_bush(wxf: Transform3D, sc: float) -> void:
	# Multi-lobe organic rounded garden shrub + subtle warm flowering tips
	_foliage_shrubs.append(wxf * Transform3D(Basis.from_scale(Vector3(1.15 * sc, 0.85 * sc, 1.15 * sc)), Vector3(0.0, 0.42 * sc, 0.0)))
	_foliage_shrubs.append(wxf * Transform3D(Basis.from_scale(Vector3(0.75 * sc, 0.65 * sc, 0.75 * sc)), Vector3(0.45 * sc, 0.34 * sc, 0.18 * sc)))
	_foliage_shrubs.append(wxf * Transform3D(Basis.from_scale(Vector3(0.72 * sc, 0.62 * sc, 0.72 * sc)), Vector3(-0.42 * sc, 0.32 * sc, -0.18 * sc)))
	_foliage_blossoms.append(wxf * Transform3D(Basis.from_scale(Vector3.ONE * (0.14 * sc)), Vector3(0.18 * sc, 0.80 * sc, 0.15 * sc)))
	_foliage_blossoms.append(wxf * Transform3D(Basis.from_scale(Vector3.ONE * (0.12 * sc)), Vector3(-0.22 * sc, 0.68 * sc, -0.12 * sc)))


func _spawn_society_tree(wxf: Transform3D, sc: float) -> void:
	# Space-colonization inspired recursive branching skeleton + instanced foliage/blossom clusters + ground AO
	var is_blossom := (int(absf(wxf.origin.x * 13.0 + wxf.origin.z * 7.0)) % 2 == 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(wxf.origin.x * 97.0 + wxf.origin.z * 193.0)) + 11
	_ao_discs.append(wxf * Transform3D(Basis.from_scale(Vector3(3.2 * sc, 1.0, 3.2 * sc)), Vector3(0.0, 0.115, 0.0)))

	# Primary tapered trunk
	_foliage_trunks.append(wxf * Transform3D(Basis.from_scale(Vector3(0.95 * sc, 1.12 * sc, 0.95 * sc)), Vector3(0.0, 1.55 * sc, 0.0)))
	var fork_top := Vector3(0.0, 2.75 * sc, 0.0)
	var limbs := 4
	for bi in limbs:
		var ang := float(bi) * TAU / float(limbs) + rng.randf_range(-0.28, 0.28)
		var tilt := rng.randf_range(0.46, 0.72)
		var limb_dir := Vector3(cos(ang) * sin(tilt), cos(tilt), sin(ang) * sin(tilt)).normalized()
		var limb_len := rng.randf_range(1.45, 2.05) * sc
		var limb_mid := fork_top + limb_dir * (limb_len * 0.5)
		var q1 := Quaternion(Vector3.UP, limb_dir)
		_foliage_trunks.append(wxf * Transform3D(Basis(q1).scaled(Vector3(0.44 * sc, limb_len / 2.9, 0.44 * sc)), limb_mid))

		# Two secondary twigs radiating outward toward canopy attraction points
		var limb_end := fork_top + limb_dir * limb_len
		for ti in 2:
			var t_ang := ang + (0.58 if ti == 0 else -0.58)
			var t_dir := Vector3(cos(t_ang) * 0.68, rng.randf_range(0.55, 0.85), sin(t_ang) * 0.68).normalized()
			var t_len := rng.randf_range(0.9, 1.35) * sc
			var t_mid := limb_end + t_dir * (t_len * 0.5)
			var t_tip := limb_end + t_dir * t_len
			var q2 := Quaternion(Vector3.UP, t_dir)
			_foliage_trunks.append(wxf * Transform3D(Basis(q2).scaled(Vector3(0.22 * sc, t_len / 2.9, 0.22 * sc)), t_mid))

			# Instanced layered leaf/blossom cards clustered tightly around each real branch tip!
			for li in 7:
				var off := Vector3(rng.randf_range(-0.85, 0.85), rng.randf_range(-0.42, 0.62), rng.randf_range(-0.85, 0.85)) * sc
				var lb := Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.0, TAU), rng.randf_range(-0.8, 0.8))).scaled(Vector3.ONE * rng.randf_range(0.55, 0.92) * sc)
				var lxf := wxf * Transform3D(lb, t_tip + off)
				if is_blossom:
					_foliage_petals.append(lxf)
				else:
					_foliage_leaves.append(lxf)
	# Inner crown fill leaves/blossoms
	for ci in 6:
		var c_off := Vector3(rng.randf_range(-0.75, 0.75), rng.randf_range(0.55, 1.65), rng.randf_range(-0.75, 0.75)) * sc
		var cb := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, TAU), rng.randf_range(-0.6, 0.6))).scaled(Vector3.ONE * rng.randf_range(0.70, 1.05) * sc)
		if is_blossom:
			_foliage_petals.append(wxf * Transform3D(cb, fork_top + c_off))
		else:
			_foliage_leaves.append(wxf * Transform3D(cb, fork_top + c_off))


func _build_center_circle_park(pod_xf: Transform3D) -> void:
	var park_root := Node3D.new()
	park_root.name = "CenterCirclePark"
	park_root.transform = pod_xf
	add_child(park_root)

	var sb := StaticBody3D.new()
	sb.collision_layer = 1; sb.collision_mask = 3
	park_root.add_child(sb)

	# Smooth high-segment circular emerald lawn + crisp circular granite perimeter curb!
	var lawn := MeshInstance3D.new()
	var lcyl := CylinderMesh.new(); lcyl.top_radius = 13.35; lcyl.bottom_radius = 13.55; lcyl.height = 0.20; lcyl.radial_segments = 48
	lawn.mesh = lcyl; lawn.material_override = _mat_grass; lawn.position = Vector3(0.0, 0.10, 0.0)
	lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park_root.add_child(lawn)

	var ring_curb := MeshInstance3D.new()
	var tor := TorusMesh.new(); tor.inner_radius = 13.18; tor.outer_radius = 13.78; tor.rings = 48; tor.ring_segments = 8
	ring_curb.mesh = tor; ring_curb.material_override = _mat_cream; ring_curb.position = Vector3(0.0, 0.20, 0.0)
	ring_curb.scale = Vector3(1.0, 0.65, 1.0); ring_curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park_root.add_child(ring_curb)

	# Smooth circular stepped tile Apron around fountain (r = 5.4m) + Cardinal walkways
	var center_apron := MeshInstance3D.new()
	var ccyl := CylinderMesh.new(); ccyl.top_radius = 5.35; ccyl.bottom_radius = 5.55; ccyl.height = 0.24; ccyl.radial_segments = 36
	center_apron.mesh = ccyl; center_apron.material_override = _mat_tile; center_apron.position = Vector3(0.0, 0.12, 0.0)
	center_apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park_root.add_child(center_apron)

	for seg_i in 8:
		var ang := float(seg_i) * TAU / 8.0
		if (seg_i % 2) == 1:
			_spawn_lamp_post(pod_xf * Transform3D(Basis(Vector3.UP, ang), Vector3(sin(ang) * 12.1, 0.18, cos(ang) * 12.1)))
			_spawn_society_bush(pod_xf * Transform3D(Basis(), Vector3(sin(ang) * 11.4, 0.18, cos(ang) * 11.4)), 0.85)

	_push_box("tile", pod_xf * Transform3D(Basis(), Vector3(0.0, 0.195, 0.0)), Vector3(2.8, 0.06, 26.9))
	_push_box("tile", pod_xf * Transform3D(Basis(), Vector3(0.0, 0.195, 0.0)), Vector3(26.9, 0.06, 2.8))

	# Hollow sculpted white marble fountain basin (lower slab + hollow ring wall so caustics & koi stay 100% visible!)
	var f_base := MeshInstance3D.new()
	var fbcm := CylinderMesh.new(); fbcm.top_radius = 3.40; fbcm.bottom_radius = 3.55; fbcm.height = 0.34; fbcm.radial_segments = 40
	f_base.mesh = fbcm; f_base.material_override = _mat_white_porcelain; f_base.position = Vector3(0.0, 0.27, 0.0)
	park_root.add_child(f_base)
	for seg_k in 24:
		var wa := float(seg_k) * TAU / 24.0
		var wall_s := MeshInstance3D.new()
		var wbm := BoxMesh.new(); wbm.size = Vector3(0.92, 0.52, 0.38)
		wall_s.mesh = wbm; wall_s.material_override = _mat_white_porcelain
		wall_s.position = Vector3(sin(wa) * 3.16, 0.56, cos(wa) * 3.16)
		wall_s.rotation.y = wa
		park_root.add_child(wall_s)
	var fcs := CollisionShape3D.new(); var fc_cyl := CylinderShape3D.new(); fc_cyl.radius = 3.35; fc_cyl.height = 0.72
	fcs.shape = fc_cyl; fcs.position = Vector3(0.0, 0.45, 0.0); sb.add_child(fcs)

	# Beveled marble rim collar around basin lip (shape grammar detail!)
	var f_rim := MeshInstance3D.new()
	var rtor := TorusMesh.new(); rtor.inner_radius = 2.98; rtor.outer_radius = 3.38; rtor.rings = 40; rtor.ring_segments = 10
	f_rim.mesh = rtor; f_rim.material_override = _mat_white_porcelain; f_rim.position = Vector3(0.0, 0.80, 0.0); f_rim.scale = Vector3(1.0, 0.44, 1.0)
	park_root.add_child(f_rim)

	# Mosaic pool floor with animated dancing Voronoi caustic light shader
	var f_floor := MeshInstance3D.new()
	var fl_cyl := CylinderMesh.new(); fl_cyl.top_radius = 3.00; fl_cyl.bottom_radius = 3.00; fl_cyl.height = 0.06; fl_cyl.radial_segments = 32
	f_floor.mesh = fl_cyl; f_floor.material_override = _mat_caustics_floor; f_floor.position = Vector3(0.0, 0.46, 0.0)
	f_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park_root.add_child(f_floor)

	# Custom GLSL Water Shader disc (circular discard, moving ripples, Fresnel reflection, shoreline & center foam ring)
	var f_water := MeshInstance3D.new()
	var wpm := PlaneMesh.new(); wpm.size = Vector2(6.02, 6.02); wpm.subdivide_width = 24; wpm.subdivide_depth = 24
	f_water.mesh = wpm; f_water.material_override = _mat_water_shader; f_water.position = Vector3(0.0, 0.74, 0.0)
	f_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park_root.add_child(f_water)

	# 6 Animated Koi Fish gliding smoothly inside the caustic-lit fountain basin!
	var koi_cols := [
		Color(0.98, 0.34, 0.10), # Kohaku orange
		Color(0.98, 0.76, 0.14), # Yamabuki gold
		Color(0.96, 0.94, 0.90), # Platinum white
		Color(0.94, 0.22, 0.14), # Crimson Koi
		Color(1.00, 0.56, 0.14), # Sunset amber
		Color(0.96, 0.88, 0.82), # Cream Sanke
	]
	for ki in koi_cols.size():
		_spawn_koi_fish(park_root, ki, koi_cols[ki])

	var f_col := MeshInstance3D.new()
	var colm := CylinderMesh.new(); colm.top_radius = 0.42; colm.bottom_radius = 0.64; colm.height = 1.95; colm.radial_segments = 16
	f_col.mesh = colm; f_col.material_override = _mat_white_porcelain; f_col.position = Vector3(0.0, 1.40, 0.0)
	park_root.add_child(f_col)

	var f_bowl := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 1.48; bm.bottom_radius = 0.62; bm.height = 0.44; bm.radial_segments = 24
	f_bowl.mesh = bm; f_bowl.material_override = _mat_white_porcelain; f_bowl.position = Vector3(0.0, 2.30, 0.0)
	park_root.add_child(f_bowl)

	var f_top := MeshInstance3D.new()
	var tm := CylinderMesh.new(); tm.top_radius = 0.22; tm.bottom_radius = 0.36; tm.height = 0.52; tm.radial_segments = 14
	f_top.mesh = tm; f_top.material_override = _mat_white_porcelain; f_top.position = Vector3(0.0, 2.70, 0.0)
	park_root.add_child(f_top)

	# Park reflections handled by crisp Fresnel sky shaders (skips heavy 6-face UPDATE_ONCE cubemap stall on startup)

	_build_fountain_particles(park_root)

	# Drifting pink blossom petals gently swirling over the center park circle (desktop only for GLES3 speed)
	if not (OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")):
		var pk_petals := GPUParticles3D.new()
		pk_petals.name = "ParkBlossomPetals3D"
		pk_petals.position = Vector3(0.0, 5.2, 0.0)
		pk_petals.amount = 42; pk_petals.lifetime = 5.0; pk_petals.preprocess = 0.0
		pk_petals.visibility_range_end = 75.0
		var pk_pm := ParticleProcessMaterial.new()
		pk_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pk_pm.emission_ring_radius = 12.5; pk_pm.emission_ring_inner_radius = 3.2; pk_pm.emission_ring_height = 2.0
		pk_pm.direction = Vector3(0.4, -0.8, 0.3).normalized(); pk_pm.spread = 42.0
		pk_pm.initial_velocity_min = 0.6; pk_pm.initial_velocity_max = 1.3
		pk_pm.gravity = Vector3(0.12, -0.35, 0.08); pk_pm.scale_min = 0.7; pk_pm.scale_max = 1.3
		pk_petals.process_material = pk_pm
		var pqm := QuadMesh.new(); pqm.size = Vector2(0.13, 0.09)
		pk_petals.draw_pass_1 = pqm
		var pmat_p := StandardMaterial3D.new()
		pmat_p.albedo_color = Color(1.0, 0.78, 0.86, 0.90)
		pmat_p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat_p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat_p.cull_mode = BaseMaterial3D.CULL_DISABLED
		pmat_p.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		pk_petals.material_override = pmat_p
		park_root.add_child(pk_petals)

	# 4 Slatted Teak & Cast-Iron Functional Park Benches cleanly facing the Water Fountain!
	var b_angles := [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]
	for bi in b_angles.size():
		var b_ang := float(b_angles[bi])
		var bp := Vector3(sin(b_ang) * 7.6, 0.22, cos(b_ang) * 7.6)
		var b_local_xf := Transform3D(Basis(Vector3.UP, b_ang + PI), bp)
		var bench_wxf := pod_xf * b_local_xf
		for sz_off in [-0.15, 0.0, 0.15]:
			_add_solid_furn(park_root, sb, b_local_xf * Vector3(0.0, 0.44, float(sz_off)), Vector3(2.05, 0.06, 0.12), _mat_wood, b_ang + PI)
		for by_off in [0.68, 0.84, 0.99]:
			_add_vis_furn(park_root, b_local_xf * Vector3(0.0, float(by_off), -0.22), Vector3(2.05, 0.10, 0.055), _mat_wood, b_ang + PI)
		for lx in [-0.88, 0.88]:
			_add_solid_furn(park_root, sb, b_local_xf * Vector3(float(lx), 0.23, 0.0), Vector3(0.10, 0.44, 0.52), _mat_trim, b_ang + PI)
			_add_vis_furn(park_root, b_local_xf * Vector3(float(lx), 0.58, -0.02), Vector3(0.09, 0.07, 0.54), _mat_trim, b_ang + PI)
			_add_vis_furn(park_root, b_local_xf * Vector3(float(lx), 0.78, -0.22), Vector3(0.08, 0.46, 0.07), _mat_trim, b_ang + PI)
		interactive_props.append({
			"id": "park_bench_%d" % bi, "kind": "bench",
			"label": "Park Fountain Bench %d" % (bi + 1),
			"pos": bench_wxf * Vector3(0.0, 0.25, 0.35),
			"seat_pos": bench_wxf * Vector3(0.0, 0.50, 0.04),
			"seat_yaw": society_yaw + b_ang + PI,
			"prompt": "[E] Sit on Park Bench %d" % (bi + 1),
			"toast": "Sitting on Park Bench %d!" % (bi + 1),
		})

	for k in 8:
		var a := float(k) * TAU / 8.0
		park_play_waypoints.append(pod_xf * Vector3(sin(a) * 9.8, 0.18, cos(a) * 9.8))

	for bd_i in 8:
		_spawn_feathered_bird(park_root, bd_i)


func _build_fountain_particles(park_root: Node3D) -> void:
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_texture = _tex_droplet
	drop_mat.albedo_color = Color(0.55, 0.88, 1.0, 0.98)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	var qm := QuadMesh.new(); qm.size = Vector2(0.24, 0.24)

	var gp_center := GPUParticles3D.new()
	gp_center.name = "FountainCenterPlume3D"; gp_center.position = Vector3(0.0, 2.94, 0.0)
	gp_center.amount = 140; gp_center.lifetime = 1.15; gp_center.draw_pass_1 = qm; gp_center.material_override = drop_mat
	var pm1 := ParticleProcessMaterial.new()
	pm1.direction = Vector3(0.0, 1.0, 0.0); pm1.spread = 22.0; pm1.initial_velocity_min = 4.2; pm1.initial_velocity_max = 6.0
	pm1.gravity = Vector3(0.0, -9.8, 0.0); pm1.scale_min = 0.65; pm1.scale_max = 1.25
	gp_center.process_material = pm1; park_root.add_child(gp_center)

	var gp_ring := GPUParticles3D.new()
	gp_ring.name = "FountainSpreadingSpray3D"; gp_ring.position = Vector3(0.0, 2.38, 0.0)
	gp_ring.amount = 180; gp_ring.lifetime = 1.05; gp_ring.draw_pass_1 = qm; gp_ring.material_override = drop_mat
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm2.emission_ring_radius = 1.25; pm2.emission_ring_inner_radius = 1.05; pm2.emission_ring_height = 0.05; pm2.emission_ring_axis = Vector3.UP
	pm2.direction = Vector3(0.0, 1.0, 0.0); pm2.spread = 58.0; pm2.initial_velocity_min = 2.1; pm2.initial_velocity_max = 3.4
	pm2.radial_velocity_min = 1.2; pm2.radial_velocity_max = 2.1; pm2.gravity = Vector3(0.0, -9.6, 0.0); pm2.scale_min = 0.55; pm2.scale_max = 1.15
	gp_ring.process_material = pm2; park_root.add_child(gp_ring)

	var gp_splash := GPUParticles3D.new()
	gp_splash.name = "FountainBasinSplash3D"; gp_splash.position = Vector3(0.0, 0.78, 0.0)
	gp_splash.amount = 120; gp_splash.lifetime = 0.65; gp_splash.draw_pass_1 = qm; gp_splash.material_override = drop_mat
	var pm3 := ParticleProcessMaterial.new()
	pm3.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm3.emission_ring_radius = 2.45; pm3.emission_ring_inner_radius = 1.45; pm3.emission_ring_height = 0.06; pm3.emission_ring_axis = Vector3.UP
	pm3.direction = Vector3(0.0, 1.0, 0.0); pm3.spread = 48.0; pm3.initial_velocity_min = 1.1; pm3.initial_velocity_max = 2.3
	pm3.gravity = Vector3(0.0, -9.2, 0.0); pm3.scale_min = 0.50; pm3.scale_max = 1.05
	gp_splash.process_material = pm3; park_root.add_child(gp_splash)

	for j_i in 12:
		var ang := float(j_i) * TAU / 12.0
		var jet := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.16; sm.radial_segments = 6; sm.rings = 4
		jet.mesh = sm; jet.material_override = _mat_water; jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		park_root.add_child(jet)
		_water_jets.append({"node": jet, "ang": ang, "phase": float(j_i) / 12.0})

	for r_i in 3:
		var ring_m := MeshInstance3D.new()
		var tor := TorusMesh.new(); tor.inner_radius = 0.92; tor.outer_radius = 1.0; tor.rings = 16; tor.ring_segments = 6
		ring_m.mesh = tor
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.86, 0.97, 1.0, 0.55); rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_m.material_override = rm; ring_m.position = Vector3(0.0, 0.785, 0.0); ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		park_root.add_child(ring_m)
		_water_ripples.append({"node": ring_m, "mat": rm, "phase": float(r_i) / 3.0})


func _spawn_koi_fish(park_root: Node3D, idx: int, base_col: Color) -> void:
	var fish := Node3D.new()
	fish.name = "Koi_%d" % idx
	park_root.add_child(fish)

	var body_mat := _make_std(base_col, 0.22, 0.08)
	var fin_mat := _make_std(base_col.lerp(Color.WHITE, 0.45), 0.32, 0.0)
	var spot_mat := _make_std(Color(0.98, 0.96, 0.94) if base_col.r > 0.7 else Color(0.95, 0.28, 0.12), 0.24, 0.05)

	# Sleek tapered koi body + dorsal spot + pectoral fins + articulated wagging tail
	var body := MeshInstance3D.new()
	var bsm := SphereMesh.new(); bsm.radius = 0.068; bsm.height = 0.38; bsm.radial_segments = 10; bsm.rings = 6
	body.mesh = bsm; body.material_override = body_mat; body.rotation.x = PI * 0.5; body.scale = Vector3(0.88, 1.0, 0.72)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish.add_child(body)

	var spot := MeshInstance3D.new()
	var ssm := SphereMesh.new(); ssm.radius = 0.044; ssm.height = 0.12; ssm.radial_segments = 8; ssm.rings = 4
	spot.mesh = ssm; spot.material_override = spot_mat; spot.position = Vector3(0.0, 0.036, 0.03); spot.rotation.x = PI * 0.5
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish.add_child(spot)

	for sgn in [-1.0, 1.0]:
		var pf := MeshInstance3D.new()
		var pbm := BoxMesh.new(); pbm.size = Vector3(0.11, 0.012, 0.06)
		pf.mesh = pbm; pf.material_override = fin_mat; pf.position = Vector3(float(sgn) * 0.065, -0.01, 0.06); pf.rotation.y = -float(sgn) * 0.45
		pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fish.add_child(pf)

	var tail_piv := Node3D.new()
	tail_piv.position = Vector3(0.0, 0.0, -0.17)
	fish.add_child(tail_piv)
	var tail := MeshInstance3D.new()
	var tpm := PrismMesh.new(); tpm.size = Vector3(0.016, 0.16, 0.12)
	tail.mesh = tpm; tail.material_override = fin_mat; tail.rotation.x = -PI * 0.5; tail.position = Vector3(0.0, 0.0, -0.07)
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail_piv.add_child(tail)

	_koi_fish.append({
		"root": fish, "tail": tail_piv,
		"ang": float(idx) * TAU / 6.0,
		"speed": (0.48 + float(idx % 3) * 0.12) * (1.0 if idx % 2 == 0 else -1.0),
		"radius": 1.35 + float(idx % 3) * 0.55,
		"depth_y": 0.61 + float(idx % 2) * 0.04,
		"phase": float(idx) * 1.4,
	})


func _spawn_feathered_bird(park_root: Node3D, idx: int) -> void:
	var b_root := Node3D.new(); b_root.name = "ParkBird_%d" % idx; park_root.add_child(b_root)
	var body := MeshInstance3D.new(); var bsm := SphereMesh.new(); bsm.radius = 0.11; bsm.height = 0.30; bsm.radial_segments = 10; bsm.rings = 6
	body.mesh = bsm; body.material_override = _mat_bird_body; body.rotation.x = PI * 0.42; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b_root.add_child(body)
	var head := MeshInstance3D.new(); var hsm := SphereMesh.new(); hsm.radius = 0.068; hsm.height = 0.135; hsm.radial_segments = 8; hsm.rings = 5
	head.mesh = hsm; head.material_override = _mat_bird_body; head.position = Vector3(0.0, 0.09, 0.14); head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b_root.add_child(head)
	var beak := MeshInstance3D.new(); var bkm := CylinderMesh.new(); bkm.top_radius = 0.005; bkm.bottom_radius = 0.024; bkm.height = 0.075; bkm.radial_segments = 6
	beak.mesh = bkm; beak.material_override = _mat_bird_beak; beak.rotation.x = PI * 0.5; beak.position = Vector3(0.0, 0.08, 0.22); beak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b_root.add_child(beak)

	for tf_i in range(-2, 3):
		var tf := MeshInstance3D.new(); var tpm := PrismMesh.new(); tpm.size = Vector3(0.032, 0.16, 0.008)
		tf.mesh = tpm; tf.material_override = _mat_bird_wing; tf.rotation = Vector3(-PI * 0.52, float(tf_i) * 0.16, 0.0)
		tf.position = Vector3(float(tf_i) * 0.022, 0.01, -0.19); tf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b_root.add_child(tf)

	var wing_l := Node3D.new(); wing_l.position = Vector3(0.07, 0.04, 0.02); b_root.add_child(wing_l)
	var wing_r := Node3D.new(); wing_r.position = Vector3(-0.07, 0.04, 0.02); b_root.add_child(wing_r)
	for side_pair in [[wing_l, 1.0], [wing_r, -1.0]]:
		var wp: Node3D = side_pair[0]; var sgn := float(side_pair[1])
		for f_i in 4:
			var f_mesh := MeshInstance3D.new(); var fbm := PrismMesh.new(); fbm.size = Vector3(0.055, 0.24 - float(f_i) * 0.025, 0.008)
			f_mesh.mesh = fbm; f_mesh.material_override = _mat_bird_wing if (f_i % 2 == 0) else _mat_bird_body
			f_mesh.rotation = Vector3(0.0, sgn * 0.14 * float(f_i), -sgn * PI * 0.5); f_mesh.position = Vector3(sgn * (0.12 + float(f_i) * 0.025), 0.0, -float(f_i) * 0.032)
			f_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wp.add_child(f_mesh)

	var flying := (idx < 5)
	_birds.append({
		"root": b_root, "wing_l": wing_l, "wing_r": wing_r, "flying": flying,
		"ang": float(idx) * TAU / 8.0, "radius": 3.5 + float(idx % 3) * 2.4,
		"height": (3.2 + float(idx) * 0.45) if flying else 0.22, "phase": float(idx) * 1.1,
	})


func _build_single_tower(t_idx: int, pos: Vector3, yaw: float) -> void:
	var tname: String = str(TOWER_NAMES[t_idx])
	var root := Node3D.new(); root.name = tname.replace(" ", ""); root.position = pos; root.rotation.y = yaw; add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; root.add_child(sb)

	var hw := TOWER_W * 0.5; var hd := TOWER_D * 0.5; var gf_h := FLOOR_H
	var upper_h := float(NUM_FLOORS) * FLOOR_H; var roof_y := gf_h + upper_h

	# 1. PERMANENT LIFT SHAFT + LUXURY MARBLE STAIRWELL + BASEMENT/GROUND ALIGNMENT (B -> Roof)
	_build_tower_lift_shaft_and_stairwell(t_idx, tname, root, sb, xf, roof_y)

	# 2. GROUND FLOOR LOBBY (y = 0.0, flush on street level Courtyard with Zero Gaps & Corner Overlap Walls!)
	_add_static_box("lal", xf, sb, Vector3(-hw + 0.2, gf_h * 0.5, 0.0), Vector3(0.45, gf_h, TOWER_D + 0.15))
	_add_static_box("lal", xf, sb, Vector3(hw - 0.2, gf_h * 0.5, 0.0), Vector3(0.45, gf_h, TOWER_D + 0.15))
	_add_static_box("lal", xf, sb, Vector3(0.0, gf_h * 0.5, -hd + 0.2), Vector3(TOWER_W + 0.15, gf_h, 0.45))
	var open_w := 4.4; var gw := (TOWER_W - open_w) * 0.5; var fz := hd - 0.2
	for sgn_v in [-1.0, 1.0]:
		var sgn := float(sgn_v)
		_add_static_box("cream", xf, sb, Vector3(sgn * (open_w * 0.5 + gw * 0.5), 0.45, fz), Vector3(gw + 0.15, 0.9, 0.45))
		_add_static_box("glass", xf, sb, Vector3(sgn * (open_w * 0.5 + gw * 0.5), 1.9, fz), Vector3(gw, 2.0, 0.20))
		_add_static_box("lal", xf, sb, Vector3(sgn * (open_w * 0.5 + gw * 0.5), 3.05, fz), Vector3(gw + 0.15, 0.65, 0.45))
	_add_static_box("trim", xf, sb, Vector3(0.0, 3.05, fz), Vector3(open_w + 0.25, 0.65, 0.45))

	# Annex Divider Wall at x = -8.8 on Ground Lobby
	_add_static_box("iwall", xf, sb, Vector3(-8.8, gf_h * 0.5, -5.2), Vector3(0.28, gf_h, 7.6))
	_add_static_box("iwall", xf, sb, Vector3(-8.8, gf_h * 0.5,  5.5), Vector3(0.28, gf_h, 6.8))
	_add_static_box("iwall", xf, sb, Vector3(-8.8, gf_h - 0.3,  0.2), Vector3(0.28, 0.65, 4.2))
	_spawn_corner_plant(xf * Transform3D(Basis(), Vector3(-9.4, 0.02, -1.8)))
	_spawn_corner_plant(xf * Transform3D(Basis(), Vector3(-9.4, 0.02,  8.1)))

	# 3. UPPER 7 RESIDENTIAL FLOORS OUTER SHELLS (MultiMesh)
	var tower_shells: Array = []
	for fl in range(1, NUM_FLOORS + 1):
		var fy := float(fl) * FLOOR_H
		var idxs: Array[int] = []; var orig_xfs: Array[Transform3D] = []; var sh_cols: Array[CollisionShape3D] = []
		var wall_defs := [
			{"p": Vector3(-hw + 0.14, fy + FLOOR_H * 0.5, 0.0), "s": Vector3(0.32, FLOOR_H, TOWER_D + 0.1)},
			{"p": Vector3( hw - 0.14, fy + FLOOR_H * 0.5, 0.0), "s": Vector3(0.32, FLOOR_H, TOWER_D + 0.1)},
			{"p": Vector3(0.0, fy + FLOOR_H * 0.5,  hd - 0.14), "s": Vector3(TOWER_W + 0.1, FLOOR_H, 0.32)},
			{"p": Vector3(0.0, fy + FLOOR_H * 0.5, -hd + 0.14), "s": Vector3(TOWER_W + 0.1, FLOOR_H, 0.32)},
		]
		for wd_item in wall_defs:
			var wp: Vector3 = wd_item.p; var ws: Vector3 = wd_item.s
			var w_xf: Transform3D = xf * Transform3D(Basis().scaled(ws), wp)
			idxs.append(_shell_pending_xfs.size()); orig_xfs.append(w_xf); _shell_pending_xfs.append(w_xf)
			var wcs := CollisionShape3D.new(); var wbs := BoxShape3D.new(); wbs.size = ws
			wcs.shape = wbs; wcs.position = wp; sb.add_child(wcs); sh_cols.append(wcs)
		tower_shells.append({"idxs": idxs, "xfs": orig_xfs, "cols": sh_cols})
	_shell_records.append(tower_shells)

	for fl in range(1, NUM_FLOORS + 1):
		var fy := float(fl) * FLOOR_H
		for zdir_v in [-1.0, 1.0]:
			var zdir := float(zdir_v)
			for bx_i in [-6.8, -1.2, 4.8, 10.6]:
				var bx := float(bx_i)
				_push_box("conc", xf * Transform3D(Basis(), Vector3(bx, fy, zdir * (hd + 0.65))), Vector3(4.0, 0.18, 1.30))
				_push_box("trim", xf * Transform3D(Basis(), Vector3(bx, fy + 0.55, zdir * (hd + 1.26))), Vector3(4.0, 0.08, 0.08))
				for post_x in [-1.9, 0.0, 1.9]:
					_push_box("trim", xf * Transform3D(Basis(), Vector3(bx + float(post_x), fy + 0.30, zdir * (hd + 1.26))), Vector3(0.06, 0.52, 0.06))
				_push_box("glass", xf * Transform3D(Basis(), Vector3(bx, fy + 1.15, zdir * (hd + 0.03))), Vector3(2.2, 2.0, 0.08))

	# 4. ZERO-HOLE ROOF TERRACE (Solid EVERYWHERE except Lift Pit & Stair Descent Hole + Safety Guardrails + Plant + Penthouse!)
	var roof_holes: Array[Array] = [[-12.82, -10.38, -1.24, 1.24], [-13.55, -10.40, 2.48, 7.02]]
	_add_tower_slab_with_holes("roof", xf, sb, null, roof_y + 0.12, 0.28, roof_holes)
	# Solid Roof Parapets + Openable Stairwell Safety Rails (leaving West & North stair landing paths unobstructed!)
	_add_static_box("conc", xf, sb, Vector3(0.0, roof_y + 0.65, hd + 0.15), Vector3(TOWER_W + 0.6, 0.95, 0.28))
	_add_static_box("conc", xf, sb, Vector3(0.0, roof_y + 0.65, -hd - 0.15), Vector3(TOWER_W + 0.6, 0.95, 0.28))
	_add_static_box("conc", xf, sb, Vector3(-hw - 0.15, roof_y + 0.65, 0.0), Vector3(0.28, 0.95, TOWER_D + 0.4))
	_add_static_box("conc", xf, sb, Vector3(hw + 0.15, roof_y + 0.65, 0.0), Vector3(0.28, 0.95, TOWER_D + 0.4))
	_add_static_box("wood", xf, sb, Vector3(-13.6, roof_y + 0.65, 4.75), Vector3(0.10, 0.95, 4.6))
	_add_static_box("wood", xf, sb, Vector3(-10.35, roof_y + 0.65, 5.25), Vector3(0.10, 0.95, 3.6))
	_add_static_box("wood", xf, sb, Vector3(-11.98, roof_y + 0.65, 7.06), Vector3(3.3, 0.95, 0.10))
	_spawn_corner_plant(xf * Transform3D(Basis(), Vector3(-9.4, roof_y + 0.26, 2.0)))

	# Roof Machine Room Pulley Housing overhead at (LIFT_X, LIFT_Z) above Top Stop!
	_push_box("cream", xf * Transform3D(Basis(), Vector3(LIFT_X, roof_y + 4.05, LIFT_Z)), Vector3(3.2, 2.2, 3.2))
	_push_box("trim", xf * Transform3D(Basis(), Vector3(LIFT_X, roof_y + 2.85, LIFT_Z)), Vector3(3.3, 0.24, 3.3))
	for tk_x in [-4.0, 1.0, 6.0, 10.5]:
		_spawn_water_tank(root, Vector3(float(tk_x), roof_y + 0.95, -4.5))

	var lbl := Label3D.new()
	lbl.text = "SUNCREST %s  (B + G + 7 + ROOF)\nLIFT & STAIRS [E]" % tname.to_upper()
	lbl.font_size = 38; lbl.pixel_size = 0.011; lbl.modulate = Color(1.0, 0.94, 0.62); lbl.outline_size = 9
	lbl.position = Vector3(0.0, 3.72, hd + 0.35); root.add_child(lbl)

	# 5. Ground Lobby Interior (Solid Marble Floor Tiles covering Main Lobby, zero overlap over Shaft!)
	var interior := Node3D.new(); interior.name = "InteriorRoom"; interior.visible = false; root.add_child(interior)
	var lfloor := _vis_box(Vector3(22.0, 0.06, TOWER_D - 1.0), _mat_tile); lfloor.position = Vector3(2.5, 0.04, 0.0); interior.add_child(lfloor)
	var nvest := _vis_box(Vector3(5.0, 0.06, 7.2), _mat_tile); nvest.position = Vector3(-11.3, 0.04, -5.2); interior.add_child(nvest)
	var llight := _vis_box(Vector3(4.2, 0.06, 6.2), _mat_glow); llight.position = Vector3(2.0, gf_h - 0.18, 0.0); interior.add_child(llight)
	var desk := _vis_box(Vector3(3.2, 0.95, 0.85), _mat_wood); desk.position = Vector3(4.2, 0.5, -4.8); interior.add_child(desk)
	var lsign := Label3D.new()
	lsign.text = "%s LOBBY • MARBLE STAIRS & SIDE LIFT ANNEX ->\n28 FURNISHED FLATS (7x4) • WALK TO LIFT FOR [E]" % tname.to_upper()
	lsign.font_size = 24; lsign.pixel_size = 0.008; lsign.modulate = Color(1.0, 0.90, 0.52); lsign.outline_size = 6
	lsign.position = Vector3(2.5, 2.35, -5.2); interior.add_child(lsign)

	var door_w := xf * Vector3(0.0, 0.0, hd + 1.0)
	var elev_w := xf * Vector3(LIFT_X + 1.9, 0.15, LIFT_Z)
	var clerk_w := xf * Vector3(4.2, 0.0, -3.2)

	towers.append({"idx": t_idx, "name": tname, "pos": pos, "yaw": yaw, "xf": xf, "roof_y": pos.y + roof_y, "door_pos": door_w, "interior": interior})
	lobby_buildings.append({
		"id": "home_apex_towers" if t_idx == 1 else ("suncrest_" + tname.to_snake_case()),
		"name": "Suncrest %s (%dm x %dm)" % [tname, roundi(TOWER_W), roundi(TOWER_D)],
		"cat": "home", "address": "Suncrest Residency, Central Park", "rating": 5.0,
		"pos": pos, "door_pos": door_w, "clerk_pos": clerk_w, "root": root, "interior": interior, "sign_lbl": lbl,
	})
	interactive_props.append({
		"id": "elev_base_%d" % t_idx, "kind": "elevator", "tower_idx": t_idx, "floor_num": -1,
		"pos": xf * Vector3(LIFT_X + 1.9, -BASEMENT_DEPTH + 0.2, LIFT_Z),
		"prompt": "[E] %s Underground Basement Lift — Call / Open Doors" % tname,
	})
	interactive_props.append({
		"id": "elev_lobby_%d" % t_idx, "kind": "elevator", "tower_idx": t_idx, "floor_num": 0,
		"pos": elev_w,
		"prompt": "[E] %s Ground Lobby Lift — Call / Open Doors" % tname,
	})
	interactive_props.append({
		"id": "elev_roof_%d" % t_idx, "kind": "elevator", "tower_idx": t_idx, "floor_num": NUM_FLOORS + 1,
		"pos": xf * Vector3(LIFT_X + 1.9, roof_y + 0.25, LIFT_Z),
		"prompt": "[E] %s Roof Lift — Call / Open Doors" % tname,
	})
	shopkeepers.append({
		"id": "lobby_%d" % t_idx, "shop_name": "Suncrest %s Reception & Security" % tname,
		"cat": "home", "address": "Suncrest Residency", "rating": 5.0,
		"pos": clerk_w, "node": null, "arm_r": null, "phase": float(t_idx),
	})


func _build_tower_lift_shaft_and_stairwell(t_idx: int, tname: String, root: Node3D, sb: StaticBody3D, xf: Transform3D, roof_y: float) -> void:
	# 1. FULL-HEIGHT RECTANGULAR ELEVATOR HOISTWAY (Basement -4.20m -> Roof +2.95m)
	var base_bot := -BASEMENT_DEPTH
	var shaft_top := roof_y + 2.95
	var total_h := shaft_top - base_bot
	var mid_y := (shaft_top + base_bot) * 0.5

	for cx in [-1.24, 1.24]:
		for cz in [-1.24, 1.24]:
			_add_static_box("steel", xf, sb, Vector3(LIFT_X + float(cx), mid_y, LIFT_Z + float(cz)), Vector3(0.22, total_h, 0.22))

	_add_static_box("steel", xf, sb, Vector3(LIFT_X - 1.28, mid_y, LIFT_Z), Vector3(0.16, total_h, 2.64))
	for sz_s in [-1.26, 1.26]:
		_add_static_box("steel", xf, sb, Vector3(LIFT_X, mid_y, LIFT_Z + float(sz_s) * 0.94), Vector3(0.12, total_h, 0.14))
		_add_static_box("glass", xf, sb, Vector3(LIFT_X, mid_y, LIFT_Z + float(sz_s)), Vector3(2.40, total_h, 0.08))

	var floor_ys := [-BASEMENT_DEPTH]
	for fl in range(0, NUM_FLOORS + 2):
		floor_ys.append(float(fl) * FLOOR_H)
	for k in floor_ys.size():
		var fy := float(floor_ys[k])
		var spandrel_h := (FLOOR_H - 2.38) if k > 0 else (BASEMENT_DEPTH - 2.38)
		if k == floor_ys.size() - 1:
			spandrel_h = 0.55
		_add_static_box("steel", xf, sb, Vector3(LIFT_X + 1.26, fy + 2.38 + spandrel_h * 0.5, LIFT_Z), Vector3(0.18, spandrel_h, 2.52))

	# Clean Underground Basement Lift + Stair Entrance Frame at (-11.6, -4.2, 0.0) opening directly into Underground Garage!
	_add_static_box("cement", xf, sb, Vector3(-13.8, -BASEMENT_DEPTH * 0.5, 0.0), Vector3(0.32, BASEMENT_DEPTH, TOWER_D))
	_add_static_box("cement", xf, sb, Vector3(-11.4, -BASEMENT_DEPTH * 0.5, -TOWER_D * 0.5 + 0.2), Vector3(5.2, BASEMENT_DEPTH, 0.32))
	_add_static_box("tile", xf, sb, Vector3(-11.2, -BASEMENT_DEPTH + 0.02, 0.0), Vector3(5.2, 0.08, 17.5))
	_push_box("glow", xf * Transform3D(Basis(), Vector3(-9.6, -0.25, 0.0)), Vector3(1.2, 0.06, 2.6))
	_spawn_corner_plant(xf * Transform3D(Basis(), Vector3(-9.4, -BASEMENT_DEPTH + 0.06, -1.8)))

	# 2. FULLY FUNCTIONING LUXURY MARBLE STAIRWELL (14 Sculpted Marble Treads + Wooden Handrails + Corner Plants per floor!)
	var stair_levels: Array[Dictionary] = [{"fl": -1, "y": -BASEMENT_DEPTH}]
	for fl in range(0, NUM_FLOORS + 1):
		stair_levels.append({"fl": fl, "y": float(fl) * FLOOR_H})

	for idx_s in stair_levels.size():
		var lv := stair_levels[idx_s]
		var fl_id := int(lv.fl)
		var y0 := float(lv.y)
		var y1 := 0.0 if fl_id < 0 else (float(fl_id + 1) * FLOOR_H)
		var rise := y1 - y0
		var z_start := 2.48
		var z_end := 7.02
		var run_z := z_end - z_start # 4.54m exact clear flight span!
		var go_north := (idx_s % 2 == 0) # Even: South(+7.02) -> North(+2.48); Odd: North(+2.48) -> South(+7.02)
		var lane_x := -12.78 if go_north else -11.18
		var r_ang := atan2(rise, run_z)
		var r_hyp := sqrt(rise * rise + run_z * run_z)
		var ang_signed := r_ang if go_north else -r_ang

		# Smooth inclined collision ramp underneath steps so walking/sprinting up & down is effortless and glitch-free!
		var st_xf := Transform3D(Basis(Vector3.RIGHT, ang_signed), Vector3(lane_x, y0 + rise * 0.5 - 0.08, (z_start + z_end) * 0.5))
		var st_cs := CollisionShape3D.new(); var st_bs := BoxShape3D.new(); st_bs.size = Vector3(1.48, 0.20, r_hyp)
		st_cs.shape = st_bs; st_cs.transform = st_xf; sb.add_child(st_cs)

		# 14 Individual Sculpted Polished Marble Steps + Solid Side Stringer!
		var n_steps := 14
		var step_h := rise / float(n_steps)
		var step_d := run_z / float(n_steps)
		for st_i in n_steps:
			var frac := (float(st_i) + 0.5) / float(n_steps)
			var sy := y0 + frac * rise
			var sz := lerpf(z_end, z_start, frac) if go_north else lerpf(z_start, z_end, frac)
			_push_box("tile", xf * Transform3D(Basis(), Vector3(lane_x, sy - step_h * 0.5, sz)), Vector3(1.44, step_h, step_d + 0.04))

		# Carved Wooden Handrails + Baluster Posts on BOTH edges of the marble flight!
		for hr_off in [-0.70, 0.70]:
			_push_box("wood", xf * Transform3D(Basis(Vector3.RIGHT, ang_signed), Vector3(lane_x + float(hr_off), y0 + rise * 0.5 + 0.90, (z_start + z_end) * 0.5)), Vector3(0.08, 0.07, r_hyp + 0.15))
			for p_f in [0.15, 0.50, 0.85]:
				var py := y0 + float(p_f) * rise
				var pz := lerpf(z_end, z_start, float(p_f)) if go_north else lerpf(z_start, z_end, float(p_f))
				_push_box("wood", xf * Transform3D(Basis(), Vector3(lane_x + float(hr_off), py + 0.45, pz)), Vector3(0.06, 0.90, 0.06))

		# Decorative Corner Potted Plant ONLY on Ground Landing (upper floors spawn local plants cleanly on stream!)
		if fl_id == 0:
			_spawn_corner_plant(xf * Transform3D(Basis(), Vector3(-9.35, y0 + 0.04, 1.85)))

	# 3. Call Indicator Readouts (B, G, Roof) showing parked floor & updating dynamically!
	var call_labels: Array[Dictionary] = []
	for c_spec in [[-1, -BASEMENT_DEPTH + 2.48, "B"], [0, 2.48, "G"], [NUM_FLOORS + 1, roof_y + 2.48, "ROOF"]]:
		var c_lbl := Label3D.new()
		c_lbl.text = "%s (%s) • LIFT AT: G\n[E] CALL / OPEN DOORS" % [tname.to_upper(), str(c_spec[2])]
		c_lbl.font_size = 20; c_lbl.pixel_size = 0.0075
		c_lbl.modulate = Color(0.32, 0.96, 1.0); c_lbl.outline_size = 5
		c_lbl.rotation.y = PI * 0.5; c_lbl.position = Vector3(LIFT_X + 1.48, float(c_spec[1]), LIFT_Z)
		root.add_child(c_lbl)
		call_labels.append({"floor": int(c_spec[0]), "lbl": c_lbl, "tag": str(c_spec[2])})

	var gates: Dictionary = {}
	for fl_g in [-1, 0, NUM_FLOORS + 1]:
		gates[fl_g] = _spawn_landing_gate(root, fl_g, (-BASEMENT_DEPTH) if fl_g < 0 else (float(fl_g) * FLOOR_H))

	_tower_lifts.append(_spawn_permanent_lift_cabin(t_idx, tname, root, roof_y + 2.65, call_labels, gates))


func _spawn_landing_gate(parent_n: Node3D, _fl: int, fy: float) -> Dictionary:
	var g_node := Node3D.new(); g_node.position = Vector3(LIFT_X + 1.24, fy, LIFT_Z); parent_n.add_child(g_node)
	var m_gl := StandardMaterial3D.new()
	m_gl.albedo_color = Color(0.58, 0.78, 0.90, 0.42); m_gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_gl.roughness = 0.08; m_gl.metallic = 0.25

	var g_sb := StaticBody3D.new(); g_sb.collision_layer = 1; g_sb.collision_mask = 3; g_node.add_child(g_sb)
	var g_col := CollisionShape3D.new(); var g_bs := BoxShape3D.new(); g_bs.size = Vector3(0.12, 2.38, 2.24)
	g_col.shape = g_bs; g_col.position = Vector3(0.0, 1.19, 0.0); g_sb.add_child(g_col)

	# Sleek Brushed-Stainless Portal Jambs + Transom Architrave + Illuminated Threshold Strip
	for jz in [-1.14, 1.14]:
		var jamb := _vis_box(Vector3(0.24, 2.46, 0.16), _mat_steel_lift); jamb.position = Vector3(0.02, 1.23, float(jz)); g_node.add_child(jamb)
	var header := _vis_box(Vector3(0.26, 0.24, 2.44), _mat_steel_lift); header.position = Vector3(0.02, 2.46, 0.0); g_node.add_child(header)
	var sill := _vis_box(Vector3(0.28, 0.04, 2.28), _mat_steel_lift); sill.position = Vector3(0.04, 0.02, 0.0); g_node.add_child(sill)
	var ind := _vis_box(Vector3(0.06, 0.12, 0.56), _mat_glow); ind.position = Vector3(0.14, 2.46, 0.0); g_node.add_child(ind)

	var gl_l := _vis_box(Vector3(0.06, 2.32, 1.04), _mat_steel_lift); gl_l.position = Vector3(0.0, 1.18, -0.52); g_node.add_child(gl_l)
	var gl_r := _vis_box(Vector3(0.06, 2.32, 1.04), _mat_steel_lift); gl_r.position = Vector3(0.0, 1.18,  0.52); g_node.add_child(gl_r)
	for side_gl in [gl_l, gl_r]:
		var win := _vis_box(Vector3(0.075, 1.48, 0.62), m_gl); win.position = Vector3(0.0, 0.24, 0.0); side_gl.add_child(win)
		var bar := _vis_box(Vector3(0.08, 0.09, 1.02), _mat_trim); bar.position = Vector3(0.0, -0.55, 0.0); side_gl.add_child(bar)
	return {"node": g_node, "l": gl_l, "r": gl_r, "col": g_col}


func _spawn_permanent_lift_cabin(t_idx: int, tname: String, tower_root: Node3D, pulley_top_y: float, call_labels: Array[Dictionary], gates: Dictionary) -> Dictionary:
	var cab := StaticBody3D.new()
	cab.name = "ElevatorCabin_%d" % t_idx; cab.collision_layer = 1; cab.collision_mask = 3
	cab.position = Vector3(LIFT_X, 0.0, LIFT_Z); tower_root.add_child(cab)

	for c_def in [
		[Vector3(0.0, -0.13, 0.0), Vector3(2.26, 0.38, 2.26)],
		[Vector3(-1.08, 1.35, 0.0), Vector3(0.14, 2.7, 2.26)],
		[Vector3(0.0, 1.35, -1.08), Vector3(2.26, 2.7, 0.14)],
		[Vector3(0.0, 1.35,  1.08), Vector3(2.26, 2.7, 0.14)],
	]:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = c_def[1]; cs.shape = bs; cs.position = c_def[0]; cab.add_child(cs)

	for v_def in [
		[Vector3(0.0, 0.04, 0.0),  Vector3(2.22, 0.10, 2.22), _mat_tile],
		[Vector3(-1.08, 0.54, 0.0), Vector3(0.12, 1.02, 2.18), _mat_wood],
		[Vector3(-1.08, 1.78, 0.0), Vector3(0.08, 1.38, 1.85), _mat_mirror],
		[Vector3(-1.06, 2.58, 0.0), Vector3(0.14, 0.28, 2.22), _mat_steel_lift],
		[Vector3(0.0, 0.54, -1.08), Vector3(2.18, 1.02, 0.12), _mat_wood],
		[Vector3(0.0, 0.54,  1.08), Vector3(2.18, 1.02, 0.12), _mat_wood],
		[Vector3(0.0, 1.82, -1.08), Vector3(2.04, 1.46, 0.10), _mat_steel_lift],
		[Vector3(0.0, 1.82,  1.08), Vector3(2.04, 1.46, 0.10), _mat_steel_lift],
		[Vector3(0.0, 1.84, -1.07), Vector3(1.45, 1.05, 0.12), _mat_glass],
		[Vector3(0.0, 1.84,  1.07), Vector3(1.45, 1.05, 0.12), _mat_glass],
		[Vector3(0.0, 2.66, 0.0),   Vector3(2.22, 0.12, 2.22), _mat_steel_lift],
		[Vector3(0.0, 2.58, 0.0),   Vector3(1.65, 0.05, 1.65), _mat_glow],
		[Vector3(-0.94, 1.05, 0.0), Vector3(0.06, 0.06, 1.85), _mat_art_gold],
		[Vector3(0.88, 1.25, -0.96), Vector3(0.10, 0.72, 0.22), _mat_trim],
		[Vector3(0.88, 1.38, -0.95), Vector3(0.11, 0.14, 0.16), _mat_glow],
		[Vector3(0.0, 2.78, 0.0),   Vector3(0.65, 0.14, 0.65), _mat_trim],
	]:
		var mi := _vis_box(v_def[1], v_def[2]); mi.position = v_def[0]; cab.add_child(mi)

	var dl := _vis_box(Vector3(0.08, 2.34, 1.02), _mat_steel_lift); dl.position = Vector3(1.06, 1.24, -0.51); cab.add_child(dl)
	var dr := _vis_box(Vector3(0.08, 2.34, 1.02), _mat_steel_lift); dr.position = Vector3(1.06, 1.24,  0.51); cab.add_child(dr)
	var dl_cs := CollisionShape3D.new(); var dl_bs := BoxShape3D.new(); dl_bs.size = Vector3(0.10, 2.34, 1.04); dl_cs.shape = dl_bs; dl_cs.position = Vector3(1.06, 1.24, -0.52); cab.add_child(dl_cs)
	var dr_cs := CollisionShape3D.new(); var dr_bs := BoxShape3D.new(); dr_bs.size = Vector3(0.10, 2.34, 1.04); dr_cs.shape = dr_bs; dr_cs.position = Vector3(1.06, 1.24, 0.52); cab.add_child(dr_cs)

	var cab_lbl := Label3D.new()
	cab_lbl.text = "%s LIFT [FLOOR G]\nPRESS [E] TO CHOOSE FLOOR" % tname.to_upper()
	cab_lbl.font_size = 19; cab_lbl.pixel_size = 0.0072; cab_lbl.modulate = Color(0.35, 0.96, 1.0); cab_lbl.outline_size = 5
	cab_lbl.rotation.y = PI * 0.5; cab_lbl.position = Vector3(-0.92, 2.28, 0.0); cab.add_child(cab_lbl)

	var cable_rig := Node3D.new(); cable_rig.name = "ElevatorHoistCables_%d" % t_idx; cable_rig.position = Vector3(LIFT_X, 2.82, LIFT_Z); tower_root.add_child(cable_rig)
	for cw_pos in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
		var wire := _vis_box(Vector3(0.032, 1.0, 0.032), _mat_steel_cable); wire.position = Vector3(cw_pos.x, 0.5, cw_pos.y); cable_rig.add_child(wire)

	var xf := Transform3D(Basis(Vector3.UP, tower_root.rotation.y), tower_root.position)
	interactive_props.append({
		"id": "lift_inside_%d" % t_idx, "kind": "elevator_cab", "tower_idx": t_idx, "floor_num": 0,
		"pos": xf * Vector3(LIFT_X, 0.25, LIFT_Z),
		"prompt": "[E] Inside %s Lift — Choose Floor (B / G / 1–7 / Roof)" % tname,
	})

	var rec := {
		"tower_idx": t_idx, "name": tname, "xf": xf, "cab": cab,
		"door_l": dl, "door_r": dr, "door_l_col": dl_cs, "door_r_col": dr_cs,
		"cables": cable_rig, "pulley_top_y": pulley_top_y, "status_lbl": cab_lbl,
		"call_labels": call_labels, "gates": gates, "dyn_gate": {}, "dyn_call_lbl": null,
		"cur_floor": 0, "target_floor": 0, "local_y": 0.0,
		"door_open": 0.0, "door_target": 0.0, "state": LIFT_IDLE, "rider_locked": false,
	}
	_sync_lift_cables_and_ui(rec)
	return rec


func _floor_local_y(fl: int) -> float:
	if fl < 0: return -BASEMENT_DEPTH
	return float(fl) * FLOOR_H


func _floor_tag(fl: int) -> String:
	if fl < 0: return "B"
	if fl == 0: return "G"
	if fl >= NUM_FLOORS + 1: return "ROOF"
	return str(fl)


func _sync_lift_cables_and_ui(L: Dictionary) -> void:
	var cab: Node3D = L.cab
	var cab_y: float = float(L.local_y)
	cab.position.y = cab_y
	var cable_rig: Node3D = L.cables
	var top_anchor := cab_y + 2.82
	cable_rig.position = Vector3(LIFT_X, top_anchor, LIFT_Z)
	cable_rig.scale = Vector3(1.0, maxf(0.4, float(L.pulley_top_y) - top_anchor), 1.0)

	var fl_str := _floor_tag(int(L.cur_floor))
	var st := int(L.state)
	var st_msg := "MOVING TO %s" % _floor_tag(int(L.target_floor)) if (st == LIFT_MOVING_SUMMON or st == LIFT_MOVING_RIDE) else ("FLOOR %s" % fl_str)
	if is_instance_valid(L.status_lbl):
		(L.status_lbl as Label3D).text = "%s LIFT [%s]\nPRESS [E] TO CHOOSE FLOOR" % [str(L.name).to_upper(), st_msg]
	for cl in L.call_labels:
		var lbl: Label3D = cl.lbl
		if is_instance_valid(lbl):
			lbl.text = "%s (%s) • LIFT AT: %s\n[E] CALL / OPEN DOORS" % [str(L.name).to_upper(), str(cl.tag), st_msg]
	if L.dyn_call_lbl and is_instance_valid(L.dyn_call_lbl):
		(L.dyn_call_lbl as Label3D).text = "%s FLR %d • LIFT AT: %s\n[E] CALL / OPEN DOORS" % [str(L.name).to_upper(), active_floor_num, st_msg]

	var t_idx: int = int(L.tower_idx)
	var cab_world: Vector3 = (L.xf as Transform3D) * Vector3(LIFT_X, cab_y + 0.22, LIFT_Z)
	for pr in interactive_props:
		if str(pr.id) == "lift_inside_%d" % t_idx:
			pr.pos = cab_world; pr.floor_num = int(L.cur_floor)


func summon_lift_doors(t_idx: int, call_floor: int) -> Dictionary:
	if t_idx < 0 or t_idx >= _tower_lifts.size(): return {}
	var L: Dictionary = _tower_lifts[t_idx]
	_lift_tower_idx = t_idx; _lift_cab = L.cab
	var hud = get_tree().get_first_node_in_group("hud")

	if int(L.cur_floor) == call_floor and int(L.state) == LIFT_IDLE:
		L.door_target = 1.0 if float(L.door_open) < 0.5 else 0.0
		if hud and hud.has_method("show_toast"):
			hud.show_toast("%s Lift doors %s — step inside & press [E]!" % [str(L.name), "opening" if float(L.door_target) > 0.5 else "closing"], 2.4)
		return {"summoning": false, "cab_pos": (L.xf as Transform3D) * Vector3(LIFT_X, float(L.local_y) + 0.2, LIFT_Z)}

	L.target_floor = clampi(call_floor, -1, NUM_FLOORS + 1)
	L.door_target = 0.0; L.state = LIFT_CLOSING_SUMMON
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Calling %s Lift from Floor %s -> %s (Wait for doors)..." % [str(L.name), _floor_tag(int(L.cur_floor)), _floor_tag(int(L.target_floor))], 3.2)
	return {"summoning": true, "from_floor": int(L.cur_floor), "to_floor": int(L.target_floor), "cab_pos": (L.xf as Transform3D) * Vector3(LIFT_X, float(L.local_y) + 0.2, LIFT_Z)}


func ride_elevator_to(t_idx: int, floor_num: int, smooth_ride: bool = false) -> Dictionary:
	if t_idx < 0 or t_idx >= _tower_lifts.size(): return {}
	var L: Dictionary = _tower_lifts[t_idx]
	var dest := clampi(floor_num, -1, NUM_FLOORS + 1)
	_lift_tower_idx = t_idx; _lift_cab = L.cab

	if smooth_ride:
		if int(L.cur_floor) == dest and int(L.state) == LIFT_IDLE:
			L.door_target = 1.0
			return {"riding": false, "pos": (L.xf as Transform3D) * Vector3(LIFT_X + 2.2, _floor_local_y(dest) + 0.25, LIFT_Z), "yaw": float(towers[t_idx].yaw) - PI * 0.5, "label": "Already at %s Floor %s" % [str(L.name), _floor_tag(dest)]}
		L.target_floor = dest; L.door_target = 0.0; L.state = LIFT_CLOSING_RIDE
		var pw = get_tree().get_first_node_in_group("player_walker")
		if pw and pw.active and pw.global_position.distance_to((L.cab as Node3D).global_position) < 2.6:
			pw.riding_lift_cab = L.cab; L.rider_locked = true
		return {"riding": true, "label": "%s Lift closing doors — moving to Floor %s..." % [str(L.name), _floor_tag(dest)]}

	L.cur_floor = dest; L.target_floor = dest; L.local_y = _floor_local_y(dest); L.state = LIFT_IDLE; L.door_open = 1.0; L.door_target = 1.0
	_sync_lift_cables_and_ui(L); _apply_door_positions(L)
	return _arrive_at_floor(t_idx, dest)


func _arrive_at_floor(t_idx: int, dest_floor: int) -> Dictionary:
	var t: Dictionary = towers[t_idx]; var xf: Transform3D = t.xf
	if active_tower_idx != t_idx or active_floor_num != dest_floor:
		_stream_tower_floor_content(t_idx, dest_floor)

	if t_idx >= 0 and t_idx < _tower_lifts.size():
		var L: Dictionary = _tower_lifts[t_idx]
		L.cur_floor = dest_floor; L.local_y = _floor_local_y(dest_floor); L.door_target = 1.0; L.state = LIFT_IDLE
		_lift_cur_floor = dest_floor; _lift_cab = L.cab
		_sync_lift_cables_and_ui(L)

	var cab_y := _floor_local_y(dest_floor)
	if dest_floor < 0: return {"pos": xf * Vector3(LIFT_X + 2.2, cab_y + 0.16, LIFT_Z), "yaw": float(t.yaw) - PI * 0.5, "label": "%s Underground Basement (B)" % t.name}
	if dest_floor == 0:
		t.interior.visible = true
		return {"pos": xf * Vector3(LIFT_X + 2.2, 0.22, LIFT_Z), "yaw": float(t.yaw) - PI * 0.5, "label": "%s Ground Lobby (G)" % t.name}
	if dest_floor >= NUM_FLOORS + 1:
		return {"pos": xf * Vector3(LIFT_X + 2.2, float(NUM_FLOORS + 1) * FLOOR_H + 0.25, LIFT_Z), "yaw": float(t.yaw) - PI * 0.5, "label": "%s Roof Terrace" % t.name}
	return {"pos": xf * Vector3(LIFT_X + 2.2, float(dest_floor) * FLOOR_H + 0.22, LIFT_Z), "yaw": float(t.yaw) - PI * 0.5, "label": "%s — Floor %d (Flats %d01–%d04)" % [t.name, dest_floor, dest_floor, dest_floor]}


func _stream_tower_floor_content(t_idx: int, dest_floor: int) -> void:
	for c in _active_floor_root.get_children(): c.queue_free()
	for c in _active_roof_root.get_children(): c.queue_free()
	var t: Dictionary = towers[t_idx]; var xf: Transform3D = t.xf
	active_tower_idx = t_idx; active_floor_num = dest_floor
	if t_idx < _tower_lifts.size():
		_tower_lifts[t_idx].dyn_gate = {}; _tower_lifts[t_idx].dyn_call_lbl = null

	var kept_p: Array[Dictionary] = []
	for pr in interactive_props:
		if not str(pr.id).begins_with("dyn_"): kept_p.append(pr)
	interactive_props = kept_p
	var kept_d: Array[Dictionary] = []
	for dr in animated_doors:
		if not str(dr.id).begins_with("dyn_"): kept_d.append(dr)
	animated_doors = kept_d

	var mm := _shells_mmi.multimesh if is_instance_valid(_shells_mmi) else null
	for t_arr in _shell_records:
		for sh in t_arr:
			for k in sh.idxs.size():
				if mm: mm.set_instance_transform(int(sh.idxs[k]), sh.xfs[k])
			for wcs in sh.cols: (wcs as CollisionShape3D).disabled = false

	if dest_floor >= 1 and dest_floor <= NUM_FLOORS:
		if t_idx < _shell_records.size():
			var t_sh: Array = _shell_records[t_idx]
			if dest_floor - 1 < t_sh.size():
				var cur_sh: Dictionary = t_sh[dest_floor - 1]
				var zero_xf := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
				for idx_val in cur_sh.idxs:
					if mm: mm.set_instance_transform(int(idx_val), zero_xf)
				for wcs in cur_sh.cols: (wcs as CollisionShape3D).disabled = true
		_stream_active_tower_floor(t_idx, dest_floor, xf, float(dest_floor) * FLOOR_H)


func _stream_active_tower_floor(t_idx: int, floor_num: int, xf: Transform3D, fy: float) -> void:
	var fl_node := Node3D.new(); fl_node.transform = xf; _active_floor_root.add_child(fl_node)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; fl_node.add_child(sb)

	var hw := TOWER_W * 0.5; var hd := TOWER_D * 0.5; var fh := FLOOR_H - 0.16

	# 1. ZERO-HOLE COMPLETE FLOOR & CEILING SLABS (Solid everywhere LEFT & IN FRONT of Elevator, cutting ONLY Shaft & Stairwell!)
	var fl_holes: Array[Array] = [[-12.82, -10.38, -1.24, 1.24], [-13.55, -10.40, 2.48, 7.02]]
	_add_tower_slab_with_holes("tile", xf, sb, fl_node, fy + 0.05, 0.16, fl_holes)
	_add_tower_slab_with_holes("iwall", xf, sb, fl_node, fy + fh, 0.14, fl_holes)

	# Stairwell safety guardrails ONLY along non-entry sides so stairs G -> 1..7 -> Roof can be climbed freely without blocks!
	_add_local_wall(_mat_wood, sb, fl_node, Vector3(-13.60, fy + 0.52, 4.75), Vector3(0.10, 0.90, 4.6))
	_add_local_wall(_mat_wood, sb, fl_node, Vector3(-11.98, fy + 0.52, 7.08), Vector3(3.25, 0.90, 0.10))
	_add_local_wall(_mat_wood, sb, fl_node, Vector3(-10.35, fy + 0.52, 5.25), Vector3(0.10, 0.90, 3.6))
	# Potted indoor plants in Lift Vestibule & Hallway corners!
	_spawn_local_pot_plant(fl_node, Vector3(-9.4, fy + 0.13, -2.0))
	_spawn_local_pot_plant(fl_node, Vector3(-9.4, fy + 0.13,  8.1))

	for zdir_v in [-1.0, 1.0]:
		var zdir := float(zdir_v)
		for bx_i in [-6.8, -1.2, 4.8, 10.6]:
			var bx := float(bx_i)
			_add_local_wall(_mat_concrete, sb, fl_node, Vector3(bx, fy + 0.04, zdir * (hd + 0.65)), Vector3(4.0, 0.18, 1.30))
			_add_local_wall(_mat_trim, sb, fl_node, Vector3(bx, fy + 0.55, zdir * (hd + 1.26)), Vector3(4.0, 1.0, 0.12))
			_add_local_wall(_mat_trim, sb, fl_node, Vector3(bx - 1.95, fy + 0.55, zdir * (hd + 0.65)), Vector3(0.10, 1.0, 1.25))
			_add_local_wall(_mat_trim, sb, fl_node, Vector3(bx + 1.95, fy + 0.55, zdir * (hd + 0.65)), Vector3(0.10, 1.0, 1.25))

	# ENCLOSED EXTERIOR PERIMETER WALLS (with solid overlaps & solid glass balcony panels!)
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(-hw + 0.14, fy + fh * 0.5, 0.0), Vector3(0.32, fh, TOWER_D + 0.2))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3( hw - 0.14, fy + fh * 0.5, 0.0), Vector3(0.32, fh, TOWER_D + 0.2))
	for zdir_v in [-1.0, 1.0]:
		var zdir := float(zdir_v); var wz := zdir * (hd - 0.14)
		for seg_def in [
			{"x": -11.0, "w": 6.1}, {"x": -4.0, "w": 3.3}, {"x": 1.8, "w": 3.7}, {"x": 7.7, "w": 3.5}, {"x": 12.9, "w": 2.4},
		]:
			_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(float(seg_def.x), fy + fh * 0.5, wz), Vector3(float(seg_def.w), fh, 0.28))
		for bx_i in [-6.8, -1.2, 4.8, 10.6]:
			var bx := float(bx_i)
			_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(bx, fy + fh - 0.32, wz), Vector3(2.5, 0.66, 0.28))
			_spawn_sliding_glass_door(fl_node, sb, xf, "dyn_bal_door_%d_%d_%d" % [floor_num, int(zdir), roundi(bx)], "Balcony Glass Door", Vector3(bx, fy, wz + zdir * 0.10), 2.26, 2.26, true)

	# SEPARATED SIDE LIFT & STAIR VESTIBULE WALL (overlapping cleanly -9.0..+9.0!)
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(-8.8, fy + fh * 0.5, -5.2), Vector3(0.24, fh, 7.6))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(-8.8, fy + fh * 0.5,  5.5), Vector3(0.24, fh, 6.8))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(-8.8, fy + fh - 0.35, 0.2), Vector3(0.24, 0.72, 4.2))

	var L: Dictionary = _tower_lifts[t_idx] if t_idx < _tower_lifts.size() else {}
	var park_s := _floor_tag(int(L.get("cur_floor", 0))) if not L.is_empty() else "G"
	var el_lbl := Label3D.new()
	el_lbl.text = "%s FLR %d • LIFT AT: %s\n[E] CALL / OPEN DOORS" % [towers[t_idx].name.to_upper(), floor_num, park_s]
	el_lbl.font_size = 20; el_lbl.pixel_size = 0.0075; el_lbl.modulate = Color(0.32, 0.96, 1.0); el_lbl.outline_size = 5
	el_lbl.rotation.y = PI * 0.5; el_lbl.position = Vector3(LIFT_X + 1.48, fy + 2.48, LIFT_Z); fl_node.add_child(el_lbl)
	if not L.is_empty():
		L.dyn_call_lbl = el_lbl
		L.dyn_gate = _spawn_landing_gate(fl_node, floor_num, fy)

	interactive_props.append({
		"id": "dyn_elev_fl", "kind": "elevator", "tower_idx": t_idx, "floor_num": floor_num,
		"pos": xf * Vector3(LIFT_X + 1.9, fy + 0.2, LIFT_Z),
		"prompt": "[E] %s Floor %d Lift — Call / Open Doors" % [towers[t_idx].name, floor_num],
	})

	var flat_defs := [
		{"no": "%d01" % floor_num, "cx": -3.1, "cz": -5.1, "sx": 1.0, "sz": -1.0, "door_x": -5.5},
		{"no": "%d02" % floor_num, "cx":  8.1, "cz": -5.1, "sx": 1.0, "sz": -1.0, "door_x":  5.8},
		{"no": "%d03" % floor_num, "cx": -3.1, "cz":  5.1, "sx": 1.0, "sz":  1.0, "door_x": -5.5},
		{"no": "%d04" % floor_num, "cx":  8.1, "cz":  5.1, "sx": 1.0, "sz":  1.0, "door_x":  5.8},
	]
	for zside in [-1.45, 1.45]:
		var zs := float(zside)
		for seg in [[-7.49, 2.82], [0.15, 10.14], [10.19, 7.62]]:
			_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(float(seg[0]), fy + fh * 0.5, zs), Vector3(float(seg[1]), fh, 0.24))
		for dx_i in [-5.5, 5.8]:
			_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(float(dx_i), fy + fh - 0.45, zs), Vector3(1.5, 0.92, 0.24))
			_add_vis_furn(fl_node, Vector3(float(dx_i) - 0.63, fy + 1.13, zs), Vector3(0.08, 2.28, 0.28), _mat_door_wood)
			_add_vis_furn(fl_node, Vector3(float(dx_i) + 0.63, fy + 1.13, zs), Vector3(0.08, 2.28, 0.28), _mat_door_wood)
			_add_vis_furn(fl_node, Vector3(float(dx_i), fy + 2.28, zs), Vector3(1.34, 0.09, 0.28), _mat_door_wood)
	for clx in [-4.0, 2.5, 9.0]:
		_add_vis_furn(fl_node, Vector3(float(clx), fy + fh - 0.12, 0.0), Vector3(1.6, 0.05, 0.5), _mat_glow)
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(2.5, fy + fh * 0.5, -5.2), Vector3(0.24, fh, 7.6))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(2.5, fy + fh * 0.5,  5.2), Vector3(0.24, fh, 7.6))

	for fd in flat_defs:
		var dz := 1.45 if float(fd.sz) > 0.0 else -1.45
		_spawn_animated_hinged_door(fl_node, xf, "dyn_door_%s" % str(fd.no), "Flat %s Door" % str(fd.no), Vector3(float(fd.door_x) - 0.62, fy, dz), float(fd.sz) > 0.0)
		_populate_2bhk_flat(fl_node, sb, xf, fy, fh, str(fd.no), float(fd.cx), float(fd.cz), float(fd.sz), towers[t_idx].name)


func _spawn_local_pot_plant(parent_n: Node3D, lpos: Vector3) -> void:
	var pot := MeshInstance3D.new(); var pm := CylinderMesh.new()
	pm.top_radius = 0.22; pm.bottom_radius = 0.15; pm.height = 0.42; pm.radial_segments = 10
	pot.mesh = pm; pot.material_override = _mat_pot; pot.position = lpos + Vector3(0.0, 0.21, 0.0)
	pot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent_n.add_child(pot)
	for pf in [[Vector3(0.0, 0.58, 0.0), Vector3(0.36, 0.30, 0.36), _mat_bush], [Vector3(0.06, 0.78, -0.05), Vector3(0.28, 0.24, 0.28), _mat_grass]]:
		var lm := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 8; sm.rings = 5
		lm.mesh = sm; lm.material_override = pf[2]; lm.scale = pf[1]; lm.position = lpos + pf[0]
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent_n.add_child(lm)


func _spawn_animated_hinged_door(parent_local: Node3D, xf: Transform3D, d_id: String, label: String, hinge_local: Vector3, open_inward_pos_z: bool) -> void:
	var pivot := Node3D.new(); pivot.name = "DoorPivot_" + d_id; pivot.position = hinge_local; parent_local.add_child(pivot)
	var d_sb := StaticBody3D.new(); d_sb.collision_layer = 1; d_sb.collision_mask = 3; pivot.add_child(d_sb)
	var d_leaf := _vis_box(Vector3(1.22, 2.25, 0.08), _mat_door_wood); d_leaf.position = Vector3(0.61, 1.12, 0.0); pivot.add_child(d_leaf)
	var d_inlay := _vis_box(Vector3(0.92, 1.85, 0.09), _mat_trim); d_inlay.position = Vector3(0.61, 1.12, 0.0); pivot.add_child(d_inlay)
	var handle := _vis_box(Vector3(0.14, 0.06, 0.16), _mat_art_gold); handle.position = Vector3(1.06, 1.05, 0.0); pivot.add_child(handle)
	var d_cs := CollisionShape3D.new(); var d_bs := BoxShape3D.new(); d_bs.size = Vector3(1.22, 2.25, 0.12)
	d_cs.shape = d_bs; d_cs.position = Vector3(0.61, 1.12, 0.0); d_sb.add_child(d_cs)

	var world_trigger := xf * (hinge_local + Vector3(0.61, 0.2, 0.0))
	animated_doors.append({
		"id": d_id, "label": label, "pivot": pivot, "is_open": false,
		"angle": 0.0, "target_angle": 0.0, "open_dir": (PI * 0.48) if open_inward_pos_z else (-PI * 0.48),
	})
	interactive_props.append({
		"id": d_id + "_prop", "kind": "door", "door_id": d_id, "pos": world_trigger,
		"prompt": "[E] Open / Close %s" % label,
	})


func _spawn_sliding_glass_door(parent_local: Node3D, sb: StaticBody3D, xf: Transform3D, d_id: String, label: String, center_local: Vector3, width: float, height: float, axis_x: bool = true) -> void:
	# Real 2-panel aluminum-framed sliding glass patio door: fixed left pane + slideable right pane!
	var half_w := width * 0.5
	var p_sz := Vector3(half_w, height, 0.06) if axis_x else Vector3(0.06, height, half_w)
	var track_sz := Vector3(width + 0.10, 0.06, 0.16) if axis_x else Vector3(0.16, 0.06, width + 0.10)
	_add_vis_furn(parent_local, center_local + Vector3(0.0, 0.03, 0.0), track_sz, _mat_steel_lift)
	_add_vis_furn(parent_local, center_local + Vector3(0.0, height - 0.03, 0.0), track_sz, _mat_steel_lift)

	var left_off := Vector3(-half_w * 0.5, height * 0.5, -0.025) if axis_x else Vector3(-0.025, height * 0.5, -half_w * 0.5)
	_add_local_wall(_mat_glass_pbr, sb, parent_local, center_local + left_off, p_sz)
	var rail_l := Vector3(-half_w * 0.5, height * 0.5, -0.025) if axis_x else Vector3(-0.025, height * 0.5, -half_w * 0.5)
	_add_vis_furn(parent_local, center_local + rail_l + Vector3(0.0, 0.0, 0.0), Vector3(0.05, height, 0.08) if axis_x else Vector3(0.08, height, 0.05), _mat_steel_lift)

	var slide_holder := Node3D.new()
	slide_holder.name = "SlideGlass_" + d_id
	var closed_pos := center_local + (Vector3(half_w * 0.5, height * 0.5, 0.025) if axis_x else Vector3(0.025, height * 0.5, half_w * 0.5))
	var open_pos := center_local + (Vector3(-half_w * 0.44, height * 0.5, 0.025) if axis_x else Vector3(0.025, height * 0.5, -half_w * 0.44))
	slide_holder.position = closed_pos
	parent_local.add_child(slide_holder)

	var pane := _vis_box(p_sz, _mat_glass_pbr)
	slide_holder.add_child(pane)
	var h_bar := _vis_box(Vector3(0.04, 0.48, 0.12) if axis_x else Vector3(0.12, 0.48, 0.04), _mat_steel_lift)
	h_bar.position = Vector3(-half_w * 0.36, 0.0, 0.0) if axis_x else Vector3(0.0, 0.0, -half_w * 0.36)
	slide_holder.add_child(h_bar)

	var d_sb := StaticBody3D.new(); d_sb.collision_layer = 1; d_sb.collision_mask = 3; slide_holder.add_child(d_sb)
	var d_cs := CollisionShape3D.new(); var d_bs := BoxShape3D.new(); d_bs.size = p_sz
	d_cs.shape = d_bs; d_sb.add_child(d_cs)

	animated_doors.append({
		"id": d_id, "kind": "slide", "label": label, "pivot": slide_holder, "col": d_cs,
		"is_open": false, "angle": 0.0, "target_angle": 0.0, "closed_pos": closed_pos, "open_pos": open_pos,
	})
	interactive_props.append({
		"id": d_id + "_prop", "kind": "door", "door_id": d_id,
		"pos": xf * (center_local + Vector3(0.0, 0.45, 0.0)),
		"prompt": "[E] Slide Open / Close %s" % label,
	})


func toggle_door_by_id(d_id: String) -> String:
	for dr in animated_doors:
		if str(dr.id) == d_id:
			var nxt: bool = not bool(dr.is_open)
			dr.is_open = nxt
			if str(dr.get("kind", "hinge")) == "slide":
				dr.target_angle = 1.0 if nxt else 0.0
				if is_instance_valid(dr.get("col", null)):
					(dr.col as CollisionShape3D).disabled = nxt
			else:
				dr.target_angle = float(dr.open_dir) if nxt else 0.0
			return "%s: %s" % [str(dr.label), "OPENED" if nxt else "CLOSED"]
	return ""


func _populate_2bhk_flat(fl_node: Node3D, sb: StaticBody3D, xf: Transform3D, fy: float, fh: float, flat_no: String, cx: float, cz: float, sz: float, tname: String) -> void:
	var hall_lbl := Label3D.new()
	hall_lbl.text = "FLAT %s (%s) • 2BHK + KITCHEN + 3 BATHS + 2 BALCONIES" % [flat_no, tname.to_upper()]
	hall_lbl.font_size = 18; hall_lbl.pixel_size = 0.0068; hall_lbl.modulate = Color(1.0, 0.90, 0.48); hall_lbl.outline_size = 4
	hall_lbl.position = Vector3(cx - 2.0, fy + 2.48, cz - sz * 2.9); fl_node.add_child(hall_lbl)

	# Spacious Interior Room Partitions: dividing wall stops flush inside partition (cx+0.64)
	# with TWO wide 1.51m doorways into Bedroom 1 & Bedroom 2 (zero center-wall blockage!)
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(cx + 0.55, fy + fh * 0.5, cz + sz * 2.68), Vector3(0.20, fh, 2.14))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(cx + 0.55, fy + fh * 0.5, cz - sz * 2.68), Vector3(0.20, fh, 2.14))
	_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(cx + 3.12, fy + fh * 0.5, cz), Vector3(4.96, fh, 0.20))
	for dz_sign in [-1.0, 1.0]:
		var door_zc := cz + sz * float(dz_sign) * 0.855
		_add_local_wall(_mat_interior_wall, sb, fl_node, Vector3(cx + 0.55, fy + fh - 0.42, door_zc), Vector3(0.20, 0.86, 1.52))
		_add_vis_furn(fl_node, Vector3(cx + 0.55, fy + 1.13, cz + sz * float(dz_sign) * 0.12), Vector3(0.24, 2.26, 0.06), _mat_door_wood)
		_add_vis_furn(fl_node, Vector3(cx + 0.55, fy + 1.13, cz + sz * float(dz_sign) * 1.59), Vector3(0.24, 2.26, 0.06), _mat_door_wood)
		_add_vis_furn(fl_node, Vector3(cx + 0.55, fy + 2.26, door_zc), Vector3(0.24, 0.08, 1.54), _mat_door_wood)

	# 1. Living Hall (Open Foyer at cx - 2.4 + Sofa + Coffee Table + Smart TV)
	_add_vis_furn(fl_node, Vector3(cx - 2.2, fy + 0.14, cz + sz * 0.7), Vector3(2.8, 0.025, 2.4), _mat_rug)
	_add_solid_furn(fl_node, sb, Vector3(cx - 2.2, fy + 0.34, cz + sz * 1.55), Vector3(2.2, 0.42, 0.88), _mat_sofa)
	_add_solid_furn(fl_node, sb, Vector3(cx - 2.2, fy + 0.68, cz + sz * 1.87), Vector3(2.2, 0.45, 0.22), _mat_sofa)
	_add_vis_furn(fl_node, Vector3(cx - 2.9, fy + 0.62, cz + sz * 1.67), Vector3(0.36, 0.32, 0.16), _mat_art_gold)
	_add_vis_furn(fl_node, Vector3(cx - 1.5, fy + 0.62, cz + sz * 1.67), Vector3(0.36, 0.32, 0.16), _mat_art_blue)
	_add_solid_furn(fl_node, sb, Vector3(cx - 2.2, fy + 0.28, cz + sz * 0.42), Vector3(1.15, 0.32, 0.62), _mat_wood)
	_add_vis_furn(fl_node, Vector3(cx - 2.0, fy + 0.48, cz + sz * 0.42), Vector3(0.14, 0.10, 0.14), _mat_white_porcelain)
	# Modern Thin-Bezel Smart TV + Soundbar + Warm LED Backlight + Walnut Console
	_add_solid_furn(fl_node, sb, Vector3(cx - 2.2, fy + 0.34, cz - sz * 0.58), Vector3(1.92, 0.40, 0.44), _mat_wood)
	_add_vis_furn(fl_node, Vector3(cx - 2.2, fy + 0.57, cz - sz * 0.58 + sz * 0.12), Vector3(1.10, 0.07, 0.09), _mat_trim) # soundbar
	_add_vis_furn(fl_node, Vector3(cx - 2.55, fy + 0.60, cz - sz * 0.58), Vector3(0.08, 0.16, 0.18), _mat_steel_lift)
	_add_vis_furn(fl_node, Vector3(cx - 1.85, fy + 0.60, cz - sz * 0.58), Vector3(0.08, 0.16, 0.18), _mat_steel_lift)
	_add_vis_furn(fl_node, Vector3(cx - 2.2, fy + 1.12, cz - sz * 0.58), Vector3(1.74, 0.94, 0.05), _mat_trim)
	_add_vis_furn(fl_node, Vector3(cx - 2.2, fy + 1.12, cz - sz * 0.58 - sz * 0.03), Vector3(1.66, 0.86, 0.02), _mat_glow) # ambilight halo
	var tv_mat := ShaderMaterial.new()
	tv_mat.shader = _tv_shader
	tv_mat.set_shader_parameter("channel", float(absi(hash(flat_no)) % 4))
	tv_mat.set_shader_parameter("power", 0.35)
	var tv_scr := _vis_box(Vector3(1.64, 0.84, 0.03), tv_mat)
	tv_scr.position = Vector3(cx - 2.2, fy + 1.12, cz - sz * 0.58 + sz * 0.035)
	fl_node.add_child(tv_scr)
	_add_vis_furn(fl_node, Vector3(cx + 0.42, fy + 1.68, cz + sz * 2.68), Vector3(0.05, 0.72, 0.96), _mat_art_gold)
	_add_vis_furn(fl_node, Vector3(cx - 2.2, fy + fh - 0.15, cz), Vector3(1.3, 0.06, 1.3), _mat_glow)
	_spawn_local_pot_plant(fl_node, Vector3(cx - 4.4, fy + 0.13, cz + sz * 2.55))

	var face_tv_local_yaw := PI if sz > 0.0 else 0.0
	var tw_yaw := atan2(xf.basis.z.x, xf.basis.z.z)
	interactive_props.append({
		"id": "dyn_sofa_%s" % flat_no, "kind": "sofa",
		"pos": xf * Vector3(cx - 2.2, fy + 0.2, cz + sz * 1.28),
		"seat_pos": xf * Vector3(cx - 2.2, fy + 0.55, cz + sz * 1.52),
		"seat_yaw": tw_yaw + face_tv_local_yaw,
		"tv_mat": tv_mat,
		"prompt": "[E] Sit on Flat %s Sofa & Watch TV" % flat_no,
		"toast": "Sitting on Flat %s Sofa — Watching TV!" % flat_no,
	})

	# 2. Modern Open Kitchen moved cleanly against FAR WEST WALL (never blocking the Entrance Door!)
	var kit_pos := Vector3(cx - 5.15, fy, cz - sz * 0.35)
	_add_solid_furn(fl_node, sb, kit_pos + Vector3(0.0, 0.45, 0.0), Vector3(0.76, 0.86, 2.55), _mat_kitchen)
	_add_vis_furn(fl_node, kit_pos + Vector3(-0.10, 2.25, 0.0), Vector3(0.46, 0.65, 2.55), _mat_door_wood)
	_add_solid_furn(fl_node, sb, kit_pos + Vector3(0.0, 0.96, -1.65), Vector3(0.76, 1.78, 0.68), _mat_steel_lift)
	var stove_fx := _build_tea_stove_prop(fl_node, kit_pos + Vector3(0.02, 0.89, 0.38))
	interactive_props.append({
		"id": "dyn_kit_%s" % flat_no, "kind": "kitchen",
		"pos": xf * (kit_pos + Vector3(0.92, 0.2, 0.38)),
		"stove_pos": xf * (kit_pos + Vector3(0.08, 0.12, 0.38)),
		"face_yaw": tw_yaw - PI * 0.5,
		"fx_node": stove_fx,
		"prompt": "[E] Brew & Drink Masala Tea (Flat %s Kitchen)" % flat_no,
		"toast": "Flat %s Kitchen: Fresh Masala Chai prepared! +100%% Nitro & +150 PTS!" % flat_no,
	})

	# 3. TWO Spacious Furnished Bedrooms (Wardrobes flush against divider wall, zero bath overlap!)
	for b_idx in 2:
		var bsgn := 1.0 if b_idx == 0 else -1.0
		var bz := cz + sz * (2.52 if b_idx == 0 else -2.42)
		var bed_center := Vector3(cx + 2.35, fy, bz)
		var bed_dir := (-sz) if b_idx == 0 else sz
		_build_realistic_bed_prop(fl_node, sb, bed_center, bed_dir, false)
		# Wardrobe flush against center dividing wall (z = ±0.42), clear of both bed & bath entry!
		var wr_pos := Vector3(cx + 4.55, fy + 1.0, cz + sz * bsgn * 0.42)
		_add_solid_furn(fl_node, sb, wr_pos, Vector3(1.30, 1.98, 0.56), _mat_wood)
		_add_vis_furn(fl_node, wr_pos + Vector3(-0.12, 0.02, sz * bsgn * 0.29), Vector3(0.05, 0.35, 0.04), _mat_art_gold)
		_add_vis_furn(fl_node, wr_pos + Vector3( 0.12, 0.02, sz * bsgn * 0.29), Vector3(0.05, 0.35, 0.04), _mat_art_gold)
		interactive_props.append({
			"id": "dyn_bed_%s_%d" % [flat_no, b_idx], "kind": "bed",
			"label": "Flat %s Bedroom %d Bed" % [flat_no, b_idx + 1],
			"pos": xf * Vector3(cx + 1.45, fy + 0.35, cz + sz * bsgn * 1.45),
			"bed_pos": xf * (bed_center + Vector3(0.0, 0.66, 0.0)),
			"bed_yaw": tw_yaw + (0.0 if bed_dir < 0.0 else PI),
			"prompt": "[E] Lie Down & Sleep in Flat %s Bedroom %d" % [flat_no, b_idx + 1],
			"toast": "Resting in Flat %s Bedroom %d!" % [flat_no, b_idx + 1],
		})

	# 4. THREE Walk-In Rain-Shower Bathrooms (Wide >= 1.25m clear entry, properly mirrored by sz!)
	var bath_defs := [
		{"p": Vector3(cx + 4.70, fy, cz + sz * 2.75), "back_z":  sz, "is_ensuite": true},
		{"p": Vector3(cx + 4.70, fy, cz - sz * 2.70), "back_z": -sz, "is_ensuite": true},
		{"p": Vector3(cx - 0.55, fy, cz - sz * 2.75), "back_z": -sz, "is_ensuite": false},
	]
	for bt_i in 3:
		var bdef: Dictionary = bath_defs[bt_i]
		var bp: Vector3 = bdef.p
		var bk: float = float(bdef.back_z)
		_add_vis_furn(fl_node, bp + Vector3(0.0, 0.09, 0.0), Vector3(1.50, 0.04, 1.45), _mat_bath_tile)
		if not bool(bdef.is_ensuite):
			# Common guest bath side privacy wall (open wide along living room facing side!)
			_add_local_wall(_mat_interior_wall, sb, fl_node, bp + Vector3(-0.78, fh * 0.5, 0.0), Vector3(0.14, fh, 1.50))
			_add_solid_furn(fl_node, sb, bp + Vector3(-0.35, 0.36, bk * 0.45), Vector3(0.40, 0.50, 0.44), _mat_white_porcelain)
			_add_vis_furn(fl_node, bp + Vector3(0.32, 0.74, bk * 0.48), Vector3(0.42, 0.22, 0.36), _mat_white_porcelain)
			_add_vis_furn(fl_node, bp + Vector3(0.32, 1.38, bk * 0.62), Vector3(0.54, 0.64, 0.04), _mat_mirror)
		else:
			# En-suite bath: narrow glass screen on bed side only, leaving >= 1.28m front entry wide open!
			_add_local_wall(_mat_glass, sb, fl_node, bp + Vector3(-0.72, 1.12, bk * 0.30), Vector3(0.06, 2.0, 0.80))
			_add_solid_furn(fl_node, sb, bp + Vector3(0.42, 0.36, -bk * 0.32), Vector3(0.44, 0.50, 0.40), _mat_white_porcelain)
			_add_vis_furn(fl_node, bp + Vector3(-0.22, 0.74, bk * 0.48), Vector3(0.42, 0.22, 0.36), _mat_white_porcelain)
			_add_vis_furn(fl_node, bp + Vector3(-0.22, 1.38, bk * 0.62), Vector3(0.54, 0.64, 0.04), _mat_mirror)
		var sh_pos := bp + Vector3(0.28 if not bool(bdef.is_ensuite) else -0.18, 0.0, (-bk * 0.25) if not bool(bdef.is_ensuite) else (bk * 0.05))
		var sh_fx := _build_rain_shower_prop(fl_node, sh_pos)
		interactive_props.append({
			"id": "dyn_bath_%s_%d" % [flat_no, bt_i], "kind": "shower",
			"pos": xf * (sh_pos + Vector3(0.0, 0.25, 0.0)),
			"shower_pos": xf * (sh_pos + Vector3(0.0, 0.14, 0.0)),
			"face_yaw": tw_yaw,
			"fx_node": sh_fx,
			"prompt": "[E] Take Rain Shower in Flat %s Bath %d" % [flat_no, bt_i + 1],
			"toast": "Flat %s Bathroom %d Shower!" % [flat_no, bt_i + 1],
		})

	for bal_i in 2:
		var bx := (cx - 3.6) if bal_i == 0 else (cx + 2.4)
		var bz_out := sz * (TOWER_D * 0.5 + 0.62)
		interactive_props.append({
			"id": "dyn_bal_%s_%d" % [flat_no, bal_i], "kind": "view", "pos": xf * Vector3(bx, fy + 0.2, bz_out),
			"prompt": "[E] Enjoy Balcony %d View (Flat %s)" % [bal_i + 1, flat_no],
			"toast": "Balcony %d view — Flat %s" % [bal_i + 1, flat_no],
		})


func _build_furnished_duplex(d_idx: int, pos: Vector3, yaw: float) -> void:
	var dname := "Duplex D-%d" % (d_idx + 1)
	var root := Node3D.new(); root.name = dname.replace(" ", ""); root.position = pos; root.rotation.y = yaw; add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3; root.add_child(sb)

	var dw := 8.2; var dd := 8.8; var fh := 3.1; var hw := dw * 0.5; var hd := dd * 0.5
	for fl in 3:
		var fy := float(fl) * fh
		if fl == 0:
			_add_static_box("tile", xf, sb, Vector3(0.0, fy + 0.06, 0.0), Vector3(dw, 0.14, dd))
		else:
			_add_static_box("tile", xf, sb, Vector3(1.1, fy + 0.06, 0.0), Vector3(dw - 2.4, 0.14, dd))
			_add_static_box("tile", xf, sb, Vector3(-2.9, fy + 0.06, -3.2), Vector3(2.2, 0.14, 2.2))
			_add_static_box("tile", xf, sb, Vector3(-2.9, fy + 0.06,  3.2), Vector3(2.2, 0.14, 2.2))
		_add_static_box("cream", xf, sb, Vector3(-hw + 0.16, fy + fh * 0.5, 0.0), Vector3(0.32, fh, dd + 0.1))
		_add_static_box("cream", xf, sb, Vector3( hw - 0.16, fy + fh * 0.5, 0.0), Vector3(0.32, fh, dd + 0.1))
		_add_static_box("cream", xf, sb, Vector3(0.0, fy + fh * 0.5, -hd + 0.16), Vector3(dw + 0.1, fh, 0.32))
		if fl == 0:
			# Exact seamless Ground front facade around hinged Front Door (+0.32 .. +1.54) with zero gaps!
			_add_static_box("lal", xf, sb, Vector3(-1.88, fy + fh * 0.5, hd - 0.16), Vector3(4.44, fh, 0.32))
			_add_static_box("lal", xf, sb, Vector3( 2.81, fy + fh * 0.5, hd - 0.16), Vector3(2.58, fh, 0.32))
			_add_static_box("trim", xf, sb, Vector3(0.93, fy + fh - 0.42, hd - 0.16), Vector3(1.30, 0.86, 0.32))
			_add_vis_furn(root, Vector3(0.30, fy + 1.13, hd - 0.16), Vector3(0.08, 2.28, 0.36), _mat_door_wood)
			_add_vis_furn(root, Vector3(1.56, fy + 1.13, hd - 0.16), Vector3(0.08, 2.28, 0.36), _mat_door_wood)
			_add_vis_furn(root, Vector3(0.93, fy + 2.28, hd - 0.16), Vector3(1.34, 0.09, 0.36), _mat_door_wood)
		else:
			# Upper Balcony Cutout + Solid Balustrades + Slideable Glass Patio Door (walk right out!)
			_add_static_box("cream", xf, sb, Vector3(-2.6, fy + fh * 0.5, hd - 0.16), Vector3(3.0, fh, 0.32))
			_add_static_box("cream", xf, sb, Vector3( 2.6, fy + fh * 0.5, hd - 0.16), Vector3(3.0, fh, 0.32))
			_add_static_box("cream", xf, sb, Vector3(0.0, fy + fh - 0.45, hd - 0.16), Vector3(2.3, 0.90, 0.32))
			_spawn_sliding_glass_door(root, sb, xf, "dup_bal_%d_%d" % [d_idx, fl], "%s Flr %d Balcony Door" % [dname, fl], Vector3(0.0, fy, hd - 0.16), 2.26, 2.22, true)
			_add_static_box("conc", xf, sb, Vector3(0.0, fy + 0.05, hd + 0.6), Vector3(4.6, 0.16, 1.2))
			_add_static_box("trim", xf, sb, Vector3(0.0, fy + 0.5, hd + 1.16), Vector3(4.6, 0.85, 0.10))
		# Stairwell landing handrail on upper floor (South open edge & East rail keeping North entrance free!)
		if fl >= 1:
			_add_static_box("wood", xf, sb, Vector3(-1.82, fy + 0.55, 0.0), Vector3(0.09, 0.92, 4.2))
		# Interior Marble Steps + Carved Wooden Handrail
		var r_rot := atan2(fh, 4.4)
		var stair_xf := Transform3D(Basis(Vector3.RIGHT, -r_rot), Vector3(-2.9, fy + fh * 0.5, 0.0))
		var st_cs := CollisionShape3D.new(); var st_bs := BoxShape3D.new(); st_bs.size = Vector3(1.6, 0.18, 5.3)
		st_cs.shape = st_bs; st_cs.transform = stair_xf; sb.add_child(st_cs)
		for ds_i in 12:
			var f_ds := (float(ds_i) + 0.5) / 12.0
			_push_box("tile", xf * Transform3D(Basis(), Vector3(-2.9, fy + f_ds * fh - 0.12, lerpf(-2.2, 2.2, f_ds))), Vector3(1.55, fh / 12.0, 0.42))
		_push_box("wood", xf * Transform3D(Basis(Vector3.RIGHT, -r_rot), Vector3(-2.12, fy + fh * 0.5 + 0.88, 0.0)), Vector3(0.08, 0.07, 5.3))
		_spawn_local_pot_plant(root, Vector3(3.4, fy + 0.13, 3.6))

	_spawn_animated_hinged_door(root, xf, "dup_door_%d" % d_idx, "%s Front Door" % dname, Vector3(0.32, 0.0, hd - 0.16), false)

	var r_y := 3.0 * fh
	_add_static_box("roof", xf, sb, Vector3(1.1, r_y + 0.08, 0.0), Vector3(dw - 2.0, 0.18, dd + 0.3))
	_add_static_box("roof", xf, sb, Vector3(-2.9, r_y + 0.08, -3.2), Vector3(2.2, 0.18, 2.4))
	_add_static_box("roof", xf, sb, Vector3(-2.9, r_y + 0.08,  3.2), Vector3(2.2, 0.18, 2.4))
	_add_static_box("rooftile", xf, sb, Vector3(0.0, r_y + 0.52, hd + 0.12), Vector3(dw + 0.36, 0.86, 0.26))
	_add_static_box("rooftile", xf, sb, Vector3(0.0, r_y + 0.52, -hd - 0.12), Vector3(dw + 0.36, 0.86, 0.26))
	_add_static_box("rooftile", xf, sb, Vector3(-hw - 0.12, r_y + 0.52, 0.0), Vector3(0.26, 0.86, dd + 0.28))
	_add_static_box("rooftile", xf, sb, Vector3( hw + 0.12, r_y + 0.52, 0.0), Vector3(0.26, 0.86, dd + 0.28))
	# Beveled cornice overhang lip around duplex roofline
	_push_box("cream", xf * Transform3D(Basis(), Vector3(0.0, r_y + 0.96, hd + 0.18)), Vector3(dw + 0.58, 0.12, 0.42))
	_push_box("cream", xf * Transform3D(Basis(), Vector3(0.0, r_y + 0.96, -hd - 0.18)), Vector3(dw + 0.58, 0.12, 0.42))
	_spawn_water_tank(root, Vector3(2.2, r_y + 0.78, -2.5))

	# Ground Living Hall Sofa + Animated Smart TV + Modern Gas Stove Kettle Kitchen
	_push_box("rug", xf * Transform3D(Basis(), Vector3(1.4, 0.15, 1.0)), Vector3(2.8, 0.02, 2.4))
	_add_static_box("sofa", xf, sb, Vector3(1.4, 0.34, 1.8), Vector3(2.0, 0.45, 0.85))
	_add_static_box("trim", xf, sb, Vector3(1.4, 0.36, -0.4), Vector3(1.6, 0.44, 0.40))
	var d_tv_mat := ShaderMaterial.new(); d_tv_mat.shader = _tv_shader
	d_tv_mat.set_shader_parameter("channel", float(d_idx % 4)); d_tv_mat.set_shader_parameter("power", 0.35)
	var d_tv := _vis_box(Vector3(1.36, 0.72, 0.05), d_tv_mat); d_tv.position = Vector3(1.4, 1.02, -0.36); root.add_child(d_tv)
	_add_static_box("kitchen", xf, sb, Vector3(1.6, 0.45, -3.2), Vector3(2.4, 0.85, 0.7))
	var d_stove_fx := _build_tea_stove_prop(root, Vector3(1.6, 0.88, -3.2))

	# Duplex Upper Floors: Master Realistic Bed (Fl 1), Guest Bed + Rain Shower (Fl 2)
	var d_bed1 := Vector3(1.4, fh + 0.06, -1.8)
	_build_realistic_bed_prop(root, sb, d_bed1, -1.0)
	_build_realistic_bed_prop(root, sb, Vector3(1.4, fh * 2.0 + 0.06, -1.8), -1.0)
	var d_sh_pos := Vector3(3.15, fh + 0.06, 2.65)
	_add_vis_furn(root, d_sh_pos + Vector3(0.0, 0.04, 0.0), Vector3(1.3, 0.04, 1.3), _mat_bath_tile)
	var d_sh_fx := _build_rain_shower_prop(root, d_sh_pos)

	var dlbl := Label3D.new(); dlbl.text = "%s (3 FLR+ROOF)" % dname.to_upper()
	dlbl.font_size = 24; dlbl.pixel_size = 0.008; dlbl.modulate = Color(1.0, 0.95, 0.65); dlbl.outline_size = 6
	dlbl.position = Vector3(0.0, 2.75, hd + 0.24); root.add_child(dlbl)

	duplexes.append({"id": "duplex_%d" % d_idx, "name": dname, "pos": pos, "door_pos": xf * Vector3(0.95, 0.0, hd + 0.8)})
	interactive_props.append({
		"id": "dup_sofa_%d" % d_idx, "kind": "sofa",
		"pos": xf * Vector3(1.4, 0.2, 1.2), "seat_pos": xf * Vector3(1.4, 0.56, 1.78),
		"seat_yaw": yaw + PI, "tv_mat": d_tv_mat,
		"prompt": "[E] Sit on %s Sofa & Watch TV" % dname,
		"toast": "Watching TV inside %s!" % dname,
	})
	interactive_props.append({
		"id": "dup_kit_%d" % d_idx, "kind": "kitchen",
		"pos": xf * Vector3(1.6, 0.2, -2.3),
		"stove_pos": xf * Vector3(1.6, 0.14, -3.15),
		"face_yaw": yaw + PI,
		"fx_node": d_stove_fx,
		"prompt": "[E] Brew & Drink Masala Tea (%s Kitchen)" % dname,
		"toast": "Hot Masala Chai inside %s!" % dname,
	})
	interactive_props.append({
		"id": "dup_bed_%d" % d_idx, "kind": "bed",
		"label": "%s Master Bed" % dname,
		"pos": xf * Vector3(1.4, fh + 0.2, -0.6),
		"bed_pos": xf * (d_bed1 + Vector3(0.0, 0.66, 0.0)),
		"bed_yaw": yaw,
		"prompt": "[E] Lie Down & Sleep in %s Master Bedroom" % dname,
		"toast": "Rested in %s — Full Stamina & Nitro!" % dname,
	})
	interactive_props.append({
		"id": "dup_sh_%d" % d_idx, "kind": "shower",
		"pos": xf * (d_sh_pos + Vector3(0.0, 0.2, 0.0)),
		"shower_pos": xf * (d_sh_pos + Vector3(0.0, 0.14, 0.0)),
		"face_yaw": yaw,
		"fx_node": d_sh_fx,
		"prompt": "[E] Take Rain Shower in %s Bathroom" % dname,
		"toast": "Fresh warm shower inside %s!" % dname,
	})


func _build_realistic_bed_prop(parent_n: Node3D, sb: StaticBody3D, base_pos: Vector3, sz: float, place_wardrobe: bool = true) -> void:
	# Upholstered walnut bed frame + thick pillow-top mattress + folded duvet + throw runner + tufted headboard + twin lamps!
	_add_solid_furn(parent_n, sb, base_pos + Vector3(0.0, 0.24, 0.0), Vector3(1.82, 0.30, 2.08), _mat_wood)
	_add_solid_furn(parent_n, sb, base_pos + Vector3(0.0, 0.48, 0.0), Vector3(1.70, 0.24, 1.98), _mat_white_porcelain)
	_add_vis_furn(parent_n, base_pos + Vector3(0.0, 0.58, sz * 0.24), Vector3(1.74, 0.12, 1.28), _mat_bed)
	_add_vis_furn(parent_n, base_pos + Vector3(0.0, 0.65, sz * 0.70), Vector3(1.76, 0.04, 0.34), _mat_sofa) # folded throw runner
	_add_vis_furn(parent_n, base_pos + Vector3(0.0, 0.88, -sz * 0.96), Vector3(1.88, 0.92, 0.12), _mat_wood)
	for hx_t in [-0.52, 0.0, 0.52]:
		_add_vis_furn(parent_n, base_pos + Vector3(float(hx_t), 0.92, -sz * 0.89), Vector3(0.46, 0.62, 0.06), _mat_sofa) # tufted cushion panel
	_add_vis_furn(parent_n, base_pos + Vector3(-0.42, 0.66, -sz * 0.68), Vector3(0.58, 0.16, 0.38), _mat_white_porcelain)
	_add_vis_furn(parent_n, base_pos + Vector3( 0.42, 0.66, -sz * 0.68), Vector3(0.58, 0.16, 0.38), _mat_white_porcelain)
	_add_vis_furn(parent_n, base_pos + Vector3(0.0, 0.68, -sz * 0.56), Vector3(0.36, 0.18, 0.18), _mat_art_gold) # accent lumbar pillow
	for ns_x in [-1.14, 1.14]:
		_add_vis_furn(parent_n, base_pos + Vector3(float(ns_x), 0.42, -sz * 0.74), Vector3(0.38, 0.38, 0.38), _mat_wood)
		_add_vis_furn(parent_n, base_pos + Vector3(float(ns_x), 0.68, -sz * 0.74), Vector3(0.05, 0.18, 0.05), _mat_steel_lift)
		_add_vis_furn(parent_n, base_pos + Vector3(float(ns_x), 0.82, -sz * 0.74), Vector3(0.22, 0.18, 0.22), _mat_glow)
	if place_wardrobe:
		_add_solid_furn(parent_n, sb, base_pos + Vector3(1.65, 1.0, sz * 0.45), Vector3(0.58, 1.98, 1.25), _mat_wood)
		_add_vis_furn(parent_n, base_pos + Vector3(1.34, 1.02, sz * 0.45 - 0.14), Vector3(0.05, 0.35, 0.06), _mat_art_gold)


func _build_rain_shower_prop(parent_n: Node3D, base_pos: Vector3) -> Node3D:
	var fx_root := Node3D.new(); fx_root.position = base_pos; parent_n.add_child(fx_root)
	# Vertical chrome riser pipe + rain showerhead + handheld wand + mixer knobs + shampoo niche + floor drain grate!
	var pipe := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.020; pm.bottom_radius = 0.020; pm.height = 1.95; pm.radial_segments = 10
	pipe.mesh = pm; pipe.material_override = _mat_steel_lift; pipe.position = Vector3(0.0, 1.25, -0.24); fx_root.add_child(pipe)
	_add_vis_furn(fx_root, Vector3(0.0, 2.22, -0.10), Vector3(0.032, 0.032, 0.32), _mat_steel_lift)
	_add_vis_furn(fx_root, Vector3(0.0, 2.18, 0.04), Vector3(0.34, 0.028, 0.34), _mat_steel_lift)
	_add_vis_furn(fx_root, Vector3(0.0, 2.162, 0.04), Vector3(0.28, 0.012, 0.28), _mat_white_porcelain) # jet nozzle face
	_add_vis_furn(fx_root, Vector3(0.0, 1.08, -0.20), Vector3(0.22, 0.08, 0.10), _mat_steel_lift) # thermostatic mixer
	_add_vis_furn(fx_root, Vector3(-0.08, 1.08, -0.14), Vector3(0.04, 0.04, 0.05), _mat_art_gold)
	_add_vis_furn(fx_root, Vector3( 0.08, 1.08, -0.14), Vector3(0.04, 0.04, 0.05), _mat_art_gold)
	_add_vis_furn(fx_root, Vector3(0.24, 1.48, -0.24), Vector3(0.28, 0.04, 0.12), _mat_glass_pbr) # soap shelf
	_add_vis_furn(fx_root, Vector3(0.20, 1.56, -0.24), Vector3(0.06, 0.14, 0.06), _mat_white_porcelain)
	_add_vis_furn(fx_root, Vector3(0.0, 0.112, 0.04), Vector3(0.28, 0.01, 0.12), _mat_trim) # drain grate

	var spray := GPUParticles3D.new(); spray.name = "WaterSpray"
	spray.position = Vector3(0.0, 2.14, 0.04)
	spray.amount = 64; spray.lifetime = 0.56; spray.emitting = false
	spray.visibility_range_end = 18.0
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.12, 0.02, 0.12)
	pmat.direction = Vector3(0.0, -1.0, 0.0); pmat.spread = 8.0
	pmat.initial_velocity_min = 3.2; pmat.initial_velocity_max = 4.2
	pmat.gravity = Vector3(0.0, -6.5, 0.0); pmat.scale_min = 0.55; pmat.scale_max = 0.95
	spray.process_material = pmat
	var drop := SphereMesh.new(); drop.radius = 0.016; drop.height = 0.05; drop.radial_segments = 5; drop.rings = 3
	spray.draw_pass_1 = drop; spray.material_override = _mat_water
	fx_root.add_child(spray)

	var puddle := MeshInstance3D.new(); puddle.name = "Puddle"
	var pd_m := CylinderMesh.new(); pd_m.top_radius = 0.42; pd_m.bottom_radius = 0.44; pd_m.height = 0.02; pd_m.radial_segments = 14
	puddle.mesh = pd_m; puddle.material_override = _mat_water; puddle.position = Vector3(0.0, 0.12, 0.02); puddle.visible = false
	fx_root.add_child(puddle)
	return fx_root


func _build_tea_stove_prop(parent_n: Node3D, base_pos: Vector3) -> Node3D:
	var fx_root := Node3D.new(); fx_root.position = base_pos; parent_n.add_child(fx_root)
	_add_vis_furn(fx_root, Vector3.ZERO, Vector3(0.46, 0.04, 0.62), _mat_trim)
	# Stainless steel teapot kettle sitting atop gas hob burner!
	var kettle := MeshInstance3D.new(); var km := CylinderMesh.new(); km.top_radius = 0.09; km.bottom_radius = 0.12; km.height = 0.18; km.radial_segments = 12
	kettle.mesh = km; kettle.material_override = _mat_steel_lift; kettle.position = Vector3(0.0, 0.14, 0.12); fx_root.add_child(kettle)
	_add_vis_furn(fx_root, Vector3(0.11, 0.16, 0.12), Vector3(0.08, 0.03, 0.03), _mat_trim)

	var flame := MeshInstance3D.new(); flame.name = "BurnerFlame"
	var flm := TorusMesh.new(); flm.inner_radius = 0.055; flm.outer_radius = 0.088; flm.rings = 14; flm.ring_segments = 5
	flame.mesh = flm; flame.position = Vector3(0.0, 0.042, 0.12); flame.visible = false
	var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color(0.15, 0.65, 1.0); fmat.emission_enabled = true; fmat.emission = Color(0.15, 0.72, 1.0); fmat.emission_energy_multiplier = 3.2
	flame.material_override = fmat
	fx_root.add_child(flame)

	var steam := GPUParticles3D.new(); steam.name = "KettleSteam"
	steam.position = Vector3(0.0, 0.25, 0.12)
	steam.amount = 28; steam.lifetime = 0.95; steam.emitting = false
	steam.visibility_range_end = 18.0
	var smat := ParticleProcessMaterial.new()
	smat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; smat.emission_sphere_radius = 0.05
	smat.direction = Vector3(0.0, 1.0, 0.0); smat.spread = 22.0
	smat.initial_velocity_min = 0.45; smat.initial_velocity_max = 0.85
	smat.gravity = Vector3(0.0, 0.35, 0.0); smat.scale_min = 0.6; smat.scale_max = 1.4
	steam.process_material = smat
	var puff := SphereMesh.new(); puff.radius = 0.038; puff.height = 0.076; puff.radial_segments = 6; puff.rings = 4
	steam.draw_pass_1 = puff
	var p_std := StandardMaterial3D.new(); p_std.albedo_color = Color(0.96, 0.98, 1.0, 0.42); p_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; p_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.material_override = p_std
	fx_root.add_child(steam)
	return fx_root


func _flush_organic_foliage() -> void:
	var _add_mm := func(mname: String, m_res: Mesh, mat_res: Material, xfs: Array[Transform3D]) -> void:
		if xfs.is_empty(): return
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m_res; mm.instance_count = xfs.size()
		for i in xfs.size(): mm.set_instance_transform(i, xfs[i])
		var mmi := MultiMeshInstance3D.new(); mmi.name = mname; mmi.multimesh = mm; mmi.material_override = mat_res
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _batch_root.add_child(mmi)

	var tr_cyl := CylinderMesh.new(); tr_cyl.top_radius = 0.14; tr_cyl.bottom_radius = 0.28; tr_cyl.height = 2.9; tr_cyl.radial_segments = 10
	var can_sph := SphereMesh.new(); can_sph.radius = 1.35; can_sph.height = 2.05; can_sph.radial_segments = 10; can_sph.rings = 6
	var sh_sph := SphereMesh.new(); sh_sph.radius = 0.65; sh_sph.height = 0.98; sh_sph.radial_segments = 8; sh_sph.rings = 5
	var fl_sph := SphereMesh.new(); fl_sph.radius = 0.50; fl_sph.height = 0.85; fl_sph.radial_segments = 6; fl_sph.rings = 4
	var leaf_m := SphereMesh.new(); leaf_m.radius = 0.72; leaf_m.height = 0.58; leaf_m.radial_segments = 7; leaf_m.rings = 4
	var ao_m := PlaneMesh.new(); ao_m.size = Vector2(1.0, 1.0)
	var ao_img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for py in 32:
		for px in 32:
			var nx := (float(px) / 31.0) * 2.0 - 1.0
			var ny := (float(py) / 31.0) * 2.0 - 1.0
			var a := pow(clampf(1.0 - sqrt(nx * nx + ny * ny), 0.0, 1.0), 2.0) * 0.34
			ao_img.set_pixel(px, py, Color(0.02, 0.03, 0.04, a))
	ao_img.generate_mipmaps()
	var ao_mat := StandardMaterial3D.new()
	ao_mat.albedo_texture = ImageTexture.create_from_image(ao_img)
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var halo_sph := SphereMesh.new(); halo_sph.radius = 0.72; halo_sph.height = 1.44; halo_sph.radial_segments = 8; halo_sph.rings = 5

	_add_mm.call("SocTreeTrunksMM", tr_cyl, _mat_wood, _foliage_trunks)
	_add_mm.call("SocTreeCanopyMM", can_sph, _mat_foliage_wind, _foliage_canopies)
	_add_mm.call("SocTreeLeavesMM", leaf_m, _mat_foliage_wind, _foliage_leaves)
	_add_mm.call("SocTreeBlossomsMM", leaf_m, _mat_blossom_wind, _foliage_petals)
	_add_mm.call("SocShrubsMM", sh_sph, _mat_foliage_wind, _foliage_shrubs)
	_add_mm.call("SocBlossomsMM", fl_sph, _mat_art_gold, _foliage_blossoms)
	_add_mm.call("SocContactAOMM", ao_m, ao_mat, _ao_discs)
	_add_mm.call("SocLampHalosMM", halo_sph, _mat_lamp_halo, _lamp_halos)


func _process(delta: float) -> void:
	_anim_time += delta
	for wj in _water_jets:
		var nd: MeshInstance3D = wj.node
		if is_instance_valid(nd):
			var ph: float = fmod(_anim_time * 1.45 + float(wj.phase), 1.0)
			var ang: float = float(wj.ang); var rad: float = lerpf(0.25, 2.4, ph)
			nd.position = Vector3(cos(ang) * rad, 2.45 + sin(ph * PI) * 1.38 - ph * 1.25, sin(ang) * rad)
	for rp in _water_ripples:
		var rm: MeshInstance3D = rp.node
		if is_instance_valid(rm):
			var rph: float = fmod(_anim_time * 0.65 + float(rp.phase), 1.0)
			var sc := lerpf(0.65, 2.85, rph)
			rm.scale = Vector3(sc, 0.25, sc)
			(rp.mat as StandardMaterial3D).albedo_color.a = (1.0 - rph) * 0.58

	for kf in _koi_fish:
		var kr: Node3D = kf.root; var kt: Node3D = kf.tail
		if not is_instance_valid(kr): continue
		kf.ang = float(kf.ang) + delta * float(kf.speed)
		var ka := float(kf.ang)
		var rad := float(kf.radius) + sin(ka * 2.0 + float(kf.phase)) * 0.22
		var nx := cos(ka) * rad
		var nz := sin(ka) * rad
		var na := ka + (0.04 if float(kf.speed) > 0.0 else -0.04)
		var nrad := float(kf.radius) + sin(na * 2.0 + float(kf.phase)) * 0.22
		var dir_v := Vector3(cos(na) * nrad - nx, 0.0, sin(na) * nrad - nz)
		kr.position = Vector3(nx, float(kf.depth_y) + sin(_anim_time * 1.4 + float(kf.phase)) * 0.015, nz)
		if dir_v.length_squared() > 0.00001:
			kr.rotation.y = atan2(dir_v.x, dir_v.z)
		kt.rotation.y = sin(_anim_time * 9.0 + float(kf.phase)) * 0.42

	for bd in _birds:
		var r: Node3D = bd.root; var wl: Node3D = bd.wing_l; var wr: Node3D = bd.wing_r
		if not is_instance_valid(r): continue
		if bool(bd.flying):
			bd.ang = float(bd.ang) + delta * 0.55
			var a := float(bd.ang); var rad := float(bd.radius)
			r.position = Vector3(cos(a) * rad, float(bd.height) + sin(a * 2.0) * 0.45, sin(a) * rad)
			r.rotation.y = -a
			var fl_rot := sin(_anim_time * 12.0 + float(bd.phase)) * 0.65
			wl.rotation.z = fl_rot; wr.rotation.z = -fl_rot
		else:
			bd.phase = float(bd.phase) + delta * 3.0
			var a2 := float(bd.ang); var rad2 := float(bd.radius) + 2.2
			r.position = Vector3(cos(a2) * rad2, 0.24 + absf(sin(float(bd.phase))) * 0.08, sin(a2) * rad2)
			r.rotation.y = a2 + sin(_anim_time + float(bd.phase)) * 0.4
			wl.rotation.z = -0.35; wr.rotation.z = 0.35


func _physics_process(delta: float) -> void:
	var any_moving := false
	for L in _tower_lifts:
		_step_tower_lift(L, delta)
		if int(L.state) == LIFT_MOVING_SUMMON or int(L.state) == LIFT_MOVING_RIDE: any_moving = true
	_lift_moving = any_moving
	if _lift_tower_idx >= 0 and _lift_tower_idx < _tower_lifts.size():
		var mirror_L: Dictionary = _tower_lifts[_lift_tower_idx]
		_lift_cur_floor = int(mirror_L.cur_floor); _lift_door_open = float(mirror_L.door_open)

	for dr in animated_doors:
		var piv: Node3D = dr.pivot
		if is_instance_valid(piv):
			var cur := float(dr.angle); var tgt := float(dr.target_angle)
			if absf(cur - tgt) > 0.005:
				cur = move_toward(cur, tgt, delta * 3.8); dr.angle = cur
				if str(dr.get("kind", "hinge")) == "slide":
					piv.position = (dr.closed_pos as Vector3).lerp(dr.open_pos as Vector3, cur)
				else:
					piv.rotation.y = cur

	var pw = get_tree().get_first_node_in_group("player_walker")
	if pw and pw.active and not is_instance_valid(pw.riding_lift_cab):
		_check_walker_stair_floor(pw.global_position)


func _check_walker_stair_floor(wpos: Vector3) -> void:
	for t_i in towers.size():
		var t: Dictionary = towers[t_i]
		var xf: Transform3D = t.xf
		var lp: Vector3 = xf.affine_inverse() * wpos
		if absf(lp.x) < TOWER_W * 0.5 + 1.5 and absf(lp.z) < TOWER_D * 0.5 + 1.8 and lp.y > -BASEMENT_DEPTH - 1.0 and lp.y < float(t.roof_y) - float(t.pos.y) + 4.0:
			var walk_fl := clampi(int(floor((lp.y + 0.65) / FLOOR_H)), 0, NUM_FLOORS + 1)
			if lp.y < -1.1: walk_fl = -1
			if walk_fl >= 1 and walk_fl <= NUM_FLOORS and (active_tower_idx != t_i or active_floor_num != walk_fl):
				_stream_tower_floor_content(t_i, walk_fl)
			elif walk_fl == 0 and active_tower_idx == t_i and active_floor_num != 0:
				_stream_tower_floor_content(t_i, 0)
			break


func _apply_door_positions(L: Dictionary) -> void:
	var open_amt: float = float(L.door_open)
	var dl: Node3D = L.door_l; var dr: Node3D = L.door_r
	if is_instance_valid(dl): dl.position.z = -0.51 - open_amt * 0.88
	if is_instance_valid(dr): dr.position.z =  0.51 + open_amt * 0.88
	var cab_closed := (open_amt < 0.45) or int(L.state) == LIFT_MOVING_RIDE or int(L.state) == LIFT_MOVING_SUMMON
	(L.door_l_col as CollisionShape3D).disabled = not cab_closed
	(L.door_r_col as CollisionShape3D).disabled = not cab_closed

	var cur_fl := int(L.cur_floor)
	var gates: Dictionary = L.gates
	for g_fl in gates.keys():
		var g: Dictionary = gates[g_fl]
		var g_open := open_amt if (int(g_fl) == cur_fl and int(L.state) == LIFT_IDLE) else 0.0
		(g.l as Node3D).position.z = -0.52 - g_open * 0.88
		(g.r as Node3D).position.z =  0.52 + g_open * 0.88
		(g.col as CollisionShape3D).disabled = (g_open >= 0.45)
	if L.dyn_gate and not (L.dyn_gate as Dictionary).is_empty() and is_instance_valid((L.dyn_gate as Dictionary).get("node", null)):
		var dg: Dictionary = L.dyn_gate
		var dg_open := open_amt if (active_tower_idx == int(L.tower_idx) and active_floor_num == cur_fl and int(L.state) == LIFT_IDLE) else 0.0
		(dg.l as Node3D).position.z = -0.52 - dg_open * 0.88
		(dg.r as Node3D).position.z =  0.52 + dg_open * 0.88
		(dg.col as CollisionShape3D).disabled = (dg_open >= 0.45)


func _step_tower_lift(L: Dictionary, delta: float) -> void:
	var st := int(L.state); var door_o := float(L.door_open); var door_t := float(L.door_target)
	if absf(door_o - door_t) > 0.004:
		door_o = move_toward(door_o, door_t, delta * 3.0); L.door_open = door_o
	_apply_door_positions(L)

	if st == LIFT_CLOSING_SUMMON and door_o <= 0.02:
		L.state = LIFT_MOVING_SUMMON
	elif st == LIFT_CLOSING_RIDE and door_o <= 0.02:
		if active_tower_idx != int(L.tower_idx) or active_floor_num != int(L.target_floor):
			_stream_tower_floor_content(int(L.tower_idx), int(L.target_floor))
		L.state = LIFT_MOVING_RIDE

	st = int(L.state)
	if st == LIFT_MOVING_SUMMON or st == LIFT_MOVING_RIDE:
		var dest := int(L.target_floor); var tgt_y := _floor_local_y(dest)
		var spd := LIFT_SPEED_RIDE if st == LIFT_MOVING_RIDE else LIFT_SPEED_SUMMON
		var cur_y := float(L.local_y)
		if absf(tgt_y - cur_y) > 0.04:
			cur_y = move_toward(cur_y, tgt_y, spd * delta)
			L.local_y = cur_y
			L.cur_floor = -1 if cur_y < -1.8 else clampi(roundi(cur_y / FLOOR_H), 0, NUM_FLOORS + 1)
			_sync_lift_cables_and_ui(L)
		else:
			L.local_y = tgt_y
			var t_idx := int(L.tower_idx)
			var res := _arrive_at_floor(t_idx, dest)
			if bool(L.rider_locked):
				L.rider_locked = false
				var pw = get_tree().get_first_node_in_group("player_walker")
				if pw and pw.active:
					pw.riding_lift_cab = null
					pw.global_position.y = (L.cab as Node3D).global_position.y + 0.16
			var hud = get_tree().get_first_node_in_group("hud")
			if hud and hud.has_method("show_toast") and not res.is_empty():
				hud.show_toast("LIFT ARRIVED: %s (Doors sliding open!)" % str(res.label), 3.0)


func get_nearest_interactable(pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	var best := {}; var best_d := max_dist
	for pr in interactive_props:
		var p: Vector3 = pr.pos
		if absf(pos.y - p.y) > 2.2: continue
		var d := Vector2(pos.x - p.x, pos.z - p.z).length()
		if d < best_d: best_d = d; best = pr
	return best


func get_nearest_lobby(pos: Vector3, max_dist: float = 5.5) -> Dictionary:
	var best := {}; var best_d := max_dist
	for b in lobby_buildings:
		var dp: Vector3 = b.door_pos
		if absf(pos.y - dp.y) > 2.5: continue
		var d := Vector2(pos.x - dp.x, pos.z - dp.z).length()
		if d < best_d: best_d = d; best = b
	return best


func update_lobby_visibility(viewer_pos: Vector3) -> void:
	for b in lobby_buildings:
		var bp: Vector3 = b.pos
		b.interior.visible = (viewer_pos.distance_to(bp) < 22.0 and viewer_pos.y < bp.y + 4.2 and viewer_pos.y > bp.y - 2.0)


func _spawn_water_tank(parent: Node3D, lpos: Vector3) -> void:
	var tm := MeshInstance3D.new(); var cyl := CylinderMesh.new()
	cyl.top_radius = 0.62; cyl.bottom_radius = 0.66; cyl.height = 1.3; cyl.radial_segments = 10
	tm.mesh = cyl; tm.material_override = _mat_tank; tm.position = lpos; tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(tm)


func _vis_box(sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _add_vis_furn(parent: Node3D, lpos: Vector3, sz: Vector3, mat: Material, yaw_y: float = 0.0) -> void:
	var mi := _vis_box(sz, mat); mi.position = lpos; mi.rotation.y = yaw_y; parent.add_child(mi)


func _add_solid_furn(parent: Node3D, sb: StaticBody3D, lpos: Vector3, sz: Vector3, mat: Material, yaw_y: float = 0.0) -> void:
	_add_vis_furn(parent, lpos, sz, mat, yaw_y)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz; cs.shape = bs
	cs.transform = Transform3D(Basis(Vector3.UP, yaw_y), lpos); sb.add_child(cs)


func _add_local_wall(mat: Material, sb: StaticBody3D, vis_parent: Node3D, lpos: Vector3, sz: Vector3) -> void:
	var mi := _vis_box(sz, mat); mi.position = lpos; vis_parent.add_child(mi)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz; cs.shape = bs; cs.position = lpos; sb.add_child(cs)


func _add_static_box(batch_key: String, world_xf: Transform3D, sb: StaticBody3D, lpos: Vector3, sz: Vector3, local_basis: Basis = Basis.IDENTITY) -> void:
	_push_box(batch_key, world_xf * Transform3D(local_basis, lpos), sz)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz; cs.shape = bs
	cs.transform = Transform3D(local_basis, lpos); sb.add_child(cs)


func _push_box(key: String, world_xf: Transform3D, sz: Vector3) -> void:
	if not _batch_xforms.has(key):
		var empty_xf: Array[Transform3D] = []
		_batch_xforms[key] = empty_xf
	_batch_xforms[key].append(world_xf * Transform3D(Basis.from_scale(sz), Vector3.ZERO))


func _flush_batch(key: String, mat: Material) -> void:
	if not _batch_xforms.has(key): return
	var arr: Array[Transform3D] = _batch_xforms[key]
	if arr.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = false; mm.mesh = _unit_box; mm.instance_count = arr.size()
	for i in arr.size(): mm.set_instance_transform(i, arr[i])
	var mmi := MultiMeshInstance3D.new(); mmi.name = "SocietyBatch_" + key; mmi.multimesh = mm
	mmi.material_override = mat; mmi.visibility_range_end = 0.0; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch_root.add_child(mmi)
