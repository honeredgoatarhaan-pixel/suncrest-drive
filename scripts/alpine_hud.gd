extends CanvasLayer
class_name AlpineHUD

const BG_CHIP := Color(0.055, 0.063, 0.078, 0.72)
const BG_MODAL := Color(0.065, 0.075, 0.092, 0.95)
const BG_INSET := Color(0.038, 0.045, 0.058, 0.88)
const BORDER_SUBTLE := Color(1.0, 1.0, 1.0, 0.12)
const BORDER_STRONG := Color(1.0, 1.0, 1.0, 0.22)
const TEXT_PRIMARY := Color(0.95, 0.96, 0.97)
const TEXT_MUTED := Color(0.60, 0.65, 0.72)
const ACCENT := Color(0.95, 0.60, 0.16)
const ACCENT_DARK := Color(0.08, 0.09, 0.11)
const STATUS_OK := Color(0.24, 0.78, 0.52)
const STATUS_ERR := Color(0.92, 0.36, 0.34)

var _radar: Control
var _fx_overlay: Control
var _tech_lbl: Label
var _car_lbl: Label
var _race_lbl: Label
var _score_lbl: Label
var _speed_num_lbl: Label
var _speed_unit_lbl: Label
var _gear_pill: PanelContainer
var _gear_lbl: Label
var _rpm_bar: ProgressBar
var _alt_lbl: Label
var _drift_pill: PanelContainer
var _drift_lbl: Label
var _prompt_pill: PanelContainer
var _prompt_lbl: Label
var _gmaps_attr_lbl: Label
var _nitro_bar: ProgressBar
var _toast_pill: PanelContainer
var _toast_lbl: Label
var _toast_t: float = 0.0

var _modal_backdrop: ColorRect
var _garage_panel: PanelContainer
var _garage_gfx_btns: Array[Button] = []
var _gmaps_panel: PanelContainer
var _controls_panel: PanelContainer
var _elevator_panel: PanelContainer
var _nav_map_panel: PanelContainer
var _nav_map_canvas: Control
var _nav_map_hdr_lbl: Label
var _nav_map_status_lbl: Label
var _cash_lbl: Label
var _wanted_lbl: Label
var _hp_bar: ProgressBar
var _mission_lbl: Label
var _weapon_pill: PanelContainer
var _weapon_lbl: Label
var _crosshair: Control
var _hud_map_btn: Button
var _update_banner: PanelContainer
var _update_banner_lbl: Label
var _update_panel: PanelContainer
var _update_ver_lbl: Label
var _update_notes_lbl: Label
var _update_bar: ProgressBar
var _update_pulse: ColorRect
var _update_bar_fill_sb: StyleBoxFlat
var _update_check_anim_t: float = 0.0
var _update_status_lbl: Label
var _update_go_btn: Button
var _update_check_btn: Button
var _hud_update_btn: Button
var _garage_update_btn: Button
var _ctrl_ver_btn: Button
var _elev_hdr_lbl: Label
var _elev_tower_idx: int = 1
var _gmaps_addr_edit: LineEdit
var _gmaps_key_edit: LineEdit
var _gmaps_sv_check: CheckBox
var _gmaps_status_lbl: Label
var _garage_open: bool = false
var _gmaps_open: bool = false
var _controls_open: bool = false
var _elevator_open: bool = false
var _nav_map_open: bool = false
var _update_open: bool = false
var _updater_bound: bool = false
var _radar_t: float = 0.0


class WeatherFXOverlay extends Control:
	var wm: Node = null

	func _draw() -> void:
		if not wm:
			return
		var w_idx: int = int(wm.get("weather_idx"))
		var q_idx: int = int(wm.get("quality_preset"))
		if w_idx == 2 and q_idx != 2:
			var t := float(Time.get_ticks_msec()) * 0.001
			for i in 36:
				var sx := fmod(float(i * 97) + t * 110.0, maxf(size.x, 100.0))
				var sy := fmod(float(i * 151) + t * 520.0, maxf(size.y, 100.0))
				draw_line(Vector2(sx, sy), Vector2(sx + 3.0, sy + 15.0), Color(0.78, 0.84, 0.92, 0.28), 1.2)


class AlpineRadar extends Control:
	var wm: Node = null
	var car: AlpineCar = null

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var c := size * 0.5
		draw_circle(c, r, Color(0.055, 0.063, 0.078, 0.78))
		draw_line(c + Vector2(-r + 12.0, 0.0), c + Vector2(r - 12.0, 0.0), Color(1.0, 1.0, 1.0, 0.06), 1.0)
		draw_line(c + Vector2(0.0, -r + 12.0), c + Vector2(0.0, r - 12.0), Color(1.0, 1.0, 1.0, 0.06), 1.0)
		draw_arc(c, r, 0.0, TAU, 56, Color(1.0, 1.0, 1.0, 0.22), 1.5)
		if not wm:
			return
		var actor: Node3D = car
		if bool(wm.get("on_foot")) and wm.get("player_walker"):
			actor = wm.get("player_walker")
		if not actor:
			return

		var cpos := actor.global_position
		var fwd := actor.global_transform.basis.z
		var heading := atan2(fwd.x, fwd.z)
		var cur_mid := str(wm.get("current_map_id"))
		var is_ny: bool = (cur_mid == "manhattan")
		var is_sc: bool = (cur_mid == "suncrest")
		var sc := 0.28 if is_ny else (0.34 if is_sc else 0.42)
		var to_radar := func(wp: Vector3) -> Vector2:
			var d := Vector2(wp.x - cpos.x, wp.z - cpos.z) * sc
			return c + d.rotated(heading - PI)

		var draw_clipped_line := func(p0: Vector2, p1: Vector2, col: Color, width: float) -> void:
			var rad := r - 4.0
			var d0 := p0 - c
			var d1 := p1 - c
			if d0.length_squared() <= rad * rad and d1.length_squared() <= rad * rad:
				draw_line(p0, p1, col, width)
				return
			# Analytical ray-circle clip (exact Liang-Barsky against circle centered at c)
			var dd := d1 - d0
			var a := dd.length_squared()
			if a < 0.0001:
				return
			var b := 2.0 * d0.dot(dd)
			var cc := d0.length_squared() - rad * rad
			var disc := b * b - 4.0 * a * cc
			if disc < 0.0:
				return
			var sq := sqrt(disc)
			var t0 := maxf(0.0, (-b - sq) / (2.0 * a))
			var t1 := minf(1.0, (-b + sq) / (2.0 * a))
			if t0 < t1:
				draw_line(c + d0 + dd * t0, c + d0 + dd * t1, col, width)

		if is_ny and wm.get("manhattan_city"):
			var mc = wm.get("manhattan_city")
			# Twin Islands LowPoly City Vector Radar: ocean + roads + color-coded buildings + ring highway!
			draw_circle(c, r - 1.5, Color(0.06, 0.16, 0.25, 0.92))
			for pk in mc.get("parks"):
				var pc_r: Vector2 = to_radar.call(Vector3(float(pk.get("cx", 0.0)), 0.0, float(pk.get("cz", 0.0))))
				if pc_r.distance_to(c) < r - 6.0:
					var rw := maxf(3.0, float(pk.get("w", 20.0)) * sc * 0.45)
					var rd_s := maxf(3.0, float(pk.get("d", 20.0)) * sc * 0.45)
					draw_rect(Rect2(pc_r - Vector2(rw, rd_s), Vector2(rw * 2.0, rd_s * 2.0)), Color(0.18, 0.48, 0.26, 0.72))
			for rd_r in mc.get("roads"):
				var rc_r: Vector2 = to_radar.call(Vector3(float(rd_r.get("cx", 0.0)), 0.0, float(rd_r.get("cz", 0.0))))
				if rc_r.distance_to(c) < r - 4.0:
					var rr_w := maxf(1.8, float(rd_r.get("w", 10.0)) * sc * 0.5)
					var rr_d := maxf(1.8, float(rd_r.get("d", 10.0)) * sc * 0.5)
					draw_rect(Rect2(rc_r - Vector2(rr_w, rr_d), Vector2(rr_w * 2.0, rr_d * 2.0)), Color(0.45, 0.50, 0.58, 0.65))
			var ring_r: Array = mc.get("ring_road_pts")
			for ri in range(ring_r.size() - 1):
				var rp0: Vector2 = to_radar.call(Vector3(float(ring_r[ri].x), 0.0, float(ring_r[ri].y)))
				var rp1: Vector2 = to_radar.call(Vector3(float(ring_r[ri + 1].x), 0.0, float(ring_r[ri + 1].y)))
				draw_clipped_line.call(rp0, rp1, Color(0.95, 0.68, 0.24, 0.72), 2.4)
			for b in mc.get("buildings"):
				var bc: Vector2 = to_radar.call(Vector3(float(b.cx), 0.0, float(b.cz)))
				if bc.distance_to(c) < r - 5.0:
					var bk := str(b.get("kind", "house"))
					var bcol := Color(0.26, 0.68, 0.42, 0.85) if bk == "house" else (Color(0.26, 0.56, 0.88, 0.90) if bk in ["office", "apartment"] else Color(0.76, 0.64, 0.42, 0.88))
					draw_rect(Rect2(bc - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), bcol)
		elif is_sc:
			var pts: Array = wm.get("main_road")
			if pts.size() > 1:
				var prev: Vector2 = to_radar.call(pts[0])
				for i in range(4, pts.size(), 4):
					var cur: Vector2 = to_radar.call(pts[i])
					if prev.distance_to(c) < r - 5.0 and cur.distance_to(c) < r - 5.0:
						draw_line(prev, cur, Color(0.88, 0.90, 0.94, 0.42), 2.8)
					prev = cur

			var dpts: Array = wm.get("dirt_trail")
			if dpts.size() > 1:
				var dprev: Vector2 = to_radar.call(dpts[0])
				for i in range(3, dpts.size(), 3):
					var dcur: Vector2 = to_radar.call(dpts[i])
					if dprev.distance_to(c) < r - 5.0 and dcur.distance_to(c) < r - 5.0:
						draw_line(dprev, dcur, Color(0.76, 0.64, 0.48, 0.40), 1.8)
					dprev = dcur

			var cd = wm.get("city_district")
			if cd:
				for b in cd.get("buildings"):
					var bp: Vector2 = to_radar.call(b.pos)
					if bp.distance_to(c) < r - 6.0:
						draw_rect(Rect2(bp - Vector2(2.4, 2.4), Vector2(4.8, 4.8)), Color(0.82, 0.86, 0.90, 0.45))

		var nm = wm.get("npc_manager")
		if nm:
			for p in nm.get("npcs"):
				if is_instance_valid(p.node) and p.node.visible:
					var np: Vector2 = to_radar.call(p.node.global_position)
					if np.distance_to(c) < r - 5.0:
						draw_circle(np, 1.6, Color(0.72, 0.78, 0.86, 0.45))

		# GPS Waypoint Line + Societies + Banks ($) + Police HQ + Safehouse (H) + Flashing Police Cruisers!
		if wm.has_method("get_map_nav_data"):
			var nd: Dictionary = wm.get_map_nav_data()
			for soc in nd.get("societies", []):
				var sp: Vector2 = to_radar.call(soc.pos)
				if sp.distance_to(c) < r - 6.0:
					draw_rect(Rect2(sp - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), soc.color)
			for b in nd.get("banks", []):
				var bkp: Vector2 = to_radar.call(b.pos)
				var bd := bkp - c
				if bd.length() > r - 7.0: bkp = c + bd.normalized() * (r - 7.0)
				draw_circle(bkp, 4.5, Color(0.98, 0.80, 0.18))
			var sh_p: Vector3 = nd.get("safehouse", Vector3.ZERO)
			if sh_p != Vector3.ZERO:
				var shp: Vector2 = to_radar.call(sh_p)
				var sd := shp - c
				if sd.length() > r - 7.0: shp = c + sd.normalized() * (r - 7.0)
				draw_rect(Rect2(shp - Vector2(3.8, 3.8), Vector2(7.6, 7.6)), Color(0.24, 0.90, 0.52))
			for ps in nd.get("police", []):
				var psp: Vector2 = to_radar.call(ps.pos)
				if psp.distance_to(c) < r - 6.0:
					draw_circle(psp, 3.8, Color(0.22, 0.58, 1.0))

		if bool(wm.get("gps_has_target")):
			var gp: Vector2 = to_radar.call(wm.get("gps_target"))
			var gd := gp - c
			if gd.length() > r - 7.0: gp = c + gd.normalized() * (r - 7.0)
			draw_line(c, gp, Color(0.98, 0.62, 0.16, 0.72), 2.0)
			draw_circle(gp, 4.6, Color(1.0, 0.28, 0.28))

		var acts = wm.get("action_systems")
		if acts:
			var blink := fmod(float(Time.get_ticks_msec()) * 0.008, 1.0) < 0.5
			for pc in acts.get("police_cars"):
				if is_instance_valid(pc.node):
					var pcp: Vector2 = to_radar.call((pc.node as Node3D).global_position)
					if pcp.distance_to(c) < r - 5.0:
						var pc_col := Color(1.0, 0.18, 0.18) if blink else Color(0.18, 0.56, 1.0)
						draw_circle(pcp, 3.5 if int(acts.wanted_stars) > 0 else 2.8, pc_col)

		if is_sc and bool(wm.get("race_active")):
			var cps: Array = wm.get("checkpoints")
			var cp_i: int = int(wm.get("next_cp_idx"))
			if cp_i < cps.size():
				var rp: Vector2 = to_radar.call(cps[cp_i])
				var dir := rp - c
				if dir.length() > r - 7.0:
					rp = c + dir.normalized() * (r - 7.0)
				draw_circle(rp, 4.8, Color(0.95, 0.60, 0.16))

		if is_sc:
			for rv in get_tree().get_nodes_in_group("rival_cars"):
				if rv.visible:
					var rp: Vector2 = to_radar.call(rv.global_position)
					if rp.distance_to(c) < r - 5.0:
						draw_circle(rp, 2.8, Color(0.92, 0.36, 0.32, 0.85))

		var tri := PackedVector2Array([c + Vector2(0, -6.5), c + Vector2(-4.2, 4.5), c + Vector2(4.2, 4.5)])
		draw_colored_polygon(tri, Color(0.97, 0.98, 0.99))


