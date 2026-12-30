extends Node3D
class_name MountainWorld

const QUALITY_NAMES := ["Balanced", "High", "Performance"]
const WEATHER_NAMES := ["Sunset", "Daylight", "Rain"]

const ARCH_MODEL := preload("res://assets/models/arch_checkpoint.glb")
const RAMP_MODEL := preload("res://assets/models/jump_ramp.glb")
const COIN_MODEL := preload("res://assets/models/apex_coin.glb")

const VFX_SCRIPT := preload("res://scripts/vfx_manager.gd")
const VOXEL_SCRIPT := preload("res://scripts/voxel_obstacles.gd")
const CAR_SCRIPT := preload("res://scripts/alpine_car.gd")
const RIVAL_SCRIPT := preload("res://scripts/rival_car.gd")
const HUD_SCRIPT := preload("res://scripts/alpine_hud.gd")
const SYNTH_SCRIPT := preload("res://scripts/engine_synth.gd")
const CITY_SCRIPT := preload("res://scripts/city_district.gd")
const WALKER_SCRIPT := preload("res://scripts/player_walker.gd")
const NPC_SCRIPT := preload("res://scripts/npc_manager.gd")
const GMAPS_SCRIPT := preload("res://scripts/google_maps_bridge.gd")
const UPDATER_SCRIPT := preload("res://scripts/auto_updater.gd")
const EXTRA_SOC_SCRIPT := preload("res://scripts/extra_societies.gd")
const WORLD_MAPS_SCRIPT := preload("res://scripts/world_maps_builder.gd")
const ACTION_SYS_SCRIPT := preload("res://scripts/action_systems.gd")
const MOBILE_CTRL_SCRIPT := preload("res://scripts/mobile_controls.gd")
const LOADING_SCRIPT := preload("res://scripts/loading_screen.gd")
const FALLBACK_TERRAIN_SCRIPT := preload("res://scripts/fallback_terrain.gd")
const BLENDER_CITY_SCRIPT := preload("res://scripts/blender_city_builder.gd")
const INTERIOR_STREAMER_SCRIPT := preload("res://scripts/interior_streamer.gd")

var terrain: Node3D = null
var _has_terrain3d: bool = false
var _t3d_col_dynamic: int = 1
var _t3d_col_disabled: int = 0
var _t3d_mat_linear: int = 0
var _t3d_mat_aniso: int = 1
var _t3d_reg_height: int = 0
var _t3d_reg_max: int = 3
var vfx_manager: Node3D
var voxel_obs: Node3D
var nav_region: NavigationRegion3D
var hud: CanvasLayer
var engine_synth: AudioStreamPlayer
var player_car: AlpineCar
var player_walker: PlayerWalker
var city_district: CityDistrict
var npc_manager: NpcManager
var gmaps_bridge: GoogleMapsBridge
var auto_updater: Node
var extra_societies: Node3D
var world_maps_builder: Node3D
var manhattan_city: Node3D
var interior_streamer: Node3D
var action_systems: Node3D
var _suncrest_heist_buildings: Node3D = null
var _world_bounds_body: StaticBody3D = null
var current_map_id: String = "manhattan"
var gps_target: Vector3 = Vector3.ZERO
var gps_has_target: bool = false
var gps_label: String = ""
var _suncrest_banks: Array[Dictionary] = []
var _suncrest_police: Array[Dictionary] = []
var _suncrest_safehouse: Vector3 = Vector3.ZERO
var _suncrest_landmarks: Array[Dictionary] = []
var _rival_cars: Array[RivalCar] = []
var on_foot: bool = false
var _veh_toggle_msec: int = 0
var _city_traffic: Array[RivalCar] = []

var quality_preset: int = 0
var weather_idx: int = 1 # Crisp Suncrest Metro daylight default
var main_road: Array = []
var dirt_trail: Array = []
var checkpoints: Array = []
var _cp_arches: Array = []
var _coins: Array = []

var race_active: bool = true
var next_cp_idx: int = 0
var race_timer: float = 0.0
var best_summit_time: float = 9999.0
var coins_collected: int = 0

var _world_env: WorldEnvironment
var _sky: Sky
var _sky_mat: ShaderMaterial
var _pano_mats: Array[PanoramaSkyMaterial] = []
var _sun_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _static_props: Node3D
var _fast_terrain_shader: Shader = null
var _sun_shafts: Node3D = null
var _ambient_petals: GPUParticles3D = null
var _sun_shaft_mat: ShaderMaterial = null
var _loading_screen: CanvasLayer = null
var _boot_cam: Camera3D = null


func _is_mobile_platform() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")


func _boot_step(pct: float, msg: String, diag: String = "") -> void:
	if _loading_screen and is_instance_valid(_loading_screen) and _loading_screen.has_method("set_stage"):
		_loading_screen.set_stage(pct, msg, diag)


func _ready() -> void:
	add_to_group("world_manager")
	var is_hl := (DisplayServer.get_name() == "headless")
	var is_mob := _is_mobile_platform()
	var t0_ms := Time.get_ticks_msec()

	if not is_hl:
		if not is_mob:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		# Mount backup Camera3D & Gojo-inspired loading screen IMMEDIATELY so Android never shows blank gray!
		_boot_cam = Camera3D.new()
		_boot_cam.current = true
		add_child(_boot_cam)
		var existing_ls := get_tree().get_first_node_in_group("loading_screen") as CanvasLayer
		if existing_ls:
			_loading_screen = existing_ls
		else:
			_loading_screen = LOADING_SCRIPT.new()
			add_child(_loading_screen)
		_boot_step(0.38, "Awakening Suncrest Drive...")
		await get_tree().process_frame

	_load_road_data()
	print("BOOT_PERF: road_data=%dms" % (Time.get_ticks_msec() - t0_ms))
	_boot_step(0.42, "Shaping sky & lighting...")
	if not is_hl: await get_tree().process_frame

	_setup_sky_and_lighting()
	_setup_vfx_and_audio()
	print("BOOT_PERF: sky_vfx=%dms" % (Time.get_ticks_msec() - t0_ms))
	_boot_step(0.54, "Loading New York...")
	if not is_hl: await get_tree().process_frame

	_setup_manhattan_default()
	print("BOOT_PERF: manhattan_cpu=%dms" % (Time.get_ticks_msec() - t0_ms))
	_boot_step(0.72, "Spawning vehicles...")
	if not is_hl: await get_tree().process_frame

	_spawn_manhattan_player_and_traffic()
	_boot_step(0.84, "Populating Midtown crowd & police...")
	if not is_hl: await get_tree().process_frame

	_setup_manhattan_npcs_and_actions()
	print("BOOT_PERF: npcs_actions_cpu=%dms" % (Time.get_ticks_msec() - t0_ms))
	_boot_step(0.92, "Preparing HUD & controls...")
	if not is_hl: await get_tree().process_frame

	_setup_hud()
	apply_quality_preset(2 if is_mob else 0)
	respawn_current_map()
	print("BOOT_PERF: ready_total=%dms" % (Time.get_ticks_msec() - t0_ms))

	if is_instance_valid(_boot_cam):
		_boot_cam.queue_free()
		_boot_cam = null

	if not is_hl and is_instance_valid(_loading_screen):
		var wait_left := (1800 - (Time.get_ticks_msec() - t0_ms)) / 1000.0
		_boot_step(1.0, "Ready")
		if wait_left > 0.05:
			await get_tree().create_timer(wait_left).timeout
		if is_instance_valid(_loading_screen):
			_loading_screen.finish_and_fade()


func _build_world_bounds() -> void:
	# Invisible solid perimeter containment walls so cars/players never fall off or clip past the map edge
	var old_b := get_node_or_null("WorldBoundsWalls")
	if old_b:
		old_b.queue_free()
	var bounds := StaticBody3D.new()
	bounds.name = "WorldBoundsWalls"
	bounds.collision_layer = 1
	bounds.collision_mask = 3
	add_child(bounds)
	_world_bounds_body = bounds
	var half := 448.0
	var wall_h := 48.0
	var wall_t := 4.0
	for def in [
		[Vector3(0.0, 42.0, -half), Vector3(half * 2.0 + wall_t, wall_h, wall_t)],
		[Vector3(0.0, 42.0,  half), Vector3(half * 2.0 + wall_t, wall_h, wall_t)],
		[Vector3(-half, 42.0, 0.0), Vector3(wall_t, wall_h, half * 2.0 + wall_t)],
		[Vector3( half, 42.0, 0.0), Vector3(wall_t, wall_h, half * 2.0 + wall_t)],
	]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = def[1]
		cs.shape = bs; cs.position = def[0]
		bounds.add_child(cs)


func _load_road_data() -> void:
	main_road.clear()
	dirt_trail.clear()
	if not FileAccess.file_exists("res://assets/terrain_data/road_path.json"):
		return
	var txt := FileAccess.get_file_as_string("res://assets/terrain_data/road_path.json")
	var data = JSON.parse_string(txt)
	if data is Dictionary:
		for arr in data.get("main_road", []):
			main_road.append(Vector3(float(arr[0]), float(arr[1]), float(arr[2])))
		for arr in data.get("dirt_trail", []):
			dirt_trail.append(Vector3(float(arr[0]), float(arr[1]), float(arr[2])))


func _setup_sky_and_lighting() -> void:
	_world_env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform float enable_clouds = 0.0;
