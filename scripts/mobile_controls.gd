extends CanvasLayer
class_name MobileControls

# Clean multi-touch mobile HUD overlay automatically shown on Android/iOS/mobile devices.
# Uses a single smooth analog Virtual Joystick for BOTH driving (Up=Gas, Down=Brake/Reverse,
# Left/Right=Steer) and on-foot movement, plus a single Handbrake (HB) button while driving,
# right-side touch camera look, and top-left quick taps for MAP, GARAGE (with Graphics!), and E.

const JOY_SIZE := 154.0
const KNOB_SIZE := 54.0
const JOY_MAX_R := 50.0

var enabled_override: bool = false
var _root: Control
var _drive_layer: Control
var _foot_layer: Control
var _common_layer: Control
var _joy_pad: Panel
var _joy_knob: Panel
var _joy_hint_lbl: Label
var _joy_touch_idx: int = -1
var _joy_mouse_held: bool = false
var _joy_center: Vector2 = Vector2.ZERO
var _joy_rest_pos: Vector2 = Vector2.ZERO
var _look_touch_idx: int = -1
var _look_last_pos: Vector2 = Vector2.ZERO
var _active_strengths: Dictionary = {}
var _wm: Node = null
var _was_on_foot: bool = false
var _weapon_btns: Array[Button] = []
var _was_active_weapon: int = -99


func _ready() -> void:
	layer = 20
	add_to_group("mobile_controls")
	_build_ui()
	var is_mob := OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")
	visible = is_mob or enabled_override


func set_mobile_enabled(on: bool) -> void:
	enabled_override = on
	visible = on or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")
	if not visible:
		_release_all_actions()


func _make_btn_style(bg: Color, brd: Color, radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = brd
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


func _set_act_analog(act: String, strength: float) -> void:
	var s := clampf(strength, 0.0, 1.0)
	if s > 0.01:
		Input.action_press(act, s)
		_active_strengths[act] = s
	elif _active_strengths.has(act):
		Input.action_release(act)
		_active_strengths.erase(act)


func _set_act(act: String, pressed: bool) -> void:
	_set_act_analog(act, 1.0 if pressed else 0.0)


func _reset_joystick_visual() -> void:
	if _joy_knob:
		_joy_knob.position = _joy_rest_pos


func _release_all_actions() -> void:
	for act in _active_strengths.keys().duplicate():
		Input.action_release(str(act))
	_active_strengths.clear()
	_joy_touch_idx = -1
	_joy_mouse_held = false
	_look_touch_idx = -1
	_reset_joystick_visual()


func _make_hold_btn(parent: Control, label: String, rect_pos: Vector2, rect_sz: Vector2, anchor_r: bool, act: String, tint: Color = Color(0.10, 0.12, 0.16, 0.66), radius: int = 14) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	b.add_theme_stylebox_override("normal", _make_btn_style(tint, Color(1, 1, 1, 0.28), radius))
	b.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.95, 0.60, 0.16, 0.90), Color(1, 1, 1, 0.55), radius))
	b.add_theme_stylebox_override("hover", _make_btn_style(tint, Color(1, 1, 1, 0.36), radius))
	if anchor_r:
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = -rect_pos.x - rect_sz.x
		b.offset_right = -rect_pos.x
	else:
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		b.offset_left = rect_pos.x
		b.offset_right = rect_pos.x + rect_sz.x
	b.offset_top = -rect_pos.y - rect_sz.y
	b.offset_bottom = -rect_pos.y
	b.button_down.connect(func(): _set_act(act, true))
	b.button_up.connect(func(): _set_act(act, false))
	parent.add_child(b)
	return b


func _make_tap_btn(parent: Control, label: String, top_off: float, left_off: float, sz: Vector2, on_tap: Callable, tint: Color = Color(0.08, 0.10, 0.14, 0.68)) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.98))
	b.add_theme_stylebox_override("normal", _make_btn_style(tint, Color(1, 1, 1, 0.24), 10))
	b.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.95, 0.60, 0.16, 0.85), Color(1, 1, 1, 0.5), 10))
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.offset_left = left_off
	b.offset_top = top_off
	b.offset_right = left_off + sz.x
	b.offset_bottom = top_off + sz.y
	b.pressed.connect(on_tap)
	parent.add_child(b)
	return b


