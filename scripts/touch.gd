extends CanvasLayer
# Mobile controls: joystick on the left, look by dragging, buttons on the right

const STICK_RADIUS := 110.0
const LOOK_SENSITIVITY := 0.006
const MOVES := ["move_left", "move_right", "move_forward", "move_back"]

var player: CharacterBody3D
var buttons := []
var fingers := {}  # finger index -> what it is doing
var stick_origin := Vector2.ZERO
var knob: Panel

func _ready() -> void:
	layer = 5
	var size := get_viewport().get_visible_rect().size
	stick_origin = Vector2(190, size.y - 180)
	_circle(stick_origin, STICK_RADIUS, "")
	knob = _circle(stick_origin, 45.0, "")
	# label, id, offset from bottom right
	for data in [["ATK", "attack", Vector2(120, 140)], ["JUMP", "jump", Vector2(120, 290)],
			["BLOCK", "block", Vector2(270, 100)], ["DODGE", "dodge", Vector2(270, 230)],
			["HEAVY", "heavy", Vector2(420, 90)], ["CLIMB", "grab", Vector2(270, 360)],
			["RUN", "sprint", Vector2(420, 220)], ["TALK", KEY_T, Vector2(570, 70)],
			["HORSE", KEY_H, Vector2(690, 70)], ["COOK", KEY_C, Vector2(120, 430)],
			["STYLE", KEY_R, Vector2(120, 550)], ["1", KEY_1, Vector2(570, 190)],
			["2", KEY_2, Vector2(690, 190)], ["ARROW", KEY_B, Vector2(270, 490)],
			["FISH", KEY_G, Vector2(390, 490)], ["WEAVE", KEY_N, Vector2(510, 490)],
			["HERO", KEY_V, Vector2(630, 490)]]:
		var pos: Vector2 = size - data[2]
		_circle(pos, 52.0, data[0])
		buttons.append({"id": data[1], "pos": pos})

func _circle(center: Vector2, radius: float, text: String) -> Panel:
	var panel := Panel.new()
	panel.position = center - Vector2.ONE * radius
	panel.size = Vector2.ONE * radius * 2.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.3)
	style.set_corner_radius_all(int(radius))
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	add_child(panel)
	return panel

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var role: Variant = fingers[event.index]
		if role is String and role == "stick":
			_move_stick(event.position)
		elif role is String and role == "look":
			player.pivot.rotation.y -= event.relative.x * LOOK_SENSITIVITY
			var pitch: float = player.pivot.rotation.x - event.relative.y * LOOK_SENSITIVITY
			player.pivot.rotation.x = clamp(pitch, deg_to_rad(-65.0), deg_to_rad(30.0))

func _touch_down(finger: int, pos: Vector2) -> void:
	for button in buttons:
		if pos.distance_to(button["pos"]) < 60.0:
			fingers[finger] = button
			_press(button["id"], true)
			return
	if pos.distance_to(stick_origin) < STICK_RADIUS * 1.8:
		fingers[finger] = "stick"
		_move_stick(pos)
	else:
		fingers[finger] = "look"

func _touch_up(finger: int) -> void:
	if not fingers.has(finger):
		return
	var role: Variant = fingers[finger]
	if role is Dictionary:
		_press(role["id"], false)
	elif role == "stick":
		knob.position = stick_origin - knob.size / 2.0
		for action in MOVES:
			Input.action_release(action)
	fingers.erase(finger)

func _move_stick(pos: Vector2) -> void:
	var offset := (pos - stick_origin).limit_length(STICK_RADIUS)
	knob.position = stick_origin + offset - knob.size / 2.0
	var value := offset / STICK_RADIUS
	var strengths := [-value.x, value.x, -value.y, value.y]
	for i in 4:
		if strengths[i] > 0.15:
			Input.action_press(MOVES[i], strengths[i])
		else:
			Input.action_release(MOVES[i])

func _press(id: Variant, pressed: bool) -> void:
	if id is int:  # keyboard shortcut
		var key := InputEventKey.new()
		key.physical_keycode = id
		key.pressed = pressed
		Input.parse_input_event(key)
	elif id == "block":
		player.combat.touch_block = pressed
	elif id in ["jump", "grab", "sprint"]:
		if pressed:
			Input.action_press(id)
		else:
			Input.action_release(id)
	elif pressed and not player.climbing:
		if id == "attack":
			player.combat._attack(false)
		elif id == "heavy":
			player.combat._attack(true)
		elif id == "dodge":
			player.combat._dodge()
