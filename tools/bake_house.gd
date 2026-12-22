class_name BakeHouse
extends RefCounted
## Pembuat awal scenes/house.tscn dan scenes/props. Hanya dipakai tools/bake.gd.
## Denah 16 x 12 m. z = 12 depan (teras), z = 0 belakang (dapur dan gudang).

const H := 3.0
const ROOMS := {
	"Ruang tamu": Vector3(3.2, 0, 9.4), "Ruang keluarga": Vector3(8, 0, 9.3), "Kamar anak": Vector3(13, 0, 9.4),
	"Lorong barat": Vector3(1.5, 0, 6), "Lorong tengah": Vector3(8, 0, 6), "Lorong timur": Vector3(14.6, 0, 6),
	"Dapur": Vector3(2.6, 0, 3), "Gudang": Vector3(6.3, 0, 2.7), "Kamar mandi": Vector3(9.6, 0, 3), "Kamar orang tua": Vector3(12.6, 0, 3.2)}

var region := NavigationRegion3D.new()
var fuse_spots: Array[Vector3] = []
var battery_spots: Array[Vector3] = []
var cur: Node3D
var _scenes := {}


func make(root: Node3D) -> void:
	region.name = "Navigasi"
	root.add_child(region)
	for k: Array in [["Struktur", _shell], ["Luar", _outside], ["Ruang tamu", _living], ["Ruang keluarga", _family], ["Kamar anak", _child_room], ["Kamar orang tua", _parents], ["Kamar mandi", _bath], ["Gudang", _storage], ["Dapur", _kitchen], ["Lorong", _hall]]:
		cur = group(region, k[0])
		Geo.scope = k[0]
		(k[1] as Callable).call()
	var nm := NavigationMesh.new()
	nm.cell_size = 0.1
	nm.cell_height = 0.1
	nm.agent_radius = 0.3
	nm.agent_height = 1.5
	nm.agent_max_climb = 0.1
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	region.navigation_mesh = nm
	var pts := group(root, "Titik")
	var pat := group(pts, "Patroli")
	for r: String in ROOMS:
		mark(pat, r, ROOMS[r])
	var f := group(pts, "Sekring")
	for i in fuse_spots.size():
		mark(f, "Sekring%d" % (i + 1), fuse_spots[i])
	var bt := group(pts, "Baterai")
	for i in battery_spots.size():
		mark(bt, "Baterai%d" % (i + 1), battery_spots[i])
	mark(pts, "Kunci", Vector3(11.7, 0.78, 0.45))
	mark(pts, "Senter", Vector3(1.75, 0.49, 9.25))


# --- Pembantu ---------------------------------------------------------------

func group(parent: Node3D, title: String) -> Node3D:
	var n := Node3D.new()
	n.name = title
	parent.add_child(n, true)
	return n


