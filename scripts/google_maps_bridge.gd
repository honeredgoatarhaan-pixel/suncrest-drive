extends Node
class_name GoogleMapsBridge

# Dual Real-World Map Loader:
# 1) FREE ZERO-KEY PIPELINE (default): Nominatim/Photon + OpenStreetMap API v0.6 + Open-Meteo Elevation
# 2) OPTIONAL GOOGLE MAPS PLATFORM PIPELINE: Geocoding v4 + Places API (New) + Elevation API

signal sync_status(msg: String, is_error: bool)
signal sync_completed(summary: Dictionary)

const SOLUTION_ID := "gmp_git_agentskills_v1"
const PLACES_FIELDS := "places.id,places.displayName,places.formattedAddress,places.location,places.primaryType,places.types,places.rating,places.userRatingCount,places.googleMapsUri"

var is_synced: bool = false
var last_address: String = "Suncrest City"
var last_lat: float = 0.0
var last_lng: float = 0.0
var last_error: String = ""
var attribution_text: String = "OpenStreetMap contributors (ODbL) & Open-Meteo"

var _api_key: String = ""
var _busy: bool = false
var _halted_key: String = ""


func get_configured_api_key() -> String:
	var env_k := OS.get_environment("GOOGLE_MAPS_API_KEY").strip_edges()
	if not env_k.is_empty():
		return env_k
	for env_path in ["res://.env", "user://.env"]:
		if FileAccess.file_exists(env_path):
			for line in FileAccess.get_file_as_string(env_path).split("\n"):
				var ln := line.strip_edges()
				if ln.begins_with("GOOGLE_MAPS_API_KEY="):
					return ln.substr("GOOGLE_MAPS_API_KEY=".length()).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return _api_key


func set_session_api_key(k: String) -> void:
	var trimmed := k.strip_edges()
	if trimmed != _api_key:
		_halted_key = ""
	_api_key = trimmed


