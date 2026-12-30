extends Node3D
class_name ActionSystems

# GTA-Inspired Arcade Action Systems (zero gore / stylized knockouts):
# - 5 Detailed 3D Procedural PBR Weapons (usable on-foot via 1-5, 0 holster, LMB fire, R reload; driving keeps 1-5 gears!)
# - Bank Vault Heists ($15k-$50k) + Cash Crates + Escape to Safehouse
# - Wanted Star System (★1-★5) + Armed Security Guards + Police Officers + Flashing Red/Blue Police Interceptor Cruisers!
# - Health (100 HP) + Cash ($) + Reputation + Hospital Recovery respawn

signal stats_changed()

const WEAPONS := [
	{"name": "9mm Tactical Pistol", "mag": 15, "fire_cd": 0.22, "dmg": 36.0, "range": 62.0, "pellets": 1, "spread": 0.015, "reload": 1.15, "auto": false},
	{"name": "MPX Compact SMG", "mag": 30, "fire_cd": 0.09, "dmg": 22.0, "range": 52.0, "pellets": 1, "spread": 0.035, "reload": 1.45, "auto": true},
	{"name": "M870 Combat Shotgun", "mag": 8, "fire_cd": 0.68, "dmg": 24.0, "range": 28.0, "pellets": 6, "spread": 0.085, "reload": 1.85, "auto": false},
	{"name": "MK18 Carbine Rifle", "mag": 30, "fire_cd": 0.11, "dmg": 34.0, "range": 95.0, "pellets": 1, "spread": 0.020, "reload": 1.65, "auto": true},
	{"name": "M24 Precision Rifle", "mag": 5, "fire_cd": 0.92, "dmg": 100.0, "range": 175.0, "pellets": 1, "spread": 0.004, "reload": 2.10, "auto": false},
]

var cash: int = 2500
var pending_loot: int = 0
var health: float = 100.0
var wanted_stars: int = 0
var wanted_heat: float = 0.0
var rep_xp: int = 0
var mission_text: String = "Visit a Bank Vault [$] or Cash Crate for a heist!"

var active_weapon_idx: int = -1 # -1 = Holstered, 0..4 = Weapon 1..5
var ammo: Array[int] = [15, 30, 8, 30, 5]
var _fire_cd: float = 0.0
var _reload_t: float = 0.0

var banks: Array[Dictionary] = []
var cash_crates: Array[Dictionary] = []
var police_cars: Array[Dictionary] = []
var security_guards: Array[Dictionary] = []
var safehouse_pos: Vector3 = Vector3.ZERO
var police_spawn_pts: Array[Vector3] = []
var active_heist_bank: String = ""

var _weapon_mount: Node3D = null
var _weapon_models: Array[Node3D] = []
var _muzzle_flash: MeshInstance3D = null
var _muzzle_t: float = 0.0
var _tracers: Array[Dictionary] = []
var _police_tick: float = 0.0
var _crime_cooldown: float = 0.0
var _wm: Node = null


func setup(world_mgr: Node) -> void:
	_wm = world_mgr
	add_to_group("action_systems")


