extends Node3D
class_name VoxelObstacles

# Runtime-safe VoxelObstacles:
# - On custom Godot builds with Zylann's C++ Voxel module: uses real VoxelTerrain + VoxelViewer + carving.
# - On stock Godot 4.7 Android/mobile builds (Option A): falls back seamlessly to breakable BoxMesh
#   chevron guardrails & smash bonus crates with zero compile-time Voxel class dependencies!

var has_voxel_module: bool = false
var voxel_terrain: Node3D = null
var voxel_tool: Object = null
var viewer: Node3D = null
var _pending: Array[Dictionary] = []
var _fallback_root: Node3D = null
var _fallback_blocks: Array[Dictionary] = []
var _flush_cd: float = 0.0
var _box_mesh: BoxMesh = null
var _mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_to_group("voxel_obstacles")
	has_voxel_module = ClassDB.class_exists("VoxelTerrain") and ClassDB.class_exists("VoxelBlockyLibrary")
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	for col in [
		Color.TRANSPARENT,
		Color(0.95, 0.22, 0.20),
		Color(0.96, 0.96, 0.98),
		Color(0.54, 0.34, 0.18),
		Color(0.94, 0.97, 1.0),
		Color(0.98, 0.72, 0.16),
	]:
		_mats.append(_make_mat(col))
	if has_voxel_module:
		_build_voxel_world()
	else:
		_fallback_root = Node3D.new()
		_fallback_root.name = "FallbackBreakableObstacles"
		add_child(_fallback_root)
		print("VoxelObstacles: using lightweight fallback obstacles (no C++ Voxel module)")


func _build_voxel_world() -> void:
	var lib: Object = ClassDB.instantiate("VoxelBlockyLibrary")
	for i in range(_mats.size()):
		if i == 0:
			lib.call("add_model", ClassDB.instantiate("VoxelBlockyModelEmpty"))
		else:
			var m: Object = ClassDB.instantiate("VoxelBlockyModelCube")
			m.call("set_material_override", 0, _mats[i])
			lib.call("add_model", m)
	lib.call("bake")

	var mesher: Object = ClassDB.instantiate("VoxelMesherBlocky")
	mesher.set("library", lib)

	var gen: Object = ClassDB.instantiate("VoxelGeneratorFlat")
	gen.set("channel", 0) # VoxelBuffer.CHANNEL_TYPE == 0
	gen.set("height", -64)

	voxel_terrain = ClassDB.instantiate("VoxelTerrain") as Node3D
	voxel_terrain.name = "AlpineVoxelTerrain"
	voxel_terrain.set("mesher", mesher)
	voxel_terrain.set("generator", gen)
	voxel_terrain.set("collision_layer", 1)
	voxel_terrain.set("collision_mask", 3)
	voxel_terrain.set("max_view_distance", 84)
	add_child(voxel_terrain)

	viewer = ClassDB.instantiate("VoxelViewer") as Node3D
	viewer.set("view_distance", 76)
	add_child(viewer)

	voxel_tool = voxel_terrain.call("get_voxel_tool")


func populate_along_road(road_pts: Array, terrain: Node3D) -> void:
	if road_pts.is_empty():
		return
	var placements: Array[Dictionary] = []
	# Curve Chevron Guardrails safely outside 7.8m tarmac shoulder (x = side * 8.8m)
	for i in range(6, road_pts.size() - 6, 10):
		var a: Vector3 = road_pts[i - 2]
		var b: Vector3 = road_pts[i]
		var c: Vector3 = road_pts[i + 2]
		var tan_v := (c - a).normalized()
		var side := tan_v.cross(Vector3.UP).normalized()
		var curve_sign := signf((b - a).cross(c - b).y)
		if absf(curve_sign) < 0.01:
			curve_sign = 1.0
		var edge_p := b + side * (8.8 * curve_sign)
		var gh: float = float(terrain.data.get_height(edge_p))
		if is_nan(gh):
			gh = b.y
		var bx := int(round(edge_p.x))
		var by := int(round(gh))
		var bz := int(round(edge_p.z))
		for k in range(-1, 2):
			var px := bx + int(round(tan_v.x * float(k)))
			var pz := bz + int(round(tan_v.z * float(k)))
			placements.append({"pos": Vector3i(px, by + 1, pz), "id": 1 if ((k + i) % 2 == 0) else 2})
			placements.append({"pos": Vector3i(px, by + 2, pz), "id": 3})

	# Optional Yellow Smash Bonus Crates along turn apex shoulders (never blocking center lane!)
	for i in range(10, road_pts.size() - 10, 18):
		var a: Vector3 = road_pts[i - 1]
		var rp: Vector3 = road_pts[i]
		var c: Vector3 = road_pts[i + 1]
		var side := (c - a).normalized().cross(Vector3.UP).normalized()
		var off := rp + side * (6.2 if (i % 36 == 10) else -6.2)
		var gh: float = float(terrain.data.get_height(off))
		if is_nan(gh):
			gh = rp.y
		var vx := int(round(off.x))
		var vy := int(round(gh))
		var vz := int(round(off.z))
		placements.append({"pos": Vector3i(vx, vy + 1, vz), "id": 5})
		placements.append({"pos": Vector3i(vx, vy + 2, vz), "id": 5})

	if has_voxel_module and voxel_tool:
		_pending.append_array(placements)
	else:
		_build_fallback_blocks(placements)