func start_free_osm_sync(address_query: String, world: Node) -> void:
	if _busy:
		sync_status.emit("Map sync already in progress...", false)
		return
	var q := address_query.strip_edges()
	if q.is_empty():
		sync_status.emit("Enter any city, area, or neighborhood name.", true)
		return
	_busy = true
	sync_status.emit("1/3 Finding coordinates for \"%s\" (Free Nominatim)..." % q, false)

	var ua := PackedStringArray(["User-Agent: SuncrestDrive/1.0", "Accept: application/json"])
	var nom_url := "https://nominatim.openstreetmap.org/search?q=%s&format=json&limit=1" % q.uri_encode()
	var nom_res := await _http_request_any(nom_url, HTTPClient.METHOD_GET, ua, "")
	if not bool(nom_res.ok) or not (nom_res.data is Array) or (nom_res.data as Array).is_empty():
		_busy = false
		sync_status.emit("Area not found via Nominatim (%s). Try a nearby city or street." % str(nom_res.err), true)
		return

	var top: Dictionary = (nom_res.data as Array)[0]
	var c_lat := float(top.get("lat", 40.7580))
	var c_lon := float(top.get("lon", -73.9855))
	var label := str(top.get("display_name", q)).split(",")[0].strip_edges() + ", " + q

	sync_status.emit("2/3 Downloading exact OpenStreetMap roads & buildings around (%.4f, %.4f)..." % [c_lat, c_lon], false)
	var min_lon := c_lon - 0.0052
	var max_lon := c_lon + 0.0052
	var min_lat := c_lat - 0.0046
	var max_lat := c_lat + 0.0046
	var osm_url := "https://api.openstreetmap.org/api/0.6/map?bbox=%.5f,%.5f,%.5f,%.5f" % [min_lon, min_lat, max_lon, max_lat]
	var osm_res := await _http_request_any(osm_url, HTTPClient.METHOD_GET, ua, "")
	if not bool(osm_res.ok) or not (osm_res.data is Dictionary):
		_busy = false
		sync_status.emit("OpenStreetMap download failed (%s)." % str(osm_res.err), true)
		return

	var raw: Dictionary = osm_res.data
	var elems: Array = raw.get("elements", [])
	var cos_lat := maxf(0.1, cos(deg_to_rad(c_lat)))
	var node_map: Dictionary = {}
	for e in elems:
		if str(e.get("type", "")) == "node":
			var nx := (float(e.get("lon", c_lon)) - c_lon) * 111320.0 * cos_lat
			var nz := -(float(e.get("lat", c_lat)) - c_lat) * 110540.0
			node_map[str(int(float(e.get("id", 0))))] = [nx, nz]

	var roads := []
	var buildings := []
	var pois := []
	for e in elems:
		var tags = e.get("tags", null)
		if not (tags is Dictionary):
			continue
		if str(e.get("type", "")) == "node" and tags.has("name"):
			var p: Array = node_map.get(str(int(float(e.get("id", 0)))), [0.0, 0.0])
			var k := str(tags.get("shop", tags.get("amenity", tags.get("place", "landmark"))))
			pois.append({"id": str(e.get("id", "")), "name": str(tags.get("name", "")), "kind": k, "x": p[0], "z": p[1]})
		elif str(e.get("type", "")) == "way" and e.has("nodes"):
			var pts := []
			for nid in e.nodes:
				var key_id := str(int(float(nid)))
				if node_map.has(key_id):
					pts.append(node_map[key_id])
			if pts.size() < 2:
				continue
			if tags.has("highway"):
				roads.append({"id": str(e.get("id", "")), "type": str(tags.highway), "name": str(tags.get("name", "")), "pts": pts})
			elif tags.has("building") and pts.size() >= 4:
				var cnt := pts.size() - 1 if (pts[0][0] == pts[pts.size() - 1][0] and pts[0][1] == pts[pts.size() - 1][1]) else pts.size()
				if cnt < 3:
					continue
				var sx := 0.0; var sz := 0.0; var min_x := 1e9; var max_x := -1e9; var min_z := 1e9; var max_z := -1e9
				for i in cnt:
					var px := float(pts[i][0]); var pz := float(pts[i][1])
					sx += px; sz += pz
					min_x = minf(min_x, px); max_x = maxf(max_x, px)
					min_z = minf(min_z, pz); max_z = maxf(max_z, pz)
				var cx := sx / float(cnt); var cz := sz / float(cnt)
				var bw := max_x - min_x; var bd := max_z - min_z
				if bw < 2.2 or bd < 2.2 or absf(cx) > 490.0 or absf(cz) > 490.0:
					continue
				var poly := []
				for i in cnt:
					poly.append([float(pts[i][0]) - cx, float(pts[i][1]) - cz])
				buildings.append({"id": str(e.get("id", "")), "cx": cx, "cz": cz, "w": bw, "d": bd, "kind": str(tags.building), "name": str(tags.get("name", "")), "poly": poly})

	sync_status.emit("3/3 Sampling real terrain elevation via Open-Meteo...", false)
	var lats := PackedStringArray(); var lons := PackedStringArray()
	for gz in 9:
		var la := max_lat - (float(gz) / 8.0) * (max_lat - min_lat)
		for gx in 9:
			var lo := min_lon + (float(gx) / 8.0) * (max_lon - min_lon)
			lats.append("%.5f" % la)
			lons.append("%.5f" % lo)
	var el_url := "https://api.open-meteo.com/v1/elevation?latitude=%s&longitude=%s" % [",".join(lats), ",".join(lons)]
	var el_res := await _http_request_any(el_url, HTTPClient.METHOD_GET, ua, "")
	var elevs: Array = []
	if bool(el_res.ok) and el_res.data is Dictionary:
		elevs = el_res.data.get("elevation", [])

	var osm_dict := {"roads": roads, "buildings": buildings, "pois": pois}
	if world and world.has_method("apply_live_osm_world"):
		world.apply_live_osm_world(label.to_upper(), osm_dict, elevs, 9)

	is_synced = true
	last_address = q
	last_lat = c_lat
	last_lng = c_lon
	attribution_text = "OpenStreetMap contributors (ODbL) & Open-Meteo (%d buildings, %d roads)" % [buildings.size(), roads.size()]
	_busy = false
	sync_status.emit("Loaded %s (%d buildings, %d streets — No Key Used!)" % [q, buildings.size(), roads.size()], false)


