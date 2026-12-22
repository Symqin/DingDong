class_name BakeGuest
extends Node3D
## Merakit Tamu dari dua model CC0 VRoid di tools/model_tamu:
## badan, wajah, dan gaun dari badan.vrm; rambut panjang dan pita dari rambut.vrm.
## Hanya dipakai tools/bake.gd (-- tamu --timpa). Teksturnya dari tools/tekstur_tamu.py.

const SKALA := 0.92
## Ekspresi yang dipakai: nama -> nomor urut di badan.vrm (Godot tidak membaca nama aslinya).
const SHAPES := {MTH_Fun = 30, MTH_Joy = 31, MTH_A = 37, MTH_Up = 26, EYE_Surprised = 21, EYE_Close = 13, BRW_Angry = 6, BRW_Sorrow = 9, HA_Fung1 = 43, HA_Fung2 = 46}

var _skel: Skeleton3D


func build() -> void:
	var a := _load("res://tools/model_tamu/badan.vrm")
	var b := _load("res://tools/model_tamu/rambut.vrm")
	_skel = a.find_children("*", "Skeleton3D", true, false)[0]
	var bs: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	_skel.name = "Rangka"
	var src := {}
	for m: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		src[String(m.name).left(4)] = m
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		src["B" + String(m.name).left(4)] = m
	var offset := _skel.get_bone_global_rest(_skel.find_bone("J_Bip_C_Head")).origin - bs.get_bone_global_rest(bs.find_bone("J_Bip_C_Head")).origin

	var face: Array = []
	for s: Array in [[0, "mulut"], [1, "putih_mata"], [5, "iris"], [7, "wajah"], [8, "wajah"], [2, "garis_mata"], [3, "bulu_mata"], [4, "alis"]]:
		face.append([src["Face"], [s[0]], s[1], Callable()])
	var body: Array = [[src["Body"], [0, 1, 2, 3], "kulit", Callable()]]
	var dress: Array = [[src["Body"], [4], "gaun", func(p: Vector3) -> Vector3:
		# Rok dipanjangkan sampai betis.
		return Vector3(p.x, 0.92 - (0.92 - p.y) * 1.62, p.z) if p.y < 0.92 else p]]
	var bow: Array = [[src["BBody"], [5], "pita", func(p: Vector3) -> Vector3: return p + offset + Vector3(0, 0.0, -0.012)]]
	var longer := func(p: Vector3) -> Vector3:
		p += offset
		if p.y < 1.40:
			p.y = 1.40 - (1.40 - p.y) * 1.5
		return p
	var hair: Array = [[src["BHair"], range(0, 46), "rambut", longer], [src["BBody"], [8], "rambut_belakang", longer]]

	var old := _skel.get_children()
	_skel.get_parent().remove_child(_skel)
	add_child(_skel)
	_skel.owner = null
	_skel.scale = Vector3.ONE * SKALA
	var skin := _skel.create_skin_from_rest_transforms()
	_emit("Wajah", face, skin, bs)
	_emit("Badan", body, skin, bs)
	_emit("Gaun", dress, skin, bs)
	_emit("Pita", bow, skin, bs)
	_emit("Rambut", hair, skin, bs)
	for c in old:
		c.free()
	var head := BoneAttachment3D.new()
	head.name = "Kepala"
	_skel.add_child(head)
	head.bone_name = "J_Bip_C_Head"
	var fill := OmniLight3D.new()
	fill.name = "CahayaWajah"
	fill.light_color = Color(0.72, 0.78, 1.0)
	fill.light_energy = 0.26
	fill.omni_range = 1.2
	fill.position = Vector3(-0.25, 1.35, -0.7)
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
	a.free()
	b.free()


func _load(path: String) -> Node:
	var d := GLTFDocument.new()
	var s := GLTFState.new()
	d.append_from_buffer(FileAccess.get_file_as_bytes(path), "", s)
	return d.generate_scene(s)


func _mat(key: String) -> ShaderMaterial:
	var tex: Texture2D = load("res://textures/tamu/%s.png" % key)
	if key in ["putih_mata", "iris"]:
		return Mats.shader("tamu_" + key, "anime_mata", {tex = tex, is_iris = key == "iris"})
	# Diredupkan supaya setara dengan tembok dan perabot rumah yang kusam.
	var p := {tex = tex, tint = Color(0.70, 0.68, 0.64)}
	match key:
		"kulit": p.tint = Color(0.66, 0.66, 0.66)
		"pita": p.tint = Color(0.85, 0.80, 0.78)
		"wajah": p.merge({edge = -0.25, tint = Color(0.72, 0.71, 0.70)}, true)
		"garis_mata", "bulu_mata", "alis": p.cutoff = 0.35
		"gaun": p.merge({sway_top = 0.8, sway = 0.6})
		"rambut", "rambut_belakang": p.merge({sway_top = 1.4, sway = 1.0, tint = Color(0.72, 0.68, 0.70), shade = Color(0.42, 0.38, 0.55)}, true)
	var m := Mats.shader("tamu_" + key, "anime_tekstur", p)
	if key in ["wajah", "kulit", "gaun", "pita", "rambut"] and m.next_pass == null:
		m.next_pass = Mats.shader("tamu_garis_tepi", "outline", {width = 0.0016})
		ResourceSaver.save(m)
	return m


