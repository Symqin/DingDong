extends Node
# Uji kendali sentuh dengan sentuhan tiruan:
# godot --path . --rendering-method mobile --resolution 1600x720 res://tests/touch_test.tscn -- --sentuh <folder gambar>
var m: Main
var bad := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.set_meta("testing", true)
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await snap("menu", 3.0)
	await tap(node("TombolTanya"))
	check("tombol ? membuka cara main", node("CaraMain").visible)
	await snap("cara", 0.3)
	m.hud._go_back()
	check("Kembali menutup cara main", node("MenuUtama").visible)
	await tap(node("TombolPengaturan"))
	await snap("pengaturan", 0.3)
	m.hud._go_back()
	m.start(2)
	var p := m.player
	await wait(2.2)
	m.guest.sleep()
	p.control = true
	await wait(0.3)
	check("kendali tampil", node("KontrolSentuh").is_visible_in_tree())
	# Jempol kiri jalan, jempol kanan melihat, bersamaan
	p.global_position = Vector3(2, 0.05, 6)
	p.face(deg_to_rad(-90))
	await wait(0.2)
	var a := p.global_position
	var yaw := p._yaw
	touch(0, Vector2(300, 700), true)
	drag(0, Vector2(300, 590), Vector2(0, -110))
	await wait(0.8)
	var walk := Vector2(p.velocity.x, p.velocity.z).length()
	check("stik menjalankan pemain (%.1f m/dtk)" % walk, walk > 1.0 and walk < 2.6 and p.global_position.x > a.x + 0.5)
	touch(1, Vector2(1100, 400), true)
	drag(1, Vector2(1000, 400), Vector2(-100, 0))
	await wait(0.1)
	check("geser kanan memutar pandangan sambil jalan", p._yaw > yaw + 0.1 and p.velocity.length() > 1.0)
	drag(1, Vector2(1100, 400), Vector2(100, 0))
	drag(0, Vector2(300, 480), Vector2(0, -110))
	await wait(0.6)
	check("dorong jauh = lari", Vector2(p.velocity.x, p.velocity.z).length() > 3.5)
	await snap("lari", 0.0)
	touch(0, Vector2(300, 480), false)
	touch(1, Vector2(1100, 400), false)
	await wait(0.5)
	check("lepas = berhenti", p.velocity.length() < 0.3)
	var on := p.torch_on
	await tap(node("Senter"))
	check("tombol senter", p.torch_on != on)
	await tap(node("Jongkok"))
	await wait(0.2)
	check("jongkok menyala", p.crouching)
	await tap(node("Jongkok"))
	await wait(0.2)
	check("jongkok mati", not p.crouching)
	# Ambil sekring
	m.fuse_nodes[0].global_position = m.house.fuse_spots[0] + Vector3(0, 0.02, 0)
	p.set_torch(true)
	p.global_position = Vector3(4.9, 0.05, 10.6)
	await wait(0.2)
	var d := m.fuse_nodes[0].global_position - p.cam.global_position
	p.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await snap("sekring", 0.6)
	await tap(node("Pakai"))
	check("tombol pakai mengambil sekring", m.fuses == 1)
	# Sembunyi dan tahan napas
	p.enter(m.house.hides[0])
	await wait(0.8)
	var c := center(node("Napas"))
	touch(3, c, true)
	await wait(0.4)
	check("tahan napas selama ditekan", p.holding)
	await snap("sembunyi", 0.0)
	touch(3, c, false)
	await wait(0.2)
	check("napas dilepas", not p.holding)
	await tap(node("Pakai"))
	await wait(0.6)
	check("keluar dari persembunyian", p.spot == null)
	await tap(node("JedaSentuh"))
	check("tombol jeda", get_tree().paused and node("Jeda").visible)
	await snap("jeda", 0.2)
	await tap(node("TombolLanjut"))
	check("lanjut", not get_tree().paused)
	print("SENTUH ", "LULUS" if bad == 0 else "GAGAL %d" % bad)
	get_tree().quit()

func node(n: String) -> Control:
	var x := m.hud.get_node_or_null("%" + n)
	return x if x else m.hud.get_node("%KontrolSentuh").get_node("%" + n)

func check(what: String, ok: bool) -> void:
	bad += 0 if ok else 1
	print("ok   " if ok else "GAGAL ", what)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func tap(c: Control) -> void:
	var p := center(c)
	touch(5, p, true)
	await wait(0.08)
	touch(5, p, false)
	await wait(0.12)

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	# Di HP sungguhan, jari pertama juga menjadi klik mouse untuk tombol menu.
	if i == 5:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.position = e.position
		b.global_position = e.position
		b.pressed = down
		b.device = InputEvent.DEVICE_ID_EMULATION
		Input.parse_input_event(b)

func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * p
	e.relative = get_tree().root.get_final_transform().basis_xform(rel)
	Input.parse_input_event(e)

func snap(n: String, s: float) -> void:
	await wait(s)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hp_%s.png" % [OS.get_cmdline_user_args()[1], n])