func _send_key_tap(kc: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev_up := InputEventKey.new()
	ev_up.keycode = kc
	ev_up.pressed = false
	Input.parse_input_event(ev_up)


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_common_layer = Control.new()
	_common_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_common_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_common_layer)

	# Compact top-left quick menu strip below HUD badge (generous gap so zero overlap!)
	_make_tap_btn(_common_layer, "MAP", 86, 18, Vector2(56, 36), func():
		var hud = get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("toggle_nav_map"): hud.toggle_nav_map()
	)
	_make_tap_btn(_common_layer, "GARAGE", 86, 80, Vector2(72, 36), func():
		var hud = get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("toggle_garage"): hud.toggle_garage()
	)
	_make_tap_btn(_common_layer, "USE", 86, 158, Vector2(56, 36), func():
		if not _wm: return
		if bool(_wm.get("on_foot")) and _wm.get("player_walker"):
			_wm.player_walker.trigger_interact_action()
		elif _wm.get("player_car") and float(_wm.player_car.speed_kmh) < 28.0:
			_wm.exit_vehicle()
	, Color(0.95, 0.60, 0.16, 0.86))

	# === SHARED SMOOTH ANALOG JOYSTICK (driving & on-foot!) ===
	_joy_pad = Panel.new()
	_joy_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_pad.offset_left = 28
	_joy_pad.offset_bottom = -28
	_joy_pad.offset_right = 28 + JOY_SIZE
	_joy_pad.offset_top = -28 - JOY_SIZE
	_joy_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jst := StyleBoxFlat.new()
	jst.bg_color = Color(0.06, 0.08, 0.12, 0.44)
	jst.border_color = Color(1.0, 1.0, 1.0, 0.30)
	jst.set_border_width_all(2)
	jst.set_corner_radius_all(int(JOY_SIZE * 0.5))
	_joy_pad.add_theme_stylebox_override("panel", jst)
	_common_layer.add_child(_joy_pad)

	# Subtle directional hints inside joystick ring (GAS up, REV down, L/R steer)
	for hdef in [
		{"t": "▲", "pos": Vector2(JOY_SIZE * 0.5 - 10, 6)},
		{"t": "▼", "pos": Vector2(JOY_SIZE * 0.5 - 10, JOY_SIZE - 26)},
		{"t": "◀", "pos": Vector2(8, JOY_SIZE * 0.5 - 11)},
		{"t": "▶", "pos": Vector2(JOY_SIZE - 24, JOY_SIZE * 0.5 - 11)},
	]:
		var hl := Label.new()
		hl.text = str(hdef.t)
		hl.position = hdef.pos
		hl.add_theme_font_size_override("font_size", 11)
		hl.add_theme_color_override("font_color", Color(1, 1, 1, 0.40))
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_joy_pad.add_child(hl)

	_joy_rest_pos = Vector2((JOY_SIZE - KNOB_SIZE) * 0.5, (JOY_SIZE - KNOB_SIZE) * 0.5)
	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(KNOB_SIZE, KNOB_SIZE)
	_joy_knob.position = _joy_rest_pos
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kst := StyleBoxFlat.new()
	kst.bg_color = Color(0.94, 0.96, 1.0, 0.78)
	kst.border_color = Color(0.58, 0.36, 1.0, 0.85)
	kst.set_border_width_all(2)
	kst.set_corner_radius_all(int(KNOB_SIZE * 0.5))
	_joy_knob.add_theme_stylebox_override("panel", kst)
	_joy_pad.add_child(_joy_knob)

	_joy_hint_lbl = Label.new()
	_joy_hint_lbl.text = "DRIVE / REV"
	_joy_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_hint_lbl.offset_left = 28
	_joy_hint_lbl.offset_right = 28 + JOY_SIZE
	_joy_hint_lbl.offset_top = -24
	_joy_hint_lbl.offset_bottom = -6
	_joy_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_joy_hint_lbl.add_theme_font_size_override("font_size", 10)
	_joy_hint_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.62))
	_joy_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_common_layer.add_child(_joy_hint_lbl)

	# === DRIVING LAYER (single clean Handbrake button + quick taps — NO gas/brake/arrow pedals!) ===
	_drive_layer = Control.new()
	_drive_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drive_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_drive_layer)

	_make_hold_btn(
		_drive_layer,
		"BRAKE",
		Vector2(28, 38),
		Vector2(92, 92),
		true,
		"handbrake",
		Color(0.76, 0.18, 0.20, 0.78),
		46
	)
	_make_hold_btn(
		_drive_layer,
		"NOS",
		Vector2(38, 146),
		Vector2(72, 42),
		true,
		"nitro",
		Color(0.95, 0.60, 0.16, 0.74),
		12
	)
	_make_tap_btn(_drive_layer, "CAM", 130, 18, Vector2(54, 34), func():
		if _wm and _wm.get("player_car") and _wm.player_car.has_method("cycle_camera"):
			_wm.player_car.cycle_camera()
	)
	_make_tap_btn(_drive_layer, "PARK", 130, 76, Vector2(54, 34), func():
		if _wm and _wm.get("player_car") and _wm.player_car.has_method("toggle_park_lock"):
			_wm.player_car.toggle_park_lock()
	)
	_make_tap_btn(_drive_layer, "GEAR", 130, 134, Vector2(52, 34), func():
		if _wm and _wm.get("player_car"):
			var car = _wm.player_car
			if not car.manual_gear_mode: car.set_manual_gear(1)
			elif car.current_gear >= 5: car.set_auto_gear()
			else: car.set_manual_gear(car.current_gear + 1)
	)
	_make_tap_btn(_drive_layer, "FIX", 130, 190, Vector2(44, 34), func():
		if _wm and _wm.has_method("_recover_to_nearest_road"):
			_wm._recover_to_nearest_road()
	, Color(0.20, 0.48, 0.72, 0.76))

	# === ON-FOOT LAYER ===
	_foot_layer = Control.new()
	_foot_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_foot_layer)

	var fire_btn := Button.new()
	fire_btn.text = "FIRE"
	fire_btn.focus_mode = Control.FOCUS_NONE
	fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire_btn.offset_left = -114; fire_btn.offset_right = -26
	fire_btn.offset_top = -126; fire_btn.offset_bottom = -38
	fire_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.84, 0.20, 0.18, 0.80), Color(1, 1, 1, 0.35), 44))
	fire_btn.pressed.connect(func():
		if _wm and _wm.get("action_systems"):
			_wm.action_systems.fire_active_weapon()
	)
	_foot_layer.add_child(fire_btn)

	_make_hold_btn(_foot_layer, "JMP", Vector2(126, 46), Vector2(64, 54), true, "handbrake")
	_make_hold_btn(_foot_layer, "RUN", Vector2(198, 46), Vector2(64, 54), true, "nitro")
	var rld_btn := Button.new()
	rld_btn.text = "RLD"
	rld_btn.focus_mode = Control.FOCUS_NONE
	rld_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rld_btn.offset_left = -104; rld_btn.offset_right = -36
	rld_btn.offset_top = -176; rld_btn.offset_bottom = -136
	rld_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.18, 0.24, 0.72), Color(1, 1, 1, 0.28), 10))
	rld_btn.pressed.connect(func():
		if _wm and _wm.get("action_systems"):
			_wm.action_systems.start_reload()
	)
	_foot_layer.add_child(rld_btn)

	# Compact weapon selector row (0 holster + 1..5 with active orange highlight!)
	_weapon_btns.clear()
	for wi in range(6):
		var slot := wi
		var lbl := "0" if wi == 0 else str(wi)
		var wb := _make_tap_btn(_foot_layer, lbl, 130, 18 + float(wi) * 36.0, Vector2(32, 32), func():
			if _wm and _wm.get("action_systems"):
				_wm.action_systems.select_weapon(slot)
		)
		_weapon_btns.append(wb)


