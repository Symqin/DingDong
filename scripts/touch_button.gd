class_name TouchButton
extends TextureRect
## Satu tombol sentuh. Atur `action` di Inspector; letak dan ukurannya diatur di scene.

@export var action := &""
## Sekali sentuh menyala, sentuh lagi mati (untuk jongkok).
@export var toggle := false

var held := false


func hit(p: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().get_center().distance_to(p) < size.x * 0.56


func press() -> void:
	send(not held if toggle else true)


func release() -> void:
	if not toggle:
		send(false)


func send(v: bool) -> void:
	if held == v:
		return
	held = v
	self_modulate = Color(1.0, 0.25, 0.2) if v else Color(0.85, 0.75, 0.62, 0.8)
	var e := InputEventAction.new()
	e.action = action
	e.pressed = v
	Input.parse_input_event(e)