## Gabungkan surface sumber yang bahannya sama, buang titik tak terpakai, dan ikat ke satu kerangka.
func _emit(title: String, parts: Array, skin: Skin, other: Skeleton3D) -> void:
	var out := ArrayMesh.new()
	var mode: int = (parts[0][0] as MeshInstance3D).mesh.blend_shape_mode
	var keep := []
	if title == "Wajah":
		var fm: ArrayMesh = parts[0][0].mesh
		out.blend_shape_mode = mode as Mesh.BlendShapeMode
		for s: String in SHAPES:
			assert(SHAPES[s] < fm.get_blend_shape_count())
			keep.append(SHAPES[s])
			out.add_blend_shape(s)
	for part: Array in parts:
		var mi: MeshInstance3D = part[0]
		var am: ArrayMesh = mi.mesh
		var skel := other if mi.get_parent() == other else _skel
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var uv := PackedVector2Array()
		var bones := PackedInt32Array()
		var wei := PackedFloat32Array()
		var idx := PackedInt32Array()
		var shapes := []
		for k in keep:
			shapes.append([PackedVector3Array(), PackedVector3Array()])
		for si: int in part[1]:
			var arr := am.surface_get_arrays(si)
			var bl := am.surface_get_blend_shape_arrays(si)
			var map := {}
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var per: int = arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size()
			for t in range(0, ind.size(), 3):
				if title == "Badan" and _hidden(arr[Mesh.ARRAY_VERTEX], ind, t):
					continue
				for c in 3:
					var v := ind[t + c]
					if not map.has(v):
						map[v] = pos.size()
						var p: Vector3 = arr[Mesh.ARRAY_VERTEX][v]
						if part[3].is_valid():
							p = part[3].call(p)
						pos.append(p)
						nor.append(arr[Mesh.ARRAY_NORMAL][v])
						uv.append(arr[Mesh.ARRAY_TEX_UV][v])
						if title == "Rambut":
							# Ujung rambut mengikuti punggung, bukan kepala, supaya tidak menembus badan.
							var k := smoothstep(1.42, 1.20, p.y) * 0.85
							bones.append_array([_skel.find_bone("J_Bip_C_Head"), _skel.find_bone("J_Bip_C_UpperChest"), 0, 0])
							wei.append_array([1.0 - k, k, 0.0, 0.0])
						else:
							for q in 4:
								bones.append(_bone(mi.skin, skel, arr[Mesh.ARRAY_BONES][v * per + q]))
								wei.append(arr[Mesh.ARRAY_WEIGHTS][v * per + q])
						for k in keep.size():
							shapes[k][0].append(bl[keep[k]][Mesh.ARRAY_VERTEX][v])
							shapes[k][1].append(bl[keep[k]][Mesh.ARRAY_NORMAL][v])
					idx.append(map[v])
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		o[Mesh.ARRAY_VERTEX] = pos
		o[Mesh.ARRAY_NORMAL] = nor
		o[Mesh.ARRAY_TEX_UV] = uv
		o[Mesh.ARRAY_BONES] = bones
		o[Mesh.ARRAY_WEIGHTS] = wei
		o[Mesh.ARRAY_INDEX] = idx
		var bs: Array[Array] = []
		for s: Array in shapes:
			var ba := []
			ba.resize(Mesh.ARRAY_MAX)
			ba[Mesh.ARRAY_VERTEX] = s[0]
			ba[Mesh.ARRAY_NORMAL] = s[1]
			bs.append(ba)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, bs)
		out.surface_set_name(out.get_surface_count() - 1, part[2])
		out.surface_set_material(out.get_surface_count() - 1, _mat(part[2]))
	var path := "res://meshes/tamu_%s.res" % title.to_lower()
	ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	out.take_over_path(path)
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = out
	mi.skin = skin
	_skel.add_child(mi)
	mi.skeleton = NodePath("..")


## Bagian badan yang selalu tertutup gaun tidak disertakan.
func _hidden(v: PackedVector3Array, ind: PackedInt32Array, t: int) -> bool:
	for c in 3:
		var p := v[ind[t + c]]
		if p.y > 0.78 and p.y < 1.30 and absf(p.x) < 0.2:
			return true
	return false


func _bone(skin: Skin, skel: Skeleton3D, bind: int) -> int:
	var n := skin.get_bind_name(bind)
	if n == &"":
		n = skel.get_bone_name(skin.get_bind_bone(bind))
	return maxi(_skel.find_bone(n), 0)
