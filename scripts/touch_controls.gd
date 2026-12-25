class_name TouchControls
extends Control
## Kendali layar sentuh: stik di kiri, geser untuk melihat di kanan, dan tombol-tombol.
## Tampilannya ada di scenes/ui/kontrol_sentuh.tscn. Hanya aktif kalau Game.touch.

const MOVES := [&"left", &"right", &"forward", &"back"]

## Kecepatan melihat dibanding mouse.
@export var look_speed := 1.7
## Dorong stik sejauh ini (kali jari-jari) untuk lari.
@export var run_at := 1.35

var _owner := {}   # nomor jari -> "stik", "lihat", atau TouchButton
var _origin := Vector2.ZERO
@onready var _home := [%Stik.offset_left, %Stik.offset_top, %Stik.offset_right, %Stik.offset_bottom]
@onready var _buttons: Array[Node] = find_children("*", "TouchButton", true, false)


func _ready() -> void:
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			reset())


## Dipanggil HUD tiap frame.
func track(p: Player) -> void:
	visible = p.control
	%Pakai.visible = p.spot != null or (p.target != null and p.target.enabled and p.target.prompt != "")
	%Pakai.get_node("Nama").text = tr("Keluar", "sembunyi") if p.spot else "Pakai"
	%Kedua.visible = p.spot == null and p.target != null and p.target.enabled and p.target.alt_prompt != ""
	%Napas.visible = p.spot != null
	%Senter.visible = p.has_torch and p.spot == null
	%Jongkok.visible = p.spot == null
	for b: TouchButton in _buttons:
		if b.held and not b.visible:
			b.send(false)


func reset() -> void:
	_owner.clear()
	for b: TouchButton in _buttons:
		b.send(false)
	_stick(Vector2.ZERO)
	_stick_home()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var who: Variant = _owner.get(e.index)
		if who is String and who == "stik":
			_stick((e.position - _origin) / (%Stik.size.x * 0.5))
		elif who is String and who == "lihat":
			(get_tree().get_first_node_in_group("pemain") as Player).look(e.relative * look_speed)
		get_viewport().set_input_as_handled()


func _down(i: int, p: Vector2) -> void:
	for b: TouchButton in _buttons:
		if b.hit(p):
			_owner[i] = b
			b.press()
			return
	if p.x < size.x * 0.42 and not _owner.values().has("stik"):
		_owner[i] = "stik"
		_origin = p
		%Stik.global_position = p - %Stik.size * 0.5
		_stick(Vector2.ZERO)
	else:
		_owner[i] = "lihat"


func _up(i: int) -> void:
	var who: Variant = _owner.get(i)
	_owner.erase(i)
	if who is TouchButton:
		who.release()
	elif who is String and who == "stik":
		_stick(Vector2.ZERO)
		_stick_home()


func _stick_home() -> void:
	%Stik.offset_left = _home[0]
	%Stik.offset_top = _home[1]
	%Stik.offset_right = _home[2]
	%Stik.offset_bottom = _home[3]


func _stick(v: Vector2) -> void:
	var running := v.length() > run_at
	%Kenop.position = %Stik.size * 0.5 + v.limit_length(1.0) * %Stik.size.x * 0.5 - %Kenop.size * 0.5
	%Stik.self_modulate = Color(1.0, 0.25, 0.2) if running else Color(0.85, 0.75, 0.62, 0.55)
	v = v.limit_length(1.0)
	var power := [maxf(-v.x, 0.0), maxf(v.x, 0.0), maxf(-v.y, 0.0), maxf(v.y, 0.0)]
	for k in 4:
		if power[k] > 0.01:
			Input.action_press(MOVES[k], power[k])
		else:
			Input.action_release(MOVES[k])
	if running:
		Input.action_press("run")
	else:
		Input.action_release("run")
