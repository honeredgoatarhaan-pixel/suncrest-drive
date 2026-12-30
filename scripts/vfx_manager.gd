extends Node3D
class_name AlpineVFX

const MAX_SMOKE := 144
const MAX_SKIDS := 240
const MAX_SPARKS := 48

var _efk_fire: Resource = null
var _efk_burst: Resource = null
var _debris_mat: StandardMaterial3D

var _smoke_mmi: MultiMeshInstance3D
var _smoke_mm: MultiMesh
var _smoke_pool: Array[Dictionary] = []
var _smoke_cursor: int = 0

var _skid_mmi: MultiMeshInstance3D
var _skid_mm: MultiMesh
var _skid_cursor: int = 0
var _skid_count: int = 0

var _spark_mmi: MultiMeshInstance3D
var _spark_mm: MultiMesh
var _spark_pool: Array[Dictionary] = []
var _spark_cursor: int = 0


func _ready() -> void:
	add_to_group("vfx_manager")
	if ResourceLoader.exists("res://assets/effects/samples/ef_fire01.efkefc"):
		_efk_fire = load("res://assets/effects/samples/ef_fire01.efkefc")
	if ResourceLoader.exists("res://assets/effects/samples/ef_fire02.efkefc"):
		_efk_burst = load("res://assets/effects/samples/ef_fire02.efkefc")

	_debris_mat = StandardMaterial3D.new()
	_debris_mat.albedo_color = Color(0.62, 0.42, 0.24)
	_debris_mat.roughness = 0.85

	_init_volumetric_smoke_pool()
	_init_skidmark_pool()
	_init_spark_pool()


func _build_billow_smoke_texture() -> ImageTexture:
	var sz := 96
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fnl.frequency = 0.055
	fnl.fractal_octaves = 4
	fnl.seed = 777

	var c := Vector2(float(sz) * 0.5, float(sz) * 0.5)
	var max_r := float(sz) * 0.46
	for y in sz:
		for x in sz:
			var p := Vector2(float(x), float(y))
			var d := p.distance_to(c) / max_r
			if d >= 1.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
				continue
			var n := fnl.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var n2 := fnl.get_noise_2d(float(x) * 2.1 + 31.0, float(y) * 2.1) * 0.5 + 0.5
			var radial := pow(clampf(1.0 - d, 0.0, 1.0), 1.45)
			var wisp := clampf(radial * (0.45 + 0.95 * n * 0.7 + 0.35 * n2), 0.0, 1.0)
			# Soft bright cloud shading top-lit warm & subtly cool belly
			var shade := clampf(0.84 + (1.0 - float(y) / float(sz)) * 0.16 + (n - 0.5) * 0.12, 0.74, 1.0)
			img.set_pixel(x, y, Color(shade, shade, minf(1.0, shade * 1.02), wisp))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _init_volumetric_smoke_pool() -> void:
	_smoke_mmi = MultiMeshInstance3D.new()
	_smoke_mmi.name = "VolumetricDriftSmokeMM"
	_smoke_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_smoke_mm.use_colors = true
	_smoke_mm.instance_count = MAX_SMOKE

	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	_smoke_mm.mesh = qm

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _build_billow_smoke_texture()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_smoke_mmi.multimesh = _smoke_mm
	_smoke_mmi.material_override = mat
	add_child(_smoke_mmi)

	var zero_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in MAX_SMOKE:
		_smoke_mm.set_instance_transform(i, zero_xf)
		_smoke_mm.set_instance_color(i, Color(1, 1, 1, 0))
		_smoke_pool.append({"active": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "age": 0.0, "life": 1.0, "sz0": 0.5, "sz1": 2.8, "spin": 0.0, "rot": 0.0, "base_col": Color.WHITE, "alpha": 0.6})