class NavMapCanvas extends Control:
	var wm: Node = null
	var hud_ref: Node = null

	func _world_to_px(wp: Vector3, half_ext: float) -> Vector2:
		var u := (wp.x + half_ext) / (half_ext * 2.0)
		var v := (wp.z + half_ext) / (half_ext * 2.0)
		return Vector2(clampf(u, 0.0, 1.0) * size.x, clampf(v, 0.0, 1.0) * size.y)

	func _px_to_world(px: Vector2, half_ext: float) -> Vector3:
		var u := clampf(px.x / maxf(size.x, 1.0), 0.0, 1.0)
		var v := clampf(px.y / maxf(size.y, 1.0), 0.0, 1.0)
		var y_base := 0.0 if (wm and str(wm.get("current_map_id")) == "manhattan") else (34.0 if (wm and str(wm.get("current_map_id")) == "suncrest") else 140.0)
		return Vector3(u * half_ext * 2.0 - half_ext, y_base, v * half_ext * 2.0 - half_ext)

	func _gui_input(event: InputEvent) -> void:
		if not wm or not (event is InputEventMouseButton):
			return
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var nd: Dictionary = wm.get_map_nav_data()
			var wp := _px_to_world(mb.position, float(nd.get("half_extent", 445.0)))
			wm.set("gps_target", wp)
			wm.set("gps_has_target", true)
			wm.set("gps_label", "Pinned GPS (%.0f, %.0f)" % [wp.x, wp.z])
			if hud_ref and hud_ref.has_method("show_toast"):
				hud_ref.show_toast("GPS waypoint set!", 1.8)
			queue_redraw()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			wm.set("gps_has_target", false)
			wm.set("gps_label", "")
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.052, 0.125, 0.205, 1.0))
		if not wm or not wm.has_method("get_map_nav_data"):
			return
		var nd: Dictionary = wm.get_map_nav_data()
		var he := float(nd.get("half_extent", 430.0))
		var map_id := str(nd.get("map_id", "manhattan"))
		var font := ThemeDB.fallback_font

		if map_id == "manhattan":
			# Exact Twin-Island Vector Cartography (ocean + islands + beach + hills + parks + 489 roads + bridge + ring loop + color-coded buildings!)
			for wi in range(1, 14):
				var wy := size.y * (float(wi) / 14.0)
				draw_line(Vector2(0, wy), Vector2(size.x, wy), Color(0.10, 0.22, 0.34, 0.24), 1.0)
			# Landmass green island rects (West Island & East Island around the central water channel!)
			for isl in [Rect2(-500, -180, 405, 500), Rect2(5, -260, 505, 580)]:
				var ip0 := _world_to_px(Vector3(isl.position.x, 0, isl.position.y), he)
				var ip1 := _world_to_px(Vector3(isl.end.x, 0, isl.end.y), he)
				draw_rect(Rect2(ip0, ip1 - ip0), Color(0.11, 0.18, 0.14, 0.96))
			# Water channel overlays from actual manifest
			for wt in nd.get("waters", []):
				var wcx := float(wt.get("cx", 0.0)); var wcz := float(wt.get("cz", 0.0))
				var whw := float(wt.get("w", 20.0)) * 0.5; var whd := float(wt.get("d", 20.0)) * 0.5
				var wp0 := _world_to_px(Vector3(wcx - whw, 0, wcz - whd), he)
				var wp1 := _world_to_px(Vector3(wcx + whw, 0, wcz + whd), he)
				draw_rect(Rect2(wp0, wp1 - wp0), Color(0.052, 0.145, 0.245, 0.98))
			# Sandy Beach
			for bh in nd.get("beach", []):
				var bcx := float(bh.get("cx", 0.0)); var bcz := float(bh.get("cz", 0.0))
				var bhw := float(bh.get("w", 40.0)) * 0.5; var bhd := float(bh.get("d", 16.0)) * 0.5
				var bp0 := _world_to_px(Vector3(bcx - bhw, 0, bcz - bhd), he)
				var bp1 := _world_to_px(Vector3(bcx + bhw, 0, bcz + bhd), he)
				draw_rect(Rect2(bp0, bp1 - bp0), Color(0.76, 0.66, 0.42, 0.85))
			# Hills
			for hl in nd.get("hills", []):
				var hcx := float(hl.get("cx", 0.0)); var hcz := float(hl.get("cz", 0.0))
				var hhw := float(hl.get("w", 40.0)) * 0.45; var hhd := float(hl.get("d", 40.0)) * 0.45
				var hc := _world_to_px(Vector3(hcx, 0, hcz), he)
				var hr := maxf(8.0, (_world_to_px(Vector3(hcx + hhw, 0, hcz), he).x - hc.x))
				draw_circle(hc, hr, Color(0.20, 0.28, 0.18, 0.72))
			# Parks
			for pk in nd.get("parks", []):
				var pcx := float(pk.get("cx", 0.0)); var pcz := float(pk.get("cz", 0.0))
				var pw := float(pk.get("w", 20.0)) * 0.5; var pd := float(pk.get("d", 20.0)) * 0.5
				var p0 := _world_to_px(Vector3(pcx - pw, 0, pcz - pd), he)
				var p1 := _world_to_px(Vector3(pcx + pw, 0, pcz + pd), he)
				draw_rect(Rect2(p0, p1 - p0), Color(0.16, 0.46, 0.26, 0.86))
			# Actual 489 road rectangles!
			for rd in nd.get("roads_rects", []):
				var rcx := float(rd.get("cx", 0.0)); var rcz := float(rd.get("cz", 0.0))
				var rhw := float(rd.get("w", 10.0)) * 0.5; var rhd := float(rd.get("d", 10.0)) * 0.5
				var rp0 := _world_to_px(Vector3(rcx - rhw, 0, rcz - rhd), he)
				var rp1 := _world_to_px(Vector3(rcx + rhw, 0, rcz + rhd), he)
				draw_rect(Rect2(rp0, Vector2(maxf(1.6, rp1.x - rp0.x), maxf(1.6, rp1.y - rp0.y))), Color(0.32, 0.37, 0.44, 0.94))
			# Red Suspension Bridge!
			var br: Dictionary = nd.get("bridge", {})
			if not br.is_empty():
				var bcx := float(br.get("cx", 0.0)); var bcz := float(br.get("cz", 0.0))
				var bhw := float(br.get("w", 80.0)) * 0.5; var bhd := maxf(8.0, float(br.get("d", 14.0)) * 0.5)
				var bp0 := _world_to_px(Vector3(bcx - bhw, 0, bcz - bhd), he)
				var bp1 := _world_to_px(Vector3(bcx + bhw, 0, bcz + bhd), he)
				draw_rect(Rect2(bp0, bp1 - bp0), Color(0.88, 0.24, 0.22, 0.95))
			# Zero-Dead-End Outer Ring Causeway Loop (crisp amber arterial!)
			var rpts: Array = nd.get("ring_road_pts", [])
			if rpts.size() >= 2:
				var rline := PackedVector2Array()
				for p in rpts:
					rline.append(_world_to_px(Vector3(float(p.x), 0, float(p.y)), he))
				draw_polyline(rline, Color(0.95, 0.68, 0.24, 0.90), 3.6, true)
			# Color-coded real building footprints (houses=green, offices=blue, apartments=cyan, cafes=coral, shops=mint, stadium=gold!)
			for b in nd.get("buildings", []):
				var b_cx := float(b.get("cx", 0.0)); var b_cz := float(b.get("cz", 0.0))
				var b_hw := float(b.get("w", 10.0)) * 0.46; var b_hd := float(b.get("d", 10.0)) * 0.46
				var bp0 := _world_to_px(Vector3(b_cx - b_hw, 0, b_cz - b_hd), he)
				var bp1 := _world_to_px(Vector3(b_cx + b_hw, 0, b_cz + b_hd), he)
				var bk := str(b.get("kind", "house"))
				var b_col := Color(0.28, 0.72, 0.44, 0.92)
				if bk == "office": b_col = Color(0.32, 0.58, 0.92, 0.95)
				elif bk == "apartment": b_col = Color(0.24, 0.78, 0.96, 0.95)
				elif bk == "bank" or bk == "stadium": b_col = Color(0.98, 0.80, 0.20, 0.96)
				elif bk == "hospital": b_col = Color(0.94, 0.34, 0.36, 0.95)
				elif bk == "cafe": b_col = Color(0.94, 0.52, 0.38, 0.94)
				elif bk == "shop": b_col = Color(0.38, 0.86, 0.72, 0.92)
				elif bk == "factory": b_col = Color(0.84, 0.54, 0.24, 0.92)
				draw_rect(Rect2(bp0, Vector2(maxf(2.2, bp1.x - bp0.x), maxf(2.2, bp1.y - bp0.y))), b_col)
		elif map_id == "tokyo_shibuya":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.095, 1.0))
			draw_line(_world_to_px(Vector3(-210, 140, 0), he), _world_to_px(Vector3(210, 140, 0), he), Color(0.55, 0.60, 0.68, 0.8), 10.0)
			draw_line(_world_to_px(Vector3(0, 140, -210), he), _world_to_px(Vector3(0, 140, 210), he), Color(0.55, 0.60, 0.68, 0.8), 10.0)
			draw_line(_world_to_px(Vector3(-180, 140, -72), he), _world_to_px(Vector3(180, 140, -72), he), Color(0.95, 0.32, 0.60, 0.65), 4.0)

		for soc in nd.get("societies", []):
			var sp := _world_to_px(soc.pos, he)
			var half_sz := (float(soc.get("size", 90.0)) / (he * 2.0)) * size.x * 0.5
			draw_rect(Rect2(sp - Vector2(half_sz, half_sz), Vector2(half_sz * 2.0, half_sz * 2.0)), Color(soc.color.r, soc.color.g, soc.color.b, 0.25))
			draw_rect(Rect2(sp - Vector2(half_sz, half_sz), Vector2(half_sz * 2.0, half_sz * 2.0)), soc.color, false, 1.5)
			draw_string(font, sp + Vector2(-half_sz, -half_sz - 4), str(soc.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, soc.color)

		# Smart collision-avoiding POI pill placer (reserves icon badges FIRST -> ZERO overlaps!)
		var placed_rects: Array[Rect2] = []
		for b_r in nd.get("banks", []):
			var bpr := _world_to_px(b_r.pos, he); placed_rects.append(Rect2(bpr - Vector2(9, 9), Vector2(18, 18)))
		for ps_r in nd.get("police", []):
			var pspr := _world_to_px(ps_r.pos, he); placed_rects.append(Rect2(pspr - Vector2(9, 9), Vector2(18, 18)))
		var sh_pre: Vector3 = nd.get("safehouse", Vector3.ZERO)
		if sh_pre != Vector3.ZERO:
			var shpr := _world_to_px(sh_pre, he); placed_rects.append(Rect2(shpr - Vector2(8, 8), Vector2(16, 16)))

		var draw_smart_label := func(anchor: Vector2, text: String, col: Color, pad_r: float) -> void:
			var fsz := 10
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 8.0
			var th := 15.0
			var cands := [
				Vector2(anchor.x + pad_r + 5.0, anchor.y - th * 0.5),
				Vector2(anchor.x - pad_r - tw - 5.0, anchor.y - th * 0.5),
				Vector2(anchor.x - tw * 0.5, anchor.y + pad_r + 5.0),
				Vector2(anchor.x - tw * 0.5, anchor.y - pad_r - th - 5.0),
				Vector2(anchor.x + pad_r + 5.0, anchor.y + pad_r + 3.0),
				Vector2(anchor.x - pad_r - tw - 5.0, anchor.y - pad_r - th - 3.0),
			]
			var chosen := Rect2(cands[0], Vector2(tw, th))
			for cv in cands:
				var cl := Vector2(clampf(cv.x, 6.0, size.x - tw - 6.0), clampf(cv.y, 6.0, size.y - th - 6.0))
				var rc := Rect2(cl, Vector2(tw, th))
				var hits := false
				for pr in placed_rects:
					if rc.grow(2.0).intersects(pr):
						hits = true; break
				if not hits:
					chosen = rc; break
			placed_rects.append(chosen)
			draw_rect(chosen, Color(0.035, 0.045, 0.065, 0.90))
			draw_rect(chosen, Color(col.r, col.g, col.b, 0.35), false, 0.8)
			draw_string(font, chosen.position + Vector2(4.0, 11.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

		for b in nd.get("banks", []):
			var bp := _world_to_px(b.pos, he)
			draw_circle(bp, 8.0, Color(0.98, 0.78, 0.16))
			draw_string(font, bp + Vector2(-3.5, 4), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.08, 0.08, 0.10))
			draw_smart_label.call(bp, str(b.name), Color(1.0, 0.88, 0.38), 8.0)

		for ps in nd.get("police", []):
			var psp := _world_to_px(ps.pos, he)
			draw_circle(psp, 7.5, Color(0.20, 0.56, 1.0))
			draw_string(font, psp + Vector2(-3.5, 4), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))
			draw_smart_label.call(psp, str(ps.name), Color(0.56, 0.82, 1.0), 7.5)

		var sh_p: Vector3 = nd.get("safehouse", Vector3.ZERO)
		if sh_p != Vector3.ZERO:
			var shp := _world_to_px(sh_p, he)
			draw_rect(Rect2(shp - Vector2(6.5, 6.5), Vector2(13, 13)), Color(0.22, 0.86, 0.50))
			draw_string(font, shp + Vector2(-3.5, 4), "H", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.06, 0.08, 0.10))
			draw_smart_label.call(shp, "Safehouse", Color(0.46, 0.96, 0.66), 7.0)

		for lm in nd.get("landmarks", []):
			var lp := _world_to_px(lm.pos, he)
			draw_circle(lp, 3.8, lm.color)
			draw_smart_label.call(lp, str(lm.name), lm.color, 4.5)

		var acts = wm.get("action_systems")
		if acts:
			var blink := fmod(float(Time.get_ticks_msec()) * 0.008, 1.0) < 0.5
			for pc in acts.get("police_cars"):
				if is_instance_valid(pc.node):
					var pcp := _world_to_px((pc.node as Node3D).global_position, he)
					draw_circle(pcp, 4.5, Color(1.0, 0.2, 0.2) if blink else Color(0.2, 0.58, 1.0))

		var actor: Node3D = wm.get("player_walker") if (bool(wm.get("on_foot")) and wm.get("player_walker")) else wm.get("player_car")
		if is_instance_valid(actor):
			var ap := _world_to_px(actor.global_position, he)
			if bool(wm.get("gps_has_target")):
				var gp := _world_to_px(wm.get("gps_target"), he)
				draw_line(ap, gp, Color(0.98, 0.62, 0.16, 0.85), 2.5)
				draw_circle(gp, 6.0, Color(1.0, 0.26, 0.26))
			var fwd := actor.global_transform.basis.z
			var ang := atan2(fwd.x, fwd.z)
			var pts_tri := PackedVector2Array([
				ap + Vector2(sin(ang), cos(ang)) * 10.0,
				ap + Vector2(sin(ang + 2.4), cos(ang + 2.4)) * 7.5,
				ap + Vector2(sin(ang - 2.4), cos(ang - 2.4)) * 7.5,
			])
			draw_colored_polygon(pts_tri, Color(0.98, 0.99, 1.0))
			draw_circle(ap, 2.2, Color(0.95, 0.60, 0.16))


