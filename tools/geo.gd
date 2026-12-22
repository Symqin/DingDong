class_name Geo
## Pembuat mesh prosedural: kotak bersudut halus, permukaan parametrik, tabung, dan pita.

static var part := ""    # nama node berikutnya (sekali pakai)
static var scope := ""   # awalan nama berkas mesh
static var _count := {}


## Penanda kotak: Geo.add mengubahnya menjadi node BevelBox yang bisa diedit.
static func box(size: Vector3, bevel := 0.012) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set_meta("box", [size, bevel])
	return m


static func merge(meshes: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for m: ArrayMesh in meshes:
		st.append_from(m, 0, Transform3D.IDENTITY)
	return st.commit()


## Permukaan dari fn(u, v) -> Vector3; u melingkar tertutup bila wrap.
static func surface(fn: Callable, nu: int, nv: int, wrap := true, uvfn := Callable()) -> ArrayMesh:
	var p: Array[PackedVector3Array] = []
	var center: PackedVector3Array = []
	for j in nv + 1:
		var row := PackedVector3Array()
		var c := Vector3.ZERO
		for i in nu + 1:
			var q: Vector3 = fn.call(float(i) / nu, float(j) / nv)
			row.append(q)
			c += q
		p.append(row)
		center.append(c / (nu + 1))
	var normals: Array[PackedVector3Array] = []
	var vote := 0.0
	for j in nv + 1:
		var row := PackedVector3Array()
		for i in nu + 1:
			var ia := i - 1
			var ib := i + 1
			if wrap:
				ia = (i - 1 + nu) % nu
				ib = (i + 1) % nu
			else:
				ia = maxi(ia, 0)
				ib = mini(ib, nu)
			var du := p[j][ib] - p[j][ia]
			var dv := p[mini(j + 1, nv)][i] - p[maxi(j - 1, 0)][i]
			var n := du.cross(dv)
			if n.length_squared() < 1e-16:
				n = Vector3.ZERO
			else:
				n = n.normalized()
				vote += n.dot(p[j][i] - center[j])
			row.append(n)
		normals.append(row)
	var sgn := 1.0 if vote >= 0.0 else -1.0
	for j: int in [0, nv]:
		var k := 1 if j == 0 else nv - 1
		var out := (center[j] - center[k]).normalized()
		for i in nu + 1:
			if normals[j][i] == Vector3.ZERO:
				normals[j][i] = out * sgn
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			verts.append(p[j][i])
			norms.append(normals[j][i] * sgn)
			var u := float(i) / nu
			var v := float(j) / nv
			if uvfn.is_valid():
				var d: Vector3 = uvfn.call(u, v)
				uvs.append(Vector2(d.x, d.y))
				uv2.append(Vector2(d.z, 0))
			else:
				uvs.append(Vector2(u, v))
				uv2.append(Vector2.ZERO)
	var w := nu + 1
	for j in nv:
		for i in nu:
			var a := j * w + i
			for t: Array in [[a, a + 1, a + w + 1], [a, a + w + 1, a + w]]:
				var g := (verts[t[1]] - verts[t[0]]).cross(verts[t[2]] - verts[t[0]])
				if g.dot(norms[t[0]] + norms[t[1]] + norms[t[2]]) > 0.0:
					idx.append_array([t[0], t[2], t[1]])
				else:
					idx.append_array([t[0], t[1], t[2]])
	return _mesh(verts, norms, uvs, uv2, idx)


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Benda putar dari profil (radius, tinggi).
static func lathe(profile: PackedVector2Array, seg := 24) -> ArrayMesh:
	return surface(func(u: float, v: float) -> Vector3:
		var q := sample2(profile, v)
		return Vector3(cos(u * TAU) * q.x, q.y, sin(u * TAU) * q.x), seg, (profile.size() - 1) * 3)


static func sample2(a: PackedVector2Array, t: float) -> Vector2:
	var f := clampf(t, 0, 1) * (a.size() - 1)
	var i := mini(int(f), a.size() - 2)
	return a[i].lerp(a[i + 1], f - i)


## Tabung sepanjang titik; radii.x = jari-jari, radii.y dipakai untuk lipatan kain.
static func tube(points: PackedVector3Array, radii: PackedFloat32Array, seg := 14, folds := 0.0) -> ArrayMesh:
	var curve := Curve3D.new()
	var n := points.size()
	for i in n:
		var t := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -t, t)
	var total := curve.get_baked_length()
	return surface(func(u: float, v: float) -> Vector3:
		var d := v * total
		var c := curve.sample_baked(d, true)
		var tan := (curve.sample_baked(minf(d + 0.004, total)) - curve.sample_baked(maxf(d - 0.004, 0))).normalized()
		var ref := Vector3.FORWARD if absf(tan.z) < 0.8 else Vector3.UP
		var x := tan.cross(ref).normalized()
		var y := tan.cross(x)
		var f := v * (n - 1)
		var i := mini(int(f), n - 2)
		var r := lerpf(radii[i], radii[i + 1], smoothstep(0.0, 1.0, f - i))
		r *= 1.0 + folds * sin(u * TAU * 7.0 + v * 2.0) * v
		return c + (x * cos(u * TAU) + y * sin(u * TAU)) * r, seg, (n - 1) * 5)


## Gabungan pita tipis (rambut). Tiap jalur: {p: titik, n: normal, w: lebar, id}.
static func ribbons(strands: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for s: Dictionary in strands:
		var pts: PackedVector3Array = s.p
		var nor: PackedVector3Array = s.n
		var m := pts.size()
		var base := v.size()
		for k in m:
			var t := float(k) / (m - 1)
			var tan := (pts[mini(k + 1, m - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var side := tan.cross(nor[k]).normalized()
			var w: float = s.w * (1.0 - pow(t, 4.0) * 0.95)
			for e in 3:
				var o := e - 1.0
				v.append(pts[k] + side * o * w * 0.5 - nor[k] * absf(o) * w * 0.18)
				nn.append((nor[k] + side * o * 0.55).normalized())
				uv.append(Vector2(float(s.id) + e * 0.15, t))
		for k in m - 1:
			for e in 2:
				var a := base + k * 3 + e
				idx.append_array([a, a + 1, a + 4, a, a + 4, a + 3])
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	return _mesh(v, nn, uv, uv2, idx)


static func add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D
	var longest := 0.0
	if mesh.has_meta("box"):
		var d: Array = mesh.get_meta("box")
		var bb := BevelBox.new()
		bb.size = d[0]
		bb.bevel = d[1]
		mi = bb
		longest = d[0][d[0].max_axis_index()]
	else:
		mi = MeshInstance3D.new()
		longest = mesh.get_aabb().get_longest_axis_size()
		if mesh is ArrayMesh and mesh.resource_path == "":
			var key := (scope + "_" + (part if part != "" else "bentuk")).to_snake_case().replace(" ", "_")
			_count[key] = _count.get(key, 0) + 1
			var path := "res://meshes/%s%s.res" % [key, "" if _count[key] == 1 else "_%d" % _count[key]]
			ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
			mesh.take_over_path(path)
		mi.mesh = mesh
	mi.name = part if part != "" else ("Kotak" if mesh.has_meta("box") else "Bentuk")
	part = ""
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	# Benda mungil tidak perlu ikut digambar ke peta bayangan.
	if longest < 0.13:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi, true)
	return mi