func mark(parent: Node3D, title: String, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = title
	m.position = pos
	m.gizmo_extents = 0.12
	parent.add_child(m, true)
	return m


## Perabot sebagai scene terpisah: dibuat sekali, lalu dipasang sebagai instance.
func prop(file: String, title: String, pos: Vector3, yaw: float, make_it: Callable, script: String = "", folder := "props") -> Node3D:
	var path := "res://scenes/%s/%s.tscn" % [folder, file]
	if not _scenes.has(path):
		var old := [cur, Geo.scope]
		var root := Node3D.new()
		root.name = title
		if script != "":
			root.set_script(load("res://scripts/%s.gd" % script))
		Geo.scope = file
		cur = root
		make_it.call(root)
		Bake.save(root, path)
		_scenes[path] = load(path)
		cur = old[0]
		Geo.scope = old[1]
	var n: Node3D = _scenes[path].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	n.name = title
	n.position = pos
	n.rotation_degrees.y = yaw
	if cur:
		cur.add_child(n, true)
	return n


func touch(parent: Node3D, size: Vector3, pos: Vector3, text: String) -> Touch:
	var t := Touch.new()
	t.name = "Sentuh"
	t.collision_layer = 8
	t.collision_mask = 0
	t.prompt = text
	var c := CollisionShape3D.new()
	c.name = "Bentuk"
	c.shape = BoxShape3D.new()
	c.shape.size = size
	t.add_child(c)
	t.position = pos
	parent.add_child(t, true)
	return t


func solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.name = "Padat"
	var c := CollisionShape3D.new()
	c.name = "Bentuk"
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	b.position = pos
	parent.add_child(b, true)


func block(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, bevel := 0.0) -> void:
	Geo.add(parent, Geo.box(size, bevel), mat, pos)
	solid(parent, size, pos)


func piece(pos: Vector3, yaw := 0.0, title := "Perabot") -> Node3D:
	var n := Node3D.new()
	n.name = title
	n.position = pos
	n.rotation_degrees.y = yaw
	cur.add_child(n, true)
	return n


func b(p: Node3D, size: Vector3, pos: Vector3, mat: Material, bevel := 0.01, rot := Vector3.ZERO) -> MeshInstance3D:
	return Geo.add(p, Geo.box(size, bevel), mat, pos, rot)


# --- Struktur ---------------------------------------------------------------

func _shell() -> void:
	block(cur, Vector3(16.2, 0.2, 12.2), Vector3(8, -0.1, 6), Mats.tile())
	Geo.add(cur, Geo.box(Vector3(16.4, 0.12, 12.4), 0.0), Mats.ceiling(), Vector3(8, H + 0.06, 6))
	# Balok plafon
	for x in range(1, 16, 2):
		for z: Array in [[2.5, 5.0], [9.5, 5.0]]:
			if x != 11 and x != 5:
				Geo.add(cur, Geo.box(Vector3(0.12, 0.12, z[1] - 0.16), 0.01), Mats.dark_wood(), Vector3(x, H - 0.06, z[0]))
	_wall(false, 12, 0, 16, -1, [_o(1.1, 1.0, "win"), _o(3, 1.0, "front"), _o(4.9, 1.0, "win"), _o(8, 1.8, "win"), _o(13, 1.6, "win")], true)
	_wall(false, 0, 0, 16, 1, [_o(2.5, 1.0, "back"), _o(4.1, 0.9, "win"), _o(9.5, 0.8, "vent"), _o(12.6, 1.0, "win")], true)
	_wall(false, 7, 0, 16, 0, [_o(3, 1.6, "arch"), _o(8, 1.4, "arch"), _o(13, 1.0, "door")])
	_wall(false, 5, 0, 16, 0, [_o(2.5, 1.2, "arch"), _o(6.5, 1.0, "door"), _o(9.5, 1.0, "door"), _o(13.5, 1.0, "door")])
	_wall(true, 0, 0, 12, -1, [_o(6, 0.8, "win"), _o(9.5, 1.6, "win")], true)
	_wall(true, 16, 0, 12, 1, [_o(2.7, 1.2, "win"), _o(9.4, 1.4, "win")], true)
	_wall(true, 6, 7, 12, 0, [_o(9.5, 1.4, "arch")])
	_wall(true, 10, 7, 12, 0, [_o(10, 1.0, "door")])
	_wall(true, 5, 0, 5, 0, [_o(2.5, 1.0, "door")])
	_wall(true, 8, 0, 5, 0, [])
	_wall(true, 11, 0, 5, 0, [_o(2.5, 1.0, "door")])


func _o(c: float, w: float, k: String) -> Dictionary:
	var top := {win = 2.25, vent = 2.5, arch = 2.35}.get(k, 2.12) as float
	var sill := {win = 0.95, vent = 1.95}.get(k, 0.0) as float
	return {c = c, w = w, k = k, top = top, sill = sill}


## inside: arah z lokal menuju dalam rumah (0 = dinding dalam).
func _wall(vertical: bool, at: float, from: float, to: float, inside: int, openings: Array, outer := false) -> void:
	var w := group(cur, "Dinding %s %s" % ["x" if vertical else "z", at])
	var base := w
	if vertical:
		w.position = Vector3(at, 0, 0)
		w.rotation_degrees.y = -90
	else:
		w.position = Vector3(0, 0, at)
	var th := 0.2 if outer else 0.14
	var x := from
	var mat := Mats.wall()
	var trim := Mats.dark_wood()
	var segs: Array = []
	for o: Dictionary in openings:
		segs.append([x, o.c - o.w * 0.5])
		x = o.c + o.w * 0.5
	segs.append([x, to])
	for s: Array in segs:
		var l: float = s[1] - s[0]
		if l <= 0.01:
			continue
		var c: float = (s[0] + s[1]) * 0.5
		block(w, Vector3(l, H, th), Vector3(c, H * 0.5, 0), mat)
		b(w, Vector3(l, 0.13, th + 0.035), Vector3(c, 0.065, 0), trim, 0.008)
	for o: Dictionary in openings:
		w = base
		var lin: float = H - o.top
		block(w, Vector3(o.w, lin, th), Vector3(o.c, o.top + lin * 0.5, 0), mat)
		# Kusen
		var fh: float = o.top - o.sill
		w = group(base, {win = "Jendela", vent = "Ventilasi", arch = "Lubang", door = "Kusen pintu", front = "Kusen depan", back = "Kusen belakang"}[o.k])
		for s: float in [-1.0, 1.0]:
			b(w, Vector3(0.07, fh, th + 0.06), Vector3(o.c + s * (o.w * 0.5 - 0.005), o.sill + fh * 0.5, 0), trim, 0.008)
		b(w, Vector3(o.w + 0.13, 0.08, th + 0.07), Vector3(o.c, o.top, 0), trim, 0.008)
		if o.sill > 0.0:
			block(w, Vector3(o.w, o.sill, th), Vector3(o.c, o.sill * 0.5, 0), mat)
			solid(w, Vector3(o.w, fh, 0.05), Vector3(o.c, o.sill + fh * 0.5, 0))
			b(w, Vector3(o.w + 0.16, 0.05, th + 0.14), Vector3(o.c, o.sill, 0), trim, 0.01)
			_window(w, o, inside)
		match o.k:
			"door":
				var d := prop("pintu", "Pintu", Vector3.ZERO, 0, _door, "door")
				d.transform = base.transform * Transform3D(Basis(), Vector3(o.c, 0, 0))
			"front", "back":
				var d := prop("pintu_luar", "PintuDepan" if o.k == "front" else "PintuBelakang", base.position + Vector3(o.c, 0, 0), 0, _outer_door)
				d.unique_name_in_owner = true


func _window(w: Node3D, o: Dictionary, inside: int) -> void:
	var fh: float = o.top - o.sill
	var cy: float = o.sill + fh * 0.5
	var g := Geo.add(w, Geo.box(Vector3(o.w - 0.06, fh, 0.008), 0.0), Mats.glass(), Vector3(o.c, cy, 0))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b(w, Vector3(0.04, fh, 0.045), Vector3(o.c, cy, 0), Mats.paint_wood(), 0.005)
	b(w, Vector3(o.w, 0.04, 0.045), Vector3(o.c, o.sill + fh * 0.68, 0), Mats.paint_wood(), 0.005)
	# Teralis besi
	var n := int(o.w / 0.17)
	for i in range(1, n):
		b(w, Vector3(0.012, fh, 0.012), Vector3(o.c - o.w * 0.5 + o.w * i / n, cy, -inside * 0.07), Mats.flat(Color(0.05, 0.05, 0.05), 0.5, 0.7), 0.0)
	if o.k != "win":
		return
	# Gorden bergelombang di kedua sisi dan rel kayu.
	var mat := Mats.cloth("curtain", Color(0.36, 0.13, 0.10), 0.55, 0.7)
	var z := inside * 0.17
	b(w, Vector3(o.w + 0.5, 0.03, 0.03), Vector3(o.c, o.top + 0.12, z), Mats.dark_wood())
	for s: float in [-1.0, 1.0]:
		var ww: float = o.w * 0.30
		var cur := Geo.surface(func(u: float, v: float) -> Vector3:
			var gather := lerpf(1.0, 0.72, sin(v * PI * 0.8))
			return Vector3(s * (o.w * 0.5 + 0.16 - u * ww * gather), o.top + 0.12 - v * (fh + 0.42), z + sin(u * 30.0) * 0.028 * (0.5 + v * 0.5)), 40, 12, false)
		Geo.add(w, cur, mat, Vector3(o.c, 0, 0))


func _door(root: Node3D) -> void:
	var w := 1.0
	var h := 2.1
	var mat := Mats.paint_wood()
	var pivot := group(root, "Engsel")
	pivot.position.x = -w * 0.5 + 0.03
	var lw := w - 0.07
	var c := Vector3(lw * 0.5, h * 0.5, 0)
	Geo.add(pivot, Geo.box(Vector3(lw, h - 0.03, 0.035), 0.004), mat, c)
	for y: Array in [[0.5, 0.72], [1.48, 0.86]]:
		for s: float in [-1.0, 1.0]:
			for x: float in [-0.21, 0.21]:
				Geo.add(pivot, Geo.box(Vector3(lw * 0.36, y[1], 0.018), 0.008), mat, Vector3(lw * (0.5 + x), y[0], s * 0.018))
	for s: float in [-1.0, 1.0]:
		var brass := Mats.flat(Color(0.45, 0.32, 0.13), 0.45, 0.9)
		Geo.add(pivot, Geo.box(Vector3(0.035, 0.16, 0.008), 0.003), brass, Vector3(lw - 0.07, 1.02, s * 0.03))
		Geo.add(pivot, Geo.box(Vector3(0.11, 0.018, 0.018), 0.006), brass, Vector3(lw - 0.11, 1.05, s * 0.06))
	touch(pivot, Vector3(lw, h, 0.07), c, "Buka").collision_layer = 8 | 16


func _outer_door(w: Node3D) -> void:
	var o := {w = 1.0}
	var leaf := group(w, "Daun")
	leaf.position.x = -0.47
	var c: float = o.w * 0.5 - 0.03
	b(leaf, Vector3(o.w - 0.07, 2.1, 0.05), Vector3(c, 1.06, 0), Mats.wood(), 0.005)
	for y: float in [0.42, 1.0, 1.66]:
		for s: float in [-1.0, 1.0]:
			b(leaf, Vector3(o.w - 0.28, 0.46 if y != 1.0 else 0.34, 0.03), Vector3(c, y, s * 0.02), Mats.wood(), 0.012)
	var brass := Mats.flat(Color(0.5, 0.36, 0.14), 0.4, 0.9)
	for s: float in [-1.0, 1.0]:
		b(leaf, Vector3(0.05, 0.2, 0.015), Vector3(o.w - 0.14, 1.05, s * 0.032), brass, 0.004)
		b(leaf, Vector3(0.13, 0.022, 0.022), Vector3(o.w - 0.18, 1.08, s * 0.065), brass, 0.008)
		b(leaf, Vector3(0.035, 0.035, 0.012), Vector3(c, 1.42, s * 0.042), brass, 0.012)
	solid(w, Vector3(o.w, 2.12, 0.08), Vector3(0, 1.06, 0))
	touch(w, Vector3(o.w, 2.1, 0.14), Vector3(0, 1.05, 0), "")


func _outside() -> void:
	var out := cur
	Geo.add(out, Geo.box(Vector3(80, 0.1, 80), 0.0), Mats.flat(Color(0.018, 0.02, 0.013), 0.6), Vector3(8, -0.16, 6))
	Geo.add(out, Geo.box(Vector3(7, 0.12, 2.6), 0.01), Mats.tile(), Vector3(3, -0.06, 13.4))
	Geo.add(out, Geo.box(Vector3(7.4, 0.1, 3.0), 0.01), Mats.dark_wood(), Vector3(3, 2.95, 13.5))
	for x: float in [-0.3, 1.6, 4.4, 6.3]:
		Geo.add(out, Geo.box(Vector3(0.16, 2.95, 0.16), 0.02), Mats.outer(), Vector3(x, 1.45, 14.5))
	for x: float in [0.65, 5.35]:
		Geo.add(out, Geo.box(Vector3(1.8, 0.07, 0.06), 0.01), Mats.wood(), Vector3(x, 0.8, 14.5))
		for i in 9:
			Geo.add(out, Geo.box(Vector3(0.035, 0.76, 0.035), 0.005), Mats.wood(), Vector3(x - 0.8 + i * 0.2, 0.4, 14.5))
	var pl := group(out, "LampuTeras")
	pl.unique_name_in_owner = true
	pl.position = Vector3(3, 0, 13)
	var porch_lamp := OmniLight3D.new()
	porch_lamp.name = "Cahaya"
	porch_lamp.position = Vector3(0, 2.45, 0)
	porch_lamp.light_color = Color(1.0, 0.66, 0.34)
	porch_lamp.light_energy = 1.5
	porch_lamp.omni_range = 5.5
	porch_lamp.shadow_enabled = true
	pl.add_child(porch_lamp)
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	var porch_bulb := Geo.add(pl, ball, Mats.glow(Color(1, 0.72, 0.42), 4.0), Vector3(0, 2.62, 0))
	porch_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bark := Mats.flat(Color(0.03, 0.027, 0.022), 0.95)
	var trees := group(out, "Pohon")
	var here := cur
	cur = trees
	for i in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(15, 24)
		var k := i % 5
		var t := prop("pohon_%d" % (k + 1), "Pohon", Vector3(8 + cos(a) * r, -0.2, 7 + sin(a) * r), rng.randf() * 360.0, _tree.bind(k, bark))
		t.scale = Vector3.ONE * rng.randf_range(0.8, 1.25)
	cur = here
	# Hujan di sekeliling rumah (tidak menembus plafon).
	for q: Array in [[Vector3(8, 5, 18), Vector3(14, 0.1, 3.2)], [Vector3(8, 5, -4), Vector3(14, 0.1, 3.2)], [Vector3(-4, 5, 7), Vector3(3.2, 0.1, 8)], [Vector3(20, 5, 7), Vector3(3.2, 0.1, 8)]]:
		var p := GPUParticles3D.new()
		p.name = "Hujan"
		p.amount = 900
		p.lifetime = 0.6
		p.preprocess = 0.6
		p.position = q[0]
		p.visibility_aabb = AABB(Vector3(-16, -7, -10), Vector3(32, 9, 20))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = q[1]
		pm.direction = Vector3(0.06, -1, 0)
		pm.spread = 1.0
		pm.initial_velocity_min = 8.0
		pm.initial_velocity_max = 10.0
		p.process_material = pm
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.006, 0.26, 0.006)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.6, 0.7, 0.85, 0.22)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.roughness = 0.2
		mesh.material = rm
		p.draw_pass_1 = mesh
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(p, true)