func _ready() -> void:
	add_to_group("hud")
	_build_ui()


func _make_card_style(bg: Color, border: Color, radius: int, pad_h: int, pad_v: int, border_w: int = 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	return st


func _style_button(btn: Button, variant: String = "default") -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var bg_n := Color(0.11, 0.13, 0.16, 0.96)
	var bg_h := Color(0.16, 0.19, 0.24, 0.98)
	var bg_p := Color(0.08, 0.09, 0.12, 1.0)
	var brd := Color(1.0, 1.0, 1.0, 0.10)
	var fg := TEXT_PRIMARY
	if variant == "primary":
		bg_n = ACCENT
		bg_h = Color(0.98, 0.68, 0.28)
		bg_p = Color(0.84, 0.50, 0.10)
		brd = Color(0.0, 0.0, 0.0, 0.0)
		fg = ACCENT_DARK
	elif variant == "ok":
		bg_n = STATUS_OK
		bg_h = Color(0.30, 0.84, 0.58)
		bg_p = Color(0.18, 0.66, 0.44)
		brd = Color(0.0, 0.0, 0.0, 0.0)
		fg = ACCENT_DARK
	elif variant == "chip":
		bg_n = BG_CHIP
		bg_h = Color(0.11, 0.13, 0.16, 0.88)
		bg_p = Color(0.04, 0.05, 0.06, 0.92)
		brd = BORDER_SUBTLE
		fg = TEXT_PRIMARY
	elif variant == "ghost":
		bg_n = Color(1.0, 1.0, 1.0, 0.04)
		bg_h = Color(1.0, 1.0, 1.0, 0.10)
		bg_p = Color(1.0, 1.0, 1.0, 0.06)
		brd = Color(1.0, 1.0, 1.0, 0.10)
		fg = TEXT_MUTED

	btn.add_theme_stylebox_override("normal", _make_card_style(bg_n, brd, 6, 12, 7))
	btn.add_theme_stylebox_override("hover", _make_card_style(bg_h, BORDER_STRONG, 6, 12, 7))
	btn.add_theme_stylebox_override("pressed", _make_card_style(bg_p, brd, 6, 12, 7))
	btn.add_theme_stylebox_override("disabled", _make_card_style(Color(0.10, 0.11, 0.14, 0.55), Color(1, 1, 1, 0.06), 6, 12, 7))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.54, 0.60))


func _add_divider(parent: VBoxContainer) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1.0, 1.0, 1.0, 0.09)
	parent.add_child(sep)


