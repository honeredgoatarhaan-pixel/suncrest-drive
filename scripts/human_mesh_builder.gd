extends RefCounted
class_name HumanMeshBuilder

# Blender GLB Rig & Skeleton3D Animator for Alpine Apex Drive:
# - Main Player ("Dave"): res://assets/models/dave_hero.glb (with baked Walk anim + 38-bone Skeleton3D)
# - Pedestrians, Playing Kids & Shopkeepers/Vendors: res://assets/models/npc_lowpoly.glb (customized PBR outfits)

static var _hero_scene: PackedScene = null
static var _npc_scene: PackedScene = null
static var _tucked_npc_mesh: ArrayMesh = null


static func _get_tucked_npc_mesh(orig: Mesh) -> ArrayMesh:
	if _tucked_npc_mesh != null:
		return _tucked_npc_mesh
	if not (orig is ArrayMesh):
		return null
	var src := orig as ArrayMesh
	var dst := ArrayMesh.new()
	# npc_lowpoly.glb's Blender mesh already rests in relaxed A-pose (hands at y=0.62..1.01, x=+-0.60).
	# Its clavicle/arm bones have a 0.1x scale mismatch, so we tuck arm vertices gently inward once at load!
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var sname := str(src.surface_get_name(si))
		var sl := sname.to_lower()
		if sl == "npcskin" or sl == "npcshirt":
			var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			for vi in vs.size():
				var v: Vector3 = vs[vi]
				var ax := absf(v.x)
				if ax > 0.19 and v.y < 1.32:
					var side := 1.0 if v.x > 0.0 else -1.0
					var pivot := Vector3(side * 0.19, 1.24, 0.0)
					var w := clampf((ax - 0.19) / 0.14, 0.0, 1.0)
					var ang := -side * 0.44 * w
					var rel := v - pivot
					var cs := cos(ang); var sn := sin(ang)
					vs[vi] = pivot + Vector3(rel.x * cs - rel.y * sn, rel.x * sn + rel.y * cs, rel.z)
					if vi < ns.size():
						var n: Vector3 = ns[vi]
						ns[vi] = Vector3(n.x * cs - n.y * sn, n.x * sn + n.y * cs, n.z).normalized()
			arrays[Mesh.ARRAY_VERTEX] = vs
			if not ns.is_empty():
				arrays[Mesh.ARRAY_NORMAL] = ns
		dst.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays)
		dst.surface_set_name(si, sname)
		var mat := src.surface_get_material(si)
		if mat:
			dst.surface_set_material(si, mat)
	_tucked_npc_mesh = dst
	return _tucked_npc_mesh


static func _get_hero_scene() -> PackedScene:
	if _hero_scene == null:
		_hero_scene = ResourceLoader.load("res://assets/models/dave_hero.glb") as PackedScene
	return _hero_scene


static func _get_npc_scene() -> PackedScene:
	if _npc_scene == null:
		_npc_scene = ResourceLoader.load("res://assets/models/npc_lowpoly.glb") as PackedScene
	return _npc_scene


static func _find_first(root: Node, cls_check: Callable) -> Node:
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if cls_check.call(n):
			return n
		for c in n.get_children():
			stack.append(c)
	return null


static func _find_all_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			out.append(n as MeshInstance3D)
		for c in n.get_children():
			stack.append(c)
	return out


static func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _cache_bone(skel: Skeleton3D, bname: String) -> Dictionary:
	if skel == null:
		return {"idx": -1}
	var idx := skel.find_bone(bname)
	if idx < 0:
		return {"idx": -1}
	var rest_b := skel.get_bone_rest(idx).basis
	var grest_q := skel.get_bone_global_rest(idx).basis.get_rotation_quaternion()
	return {
		"idx": idx,
		"rest_q": rest_b.get_rotation_quaternion(),
		"rest_o": skel.get_bone_rest(idx).origin,
		"grest_q": grest_q,
		"grest_inv": grest_q.inverse(),
	}


static func _pose_bone_skel(skel: Skeleton3D, binfo: Dictionary, q_skel: Quaternion, prev_quats: Dictionary = {}, blend: float = 1.0) -> void:
	var idx: int = int(binfo.get("idx", -1))
	if idx < 0:
		return
	var q_local: Quaternion = (binfo.grest_inv as Quaternion) * q_skel * (binfo.grest_q as Quaternion)
	var target_q: Quaternion = (binfo.rest_q as Quaternion) * q_local
	# ozz-animation style quaternion SLERP pose blending so state transitions never hard-snap
	if blend < 0.999 and prev_quats.has(idx):
		var cur_q: Quaternion = prev_quats[idx]
		if cur_q.dot(target_q) < 0.0:
			target_q = -target_q
		target_q = cur_q.slerp(target_q, clampf(blend, 0.05, 1.0)).normalized()
	prev_quats[idx] = target_q
	skel.set_bone_pose_rotation(idx, target_q)


