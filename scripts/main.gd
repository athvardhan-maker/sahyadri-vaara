extends Node3D

const Player := preload("res://scripts/player.gd")
const Dummy := preload("res://scripts/dummy.gd")
const Bandit := preload("res://scripts/bandit.gd")
const Models := preload("res://scripts/models.gd")
const Nature := preload("res://scripts/nature.gd")
const HALF := 200.0  # world is 400 x 400 metres

var player: CharacterBody3D
var region_label: Label
var materials := {}

# Self-made textures, chosen by surface colour; the colour tints the texture
var textures := {
	Color(0.55, 0.15, 0.1): "roof", Color(0.45, 0.2, 0.1): "roof", Color(0.5, 0.35, 0.2): "roof",
	Color(0.65, 0.3, 0.2): "laterite",
	Color(0.3, 0.28, 0.26): "stone", Color(0.6, 0.55, 0.5): "stone", Color(0.3, 0.3, 0.3): "stone",
	Color(0.35, 0.22, 0.12): "wood",
	Color(0.1, 0.4, 0.55): "water", Color(0.6, 0.8, 0.95): "water",
	Color(0.15, 0.4, 0.18): "leaves", Color(0.1, 0.5, 0.2): "leaves", Color(0.5, 0.42, 0.15): "leaves",
	Color(0.1, 0.5, 0.15): "leaves", Color(0.45, 0.7, 0.2): "leaves", Color(0.5, 0.55, 0.2): "leaves",
	Color(0.45, 0.42, 0.25): "ground", Color(0.25, 0.35, 0.18): "ground", Color(0.7, 0.6, 0.45): "ground",
}
var rng := RandomNumberGenerator.new()
var house_spots := []
var nature := Nature.new()
var sun_light: DirectionalLight3D
var world_environment: Environment

func _ready() -> void:
	rng.seed = 7  # same world every run
	# Show a loading message before the world is built
	set_process(false)
	var loading_layer := CanvasLayer.new()
	var loading := Label.new()
	loading.text = "Sahyadri Vaara\nLoading..."
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loading.add_theme_font_size_override("font_size", 40)
	loading_layer.add_child(loading)
	add_child(loading_layer)
	await get_tree().process_frame
	await get_tree().process_frame
	_setup_input()
	_setup_light()
	_build_ground()
	_build_sahyadri()
	_build_konkan()
	_build_old_city()
	_build_vidarbha()
	_build_pilgrim_route()
	_build_river_and_bushes()
	_add_fort()
	_add_village()
	_add_props()
	add_child(nature)
	nature.build()
	_add_water_sound(Vector3(15.5, 2, -145))
	player = Player.new()
	player.position = Vector3(0, 1, 0)
	add_child(player)
	var dummy := Dummy.new()
	dummy.player = player
	dummy.position = Vector3(0, 0.9, -8)
	add_child(dummy)
	var quest := preload("res://scripts/quest.gd").new()
	quest.player = player
	quest.position = Vector3(-4, 0, -5)
	add_child(quest)
	for spot in [Vector3(72, 0.9, 10), Vector3(75, 0.9, -8), Vector3(0, 8.9, -153)]:  # Vidarbha road, fort top
		var bandit := Bandit.new()
		bandit.player = player
		bandit.position = spot
		add_child(bandit)
		bandit.defeated.connect(quest.on_bandit_defeated)
	_setup_hud()
	set_process(true)
	loading_layer.queue_free()
	var extras := preload("res://scripts/extras.gd").new()
	extras.player = player
	add_child(extras)
	if DisplayServer.is_touchscreen_available():
		var touch := preload("res://scripts/touch.gd").new()
		touch.player = player
		add_child(touch)
	_add_box(Vector3(-10, 2.5, 8), Vector3(0.5, 5, 0.5), Color(0.35, 0.22, 0.12))  # mallakhamb
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(extras.on_enemy_defeated)
	# Rakshasa boss and two shadow soldiers
	for data in [[preload("res://scripts/boss.gd"), Vector3(100, 1.45, -90)],
			[preload("res://scripts/bandit.gd"), Vector3(-75, 0.9, 80)],
			[preload("res://scripts/bandit.gd"), Vector3(-70, 0.9, 90)]]:
		var enemy = data[0].new()
		enemy.player = player
		enemy.position = data[1]
		add_child(enemy)
		if data[1].x < 0.0:
			enemy.base_color = Color(0.12, 0.05, 0.2)
		enemy.defeated.connect(extras.on_enemy_defeated)
	var activities := preload("res://scripts/activities.gd").new()
	activities.player = player
	activities.sun = sun_light
	activities.environment = world_environment
	add_child(activities)
	var festival := preload("res://scripts/festival.gd").new()
	festival.position = Vector3(0, 0, 25)
	add_child(festival)
	var life := preload("res://scripts/life.gd").new()
	life.houses = house_spots
	add_child(life)