func _style_line_edit(le: LineEdit) -> void:
	le.add_theme_stylebox_override("normal", _make_card_style(BG_INSET, BORDER_SUBTLE, 6, 10, 7))
	le.add_theme_stylebox_override("focus", _make_card_style(BG_INSET, ACCENT, 6, 10, 7))
	le.add_theme_color_override("font_color", TEXT_PRIMARY)
	le.add_theme_color_override("font_placeholder_color", Color(0.45, 0.50, 0.58))


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_fx_overlay = WeatherFXOverlay.new()
	_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fx_overlay)

	# Top-Left: Clean minimal game badge with subtle amber left rule
	var tl := PanelContainer.new()
	_tl_card = tl
	tl.position = Vector2(18, 12)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, BORDER_SUBTLE, 8, 12, 7))
	root.add_child(tl)

	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 10)
	tl_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(tl_row)

	var accent_bar := ColorRect.new()
	_tl_accent = accent_bar
	accent_bar.custom_minimum_size = Vector2(3, 32)
	accent_bar.color = ACCENT
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_row.add_child(accent_bar)

	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 1)
	tlv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_row.add_child(tlv)

	var title := Label.new()
	_tl_title = title
	title.text = "SUNCREST DRIVE"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", TEXT_PRIMARY)
	tlv.add_child(title)

	_car_lbl = Label.new()
	_car_lbl.add_theme_font_size_override("font_size", 12)
	_car_lbl.add_theme_color_override("font_color", ACCENT)
	tlv.add_child(_car_lbl)

	_tech_lbl = Label.new()
	_tech_lbl.add_theme_font_size_override("font_size", 10)
	_tech_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	tlv.add_child(_tech_lbl)

	# Top-Right: Compact GTA Telemetry Card (Cash, Wanted Stars, HP, Mission, Session)
	var tr := PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -280
	tr.offset_top = 16
	tr.offset_right = -18
	tr.offset_bottom = 126
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, BORDER_SUBTLE, 8, 14, 8))
	root.add_child(tr)

	var trv := VBoxContainer.new()
	trv.add_theme_constant_override("separation", 3)
	trv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.add_child(trv)

	var cw_row := HBoxContainer.new()
	cw_row.add_theme_constant_override("separation", 8)
	cw_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trv.add_child(cw_row)

	_cash_lbl = Label.new()
	_cash_lbl.text = "$2,500"
	_cash_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cash_lbl.add_theme_font_size_override("font_size", 15)
	_cash_lbl.add_theme_color_override("font_color", STATUS_OK)
	cw_row.add_child(_cash_lbl)

	_wanted_lbl = Label.new()
	_wanted_lbl.text = ""
	_wanted_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wanted_lbl.add_theme_font_size_override("font_size", 15)
	_wanted_lbl.add_theme_color_override("font_color", ACCENT)
	cw_row.add_child(_wanted_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 5)
	_hp_bar.show_percentage = false
	_hp_bar.value = 100
	var hp_bg := StyleBoxFlat.new(); hp_bg.bg_color = Color(1, 1, 1, 0.12); hp_bg.set_corner_radius_all(3)
	var hp_fill := StyleBoxFlat.new(); hp_fill.bg_color = STATUS_OK; hp_fill.set_corner_radius_all(3)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	trv.add_child(_hp_bar)

	_mission_lbl = Label.new()
	_mission_lbl.text = "Bank Vault [$] · Cash Crates"
	_mission_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_mission_lbl.clip_text = true
	_mission_lbl.add_theme_font_size_override("font_size", 10)
	_mission_lbl.add_theme_color_override("font_color", ACCENT)
	trv.add_child(_mission_lbl)

	_race_lbl = Label.new()
	_race_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_race_lbl.add_theme_font_size_override("font_size", 11)
	_race_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	trv.add_child(_race_lbl)

	_score_lbl = Label.new()
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_lbl.add_theme_font_size_override("font_size", 10)
	_score_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	trv.add_child(_score_lbl)

	# Crisp minimalist center-dot crosshair when armed on foot
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -12; _crosshair.offset_top = -12; _crosshair.offset_right = 12; _crosshair.offset_bottom = 12
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.visible = false
	_crosshair.draw.connect(func():
		var cc := Vector2(12, 12)
		_crosshair.draw_line(cc + Vector2(-8, 0), cc + Vector2(-3, 0), Color(1, 1, 1, 0.85), 1.5)
		_crosshair.draw_line(cc + Vector2(3, 0), cc + Vector2(8, 0), Color(1, 1, 1, 0.85), 1.5)
		_crosshair.draw_line(cc + Vector2(0, -8), cc + Vector2(0, -3), Color(1, 1, 1, 0.85), 1.5)
		_crosshair.draw_line(cc + Vector2(0, 3), cc + Vector2(0, 8), Color(1, 1, 1, 0.85), 1.5)
		_crosshair.draw_circle(cc, 1.5, ACCENT)
	)
	root.add_child(_crosshair)

	# Weapon / Ammo pill above bottom-right cluster when armed on foot
	_weapon_pill = PanelContainer.new()
	_weapon_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon_pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_weapon_pill.offset_left = -256
	_weapon_pill.offset_top = -164
	_weapon_pill.offset_right = -18
	_weapon_pill.offset_bottom = -134
	_weapon_pill.visible = false
	_weapon_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_pill.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, ACCENT, 6, 12, 4))
	root.add_child(_weapon_pill)
	_weapon_lbl = Label.new()
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_lbl.add_theme_font_size_override("font_size", 11)
	_weapon_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	_weapon_pill.add_child(_weapon_lbl)

	# Bottom-Left: Minimal circular radar
	_radar = AlpineRadar.new()
	_radar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_radar.offset_left = 18
	_radar.offset_top = -170
	_radar.offset_right = 170
	_radar.offset_bottom = -18
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_radar)

	# Bottom-Right: Forza-inspired minimal speed cluster
	var br_panel := PanelContainer.new()
	_speed_card = br_panel
	br_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br_panel.offset_left = -256
	br_panel.offset_top = -126
	br_panel.offset_right = -18
	br_panel.offset_bottom = -18
	br_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_panel.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, BORDER_SUBTLE, 10, 16, 10))
	root.add_child(br_panel)

	var br := VBoxContainer.new()
	br.add_theme_constant_override("separation", 3)
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br_panel.add_child(br)

	var spd_row := HBoxContainer.new()
	spd_row.alignment = BoxContainer.ALIGNMENT_END
	spd_row.add_theme_constant_override("separation", 8)
	spd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.add_child(spd_row)

	_gear_pill = PanelContainer.new()
	_gear_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gear_pill.custom_minimum_size = Vector2(36, 30)
	_gear_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_pill.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 1.0, 1.0, 0.09), BORDER_STRONG, 6, 8, 2))
	spd_row.add_child(_gear_pill)

	_gear_lbl = Label.new()
	_gear_lbl.text = "A1"
	_gear_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gear_lbl.add_theme_font_size_override("font_size", 15)
	_gear_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	_gear_pill.add_child(_gear_lbl)

	_speed_num_lbl = Label.new()
	_speed_num_lbl.text = "0"
	_speed_num_lbl.add_theme_font_size_override("font_size", 42)
	_speed_num_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	spd_row.add_child(_speed_num_lbl)

	_speed_unit_lbl = Label.new()
	_speed_unit_lbl.text = "KM/H"
	_speed_unit_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_speed_unit_lbl.add_theme_font_size_override("font_size", 11)
	_speed_unit_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	spd_row.add_child(_speed_unit_lbl)

	_rpm_bar = ProgressBar.new()
	_rpm_bar.custom_minimum_size = Vector2(118, 3)
	_rpm_bar.show_percentage = false
	var rpm_bg := StyleBoxFlat.new(); rpm_bg.bg_color = Color(1.0, 1.0, 1.0, 0.09); rpm_bg.set_corner_radius_all(2)
	var rpm_fill := StyleBoxFlat.new(); rpm_fill.bg_color = Color(0.95, 0.96, 0.98, 0.85); rpm_fill.set_corner_radius_all(2)
	_rpm_bar.add_theme_stylebox_override("background", rpm_bg)
	_rpm_bar.add_theme_stylebox_override("fill", rpm_fill)
	br.add_child(_rpm_bar)

	_nitro_bar = ProgressBar.new()
	_nitro_bar.custom_minimum_size = Vector2(118, 4)
	_nitro_bar.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	sb_bg.set_corner_radius_all(2)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = ACCENT
	sb_fill.set_corner_radius_all(2)
	_nitro_bar.add_theme_stylebox_override("background", sb_bg)
	_nitro_bar.add_theme_stylebox_override("fill", sb_fill)
	br.add_child(_nitro_bar)

	_alt_lbl = Label.new()
	_alt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_alt_lbl.add_theme_font_size_override("font_size", 11)
	_alt_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	br.add_child(_alt_lbl)

	var help := Label.new()
	_speed_hints_lbl = help
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.text = "N Map  ·  P Controls  ·  Tab Garage  ·  U Updates"
	help.add_theme_font_size_override("font_size", 10)
	help.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.48))
	br.add_child(help)

	_gmaps_attr_lbl = Label.new()
	_gmaps_attr_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_gmaps_attr_lbl.offset_left = 186
	_gmaps_attr_lbl.offset_right = -264
	_gmaps_attr_lbl.offset_top = -30
	_gmaps_attr_lbl.offset_bottom = -12
	_gmaps_attr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gmaps_attr_lbl.add_theme_font_size_override("font_size", 9)
	_gmaps_attr_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.42))
	_gmaps_attr_lbl.visible = false
	_gmaps_attr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_gmaps_attr_lbl)

	# Bottom-center minimal translucent pills for context prompt & drift indicator
	var prompt_wrap := CenterContainer.new()
	prompt_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_wrap.offset_top = -88
	prompt_wrap.offset_bottom = -48
	prompt_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_wrap)

	_prompt_pill = PanelContainer.new()
	_prompt_pill.visible = false
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.add_theme_stylebox_override("panel", _make_card_style(Color(0.055, 0.063, 0.078, 0.84), BORDER_STRONG, 18, 16, 6))
	prompt_wrap.add_child(_prompt_pill)

	_prompt_lbl = Label.new()
	_prompt_lbl.add_theme_font_size_override("font_size", 13)
	_prompt_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	_prompt_pill.add_child(_prompt_lbl)

	var drift_wrap := CenterContainer.new()
	drift_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	drift_wrap.offset_top = -132
	drift_wrap.offset_bottom = -96
	drift_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(drift_wrap)

	_drift_pill = PanelContainer.new()
	_drift_pill.visible = false
	_drift_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drift_pill.add_theme_stylebox_override("panel", _make_card_style(Color(0.95, 0.60, 0.16, 0.92), Color(0, 0, 0, 0), 14, 14, 4))
	drift_wrap.add_child(_drift_pill)

	_drift_lbl = Label.new()
	_drift_lbl.add_theme_font_size_override("font_size", 12)
	_drift_lbl.add_theme_color_override("font_color", ACCENT_DARK)
	_drift_pill.add_child(_drift_lbl)

	# Top-center sleek toast notification
	var toast_wrap := CenterContainer.new()
	toast_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_wrap.offset_top = 18
	toast_wrap.offset_bottom = 58
	toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_wrap)

	_toast_pill = PanelContainer.new()
	_toast_pill.visible = false
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_pill.add_theme_stylebox_override("panel", _make_card_style(Color(0.055, 0.063, 0.078, 0.88), BORDER_SUBTLE, 16, 16, 6))
	toast_wrap.add_child(_toast_pill)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 12)
	_toast_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	_toast_pill.add_child(_toast_lbl)

	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.0, 0.0, 0.0, 0.42)
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_backdrop.visible = false
	_modal_backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_close_all_modals()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
	)
	root.add_child(_modal_backdrop)

	_build_garage_ui(root)
	_build_gmaps_ui(root)
	_build_nav_map_ui(root)
	_build_controls_ui(root)
	_build_elevator_ui(root)
	_build_update_ui(root)


var _elev_quick_row: HBoxContainer = null
var _speed_card: PanelContainer = null
var _speed_hints_lbl: Label = null
var _tl_card: PanelContainer = null
var _tl_accent: ColorRect = null
var _tl_title: Label = null

func _find_modal_panel(vb: Node) -> PanelContainer:
	var n := vb
	while n != null:
		if n is PanelContainer:
			return n as PanelContainer
		n = n.get_parent()
	return null