func _build_fallback_blocks(placements: Array[Dictionary]) -> void:
	if not _fallback_root:
		return
	for ch in _fallback_root.get_children():
		ch.queue_free()
	_fallback_blocks.clear()
	for item in placements:
		var id := int(item.id)
		if id <= 0 or id >= _mats.size():
			continue
		var vp: Vector3i = item.pos
		var wpos := Vector3(float(vp.x), float(vp.y), float(vp.z))
		var mi := MeshInstance3D.new()
		mi.mesh = _box_mesh
		mi.material_override = _mats[id]
		mi.position = wpos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fallback_root.add_child(mi)
		_fallback_blocks.append({"pos": wpos, "node": mi, "broken": false})


func _process(delta: float) -> void:
	if not has_voxel_module or _pending.is_empty() or not voxel_tool:
		return
	_flush_cd -= delta
	if _flush_cd > 0.0:
		return
	_flush_cd = 0.25
	flush_editable_voxels()


func flush_editable_voxels() -> void:
	if not has_voxel_module or _pending.is_empty() or not voxel_tool:
		return
	var remain: Array[Dictionary] = []
	for item in _pending:
		var vp: Vector3i = item.pos
		if bool(voxel_tool.call("is_area_editable", AABB(Vector3(vp), Vector3.ONE))):
			voxel_tool.call("set_voxel", vp, int(item.id))
		else:
			remain.append(item)
	_pending = remain


func _make_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.72
	return mat


func update_viewer_pos(p: Vector3) -> void:
	if viewer and is_instance_valid(viewer):
		viewer.global_position = p


func carve_sphere(world_pos: Vector3, radius: float, spawn_debris: bool = true) -> int:
	var broken := 0
	var r2 := radius * radius
	if has_voxel_module and voxel_tool and voxel_terrain:
		var local_p := voxel_terrain.to_local(world_pos)
		var min_i := Vector3i(floori(local_p.x - radius), floori(local_p.y - radius), floori(local_p.z - radius))
		var max_i := Vector3i(ceili(local_p.x + radius), ceili(local_p.y + radius), ceili(local_p.z + radius))
		if not bool(voxel_tool.call("is_area_editable", AABB(Vector3(min_i), Vector3(max_i - min_i + Vector3i.ONE)))):
			return 0
		for x in range(min_i.x, max_i.x + 1):
			for y in range(min_i.y, max_i.y + 1):
				for z in range(min_i.z, max_i.z + 1):
					if Vector3(x, y, z).distance_squared_to(local_p) <= r2:
						var vp := Vector3i(x, y, z)
						if int(voxel_tool.call("get_voxel", vp)) != 0:
							voxel_tool.call("set_voxel", vp, 0)
							broken += 1
	else:
		for blk in _fallback_blocks:
			if not bool(blk.broken) and (blk.pos as Vector3).distance_squared_to(world_pos) <= r2:
				blk.broken = true
				if is_instance_valid(blk.node):
					(blk.node as Node3D).visible = false
				broken += 1

	if broken > 0 and spawn_debris:
		var vfx = get_tree().get_first_node_in_group("vfx_manager")
		if vfx and vfx.has_method("spawn_smash_debris"):
			vfx.spawn_smash_debris(world_pos, mini(10, broken * 2))
	return broken
