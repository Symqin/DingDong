class_name Door
extends Node3D
## Pintu berengsel. Layer 5 (nilai 16) menghalangi pemain dan pandangan, tidak menghalangi Tamu.

@export var open_degrees := 100.0
@export var locked := false

var is_open := false
var _tw: Tween
@onready var _hinge: Node3D = $Engsel
@onready var _touch: Touch = $Engsel/Sentuh


func _ready() -> void:
	add_to_group("pintu")
	_touch.on_use = toggle


func toggle() -> void:
	set_open(not is_open)
	Game.make_noise(global_position, 4.0)


func set_open(v: bool) -> void:
	if is_open == v or locked:
		return
	is_open = v
	_touch.prompt = "Tutup" if v else "Buka"
	Sfx.at("%s%d" % ["door_open" if v else "door_close", randi() % 2], global_position + Vector3.UP, -5.0, randf_range(0.92, 1.06))
	if _tw:
		_tw.kill()
	# Selama berayun, daun pintu tidak mendorong pemain.
	_touch.collision_layer = 8
	_tw = create_tween()
	_tw.tween_property(_hinge, "rotation:y", deg_to_rad(open_degrees if v else 0.0), 0.55).set_trans(Tween.TRANS_SINE)
	_tw.tween_callback(func() -> void: _touch.collision_layer = 8 | 16)
