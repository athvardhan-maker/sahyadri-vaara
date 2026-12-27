extends "res://scripts/dummy.gd"
# Bandit: same combat rules as the dummy, but he chases the player

const SIGHT := 18.0
const LEASH := 12.0

signal defeated

const Models := preload("res://scripts/models.gd")

var overlay := StandardMaterial3D.new()
var home := Vector3.ZERO
var speed := 3.2

func _ready() -> void:
	super()
	home = position
	for child in get_children():
		if child is MeshInstance3D:
			child.visible = false  # the plain cylinder body
	var figure := Models.spawn(self, "raider", Vector3(0, -0.9, 0), 0.85, PI)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color = Color(0, 0, 0, 0)
	for part: MeshInstance3D in Models.meshes(figure):
		part.material_overlay = overlay

func _physics_process(delta: float) -> void:
	super(delta)
	# red before a strike, blue when stunned, dark for shadows and the boss
	var tint := material.albedo_color
	tint.a = 0.0 if tint.is_equal_approx(Color(0.5, 0.35, 0.2)) else 0.55
	overlay.albedo_color = tint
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
