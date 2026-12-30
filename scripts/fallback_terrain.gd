extends Node3D
class_name FallbackTerrain

# Zero-plugin drop-in ground fallback used automatically when the Terrain3D
# GDExtension is unavailable (e.g., Android devices where libterrain.so fails
# to load). Exposes the exact minimal API expected by MountainWorld and city scripts:
#   - data.get_height(pos) / get_region_count() / get_regions_active()
#   - data.update_maps() / calc_height_range() / import_images()
#   - set_collision_target() / set_clipmap_target() / generate_nav_mesh_source_geometry()
#   - build_ground(base_y, soc_center, soc_yaw, pit_y, roads)

class FallbackData:
	extends RefCounted
	var base_y: float = 33.5
	var has_pit: bool = false
	var pit_center: Vector3 = Vector3.ZERO
	var pit_inv_basis: Basis = Basis.IDENTITY
	var pit_half: float = 62.6
	var pit_y: float = 29.0

	func get_height(pos: Vector3) -> float:
		if has_pit:
			var lp: Vector3 = pit_inv_basis * Vector3(pos.x - pit_center.x, 0.0, pos.z - pit_center.z)
			if absf(lp.x) < pit_half and absf(lp.z) < pit_half:
				return pit_y
		return base_y

	func get_region_count() -> int:
		return 1

	func get_regions_active() -> Array:
		return []

	func update_maps(_t: int = 0, _a: bool = false, _b: bool = false) -> void:
		pass

	func calc_height_range(_force: bool = false) -> void:
		pass

	func import_images(_imgs: Array, _pos: Vector3, _offset: float, _scale: float) -> void:
		pass


var data: FallbackData = FallbackData.new()
var material: Variant = null
var collision_mode: int = 1:
	set(val):
		collision_mode = val
		if is_instance_valid(_col_body):
			_col_body.collision_layer = 0 if val == 0 else 1
var cast_shadows: int = 0
var mesh_lods: int = 3
var mesh_size: int = 12
var _col_body: StaticBody3D = null
var _vis_root: Node3D = null
var _road_root: Node3D = null
var _grass_mat: StandardMaterial3D = null
var _road_mat: StandardMaterial3D = null
var _pit_floor_mat: StandardMaterial3D = null


func _ready() -> void:
	name = "FallbackGroundTerrain"
	_init_materials()
	_vis_root = Node3D.new()
	_vis_root.name = "GroundSlabs"
	add_child(_vis_root)
	_road_root = Node3D.new()
	_road_root.name = "FallbackRoads"
	add_child(_road_root)
	_col_body = StaticBody3D.new()
	_col_body.name = "GroundCollision"
	_col_body.collision_layer = 0 if collision_mode == 0 else 1
	_col_body.collision_mask = 3
	add_child(_col_body)
	_rebuild_slabs()


func _init_materials() -> void:
	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_color = Color(0.24, 0.45, 0.18)
	_grass_mat.roughness = 0.90
	var gtex_path := "res://assets/terrain_data/textures/grass_alb_ht.png"
	if ResourceLoader.exists(gtex_path):
		var tex := load(gtex_path) as Texture2D
		if tex:
			_grass_mat.albedo_texture = tex
			_grass_mat.albedo_color = Color(0.86, 0.94, 0.80)
			_grass_mat.uv1_scale = Vector3(48.0, 48.0, 1.0)
	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_color = Color(0.14, 0.15, 0.18)
	_road_mat.roughness = 0.78
	_pit_floor_mat = StandardMaterial3D.new()
	_pit_floor_mat.albedo_color = Color(0.32, 0.34, 0.37)
	_pit_floor_mat.roughness = 0.88


func set_collision_target(_target: Node) -> void:
	pass


func set_clipmap_target(_target: Node) -> void:
	pass


func generate_nav_mesh_source_geometry(_aabb: AABB, _require_nav: bool = false) -> PackedVector3Array:
	return PackedVector3Array()


func carve_basement(soc_center: Vector3, soc_yaw: float, pit_y: float) -> void:
	data.has_pit = true
	data.pit_center = soc_center
	data.pit_inv_basis = Basis(Vector3.UP, -soc_yaw)
	data.pit_half = 62.6
	data.pit_y = pit_y
	_rebuild_slabs()


