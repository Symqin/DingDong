extends Node
# Potret antarmuka: godot --path . res://tests/ui_shot.tscn -- <folder> [id|en]   (menekan tombolnya sungguhan)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.set_meta("testing", true)
	if OS.get_cmdline_user_args().size() > 1:
		Game.language = OS.get_cmdline_user_args()[1]
		TranslationServer.set_locale(Game.language)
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
	m.fitted = 1
	m.fuses = 1
	m._refresh()
	m.hud.say("Sekringnya putus. Tiga sekring cadangan ada di rumah ini, kotaknya di gudang.")
	await snap("main", 0.3)
	m.hud.set_paused(true)
	await snap("jeda", 0.3)
	m.hud.get_node("%TombolTanyaJeda").pressed.emit()
	await get_tree().process_frame
	esc()
	await get_tree().create_timer(0.2).timeout
	print("jeda lagi: ", m.hud.get_node("%Jeda").visible and get_tree().paused)
	m.hud.set_paused(false)
	for e: Array in [["ketemu", "KETEMU", tr("Kamu kalah petak umpet.") + "\n" + tr("Tahan napas dengan Spasi saat dia memeriksa tempatmu."), tr("Coba lagi dari babak %d") % 2],
			["lolos", "JAM TIGA", "Kamu lolos. Ibu menemukanmu di ujung gang, basah kuyup.\nDi rumah, bel pintu masih berbunyi.", "Main lagi"]]:
		m.hud.show_end(e[1], e[2], e[3])
		await snap(e[0], 0.3)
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