static func build_character_rig(cfg: Dictionary) -> Dictionary:
	var root := Node3D.new()
	var is_hero: bool = bool(cfg.get("is_hero", false))
	var is_kid: bool = bool(cfg.get("is_kid", false))
	var vis_range: float = float(cfg.get("vis_range", 0.0))
	var shadow_list: Array = []

	var model_holder := Node3D.new()
	model_holder.name = "CharacterGLB"
	if is_kid:
		model_holder.scale = Vector3.ONE * 0.78
	root.add_child(model_holder)

	var ps: PackedScene = _get_hero_scene() if is_hero else _get_npc_scene()
	var inst: Node3D = null
	var skel: Skeleton3D = null
	var anim_player: AnimationPlayer = null
	if ps:
		inst = ps.instantiate() as Node3D
		if inst:
			model_holder.add_child(inst)
			skel = _find_first(inst, func(n): return n is Skeleton3D) as Skeleton3D
			anim_player = _find_first(inst, func(n): return n is AnimationPlayer) as AnimationPlayer
			if anim_player and anim_player.has_animation("Walk"):
				var anim_res: Animation = anim_player.get_animation("Walk")
				if anim_res:
					anim_res.loop_mode = Animation.LOOP_LINEAR
			var meshes := _find_all_meshes(inst)
			for mi in meshes:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if vis_range > 0.1:
					mi.visibility_range_end = vis_range
				shadow_list.append(mi)
				if not is_hero and mi.mesh:
					var tucked := _get_tucked_npc_mesh(mi.mesh)
					if tucked != null:
						mi.mesh = tucked
					var skin_col: Color = cfg.get("skin", Color(0.80, 0.59, 0.44))
					var hair_col: Color = cfg.get("hair", Color(0.08, 0.06, 0.05))
					var shirt_col: Color = cfg.get("jacket", cfg.get("shirt", Color(0.18, 0.52, 0.86))) if bool(cfg.get("has_jacket", false)) else cfg.get("shirt", Color(0.18, 0.52, 0.86))
					var pants_col: Color = cfg.get("pants", Color(0.14, 0.16, 0.22))
					var shoe_col: Color = cfg.get("shoe", Color(0.92, 0.92, 0.94))
					var mat_map := {
						"npcskin": _make_mat(skin_col, 0.68),
						"npchair": _make_mat(hair_col, 0.62),
						"npcshirt": _make_mat(shirt_col, 0.72),
						"npcpants": _make_mat(pants_col, 0.78),
						"npcshoes": _make_mat(shoe_col, 0.46),
					}
					for si in mi.mesh.get_surface_count():
						var sname: String = str(mi.mesh.surface_get_name(si)).to_lower()
						var bmat := mi.mesh.surface_get_material(si)
						var mname: String = (str(bmat.resource_name).to_lower() if bmat else "")
						for k in mat_map.keys():
							if k in sname or k in mname:
								mi.set_surface_override_material(si, mat_map[k])
								break

	# Proxy pivots matching existing animation API across PlayerWalker, NpcManager, and CityDistrict
	var head := Node3D.new(); head.name = "HeadProxy"; head.position = Vector3(0.0, 1.52, 0.0); root.add_child(head)
	var arm_l := Node3D.new(); arm_l.name = "ArmLProxy"; root.add_child(arm_l)
	var elbow_l := Node3D.new(); elbow_l.name = "ElbowLProxy"; arm_l.add_child(elbow_l)
	var arm_r := Node3D.new(); arm_r.name = "ArmRProxy"; root.add_child(arm_r)
	var elbow_r := Node3D.new(); elbow_r.name = "ElbowRProxy"; arm_r.add_child(elbow_r)
	var leg_l := Node3D.new(); leg_l.name = "LegLProxy"; root.add_child(leg_l)
	var knee_l := Node3D.new(); knee_l.name = "KneeLProxy"; leg_l.add_child(knee_l)
	var leg_r := Node3D.new(); leg_r.name = "LegRProxy"; root.add_child(leg_r)
	var knee_r := Node3D.new(); knee_r.name = "KneeRProxy"; leg_r.add_child(knee_r)

	var bones := {}
	if skel:
		if is_hero:
			bones = {
				"torso": _cache_bone(skel, "Torso"),
				"chest": _cache_bone(skel, "Chest"),
				"head": _cache_bone(skel, "Head"),
				"arm_l": _cache_bone(skel, "Upper Arm.L"),
				"elbow_l": _cache_bone(skel, "Lower Arm.L"),
				"arm_r": _cache_bone(skel, "Upper Arm.R"),
				"elbow_r": _cache_bone(skel, "Lower Arm.R"),
				"leg_l": _cache_bone(skel, "Upper Leg.L"),
				"knee_l": _cache_bone(skel, "Lower Leg.L"),
				"leg_r": _cache_bone(skel, "Upper Leg.R"),
				"knee_r": _cache_bone(skel, "Lower Leg.R"),
				"foot_ctrl_l": _cache_bone(skel, "Leg Control.L"),
				"foot_ctrl_r": _cache_bone(skel, "Leg Control.R"),
			}
		else:
			bones = {
				"torso": _cache_bone(skel, "Bone.001"),
				"head": _cache_bone(skel, "Bone.022"),
				"arm_l": _cache_bone(skel, "Bone.024"),
				"elbow_l": _cache_bone(skel, "Bone.015"),
				"arm_r": _cache_bone(skel, "Bone.025"),
				"elbow_r": _cache_bone(skel, "Bone.019"),
				"leg_l": _cache_bone(skel, "Bone.004"),
				"knee_l": _cache_bone(skel, "Bone.007"),
				"leg_r": _cache_bone(skel, "Bone.005"),
				"knee_r": _cache_bone(skel, "Bone.011"),
			}

	var rig := {
		"root": root,
		"model": inst,
		"skel": skel,
		"anim": anim_player,
		"is_hero": is_hero,
		"bones": bones,
		"head": head,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"elbow_l": elbow_l,
		"elbow_r": elbow_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"knee_l": knee_l,
		"knee_r": knee_r,
		"shadow_meshes": shadow_list,
		"prev_quats": {},
		"last_mode": "",
	}
	pose_skeleton(rig, "idle", 0.0)
	return rig


