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
	quit(0 if inside else 1)
