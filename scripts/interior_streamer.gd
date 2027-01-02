extends Node3D
class_name InteriorStreamer

# Archetype-Matched Functional Multi-Floor Interior Streamer for EVERY building in LowPoly City!
# Builds distinct, realistic, fully interactive interiors matched strictly to how each building looks:
#   house | apartment | office | hotel | bank | police | hospital | school | cafe | shop | factory | stadium | gasstation
# Every seat (sofa, office chair, conference chair, student desk, cafe chair, bleacher, bench),
# bed, shower, kitchen stove/espresso, fridge, monitor, vault, medkit, crate, ammo locker, elevator,
# stairs, and sliding glass balcony door is 100% functional!

const INTERIOR_ORIGIN := Vector3(0.0, 280.0, 0.0)

var is_inside: bool = false
var current_building: Dictionary = {}
var current_floor: int = 0
var total_floors: int = 1
var current_kind: String = "house"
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
	return _std(fallback_col, rough, met)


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


func _label(parent: Node3D, pos: Vector3, txt: String, col: Color = Color(0.96, 0.98, 1.0), sz: int = 22, yaw: float = 0.0) -> Label3D:
	var l := Label3D.new(); l.text = txt; l.font_size = sz; l.pixel_size = 0.0066
	l.modulate = col; l.outline_size = 5; l.position = pos; l.rotation.y = yaw
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(l)
	return l


func _add_chair(parent: Node3D, pos: Vector3, yaw: float, mat_seat: Material, mat_leg: Material, label_txt: String, prompt_txt: String, bonus_pts: int = 0) -> void:
	var ch := Node3D.new(); ch.position = pos; ch.rotation.y = yaw; parent.add_child(ch)
	_box(ch, Vector3(0.0, 0.44, 0.0), Vector3(0.56, 0.09, 0.56), mat_seat, false)
	_box(ch, Vector3(0.0, 0.78, -0.24), Vector3(0.54, 0.62, 0.08), mat_seat, false)
	_box(ch, Vector3(0.0, 0.22, 0.0), Vector3(0.08, 0.44, 0.08), mat_leg, false)
	_box(ch, Vector3(0.0, 0.03, 0.0), Vector3(0.52, 0.05, 0.52), mat_leg, false)
	var is_desk := ("Workstation" in label_txt) or ("Desk" in label_txt) or ("Console" in label_txt) or ("Conference" in label_txt)
	_interactables.append({
		"kind": "chair",
		"seat_pos": INTERIOR_ORIGIN + pos + Vector3(0.0, 0.52, 0.0),
		"seat_yaw": yaw,
		"label": label_txt,
		"is_desk": is_desk,
		"bonus_pts": bonus_pts,
		"pos": INTERIOR_ORIGIN + pos + Vector3(sin(yaw) * 0.45, 0.0, cos(yaw) * 0.45),
		"prompt": prompt_txt,
	})


func _add_workstation(parent: Node3D, pos: Vector3, yaw: float, m_desk: Material, m_metal: Material, m_seat: Material, label_txt: String) -> void:
	var ws := Node3D.new(); ws.position = pos; ws.rotation.y = yaw; parent.add_child(ws)
	_box(ws, Vector3(0.0, 0.74, -0.35), Vector3(1.75, 0.08, 0.85), m_desk, false)
	_box(ws, Vector3(-0.78, 0.37, -0.35), Vector3(0.08, 0.74, 0.78), m_metal, false)
	_box(ws, Vector3( 0.78, 0.37, -0.35), Vector3(0.08, 0.74, 0.78), m_metal, false)
	# Glowing Dual Monitor & Keyboard
	_box(ws, Vector3(-0.28, 1.08, -0.52), Vector3(0.62, 0.38, 0.05), _std(Color(0.06, 0.08, 0.11), 0.25, 0.5, Color(0.18, 0.62, 0.98), 1.4), false)
	_box(ws, Vector3( 0.38, 1.08, -0.52), Vector3(0.56, 0.36, 0.05), _std(Color(0.06, 0.08, 0.11), 0.25, 0.5, Color(0.24, 0.86, 0.68), 1.1), false)
	_box(ws, Vector3(0.0, 0.80, -0.18), Vector3(0.46, 0.025, 0.16), _std(Color(0.16, 0.18, 0.22), 0.5), false)
	var chair_off := Vector3(sin(yaw) * 0.42, 0.0, cos(yaw) * 0.42)
	_add_chair(parent, pos + chair_off, yaw + PI, m_seat, m_metal, label_txt, "[E] Sit at %s" % label_txt, 100)


func enter_building(bldg: Dictionary, walker: Node3D) -> void:
	if not walker:
		return
	current_building = bldg
	current_kind = str(bldg.get("kind", "house"))
	total_floors = clampi(int(bldg.get("floors", 1)), 1, 24)
	_b_w = clampf(float(bldg.get("w", 18.0)), 17.0, 24.0)
	_b_d = clampf(float(bldg.get("d", 16.0)), 15.0, 20.0)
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
		hud.show_toast("%s (%dF)" % [str(bldg.get("name", "Building")), total_floors], 2.2)


func exit_building(walker: Node3D) -> void:
	is_inside = false
	visible = false
	_clear_room()
	if walker:
		walker.global_position = return_pos
		walker._yaw = return_yaw
		walker.velocity = Vector3.ZERO


func go_to_floor(floor_num: int, walker: Node3D) -> void:
	var tgt := clampi(floor_num, 0, total_floors)
	current_floor = tgt
	_build_floor(tgt)
	if walker:
		# Place walker safely inside the room center-south facing North so the full suite is framed!
		walker.global_position = INTERIOR_ORIGIN + Vector3(0.0, 0.22, _b_d * 0.5 - 3.4)
		walker._yaw = 0.0
		walker.velocity = Vector3.ZERO
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("%s  ·  %s" % [str(current_building.get("name", "Building")), _floor_name(tgt)], 2.0)


func _floor_name(fl: int) -> String:
	if fl <= 0:
		return "Ground (G)"
	if fl >= total_floors and total_floors >= 2:
		return "Roof (%dF)" % total_floors
	if current_kind == "office":
		return "Office Suite %dF" % fl
	if current_kind == "hotel":
		return "Suite %d01" % fl
	if current_kind == "hospital":
		return "Ward %dF" % fl
	if current_kind == "school":
		return "Classroom %dF" % fl
	return "Floor %d" % fl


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


