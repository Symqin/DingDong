extends Node
# Ukur FPS tanpa vsync pada 1080p: godot --path . --resolution 1920x1080 res://tests/perf.tscn
func _ready() -> void:
	get_tree().root.set_meta("testing", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var m: Main = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	print("ukuran render ", get_viewport().get_texture().get_size())
	for q: bool in [true, false]:
		Game.high_quality = q
		m.get_node("%Grafis").apply()
		if q:
			m.start(1)
			m.player.has_torch = true
		m.player.control = false
		for v: Array in [["lampu nyala, lorong", 1.0, Vector3(1, 0.05, 6), -90.0], ["lampu nyala, ruang tamu", 1.0, Vector3(5, 0.05, 10.4), 65.0], ["gelap + senter + Tamu", 0.0, Vector3(5.6, 0.05, 6), -90.0]]:
			m.house.power = v[1]
			m.house.set_candles(v[1] == 0.0)
			m.player.set_torch(true)
			m.guest.visible = true
			m.guest.position = Vector3(8.4, 0, 6)
			m.player.global_position = v[2]
			m.player.face(deg_to_rad(v[3]))
			await get_tree().create_timer(1.2).timeout
			var ts := []
			var t0 := Time.get_ticks_usec()
			while Time.get_ticks_usec() - t0 < 3000000:
				var a := Time.get_ticks_usec()
				await get_tree().process_frame
				ts.append(Time.get_ticks_usec() - a)
			ts.sort()
			print("%s | %s: rata-rata %.0f FPS, 1%% terburuk %.0f FPS" % ["Tinggi" if q else "Rendah", v[0], ts.size() / 3.0, 1e6 / ts[int(ts.size() * 0.99)]])
	get_tree().quit()
