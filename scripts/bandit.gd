extends "res://scripts/dummy.gd"
# Bandit: same combat rules as the dummy, but he chases the player

const SIGHT := 18.0
const LEASH := 12.0

signal defeated

var home := Vector3.ZERO
var speed := 3.2

func _ready() -> void:
	super()
	home = position
	_box(Vector3(0.6, 0.25, 0.6), Vector3(0, 1.0, 0), Color(0.08, 0.06, 0.06))  # turban
	_box(Vector3(0.07, 0.07, 1.0), Vector3(0.5, 0.1, -0.5), Color(0.75, 0.75, 0.78))  # sword

func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)

func _physics_process(delta: float) -> void:
	super(delta)
	var offset: Vector3 = player.global_position - global_position
	if abs(offset.y) > 2.0:
		return
	offset.y = 0.0
	var distance := offset.length()
	if distance > SIGHT or distance < 0.1:
		return
	rotation.y = atan2(-offset.x, -offset.z)
	if distance > 2.0 and stunned <= 0.0 and windup <= 0.0:
		var next := position + offset.normalized() * speed * delta
		if next.distance_to(home) < LEASH:
			move_and_collide(next - position)

func take_damage(amount: float) -> void:
	health -= amount * (2.0 if stunned > 0.0 else 1.0)
	if health <= 0.0:
		# defeated: leaves the fight and returns after 20 seconds
		defeated.emit()
		_set_active(false)
		get_tree().create_timer(20.0).timeout.connect(_set_active.bind(true))

func _set_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if active:
		add_to_group("enemy")
		position = home
		health = MAX_HEALTH
	else:
		remove_from_group("enemy")
