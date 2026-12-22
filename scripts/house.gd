class_name House
extends Node3D
## Keadaan rumah: listrik, lampu, dan pencarian titik benda.
## Tata letak ada di scenes/house.tscn. Perabot dari scenes/props bisa ditambah atau digeser
## di bawah node Navigasi; jalur Tamu dihitung ulang setiap game dimulai.

var rooms := {}                    # nama -> posisi, dari Titik/Patroli
var doors: Array[Door] = []
var hides: Array[HideSpot] = []
var candles: Array[Candle] = []
var lamps: Array[Lamp] = []
var fuse_spots: Array[Vector3] = []
var battery_spots: Array[Vector3] = []
var power := 1.0
var haunt := Vector3(0, -100, 0)   # posisi Tamu; lampu di dekatnya berkedip
var _t := 0.0

@onready var region: NavigationRegion3D = $Navigasi
@onready var tv: Tv = %TV
@onready var tv_touch: Touch = tv.get_node("Sentuh")
@onready var fuse_box: Node3D = %KotakListrik
@onready var fuse_touch: Touch = fuse_box.get_node("Sentuh")
@onready var front_leaf: Node3D = %PintuDepan.get_node("Daun")
@onready var front_touch: Touch = %PintuDepan.get_node("Sentuh")
@onready var back_leaf: Node3D = %PintuBelakang.get_node("Daun")
@onready var back_touch: Touch = %PintuBelakang.get_node("Sentuh")
@onready var key_spot: Vector3 = $Titik/Kunci.global_position
@onready var torch_spot: Vector3 = $Titik/Senter.global_position


func _ready() -> void:
	for m: Node3D in $Titik/Patroli.get_children():
		rooms[String(m.name)] = m.global_position
	for m: Node3D in $Titik/Sekring.get_children():
		fuse_spots.append(m.global_position)
	for m: Node3D in $Titik/Baterai.get_children():
		battery_spots.append(m.global_position)
	for n in find_children("*", "", true, false):
		if n is Door:
			doors.append(n)
		elif n is HideSpot:
			hides.append(n)
		elif n is Candle:
			candles.append(n)
		elif n is Lamp:
			lamps.append(n)
	region.bake_navigation_mesh(false)


func set_tv(on: bool) -> void:
	tv.set_on(on)


func set_porch(on: bool) -> void:
	%LampuTeras.visible = on


func set_candles(on: bool) -> void:
	for c in candles:
		c.set_lit(on)


func set_fuses(count: int) -> void:
	for i in 3:
		fuse_box.get_node("Sekring%d" % (i + 1)).visible = i < count


func set_time(hour: float) -> void:
	%Jam.get_node("JarumJam").rotation.z = hour / 12.0 * TAU
	%Jam.get_node("JarumMenit").rotation.z = fmod(hour, 1.0) * TAU


func _process(delta: float) -> void:
	_t += delta
	for l in lamps:
		l.update(power, haunt, _t)
	for c in candles:
		c.update(haunt, _t)
