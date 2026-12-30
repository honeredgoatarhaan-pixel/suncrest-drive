extends Node
class_name AlpineAutoUpdater

signal update_check_started()
signal update_check_progress(elapsed_s: float, attempt: int, max_attempts: int)
signal update_available(info: Dictionary)
signal update_not_available(msg: String)
signal update_progress(pct: float, downloaded_mb: float, total_mb: float)
signal update_error(msg: String)
signal update_ready_to_restart()

const VERSION_FILE := "res://version.json"
const STAGED_TMP_PATH := "user://pending_update.tmp"
const ALLOWED_REPO_PREFIX := "https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/"
const MAX_PCK_DL_BYTES := 268435456 # 256 MB cap
const MAX_EXE_DL_BYTES := 335544320 # 320 MB cap

var local_version: int = 1
var local_version_name: String = "v1.0.0"
var local_engine_version: int = 1
var manifest_url: String = ""

var state: String = "IDLE" # IDLE | CHECKING | AVAILABLE | UP_TO_DATE | DOWNLOADING | APPLYING | ERROR
var status_text: String = "Ready"
var remote_info: Dictionary = {}

var _check_req: HTTPRequest = null
var _dl_req: HTTPRequest = null
var _manual_check: bool = false
var _check_elapsed: float = 0.0
var _check_attempt: int = 0
var _check_max_attempts: int = 2
var _dl_elapsed: float = 0.0
var _dl_kind: String = "pck_gz"
var _dl_expected_sha256: String = ""
var _dl_expected_pck_sha256: String = ""
var _dl_expected_bytes: int = 0


func _ready() -> void:
	_load_local_version()
	if DisplayServer.get_name() != "headless":
		var t := get_tree().create_timer(2.2)
		t.timeout.connect(func():
			if _is_trusted_release_url(manifest_url) and state == "IDLE":
				check_for_updates(false)
		)


func _load_local_version() -> void:
	if FileAccess.file_exists(VERSION_FILE):
		var txt := FileAccess.get_file_as_string(VERSION_FILE)
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary:
			local_version = int(parsed.get("version", 1))
			local_version_name = str(parsed.get("version_name", "v1.0.0"))
			local_engine_version = int(parsed.get("engine_version", 1))
			manifest_url = str(parsed.get("manifest_url", "")).strip_edges()


func _is_trusted_release_url(url: String) -> bool:
	if url.is_empty():
		return false
	if not url.begins_with(ALLOWED_REPO_PREFIX):
		return false
	if url.contains("..") or url.contains("\\") or url.contains("@") or url.contains(" ") or url.contains("\n") or url.contains("\r"):
		return false
	return true


func _is_valid_sha256(s: String) -> bool:
	if s.length() != 64:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not ok:
			return false
	return true


func _sanitize_version_name(s: String) -> String:
	var out := ""
	var limit := mini(s.length(), 32)
	for i in limit:
		var ch := s[i]
		var c := s.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch == "." or ch == "_" or ch == "-"
		out += ch if ok else "_"
	return out if not out.is_empty() else "vNext"


func check_for_updates(manual: bool = true) -> void:
	if state == "CHECKING" or state == "DOWNLOADING" or state == "APPLYING":
		return
	_manual_check = manual
	if not _is_trusted_release_url(manifest_url):
		state = "UP_TO_DATE"
		status_text = "Auto-update feed not configured or untrusted (%s)." % local_version_name
		if manual:
			update_not_available.emit(status_text)
		return

	state = "CHECKING"
	_check_elapsed = 0.0
	_check_attempt = 1
	status_text = "Connecting to update server..."
	update_check_started.emit()
	_start_check_request()