func attach_weapon_mount_to_walker(walker: Node3D) -> void:
	if is_instance_valid(_weapon_mount):
		_weapon_mount.queue_free()
	_weapon_models.clear()
	_weapon_mount = Node3D.new()
	_weapon_mount.name = "WeaponMount"
	_weapon_mount.position = Vector3(-0.28, 1.05, 0.26)
	var attach_parent: Node3D = walker._body_rig if walker.get("_body_rig") else walker
	attach_parent.add_child(_weapon_mount)

	var m_gun := _std(Color(0.11, 0.12, 0.14), 0.32, 0.85)
	var m_steel := _std(Color(0.46, 0.49, 0.54), 0.24, 0.92)
	var m_wood := _std(Color(0.44, 0.24, 0.12), 0.62, 0.0)
	var m_poly := _std(Color(0.18, 0.20, 0.22), 0.68, 0.05)
	var m_dot := _std(Color(1.0, 0.18, 0.14), 0.2, 0.0, Color(1.0, 0.20, 0.12), 3.0)

	# 0: 9mm Tactical Pistol
	var g0 := Node3D.new()
	_part(g0, Vector3(0.036, 0.045, 0.21), Vector3(0, 0.02, 0.05), m_gun) # slide
	_part(g0, Vector3(0.022, 0.022, 0.06), Vector3(0, 0.02, 0.16), m_steel) # barrel tip
	_part(g0, Vector3(0.032, 0.11, 0.045), Vector3(0, -0.05, -0.01), m_poly).rotation.x = 0.22 # grip
	_part(g0, Vector3(0.012, 0.012, 0.015), Vector3(0, 0.048, 0.13), m_dot) # front sight
	_weapon_mount.add_child(g0); _weapon_models.append(g0)

	# 1: MPX Compact SMG (suppressor + folding stock + red dot)
	var g1 := Node3D.new()
	_part(g1, Vector3(0.052, 0.075, 0.30), Vector3(0, 0.02, 0.06), m_gun)
	_part(g1, Vector3(0.032, 0.032, 0.14), Vector3(0, 0.02, 0.27), m_steel) # suppressor
	_part(g1, Vector3(0.028, 0.16, 0.042), Vector3(0, -0.08, 0.09), m_poly) # mag
	_part(g1, Vector3(0.036, 0.042, 0.065), Vector3(0, 0.075, 0.05), m_poly) # optic
	_part(g1, Vector3(0.014, 0.014, 0.014), Vector3(0, 0.075, 0.075), m_dot)
	_part(g1, Vector3(0.024, 0.032, 0.18), Vector3(0, 0.01, -0.17), m_poly) # stock
	_weapon_mount.add_child(g1); _weapon_models.append(g1)

	# 2: M870 Combat Shotgun (pump wood stock & twin tubes)
	var g2 := Node3D.new()
	_part(g2, Vector3(0.050, 0.072, 0.36), Vector3(0, 0.02, 0.06), m_gun)
	_part(g2, Vector3(0.030, 0.030, 0.38), Vector3(0, 0.045, 0.34), m_steel) # top barrel
	_part(g2, Vector3(0.028, 0.028, 0.30), Vector3(0, 0.008, 0.30), m_gun) # tube mag
	_part(g2, Vector3(0.044, 0.048, 0.16), Vector3(0, 0.002, 0.28), m_wood) # pump forend
	_part(g2, Vector3(0.044, 0.095, 0.24), Vector3(0, -0.02, -0.22), m_wood) # stock
	_weapon_mount.add_child(g2); _weapon_models.append(g2)

	# 3: MK18 Carbine Rifle (quad-rail + curved mag + holo sight)
	var g3 := Node3D.new()
	_part(g3, Vector3(0.052, 0.082, 0.44), Vector3(0, 0.02, 0.08), m_gun)
	_part(g3, Vector3(0.026, 0.026, 0.22), Vector3(0, 0.025, 0.38), m_steel)
	_part(g3, Vector3(0.032, 0.18, 0.058), Vector3(0, -0.09, 0.12), m_poly).rotation.x = -0.18
	_part(g3, Vector3(0.026, 0.075, 0.038), Vector3(0, -0.05, 0.26), m_poly) # foregrip
	_part(g3, Vector3(0.042, 0.050, 0.08), Vector3(0, 0.08, 0.06), m_gun)
	_part(g3, Vector3(0.014, 0.014, 0.014), Vector3(0, 0.082, 0.09), m_dot)
	_part(g3, Vector3(0.038, 0.095, 0.22), Vector3(0, 0.005, -0.24), m_poly)
	_weapon_mount.add_child(g3); _weapon_models.append(g3)

	# 4: M24 Precision Rifle (walnut chassis + long fluted barrel + scope)
	var g4 := Node3D.new()
	_part(g4, Vector3(0.050, 0.075, 0.48), Vector3(0, 0.01, 0.04), m_wood)
	_part(g4, Vector3(0.024, 0.024, 0.56), Vector3(0, 0.038, 0.42), m_steel) # long barrel
	_part(g4, Vector3(0.042, 0.042, 0.28), Vector3(0, 0.095, 0.08), m_gun) # scope tube
	_part(g4, Vector3(0.054, 0.054, 0.04), Vector3(0, 0.095, 0.22), m_steel) # obj bell
	_part(g4, Vector3(0.046, 0.105, 0.26), Vector3(0, -0.02, -0.28), m_wood)
	_weapon_mount.add_child(g4); _weapon_models.append(g4)

	_muzzle_flash = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.18; sm.radial_segments = 6; sm.rings = 4
	_muzzle_flash.mesh = sm
	_muzzle_flash.material_override = _std(Color(1.0, 0.85, 0.35), 0.1, 0.0, Color(1.0, 0.72, 0.18), 5.0)
	_muzzle_flash.position = Vector3(0.0, 0.03, 0.48)
	_muzzle_flash.visible = false
	_weapon_mount.add_child(_muzzle_flash)
	_sync_weapon_vis()


