class_name Bake
extends Node
## PEMBUAT AWAL. Sudah dijalankan sekali; sekarang sumber kebenarannya adalah scenes/.
## Menjalankan ulang akan menimpa suntingan di editor, jadi ditolak kecuali diberi --timpa:
##   godot --path . res://tools/bake.tscn -- audio --timpa    (audio/*.wav)
##   godot --path . res://tools/bake.tscn -- scenes --timpa   (scenes, meshes, materials)
##   godot --path . res://tools/bake.tscn -- tamu --timpa     (hanya bentuk Tamu)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var what := a[0] if a.size() > 0 else ""
	var target := "res://audio/bell.wav" if what == "audio" else "res://scenes/house.tscn"
	if what not in ["audio", "scenes", "tamu"]:
		push_error("Pakai: -- audio, -- scenes, atau -- tamu")
	elif FileAccess.file_exists(target) and "--timpa" not in a:
		push_error("%s sudah ada. Tambahkan --timpa kalau memang mau menimpa suntinganmu." % target)
	elif what == "audio":
		BakeAudio.new().run()
	elif what == "tamu":
		Mats.reuse = true
		_guest_model()
	else:
		_scenes()
	print("bake selesai: ", what)
	get_tree().quit()


static func own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		if c.scene_file_path == "":
			own(c, root)


static func save(root: Node, path: String) -> void:
	own(root, root)
	var p := PackedScene.new()
	var e := p.pack(root)
	if e == OK:
		e = ResourceSaver.save(p, path)
	if e != OK:
		push_error("gagal menyimpan %s: %s" % [path, error_string(e)])
	root.free()


static func speaker(title: String, sound: String, db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = title
	p.stream = load("res://audio/%s.wav" % sound)
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = 26.0
	p.attenuation_filter_cutoff_hz = 3500
	p.bus = "Fx"
	return p


func _put(parent: Node, child: Node, title: String) -> Node:
	child.name = title
	parent.add_child(child, true)
	return child


func _inst(parent: Node, path: String, title: String) -> Node:
	return _put(parent, load(path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), title)


func _scenes() -> void:
	var house := Node3D.new()
	house.name = "House"
	house.set_script(load("res://scripts/house.gd"))
	BakeHouse.new().make(house)
	save(house, "res://scenes/house.tscn")
	_guest()
	_player()
	_items()
	BakeHud.new().make()
	_main()


func _guest_model() -> void:
	Geo.scope = "tamu"
	var g := BakeGuest.new()
	g.name = "GuestModel"
	g.build()
	g.set_script(load("res://scripts/guest_model.gd"))
	save(g, "res://scenes/characters/guest_model.tscn")


func _guest() -> void:
	_guest_model()
	var r := Node3D.new()
	r.name = "Guest"
	r.set_script(load("res://scripts/guest.gd"))
	_inst(r, "res://scenes/characters/guest_model.tscn", "Model")
	var ag := NavigationAgent3D.new()
	ag.path_desired_distance = 0.25
	ag.target_desired_distance = 0.35
	ag.radius = 0.3
	_put(r, ag, "Navigasi")
	var hum := speaker("Senandung", "hum", -6.0, 3.2)
	hum.position.y = 1.3
	r.add_child(hum)
	save(r, "res://scenes/characters/guest.tscn")


func _cookie() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var r := Vector2(x - 127.5, y - 127.5).length() / 127.5
			var v := 0.30 * smoothstep(1.0, 0.82, r) + 0.62 * smoothstep(0.55, 0.0, r) + 0.14 * exp(-pow((r - 0.56) / 0.05, 2.0)) - 0.06 * exp(-pow((r - 0.35) / 0.04, 2.0))
			img.set_pixel(x, y, Color(v, v * 0.985, v * 0.95))
	img.generate_mipmaps()
	return Mats._keep("pola_senter", ImageTexture.create_from_image(img), "textures", "res")


func _player() -> void:
	var p := CharacterBody3D.new()
	p.name = "Player"
	p.collision_layer = 2
	p.collision_mask = 1 | 16
	p.set_script(load("res://scripts/player.gd"))
	var sh := CollisionShape3D.new()
	sh.shape = CapsuleShape3D.new()
	sh.shape.radius = 0.24
	sh.shape.height = 1.4
	sh.position.y = 0.72
	_put(p, sh, "Badan")
	var cam := Camera3D.new()
	cam.fov = 72
	cam.near = 0.03
	cam.position.y = 1.28
	_put(p, cam, "Kamera")
	var ray := RayCast3D.new()
	ray.target_position = Vector3(0, 0, -1.9)
	ray.collision_mask = 1 | 8 | 16
	_put(cam, ray, "Bidik")
	var t := SpotLight3D.new()
	t.top_level = true
	t.light_color = Color(1.0, 0.88, 0.70)
	t.light_energy = 9.0
	t.spot_range = 13.0
	t.spot_angle = 34.0
	t.spot_angle_attenuation = 0.9
	t.spot_attenuation = 1.1
	t.shadow_enabled = true
	t.shadow_bias = 0.03
	t.light_volumetric_fog_energy = 1.6
	t.light_projector = _cookie()
	_put(p, t, "Senter")
	var b := OmniLight3D.new()
	b.top_level = true
	b.light_color = Color(1.0, 0.80, 0.58)
	b.omni_range = 3.2
	b.light_volumetric_fog_energy = 0.0
	b.light_specular = 0.0
	_put(p, b, "PantulanSenter")
	save(p, "res://scenes/characters/player.tscn")


func _item(file: String, title: String, prompt: String, glint: Color, make_it: Callable) -> void:
	Geo.scope = file
	var t := Touch.new()
	t.name = title
	t.collision_layer = 8
	t.collision_mask = 0
	t.prompt = prompt
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(0.24, 0.2, 0.24)
	_put(t, c, "Bentuk")
	make_it.call(t)
	if glint.a > 0.0:
		var l := OmniLight3D.new()
		l.light_color = glint
		l.light_energy = 0.12
		l.omni_range = 0.7
		l.position.y = 0.14
		_put(t, l, "Kilau")
	save(t, "res://scenes/items/%s.tscn" % file)


func _items() -> void:
	_item("sekring", "Sekring", "Ambil sekring", Color(1.0, 0.75, 0.35), func(t: Node3D) -> void:
		Geo.add(t, Geo.tube(PackedVector3Array([Vector3(-0.045, 0, 0), Vector3.ZERO, Vector3(0.045, 0, 0)]), PackedFloat32Array([0.016, 0.016, 0.016])), Mats.flat(Color(0.72, 0.66, 0.5), 0.25))
		for s: float in [-1.0, 1.0]:
			Geo.add(t, Geo.tube(PackedVector3Array([Vector3(s * 0.03, 0, 0), Vector3(s * 0.045, 0, 0), Vector3(s * 0.062, 0, 0)]), PackedFloat32Array([0.019, 0.019, 0.017])), Mats.flat(Color(0.8, 0.55, 0.2), 0.3, 1.0)))
	_item("baterai", "Baterai", "Ambil baterai", Color.TRANSPARENT, func(t: Node3D) -> void:
		for x: float in [-0.018, 0.018]:
			Geo.add(t, Geo.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.014, -0.03), Vector2(0.014, 0.028), Vector2(0.005, 0.03), Vector2(0.005, 0.036), Vector2(0, 0.036)]), 14), Mats.flat(Color(0.12, 0.3, 0.16), 0.35, 0.5), Vector3(x, 0, 0)))
	_item("kunci", "Kunci", "Ambil kunci", Color(1, 0.8, 0.4), func(t: Node3D) -> void:
		var brass := Mats.flat(Color(0.75, 0.52, 0.18), 0.3, 1.0)
		Geo.add(t, Geo.box(Vector3(0.09, 0.008, 0.012), 0.002), brass)
		Geo.add(t, Geo.box(Vector3(0.012, 0.008, 0.03), 0.002), brass, Vector3(0.035, 0, 0.015))
		Geo.add(t, Geo.box(Vector3(0.04, 0.008, 0.04), 0.012), brass, Vector3(-0.055, 0, 0)))
	_item("senter", "Senter", "Ambil senter", Color.TRANSPARENT, func(t: Node3D) -> void:
		Geo.add(t, Geo.tube(PackedVector3Array([Vector3(-0.09, 0, 0), Vector3(0.03, 0, 0), Vector3(0.06, 0, 0), Vector3(0.1, 0, 0)]), PackedFloat32Array([0.018, 0.018, 0.03, 0.032])), Mats.flat(Color(0.35, 0.05, 0.04), 0.4, 0.4)))


