extends CharacterBody3D

const WALK_SPEED := 4.0
const SPRINT_SPEED := 7.5
const ACCELERATION := 25.0
const JUMP_VELOCITY := 5.0
const TURN_SPEED := 10.0
const CAMERA_DISTANCE := 7.0
const MOUSE_SENSITIVITY := 0.003
const PITCH_MIN := deg_to_rad(-65.0)
const PITCH_MAX := deg_to_rad(30.0)
const CLIMB_SPEED := 2.5
const MAX_STAMINA := 100.0
const CLIMB_DRAIN := 12.0
const STAMINA_REGEN := 30.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var model: Node3D
var camera: Camera3D
var pivot: SpringArm3D
var stamina := MAX_STAMINA
var max_stamina := MAX_STAMINA
var climbing := false
var wall_normal := Vector3.ZERO
var sounds := {}
var step_timer := 0.0
var was_on_floor := true
var combat: Node
var mounted := false

func _ready() -> void:
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	col.shape = shape
	add_child(col)

	for sound_name in ["step", "jump", "land", "grab", "swing", "hit", "block", "parry"]:
		var audio := AudioStreamPlayer.new()
		audio.stream = load("res://assets/sfx/%s.wav" % sound_name)
		add_child(audio)
		sounds[sound_name] = audio

	# Placeholder hero: body, saffron pheta, and a nose marker for facing direction
	model = Node3D.new()
	add_child(model)
	var body := CapsuleMesh.new()
	body.radius = 0.4
	body.height = 1.8
	_add_part(body, Vector3.ZERO, Color(0.92, 0.9, 0.82))
	var pheta := SphereMesh.new()
	pheta.radius = 0.42
	pheta.height = 0.45
	_add_part(pheta, Vector3(0, 0.82, 0), Color(1.0, 0.5, 0.05))
	var nose := BoxMesh.new()
	nose.size = Vector3(0.15, 0.15, 0.3)
	_add_part(nose, Vector3(0, 0.55, -0.45), Color(0.3, 0.15, 0.1))

	combat = preload("res://scripts/combat.gd").new()
	add_child(combat)
	combat.setup(self, model)

	# Spring arm pulls the camera closer when a wall is in the way
	pivot = SpringArm3D.new()
	pivot.top_level = true
	pivot.spring_length = CAMERA_DISTANCE
	pivot.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	pivot.shape = probe
	pivot.add_excluded_object(get_rid())
	add_child(pivot)
	pivot.global_position = global_position + Vector3.UP
	pivot.rotation.x = deg_to_rad(-20.0)
	camera = Camera3D.new()
	pivot.add_child(camera)
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Mouse look; Esc frees the mouse, left click captures it again
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		pivot.rotation.x = clamp(pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY, PITCH_MIN, PITCH_MAX)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _add_part(mesh: PrimitiveMesh, pos: Vector3, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	model.add_child(instance)

func _wall_hit(direction: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + direction * 0.9)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or abs(hit.normal.y) > 0.1 or hit.collider.is_in_group("no_climb"):
		return {}
	return hit

func _try_grab() -> void:
	var hit := _wall_hit(-model.global_transform.basis.z)
	if hit.is_empty() or stamina <= 0.0:
		return
	climbing = true
	_play("grab")
	wall_normal = hit.normal
	velocity = Vector3.ZERO
	model.rotation.y = atan2(wall_normal.x, wall_normal.z)

func _climb(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -wall_normal
	stamina = max(stamina - CLIMB_DRAIN * delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		climbing = false
		velocity = wall_normal * 4.0 + Vector3.UP * 3.0
	elif Input.is_action_just_pressed("grab") or stamina <= 0.0:
		climbing = false
	elif _wall_hit(forward).is_empty():
		climbing = false
		if input.y < 0.0:
			# Reached the top: pull up over the edge
			global_position += Vector3.UP * 1.0 + forward * 0.9
	else:
		var right := forward.cross(Vector3.UP)
		velocity = (right * input.x + Vector3.UP * -input.y) * CLIMB_SPEED + forward
		move_and_slide()
		if input.length() > 0.1:
			step_timer -= delta
			if step_timer <= 0.0:
				_play("grab")
				step_timer = 0.45

func _physics_process(delta: float) -> void:
	if climbing:
		_climb(delta)
		_follow_camera(delta)
		return
	if is_on_floor():
		stamina = min(stamina + STAMINA_REGEN * delta, max_stamina)
	if Input.is_action_just_pressed("grab"):
		_try_grab()
		if climbing:
			return

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
		_play("jump")

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, pivot.rotation.y)
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED

	if mounted:
		speed = 14.0 if Input.is_action_pressed("sprint") else 9.0
	if combat.blocking or combat.attack_time > 0.0:
		speed = 1.5
	velocity.x = move_toward(velocity.x, direction.x * speed, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, ACCELERATION * delta)

	if combat.blocking:
		model.rotation.y = lerp_angle(model.rotation.y, pivot.rotation.y, TURN_SPEED * delta)
	elif direction.length() > 0.1 and combat.attack_time <= 0.0:
		var target := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, TURN_SPEED * delta)

	if combat.dodge_time > 0.0:
		velocity.x = combat.dodge_direction.x * combat.DODGE_SPEED
		velocity.z = combat.dodge_direction.z * combat.DODGE_SPEED
	move_and_slide()
	_movement_sounds(delta)
	_follow_camera(delta)

func _play(sound_name: String) -> void:
	sounds[sound_name].pitch_scale = randf_range(0.9, 1.1)
	sounds[sound_name].play()

func _movement_sounds(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not was_on_floor:
		_play("land")
	was_on_floor = on_floor
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	step_timer -= delta
	if on_floor and ground_speed > 1.0 and step_timer <= 0.0:
		_play("step")
		step_timer = 0.3 if ground_speed > 5.0 else 0.45

func _follow_camera(delta: float) -> void:
	pivot.global_position = pivot.global_position.lerp(global_position + Vector3.UP, 15.0 * delta)
