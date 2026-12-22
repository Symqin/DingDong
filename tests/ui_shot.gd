extends Node
# Potret antarmuka: godot --path . res://tests/ui_shot.tscn -- <folder>   (menekan tombolnya sungguhan)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.set_meta("testing", true)
	var m: Main = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await snap("menu", 3.0)
	m.hud.get_node("%TombolTanya").pressed.emit()
	await snap("cara", 0.4)
	assert(m.hud.get_node("%CaraMain").visible)
	esc()
	await snap("kembali", 0.3)
	print("menu lagi: ", m.hud.get_node("%MenuUtama").visible and not m.hud.get_node("%CaraMain").visible)
	m.hud.get_node("%TombolPengaturan").pressed.emit()
	await snap("pengaturan", 0.3)
	m.start(2)
	m.player.set_torch(true)
	await get_tree().create_timer(2.0).timeout
	m.player.stamina = 0.5
	m.hud.items("Sekring terpasang 1/3   ·   di tangan: 1")
	await snap("main", 0.3)
	m.hud.set_paused(true)
	await snap("jeda", 0.3)
	m.hud.get_node("%TombolTanyaJeda").pressed.emit()
	await get_tree().process_frame
	esc()
	await get_tree().create_timer(0.2).timeout
	print("jeda lagi: ", m.hud.get_node("%Jeda").visible and get_tree().paused)
	m.hud.set_paused(false)
	m.hud.show_end("KETEMU", "Kamu kalah petak umpet.\nTahan napas dengan Spasi saat dia memeriksa tempatmu.", "Coba lagi dari babak 2")
	await snap("akhir", 0.3)
	get_tree().quit()

func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)

func snap(n: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [OS.get_cmdline_user_args()[0], n])