func _tree(root: Node3D, k: int, bark: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + k
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
	var hh := rng.randf_range(5, 9)
	var parts := [Geo.tube(PackedVector3Array([Vector3.ZERO, lean * 0.4 + Vector3.UP * hh * 0.5, lean * 1.4 + Vector3.UP * hh]), PackedFloat32Array([0.22, 0.14, 0.02]), 7)]
	for i in 6:
		var s := lean * 0.5 + Vector3.UP * hh * rng.randf_range(0.4, 0.8)
		var e := s + Vector3(rng.randf_range(-2, 2), rng.randf_range(0.6, 1.8), rng.randf_range(-2, 2))
		parts.append(Geo.tube(PackedVector3Array([s, (s + e) * 0.5 + Vector3.UP * 0.2, e]), PackedFloat32Array([0.06, 0.04, 0.008]), 5))
	Geo.add(root, Geo.merge(parts), bark)


# --- Perabot umum -------------------------------------------------------------

func _lamp(pos: Vector3, energy := 1.0, rng := 5.5) -> void:
	var l := prop("lampu_gantung", "Lampu", Vector3(pos.x, H, pos.z), 0, _lamp_shape, "lamp") as Lamp
	l.energy = energy
	l.reach = rng


func _lamp_shape(n: Node3D) -> void:
	b(n, Vector3(0.012, 0.62, 0.012), Vector3(0, -0.31, 0), Mats.flat(Color(0.02, 0.02, 0.02)), 0.0)
	var shade := Geo.lathe(PackedVector2Array([Vector2(0.03, 0.09), Vector2(0.06, 0.07), Vector2(0.17, 0.0), Vector2(0.2, -0.03)]), 28)
	var sm := Mats.flat(Color(0.14, 0.24, 0.2), 0.4, 0.3)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(sm)
	Geo.part = "Kap"
	Geo.add(n, shade, sm, Vector3(0, -0.66, 0))
	var ball := SphereMesh.new()
	ball.radius = 0.045
	ball.height = 0.1
	var mat := Mats.glow(Color(1, 0.74, 0.44), 5.0)
	mat.resource_local_to_scene = true
	Geo.part = "Bohlam"
	var bulb := Geo.add(n, ball, mat, Vector3(0, -0.68, 0))
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.position = Vector3(0, -0.74, 0)
	l.light_color = Color(1.0, 0.68, 0.38)
	l.name = "Cahaya"
	l.omni_attenuation = 1.3
	l.light_size = 0.04
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	_cheap_shadow(l, 9.0)
	n.add_child(l)


## Dua sisi bayangan alih-alih enam, dan lampu jauh dimatikan bertahap.
func _cheap_shadow(l: OmniLight3D, far: float) -> void:
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.distance_fade_enabled = true
	l.distance_fade_shadow = far - 1.0
	l.distance_fade_begin = far + 3.0
	l.distance_fade_length = 3.0


func _candle(p: Node3D, at: Vector3) -> void:
	var here := cur
	cur = p
	prop("lilin", "Lilin", at, 0, _candle_shape, "candle")
	cur = here


func _candle_shape(p: Node3D) -> void:
	var pos := Vector3.ZERO
	var wax := Mats.flat(Color(0.62, 0.55, 0.42), 0.5)
	Geo.add(p, Geo.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.012), Vector2(0.0, 0.008)]), 18), Mats.flat(Color(0.4, 0.38, 0.34), 0.3, 0.6), pos)
	Geo.add(p, Geo.lathe(PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.02, 0.03), Vector2(0.019, 0.1), Vector2(0.012, 0.108), Vector2(0.0, 0.1)]), 14), wax, pos)
	Geo.part = "Api"
	var fl := Geo.add(p, Geo.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.012), Vector2(0.005, 0.03), Vector2(0.0, 0.048)]), 10), Mats.glow(Color(1, 0.55, 0.18), 7.0), pos + Vector3(0, 0.112, 0))
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.name = "Cahaya"
	l.position = pos + Vector3(0, 0.2, 0)
	l.light_color = Color(1.0, 0.50, 0.18)
	l.omni_range = 3.4
	l.light_energy = 0.55
	l.shadow_enabled = true
	_cheap_shadow(l, 8.0)
	p.add_child(l)