uniform float weather_mix = 1.0;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm4(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * n2(p);
		p = rot * p * 2.03 + vec2(13.1, 7.7);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_d = normalize(LIGHT0_DIRECTION);
	float h = clamp(dir.y, 0.0, 1.0);
	float m_day = clamp(1.0 - abs(weather_mix - 1.0), 0.0, 1.0);
	float m_rain = clamp(weather_mix - 1.0, 0.0, 1.0);
	float m_sunset = clamp(1.0 - weather_mix, 0.0, 1.0);

	// Rayleigh airmass scattering gradient across zenith, mid-sky, and horizon
	vec3 zen_sunset = vec3(0.07, 0.14, 0.36);
	vec3 mid_sunset = vec3(0.46, 0.30, 0.48);
	vec3 hor_sunset = vec3(0.98, 0.52, 0.24);
	vec3 zen_day = vec3(0.07, 0.28, 0.68);
	vec3 mid_day = vec3(0.24, 0.50, 0.84);
	vec3 hor_day = vec3(0.64, 0.78, 0.94);
	vec3 zen_rain = vec3(0.14, 0.18, 0.24);
	vec3 mid_rain = vec3(0.26, 0.31, 0.38);
	vec3 hor_rain = vec3(0.44, 0.50, 0.58);

	vec3 zen = mix(mix(zen_sunset, zen_day, m_day), zen_rain, m_rain);
	vec3 mid = mix(mix(mid_sunset, mid_day, m_day), mid_rain, m_rain);
	vec3 hor = mix(mix(hor_sunset, hor_day, m_day), hor_rain, m_rain);

	float rayleigh_band = pow(1.0 - h, 2.8);
	vec3 col = mix(mid, zen, smoothstep(0.20, 0.88, h));
	col = mix(col, hor, clamp(rayleigh_band * 0.82 + (1.0 - smoothstep(0.0, 0.22, h)) * 0.35, 0.0, 1.0));

	// Golden-hour horizon belt scattering near the sun azimuth
	float sd = max(dot(dir, sun_d), 0.0);
	float sun_az_glow = pow(sd, 3.0) * pow(1.0 - h, 2.2);
	col += vec3(1.0, 0.46, 0.16) * sun_az_glow * (0.65 * m_sunset + 0.12 * m_day) * (1.0 - m_rain);

	// Mie forward-scattering solar aureole & glowing sun disc
	float mie_wide = pow(sd, 10.0) * 0.32;
	float mie_tight = pow(sd, 96.0) * 0.68;
	float sun_disc = smoothstep(0.9980, 0.9994, sd) * 1.45;
	vec3 sun_tint = mix(vec3(1.0, 0.68, 0.34), vec3(1.0, 0.94, 0.78), m_day);
	col += sun_tint * (mie_wide + mie_tight + sun_disc) * (1.0 - m_rain * 0.95);

	// Subtle high-altitude sunset stars in the darkening zenith
	if (m_sunset > 0.15 && dir.y > 0.20) {
		vec2 suv = floor((dir.xz / (dir.y + 0.15)) * 165.0);
		float st = h2(suv);
		float twinkle = 0.72 + 0.28 * sin(TIME * 2.2 + st * 40.0);
		float star_mask = smoothstep(0.995, 0.9992, st) * smoothstep(0.20, 0.52, dir.y);
		col += vec3(0.95, 0.97, 1.0) * star_mask * twinkle * m_sunset * 0.90;
	}

	// Dual-layer volumetric-style FBM cumulus + wispy cirrus clouds with directional sun self-shadowing
	if (enable_clouds > 0.5 && dir.y > 0.025) {
		float proj = 1.0 / (dir.y + 0.18);
		vec2 wind_lo = vec2(TIME * 0.005, TIME * 0.002);
		vec2 wind_hi = vec2(TIME * 0.002, -TIME * 0.001);

		// High wispy cirrus veil
		vec2 uv_hi = dir.xz * proj * 1.1 + wind_hi;
		float cirrus = smoothstep(0.46, 0.78, fbm4(uv_hi * vec2(1.5, 0.8))) * smoothstep(0.05, 0.24, dir.y);
		vec3 cirrus_c = mix(vec3(1.0, 0.82, 0.60), vec3(0.94, 0.97, 1.0), m_day);
		col = mix(col, mix(cirrus_c, vec3(0.44, 0.48, 0.54), m_rain), cirrus * (0.34 + 0.20 * m_sunset));

		// Low sunlit cumulus layer with fake directional optical-depth shadowing
		vec2 uv_lo = dir.xz * proj * 1.35 + wind_lo;
		float dens = fbm4(uv_lo);
		float cov = mix(0.42, 0.24, m_rain);
		float cloud_a = smoothstep(cov, cov + 0.24, dens) * smoothstep(0.03, 0.16, dir.y);

		vec2 sun_step = sun_d.xz * 0.12;
		float dens_sun = fbm4(uv_lo + sun_step);
		float lit = clamp(0.48 + (dens - dens_sun) * 3.0, 0.0, 1.0);
		float silver = pow(sd, 5.0) * smoothstep(0.10, 0.60, 1.0 - cloud_a) * (1.0 - m_rain);

		vec3 c_shadow = mix(mix(vec3(0.32, 0.20, 0.30), vec3(0.44, 0.54, 0.68), m_day), vec3(0.16, 0.19, 0.24), m_rain);
		vec3 c_bright = mix(mix(vec3(1.0, 0.76, 0.48), vec3(1.0, 1.0, 1.0), m_day), vec3(0.46, 0.50, 0.58), m_rain);
		vec3 cloud_col = mix(c_shadow, c_bright, lit) + sun_tint * silver * 0.60;

		float hz_fade = smoothstep(0.03, 0.18, dir.y);
		col = mix(col, cloud_col, cloud_a * mix(0.84, 0.94, m_rain) * hz_fade);
	}

	// Distant subtle storm lightning sheet glow in rain mode
	if (m_rain > 0.5 && dir.y > 0.08) {
		float pulse = smoothstep(0.96, 1.0, sin(TIME * 0.72) * sin(TIME * 2.13));
		col += vec3(0.62, 0.72, 0.92) * pulse * 0.28 * (1.0 - h);
	}

	if (dir.y < 0.0) {
		col = mix(hor, vec3(0.20, 0.24, 0.28), clamp(-dir.y * 4.5, 0.0, 1.0));
	}
	COLOR = col;
}
"""
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = sh
	_sky = sky

	for w_pal in [
		[Color(0.07, 0.14, 0.36), Color(0.46, 0.30, 0.48), Color(0.98, 0.52, 0.24)],
		[Color(0.07, 0.28, 0.68), Color(0.24, 0.50, 0.84), Color(0.64, 0.78, 0.94)],
		[Color(0.14, 0.18, 0.24), Color(0.26, 0.31, 0.38), Color(0.44, 0.50, 0.58)],
	]:
		var img := Image.create_empty(4, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var t := 1.0 - (float(y) / 63.0)
			var h := clampf((t - 0.5) * 2.0, 0.0, 1.0)
			var col: Color = w_pal[2].lerp(w_pal[1], smoothstep(0.0, 0.30, h))
			col = col.lerp(w_pal[0], smoothstep(0.22, 0.88, h))
			if t < 0.5:
				col = w_pal[2].lerp(Color(0.28, 0.32, 0.36), clampf((0.5 - t) * 3.0, 0.0, 1.0))
			for x in 4:
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		var pmat := PanoramaSkyMaterial.new()
		pmat.panorama = ImageTexture.create_from_image(img)
		_pano_mats.append(pmat)

	sky.sky_material = _pano_mats[1]

	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.28
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.74
	e.glow_enabled = true
	e.glow_intensity = 0.20
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.28
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.09
	e.adjustment_saturation = 1.12
	e.adjustment_brightness = 0.94
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.80, 0.93)
	e.fog_density = 0.00028
	e.fog_sky_affect = 0.0
	_world_env.environment = e
	add_child(_world_env)

	# Fixed locked directional sun angle for consistent real car & human shadows
	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-34.0, 128.0, 0.0)
	_sun_light.light_color = Color(1.0, 0.95, 0.86)
	_sun_light.light_energy = 1.10
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 56.0
	_sun_light.directional_shadow_blend_splits = true
	_sun_light.shadow_bias = 0.028
	_sun_light.shadow_normal_bias = 1.15
	_sun_light.shadow_blur = 1.25
	add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.rotation_degrees = Vector3(-48.0, -45.0, 0.0)
	_fill_light.light_color = Color(0.56, 0.74, 0.96)
	_fill_light.light_energy = 0.22
	_fill_light.shadow_enabled = false
	add_child(_fill_light)

	_build_volumetric_shafts_and_petals()


func _build_volumetric_shafts_and_petals() -> void:
	# Subtle non-intrusive additive volumetric sun-ray shafts angled cleanly from sun direction
	_sun_shafts = Node3D.new()
	_sun_shafts.name = "VolumetricSunShafts"
	add_child(_sun_shafts)

	var shaft_sh := Shader.new()
	shaft_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled;
uniform vec3 ray_color : source_color = vec3(1.0, 0.90, 0.68);
uniform float ray_strength = 0.065;
void fragment() {
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * 3.14159);
	float fade_y = smoothstep(0.0, 0.32, UV.y) * (1.0 - smoothstep(0.18, 1.0, UV.y));
	float shimmer = 0.82 + 0.18 * sin(UV.x * 14.0 + TIME * 0.45);
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);
	float a = edge_x * edge_x * fade_y * shimmer * fres * ray_strength;
	ALBEDO = ray_color;
	ALPHA = a;
}
"""
	_sun_shaft_mat = ShaderMaterial.new()
	_sun_shaft_mat.shader = shaft_sh

	var qm := QuadMesh.new()
	qm.size = Vector2(18.0, 68.0)
	var ray_offsets := [
		Vector3(-28.0, 26.0, -24.0),
		Vector3(6.0, 29.0, -18.0),
		Vector3(34.0, 25.0, -8.0),
		Vector3(-12.0, 27.0, 22.0),
	]
	for i in ray_offsets.size():
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = _sun_shaft_mat
		mi.position = ray_offsets[i]
		mi.rotation_degrees = Vector3(-28.0, 128.0 + float(i) * 14.0, 16.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sun_shafts.add_child(mi)

	if _is_mobile_platform():
		return
	# Ambient drifting blossom petals & warm sunlit dust motes following active camera/player
	_ambient_petals = GPUParticles3D.new()
	_ambient_petals.name = "AmbientBlossomPetals"
	_ambient_petals.amount = 40
	_ambient_petals.lifetime = 5.5
	_ambient_petals.preprocess = 0.0
	_ambient_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p_mat := ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_mat.emission_box_extents = Vector3(26.0, 10.0, 26.0)
	p_mat.direction = Vector3(0.85, -0.45, 0.35).normalized()
	p_mat.spread = 35.0
	p_mat.initial_velocity_min = 0.85
	p_mat.initial_velocity_max = 1.65
	p_mat.gravity = Vector3(0.18, -0.32, 0.08)
	p_mat.angular_velocity_min = -1.8
	p_mat.angular_velocity_max = 1.8
	p_mat.scale_min = 0.75
	p_mat.scale_max = 1.35
	p_mat.color = Color(1.0, 0.86, 0.90, 0.88)
	_ambient_petals.process_material = p_mat
	var petal_m := QuadMesh.new()
	petal_m.size = Vector2(0.11, 0.07)
	_ambient_petals.draw_pass_1 = petal_m
	var petal_std := StandardMaterial3D.new()
	petal_std.albedo_color = Color(1.0, 0.84, 0.89, 0.85)
	petal_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	petal_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	petal_std.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal_std.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_ambient_petals.material_override = petal_std
	add_child(_ambient_petals)


func _setup_vfx_and_audio() -> void:
	vfx_manager = VFX_SCRIPT.new()
	add_child(vfx_manager)
	engine_synth = SYNTH_SCRIPT.new()
	add_child(engine_synth)


func _setup_terrain() -> void:
	var is_mob := _is_mobile_platform()
	_has_terrain3d = ClassDB.class_exists("Terrain3D")
	if not _has_terrain3d:
		terrain = FALLBACK_TERRAIN_SCRIPT.new() as Node3D
		add_child(terrain)
		print("TERRAIN_MODE: FallbackTerrain (Terrain3D GDExtension unavailable)")
		return

	_t3d_col_dynamic = ClassDB.class_get_integer_constant("Terrain3DCollision", "DYNAMIC_GAME") if ClassDB.class_exists("Terrain3DCollision") else 1
	_t3d_col_disabled = ClassDB.class_get_integer_constant("Terrain3DCollision", "DISABLED") if ClassDB.class_exists("Terrain3DCollision") else 0
	_t3d_mat_linear = ClassDB.class_get_integer_constant("Terrain3DMaterial", "LINEAR") if ClassDB.class_exists("Terrain3DMaterial") else 0
	_t3d_mat_aniso = ClassDB.class_get_integer_constant("Terrain3DMaterial", "LINEAR_ANISOTROPIC") if ClassDB.class_exists("Terrain3DMaterial") else 1
	_t3d_reg_height = ClassDB.class_get_integer_constant("Terrain3DRegion", "TYPE_HEIGHT") if ClassDB.class_exists("Terrain3DRegion") else 0
	_t3d_reg_max = ClassDB.class_get_integer_constant("Terrain3DRegion", "TYPE_MAX") if ClassDB.class_exists("Terrain3DRegion") else 3
	var size_256 := ClassDB.class_get_integer_constant("Terrain3D", "SIZE_256")
	var bg_none := ClassDB.class_get_integer_constant("Terrain3DMaterial", "NONE") if ClassDB.class_exists("Terrain3DMaterial") else 0

	terrain = ClassDB.instantiate("Terrain3D") as Node3D
	terrain.name = "CityTerrain3D"
	terrain.free_editor_textures = false
	terrain.region_size = size_256
	terrain.data_directory = "res://assets/terrain_data"
	terrain.assets = load("res://assets/terrain_data/alpine_assets.tres")
	terrain.collision_mode = _t3d_col_dynamic
	terrain.collision_radius = 128 if is_mob else 180
	terrain.collision_layer = 1
	terrain.collision_mask = 3
	terrain.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
	terrain.mesh_lods = 3 if is_mob else 4
	terrain.mesh_size = 12 if is_mob else 16
	# Pre-configure lightweight GLES3 material flags BEFORE add_child so the heavy default
	# Terrain3D shader (normal/AO/roughness/macro/dual-scale) never compiles on startup!
	if terrain.material:
		terrain.material.shader_override_enabled = false
		terrain.material.world_background = bg_none
		terrain.material.auto_shader_enabled = false
		terrain.material.texture_filtering = _t3d_mat_linear
		terrain.material.macro_variation_enabled = false
		terrain.material.dual_scaling_enabled = false
		terrain.material.output_normal_map = false
		terrain.material.output_ambient_occlusion = false
		terrain.material.output_roughness = false
		terrain.material.output_specular = false
	add_child(terrain)

	if terrain and terrain.material:
		terrain.material.shader_override_enabled = false
		terrain.material.world_background = bg_none
		terrain.material.auto_shader_enabled = false
		terrain.material.texture_filtering = _t3d_mat_linear
		terrain.material.macro_variation_enabled = false
		terrain.material.dual_scaling_enabled = false
		terrain.material.output_normal_map = false
		terrain.material.output_ambient_occlusion = false
		terrain.material.output_roughness = false
		terrain.material.output_specular = false
	print("TERRAIN_MODE: Terrain3D native")


func _setup_city_district() -> void:
	city_district = CITY_SCRIPT.new() as CityDistrict
	add_child(city_district)
	city_district.populate_suncrest_city_osm(terrain)
	if is_instance_valid(city_district.society):
		_carve_society_basement(city_district.society.society_center, float(city_district.society.society_yaw), float(city_district.society.basement_world_y) - 0.55)
	if not _has_terrain3d and terrain and terrain.has_method("build_road_ribbons"):
		terrain.build_road_ribbons(main_road, city_district._osm_roads_cache)


func _carve_society_basement(soc_center: Vector3, soc_yaw: float, pit_y: float) -> void:
	if not terrain:
		return
	if not _has_terrain3d:
		if terrain.has_method("carve_basement"):
			terrain.carve_basement(soc_center, soc_yaw, pit_y)
		return
	if not terrain.data:
		return
	var inv_b := Basis(Vector3.UP, -soc_yaw)
	var touched := false
	for reg in terrain.data.get_regions_active():
		var rx0 := float(reg.location.x) * 256.0
		var rz0 := float(reg.location.y) * 256.0
		if soc_center.x + 70.0 < rx0 or soc_center.x - 70.0 > rx0 + 256.0 or soc_center.z + 70.0 < rz0 or soc_center.z - 70.0 > rz0 + 256.0:
			continue
		var hm: Image = reg.get_map(_t3d_reg_height)
		if not hm or hm.is_compressed():
			continue
		var r_changed := false
		for pz in 256:
			var wz := rz0 + float(pz) + 0.5
			for px in 256:
				var wx := rx0 + float(px) + 0.5
				var lp: Vector3 = inv_b * Vector3(wx - soc_center.x, 0.0, wz - soc_center.z)
				if absf(lp.x) < 62.6 and absf(lp.z) < 62.6:
					hm.set_pixel(px, pz, Color(pit_y, 0.0, 0.0, 1.0))
					r_changed = true
		if r_changed:
			touched = true
	if touched:
		terrain.data.update_maps(_t3d_reg_max, true, false)
		terrain.data.calc_height_range(true)


func _nearest_road_dist(x: float, z: float) -> float:
	if city_district and not city_district._osm_roads_cache.is_empty():
		return city_district._nearest_road_dist(x, z)
	var best := 1e9
	for rp in main_road:
		var d := Vector2(x - rp.x, z - rp.z).length()
		if d < best: best = d
	return best


func _build_city_events_and_ramps() -> void:
	_static_props = Node3D.new()
	_static_props.name = "StreetEvents"
	add_child(_static_props)
	_rebuild_road_props()


func _rebuild_road_props() -> void:
	for c in _static_props.get_children(): c.queue_free()
	for a in _cp_arches:
		if is_instance_valid(a): a.queue_free()
	_cp_arches.clear()
	checkpoints.clear()
	for c in _coins:
		if is_instance_valid(c.node): c.node.queue_free()
	_coins.clear()

	# Smooth Stunt Ramps along clear stretches of Suncrest Parkway (west of Flyover & east sprint)
	for ramp_idx in [14, 49]:
		if ramp_idx + 2 < main_road.size():
			var rp: Vector3 = main_road[ramp_idx]
			var nxt: Vector3 = main_road[ramp_idx + 2]
			var dir := (nxt - rp).normalized()
			var side := dir.cross(Vector3.UP).normalized()
			var rpos := rp + side * 2.5
			var h: float = float(terrain.data.get_height(rpos))
			if is_nan(h): h = rp.y
			_spawn_stunt_ramp(Vector3(rpos.x, h, rpos.z), dir)

	# 8 Street Sprint Checkpoint Arches along Suncrest Parkway
	if main_road.size() > 10:
		var usable_len := main_road.size() - 4
		var step := maxi(1, usable_len / 8)
		for c_i in range(1, 9):
			var idx := mini(usable_len, c_i * step)
			var cp: Vector3 = main_road[idx]
			var prev_p: Vector3 = main_road[maxi(0, idx - 2)]
			var dir := (cp - prev_p).normalized()
			var yaw := atan2(dir.x, dir.z) if dir.length_squared() > 0.01 else 0.0
			var h: float = float(terrain.data.get_height(cp))
			if is_nan(h): h = cp.y
			var wpos := Vector3(cp.x, h, cp.z)
			checkpoints.append(wpos)
			var arch := ARCH_MODEL.instantiate() as Node3D
			arch.position = wpos
			arch.rotation.y = yaw
			for ch in arch.find_children("*", "MeshInstance3D", true, false):
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(arch)
			_cp_arches.append(arch)

	# 12 Collectible Coins along Suncrest Parkway & Suncrest society roads
	for c_k in 12:
		var rp := Vector3.ZERO
		if c_k < 8 and main_road.size() > 8:
			var idx := clampi(int((float(c_k + 0.5) / 8.5) * float(main_road.size() - 4)), 1, main_road.size() - 2)
			rp = main_road[idx]
		elif not dirt_trail.is_empty():
			rp = dirt_trail[c_k % dirt_trail.size()]
		var h: float = float(terrain.data.get_height(rp))
		if is_nan(h): h = rp.y
		var coin := COIN_MODEL.instantiate() as Node3D
		coin.position = Vector3(rp.x, h + 1.15, rp.z)
		for ch in coin.find_children("*", "MeshInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(coin)
		_coins.append({"node": coin, "pos": coin.position, "collected": false})


func _spawn_stunt_ramp(pos: Vector3, dir: Vector3) -> void:
	var yaw := atan2(dir.x, dir.z)
	var holder := StaticBody3D.new()
	holder.collision_layer = 1
	holder.collision_mask = 3
	holder.position = pos
	holder.rotation.y = yaw
	var vis := RAMP_MODEL.instantiate() as Node3D
	holder.add_child(vis)

	var convex := ConvexPolygonShape3D.new()
	convex.points = PackedVector3Array([
		Vector3(-2.6, -0.35, -3.8), Vector3(2.6, -0.35, -3.8),
		Vector3(-2.6, -0.35, 3.8), Vector3(2.6, -0.35, 3.8),
		Vector3(-2.6, 1.75, 3.8), Vector3(2.6, 1.75, 3.8),
	])
	var cs := CollisionShape3D.new()
	cs.shape = convex
	holder.add_child(cs)
	_static_props.add_child(holder)


func _setup_voxels() -> void:
	voxel_obs = VOXEL_SCRIPT.new()
	add_child(voxel_obs)
	voxel_obs.populate_along_road(main_road, terrain)
	if voxel_obs.get("voxel_terrain") and "cast_shadow" in voxel_obs.voxel_terrain:
		voxel_obs.voxel_terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bake_recast_navigation() -> void:
	nav_region = NavigationRegion3D.new()
	nav_region.name = "CityRecastNav"
	add_child(nav_region)

	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.cell_size = 0.75
	nm.cell_height = 0.50
	nm.agent_radius = 1.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 1.0
	nm.agent_max_slope = 36.0

	var src := NavigationMeshSourceGeometryData3D.new()
	var aabb := AABB(Vector3(-420.0, 0.0, -420.0), Vector3(840.0, 80.0, 840.0))
	var faces: PackedVector3Array = terrain.generate_nav_mesh_source_geometry(aabb, false)
	if faces.size() > 0:
		src.add_faces(faces, Transform3D.IDENTITY)
	if src.has_data():
		NavigationServer3D.bake_from_source_geometry_data(nm, src)
		nav_region.navigation_mesh = nm
		print("Suncrest City NavigationMesh baked: vertices=", nm.get_vertices().size(), " polygons=", nm.get_polygon_count())


func _spawn_player_and_rivals() -> void:
	player_car = CAR_SCRIPT.new() as AlpineCar
	add_child(player_car)
	_place_car_on_road(player_car, 2)
	terrain.set_collision_target(player_car)
	terrain.set_clipmap_target(player_car)

	for r_i in 3:
		var rival := RIVAL_SCRIPT.new() as RivalCar
		rival.car_variant = (r_i * 3) % 11
		rival.paint_color = [Color(0.88, 0.16, 0.22), Color(0.12, 0.48, 0.92), Color(0.96, 0.56, 0.12)][r_i % 3]
		rival.road_pts = main_road
		rival.wp_idx = mini(main_road.size() - 1, 10 if r_i == 0 else (24 if r_i == 1 else 36))
		rival.target_speed = 16.5 if r_i == 0 else 14.5
		add_child(rival)
		if not main_road.is_empty():
			var rp: Vector3 = main_road[mini(main_road.size() - 1, 8 if r_i == 0 else (20 if r_i == 1 else 32))]
			var h: float = float(terrain.data.get_height(rp))
			if is_nan(h): h = rp.y
			rival.global_position = Vector3(rp.x + 2.5, h + 0.5, rp.z)
		_rival_cars.append(rival)


func _setup_walk_npcs_and_maps() -> void:
	player_walker = WALKER_SCRIPT.new() as PlayerWalker
	add_child(player_walker)
	player_walker.set_active(false)

	npc_manager = NPC_SCRIPT.new() as NpcManager
	add_child(npc_manager)
	npc_manager.populate_pedestrians(city_district.get_sidewalk_waypoints(), terrain, 18)
	if city_district and is_instance_valid(city_district.society):
		var soc = city_district.society
		npc_manager.populate_society_walkers_and_kids(soc.footpath_waypoints, soc.park_play_waypoints, soc.podium_world_y)

	gmaps_bridge = GMAPS_SCRIPT.new() as GoogleMapsBridge
	add_child(gmaps_bridge)

	auto_updater = UPDATER_SCRIPT.new()
	add_child(auto_updater)

	var loop_pts := city_district.get_road_waypoints()
	if loop_pts.size() >= 4:
		var street_colors := [
			Color(0.24, 0.42, 0.66),
			Color(0.46, 0.50, 0.36),
			Color(0.24, 0.54, 0.34),
			Color(0.88, 0.14, 0.20),
			Color(0.12, 0.48, 0.94),
			Color(0.94, 0.46, 0.10),
			Color(0.92, 0.74, 0.16),
			Color(0.76, 0.24, 0.16),
			Color(0.88, 0.88, 0.90),
			Color(0.28, 0.44, 0.56),
			Color(0.22, 0.64, 0.26),
		]
		for t_i in 9:
			var tc := RIVAL_SCRIPT.new() as RivalCar
			tc.is_city_traffic = true
			tc.car_variant = t_i % RivalCar.VARIANT_MODELS.size()
			tc.paint_color = street_colors[tc.car_variant % street_colors.size()]
			tc.road_pts = loop_pts
			tc.wp_step = 1
			tc.wp_idx = (t_i + 1) % loop_pts.size()
			tc.target_speed = 11.0 + float(t_i % 4) * 1.2
			tc.lane_offset = 2.6
			add_child(tc)
			var sp: Vector3 = loop_pts[t_i % loop_pts.size()]
			tc.global_position = Vector3(sp.x, sp.y + 0.55, sp.z)
			_city_traffic.append(tc)


func _place_car_on_road(car: RigidBody3D, road_idx: int) -> void:
	if main_road.size() < 2:
		var h0: float = float(terrain.data.get_height(Vector3(-68, 0, 290))) if terrain and terrain.data else 34.0
		if is_nan(h0): h0 = 34.0
		car.global_position = Vector3(-68.0, h0 + 0.85, 290.0)
		return
	var idx := clampi(road_idx, 0, main_road.size() - 2)
	var p0: Vector3 = main_road[idx]
	var p1: Vector3 = main_road[idx + 1]
	var dir := (p1 - p0).normalized()
	var h: float = float(terrain.data.get_height(p0))
	if is_nan(h): h = p0.y
	terrain.set_collision_target(car)
	car.global_position = Vector3(p0.x, h + 0.85, p0.z)
	car.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO


func _setup_hud() -> void:
	hud = HUD_SCRIPT.new()
	add_child(hud)
	var mob := MOBILE_CTRL_SCRIPT.new()
	mob.name = "MobileControls"
	add_child(mob)


func _setup_societies_and_action_systems() -> void:
	extra_societies = EXTRA_SOC_SCRIPT.new()
	extra_societies.name = "ExtraSocieties"
	add_child(extra_societies)
	extra_societies.build_extra_societies(terrain)

	world_maps_builder = WORLD_MAPS_SCRIPT.new()
	world_maps_builder.name = "WorldMapsBuilder"
	world_maps_builder.visible = false
	add_child(world_maps_builder)

	_build_suncrest_heist_buildings()

	action_systems = ACTION_SYS_SCRIPT.new()
	action_systems.name = "ActionSystems"
	add_child(action_systems)
	action_systems.setup(self)
	if player_walker:
		action_systems.attach_weapon_mount_to_walker(player_walker)
	_populate_suncrest_actions()


func _make_bldg_mat(col: Color, rough: float, met: float = 0.0, em_c: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em_c; m.emission_energy_multiplier = em_e
	return m


func _place_sc_box(sb: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, collide: bool = true) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_suncrest_heist_buildings.add_child(mi)
	if collide and sb:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs; cs.position = pos; sb.add_child(cs)


func _ground_y_safe(x: float, z: float) -> float:
	if terrain and terrain.data:
		var h: float = float(terrain.data.get_height(Vector3(x, 0.0, z)))
		if not is_nan(h):
			return h
	return 33.5


func _build_suncrest_heist_buildings() -> void:
	if is_instance_valid(_suncrest_heist_buildings):
		_suncrest_heist_buildings.queue_free()
	_suncrest_heist_buildings = Node3D.new()
	_suncrest_heist_buildings.name = "SuncrestHeistBuildings"
	add_child(_suncrest_heist_buildings)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 3
	_suncrest_heist_buildings.add_child(sb)

	var m_marble := _make_bldg_mat(Color(0.88, 0.87, 0.84), 0.56)
	var m_slate := _make_bldg_mat(Color(0.18, 0.21, 0.26), 0.36, 0.55)
	var m_gold := _make_bldg_mat(Color(0.96, 0.76, 0.20), 0.24, 0.88, Color(1.0, 0.76, 0.16), 1.0)
	var m_cop := _make_bldg_mat(Color(0.20, 0.36, 0.62), 0.42, 0.25)
	var m_cop_glow := _make_bldg_mat(Color(0.18, 0.60, 1.0), 0.2, 0.0, Color(0.18, 0.60, 1.0), 2.2)
	var m_safe := _make_bldg_mat(Color(0.18, 0.48, 0.34), 0.62)
	var m_safe_glow := _make_bldg_mat(Color(0.26, 0.94, 0.54), 0.2, 0.0, Color(0.26, 0.94, 0.54), 1.8)

	# 1. Suncrest Reserve Bank (West Plaza)
	var b1y := _ground_y_safe(-215.0, 62.0)
	var b1 := Vector3(-215.0, b1y, 62.0)
	_place_sc_box(sb, b1 + Vector3(0.0, 6.5, 0.0), Vector3(24.0, 13.0, 18.0), m_marble)
	_place_sc_box(sb, b1 + Vector3(0.0, 13.3, 0.0), Vector3(25.0, 0.8, 19.0), m_gold, false)
	var lbl1 := Label3D.new(); lbl1.text = "SUNCREST RESERVE BANK\n$35,000 VAULT [E]"; lbl1.font_size = 34; lbl1.pixel_size = 0.012
	lbl1.modulate = Color(1.0, 0.86, 0.26); lbl1.outline_size = 8; lbl1.position = b1 + Vector3(0.0, 6.4, 9.4)
	_suncrest_heist_buildings.add_child(lbl1)

	# 2. Central Savings Bank (Mid-East Avenue between Emerald & Obsidian)
	var b2y := _ground_y_safe(182.0, -8.0)
	var b2 := Vector3(182.0, b2y, -8.0)
	_place_sc_box(sb, b2 + Vector3(0.0, 5.5, 0.0), Vector3(20.0, 11.0, 16.0), m_slate)
	_place_sc_box(sb, b2 + Vector3(0.0, 11.3, 0.0), Vector3(21.0, 0.7, 17.0), m_gold, false)
	var lbl2 := Label3D.new(); lbl2.text = "CENTRAL SAVINGS BANK\n$25,000 VAULT [E]"; lbl2.font_size = 32; lbl2.pixel_size = 0.012
	lbl2.modulate = Color(1.0, 0.86, 0.26); lbl2.outline_size = 8; lbl2.position = b2 + Vector3(-10.4, 5.8, 0.0); lbl2.rotation.y = -PI * 0.5
	_suncrest_heist_buildings.add_child(lbl2)

	# 3. Suncrest Police HQ (South-West Avenue)
	var py := _ground_y_safe(-185.0, 195.0)
	var pp := Vector3(-185.0, py, 195.0)
	_place_sc_box(sb, pp + Vector3(0.0, 5.0, 0.0), Vector3(18.0, 10.0, 14.0), m_cop)
	_place_sc_box(sb, pp + Vector3(0.0, 10.3, 0.0), Vector3(18.6, 0.7, 14.6), m_cop_glow, false)
	var lblp := Label3D.new(); lblp.text = "SUNCREST POLICE HQ"; lblp.font_size = 32; lblp.pixel_size = 0.012
	lblp.modulate = Color(0.54, 0.82, 1.0); lblp.outline_size = 8; lblp.position = pp + Vector3(0.0, 6.2, 7.4)
	_suncrest_heist_buildings.add_child(lblp)

	# 4. Safehouse Loot Dropoff (South-East)
	var sy := _ground_y_safe(80.0, 220.0)
	var sp := Vector3(80.0, sy, 220.0)
	_place_sc_box(sb, sp + Vector3(0.0, 3.8, 0.0), Vector3(16.0, 7.6, 14.0), m_safe)
	_place_sc_box(sb, sp + Vector3(0.0, 7.8, 0.0), Vector3(16.6, 0.5, 14.6), m_safe_glow, false)
	var lbls := Label3D.new(); lbls.text = "SAFEHOUSE [H]\nBANK HEIST LOOT HERE"; lbls.font_size = 30; lbls.pixel_size = 0.012
	lbls.modulate = Color(0.42, 1.0, 0.64); lbls.outline_size = 8; lbls.position = sp + Vector3(0.0, 8.8, 0.0)
	_suncrest_heist_buildings.add_child(lbls)

	_suncrest_banks = [
		{"id": "sc_reserve", "name": "Suncrest Reserve Bank", "pos": b1 + Vector3(0.0, 0.4, 10.6), "payout": 35000},
		{"id": "sc_savings", "name": "Central Savings Bank", "pos": b2 + Vector3(-11.6, 0.4, 0.0), "payout": 25000},
	]
	_suncrest_police = [
		{"name": "Suncrest Police HQ", "pos": pp + Vector3(0.0, 0.2, 9.0)},
	]
	_suncrest_safehouse = sp + Vector3(0.0, 0.3, 0.0)
	_suncrest_landmarks = [
		{"name": "Suncrest Residency", "pos": city_district.society.society_center if (city_district and is_instance_valid(city_district.society)) else Vector3(-41, 33.5, -110), "color": Color(0.95, 0.60, 0.16)},
	]


func _populate_suncrest_actions() -> void:
	if not action_systems:
		return
	var guards: Array[Dictionary] = [
		{"pos": _suncrest_banks[0].pos + Vector3(3.0, 0.0, 1.2), "label": "Reserve Bank Guard"},
		{"pos": _suncrest_banks[1].pos + Vector3(-1.2, 0.0, 3.0), "label": "Savings Bank Guard"},
	]
	if city_district and is_instance_valid(city_district.society):
		guards.append({"pos": city_district.society.home_spawn_pos + Vector3(4.5, 0.0, 2.0), "label": "Suncrest Residency Guard"})
	if extra_societies:
		for sp_post in extra_societies.security_posts:
			guards.append(sp_post)
	var cop_spawns: Array[Vector3] = [
		Vector3(-185.0, _ground_y_safe(-185.0, 214.0) + 0.15, 214.0),
		Vector3(-12.0, _ground_y_safe(-12.0, 326.0) + 0.15, 326.0),
		Vector3(145.0, _ground_y_safe(145.0, 24.0) + 0.15, 24.0),
	]
	action_systems.populate_for_map(_suncrest_banks, _suncrest_safehouse, guards, cop_spawns)


func _setup_manhattan_default() -> void:
	manhattan_city = BLENDER_CITY_SCRIPT.new()
	manhattan_city.name = "ManhattanCity"
	add_child(manhattan_city)
	manhattan_city.build_manhattan()

	interior_streamer = INTERIOR_STREAMER_SCRIPT.new()
	interior_streamer.name = "InteriorStreamer"
	add_child(interior_streamer)

	world_maps_builder = WORLD_MAPS_SCRIPT.new()
	world_maps_builder.name = "WorldMapsBuilder"
	world_maps_builder.visible = false
	add_child(world_maps_builder)

	gmaps_bridge = GMAPS_SCRIPT.new() as GoogleMapsBridge
	add_child(gmaps_bridge)
	auto_updater = UPDATER_SCRIPT.new()
	add_child(auto_updater)
	race_active = false


func _spawn_manhattan_player_and_traffic() -> void:
	player_car = CAR_SCRIPT.new() as AlpineCar
	add_child(player_car)
	if manhattan_city:
		player_car.global_position = manhattan_city.spawn_pos
		player_car.rotation = Vector3(0.0, manhattan_city.spawn_yaw, 0.0)

	player_walker = WALKER_SCRIPT.new() as PlayerWalker
	add_child(player_walker)
	player_walker.set_active(false)

	_city_traffic.clear()
	if manhattan_city and manhattan_city.road_waypoints.size() >= 4:
		var loop_pts: Array = manhattan_city.road_waypoints
		var street_colors := [
			Color(0.94, 0.76, 0.14), # NYC Yellow Cab!
			Color(0.14, 0.16, 0.20), # Black SUV
			Color(0.94, 0.76, 0.14), # NYC Yellow Cab!
			Color(0.86, 0.20, 0.22),
			Color(0.20, 0.46, 0.84),
			Color(0.90, 0.90, 0.92),
		]
		for t_i in 6:
			var tc := RIVAL_SCRIPT.new() as RivalCar
			tc.is_city_traffic = true
			tc.car_variant = t_i % RivalCar.VARIANT_MODELS.size()
			tc.paint_color = street_colors[t_i % street_colors.size()]
			tc.road_pts = loop_pts
			tc.wp_step = 1
			tc.wp_idx = (t_i + 1) % loop_pts.size()
			tc.target_speed = 11.5 + float(t_i % 3) * 1.6
			tc.lane_offset = 2.8
			add_child(tc)
			var sp: Vector3 = loop_pts[t_i % loop_pts.size()]
			tc.global_position = Vector3(sp.x, 0.55, sp.z)
			_city_traffic.append(tc)


func _setup_manhattan_npcs_and_actions() -> void:
	npc_manager = NPC_SCRIPT.new() as NpcManager
	add_child(npc_manager)
	if manhattan_city:
		npc_manager.populate_flat_map_pedestrians(manhattan_city.sidewalk_waypoints, 0.05, 26)

	action_systems = ACTION_SYS_SCRIPT.new()
	action_systems.name = "ActionSystems"
	add_child(action_systems)
	action_systems.setup(self)
	if player_walker:
		action_systems.attach_weapon_mount_to_walker(player_walker)
	_populate_manhattan_actions()


func _populate_manhattan_actions() -> void:
	if not action_systems or not manhattan_city:
		return
	var gposts: Array[Dictionary] = []
	for b in manhattan_city.banks:
		gposts.append({"pos": (b.pos as Vector3) + Vector3(3.0, 0.0, 1.4), "label": str(b.name) + " Guard"})
	if not manhattan_city.police_stations.is_empty():
		gposts.append({"pos": (manhattan_city.police_stations[0].pos as Vector3) + Vector3(2.8, 0.0, 0.0), "label": "NYPD Officer"})
	var cps: Array[Vector3] = []
	if not manhattan_city.police_stations.is_empty():
		var p0: Vector3 = manhattan_city.police_stations[0].pos
		cps = [p0 + Vector3(12.0, 0.15, -14.0), p0 + Vector3(12.0, 0.15, 8.0), manhattan_city.spawn_pos + Vector3(0.0, -0.75, 42.0)]
	action_systems.populate_for_map(manhattan_city.banks, manhattan_city.safehouse_pos, gposts, cps)


func switch_default_map(map_id: String) -> void:
	if interior_streamer and bool(interior_streamer.get("is_inside")):
		interior_streamer.exit_building(player_walker)
	if map_id == current_map_id:
		respawn_current_map()
		return
	if on_foot:
		_veh_toggle_msec = 0
		enter_vehicle()
	gps_has_target = false
	gps_label = ""
	if action_systems:
		action_systems.wanted_stars = 0
		action_systems.wanted_heat = 0.0
		action_systems.pending_loot = 0
		action_systems.active_heist_bank = ""

	if map_id == "manhattan":
		current_map_id = "manhattan"
		if world_maps_builder:
			world_maps_builder.visible = false
			world_maps_builder.clear_map()
		if manhattan_city:
			manhattan_city.build_manhattan()
			manhattan_city.sync_weather(weather_idx)
		for tc in _city_traffic:
			if is_instance_valid(tc):
				tc.visible = true
				tc.process_mode = Node.PROCESS_MODE_INHERIT
		if npc_manager and manhattan_city:
			npc_manager.populate_flat_map_pedestrians(manhattan_city.sidewalk_waypoints, 0.05, 26)
		_populate_manhattan_actions()
		apply_quality_preset(quality_preset)
		respawn_current_map()
		if hud and hud.has_method("show_toast"):
			hud.show_toast("Loaded Map: New York", 2.8)
		return

	# Secondary Map: Tokyo — Shibuya Crossing (isolated flat plateau at base_y = 140.0)
	current_map_id = "tokyo_shibuya"
	const ALT_Y := 140.0
	if manhattan_city:
		manhattan_city.hide_city()
	for tc in _city_traffic:
		if is_instance_valid(tc):
			tc.visible = false
			tc.process_mode = Node.PROCESS_MODE_DISABLED
	if world_maps_builder:
		world_maps_builder.visible = true
		world_maps_builder.build_tokyo_shibuya(ALT_Y)
		world_maps_builder.sync_weather(weather_idx)
		if npc_manager:
			npc_manager.populate_flat_map_pedestrians(world_maps_builder.sidewalk_waypoints, ALT_Y, 16)
		if action_systems:
			var gposts: Array[Dictionary] = []
			for b in world_maps_builder.banks:
				gposts.append({"pos": (b.pos as Vector3) + Vector3(3.0, 0.0, 1.5), "label": str(b.name) + " Guard"})
			if not world_maps_builder.police_stations.is_empty():
				gposts.append({"pos": (world_maps_builder.police_stations[0].pos as Vector3) + Vector3(2.8, 0.0, 0.0), "label": "Officer"})
			var cps: Array[Vector3] = []
			if not world_maps_builder.police_stations.is_empty():
				var p0: Vector3 = world_maps_builder.police_stations[0].pos
				cps = [p0 + Vector3(-12.0, 0.15, -14.0), p0 + Vector3(12.0, 0.15, -14.0), p0 + Vector3(0.0, 0.15, 18.0)]
			action_systems.populate_for_map(world_maps_builder.banks, world_maps_builder.safehouse_pos, gposts, cps)
		respawn_current_map()
		if hud and hud.has_method("show_toast"):
			hud.show_toast("Loaded Map: %s" % world_maps_builder.map_display_name, 2.8)


func respawn_current_map() -> void:
	if interior_streamer and bool(interior_streamer.get("is_inside")):
		interior_streamer.exit_building(player_walker)
	if on_foot:
		_veh_toggle_msec = 0
		enter_vehicle()
	if not player_car:
		return
	if current_map_id == "manhattan" and manhattan_city:
		player_car.global_position = manhattan_city.spawn_pos
		player_car.rotation = Vector3(0.0, manhattan_city.spawn_yaw, 0.0)
	elif world_maps_builder:
		player_car.global_position = world_maps_builder.spawn_pos
		player_car.rotation = Vector3(0.0, world_maps_builder.spawn_yaw, 0.0)
	player_car.linear_velocity = Vector3.ZERO
	player_car.angular_velocity = Vector3.ZERO
	player_car.is_parked = false
	player_car._exit_handbrake = false
	player_car._park_anchor_set = false


func get_map_nav_data() -> Dictionary:
	if current_map_id == "manhattan" and manhattan_city:
		return {
			"map_id": "manhattan",
			"name": manhattan_city.map_display_name,
			"half_extent": maxf(manhattan_city.half_x, manhattan_city.half_z),
			"avenue_xs": manhattan_city.avenue_xs,
			"street_zs": manhattan_city.street_zs,
			"bryant_park": manhattan_city.bryant_park,
			"roads": manhattan_city.road_waypoints,
			"dirt": [],
			"banks": action_systems.banks if action_systems else manhattan_city.banks,
			"police": manhattan_city.police_stations,
			"safehouse": manhattan_city.safehouse_pos,
			"societies": [],
			"landmarks": manhattan_city.landmarks,
		}
	return {
		"map_id": current_map_id,
		"name": world_maps_builder.map_display_name if world_maps_builder else current_map_id,
		"half_extent": 225.0,
		"roads": world_maps_builder.road_waypoints if world_maps_builder else [],
		"dirt": [],
		"banks": action_systems.banks if action_systems else (world_maps_builder.banks if world_maps_builder else []),
		"police": world_maps_builder.police_stations if world_maps_builder else [],
		"safehouse": world_maps_builder.safehouse_pos if world_maps_builder else Vector3.ZERO,
		"societies": [],
		"landmarks": world_maps_builder.landmarks if world_maps_builder else [],
	}


func apply_quality_preset(preset_idx: int) -> void:
	quality_preset = preset_idx
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.00 if preset_idx == 1 else (0.72 if preset_idx == 0 else 0.48)
	if _sun_light:
		_sun_light.shadow_enabled = (preset_idx != 2)
		_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if preset_idx == 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
		_sun_light.directional_shadow_max_distance = 128.0 if preset_idx == 1 else 42.0
		_sun_light.directional_shadow_blend_splits = (preset_idx == 1)
		_sun_light.shadow_bias = 0.025 if preset_idx == 1 else 0.032
		_sun_light.shadow_normal_bias = 1.15
		_sun_light.shadow_blur = 1.45 if preset_idx == 1 else 0.0
	if _fill_light:
		_fill_light.visible = (preset_idx != 2)
	if _sun_shafts:
		_sun_shafts.visible = (preset_idx != 2 and weather_idx != 2)
	if _sun_shaft_mat:
		_sun_shaft_mat.set_shader_parameter("ray_color", [Color(1.0, 0.78, 0.48), Color(1.0, 0.94, 0.76), Color(0.76, 0.82, 0.90)][weather_idx])
		_sun_shaft_mat.set_shader_parameter("ray_strength", 0.085 if preset_idx == 1 else 0.052)
	if _ambient_petals:
		_ambient_petals.emitting = (preset_idx != 2 and weather_idx != 2)
		_ambient_petals.visible = (preset_idx != 2 and weather_idx != 2)
	if voxel_obs and is_instance_valid(voxel_obs.viewer):
		voxel_obs.viewer.view_distance = 76 if preset_idx != 2 else 48
	if player_car and is_instance_valid(player_car._headlights):
		player_car._headlights.visible = (preset_idx == 1)
	if player_car and player_car.has_method("set_nitro_quality"):
		player_car.set_nitro_quality(preset_idx)
	if player_walker and is_instance_valid(player_walker):
		player_walker.set_shadows_enabled(preset_idx != 2)
	if city_district and is_instance_valid(city_district):
		city_district.set_lod_profile(preset_idx)
	if npc_manager and is_instance_valid(npc_manager):
		npc_manager.set_max_active_npcs(8 if preset_idx == 2 else (14 if preset_idx == 0 else 18))
	for i in _city_traffic.size():
		if is_instance_valid(_city_traffic[i]):
			var show_t := (current_map_id == "manhattan") and (i < (2 if preset_idx == 2 else (4 if preset_idx == 0 else 6)))
			_city_traffic[i].visible = show_t
			_city_traffic[i].process_mode = Node.PROCESS_MODE_INHERIT if show_t else Node.PROCESS_MODE_DISABLED

	if _world_env and _world_env.environment:
		var e := _world_env.environment
		e.background_mode = Environment.BG_COLOR if preset_idx == 2 else Environment.BG_SKY
		var bg_cols := [Color(0.90, 0.62, 0.48), Color(0.56, 0.78, 0.96), Color(0.46, 0.52, 0.60)]
		e.background_color = bg_cols[weather_idx]
		if _sky and _pano_mats.size() == 3:
			_sky.sky_material = _pano_mats[weather_idx] if preset_idx == 2 else _sky_mat
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if preset_idx == 2 else Environment.AMBIENT_SOURCE_SKY
		e.ambient_light_color = Color(0.54, 0.56, 0.60)
		e.ambient_light_energy = 0.58 if preset_idx == 2 else (0.26 if preset_idx == 1 else 0.28)
		e.glow_enabled = (preset_idx == 1)
		e.glow_intensity = 0.26 if preset_idx == 1 else 0.0
		e.glow_bloom = 0.0
		e.glow_hdr_threshold = 1.22 if preset_idx == 1 else 1.28
		e.fog_enabled = (preset_idx != 2)
		e.fog_light_color = [Color(0.84, 0.62, 0.46), Color(0.68, 0.80, 0.93), Color(0.42, 0.48, 0.56)][weather_idx]
		e.fog_density = 0.00034 if preset_idx == 1 else 0.00024
		e.fog_sky_affect = 0.0
		e.adjustment_enabled = (preset_idx == 1)
		e.adjustment_contrast = 1.10 if preset_idx == 1 else 1.09
		e.adjustment_saturation = (0.86 if weather_idx == 2 else (1.14 if preset_idx == 1 else 1.12))
		e.adjustment_brightness = 0.93 if preset_idx == 1 else 0.94
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR if preset_idx == 2 else (Environment.TONE_MAPPER_AGX if preset_idx == 1 else Environment.TONE_MAPPER_FILMIC)
		e.tonemap_exposure = 1.0 if preset_idx == 2 else (0.76 if preset_idx == 1 else 0.74)
	if _sky_mat:
		_sky_mat.set_shader_parameter("enable_clouds", 1.0 if preset_idx != 2 else 0.0)
		_sky_mat.set_shader_parameter("weather_mix", float(weather_idx))
	if city_district and is_instance_valid(city_district.society) and city_district.society.has_method("sync_reflection_weather"):
		city_district.society.sync_reflection_weather(weather_idx)
	if extra_societies and extra_societies.has_method("sync_weather"):
		extra_societies.sync_weather(weather_idx)
	if world_maps_builder and world_maps_builder.has_method("sync_weather"):
		world_maps_builder.sync_weather(weather_idx)
	if manhattan_city and manhattan_city.has_method("sync_weather"):
		manhattan_city.sync_weather(weather_idx)
	if terrain and terrain.material:
		terrain.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_ON if preset_idx == 1 else RenderingServer.SHADOW_CASTING_SETTING_OFF
		terrain.mesh_lods = 5 if preset_idx == 1 else (4 if preset_idx == 0 else 3)
		terrain.mesh_size = 34 if preset_idx == 1 else (20 if preset_idx == 0 else 12)
		# Use native lightweight Terrain3DMaterial on all GLES3 presets to eliminate the 1024-int
		# custom shader compile stall (was causing 40s+ frozen splash on ANGLE/PC & Android GLES3!).
		terrain.material.shader_override_enabled = false
		terrain.material.texture_filtering = _t3d_mat_aniso if preset_idx == 1 else _t3d_mat_linear
		terrain.material.macro_variation_enabled = false
		terrain.material.dual_scaling_enabled = false
		terrain.material.output_normal_map = (preset_idx == 1)
		terrain.material.output_ambient_occlusion = false
		terrain.material.output_roughness = (preset_idx == 1)
		terrain.material.output_specular = (preset_idx == 1)


func _build_fast_city_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, skip_vertex_transform;
#define MAX_REGIONS 1024
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    #define fma(a, b, c) ((a) * (b) + (c))
#endif
group_uniforms private;
uniform vec3 _target_pos = vec3(0.f);
uniform float _mesh_size = 24.f;
uniform float _subdiv = 1.f;
uniform uint _background_mode = 0u;
uniform uint _mouse_layer = 0x80000000u;
uniform float _vertex_spacing = 1.0;
uniform float _vertex_density = 1.0;
uniform float _region_size = 256.0;
uniform float _region_texel_size = 0.00390625;
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _control_maps : repeat_disable;
group_uniforms;

group_uniforms general_uniforms;
uniform vec3 mist_color : source_color = vec3(0.74, 0.86, 0.96);
uniform float wetness = 0.0;
group_uniforms;

varying vec3 v_vertex;
varying vec3 v_wn;
varying float v_road;
varying float v_dirt;
varying float v_cam_dist;

float hash2_v(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float snoise2_v(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2_v(i), hash2_v(i + vec2(1.0, 0.0)), f.x), mix(hash2_v(i + vec2(0.0, 1.0)), hash2_v(i + vec2(1.0, 1.0)), f.x), f.y);
}

ivec3 get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * _region_texel_size)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	int is_region = bounds * int(raw_index >= 0) * int(raw_index < MAX_REGIONS);
	int layer_index = is_region * raw_index - (1 - is_region);
	return ivec3(ivec2(mod(r_uv, _region_size)), layer_index);
}

