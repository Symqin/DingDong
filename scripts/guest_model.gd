class_name GuestModel
extends Node3D
## Wujud Tamu bergaya anime: gaun putih kusam, rambut hitam panjang, mata merah. Menghadap -Z.
## Bentuknya ada di scenes/characters/guest_model.tscn; skrip ini hanya menggerakkan tulangnya.
## Animasi sengaja patah-patah (12 fps) supaya terasa seperti boneka.

enum Pose { IDLE, WALK, CHASE, SEARCH, GRAB }

const STEP := 1.0 / 12.0
const FINGERS := ["Index", "Middle", "Ring", "Little"]

## Panjang jari dibanding manusia biasa.
@export var finger_length := 1.45

var pose := Pose.IDLE
var speed := 0.0
var _phase := 0.0
var _acc := 0.0
var _t := 0.0
var _tilt := 0.0
var _tilt_goal := 0.18
var _rng := RandomNumberGenerator.new()
@onready var _skel: Skeleton3D = $Rangka
@onready var head: Node3D = $Rangka/Kepala
@onready var _face: MeshInstance3D = $Rangka/Wajah
@onready var _hips_rest := _skel.get_bone_rest(_skel.find_bone("J_Bip_C_Hips")).origin


func _ready() -> void:
	_rng.randomize()
	set_rage(0.0)
	_apply(0.0)


func _process(delta: float) -> void:
	_t += delta
	_phase += delta * (2.2 + speed * 3.4) if speed > 0.05 else 0.0
	_acc += delta
	if _acc >= STEP:
		_acc = fmod(_acc, STEP)
		_apply(STEP)


## 0 = senyum tipis, 1 = mata menghitam dan mulut menganga bertaring.
func set_rage(v: float) -> void:
	_face.set_instance_shader_parameter("rage", v)
	_shape("MTH_Fun", 0.75 * (1.0 - v))
	_shape("MTH_Joy", v)
	_shape("MTH_A", 0.8 * v)
	_shape("HA_Fung2", v)
	_shape("EYE_Surprised", v)
	_shape("BRW_Angry", v)


func _shape(key: String, v: float) -> void:
	_face.set_blend_shape_value(_face.find_blend_shape_by_name(key), v)


func _turn(bone: String, euler: Vector3) -> void:
	_skel.set_bone_pose_rotation(_skel.find_bone(bone), Quaternion.from_euler(euler))


func _apply(dt: float) -> void:
	if _rng.randf() < 0.02:
		_tilt_goal = _rng.randf_range(-0.5, 0.5)
	_tilt = lerpf(_tilt, _tilt_goal, 1.0 - exp(-dt * 7.0))
	var moving := clampf(speed / 1.2, 0.0, 1.0)
	var s := sin(_phase)
	var chase := pose == Pose.CHASE or pose == Pose.GRAB
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		var side := "J_Bip_L_" if i == 0 else "J_Bip_R_"
		var swing := s * sg * 0.36 * moving
		_turn(side + "UpperLeg", Vector3(swing, 0, 0))
		_turn(side + "LowerLeg", Vector3(-maxf(0.0, -cos(_phase) * sg) * 0.6 * moving, 0, 0))
		# Sudut lengan ditulis seolah lengan menggantung lurus; bentuk aslinya terentang ke samping.
		var arm := Vector3(-swing * 0.4 + 0.05, 0, sg * 0.17)
		var elbow := 0.14
		var curl := 0.22
		var roll := 0.0   # putaran lengan bawah; negatif = telapak menghadap ke bawah
		if chase:
			arm = Vector3(1.35 + s * sg * 0.12, -sg * 0.06, 0.0)
			elbow = 0.3 + _rng.randf() * 0.08
			curl = 0.34 + _rng.randf() * 0.14
			roll = -0.75
		elif pose == Pose.SEARCH:
			arm = Vector3(0.75 + sin(_t * 2.0 + sg) * 0.2, 0, sg * 0.15)
			elbow = 0.9
		var hang := Basis(Vector3.BACK, -sg * PI / 2.0)
		_skel.set_bone_pose_rotation(_skel.find_bone(side + "UpperArm"), (Basis.from_euler(arm) * hang).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(_skel.find_bone(side + "LowerArm"), (hang.inverse() * Basis(Vector3.RIGHT, elbow) * hang * Basis(Vector3.RIGHT, roll)).get_rotation_quaternion())
		_turn(side + "Hand", Vector3(roll, 0, sg * 0.35 if chase else 0.0))
		for f in 4:
			for k in 3:
				var bone := _skel.find_bone("%s%s%d" % [side, FINGERS[f], k + 1])
				_skel.set_bone_pose_rotation(bone, Quaternion.from_euler(Vector3(0, (f - 1.5) * (0.22 if chase else 0.10) * sg if k == 0 else 0.0, -sg * curl * (0.6 + 0.4 * k))))
				if k == 0:
					_skel.set_bone_pose_scale(bone, Vector3(finger_length, 1, 1))
	_skel.set_bone_pose_position(_skel.find_bone("J_Bip_C_Hips"), _hips_rest + Vector3(0, absf(cos(_phase)) * 0.018 * moving, 0))
	_turn("J_Bip_C_Hips", Vector3(0, s * 0.08 * moving, s * 0.03 * moving))
	var lean := -0.24 if chase else (-0.3 if pose == Pose.SEARCH else -0.03)
	_turn("J_Bip_C_Spine", Vector3(lean * 0.5, 0, 0))
	_turn("J_Bip_C_Chest", Vector3(lean * 0.5, 0, 0))
	var twitch := _rng.randf_range(-0.09, 0.09) if chase or _rng.randf() < 0.05 else 0.0
	_turn("J_Bip_C_Neck", Vector3(0, 0, _tilt * 0.4))
	_turn("J_Bip_C_Head", Vector3(0.2 if chase else (0.28 if pose == Pose.SEARCH else -0.04), twitch, _tilt * 0.6 + twitch))


func set_hair_shadow(on: bool) -> void:
	$Rangka/Rambut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