func _process(_delta: float) -> void:
	region_label.text = "%s\nHealth: %d\nStamina: %d" % [_region_name(player.position), int(player.combat.health), int(player.stamina)]

func _region_name(p: Vector3) -> String:
	if abs(p.x) < 60 and abs(p.z) < 60:
		return "Old City"
	if abs(p.z) >= abs(p.x):
		return "Sahyadri" if p.z < 0 else "Pilgrim Route (peaceful)"
	return "Konkan" if p.x < 0 else "Vidarbha"

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	region_label = Label.new()
	region_label.position = Vector2(20, 20)
	region_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(region_label)

func _setup_input() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S,
		"move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "grab": KEY_E, "heavy": KEY_F, "dodge": KEY_Q,
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[action]
			InputMap.action_add_event(action, ev)

func _setup_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	sun.light_color = Color(1.0, 0.85, 0.6)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 40.0 if OS.has_feature("mobile") else 90.0
	add_child(sun)
	sun_light = sun
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.35, 0.52, 0.75)
	sky_material.sky_horizon_color = Color(0.95, 0.78, 0.58)
	sky_material.ground_horizon_color = Color(0.85, 0.72, 0.58)
	sky_material.ground_bottom_color = Color(0.35, 0.3, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	env.ssr_enabled = true  # water reflections (Forward+ only)
	env.ssao_enabled = true  # visible with the Forward+ renderer on a computer
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.8, 0.68)
	env.fog_sky_affect = 0.2
	env.fog_density = 0.0025
	var world := WorldEnvironment.new()
	world.environment = env
	world_environment = env
	add_child(world)

# ---------- helpers ----------

func _material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.albedo_texture = load("res://assets/textures/%s.png" % textures.get(color, "plaster"))
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * 0.25
		mat.roughness = 0.85
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/textures/%s_n.png" % textures.get(color, "plaster"))
		mat.normal_scale = 1.2
		materials[color] = mat
	return materials[color]

func _add_box(pos: Vector3, size: Vector3, color: Color, solid := true) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color)
	node.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		node.add_child(col)
	add_child(node)
	if solid and size.y >= 1.5:
		_dress(pos, size, color)
	return node

# Stone cladding chosen by what the box is
func _dress(pos: Vector3, size: Vector3, color: Color) -> void:
	if color == Color(0.3, 0.28, 0.26):  # fort walls
		nature.clad(pos, size, Color(0.45, 0.43, 0.4))
	elif color == Color(0.25, 0.35, 0.18):  # hill cliffs
		nature.clad(pos, size, Color(0.4, 0.38, 0.34), 0.9)
	elif color == Color(0.6, 0.55, 0.5):  # temple
		nature.clad(pos, size, Color(0.65, 0.6, 0.52), 0.45, false)
	elif color == Color(0.65, 0.3, 0.2):  # laterite houses
		nature.clad(pos, size, Color(0.62, 0.3, 0.2), 0.4)
	elif color == Color(0.85, 0.72, 0.52) or color == Color(0.7, 0.55, 0.38):  # stone plinth
		nature.clad(Vector3(pos.x, 0.4, pos.z), Vector3(size.x, 0.8, size.z), Color(0.45, 0.4, 0.35), 0.4, false)