func _std(col: Color, rough: float, met: float = 0.0, em_c: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = met
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em_c; m.emission_energy_multiplier = em_e
	return m


func _part(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func populate_for_map(new_banks: Array[Dictionary], safehouse: Vector3, guard_posts: Array[Dictionary], cop_spawns: Array[Vector3]) -> void:
	for c in get_children():
		c.queue_free()
	banks.clear(); cash_crates.clear(); police_cars.clear(); security_guards.clear(); _tracers.clear()
	safehouse_pos = safehouse
	police_spawn_pts = cop_spawns.duplicate()
	active_heist_bank = ""

	# Bank vault markers + pulsing gold loot stacks!
	var m_gold := _std(Color(0.98, 0.78, 0.18), 0.22, 0.90, Color(1.0, 0.76, 0.14), 1.4)
	for bd in new_banks:
		var bp: Vector3 = bd.pos
		var node := Node3D.new(); node.position = bp; add_child(node)
		for gx in [-0.4, 0.0, 0.4]:
			_part(node, Vector3(0.32, 0.22, 0.56), Vector3(gx, 0.25, 0.0), m_gold)
		var lbl := Label3D.new()
		lbl.text = "%s\n$%d  [E] ROB VAULT" % [str(bd.name).to_upper(), int(bd.payout)]
		lbl.font_size = 24; lbl.pixel_size = 0.008; lbl.modulate = Color(1.0, 0.88, 0.26); lbl.outline_size = 6
		lbl.position = Vector3(0, 1.9, 0); node.add_child(lbl)
		banks.append({
			"id": str(bd.id), "name": str(bd.name), "pos": bp,
			"payout": int(bd.payout), "robbed": false, "node": node, "lbl": lbl, "cooldown": 0.0,
		})

	# Bonus high-value Cash Crates scattered near banks & plazas!
	var m_crate := _std(Color(0.18, 0.68, 0.34), 0.55, 0.1, Color(0.16, 0.85, 0.40), 0.8)
	for i in guard_posts.size():
		var gp: Vector3 = guard_posts[i].pos
		var cpos := gp + Vector3(3.2, 0.35, 2.0)
		var cm := _part(self, Vector3(0.85, 0.62, 0.85), cpos, m_crate)
		cash_crates.append({"pos": cpos, "value": 3500 + (i % 3) * 1500, "taken": false, "node": cm})
		_spawn_security_guard(gp, str(guard_posts[i].get("label", "Security Guard")))

	# Spawn 3 Police Interceptor Cruisers with Flashing Red/Blue Lightbars!
	for ci in mini(3, maxi(1, cop_spawns.size())):
		var cp: Vector3 = cop_spawns[ci % cop_spawns.size()] if not cop_spawns.is_empty() else (safehouse + Vector3(-28, 0.4, -22))
		_spawn_police_cruiser(cp + Vector3(float(ci) * 6.0, 0.0, 0.0), ci)

	stats_changed.emit()


func _spawn_security_guard(pos: Vector3, label: String) -> void:
	var g := Node3D.new(); g.name = "Guard_" + label.replace(" ", "_")
	g.position = pos; add_child(g)
	var m_navy := _std(Color(0.10, 0.15, 0.28), 0.65)
	var m_skin := _std(Color(0.82, 0.64, 0.48), 0.68)
	var m_badge := _std(Color(0.95, 0.80, 0.24), 0.25, 0.90)
	_part(g, Vector3(0.46, 0.68, 0.26), Vector3(0, 1.15, 0), m_navy)
	_part(g, Vector3(0.18, 0.72, 0.18), Vector3(-0.12, 0.42, 0), m_navy)
	_part(g, Vector3(0.18, 0.72, 0.18), Vector3( 0.12, 0.42, 0), m_navy)
	_part(g, Vector3(0.14, 0.56, 0.14), Vector3(-0.30, 1.12, 0), m_navy)
	_part(g, Vector3(0.14, 0.56, 0.14), Vector3( 0.30, 1.12, 0), m_navy)
	var hd := MeshInstance3D.new(); var hsm := SphereMesh.new(); hsm.radius = 0.16; hsm.height = 0.32
	hd.mesh = hsm; hd.material_override = m_skin; hd.position = Vector3(0, 1.66, 0); g.add_child(hd)
	_part(g, Vector3(0.32, 0.10, 0.34), Vector3(0, 1.82, 0.02), m_navy) # cap
	_part(g, Vector3(0.08, 0.08, 0.04), Vector3(0.10, 1.30, 0.14), m_badge)
	security_guards.append({"node": g, "home": pos, "hp": 100.0, "down": false, "down_t": 0.0, "shot_cd": 0.0, "label": label})


func _spawn_police_cruiser(pos: Vector3, idx: int) -> void:
	var c := Node3D.new(); c.name = "PoliceCruiser_%d" % idx
	c.position = pos; add_child(c)
	var m_blk := _std(Color(0.08, 0.09, 0.11), 0.20, 0.72)
	var m_wht := _std(Color(0.95, 0.96, 0.98), 0.22, 0.35)
	var m_bar := _std(Color(0.16, 0.17, 0.20), 0.45, 0.78)
	var m_head := _std(Color(1.0, 0.97, 0.88), 0.15, 0.0, Color(1.0, 0.95, 0.82), 2.8)
	var m_red := _std(Color(1.0, 0.12, 0.12), 0.2, 0.0, Color(1.0, 0.12, 0.12), 4.2)
	var m_blu := _std(Color(0.12, 0.42, 1.0), 0.2, 0.0, Color(0.12, 0.42, 1.0), 4.2)

	var body_sc := load("res://assets/models/lpcars/lp_drift_sedan_body.glb") as PackedScene
	var whl_sc := load("res://assets/models/lpcars/lp_drift_sedan_wheel.glb") as PackedScene
	if body_sc:
		var bi := body_sc.instantiate() as Node3D
		c.add_child(bi)
		for mi in bi.find_children("*", "MeshInstance3D", true, false):
			var mesh_n := mi as MeshInstance3D
			mesh_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mesh_n.mesh:
				for si in mesh_n.mesh.get_surface_count():
					var sm := mesh_n.mesh.surface_get_material(si)
					if sm and sm.resource_name.to_lower().find("body") >= 0:
						mesh_n.set_surface_override_material(si, m_blk)
					elif sm and sm.resource_name.to_lower().find("paint") >= 0:
						mesh_n.set_surface_override_material(si, m_wht)
		if whl_sc:
			for wp in [Vector3(0.756, 0.363, 1.144), Vector3(-0.756, 0.363, 1.144), Vector3(0.756, 0.363, -1.398), Vector3(-0.756, 0.363, -1.398)]:
				var wi := whl_sc.instantiate() as Node3D
				wi.position = wp
				if wp.x < 0.0: wi.rotation.y = PI
				c.add_child(wi)
	else:
		_part(c, Vector3(1.86, 0.60, 4.30), Vector3(0, 0.62, 0), m_blk)
		_part(c, Vector3(1.62, 0.54, 1.95), Vector3(0, 1.16, -0.10), m_wht)

	# White interceptor doors accent + front push bumper + dual headlights + slim roof lightbar
	_part(c, Vector3(1.86, 0.42, 1.48), Vector3(0, 0.66, 0.0), m_wht)
	_part(c, Vector3(1.48, 0.32, 0.14), Vector3(0, 0.52, 2.18), m_bar)
	_part(c, Vector3(0.32, 0.12, 0.06), Vector3(-0.56, 0.72, 2.14), m_head)
	_part(c, Vector3(0.32, 0.12, 0.06), Vector3( 0.56, 0.72, 2.14), m_head)
	_part(c, Vector3(1.16, 0.06, 0.24), Vector3(0.0, 1.44, -0.10), m_bar)
	var lb_r := _part(c, Vector3(0.46, 0.12, 0.20), Vector3(-0.30, 1.50, -0.10), m_red)
	var lb_b := _part(c, Vector3(0.46, 0.12, 0.20), Vector3( 0.30, 1.50, -0.10), m_blu)
	police_cars.append({"node": c, "red": lb_r, "blu": lb_b, "rmat": m_red, "bmat": m_blu, "home": pos, "speed": 0.0, "phase": float(idx) * 1.1, "ram_cd": 0.0})


func select_weapon(slot_1_to_5: int) -> void:
	if slot_1_to_5 == 0:
		active_weapon_idx = -1
	else:
		active_weapon_idx = clampi(slot_1_to_5 - 1, 0, WEAPONS.size() - 1)
	_reload_t = 0.0
	_sync_weapon_vis()
	stats_changed.emit()


func _sync_weapon_vis() -> void:
	if is_instance_valid(_weapon_mount):
		var on_f: bool = _wm != null and bool(_wm.get("on_foot"))
		var busy := false
		if on_f and _wm.get("player_walker"):
			var pw = _wm.get("player_walker")
			busy = (int(pw.get("_action_state")) > 0 or int(pw.get("_sit_state")) > 0)
		_weapon_mount.visible = on_f and active_weapon_idx >= 0 and not busy
	for i in _weapon_models.size():
		if is_instance_valid(_weapon_models[i]):
			_weapon_models[i].visible = (i == active_weapon_idx)


func raise_wanted(stars_add: int, heat_add: float, reason: String) -> void:
	if _crime_cooldown > 0.0 and stars_add < 2:
		return
	_crime_cooldown = 0.8
	wanted_heat = clampf(wanted_heat + heat_add, 0.0, 100.0)
	var target_s := maxi(wanted_stars + stars_add, clampi(int(ceil(wanted_heat / 20.0)), 1, 5))
	wanted_stars = mini(5, target_s)
	if _wm and _wm.get("hud") and _wm.hud.has_method("show_toast"):
		_wm.hud.show_toast("WANTED %s — %s" % ["★".repeat(wanted_stars), reason], 2.6)
	stats_changed.emit()


func fire_active_weapon() -> void:
	if active_weapon_idx < 0 or _fire_cd > 0.0 or _reload_t > 0.0:
		return
	if not _wm or not bool(_wm.get("on_foot")):
		return
	var pw: Node3D = _wm.get("player_walker")
	if not is_instance_valid(pw) or int(pw.get("_action_state")) > 0 or int(pw.get("_sit_state")) > 0:
		return
	if ammo[active_weapon_idx] <= 0:
		start_reload()
		return
	var w: Dictionary = WEAPONS[active_weapon_idx]
	ammo[active_weapon_idx] -= 1
	_fire_cd = float(w.fire_cd)
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
		_muzzle_t = 0.06
	if is_instance_valid(_weapon_mount):
		_weapon_mount.position.z = 0.28 # crisp recoil kick

	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var space := get_world_3d().direct_space_state
	for _p in int(w.pellets):
		var sp := float(w.spread)
		var dir := (fwd + Vector3(randf_range(-sp, sp), randf_range(-sp, sp), randf_range(-sp, sp))).normalized()
		var end_pt := origin + dir * float(w.range)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, end_pt, 3))
		var target_pt: Vector3 = hit.position if not hit.is_empty() else end_pt
		_spawn_tracer(_weapon_mount.global_position if is_instance_valid(_weapon_mount) else origin, target_pt)
		# Check arcade takedowns on Security Guards & NPCs near ray segment!
		_check_hit_actors(origin, target_pt, float(w.dmg))
		# Check shoot-open cash crates!
		for cr in cash_crates:
			if not bool(cr.taken) and (cr.pos as Vector3).distance_to(target_pt) < 1.8:
				_collect_crate(cr)

	var nm = _wm.get("npc_manager") if _wm else null
	if nm and nm.has_method("alert_panic"):
		nm.alert_panic(origin, 48.0, "Gunshot")

	if wanted_stars == 0:
		raise_wanted(1, 20.0, "Weapon fired in public")
	else:
		wanted_heat = minf(100.0, wanted_heat + 6.0)
	stats_changed.emit()


