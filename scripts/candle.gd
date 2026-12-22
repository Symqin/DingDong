class_name Candle
extends Node3D
## Lilin. Menyala setelah listrik padam dan meredup kalau Tamu dekat.

@export var energy := 0.55

var _seed := randf() * 20.0
@onready var light: OmniLight3D = $Cahaya
@onready var _flame: MeshInstance3D = $Api


func _ready() -> void:
	add_to_group("lilin")


func set_lit(on: bool) -> void:
	light.visible = on
	_flame.visible = on


func update(haunt: Vector3, t: float) -> void:
	if not light.visible:
		return
	var near := 1.0 - smoothstep(1.0, 3.5, haunt.distance_to(Vector3(global_position.x, 0, global_position.z)))
	light.light_energy = energy * (0.82 + 0.12 * sin(t * 11.0 + _seed) + 0.1 * sin(t * 23.0 + _seed)) * (1.0 - near * 0.75)