func _add_village() -> void:
	var village := Models.spawn(self, "village", Vector3(-80, 0.07, -45), 1.2, 0.0)
	Models.make_solid(village, ["door"], ["ground", "path", "plinth", "base", "tulsi", "lamp", "post", "crown", "eave"])

func _add_props() -> void:
	for spot in [Vector3(-16, 0, 18), Vector3(40, 0, 62), Vector3(-66, 0, -12)]:
		var props := Models.spawn(self, "props", spot, 1.0, 0.0)
		Models.make_solid(props, [], ["crown"])

func _add_wada(pos: Vector3, door_side: float, model_name := "wada") -> void:
	house_spots.append(pos)
	# sunk a little so the plinth is level with the street
	var wada := Models.spawn(self, model_name, pos + Vector3(0, -0.45, 0), 1.35, door_side * PI / 2.0)
	Models.make_solid(wada, ["wada_door", "front_door"], ["foundation", "plinth", "tulsi_plant", "window", "lamp"])
	_furnish(pos, door_side)

func _add_fort() -> void:
	var fort := Models.spawn(self, "fort", Vector3(-150, 0.5, 140), 1.6, 0.0)
	Models.make_solid(fort, ["door", "surrounding_sea"], ["npc", "water", "flag", "shrub", "tulsi"])
	var sea := _add_box(Vector3(-166, 0.03, 140), Vector3(66, 0.04, 70), Color(0.1, 0.4, 0.55), false)
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/water.gdshader")
	(sea.get_child(0) as MeshInstance3D).material_override = water
	# stone ramp from the shore up onto the gatehouse
	var angle := atan(5.0 / 14.0)
	var centre := Vector3(-150, 2.5, 162) - Vector3(0, cos(angle), sin(angle)) * 0.25
	var ramp := _add_box(centre, Vector3(3.5, 0.5, Vector2(14, 5).length()), Color(0.3, 0.28, 0.26))
	ramp.rotation.x = angle

# A hollow house; door_side is +1 (door faces east) or -1 (door faces west)
func _add_house(pos: Vector3, wall: Color, roof: Color, door_side: float) -> void:
	house_spots.append(pos)
	# back wall and two side walls
	_add_box(pos + Vector3(-door_side * 2.8, 1.5, 0), Vector3(0.4, 3, 5), wall)
	for z in [-2.3, 2.3]:
		_add_box(pos + Vector3(0, 1.5, z), Vector3(5.2, 3, 0.4), wall)
	# front wall on both sides of the door, and the beam above it
	for z in [-1.7, 1.7]:
		_add_box(pos + Vector3(door_side * 2.8, 1.5, z), Vector3(0.4, 3, 1.6), wall)
	_add_box(pos + Vector3(door_side * 2.8, 2.7, 0), Vector3(0.4, 0.6, 1.8), Color(0.35, 0.22, 0.12))
	_add_box(pos + Vector3(0, 3.2, 0), Vector3(6, 0.4, 5), roof)
	_furnish(pos, door_side)

func _furnish(pos: Vector3, door_side: float) -> void:
	# inside: red floor, mat, cot, brass samai, water pot
	_add_box(pos + Vector3(0, 0.02, 0), Vector3(5.2, 0.04, 4.2), Color(0.5, 0.12, 0.08), false)
	_add_box(pos + Vector3(0, 0.06, 0.2), Vector3(1.8, 0.03, 1.4), Color(0.8, 0.65, 0.3), false)
	_add_box(pos + Vector3(-door_side * 1.7, 0.45, -1.3), Vector3(1.6, 0.25, 1.0), Color(0.4, 0.22, 0.1), false)
	_add_box(pos + Vector3(-door_side * 2.2, 0.5, 1.5), Vector3(0.12, 1.0, 0.12), Color(0.95, 0.72, 0.15), false)
	_add_box(pos + Vector3(-door_side * 2.2, 1.08, 1.5), Vector3(0.32, 0.12, 0.32), Color(1.0, 0.8, 0.3), false)
	_add_box(pos + Vector3(door_side * 1.9, 0.3, 1.5), Vector3(0.55, 0.6, 0.55), Color(0.6, 0.3, 0.2), false)
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3(-door_side * 1.5, 2.2, 0.5)
	lamp.light_color = Color(1.0, 0.75, 0.45)
	lamp.omni_range = 4.5
	add_child(lamp)

