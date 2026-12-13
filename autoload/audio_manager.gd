extends Node
## Global audio (autoload name: "Audio").
## All sound effects are synthesised at startup so the prototype needs no
## external audio files. Later, drop real .wav/.ogg files into
## res://assets/audio/ and register them in _sounds with the same ids —
## gameplay code only ever calls Audio.play("id").

const MIX_RATE := 22050

var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_sounds()


func play(id: String, volume_db: float = 0.0, pitch_variation: float = 0.08) -> void:
	if not _sounds.has(id):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[id]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


func _build_sounds() -> void:
	# id: duration, tone start Hz, tone end Hz, tone amp, noise amp, noise smoothing, attack, decay power
	_sounds["swing"] = _synth(0.16, 0.0, 0.0, 0.0, 0.8, 0.22, 0.03, 1.4)
	_sounds["swing_heavy"] = _synth(0.3, 180.0, 90.0, 0.25, 0.9, 0.14, 0.05, 1.2)
	_sounds["hit"] = _synth(0.13, 170.0, 60.0, 0.8, 0.5, 0.5, 0.002, 2.0)
	_sounds["hit_heavy"] = _synth(0.3, 120.0, 40.0, 0.9, 0.6, 0.35, 0.002, 1.6)
	_sounds["dash"] = _synth(0.2, 0.0, 0.0, 0.0, 0.7, 0.1, 0.04, 1.5)
	_sounds["skill"] = _synth(0.7, 260.0, 820.0, 0.22, 0.6, 0.18, 0.12, 1.0)
	_sounds["burst"] = _synth(1.1, 110.0, 420.0, 0.3, 0.8, 0.09, 0.15, 0.9)
	_sounds["swirl"] = _synth(0.4, 600.0, 1200.0, 0.2, 0.45, 0.3, 0.02, 1.3)
	_sounds["hurt"] = _synth(0.25, 240.0, 110.0, 0.7, 0.3, 0.4, 0.003, 1.6)
	_sounds["enemy_die"] = _synth(0.35, 300.0, 80.0, 0.45, 0.35, 0.3, 0.005, 1.5)
	_sounds["enemy_swing"] = _synth(0.18, 120.0, 70.0, 0.3, 0.6, 0.18, 0.02, 1.5)
	_sounds["shoot"] = _synth(0.12, 900.0, 380.0, 0.3, 0.3, 0.6, 0.002, 1.8)
	_sounds["fire"] = _synth(0.4, 90.0, 55.0, 0.4, 0.8, 0.07, 0.01, 1.3)
	_sounds["shield_break"] = _synth(0.45, 900.0, 200.0, 0.45, 0.6, 0.5, 0.002, 1.4)
	_sounds["click"] = _synth(0.05, 1300.0, 1100.0, 0.35, 0.0, 0.5, 0.002, 2.0)
	_sounds["hover"] = _synth(0.04, 1800.0, 1800.0, 0.15, 0.0, 0.5, 0.002, 2.0)
	_sounds["wave"] = _synth(0.7, 440.0, 660.0, 0.35, 0.1, 0.2, 0.02, 1.2)
	_sounds["victory"] = _synth(1.2, 520.0, 880.0, 0.35, 0.1, 0.2, 0.03, 1.0)


func _synth(duration: float, f0: float, f1: float, tone_amp: float, noise_amp: float, smooth: float, attack: float, decay_pow: float) -> AudioStreamWAV:
	var n := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var filtered := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var k := t / duration
		var env := minf(t / attack, 1.0) * pow(1.0 - k, decay_pow)
		var freq := lerpf(f0, f1, k)
		phase += TAU * freq / MIX_RATE
		var noise := randf() * 2.0 - 1.0
		filtered += (noise - filtered) * smooth
		var s := (sin(phase) * tone_amp + filtered * noise_amp) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