static func pose_skeleton(rig: Dictionary, mode: String, walk_speed: float = 0.0) -> void:
	var skel: Skeleton3D = rig.get("skel", null)
	if skel == null:
		return
	var is_hero: bool = bool(rig.get("is_hero", false))
	var ap: AnimationPlayer = rig.get("anim", null)
	var b: Dictionary = rig.get("bones", {})
	var pq: Dictionary = rig.get("prev_quats", {})
	var last_m: String = str(rig.get("last_mode", ""))
	var blend_a: float = 0.24 if (last_m != "" and last_m != mode) else 0.55

	if is_hero:
		if mode == "walk" and walk_speed > 0.25 and ap and ap.has_animation("Walk"):
			if not ap.is_playing() or ap.current_animation != "Walk":
				skel.reset_bone_poses()
				pq.clear()
				ap.play("Walk", 0.18)
			ap.speed_scale = clampf(walk_speed / 2.4, 0.85, 2.75)
			rig["last_mode"] = "walk"
			return
		if ap and ap.is_playing():
			ap.stop(true)
		if last_m == "walk":
			skel.reset_bone_poses()
			pq.clear()
			blend_a = 1.0

		var arm_l: Node3D = rig.arm_l
		var arm_r: Node3D = rig.arm_r
		var elb_l: Node3D = rig.elbow_l
		var elb_r: Node3D = rig.elbow_r
		var leg_l: Node3D = rig.leg_l
		var leg_r: Node3D = rig.leg_r
		var knee_l: Node3D = rig.knee_l
		var knee_r: Node3D = rig.knee_r
		var head: Node3D = rig.head

		# Dave rest upper arms are ~38 deg out from vertical; -0.50/+0.50 around +Z brings them to ~10 deg beside hips!
		var q_arm_l := Quaternion(Vector3.RIGHT, arm_l.rotation.x) * Quaternion(Vector3.BACK, -0.50 - arm_l.rotation.z)
		var q_arm_r := Quaternion(Vector3.RIGHT, arm_r.rotation.x) * Quaternion(Vector3.BACK, 0.50 + arm_r.rotation.z)
		if mode == "sit":
			_pose_bone_skel(skel, b.get("leg_l", {}), Quaternion(Vector3.RIGHT, -1.42), pq, blend_a)
			_pose_bone_skel(skel, b.get("leg_r", {}), Quaternion(Vector3.RIGHT, -1.42), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_l", {}), Quaternion(Vector3.RIGHT, 1.38), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_r", {}), Quaternion(Vector3.RIGHT, 1.38), pq, blend_a)
			_pose_bone_skel(skel, b.get("chest", {}), Quaternion(Vector3.RIGHT, -0.06), pq, blend_a)
			q_arm_l = Quaternion(Vector3.RIGHT, -0.36) * Quaternion(Vector3.BACK, -0.44)
			q_arm_r = Quaternion(Vector3.RIGHT, -0.36) * Quaternion(Vector3.BACK, 0.44)
			for fk in ["foot_ctrl_l", "foot_ctrl_r"]:
				var fci: Dictionary = b.get(fk, {})
				var idx: int = int(fci.get("idx", -1))
				if idx >= 0:
					skel.set_bone_pose_position(idx, (fci.rest_o as Vector3) + Vector3(0.0, 2.2, 2.15))
		elif mode == "sleep":
			_pose_bone_skel(skel, b.get("head", {}), Quaternion(Vector3.RIGHT, -0.18), pq, blend_a)
			_pose_bone_skel(skel, b.get("leg_l", {}), Quaternion(Vector3.RIGHT, -0.08), pq, blend_a)
			_pose_bone_skel(skel, b.get("leg_r", {}), Quaternion(Vector3.RIGHT, -0.05), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_l", {}), Quaternion(Vector3.RIGHT, 0.14), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_r", {}), Quaternion(Vector3.RIGHT, 0.08), pq, blend_a)
			q_arm_l = Quaternion(Vector3.RIGHT, -0.22) * Quaternion(Vector3.BACK, -0.54)
			q_arm_r = Quaternion(Vector3.RIGHT, -0.20) * Quaternion(Vector3.BACK, 0.54)
		elif mode == "tea":
			_pose_bone_skel(skel, b.get("chest", {}), Quaternion(Vector3.RIGHT, -0.06), pq, blend_a)
			q_arm_r = Quaternion(Vector3.RIGHT, arm_r.rotation.x) * Quaternion(Vector3.BACK, 0.42)
		elif mode == "shower":
			_pose_bone_skel(skel, b.get("head", {}), Quaternion(Vector3.RIGHT, 0.16), pq, blend_a)
		else:
			if last_m == "sit":
				for fk in ["foot_ctrl_l", "foot_ctrl_r"]:
					var fci2: Dictionary = b.get(fk, {})
					var idx2: int = int(fci2.get("idx", -1))
					if idx2 >= 0:
						skel.set_bone_pose_position(idx2, fci2.rest_o as Vector3)
			_pose_bone_skel(skel, b.get("chest", {}), Quaternion.IDENTITY, pq, blend_a)
			_pose_bone_skel(skel, b.get("leg_l", {}), Quaternion(Vector3.RIGHT, leg_l.rotation.x), pq, blend_a)
			_pose_bone_skel(skel, b.get("leg_r", {}), Quaternion(Vector3.RIGHT, leg_r.rotation.x), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_l", {}), Quaternion(Vector3.RIGHT, knee_l.rotation.x), pq, blend_a)
			_pose_bone_skel(skel, b.get("knee_r", {}), Quaternion(Vector3.RIGHT, knee_r.rotation.x), pq, blend_a)
			_pose_bone_skel(skel, b.get("head", {}), Quaternion(Vector3.RIGHT, head.rotation.x) * Quaternion(Vector3.UP, head.rotation.y), pq, blend_a)

		_pose_bone_skel(skel, b.get("arm_l", {}), q_arm_l, pq, blend_a)
		_pose_bone_skel(skel, b.get("arm_r", {}), q_arm_r, pq, blend_a)
		_pose_bone_skel(skel, b.get("elbow_l", {}), Quaternion(Vector3.RIGHT, elb_l.rotation.x), pq, blend_a)
		_pose_bone_skel(skel, b.get("elbow_r", {}), Quaternion(Vector3.RIGHT, elb_r.rotation.x), pq, blend_a)
		rig["last_mode"] = mode
		return

	# LowPoly Blender NPC rig posing directly from proxy joints with SLERP smoothing (skip idle redundant resets!)
	if mode == "idle" and last_m == "idle":
		return
	var npc_blend: float = 0.28 if last_m != "" else 1.0
	var n_al: Node3D = rig.arm_l
	var n_ar: Node3D = rig.arm_r
	var n_el: Node3D = rig.elbow_l
	var n_er: Node3D = rig.elbow_r
	var n_ll: Node3D = rig.leg_l
	var n_lr: Node3D = rig.leg_r
	var n_kl: Node3D = rig.knee_l
	var n_kr: Node3D = rig.knee_r

	# NPC arm bones have a 0.1x pivot scale mismatch in the source .blend — arms are tucked cleanly in mesh vertices above!
	# Keep torso & legs animated cleanly via Skeleton3D without distorting the arms.
	_pose_bone_skel(skel, b.get("leg_l", {}), Quaternion(Vector3.RIGHT, n_ll.rotation.x), pq, npc_blend)
	_pose_bone_skel(skel, b.get("leg_r", {}), Quaternion(Vector3.RIGHT, n_lr.rotation.x), pq, npc_blend)
	_pose_bone_skel(skel, b.get("knee_l", {}), Quaternion(Vector3.RIGHT, n_kl.rotation.x), pq, npc_blend)
	_pose_bone_skel(skel, b.get("knee_r", {}), Quaternion(Vector3.RIGHT, n_kr.rotation.x), pq, npc_blend)
	rig["last_mode"] = mode
