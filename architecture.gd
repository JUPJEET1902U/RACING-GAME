extends Node3D

# Model pivots are at ground level in the centre of each footprint. Local
# +Z faces the street. The adjacent +X facade faces approaching drivers.
const KIT = preload("res://riviera/Ligure.glb")
const PROMENADES = [Vector2(-203., 470.), Vector2(1540., 2050.)]
const STREET = 21.65
const TERRACE = 40.0

var houses: Dictionary = {}
var close_material = ShaderMaterial.new()
var far_material = ShaderMaterial.new()
var random = RandomNumberGenerator.new()

func build(road):
	random.seed = 667
	close_material.shader = preload("res://riviera/plaster.gdshader")
	close_material.set_shader_parameter("masonry", preload("res://riviera/masonry.png"))
	far_material.shader = preload("res://riviera/distant.gdshader")
	var source = KIT.instantiate()
	for part in source.get_children():
		houses[part.name] = part.mesh
	source.free()
	for limits in PROMENADES:
		populate(road, limits, false)
		populate(road, limits, true)
	set_detail(false)

func populate(road, limits: Vector2, upper: bool):
	var groups = {}
	var s = limits.x + (16 if upper else 12)
	var last = Vector3.INF
	var front = Vector3.ZERO
	var clearance = 0.
	var index = 0
	var styles = [0,1,2,3,1,0,3,2] if upper else [2,0,1,2,0,3,1,3]
	while s < limits.y - 12:
		var t = road.at(s, TERRACE if upper else STREET, 7. if upper else 0.)
		var normal = Vector3(-t.basis.x.x,0.,-t.basis.x.z).normalized()
		# Check actual ground distance on the inside of turns, where the
		# terrace shrinks faster than the racing line. Allow for roof overhang.
		var turn = (front - normal).length()
		if t.origin.distance_to(last) < clearance + turn * 6.:
			s += 1.
			continue
		var style = styles[index % styles.size()]
		if upper and index == 6:
			style = 4
		var scale_y = random.randf_range(.93,1.09)
		var scale_x = random.randf_range(.87,1.04)
		var axes = Basis(Vector3.UP.cross(normal),Vector3.UP,normal)
		var house = Transform3D(axes.scaled_local(Vector3(scale_x,scale_y,1.)),t.origin)
		var key = Vector2i(floori((s-limits.x)/72.),style)
		if not groups.has(key):
			groups[key] = []
		var tint = Color(random.randf_range(.94,1.04),random.randf_range(.91,1.02),random.randf_range(.85,1.04))
		groups[key].append([house,tint])
		last = t.origin
		front = normal
		clearance = random.randf_range(16.8,21.5)
		if index % 6 == 4:
			clearance += 8.
		index += 1
		s += 9.
	for key in groups:
		for lod in range(1 if upper else 0,3):
			make_block(key.y, groups[key], lod, upper)

func make_block(style: int, transforms: Array, lod: int, upper: bool):
	var block = MultiMesh.new()
	block.transform_format = MultiMesh.TRANSFORM_3D
	block.use_colors = true
	block.mesh = houses["Casa%d_%d" % [style,lod]]
	block.instance_count = transforms.size()
	for i in transforms.size():
		block.set_instance_transform(i,transforms[i][0])
		block.set_instance_color(i,transforms[i][1])
	var group = MultiMeshInstance3D.new()
	group.multimesh = block
	group.set_meta("level",lod)
	group.set_meta("upper",upper)
	group.material_override = far_material if lod==2 else close_material
	if lod>0:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)

func set_detail(fast: bool):
	for group in get_children():
		var level = group.get_meta("level")
		var upper = group.get_meta("upper")
		group.visible = not fast or level==2
		group.visibility_range_begin = 0 if fast else [0,0 if upper else 42,109][level]
		group.visibility_range_end = 203 if fast else [42,109,460][level]