func _init_skidmark_pool() -> void:
	_skid_mmi = MultiMeshInstance3D.new()
	_skid_mmi.name = "TireSkidmarksMM"
	_skid_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skid_mm = MultiMesh.new()
	_skid_mm.transform_format = MultiMesh.TRANSFORM_3D
	_skid_mm.use_colors = true
	_skid_mm.instance_count = MAX_SKIDS

	var pm := PlaneMesh.new()
	pm.size = Vector2(0.24, 1.05)
	_skid_mm.mesh = pm

	var sk_img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for py in 16:
		var vy := 1.0 - absf((float(py) / 15.0) * 2.0 - 1.0)
		var end_fade := smoothstep(0.0, 0.35, vy)
		for px in 16:
			var vx := absf((float(px) / 15.0) * 2.0 - 1.0)
			var edge_fade := 1.0 - smoothstep(0.45, 1.0, vx)
			var groove := 0.85 if (px == 5 or px == 10) else 1.0
			sk_img.set_pixel(px, py, Color(1.0, 1.0, 1.0, end_fade * edge_fade * groove * 0.55))
	sk_img.generate_mipmaps()

	var smat := StandardMaterial3D.new()
	smat.albedo_texture = ImageTexture.create_from_image(sk_img)
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_skid_mmi.multimesh = _skid_mm
	_skid_mmi.material_override = smat
	add_child(_skid_mmi)

	var zero_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in MAX_SKIDS:
		_skid_mm.set_instance_transform(i, zero_xf)
		_skid_mm.set_instance_color(i, Color(0.04, 0.04, 0.05, 0.0))


func _init_spark_pool() -> void:
	_spark_mmi = MultiMeshInstance3D.new()
	_spark_mmi.name = "TireSparksMM"
	_spark_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spark_mm = MultiMesh.new()
	_spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	_spark_mm.use_colors = true
	_spark_mm.instance_count = MAX_SPARKS

	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.24)
	_spark_mm.mesh = bm

	var spmat := StandardMaterial3D.new()
	spmat.vertex_color_use_as_albedo = true
	spmat.emission_enabled = true
	spmat.emission = Color(1.0, 0.62, 0.14)
	spmat.emission_energy_multiplier = 2.6
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_spark_mmi.multimesh = _spark_mm
	_spark_mmi.material_override = spmat
	add_child(_spark_mmi)

	var zero_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in MAX_SPARKS:
		_spark_mm.set_instance_transform(i, zero_xf)
		_spark_mm.set_instance_color(i, Color(1.0, 0.7, 0.2, 0.0))
		_spark_pool.append({"active": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "age": 0.0, "life": 0.35})


func spawn_drift_plume(pos: Vector3, car_vel: Vector3, lateral_dir: Vector3, surface: String, intensity: float = 1.0) -> void:
	# Spawn 2 layered billowing puffs per call for thick pro-max drift smoke!
	var col := Color(0.98, 0.97, 0.95) if surface == "TARMAC" else (Color(0.94, 0.98, 1.0) if surface == "POWDER SNOW" else Color(0.84, 0.76, 0.62))
	for k in 2:
		var slot: Dictionary = _smoke_pool[_smoke_cursor]
		_smoke_cursor = (_smoke_cursor + 1) % MAX_SMOKE
		slot.active = true
		slot.age = 0.0
		slot.life = randf_range(0.95, 1.45)
		slot.pos = pos + Vector3(randf_range(-0.22, 0.22), 0.18 + float(k) * 0.14, randf_range(-0.22, 0.22))
		slot.vel = car_vel * 0.16 + lateral_dir * randf_range(-1.4, 2.2) + Vector3(randf_range(-0.7, 0.7), randf_range(1.2, 2.4), randf_range(-0.7, 0.7))
		slot.sz0 = randf_range(0.55, 0.85) * clampf(intensity, 0.8, 1.4)
		slot.sz1 = randf_range(2.6, 3.8) * clampf(intensity, 0.8, 1.5)
		slot.rot = randf_range(0.0, TAU)
		slot.spin = randf_range(-1.6, 1.6)
		slot.base_col = col
		slot.alpha = randf_range(0.52, 0.78) * clampf(intensity, 0.75, 1.2)


func spawn_tire_smoke(pos: Vector3, is_snow_or_dirt: bool) -> void:
	spawn_drift_plume(pos, Vector3.ZERO, Vector3.RIGHT, "POWDER SNOW" if is_snow_or_dirt else "TARMAC", 1.0)


func spawn_skidmark(pos: Vector3, car_basis: Basis, surface: String) -> void:
	var up_v := car_basis.y.normalized()
	var fwd_v := car_basis.z.normalized()
	var cross_v := up_v.cross(fwd_v)
	if cross_v.length_squared() < 0.001:
		return
	var right_v := cross_v.normalized()
	var aligned_basis := Basis(right_v, up_v, fwd_v)
	var xf := Transform3D(aligned_basis, pos + up_v * 0.03)
	_skid_mm.set_instance_transform(_skid_cursor, xf)
	var col := Color(0.05, 0.05, 0.06, 0.78) if surface == "TARMAC" else Color(0.28, 0.24, 0.20, 0.52)
	_skid_mm.set_instance_color(_skid_cursor, col)
	_skid_cursor = (_skid_cursor + 1) % MAX_SKIDS
	_skid_count = mini(MAX_SKIDS, _skid_count + 1)


