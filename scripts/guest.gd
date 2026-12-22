class_name Guest
extends Node3D
## Otak Tamu. Bergerak hanya di atas navmesh, jadi tidak pernah tersangkut perabot.

signal caught
signal state_changed(s: State)

enum State { SCRIPT, PATROL, INVESTIGATE, CHASE, CHECK }

const SIGHT := 11.0

@export var player: Player
@export var house: House

var state := State.SCRIPT
var aggression := 0        # 0 = babak dua, 1 = babak tiga
var suspicion := 0.0
var _goal := Vector3.ZERO
var _wait := 0.0
var _lost := 0.0
var _last_seen := Vector3.ZERO
var _since_seen := 99.0
var _spot: HideSpot
var _check_t := 0.0
var _stuck := 0.0
var _step := 0.0
var _last_room := ""
@onready var model: GuestModel = $Model
@onready var agent: NavigationAgent3D = $Navigasi
@onready var _hum: AudioStreamPlayer3D = $Senandung


func _ready() -> void:
	Game.noise_made.connect(_on_noise)
	player.hid.connect(_on_hid)


func wake(pos: Vector3) -> void:
	global_position = pos
	visible = true
	_hum.play()
	_since_seen = 99.0
	suspicion = 0.0
	_patrol()


func sleep() -> void:
	_switch(State.SCRIPT)
	_hum.stop()
	model.speed = 0.0
	model.pose = GuestModel.Pose.IDLE


func _switch(s: State) -> void:
	if state == s:
		return
	state = s
	model.set_rage(1.0 if s == State.CHASE else 0.0)
	_hum.stream_paused = s == State.CHASE or s == State.CHECK
	state_changed.emit(s)


func _go(p: Vector3) -> void:
	var map := get_world_3d().navigation_map
	_goal = NavigationServer3D.map_get_closest_point(map, Vector3(p.x, 0.1, p.z))
	agent.target_position = _goal


func _patrol() -> void:
	_switch(State.PATROL)
	var names: Array = house.rooms.keys()
	names.erase(_last_room)
	names.shuffle()
	# Kadang sengaja memilih ruangan yang dekat dengan pemain.
	if randf() < 0.4 + aggression * 0.15:
		names.sort_custom(func(a: String, b: String) -> bool:
			return house.rooms[a].distance_to(player.global_position) < house.rooms[b].distance_to(player.global_position))
		_last_room = names[randi() % 3]
	else:
		_last_room = names[0]
	_wait = randf_range(0.8, 2.6)
	_go(house.rooms[_last_room])


func _on_noise(pos: Vector3, radius: float) -> void:
	if state == State.SCRIPT or state == State.CHASE or state == State.CHECK:
		return
	if global_position.distance_to(pos) < radius * (1.0 + aggression * 0.2):
		_switch(State.INVESTIGATE)
		_wait = 1.6
		_go(pos)


func _on_hid(s: HideSpot) -> void:
	# Kalau ia melihatmu masuk, sembunyi tidak menolong.
	if state == State.CHASE and _since_seen < 0.7:
		_begin_check(s, true)


func _begin_check(s: HideSpot, certain: bool) -> void:
	_spot = s
	_check_t = -1.0 if certain else 0.0
	_switch(State.CHECK)
	_go(s.outside)


func can_see() -> bool:
	if player.spot:
		return false
	var eye := global_position + Vector3.UP * 1.35
	var to := player.cam.global_position - eye
	var d := to.length()
	var reach := SIGHT if player.torch_on or house.power > 0.3 else 7.5
	if player.crouching and not player.torch_on:
		reach *= 0.6
	if state == State.CHASE:
		reach = 14.0
	if d > reach:
		return false
	var flat := Vector3(to.x, 0, to.z).normalized()
	var limit := -0.2 if state == State.CHASE else 0.42
	if d > 1.1 and (-global_basis.z).dot(flat) < limit:
		return false
	var space := get_world_3d().direct_space_state
	for y: float in [0.0, -0.45]:
		var q := PhysicsRayQueryParameters3D.create(eye, player.cam.global_position + Vector3.UP * y, 1 | 16)
		if space.intersect_ray(q).is_empty():
			return true
	return false