func _legs(p: Node3D, sz: Vector2, h: float, t: float, mat: Material) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b(p, Vector3(t, h, t), Vector3(x * (sz.x * 0.5 - t), h * 0.5, z * (sz.y * 0.5 - t)), mat, 0.006)


func _table(pos: Vector3, yaw: float, size: Vector3, mat: Material) -> Node3D:
	var p := piece(pos, yaw, "Meja")
	b(p, Vector3(size.x, 0.04, size.z), Vector3(0, size.y - 0.02, 0), mat, 0.012)
	b(p, Vector3(size.x - 0.1, 0.08, size.z - 0.1), Vector3(0, size.y - 0.08, 0), mat, 0.005)
	_legs(p, Vector2(size.x - 0.04, size.z - 0.04), size.y - 0.04, 0.05, mat)
	solid(p, size, Vector3(0, size.y * 0.5, 0))
	return p


func _chair(pos: Vector3, yaw: float) -> void:
	prop("kursi", "Kursi", pos, yaw, _chair_shape)


func _chair_shape(p: Node3D) -> void:
	var m := Mats.dark_wood()
	_legs(p, Vector2(0.42, 0.42), 0.43, 0.035, m)
	b(p, Vector3(0.44, 0.035, 0.44), Vector3(0, 0.44, 0), m, 0.012)
	for x: float in [-0.18, 0.18]:
		b(p, Vector3(0.035, 0.5, 0.035), Vector3(x, 0.7, 0.2), m, 0.008, Vector3(6, 0, 0))
	for y: float in [0.62, 0.75, 0.89]:
		b(p, Vector3(0.36, 0.06, 0.018), Vector3(0, y, 0.2 + (y - 0.6) * 0.1), m, 0.006, Vector3(6, 0, 0))
	solid(p, Vector3(0.42, 0.9, 0.42), Vector3(0, 0.45, 0))


func _sofa(file: String, pos: Vector3, yaw: float, w: float, col: Material) -> void:
	prop(file, "Sofa", pos, yaw, _sofa_shape.bind(w, col))


func _sofa_shape(p: Node3D, w: float, col: Material) -> void:
	var m := Mats.wood()
	for x: float in [-w * 0.5 + 0.04, w * 0.5 - 0.04]:
		b(p, Vector3(0.07, 0.6, 0.07), Vector3(x, 0.3, -0.32), m)
		b(p, Vector3(0.07, 0.92, 0.07), Vector3(x, 0.46, 0.34), m)
		b(p, Vector3(0.09, 0.05, 0.74), Vector3(x, 0.61, 0), m, 0.018)
		for z: float in [-0.15, 0.0, 0.15]:
			b(p, Vector3(0.025, 0.26, 0.05), Vector3(x, 0.46, z), m, 0.005)
	b(p, Vector3(w - 0.1, 0.08, 0.68), Vector3(0, 0.26, 0), m)
	b(p, Vector3(w - 0.1, 0.09, 0.05), Vector3(0, 0.9, 0.35), m, 0.02)
	var n := maxi(1, int(w / 0.6))
	var cw := (w - 0.14) / n
	for i in n:
		var x := -w * 0.5 + 0.07 + cw * (i + 0.5)
		b(p, Vector3(cw - 0.01, 0.15, 0.66), Vector3(x, 0.37, -0.02), col, 0.045)
		b(p, Vector3(cw - 0.01, 0.46, 0.13), Vector3(x, 0.65, 0.27), col, 0.045, Vector3(9, 0, 0))
	solid(p, Vector3(w, 0.9, 0.76), Vector3(0, 0.45, 0))


## Lemari pakaian dengan pintu krepyak; bisa dipakai sembunyi.
func _wardrobe(pos: Vector3, yaw: float) -> void:
	prop("lemari", "Lemari", pos, yaw, _wardrobe_shape)


func _wardrobe_shape(p: Node3D) -> void:
	var m := Mats.wood()
	var w := 1.1
	var d := 0.6
	var h := 2.1
	for x: float in [-1.0, 1.0]:
		b(p, Vector3(0.04, h, d), Vector3(x * (w * 0.5 - 0.02), h * 0.5, 0), m, 0.006)
	b(p, Vector3(w, h, 0.03), Vector3(0, h * 0.5, d * 0.5 - 0.015), m, 0.0)
	b(p, Vector3(w, 0.1, d), Vector3(0, 0.05, 0), m, 0.006)
	b(p, Vector3(w + 0.1, 0.07, d + 0.08), Vector3(0, h, 0), m, 0.02)
	b(p, Vector3(w - 0.1, 0.12, 0.04), Vector3(0, h + 0.09, -d * 0.5 + 0.04), m, 0.03)
	for x: float in [-1.0, 1.0]:
		var c := x * (w * 0.25 - 0.012)
		var lw := w * 0.5 - 0.05
		for s: float in [-1.0, 1.0]:
			b(p, Vector3(0.06, h - 0.14, 0.03), Vector3(c + s * (lw * 0.5 - 0.03), h * 0.5 + 0.03, -d * 0.5 + 0.015), m, 0.006)
		for y: float in [0.16, 0.95, h - 0.09]:
			b(p, Vector3(lw - 0.1, 0.09, 0.028), Vector3(c, y, -d * 0.5 + 0.015), m, 0.006)
		b(p, Vector3(lw - 0.1, 0.72, 0.015), Vector3(c, 0.55, -d * 0.5 + 0.02), m, 0.0)
		for i in 15:
			b(p, Vector3(lw - 0.1, 0.030, 0.007), Vector3(c, 1.03 + i * 0.066, -d * 0.5 + 0.016), m, 0.0, Vector3(20, 0, 0))
		b(p, Vector3(0.018, 0.1, 0.02), Vector3(x * 0.045, 1.0, -d * 0.5 - 0.01), Mats.flat(Color(0.5, 0.36, 0.14), 0.4, 0.9), 0.005)
	solid(p, Vector3(w, h, d), Vector3(0, h * 0.5, 0))
	_hide(p, "Sembunyi di lemari", Vector3(-0.27, 1.36, 0.06), 0.85, Vector3(w + 0.06, h, d + 0.08), Vector3(0, h * 0.5, 0), 0.45)