func _make_modal_panel(root: Control, w: int, h: int) -> VBoxContainer:
	var vp_sz := Vector2(960.0, 540.0)
	if get_viewport():
		var vr := get_viewport().get_visible_rect().size
		if vr.x > 100.0 and vr.y > 100.0:
			vp_sz = vr
	var fit_w := minf(float(w), vp_sz.x - 36.0)
	var fit_h := minf(float(h), vp_sz.y - 32.0)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -fit_w * 0.5
	p.offset_top = -fit_h * 0.5
	p.offset_right = fit_w * 0.5
	p.offset_bottom = fit_h * 0.5
	p.visible = false
	p.add_theme_stylebox_override("panel", _make_card_style(BG_MODAL, BORDER_SUBTLE, 12, 18, 14))
	root.add_child(p)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	p.add_child(outer)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func _modal_header(vb: VBoxContainer, title_text: String, _close_hint: String = "") -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	row.add_child(lbl)
	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.custom_minimum_size = Vector2(30, 26)
	x_btn.focus_mode = Control.FOCUS_NONE
	x_btn.add_theme_font_size_override("font_size", 13)
	_style_button(x_btn, "ghost")
	x_btn.pressed.connect(func():
		_close_all_modals()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	row.add_child(x_btn)
	_add_divider(vb)
	return lbl


func _section_label(vb: VBoxContainer, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", TEXT_MUTED)
	vb.add_child(l)


func _build_garage_ui(root: Control) -> void:
	var vb := _make_modal_panel(root, 720, 496)
	vb.add_theme_constant_override("separation", 6)
	_garage_panel = _find_modal_panel(vb)
	_modal_header(vb, "Garage, Graphics & Maps", "Tap outside or ✕")

	_section_label(vb, "Vehicles")
	var car_row := GridContainer.new()
	car_row.columns = 3
	car_row.add_theme_constant_override("h_separation", 8)
	car_row.add_theme_constant_override("v_separation", 6)
	vb.add_child(car_row)
	for i in AlpineCar.CAR_SPECS.size():
		var idx := i
		var b := Button.new()
		b.text = str(AlpineCar.CAR_SPECS[i].name)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)
		_style_button(b)
		b.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.player_car:
				wm.player_car.apply_car_preset(idx)
				show_toast("Selected %s" % str(AlpineCar.CAR_SPECS[idx].name), 2.2)
		)
		car_row.add_child(b)

	_section_label(vb, "Paint")
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	vb.add_child(p_row)
	for pdef in [
		{"n": "Ruby", "c": Color(0.88, 0.12, 0.22)},
		{"n": "Cobalt", "c": Color(0.12, 0.42, 0.90)},
		{"n": "Amber", "c": Color(0.95, 0.56, 0.12)},
		{"n": "Pearl", "c": Color(0.92, 0.94, 0.96)},
		{"n": "Obsidian", "c": Color(0.14, 0.15, 0.18)},
	]:
		var pc: Color = pdef.c
		var pn: String = pdef.n
		var pb := Button.new()
		pb.text = pn
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.add_theme_font_size_override("font_size", 11)
		_style_button(pb)
		pb.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.player_car:
				wm.player_car.apply_paint_color(pc)
				show_toast("Paint: %s" % pn, 1.8)
		)
		p_row.add_child(pb)

	_section_label(vb, "Graphics Mode")
	var gfx_row := HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	vb.add_child(gfx_row)
	_garage_gfx_btns.clear()
	for gdef in [
		{"t": "Performance (Fastest)", "idx": 2},
		{"t": "Balanced", "idx": 0},
		{"t": "High Quality", "idx": 1},
	]:
		var g_idx: int = int(gdef.idx)
		var g_name: String = str(gdef.t)
		var gb := Button.new()
		gb.text = g_name
		gb.set_meta("gfx_idx", g_idx)
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gb.add_theme_font_size_override("font_size", 11)
		_style_button(gb, "default")
		gb.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.has_method("apply_quality_preset"):
				wm.apply_quality_preset(g_idx)
				_refresh_garage_gfx_buttons(g_idx)
				show_toast("Graphics: %s" % g_name, 2.0)
		)
		gfx_row.add_child(gb)
		_garage_gfx_btns.append(gb)

	_section_label(vb, "Default Cities / Maps")
	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 8)
	vb.add_child(m_row)
	for mdef in [
		{"t": "Suncrest Twin Islands", "id": "manhattan"},
		{"t": "Tokyo — Shibuya", "id": "tokyo_shibuya"},
	]:
		var mid: String = mdef.id
		var mb := Button.new()
		mb.text = str(mdef.t)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.add_theme_font_size_override("font_size", 11)
		_style_button(mb, "primary" if mid == "manhattan" else "default")
		mb.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.has_method("switch_default_map"):
				wm.switch_default_map(mid)
			toggle_garage(false)
		)
		m_row.add_child(mb)

	_section_label(vb, "Fast Travel")
	var w_row := GridContainer.new()
	w_row.columns = 2
	w_row.add_theme_constant_override("h_separation", 8)
	w_row.add_theme_constant_override("v_separation", 6)
	vb.add_child(w_row)
	for wdef in [
		{"t": "Bryant Park & 6th Ave", "fn": "warp_downtown"},
		{"t": "Flip Custom GT Orientation", "fn": "flip_custom"},
	]:
		var fn_name: String = wdef.fn
		var wb := Button.new()
		wb.text = wdef.t
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wb.add_theme_font_size_override("font_size", 12)
		_style_button(wb)
		wb.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.has_method(fn_name):
				wm.call(fn_name)
			toggle_garage(false)
		)
		w_row.add_child(wb)

	var gm_open_btn := Button.new()
	gm_open_btn.text = "Load Another City (Map)  [G]"
	gm_open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gm_open_btn.add_theme_font_size_override("font_size", 12)
	_style_button(gm_open_btn, "primary")
	gm_open_btn.pressed.connect(func():
		toggle_garage(false)
		toggle_gmaps(true)
	)
	w_row.add_child(gm_open_btn)

	_add_divider(vb)
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 8)
	vb.add_child(foot_row)

	_garage_update_btn = Button.new()
	_garage_update_btn.text = "Check for Updates  [U]"
	_garage_update_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_update_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_garage_update_btn, "default")
	_garage_update_btn.pressed.connect(func():
		toggle_garage(false)
		toggle_update(true)
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("auto_updater"):
			wm.auto_updater.check_for_updates(true)
	)
	foot_row.add_child(_garage_update_btn)

	var grg_ig := Button.new()
	grg_ig.text = "@arhaan.the.hounered.one  ↗"
	grg_ig.add_theme_font_size_override("font_size", 10)
	_style_button(grg_ig, "ghost")
	grg_ig.pressed.connect(func(): OS.shell_open("https://www.instagram.com/arhaan.the.hounered.one/"))
	foot_row.add_child(grg_ig)

	var grg_close := Button.new()
	grg_close.text = "Close"
	grg_close.add_theme_font_size_override("font_size", 11)
	_style_button(grg_close, "ghost")
	grg_close.pressed.connect(func(): toggle_garage(false))
	foot_row.add_child(grg_close)


func _build_gmaps_ui(root: Control) -> void:
	var vb := _make_modal_panel(root, 620, 390)
	_gmaps_panel = _find_modal_panel(vb)
	_modal_header(vb, "World Map Loader", "Tap outside or ✕")

	_section_label(vb, "Search any city or street")
	_gmaps_addr_edit = LineEdit.new()
	_gmaps_addr_edit.text = "Suncrest City"
	_gmaps_addr_edit.placeholder_text = "e.g. City name, district, or street"
	_style_line_edit(_gmaps_addr_edit)
	vb.add_child(_gmaps_addr_edit)

	_section_label(vb, "Optional Google Maps API key (leave empty for free OpenStreetMap)")
	_gmaps_key_edit = LineEdit.new()
	_gmaps_key_edit.secret = true
	_gmaps_key_edit.placeholder_text = "Optional"
	_style_line_edit(_gmaps_key_edit)
	vb.add_child(_gmaps_key_edit)

	_gmaps_sv_check = CheckBox.new()
	_gmaps_sv_check.text = "Use free OpenStreetMap + Open-Meteo data"
	_gmaps_sv_check.button_pressed = true
	_gmaps_sv_check.add_theme_font_size_override("font_size", 12)
	_gmaps_sv_check.add_theme_color_override("font_color", TEXT_PRIMARY)
	vb.add_child(_gmaps_sv_check)

	var sync_row := HBoxContainer.new()
	sync_row.add_theme_constant_override("separation", 8)
	vb.add_child(sync_row)

	var go_btn := Button.new()
	go_btn.text = "Load Map"
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(go_btn, "primary")
	go_btn.pressed.connect(func():
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("gmaps_bridge"):
			var gb: GoogleMapsBridge = wm.gmaps_bridge
			if _gmaps_sv_check.button_pressed or _gmaps_key_edit.text.strip_edges().is_empty():
				gb.start_free_osm_sync(_gmaps_addr_edit.text, wm)
			else:
				gb.set_session_api_key(_gmaps_key_edit.text)
				gb.start_district_sync(_gmaps_addr_edit.text, _gmaps_key_edit.text, wm, false)
	)
	sync_row.add_child(go_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	_style_button(close_btn, "ghost")
	close_btn.pressed.connect(func(): toggle_gmaps(false))
	sync_row.add_child(close_btn)

	_gmaps_status_lbl = Label.new()
	_gmaps_status_lbl.text = "Current map: Suncrest City (offline)."
	_gmaps_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gmaps_status_lbl.add_theme_font_size_override("font_size", 12)
	_gmaps_status_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vb.add_child(_gmaps_status_lbl)


func _build_nav_map_ui(root: Control) -> void:
	var vb := _make_modal_panel(root, 700, 468)
	_nav_map_panel = _find_modal_panel(vb)
	_nav_map_hdr_lbl = _modal_header(vb, "Navigation Map & Cities", "Tap outside or ✕")

	var city_row := HBoxContainer.new()
	city_row.add_theme_constant_override("separation", 8)
	vb.add_child(city_row)
	for mdef in [
		{"t": "Suncrest Twin Islands", "id": "manhattan"},
		{"t": "Tokyo — Shibuya Crossing", "id": "tokyo_shibuya"},
	]:
		var mid: String = mdef.id
		var mb := Button.new()
		mb.text = str(mdef.t)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.add_theme_font_size_override("font_size", 11)
		_style_button(mb)
		mb.pressed.connect(func():
			var wm = get_tree().get_first_node_in_group("world_manager")
			if wm and wm.has_method("switch_default_map"):
				wm.switch_default_map(mid)
			if _nav_map_canvas:
				_nav_map_canvas.queue_redraw()
		)
		city_row.add_child(mb)

	var map_frame := PanelContainer.new()
	map_frame.custom_minimum_size = Vector2(0, 300)
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", _make_card_style(BG_INSET, BORDER_STRONG, 6, 4, 4))
	vb.add_child(map_frame)

	_nav_map_canvas = NavMapCanvas.new()
	_nav_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nav_map_canvas.hud_ref = self
	_nav_map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	map_frame.add_child(_nav_map_canvas)

	_nav_map_status_lbl = Label.new()
	_nav_map_status_lbl.text = "$ Bank   ·   P Police HQ   ·   H Safehouse"
	_nav_map_status_lbl.add_theme_font_size_override("font_size", 11)
	_nav_map_status_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vb.add_child(_nav_map_status_lbl)


func _build_controls_ui(root: Control) -> void:
	var vb := _make_modal_panel(root, 640, 496)
	vb.add_theme_constant_override("separation", 5)
	_controls_panel = _find_modal_panel(vb)
	_modal_header(vb, "Controls")

	var groups := [
		["DRIVING", [
			["W / S", "Accelerate, brake, reverse"],
			["A / D", "Steer"],
			["Space", "Handbrake / Drift"],
			["Shift", "Nitro boost"],
			["1–5 / 0", "Manual / Auto gear"],
			["K", "Park lock"],
			["C", "Camera"],
			["R", "Road recovery"],
			["E", "Exit vehicle"],
		]],
		["ON FOOT", [
			["WASD", "Move"],
			["Shift / Space", "Sprint / Jump"],
			["E", "Interact / Enter"],
			["1–5 / 0", "Weapons / Holster"],
			["LMB / R", "Fire / Reload"],
		]],
		["SYSTEM", [
			["N / Tab", "Map / Garage"],
			["G / U", "World Loader / Updates"],
			["F3 / F4 / M", "Graphics / Weather / Audio"],
		]],
	]
	for grp in groups:
		_section_label(vb, str(grp[0]))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 2)
		vb.add_child(grid)
		for pair in grp[1]:
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 8)
			var kcap := PanelContainer.new()
			kcap.custom_minimum_size = Vector2(92, 18)
			kcap.add_theme_stylebox_override("panel", _make_card_style(Color(0.14, 0.17, 0.22, 0.96), BORDER_STRONG, 4, 6, 1))
			var kl := Label.new()
			kl.text = str(pair[0])
			kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			kl.add_theme_font_size_override("font_size", 10)
			kl.add_theme_color_override("font_color", ACCENT)
			kcap.add_child(kl)
			row.add_child(kcap)
			var dl := Label.new()
			dl.text = str(pair[1])
			dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dl.add_theme_font_size_override("font_size", 11)
			dl.add_theme_color_override("font_color", TEXT_PRIMARY)
			row.add_child(dl)
			grid.add_child(row)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var ctrl_btns := HBoxContainer.new()
	ctrl_btns.add_theme_constant_override("separation", 10)
	vb.add_child(ctrl_btns)

	_ctrl_ver_btn = Button.new()
	_ctrl_ver_btn.text = "Updates [U]"
	_ctrl_ver_btn.custom_minimum_size = Vector2(180, 30)
	_style_button(_ctrl_ver_btn, "default")
	_ctrl_ver_btn.pressed.connect(func(): toggle_update(true))
	ctrl_btns.add_child(_ctrl_ver_btn)

	var cls_b := Button.new()
	cls_b.text = "Resume"
	cls_b.custom_minimum_size = Vector2(0, 30)
	cls_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(cls_b, "primary")
	cls_b.pressed.connect(func(): toggle_controls(false))
	ctrl_btns.add_child(cls_b)

	_add_divider(vb)
	var credit_row := HBoxContainer.new()
	credit_row.add_theme_constant_override("separation", 8)
	vb.add_child(credit_row)

	var by_lbl := Label.new()
	by_lbl.text = "Developed by Arhaan"
	by_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	by_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	by_lbl.add_theme_font_size_override("font_size", 10)
	by_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	credit_row.add_child(by_lbl)

	var ig_link := Button.new()
	ig_link.text = "@arhaan.the.hounered.one  ↗"
	ig_link.focus_mode = Control.FOCUS_NONE
	ig_link.add_theme_font_size_override("font_size", 10)
	ig_link.add_theme_stylebox_override("normal", _make_card_style(Color(0.88, 0.28, 0.48, 0.12), Color(0.92, 0.34, 0.54, 0.40), 12, 10, 3))
	ig_link.add_theme_stylebox_override("hover", _make_card_style(Color(0.88, 0.28, 0.48, 0.24), Color(0.98, 0.44, 0.62, 0.72), 12, 10, 3))
	ig_link.add_theme_stylebox_override("pressed", _make_card_style(Color(0.88, 0.28, 0.48, 0.32), Color(0.98, 0.44, 0.62, 0.85), 12, 10, 3))
	ig_link.add_theme_color_override("font_color", Color(0.98, 0.76, 0.84))
	ig_link.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.94))
	ig_link.pressed.connect(func(): OS.shell_open("https://www.instagram.com/arhaan.the.hounered.one/"))
	credit_row.add_child(ig_link)


