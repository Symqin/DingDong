extends Node3D
# Potret karakter: godot --path . res://tests/model_shot.tscn -- <folder>
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.025, 0.035)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.3, 0.4, 0.6)
	env.environment.ambient_light_energy = 0.25
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment.ssao_enabled = true
	add_child(env)
	_box(Vector3(6, 0.1, 6), load("res://materials/tegel.tres"), Vector3(0, -0.05, 0))
	_box(Vector3(6, 3, 0.1), load("res://materials/tembok.tres"), Vector3(0, 1.5, 1.2))
	var g: GuestModel = load("res://scenes/characters/guest_model.tscn").instantiate()
	add_child(g)
	var l := SpotLight3D.new()
	l.position = Vector3(-0.7, 1.9, -2.2)
	l.light_energy = 5.0
	l.light_color = Color(1, 0.86, 0.68)
	l.spot_angle = 35
	l.shadow_enabled = true
	add_child(l)
	l.look_at(Vector3(0, 1.0, 0))
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	for s: Array in [["full", Vector3(0.5, 1.1, -2.6), Vector3(0, 0.75, 0), 0], ["face", Vector3(0.1, 1.38, -0.75), Vector3(0, 1.36, 0), 0], ["side", Vector3(-1.5, 1.2, -1.0), Vector3(0, 1.0, 0), 1], ["chase", Vector3(0.7, 1.2, -2.2), Vector3(0, 0.95, 0), 2], ["rage", Vector3(-0.1, 1.3, -0.95), Vector3(0, 1.3, -0.2), 2], ["back", Vector3(0.6, 1.2, 1.0), Vector3(0, 0.9, 0), 0]]:
		cam.position = s[1]
		cam.look_at(s[2])
		g.pose = s[3]
		g.speed = [0.0, 1.2, 3.5][s[3]]
		g.set_rage(1.0 if s[3] == 2 else 0.0)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/model_%s.png" % [out, s[0]])
	get_tree().quit()

func _box(size: Vector3, mat: Material, pos: Vector3) -> void:
	var b := BevelBox.new()
	b.size = size
	b.material_override = mat
	b.position = pos
	add_child(b)
