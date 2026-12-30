extends Node3D
class_name InteriorStreamer

# Ultra-Functional Multi-Floor Interior Streamer for EVERY building door in Manhattan!
# Isolates the active interior cleanly at Y = 280m (zero collision/Z-fighting with exterior towers).
# Every entered building gets:
#   - Floor 0: Grand Marble Lobby (Glass street exit [E], concierge desk, twin-door Elevator [E], wide Stairwell [E])
#   - Floors 1 .. N-1 (matching exact building height!): Spacious Hallway + FULL Furnished Unit:
#       * Living Room (functional Sofa [E] sit + live 4-channel Smart TV)
#       * Bedroom (king bed [E] horizontal sleep animation, pillows, duvet, wardrobe, lamp)
#       * Kitchen (granite L-counter, fridge [E] snack/heal, gas stove + kettle + live STEAM particles [E] masala chai!)
#       * Washroom (tiled walls, backlit mirror sink, toilet, glass walk-in RAIN SHOWER with falling water spray [E]!)
#       * Sliding Glass Balcony Door ([E] slides open onto skyline balcony!)
#   - Floor N: Open-Air Midtown Roof Terrace (helipad H, lounge benches [E], parapet & city sky view!)

const INTERIOR_ORIGIN := Vector3(0.0, 280.0, 0.0)

var is_inside: bool = false
var current_building: Dictionary = {}
var current_floor: int = 0
var total_floors: int = 6
var return_pos: Vector3 = Vector3.ZERO
var return_yaw: float = 0.0

var _room_root: Node3D = null
var _sb: StaticBody3D = null
var _interactables: Array[Dictionary] = []
var _tv_mat: ShaderMaterial = null
var _shower_fx: Node3D = null
var _tea_fx: Node3D = null
var _balcony_door: MeshInstance3D = null
var _balcony_col: CollisionShape3D = null
var _balcony_open: bool = false
var _balcony_t: float = 0.0
var _floor_lbl: Label3D = null
var _b_w: float = 18.0
var _b_d: float = 16.0
var _seed_val: int = 0


func _ready() -> void:
	add_to_group("interior_streamer")
	visible = false


