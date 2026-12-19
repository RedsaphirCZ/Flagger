extends Node
## Tiny chiptune sound bank, synthesised at startup so the game ships with
## no audio files.

const RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0
var enabled := true


func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["hover"] = _tone([1500.0], 0.022, "square", 0.08)
	_streams["click"] = _tone([660.0, 990.0], 0.05, "square", 0.18)
	_streams["select"] = _tone([520.0, 780.0], 0.06, "triangle", 0.4)
	_streams["deselect"] = _tone([620.0, 410.0], 0.06, "triangle", 0.35)
	_streams["card"] = _noise(0.05, 0.22)
	_streams["chips"] = _tone([880.0], 0.08, "triangle", 0.45)
	_streams["mult"] = _tone([440.0, 660.0], 0.1, "square", 0.22)
	_streams["xmult"] = _tone([330.0, 495.0, 660.0, 990.0], 0.24, "square", 0.24)
	_streams["coin"] = _tone([988.0, 1319.0], 0.14, "square", 0.2)
	_streams["debuff"] = _tone([196.0, 147.0], 0.2, "saw", 0.25)
	_streams["note"] = _tone([784.0, 1047.0], 0.09, "triangle", 0.35)
	_streams["score"] = _tone([262.0, 330.0, 392.0, 523.0], 0.32, "triangle", 0.5)
	_streams["win"] = _tone([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.6, "square", 0.22)
	_streams["lose"] = _tone([392.0, 330.0, 262.0, 196.0], 0.8, "triangle", 0.4)
	_streams["buy"] = _tone([784.0, 1175.0, 1568.0], 0.16, "square", 0.2)


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not enabled or not _streams.has(sound):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = -10.0 + volume_db
	p.play()


func _tone(freqs: Array, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var seg := maxi(1, int(float(n) / freqs.size()))
	var phase := 0.0
	for i in n:
		var fi := mini(int(float(i) / seg), freqs.size() - 1)
		var f: float = freqs[fi]
		phase += f / RATE
		var x := fmod(phase, 1.0)
		var v := 0.0
		match wave:
			"square":
				v = 1.0 if x < 0.5 else -1.0
			"triangle":
				v = 4.0 * absf(x - 0.5) - 1.0
			"saw":
				v = 2.0 * x - 1.0
			_:
				v = sin(TAU * x)
		var local := float(i % seg) / seg
		var t := float(i) / n
		var env := minf(1.0, local * 30.0) * pow(1.0 - t, 1.4)
		data.encode_s16(i * 2, int(clampf(v * amp * env, -1.0, 1.0) * 32000.0))
	return _wav(data)


func _noise(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var last := 0.0
	for i in n:
		var t := float(i) / n
		last = lerpf(last, r.randf_range(-1.0, 1.0), 0.35)
		data.encode_s16(i * 2, int(clampf(last * amp * pow(1.0 - t, 2.0), -1.0, 1.0) * 32000.0))
	return _wav(data)


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s
