extends StaticBody3D
# Practice dummy: swings every few seconds so block, parry and dodge can be tested

const MAX_HEALTH := 100.0
const REACH := 2.8
const WINDUP := 0.7

var player: CharacterBody3D
var health := MAX_HEALTH
var cooldown := 2.0
var windup := 0.0
var stunned := 0.0
var windup_time := WINDUP
var attack_interval := 2.0
var attack_damage := 15.0
var base_color := Color(0.5, 0.35, 0.2)
var material := StandardMaterial3D.new()
var label := Label3D.new()

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("no_climb")
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.4
	mesh.bottom_radius = 0.4
	mesh.height = 1.8
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	label.position = Vector3(0, 1.4, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	add_child(label)

func _physics_process(delta: float) -> void:
	var color := base_color
	if stunned > 0.0:
		stunned -= delta
		color = Color(0.2, 0.4, 0.9)
	elif windup > 0.0:
		windup -= delta
		color = Color(0.9, 0.1, 0.1)
		if windup <= 0.0 and global_position.distance_to(player.global_position) < REACH:
			player.combat.receive_attack(attack_damage, self)
	else:
		cooldown -= delta
		if cooldown <= 0.0 and global_position.distance_to(player.global_position) < REACH:
			windup = windup_time
			cooldown = attack_interval
	material.albedo_color = color
	label.text = str(int(health))

func take_damage(amount: float) -> void:
	health -= amount * (2.0 if stunned > 0.0 else 1.0)
	if health <= 0.0:
		health = MAX_HEALTH

func stun() -> void:
	stunned = 1.5
	windup = 0.0
