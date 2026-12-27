extends Node3D
# Character look, fighting styles, archery, fishing, weaving, mallakhamb, decorations

# name, damage, reach, attack time, block damage taken, weapon length
const STYLES := [
	["Mardani Khel", 1.0, 2.6, 1.0, 0.2, 1.0],
	["Kalaripayattu", 0.9, 2.4, 0.75, 0.25, 0.8],
	["Silambam", 0.9, 3.4, 1.0, 0.2, 1.8],
	["Gatka", 0.8, 2.5, 0.65, 0.2, 0.9],
	["Thang-Ta", 1.1, 2.9, 1.0, 0.2, 1.3],
	["Cheibi Gad-ga", 1.0, 2.7, 0.9, 0.15, 1.0],
	["Pari-Khanda", 1.0, 2.6, 1.0, 0.1, 1.0],
	["Kathi Samu", 1.3, 2.8, 1.15, 0.2, 1.2],
	["Sqay", 1.0, 2.5, 0.8, 0.2, 0.85],
	["Lathi Khela", 0.95, 3.2, 0.95, 0.2, 1.6],
	["Paika Akhada", 1.15, 2.8, 1.0, 0.15, 1.2],
	["Malla Yuddha", 1.5, 1.8, 1.1, 0.3, 0.15],
]
const Models := preload("res://scripts/models.gd")
const TARGET := Vector3(8, 1.5, -22)
const LOOM := Vector3(10, 0, 38)
const POLE := Vector3(-10, 0, 8)

var player: CharacterBody3D
var rng := RandomNumberGenerator.new()
var female := false
var skirt: Node3D
var nath: Node3D
var style := 0
var unlocked := 1
var kills := 0
var skill := 0
var arrow_score := 0
var fish := 0
var threads := 0
var pole_done := false
var fishing_time := 0.0
var time := 0.0
var dancers := []
var note := Label.new()
var note_time := 0.0
var talwar_parts := []
var lathi := Node3D.new()

func _ready() -> void:
	_build_look()
	_build_lathi()
	var gold := Color(0.95, 0.72, 0.15)
	# Archery target
	_box(self, TARGET, Vector3(1.6, 1.6, 0.2), Color.WHITE)
	_box(self, TARGET + Vector3(0, 0, 0.12), Vector3(0.9, 0.9, 0.05), Color(0.8, 0.1, 0.1))
	_box(self, TARGET + Vector3(0, 0, 0.16), Vector3(0.3, 0.3, 0.05), gold)
	_sign(TARGET + Vector3(0, 1.4, 0), "Dhanurvidya (B)")
	# Paithani loom
	for x in [-1.2, 1.2]:
		_box(self, LOOM + Vector3(x, 0.9, 0), Vector3(0.2, 1.8, 0.2), Color(0.4, 0.22, 0.1))
	for i in 12:
		_box(self, LOOM + Vector3(-1.0 + i * 0.18, 1.1, 0), Vector3(0.14, 1.0, 0.05), Color(0.5, 0.05, 0.45) if i % 4 else gold)
	_sign(LOOM + Vector3(0, 2.3, 0), "Paithani (N)")
	_sign(POLE + Vector3(0, 5.6, 0), "Mallakhamb (E)")
	# Lavani stage with dancers
	_box(self, Vector3(-10, 0.1, 36), Vector3(7, 0.2, 5), Color(0.45, 0.2, 0.1))
	for i in 3:
		var dancer := Node3D.new()
		dancer.position = Vector3(-12 + i * 2.0, 0.2, 36)
		add_child(dancer)
		var color := Color(0.1, 0.5, 0.3) if i == 1 else Color(0.8, 0.05, 0.35)
		_cone(dancer, Vector3(0, 0.55, 0), 0.55, 1.1, color)
		_box(dancer, Vector3(0, 1.4, 0), Vector3(0.35, 0.6, 0.25), color)
		_box(dancer, Vector3(0, 1.9, 0), Vector3(0.3, 0.3, 0.3), Color(0.55, 0.36, 0.24))
		_box(dancer, Vector3(0, 1.45, 0), Vector3(1.1, 0.08, 0.08), gold)
		dancers.append(dancer)
	# Gudis, rangoli and a pangat on banana leaves
	for x in [-14.0, 14.0]:
		for z in [-12.0, 12.0]:
			_box(self, Vector3(x, 2.5, z), Vector3(0.12, 5, 0.12), Color(0.6, 0.45, 0.2))
			_box(self, Vector3(x, 4.5, z + 0.3), Vector3(0.05, 0.9, 0.6), Color(0.9, 0.3, 0.05))
			_cone(self, Vector3(x, 5.2, z), 0.3, 0.4, gold)
	for i in 24:
		var angle := i * TAU / 24.0
		var color := Color.from_hsv((i % 6) / 6.0, 0.8, 0.95)
		_box(self, Vector3(cos(angle), 0.03, sin(angle)) * Vector3(1.4, 1, 1.4) + Vector3(0, 0, 14), Vector3(0.22, 0.02, 0.22), color)
	for i in 6:
		var spot := Vector3(7.0 + i * 0.9, 0.04, 9)
		_box(self, spot, Vector3(0.7, 0.03, 0.45), Color(0.15, 0.55, 0.15))
		_box(self, spot + Vector3(0, 0.08, 0), Vector3(0.22, 0.12, 0.22), Color(0.95, 0.85, 0.4))

	var layer := CanvasLayer.new()
	add_child(layer)
	note.position = Vector2(20, 230)
	note.add_theme_font_size_override("font_size", 22)
	layer.add_child(note)
	var help := Label.new()
	help.text = "V hero look | R style | B arrow | G fish | N weave"
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.offset_top = 56
	layer.add_child(help)

