extends Node3D
# Horse riding (H), cooking puran poli (C), day and night, on-screen help

const DAY_LENGTH := 600.0  # seconds for one full day
const KITCHEN := Vector3(9, 0, 5)

var player: CharacterBody3D
var sun: DirectionalLight3D
var environment: Environment
var time_of_day := 0.3  # 0 = midnight, 0.5 = noon
var horse := Node3D.new()
var note := Label.new()
var note_time := 0.0

func _ready() -> void:
	var brown := Color(0.35, 0.2, 0.1)
	var dark := Color(0.12, 0.08, 0.05)
	_box(horse, Vector3(0, -0.9, 0), Vector3(0.6, 0.6, 1.5), brown)
	_box(horse, Vector3(0, -0.45, -0.85), Vector3(0.35, 0.8, 0.35), brown)
	_box(horse, Vector3(0, -0.1, -1.05), Vector3(0.32, 0.32, 0.6), brown)
	_box(horse, Vector3(0, -0.8, 0.85), Vector3(0.15, 0.6, 0.15), dark)
	for x in [-0.22, 0.22]:
		for z in [-0.55, 0.55]:
			_box(horse, Vector3(x, -1.35, z), Vector3(0.16, 0.5, 0.16), dark)
	horse.visible = false
	player.model.add_child(horse)

	# Chulha with a pot
	_box(self, KITCHEN + Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 0.8), Color(0.5, 0.25, 0.15))
	_box(self, KITCHEN + Vector3(0, 0.7, 0), Vector3(0.6, 0.4, 0.6), Color(0.7, 0.5, 0.2))
	var sign_label := Label3D.new()
	sign_label.text = "Puran Poli (C)"
	sign_label.position = KITCHEN + Vector3(0, 1.6, 0)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.font_size = 48
	add_child(sign_label)

	var layer := CanvasLayer.new()
	add_child(layer)
	var help := Label.new()
	help.text = "WASD move | Shift run | Space jump | E climb | H horse\nLeft/Right click attack/block | F heavy | Q dodge | T talk | C cook"
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.add_theme_constant_override("outline_size", 6)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(help)
	note.position = Vector2(20, 190)
	note.add_theme_font_size_override("font_size", 22)
	layer.add_child(note)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)

func _say(text: String) -> void:
	note.text = text
	note_time = 4.0

func _set_mounted(value: bool) -> void:
	player.mounted = value
	horse.visible = value
	# lift the rider, and keep the horse at ground height
	player.model.position.y = 0.6 if value else 0.0

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_H and not player.climbing:
		_set_mounted(not player.mounted)
	elif event.physical_keycode == KEY_C and player.global_position.distance_to(KITCHEN) < 3.0:
		player.combat.health = player.combat.max_health
		player.stamina = player.max_stamina
		_say("Garam puran poli! Health ani stamina purna.")

func _process(delta: float) -> void:
	if player.mounted and player.climbing:
		_set_mounted(false)
	note_time -= delta
	if note_time <= 0.0:
		note.text = ""
	time_of_day = fmod(time_of_day + delta / DAY_LENGTH, 1.0)
	var height := -cos(time_of_day * TAU)  # -1 midnight, 1 noon
	var daylight: float = clamp(height + 0.3, 0.0, 1.0)
	sun.rotation_degrees.x = -max(height, 0.12) * 65.0
	sun.light_energy = 0.1 + 0.75 * daylight
	environment.background_energy_multiplier = 0.15 + 0.85 * daylight
