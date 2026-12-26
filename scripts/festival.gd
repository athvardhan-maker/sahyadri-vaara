extends Node3D
# Ganeshotsav: mandap, murti, marigold garlands and a dhol-tasha pathak

var drummers := []
var time := 0.0

func _ready() -> void:
	var wood := Color(0.45, 0.25, 0.12)
	var red := Color(0.75, 0.08, 0.1)
	var gold := Color(0.95, 0.72, 0.15)
	var pink := Color(0.9, 0.55, 0.5)
	for x in [-3.0, 3.0]:
		for z in [-2.0, 2.0]:
			_box(self, Vector3(x, 2, z), Vector3(0.25, 4, 0.25), wood)
	_box(self, Vector3(0, 4.15, 0), Vector3(7, 0.3, 5), red)
	_box(self, Vector3(0, 0.4, 1), Vector3(3, 0.8, 2), gold)  # platform
	# Ganpati murti
	_ball(self, Vector3(0, 1.5, 1), Vector3(1.4, 1.3, 1.1), pink)
	_ball(self, Vector3(0, 2.45, 0.9), Vector3(0.85, 0.8, 0.75), pink)
	for side in [-1.0, 1.0]:
		_ball(self, Vector3(side * 0.55, 2.45, 0.95), Vector3(0.5, 0.65, 0.12), pink)
	for i in 5:
		_ball(self, Vector3(i * 0.04, 2.25 - i * 0.17, 0.48 - i * 0.02), Vector3.ONE * (0.28 - i * 0.025), pink)
	_box(self, Vector3(0, 2.98, 0.9), Vector3(0.45, 0.35, 0.45), gold)  # mukut
	# Marigold garlands
	for i in 41:
		var t := i / 40.0
		var sag := sin(t * PI * 3.0)
		var color := Color(1.0, 0.55, 0.0) if i % 2 == 0 else Color(1.0, 0.82, 0.05)
		_ball(self, Vector3(lerp(-3.0, 3.0, t), 3.85 - abs(sag) * 0.5, -2.1), Vector3.ONE * 0.22, color)
	# Pathak: two rows facing the mandap
	for i in 6:
		var person := Node3D.new()
		person.position = Vector3(-2.5 + (i % 3) * 2.5, 0, -4.5 - int(i / 3.0) * 1.8)
		add_child(person)
		_box(person, Vector3(0, 0.95, 0), Vector3(0.45, 1.3, 0.3), Color(0.95, 0.93, 0.88))
		_ball(person, Vector3(0, 1.78, 0), Vector3.ONE * 0.34, Color(0.55, 0.36, 0.24))
		_ball(person, Vector3(0, 1.98, 0), Vector3(0.42, 0.25, 0.42), Color(1.0, 0.45, 0.0))
		var dhol := CylinderMesh.new()
		dhol.top_radius = 0.3
		dhol.bottom_radius = 0.3
		dhol.height = 0.65
		var drum := _part(person, dhol, Vector3(0, 0.95, 0.4), wood)
		drum.rotation.z = PI / 2.0
		drummers.append(person)
	_add_music()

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

func _ball(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	_part(parent, mesh, pos, color).scale = size

func _add_music() -> void:
	var stream: AudioStreamWAV = load("res://assets/sfx/dhol.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream
	audio.position = Vector3(0, 1, -5)
	audio.unit_size = 6.0
	audio.max_distance = 55.0
	add_child(audio)
	audio.play()

func _process(delta: float) -> void:
	time += delta
	for i in drummers.size():
		var person: Node3D = drummers[i]
		person.position.y = abs(sin(time * TAU + i * 0.15)) * 0.15  # step to the 120 bpm beat
