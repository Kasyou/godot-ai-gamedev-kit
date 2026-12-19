extends Node
## Generic procedural SFX & ambient audio synthesizer for Godot 4.
## Generates retro-textured audio streams at runtime so zero external audio files are required.

const SAMPLE_RATE := 22050

var _rng := RandomNumberGenerator.new()
var _ambient_wind: AudioStreamPlayer
var _indoor_muffle: float = 0.0


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_ambient_wind()


func _setup_ambient_wind() -> void:
	_ambient_wind = AudioStreamPlayer.new()
	_ambient_wind.name = "AmbientWind"
	_ambient_wind.volume_db = -18.0
	add_child(_ambient_wind)
	var wav := _make_noise_loop(2.0, 0.25)
	_ambient_wind.stream = wav
	if not DisplayServer.get_name().to_lower().contains("headless"):
		_ambient_wind.play()


func _process(delta: float) -> void:
	if not _ambient_wind:
		return
	var target_vol := -14.0
	if Game.is_indoors:
		if Game.is_door_closed and Game.is_door_latched:
			target_vol = -30.0 # Muffled outside when latched!
		elif Game.is_door_closed:
			target_vol = -24.0
		else:
			target_vol = -17.0
	_ambient_wind.volume_db = move_toward(_ambient_wind.volume_db, target_vol, delta * 18.0)


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav


func _make_noise_loop(duration: float, lp_alpha: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var prev := 0.0
	for i in count:
		var n := _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, lp_alpha)
		buf[i] = prev * 0.45
	return _make_wav(buf, true)


func _play_samples(samples: PackedFloat32Array, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _make_wav(samples, false)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_footstep(indoors: bool) -> void:
	var n := int(SAMPLE_RATE * 0.09)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var freq := 130.0 if indoors else 95.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 36.0)
		var thud := sin(TAU * freq * t) * 0.5 + _rng.randf_range(-0.4, 0.4)
		buf[i] = thud * env * 0.55
	_play_samples(buf, -12.0, _rng.randf_range(0.92, 1.08))


func play_door_creak(opening: bool) -> void:
	var n := int(SAMPLE_RATE * 0.35)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var f0 := 140.0 if opening else 190.0
	var f1 := 210.0 if opening else 110.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var p := float(i) / n
		var env := sin(PI * p)
		var f := lerpf(f0, f1, p) + sin(t * 28.0) * 14.0
		buf[i] = (sin(TAU * f * t) * 0.35 + _rng.randf_range(-0.1, 0.1)) * env
	_play_samples(buf, -10.0)


func play_latch_clack() -> void:
	var n := int(SAMPLE_RATE * 0.12)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 45.0)
		buf[i] = (sin(TAU * 420.0 * t) * 0.5 + sin(TAU * 980.0 * t) * 0.3 + _rng.randf_range(-0.2, 0.2)) * env
	_play_samples(buf, -7.0)


func play_click() -> void:
	var n := int(SAMPLE_RATE * 0.05)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		buf[i] = sin(TAU * 1200.0 * t) * exp(-t * 80.0) * 0.6
	_play_samples(buf, -8.0)


func play_can_open() -> void:
	var n := int(SAMPLE_RATE * 0.42)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var pulse := 1.0 if int(t * 14.0) % 2 == 0 else 0.3
		var env := exp(-t * 4.5)
		buf[i] = (_rng.randf_range(-0.5, 0.5) + sin(TAU * 680.0 * t) * 0.4) * pulse * env
	_play_samples(buf, -6.0)


func play_match_strike() -> void:
	var n := int(SAMPLE_RATE * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = _rng.randf_range(-0.7, 0.7) * env
	_play_samples(buf, -7.0)


func play_shotgun_blast() -> void:
	var n := int(SAMPLE_RATE * 0.65)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 7.5)
		var boom := sin(TAU * lerpf(160.0, 42.0, minf(t * 4.0, 1.0)) * t)
		buf[i] = clampf((_rng.randf_range(-0.9, 0.9) * 0.75 + boom * 0.55) * env, -1.0, 1.0)
	_play_samples(buf, -2.0)


func play_crowbar_swing() -> void:
	var n := int(SAMPLE_RATE * 0.18)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = _rng.randf_range(-0.4, 0.4) * env + sin(TAU * 260.0 * t) * env * 0.25
	_play_samples(buf, -8.0)


func play_wood_thud() -> void:
	var n := int(SAMPLE_RATE * 0.24)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 18.0)
		buf[i] = (sin(TAU * 78.0 * t) * 0.7 + _rng.randf_range(-0.35, 0.35)) * env
	_play_samples(buf, -4.0)


func play_stomach_growl() -> void:
	var n := int(SAMPLE_RATE * 0.45)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = sin(TAU * (62.0 + sin(t * 18.0) * 12.0) * t) * env * 0.4
	_play_samples(buf, -10.0)


func play_shiver_breath() -> void:
	var n := int(SAMPLE_RATE * 0.4)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n)) * (0.6 + 0.4 * sin(t * 32.0))
		buf[i] = _rng.randf_range(-0.25, 0.25) * env
	_play_samples(buf, -12.0)


func play_heartbeat() -> void:
	var n := int(SAMPLE_RATE * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 24.0)
		buf[i] = sin(TAU * 55.0 * t) * env * 0.65
	_play_samples(buf, -8.0)


func play_hurt() -> void:
	var n := int(SAMPLE_RATE * 0.25)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 14.0)
		buf[i] = (sin(TAU * 110.0 * t) + _rng.randf_range(-0.5, 0.5)) * env * 0.6
	_play_samples(buf, -5.0)


func play_eat() -> void:
	var n := int(SAMPLE_RATE * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = _rng.randf_range(-0.3, 0.3) * env
	_play_samples(buf, -9.0)


func play_gag() -> void:
	var n := int(SAMPLE_RATE * 0.38)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = sin(TAU * lerpf(180.0, 95.0, float(i) / n) * t) * env * 0.45
	_play_samples(buf, -6.0)


func play_flies_buzz() -> void:
	var n := int(SAMPLE_RATE * 0.35)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		buf[i] = (sin(TAU * 210.0 * t) * 0.35 + sin(TAU * 430.0 * t) * 0.2) * env
	_play_samples(buf, -15.0)


func play_creature_growl() -> void:
	var n := int(SAMPLE_RATE * 0.55)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * (float(i) / n))
		var f := lerpf(90.0, 52.0, float(i) / n) + sin(t * 22.0) * 8.0
		buf[i] = (sin(TAU * f * t) * 0.6 + _rng.randf_range(-0.35, 0.35)) * env
	_play_samples(buf, -4.0)
