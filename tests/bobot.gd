extends Node
# Cari bagian terberat: waktu GPU/CPU per frame saat tiap bagian dimatikan (jalur HP).
# godot --path . --rendering-method mobile --resolution 2400x1080 res://tests/bobot.tscn
var m: Main

func _ready() -> void:
	get_tree().root.set_meta("testing", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	Game.high_quality = false
	m.get_node("%Grafis").apply()
	get_viewport().scaling_3d_scale = 0.6
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	m.start(1)
	m.player.has_torch = true
	m.player.control = false
	for g: MeshInstance3D in m.guest.find_children("*", "MeshInstance3D", true, false):
		var t := 0
		for i in g.mesh.get_surface_count(): t += g.mesh.surface_get_array_index_len(i) / 3
		print("GPU Tamu ", g.name, " segitiga ", t, " permukaan ", g.mesh.get_surface_count())
	var lights := m.find_children("*", "Light3D", true, false)
	for scene: Array in [["lampu nyala", 1.0, Vector3(5, 0.05, 10.4), 65.0], ["gelap+Tamu", 0.0, Vector3(5.6, 0.05, 6), -90.0]]:
		m.house.power = scene[1]
		m.house.set_candles(scene[1] == 0.0)
		m.player.set_torch(true)
		m.guest.visible = true
		m.guest.position = Vector3(8.4, 0, 6)
		m.player.global_position = scene[2]
		m.player.face(deg_to_rad(scene[3]))
		await get_tree().create_timer(1.0).timeout
		await measure(scene[0] + " | apa adanya")
		var sh := lights.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
		await without(scene[0] + " | tanpa bayangan apa pun", sh, "shadow_enabled", false)
		await without(scene[0] + " | tanpa bayangan bulan", sh.filter(func(l: Light3D) -> bool: return l is DirectionalLight3D), "shadow_enabled", false)
		await without(scene[0] + " | tanpa bayangan senter", [m.player.get_node("Senter")], "shadow_enabled", false)
		await without(scene[0] + " | tanpa bayangan lampu titik", sh.filter(func(l: Light3D) -> bool: return l is OmniLight3D), "shadow_enabled", false)
		await without(scene[0] + " | bayangan lampu tajam", sh, "light_size", 0.0)
		var gm := m.guest.find_children("*", "MeshInstance3D", true, false)
		await without(scene[0] + " | Tamu tak berbayangan", gm, "cast_shadow", 0)
		await without(scene[0] + " | tanpa Tamu", [m.guest], "visible", false)
		await without(scene[0] + " | tanpa hujan", m.find_children("Hujan*", "GPUParticles3D", true, false), "visible", false)
		await without(scene[0] + " | tanpa efek layar", [m.hud.get_node("%EfekLayar")], "visible", false)
		await without(scene[0] + " | tanpa glow", [m.env], "glow_enabled", false)
		var geo := m.house.find_children("*", "MeshInstance3D", true, false).filter(func(g: MeshInstance3D) -> bool: return not g.material_override is StandardMaterial3D)
		await without(scene[0] + " | bahan rumah polos", geo, "material_override", StandardMaterial3D.new())
		await without(scene[0] + " | resolusi setengah", [get_viewport()], "scaling_3d_scale", 0.3)
	get_tree().quit()

func without(n: String, list: Array, prop: String, v: Variant) -> void:
	var old := list.map(func(o: Object) -> Variant: return o.get(prop))
	for o: Object in list: o.set(prop, v)
	await measure(n)
	for k in list.size(): list[k].set(prop, old[k])

func measure(n: String) -> void:
	await get_tree().create_timer(0.3).timeout
	var v := get_viewport().get_viewport_rid()
	var g := []
	var c := []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1000:
		await get_tree().process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(v))
	g.sort(); c.sort()
	var I := RenderingServer
	print("%-42s GPU %.2f ms  CPU %.2f ms  %4d FPS  gambar %d + bayangan %d  segitiga %dk" % [n, g[g.size() / 2], c[c.size() / 2], g.size(),
		I.viewport_get_render_info(v, I.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, I.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		I.viewport_get_render_info(v, I.VIEWPORT_RENDER_INFO_TYPE_SHADOW, I.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		(I.viewport_get_render_info(v, I.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, I.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) + I.viewport_get_render_info(v, I.VIEWPORT_RENDER_INFO_TYPE_SHADOW, I.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)) / 1000])