func _rebuild_slabs() -> void:
	if not is_instance_valid(_vis_root) or not is_instance_valid(_col_body):
		return
	for c in _vis_root.get_children():
		c.queue_free()
	for c in _col_body.get_children():
		c.queue_free()

	var by := data.base_y
	var thickness := 1.0
	var top_off := -thickness * 0.5
	var ext := 480.0

	if not data.has_pit:
		_add_slab(Transform3D.IDENTITY, Vector3(0.0, by + top_off, 0.0), Vector3(ext * 2.0, thickness, ext * 2.0), _grass_mat)
		return

	# Build 4 solid slabs in the society's rotated local frame around the exact ±62.6m basement cutout
	# + 1 deep basement floor slab at pit_y so cars can drive down the ramps cleanly!
	var xf := Transform3D(data.pit_inv_basis.inverse(), Vector3(data.pit_center.x, 0.0, data.pit_center.z))
	var h := data.pit_half
	var outer := 540.0
	var side_w := outer - h
	var side_c := h + side_w * 0.5
	# North (-Z), South (+Z), West (-X), East (+X) slabs
	_add_slab(xf, Vector3(0.0, by + top_off, -side_c), Vector3(outer * 2.0, thickness, side_w), _grass_mat)
	_add_slab(xf, Vector3(0.0, by + top_off,  side_c), Vector3(outer * 2.0, thickness, side_w), _grass_mat)
	_add_slab(xf, Vector3(-side_c, by + top_off, 0.0), Vector3(side_w, thickness, h * 2.0), _grass_mat)
	_add_slab(xf, Vector3( side_c, by + top_off, 0.0), Vector3(side_w, thickness, h * 2.0), _grass_mat)
	# Basement floor slab sealing the bottom of the pit
	_add_slab(xf, Vector3(0.0, data.pit_y + top_off, 0.0), Vector3(h * 2.0 + 4.0, thickness, h * 2.0 + 4.0), _pit_floor_mat)


func _add_slab(parent_xf: Transform3D, local_pos: Vector3, sz: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = parent_xf * Transform3D(Basis.IDENTITY, local_pos)
	_vis_root.add_child(mi)

	var bs := BoxShape3D.new()
	bs.size = sz
	var cs := CollisionShape3D.new()
	cs.shape = bs
	cs.transform = parent_xf * Transform3D(Basis.IDENTITY, local_pos)
	_col_body.add_child(cs)


func build_road_ribbons(main_road: Array, osm_roads: Array) -> void:
	if not is_instance_valid(_road_root):
		return
	for c in _road_root.get_children():
		c.queue_free()
	var xfs: Array[Transform3D] = []
	var road_y := data.base_y + 0.04

	# Main highway ribbon
	for i in range(main_road.size() - 1):
		var p0: Vector3 = main_road[i]
		var p1: Vector3 = main_road[i + 1]
		var d := Vector2(p1.x - p0.x, p1.z - p0.z)
		var ln := d.length()
		if ln < 0.5:
			continue
		var mid := Vector3((p0.x + p1.x) * 0.5, road_y, (p0.z + p1.z) * 0.5)
		if data.has_pit:
			var lp: Vector3 = data.pit_inv_basis * Vector3(mid.x - data.pit_center.x, 0.0, mid.z - data.pit_center.z)
			if absf(lp.x) < data.pit_half and absf(lp.z) < data.pit_half:
				continue
		var yaw := atan2(d.x, d.y)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(11.0, 0.08, ln + 1.2))
		xfs.append(Transform3D(b, mid))

	# OSM city street ribbons
	for r in osm_roads:
		if not (r is Dictionary):
			continue
		var pts: Array = r.get("pts", [])
		var rtype := str(r.get("type", "residential"))
		var rw := 8.8 if rtype in ["primary", "secondary", "tertiary"] else 6.2
		for i in range(pts.size() - 1):
			var a: Array = pts[i]
			var b_pt: Array = pts[i + 1]
			var ax := float(a[0]); var az := float(a[1])
			var bx := float(b_pt[0]); var bz := float(b_pt[1])
			var dx := bx - ax; var dz := bz - az
			var ln := sqrt(dx * dx + dz * dz)
			if ln < 0.6:
				continue
			var mx := (ax + bx) * 0.5
			var mz := (az + bz) * 0.5
			if absf(mx) > 450.0 or absf(mz) > 450.0:
				continue
			if data.has_pit:
				var lp: Vector3 = data.pit_inv_basis * Vector3(mx - data.pit_center.x, 0.0, mz - data.pit_center.z)
				if absf(lp.x) < data.pit_half and absf(lp.z) < data.pit_half:
					continue
			var yaw := atan2(dx, dz)
			var bs := Basis(Vector3.UP, yaw).scaled(Vector3(rw, 0.06, ln + 0.8))
			xfs.append(Transform3D(bs, Vector3(mx, road_y - 0.01, mz)))

	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var ubox := BoxMesh.new()
	ubox.size = Vector3.ONE
	mm.mesh = ubox
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FallbackRoadRibbonsMM"
	mmi.multimesh = mm
	mmi.material_override = _road_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_road_root.add_child(mmi)
