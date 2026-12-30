extends AudioStreamPlayer
class_name EngineSynth

var audio_enabled: bool = true
var speed_kmh: float = 0.0
var throttle_amt: float = 0.0
var boosting: bool = false
var rpm_norm: float = -1.0 # 0..1 from AlpineCar gear simulation; <0 falls back to speed-based

var _playback: AudioStreamGeneratorPlayback = null
var _rpm_phase: float = 0.0
var _harm_phase: float = 0.0
var _sample_rate: float = 22050.0
var _is_headless: bool = false


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy")
	volume_db = -16.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sample_rate
	gen.buffer_length = 0.22
	stream = gen


func toggle_audio() -> bool:
	audio_enabled = not audio_enabled
	if not audio_enabled and playing:
		stop()
		_playback = null
	return audio_enabled


func _process(_delta: float) -> void:
	if _is_headless or not audio_enabled:
		return
	if not playing:
		play()
		_playback = get_stream_playback() as AudioStreamGeneratorPlayback
	if not _playback:
		return

	var frames := _playback.get_frames_available()
	if frames <= 0:
		return

	var gear_spd := clampf(rpm_norm, 0.0, 1.0) if rpm_norm >= 0.0 else (fmod(absf(speed_kmh), 52.0) / 52.0)
	var base_hz := 44.0 + gear_spd * 86.0 + absf(throttle_amt) * 22.0 + (30.0 if boosting else 0.0)
	var dt := 1.0 / _sample_rate

	for _i in mini(frames, 512):
		_rpm_phase = fmod(_rpm_phase + base_hz * dt, 1.0)
		_harm_phase = fmod(_harm_phase + (base_hz * 1.5) * dt, 1.0)
		var pulse := (_rpm_phase * 2.0 - 1.0) * 0.26 + sin(_harm_phase * TAU) * 0.24
		var sig := clampf(pulse * (0.45 + 0.45 * absf(throttle_amt)), -0.7, 0.7)
		_playback.push_frame(Vector2(sig, sig))