func _add_steam_kettle(parent: Node3D, stove_p: Vector3, m_steel: Material, label_txt: String, prompt_txt: String) -> void:
	_box(parent, stove_p + Vector3(0.0, 0.02, 0.0), Vector3(1.1, 0.04, 0.78), _std(Color(0.08, 0.09, 0.10), 0.2, 0.8), false)
	var kettle := MeshInstance3D.new(); var km := CylinderMesh.new(); km.top_radius = 0.09; km.bottom_radius = 0.13; km.height = 0.20
	kettle.mesh = km; kettle.material_override = m_steel; kettle.position = stove_p + Vector3(0.0, 0.14, 0.0); parent.add_child(kettle)
	_tea_fx = Node3D.new(); _tea_fx.position = stove_p; parent.add_child(_tea_fx)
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
	_label(parent, stove_p + Vector3(0.0, 0.95, 0.2), label_txt, Color(1.0, 0.88, 0.64), 19)
	_interactables.append({
		"kind": "kitchen",
		"stove_pos": INTERIOR_ORIGIN + Vector3(stove_p.x, 0.0, stove_p.z + 0.55),
		"face_yaw": PI,
		"fx_node": _tea_fx,
		"pos": INTERIOR_ORIGIN + Vector3(stove_p.x, 0.0, stove_p.z + 1.25),
		"prompt": prompt_txt,
	})


func _build_floor(fl: int) -> void:
	_clear_room()
	_room_root = Node3D.new(); _room_root.position = INTERIOR_ORIGIN; add_child(_room_root)
	_sb = StaticBody3D.new(); _sb.collision_layer = 1; _sb.collision_mask = 3; _room_root.add_child(_sb)

	var W := _b_w
	var D := _b_d
	var H := 3.6
	var wall_pal := [Color(0.92, 0.90, 0.86), Color(0.86, 0.89, 0.92), Color(0.93, 0.89, 0.84), Color(0.88, 0.90, 0.88)]
	var accent_pal := [Color(0.18, 0.34, 0.48), Color(0.46, 0.28, 0.18), Color(0.20, 0.40, 0.34), Color(0.32, 0.26, 0.40)]
	var m_wall := _std(wall_pal[_seed_val % wall_pal.size()], 0.86)
	var m_accent := _std(accent_pal[(_seed_val >> 2) % accent_pal.size()], 0.68)
	var m_marble := _load_mm_pbr("lobby_marble", Color(0.72, 0.70, 0.66), 0.30, 0.10, Vector3(4.0, 4.0, 1.0))
	var m_wood := _load_mm_pbr("apt_hardwood", Color(0.62, 0.44, 0.26), 0.56, 0.0, Vector3(4.0, 4.0, 1.0))
	var m_dark_w := _std(Color(0.28, 0.19, 0.12), 0.58)
	var m_ceil := _std(Color(0.86, 0.85, 0.83), 0.92)
	var m_led := _std(Color(1.0, 0.95, 0.84), 0.1, 0.0, Color(1.0, 0.94, 0.80), 1.6)
	var m_steel := _std(Color(0.68, 0.72, 0.76), 0.28, 0.82)
	var m_tile := _std(Color(0.78, 0.86, 0.90), 0.26, 0.06)
	var m_glass := _glass()

	for lp in [Vector3(-W * 0.25, H - 0.55, -D * 0.2), Vector3(W * 0.25, H - 0.55, D * 0.2)]:
		var light := OmniLight3D.new()
		light.position = lp
		light.omni_range = maxf(W, D) * 1.5
		light.light_energy = 1.25
		light.light_color = Color(1.0, 0.96, 0.88)
		light.shadow_enabled = false
		_room_root.add_child(light)

	if fl == total_floors and total_floors >= 2:
		_build_roof_terrace(W, D, m_marble, m_accent, m_steel, m_wood, m_glass, m_led)
		return

	# Floor slab & ceiling & overhead LEDs
	var fl_mat: Material = m_marble if (fl == 0 and current_kind in ["office", "apartment", "hotel", "bank", "hospital", "police"]) else m_wood
	if current_kind == "factory" or current_kind == "gasstation":
		fl_mat = _std(Color(0.36, 0.38, 0.40), 0.88)
	_box(_room_root, Vector3(0.0, -0.15, 0.0), Vector3(W + 0.6, 0.3, D + 0.6), fl_mat)
	_box(_room_root, Vector3(0.0, H + 0.12, 0.0), Vector3(W + 0.6, 0.24, D + 0.6), m_ceil)
	for lx in [-W * 0.24, W * 0.24]:
		for lz in [-D * 0.22, D * 0.22]:
			_box(_room_root, Vector3(lx, H - 0.03, lz), Vector3(1.8, 0.06, 0.45), m_led, false)

	# Perimeter walls
	_box(_room_root, Vector3(-W * 0.5, H * 0.5, 0.0), Vector3(0.28, H, D), m_wall)
	_box(_room_root, Vector3( W * 0.5, H * 0.5, 0.0), Vector3(0.28, H, D), m_wall)
	_box(_room_root, Vector3(0.0, H * 0.5, D * 0.5), Vector3(W, H, 0.28), m_wall)
	_box(_room_root, Vector3(0.0, H * 0.5, -D * 0.5), Vector3(W, H, 0.28), m_accent if fl == 0 else m_wall)

	# Street exit glass doorway on Ground Floor South Center!
	if fl == 0:
		var exit_p := Vector3(0.0, 0.0, D * 0.5 - 0.3)
		_box(_room_root, exit_p + Vector3(0.0, 1.4, 0.0), Vector3(3.4, 2.8, 0.14), m_glass, false)
		_box(_room_root, exit_p + Vector3(-1.75, 1.4, 0.0), Vector3(0.18, 2.85, 0.26), m_steel, false)
		_box(_room_root, exit_p + Vector3( 1.75, 1.4, 0.0), Vector3(0.18, 2.85, 0.26), m_steel, false)
		_box(_room_root, exit_p + Vector3(0.0, 2.88, -0.15), Vector3(3.6, 0.14, 0.14), _std(Color(0.26, 0.88, 1.0), 0.2, 0.0, Color(0.26, 0.88, 1.0), 1.8), false)
		_label(_room_root, exit_p + Vector3(0.0, 3.15, -0.55), "EXIT [E]", Color(0.45, 0.96, 1.0), 20, PI)
		_interactables.append({
			"kind": "exit",
			"pos": INTERIOR_ORIGIN + exit_p + Vector3(0.0, 0.0, -1.6),
			"prompt": "[E] Exit",
		})

	# Working Elevator + Stairs for multi-floor buildings!
	if total_floors >= 2:
		var elev_p := Vector3(-W * 0.5 + 0.36, 0.0, D * 0.5 - 3.6)
		_box(_room_root, elev_p + Vector3(0.0, 1.35, 0.0), Vector3(0.26, 2.7, 2.3), _std(Color(0.16, 0.18, 0.22), 0.3, 0.7), false)
		_box(_room_root, elev_p + Vector3(0.08, 1.25, -0.52), Vector3(0.08, 2.4, 0.96), m_steel, false)
		_box(_room_root, elev_p + Vector3(0.08, 1.25,  0.52), Vector3(0.08, 2.4, 0.96), m_steel, false)
		_box(_room_root, elev_p + Vector3(0.14, 2.86, 0.0), Vector3(0.12, 0.24, 1.3), _std(Color(0.08, 0.12, 0.16), 0.2, 0.0, Color(0.24, 0.84, 1.0), 1.6), false)
		_floor_lbl = _label(_room_root, elev_p + Vector3(0.4, 3.05, 0.0), "LIFT · %s [E]" % _floor_name(fl), Color(0.45, 0.90, 1.0), 20, PI * 0.5)
		_interactables.append({
			"kind": "elevator",
			"pos": INTERIOR_ORIGIN + elev_p + Vector3(1.4, 0.0, 0.0),
			"prompt": "[E] Elevator (G–%dF)" % total_floors,
		})
		if fl < total_floors:
			var sp := Vector3(W * 0.5 - 2.6, 0.0, D * 0.5 - 0.35)
			_box(_room_root, sp + Vector3(0.0, 1.3, 0.0), Vector3(2.4, 2.6, 0.22), m_dark_w, false)
			_label(_room_root, sp + Vector3(0.0, 2.9, -0.5), "UP → %dF [E]" % (fl + 1), Color(0.54, 1.0, 0.68), 18, PI)
			_interactables.append({"kind": "stairs", "target_floor": fl + 1, "pos": INTERIOR_ORIGIN + sp + Vector3(0, 0, -1.4), "prompt": "[E] Stairs Up"})
		if fl > 0:
			var sd := Vector3(W * 0.5 - 5.6, 0.0, D * 0.5 - 0.35)
			_box(_room_root, sd + Vector3(0.0, 1.3, 0.0), Vector3(2.0, 2.6, 0.22), m_dark_w, false)
			_label(_room_root, sd + Vector3(0.0, 2.9, -0.5), "DOWN → %dF [E]" % (fl - 1), Color(1.0, 0.84, 0.42), 18, PI)
			_interactables.append({"kind": "stairs", "target_floor": fl - 1, "pos": INTERIOR_ORIGIN + sd + Vector3(0, 0, -1.4), "prompt": "[E] Stairs Down"})

	# Dispatch archetype-matched functional interior!
	match current_kind:
		"office":
			if fl == 0 and total_floors >= 2: _build_office_lobby(W, D, H, m_marble, m_dark_w, m_steel, m_led, m_accent)
			else: _build_office_floor(fl, W, D, H, m_wall, m_dark_w, m_steel, m_tile, m_glass, m_accent)
		"bank":
			_build_bank_interior(W, D, H, m_marble, m_dark_w, m_steel, m_glass, m_accent)
		"police":
			_build_police_interior(W, D, H, m_dark_w, m_steel, m_accent)
		"hospital":
			_build_hospital_interior(W, D, H, m_wall, m_steel, m_tile, m_accent)
		"school":
			_build_school_interior(W, D, H, m_dark_w, m_steel, m_accent)
		"cafe":
			_build_cafe_interior(W, D, H, m_dark_w, m_steel, m_wood, m_accent)
		"shop", "gasstation":
			_build_shop_interior(W, D, H, m_dark_w, m_steel, m_accent)
		"factory":
			_build_factory_interior(W, D, H, m_dark_w, m_steel)
		"stadium":
			_build_stadium_interior(W, D, H, m_dark_w, m_steel, m_glass, m_accent)
		"house":
			_build_apartment_floor(maxi(1, fl), W, D, H, m_wall, m_accent, m_wood, m_dark_w, m_steel, m_tile, m_glass, m_led)
		_: # "apartment", "hotel"
			if fl == 0: _build_lobby(W, D, H, m_wall, m_accent, m_marble, m_wood, m_dark_w, m_steel, m_glass, m_led)
			else: _build_apartment_floor(fl, W, D, H, m_wall, m_accent, m_wood, m_dark_w, m_steel, m_tile, m_glass, m_led)