func _release_joystick() -> void:
	_joy_touch_idx = -1
	_joy_mouse_held = false
	_reset_joystick_visual()
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		_set_act_analog(a, 0.0)


func _input(event: InputEvent) -> void:
	if not visible or not _wm or not _joy_pad:
		return
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("is_modal_open") and hud.is_modal_open():
		return
	var on_f := bool(_wm.get("on_foot"))
	var pad_rect := _joy_pad.get_global_rect().grow(34.0)

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _joy_touch_idx < 0 and pad_rect.has_point(st.position):
				_joy_touch_idx = st.index
				_joy_center = _joy_pad.get_global_rect().get_center()
				_update_joystick(st.position)
			elif on_f and _look_touch_idx < 0 and st.position.x > _root.size.x * 0.42:
				_look_touch_idx = st.index
				_look_last_pos = st.position
		else:
			if st.index == _joy_touch_idx:
				_release_joystick()
			elif st.index == _look_touch_idx:
				_look_touch_idx = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_touch_idx:
			_update_joystick(sd.position)
		elif on_f and sd.index == _look_touch_idx:
			var d := sd.position - _look_last_pos
			_look_last_pos = sd.position
			var pw = _wm.get("player_walker")
			if pw:
				pw._yaw -= d.x * 0.0045
				pw._pitch = clampf(pw._pitch - d.y * 0.0035, -0.82, 0.38)
	elif enabled_override and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed and pad_rect.has_point(mb.position):
			_joy_mouse_held = true
			_joy_center = _joy_pad.get_global_rect().get_center()
			_update_joystick(mb.position)
		elif not mb.pressed and _joy_mouse_held:
			_release_joystick()
	elif enabled_override and _joy_mouse_held and event is InputEventMouseMotion:
		_update_joystick((event as InputEventMouseMotion).position)