func spawn_drift_spark(pos: Vector3, vel: Vector3) -> void:
	var slot: Dictionary = _spark_pool[_spark_cursor]
	_spark_cursor = (_spark_cursor + 1) % MAX_SPARKS
	slot.active = true
	slot.age = 0.0
	slot.life = randf_range(0.22, 0.42)
	slot.pos = pos + Vector3(0, 0.14, 0)
	slot.vel = vel * 0.35 + Vector3(randf_range(-3.0, 3.0), randf_range(1.8, 4.5), randf_range(-3.0, 3.0))


func _process(delta: float) -> void:
	# Update volumetric billowing smoke pool (1 single draw call total!)
	for i in MAX_SMOKE:
		var s: Dictionary = _smoke_pool[i]
		if not bool(s.active):
			continue
		s.age += delta
		var p: float = float(s.age) / float(s.life)
		if p >= 1.0:
			s.active = false
			_smoke_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			_smoke_mm.set_instance_color(i, Color(1, 1, 1, 0))
			continue
		s.pos += s.vel * delta
		s.vel *= (1.0 - minf(0.9, delta * 1.4))
		s.rot += float(s.spin) * delta
		var sz := lerpf(float(s.sz0), float(s.sz1), pow(p, 0.65))
		var alpha := float(s.alpha) * smoothstep(0.0, 0.12, p) * pow(1.0 - p, 1.35)
		var b := Basis(Vector3.FORWARD, float(s.rot)).scaled(Vector3.ONE * sz)
		_smoke_mm.set_instance_transform(i, Transform3D(b, s.pos))
		var c: Color = s.base_col
		_smoke_mm.set_instance_color(i, Color(c.r, c.g, c.b, alpha))

	# Update hot rubber / rim drift sparks
	for i in MAX_SPARKS:
		var sp: Dictionary = _spark_pool[i]
		if not bool(sp.active):
			continue
		sp.age += delta
		var p: float = float(sp.age) / float(sp.life)
		if p >= 1.0:
			sp.active = false
			_spark_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		sp.vel.y -= 14.0 * delta
		sp.pos += sp.vel * delta
		var dir: Vector3 = sp.vel.normalized() if sp.vel.length_squared() > 0.01 else Vector3.FORWARD
		var safe_up := Vector3.FORWARD if absf(dir.y) > 0.96 else Vector3.UP
		var xf := Transform3D().looking_at(-dir, safe_up)
		xf.origin = sp.pos
		_spark_mm.set_instance_transform(i, xf)
		_spark_mm.set_instance_color(i, Color(1.0, 0.72, 0.22, 1.0 - p))


func spawn_exhaust_flame(pos: Vector3) -> void:
	if _efk_fire and ClassDB.class_exists(&"EffekseerEmitter3D"):
		var em := ClassDB.instantiate(&"EffekseerEmitter3D") as Node3D
		if em == null:
			return
		em.call("set_effect", _efk_fire)
		em.scale = Vector3.ONE * 0.14
		em.set("speed", 2.8)
		add_child(em)
		em.global_position = pos
		em.call("play")
		get_tree().create_timer(0.32).timeout.connect(func():
			if is_instance_valid(em): em.queue_free()
		)


func spawn_checkpoint_flare(pos: Vector3) -> void:
	if _efk_burst and ClassDB.class_exists(&"EffekseerEmitter3D"):
		var em := ClassDB.instantiate(&"EffekseerEmitter3D") as Node3D
		if em == null:
			return
		em.call("set_effect", _efk_burst)
		em.scale = Vector3.ONE * 0.42
		em.set("speed", 1.8)
		add_child(em)
		em.global_position = pos
		em.call("play")
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(em): em.queue_free()
		)


func spawn_smash_debris(origin: Vector3, count: int = 8) -> void:
	for _i in count:
		var rb := RigidBody3D.new()
		rb.mass = 0.6
		rb.collision_layer = 0
		rb.collision_mask = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.26, 0.20, 0.42)
		cs.shape = bs
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bs.size
		mi.mesh = bm
		mi.material_override = _debris_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(cs)
		rb.add_child(mi)
		add_child(rb)
		rb.global_position = origin + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.1), randf_range(-0.6, 0.6))
		rb.apply_central_impulse(Vector3(randf_range(-7, 7), randf_range(4, 10), randf_range(-7, 7)))
		get_tree().create_timer(2.8).timeout.connect(func():
			if is_instance_valid(rb): rb.queue_free()
		)
