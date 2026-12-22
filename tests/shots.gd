extends Node
# Potret ruangan: godot --path . res://tests/shots.tscn -- <folder> <grup>
var m: Main
var out := ""
func snap(n: String, wait := 0.7) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print(n, " fps=", Engine.get_frames_per_second())
func view(n: String, p: Vector3, yaw: float, pitch := -0.08) -> void:
	m.player.global_position = p
	m.player.face(deg_to_rad(yaw), pitch)
	await snap(n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	get_tree().root.set_meta("testing", true)
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m._next_thunder = 999.0
	if a[1] == "menu":
		await snap("menu", 3.5)
		m.start(1)
		m.player.control = false
		m._next_thunder = 999.0
		await get_tree().create_timer(1.8).timeout
		await view("a1_child", Vector3(11, 0.05, 8), -140)
		await view("a1_family", Vector3(6.9, 0.05, 10.8), -40)
		await view("a1_living", Vector3(5, 0.05, 10.4), 65)
		await view("a1_hall", Vector3(1, 0.05, 6), -90)
		m._bell_rung = true
		m.guest.position = Vector3(3, 0, 13.35)
		m.guest.rotation.y = 0
		m.guest.visible = true
		m._peep()
		await snap("a1_peep", 1.8)
		await snap("a1_peep2", 2.7)
	else:
		m.start(2)
		m._next_thunder = 999.0
		m.player.control = false
		m.player.set_torch(true)
		await get_tree().create_timer(1.8).timeout
		await view("a2_living", Vector3(4.6, 0.05, 10.6), 60)
		await view("a2_kitchen", Vector3(3.2, 0.05, 4.6), 30)
		await view("a2_parents", Vector3(12, 0.05, 4.2), -45)
		await view("a2_storage", Vector3(6.2, 0.05, 4.2), -50)
		await view("a2_bath", Vector3(10.2, 0.05, 4.2), 25)
		# Kilau sekring: dilihat langsung, dari jauh, dan dari pinggir pandangan.
		m.fuse_nodes[0].global_position = m.house.fuse_spots[0] + Vector3(0, 0.02, 0)
		m.fuse_nodes[1].global_position = m.house.fuse_spots[7] + Vector3(0, 0.02, 0)
		m.fuse_nodes[2].global_position = m.house.fuse_spots[2] + Vector3(0, 0.02, 0)
		await view("a3_dekat", Vector3(4.6, 0.05, 10.0), -145, -0.25)
		await view("a3_pinggir", Vector3(4.6, 0.05, 10.0), -175, -0.1)
		m.player.set_torch(false)
		await view("a3_jauh", Vector3(6.0, 0.05, 6), -90, -0.08)
		await view("a3_lantai", Vector3(11.6, 0.05, 8), -135, -0.4)
		m.player.set_torch(true)
		m.guest.visible = true
		m.guest.position = Vector3(8.6, 0, 6)
		m.guest.rotation.y = deg_to_rad(90)
		await view("a2_guest", Vector3(5.6, 0.05, 6), -90, 0.0)
		m.player.set_torch(false)
		await view("a2_dark", Vector3(9.4, 0.05, 10.8), 50)
		# Tanda bahaya: Tamu di kiri, belakang, dan jauh (tanpa tanda).
		m.guest.state = Guest.State.PATROL
		m.guest.set_physics_process(false)
		m.guest.set_process(false)
		for v: Array in [["a4_kiri", Vector3(5.6, 0, 3.5)], ["a4_belakang", Vector3(3.0, 0, 6.0)], ["a4_jauh", Vector3(14.8, 0, 6)]]:
			m.guest.global_position = v[1]
			m.player.global_position = Vector3(5.6, 0.05, 6)
			m.player.face(deg_to_rad(-90), -0.05)
			await get_tree().create_timer(1.6).timeout
			while m.player.danger > 0.15 and m.player.beat < 0.8:
				await get_tree().process_frame
			await snap(v[0], 0.02)
		m.guest.state = Guest.State.SCRIPT
		m.guest.set_physics_process(true)
		m.guest.set_process(true)
		m.guest.position = Vector3(2.0, 0, 9.9)
		m.player.enter(m.house.hides[0])
		await snap("a2_hide", 1.0)
		m.over = false
		m.act = 2
		m.guest.position = Vector3(4.2, 0, 7.8)
		m._caught()
		await snap("a2_caught", 0.8)
	get_tree().quit()
