class_name Touch
extends StaticBody3D
## Area yang bisa dipakai pemain (E, dan opsional F). Pasang di layer 4 (nilai 8).

@export var prompt := ""
@export var alt_prompt := ""
@export var enabled := true
## Isi kalau benda ini adalah tempat sembunyi.
@export var hide_spot: HideSpot

var on_use := Callable()
var on_alt := Callable()


func text() -> String:
	if not enabled:
		return ""
	if Game.touch:
		return tr(prompt) + ("  /  " + tr(alt_prompt) if alt_prompt != "" else "")
	var s := "[E] " + tr(prompt) if prompt != "" else ""
	if alt_prompt != "":
		s += "    [F] " + tr(alt_prompt)
	return s


func use(_p: Player) -> void:
	if enabled and on_use.is_valid():
		on_use.call()


func use_alt(_p: Player) -> void:
	if enabled and alt_prompt != "" and on_alt.is_valid():
		on_alt.call()
