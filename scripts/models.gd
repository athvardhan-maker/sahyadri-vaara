extends RefCounted
# Loads the GLB models. They are Z-up with their front on -Y, so they are turned upright here.
# After spawning, the model's front faces +Z, turned further by yaw.

static func spawn(parent: Node3D, model_name: String, pos: Vector3, size: float, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * size
	var model: Node3D = load("res://assets/models/%s.glb" % model_name).instantiate()
	model.rotation.x = -PI / 2.0
	holder.add_child(model)
	parent.add_child(holder)
	return holder

static func meshes(holder: Node3D) -> Array:
	return holder.find_children("*", "MeshInstance3D", true, false)

# Hide parts whose name contains any of `hidden`; give the rest collision unless listed in `ghost`
static func make_solid(holder: Node3D, hidden: Array, ghost: Array) -> void:
	for part: MeshInstance3D in meshes(holder):
		var part_name := String(part.name)
		if hidden.any(func(word): return part_name.contains(word)):
			part.visible = false
		elif not ghost.any(func(word): return part_name.contains(word)):
			part.create_trimesh_collision()
