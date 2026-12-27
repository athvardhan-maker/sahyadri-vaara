extends SceneTree
# CI check: walk the hero through a house door and save a picture from inside

func _initialize() -> void:
	_run()

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await physics_frame
	var player: CharacterBody3D = main.get("player")
	player.global_position = Vector3(23.5, 0.95, 12)
	player.pivot.rotation.y = PI / 2.0
	for i in 10:
		await physics_frame
	Input.action_press("move_forward")
	for i in 80:
		await physics_frame
	Input.action_release("move_forward")
	for i in 30:
		await physics_frame
	var pos := player.global_position
	print("Hero position after walking: ", pos)
	var inside: bool = abs(pos.x - 18.0) < 2.8 and abs(pos.z - 12.0) < 2.4
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://inside.png")
	print("DOOR TEST PASSED" if inside else "DOOR TEST FAILED")

	# walk up the ramp and into the sea fort
	player.global_position = Vector3(-150, 1.5, 170)
	player.pivot.rotation.y = 0.0
	for i in 20:
		await physics_frame
	Input.action_press("move_forward")
	for i in 330:
		await physics_frame
	Input.action_release("move_forward")
	for i in 60:
		await physics_frame
	pos = player.global_position
	print("Hero position at the fort: ", pos)
	var in_fort: bool = pos.z < 153.0 and pos.y > 1.5
	print("FORT TEST PASSED" if in_fort else "FORT TEST FAILED")

	# pictures of the fort and of the old city
	await _picture(player, Vector3(-118, 14, 185), Vector3(-150, 2, 140), "res://fort.png")
	await _picture(player, Vector3(6, 4, 22), Vector3(26, 1, 6), "res://city.png")
	await _picture(player, Vector3(-55, 16, -12), Vector3(-82, 1, -48), "res://village.png")
	await _picture(player, Vector3(12, 8, 162), Vector3(0, 5, 188), "res://temple.png")
	await _picture(player, Vector3(75, 3, 18), Vector3(70, 0, 4), "res://raiders.png")
	await _picture(player, Vector3(1.5, 1.6, 2.5), Vector3(0, 0.6, 0), "res://hero.png", true)
	quit(0 if inside else 1)

func _picture(player: CharacterBody3D, from: Vector3, at: Vector3, path: String, near_hero := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if near_hero:
		player.global_position = Vector3(0, 0.95, 3)
		for i in 20:
			await physics_frame
		from += player.global_position
		at += player.global_position - Vector3(0, 0.5, 0)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(from, at)
	camera.make_current()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	camera.queue_free()