func _check_hit_actors(a: Vector3, b: Vector3, dmg: float) -> void:
	var ab := b - a
	var ab2 := maxf(0.001, ab.length_squared())
	for sg in security_guards:
		if bool(sg.down): continue
		var gp: Vector3 = (sg.node as Node3D).global_position + Vector3(0, 1.0, 0)
		var t := clampf((gp - a).dot(ab) / ab2, 0.0, 1.0)
		if (a + ab * t).distance_to(gp) < 0.85:
			sg.hp = float(sg.hp) - dmg
			if float(sg.hp) <= 0.0:
				sg.down = true; sg.down_t = 18.0
				(sg.node as Node3D).rotation.x = PI * 0.48
				cash += 500; rep_xp += 120
				raise_wanted(1, 28.0, "Guard knocked out (+$500)")
	var nm = _wm.get("npc_manager") if _wm else null
	if nm and nm.has_method("_trigger_npc_fall"):
		for npc in nm.get("npcs"):
			if int(npc.state) != 0: continue
			var np: Vector3 = (npc.node as Node3D).global_position + Vector3(0, 0.9, 0)
			var t2 := clampf((np - a).dot(ab) / ab2, 0.0, 1.0)
			if (a + ab * t2).distance_to(np) < 0.82:
				nm._trigger_npc_fall(npc, ab.normalized() * 6.0 + Vector3(0, 3.2, 0), true)
				cash += 150; rep_xp += 40
				raise_wanted(1, 24.0, "Assault (+$150)")
				break


