class_name Player
extends CharacterBody3D
## Pemain orang pertama: anak kecil dengan senter. Node-nya ada di scenes/characters/player.tscn.

signal hid(spot: HideSpot)

const WALK := 2.4
const RUN := 4.2
const CROUCH := 1.2
const EYE := 1.28

@export var torch_energy := 9.0

var control := false
var has_torch := false
var torch_on := false
var battery := 1.0
var stamina := 1.0
var breath := 1.0
var holding := false
var spot: HideSpot
var crouching := false
var danger := 0.0
## Arah Tamu di layar: x kanan, y belakang. Nol = tidak ada tanda.
var threat := Vector2.ZERO
## Naik ke 1 tiap jantung berdetak lalu meluruh.
var beat := 0.0
var target: Touch
var _yaw := 0.0
var _pitch := 0.0
var _base_yaw := 0.0
var _eye := EYE
var _bob := 0.0
var _stepdist := 0.0
var _tired := false
var _gasp := false
var _heart_t := 0.0
var _move_tw: Tween
var _safe := Vector3(3.2, 0.05, 9.4)
@onready var cam: Camera3D = $Kamera
@onready var _ray: RayCast3D = $Kamera/Bidik
@onready var _shape: CollisionShape3D = $Badan
@onready var _torch: SpotLight3D = $Senter
@onready var _bounce: OmniLight3D = $PantulanSenter


func _ready() -> void:
	add_to_group("pemain")
	set_torch(false)


func face(yaw: float, pitch := 0.0) -> void:
	_yaw = yaw
	_pitch = pitch
	rotation.y = yaw
	cam.rotation = Vector3(pitch, 0, 0)
	_torch.global_transform = cam.global_transform


func set_torch(v: bool) -> void:
	torch_on = v and has_torch
	_torch.visible = torch_on
	_bounce.visible = torch_on


func _unhandled_input(e: InputEvent) -> void:
	if not control:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative)
	elif e.is_action_pressed("torch") and has_torch:
		set_torch(not torch_on)
		Sfx.play("click", -8)
	elif e.is_action_pressed("use"):
		interact()
	elif e.is_action_pressed("alt") and target:
		target.use_alt(self)


func look(relative: Vector2) -> void:
	_yaw -= relative.x * 0.0022 * Game.sensitivity
	_pitch = clampf(_pitch - relative.y * 0.0022 * Game.sensitivity, -1.45, 1.45)
	if spot:
		_yaw = _base_yaw + clampf(wrapf(_yaw - _base_yaw, -PI, PI), -spot.yaw_limit, spot.yaw_limit)
		_pitch = clampf(_pitch, -0.35, 0.35)


func interact() -> void:
	if spot:
		leave()
	elif target:
		if target.hide_spot:
			enter(target.hide_spot)
		else:
			target.use(self)


func enter(s: HideSpot) -> void:
	spot = s
	s.uses += 1
	velocity = Vector3.ZERO
	_shape.disabled = true
	set_torch(false)
	_base_yaw = s.view.global_rotation.y
	_yaw = _base_yaw
	_pitch = 0.0
	Sfx.at("closet", global_position, -10, 1.05)
	_glide(s.view.global_position)
	hid.emit(s)


func leave(instant := false) -> void:
	if not spot:
		return
	var s := spot
	spot = null
	holding = false
	Sfx.at("closet", global_position, -10, 0.95)
	Game.make_noise(global_position, 2.5)
	# Badan harus padat sebelum gravitasi bekerja lagi, supaya tidak tembus lantai.
	velocity = Vector3.ZERO
	global_position = s.outside + Vector3.UP * 0.03
	_shape.disabled = false
	_eye = EYE
	if instant:
		if _move_tw:
			_move_tw.kill()
	else:
		_glide(s.outside + Vector3.UP * EYE)


func _glide(to: Vector3) -> void:
	if _move_tw:
		_move_tw.kill()
	var from := cam.global_position
	_move_tw = create_tween()
	_move_tw.tween_method(func(k: float) -> void: cam.global_position = from.lerp(to, k), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_SINE)