func _build_office_lobby(W: float, D: float, H: float, m_marble: Material, m_dark_w: Material, m_steel: Material, m_led: Material, _m_accent: Material) -> void:
	_box(_room_root, Vector3(0.0, 0.56, -D * 0.5 + 3.0), Vector3(6.2, 1.12, 1.25), m_dark_w)
	_box(_room_root, Vector3(0.0, 1.15, -D * 0.5 + 3.0), Vector3(6.4, 0.09, 1.4), m_marble, false)
	_box(_room_root, Vector3(0.0, H - 0.14, -D * 0.5 + 3.0), Vector3(6.4, 0.08, 1.5), m_led, false)
	_label(_room_root, Vector3(0.0, 2.35, -D * 0.5 + 0.5), "%s\nCORPORATE LOBBY" % str(current_building.get("name", "OFFICE")).to_upper(), Color(0.68, 0.88, 1.0), 26)
	_add_workstation(_room_root, Vector3(0.0, 0.0, -D * 0.5 + 2.1), 0.0, m_marble, m_steel, _std(Color(0.18, 0.22, 0.28), 0.7), "Reception Desk")
	# Waiting lobby seating
	for sx in [-4.5, 4.5]:
		_add_chair(_room_root, Vector3(sx, 0.0, 1.0), 0.0, _std(Color(0.24, 0.30, 0.38), 0.8), m_steel, "Lobby Lounge Chair", "[E] Sit", 0)
	_add_steam_kettle(_room_root, Vector3(W * 0.5 - 2.4, 0.0, -D * 0.5 + 1.8) + Vector3(0, 0.94, 0), m_steel, "COFFEE BAR [E]", "[E] Brew Coffee (+30 HP)")
	_box(_room_root, Vector3(W * 0.5 - 2.4, 0.46, -D * 0.5 + 1.8), Vector3(2.8, 0.92, 0.95), m_dark_w)


