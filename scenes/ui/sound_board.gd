class_name SoundBoard
extends Node

const SAMPLE_RATE := 22050

var player: AudioStreamPlayer
var enabled := true

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Master"
	add_child(player)

func play_click() -> void:
	_play_tone(520.0, 0.045, 0.10, "square", -8.0)

func play_paper() -> void:
	_play_noise(0.09, 0.08, -11.0)

func play_drop() -> void:
	_play_sweep(240.0, 410.0, 0.10, 0.12, -7.0)

func play_success() -> void:
	_play_sequence([392.0, 523.25, 659.25], 0.075, 0.12, -6.0)

func play_error() -> void:
	_play_sequence([196.0, 164.81], 0.12, 0.15, -5.0)

func play_stamp() -> void:
	_play_noise(0.055, 0.24, -3.0)

func _play_tone(frequency: float, duration: float, volume: float, wave: String, db: float) -> void:
	if not enabled:
		return
	var frames := maxi(1, int(SAMPLE_RATE * duration))
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for index in range(frames):
		var phase := fmod(float(index) * frequency / float(SAMPLE_RATE), 1.0)
		var sample := sin(phase * TAU) if wave == "sine" else (1.0 if phase < 0.5 else -1.0)
		var envelope := 1.0 - float(index) / float(frames)
		_write_sample(bytes, index, sample * envelope * volume)
	_play_bytes(bytes, db)

func _play_noise(duration: float, volume: float, db: float) -> void:
	if not enabled:
		return
	var frames := maxi(1, int(SAMPLE_RATE * duration))
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 240126
	for index in range(frames):
		var envelope := pow(1.0 - float(index) / float(frames), 2.0)
		_write_sample(bytes, index, rng.randf_range(-1.0, 1.0) * envelope * volume)
	_play_bytes(bytes, db)

func _play_sweep(start_frequency: float, end_frequency: float, duration: float, volume: float, db: float) -> void:
	if not enabled:
		return
	var frames := maxi(1, int(SAMPLE_RATE * duration))
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var phase := 0.0
	for index in range(frames):
		var progress := float(index) / float(frames)
		var frequency := lerpf(start_frequency, end_frequency, progress)
		phase += frequency / float(SAMPLE_RATE)
		_write_sample(bytes, index, sin(phase * TAU) * (1.0 - progress) * volume)
	_play_bytes(bytes, db)

func _play_sequence(frequencies: Array[float], note_duration: float, volume: float, db: float) -> void:
	if not enabled:
		return
	var note_frames := maxi(1, int(SAMPLE_RATE * note_duration))
	var frames := note_frames * frequencies.size()
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for note_index in range(frequencies.size()):
		for local_index in range(note_frames):
			var phase := float(local_index) * frequencies[note_index] / float(SAMPLE_RATE)
			var envelope := 1.0 - float(local_index) / float(note_frames)
			_write_sample(bytes, note_index * note_frames + local_index, sin(phase * TAU) * envelope * volume)
	_play_bytes(bytes, db)

func _write_sample(bytes: PackedByteArray, index: int, value: float) -> void:
	var sample := clampi(int(value * 32767.0), -32768, 32767)
	bytes.encode_s16(index * 2, sample)

func _play_bytes(bytes: PackedByteArray, db: float) -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	player.stream = stream
	player.volume_db = db
	if player.is_inside_tree() and DisplayServer.get_name() != "headless":
		player.play()
