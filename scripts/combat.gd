extends Node
# Mardani Khel basics: talwar and shield

const MAX_HEALTH := 100.0
const PARRY_WINDOW := 0.25
const DODGE_DURATION := 0.3
const DODGE_SPEED := 12.0

var player: CharacterBody3D
var damage_multiplier := 1.0
var reach := 2.6
var time_multiplier := 1.0
var guard := 0.2
var max_health := MAX_HEALTH
var health := MAX_HEALTH
var attack_time := 0.0
var attack_length := 0.0
var hit_damage := 0.0
var hit_done := true
var combo := 0
var combo_timer := 0.0
var blocking := false
var touch_block := false
var block_time := 0.0
var dodge_time := 0.0
var dodge_direction := Vector3.ZERO
var sword: Node3D
var shield: Node3D

func setup(owner_body: CharacterBody3D, model: Node3D) -> void:
	player = owner_body
	sword = Node3D.new()
	sword.position = Vector3(0.37, -0.03, -0.1)
	model.add_child(sword)
	_box(sword, Vector3(0.08, 0.04, 1.1), Vector3(0, 0, -0.65), Color(0.8, 0.82, 0.85))
	_box(sword, Vector3(0.3, 0.08, 0.08), Vector3(0, 0, -0.08), Color(0.8, 0.6, 0.2))
	shield = Node3D.new()
	shield.position = Vector3(-0.4, 0.05, -0.05)
	model.add_child(shield)
	_box(shield, Vector3(0.6, 0.6, 0.1), Vector3.ZERO, Color(0.4, 0.2, 0.1))

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or player.climbing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_attack(false)
	elif event.is_action_pressed("heavy"):
		_attack(true)
	elif event.is_action_pressed("dodge"):
		_dodge()

func _attack(heavy: bool) -> void:
	if attack_time > 0.0 or blocking or dodge_time > 0.0:
		return
	if heavy:
		if player.stamina < 15.0:
			return
		player.stamina -= 15.0
		attack_length = 0.7
		hit_damage = 30.0
		combo = 0
	else:
		combo = combo % 3 + 1 if combo_timer > 0.0 else 1
		attack_length = 0.35
		hit_damage = 20.0 if combo == 3 else 10.0
	attack_length *= time_multiplier
	attack_time = attack_length
	hit_done = false
	player.model.rotation.y = player.pivot.rotation.y
	player._play("swing")

func _dodge() -> void:
	if dodge_time > 0.0 or player.stamina < 20.0 or not player.is_on_floor():
		return
	player.stamina -= 20.0
	dodge_time = DODGE_DURATION
	attack_time = 0.0
	hit_done = true
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input == Vector2.ZERO:
		input = Vector2(0, 1)  # step backwards
	var yaw: float = player.pivot.rotation.y
	dodge_direction = Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)

func _physics_process(delta: float) -> void:
	dodge_time = max(dodge_time - delta, 0.0)
	combo_timer = max(combo_timer - delta, 0.0)

	var mouse_block := (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var wants_block: bool = (mouse_block or touch_block) and attack_time <= 0.0 and not player.climbing
	block_time = block_time + delta if wants_block and blocking else 0.0
	blocking = wants_block

	if attack_time > 0.0:
		attack_time -= delta
		if not hit_done and attack_time <= attack_length * 0.5:
			hit_done = true
			_hit_enemies()
		if attack_time <= 0.0:
			combo_timer = 0.5
	_pose()

func _pose() -> void:
	shield.position = Vector3(-0.15, 0.3, -0.55) if blocking else Vector3(-0.4, 0.05, -0.05)
	sword.rotation = Vector3.ZERO
	if attack_time > 0.0:
		var progress := 1.0 - attack_time / attack_length
		if hit_damage >= 30.0:
			sword.rotation.x = lerp(1.6, -0.8, progress)  # overhead cut
		else:
			var side := -1.0 if combo == 2 else 1.0
			sword.rotation.y = lerp(-1.2 * side, 1.2 * side, progress)

func _hit_enemies() -> void:
	var forward: Vector3 = -player.model.global_transform.basis.z
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var offset: Vector3 = enemy.global_position - player.global_position
		offset.y = 0.0
		if offset.length() < reach and forward.dot(offset.normalized()) > 0.4:
			enemy.take_damage(hit_damage * damage_multiplier)
			player._play("hit")

func receive_attack(damage: float, from: Node3D) -> void:
	if dodge_time > 0.0:
		return
	var offset := from.global_position - player.global_position
	offset.y = 0.0
	var forward: Vector3 = -player.model.global_transform.basis.z
	if blocking and forward.dot(offset.normalized()) > 0.3:
		if block_time <= PARRY_WINDOW:
			player._play("parry")
			from.stun()
		else:
			player._play("block")
			health -= damage * guard
	else:
		player._play("hit")
		health -= damage
	if health <= 0.0:
		health = max_health
		player.global_position = Vector3(0, 1, 0)
		player.velocity = Vector3.ZERO
