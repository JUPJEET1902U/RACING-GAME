extends SceneTree
## Offline test only. Build temporary collision shapes from every visual LOD.
## The game never creates or exports these colliders.

const TERRAIN = 1
const SCENERY = 2
const MAX_ROOT_GAP = 0.08

var course
var scene
var shapes := {}
var plants := {}
var triangles := 0
var instances := 0
var terrain_count := 0
var failures := 0


func _initialize():
	call_deferred("_prepare")


func _prepare():
	if DisplayServer.get_name() == "headless":
		printerr("A GL context is needed to read MultiMesh transforms. Use Xvfb on CI.")
		quit(2)
		return
	course = load("res://course.gd").new()
	scene = load("res://world.gd").new()
	root.add_child(scene)
	scene.setup(course)
	root.disable_3d = true
	for node in scene.find_children("*", "Node3D", true, false):
		var parent = node.get_parent()
		var source = parent.get_script().resource_path if parent.get_script() else "environment"
		var label = "%s#%d %s" % [source, node.get_index(), node.name]
		if node is MultiMeshInstance3D:
			var batch = node.multimesh
			for i in batch.instance_count:
				var pose = node.global_transform * batch.get_instance_transform(i)
				if source == "res://foliage.gd":
					plants[pose.origin] = label + "@%d" % i
				_add(batch.mesh, pose, SCENERY, label + "@%d" % i)
		elif node is MeshInstance3D:
			var surface = source == "res://coast/terrain.gd"
			_add(node.mesh, node.global_transform, TERRAIN if surface else SCENERY, label)
	if plants.is_empty() or terrain_count == 0 or instances == 0:
		printerr("Scene incomplete. Check import and terrain/foliage script names.")
		quit(2)
		return
	await physics_frame
	await physics_frame
	var space = root.world_3d.direct_space_state
	_check_road(space)
	_check_plants(space)
	print("%d mesh instances, %d triangles, %d unique roots, %d failures." % [
		instances, triangles, plants.size(), failures])
	quit(1 if failures else 0)


func _add(mesh, pose, layer, label):
	if mesh == null:
		printerr("Missing mesh in ", label)
		failures += 1
		return
	if not shapes.has(mesh):
		var shape = mesh.create_trimesh_shape()
		if shape == null:
			printerr("Unable to inspect ", label)
			failures += 1
			return
		shape.backface_collision = true
		shapes[mesh] = [shape, shape.get_faces().size() / 3]
	var body = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("label", label)
	var collider = CollisionShape3D.new()
	collider.shape = shapes[mesh][0]
	body.add_child(collider)
	body.transform = pose
	root.add_child(body)
	instances += 1
	triangles += shapes[mesh][1]
	if layer == TERRAIN:
		terrain_count += 1


func _check_road(space):
	var box = BoxShape3D.new()
	box.size = Vector3(16.0, 4.84, 1.24)
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = TERRAIN | SCENERY
	for s in course.length_m:
		query.transform = course.at(s, 0.0, 2.58)
		for hit in space.intersect_shape(query):
			printerr("Road obstruction at s=", s, " in ", hit.collider.get_meta("label"))
			failures += 1


func _check_plants(space):
	var ray = PhysicsRayQueryParameters3D.new()
	ray.collision_mask = TERRAIN
	var worst = 0.0
	for p in plants:
		ray.from = p + Vector3.UP * 10.0
		ray.to = p + Vector3.DOWN * 80.0
		var hit = space.intersect_ray(ray)
		if hit.is_empty():
			printerr("Missing terrain below ", p, " in ", plants[p])
			failures += 1
			continue
		var gap = p.y - hit.position.y
		worst = maxf(worst, gap)
		if gap > MAX_ROOT_GAP:
			printerr("Root ", p, " sits ", gap, " m above ground in ", plants[p])
			failures += 1
	print("Maximum positive root offset %.4f m" % worst)