func _build_office_floor(fl: int, W: float, D: float, H: float, m_wall: Material, m_dark_w: Material, m_steel: Material, m_tile: Material, m_glass: Material, m_accent: Material) -> void:
	var m_desk := _std(Color(0.76, 0.72, 0.66), 0.55)
	var m_chair := _std(Color(0.16, 0.20, 0.28), 0.72)
	_label(_room_root, Vector3(0.0, 2.95, -D * 0.5 + 0.5), "%s  ·  SUITE %d" % [str(current_building.get("name", "OFFICE")).to_upper(), fl], Color(0.68, 0.90, 1.0), 22)

	# 4 Open-Plan Workstation Desks with glowing Dual Monitors + Functional Swivel Chairs!
	for wx in [-4.8, -1.6]:
		for wz in [-3.4, 0.4]:
			_add_workstation(_room_root, Vector3(wx, 0.0, wz), 0.0, m_desk, m_steel, m_chair, "Workstation")

	# Glass Conference Room on East-North with long table, wall screen & 4 Functional Chairs!
	_box(_room_root, Vector3(W * 0.5 - 5.4, H * 0.5, -2.5), Vector3(0.12, H, 6.2), m_glass, false)
	_box(_room_root, Vector3(W * 0.5 - 2.6, 0.38, -2.8), Vector3(3.4, 0.76, 1.35), m_dark_w)
	_box(_room_root, Vector3(W * 0.5 - 2.6, 1.85, -D * 0.5 + 0.26), Vector3(3.2, 1.7, 0.08), _std(Color(0.08, 0.14, 0.24), 0.2, 0.5, Color(0.24, 0.68, 1.0), 1.3), false)
	for cx in [W * 0.5 - 3.6, W * 0.5 - 1.6]:
		_add_chair(_room_root, Vector3(cx, 0.0, -1.65), PI, m_chair, m_steel, "Conference Seat", "[E] Sit in Meeting", 100)
		_add_chair(_room_root, Vector3(cx, 0.0, -3.95), 0.0, m_chair, m_steel, "Conference Seat", "[E] Sit in Meeting", 100)

	# Office Break Pantry (East-South): Fridge + Espresso/Tea Station!
	var kp := Vector3(W * 0.5 - 2.6, 0.0, 2.2)
	_box(_room_root, kp + Vector3(0.0, 0.45, 0.0), Vector3(3.0, 0.90, 0.95), m_dark_w)
	_box(_room_root, kp + Vector3(-2.1, 1.0, 0.0), Vector3(0.9, 2.0, 0.85), m_steel)
	_interactables.append({"kind": "fridge", "pos": INTERIOR_ORIGIN + kp + Vector3(-2.1, 0.0, 1.2), "prompt": "[E] Cold Water (+35 HP)"})
	_add_steam_kettle(_room_root, kp + Vector3(0.4, 0.94, 0.0), m_steel, "ESPRESSO [E]", "[E] Brew Coffee")

	# Tiled Restroom corner (West-South)
	_box(_room_root, Vector3(-W * 0.5 + 2.4, 0.03, 0.6), Vector3(3.4, 0.06, 2.8), m_tile, false)
	_box(_room_root, Vector3(-W * 0.5 + 1.4, 0.30, 0.6), Vector3(0.62, 0.58, 0.78), m_wall)


func _build_bank_interior(W: float, D: float, _H: float, m_marble: Material, m_dark_w: Material, m_steel: Material, m_glass: Material, _m_accent: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.75, -D * 0.5 + 0.5), "CITY RESERVE BANK", Color(1.0, 0.86, 0.24), 28)
	# Teller counter with bulletproof glass
	_box(_room_root, Vector3(0.0, 0.56, -0.8), Vector3(9.6, 1.12, 1.0), m_marble)
	_box(_room_root, Vector3(0.0, 1.72, -0.8), Vector3(9.4, 1.2, 0.12), m_glass, false)
	for tx in [-3.2, 0.0, 3.2]:
		_add_chair(_room_root, Vector3(tx, 0.0, -2.0), 0.0, _std(Color(0.20, 0.24, 0.30), 0.7), m_steel, "Teller Chair", "[E] Sit", 0)
	# Open Steel Bank Vault with Gold Bullion!
	var vp := Vector3(0.0, 0.0, -D * 0.5 + 2.2)
	_box(_room_root, vp + Vector3(0.0, 1.5, 0.0), Vector3(4.2, 3.0, 2.8), m_steel)
	var gold := _box(_room_root, vp + Vector3(0.0, 0.45, 1.55), Vector3(1.8, 0.55, 0.9), _std(Color(0.98, 0.78, 0.18), 0.22, 0.92), false)
	_label(_room_root, vp + Vector3(0.0, 2.3, 1.6), "VAULT [E]", Color(1.0, 0.86, 0.22), 24)
	_interactables.append({"kind": "loot_crate", "payout": 5000, "mesh": gold, "pos": INTERIOR_ORIGIN + vp + Vector3(0.0, 0.0, 2.1), "prompt": "[E] Grab Gold Stack (+$5,000)"})
	_add_workstation(_room_root, Vector3(-W * 0.5 + 2.8, 0.0, -D * 0.5 + 2.8), 0.4, m_dark_w, m_steel, _std(Color(0.32, 0.20, 0.16), 0.7), "Manager Desk")


func _build_police_interior(W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material, m_accent: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.65, -D * 0.5 + 0.5), "POLICE PRECINCT", Color(0.45, 0.76, 1.0), 28)
	_add_workstation(_room_root, Vector3(-3.0, 0.0, -2.5), 0.0, m_dark_w, m_steel, _std(Color(0.14, 0.22, 0.36), 0.7), "Dispatch Console")
	_add_workstation(_room_root, Vector3( 3.0, 0.0, -2.5), 0.0, m_dark_w, m_steel, _std(Color(0.14, 0.22, 0.36), 0.7), "Dispatch Console")
	# Armory Locker (Full Ammo!)
	var ap := Vector3(W * 0.5 - 2.2, 0.0, -D * 0.5 + 2.2)
	_box(_room_root, ap + Vector3(0.0, 1.1, 0.0), Vector3(2.2, 2.2, 0.9), m_accent)
	_label(_room_root, ap + Vector3(0.0, 2.45, 0.4), "ARMORY [E]", Color(1.0, 0.78, 0.24), 20)
	_interactables.append({"kind": "ammo", "pos": INTERIOR_ORIGIN + ap + Vector3(0.0, 0.0, 1.3), "prompt": "[E] Restock All Ammo"})
	# Holding cell bars + bench
	_box(_room_root, Vector3(-W * 0.5 + 2.6, 1.3, -2.0), Vector3(0.14, 2.6, 4.2), m_steel, false)
	_box(_room_root, Vector3(-W * 0.5 + 1.4, 0.44, -2.0), Vector3(0.7, 0.14, 2.4), m_steel)