func _part(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(parent, mesh, pos, color)

func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.35
	mesh.bottom_radius = radius
	mesh.height = height
	return _part(parent, mesh, pos, color)

func _sign(pos: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	add_child(label)

func _build_look() -> void:
	# nauvari skirt and nath, shown for the female hero
	skirt = _cone(player.model, Vector3(0, -0.45, 0), 0.45, 0.9, Color(0.1, 0.45, 0.3))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.04
	ring.outer_radius = 0.07
	nath = _part(player.model, ring, Vector3(0.06, 0.66, -0.17), Color(1.0, 0.8, 0.2))
	nath.rotation.x = PI / 2.0
	skirt.visible = false
	nath.visible = false

func _build_lathi() -> void:
	for part in player.combat.sword.get_children():
		if part.visible:
			talwar_parts.append(part)
	player.combat.sword.add_child(lathi)
	var source := Models.spawn(self, "lathi", Vector3(-8, 0, -12), 0.85, 0.0)
	_sign(Vector3(-8, 2.4, -12), "Lathi Guru (R: shaili)")
	var blade_basis := Basis(Vector3.RIGHT, PI)
	for part: MeshInstance3D in Models.meshes(source):
		if String(part.name).contains("lathi"):
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.transform = Transform3D(blade_basis, -(blade_basis * Vector3(0.54, -0.1, 1.0)))
			lathi.add_child(copy)
	lathi.visible = false

func _say(text: String) -> void:
	note.text = text
	note_time = 4.0

func _apply_style() -> void:
	var data: Array = STYLES[style]
	var combat: Node = player.combat
	combat.damage_multiplier = data[1] + skill * 0.1
	combat.reach = data[2]
	combat.time_multiplier = data[3]
	combat.guard = data[4]
	var stick: bool = data[0] in ["Lathi Khela", "Silambam"]
	for part in talwar_parts:
		part.visible = not stick
	lathi.visible = stick
	combat.sword.scale = Vector3.ONE if stick else Vector3(1, 1, data[5])
	_say("Shaili: %s" % data[0])

func on_enemy_defeated() -> void:
	kills += 1
	if unlocked < STYLES.size():
		unlocked += 1
		_say("Navin shaili: %s (R dabun badla)" % STYLES[unlocked - 1][0])
	if kills % 3 == 0:
		skill += 1
		player.combat.damage_multiplier += 0.1
		_say("Skill vadhle! Damage +10%")

func _near(spot: Vector3, distance: float) -> bool:
	var offset := player.global_position - spot
	offset.y = 0.0
	return offset.length() < distance

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_V:
			female = not female
			skirt.visible = female
			nath.visible = female
		KEY_R:
			style = (style + 1) % unlocked
			_apply_style()
		KEY_B:
			_shoot()
		KEY_G:
			var at_sea := player.global_position.x < -165.0
			var at_river: bool = abs(player.global_position.x - 22.0) < 8.0 and player.global_position.z < -70.0
			if (at_sea or at_river) and fishing_time <= 0.0:
				fishing_time = rng.randf_range(2.0, 5.0)
				_say("Gal takla... thamba.")
		KEY_N:
			if _near(LOOM, 3.0):
				threads += 1
				if threads % 10 == 0:
					_say("Ek Paithani padar tayar zala!")
				else:
					_say("Vinkam: %d / 10" % (threads % 10))

func _shoot() -> void:
	var camera: Camera3D = player.camera
	var to_target := TARGET - camera.global_position
	player._play("swing")
	if to_target.length() < 35.0 and (-camera.global_transform.basis.z).dot(to_target.normalized()) > 0.995:
		arrow_score += 10
		player._play("parry")
		_say("Nishana lagla! Gun: %d" % arrow_score)
	else:
		_say("Nishana chukla. Camera lakshyavar theva.")

func _process(delta: float) -> void:
	time += delta
	for i in dancers.size():
		dancers[i].rotation.y = sin(time * 2.0 + i) * PI
	note_time -= delta
	if note_time <= 0.0:
		note.text = ""
	if fishing_time > 0.0:
		fishing_time -= delta
		if fishing_time <= 0.0:
			fish += 1
			_say("Masa milala! Ekun: %d" % fish)
	if not pole_done and player.climbing and _near(POLE, 1.5) and player.global_position.y > 3.5:
		pole_done = true
		player.max_stamina = 150.0
		player.stamina = 150.0
		_say("Mallakhamb purna! Stamina 150 zala.")
