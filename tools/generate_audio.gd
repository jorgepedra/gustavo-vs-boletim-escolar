extends SceneTree
## Gera os sons e as músicas do jogo em WAV (16-bit mono, 22050 Hz), sem assets externos.
## Rode com: Godot --headless --path . -s res://tools/generate_audio.gd

const RATE := 22050
const OUT_DIR := "res://assets/audio/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_build_sfx()
	_build_music()
	print("[generate_audio] Áudios gerados com sucesso.")
	quit()


func _blank(duration: float) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	buffer.resize(int(duration * RATE))
	buffer.fill(0.0)
	return buffer


func _add_tone(buffer: PackedFloat32Array, start: float, duration: float, f0: float, f1: float, amp: float, wave: String = "sine", attack: float = 0.006, release: float = 0.06, vibrato: float = 0.0) -> void:
	var start_i := maxi(0, int(start * RATE))
	var count := mini(buffer.size() - start_i, int(duration * RATE))
	if count <= 0:
		return
	var phase := 0.0
	var attack_samples := maxf(1.0, attack * RATE)
	var release_samples := maxf(1.0, release * RATE)
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		if vibrato > 0.0:
			freq *= 1.0 + sin(float(i) / RATE * TAU * 6.0) * vibrato
		phase += TAU * freq / float(RATE)
		var s := 0.0
		match wave:
			"sine":
				s = sin(phase)
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				s = (fmod(phase / TAU, 1.0) * 2.0) - 1.0
			"tri":
				s = 2.0 * absf((fmod(phase / TAU, 1.0) * 2.0) - 1.0) - 1.0
		var env := 1.0
		if i < attack_samples:
			env = float(i) / attack_samples
		if i > count - release_samples:
			env = minf(env, float(count - i) / release_samples)
		buffer[start_i + i] += s * amp * env


func _add_noise(buffer: PackedFloat32Array, start: float, duration: float, amp: float, decay_power: float = 2.0, seed_value: int = 7) -> void:
	var start_i := maxi(0, int(start * RATE))
	var count := mini(buffer.size() - start_i, int(duration * RATE))
	if count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, decay_power)
		buffer[start_i + i] += rng.randf_range(-1.0, 1.0) * amp * env


func _add_kick(buffer: PackedFloat32Array, start: float, amp: float = 0.8) -> void:
	_add_tone(buffer, start, 0.2, 150.0, 42.0, amp, "sine", 0.002, 0.12)
	_add_noise(buffer, start, 0.03, amp * 0.25, 3.0, 11)


func _add_snare(buffer: PackedFloat32Array, start: float, amp: float = 0.5) -> void:
	_add_noise(buffer, start, 0.16, amp, 2.2, 23)
	_add_tone(buffer, start, 0.1, 210.0, 140.0, amp * 0.5, "tri", 0.002, 0.06)


func _add_hat(buffer: PackedFloat32Array, start: float, amp: float = 0.15) -> void:
	_add_noise(buffer, start, 0.045, amp, 3.5, 31 + int(start * 100.0) % 17)