func _build_hospital_interior(W: float, D: float, _H: float, m_wall: Material, m_steel: Material, m_tile: Material, _m_accent: Material) -> void:
	_box(_room_root, Vector3(0.0, 0.03, 0.0), Vector3(W - 0.5, 0.06, D - 0.5), m_tile, false)
	_label(_room_root, Vector3(0.0, 2.65, -D * 0.5 + 0.5), "CITY HOSPITAL", Color(0.95, 0.36, 0.36), 28)
	for bx in [-4.5, 0.0, 4.5]:
		var bp := Vector3(bx, 0.0, -3.2)
		_box(_room_root, bp + Vector3(0.0, 0.34, 0.0), Vector3(1.6, 0.68, 2.5), m_steel)
		_box(_room_root, bp + Vector3(0.0, 0.72, 0.0), Vector3(1.5, 0.18, 2.35), m_wall, false)
		_interactables.append({"kind": "bed", "bed_pos": INTERIOR_ORIGIN + bp + Vector3(0, 0.78, 0), "bed_yaw": 0.0, "label": "Hospital Bed", "pos": INTERIOR_ORIGIN + bp + Vector3(0, 0, 1.4), "prompt": "[E] Rest & Full Heal (100 HP)"})
	_add_workstation(_room_root, Vector3(W * 0.5 - 3.2, 0.0, 1.8), PI * 0.5, m_wall, m_steel, _std(Color(0.20, 0.52, 0.66), 0.7), "Doctor Desk")


func _build_school_interior(_W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material, _m_accent: Material) -> void:
	# Chalkboard + Teacher Desk
	_box(_room_root, Vector3(0.0, 1.7, -D * 0.5 + 0.25), Vector3(7.2, 2.0, 0.10), _std(Color(0.10, 0.26, 0.16), 0.9), false)
	_label(_room_root, Vector3(0.0, 1.75, -D * 0.5 + 0.36), "ROOM 101", Color(0.95, 0.96, 0.92), 26)
	_add_workstation(_room_root, Vector3(0.0, 0.0, -D * 0.5 + 2.5), 0.0, m_dark_w, m_steel, _std(Color(0.32, 0.24, 0.18), 0.7), "Teacher Desk")
	# 6 Functional Student Desks & Chairs!
	for sx in [-4.0, 0.0, 4.0]:
		for sz in [-1.0, 2.0]:
			_box(_room_root, Vector3(sx, 0.72, sz - 0.5), Vector3(1.5, 0.08, 0.75), _std(Color(0.76, 0.60, 0.40), 0.6))
			_add_chair(_room_root, Vector3(sx, 0.0, sz + 0.2), PI, _std(Color(0.24, 0.42, 0.64), 0.7), m_steel, "Student Desk", "[E] Sit at Desk", 100)


func _build_cafe_interior(_W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material, m_wood: Material, m_accent: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.65, -D * 0.5 + 0.5), str(current_building.get("name", "CAFE")).to_upper(), Color(1.0, 0.86, 0.54), 26)
	_box(_room_root, Vector3(0.0, 0.52, -D * 0.5 + 2.2), Vector3(7.6, 1.04, 1.15), m_dark_w)
	_add_steam_kettle(_room_root, Vector3(-1.2, 1.08, -D * 0.5 + 2.2), m_steel, "COFFEE [E]", "[E] Brew Coffee")
	_box(_room_root, Vector3(2.2, 1.0, -D * 0.5 + 2.2), Vector3(1.2, 1.9, 0.9), m_steel)
	_interactables.append({"kind": "fridge", "pos": INTERIOR_ORIGIN + Vector3(2.2, 0.0, -D * 0.5 + 3.4), "prompt": "[E] Order Snack (+35 HP)"})
	# Dining Tables & Functional Chairs!
	for tx in [-4.0, 0.0, 4.0]:
		_box(_room_root, Vector3(tx, 0.74, 1.0), Vector3(1.4, 0.08, 1.4), m_wood)
		_box(_room_root, Vector3(tx, 0.37, 1.0), Vector3(0.14, 0.74, 0.14), m_steel, false)
		_add_chair(_room_root, Vector3(tx - 0.95, 0.0, 1.0), PI * 0.5, m_accent, m_steel, "Cafe Chair", "[E] Sit", 0)
		_add_chair(_room_root, Vector3(tx + 0.95, 0.0, 1.0), -PI * 0.5, m_accent, m_steel, "Cafe Chair", "[E] Sit", 0)


func _build_shop_interior(W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material, m_accent: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.65, -D * 0.5 + 0.5), str(current_building.get("name", "SHOP")).to_upper(), Color(0.56, 0.96, 0.72), 26)
	# Display Shelves
	for sx in [-4.8, 4.8]:
		_box(_room_root, Vector3(sx, 1.05, -2.0), Vector3(1.0, 2.1, 5.2), m_dark_w)
		_box(_room_root, Vector3(sx + (0.55 if sx < 0 else -0.55), 1.15, -2.0), Vector3(0.18, 1.4, 4.6), m_accent, false)
	# Checkout Counter
	_box(_room_root, Vector3(0.0, 0.50, -D * 0.5 + 2.6), Vector3(5.2, 1.0, 1.05), m_dark_w)
	_interactables.append({"kind": "fridge", "pos": INTERIOR_ORIGIN + Vector3(0.0, 0.0, -D * 0.5 + 3.8), "prompt": "[E] Buy Refreshment (+35 HP)"})
	_add_chair(_room_root, Vector3(W * 0.5 - 2.6, 0.0, 2.2), -PI * 0.5, m_accent, m_steel, "Shop Seat", "[E] Sit", 0)