float interpolated_height(vec2 pos) {
	const vec2 o = vec2(0, 1);
	vec2 id = floor(pos);
	float h0 = texelFetch(_height_maps, get_index_coord(id + o.xy), 0).r;
	float h1 = texelFetch(_height_maps, get_index_coord(id + o.yy), 0).r;
	float h2 = texelFetch(_height_maps, get_index_coord(id + o.yx), 0).r;
	float h3 = texelFetch(_height_maps, get_index_coord(id + o.xx), 0).r;
	vec2 f = fract(pos); vec2 i = 1.0 - f;
	return h0*(i.x*f.y) + h1*(f.x*f.y) + h2*(f.x*i.y) + h3*(i.x*i.y);
}

void vertex() {
	vec3 cam_pos = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cam_dist = length(v_vertex.xz - cam_pos.xz);
	float scale = MODEL_MATRIX[0][0];
	float inv_scale = 1.0 / scale;
	float max_xz = max(abs(v_vertex.x - _target_pos.x), abs(v_vertex.z - _target_pos.z));
	float vertex_lerp = smoothstep(0.0, 1.0, (max_xz * inv_scale - _mesh_size - 4.0) / (_mesh_size - 4.0));
	vec2 vf = fract(VERTEX.xz * 0.5) * 2.0;
	vec2 shift = (scale < _vertex_spacing / _subdiv + 1e-6) ?
		mix(vf, vec2(vf.x, -vf.y), round(fract(round(mod(v_vertex.z * inv_scale, 4.0)) * round(mod(v_vertex.x * inv_scale, 4.0)) * 0.25))) :
		vf * round((fract(v_vertex.xz * 0.25 * inv_scale) - 0.5) * 4.0);
	vec2 start_pos = v_vertex.xz * _vertex_density;
	vec2 end_pos = (v_vertex.xz - shift * scale) * _vertex_density;
	v_vertex.xz -= shift * scale * vertex_lerp;
	UV = v_vertex.xz * _vertex_density;
	ivec3 vr = get_index_coord(start_pos);
	uint ctrl = floatBitsToUint(texelFetch(_control_maps, vr, 0)).r;
	int base_id = int(ctrl >> 27u & 0x1Fu);
	v_road = (base_id == 2) ? 1.0 : 0.0;
	v_dirt = (base_id == 1) ? 1.0 : 0.0;
	float hx0 = texelFetch(_height_maps, get_index_coord(start_pos - vec2(1.0, 0.0)), 0).r;
	float hx1 = texelFetch(_height_maps, get_index_coord(start_pos + vec2(1.0, 0.0)), 0).r;
	float hz0 = texelFetch(_height_maps, get_index_coord(start_pos - vec2(0.0, 1.0)), 0).r;
	float hz1 = texelFetch(_height_maps, get_index_coord(start_pos + vec2(0.0, 1.0)), 0).r;
	v_wn = normalize(vec3(hx0 - hx1, 2.0 * _vertex_spacing, hz0 - hz1));
	v_vertex.y = (scale < _vertex_spacing) ? interpolated_height(UV) : mix(texelFetch(_height_maps, vr, 0).r, texelFetch(_height_maps, get_index_coord(end_pos), 0).r, vertex_lerp);
	// Subtle procedural noise displacement strictly outside roads & basements
	float micro_disp = (snoise2_v(v_vertex.xz * 0.22) * 0.6 + snoise2_v(v_vertex.xz * 0.65) * 0.4 - 0.5) * 0.14;
	v_vertex.y += micro_disp * (1.0 - v_road) * smoothstep(2.0, 10.0, v_cam_dist) * step(31.2, v_vertex.y);
	VERTEX = (VIEW_MATRIX * vec4(v_vertex, 1.0)).xyz;
}

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float snoise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm2(vec2 p) {
	return snoise2(p) * 0.55 + snoise2(p * 2.13 + vec2(17.1, 31.7)) * 0.30 + snoise2(p * 4.47) * 0.15;
}

