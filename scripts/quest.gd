extends Node3D
# First quest: the village Patil asks for help against the bandits

const NEEDED := 3
const TALK_RANGE := 3.5

var player: CharacterBody3D
var stage := 0      # 0 not started, 1 hunting, 2 choosing, 3 done
var defeated := 0
var message_time := 0.0
var tracker := Label.new()
var dialogue := Label.new()

func _ready() -> void:
	_part(Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.4), Color(0.92, 0.9, 0.82))
	_part(Vector3(0, 2.0, 0), Vector3(0.45, 0.45, 0.45), Color(0.55, 0.36, 0.24))
	_part(Vector3(0, 2.35, 0), Vector3(0.6, 0.28, 0.6), Color(0.85, 0.1, 0.15))  # pheta
	var sign_label := Label3D.new()
	sign_label.text = "Patil (T)"
	sign_label.position = Vector3(0, 2.9, 0)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.font_size = 56
	add_child(sign_label)

	var layer := CanvasLayer.new()
	add_child(layer)
	tracker.position = Vector2(20, 150)
	tracker.add_theme_font_size_override("font_size", 22)
	layer.add_child(tracker)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue.offset_top = -140
	dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue.add_theme_font_size_override("font_size", 24)
	dialogue.add_theme_constant_override("outline_size", 8)
	dialogue.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(dialogue)

func _part(pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)

func _say(text: String) -> void:
	dialogue.text = text
	message_time = 8.0

func _near() -> bool:
	return global_position.distance_to(player.global_position) < TALK_RANGE

func on_bandit_defeated() -> void:
	if stage == 1:
		defeated = mini(defeated + 1, NEEDED)
		if defeated == NEEDED:
			_say("Saglya darodekhoranna haravle! Patlakde parat ja.")

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_T and _near():
		if stage == 0:
			stage = 1
			_say("Patil: Darodekhoranni gaav trasle aahe.\nDon Vidarbha rastyavar (purva), ek killyavar (uttar). Madat karshil?")
		elif stage == 1 and defeated < NEEDED:
			_say("Patil: Ajun kaam baaki aahe.")
		elif stage == 1:
			stage = 2
			_say("Patil: Shabbas! Bakshis kay havay?\n1 = Vaidyacha kadha (jast health)    2 = Gavkaryanna dhanya vaatun de")
		elif stage == 3:
			_say("Patil: Ram Ram!")
	elif stage == 2 and _near() and event.physical_keycode == KEY_1:
		stage = 3
		player.combat.max_health = 150.0
		player.combat.health = 150.0
		_say("Tula kadha milala. Max health 150 zali.")
	elif stage == 2 and _near() and event.physical_keycode == KEY_2:
		stage = 3
		_say("Patil: Gaav tuze upkaar visarnar nahi.\nTujhya aajobanchi ek khun killyavarchya guhet aahe, asa mhantat...")

func _process(delta: float) -> void:
	message_time -= delta
	if message_time <= 0.0 and stage != 2:
		dialogue.text = ""
	var texts := ["Patlashi bola (T)", "Darodekhor: %d / %d" % [defeated, NEEDED], "Bakshis nivda (1 / 2)", "Quest purna"]
	tracker.text = texts[stage]