func _build_factory_interior(_W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.75, -D * 0.5 + 0.5), str(current_building.get("name", "WORKSHOP")).to_upper(), Color(1.0, 0.78, 0.34), 26)
	_add_workstation(_room_root, Vector3(-3.8, 0.0, -2.8), 0.0, m_steel, m_steel, _std(Color(0.24, 0.26, 0.30), 0.7), "Control Console")
	for cx in [2.2, 4.2]:
		_box(_room_root, Vector3(cx, 0.55, -3.2), Vector3(1.3, 1.1, 1.3), m_dark_w)
		_interactables.append({"kind": "loot_crate", "payout": 250, "pos": INTERIOR_ORIGIN + Vector3(cx, 0.0, -1.8), "prompt": "[E] Open Supply Crate (+$250)"})


func _build_stadium_interior(W: float, D: float, _H: float, m_dark_w: Material, m_steel: Material, m_glass: Material, m_accent: Material) -> void:
	_label(_room_root, Vector3(0.0, 2.75, -D * 0.5 + 0.5), "NATIONAL STADIUM · VIP SKYBOX", Color(1.0, 0.84, 0.24), 24)
	_box(_room_root, Vector3(0.0, 1.4, -D * 0.5 + 0.3), Vector3(W - 2.0, 2.6, 0.14), m_glass, false)
	for sx in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		_add_chair(_room_root, Vector3(sx, 0.0, -D * 0.5 + 2.2), PI, m_accent, m_steel, "VIP Seat", "[E] Sit & Watch Match", 100)
	_box(_room_root, Vector3(0.0, 0.5, 2.4), Vector3(5.0, 1.0, 1.0), m_dark_w)
	_interactables.append({"kind": "fridge", "pos": INTERIOR_ORIGIN + Vector3(0.0, 0.0, 1.2), "prompt": "[E] Stadium Snack (+35 HP)"})


func _build_lobby(W: float, D: float, H: float, _m_wall: Material, m_accent: Material, m_marble: Material, m_wood: Material, m_dark_w: Material, m_steel: Material, _m_glass: Material, m_led: Material) -> void:
	_box(_room_root, Vector3(0.0, 0.56, -D * 0.5 + 3.4), Vector3(5.6, 1.12, 1.2), m_dark_w)
	_box(_room_root, Vector3(0.0, 1.15, -D * 0.5 + 3.4), Vector3(5.8, 0.09, 1.35), m_marble, false)
	_box(_room_root, Vector3(0.0, H - 0.14, -D * 0.5 + 3.4), Vector3(5.8, 0.08, 1.4), m_led, false)
	_label(_room_root, Vector3(0.0, 2.35, -D * 0.5 + 0.5), str(current_building.get("name", "RESIDENCES")).to_upper(), Color(1.0, 0.92, 0.72), 26)
	for sx in [-W * 0.28, W * 0.28]:
		_box(_room_root, Vector3(sx, 0.26, -0.6), Vector3(3.0, 0.52, 1.1), m_wood)
		_box(_room_root, Vector3(sx, 0.62, -1.02), Vector3(3.0, 0.56, 0.24), m_accent)
		_interactables.append({"kind": "sofa", "seat_pos": INTERIOR_ORIGIN + Vector3(sx, 0.56, -0.52), "seat_yaw": 0.0, "tv_mat": null, "pos": INTERIOR_ORIGIN + Vector3(sx, 0.0, 0.4), "prompt": "[E] Sit"})


