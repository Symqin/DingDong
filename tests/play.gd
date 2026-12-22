extends Node
# Uji main tanpa layar: godot --headless --path . res://tests/play.tscn -- <nav|patrol|hide|exit|edit|good|secret|bad>
var m: Main
var bad := 0
var got := ""

func ok(c: bool, s: String) -> void:
	print(("  ok   " if c else "  GAGAL ") + s)
	if not c:
		bad += 1

func sec(t: float) -> void:
	await get_tree().create_timer(t, false).timeout

func until(f: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if f.call():
			return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return f.call()

func _ready() -> void:
	var mode: String = OS.get_cmdline_user_args()[0]
	get_tree().root.set_meta("testing", true)
	Game.checkpoint = 0
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 40
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.ended.connect(func(id: String) -> void: got = id)
	await until(func() -> bool: return NavigationServer3D.map_get_iteration_id(m.get_world_3d().navigation_map) > 1 and path(m.house.rooms["Dapur"], m.house.rooms["Kamar anak"]) < 0.4, 10)
	await call("_" + mode)
	print(mode, ": ", "LULUS" if bad == 0 else "%d GAGAL" % bad)
	get_tree().quit(bad)

func path(a: Vector3, b: Vector3) -> float:
	var map := m.get_world_3d().navigation_map
	var p := NavigationServer3D.map_get_path(map, a, b, true)
	if p.is_empty():
		return 99.0
	var e := p[p.size() - 1]
	return Vector2(e.x - b.x, e.z - b.z).length()

# Bisakah pemain berdiri di suatu titik dan membidik sasaran?
func reach(t: Touch) -> bool:
	var map := m.get_world_3d().navigation_map
	var space := m.get_world_3d().direct_space_state
	var c := t.global_position
	for r: float in [0.5, 0.7, 0.9, 1.1, 1.3]:
		for k in 24:
			var p := c + Vector3(cos(k * TAU / 24), 0, sin(k * TAU / 24)) * r
			var q := NavigationServer3D.map_get_closest_point(map, Vector3(p.x, 0.1, p.z))
			if q.y > 0.3 or path(m.house.rooms["Lorong tengah"], q) > 0.4:
				continue
			var eye := Vector3(q.x, Player.EYE, q.z)
			var to := eye + (c - eye).normalized() * 1.9
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1 | 8 | 16))
			if h and h.collider == t:
				return true
	return false

func _nav() -> void:
	for r: String in m.house.rooms:
		ok(path(m.house.rooms["Lorong tengah"], m.house.rooms[r]) < 0.4, "jalur ke " + r)
	for h in m.house.hides:
		ok(path(m.house.rooms["Lorong tengah"], h.outside) < 0.4, "jalur ke %s %.1v" % [h.label, h.outside])
	m.house.set_tv(true)
	for t in m.house.find_children("*", "Touch", true, false):
		t.enabled = true
		ok(reach(t), "terjangkau: '%s' %.1v" % [t.prompt, t.global_position])
	var n := 0
	for p: Vector3 in m.house.fuse_spots + m.house.battery_spots + [Vector3(11.7, 0.76, 0.45), Vector3(1.75, 0.47, 9.25)]:
		var t := m._item(Main.FUSE, p + Vector3(0, 0.02, 0), Callable())
		await get_tree().physics_frame
		await get_tree().physics_frame
		ok(reach(t), "benda %d terjangkau %.2v" % [n, p])
		t.free()
		n += 1

func begin(act: int) -> void:
	m.start(act)
	await sec(0.3)

func spawn_guest(pos: Vector3, yaw: float) -> void:
	m.guest.wake(pos)
	m.guest.rotation.y = yaw