func _bed(pos: Vector3, yaw: float, w: float, col: Material) -> void:
	prop("ranjang_kecil" if w < 1.3 else "ranjang_besar", "Ranjang", pos, yaw, _bed_shape.bind(w, col))


func _bed_shape(p: Node3D, w: float, col: Material) -> void:
	var m := Mats.wood()
	var l := 2.0
	for x: float in [-1.0, 1.0]:
		b(p, Vector3(0.07, 1.05, 0.07), Vector3(x * (w * 0.5 - 0.035), 0.52, l * 0.5 - 0.035), m, 0.012)
		b(p, Vector3(0.07, 0.72, 0.07), Vector3(x * (w * 0.5 - 0.035), 0.36, -l * 0.5 + 0.035), m, 0.012)
		b(p, Vector3(0.035, 0.12, l - 0.1), Vector3(x * (w * 0.5 - 0.03), 0.42, 0), m, 0.006)
	b(p, Vector3(w - 0.1, 0.42, 0.035), Vector3(0, 0.76, l * 0.5 - 0.035), m, 0.01)
	b(p, Vector3(w - 0.1, 0.22, 0.03), Vector3(0, 0.52, -l * 0.5 + 0.035), m, 0.01)
	b(p, Vector3(w - 0.08, 0.17, l - 0.12), Vector3(0, 0.52, 0), Mats.cloth("sheet", Color(0.55, 0.52, 0.44), 0.3), 0.05)
	# Selimut kusut
	var bl := Geo.surface(func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (w + 0.06)
		var e := smoothstep(0.42, 0.5, absf(u - 0.5))
		var z := -l * 0.5 + 0.1 + v * 1.25
		return Vector3(x, 0.632 + sin(u * 13.0 + v * 6.0) * 0.012 + sin(v * 17.0 + u * 4.0) * 0.010 - e * 0.17, z), 40, 40, false)
	Geo.add(p, bl, col)
	for x in range(1 if w < 1.3 else 2):
		b(p, Vector3(0.55, 0.13, 0.34), Vector3(0.0 if w < 1.3 else (x - 0.5) * 0.7, 0.66, l * 0.5 - 0.32), Mats.cloth("pillow", Color(0.6, 0.56, 0.47), 0.4), 0.06, Vector3(-8, 4, 0))
	solid(p, Vector3(w, 0.7, l), Vector3(0, 0.35, 0))
	_hide(p, "Sembunyi di kolong ranjang", Vector3(0, 0.22, -l * 0.5 + 0.18), l * 0.5 + 0.5, Vector3(w + 0.06, 0.75, l + 0.06), Vector3(0, 0.37, 0), 0.8)


func _hide(p: Node3D, text: String, view: Vector3, out: float, size: Vector3, pos: Vector3, limit: float) -> void:
	var h := HideSpot.new()
	h.name = "Sembunyi"
	h.label = text
	h.yaw_limit = limit
	p.add_child(h)
	mark(h, "Mata", view)
	mark(h, "Luar", Vector3(0, 0, -out))
	touch(p, size, pos, text).hide_spot = h


func _frame(pos: Vector3, yaw: float, size: Vector2, tint: Color, tilt := 0.0) -> void:
	var p := piece(pos, yaw, "Bingkai foto")
	p.rotation_degrees.z = tilt
	b(p, Vector3(size.x, size.y, 0.03), Vector3.ZERO, Mats.dark_wood(), 0.01)
	b(p, Vector3(size.x - 0.07, size.y - 0.07, 0.01), Vector3(0, 0, -0.014), Mats.flat(tint, 0.35), 0.0)
	# Siluet orang tanpa wajah
	var dark := Mats.flat(tint * 0.28, 0.4)
	var hd := SphereMesh.new()
	hd.radius = size.x * 0.13
	hd.height = size.x * 0.32
	Geo.add(p, hd, dark, Vector3(0, size.y * 0.1, -0.019)).scale.z = 0.05
	var bd := SphereMesh.new()
	bd.radius = size.x * 0.36
	bd.height = size.y * 0.5
	Geo.add(p, bd, dark, Vector3(0, -size.y * 0.2, -0.019)).scale.z = 0.03


func _doll(p: Node3D, pos: Vector3, yaw: float, col: Color) -> void:
	var here := cur
	cur = p
	prop("boneka_" + col.to_html(false), "Boneka", pos, yaw, _doll_shape.bind(col))
	cur = here


func _doll_shape(n: Node3D, col: Color) -> void:
	Geo.add(n, Geo.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.075, 0.05), Vector2(0.035, 0.14), Vector2(0.02, 0.17)]), 18), Mats.cloth("boneka_" + col.to_html(false), col, 0.5))
	var s := SphereMesh.new()
	s.radius = 0.048
	s.height = 0.105
	Geo.add(n, s, Mats.flat(Color(0.62, 0.55, 0.45), 0.35), Vector3(0, 0.21, 0))
	var hr := SphereMesh.new()
	hr.radius = 0.054
	hr.height = 0.11
	Geo.add(n, hr, Mats.flat(Color(0.03, 0.02, 0.015), 0.7), Vector3(0, 0.222, 0.014))
	for x: float in [-0.018, 0.018]:
		var e := SphereMesh.new()
		e.radius = 0.008
		e.height = 0.016
		Geo.add(n, e, Mats.flat(Color(0, 0, 0), 0.1), Vector3(x, 0.212, -0.043))


# --- Ruangan ------------------------------------------------------------------