func _save_wav(file_name: String, buffer: PackedFloat32Array, gain: float = 0.9) -> void:
	var path := OUT_DIR + file_name + ".wav"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível escrever " + path)
		return
	var data_size := buffer.size() * 2
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data_size)
	f.store_buffer("WAVE".to_ascii_buffer())
	f.store_buffer("fmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(RATE)
	f.store_32(RATE * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data_size)
	for i in range(buffer.size()):
		var v := tanh(buffer[i] * gain * 1.15) * 0.92
		f.store_16(clampi(roundi(v * 32767.0), -32768, 32767))
	f.close()


func _midi(note: int) -> float:
	return 440.0 * pow(2.0, float(note - 69) / 12.0)


func _build_sfx() -> void:
	# UI
	var b := _blank(0.08)
	_add_tone(b, 0.0, 0.05, 880.0, 990.0, 0.5, "square", 0.002, 0.03)
	_save_wav("sfx_ui", b, 0.6)
	# hit
	b = _blank(0.18)
	_add_tone(b, 0.0, 0.14, 170.0, 60.0, 0.9, "sine", 0.002, 0.1)
	_add_noise(b, 0.0, 0.1, 0.55, 2.4, 3)
	_save_wav("sfx_hit", b, 0.95)
	# block
	b = _blank(0.12)
	_add_noise(b, 0.0, 0.07, 0.5, 3.0, 5)
	_add_tone(b, 0.0, 0.08, 320.0, 240.0, 0.5, "square", 0.001, 0.06)
	_save_wav("sfx_block", b, 0.75)
	# jump
	b = _blank(0.22)
	_add_tone(b, 0.0, 0.2, 280.0, 760.0, 0.55, "sine", 0.004, 0.1)
	_save_wav("sfx_jump", b, 0.65)
	# deny
	b = _blank(0.24)
	_add_tone(b, 0.0, 0.09, 160.0, 150.0, 0.5, "square", 0.002, 0.04)
	_add_tone(b, 0.11, 0.11, 130.0, 120.0, 0.5, "square", 0.002, 0.05)
	_save_wav("sfx_deny", b, 0.55)
	# buff
	b = _blank(0.5)
	for i in range(4):
		_add_tone(b, 0.0 + i * 0.075, 0.2, _midi(72 + i * 4), _midi(72 + i * 4), 0.4, "square", 0.004, 0.1)
	_add_noise(b, 0.35, 0.14, 0.18, 1.5, 9)
	_save_wav("sfx_buff", b, 0.6)
	# heal
	b = _blank(0.55)
	for i in range(3):
		_add_tone(b, 0.0 + i * 0.11, 0.32, _midi(76 + i * 4), _midi(76 + i * 4), 0.4, "sine", 0.01, 0.2, 0.006)
	_save_wav("sfx_heal", b, 0.7)
	# dash
	b = _blank(0.28)
	_add_noise(b, 0.0, 0.26, 0.55, 1.3, 13)
	_add_tone(b, 0.0, 0.24, 130.0, 520.0, 0.3, "sine", 0.01, 0.14)
	_save_wav("sfx_dash", b, 0.8)
	# slam
	b = _blank(0.55)
	_add_tone(b, 0.0, 0.42, 130.0, 34.0, 1.0, "sine", 0.002, 0.26)
	_add_noise(b, 0.0, 0.34, 0.75, 2.0, 17)
	_add_tone(b, 0.03, 0.2, 90.0, 45.0, 0.45, "square", 0.002, 0.15)
	_save_wav("sfx_slam", b, 0.95)
	# phase (quebra de barra)
	b = _blank(1.0)
	_add_tone(b, 0.0, 0.7, 90.0, 320.0, 0.55, "saw", 0.02, 0.3, 0.02)
	_add_tone(b, 0.3, 0.65, 620.0, 1240.0, 0.3, "square", 0.01, 0.35, 0.01)
	_add_noise(b, 0.0, 0.5, 0.4, 1.2, 19)
	_add_kick(b, 0.0, 0.8)
	_save_wav("sfx_phase", b, 0.9)
	# ko
	b = _blank(0.9)
	_add_tone(b, 0.0, 0.8, 220.0, 48.0, 0.7, "saw", 0.004, 0.45)
	_add_tone(b, 0.0, 0.6, 110.0, 40.0, 0.55, "sine", 0.004, 0.4)
	_add_noise(b, 0.0, 0.3, 0.45, 2.0, 29)
	_save_wav("sfx_ko", b, 0.95)
	# blink
	b = _blank(0.24)
	_add_tone(b, 0.0, 0.18, 400.0, 1800.0, 0.4, "sine", 0.005, 0.1)
	_add_tone(b, 0.05, 0.16, 1600.0, 600.0, 0.2, "tri", 0.005, 0.1)
	_save_wav("sfx_blink", b, 0.55)
	# cast
	b = _blank(0.34)
	_add_tone(b, 0.0, 0.28, 340.0, 980.0, 0.45, "saw", 0.01, 0.16, 0.01)
	_add_tone(b, 0.06, 0.22, 680.0, 1960.0, 0.18, "sine", 0.005, 0.14)
	_save_wav("sfx_cast", b, 0.55)
	# special
	b = _blank(0.55)
	_add_tone(b, 0.0, 0.5, 160.0, 640.0, 0.35, "saw", 0.01, 0.2, 0.015)
	_add_tone(b, 0.04, 0.48, 261.63, 523.25, 0.3, "square", 0.01, 0.24)
	_add_tone(b, 0.08, 0.45, 392.0, 783.99, 0.25, "sine", 0.01, 0.25)
	_add_noise(b, 0.0, 0.3, 0.25, 1.4, 37)
	_save_wav("sfx_special", b, 0.7)
	# coin
	b = _blank(0.32)
	_add_tone(b, 0.0, 0.09, _midi(83), _midi(83), 0.45, "square", 0.002, 0.04)
	_add_tone(b, 0.08, 0.22, _midi(88), _midi(88), 0.45, "square", 0.002, 0.14)
	_save_wav("sfx_coin", b, 0.55)
	# buy
	b = _blank(0.55)
	for i in range(5):
		_add_tone(b, 0.0 + i * 0.075, 0.26, _midi(74 + i * 3), _midi(74 + i * 3), 0.36, "square", 0.003, 0.16)
	_add_noise(b, 0.38, 0.12, 0.12, 2.0, 41)
	_save_wav("sfx_buy", b, 0.55)
	# skip
	b = _blank(0.09)
	_add_tone(b, 0.0, 0.06, 620.0, 420.0, 0.4, "tri", 0.002, 0.04)
	_save_wav("sfx_skip", b, 0.5)
	# victory
	b = _blank(1.7)
	var melody := [72, 76, 79, 84, 88]
	for i in range(melody.size()):
		var dur := 0.2 if i < melody.size() - 1 else 0.75
		_add_tone(b, 0.0 + i * 0.18, dur, _midi(melody[i]), _midi(melody[i]), 0.4, "square", 0.005, 0.2)
		_add_tone(b, 0.0 + i * 0.18, dur, _midi(melody[i] - 12), _midi(melody[i] - 12), 0.28, "tri", 0.005, 0.2)
	_add_tone(b, 0.72, 0.9, _midi(72), _midi(72), 0.22, "sine", 0.01, 0.4)
	_add_tone(b, 0.72, 0.9, _midi(76), _midi(76), 0.22, "sine", 0.01, 0.4)
	_add_tone(b, 0.72, 0.9, _midi(79), _midi(79), 0.22, "sine", 0.01, 0.4)
	_add_kick(b, 0.0, 0.6)
	_add_kick(b, 0.72, 0.8)
	_save_wav("sfx_victory", b, 0.75)
	# defeat
	b = _blank(1.4)
	var sad := [69, 65, 62, 57]
	for i in range(sad.size()):
		_add_tone(b, 0.0 + i * 0.24, 0.36 if i < sad.size() - 1 else 0.58, _midi(sad[i]), _midi(sad[i]), 0.42, "tri", 0.01, 0.25, 0.012)
		_add_tone(b, 0.0 + i * 0.24, 0.36 if i < sad.size() - 1 else 0.58, _midi(sad[i] - 12), _midi(sad[i] - 12), 0.3, "sine", 0.01, 0.3)
	_save_wav("sfx_defeat", b, 0.7)


func _build_music() -> void:
	# --- Menu: 100 BPM, 12 s, clima calmo ---
	var b := _blank(12.0)
	var beat := 0.6
	var chords := [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]  # Am F C G
	for cycle in range(5):
		var base_t := float(cycle) * 4.0 * beat
		var chord: Array = chords[cycle % 4]
		for n in chord:
			_add_tone(b, base_t, 4.0 * beat - 0.05, _midi(n), _midi(n), 0.085, "sine", 0.35, 0.6, 0.004)
			_add_tone(b, base_t, 4.0 * beat - 0.05, _midi(n + 12), _midi(n + 12), 0.035, "tri", 0.4, 0.6)
		_add_tone(b, base_t, 0.9, _midi(chord[0] - 12), _midi(chord[0] - 12), 0.22, "sine", 0.02, 0.5)
		_add_tone(b, base_t + 2.0 * beat, 0.9, _midi(chord[0] - 12), _midi(chord[0] - 12), 0.18, "sine", 0.02, 0.5)
		for e in range(8):
			var note: int = chord[e % 3] + 12 + (12 if e % 4 == 3 else 0)
			_add_tone(b, base_t + float(e) * beat * 0.5, 0.45, _midi(note), _midi(note), 0.13, "tri", 0.01, 0.18)
		for bt in range(4):
			_add_hat(b, base_t + float(bt) * beat + beat * 0.5, 0.06)
	_save_wav("music_menu", b, 0.9)

	# --- Batalha: 140 BPM, 12 s (7 ciclos de 4 tempos) ---
	b = _blank(12.0)
	beat = 60.0 / 140.0
	var battle_chords := [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
	for cycle in range(7):
		var base_t := float(cycle) * 4.0 * beat
		var chord: Array = battle_chords[cycle % 4]
		for e in range(8):
			var root: int = chord[0] - 12 + (7 if e % 4 == 3 else 0)
			_add_tone(b, base_t + float(e) * beat * 0.5, beat * 0.45, _midi(root), _midi(root), 0.32, "saw", 0.005, 0.08)
			var arp: int = chord[e % 3] + 12
			_add_tone(b, base_t + float(e) * beat * 0.5, beat * 0.44, _midi(arp), _midi(arp), 0.17, "square", 0.004, 0.08)
		for q in range(4):
			var t := base_t + float(q) * beat
			if q == 0 or q == 2:
				_add_kick(b, t, 0.85)
			if q == 1 or q == 3:
				_add_snare(b, t, 0.5)
			_add_hat(b, t, 0.12)
			_add_hat(b, t + beat * 0.5, 0.16)
			if q == 2:
				_add_kick(b, t + beat * 0.75, 0.55)
		# Lead curto no fim do ciclo.
		_add_tone(b, base_t + 3.0 * beat, beat * 0.9, _midi(chord[2] + 12), _midi(chord[2] + 12), 0.2, "saw", 0.01, 0.2, 0.015)
	_save_wav("music_battle", b, 0.9)

	# --- Chefe final: 160 BPM, 12 s (8 ciclos de 4 tempos) ---
	b = _blank(12.0)
	beat = 60.0 / 160.0
	var boss_chords := [[50, 53, 57], [46, 50, 53], [41, 45, 48], [48, 52, 55]]  # Dm Bb F C
	for cycle in range(8):
		var base_t := float(cycle) * 4.0 * beat
		var chord: Array = boss_chords[cycle % 4]
		for n in chord:
			_add_tone(b, base_t, 4.0 * beat - 0.03, _midi(n), _midi(n), 0.09, "saw", 0.05, 0.3, 0.008)
		for e in range(8):
			var root: int = chord[0] - 12 + (7 if e % 4 == 3 else 0)
			_add_tone(b, base_t + float(e) * beat * 0.5, beat * 0.44, _midi(root), _midi(root), 0.35, "saw", 0.004, 0.07)
			var arp: int = chord[e % 3] + 12 + (12 if e % 4 == 2 else 0)
			_add_tone(b, base_t + float(e) * beat * 0.5, beat * 0.42, _midi(arp), _midi(arp), 0.16, "square", 0.004, 0.06)
		for q in range(4):
			var t := base_t + float(q) * beat
			_add_kick(b, t, 0.9)
			if q == 1 or q == 3:
				_add_snare(b, t, 0.55)
			_add_hat(b, t, 0.12)
			_add_hat(b, t + beat * 0.5, 0.17)
			if q == 3:
				_add_kick(b, t + beat * 0.75, 0.6)
		if cycle % 2 == 1:
			_add_tone(b, base_t + 3.0 * beat, beat * 0.9, _midi(chord[0] + 12), _midi(chord[0] + 24), 0.22, "saw", 0.01, 0.2, 0.02)
	_save_wav("music_boss", b, 0.9)
