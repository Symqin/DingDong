@tool
class_name Lamp
extends Node3D
## Lampu gantung. Berkedip kalau Tamu dekat; terangnya dikalikan daya listrik rumah.

@export var energy := 1.4:
	set(v):
		energy = v
		_preview()
@export var reach := 5.5:
	set(v):
		reach = v
		_preview()

var _seed := randf() * 100.0
@onready var _light: OmniLight3D = $Cahaya
@onready var _bulb: MeshInstance3D = $Bohlam


func _ready() -> void:
	_preview()
	if not Engine.is_editor_hint():
		add_to_group("lampu")


func _preview() -> void:
	if is_node_ready():
		_light.light_energy = energy
		_light.omni_range = reach


func update(power: float, haunt: Vector3, t: float) -> void:
	var near := 1.0 - smoothstep(1.5, 4.5, haunt.distance_to(Vector3(global_position.x, 0, global_position.z)))
	var k := 0.96 + 0.04 * sin(t * 9.0 + _seed)
	if near > 0.01:
		k *= 1.0 - near * (0.55 + 0.45 * signf(sin(t * 31.0 + _seed) * sin(t * 13.0 + _seed * 2.0)))
	var e := power * k
	_light.visible = e > 0.02
	_light.light_energy = energy * e
	(_bulb.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0 * e