func _living() -> void:
	_lamp(Vector3(3, 0, 9.4), 1.7)
	var red := Mats.cloth("sofa", Color(0.30, 0.09, 0.07), 0.4)
	_sofa("sofa_merah", Vector3(0.62, 0, 9.5), -90, 1.8, red)
	_sofa("kursi_tamu", Vector3(1.75, 0, 7.6), 180, 0.72, red)
	var t := _table(Vector3(1.75, 0, 9.5), 90, Vector3(1.0, 0.46, 0.55), Mats.dark_wood())
	_candle(t, Vector3(0.32, 0.46, 0.05))
	_wardrobe(Vector3(5.6, 0, 7.75), 90)
	var bf := _table(Vector3(5.62, 0, 11.2), 90, Vector3(1.2, 0.85, 0.45), Mats.wood())
	b(bf, Vector3(1.12, 0.6, 0.38), Vector3(0, 0.45, 0), Mats.wood(), 0.01)
	for x: float in [-0.28, 0.28]:
		b(bf, Vector3(0.5, 0.5, 0.02), Vector3(x, 0.45, -0.2), Mats.dark_wood(), 0.012)
	_doll(bf, Vector3(-0.4, 0.85, 0), 10, Color(0.5, 0.42, 0.3))
	fuse_spots.append(Vector3(5.55, 0.87, 11.3))
	Geo.add(cur, Geo.box(Vector3(2.4, 0.012, 2.0), 0.004), Mats.cloth("rug", Color(0.22, 0.06, 0.045), 0.6), Vector3(1.9, 0.006, 9.5))
	_frame(Vector3(0.115, 1.85, 7.75), -90, Vector2(0.42, 0.55), Color(0.42, 0.36, 0.26))
	_frame(Vector3(5.915, 1.75, 11.2), 90, Vector2(0.5, 0.65), Color(0.36, 0.33, 0.26), 3)


func _family() -> void:
	_lamp(Vector3(8, 0, 9.4), 1.4)
	_table(Vector3(9.65, 0, 8.2), 90, Vector3(1.0, 0.5, 0.45), Mats.wood())
	prop("tv", "TV", Vector3(9.65, 0, 8.2), 90, _tv_shape, "tv").unique_name_in_owner = true
	_sofa("sofa_hijau", Vector3(8, 0, 11.45), 0, 1.8, Mats.cloth("sofa2", Color(0.13, 0.17, 0.12), 0.5))
	Geo.add(cur, Geo.box(Vector3(2.0, 0.012, 1.6), 0.004), Mats.cloth("rug2", Color(0.10, 0.12, 0.10), 0.6), Vector3(8, 0.006, 9.7))
	# Jam bandul
	prop("jam_bandul", "Jam", Vector3(6.35, 0, 7.75), -90, _clock_shape).unique_name_in_owner = true
	battery_spots.append(Vector3(9.5, 0.54, 8.6))
	fuse_spots.append(Vector3(6.55, 0.03, 11.45))


func _child_room() -> void:
	_lamp(Vector3(13, 0, 9.4), 1.4)
	_bed(Vector3(15.25, 0, 10.85), 0, 1.05, Mats.cloth("blanket", Color(0.14, 0.2, 0.3), 0.35))
	_wardrobe(Vector3(15.6, 0, 7.75), 90)
	var dk := _table(Vector3(12.9, 0, 11.5), 0, Vector3(1.2, 0.72, 0.5), Mats.wood())
	_candle(dk, Vector3(-0.42, 0.72, 0.05))
	b(dk, Vector3(0.24, 0.03, 0.17), Vector3(0.1, 0.735, -0.05), Mats.flat(Color(0.3, 0.06, 0.05), 0.7), 0.004, Vector3(0, 14, 0))
	b(dk, Vector3(0.21, 0.025, 0.15), Vector3(0.11, 0.765, -0.05), Mats.flat(Color(0.08, 0.14, 0.2), 0.7), 0.004, Vector3(0, -9, 0))
	_chair(Vector3(12.8, 0, 10.95), 180)
	var sh := piece(Vector3(10.28, 0, 11.35), -90, "Rak mainan")
	for y: float in [0.05, 0.5, 0.95, 1.35]:
		b(sh, Vector3(0.95, 0.03, 0.32), Vector3(0, y, 0), Mats.paint_wood(), 0.006)
	for x: float in [-0.48, 0.48]:
		b(sh, Vector3(0.03, 1.38, 0.32), Vector3(x, 0.69, 0), Mats.paint_wood(), 0.006)
	solid(sh, Vector3(1, 1.4, 0.34), Vector3(0, 0.7, 0))
	var cols := [Color(0.42, 0.10, 0.08), Color(0.5, 0.45, 0.35), Color(0.12, 0.2, 0.26), Color(0.35, 0.26, 0.10), Color(0.25, 0.12, 0.2)]
	for i in 5:
		_doll(sh, Vector3(-0.3 + (i % 3) * 0.29, 0.965 if i < 3 else 0.515, 0), (i - 2) * 9.0, cols[i])
	Geo.add(cur, Geo.box(Vector3(1.9, 0.012, 1.5), 0.004), Mats.cloth("rug3", Color(0.16, 0.19, 0.24), 0.5), Vector3(13, 0.006, 9.4))
	# Balok mainan
	for i in 6:
		b(cur, Vector3.ONE * 0.075, Vector3(12.3 + (i % 3) * 0.13, 0.05 + (0.076 if i == 5 else 0.0), 9.1 + (i / 3) * 0.12), Mats.flat(cols[i % 5], 0.6), 0.008, Vector3(0, i * 37, 0))
	_frame(Vector3(11.2, 1.7, 7.09), 180, Vector2(0.4, 0.3), Color(0.45, 0.42, 0.34), -4)
	battery_spots.append(Vector3(13.35, 0.74, 11.4))
	fuse_spots.append(Vector3(12.85, 0.03, 9.2))


func _parents() -> void:
	_lamp(Vector3(13.5, 0, 2.6), 1.4)
	_bed(Vector3(14.75, 0, 1.15), 180, 1.6, Mats.cloth("blanket2", Color(0.24, 0.10, 0.09), 0.45))
	_wardrobe(Vector3(15.6, 0, 4.3), 90)
	var ds := _table(Vector3(11.75, 0, 0.36), 180, Vector3(1.0, 0.74, 0.44), Mats.dark_wood())
	b(ds, Vector3(0.62, 0.8, 0.03), Vector3(0, 1.2, 0.19), Mats.dark_wood(), 0.02)
	b(ds, Vector3(0.52, 0.7, 0.01), Vector3(0, 1.2, 0.17), Mats.flat(Color(0.5, 0.52, 0.52), 0.12, 1.0), 0.0)
	_candle(ds, Vector3(0.36, 0.74, 0))
	fuse_spots.append(Vector3(11.95, 0.76, 0.42))
	_frame(Vector3(12.4, 1.8, 4.91), 0, Vector2(0.55, 0.7), Color(0.38, 0.33, 0.24), -2)
	battery_spots.append(Vector3(11.45, 0.76, 0.42))


