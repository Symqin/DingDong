extends Node
## Status global: pengaturan, titik simpan, dan sinyal suara yang bisa didengar Tamu.

signal noise_made(pos: Vector3, radius: float)
signal settings_changed

const SAVE := "user://settings.cfg"
## Teks di scene dan skrip berbahasa Indonesia; bahasa lain ada di translations/<kode>.po.
const LANGUAGES := {id = "Indonesia", en = "English"}

var checkpoint := 0
var sensitivity := 1.0
var volume := 0.8
var high_quality := true
var fullscreen := false
var language := "id" if OS.get_locale_language() in ["id", "ms", "jv", "su"] else "en"
## Layar sentuh: otomatis di HP, atau di komputer lewat `-- --sentuh` untuk mencoba.
var touch := OS.has_feature("mobile") or "--sentuh" in OS.get_cmdline_user_args()


func _enter_tree() -> void:
	var keys := {
		forward = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT],
		run = [KEY_SHIFT], crouch = [KEY_CTRL, KEY_C], use = [KEY_E], alt = [KEY_F], torch = [KEY_Q], breath = [KEY_SPACE], pause = [KEY_ESCAPE]}
	for k: String in keys:
		InputMap.add_action(k)
		for code: Key in keys[k]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(k, e)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("breath", click)
	for b in ["Fx", "Music"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.55
	rv.damping = 0.6
	rv.wet = 0.22
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Fx"), rv)
	if OS.has_feature("mobile"):
		high_quality = false
		Engine.max_fps = 60
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		sensitivity = c.get_value("s", "sensitivity", 1.0)
		volume = c.get_value("s", "volume", 0.8)
		high_quality = c.get_value("s", "high_quality", high_quality)
		fullscreen = c.get_value("s", "fullscreen", false)
		# Pengaturan dari versi lama belum punya bahasa: tetap Indonesia seperti sebelumnya.
		language = c.get_value("s", "language", "id")
	if language not in LANGUAGES:
		language = "en"
	TranslationServer.set_locale(language)


func _ready() -> void:
	apply_settings()


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless" and not OS.has_feature("mobile"):
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		if fullscreen != (now == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)
	settings_changed.emit()


func next_language() -> void:
	var all := LANGUAGES.keys()
	language = all[(all.find(language) + 1) % all.size()]
	TranslationServer.set_locale(language)
	save_settings()


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if touch else Input.MOUSE_MODE_CAPTURED


func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("s", "sensitivity", sensitivity)
	c.set_value("s", "volume", volume)
	c.set_value("s", "high_quality", high_quality)
	c.set_value("s", "fullscreen", fullscreen)
	c.set_value("s", "language", language)
	c.save(SAVE)


func make_noise(pos: Vector3, radius: float) -> void:
	noise_made.emit(pos, radius)