func _patrol() -> void:
	await begin(2)
	await until(func() -> bool: return m.guest.state != Guest.State.SCRIPT, 20)
	ok(m.guest.state == Guest.State.PATROL, "Tamu mulai patroli")
	# Patroli lama tanpa tersangkut; pemain sembunyi di lemari kamar anak dan menahan diri dari dunia.
	m.player.global_position = Vector3(40, 0, 40)
	m.player.set_physics_process(false)
	var seen := {}
	var still := 0.0
	var worst := 0.0
	var last := m.guest.global_position
	var checks := 0
	var was := m.guest.state
	for i in 60 * 150:
		await get_tree().physics_frame
		var g := m.guest
		for r: String in m.house.rooms:
			if g.global_position.distance_to(m.house.rooms[r]) < 0.8:
				seen[r] = true
		still = still + get_physics_process_delta_time() if g.global_position.distance_to(last) < 0.0005 else 0.0
		worst = maxf(worst, still)
		last = g.global_position
		if g.state == Guest.State.CHECK and was != Guest.State.CHECK:
			checks += 1
		was = g.state
	print("  150 dtk patroli: %d ruangan, diam terlama %.1f dtk, %d kali memeriksa" % [seen.size(), worst, checks])
	ok(seen.size() >= 6, "menjelajahi banyak ruangan")
	ok(worst < 6.0, "tidak pernah macet")
	ok(checks > 0, "memeriksa tempat sembunyi")

func _hide() -> void:
	# Tahan napas menyelamatkan; bernapas tidak.
	await begin(2)
	await until(func() -> bool: return m.guest.state != Guest.State.SCRIPT, 20)
	var h := m.house.hides[2]
	m.guest.sleep()
	m.player.global_position = h.outside
	m.player.enter(h)
	await sec(0.6)
	spawn_guest(h.outside + Vector3(-1.2, 0, 0.6), 0)
	m.guest._begin_check(h, false)
	Input.action_press("breath")
	await until(func() -> bool: return m.guest.state != Guest.State.CHECK or m.over, 12)
	Input.action_release("breath")
	ok(not m.over and m.guest.state == Guest.State.PATROL, "menahan napas: tidak ketahuan")
	m.guest._begin_check(h, false)
	await until(func() -> bool: return m.over, 12)
	ok(m.over, "bernapas saat diperiksa: ketahuan")
	await until(func() -> bool: return got != "", 10)
	ok(got == "bad", "akhir buruk tampil")

func _bad() -> void:
	await begin(2)
	await until(func() -> bool: return m.guest.state != Guest.State.SCRIPT, 20)
	m.guest.sleep()
	# Kehilangan jejak: dikejar, lalu pemain menghilang ke ruangan lain.
	m.player.global_position = Vector3(3, 0.05, 6)
	spawn_guest(Vector3(8, 0, 6), PI / 2)
	ok(await until(func() -> bool:
		if m.guest.state != Guest.State.CHASE:
			m.guest.rotation.y = PI / 2
		return m.guest.state == Guest.State.CHASE, 5), "melihat pemain di lorong dan mengejar")
	m.player.global_position = Vector3(13.2, 0.05, 3.6)
	m.guest._since_seen = 1.0
	ok(await until(func() -> bool: return m.guest.state != Guest.State.CHASE, 15), "kehilangan jejak")
	ok(not m.over, "belum tertangkap")
	m.guest.sleep()
	m.player.global_position = Vector3(3, 0.05, 6)
	spawn_guest(Vector3(8, 0, 6), PI / 2)
	ok(await until(func() -> bool: return got != "", 20), "mengejar sampai menangkap")
	ok(got == "bad", "akhir buruk")