func _build_apartment_floor(fl: int, W: float, D: float, H: float, m_wall: Material, m_accent: Material, _m_wood: Material, m_dark_w: Material, m_steel: Material, m_tile: Material, m_glass: Material, m_led: Material) -> void:
	# Open wide Living + Bedroom + Kitchen + Washroom + Sliding Glass Balcony!
	var b_door_w := 3.6
	_box(_room_root, Vector3(0.0, -0.10, -D * 0.5 - 2.1), Vector3(W * 0.58, 0.2, 4.0), m_tile)
	_box(_room_root, Vector3(0.0, 0.65, -D * 0.5 - 4.0), Vector3(W * 0.58, 1.3, 0.12), m_glass)
	_balcony_door = _box(_room_root, Vector3(0.0, 1.35, -D * 0.5), Vector3(b_door_w, 2.7, 0.10), m_glass, false)
	var bcs := CollisionShape3D.new(); var bbs := BoxShape3D.new(); bbs.size = Vector3(b_door_w, 2.7, 0.18)
	bcs.shape = bbs; bcs.position = Vector3(0.0, 1.35, -D * 0.5); _sb.add_child(bcs); _balcony_col = bcs
	_interactables.append({"kind": "balcony_door", "pos": INTERIOR_ORIGIN + Vector3(0.0, 0.0, -D * 0.5 + 1.4), "prompt": "[E] Balcony Door"})

	_box(_room_root, Vector3(-W * 0.5 + 5.8, H * 0.5, -1.8), Vector3(0.22, H, 3.6), m_wall)
	_box(_room_root, Vector3( W * 0.5 - 5.2, H * 0.5,  1.2), Vector3(0.22, H, 2.4), m_wall)
	_box(_room_root, Vector3( W * 0.5 - 2.6, H * 0.5, -0.4), Vector3(5.2, H, 0.22), m_wall)

	# Living Room + Live 4-Channel Smart TV + Sofa
	_tv_mat = _make_tv_mat()
	var tv_p := Vector3(-1.4, 1.65, -D * 0.5 + 0.30)
	_box(_room_root, tv_p + Vector3(0, 0, -0.05), Vector3(3.1, 1.85, 0.12), _std(Color(0.07, 0.07, 0.08), 0.3, 0.5), false)
	var tv_scr := MeshInstance3D.new(); var tbm := BoxMesh.new(); tbm.size = Vector3(2.9, 1.65, 0.04)
	tv_scr.mesh = tbm; tv_scr.material_override = _tv_mat; tv_scr.position = tv_p + Vector3(0, 0, 0.03); _room_root.add_child(tv_scr)
	_box(_room_root, Vector3(-1.4, 0.02, -D * 0.5 + 3.2), Vector3(4.6, 0.04, 3.2), m_accent, false)
	_box(_room_root, Vector3(-1.4, 0.28, -D * 0.5 + 2.8), Vector3(1.8, 0.44, 0.95), m_dark_w)
	_box(_room_root, Vector3(-1.4, 0.26, -D * 0.5 + 4.35), Vector3(3.6, 0.50, 1.05), _std(Color(0.28, 0.31, 0.36), 0.85))
	_box(_room_root, Vector3(-1.4, 0.68, -D * 0.5 + 4.78), Vector3(3.6, 0.56, 0.24), _std(Color(0.24, 0.27, 0.32), 0.88))
	_interactables.append({"kind": "sofa", "seat_pos": INTERIOR_ORIGIN + Vector3(-1.4, 0.54, -D * 0.5 + 4.25), "seat_yaw": PI, "tv_mat": _tv_mat, "pos": INTERIOR_ORIGIN + Vector3(-1.4, 0.0, -D * 0.5 + 3.5), "prompt": "[E] Watch TV"})

	# Bedroom + King Bed
	var bed_p := Vector3(-W * 0.5 + 2.8, 0.0, -2.5)
	_box(_room_root, bed_p + Vector3(0.0, 0.26, 0.0), Vector3(2.4, 0.52, 2.7), m_dark_w)
	_box(_room_root, bed_p + Vector3(0.0, 0.62, 0.0), Vector3(2.26, 0.26, 2.55), _std(Color(0.96, 0.95, 0.92), 0.86))
	_box(_room_root, bed_p + Vector3(0.0, 0.77, 0.42), Vector3(2.28, 0.08, 1.66), m_accent, false)
	_box(_room_root, bed_p + Vector3(0.0, 0.84, -1.24), Vector3(2.45, 1.18, 0.14), m_dark_w)
	for px in [-0.54, 0.54]:
		_box(_room_root, bed_p + Vector3(px, 0.82, -0.82), Vector3(0.76, 0.18, 0.48), _std(Color(0.98, 0.98, 0.99), 0.9), false)
	_box(_room_root, bed_p + Vector3(1.65, 0.30, -0.85), Vector3(0.62, 0.60, 0.52), m_dark_w)
	_box(_room_root, bed_p + Vector3(1.65, 0.78, -0.85), Vector3(0.26, 0.32, 0.26), m_led, false)
	_label(_room_root, bed_p + Vector3(0.0, 1.9, -0.6), "BED [E]", Color(0.84, 0.92, 1.0), 19)
	_interactables.append({"kind": "bed", "bed_pos": INTERIOR_ORIGIN + bed_p + Vector3(0.0, 0.74, 0.10), "bed_yaw": 0.0, "label": "Bed", "pos": INTERIOR_ORIGIN + bed_p + Vector3(0.0, 0.0, 0.8), "prompt": "[E] Sleep"})

	# Kitchen + Fridge + Tea Kettle Steam
	var k_p := Vector3(W * 0.5 - 2.3, 0.0, -D * 0.5 + 1.4)
	_box(_room_root, k_p + Vector3(0.0, 0.45, 0.0), Vector3(4.0, 0.90, 1.05), m_dark_w)
	_box(_room_root, k_p + Vector3(0.0, 0.93, 0.0), Vector3(4.1, 0.08, 1.12), _std(Color(0.22, 0.24, 0.26), 0.28, 0.16), false)
	_box(_room_root, k_p + Vector3(-2.65, 1.05, 0.05), Vector3(0.95, 2.1, 0.92), m_steel)
	_interactables.append({"kind": "fridge", "pos": INTERIOR_ORIGIN + k_p + Vector3(-2.65, 0.0, 1.2), "prompt": "[E] Snack (+35 HP)"})
	_add_steam_kettle(_room_root, k_p + Vector3(0.45, 0.98, 0.0), m_steel, "TEA [E]", "[E] Boil Tea")

	# Washroom + Rain Shower
	var br_p := Vector3(W * 0.5 - 2.3, 0.0, 1.9)
	_box(_room_root, br_p + Vector3(0.0, 0.03, 0.0), Vector3(4.5, 0.06, 4.2), m_tile, false)
	_box(_room_root, br_p + Vector3(1.5, 0.46, -1.6), Vector3(1.3, 0.92, 0.72), m_wall)
	_box(_room_root, br_p + Vector3(1.5, 1.65, -1.92), Vector3(1.1, 1.0, 0.06), m_led, false)
	_box(_room_root, br_p + Vector3(1.4, 0.30, 0.6), Vector3(0.62, 0.58, 0.78), m_wall)
	var sh_p := br_p + Vector3(-1.1, 0.0, -0.7)
	_box(_room_root, sh_p + Vector3(0.0, 1.15, 0.82), Vector3(1.85, 2.3, 0.08), m_glass, false)
	_box(_room_root, sh_p + Vector3(0.0, 2.32, 0.0), Vector3(0.28, 0.06, 0.28), m_steel, false)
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
	_interactables.append({"kind": "shower", "shower_pos": INTERIOR_ORIGIN + sh_p + Vector3(0.0, 0.08, 0.0), "face_yaw": PI, "fx_node": _shower_fx, "pos": INTERIOR_ORIGIN + sh_p + Vector3(0.0, 0.0, 0.7), "prompt": "[E] Shower"})
	_label(_room_root, Vector3(-1.4, 2.85, -D * 0.5 + 0.5), "UNIT %d01" % fl, Color(0.95, 0.92, 0.86), 20)


