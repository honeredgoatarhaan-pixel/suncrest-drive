extends CanvasLayer
class_name LoadingScreen

# Sleek anime-inspired "Blue + Red -> Hollow Purple" energy collision loading screen.
# Zero zodiac/triangle/astrology shapes — pure kinetic orbs, plasma arcs, shockwave rings,
# thin cinematic progress bar, creator signature in bottom-right, and clickable Instagram.

const INSTA_URL := "https://www.instagram.com/arhaan.the.hounered.one/"

var _root: Control
var _fx: Control
var _status_lbl: Label
var _diag_lbl: Label
var _bar_fill: ColorRect
var _bar_bg: ColorRect
var _fallback_btn: Button
var _progress: float = 0.0
var _target_progress: float = 0.0
var _t: float = 0.0
var _closing: bool = false
var _fade_t: float = 0.0
var _on_fallback: Callable = Callable()


class EnergyCanvas extends Control:
	var anim_t: float = 0.0
	var burst_amt: float = 0.0
	var _motes: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 909107
		for _i in 44:
			_motes.append({
				"ang": rng.randf() * TAU,
				"dist": rng.randf_range(0.18, 1.45),
				"spd": rng.randf_range(0.28, 0.85),
				"sz": rng.randf_range(1.2, 2.8),
				"ph": rng.randf() * TAU,
				"tone": rng.randi() % 3,
			})

	func _draw_glow_orb(center: Vector2, radius: float, core: Color, halo: Color) -> void:
		for i in 7:
			var f := float(i) / 6.0
			var r := radius * (1.0 + f * 3.1)
			var a := halo.a * pow(1.0 - f, 2.15)
			draw_circle(center, r, Color(halo.r, halo.g, halo.b, a))
		draw_circle(center, radius * 1.15, Color(halo.r, halo.g, halo.b, 0.82))
		draw_circle(center, radius * 0.72, Color(core.r, core.g, core.b, 0.96))
		draw_circle(center, radius * 0.38, Color(1.0, 1.0, 1.0, 0.98))

	func _draw_arc_bolt(p0: Vector2, p1: Vector2, col: Color, seed_val: float, width: float, amp: float) -> void:
		var segs := 10
		var d := p1 - p0
		var ln := d.length()
		if ln < 2.0:
			return
		var perp := Vector2(-d.y, d.x) / ln
		var pts := PackedVector2Array()
		pts.append(p0)
		for s in range(1, segs):
			var u := float(s) / float(segs)
			var env := sin(u * PI)
			var jitter := sin(seed_val * 17.3 + float(s) * 4.7) * 0.65 + cos(seed_val * 29.1 + float(s) * 9.1) * 0.35
			pts.append(p0 + d * u + perp * jitter * amp * env)
		pts.append(p1)
		draw_polyline(pts, Color(col.r, col.g, col.b, col.a * 0.38), width * 2.8, true)
		draw_polyline(pts, Color(col.r, col.g, col.b, col.a), width, true)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, col.a * 0.82), maxf(1.0, width * 0.45), true)

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0.0, -14.0)
		var unit := minf(size.x, size.y) * 0.24
		var cyan := Color(0.14, 0.74, 1.0, 0.55)
		var blue_core := Color(0.46, 0.90, 1.0, 1.0)
		var red_halo := Color(1.0, 0.14, 0.34, 0.55)
		var red_core := Color(1.0, 0.50, 0.62, 1.0)
		var violet_halo := Color(0.62, 0.18, 1.0, 0.62)
		var violet_core := Color(0.86, 0.64, 1.0, 1.0)

		# Smooth 4.6s cycle: approach -> orbit compress -> Hollow fusion burst -> hold & pulse
		var phase := fmod(anim_t, 4.6) / 4.6
		var merge := 0.0
		var shock := 0.0
		if phase < 0.42:
			var u := phase / 0.42
			merge = u * u * (3.0 - 2.0 * u) * 0.85
		elif phase < 0.58:
			var u := (phase - 0.42) / 0.16
			merge = lerpf(0.85, 1.0, u)
			shock = u
		else:
			var u := (phase - 0.58) / 0.42
			merge = 1.0 - maxf(0.0, (u - 0.72) / 0.28)
			shock = clampf(u * 1.4, 0.0, 1.0) if u < 0.72 else 0.0

		# Subtle horizon speedline streaks in background
		for i in 12:
			var fi := float(i)
			var y_off := (fi - 5.5) * (unit * 0.30)
			var drift := fmod(anim_t * (140.0 + fi * 19.0) + fi * 97.0, size.x + 260.0) - 130.0
			var len_s := 55.0 + fmod(fi * 31.0, 95.0)
			var al := 0.035 + 0.025 * sin(anim_t * 1.8 + fi)
			var lc := Color(0.28, 0.76, 1.0, al) if (i % 2 == 0) else Color(0.76, 0.34, 1.0, al)
			draw_line(Vector2(drift, c.y + y_off), Vector2(drift + len_s, c.y + y_off), lc, 1.3)

		# Deep ambient energy wash behind center
		var wash_r := unit * (1.55 + merge * 0.75 + burst_amt * 0.8)
		draw_circle(c, wash_r, Color(0.18, 0.12, 0.42, 0.16 + merge * 0.10))
		draw_circle(c, wash_r * 0.62, Color(0.54, 0.18, 0.96, 0.08 + merge * 0.16))

		# Clean orbital distortion ellipses (pure smooth circles/arcs — zero astrology shapes!)
		var orbit_r := unit * (1.18 - merge * 0.44 + burst_amt * 0.55)
		draw_arc(c, orbit_r * 1.08, anim_t * 1.1, anim_t * 1.1 + PI * 0.72, 36, Color(0.32, 0.84, 1.0, 0.34 + merge * 0.22), 1.8, true)
		draw_arc(c, orbit_r * 1.08, anim_t * 1.1 + PI, anim_t * 1.1 + PI * 1.72, 36, Color(1.0, 0.26, 0.46, 0.34 + merge * 0.22), 1.8, true)
		draw_arc(c, orbit_r * 0.86, -anim_t * 1.6, -anim_t * 1.6 + PI * 1.4, 40, Color(0.72, 0.40, 1.0, 0.24 + merge * 0.40), 1.4, true)

		# Twin Blue (Lapse) & Red (Reversal) orbs spiraling inward to fuse!
		var sep := unit * (0.98 * (1.0 - merge))
		var spin := anim_t * (2.1 + merge * 3.8)
		var p_blue := c + Vector2(-cos(spin * 0.55) * sep - sep * 0.15, sin(spin) * sep * 0.24)
		var p_red := c + Vector2(cos(spin * 0.55) * sep + sep * 0.15, -sin(spin) * sep * 0.24)

		if merge < 0.96:
			var orb_sz := unit * (0.145 + merge * 0.05)
			_draw_glow_orb(p_blue, orb_sz, blue_core, Color(cyan.r, cyan.g, cyan.b, 0.52 * (1.0 - merge * 0.3)))
			_draw_glow_orb(p_red, orb_sz, red_core, Color(red_halo.r, red_halo.g, red_halo.b, 0.52 * (1.0 - merge * 0.3)))
			if merge > 0.22:
				var bolt_a := clampf((merge - 0.22) * 1.35, 0.0, 0.92)
				var tick := floorf(anim_t * 14.0)
				_draw_arc_bolt(p_blue, p_red, Color(0.74, 0.42, 1.0, bolt_a), tick, 1.7, unit * 0.14)
				_draw_arc_bolt(p_blue, p_red, Color(0.38, 0.88, 1.0, bolt_a * 0.7), tick + 7.0, 1.2, unit * 0.20)

		# Fused Hollow Violet singularity sphere + electric plasma tendrils
		if merge > 0.55:
			var f_amt := clampf((merge - 0.55) / 0.45, 0.0, 1.0)
			var core_r := unit * (0.16 + f_amt * 0.18 + 0.025 * sin(anim_t * 11.0)) * (1.0 + burst_amt * 0.55)
			_draw_glow_orb(c, core_r, violet_core, Color(violet_halo.r, violet_halo.g, violet_halo.b, 0.72 * f_amt))
			# Dark black-hole event horizon ring contrast inside singularity
			draw_arc(c, core_r * 1.28, 0.0, TAU, 56, Color(0.95, 0.86, 1.0, 0.55 * f_amt), 2.0, true)
			var tick2 := floorf(anim_t * 16.0)
			for bi in 4:
				var ba := float(bi) * (TAU / 4.0) + anim_t * 1.45 + sin(tick2 + float(bi) * 2.3) * 0.45
				var b_end := c + Vector2(cos(ba), sin(ba)) * (core_r * (2.25 + 0.55 * f_amt))
				_draw_arc_bolt(c + Vector2(cos(ba), sin(ba)) * core_r * 0.5, b_end, Color(0.78, 0.42, 1.0, 0.85 * f_amt), tick2 + float(bi) * 5.0, 1.5, unit * 0.12)

		# Expanding kinetic shockwave ring on collision!
		if shock > 0.01:
			var sr := unit * (0.28 + shock * 2.15)
			var sa := pow(1.0 - shock, 1.65)
			draw_arc(c, sr, 0.0, TAU, 72, Color(0.84, 0.58, 1.0, sa * 0.78), 3.6 * (1.0 - shock * 0.55), true)
			draw_arc(c, sr * 0.82, 0.0, TAU, 64, Color(0.32, 0.88, 1.0, sa * 0.52), 1.8, true)

		# Crisp pulled-in energy motes flying toward singularity
		for m in _motes:
			var ma := float(m.ang) + anim_t * 0.25
			var cyc := fmod(float(m.dist) - anim_t * float(m.spd) * 0.35 + 10.0, 1.45) + 0.12
			var rr := unit * cyc * (1.05 - merge * 0.15)
			var pp := c + Vector2(cos(ma), sin(ma)) * rr
			var tail := c + Vector2(cos(ma), sin(ma)) * (rr + 8.0 + float(m.spd) * 14.0)
			var al := clampf(sin(cyc / 1.57 * PI) * 0.85, 0.0, 0.85)
			var mc := Color(0.36, 0.88, 1.0, al) if int(m.tone) == 0 else (Color(1.0, 0.36, 0.56, al) if int(m.tone) == 1 else Color(0.80, 0.52, 1.0, al))
			draw_line(pp, tail, mc, float(m.sz) * 0.75)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("loading_screen")
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Deep midnight obsidian canvas
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.016, 0.018, 0.036, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	# Kinetic Blue/Red -> Hollow Violet fusion canvas
	_fx = EnergyCanvas.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.offset_bottom = -84
	_root.add_child(_fx)

	# Sleek minimal bottom-center wordmark + hairline gradient bar
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	col.offset_left = -220
	col.offset_right = 220
	col.offset_top = -124
	col.offset_bottom = -28
	col.add_theme_constant_override("separation", 6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(col)

	var title := Label.new()
	title.text = "SUNCREST DRIVE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	col.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = "Initializing..."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 11)
	_status_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.96, 0.88))
	col.add_child(_status_lbl)

	_bar_bg = ColorRect.new()
	_bar_bg.custom_minimum_size = Vector2(280, 3)
	_bar_bg.color = Color(1.0, 1.0, 1.0, 0.14)
	_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.64, 0.36, 1.0)
	_bar_fill.size = Vector2(8, 3)
	_bar_bg.add_child(_bar_fill)

	_diag_lbl = Label.new()
	_diag_lbl.text = ""
	_diag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diag_lbl.add_theme_font_size_override("font_size", 10)
	_diag_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.94, 0.78))
	col.add_child(_diag_lbl)

	_fallback_btn = Button.new()
	_fallback_btn.text = "Continue to Tokyo / D.C."
	_fallback_btn.visible = false
	_fallback_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fallback_btn.pressed.connect(func():
		if _on_fallback.is_valid():
			_on_fallback.call()
	)
	col.add_child(_fallback_btn)

	# Bottom-Right Creator Signature + Clickable Instagram Link
	var credit_box := VBoxContainer.new()
	credit_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credit_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credit_box.offset_left = -280
	credit_box.offset_top = -58
	credit_box.offset_right = -20
	credit_box.offset_bottom = -14
	credit_box.add_theme_constant_override("separation", 1)
	_root.add_child(credit_box)

	var by_lbl := Label.new()
	by_lbl.text = "CREATED BY ARHAAN"
	by_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	by_lbl.add_theme_font_size_override("font_size", 12)
	by_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 0.90))
	credit_box.add_child(by_lbl)

	var ig_btn := Button.new()
	ig_btn.text = "IG: @arhaan.the.hounered.one"
	ig_btn.focus_mode = Control.FOCUS_NONE
	ig_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ig_btn.flat = true
	ig_btn.add_theme_font_size_override("font_size", 11)
	ig_btn.add_theme_color_override("font_color", Color(0.68, 0.48, 1.0))
	ig_btn.add_theme_color_override("font_hover_color", Color(0.36, 0.90, 1.0))
	ig_btn.pressed.connect(func(): OS.shell_open(INSTA_URL))
	credit_box.add_child(ig_btn)


