class_name Graphics
extends Node
## Semua pengaturan berat-ringannya gambar. Node-nya: Grafis di scenes/main.tscn; angkanya diatur di Inspector.
## Tinggi/Rendah dipilih pemain lewat menu Pengaturan (Game.high_quality).

## Lapis render tembok dan plafon. Di grafis Rendah hanya lapis ini yang membayangi cahaya bulan.
const WALL_LAYER := 2
const ALL_LAYERS := 0xFFFFFFFF

@export_group("Grafis Rendah")
## Resolusi 3D di komputer dan di HP (1 = penuh). Tulisan dan tombol selalu tajam.
@export_range(0.3, 1.0, 0.01) var scale_desktop := 0.7
@export_range(0.3, 1.0, 0.01) var scale_mobile := 0.6
## Jumlah hujan dibanding grafis Tinggi.
@export_range(0.0, 1.0, 0.05) var rain := 0.5
@export_group("Turun otomatis")
## Kalau FPS di bawah ini selama `patience` detik, resolusi 3D turun satu langkah.
@export var min_fps := 40
@export var patience := 2.0
@export var scale_step := 0.06
@export var scale_floor := 0.35

var _slow := 0.0
var _lamps: Array[OmniLight3D] = []   # lampu yang di scene-nya berbayangan
@onready var _env: Environment = $"../Lingkungan".environment
@onready var _moon: DirectionalLight3D = $"../Bulan"
@onready var _house: Node3D = $"../Rumah"
@onready var _player: Player = $"../Pemain"
@onready var _guest: Guest = $"../Tamu"


func _ready() -> void:
	for l: OmniLight3D in _house.find_children("*", "OmniLight3D", true, false):
		if l.shadow_enabled:
			_lamps.append(l)
	_hide_behind_walls()
	Game.settings_changed.connect(apply)
	apply()


func apply() -> void:
	var hi := Game.high_quality
	var low_scale := scale_mobile if OS.has_feature("mobile") else scale_desktop
	get_viewport().scaling_3d_scale = 1.0 if hi else low_scale
	_slow = 0.0
	_env.volumetric_fog_enabled = hi
	_env.ssao_enabled = hi
	# Bayangan paling berat. Di grafis Rendah tinggal senter dan bulan.
	for l in _lamps:
		l.shadow_enabled = hi
	_moon.shadow_caster_mask = ALL_LAYERS if hi else WALL_LAYER
	_guest.model.set_hair_shadow(hi)
	for r: GPUParticles3D in _house.find_children("*", "GPUParticles3D", true, false):
		r.amount_ratio = 1.0 if hi else rain


func _process(delta: float) -> void:
	if Game.high_quality or not _player.control:
		_slow = 0.0
		return
	var heavy := Engine.get_frames_per_second() < min_fps
	_slow = maxf(0.0, _slow + (delta if heavy else -delta))
	if _slow > patience:
		_slow = 0.0
		get_viewport().scaling_3d_scale = maxf(scale_floor, get_viewport().scaling_3d_scale - scale_step)


## Tembok dan plafon menutupi benda di baliknya, supaya ruangan yang tidak terlihat tidak ikut digambar.
## Dihitung dari BevelBox di Navigasi/Struktur, jadi tembok baru otomatis ikut.
func _hide_behind_walls() -> void:
	get_viewport().use_occlusion_culling = true
	for n in _house.get_node("Navigasi/Struktur").find_children("*", "", true, false):
		var wall := n as BevelBox
		if not wall:
			continue
		wall.layers |= WALL_LAYER
		if not _is_slab(wall.size):
			continue
		var box := BoxOccluder3D.new()
		# Sedikit lebih kecil dari temboknya supaya benda yang menempel tidak ikut hilang.
		box.size = (wall.size - Vector3.ONE * 0.06).max(Vector3.ONE * 0.01)
		var o := OccluderInstance3D.new()
		o.occluder = box
		wall.add_child(o)


## Tipis dan lebar seperti tembok, bukan balok atau kusen.
func _is_slab(size: Vector3) -> bool:
	var sides := [size.x, size.y, size.z]
	sides.sort()
	return sides[0] <= 0.4 and sides[1] >= 0.5 and sides[2] >= 0.6