var _elev_grid: GridContainer = null
var _elev_interior_mode: bool = false

func _build_elevator_ui(root: Control) -> void:
	var vb := _make_modal_panel(root, 460, 380)
	_elevator_panel = _find_modal_panel(vb)
	_elev_hdr_lbl = _modal_header(vb, "Elevator", "Tap outside or ✕")

	_elev_quick_row = HBoxContainer.new()
	_elev_quick_row.add_theme_constant_override("separation", 8)
	vb.add_child(_elev_quick_row)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 196)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_elev_grid = GridContainer.new()
	_elev_grid.columns = 3
	_elev_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elev_grid.add_theme_constant_override("h_separation", 8)
	_elev_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_elev_grid)

	var cancel_b := Button.new()
	cancel_b.text = "Close"
	_style_button(cancel_b, "ghost")
	cancel_b.pressed.connect(func(): close_elevator_ui())
	vb.add_child(cancel_b)


func open_interior_elevator_ui(bldg_name: String, cur_floor: int, max_floor: int) -> void:
	_close_all_modals()
	_elev_interior_mode = true
	_elevator_open = true
	if _elev_hdr_lbl:
		var ft := "Lobby (G)" if cur_floor <= 0 else ("Roof (%dF)" % max_floor if cur_floor >= max_floor else "Floor %d" % cur_floor)
		_elev_hdr_lbl.text = "%s  ·  %s" % [bldg_name, ft]
	if _elev_quick_row:
		for qc in _elev_quick_row.get_children():
			qc.queue_free()
		for qdef in [["⚡ Lobby (G)", 0], ["★ Roof (%dF)" % max_floor, max_floor]]:
			var qfl: int = int(qdef[1])
			var qb := Button.new(); qb.text = str(qdef[0]); qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_button(qb, "primary" if qfl == cur_floor else "ok")
			qb.pressed.connect(func():
				close_elevator_ui()
				var wm = get_tree().get_first_node_in_group("world_manager")
				if wm and wm.get("interior_streamer") and wm.get("player_walker"):
					wm.interior_streamer.go_to_floor(qfl, wm.player_walker)
			)
			_elev_quick_row.add_child(qb)
	if _elev_grid:
		for ch in _elev_grid.get_children():
			ch.queue_free()
		for fl in range(max_floor - 1, 0, -1):
			var target_fl := fl
			var b := Button.new()
			b.text = "Floor %d" % fl
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_button(b, "primary" if fl == cur_floor else "default")
			b.pressed.connect(func():
				close_elevator_ui()
				var wm = get_tree().get_first_node_in_group("world_manager")
				if wm and wm.get("interior_streamer") and wm.get("player_walker"):
					wm.interior_streamer.go_to_floor(target_fl, wm.player_walker)
			)
			_elev_grid.add_child(b)
	if _elevator_panel: _elevator_panel.visible = true
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_update_ui(root: Control) -> void:
	# Subtle top-right buttons below GTA telemetry card: [N] Map + Check for Updates
	_hud_map_btn = Button.new()
	_hud_map_btn.text = "Map  [N]"
	_hud_map_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hud_map_btn.offset_left = -280
	_hud_map_btn.offset_top = 132
	_hud_map_btn.offset_right = -194
	_hud_map_btn.offset_bottom = 160
	_hud_map_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_hud_map_btn, "chip")
	_hud_map_btn.pressed.connect(func(): toggle_nav_map(true))
	root.add_child(_hud_map_btn)

	_hud_update_btn = Button.new()
	_hud_update_btn.text = "Check Updates  [U]"
	_hud_update_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hud_update_btn.offset_left = -188
	_hud_update_btn.offset_top = 132
	_hud_update_btn.offset_right = -18
	_hud_update_btn.offset_bottom = 160
	_hud_update_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_hud_update_btn, "chip")
	_hud_update_btn.pressed.connect(func():
		toggle_update(true)
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("auto_updater"):
			wm.auto_updater.check_for_updates(true)
	)
	root.add_child(_hud_update_btn)

	# Subtle floating update notification card directly below top-right chip
	_update_banner = PanelContainer.new()
	_update_banner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_update_banner.offset_left = -280
	_update_banner.offset_top = 166
	_update_banner.offset_right = -18
	_update_banner.offset_bottom = 238
	_update_banner.visible = false
	_update_banner.add_theme_stylebox_override("panel", _make_card_style(Color(0.065, 0.080, 0.095, 0.92), Color(0.24, 0.78, 0.52, 0.55), 8, 12, 8))
	root.add_child(_update_banner)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	_update_banner.add_child(bv)

	_update_banner_lbl = Label.new()
	_update_banner_lbl.text = "Update available"
	_update_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_banner_lbl.add_theme_font_size_override("font_size", 11)
	_update_banner_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	bv.add_child(_update_banner_lbl)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	bv.add_child(brow)

	var b_open := Button.new()
	b_open.text = "Update [U]"
	b_open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_open.add_theme_font_size_override("font_size", 11)
	_style_button(b_open, "ok")
	b_open.pressed.connect(func(): toggle_update(true))
	brow.add_child(b_open)

	var b_hide := Button.new()
	b_hide.text = "Later"
	b_hide.add_theme_font_size_override("font_size", 11)
	_style_button(b_hide, "ghost")
	b_hide.pressed.connect(func(): _update_banner.visible = false)
	brow.add_child(b_hide)

	# Full Updates Modal
	var vb := _make_modal_panel(root, 480, 296)
	_update_panel = _find_modal_panel(vb)
	_modal_header(vb, "Game Updates", "Tap outside or ✕")

	_update_ver_lbl = Label.new()
	_update_ver_lbl.text = "Installed: v1.0.7"
	_update_ver_lbl.add_theme_font_size_override("font_size", 13)
	_update_ver_lbl.add_theme_color_override("font_color", ACCENT)
	vb.add_child(_update_ver_lbl)

	var notes_box := PanelContainer.new()
	notes_box.add_theme_stylebox_override("panel", _make_card_style(BG_INSET, BORDER_SUBTLE, 6, 12, 10))
	notes_box.custom_minimum_size = Vector2(0, 88)
	vb.add_child(notes_box)

	_update_notes_lbl = Label.new()
	_update_notes_lbl.text = "Check for the latest release."
	_update_notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_notes_lbl.add_theme_font_size_override("font_size", 12)
	_update_notes_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	notes_box.add_child(_update_notes_lbl)

	_update_bar = ProgressBar.new()
	_update_bar.custom_minimum_size = Vector2(0, 8)
	_update_bar.show_percentage = false
	_update_bar.value = 0
	_update_bar.clip_contents = true
	var pb_bg := StyleBoxFlat.new(); pb_bg.bg_color = Color(1, 1, 1, 0.12); pb_bg.set_corner_radius_all(4)
	_update_bar_fill_sb = StyleBoxFlat.new(); _update_bar_fill_sb.bg_color = STATUS_OK; _update_bar_fill_sb.set_corner_radius_all(4)
	_update_bar.add_theme_stylebox_override("background", pb_bg)
	_update_bar.add_theme_stylebox_override("fill", _update_bar_fill_sb)
	vb.add_child(_update_bar)

	_update_pulse = ColorRect.new()
	_update_pulse.color = ACCENT
	_update_pulse.visible = false
	_update_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_pulse.size = Vector2(120, 8)
	_update_bar.add_child(_update_pulse)

	_update_status_lbl = Label.new()
	_update_status_lbl.text = "Ready"
	_update_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_status_lbl.add_theme_font_size_override("font_size", 11)
	_update_status_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vb.add_child(_update_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	_update_go_btn = Button.new()
	_update_go_btn.text = "Download Update"
	_update_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_go_btn.visible = false
	_style_button(_update_go_btn, "ok")
	_update_go_btn.pressed.connect(func():
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("auto_updater"):
			_update_go_btn.disabled = true
			if _update_check_btn:
				_update_check_btn.disabled = true
			wm.auto_updater.start_download()
	)
	btn_row.add_child(_update_go_btn)

	_update_check_btn = Button.new()
	_update_check_btn.text = "Check for Updates"
	_update_check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_update_check_btn)
	_update_check_btn.pressed.connect(func():
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("auto_updater"):
			wm.auto_updater.check_for_updates(true)
	)
	btn_row.add_child(_update_check_btn)

	var cls_u := Button.new()
	cls_u.text = "Close"
	_style_button(cls_u, "ghost")
	cls_u.pressed.connect(func(): toggle_update(false))
	btn_row.add_child(cls_u)