func set_stage(pct: float, text: String, diag: String = "") -> void:
	_target_progress = clampf(pct, 0.0, 1.0)
	if _status_lbl:
		_status_lbl.text = text
	if _diag_lbl and not diag.is_empty():
		_diag_lbl.text = diag


func show_fallback_button(msg: String, cb: Callable) -> void:
	_on_fallback = cb
	if _diag_lbl:
		_diag_lbl.text = msg
		_diag_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36))
	if _fallback_btn:
		_fallback_btn.visible = true


func finish_and_fade() -> void:
	_target_progress = 1.0
	if _status_lbl:
		_status_lbl.text = "Ready"
	_closing = true
	_fade_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_progress = lerpf(_progress, _target_progress, clampf(delta * 8.0, 0.0, 1.0))
	if _bar_fill and _bar_bg:
		_bar_fill.size = Vector2(maxf(8.0, _bar_bg.size.x * _progress), 3.0)
		_bar_fill.color = Color(0.22, 0.80, 1.0).lerp(Color(0.70, 0.32, 1.0), 0.5 + 0.5 * sin(_t * 3.0))
	if _fx is EnergyCanvas:
		_fx.anim_t = _t
		_fx.queue_redraw()
	if _closing:
		_fade_t += delta
		var a := clampf(1.0 - (_fade_t / 0.52), 0.0, 1.0)
		if _root:
			_root.modulate.a = a
		if _fx is EnergyCanvas:
			_fx.burst_amt = 1.0 - a
		if _fade_t >= 0.52:
			queue_free()
