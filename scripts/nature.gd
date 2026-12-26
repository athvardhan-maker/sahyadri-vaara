extends Node3D
# Individual stones, moss, vines and leafy foliage, batched with MultiMesh for speed

const CHUNK := 80.0

var rng := RandomNumberGenerator.new()
var stones := {}   # chunk key -> [transforms, colours]
var leaves := {}
var stone_meshes := []

func _init() -> void:
	rng.seed = 99

func _put(store: Dictionary, key: Variant, transform_value: Transform3D, color: Color) -> void:
	if not store.has(key):
		store[key] = [[], []]
	store[key][0].append(transform_value)
	store[key][1].append(color)

func _chunk(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))

# A clump of small leaves: used for tree crowns, bushes, moss and vines
func add_clump(pos: Vector3, size: Vector3, color: Color) -> void:
	var basis_value := Basis(Vector3.UP, rng.randf() * TAU).scaled(size)
	_put(leaves, _chunk(pos), Transform3D(basis_value, pos), color.lightened(rng.randf_range(0.0, 0.2)))

# Covers the four sides of a box with irregular stones
func clad(center: Vector3, size: Vector3, tint: Color, row_height := 0.55, vines := true) -> void:
	var bottom := center.y - size.y / 2.0
	for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var across: Vector3 = Vector3.UP.cross(normal)
		var width: float = abs(across.dot(size))
		var depth: float = abs(normal.dot(size)) / 2.0
		var face := Vector3(center.x, bottom, center.z) + normal * depth
		var rows := maxi(1, roundi(size.y / row_height))
		var height := size.y / rows
		for row in rows:
			var u := -width / 2.0
			while u < width / 2.0 - 0.05:
				var w: float = min(rng.randf_range(0.8, 1.9) * height, width / 2.0 - u)
				var pos := face + across * (u + w / 2.0) + Vector3.UP * (row + 0.5) * height
				var stone_basis := Basis(across * w * 1.02, Vector3.UP * height * 1.02, normal * rng.randf_range(0.22, 0.42))
				var color := tint.lightened(rng.randf_range(0.0, 0.25)).darkened(rng.randf_range(0.0, 0.25))
				if row == 0 or rng.randf() < 0.08:
					color = color.lerp(Color(0.18, 0.3, 0.1), 0.6)  # moss
				_put(stones, [_chunk(pos), rng.randi_range(0, 3)], Transform3D(stone_basis, pos), color)
				u += w
		var top := face + Vector3.UP * size.y
		for i in int(width / 1.5):
			var edge := top + across * rng.randf_range(-width / 2.0, width / 2.0)
			add_clump(edge, Vector3(0.45, 0.18, 0.45), Color(0.2, 0.34, 0.08))
			if vines and rng.randf() < 0.25:
				var length := rng.randf_range(0.8, min(size.y, 4.0))
				for k in int(length / 0.3):
					add_clump(edge + normal * 0.25 + Vector3.DOWN * k * 0.3, Vector3(0.25, 0.28, 0.25), Color(0.22, 0.42, 0.1))

func _stone_mesh() -> ArrayMesh:
	var box := BoxMesh.new()
	box.subdivide_width = 1
	box.subdivide_height = 1
	box.subdivide_depth = 1
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var moved := {}  # same corner gets the same offset on every face, so no gaps
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index in indices:
		var v := vertices[index]
		var key := Vector3i((v * 10.0).round())
		if not moved.has(key):
			var rounded := v.lerp(v.normalized() * 0.65, 0.35)
			moved[key] = rounded + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07))
		tool.add_vertex(moved[key])
	tool.generate_normals()
	return tool.commit()

func _leaf_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 110:
		var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var centre := out * rng.randf_range(0.45, 1.0)
		var along := out.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		var side := along.cross(out).normalized() * 0.09
		along *= 0.2
		tool.set_normal((out + Vector3.UP * 0.5).normalized())
		for point in [centre - along, centre + side, centre + along, centre - along, centre + along, centre - side]:
			tool.add_vertex(point)
	return tool.commit()

func _batch(mesh: Mesh, data: Array, material: Material) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = data[0].size()
	for i in data[0].size():
		multi.set_instance_transform(i, data[0][i])
		multi.set_instance_color(i, data[1][i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	add_child(instance)

func build() -> void:
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.vertex_color_is_srgb = true
	rock.albedo_texture = load("res://assets/textures/ground.png")
	rock.normal_enabled = true
	rock.normal_texture = load("res://assets/textures/ground_n.png")
	rock.normal_scale = 2.0
	rock.uv1_triplanar = true
	rock.uv1_world_triplanar = true
	rock.uv1_scale = Vector3.ONE * 0.6
	rock.roughness = 0.9
	for i in 4:
		stone_meshes.append(_stone_mesh())
	for key in stones:
		_batch(stone_meshes[key[1]], stones[key], rock)
	var foliage := ShaderMaterial.new()
	foliage.shader = preload("res://shaders/foliage.gdshader")
	var leaf_mesh := _leaf_mesh()
	for key in leaves:
		_batch(leaf_mesh, leaves[key], foliage)