func _bind_auto_updater(au: Node) -> void:
	_updater_bound = true
	if _update_ver_lbl:
		_update_ver_lbl.text = "Installed: %s" % au.local_version_name
	if _ctrl_ver_btn:
		_ctrl_ver_btn.text = "Updates (%s)" % au.local_version_name
	au.update_check_started.connect(func():
		_update_check_anim_t = 0.0
		if _update_check_btn:
			_update_check_btn.disabled = true
			_update_check_btn.text = "Checking..."
		if _update_go_btn:
			_update_go_btn.disabled = true
		if _update_bar:
			_update_bar.value = 0
		if _update_pulse:
			_update_pulse.color = ACCENT
			_update_pulse.visible = true
		if _update_status_lbl:
			_update_status_lbl.text = "Connecting to update server..."
			_update_status_lbl.add_theme_color_override("font_color", ACCENT)
	)
	au.update_check_progress.connect(func(elapsed_s: float, attempt: int, max_attempts: int):
		if _update_status_lbl and au.state == "CHECKING":
			var att := (" (retry %d/%d)" % [attempt, max_attempts]) if attempt > 1 else ""
			_update_status_lbl.text = "Searching for latest release... %.1fs%s" % [elapsed_s, att]
			_update_status_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	)
	au.update_available.connect(func(info: Dictionary):
		var vname := str(info.get("version_name", "New version"))
		var smb := float(info.get("size_mb", 0.0))
		var notes := str(info.get("notes", ""))
		if _update_pulse:
			_update_pulse.visible = false
		if _update_bar_fill_sb:
			_update_bar_fill_sb.bg_color = STATUS_OK
		if _update_bar:
			_update_bar.value = 100.0
		if _update_banner_lbl:
			_update_banner_lbl.text = "Update %s ready  ·  %.1f MB" % [vname, smb]
		if _update_banner and not is_modal_open():
			_update_banner.visible = true
		if _hud_update_btn:
			_hud_update_btn.visible = false
		if _garage_update_btn:
			_garage_update_btn.text = "Download Update %s  [U]" % vname
			_style_button(_garage_update_btn, "ok")
		if _ctrl_ver_btn:
			_ctrl_ver_btn.text = "Update Ready (%s)" % vname
			_style_button(_ctrl_ver_btn, "ok")
		if _update_ver_lbl:
			_update_ver_lbl.text = "%s  →  %s  (%.1f MB)" % [au.local_version_name, vname, smb]
		if _update_notes_lbl:
			_update_notes_lbl.text = notes
		if _update_go_btn:
			_update_go_btn.visible = true
			_update_go_btn.disabled = false
			var auto_ok: bool = au.has_method("can_auto_install") and bool(au.can_auto_install())
			_update_go_btn.text = ("Download Update (%s)" % vname) if auto_ok else ("Open Release Page (%s)" % vname)
		if _update_check_btn:
			_update_check_btn.disabled = false
			_update_check_btn.text = "Check Again"
		if _update_status_lbl:
			_update_status_lbl.text = "New version found — click Download Update."
			_update_status_lbl.add_theme_color_override("font_color", STATUS_OK)
		show_toast("Update %s available — press U" % vname, 4.5)
	)
	au.update_not_available.connect(func(msg: String):
		if _update_pulse:
			_update_pulse.visible = false
		if _update_bar_fill_sb:
			_update_bar_fill_sb.bg_color = STATUS_OK
		if _update_bar:
			_update_bar.value = 100.0
		if _update_check_btn:
			_update_check_btn.disabled = false
			_update_check_btn.text = "Check Again"
		if _update_status_lbl:
			_update_status_lbl.text = msg
			_update_status_lbl.add_theme_color_override("font_color", STATUS_OK)
		if _update_notes_lbl:
			_update_notes_lbl.text = "No newer release is published right now."
		if _update_go_btn:
			_update_go_btn.visible = false
	)
	au.update_progress.connect(func(pct: float, dl_mb: float, tot_mb: float):
		if _update_bar_fill_sb:
			_update_bar_fill_sb.bg_color = STATUS_OK
		if _update_pulse:
			_update_pulse.visible = (dl_mb <= 0.01)
			if _update_pulse.visible:
				_update_pulse.color = STATUS_OK
		if _update_bar:
			_update_bar.value = pct
		if _update_status_lbl:
			if dl_mb <= 0.01:
				_update_status_lbl.text = "Waiting for download stream..."
			elif tot_mb > 0.05:
				_update_status_lbl.text = "Downloading %.1f / %.1f MB (%.0f%%)" % [dl_mb, tot_mb, pct]
			else:
				_update_status_lbl.text = "Downloading %.1f MB" % dl_mb
			_update_status_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	)
	au.update_error.connect(func(msg: String):
		if _update_pulse:
			_update_pulse.visible = false
		if _update_bar_fill_sb:
			_update_bar_fill_sb.bg_color = STATUS_ERR
		if _update_bar:
			_update_bar.value = 0.0
		if _update_check_btn:
			_update_check_btn.disabled = false
			_update_check_btn.text = "Retry Check"
		if _update_status_lbl:
			_update_status_lbl.text = msg
			_update_status_lbl.add_theme_color_override("font_color", STATUS_ERR)
		if _update_go_btn:
			_update_go_btn.disabled = false
	)
	au.update_ready_to_restart.connect(func():
		if _update_pulse:
			_update_pulse.visible = false
		if _update_banner:
			_update_banner.visible = false
		if _update_bar:
			_update_bar.value = 100.0
		if _update_status_lbl:
			_update_status_lbl.text = "Installing update and restarting..."
			_update_status_lbl.add_theme_color_override("font_color", STATUS_OK)
	)


func is_modal_open() -> bool:
	return _garage_open or _gmaps_open or _controls_open or _elevator_open or _nav_map_open or _update_open


func _refresh_garage_gfx_buttons(active_idx: int) -> void:
	for gb in _garage_gfx_btns:
		if is_instance_valid(gb):
			var gi: int = int(gb.get_meta("gfx_idx", -1))
			_style_button(gb, "primary" if gi == active_idx else "default")


func _sync_modal_backdrop() -> void:
	if _modal_backdrop:
		_modal_backdrop.visible = is_modal_open()


func _close_all_modals() -> void:
	_garage_open = false
	_gmaps_open = false
	_controls_open = false
	_elevator_open = false
	_nav_map_open = false
	_update_open = false
	if _garage_panel: _garage_panel.visible = false
	if _gmaps_panel: _gmaps_panel.visible = false
	if _controls_panel: _controls_panel.visible = false
	if _elevator_panel: _elevator_panel.visible = false
	if _nav_map_panel: _nav_map_panel.visible = false
	if _update_panel: _update_panel.visible = false
	_sync_modal_backdrop()


func toggle_nav_map(force = null) -> void:
	var nxt := not _nav_map_open if force == null else bool(force)
	_close_all_modals()
	_nav_map_open = nxt
	if _nav_map_panel:
		_nav_map_panel.visible = nxt
	if _nav_map_open and _nav_map_canvas:
		var wm = get_tree().get_first_node_in_group("world_manager")
		_nav_map_canvas.wm = wm
		if wm and wm.has_method("get_map_nav_data") and _nav_map_hdr_lbl:
			_nav_map_hdr_lbl.text = "Navigation Map  ·  %s" % str(wm.get_map_nav_data().get("name", "City"))
		_nav_map_canvas.queue_redraw()
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal_open() else Input.MOUSE_MODE_CAPTURED


func toggle_garage(force = null) -> void:
	var nxt := not _garage_open if force == null else bool(force)
	_close_all_modals()
	_garage_open = nxt
	_garage_panel.visible = nxt
	if _garage_open:
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm:
			_refresh_garage_gfx_buttons(int(wm.quality_preset))
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal_open() else Input.MOUSE_MODE_CAPTURED


func toggle_gmaps(force = null) -> void:
	var nxt := not _gmaps_open if force == null else bool(force)
	_close_all_modals()
	_gmaps_open = nxt
	if _gmaps_open:
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("gmaps_bridge"):
			var gb: GoogleMapsBridge = wm.gmaps_bridge
			if not gb.sync_status.is_connected(_on_gmaps_status):
				gb.sync_status.connect(_on_gmaps_status)
			if _gmaps_key_edit.text.is_empty():
				_gmaps_key_edit.text = gb.get_configured_api_key()
	_gmaps_panel.visible = _gmaps_open
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal_open() else Input.MOUSE_MODE_CAPTURED


func toggle_controls(force = null) -> void:
	var nxt := not _controls_open if force == null else bool(force)
	_close_all_modals()
	_controls_open = nxt
	if _controls_panel: _controls_panel.visible = nxt
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal_open() else Input.MOUSE_MODE_CAPTURED


func toggle_update(force = null) -> void:
	var nxt := not _update_open if force == null else bool(force)
	_close_all_modals()
	_update_open = nxt
	if _update_open:
		var wm = get_tree().get_first_node_in_group("world_manager")
		if wm and wm.get("auto_updater"):
			var au: Node = wm.auto_updater
			if not _updater_bound:
				_bind_auto_updater(au)
			if au.state == "IDLE":
				au.check_for_updates(true)
	if _update_panel:
		_update_panel.visible = _update_open
	if _update_open and _update_banner:
		_update_banner.visible = false
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_modal_open() else Input.MOUSE_MODE_CAPTURED