func _add_tree(pos: Vector3, leaves: Color) -> void:
	_add_box(pos + Vector3(0, 1.5, 0), Vector3(0.5, 3, 0.5), Color(0.35, 0.22, 0.12))
	nature.add_clump(pos + Vector3(0, 3.8, 0), Vector3(1.9, 1.5, 1.9), leaves)
	nature.add_clump(pos + Vector3(rng.randf_range(-1, 1), 3.0, rng.randf_range(-1, 1)), Vector3(1.3, 1.0, 1.3), leaves)
	nature.add_clump(pos + Vector3(rng.randf_range(-0.6, 0.6), 4.8, rng.randf_range(-0.6, 0.6)), Vector3(1.2, 1.1, 1.2), leaves)

func _scatter_trees(x_min: float, x_max: float, z_min: float, z_max: float, count: int, leaves: Color) -> void:
	for i in count:
		_add_tree(Vector3(rng.randf_range(x_min, x_max), 0, rng.randf_range(z_min, z_max)), leaves)

func _add_water_sound(pos: Vector3) -> void:
	var stream: AudioStreamWAV = load("res://assets/sfx/water.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream
	audio.position = pos
	audio.unit_size = 8.0
	audio.max_distance = 60.0
	add_child(audio)
	audio.play()

# ---------- world ----------

func _build_ground() -> void:
	_add_box(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color(0.45, 0.42, 0.25))
	# Boundary walls so the player cannot fall off
	for side in [-1, 1]:
		_add_box(Vector3(side * HALF, 3, 0), Vector3(1, 6, HALF * 2), Color(0.3, 0.3, 0.3)).add_to_group("no_climb")
		_add_box(Vector3(0, 3, side * HALF), Vector3(HALF * 2, 6, 1), Color(0.3, 0.3, 0.3)).add_to_group("no_climb")

func _build_sahyadri() -> void:
	var stone := Color(0.3, 0.28, 0.26)
	# Hill fort: flat hilltop, walkable ramp, walls
	_add_box(Vector3(0, 4, -150), Vector3(30, 8, 30), Color(0.25, 0.35, 0.18))
	var angle := atan(8.0 / 22.0)
	var ramp_pos := Vector3(0, 4, -124) - Vector3(0, cos(angle), sin(angle)) * 0.5
	var ramp := _add_box(ramp_pos, Vector3(6, 1, Vector2(22, 8).length()), stone)
	ramp.rotation.x = angle
	for x in [-14.0, 14.0]:
		_add_box(Vector3(x, 9.5, -150), Vector3(1.5, 3, 30), stone)
	_add_box(Vector3(0, 9.5, -164), Vector3(30, 3, 1.5), stone)
	# Waterfall (visual only)
	_add_box(Vector3(15.2, 4, -145), Vector3(0.2, 8, 4), Color(0.6, 0.8, 0.95), false)
	_scatter_trees(-90, -20, -190, -75, 110, Color(0.15, 0.4, 0.18))
	_scatter_trees(32, 90, -190, -75, 100, Color(0.15, 0.4, 0.18))

func _build_river_and_bushes() -> void:
	var river := _add_box(Vector3(22, 0.06, -128), Vector3(11, 0.04, 116), Color(0.1, 0.4, 0.55), false)
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/water.gdshader")
	(river.get_child(0) as MeshInstance3D).material_override = water
	for i in 260:  # thick bushes on both banks
		var x := 22.0 + (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(5.5, 9.0)
		var s := rng.randf_range(0.5, 1.2)
		nature.add_clump(Vector3(x, s * 0.5, rng.randf_range(-185, -70)), Vector3(s, s * 0.8, s), Color(0.28, 0.48, 0.12))
	var added := 0
	while added < (200 if OS.has_feature("mobile") else 500):
		var pos := Vector3(rng.randf_range(-170, 195), 0, rng.randf_range(-195, 195))
		var in_town: bool = abs(pos.x) < 60 and abs(pos.z) < 60
		if (pos.x < -112 and pos.z > 100) or (pos.x < -52 and pos.x > -108 and pos.z < -18 and pos.z > -72) or in_town or abs(pos.x) < 9 or (pos.x > 14 and pos.x < 30 and pos.z < -70):
			continue
		var s := rng.randf_range(0.3, 0.9)
		nature.add_clump(pos + Vector3.UP * s * 0.4, Vector3(s, s * 0.7, s), Color(0.2, 0.38, 0.1))
		added += 1

func _build_konkan() -> void:
	var sea := _add_box(Vector3(-185, 0.02, 0), Vector3(28, 0.04, 300), Color(0.1, 0.4, 0.55), false)
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/water.gdshader")
	(sea.get_child(0) as MeshInstance3D).material_override = water
	for z in [-30, 0, 30]:
		_add_house(Vector3(-120, 0, z), Color(0.65, 0.3, 0.2), Color(0.55, 0.15, 0.1), 1.0)
	for x in 3:
		for z in 4:  # paddy fields
			_add_box(Vector3(-95 + x * 9, 0.05, 45 + z * 9), Vector3(8, 0.1, 8), Color(0.45, 0.7, 0.2), false)
	_scatter_trees(-168, -130, -150, 95, 90, Color(0.1, 0.5, 0.2))

func _build_old_city() -> void:
	# Wadas along two streets
	for x in [-35, -18, 18, 35]:
		for z in [-30, -12, 12, 30]:
			var door := 1.0 if (x == -35 or x == 18) else -1.0  # face the street
			_add_wada(Vector3(x, 0, z), door, "sv_wada" if (z == 12 or z == -30) else "wada")
	# Tulsi Vrindavan
	_add_box(Vector3(5, 0.6, -5), Vector3(1.2, 1.2, 1.2), Color(0.9, 0.85, 0.75))
	_add_box(Vector3(5, 1.5, -5), Vector3(0.6, 0.6, 0.6), Color(0.1, 0.5, 0.15), false)

func _build_vidarbha() -> void:
	for x in 4:
		for z in 4:  # cotton and soybean fields
			var color := Color(0.75, 0.72, 0.6) if (x + z) % 2 == 0 else Color(0.5, 0.55, 0.2)
			_add_box(Vector3(80 + x * 12, 0.05, -20 + z * 12), Vector3(11, 0.1, 11), color, false)
	for z in [-45, 45]:
		_add_wada(Vector3(100, 0, z), -1.0, "sv_wada")
	_scatter_trees(135, 195, -150, 150, 90, Color(0.5, 0.42, 0.15))  # dry forest

func _build_pilgrim_route() -> void:
	_add_box(Vector3(0, 0.03, 110), Vector3(8, 0.06, 140), Color(0.7, 0.6, 0.45), false)  # road
	for z in range(60, 170, 15):  # saffron flags
		for x in [-6, 6]:
			_add_box(Vector3(x, 2, z), Vector3(0.15, 4, 0.15), Color(0.35, 0.22, 0.12))
			_add_box(Vector3(x + 0.6, 3.6, z), Vector3(1.2, 0.7, 0.05), Color(1.0, 0.45, 0.0), false)
	# Temple with shikhara, facing the pilgrims
	Models.make_solid(Models.spawn(self, "temple", Vector3(0, 0, 188), 2.5, PI), [], [])
