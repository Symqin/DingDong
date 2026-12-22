class_name BakeAudio
extends Node
## Menyintesis semua suara ke audio/*.wav. Tidak ada rekaman atau melodi dari lagu referensi.

const RATE := 22050
const LOOPS := ["rain", "drone", "hum", "tv"]

var _raw := {}
var _mutex := Mutex.new()
var _names := ["bell", "rain", "drone", "hum", "heart", "step0", "step1", "step2", "gstep", "slam", "knock", "sting", "scare", "thunder", "click", "pickup", "breath", "power", "tv", "giggle"]


func run() -> void:
	var id := WorkerThreadPool.add_group_task(_make, _names.size())
	WorkerThreadPool.wait_for_group_task_completion(id)
	for n: String in _names:
		_wav(_raw[n], false).save_to_wav("res://audio/%s.wav" % n)
	_raw.clear()


func _make(i: int) -> void:
	var n: String = _names[i]
	var d: PackedFloat32Array
	match n:
		"step0", "step1", "step2": d = _step(int(n[4]))
		_: d = call("_" + n)
	_mutex.lock()
	_raw[n] = d
	_mutex.unlock()


func _wav(d: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var peak := 0.001
	for v in d:
		peak = maxf(peak, absf(v))
	var b := PackedByteArray()
	b.resize(d.size() * 2)
	for i in d.size():
		b.encode_s16(i * 2, int(d[i] / peak * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = d.size()
	return w


func _buf(sec: float) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(int(sec * RATE))
	return d


func _bell() -> PackedFloat32Array:
	var d := _buf(3.0)
	for k: Array in [[659.3, 0.0], [523.3, 0.65]]:
		var s := int(k[1] * RATE)
		for i in range(s, d.size()):
			var t := float(i - s) / RATE
			var f: float = k[0] * TAU * t
			d[i] += (sin(f) * exp(-t * 2.2) + 0.45 * sin(f * 2.01) * exp(-t * 3.5) + 0.25 * sin(f * 3.76) * exp(-t * 7.0) + 0.12 * sin(f * 5.4) * exp(-t * 14.0)) * minf(1.0, t * 400.0)
	return d


func _rain() -> PackedFloat32Array:
	var n := int(4.0 * RATE)
	var x := int(0.5 * RATE)
	var r := RandomNumberGenerator.new()
	var s := PackedFloat32Array()
	s.resize(n + x)
	var lp := 0.0
	var lo := 0.0
	var drop := 0.0
	var df := 0.0
	for i in n + x:
		var w := r.randf() * 2.0 - 1.0
		lp += (w - lp) * 0.42
		lo += (w - lo) * 0.03
		if r.randf() < 0.0035:
			drop = r.randf_range(0.1, 0.5)
			df = r.randf_range(0.25, 0.8)
		drop *= 0.985
		s[i] = lp * 0.35 + lo * 0.9 + drop * sin(i * df) * 0.35
	var d := s.slice(0, n)
	for i in x:
		var k := float(i) / x
		d[i] = s[i] * k + s[n + i] * (1.0 - k)
	return d


func _drone() -> PackedFloat32Array:
	var d := _buf(8.0)
	for i in d.size():
		var t := float(i) / RATE * TAU
		var m := 0.6 + 0.4 * sin(t * 0.125)
		d[i] = sin(t * 41.0) + 0.7 * sin(t * 43.5) * m + 0.4 * sin(t * 61.75) + 0.16 * sin(t * 123.125) * (1.0 - m) + 0.09 * sin(t * 174.25) * m
	return d


func _hum() -> PackedFloat32Array:
	# Melodi baru: [nada midi, ketukan]
	var notes := [[69, 1.5], [72, 0.5], [71, 1], [64, 1], [65, 1.5], [69, 0.5], [68, 2], [69, 1], [64, 1], [62, 1.5], [60, 0.5], [59, 1], [62, 1], [57, 2.5], [0, 1.5]]
	var d := PackedFloat32Array()
	var ph := 0.0
	var f := 440.0
	for n: Array in notes:
		var c := int(n[1] * 0.62 * RATE)
		for i in c:
			var t := float(i) / RATE
			if n[0] == 0:
				d.append(0.0)
				continue
			var goal := 440.0 * pow(2.0, (n[0] - 69) / 12.0)
			f += (goal - f) * 0.0012
			ph += TAU * f * (1.0 + 0.007 * sin(t * 33.0)) / RATE
			var env := minf(1.0, t * 9.0) * minf(1.0, float(c - i) / RATE * 7.0)
			d.append((sin(ph) + 0.32 * sin(ph * 2.0) + 0.10 * sin(ph * 3.0) + (randf() - 0.5) * 0.07) * env)
	return d


func _heart() -> PackedFloat32Array:
	var d := _buf(0.5)
	for i in d.size():
		var t := float(i) / RATE
		d[i] = sin(TAU * (52.0 * t - 20.0 * t * t)) * exp(-t * 16.0)
		if t > 0.2:
			var u := t - 0.2
			d[i] += 0.7 * sin(TAU * 46.0 * u) * exp(-u * 18.0)
	return d


func _step(k: int) -> PackedFloat32Array:
	var d := _buf(0.18)
	var r := RandomNumberGenerator.new()
	r.seed = k + 3
	var lp := 0.0
	for i in d.size():
		var t := float(i) / RATE
		lp += (r.randf() * 2.0 - 1.0 - lp) * (0.12 + k * 0.03)
		d[i] = lp * exp(-t * 34.0) + 0.5 * sin(TAU * (88.0 + k * 9.0) * t) * exp(-t * 42.0)
	return d


func _gstep() -> PackedFloat32Array:
	var d := _buf(0.22)
	var lp := 0.0
	for i in d.size():
		var t := float(i) / RATE
		lp += (randf() * 2.0 - 1.0 - lp) * 0.4
		d[i] = lp * (exp(-t * 70.0) + 0.35 * exp(-absf(t - 0.07) * 90.0)) + 0.4 * sin(TAU * 105.0 * t) * exp(-t * 40.0)
	return d


func _slam() -> PackedFloat32Array:
	var d := _buf(0.6)
	var lp := 0.0
	for i in d.size():
		var t := float(i) / RATE
		lp += (randf() * 2.0 - 1.0 - lp) * 0.2
		d[i] = lp * exp(-t * 22.0) + sin(TAU * 64.0 * t) * exp(-t * 11.0)
	return d


func _knock() -> PackedFloat32Array:
	var d := _buf(1.5)
	for k in 3:
		var s := int(k * 0.4 * RATE)
		for i in range(s, mini(s + 6000, d.size())):
			var t := float(i - s) / RATE
			d[i] += sin(TAU * 135.0 * t) * exp(-t * 32.0) + 0.5 * sin(TAU * 310.0 * t) * exp(-t * 60.0)
	return d


func _sting() -> PackedFloat32Array:
	var d := _buf(2.4)
	for i in d.size():
		var t := float(i) / RATE
		var e := minf(1.0, t * 30.0) * exp(-t * 1.6)
		for f: float in [233.0, 247.0, 349.0, 370.0, 524.0]:
			d[i] += fmod(t * f * (1.0 + 0.004 * sin(t * 40.0)), 1.0) - 0.5
		d[i] = (d[i] * 0.5 + 2.0 * sin(TAU * 49.0 * t)) * e
	return d


func _scare() -> PackedFloat32Array:
	var d := _buf(1.9)
	var ph := 0.0
	for i in d.size():
		var t := float(i) / RATE
		var f := 920.0 + 380.0 * sin(t * 5.0) + 120.0 * sin(t * 190.0)
		ph += TAU * f / RATE
		var v := sin(ph + 2.4 * sin(ph * 0.503)) + 0.6 * sin(ph * 1.51) + (randf() - 0.5) * 1.1
		d[i] = tanh(v * 2.2 + 1.4 * sin(TAU * 55.0 * t)) * minf(1.0, t * 90.0) * minf(1.0, (1.9 - t) * 2.5)
	return d


func _thunder() -> PackedFloat32Array:
	var d := _buf(4.5)
	var a := 0.0
	var b := 0.0
	for i in d.size():
		var t := float(i) / RATE
		a += (randf() * 2.0 - 1.0 - a) * 0.035
		b += (a - b) * 0.06
		d[i] = b * (exp(-t * 0.9) * (1.0 + 0.7 * sin(t * 7.0) * sin(t * 3.3))) * minf(1.0, t * 12.0) + a * exp(-t * 6.0) * 0.4
	return d


func _click() -> PackedFloat32Array:
	var d := _buf(0.05)
	for i in d.size():
		var t := float(i) / RATE
		d[i] = (randf() - 0.5) * exp(-t * 260.0) + sin(TAU * 2100.0 * t) * exp(-t * 190.0) * 0.5
	return d


func _pickup() -> PackedFloat32Array:
	var d := _buf(0.5)
	for i in d.size():
		var t := float(i) / RATE
		d[i] = sin(TAU * 1310.0 * t) * exp(-t * 18.0) + 0.6 * sin(TAU * 1965.0 * maxf(0, t - 0.07)) * exp(-maxf(0, t - 0.07) * 14.0) + (randf() - 0.5) * exp(-t * 80.0)
	return d


func _breath() -> PackedFloat32Array:
	var d := _buf(1.6)
	var a := 0.0
	var b := 0.0
	for i in d.size():
		var t := float(i) / RATE
		var w := randf() * 2.0 - 1.0
		a += (w - a) * 0.3
		b += (a - b) * 0.08
		d[i] = (a - b) * (sin(PI * clampf(t / 0.6, 0, 1)) * 0.7 + sin(PI * clampf((t - 0.75) / 0.8, 0, 1)))
	return d


func _power() -> PackedFloat32Array:
	var d := _buf(1.6)
	var ph := 0.0
	for i in d.size():
		var t := float(i) / RATE
		ph += (118.0 * exp(-t * 2.2) + 12.0) / RATE
		d[i] = (fmod(ph, 1.0) - 0.5) * exp(-t * 2.0) + (randf() - 0.5) * exp(-t * 50.0) * 2.0
	return d


func _tv() -> PackedFloat32Array:
	var d := _buf(1.0)
	for i in d.size():
		d[i] = (randf() - 0.5) * 0.8 + 0.25 * sin(TAU * 100.0 * i / RATE)
	return d


func _giggle() -> PackedFloat32Array:
	var d := _buf(1.5)
	var ph := 0.0
	for k in 6:
		var s := int(k * 0.2 * RATE)
		for i in range(s, mini(s + 3100, d.size())):
			var t := float(i - s) / RATE
			ph += TAU * (610.0 - k * 34.0 + 90.0 * sin(t * 24.0)) / RATE
			var e := sin(PI * clampf(t / 0.14, 0, 1)) * (1.0 - k * 0.12)
			d[i] += (sin(ph) + 0.5 * sin(ph * 2.0) + 0.35 * sin(ph * 3.0) + (randf() - 0.5) * 0.6) * e
	return d