func _physics_process(delta: float) -> void:
	target = null
	if control and not spot:
		_ray.force_raycast_update()
		var c := _ray.get_collider()
		if c is Touch and c.enabled:
			target = c
	var dir := Vector2.ZERO
	if control and not spot:
		dir = Input.get_vector("left", "right", "forward", "back")
	crouching = control and not spot and Input.is_action_pressed("crouch")
	var running := dir != Vector2.ZERO and Input.is_action_pressed("run") and not crouching and not _tired
	stamina = clampf(stamina + (-delta / 5.0 if running else delta / 8.0), 0.0, 1.0)
	if stamina <= 0.0 and not _tired:
		_tired = true
		Sfx.play("breath", -10, 1.2)
		Game.make_noise(global_position, 4.0)
	elif stamina > 0.35:
		_tired = false
	var sp := CROUCH if crouching else (RUN if running else WALK)
	var want := Basis(Vector3.UP, _yaw) * Vector3(dir.x, 0, dir.y) * sp
	velocity.x = move_toward(velocity.x, want.x, 16.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 16.0 * delta)
	velocity.y -= 9.8 * delta
	if spot or (_move_tw and _move_tw.is_running()):
		velocity = Vector3.ZERO
	else:
		move_and_slide()
		# Jaring pengaman: kembali ke pijakan terakhir kalau sampai lolos ke bawah lantai.
		if is_on_floor():
			_safe = global_position
		elif global_position.y < -1.0:
			global_position = _safe + Vector3.UP * 0.05
			velocity = Vector3.ZERO
	var flat := Vector2(velocity.x, velocity.z).length()
	_stepdist += flat * delta
	if _stepdist > (1.5 if running else 1.15):
		_stepdist = 0.0
		Sfx.play("step%d" % (randi() % 3), -26.0 if crouching else (-11.0 if running else -18.0), randf_range(0.9, 1.1))
		Game.make_noise(global_position, 0.8 if crouching else (9.0 if running else 3.2))
	_bob += flat * delta * 5.2
	_update_breath(delta)
	_update_view(delta, flat)


func _update_breath(delta: float) -> void:
	holding = control and spot != null and Input.is_action_pressed("breath") and not _gasp
	breath = clampf(breath + (-delta / 6.0 if holding else delta / 5.0), 0.0, 1.0)
	if breath <= 0.0:
		_gasp = true
		Sfx.play("breath", -4)
		Game.make_noise(global_position, 3.0)
	elif breath > 0.4:
		_gasp = false
	_heart_t -= delta
	beat = move_toward(beat, 0.0, delta * 2.6)
	if danger > 0.15 and _heart_t <= 0.0:
		_heart_t = lerpf(1.15, 0.42, danger)
		beat = 1.0
		Sfx.play("heart", lerpf(-22, -5, danger))


func _update_view(delta: float, flat: float) -> void:
	rotation.y = _yaw
	var sway := Vector3(sin(_bob * 0.5) * 0.012, 0, cos(_bob * 0.5) * 0.006) * minf(flat, 3.0) / 2.4
	cam.rotation = Vector3(_pitch + sin(Time.get_ticks_msec() * 0.0011) * 0.004, 0, sway.x)
	var gliding := _move_tw != null and _move_tw.is_running()
	if not spot and not gliding:
		_eye = lerpf(_eye, 0.75 if crouching else EYE, 1.0 - exp(-delta * 10.0))
		cam.position = Vector3(sin(_bob * 0.5) * 0.018, _eye + absf(sin(_bob * 0.5)) * 0.03 * minf(flat, 3.0) / 2.4, 0)
	elif spot and not gliding:
		cam.global_position = spot.view.global_position
	if not torch_on:
		return
	battery = maxf(0.0, battery - delta / 260.0)
	var e := 1.0
	if battery < 0.15:
		e = lerpf(0.22, 1.0, battery / 0.15) * (0.75 + 0.25 * signf(sin(Time.get_ticks_msec() * 0.021) + 0.75))
	e *= 1.0 - danger * 0.45 * float(randf() < 0.25)
	_torch.light_energy = torch_energy * e
	var goal := cam.global_transform * Transform3D(Basis(), Vector3(0.14, -0.16, -0.05))
	var b := Quaternion(_torch.global_basis.orthonormalized()).slerp(Quaternion(goal.basis.orthonormalized()), 1.0 - exp(-delta * 13.0))
	_torch.global_transform = Transform3D(Basis(b), goal.origin)
	var q := PhysicsRayQueryParameters3D.create(goal.origin, goal.origin - _torch.global_basis.z * 9.0, 1 | 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		var d: float = goal.origin.distance_to(hit.position)
		_bounce.global_position = hit.position + hit.normal * 0.35
		_bounce.light_energy = 0.75 * e / (0.7 + d * 0.35)
	else:
		_bounce.light_energy = 0.0