func _build_roof_terrace(W: float, D: float, m_marble: Material, m_accent: Material, m_steel: Material, m_wood: Material, m_glass: Material, m_led: Material) -> void:
	_box(_room_root, Vector3(0.0, -0.15, 0.0), Vector3(W + 2.0, 0.3, D + 2.0), _std(Color(0.38, 0.40, 0.43), 0.84))
	for rdef in [
		[Vector3(0.0, 0.7, -D * 0.5 - 0.8), Vector3(W + 2.0, 1.4, 0.18)],
		[Vector3(0.0, 0.7,  D * 0.5 + 0.8), Vector3(W + 2.0, 1.4, 0.18)],
		[Vector3(-W * 0.5 - 0.8, 0.7, 0.0), Vector3(0.18, 1.4, D + 2.0)],
		[Vector3( W * 0.5 + 0.8, 0.7, 0.0), Vector3(0.18, 1.4, D + 2.0)],
	]:
		_box(_room_root, rdef[0], rdef[1], m_glass)
	var hp := _std(Color(0.98, 0.82, 0.22), 0.5)
	_box(_room_root, Vector3(2.2, 0.03, -1.0), Vector3(0.6, 0.04, 4.6), hp, false)
	_box(_room_root, Vector3(5.2, 0.03, -1.0), Vector3(0.6, 0.04, 4.6), hp, false)
	_box(_room_root, Vector3(3.7, 0.03, -1.0), Vector3(3.0, 0.04, 0.6), hp, false)
	var ep := Vector3(-W * 0.5 + 2.0, 0.0, D * 0.5 - 2.6)
	_box(_room_root, ep + Vector3(-0.6, 1.6, 0.0), Vector3(2.8, 3.2, 3.6), m_accent)
	_box(_room_root, ep + Vector3(0.84, 1.3, 0.0), Vector3(0.08, 2.5, 2.0), m_steel, false)
	_box(_room_root, ep + Vector3(0.90, 2.9, 0.0), Vector3(0.1, 0.2, 1.8), m_led, false)
	_label(_room_root, ep + Vector3(1.2, 3.2, 0.0), "ROOF · %dF [E]" % total_floors, Color(0.50, 0.94, 1.0), 20, PI * 0.5)
	_interactables.append({"kind": "elevator", "pos": INTERIOR_ORIGIN + ep + Vector3(1.9, 0.0, 0.0), "prompt": "[E] Elevator"})
	_box(_room_root, Vector3(-1.5, 0.44, -D * 0.5 + 2.4), Vector3(2.8, 0.14, 0.66), m_wood)
	_box(_room_root, Vector3(-1.5, 0.22, -D * 0.5 + 2.4), Vector3(2.6, 0.44, 0.56), m_marble)
	_interactables.append({"kind": "bench", "seat_pos": INTERIOR_ORIGIN + Vector3(-1.5, 0.54, -D * 0.5 + 2.4), "seat_yaw": 0.0, "label": "Roof Bench", "pos": INTERIOR_ORIGIN + Vector3(-1.5, 0.0, -D * 0.5 + 3.2), "prompt": "[E] Sit"})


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
	var wm = get_tree().get_first_node_in_group("world_manager")
	if kind == "exit":
		exit_building(walker); return true
	elif kind == "elevator":
		if hud and hud.has_method("open_interior_elevator_ui"):
			hud.open_interior_elevator_ui(str(current_building.get("name", "Building")), current_floor, total_floors)
		return true
	elif kind == "stairs":
		go_to_floor(int(item.get("target_floor", 0)), walker); return true
	elif kind == "balcony_door":
		_balcony_open = not _balcony_open; return true
	elif kind == "fridge":
		if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("sip", item.pos)
		_spawn_int_burst(item.pos + Vector3(0, 1.1, 0), Color(0.26, 0.94, 0.56))
		if acts: acts.health = minf(100.0, float(acts.health) + 35.0); acts.stats_changed.emit()
		if hud and hud.has_method("show_toast"): hud.show_toast("+35 HP", 1.5)
		return true
	elif kind == "ammo":
		if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("reach", item.pos)
		_spawn_int_burst(item.pos + Vector3(0, 1.1, 0), Color(0.32, 0.72, 1.0))
		if acts:
			for wi in acts.WEAPONS.size():
				acts.ammo[wi] = int(acts.WEAPONS[wi].mag)
			acts.stats_changed.emit()
		if hud and hud.has_method("show_toast"): hud.show_toast("Ammo Restocked", 1.6)
		return true
	elif kind == "loot_crate":
		var pay := int(item.get("payout", 250))
		if walker and walker.has_method("play_action_gesture"): walker.play_action_gesture("crouch_loot", item.pos)
		var lm = item.get("mesh", null)
		if is_instance_valid(lm):
			var tw := create_tween()
			tw.tween_property(lm, "scale", Vector3.ONE * 0.05, 0.35)
		_spawn_int_burst(item.pos + Vector3(0, 0.75, 0), Color(1.0, 0.84, 0.18))
		if acts:
			acts.cash += pay; acts.stats_changed.emit()
			if pay >= 1000 and acts.has_method("add_wanted"):
				acts.add_wanted(25.0)
		if hud and hud.has_method("show_toast"): hud.show_toast("+$%d" % pay, 1.8)
		return true
	elif kind == "chair" and walker.has_method("start_sitting_on_bench"):
		var bonus := int(item.get("bonus_pts", 0))
		if bonus > 0 and wm and is_instance_valid(wm.player_car):
			wm.player_car.total_score += bonus
		walker.start_sitting_on_bench(item.seat_pos, float(item.seat_yaw), str(item.get("label", "Chair")), bool(item.get("is_desk", false)))
		return true
	elif kind == "sofa" and walker.has_method("start_sitting_on_sofa"):
		walker.start_sitting_on_sofa(item.seat_pos, float(item.seat_yaw), item.get("tv_mat", null)); return true
	elif kind == "bench" and walker.has_method("start_sitting_on_bench"):
		walker.start_sitting_on_bench(item.seat_pos, float(item.seat_yaw), str(item.get("label", "Bench"))); return true
	elif kind == "bed" and walker.has_method("start_sleeping_on_bed"):
		if acts: acts.health = 100.0; acts.stats_changed.emit()
		walker.start_sleeping_on_bed(item.bed_pos, float(item.bed_yaw), str(item.get("label", "Bed"))); return true
	elif kind == "shower" and walker.has_method("start_shower_action"):
		walker.start_shower_action(item.shower_pos, float(item.face_yaw), item.get("fx_node", null)); return true
	elif kind == "kitchen" and walker.has_method("start_making_tea"):
		walker.start_making_tea(item.stove_pos, float(item.face_yaw), item.get("fx_node", null)); return true
	return false


func _spawn_int_burst(pos: Vector3, col: Color) -> void:
	var gp := GPUParticles3D.new()
	gp.global_position = pos; gp.amount = 20; gp.lifetime = 0.65; gp.one_shot = true; gp.explosiveness = 0.92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 65.0
	pm.initial_velocity_min = 2.0; pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -6.0, 0); pm.color = col
	gp.process_material = pm
	var bm := BoxMesh.new(); bm.size = Vector3(0.08, 0.08, 0.08); gp.draw_pass_1 = bm
	gp.material_override = _std(col, 0.2, 0.0, col, 3.0)
	add_child(gp); gp.emitting = true
	get_tree().create_timer(1.1).timeout.connect(func(): if is_instance_valid(gp): gp.queue_free())
