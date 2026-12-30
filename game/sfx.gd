## The game's sounds, computed at startup: nothing to download, license or credit.

const RATE := 22050


## Liquid running into a bottle: soft rushing noise and gurgles that rise as it fills.
static func pour() -> AudioStreamWAV:
	var seconds := 0.75
	var samples := PackedFloat32Array()
	samples.resize(int(seconds * RATE))
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var low := 0.0
	var lower := 0.0
	for i in samples.size():
		var noise := random.randf_range(-1.0, 1.0)
		low += (noise - low) * 0.22
		lower += (low - lower) * 0.04
		var t := i / float(RATE)
		samples[i] = (low - lower) * 0.45 * minf(t / 0.05, 1.0) * minf((seconds - t) / 0.15, 1.0)
	for n in 16:  # each gurgle is a tiny upward chirp
		var start := int((0.03 + n * 0.042 + random.randf_range(0.0, 0.02)) * RATE)
		var pitch := 260.0 + n * 34.0 + random.randf_range(-60.0, 60.0)
		var length := int(0.06 * RATE)
		var phase := 0.0
		for i in length:
			if start + i >= samples.size():
				break
			var u := i / float(length)
			phase += TAU * pitch * (1.0 + 0.9 * u) / RATE
			samples[start + i] += sin(phase) * sin(PI * u) * (1.0 - u) * 0.5
	return _stream(samples)


## A cork leaving a bottle: a click and a quickly falling hollow note.
static func pop() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(0.16 * RATE))
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var phase := 0.0
	for i in samples.size():
		var t := i / float(RATE)
		phase += TAU * (180.0 + 720.0 * exp(-t * 45.0)) / RATE
		var click := random.randf_range(-1.0, 1.0) * exp(-t * 600.0) * 0.5
		samples[i] = (sin(phase) * exp(-t * 30.0) * 0.85 + click) * minf(t / 0.002, 1.0)
	return _stream(samples)


## Two bright bell notes for a full bottle.
static func chime() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(0.8 * RATE))
	for note in [[0.0, 1046.5], [0.09, 1568.0]]:  # C6, then G6
		var start := int(note[0] * RATE)
		for i in range(start, samples.size()):
			var t := (i - start) / float(RATE)
			var tone := 0.0
			for part in [[1.0, 1.0, 5.0], [2.76, 0.35, 9.0], [5.4, 0.12, 16.0]]:
				tone += sin(TAU * note[1] * part[0] * t) * part[1] * exp(-t * part[2])
			var end := minf((samples.size() - i) / (0.05 * RATE), 1.0)
			samples[i] += tone * 0.28 * minf(t / 0.004, 1.0) * end
	return _stream(samples)


## Two colors swirling into one: two wavering notes that slide together, then a sparkle.
static func fuse() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(0.65 * RATE))
	var low := 0.0
	var high := 0.0
	for i in samples.size():
		var t := i / float(RATE)
		var meet := smoothstep(0.0, 0.35, t)
		var waver := 1.0 + 0.025 * sin(TAU * (9.0 + 14.0 * meet) * t)
		low += TAU * lerpf(330.0, 660.0, meet) * waver / RATE
		high += TAU * lerpf(990.0, 660.0 * 1.005, meet) * waver / RATE
		var envelope := minf(t / 0.03, 1.0) * minf((0.65 - t) / 0.3, 1.0)
		samples[i] = (sin(low) + sin(high)) * 0.22 * envelope
	for n in 5:  # the sparkle as the new color appears
		var start := int((0.3 + n * 0.045) * RATE)
		var pitch: float = [1319.0, 1760.0, 2093.0, 2637.0, 3136.0][n]
		for i in range(start, samples.size()):
			var t := (i - start) / float(RATE)
			var end := minf((samples.size() - i) / (0.03 * RATE), 1.0)
			samples[i] += sin(TAU * pitch * t) * exp(-t * 16.0) * 0.14 * minf(t / 0.003, 1.0) * end
	return _stream(samples)


static func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
