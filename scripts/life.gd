extends Node3D
# Small things that make the world feel alive: grass, villagers, birds

const Models := preload("res://scripts/models.gd")

var houses := []
var walkers := []
var birds := []
var time := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 21
	_grow_grass()
	var cloths := [Color(0.8, 0.1, 0.2), Color(0.1, 0.45, 0.3), Color(0.9, 0.9, 0.85), Color(0.95, 0.65, 0.1), Color(0.35, 0.15, 0.5)]
	for i in 10:
		var x := -26.5 if i % 2 == 0 else 26.5  # the two old city streets
		_add_villager(Vector3(x + rng.randf_range(-2, 2), 0, rng.randf_range(-35, 35)), cloths[i % 5])
	for i in 4:
		_add_villager(Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(65, 150)), Color(0.95, 0.93, 0.88))  # warkaris
	for i in 12:
		_add_bird()

func _part(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return mesh

func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh

func _add_villager(pos: Vector3, cloth: Color) -> void:
	var person := Node3D.new()
	person.position = pos
	add_child(person)
	var figure := Models.spawn(person, "villager", Vector3.ZERO, 0.95, PI)
	var kurta := StandardMaterial3D.new()
	kurta.albedo_color = cloth
	for part: MeshInstance3D in Models.meshes(figure):
		if String(part.name).contains("kurta") or String(part.name).contains("arm"):
			part.material_override = kurta
	walkers.append({"node": person, "home": pos.z, "dir": 1.0 if rng.randf() > 0.5 else -1.0, "speed": rng.randf_range(0.8, 1.5)})

func _add_bird() -> void:
	var bird := Node3D.new()
	add_child(bird)
	var wings := []
	for side in [-1.0, 1.0]:
		var joint := Node3D.new()
		bird.add_child(joint)
		var wing := BoxMesh.new()
		wing.size = Vector3(0.7, 0.04, 0.22)
		_part(joint, wing, Vector3(side * 0.35, 0, 0), Color(0.12, 0.1, 0.1))
		wings.append(joint)
	birds.append({"node": bird, "wings": wings, "radius": rng.randf_range(15, 60), "height": rng.randf_range(16, 30), "phase": rng.randf() * TAU})

func _grow_grass() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in 5:
		var angle := i * TAU / 5.0
		var base := Vector3(cos(angle), 0, sin(angle)) * 0.12
		var across := Vector3(-sin(angle), 0, cos(angle)) * 0.03
		tool.add_vertex(base - across)
		tool.add_vertex(base * 1.8 + Vector3.UP * 0.45)
		tool.add_vertex(base + across)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://shaders/grass.gdshader")
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = tool.commit()
	multi.instance_count = 1200 if OS.has_feature("mobile") else 4000
	for i in multi.instance_count:
		var pos := Vector3(rng.randf_range(-100, 100), 0, rng.randf_range(-100, 100))
		if abs(pos.x) < 6 or (abs(abs(pos.x) - 26.5) < 4 and abs(pos.z) < 40):
			pos.x += 12.0  # keep roads clear
		for house in houses:
			if abs(pos.x - house.x) < 3.4 and abs(pos.z - house.z) < 2.9:
				pos.y = -5.0  # no grass inside houses
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.3))
		multi.set_instance_transform(i, Transform3D(basis, pos))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = multi
	grass.material_override = shader_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)

func _process(delta: float) -> void:
	time += delta
	for walker in walkers:
		var person: Node3D = walker["node"]
		var direction: float = walker["dir"]
		var speed: float = walker["speed"]
		person.position.z += direction * speed * delta
		if abs(person.position.z - walker["home"]) > 10.0:
			walker["dir"] = -sign(person.position.z - walker["home"])
		person.rotation.y = 0.0 if direction < 0.0 else PI
		person.position.y = abs(sin(time * speed * 4.0)) * 0.06  # walking bob
	for data in birds:
		var bird: Node3D = data["node"]
		var angle: float = data["phase"] + time * 8.0 / data["radius"]
		bird.position = Vector3(cos(angle) * data["radius"], data["height"], sin(angle) * data["radius"])
		bird.rotation.y = -angle
		var flap := sin(time * 7.0 + data["phase"]) * 0.5
		data["wings"][0].rotation.z = -flap
		data["wings"][1].rotation.z = flap