func _start_check_request() -> void:
	if is_instance_valid(_check_req):
		_check_req.cancel_request()
		_check_req.queue_free()
	_check_req = HTTPRequest.new()
	_check_req.timeout = 45.0
	_check_req.max_redirects = 10
	_check_req.body_size_limit = 65536 # 64 KB max for manifest.json
	_check_req.use_threads = true
	add_child(_check_req)
	_check_req.request_completed.connect(_on_check_completed)

	var sep := "&" if manifest_url.contains("?") else "?"
	var req_url := manifest_url + sep + "t=" + str(Time.get_unix_time_from_system())
	var headers := PackedStringArray([
		"User-Agent: SuncrestDrive-Updater/1.3",
		"Accept: application/json",
		"Cache-Control: no-cache",
		"Pragma: no-cache",
	])
	var err := _check_req.request(req_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		state = "ERROR"
		status_text = "Update check failed to start (code %d)." % err
		if _manual_check:
			update_error.emit(status_text)


func _on_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var transient := (result == HTTPRequest.RESULT_TIMEOUT or result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CONNECTION_ERROR or result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR or response_code >= 500 or response_code == 429)
	if (result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300):
		if transient and _check_attempt < _check_max_attempts:
			_check_attempt += 1
			_check_elapsed = 0.0
			status_text = "Server slow — retrying (%d/%d)..." % [_check_attempt, _check_max_attempts]
			update_check_progress.emit(_check_elapsed, _check_attempt, _check_max_attempts)
			get_tree().create_timer(0.8).timeout.connect(func():
				if state == "CHECKING":
					_start_check_request()
			)
			return
		state = "ERROR"
		if result == HTTPRequest.RESULT_TIMEOUT:
			status_text = "Update server timed out. Check your internet and try again."
		elif result == HTTPRequest.RESULT_CANT_RESOLVE:
			status_text = "No internet connection or DNS lookup failed."
		else:
			status_text = "Could not reach update server (HTTP %d, res %d)." % [response_code, result]
		if _manual_check:
			update_error.emit(status_text)
		return

	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		state = "ERROR"
		status_text = "Invalid update manifest format."
		if _manual_check:
			update_error.emit(status_text)
		return

	var d: Dictionary = parsed
	var r_ver := int(d.get("version", 0))
	var r_name := _sanitize_version_name(str(d.get("version_name", "v" + str(r_ver))))
	var min_eng := int(d.get("min_engine_version", 1))
	if r_ver <= local_version:
		state = "UP_TO_DATE"
		status_text = "You are on the latest version (%s)." % local_version_name
		remote_info.clear()
		if _manual_check:
			update_not_available.emit(status_text)
		return

	var chosen_kind := ""
	var chosen_url := ""
	var chosen_sha := ""
	var chosen_pck_sha := ""
	var chosen_bytes := 0

	var exe_url := str(d.get("exe_url", "")).strip_edges()
	var pck_enc_url := str(d.get("pck_enc_url", "")).strip_edges()
	var pck_gz_url := str(d.get("pck_gz_url", "")).strip_edges()
	var pck_url := str(d.get("pck_url", "")).strip_edges()

	if min_eng > local_engine_version and not exe_url.is_empty():
		chosen_kind = "full_exe"
		chosen_url = exe_url
		chosen_sha = str(d.get("exe_sha256", "")).strip_edges().to_lower()
		chosen_pck_sha = chosen_sha
		chosen_bytes = int(d.get("exe_size", 0))
	elif not pck_enc_url.is_empty():
		chosen_kind = "pck_enc"
		chosen_url = pck_enc_url
		chosen_sha = str(d.get("pck_enc_sha256", "")).strip_edges().to_lower()
		chosen_pck_sha = str(d.get("pck_sha256", "")).strip_edges().to_lower()
		chosen_bytes = int(d.get("pck_enc_size", d.get("pck_size", 0)))
	elif not pck_gz_url.is_empty():
		chosen_kind = "pck_gz"
		chosen_url = pck_gz_url
		chosen_sha = str(d.get("pck_gz_sha256", "")).strip_edges().to_lower()
		chosen_pck_sha = str(d.get("pck_sha256", "")).strip_edges().to_lower()
		chosen_bytes = int(d.get("pck_gz_size", d.get("pck_size", 0)))
	elif not pck_url.is_empty():
		chosen_kind = "pck"
		chosen_url = pck_url
		chosen_sha = str(d.get("pck_sha256", "")).strip_edges().to_lower()
		chosen_pck_sha = chosen_sha
		chosen_bytes = int(d.get("pck_size", 0))
	elif not exe_url.is_empty():
		chosen_kind = "full_exe"
		chosen_url = exe_url
		chosen_sha = str(d.get("exe_sha256", "")).strip_edges().to_lower()
		chosen_pck_sha = chosen_sha
		chosen_bytes = int(d.get("exe_size", 0))
	else:
		state = "ERROR"
		status_text = "Update manifest has no download URL."
		if _manual_check:
			update_error.emit(status_text)
		return

	if not _is_trusted_release_url(chosen_url):
		state = "ERROR"
		status_text = "Blocked untrusted update download URL."
		if _manual_check:
			update_error.emit(status_text)
		return

	if not _is_valid_sha256(chosen_pck_sha) or ((chosen_kind == "pck_gz" or chosen_kind == "pck_enc") and not _is_valid_sha256(chosen_sha)):
		state = "ERROR"
		status_text = "Blocked update: missing or invalid SHA-256 checksum."
		if _manual_check:
			update_error.emit(status_text)
		return

	var max_b := MAX_EXE_DL_BYTES if chosen_kind == "full_exe" else MAX_PCK_DL_BYTES
	if chosen_bytes <= 0 or chosen_bytes > max_b:
		state = "ERROR"
		status_text = "Blocked update: invalid package size."
		if _manual_check:
			update_error.emit(status_text)
		return

	remote_info = {
		"version": r_ver,
		"version_name": r_name,
		"notes": str(d.get("notes", "Bug fixes and improvements.")).left(400),
		"kind": chosen_kind,
		"download_url": chosen_url,
		"download_sha256": chosen_sha,
		"pck_sha256": chosen_pck_sha,
		"size_bytes": chosen_bytes,
		"size_mb": float(chosen_bytes) / (1024.0 * 1024.0),
	}
	state = "AVAILABLE"
	status_text = "Update %s is available!" % r_name
	update_available.emit(remote_info)


func can_auto_install() -> bool:
	var launcher_exe := OS.get_environment("ALPINE_LAUNCHER_EXE").strip_edges()
	var runtime_dir := OS.get_environment("ALPINE_RUNTIME_DIR").strip_edges()
	return (not launcher_exe.is_empty()) and (not runtime_dir.is_empty()) and FileAccess.file_exists(launcher_exe) and launcher_exe.to_lower().ends_with(".exe")


func start_download() -> void:
	if remote_info.is_empty() or state == "DOWNLOADING" or state == "APPLYING":
		return
	var launcher_exe := OS.get_environment("ALPINE_LAUNCHER_EXE").strip_edges()
	var runtime_dir := OS.get_environment("ALPINE_RUNTIME_DIR").strip_edges()
	if not can_auto_install():
		var rel_page := "https://github.com/honeredgoatarhaan-pixel/suncrest-drive/releases/latest"
		if _is_trusted_release_url(rel_page):
			OS.shell_open(rel_page)
		status_text = "Opened the latest release page in your browser."
		update_not_available.emit(status_text)
		return

	var dl_url := str(remote_info.get("download_url", ""))
	if not _is_trusted_release_url(dl_url):
		state = "ERROR"
		status_text = "Blocked untrusted download URL."
		update_error.emit(status_text)
		return

	_dl_kind = str(remote_info.get("kind", "pck_gz"))
	_dl_expected_sha256 = str(remote_info.get("download_sha256", "")).to_lower()
	_dl_expected_pck_sha256 = str(remote_info.get("pck_sha256", "")).to_lower()
	_dl_expected_bytes = int(remote_info.get("size_bytes", 0))
	if not _is_valid_sha256(_dl_expected_pck_sha256):
		state = "ERROR"
		status_text = "Blocked update: invalid SHA-256 checksum."
		update_error.emit(status_text)
		return

	if FileAccess.file_exists(STAGED_TMP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGED_TMP_PATH))

	if is_instance_valid(_dl_req):
		_dl_req.cancel_request()
		_dl_req.queue_free()
	_dl_req = HTTPRequest.new()
	_dl_req.timeout = 300.0
	_dl_req.max_redirects = 10
	_dl_req.body_size_limit = MAX_EXE_DL_BYTES if _dl_kind == "full_exe" else MAX_PCK_DL_BYTES
	_dl_req.use_threads = true
	_dl_req.download_file = ProjectSettings.globalize_path(STAGED_TMP_PATH)
	add_child(_dl_req)
	_dl_req.request_completed.connect(_on_download_completed)

	_dl_elapsed = 0.0
	state = "DOWNLOADING"
	status_text = "Starting download..."
	update_progress.emit(0.0, 0.0, float(_dl_expected_bytes) / (1024.0 * 1024.0))

	var headers := PackedStringArray([
		"User-Agent: SuncrestDrive-Updater/1.3",
		"Accept: application/octet-stream",
		"Cache-Control: no-cache",
	])
	var err := _dl_req.request(dl_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		state = "ERROR"
		status_text = "Failed to start update download (code %d)." % err
		update_error.emit(status_text)


func _process(delta: float) -> void:
	if state == "CHECKING":
		_check_elapsed += delta
		update_check_progress.emit(_check_elapsed, _check_attempt, _check_max_attempts)
	elif state == "DOWNLOADING" and is_instance_valid(_dl_req):
		_dl_elapsed += delta
		var dl := float(_dl_req.get_downloaded_bytes())
		var tot := float(_dl_req.get_body_size())
		if tot <= 0.0 and _dl_expected_bytes > 0:
			tot = float(_dl_expected_bytes)
		var pct := clampf((dl / tot) * 100.0, 0.0, 99.5) if tot > 0.0 else 0.0
		update_progress.emit(pct, dl / (1024.0 * 1024.0), tot / (1024.0 * 1024.0))


func _compute_file_sha256(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while not f.eof_reached():
		var chunk := f.get_buffer(262144)
		if chunk.size() > 0:
			ctx.update(chunk)
	f.close()
	return ctx.finish().hex_encode().to_lower()


func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var staged_global := ProjectSettings.globalize_path(STAGED_TMP_PATH)
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300 or not FileAccess.file_exists(STAGED_TMP_PATH):
		if FileAccess.file_exists(STAGED_TMP_PATH):
			DirAccess.remove_absolute(staged_global)
		state = "ERROR"
		status_text = "Update download failed (HTTP %d, res %d)." % [response_code, result]
		update_error.emit(status_text)
		return

	if not _is_valid_sha256(_dl_expected_sha256):
		DirAccess.remove_absolute(staged_global)
		state = "ERROR"
		status_text = "Update verification failed (missing checksum)."
		update_error.emit(status_text)
		return

	var actual_sha := _compute_file_sha256(STAGED_TMP_PATH)
	if actual_sha != _dl_expected_sha256:
		DirAccess.remove_absolute(staged_global)
		state = "ERROR"
		status_text = "Update verification failed (checksum mismatch)."
		update_error.emit(status_text)
		return

	var launcher_exe := OS.get_environment("ALPINE_LAUNCHER_EXE").strip_edges()
	var runtime_dir := OS.get_environment("ALPINE_RUNTIME_DIR").strip_edges()
	var new_ver := str(int(remote_info.get("version", local_version + 1)))
	var new_name := _sanitize_version_name(str(remote_info.get("version_name", "v" + new_ver)))

	state = "APPLYING"
	status_text = "Installing %s & restarting..." % new_name
	update_progress.emit(100.0, float(_dl_expected_bytes) / (1024.0 * 1024.0), float(_dl_expected_bytes) / (1024.0 * 1024.0))
	update_ready_to_restart.emit()

	var args := PackedStringArray([
		"--apply-update",
		str(OS.get_process_id()),
		runtime_dir,
		staged_global,
		_dl_expected_pck_sha256,
		new_ver,
		new_name,
		_dl_kind,
		launcher_exe,
	])
	var pid := OS.create_process(launcher_exe, args, false)
	if pid <= 0:
		state = "ERROR"
		status_text = "Could not launch updater process."
		update_error.emit(status_text)
		return

	get_tree().create_timer(0.25).timeout.connect(func():
		get_tree().quit(0)
	)
