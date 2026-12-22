class_name HideSpot
extends Node3D
## Tempat sembunyi. Anak "Mata" = posisi kamera saat sembunyi (menghadap -Z).
## Anak "Luar" = titik lantai di depannya, tempat pemain keluar dan Tamu memeriksa.

@export var label := "Sembunyi"
## Seberapa jauh pemain bisa menoleh saat sembunyi (radian).
@export var yaw_limit := 0.5

var uses := 0
@onready var view: Node3D = $Mata
var outside: Vector3:
	get:
		var p: Vector3 = $Luar.global_position
		return Vector3(p.x, 0.0, p.z)


func _ready() -> void:
	add_to_group("sembunyi")