func _good() -> void:
	await begin(1)
	await sec(2)
	m.house.front_touch.use_alt(m.player)
	ok(not m.over, "pintu tidak bisa dibuka sebelum bel")
	m.house.back_touch.use(m.player)
	ok(not m.over, "pintu belakang terkunci")
	m.torch_node.use(m.player)
	m.house.tv_touch.use(m.player)
	await until(func() -> bool: return m._bell_rung, 10)
	await sec(3)
	m.house.front_touch.use(m.player)
	ok(await until(func() -> bool: return m.act == 2, 30), "intip, listrik padam, masuk babak dua")
	ok(m.fuse_nodes.size() == 3, "tiga sekring")
	for f in m.fuse_nodes.duplicate():
		f.use(m.player)
		f.use(m.player)
	ok(m.fuses == 3, "sekring terkumpul 3 (dapat %d)" % m.fuses)
	m.house.fuse_touch.use(m.player)
	ok(m.act == 3, "listrik pulih, babak tiga")
	await sec(2)
	ok(m.house.power > 0.2, "lampu redup menyala")
	m.key_node.use(m.player)
	ok(m.has_key, "kunci didapat")
	m.house.back_touch.use(m.player)
	ok(await until(func() -> bool: return got != "", 15), "layar akhir")
	ok(got == "good", "akhir baik")
	await sec(8)
	ok(m.guest.state == Guest.State.SCRIPT, "Tamu tidak bangun setelah tamat")

func _secret() -> void:
	await begin(1)
	await sec(1)
	m.house.tv_touch.use(m.player)
	await until(func() -> bool: return m._bell_rung, 10)
	await sec(3)
	m.house.front_touch.use_alt(m.player)
	ok(await until(func() -> bool: return got != "", 30), "layar akhir")
	ok(got == "secret", "akhir rahasia")

# Masuk dan keluar dari setiap tempat sembunyi seperti pemain, lalu coba berjalan.
func _exit() -> void:
	await begin(2)
	m.guest.process_mode = Node.PROCESS_MODE_DISABLED
	for h in m.house.hides:
		var p := m.player
		var n := "%s %.1v" % [h.label, h.outside]
		p.global_position = h.outside + Vector3.UP * 0.05
		await sec(0.3)
		p.enter(h)
		await sec(0.8)
		p.interact()
		await sec(1.5)
		ok(absf(p.global_position.y) < 0.1 and p.is_on_floor(), "berdiri di lantai: %s (y=%.2f)" % [n, p.global_position.y])
		# Keluar terburu-buru saat kamera masih bergeser masuk.
		p.enter(h)
		await sec(0.1)
		p.interact()
		await sec(1.5)
		ok(absf(p.global_position.y) < 0.1 and p.is_on_floor(), "keluar cepat: %s (y=%.2f)" % [n, p.global_position.y])
		var far := 0.0
		for a: String in ["forward", "back", "left", "right"]:
			var from := p.global_position
			Input.action_press(a)
			await sec(0.5)
			Input.action_release(a)
			await sec(0.3)
			far = maxf(far, from.distance_to(p.global_position))
		ok(far > 0.5 and absf(p.global_position.y) < 0.1, "bisa berjalan lagi: %s (%.1f m)" % [n, far])

# Menambah perabot ke scene rumah tanpa kode: lemari baru harus dikenali dan dihindari Tamu.
func _edit() -> void:
	var before := m.house.hides.size()
	var h: House = load("res://scenes/house.tscn").instantiate()
	var w: Node3D = load("res://scenes/props/lemari.tscn").instantiate()
	w.position = Vector3(8, 0, 9.3)
	h.get_node("Navigasi/Ruang keluarga").add_child(w)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.house.free()
	add_child(h)
	await sec(1.5)
	ok(h.hides.size() == before + 1, "lemari baru dikenali sebagai tempat sembunyi")
	var q := NavigationServer3D.map_get_closest_point(h.get_world_3d().navigation_map, Vector3(8, 0.1, 9.3))
	ok(Vector2(q.x - 8.0, q.z - 9.3).length() > 0.3, "jalur Tamu memutari lemari baru")
	ok(h.find_children("*", "BevelBox", true, false).size() > 300, "bentuk rumah ada di scene")
	for n: String in Sfx.LOOPS:
		ok(Sfx.bank[n].loop_mode == AudioStreamWAV.LOOP_FORWARD, "suara berulang: " + n)