func _bath() -> void:
	_lamp(Vector3(9.5, 0, 2.5), 0.9, 4.5)
	var t := piece(Vector3(8.62, 0, 0.7), 0, "Bak mandi")
	var m := Mats.flat(Color(0.30, 0.42, 0.42), 0.25)
	for s: float in [-1.0, 1.0]:
		b(t, Vector3(1.0, 0.8, 0.1), Vector3(0, 0.4, s * 0.45), m, 0.02)
		b(t, Vector3(0.1, 0.8, 1.0), Vector3(s * 0.45, 0.4, 0), m, 0.02)
	b(t, Vector3(0.86, 0.02, 0.86), Vector3(0, 0.66, 0), Mats.flat(Color(0.01, 0.02, 0.02), 0.03), 0.0)
	solid(t, Vector3(1, 0.8, 1), Vector3(0, 0.4, 0))
	Geo.add(t, Geo.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.02), Vector2(0.085, 0.11), Vector2(0.078, 0.11), Vector2(0.06, 0.02), Vector2(0, 0.015)]), 18), Mats.flat(Color(0.5, 0.08, 0.06), 0.35), Vector3(0.45, 0.8, 0.2))
	var w := piece(Vector3(10.4, 0, 0.7), 0, "Kloset jongkok")
	b(w, Vector3(0.7, 0.14, 0.9), Vector3(0, 0.07, 0), m, 0.02)
	b(w, Vector3(0.26, 0.02, 0.5), Vector3(0, 0.145, 0), Mats.flat(Color(0.02, 0.02, 0.02), 0.2), 0.01)
	solid(w, Vector3(0.7, 0.5, 0.9), Vector3(0, 0.25, 0))
	var sink := piece(Vector3(8.32, 0, 3.4), -90, "Wastafel")
	b(sink, Vector3(0.5, 0.16, 0.4), Vector3(0, 0.8, 0), Mats.flat(Color(0.55, 0.54, 0.48), 0.2), 0.05)
	b(sink, Vector3(0.12, 0.75, 0.14), Vector3(0, 0.38, 0.08), Mats.flat(Color(0.55, 0.54, 0.48), 0.2), 0.03)
	b(sink, Vector3(0.45, 0.6, 0.012), Vector3(0, 1.45, 0.22), Mats.flat(Color(0.5, 0.52, 0.52), 0.1, 1.0), 0.0)
	solid(sink, Vector3(0.5, 0.9, 0.42), Vector3(0, 0.45, 0))
	fuse_spots.append(Vector3(8.36, 0.9, 3.4))


func _storage() -> void:
	_lamp(Vector3(6.5, 0, 2.6), 0.9, 4.5)
	_wardrobe(Vector3(5.95, 0, 0.42), 180)
	var sh := piece(Vector3(7.68, 0, 1.6), 90, "Rak gudang")
	for y: float in [0.1, 0.65, 1.2, 1.75]:
		b(sh, Vector3(1.6, 0.035, 0.42), Vector3(0, y, 0), Mats.wood(), 0.005)
	for x: float in [-0.78, 0.78]:
		for z: float in [-0.18, 0.18]:
			b(sh, Vector3(0.04, 1.85, 0.04), Vector3(x, 0.92, z), Mats.wood(), 0.004)
	solid(sh, Vector3(1.6, 1.8, 0.44), Vector3(0, 0.9, 0))
	var card := Mats.flat(Color(0.26, 0.17, 0.09), 0.9)
	for q: Array in [[-0.5, 0.3, 0.42, 5], [0.1, 0.27, 0.34, -8], [0.55, 0.25, 0.3, 3], [-0.35, 0.82, 0.3, 9], [0.4, 0.86, 0.38, -4], [0.0, 1.36, 0.3, 14]]:
		b(sh, Vector3(q[2], 0.3, 0.3), Vector3(q[0], q[1], 0), card, 0.006, Vector3(0, q[3], 0))
	for i in 4:
		Geo.add(sh, Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.12), Vector2(0.035, 0.15), Vector2(0.035, 0.17), Vector2(0, 0.17)]), 14), Mats.flat(Color(0.12, 0.17, 0.13), 0.1), Vector3(0.3 + i * 0.13, 1.22, 0))
	battery_spots.append(Vector3(7.3, 0.03, 0.4))
	# Kotak listrik
	prop("kotak_listrik", "KotakListrik", Vector3(7.89, 1.35, 3.6), 90, _fuse_shape).unique_name_in_owner = true


func _kitchen() -> void:
	_lamp(Vector3(2.5, 0, 2.6), 1.3)
	var c := piece(Vector3(0.42, 0, 2.6), -90, "Meja dapur")
	b(c, Vector3(3.0, 0.8, 0.52), Vector3(0, 0.4, 0.03), Mats.paint_wood(), 0.008)
	for i in 5:
		b(c, Vector3(0.54, 0.62, 0.02), Vector3(-1.2 + i * 0.6, 0.42, -0.24), Mats.paint_wood(), 0.012)
	b(c, Vector3(3.06, 0.05, 0.62), Vector3(0, 0.83, 0), Mats.flat(Color(0.34, 0.33, 0.3), 0.35), 0.012)
	solid(c, Vector3(3.06, 0.86, 0.62), Vector3(0, 0.43, 0))
	var iron := Mats.flat(Color(0.06, 0.06, 0.06), 0.5, 0.7)
	b(c, Vector3(0.66, 0.1, 0.38), Vector3(0.7, 0.9, 0), Mats.flat(Color(0.35, 0.35, 0.34), 0.35, 0.8), 0.015)
	for x: float in [0.54, 0.86]:
		Geo.add(c, Geo.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.1, 0.0), Vector2(0.1, 0.02), Vector2(0.03, 0.02)]), 16), iron, Vector3(x, 0.95, 0))
	Geo.add(c, Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.14, 0.03), Vector2(0.14, 0.17), Vector2(0.13, 0.17), Vector2(0.125, 0.03), Vector2(0, 0.02)]), 22), Mats.flat(Color(0.42, 0.42, 0.42), 0.3, 0.9), Vector3(0.54, 0.97, 0))
	Geo.add(c, Geo.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.07, 0.03), Vector2(0.085, 0.12), Vector2(0.04, 0.2), Vector2(0.045, 0.24), Vector2(0.03, 0.24)]), 18), Mats.flat(Color(0.25, 0.1, 0.05), 0.5), Vector3(-0.9, 0.855, 0.05))
	b(c, Vector3(1.6, 0.03, 0.26), Vector3(-0.3, 1.62, 0.18), Mats.wood(), 0.005)
	for i in 6:
		Geo.add(c, Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.1), Vector2(0.03, 0.13), Vector2(0, 0.13)]), 12), Mats.flat(Color(0.3, 0.27, 0.2).lerp(Color(0.15, 0.08, 0.05), i / 6.0), 0.35), Vector3(-0.95 + i * 0.24, 1.635, 0.18))
	var fr := piece(Vector3(4.55, 0, 4.5), 90, "Kulkas")
	b(fr, Vector3(0.62, 1.55, 0.6), Vector3(0, 0.8, 0), Mats.flat(Color(0.40, 0.42, 0.36), 0.35), 0.05)
	b(fr, Vector3(0.58, 0.012, 0.02), Vector3(0, 1.12, -0.3), Mats.flat(Color(0.05, 0.05, 0.05)), 0.0)
	b(fr, Vector3(0.025, 0.3, 0.035), Vector3(0.23, 0.92, -0.32), Mats.flat(Color(0.5, 0.5, 0.5), 0.3, 0.9), 0.01)
	solid(fr, Vector3(0.64, 1.6, 0.62), Vector3(0, 0.8, 0))
	var t := _table(Vector3(4.2, 0, 0.85), 0, Vector3(0.95, 0.74, 0.7), Mats.wood())
	Geo.add(t, Geo.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.11, 0.04), Vector2(0.105, 0.045), Vector2(0.045, 0.01), Vector2(0, 0.01)]), 20), Mats.flat(Color(0.5, 0.46, 0.38), 0.3), Vector3(0.2, 0.74, -0.1))
	fuse_spots.append(Vector3(4.0, 0.76, 0.95))
	fuse_spots.append(Vector3(0.45, 0.87, 3.4))