func _main() -> void:
	var m := Node3D.new()
	m.name = "Main"
	m.set_script(load("res://scripts/main.gd"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.017, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.42, 0.68)
	env.ambient_light_energy = 0.17
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.022
	env.volumetric_fog_albedo = Color(0.75, 0.8, 0.9)
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 22.0
	env.volumetric_fog_ambient_inject = 0.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.92
	var we := WorldEnvironment.new()
	we.environment = Mats._keep("lingkungan_malam", env)
	_put(m, we, "Lingkungan")
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.50, 0.66, 1.0)
	moon.light_energy = 0.55
	moon.rotation_degrees = Vector3(-34, 24, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 26.0
	moon.light_angular_distance = 0.6
	moon.light_volumetric_fog_energy = 2.2
	_put(m, moon, "Bulan")
	var house := _inst(m, "res://scenes/house.tscn", "Rumah")
	var player := _inst(m, "res://scenes/characters/player.tscn", "Pemain") as Player
	player.position = Vector3(13, 0.05, 9)
	var guest := _inst(m, "res://scenes/characters/guest.tscn", "Tamu") as Guest
	guest.position = Vector3(3.0, 0, 13.2)
	guest.rotation_degrees.y = 158
	guest.player = player
	guest.house = house
	_inst(m, "res://scenes/ui/hud.tscn", "Antarmuka")
	var mc := Camera3D.new()
	mc.fov = 38
	mc.transform = Transform3D(Basis(), Vector3(1.15, 1.15, 16.6)).looking_at(Vector3(1.75, 1.25, 13.0))
	_put(m, mc, "KameraMenu")
	var ml := SpotLight3D.new()
	ml.light_color = Color(1.0, 0.78, 0.55)
	ml.light_energy = 2.2
	ml.spot_range = 6.0
	ml.spot_angle = 16.0
	ml.shadow_enabled = true
	ml.light_volumetric_fog_energy = 0.2
	ml.transform = Transform3D(Basis(), Vector3(1.6, 0.9, 15.9)).looking_at(Vector3(3.0, 1.2, 13.2))
	_put(m, ml, "LampuMenu")
	var pc := Camera3D.new()
	pc.fov = 78
	pc.near = 0.02
	pc.position = Vector3(3, 1.40, 12.15)
	pc.rotation_degrees = Vector3(-4, 180, 0)
	_put(m, pc, "KameraLubangPintu")
	save(m, "res://scenes/main.tscn")
