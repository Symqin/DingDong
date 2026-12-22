@tool
class_name BevelBox
extends MeshInstance3D
## Kotak bersudut halus. Ubah Size dan Bevel di Inspector; mesh dibuat ulang otomatis.
## UV memakai satuan meter dan mengikuti sisi terpanjang (arah serat kayu).

@export var size := Vector3.ONE:
	set(v):
		size = v
		_rebuild()
@export_range(0.0, 0.2, 0.001) var bevel := 0.01:
	set(v):
		bevel = v
		_rebuild()

static var _cache := {}


func _ready() -> void:
	_rebuild()


func _validate_property(p: Dictionary) -> void:
	# Mesh adalah turunan dari Size dan Bevel, jadi tidak ikut disimpan ke scene.
	if p.name == "mesh":
		p.usage = PROPERTY_USAGE_NONE


func _rebuild() -> void:
	if is_node_ready() or is_inside_tree():
		mesh = make(size, bevel)


static func make(s: Vector3, b: float) -> ArrayMesh:
	var key := "%.3v|%.3f" % [s, b]
	if not _cache.has(key):
		_cache[key] = _build(s, b)
	return _cache[key]


static func _build(full: Vector3, bevel_: float) -> ArrayMesh:
	var h := full * 0.5
	var b := minf(bevel_, minf(h.x, minf(h.y, h.z)) * 0.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := full.max_axis_index()
	# Titik di sudut s pada muka sumbu a: [posisi, normal, uv].
	var vert := func(s: Vector3, a: int) -> Array:
		var p := Vector3(s.x * (h.x - b), s.y * (h.y - b), s.z * (h.z - b))
		p[a] = s[a] * h[a]
		var n := Vector3.ZERO
		n[a] = s[a]
		var u := long if long != a else (a + 1) % 3
		return [p, n, Vector2(p[u], p[3 - a - u])]
	for a in 3:
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for sa: float in [-1.0, 1.0]:
			var c: Array = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3.ZERO
				s[a] = sa
				s[u] = k.x
				s[v] = k.y
				c.append(vert.call(s, a))
			_tri(st, c[0], c[1], c[2])
			_tri(st, c[0], c[2], c[3])
	if b > 0.0005:
		for a in 3:
			var u := (a + 1) % 3
			var v := (a + 2) % 3
			for su: float in [-1.0, 1.0]:
				for sv: float in [-1.0, 1.0]:
					var s0 := Vector3.ZERO
					s0[a] = -1.0
					s0[u] = su
					s0[v] = sv
					var s1 := s0
					s1[a] = 1.0
					_tri(st, vert.call(s0, u), vert.call(s1, u), vert.call(s1, v))
					_tri(st, vert.call(s0, u), vert.call(s1, v), vert.call(s0, v))
		for i in 8:
			var s := Vector3(-1 if i & 1 else 1, -1 if i & 2 else 1, -1 if i & 4 else 1)
			_tri(st, vert.call(s, 0), vert.call(s, 1), vert.call(s, 2))
	return st.commit()


static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	var g: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	for p: Array in ([a, c, b] if g.dot(a[1] + b[1] + c[1]) > 0.0 else [a, b, c]):
		st.set_normal(p[1])
		st.set_uv(p[2])
		st.add_vertex(p[0])