func _spawn_tracer(from_p: Vector3, to_p: Vector3) -> void:
	var d := to_p - from_p
	var ln := d.length()
	if ln < 0.2: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.03, 0.03, ln)
	mi.mesh = bm; mi.material_override = _std(Color(1.0, 0.90, 0.45), 0.1, 0.0, Color(1.0, 0.84, 0.28), 3.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir := d / ln
	var safe_up := Vector3.FORWARD if absf(dir.y) > 0.96 else Vector3.UP
	var xf := Transform3D().looking_at(-dir, safe_up)
	xf.origin = (from_p + to_p) * 0.5
	mi.global_transform = xf
	add_child(mi)
	_tracers.append({"node": mi, "t": 0.08})


func start_reload() -> void:
	if active_weapon_idx < 0 or _reload_t > 0.0:
		return
	var w: Dictionary = WEAPONS[active_weapon_idx]
	if ammo[active_weapon_idx] >= int(w.mag):
		return
	_reload_t = float(w.reload)
	if _wm and _wm.get("hud") and _wm.hud.has_method("show_toast"):
		_wm.hud.show_toast("Reloading %s..." % str(w.name), 1.2)


func try_interact_heist(actor_pos: Vector3) -> bool:
	for b in banks:
		if not bool(b.robbed) and actor_pos.distance_to(b.pos) < 5.2:
			b.robbed = true; b.cooldown = 180.0
			var pay := int(b.payout)
			pending_loot += pay; rep_xp += 500
			active_heist_bank = str(b.name)
			mission_text = "ESCAPE POLICE! Reach Safehouse [H] to bank $%d" % pending_loot
			(b.lbl as Label3D).text = "%s\nVAULT EMPTY (RESETTING)" % str(b.name).to_upper()
			raise_wanted(3, 62.0, "%s HEIST! Escape to Safehouse ($%d)" % [str(b.name), pay])
			var nm_h = _wm.get("npc_manager") if _wm else null
			if nm_h and nm_h.has_method("alert_panic"):
				nm_h.alert_panic(b.pos, 65.0, "Heist")
			stats_changed.emit()
			return true
	for cr in cash_crates:
		if not bool(cr.taken) and actor_pos.distance_to(cr.pos) < 3.6:
			_collect_crate(cr)
			return true
	return false


func _collect_crate(cr: Dictionary) -> void:
	if bool(cr.taken): return
	cr.taken = true
	if is_instance_valid(cr.node): (cr.node as Node3D).visible = false
	cash += int(cr.value); rep_xp += 180
	if _wm and _wm.get("hud") and _wm.hud.has_method("show_toast"):
		_wm.hud.show_toast("Cash Crate Secured: +$%d!" % int(cr.value), 2.4)
	stats_changed.emit()


func get_nearest_heist_prompt(actor_pos: Vector3) -> String:
	for b in banks:
		if not bool(b.robbed) and actor_pos.distance_to(b.pos) < 5.2:
			return "[E] Rob %s Vault ($%d)" % [str(b.name), int(b.payout)]
	for cr in cash_crates:
		if not bool(cr.taken) and actor_pos.distance_to(cr.pos) < 3.6:
			return "[E] Grab Cash Crate ($%d)" % int(cr.value)
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if not _wm or not bool(_wm.get("on_foot")):
		return
	var hud = _wm.get("hud")
	if hud and hud.has_method("is_modal_open") and hud.is_modal_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			select_weapon(int(event.keycode) - int(KEY_0))
			if hud and hud.has_method("show_toast"):
				hud.show_toast("Equipped: %s" % str(WEAPONS[active_weapon_idx].name), 1.4)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_0:
			select_weapon(0)
			if hud and hud.has_method("show_toast"):
				hud.show_toast("Weapon Holstered", 1.2)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R and active_weapon_idx >= 0:
			start_reload()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire_active_weapon()


func _process(delta: float) -> void:
	_fire_cd = maxf(0.0, _fire_cd - delta)
	_crime_cooldown = maxf(0.0, _crime_cooldown - delta)
	_police_tick += delta
	_sync_weapon_vis()

	if _muzzle_t > 0.0:
		_muzzle_t -= delta
		if _muzzle_t <= 0.0 and is_instance_valid(_muzzle_flash):
			_muzzle_flash.visible = false
	if is_instance_valid(_weapon_mount):
		_weapon_mount.position.z = lerpf(_weapon_mount.position.z, 0.36, clampf(delta * 16.0, 0.0, 1.0))

	if _reload_t > 0.0:
		_reload_t -= delta
		if _reload_t <= 0.0 and active_weapon_idx >= 0:
			ammo[active_weapon_idx] = int(WEAPONS[active_weapon_idx].mag)
			stats_changed.emit()

	# Full-auto fire when holding LMB on foot
	if _wm and bool(_wm.get("on_foot")) and active_weapon_idx >= 0 and bool(WEAPONS[active_weapon_idx].auto):
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			fire_active_weapon()

	# Clean tracers
	var kept: Array[Dictionary] = []
	for tr in _tracers:
		tr.t = float(tr.t) - delta
		if float(tr.t) <= 0.0:
			if is_instance_valid(tr.node): (tr.node as Node3D).queue_free()
		else:
			kept.append(tr)
	_tracers = kept

	if not _wm: return
	var actor: Node3D = _wm.get("player_walker") if bool(_wm.get("on_foot")) else _wm.get("player_car")
	if not is_instance_valid(actor): return

	# Safehouse loot delivery!
	if pending_loot > 0 and actor.global_position.distance_to(safehouse_pos) < 12.0:
		cash += pending_loot; rep_xp += 400
		if _wm.get("hud") and _wm.hud.has_method("show_toast"):
			_wm.hud.show_toast("HEIST COMPLETE! Banked $%d at Safehouse!" % pending_loot, 3.8)
		pending_loot = 0; active_heist_bank = ""; wanted_stars = 0; wanted_heat = 0.0
		mission_text = "Visit a Bank Vault [$] or Cash Crate for a heist!"
		stats_changed.emit()

	# Cooldown & reset banks
	for b in banks:
		if bool(b.robbed):
			b.cooldown = float(b.cooldown) - delta
			if float(b.cooldown) <= 0.0:
				b.robbed = false
				(b.lbl as Label3D).text = "%s\n$%d  [E] ROB VAULT" % [str(b.name).to_upper(), int(b.payout)]

	# Police Cruiser Lightbar Flashing & Active Chase AI!
	for pc in police_cars:
		var node: Node3D = pc.node
		if not is_instance_valid(node): continue
		var chasing := (wanted_stars > 0)
		var blink := fmod(_police_tick * 7.5 + float(pc.phase), 1.0) < 0.5
		(pc.rmat as StandardMaterial3D).emission_energy_multiplier = 4.6 if (chasing and blink) else 0.4
		(pc.bmat as StandardMaterial3D).emission_energy_multiplier = 4.6 if (chasing and not blink) else 0.4
		pc.ram_cd = maxf(0.0, float(pc.ram_cd) - delta)
		if chasing:
			var to_p := actor.global_position - node.global_position
			to_p.y = 0.0
			var dist := to_p.length()
			if dist > 6.5:
				var dir := to_p / dist
				var spd := lerpf(10.0, 22.0, clampf(float(wanted_stars) / 5.0, 0.0, 1.0))
				node.global_position += dir * spd * delta
				var tgt_y := actor.global_position.y - 0.15
				var cur_mid := str(_wm.get("current_map_id")) if _wm else ""
				if cur_mid == "manhattan":
					tgt_y = 0.08
				elif cur_mid == "suncrest":
					var tr = _wm.get("terrain")
					if tr and tr.data:
						var gh: float = tr.data.get_height(node.global_position)
						if not is_nan(gh):
							tgt_y = gh + 0.08
				elif _wm:
					tgt_y = 140.08
				node.global_position.y = lerpf(node.global_position.y, tgt_y, clampf(delta * 4.5, 0.0, 1.0))
				node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))
			elif float(pc.ram_cd) <= 0.0:
				pc.ram_cd = 1.8
				damage_player(8.0 + float(wanted_stars) * 2.0, "Police pursuit!")

	# Security Guard Chase & Stun-Burst Defense
	for sg in security_guards:
		if bool(sg.down):
			sg.down_t = float(sg.down_t) - delta
			if float(sg.down_t) <= 0.0:
				sg.down = false; sg.hp = 100.0; (sg.node as Node3D).rotation.x = 0.0
			continue
		var gn: Node3D = sg.node
		var d_g := gn.global_position.distance_to(actor.global_position)
		if wanted_stars > 0 and d_g < 28.0:
			var to_a := actor.global_position - gn.global_position; to_a.y = 0.0
			if to_a.length_squared() > 0.1:
				gn.rotation.y = lerp_angle(gn.rotation.y, atan2(to_a.x, to_a.z), clampf(delta * 6.0, 0.0, 1.0))
			sg.shot_cd = float(sg.shot_cd) - delta
			if float(sg.shot_cd) <= 0.0:
				sg.shot_cd = 1.25
				_spawn_tracer(gn.global_position + Vector3(0, 1.2, 0), actor.global_position + Vector3(0, 0.9, 0))
				damage_player(5.0, "Security engaged!")

	# Passive Wanted star decay when far from police
	if wanted_stars > 0:
		var closest_cop := 999.0
		for pc in police_cars:
			closest_cop = minf(closest_cop, (pc.node as Node3D).global_position.distance_to(actor.global_position))
		if closest_cop > 68.0:
			wanted_heat = maxf(0.0, wanted_heat - delta * 2.8)
			var new_s := clampi(int(ceil(wanted_heat / 20.0)), 0, 5)
			if new_s < wanted_stars:
				wanted_stars = new_s
				if wanted_stars == 0:
					if _wm.get("hud") and _wm.hud.has_method("show_toast"):
						_wm.hud.show_toast("Escaped police! Wanted cleared.", 2.6)
				stats_changed.emit()


func damage_player(amount: float, _src: String) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		health = 100.0
		wanted_stars = 0; wanted_heat = 0.0; pending_loot = 0; active_heist_bank = ""
		cash = maxi(0, cash - 500)
		mission_text = "Recovered at Hospital — visit a Bank [$] for a heist!"
		if _wm:
			if _wm.has_method("respawn_current_map"):
				_wm.respawn_current_map()
			else:
				_wm.warp_downtown()
			if _wm.get("hud") and _wm.hud.has_method("show_toast"):
				_wm.hud.show_toast("BUSTED / HOSPITAL RECOVERY (-$500). Wanted cleared.", 3.6)
	stats_changed.emit()