func open_elevator_ui(tower_idx: int, cur_floor: int) -> void:
	_close_all_modals()
	_elev_interior_mode = false
	_elev_tower_idx = tower_idx
	_elevator_open = true
	if _elev_hdr_lbl:
		var fl_txt := "Basement" if cur_floor < 0 else ("Lobby" if cur_floor == 0 else ("Roof" if cur_floor >= 8 else "Floor %d" % cur_floor))
		var tnames := ["Tower A", "Tower B", "Tower C", "Tower D", "Tower E"]
		_elev_hdr_lbl.text = "%s Elevator  ·  %s" % [tnames[clampi(tower_idx, 0, 4)], fl_txt]
	if _elev_grid:
		for ch in _elev_grid.get_children():
			ch.queue_free()
		for fl_def in [["Roof", 8], ["Floor 7", 7], ["Floor 6", 6], ["Floor 5", 5], ["Floor 4", 4], ["Floor 3", 3], ["Floor 2", 2], ["Floor 1", 1], ["Lobby (G)", 0], ["Parking (B)", -1]]:
			var fn: int = int(fl_def[1])
			var b := Button.new(); b.text = str(fl_def[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _style_button(b)
			b.pressed.connect(func():
				var wm = get_tree().get_first_node_in_group("world_manager")
				close_elevator_ui()
				if wm and wm.has_method("ride_society_elevator"):
					wm.ride_society_elevator(_elev_tower_idx, fn, true)
			)
			_elev_grid.add_child(b)
	if _elevator_panel: _elevator_panel.visible = true
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_elevator_ui() -> void:
	_elevator_open = false
	if _elevator_panel: _elevator_panel.visible = false
	_sync_modal_backdrop()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_gmaps_status(msg: String, is_err: bool) -> void:
	if _gmaps_status_lbl:
		_gmaps_status_lbl.text = msg
		_gmaps_status_lbl.add_theme_color_override("font_color", STATUS_ERR if is_err else STATUS_OK)


func show_toast(msg: String, duration: float = 2.6) -> void:
	if _toast_lbl and _toast_pill:
		_toast_lbl.text = msg
		_toast_pill.visible = not msg.is_empty()
		_toast_t = duration


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P and not _gmaps_open:
			toggle_controls()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB and not _gmaps_open:
			toggle_garage()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_U and not _gmaps_open:
			toggle_update()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_N and not _gmaps_open:
			toggle_nav_map()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_G and not is_modal_open():
			toggle_gmaps(true)
			get_viewport().set_input_as_handled()
		elif _elevator_open:
			var wm = get_tree().get_first_node_in_group("world_manager")
			if event.keycode == KEY_ESCAPE:
				close_elevator_ui()
				get_viewport().set_input_as_handled()
			elif _elev_interior_mode and wm and wm.get("interior_streamer") and wm.get("player_walker"):
				var ist = wm.get("interior_streamer")
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					close_elevator_ui()
					ist.go_to_floor(mini(int(ist.total_floors), int(event.keycode) - int(KEY_0)), wm.player_walker)
					get_viewport().set_input_as_handled()
				elif event.keycode == KEY_0 or event.keycode == KEY_G:
					close_elevator_ui()
					ist.go_to_floor(0, wm.player_walker)
					get_viewport().set_input_as_handled()
				elif event.keycode == KEY_R:
					close_elevator_ui()
					ist.go_to_floor(int(ist.total_floors), wm.player_walker)
					get_viewport().set_input_as_handled()
			elif event.keycode >= KEY_1 and event.keycode <= KEY_7:
				var fn: int = int(event.keycode) - int(KEY_0)
				close_elevator_ui()
				if wm and wm.has_method("ride_society_elevator"):
					wm.ride_society_elevator(_elev_tower_idx, fn, true)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_0 or event.keycode == KEY_G:
				close_elevator_ui()
				if wm and wm.has_method("ride_society_elevator"):
					wm.ride_society_elevator(_elev_tower_idx, 0, true)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_B:
				close_elevator_ui()
				if wm and wm.has_method("ride_society_elevator"):
					wm.ride_society_elevator(_elev_tower_idx, -1, true)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_8 or event.keycode == KEY_R:
				close_elevator_ui()
				if wm and wm.has_method("ride_society_elevator"):
					wm.ride_society_elevator(_elev_tower_idx, 8, true)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if is_modal_open():
				_close_all_modals()
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0 and _toast_pill:
			_toast_pill.visible = false
			if _toast_lbl:
				_toast_lbl.text = ""

	var wm = get_tree().get_first_node_in_group("world_manager")
	if not _updater_bound and wm and wm.get("auto_updater"):
		_bind_auto_updater(wm.auto_updater)
	if _update_pulse and _update_pulse.visible and _update_bar:
		_update_check_anim_t += delta
		var bw := maxf(_update_bar.size.x, 120.0)
		var seg_w := clampf(bw * 0.30, 56.0, 140.0)
		var sweep := 0.5 - 0.5 * cos(_update_check_anim_t * 3.8)
		_update_pulse.position = Vector2(sweep * (bw - seg_w), 0.0)
		_update_pulse.size = Vector2(seg_w, _update_bar.size.y if _update_bar.size.y > 0.0 else 8.0)
	if _hud_map_btn:
		var mob_m = wm.get_node_or_null("MobileControls") if wm else null
		_hud_map_btn.visible = (not is_modal_open()) and not (mob_m != null and bool(mob_m.visible))
	if _hud_update_btn:
		var banner_on: bool = _update_banner != null and _update_banner.visible
		_hud_update_btn.visible = (not is_modal_open()) and (not banner_on)
	if _nav_map_open and _nav_map_canvas:
		_nav_map_canvas.queue_redraw()
	var car: AlpineCar = wm.player_car if wm else null
	_radar_t += delta
	if _radar is AlpineRadar and _radar_t >= 0.08:
		_radar_t = 0.0
		_radar.wm = wm
		_radar.car = car
		_radar.queue_redraw()
	if _fx_overlay is WeatherFXOverlay:
		var storm_on: bool = wm != null and int(wm.get("weather_idx")) == 2 and int(wm.get("quality_preset")) != 2
		_fx_overlay.visible = storm_on
		if storm_on:
			_fx_overlay.wm = wm
			_fx_overlay.queue_redraw()

	if wm:
		var qn: String = wm.QUALITY_NAMES[int(wm.quality_preset)]
		var wn: String = wm.WEATHER_NAMES[int(wm.weather_idx)]
		_tech_lbl.text = "%d FPS  ·  %s  ·  %s" % [Engine.get_frames_per_second(), wn, qn]
		var gb = wm.get("gmaps_bridge")
		if _gmaps_attr_lbl:
			_gmaps_attr_lbl.visible = true
			_gmaps_attr_lbl.text = str(gb.attribution_text) if gb else "Map data © OpenStreetMap contributors"

		var ptxt := ""
		if bool(wm.get("on_foot")) and wm.get("player_walker"):
			ptxt = str(wm.player_walker.context_prompt)
		elif car and car.speed_kmh < 8.0:
			ptxt = "[E] Exit"
		if _prompt_lbl and _prompt_pill:
			_prompt_lbl.text = ptxt
			_prompt_pill.visible = (not ptxt.is_empty()) and (not is_modal_open())

		if wm.race_active:
			_race_lbl.text = "Sprint  %d/%d  ·  %.1fs" % [wm.next_cp_idx, wm.checkpoints.size(), wm.race_timer]
		elif str(wm.get("current_map_id")) == "manhattan":
			var b_cnt: int = wm.manhattan_city.buildings.size() if wm.get("manhattan_city") else 0
			_race_lbl.text = "Twin Islands  ·  %d Buildings" % b_cnt
		elif str(wm.get("current_map_id")) == "tokyo_shibuya":
			_race_lbl.text = "Tokyo  ·  Shibuya Crossing"
		else:
			var best_s := "%.1fs" % wm.best_summit_time if wm.best_summit_time < 9000.0 else "—"
			_race_lbl.text = "Free Roam  ·  Best %s" % best_s
		var cur_mid_s := str(wm.get("current_map_id"))
		if cur_mid_s == "manhattan" or cur_mid_s == "tokyo_shibuya":
			var ist_n = wm.get("interior_streamer")
			if ist_n and bool(ist_n.get("is_inside")):
				_score_lbl.text = "Floor %d/%d  ·  Score %d" % [int(ist_n.current_floor), int(ist_n.total_floors), car.total_score if car else 0]
			else:
				_score_lbl.text = "Score %d" % (car.total_score if car else 0)
		else:
			_score_lbl.text = "Score %d  ·  Coins %d/12" % [car.total_score if car else 0, wm.coins_collected]

		# Keep Top-Left card, Touch Buttons, Radar & Speedometer 100% collision-free!
		var mob_n = wm.get_node_or_null("MobileControls")
		var mob_on: bool = (mob_n != null and bool(mob_n.visible))
		if _tl_card:
			if mob_on:
				_tl_card.position = Vector2(18, 10)
				_tl_card.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, BORDER_SUBTLE, 8, 10, 4))
				if _tl_accent: _tl_accent.custom_minimum_size = Vector2(3, 28)
				if _tl_title: _tl_title.add_theme_font_size_override("font_size", 11)
				if _car_lbl: _car_lbl.add_theme_font_size_override("font_size", 10)
				if _tech_lbl: _tech_lbl.add_theme_font_size_override("font_size", 9)
			else:
				_tl_card.position = Vector2(18, 16)
				_tl_card.add_theme_stylebox_override("panel", _make_card_style(BG_CHIP, BORDER_SUBTLE, 8, 12, 8))
				if _tl_accent: _tl_accent.custom_minimum_size = Vector2(3, 36)
				if _tl_title: _tl_title.add_theme_font_size_override("font_size", 14)
				if _car_lbl: _car_lbl.add_theme_font_size_override("font_size", 12)
				if _tech_lbl: _tech_lbl.add_theme_font_size_override("font_size", 10)
		if _radar:
			if mob_on:
				_radar.set_anchors_preset(Control.PRESET_TOP_LEFT)
				_radar.offset_left = 18; _radar.offset_top = 176
				_radar.offset_right = 120; _radar.offset_bottom = 278
			else:
				_radar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
				_radar.offset_left = 20; _radar.offset_top = -156
				_radar.offset_right = 156; _radar.offset_bottom = -20
		if _speed_card:
			if mob_on:
				_speed_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
				_speed_card.offset_left = 130; _speed_card.offset_top = 176
				_speed_card.offset_right = 282; _speed_card.offset_bottom = 276
				if _speed_num_lbl: _speed_num_lbl.add_theme_font_size_override("font_size", 32)
			else:
				_speed_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
				_speed_card.offset_left = -256; _speed_card.offset_top = -126
				_speed_card.offset_right = -18; _speed_card.offset_bottom = -18
				if _speed_num_lbl: _speed_num_lbl.add_theme_font_size_override("font_size", 42)
		if _speed_hints_lbl:
			_speed_hints_lbl.visible = not mob_on

		var acts = wm.get("action_systems")
		if acts:
			var p_loot: int = int(acts.pending_loot)
			if _cash_lbl:
				_cash_lbl.text = ("$%d  (+$%d LOOT)" % [int(acts.cash), p_loot]) if p_loot > 0 else ("$%d" % int(acts.cash))
			if _wanted_lbl:
				var ws: int = int(acts.wanted_stars)
				if ws > 0:
					var blink_w := fmod(float(Time.get_ticks_msec()) * 0.006, 1.0) < 0.5
					_wanted_lbl.text = "★".repeat(ws)
					_wanted_lbl.add_theme_color_override("font_color", STATUS_ERR if blink_w else ACCENT)
				else:
					_wanted_lbl.text = ""
			if _hp_bar:
				_hp_bar.value = float(acts.health)
			if _mission_lbl:
				_mission_lbl.text = str(acts.mission_text)
			var armed: bool = bool(wm.get("on_foot")) and int(acts.active_weapon_idx) >= 0 and not is_modal_open()
			if _crosshair:
				_crosshair.visible = armed
			if _weapon_pill and _weapon_lbl:
				_weapon_pill.visible = armed
				if armed:
					var wi: int = int(acts.active_weapon_idx)
					var wd: Dictionary = acts.WEAPONS[wi]
					_weapon_lbl.text = "[%d] %s  ·  %d/%d" % [wi + 1, str(wd.name), int(acts.ammo[wi]), int(wd.mag)]
		else:
			if _crosshair: _crosshair.visible = false
			if _weapon_pill: _weapon_pill.visible = false

	if wm and bool(wm.get("on_foot")) and wm.get("player_walker"):
		var pw: PlayerWalker = wm.get("player_walker")
		_car_lbl.text = "On Foot"
		_speed_num_lbl.text = "%d" % roundi(pw.speed_kmh)
		if _gear_pill: _gear_pill.visible = false
		if _rpm_bar: _rpm_bar.visible = false
		_alt_lbl.text = "City  ·  %dm" % roundi(pw.global_position.y)
		if car:
			_nitro_bar.value = car.nitro
		_drift_pill.visible = false
	elif car:
		_car_lbl.text = "%s  ·  %s" % [AlpineCar.CAR_SPECS[car.car_idx].name, AlpineCar.CAM_NAMES[car.cam_mode]]
		_speed_num_lbl.text = "%d" % roundi(car.speed_kmh)
		if _gear_pill and _gear_lbl:
			_gear_pill.visible = true
			_gear_lbl.text = car.get_gear_label()
			var is_rev := (car.current_gear < 0)
			if is_rev:
				_gear_lbl.add_theme_color_override("font_color", STATUS_ERR)
				_gear_pill.add_theme_stylebox_override("panel", _make_card_style(Color(0.92, 0.36, 0.34, 0.16), STATUS_ERR, 6, 8, 2))
			elif car.manual_gear_mode:
				_gear_lbl.add_theme_color_override("font_color", ACCENT_DARK)
				_gear_pill.add_theme_stylebox_override("panel", _make_card_style(ACCENT, ACCENT, 6, 8, 2))
			else:
				_gear_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
				_gear_pill.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 1.0, 1.0, 0.09), BORDER_STRONG, 6, 8, 2))
		if _rpm_bar:
			_rpm_bar.visible = true
			_rpm_bar.value = clampf(car.engine_rpm_norm * 100.0, 0.0, 100.0)
		var surf: String = wm.get_surface_at(car.global_position) if wm else "Road"
		var gear_hint := ("M" if car.manual_gear_mode else "Auto")
		_alt_lbl.text = ("Parked  ·  " if car.is_parked else "") + ("%s  ·  %s  ·  %dm" % [gear_hint, surf.capitalize(), roundi(car.global_position.y)])
		_nitro_bar.value = car.nitro
		var dtxt := ""
		if car.is_parked:
			dtxt = "PARK LOCK  [K]"
		elif car.live_drift_pts > 0:
			dtxt = "DRIFT  +%d" % car.live_drift_pts
		elif car.air_time > 0.3:
			dtxt = "AIR  %.1fs" % car.air_time
		_drift_lbl.text = dtxt
		_drift_pill.visible = (not dtxt.is_empty()) and (not is_modal_open())