func start_district_sync(address_query: String, provided_key: String, world: Node, _fetch_sv: bool = false) -> void:
	if _busy:
		sync_status.emit("Sync already in progress...", false)
		return
	var q := address_query.strip_edges()
	var key := provided_key.strip_edges()
	if key.is_empty():
		key = get_configured_api_key()
	if key.is_empty():
		await start_free_osm_sync(q, world)
		return

	var dedup_id := "%s::%s" % [q.to_lower(), key.left(8)]
	if _halted_key == dedup_id:
		sync_status.emit("Halted failed query (%s). Edit location or key." % last_error, true)
		return

	_api_key = key
	_busy = true
	last_error = ""
	sync_status.emit("Geocoding \"%s\" via Google Maps..." % q, false)
	var geo_url := "https://geocode.googleapis.com/v4/geocode/address/" + q.uri_encode()
	var geo_hdrs := PackedStringArray([
		"Content-Type: application/json",
		"X-Goog-Api-Key: " + key,
		"X-Goog-FieldMask: results.placeId,results.location,results.formattedAddress",
		"X-Goog-Maps-Solution-ID: " + SOLUTION_ID,
	])
	var geo_res := await _http_request_any(geo_url, HTTPClient.METHOD_GET, geo_hdrs, "")
	if not bool(geo_res.ok) or not (geo_res.data is Dictionary):
		_latch_failure(dedup_id, "Geocoding failed: %s" % str(geo_res.err))
		return
	var results: Array = geo_res.data.get("results", [])
	if results.is_empty():
		_latch_failure(dedup_id, "Location not found.")
		return
	var top: Dictionary = results[0]
	var loc: Dictionary = top.get("location", {})
	last_lat = float(loc.get("latitude", 0.0))
	last_lng = float(loc.get("longitude", 0.0))
	last_address = str(top.get("formattedAddress", q))

	sync_status.emit("Fetching Google Places around (%.4f, %.4f)..." % [last_lat, last_lng], false)
	var pl_hdrs := PackedStringArray([
		"Content-Type: application/json",
		"X-Goog-Api-Key: " + key,
		"X-Goog-FieldMask: " + PLACES_FIELDS,
		"X-Goog-Maps-Solution-ID: " + SOLUTION_ID,
	])
	var pl_body := JSON.stringify({"maxResultCount": 20, "rankPreference": "DISTANCE", "locationRestriction": {"circle": {"center": {"latitude": last_lat, "longitude": last_lng}, "radius": 380.0}}})
	var pl_res := await _http_request_any("https://places.googleapis.com/v1/places:searchNearby", HTTPClient.METHOD_POST, pl_hdrs, pl_body)
	if not bool(pl_res.ok) or not (pl_res.data is Dictionary):
		_latch_failure(dedup_id, "Places API failed: %s" % str(pl_res.err))
		return

	var cos_lat := maxf(0.1, cos(deg_to_rad(last_lat)))
	var bldgs := []; var pois := []
	for rp in pl_res.data.get("places", []):
		var ploc: Dictionary = rp.get("location", {})
		var dx := (float(ploc.get("longitude", last_lng)) - last_lng) * 111320.0 * cos_lat
		var dz := -(float(ploc.get("latitude", last_lat)) - last_lat) * 110540.0
		var nm := str(rp.get("displayName", {}).get("text", "Shop"))
		var ptype := str(rp.get("primaryType", "store"))
		pois.append({"id": str(rp.get("id", "")), "name": nm, "kind": ptype, "x": dx, "z": dz})
		bldgs.append({"id": str(rp.get("id", "")), "cx": dx, "cz": dz, "w": 13.0, "d": 10.0, "kind": ptype, "name": nm, "poly": [[-6.5, -5.0], [6.5, -5.0], [6.5, 5.0], [-6.5, 5.0]]})

	var osm_like := {"roads": [], "buildings": bldgs, "pois": pois}
	if world and world.has_method("apply_live_osm_world"):
		world.apply_live_osm_world(last_address.to_upper(), osm_like, [], 0)
	is_synced = true
	_busy = false
	attribution_text = "Google Maps Platform (%s)" % last_address
	sync_status.emit("Synced via Google Maps: %s (%d places)" % [last_address, pois.size()], false)


func _latch_failure(dedup_id: String, msg: String) -> void:
	_busy = false
	_halted_key = dedup_id
	last_error = msg
	sync_status.emit(msg, true)


func _http_request_any(url: String, method: int, headers: PackedStringArray, body: String) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 20.0
	add_child(req)
	var err := req.request(url, headers, method, body)
	if err != OK:
		req.queue_free()
		return {"ok": false, "err": "HTTP start %d" % err, "data": null}
	var res: Array = await req.request_completed
	if is_instance_valid(req):
		req.queue_free()
	var result_code: int = int(res[0])
	var code: int = int(res[1])
	var bytes: PackedByteArray = res[3]
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "err": "Network %d" % result_code, "data": null}
	if bytes.is_empty():
		return {"ok": false, "err": "Empty HTTP %d response" % code, "data": null}
	var parsed = JSON.parse_string(bytes.get_string_from_utf8())
	if code in [400, 403, 429] or code < 200 or code >= 300:
		return {"ok": false, "err": "HTTP %d" % code, "data": parsed}
	return {"ok": true, "err": "", "data": parsed}