func _update_joystick(pos: Vector2) -> void:
	var v := pos - _joy_center
	if v.length() > JOY_MAX_R:
		v = v.normalized() * JOY_MAX_R
	_joy_knob.position = _joy_rest_pos + v
	var nx := v.x / JOY_MAX_R
	var ny := v.y / JOY_MAX_R
	var dead := 0.14
	var lx := 0.0 if absf(nx) < dead else clampf((absf(nx) - dead) / (1.0 - dead), 0.0, 1.0)
	var ly := 0.0 if absf(ny) < dead else clampf((absf(ny) - dead) / (1.0 - dead), 0.0, 1.0)
	_set_act_analog("move_left", lx if nx < 0.0 else 0.0)
	_set_act_analog("move_right", lx if nx > 0.0 else 0.0)
	_set_act_analog("move_forward", ly if ny < 0.0 else 0.0)
	_set_act_analog("move_back", ly if ny > 0.0 else 0.0)


func _process(_delta: float) -> void:
	if not visible:
		return
	if not _wm:
		_wm = get_tree().get_first_node_in_group("world_manager")
	var hud = get_tree().get_first_node_in_group("hud")
	var modal := bool(hud and hud.has_method("is_modal_open") and hud.is_modal_open())
	if _root:
		_root.visible = not modal
	if modal:
		_release_all_actions()
		return
	if _wm:
		var on_f := bool(_wm.get("on_foot"))
		if on_f != _was_on_foot:
			_release_all_actions()
			_was_on_foot = on_f
		if _drive_layer: _drive_layer.visible = not on_f
		if _foot_layer: _foot_layer.visible = on_f
		if _joy_hint_lbl:
			_joy_hint_lbl.text = "MOVE" if on_f else "DRIVE / REV"
		if on_f and _wm.get("action_systems"):
			var aw: int = int(_wm.action_systems.active_weapon_idx) + 1 # 0=holster, 1..5=guns
			if aw != _was_active_weapon:
				_was_active_weapon = aw
				for bi in _weapon_btns.size():
					var active_b := (bi == aw)
					_weapon_btns[bi].add_theme_stylebox_override("normal", _make_btn_style(
						Color(0.95, 0.60, 0.16, 0.90) if active_b else Color(0.08, 0.10, 0.14, 0.68),
						Color(1, 1, 1, 0.55) if active_b else Color(1, 1, 1, 0.24),
						10
					))
