extends Node

const RATE := 22050
const VOICES := 8

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _hit: AudioStreamWAV
var _heavy: AudioStreamWAV
var _shatter: AudioStreamWAV
var _teleport: AudioStreamWAV
var _target_death: AudioStreamWAV
var _click: AudioStreamWAV

func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_hit = _tone(240.0, 80.0, 0.09, 0.55, 0.45)
	_heavy = _tone(140.0, 50.0, 0.14, 0.6, 0.5)
	_shatter = _tone(900.0, 180.0, 0.24, 0.45, 0.9)
	_teleport = _tone(280.0, 1000.0, 0.2, 0.4, 0.55)
	_target_death = _tone(110.0, 30.0, 0.7, 0.7, 0.35)
	_click = _tone(900.0, 700.0, 0.045, 0.35, 0.0)

func play_hit() -> void:
	_play(_hit)

func play_heavy() -> void:
	_play(_heavy)

func play_shatter() -> void:
	_play(_shatter)

func play_teleport() -> void:
	_play(_teleport)

func play_target_death() -> void:
	_play(_target_death)

func play_click() -> void:
	_play(_click)

func _play(stream: AudioStreamWAV) -> void:
	if stream == null or _players.is_empty():
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.play()

func _tone(freq_a: float, freq_b: float, duration: float, gain: float, noise: float) -> AudioStreamWAV:
	var frames := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var t := float(i) / float(frames)
		var frequency := lerpf(freq_a, freq_b, t)
		phase += TAU * frequency / float(RATE)
		var envelope := pow(1.0 - t, 2.0)
		var sample := sin(phase) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		var value := int(clampf(sample * envelope * gain, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
