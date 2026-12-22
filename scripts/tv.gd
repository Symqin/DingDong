class_name Tv
extends Node3D

var _t := 0.0
@onready var touch: Touch = $Sentuh
@onready var _light: OmniLight3D = $Cahaya
@onready var _sound: AudioStreamPlayer3D = $Suara
@onready var _mat: StandardMaterial3D = $Layar.material_override


func set_on(on: bool) -> void:
	_light.visible = on
	_mat.emission_energy_multiplier = 1.6 if on else 0.0
	_mat.albedo_color = Color(0.5, 0.65, 0.85) if on else Color(0.02, 0.025, 0.03)
	_sound.playing = on
	touch.enabled = on


func _process(delta: float) -> void:
	if _light.visible:
		_t += delta
		_light.light_energy = 0.7 + 0.35 * sin(_t * 17.0) * sin(_t * 7.3)
		_mat.uv1_offset = Vector3(fmod(_t * 7.7, 1.0), fmod(_t * 13.1, 1.0), 0)