func _physics_process(delta: float) -> void:
	house.haunt = Vector3(global_position.x, 0, global_position.z) if visible else Vector3(0, -100, 0)
	if state == State.SCRIPT:
		return
	var sees := can_see()
	var dist := global_position.distance_to(player.global_position)
	if sees:
		_since_seen = 0.0
		_last_seen = player.global_position
		suspicion += delta * lerpf(3.2, 0.9, clampf(dist / SIGHT, 0, 1)) * (1.0 + aggression * 0.4)
	else:
		_since_seen += delta
		suspicion -= delta * 0.35
	suspicion = clampf(suspicion, 0.0, 1.0)
	if sees and suspicion >= 1.0 and state != State.CHASE:
		_switch(State.CHASE)
		Sfx.play("sting", -5)
	var speed := 0.0
	match state:
		State.PATROL:
			speed = 1.35 + aggression * 0.25
			if _arrived():
				speed = 0.0
				_wait -= delta
				if _wait <= 0.0:
					_after_arrival(0.22 + aggression * 0.28)
		State.INVESTIGATE:
			speed = 2.0 + aggression * 0.3
			if _arrived():
				speed = 0.0
				_wait -= delta
				if _wait <= 0.0:
					_after_arrival(0.35 + aggression * 0.35)
		State.CHASE:
			speed = 3.55 + aggression * 0.3
			if _since_seen < 0.6 and not player.spot:
				_last_seen = player.global_position
			if agent.target_position.distance_to(_last_seen) > 0.3:
				_go(_last_seen)
			if not player.spot and dist < 0.85 and (sees or dist < 0.5):
				caught.emit()
				return
			_lost = _lost + delta if _since_seen > 0.6 else 0.0
			if _lost > 0.4 and _arrived() or _lost > 7.0:
				_lost = 0.0
				suspicion = 0.3
				_after_arrival(0.55 + aggression * 0.25)
		State.CHECK:
			speed = 1.9 if _check_t >= 0.0 else 3.4
			if _arrived():
				speed = 0.0
				if _check_spot(delta):
					return
	model.pose = GuestModel.Pose.CHASE if state == State.CHASE else (GuestModel.Pose.SEARCH if state == State.CHECK and speed == 0.0 else GuestModel.Pose.WALK)
	_move(speed, delta)


func _arrived() -> bool:
	return Vector2(global_position.x - _goal.x, global_position.z - _goal.z).length() < 0.4


func _after_arrival(chance: float) -> void:
	if randf() < chance:
		var s := _pick_spot()
		if s:
			_begin_check(s, false)
			return
	_patrol()


## Tempat yang dekat dan sering dipakai lebih mungkin diperiksa.
func _pick_spot() -> HideSpot:
	var best: HideSpot = null
	var top := 0.0
	for h in house.hides:
		var d := h.outside.distance_to(global_position)
		if d > 6.0:
			continue
		var score := (1.0 + h.uses * (0.6 + aggression)) / (1.5 + d) * randf_range(0.5, 1.0)
		if score > top:
			top = score
			best = h
	return best


func _check_spot(delta: float) -> bool:
	var to := _spot.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 6.0))
	var inside := player.spot == _spot
	if _check_t < 0.0:
		if inside:
			caught.emit()
			return true
		_patrol()
		return false
	if _check_t == 0.0:
		Sfx.at("knock", _spot.global_position + Vector3.UP, -10, 1.25)
	_check_t += delta
	# Setelah jeda reaksi, napas yang terdengar berarti ketahuan.
	if inside and _check_t > 1.3 and not player.holding:
		caught.emit()
		return true
	if inside and aggression > 0 and _spot.uses >= 5 and _check_t > 2.5:
		caught.emit()
		return true
	if _check_t > 4.0:
		_patrol()
	return false


func _move(speed: float, delta: float) -> void:
	model.speed = speed
	if speed <= 0.0:
		return
	var before := global_position
	var next := agent.get_next_path_position()
	var to := next - global_position
	to.y = 0.0
	if to.length() > 0.02:
		var dir := to.normalized()
		global_position += dir * minf(speed * delta, to.length())
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-delta * 9.0))
	global_position.y = 0.0
	for d in house.doors:
		if not d.is_open and global_position.distance_to(d.global_position) < 1.05:
			d.set_open(true)
	_stuck = _stuck + delta if before.distance_to(global_position) < speed * delta * 0.1 else 0.0
	if _stuck > 1.5:
		_stuck = 0.0
		_patrol()
	_step += speed * delta
	if _step > 0.62:
		_step = 0.0
		Sfx.at("gstep", global_position, -9.0 if state == State.CHASE else -15.0, randf_range(0.9, 1.1))
