extends Node

## Standalone procedural dark-fantasy sound effects & ambience synthesizer.
## Pre-bakes 16-bit PCM AudioStreamWAV buffers at startup so combat and UI
## audio fire with zero latency and zero external audio dependencies.

const SAMPLE_RATE := 22050
const VOICE_POOL_SIZE := 12

var _sounds: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice_cursor := 0
var _ambience_player: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()

var last_played_sfx := ""
var play_count := 0
var muted := false


func _ready() -> void:
	_rng.seed = 42071
	_build_voice_pool()
	_bake_all_sounds()
	_start_ambience()


func _exit_tree() -> void:
	if _ambience_player != null:
		_ambience_player.stop()
		_ambience_player.stream = null
	for v in _voices:
		if is_instance_valid(v):
			v.stop()
			v.stream = null
	_sounds.clear()


func has_sound(sfx_name: String) -> bool:
	return _sounds.has(sfx_name)


func get_sound_names() -> PackedStringArray:
	var names := PackedStringArray()
	for key in _sounds.keys():
		names.append(String(key))
	return names


func play(sfx_name: String, pitch_min: float = 0.96, pitch_max: float = 1.04, volume_db: float = 0.0) -> bool:
	if muted or not _sounds.has(sfx_name):
		return false
	var player := _acquire_voice()
	if player == null:
		return false
	player.stream = _sounds[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = _rng.randf_range(pitch_min, pitch_max) if not is_equal_approx(pitch_min, pitch_max) else pitch_min
	player.play()
	last_played_sfx = sfx_name
	play_count += 1
	return true


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if _ambience_player != null:
		if muted:
			_ambience_player.stop()
		elif not _ambience_player.playing and _sounds.has("castle_ambience"):
			_ambience_player.stream = _sounds["castle_ambience"]
			_ambience_player.play()


func set_ambience_volume(volume_db: float) -> void:
	if _ambience_player != null:
		_ambience_player.volume_db = volume_db


func _build_voice_pool() -> void:
	for i in range(VOICE_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxVoice%d" % i
		add_child(p)
		_voices.append(p)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "CastleAmbience"
	_ambience_player.volume_db = -21.0
	add_child(_ambience_player)


func _acquire_voice() -> AudioStreamPlayer:
	if _voices.is_empty():
		return null
	for i in range(_voices.size()):
		var idx := (_voice_cursor + i) % _voices.size()
		if not _voices[idx].playing:
			_voice_cursor = (idx + 1) % _voices.size()
			return _voices[idx]
	var fallback := _voices[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _voices.size()
	return fallback


func _start_ambience() -> void:
	if _ambience_player != null and _sounds.has("castle_ambience") and not muted:
		_ambience_player.stream = _sounds["castle_ambience"]
		_ambience_player.play()


func _bake_all_sounds() -> void:
	_sounds["sword_swing"] = _bake_sword_swing()
	_sounds["hit_guard"] = _bake_hit_guard()
	_sounds["hit_bat"] = _bake_hit_bat()
	_sounds["player_hurt"] = _bake_player_hurt()
	_sounds["footstep"] = _bake_footstep()
	_sounds["jump"] = _bake_jump()
	_sounds["land"] = _bake_land()
	_sounds["enemy_telegraph"] = _bake_enemy_telegraph()
	_sounds["bat_telegraph"] = _bake_bat_telegraph()
	_sounds["enemy_die_guard"] = _bake_enemy_die_guard()
	_sounds["enemy_die_bat"] = _bake_enemy_die_bat()
	_sounds["key_pickup"] = _bake_key_pickup()
	_sounds["gate_locked"] = _bake_gate_locked()
	_sounds["gate_open"] = _bake_gate_open()
	_sounds["door_creak"] = _bake_door_creak()
	_sounds["ui_confirm"] = _bake_ui_confirm()
	_sounds["victory"] = _bake_victory()
	_sounds["defeat"] = _bake_defeat()
	_sounds["castle_ambience"] = _bake_castle_ambience()
	_sounds["coin"] = _bake_coin()
	_sounds["apple"] = _bake_apple()
	_sounds["chest_open"] = _bake_chest_open()
	_sounds["wood_break"] = _bake_wood_break()
	_sounds["shield_clang"] = _bake_shield_clang()
	_sounds["magic_cast"] = _bake_magic_cast()
	_sounds["level_up"] = _bake_level_up()
	_sounds["boss_roar"] = _bake_boss_roar()
	_sounds["shop_buy"] = _bake_shop_buy()
	_apply_external_overrides()


func _apply_external_overrides() -> void:
	for key: Variant in _sounds.keys():
		var name_str: String = String(key)
		for ext: String in [".wav", ".ogg"]:
			var path := "res://assets/sfx/%s%s" % [name_str, ext]
			if ResourceLoader.exists(path):
				var res := load(path)
				if res is AudioStream:
					_sounds[name_str] = res
					break


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var count := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var clamped := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav


func _bake_sword_swing() -> AudioStreamWAV:
	var dur := 0.17
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var env := sin(u * PI) * pow(1.0 - u, 0.55)
		var noise := _rng.randf_range(-1.0, 1.0)
		var cutoff := lerpf(0.42, 0.08, u)
		lp += (noise - lp) * cutoff
		var freq := lerpf(620.0, 190.0, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var steel := sin(phase) * 0.22 * exp(-t * 18.0)
		out[i] = (lp * 0.85 + steel) * env * 0.62
	return _make_wav(out)


func _bake_hit_guard() -> AudioStreamWAV:
	var dur := 0.18
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase_low := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(195.0, 52.0, pow(u, 0.6))
		phase_low += TAU * freq / float(SAMPLE_RATE)
		var body := sin(phase_low) * exp(-t * 20.0) * 0.65
		var clang := (sin(TAU * 1380.0 * t) * 0.35 + sin(TAU * 2140.0 * t) * 0.22) * exp(-t * 32.0)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.35
		var crunch := lp * exp(-t * 28.0) * 0.55
		out[i] = clampf(body + clang + crunch, -1.0, 1.0) * 0.72
	return _make_wav(out)


func _bake_hit_bat() -> AudioStreamWAV:
	var dur := 0.16
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(2100.0, 680.0, pow(u, 0.7)) + sin(t * 95.0) * 120.0
		phase += TAU * freq / float(SAMPLE_RATE)
		var shriek := sin(phase) * exp(-t * 16.0) * 0.42
		var slap := _rng.randf_range(-1.0, 1.0) * exp(-t * 42.0) * 0.48
		out[i] = (shriek + slap) * 0.66
	return _make_wav(out)


func _bake_player_hurt() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(155.0, 44.0, pow(u, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var thud := tanh(sin(phase) * 1.9) * exp(-t * 14.0) * 0.62
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.24
		var grit := lp * exp(-t * 24.0) * 0.45
		out[i] = (thud + grit) * 0.72
	return _make_wav(out)


func _bake_footstep() -> AudioStreamWAV:
	var dur := 0.075
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.16
		var tap := sin(TAU * 135.0 * t) * exp(-t * 62.0) * 0.45
		var scrape := lp * exp(-t * 48.0) * 0.65
		out[i] = (tap + scrape) * 0.36
	return _make_wav(out)


func _bake_jump() -> AudioStreamWAV:
	var dur := 0.13
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var env := sin(u * PI)
		var freq := lerpf(170.0, 390.0, pow(u, 0.7))
		phase += TAU * freq / float(SAMPLE_RATE)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.22
		out[i] = (sin(phase) * 0.38 + lp * 0.32) * env * 0.48
	return _make_wav(out)


func _bake_land() -> AudioStreamWAV:
	var dur := 0.10
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(118.0, 46.0, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.15
		out[i] = (sin(phase) * 0.65 + lp * 0.45) * exp(-t * 36.0) * 0.50
	return _make_wav(out)


func _bake_enemy_telegraph() -> AudioStreamWAV:
	var dur := 0.19
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(420.0, 740.0, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(u * PI)
		var ring := (sin(phase) * 0.55 + sin(phase * 2.13) * 0.28) * env
		out[i] = ring * 0.36
	return _make_wav(out)


func _bake_bat_telegraph() -> AudioStreamWAV:
	var dur := 0.14
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(1350.0, 2350.0, sin(u * PI))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(u * PI)
		out[i] = sin(phase) * env * 0.30
	return _make_wav(out)


func _bake_enemy_die_guard() -> AudioStreamWAV:
	var dur := 0.36
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var clacks: Array[float] = [0.0, 0.085, 0.165, 0.24]
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var val := sin(TAU * lerpf(130.0, 48.0, t / dur) * t) * exp(-t * 10.0) * 0.40
		for c_idx in range(clacks.size()):
			var dt := t - clacks[c_idx]
			if dt >= 0.0:
				var f1 := 560.0 + float(c_idx) * 140.0
				var f2 := 980.0 + float(c_idx) * 190.0
				val += (sin(TAU * f1 * dt) * 0.34 + sin(TAU * f2 * dt) * 0.22) * exp(-dt * 42.0) * pow(0.8, float(c_idx))
		out[i] = clampf(val, -1.0, 1.0) * 0.62
	return _make_wav(out)


func _bake_enemy_die_bat() -> AudioStreamWAV:
	var dur := 0.26
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(2400.0, 480.0, pow(u, 0.65)) + sin(t * 72.0) * 150.0
		phase += TAU * freq / float(SAMPLE_RATE)
		out[i] = sin(phase) * exp(-t * 11.0) * 0.42
	return _make_wav(out)


func _bake_key_pickup() -> AudioStreamWAV:
	var dur := 0.46
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [659.25, 987.77, 1318.51] # E5, B5, E6
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var val := 0.0
		for idx in range(notes.size()):
			var dt := t - float(idx) * 0.065
			if dt >= 0.0:
				var f: float = notes[idx]
				var env := exp(-dt * 9.0)
				val += (sin(TAU * f * dt) * 0.55 + sin(TAU * f * 2.0 * dt) * 0.24 + sin(TAU * f * 3.01 * dt) * 0.12) * env
		out[i] = clampf(val * 0.42, -1.0, 1.0)
	return _make_wav(out)


func _bake_gate_locked() -> AudioStreamWAV:
	var dur := 0.24
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var val := 0.0
		for hit_t: float in [0.0, 0.085]:
			var dt := t - hit_t
			if dt >= 0.0:
				val += (sin(TAU * 210.0 * dt) * 0.50 + sin(TAU * 345.0 * dt) * 0.35 + sin(TAU * 690.0 * dt) * 0.20) * exp(-dt * 28.0)
		out[i] = clampf(val * 0.58, -1.0, 1.0)
	return _make_wav(out)


func _bake_gate_open() -> AudioStreamWAV:
	var dur := 0.65
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var env := sin(minf(u * 5.0, 1.0) * PI * 0.5) * pow(1.0 - u, 0.45)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.08
		var rumble := (sin(TAU * 64.0 * t) * 0.35 + lp * 0.80)
		var link_t := fmod(t, 0.075)
		var chain := (sin(TAU * 880.0 * link_t) * 0.22 + sin(TAU * 1410.0 * link_t) * 0.14) * exp(-link_t * 52.0)
		out[i] = clampf((rumble + chain) * env * 0.56, -1.0, 1.0)
	return _make_wav(out)


func _bake_door_creak() -> AudioStreamWAV:
	var dur := 0.36
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(165.0, 295.0, sin(u * PI)) + sin(t * 48.0) * 18.0
		phase += TAU * freq / float(SAMPLE_RATE)
		var creak := tanh(sin(phase) * 2.2) * sin(u * PI) * 0.34
		var latch := sin(TAU * 420.0 * t) * exp(-t * 60.0) * 0.35
		out[i] = clampf(creak + latch, -1.0, 1.0) * 0.65
	return _make_wav(out)


func _bake_ui_confirm() -> AudioStreamWAV:
	var dur := 0.24
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 12.0)
		var chord := sin(TAU * 293.66 * t) * 0.40 + sin(TAU * 440.0 * t) * 0.32 + sin(TAU * 587.33 * t) * 0.28
		out[i] = chord * env * 0.46
	return _make_wav(out)


func _bake_victory() -> AudioStreamWAV:
	var dur := 0.96
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [293.66, 349.23, 440.0, 587.33, 739.99] # D4 F4 A4 D5 F#5
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var val := 0.0
		for idx in range(notes.size()):
			var dt := t - float(idx) * 0.11
			if dt >= 0.0:
				var f: float = notes[idx]
				var decay := 3.6 if idx == notes.size() - 1 else 7.5
				var env := exp(-dt * decay)
				val += (sin(TAU * f * dt) * 0.50 + sin(TAU * f * 2.0 * dt) * 0.20 + sin(TAU * f * 0.5 * dt) * 0.18) * env
		out[i] = clampf(val * 0.38, -1.0, 1.0)
	return _make_wav(out)


func _bake_defeat() -> AudioStreamWAV:
	var dur := 0.96
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [293.66, 261.63, 233.08, 220.0, 146.83] # D4 C4 Bb3 A3 D3
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var val := 0.0
		for idx in range(notes.size()):
			var dt := t - float(idx) * 0.15
			if dt >= 0.0:
				var f: float = notes[idx]
				var decay := 3.2 if idx == notes.size() - 1 else 6.5
				var env := exp(-dt * decay)
				val += (sin(TAU * f * dt) * 0.52 + sin(TAU * f * 1.5 * dt) * 0.14) * env
		out[i] = clampf(val * 0.42, -1.0, 1.0)
	return _make_wav(out)


func _bake_castle_ambience() -> AudioStreamWAV:
	var dur := 3.0
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp_wind := 0.0
	var lp_wind2 := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var loop_phase := TAU * t / dur
		var wind_mod := 0.65 + 0.35 * sin(loop_phase)
		var raw := _rng.randf_range(-1.0, 1.0)
		lp_wind += (raw - lp_wind) * 0.025
		lp_wind2 += (lp_wind - lp_wind2) * 0.025
		var drone := sin(TAU * 55.0 * t) * 0.06 + sin(TAU * 82.41 * t) * 0.04
		var crackle := 0.0
		if _rng.randf() < 0.0022:
			crackle = _rng.randf_range(-0.18, 0.18)
		out[i] = clampf((lp_wind2 * 2.2 * wind_mod + drone + crackle) * 0.55, -1.0, 1.0)

	# Seamless crossfade across loop seam
	var fade_len := int(0.12 * SAMPLE_RATE)
	for i in range(fade_len):
		var alpha := float(i) / float(fade_len)
		out[i] = lerpf(out[n - fade_len + i], out[i], alpha)
	return _make_wav(out, true)



func _bake_coin() -> AudioStreamWAV:
	var n := int(0.16 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var f := 1318.5 if t < 0.055 else 1760.0
		out[i] = clampf(sin(TAU * f * t) * exp(-t * 16.0) * 0.42, -1.0, 1.0)
	return _make_wav(out)


func _bake_apple() -> AudioStreamWAV:
	var n := int(0.14 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var crunch := _rng.randf_range(-1.0, 1.0) * exp(-t * 28.0) * 0.45
		var chime := sin(TAU * lerpf(420.0, 680.0, t / 0.14) * t) * exp(-t * 14.0) * 0.28
		out[i] = clampf(crunch + chime, -1.0, 1.0)
	return _make_wav(out)


func _bake_chest_open() -> AudioStreamWAV:
	var n := int(0.38 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [392.0, 493.88, 587.33, 783.99]
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var v := 0.0
		for idx in range(notes.size()):
			var dt := t - float(idx) * 0.065
			if dt >= 0.0:
				v += sin(TAU * notes[idx] * dt) * exp(-dt * 9.5) * 0.34
		out[i] = clampf(v, -1.0, 1.0)
	return _make_wav(out)


func _bake_wood_break() -> AudioStreamWAV:
	var n := int(0.22 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var raw := _rng.randf_range(-1.0, 1.0)
		lp += (raw - lp) * 0.25
		var thud := sin(TAU * lerpf(160.0, 58.0, t / 0.22) * t) * exp(-t * 18.0)
		out[i] = clampf((lp * exp(-t * 14.0) * 0.72 + thud * 0.55) * 0.78, -1.0, 1.0)
	return _make_wav(out)


func _bake_shield_clang() -> AudioStreamWAV:
	var n := int(0.24 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var ring := sin(TAU * 620.0 * t) * 0.45 + sin(TAU * 945.0 * t) * 0.35 + sin(TAU * 1490.0 * t) * 0.25
		out[i] = clampf(ring * exp(-t * 15.0) * 0.65, -1.0, 1.0)
	return _make_wav(out)


func _bake_magic_cast() -> AudioStreamWAV:
	var n := int(0.32 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var f := lerpf(320.0, 960.0, clampf(t / 0.28, 0.0, 1.0))
		var shimmer := sin(TAU * f * t) * 0.45 + sin(TAU * f * 1.5 * t) * 0.22
		out[i] = clampf(shimmer * exp(-t * 7.5) * 0.62, -1.0, 1.0)
	return _make_wav(out)


func _bake_level_up() -> AudioStreamWAV:
	var n := int(0.55 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [440.0, 554.37, 659.25, 880.0]
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var v := 0.0
		for idx in range(notes.size()):
			var dt := t - float(idx) * 0.08
			if dt >= 0.0:
				v += (sin(TAU * notes[idx] * dt) * 0.50 + sin(TAU * notes[idx] * 2.0 * dt) * 0.16) * exp(-dt * 6.5)
		out[i] = clampf(v * 0.48, -1.0, 1.0)
	return _make_wav(out)


func _bake_boss_roar() -> AudioStreamWAV:
	var n := int(0.48 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var f := lerpf(135.0, 62.0, t / 0.48)
		var growl := sin(TAU * f * t) * 0.55 + sin(TAU * f * 1.48 * t) * 0.30
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.14
		var env := minf(t * 14.0, 1.0) * exp(-t * 4.2)
		out[i] = clampf((growl + lp * 0.55) * env * 0.72, -1.0, 1.0)
	return _make_wav(out)


func _bake_shop_buy() -> AudioStreamWAV:
	var n := int(0.24 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var clang := sin(TAU * 880.0 * t) * exp(-t * 18.0) * 0.35
		var ching := sin(TAU * 1396.9 * maxf(t - 0.07, 0.0)) * (1.0 if t >= 0.07 else 0.0) * exp(-maxf(t - 0.07, 0.0) * 14.0) * 0.42
		out[i] = clampf(clang + ching, -1.0, 1.0)
	return _make_wav(out)