func _hall() -> void:
	_lamp(Vector3(3, 0, 6), 0.9, 5.0)
	_lamp(Vector3(11, 0, 6), 0.9, 5.0)
	var t := _table(Vector3(11.4, 0, 5.24), 180, Vector3(0.9, 0.78, 0.3), Mats.dark_wood())
	_candle(t, Vector3(0.0, 0.78, 0))
	_doll(t, Vector3(0.28, 0.78, 0), 0, Color(0.42, 0.08, 0.06))
	fuse_spots.append(Vector3(11.75, 0.8, 5.25))
	battery_spots.append(Vector3(11.12, 0.8, 5.25))
	for q: Array in [[4.6, 0.4, 0.52, 2], [5.35, 0.3, 0.4, -5], [8.2, 0.44, 0.56, 0], [11.4, 0.5, 0.62, 4]]:
		_frame(Vector3(q[0], 1.7, 5.085), 180, Vector2(q[1], q[2]), Color(0.40, 0.35, 0.26), q[3])
	for q: Array in [[5.4, 0.46, 0.58, -3], [10.5, 0.36, 0.46, 6]]:
		_frame(Vector3(q[0], 1.7, 6.915), 0, Vector2(q[1], q[2]), Color(0.36, 0.32, 0.25), q[3])
	# Karpet lorong
	Geo.add(cur, Geo.box(Vector3(11.5, 0.012, 0.85), 0.004), Mats.cloth("runner", Color(0.20, 0.05, 0.04), 0.65), Vector3(8, 0.006, 6))


func _tv_shape(st: Node3D) -> void:
	b(st, Vector3(0.72, 0.52, 0.42), Vector3(0, 0.77, 0.0), Mats.wood(), 0.03)
	b(st, Vector3(0.52, 0.42, 0.03), Vector3(-0.07, 0.78, -0.205), Mats.flat(Color(0.03, 0.03, 0.03), 0.3), 0.02)
	var screen := Mats.glow(Color(0.5, 0.65, 0.85), 1.6)
	screen.resource_local_to_scene = true
	screen.emission_texture = Mats.noise()
	screen.uv1_scale = Vector3(3, 9, 1)
	Geo.part = "Layar"
	b(st, Vector3(0.45, 0.35, 0.03), Vector3(-0.07, 0.78, -0.215), screen, 0.012)
	for y: float in [0.88, 0.8]:
		b(st, Vector3(0.05, 0.05, 0.02), Vector3(0.275, y, -0.215), Mats.flat(Color(0.35, 0.33, 0.3), 0.4, 0.5), 0.015)
	for x: float in [-1.0, 1.0]:
		b(st, Vector3(0.007, 0.5, 0.007), Vector3(x * 0.14, 1.25, 0.05), Mats.flat(Color(0.4, 0.4, 0.4), 0.3, 0.9), 0.0, Vector3(0, 0, -x * 28))
	var _tv_light := OmniLight3D.new()
	_tv_light.name = "Cahaya"
	_tv_light.position = Vector3(-0.07, 0.8, -0.5)
	_tv_light.light_color = Color(0.45, 0.62, 1.0)
	_tv_light.omni_range = 4.0
	_tv_light.shadow_enabled = true
	st.add_child(_tv_light)
	st.add_child(Bake.speaker("Suara", "tv", -20.0, 2.0))
	touch(st, Vector3(0.8, 0.62, 0.52), Vector3(0, 0.78, -0.02), "Matikan TV")


func _clock_shape(ck: Node3D) -> void:
	b(ck, Vector3(0.46, 1.95, 0.32), Vector3(0, 0.98, 0.04), Mats.dark_wood(), 0.02)
	b(ck, Vector3(0.54, 0.1, 0.4), Vector3(0, 1.98, 0.03), Mats.dark_wood(), 0.03)
	b(ck, Vector3(0.28, 0.85, 0.01), Vector3(0, 0.85, -0.122), Mats.flat(Color(0.02, 0.02, 0.02), 0.1), 0.0)
	var face := CylinderMesh.new()
	face.top_radius = 0.15
	face.bottom_radius = 0.15
	face.height = 0.015
	Geo.add(ck, face, Mats.flat(Color(0.62, 0.56, 0.42), 0.5), Vector3(0, 1.62, -0.125), Vector3(90, 0, 0))
	for l: float in [0.075, 0.12]:
		var hand := group(ck, "JarumJam" if l < 0.1 else "JarumMenit")
		hand.position = Vector3(0, 1.62, -0.137)
		b(hand, Vector3(0.011, l, 0.004), Vector3(0, l * 0.5, 0), Mats.flat(Color.BLACK), 0.0)
	solid(ck, Vector3(0.5, 2, 0.4), Vector3(0, 1, 0.03))


func _fuse_shape(fuse_box: Node3D) -> void:
	b(fuse_box, Vector3(0.46, 0.6, 0.12), Vector3.ZERO, Mats.flat(Color(0.2, 0.22, 0.2), 0.5, 0.6), 0.015)
	b(fuse_box, Vector3(0.38, 0.5, 0.01), Vector3(0, 0, -0.06), Mats.flat(Color(0.05, 0.05, 0.05), 0.6), 0.0)
	b(fuse_box, Vector3(0.44, 0.58, 0.015), Vector3(-0.36, 0, -0.2), Mats.flat(Color(0.2, 0.22, 0.2), 0.5, 0.6), 0.006, Vector3(0, -62, 0))
	for i in 3:
		b(fuse_box, Vector3(0.09, 0.2, 0.02), Vector3((i - 1) * 0.115, 0.04, -0.066), Mats.flat(Color(0.35, 0.32, 0.27), 0.4), 0.008)
	b(fuse_box, Vector3(0.02, 1.35, 0.02), Vector3(0.1, 0.95, 0.03), Mats.flat(Color(0.04, 0.04, 0.04)), 0.0)
	for i in 3:
		Geo.part = "Sekring%d" % (i + 1)
		Geo.add(fuse_box, Geo.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(0, 0.05, 0)]), PackedFloat32Array([0.018, 0.018, 0.018])), Mats.flat(Color(0.8, 0.6, 0.3), 0.3, 0.6), Vector3((i - 1) * 0.115, 0.04, -0.09)).visible = false
	touch(fuse_box, Vector3(0.6, 0.75, 0.3), Vector3.ZERO, "Periksa kotak listrik")