void fragment() {
	float eps = 0.35;
	float n0 = fbm2(v_vertex.xz * 0.85);
	float nx = fbm2((v_vertex.xz + vec2(eps, 0.0)) * 0.85);
	float nz = fbm2((v_vertex.xz + vec2(0.0, eps)) * 0.85);
	float bump_amt = mix(0.28, 0.07, v_road);
	vec3 w_n = normalize(v_wn + vec3((n0 - nx) * bump_amt, 0.0, (n0 - nz) * bump_amt));
	NORMAL = mat3(VIEW_MATRIX) * w_n;

	float fine = snoise2(v_vertex.xz * 1.95) * 0.09 - 0.045;
	float macro = fbm2(v_vertex.xz * 0.14) * 0.14 - 0.07;

	vec3 lawn_a = vec3(0.18, 0.43, 0.14);
	vec3 lawn_b = vec3(0.27, 0.50, 0.18);
	vec3 lawn = mix(lawn_a, lawn_b, clamp(n0 + 0.15, 0.0, 1.0)) + fine * 0.55 + macro * 0.40;
	vec3 soil = vec3(0.49, 0.41, 0.30) + macro * 0.75 + fine * 0.60;
	vec3 tarmac = vec3(0.115, 0.125, 0.145) + fine * 0.38;

	// Subtle road-edge ambient occlusion darkening where asphalt meets grass/soil
	float road_edge = 1.0 - abs(v_road * 2.0 - 1.0);
	float ao = 1.0 - clamp(road_edge * 0.18 + (1.0 - n0) * 0.10 * (1.0 - v_road), 0.0, 0.24);

	vec3 land = mix(lawn, soil, clamp(v_dirt * 0.85, 0.0, 1.0));
	vec3 col = mix(land, tarmac, smoothstep(0.25, 0.65, v_road)) * ao;
	col = mix(col, col * 0.78, wetness * 0.55);

	float mist = smoothstep(200.0, 620.0, v_cam_dist);
	ALBEDO = mix(col, mist_color, mist * 0.50);
	float wet_r = mix(0.84, 0.64, v_road);
	ROUGHNESS = mix(wet_r, 0.22, wetness * v_road);
	SPECULAR = mix(0.32, 0.72, wetness * v_road);
}
"""
	return sh


func cycle_weather(forced: int = -1) -> void:
	weather_idx = forced if forced >= 0 else ((weather_idx + 1) % WEATHER_NAMES.size())
	apply_quality_preset(quality_preset)
	if _sun_light:
		_sun_light.light_energy = [0.98, 1.10, 0.58][weather_idx]
		_sun_light.light_color = [Color(1.0, 0.78, 0.58), Color(1.0, 0.95, 0.86), Color(0.70, 0.80, 0.94)][weather_idx]
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Weather: %s" % WEATHER_NAMES[weather_idx], 2.2)


func _unhandled_input(event: InputEvent) -> void:
	if hud and hud.has_method("is_modal_open") and hud.is_modal_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F3:
				apply_quality_preset((quality_preset + 1) % QUALITY_NAMES.size())
				if hud and hud.has_method("show_toast"):
					hud.show_toast("GRAPHICS: %s [F3]" % QUALITY_NAMES[quality_preset], 2.4)
			KEY_F4:
				cycle_weather()
			KEY_G:
				if hud and hud.has_method("toggle_gmaps"):
					hud.toggle_gmaps()
			KEY_M:
				if engine_synth:
					var on: bool = engine_synth.toggle_audio()
					if hud and hud.has_method("show_toast"):
						hud.show_toast("ENGINE AUDIO: %s [M]" % ("ON" if on else "MUTED"), 2.0)
			KEY_R:
				if on_foot and action_systems and action_systems.active_weapon_idx >= 0:
					return
				if current_map_id == "manhattan":
					_recover_to_nearest_road()
				else:
					respawn_current_map()


func _is_clear_for_car(wpos: Vector3, yaw: float) -> bool:
	if not is_inside_tree() or not get_world_3d():
		return true
	var space := get_world_3d().direct_space_state
	if not space:
		return true
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.8, 1.4, 5.2)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bs
	# Bottom sits at ground + 0.85m so flat road/terrain never triggers a false block,
	# while walls, buildings, pillars, dividers, and society gates DO block!
	q.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(wpos.x, wpos.y + 1.55, wpos.z))
	q.collision_mask = 1
	if player_car:
		q.exclude = [player_car.get_rid()]
	var hits := space.intersect_shape(q, 4)
	for hit in hits:
		var col: Object = hit.get("collider", null)
		if col == terrain:
			continue
		return false
	return true


func _recover_to_nearest_road() -> void:
	if not player_car:
		return
	if interior_streamer and bool(interior_streamer.get("is_inside")):
		interior_streamer.exit_building(player_walker)
	if on_foot:
		enter_vehicle()

	if current_map_id == "manhattan" and manhattan_city:
		var cp := player_car.global_position
		var best_p: Vector3 = manhattan_city.spawn_pos
		var best_yaw: float = manhattan_city.spawn_yaw
		var best_d := 1e12
		# Find closest clear straight Manhattan avenue or cross-street lane!
		for ax in manhattan_city.avenue_xs:
			var cz := clampf(cp.z, -manhattan_city.half_z + 24.0, manhattan_city.half_z - 24.0)
			for loff in [0.0, 3.0, -3.0]:
				var cand := Vector3(float(ax) + loff, 0.0, cz)
				if _is_clear_for_car(cand, 0.0) and cp.distance_squared_to(cand) < best_d:
					best_d = cp.distance_squared_to(cand); best_p = cand; best_yaw = 0.0
		for sz in manhattan_city.street_zs:
			var cx := clampf(cp.x, -manhattan_city.half_x + 24.0, manhattan_city.half_x - 24.0)
			for loff in [0.0, 2.6, -2.6]:
				var cand2 := Vector3(cx, 0.0, float(sz) + loff)
				if _is_clear_for_car(cand2, PI * 0.5) and cp.distance_squared_to(cand2) < best_d:
					best_d = cp.distance_squared_to(cand2); best_p = cand2; best_yaw = PI * 0.5
		player_car.global_position = Vector3(best_p.x, 0.90, best_p.z)
		player_car.rotation = Vector3(0.0, best_yaw, 0.0)
		player_car.linear_velocity = Vector3.ZERO
		player_car.angular_velocity = Vector3.ZERO
		player_car.is_parked = false
		player_car._exit_handbrake = false
		player_car._park_anchor_set = false
		if hud and hud.has_method("show_toast"):
			hud.show_toast("Recovered to clear New York avenue", 2.0)
		return

	var cur_p := player_car.global_position
	var cands: Array[Dictionary] = []

	# 1. Gather real OSM city road points first, then highway points (skipping society compound interior)
	var sources: Array = []
	if city_district and city_district.has_method("get_road_waypoints"):
		var osm_pts: Array = city_district.get_road_waypoints()
		if osm_pts.size() >= 2:
			sources.append(osm_pts)
	if main_road.size() >= 2:
		sources.append(main_road)

	var soc_c := Vector2(-99999.0, -99999.0)
	var soc_has := false
	if city_district and is_instance_valid(city_district.society):
		var sc: Vector3 = city_district.society.society_center
		soc_c = Vector2(sc.x, sc.z)
		soc_has = true

	for src in sources:
		for i in range(src.size()):
			var p0: Vector3 = src[i]
			if absf(p0.x) > 432.0 or absf(p0.z) > 432.0:
				continue
			if soc_has and Vector2(p0.x, p0.z).distance_to(soc_c) < 76.0:
				continue
			var p1: Vector3 = src[mini(src.size() - 1, i + 1)] if i + 1 < src.size() else src[maxi(0, i - 1)]
			var dir := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
			if dir.length_squared() < 0.01:
				dir = Vector3.FORWARD
			else:
				dir = dir.normalized()
			var yaw := atan2(dir.x, dir.z)
			cands.append({"pos": p0, "dir": dir, "yaw": yaw, "dist": cur_p.distance_squared_to(p0)})

	cands.sort_custom(func(a, b): return float(a.dist) < float(b.dist))

	var chosen_pos := Vector3.ZERO
	var chosen_yaw := 0.0
	var found := false
	var checks := 0
	for cand in cands:
		if checks >= 36:
			break
		checks += 1
		var base_p: Vector3 = cand.pos
		var dir: Vector3 = cand.dir
		var yaw: float = float(cand.yaw)
		var side := dir.cross(Vector3.UP).normalized()
		# Try lane offsets (center, right lane, left lane) so dividers/pillars never trap the car
		for lane_off in [0.0, 2.8, -2.8]:
			var tp: Vector3 = base_p + side * float(lane_off)
			var th: float = float(terrain.data.get_height(tp)) if (terrain and terrain.data) else tp.y
			if is_nan(th):
				th = tp.y
			var test_w := Vector3(tp.x, th, tp.z)
			if _is_clear_for_car(test_w, yaw):
				chosen_pos = test_w
				chosen_yaw = yaw
				found = true
				break
		if found:
			break

	if not found:
		# Guaranteed-open fallback: wide avenue directly outside Suncrest Residency main gate
		if city_district and city_district.home_spawn_pos != Vector3.ZERO:
			var hp: Vector3 = city_district.home_spawn_pos
			var hh: float = float(terrain.data.get_height(hp)) if (terrain and terrain.data) else hp.y
			if is_nan(hh):
				hh = hp.y
			chosen_pos = Vector3(hp.x, hh, hp.z)
			chosen_yaw = float(city_district.home_spawn_yaw)
		else:
			warp_downtown()
			return

	if terrain:
		terrain.set_collision_target(player_car)
	player_car.global_position = Vector3(chosen_pos.x, chosen_pos.y + 0.90, chosen_pos.z)
	player_car.rotation = Vector3(0.0, chosen_yaw, 0.0)
	player_car.linear_velocity = Vector3.ZERO
	player_car.angular_velocity = Vector3.ZERO
	player_car.is_parked = false
	player_car._exit_handbrake = false
	player_car._park_anchor_set = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Recovered to clear road" if found else "Recovered to Main Gate", 2.0)


func start_summit_climb() -> void:
	if on_foot:
		enter_vehicle()
	_place_car_on_road(player_car, 2)
	race_active = true
	next_cp_idx = 0
	race_timer = 0.0
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Highway Sprint started", 2.8)


func warp_mid() -> void:
	if on_foot:
		enter_vehicle()
	_place_car_on_road(player_car, main_road.size() / 2)
	race_active = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Midtown Boulevard", 2.4)


func warp_summit() -> void:
	if on_foot:
		enter_vehicle()
	_place_car_on_road(player_car, maxi(0, main_road.size() - 8))
	race_active = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("East Ridge Parkway", 2.4)


func warp_downtown() -> void:
	if current_map_id == "manhattan" or current_map_id == "tokyo_shibuya":
		respawn_current_map()
		if hud and hud.has_method("show_toast"):
			hud.show_toast("New York — Press E at any glowing door!" if current_map_id == "manhattan" else "Shibuya Scramble", 3.0)
		return
	if on_foot:
		enter_vehicle()
	if not player_car:
		return
	if city_district and city_district.home_spawn_pos != Vector3.ZERO:
		var hp: Vector3 = city_district.home_spawn_pos
		var hh: float = terrain.data.get_height(hp) if terrain and terrain.data else hp.y
		if is_nan(hh):
			hh = hp.y
		if terrain:
			terrain.set_collision_target(player_car)
		player_car.global_position = Vector3(hp.x, hh + 0.85, hp.z)
		player_car.rotation = Vector3(0.0, city_district.home_spawn_yaw, 0.0)
		player_car.linear_velocity = Vector3.ZERO
		player_car.angular_velocity = Vector3.ZERO
	elif main_road.size() >= 10:
		_place_car_on_road(player_car, 8)
	else:
		var p := Vector3(280.0, 33.5, 318.0)
		var h: float = float(terrain.data.get_height(p)) if terrain and terrain.data else 33.5
		if is_nan(h): h = 33.5
		terrain.set_collision_target(player_car)
		player_car.global_position = Vector3(p.x, h + 0.85, p.z)
		player_car.rotation = Vector3(0.0, -PI * 0.5, 0.0)
		player_car.linear_velocity = Vector3.ZERO
		player_car.angular_velocity = Vector3.ZERO
	race_active = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Suncrest Residency — Press E to step out", 3.4)


func exit_vehicle() -> void:
	if on_foot or not player_car or not player_walker:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _veh_toggle_msec < 320:
		return
	_veh_toggle_msec = now_ms
	var side := player_car.global_transform.basis.x
	side.y = 0.0
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var candidate := player_car.global_position + side * 2.05
	var gh: float = float(terrain.data.get_height(candidate)) if terrain and terrain.data else candidate.y
	if not is_nan(gh):
		candidate.y = maxf(candidate.y, gh + 0.15)
	player_car.linear_velocity *= 0.18
	player_car.angular_velocity = Vector3.ZERO
	player_car.set_driver_active(false)
	player_walker.set_active(true, candidate, player_car.rotation.y)
	on_foot = true
	if hud and hud.has_method("show_toast"):
		hud.show_toast("On foot — Approach items and press E", 2.4)


func ride_society_elevator(t_idx: int, floor_num: int, smooth_ride: bool = false) -> void:
	if not city_district or not is_instance_valid(city_district.society) or not player_walker:
		return
	var res: Dictionary = city_district.society.ride_elevator_to(t_idx, floor_num, smooth_ride)
	if res.is_empty():
		return
	if not on_foot:
		exit_vehicle()
	if bool(res.get("riding", false)):
		if hud and hud.has_method("show_toast"):
			hud.show_toast(str(res.label), 2.5)
		return
	player_walker.global_position = res.pos
	player_walker._yaw = float(res.yaw)
	player_walker.velocity = Vector3.ZERO
	if hud and hud.has_method("show_toast"):
		hud.show_toast("ELEVATOR ARRIVED: %s" % str(res.label), 3.2)


func enter_vehicle() -> void:
	if not on_foot or not player_car or not player_walker:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _veh_toggle_msec < 320:
		return
	_veh_toggle_msec = now_ms
	player_walker.set_active(false)
	player_car.set_driver_active(true)
	on_foot = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("DRIVING: %s" % AlpineCar.CAR_SPECS[player_car.car_idx].name, 2.0)


func commandeer_traffic_car(rv: Node) -> void:
	if not (rv is RivalCar) or not player_car:
		enter_vehicle()
		return
	var rc := rv as RivalCar
	var pos := rc.global_position
	var rot := rc.rotation
	var spec_i := rc.get_car_spec_idx()
	var col := rc.paint_color
	rc.visible = false
	rc.global_position = Vector3(pos.x, pos.y - 40.0, pos.z)
	player_walker.set_active(false)
	player_car.apply_car_preset(spec_i)
	player_car.apply_paint_color(col)
	player_car.global_position = Vector3(pos.x, pos.y + 0.35, pos.z)
	player_car.rotation = rot
	player_car.linear_velocity = Vector3.ZERO
	player_car.angular_velocity = Vector3.ZERO
	player_car.set_driver_active(true)
	on_foot = false
	if hud and hud.has_method("show_toast"):
		hud.show_toast("DRIVING STREET CAR: %s" % AlpineCar.CAR_SPECS[spec_i].name, 2.4)


func apply_live_osm_world(city_label: String, osm: Dictionary, elevs: Array, egrid: int) -> void:
	# Rebuilds Terrain3D center regions ([-256..256]) + streets + buildings + NPCs live with ZERO API key!
	if terrain and terrain.data and elevs.size() == egrid * egrid:
		var roads: Array = osm.get("roads", [])
		for rx_reg in [-1, 0]:
			for rz_reg in [-1, 0]:
				var ox := float(rx_reg) * 256.0
				var oz := float(rz_reg) * 256.0
				var hm := Image.create_empty(256, 256, false, Image.FORMAT_RF)
				var cm := Image.create_empty(256, 256, false, Image.FORMAT_RF)
				for pz in 256:
					var wz := oz + float(pz) + 0.5
					var v := clampf((wz + 512.0) / 1024.0, 0.0, 1.0) * float(egrid - 1)
					var gz0 := mini(egrid - 2, int(floor(v))); var fv := v - float(gz0)
					for px in 256:
						var wx := ox + float(px) + 0.5
						var u := clampf((wx + 512.0) / 1024.0, 0.0, 1.0) * float(egrid - 1)
						var gx0 := mini(egrid - 2, int(floor(u))); var fu := u - float(gx0)
						var h := lerpf(lerpf(float(elevs[gz0 * egrid + gx0]), float(elevs[gz0 * egrid + gx0 + 1]), fu), lerpf(float(elevs[(gz0 + 1) * egrid + gx0]), float(elevs[(gz0 + 1) * egrid + gx0 + 1]), fu), fv)
						hm.set_pixel(px, pz, Color(h, 0.0, 0.0, 1.0))
						cm.set_pixel(px, pz, Color(0.0, 0.0, 0.0, 1.0))
				terrain.data.import_images([hm, cm, null], Vector3(ox, 0.0, oz), 0.0, 1.0)

		# Rasterize main road polyline into main_road & reload city
		var new_main := []
		for r in roads:
			if str(r.get("type", "")) in ["tertiary", "secondary", "primary", "residential"]:
				var pts: Array = r.get("pts", [])
				if pts.size() > new_main.size():
					new_main.clear()
					for pt in pts:
						var p3 := Vector3(float(pt[0]), 0.0, float(pt[1]))
						var h: float = float(terrain.data.get_height(p3))
						p3.y = 34.0 if is_nan(h) else h
						new_main.append(p3)
		if new_main.size() >= 2:
			main_road = new_main

	if city_district:
		city_district.populate_from_osm_dict(city_label, osm, terrain)
		if is_instance_valid(city_district.society):
			_carve_society_basement(city_district.society.society_center, float(city_district.society.society_yaw), float(city_district.society.basement_world_y) - 0.55)
	if npc_manager and city_district:
		npc_manager.populate_pedestrians(city_district.get_sidewalk_waypoints(), terrain, 18)
		if is_instance_valid(city_district.society):
			var soc2 = city_district.society
			npc_manager.populate_society_walkers_and_kids(soc2.footpath_waypoints, soc2.park_play_waypoints, soc2.podium_world_y)
	_rebuild_road_props()
	warp_downtown()


func flip_custom() -> void:
	if player_car:
		player_car.toggle_custom_car_facing()


func get_surface_at(pos: Vector3) -> String:
	if _nearest_road_dist(pos.x, pos.z) <= 6.8:
		return "TARMAC"
	return "CITY"


func _process(delta: float) -> void:
	var active_actor: Node3D = player_walker if (on_foot and player_walker) else player_car
	if active_actor:
		var in_interior: bool = (interior_streamer != null and bool(interior_streamer.get("is_inside")))
		if not in_interior:
			if current_map_id == "manhattan" and manhattan_city:
				if absf(active_actor.global_position.x) > manhattan_city.half_x - 3.0 or absf(active_actor.global_position.z) > manhattan_city.half_z - 3.0 or active_actor.global_position.y < -10.0:
					respawn_current_map()
					if hud and hud.has_method("show_toast"):
						hud.show_toast("Returned inside New York boundary.", 2.0)
			elif current_map_id != "suncrest":
				if absf(active_actor.global_position.x) > 218.0 or absf(active_actor.global_position.z) > 218.0 or active_actor.global_position.y < 120.0:
					respawn_current_map()
					if hud and hud.has_method("show_toast"):
						hud.show_toast("Returned inside map boundary.", 2.0)
		if _sun_shafts and _sun_shafts.visible:
			_sun_shafts.global_position = Vector3(active_actor.global_position.x, active_actor.global_position.y, active_actor.global_position.z)
		if _ambient_petals and _ambient_petals.visible:
			_ambient_petals.global_position = active_actor.global_position + Vector3(0.0, 6.5, 0.0)
		if current_map_id == "manhattan" and manhattan_city and not in_interior:
			manhattan_city.update_viewer_pos(active_actor.global_position, delta)
		if not in_interior and npc_manager and npc_manager.has_method("update_pedestrians"):
			var car_p := player_car.global_position if player_car else active_actor.global_position
			var car_v := player_car.linear_velocity if player_car else Vector3.ZERO
			var w_p := player_walker.global_position if player_walker else Vector3.ZERO
			var w_v := player_walker.velocity if player_walker else Vector3.ZERO
			npc_manager.update_pedestrians(active_actor.global_position, car_p, delta, car_v, w_p, w_v, on_foot)

	if current_map_id == "suncrest":
		for c in _coins:
			if not bool(c.collected) and is_instance_valid(c.node):
				c.node.rotate_y(delta * 2.2)
				if player_car and player_car.global_position.distance_to(c.pos) < 4.5:
					c.collected = true
					c.node.queue_free()
					coins_collected += 1
					player_car.total_score += 500
					player_car.nitro = 100.0
					if hud and hud.has_method("show_toast"):
						hud.show_toast("BONUS COIN %d/12! +500 PTS & FULL NITRO!" % coins_collected, 2.5)

		if race_active and player_car and next_cp_idx < checkpoints.size():
			race_timer += delta
			if player_car.global_position.distance_to(checkpoints[next_cp_idx]) < 13.5:
				if vfx_manager and vfx_manager.has_method("spawn_checkpoint_flare"):
					vfx_manager.spawn_checkpoint_flare(checkpoints[next_cp_idx] + Vector3(0, 3.0, 0))
				next_cp_idx += 1
				if next_cp_idx >= checkpoints.size():
					race_active = false
					best_summit_time = minf(best_summit_time, race_timer)
					player_car.total_score += 3000
					if hud and hud.has_method("show_toast"):
						hud.show_toast("Sprint finished in %.1fs (+3,000 pts)" % race_timer, 4.2)
				elif hud and hud.has_method("show_toast"):
					hud.show_toast("CHECKPOINT %d/%d  (%.1fs)" % [next_cp_idx, checkpoints.size(), race_timer], 2.0)
