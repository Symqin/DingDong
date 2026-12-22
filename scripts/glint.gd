class_name Glint
extends MeshInstance3D
## Kilau penanda benda penting. Samar kalau hanya terlihat sekilas, terang kalau pemain melihat ke arahnya.

## Jarak terjauh kilau masih terlihat (meter).
@export var reach := 9.0
## Kecerahan saat tidak sedang dilihat langsung.
@export_range(0.0, 1.0) var idle := 0.25

var _now := 0.0


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to := global_position - cam.global_position
	var looked := smoothstep(0.80, 0.97, (-cam.global_basis.z).dot(to.normalized()))
	var goal := lerpf(idle, 1.0, looked) * smoothstep(reach, reach * 0.6, to.length())
	_now = lerpf(_now, goal, 1.0 - exp(-delta * 6.0))
	set_instance_shader_parameter("strength", _now)
