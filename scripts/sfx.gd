extends Node
## Pemutar suara. Setiap nama = berkas audio/<nama>.wav; ganti berkasnya untuk mengganti suara.
## rain, drone, hum, dan tv diputar berulang (diatur di tab Import).

const NAMES := ["bell", "rain", "drone", "hum", "heart", "step0", "step1", "step2", "gstep", "door_open0", "door_open1", "door_close0", "door_close1", "closet", "slam", "knock", "sting", "scare", "thunder", "click", "pickup", "breath", "power", "tv", "giggle"]
const LOOPS := ["rain", "drone", "hum", "tv"]

var bank := {}


func _enter_tree() -> void:
	for n: String in NAMES:
		bank[n] = load("res://audio/%s.wav" % n)


func play(n: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = bank[n]
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = "Fx"
	add_child(p)
	p.play()
	if n not in LOOPS:
		p.finished.connect(p.queue_free)
	return p


func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = bank[n]
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 4.0
	p.max_distance = 26.0
	p.attenuation_filter_cutoff_hz = 3500
	p.bus = "Fx"
	add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


func stop_all() -> void:
	for c in get_children():
		c.queue_free()