func _load_mm_pbr(name: String, fallback_col: Color, rough: float, met: float = 0.0, uv_scale: Vector3 = Vector3(1, 1, 1)) -> Material:
	var tres_p := "res://assets/materials/mm/%s.tres" % name
	if ResourceLoader.exists(tres_p):
		var res := load(tres_p)
		if res is StandardMaterial3D:
			var dup := (res as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.uv1_scale = uv_scale
			return dup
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


func _glass(col: Color = Color(0.55, 0.78, 0.94, 0.36)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = 0.06; m.metallic = 0.25
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_tv_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform float power = 1.0;
uniform float channel = 0.0;
void fragment() {
	if (power < 0.5) {
		ALBEDO = vec3(0.03, 0.04, 0.06);
	} else {
		float ch = floor(channel + 0.5);
		vec3 col = vec3(0.10, 0.25, 0.48);
		if (ch < 0.5) {
			float bar = sin(UV.x * 16.0 + TIME * 2.5) * 0.5 + 0.5;
			col = mix(vec3(0.08, 0.18, 0.44), vec3(0.95, 0.32, 0.22), step(0.84, UV.y)) + vec3(0.20, 0.52, 0.88) * bar * 0.45;
		} else if (ch < 1.5) {
			float w = sin(UV.x * 12.0 - TIME * 3.0) * cos(UV.y * 8.0 + TIME * 1.4);
			col = mix(vec3(0.12, 0.58, 0.30), vec3(0.98, 0.82, 0.22), smoothstep(-0.2, 0.6, w));
		} else if (ch < 2.5) {
			col = mix(vec3(0.16, 0.10, 0.28), vec3(0.96, 0.44, 0.16), smoothstep(0.0, 1.0, UV.y + sin(TIME + UV.x * 5.0) * 0.1));
		} else {
			float g = 0.5 + 0.5 * sin(TIME * 4.0 + UV.x * 18.0);
			col = mix(vec3(0.06, 0.42, 0.66), vec3(0.32, 0.94, 0.88), g * UV.y);
		}
		ALBEDO = col;
	}
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	return m


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, collide: bool = true, yaw: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide and _sb:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs; cs.position = pos; cs.rotation.y = yaw
		_sb.add_child(cs)
	return mi


func _label(parent: Node3D, pos: Vector3, txt: String, col: Color = Color(0.96, 0.98, 1.0), sz: int = 24, yaw: float = 0.0) -> Label3D:
	var l := Label3D.new(); l.text = txt; l.font_size = sz; l.pixel_size = 0.0068
	l.modulate = col; l.outline_size = 5; l.position = pos; l.rotation.y = yaw
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(l)
	return l


func enter_building(bldg: Dictionary, walker: Node3D) -> void:
	if not walker:
		return
	current_building = bldg
	total_floors = clampi(int(bldg.get("floors", 6)), 2, 24)
	_b_w = clampf(float(bldg.get("w", 18.0)), 17.0, 22.0)
	_b_d = clampf(float(bldg.get("d", 16.0)), 15.0, 18.0)
	_seed_val = absi(hash(str(bldg.get("id", "bldg"))))
	var dpos: Vector3 = bldg.get("door_pos", Vector3.ZERO)
	var dyaw := float(bldg.get("door_yaw", 0.0))
	var out_fwd := Vector3(sin(dyaw), 0.0, cos(dyaw))
	return_pos = dpos + out_fwd * 2.6 + Vector3(0.0, 0.12, 0.0)
	return_yaw = dyaw
	is_inside = true
	visible = true
	current_floor = 0
	_build_floor(0)
	walker.global_position = INTERIOR_ORIGIN + Vector3(0.0, 0.22, _b_d * 0.5 - 2.6)
	walker._yaw = 0.0
	walker.velocity = Vector3.ZERO
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Entered %s (%d Floors) — Lobby" % [str(bldg.get("name", "Building")), total_floors], 2.8)


func exit_building(walker: Node3D) -> void:
	is_inside = false
	visible = false
	_clear_room()
	if walker:
		walker.global_position = return_pos
		walker._yaw = return_yaw
		walker.velocity = Vector3.ZERO
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Exited to New York", 2.0)


func go_to_floor(floor_num: int, walker: Node3D) -> void:
	var tgt := clampi(floor_num, 0, total_floors)
	current_floor = tgt
	_build_floor(tgt)
	if walker:
		# Place walker right outside the Elevator landing inside the new floor!
		walker.global_position = INTERIOR_ORIGIN + Vector3(-_b_w * 0.5 + 3.2, 0.22, _b_d * 0.5 - 3.6)
		walker._yaw = -PI * 0.5
		walker.velocity = Vector3.ZERO
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("%s  ·  %s" % [str(current_building.get("name", "Building")), _floor_name(tgt)], 2.4)


func _floor_name(fl: int) -> String:
	if fl <= 0:
		return "Lobby (G)"
	if fl >= total_floors:
		return "Roof Terrace (%dF)" % total_floors
	return "Floor %d — Unit %d01" % [fl, fl]


func _clear_room() -> void:
	if is_instance_valid(_room_root):
		_room_root.queue_free()
		_room_root = null
	_sb = null
	_interactables.clear()
	_shower_fx = null
	_tea_fx = null
	_balcony_door = null
	_balcony_col = null
	_balcony_open = false
	_balcony_t = 0.0
	_tv_mat = null
	_floor_lbl = null


func _build_floor(fl: int) -> void:
	_clear_room()
	_room_root = Node3D.new()
	_room_root.position = INTERIOR_ORIGIN
	add_child(_room_root)
	_sb = StaticBody3D.new()
	_sb.collision_layer = 1; _sb.collision_mask = 3
	_room_root.add_child(_sb)

	var W := _b_w
	var D := _b_d
	var H := 3.6

	# Subtle warm palette variations per building so every tower feels unique!
	var wall_pal := [Color(0.92, 0.90, 0.86), Color(0.86, 0.88, 0.91), Color(0.93, 0.89, 0.84), Color(0.88, 0.90, 0.87)]
	var accent_pal := [Color(0.18, 0.34, 0.48), Color(0.46, 0.28, 0.18), Color(0.20, 0.40, 0.34), Color(0.32, 0.26, 0.40)]
	var m_wall := _load_mm_pbr("interior_wall", wall_pal[_seed_val % wall_pal.size()], 0.86, 0.0, Vector3(4.0, 2.0, 1.0))
	var m_accent := _std(accent_pal[(_seed_val >> 2) % accent_pal.size()], 0.68)
	var m_marble := _load_mm_pbr("lobby_marble", Color(0.66, 0.63, 0.58), 0.28, 0.12, Vector3(5.0, 5.0, 1.0))
	var m_wood := _load_mm_pbr("apt_hardwood", Color(0.62, 0.44, 0.26), 0.54, 0.0, Vector3(5.0, 5.0, 1.0))
	var m_dark_w := _load_mm_pbr("apt_hardwood", Color(0.32, 0.21, 0.12), 0.58, 0.0, Vector3(2.0, 2.0, 1.0))
	var m_ceil := _std(Color(0.84, 0.83, 0.81), 0.92)
	var m_led := _std(Color(1.0, 0.95, 0.84), 0.1, 0.0, Color(1.0, 0.94, 0.80), 1.6)
	var m_steel := _load_mm_pbr("elevator_metal", Color(0.68, 0.71, 0.75), 0.26, 0.84, Vector3(2.0, 2.0, 1.0))
	var m_tile := _load_mm_pbr("washroom_tile", Color(0.76, 0.84, 0.88), 0.26, 0.06, Vector3(4.0, 4.0, 1.0))
	var m_glass := _glass()

	# Warm balanced architectural fill light (no blown-out highlights!)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, H - 0.55, 0.0)
	light.omni_range = maxf(W, D) * 1.35
	light.light_energy = 0.82
	light.light_color = Color(1.0, 0.95, 0.86)
	light.shadow_enabled = false
	_room_root.add_child(light)

	if fl == total_floors:
		_build_roof_terrace(W, D, m_marble, m_accent, m_steel, m_wood, m_glass, m_led)
		return

	# Solid Floor & Ceiling Slabs
	_box(_room_root, Vector3(0.0, -0.15, 0.0), Vector3(W + 0.6, 0.3, D + 0.6), m_marble if fl == 0 else m_wood)
	_box(_room_root, Vector3(0.0, H + 0.12, 0.0), Vector3(W + 0.6, 0.24, D + 0.6), m_ceil)
	# Overhead warm LED panel strips
	for lx in [-W * 0.24, W * 0.24]:
		for lz in [-D * 0.22, D * 0.22]:
			_box(_room_root, Vector3(lx, H - 0.03, lz), Vector3(1.8, 0.06, 0.45), m_led, false)

	# Perimeter walls (West, East, North, South)
	_box(_room_root, Vector3(-W * 0.5, H * 0.5, 0.0), Vector3(0.28, H, D), m_wall)
	_box(_room_root, Vector3( W * 0.5, H * 0.5, 0.0), Vector3(0.28, H, D), m_wall)
	_box(_room_root, Vector3(0.0, H * 0.5, D * 0.5), Vector3(W, H, 0.28), m_wall)

	# Twin-Door Stainless Elevator mounted on the West wall near the South landing (ALWAYS easy to spot!)
	var elev_p := Vector3(-W * 0.5 + 0.36, 0.0, D * 0.5 - 3.6)
	_box(_room_root, elev_p + Vector3(0.0, 1.35, 0.0), Vector3(0.26, 2.7, 2.3), _std(Color(0.16, 0.18, 0.22), 0.3, 0.7), false)
	_box(_room_root, elev_p + Vector3(0.08, 1.25, -0.52), Vector3(0.08, 2.4, 0.96), m_steel, false)
	_box(_room_root, elev_p + Vector3(0.08, 1.25,  0.52), Vector3(0.08, 2.4, 0.96), m_steel, false)
	_box(_room_root, elev_p + Vector3(0.14, 2.86, 0.0), Vector3(0.12, 0.24, 1.3), _std(Color(0.08, 0.12, 0.16), 0.2, 0.0, Color(0.24, 0.84, 1.0), 1.6), false)
	_floor_lbl = _label(_room_root, elev_p + Vector3(0.4, 3.05, 0.0), "ELEVATOR — %s\n[E] Select Floor (G–%dF)" % [_floor_name(fl), total_floors], Color(0.45, 0.90, 1.0), 22, PI * 0.5)
	_interactables.append({
		"kind": "elevator",
		"pos": INTERIOR_ORIGIN + elev_p + Vector3(1.4, 0.0, 0.0),
		"prompt": "[E] Elevator Panel — Choose Floor (G–%dF)" % total_floors,
	})

	# Wide Marble Stairwell Portal on the South-East wall (seamless walk up/down floors!)
	var stair_p := Vector3(W * 0.5 - 2.6, 0.0, D * 0.5 - 0.35)
	_box(_room_root, stair_p + Vector3(0.0, 1.3, 0.0), Vector3(2.4, 2.6, 0.22), m_dark_w, false)
	_box(_room_root, stair_p + Vector3(0.0, 2.75, -0.18), Vector3(2.2, 0.14, 0.12), _std(Color(0.22, 0.92, 0.52), 0.2, 0.0, Color(0.22, 0.92, 0.52), 1.5), false)
	if fl < total_floors:
		_label(_room_root, stair_p + Vector3(0.0, 2.95, -0.55), "STAIRS UP → %s\n[E] Go Up Floor" % _floor_name(fl + 1), Color(0.54, 1.0, 0.68), 20, PI)
		_interactables.append({
			"kind": "stairs",
			"target_floor": fl + 1,
			"pos": INTERIOR_ORIGIN + stair_p + Vector3(0.0, 0.0, -1.4),
			"prompt": "[E] Climb Stairs → %s" % _floor_name(fl + 1),
		})
	if fl > 0:
		var sd_p := Vector3(W * 0.5 - 5.6, 0.0, D * 0.5 - 0.35)
		_box(_room_root, sd_p + Vector3(0.0, 1.3, 0.0), Vector3(2.0, 2.6, 0.22), m_dark_w, false)
		_label(_room_root, sd_p + Vector3(0.0, 2.95, -0.55), "STAIRS DOWN → %s\n[E] Go Down" % _floor_name(fl - 1), Color(1.0, 0.84, 0.42), 20, PI)
		_interactables.append({
			"kind": "stairs",
			"target_floor": fl - 1,
			"pos": INTERIOR_ORIGIN + sd_p + Vector3(0.0, 0.0, -1.4),
			"prompt": "[E] Go Down Stairs → %s" % _floor_name(fl - 1),
		})

	if fl == 0:
		_build_lobby(W, D, H, m_wall, m_accent, m_marble, m_wood, m_dark_w, m_steel, m_glass, m_led)
	else:
		_build_apartment_floor(fl, W, D, H, m_wall, m_accent, m_wood, m_dark_w, m_steel, m_tile, m_glass, m_led)


func _build_lobby(W: float, D: float, H: float, _m_wall: Material, m_accent: Material, m_marble: Material, m_wood: Material, m_dark_w: Material, m_steel: Material, m_glass: Material, m_led: Material) -> void:
	# North feature wall + street entrance glass doors!
	_box(_room_root, Vector3(0.0, H * 0.5, -D * 0.5), Vector3(W, H, 0.28), m_accent)
	# Glass street exit doorway on South center
	var exit_p := Vector3(0.0, 0.0, D * 0.5 - 0.3)
	_box(_room_root, exit_p + Vector3(0.0, 1.4, 0.0), Vector3(3.4, 2.8, 0.14), m_glass, false)
	_box(_room_root, exit_p + Vector3(-1.75, 1.4, 0.0), Vector3(0.18, 2.85, 0.26), m_steel, false)
	_box(_room_root, exit_p + Vector3( 1.75, 1.4, 0.0), Vector3(0.18, 2.85, 0.26), m_steel, false)
	_box(_room_root, exit_p + Vector3(0.0, 2.88, -0.15), Vector3(3.6, 0.14, 0.14), _std(Color(0.26, 0.88, 1.0), 0.2, 0.0, Color(0.26, 0.88, 1.0), 1.8), false)
	_label(_room_root, exit_p + Vector3(0.0, 3.15, -0.6), "STREET EXIT\n[E] Return to New York", Color(0.45, 0.96, 1.0), 22, PI)
	_interactables.append({
		"kind": "exit",
		"pos": INTERIOR_ORIGIN + exit_p + Vector3(0.0, 0.0, -1.6),
		"prompt": "[E] Exit to New York Street",
	})

	# Grand Reception Concierge Desk in the center-north!
	_box(_room_root, Vector3(0.0, 0.56, -D * 0.5 + 3.4), Vector3(5.6, 1.12, 1.2), m_dark_w)
	_box(_room_root, Vector3(0.0, 1.15, -D * 0.5 + 3.4), Vector3(5.8, 0.09, 1.35), m_marble, false)
	_box(_room_root, Vector3(0.0, 1.35, -D * 0.5 + 3.2), Vector3(1.1, 0.36, 0.08), _std(Color(0.12, 0.20, 0.32), 0.2, 0.4, Color(0.28, 0.72, 1.0), 1.0), false)
	_label(_room_root, Vector3(0.0, 2.35, -D * 0.5 + 0.5), "%s\n%d FLOORS  ·  RESIDENCES & SUITES" % [str(current_building.get("name", "MIDTOWN TOWER")).to_upper(), total_floors], Color(1.0, 0.92, 0.72), 28)

	# Lobby lounge sofas flanking the hall!
	for sx in [-W * 0.28, W * 0.28]:
		_box(_room_root, Vector3(sx, 0.26, -0.6), Vector3(3.0, 0.52, 1.1), m_wood)
		_box(_room_root, Vector3(sx, 0.62, -1.02), Vector3(3.0, 0.56, 0.24), _std(Color(0.24, 0.28, 0.34), 0.85))
		_interactables.append({
			"kind": "sofa",
			"seat_pos": INTERIOR_ORIGIN + Vector3(sx, 0.56, -0.52),
			"seat_yaw": 0.0,
			"tv_mat": null,
			"pos": INTERIOR_ORIGIN + Vector3(sx, 0.0, 0.4),
			"prompt": "[E] Sit on Lobby Lounge Sofa",
		})
	# Corner potted decorative plants
	for px in [-W * 0.42, W * 0.42]:
		_box(_room_root, Vector3(px, 0.35, -D * 0.5 + 1.4), Vector3(0.75, 0.7, 0.75), m_marble)
		var lf := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.72; sm.height = 1.45
		lf.mesh = sm; lf.material_override = _std(Color(0.18, 0.50, 0.22), 0.75); lf.position = Vector3(px, 1.35, -D * 0.5 + 1.4)
		_room_root.add_child(lf)
	# Overhead glowing lobby feature ring
	_box(_room_root, Vector3(0.0, H - 0.14, -D * 0.5 + 3.4), Vector3(5.8, 0.08, 1.4), m_led, false)


func _build_apartment_floor(fl: int, W: float, D: float, H: float, m_wall: Material, m_accent: Material, _m_wood: Material, m_dark_w: Material, m_steel: Material, m_tile: Material, m_glass: Material, m_led: Material) -> void:
	# North wall with wide sliding glass BALCONY door opening onto an exterior balcony!
	var b_door_w := 3.6
	var side_w := (W - b_door_w) * 0.5
	_box(_room_root, Vector3(-W * 0.5 + side_w * 0.5, H * 0.5, -D * 0.5), Vector3(side_w, H, 0.28), m_wall)
	_box(_room_root, Vector3( W * 0.5 - side_w * 0.5, H * 0.5, -D * 0.5), Vector3(side_w, H, 0.28), m_wall)
	_box(_room_root, Vector3(0.0, H - 0.45, -D * 0.5), Vector3(b_door_w, 0.9, 0.28), m_wall)
	# Exterior Balcony deck + glass railing looking out at Midtown sky!
	_box(_room_root, Vector3(0.0, -0.10, -D * 0.5 - 2.1), Vector3(W * 0.58, 0.2, 4.0), m_tile)
	_box(_room_root, Vector3(0.0, 0.65, -D * 0.5 - 4.0), Vector3(W * 0.58, 1.3, 0.12), m_glass)
	_box(_room_root, Vector3(-W * 0.29, 0.65, -D * 0.5 - 2.1), Vector3(0.12, 1.3, 4.0), m_glass)
	_box(_room_root, Vector3( W * 0.29, 0.65, -D * 0.5 - 2.1), Vector3(0.12, 1.3, 4.0), m_glass)
	# Slideable glass balcony door!
	_balcony_door = _box(_room_root, Vector3(0.0, 1.35, -D * 0.5), Vector3(b_door_w, 2.7, 0.10), m_glass, false)
	var bcs := CollisionShape3D.new(); var bbs := BoxShape3D.new(); bbs.size = Vector3(b_door_w, 2.7, 0.18)
	bcs.shape = bbs; bcs.position = Vector3(0.0, 1.35, -D * 0.5); _sb.add_child(bcs); _balcony_col = bcs
	_interactables.append({
		"kind": "balcony_door",
		"pos": INTERIOR_ORIGIN + Vector3(0.0, 0.0, -D * 0.5 + 1.4),
		"prompt": "[E] Slide Balcony Glass Door",
	})

	# === CLEAN OPEN ROOM ZONES (ZERO BLOCKING CENTER WALLS! Wide >= 2.8m walkways!) ===
	# Partition stub walls ONLY leaving giant open doorways to Bedroom (SW/W) and Washroom (SE/E)!
	# West Zone: BEDROOM | Center-North: LIVING ROOM | East-North: KITCHEN | East-South: WASHROOM
	_box(_room_root, Vector3(-W * 0.5 + 5.8, H * 0.5, -1.8), Vector3(0.22, H, 3.8), m_wall) # Bedroom divider stub (giant 3.2m opening south!)
	_box(_room_root, Vector3( W * 0.5 - 5.2, H * 0.5,  1.2), Vector3(0.22, H, 2.4), m_wall) # Washroom stub (giant 2.6m opening!)
	_box(_room_root, Vector3( W * 0.5 - 2.6, H * 0.5, -0.4), Vector3(5.2, H, 0.22), m_wall) # Kitchen/Washroom back divider

	# --- 1) LIVING ROOM (Center-North facing Balcony!) ---
	_tv_mat = _make_tv_mat()
	var tv_p := Vector3(-1.4, 1.65, -D * 0.5 + 0.30)
	_box(_room_root, tv_p + Vector3(-0.0, 0.0, -0.05), Vector3(3.1, 1.85, 0.12), _std(Color(0.07, 0.07, 0.08), 0.3, 0.5), false)
	var tv_scr := MeshInstance3D.new(); var tbm := BoxMesh.new(); tbm.size = Vector3(2.9, 1.65, 0.04)
	tv_scr.mesh = tbm; tv_scr.material_override = _tv_mat; tv_scr.position = tv_p + Vector3(0.0, 0.0, 0.03)
	_room_root.add_child(tv_scr)
	# Woven rug + coffee table + sectional sofa
	_box(_room_root, Vector3(-1.4, 0.02, -D * 0.5 + 3.2), Vector3(4.6, 0.04, 3.2), m_accent, false)
	_box(_room_root, Vector3(-1.4, 0.28, -D * 0.5 + 2.8), Vector3(1.8, 0.44, 0.95), m_dark_w)
	_box(_room_root, Vector3(-1.4, 0.26, -D * 0.5 + 4.35), Vector3(3.6, 0.50, 1.05), _std(Color(0.28, 0.31, 0.36), 0.85))
	_box(_room_root, Vector3(-1.4, 0.68, -D * 0.5 + 4.78), Vector3(3.6, 0.56, 0.24), _std(Color(0.24, 0.27, 0.32), 0.88))
	_interactables.append({
		"kind": "sofa",
		"seat_pos": INTERIOR_ORIGIN + Vector3(-1.4, 0.54, -D * 0.5 + 4.25),
		"seat_yaw": PI, # faces North TV!
		"tv_mat": _tv_mat,
		"pos": INTERIOR_ORIGIN + Vector3(-1.4, 0.0, -D * 0.5 + 3.5),
		"prompt": "[E] Sit on Sofa & Watch Live TV",
	})
	_label(_room_root, Vector3(-1.4, 2.85, -D * 0.5 + 0.5), "UNIT %d01 — LIVING ROOM" % fl, Color(0.95, 0.92, 0.86), 22)

	# --- 2) BEDROOM (West side — roomy, realistic King Bed with Headboard, Pillows & Folded Duvet!) ---
	var bed_p := Vector3(-W * 0.5 + 2.8, 0.0, -2.5)
	_box(_room_root, bed_p + Vector3(0.0, 0.26, 0.0), Vector3(2.4, 0.52, 2.7), m_dark_w) # frame
	_box(_room_root, bed_p + Vector3(0.0, 0.62, 0.0), Vector3(2.26, 0.26, 2.55), _std(Color(0.96, 0.95, 0.92), 0.86)) # mattress
	_box(_room_root, bed_p + Vector3(0.0, 0.77, 0.42), Vector3(2.28, 0.08, 1.66), m_accent, false) # duvet blanket
	_box(_room_root, bed_p + Vector3(0.0, 0.84, -1.24), Vector3(2.45, 1.18, 0.14), m_dark_w) # headboard
	for px in [-0.54, 0.54]:
		_box(_room_root, bed_p + Vector3(px, 0.82, -0.82), Vector3(0.76, 0.18, 0.48), _std(Color(0.98, 0.98, 0.99), 0.9), false) # pillows
	# Nightstand + glowing lamp + wardrobe closet
	_box(_room_root, bed_p + Vector3(1.65, 0.30, -0.85), Vector3(0.62, 0.60, 0.52), m_dark_w)
	_box(_room_root, bed_p + Vector3(1.65, 0.78, -0.85), Vector3(0.26, 0.32, 0.26), m_led, false)
	_box(_room_root, Vector3(-W * 0.5 + 0.55, 1.15, 0.9), Vector3(0.75, 2.3, 2.4), m_dark_w)
	_label(_room_root, bed_p + Vector3(0.0, 2.0, -0.6), "BEDROOM\n[E] Sleep on Bed", Color(0.84, 0.92, 1.0), 20)
	_interactables.append({
		"kind": "bed",
		"bed_pos": INTERIOR_ORIGIN + bed_p + Vector3(0.0, 0.74, 0.10),
		"bed_yaw": 0.0,
		"label": "Unit %d01 King Bed" % fl,
		"pos": INTERIOR_ORIGIN + bed_p + Vector3(0.0, 0.0, 0.8),
		"prompt": "[E] Lay Down & Sleep on Bed",
	})

	# --- 3) KITCHEN (East-North — Granite L-Counter, Fridge Snack, Stove + Kettle + LIVE STEAM!) ---
	var k_p := Vector3(W * 0.5 - 2.3, 0.0, -D * 0.5 + 1.4)
	var m_granite := _load_mm_pbr("kitchen_granite", Color(0.20, 0.22, 0.24), 0.26, 0.16, Vector3(3.0, 1.5, 1.0))
	_box(_room_root, k_p + Vector3(0.0, 0.45, 0.0), Vector3(4.0, 0.90, 1.05), m_dark_w)
	_box(_room_root, k_p + Vector3(0.0, 0.93, 0.0), Vector3(4.1, 0.08, 1.12), m_granite, false)
	_box(_room_root, k_p + Vector3(0.0, 2.25, -0.25), Vector3(4.0, 0.82, 0.48), m_accent, false) # upper cabinets
	# Stainless Refrigerator (Heals HP!)
	_box(_room_root, k_p + Vector3(-2.65, 1.05, 0.05), Vector3(0.95, 2.1, 0.92), m_steel)
	_interactables.append({
		"kind": "fridge",
		"pos": INTERIOR_ORIGIN + k_p + Vector3(-2.65, 0.0, 1.2),
		"prompt": "[E] Grab Cold Drink & Snack (+35 HP)",
	})
	# Gas Stove + Steel Kettle + Burner Flame + Rising Steam GPU Particles!
	var stove_p := k_p + Vector3(0.45, 0.98, 0.0)
	_box(_room_root, stove_p + Vector3(0.0, 0.02, 0.0), Vector3(1.1, 0.04, 0.78), _std(Color(0.08, 0.09, 0.10), 0.2, 0.8), false)
	var kettle := MeshInstance3D.new(); var km := CylinderMesh.new(); km.top_radius = 0.09; km.bottom_radius = 0.13; km.height = 0.20
	kettle.mesh = km; kettle.material_override = m_steel; kettle.position = stove_p + Vector3(0.0, 0.14, 0.0); _room_root.add_child(kettle)
	_tea_fx = Node3D.new(); _tea_fx.position = stove_p; _room_root.add_child(_tea_fx)
	var flame := MeshInstance3D.new(); flame.name = "BurnerFlame"; var fm := CylinderMesh.new(); fm.top_radius = 0.12; fm.bottom_radius = 0.15; fm.height = 0.04
	flame.mesh = fm; flame.material_override = _std(Color(0.24, 0.62, 1.0), 0.1, 0.0, Color(0.22, 0.65, 1.0), 4.0); flame.position = Vector3(0.0, 0.05, 0.0); flame.visible = false
	_tea_fx.add_child(flame)
	var steam := GPUParticles3D.new(); steam.amount = 28; steam.lifetime = 1.4; steam.emitting = false; steam.position = Vector3(0.0, 0.28, 0.0)
	var spm := ParticleProcessMaterial.new(); spm.direction = Vector3(0, 1, 0); spm.spread = 18.0; spm.initial_velocity_min = 0.5; spm.initial_velocity_max = 1.1; spm.gravity = Vector3(0, 0.2, 0); spm.color = Color(0.95, 0.96, 0.98, 0.55)
	steam.process_material = spm
	var s_mesh := SphereMesh.new(); s_mesh.radius = 0.06; s_mesh.height = 0.12; steam.draw_pass_1 = s_mesh
	steam.material_override = _std(Color(1.0, 1.0, 1.0, 0.45), 1.0)
	steam.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tea_fx.add_child(steam)
	_label(_room_root, k_p + Vector3(0.3, 1.85, 0.4), "KITCHEN\n[E] Boil Masala Tea", Color(1.0, 0.88, 0.64), 20)
	_interactables.append({
		"kind": "kitchen",
		"stove_pos": INTERIOR_ORIGIN + Vector3(stove_p.x, 0.0, stove_p.z + 0.55),
		"face_yaw": PI,
		"fx_node": _tea_fx,
		"pos": INTERIOR_ORIGIN + Vector3(stove_p.x, 0.0, stove_p.z + 1.25),
		"prompt": "[E] Boil Kettle & Sip Hot Masala Tea",
	})

	# --- 4) WASHROOM (East-South — Tiled floor/wall, Backlit Mirror Vanity, Toilet, GLASS RAIN SHOWER!) ---
	var br_p := Vector3(W * 0.5 - 2.3, 0.0, 1.9)
	_box(_room_root, br_p + Vector3(0.0, 0.03, 0.0), Vector3(4.5, 0.06, 4.2), m_tile, false)
	_box(_room_root, br_p + Vector3(1.5, 0.46, -1.6), Vector3(1.3, 0.92, 0.72), m_wall) # vanity
	_box(_room_root, br_p + Vector3(1.5, 1.65, -1.92), Vector3(1.1, 1.0, 0.06), m_led, false) # backlit mirror
	_box(_room_root, br_p + Vector3(1.4, 0.30, 0.6), Vector3(0.62, 0.58, 0.78), m_wall) # toilet
	# Walk-in glass Rain Shower stall + live falling water spray particles!
	var sh_p := br_p + Vector3(-1.1, 0.0, -0.7)
	_box(_room_root, sh_p + Vector3(0.0, 1.15, 0.82), Vector3(1.85, 2.3, 0.08), m_glass, false)
	_box(_room_root, sh_p + Vector3(0.0, 2.32, 0.0), Vector3(0.28, 0.06, 0.28), m_steel, false) # rain head
	_shower_fx = Node3D.new(); _shower_fx.position = sh_p; _room_root.add_child(_shower_fx)
	var puddle := MeshInstance3D.new(); puddle.name = "Puddle"; var pm := BoxMesh.new(); pm.size = Vector3(1.5, 0.03, 1.5)
	puddle.mesh = pm; puddle.material_override = _glass(Color(0.28, 0.72, 0.96, 0.45)); puddle.position = Vector3(0.0, 0.07, 0.0); puddle.visible = false
	_shower_fx.add_child(puddle)
	var spray := GPUParticles3D.new(); spray.amount = 46; spray.lifetime = 0.62; spray.emitting = false; spray.position = Vector3(0.0, 2.25, 0.0)
	var wpm := ParticleProcessMaterial.new(); wpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; wpm.emission_box_extents = Vector3(0.32, 0.02, 0.32)
	wpm.direction = Vector3(0, -1, 0); wpm.initial_velocity_min = 3.2; wpm.initial_velocity_max = 4.0; wpm.gravity = Vector3(0, -4.0, 0)
	spray.process_material = wpm
	var drop_m := BoxMesh.new(); drop_m.size = Vector3(0.025, 0.16, 0.025); spray.draw_pass_1 = drop_m
	spray.material_override = _glass(Color(0.68, 0.88, 1.0, 0.70))
	_shower_fx.add_child(spray)
	_label(_room_root, sh_p + Vector3(0.0, 2.55, 0.92), "SHOWER [E]", Color(0.56, 0.92, 1.0), 18, PI)
	_interactables.append({
		"kind": "shower",
		"shower_pos": INTERIOR_ORIGIN + sh_p + Vector3(0.0, 0.08, 0.0),
		"face_yaw": PI,
		"fx_node": _shower_fx,
		"pos": INTERIOR_ORIGIN + sh_p + Vector3(0.0, 0.0, 0.7),
		"prompt": "[E] Take Warm Rain Shower",
	})


func _build_roof_terrace(W: float, D: float, m_marble: Material, m_accent: Material, m_steel: Material, m_wood: Material, m_glass: Material, m_led: Material) -> void:
	_box(_room_root, Vector3(0.0, -0.15, 0.0), Vector3(W + 2.0, 0.3, D + 2.0), _std(Color(0.38, 0.40, 0.43), 0.84))
	# Glass rooftop safety parapets!
	for rdef in [
		[Vector3(0.0, 0.7, -D * 0.5 - 0.8), Vector3(W + 2.0, 1.4, 0.18)],
		[Vector3(0.0, 0.7,  D * 0.5 + 0.8), Vector3(W + 2.0, 1.4, 0.18)],
		[Vector3(-W * 0.5 - 0.8, 0.7, 0.0), Vector3(0.18, 1.4, D + 2.0)],
		[Vector3( W * 0.5 + 0.8, 0.7, 0.0), Vector3(0.18, 1.4, D + 2.0)],
	]:
		_box(_room_root, rdef[0], rdef[1], m_glass)
	# Helipad H emblem
	var hp := _std(Color(0.98, 0.82, 0.22), 0.5)
	_box(_room_root, Vector3(2.2, 0.03, -1.0), Vector3(0.6, 0.04, 4.6), hp, false)
	_box(_room_root, Vector3(5.2, 0.03, -1.0), Vector3(0.6, 0.04, 4.6), hp, false)
	_box(_room_root, Vector3(3.7, 0.03, -1.0), Vector3(3.0, 0.04, 0.6), hp, false)
	# Penthouse Elevator Kiosk
	var ep := Vector3(-W * 0.5 + 2.0, 0.0, D * 0.5 - 2.6)
	_box(_room_root, ep + Vector3(-0.6, 1.6, 0.0), Vector3(2.8, 3.2, 3.6), m_accent)
	_box(_room_root, ep + Vector3(0.84, 1.3, 0.0), Vector3(0.08, 2.5, 2.0), m_steel, false)
	_box(_room_root, ep + Vector3(0.90, 2.9, 0.0), Vector3(0.1, 0.2, 1.8), m_led, false)
	_label(_room_root, ep + Vector3(1.2, 3.2, 0.0), "ROOF TERRACE — %dF\n[E] Elevator Down" % total_floors, Color(0.50, 0.94, 1.0), 22, PI * 0.5)
	_interactables.append({
		"kind": "elevator",
		"pos": INTERIOR_ORIGIN + ep + Vector3(1.9, 0.0, 0.0),
		"prompt": "[E] Elevator Panel — Return to Floor / Lobby",
	})
	# Rooftop lounge bench
	_box(_room_root, Vector3(-1.5, 0.44, -D * 0.5 + 2.4), Vector3(2.8, 0.14, 0.66), m_wood)
	_box(_room_root, Vector3(-1.5, 0.22, -D * 0.5 + 2.4), Vector3(2.6, 0.44, 0.56), m_marble)
	_interactables.append({
		"kind": "bench",
		"seat_pos": INTERIOR_ORIGIN + Vector3(-1.5, 0.54, -D * 0.5 + 2.4),
		"seat_yaw": 0.0,
		"label": "Rooftop Lounge Bench",
		"pos": INTERIOR_ORIGIN + Vector3(-1.5, 0.0, -D * 0.5 + 3.2),
		"prompt": "[E] Sit on Rooftop Lounge Bench",
	})


func _process(delta: float) -> void:
	if not is_inside or not is_instance_valid(_balcony_door):
		return
	var tgt := 3.4 if _balcony_open else 0.0
	_balcony_t = move_toward(_balcony_t, tgt, delta * 3.8)
	_balcony_door.position.x = _balcony_t
	if is_instance_valid(_balcony_col):
		_balcony_col.disabled = _balcony_open


func get_nearest_interactable(pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	if not is_inside:
		return {}
	var best := {}
	var bd := max_dist
	for item in _interactables:
		var d := pos.distance_to(item.pos)
		if d < bd:
			bd = d
			best = item
	return best


func trigger_interact(item: Dictionary, walker: Node3D) -> bool:
	var kind := str(item.get("kind", ""))
	var hud = get_tree().get_first_node_in_group("hud")
	var acts = get_tree().get_first_node_in_group("action_systems")
	if kind == "exit":
		exit_building(walker)
		return true
	elif kind == "elevator":
		if hud and hud.has_method("open_interior_elevator_ui"):
			hud.open_interior_elevator_ui(str(current_building.get("name", "Building")), current_floor, total_floors)
		return true
	elif kind == "stairs":
		go_to_floor(int(item.get("target_floor", 0)), walker)
		return true
	elif kind == "balcony_door":
		_balcony_open = not _balcony_open
		if hud and hud.has_method("show_toast"):
			hud.show_toast("Balcony Glass Door %s" % ("Opened" if _balcony_open else "Closed"), 1.6)
		return true
	elif kind == "fridge":
		if acts:
			acts.health = minf(100.0, float(acts.health) + 35.0)
			acts.stats_changed.emit()
		if hud and hud.has_method("show_toast"):
			hud.show_toast("Fresh Snack & Water! +35 Health Restored!", 2.2)
		return true
	elif kind == "sofa" and walker.has_method("start_sitting_on_sofa"):
		walker.start_sitting_on_sofa(item.seat_pos, float(item.seat_yaw), item.get("tv_mat", null))
		return true
	elif kind == "bench" and walker.has_method("start_sitting_on_bench"):
		walker.start_sitting_on_bench(item.seat_pos, float(item.seat_yaw), str(item.get("label", "Bench")))
		return true
	elif kind == "bed" and walker.has_method("start_sleeping_on_bed"):
		if acts:
			acts.health = 100.0
			acts.stats_changed.emit()
		walker.start_sleeping_on_bed(item.bed_pos, float(item.bed_yaw), str(item.get("label", "Bed")))
		return true
	elif kind == "shower" and walker.has_method("start_shower_action"):
		walker.start_shower_action(item.shower_pos, float(item.face_yaw), item.get("fx_node", null))
		return true
	elif kind == "kitchen" and walker.has_method("start_making_tea"):
		walker.start_making_tea(item.stove_pos, float(item.face_yaw), item.get("fx_node", null))
		return true
	return false
