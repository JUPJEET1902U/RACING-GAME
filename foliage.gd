extends Node3D
## A shared cutout atlas covers curved fronds, sprays, blade clusters and bark.
## Tree skeletons are seeded independently from placement so changing the
## foliage density leaves existing silhouettes and the race RNG untouched.

const UP = Vector3.UP
const KINDS = ["palm", "cypress", "pine", "olive", "oleander", "grass", "maquis"]
const MARSHAL_POSTS = [105, 508, 759, 1097, 1498, 1840, 2080, 2510]
const BARK = 5
const CUTOUT = preload("res://foliage.gdshader")
const ATLAS = preload("res://foliage.png")
const CELL_SIZE = Vector2(1.0 / 3.0, 0.5)
const CELL_ORIGIN = [
	Vector2(0, 0), Vector2(1, 0), Vector2(2, 0),
	Vector2(0, 1), Vector2(1, 1), Vector2(2, 1)
]

var _terrain
var _placement = RandomNumberGenerator.new()
var _form = RandomNumberGenerator.new()
var _branches = {}
var _instances = {}
var _dye = RandomNumberGenerator.new()
var _batches = []
var _material = ShaderMaterial.new()
var _vertices = PackedVector3Array()
var _normals = PackedVector3Array()
var _tints = PackedColorArray()
var _uvs = PackedVector2Array()
var _indices = PackedInt32Array()


func build(road):
	_terrain = road
	_material.shader = CUTOUT
	_material.set_shader_parameter("atlas", ATLAS)
	_placement.seed = 36861
	_dye.seed = 3139
	for kind in KINDS:
		_branches[kind] = []
		for variant in 2:
			var forms = []
			for lod in 3:
				_form.seed = kind.hash() + variant * 341
				forms.append(_mesh(kind, lod))
			_branches[kind].append(forms)
	for start in range(0, road.length_m, 60):
		_populate(start, mini(start + 60, road.length_m))
		_emit_patch()
	set_detail(false)


func _place(kind: String, s: float, x: float, size: float, yaw: float):
	var stretch = _placement.randf_range(.89, 1.14)
	if x > 0:
		for post in MARSHAL_POSTS:
			if absf(post - s) < 3.5:
				return
		# Keep both ground cover and overhanging tree canopies off the
		# utility poles on the inland climb.
		if s > 2102.5 and s < 2487.5 and absf(snappedf(s - 2106., 54.) - (s - 2106.)) < 3.5:
			if x < 11.5 or kind in ["pine", "olive"]:
				return
	var height = -.12 if x < 0 else maxf(x - 14., 0.) * .45
	var frame = _terrain.at(s, x, height)
	var ground = kind in ["grass", "maquis", "oleander"]
	var basis = frame.basis if ground else Basis.IDENTITY
	# Match the right-hand verge inclination, keeping tall trunks vertical.
	if x > 14 and ground:
		basis = basis.rotated(basis.z, atan(.45))
	var t = Transform3D(basis.rotated(basis.y, yaw), frame.origin)
	t.basis = t.basis.scaled_local(Vector3(size, size * stretch, size))
	if !_instances.has(kind):
		_instances[kind] = []
	# The sloping inland terrain levels out at each town. Skip plants on
	# this transition, reserving their draws for patch variants and tints.
	if x > 14.0 and (s < 476.0 or (s > 1536.0 and s < 2056.0) or s > 2524.0):
		_instances[kind].append(null)
		return
	_instances[kind].append(t)


func _populate(start: int, end: int):
	for s in range(start, end, 4):
		var pos = s + _placement.randf_range(.5, 2.5)
		var town = s < 470 or (s >= 1540 and s < 2050) or s >= 2530
		if (s >= 788 and s < 984) or (s >= 1276 and s < 1456):
			continue
		var cliff = (s >= 490 and s < 1200) or (s >= 2100 and s < 2490)
		var patch = .53 + .32 * sin(s * .063) + .15 * cos(s * .27)
		var yaw = _placement.randf() * TAU
		if town:
			if s % 24 == 8:
				_place("palm", pos, -11.4, _placement.randf_range(.80, 1.19), yaw)
			if s % 16 == 0 and absf(s) > 3.0:
				_place("cypress", pos, 11.8, _placement.randf_range(.78, 1.15), yaw)
			if s % 16 == 8 and _placement.randf() < .67:
				_place("olive", pos, 12.23, _placement.randf_range(.65, .78), yaw)
			if patch > .43 and s % 16 != 0:
				_place("oleander", pos, 10.95, _placement.randf_range(.85, 1.39), yaw)
		else:
			var shoulder = _placement.randf_range(12.55, 13.90)
			if s % 12 == 0:
				var kind = "pine" if _placement.randf() > .45 else "olive"
				var scale_factor = .78 if cliff else 1.0
				_place(kind, pos, shoulder, scale_factor * _placement.randf_range(.84, 1.19), yaw)
			elif s % 12 == 8 and patch > .63:
				_place("cypress", pos, shoulder, _placement.randf_range(.69, .92), yaw)
			if !cliff and patch > .35 and s % 8 == 4:
				var x = _placement.randf_range(18., 27.)
				_place("pine", pos, x, _placement.randf_range(.95, 1.48), yaw)
			if patch > .28:
				_place("maquis", pos, 11.2, .83 + patch * .52, yaw)
			if patch > .57:
				_place("maquis", pos, -11.36, patch * 1.19, yaw)
			if patch > .39:
				for j in 2:
					var dx = _placement.randf_range(10.33, 12.58)
					_place("grass", pos + j * 1.5, dx, _placement.randf_range(.66, 1.38), yaw + j)
			if !cliff and patch > .46:
				_place("maquis", pos, _placement.randf_range(16., 21.), 1.5, yaw)


func _emit_patch():
	for kind in _instances:
		var transforms = []
		var variants = _branches[kind]
		var forms = variants[_placement.randi_range(0, variants.size() - 1)]
		var ground = kind in ["grass", "maquis", "oleander"]
		var levels = []
		var bounds = AABB()
		var tints = []
		for placement in _instances[kind]:
			var autumn = _dye.randf()
			if placement == null:
				continue
			transforms.append(placement)
			var hue = Color(.74, .88, .95).lerp(Color(1., .96, .64), autumn)
			if kind == "oleander":
				hue = Color(.96, .88, .52).lerp(Color(.66, .97, 1.), autumn)
			tints.append(hue)
		if transforms.is_empty():
			continue
		for lod in 3:
			var batch = MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = forms[lod]
			batch.use_colors = true
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i, transforms[i])
				batch.set_instance_color(i, tints[i])
				var extent = transforms[i] * forms[lod].get_aabb()
				bounds = extent if i == 0 and lod == 0 else bounds.merge(extent)
			var node = MultiMeshInstance3D.new()
			node.multimesh = batch
			if lod > 0 or ground:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			levels.append(node)
		# Godot measures visible range from the bounds centre. All versions
		# must agree to avoid gaps at the transition between two meshes.
		for layer in levels:
			layer.multimesh.custom_aabb = bounds.grow(.12)
		_batches.append([levels, ground])
	_instances.clear()


func set_detail(fast: bool):
	_material.set_shader_parameter("breeze", 0. if fast else 1.)
	for patch in _batches:
		var levels = patch[0]
		var ground = patch[1]
		var distances = [0., 54., 116., 275.] if !ground else [0., 44., 78., 112.]
		if fast:
			distances = [0., 0., 0., 135.] if !ground else [0., 0., 0., 64.]
		for lod in 3:
			var layer = levels[lod]
			layer.visible = !fast or lod == 2
			layer.visibility_range_begin = distances[lod]
			layer.visibility_range_end = distances[lod + 1]


func _mesh(kind: String, lod: int) -> ArrayMesh:
	_vertices.clear()
	_normals.clear()
	_tints.clear()
	_uvs.clear()
	_indices.clear()
	match kind:
		"palm": _phoenix(lod)
		"cypress": _cypress(lod)
		"olive", "pine": _tree(kind == "pine", lod)
		"oleander", "maquis": _bush(kind == "oleander", lod)
		"grass": _grass(lod)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _tints
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	return mesh


func _radial(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


func _vertex(pos: Vector3, normal: Vector3, light: Color, bend: float, uv: Vector2, tile: int):
	_vertices.append(pos)
	_normals.append(normal.normalized())
	_tints.append(Color(light, bend))
	_uvs.append((CELL_ORIGIN[tile] + uv * .985 + Vector2(.0075, .0075)) * CELL_SIZE)


func _connect(base: int):
	_indices.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])


func _wood(a: Vector3, b: Vector3, r: float, end: float, sides: int):
	var axis = (b - a).normalized()
	var x = axis.cross(Vector3.RIGHT if absf(axis.x) < .9 else Vector3.FORWARD).normalized()
	var y = axis.cross(x)
	for j in range(sides + 1):
		var u = float(j) / sides
		var n = x * cos(u * TAU) + y * sin(u * TAU)
		_vertex(a + n * r, n, Color.WHITE, 0., Vector2(u, 1), BARK)
		_vertex(b + n * end, n, Color(.78, .74, .66), 0., Vector2(u, 0), BARK)
		if j > 0:
			_connect(_vertices.size() - 4)


# Curved leaf sprays. The outward normal fan softens transitions between
# overlapping sprigs and sends more skylight to the exposed upper leaves.
func _spray(root: Vector3, grow: Vector3, width: Vector3, tile: int, tint: Color, segments: int, arch: float, light: Vector3):
	var normal = (light + UP * 1.25).normalized()
	var across = width.normalized() * .55
	var start = _vertices.size()
	for j in range(segments + 1):
		var t = float(j) / segments
		var center = root + t * grow + UP * (arch * sin(t * PI))
		var v = tint * (.63 + .37 * t)
		_vertex(center - width, normal - across, v, t, Vector2(0, 1 - t), tile)
		_vertex(center + width, normal + across, v, t, Vector2(1, 1 - t), tile)
		if j > 0:
			_connect(start + (j - 1) * 2)


func _phoenix(lod: int):
	var lean = _radial(_form.randf() * TAU) * _form.randf_range(.35, 1.15)
	var shaft = _form.randf_range(8.55, 10.32)
	var count = [9, 5, 2][lod]
	var previous = -UP * .29
	for j in count:
		var t = (j + 1.) / count
		var p = UP * t * shaft + lean * t * t
		var radius = .265 - .073 * t
		_wood(previous, p, radius * 1.15, radius, [7, 5, 4][lod])
		previous = p
	# Remnants of lower fronds wrap the crown below the growing leaves.
	if lod == 0:
		_wood(previous - .89 * UP, previous - .42 * UP, .195, .37, 7)
		_wood(previous - .42 * UP, previous + .15 * UP, .37, .22, 7)
	for j in [26, 20, 15][lod]:
		var axis = _radial(j * 2.4)
		var spread = axis.cross(UP)
		var tier = j % 4
		var length = [3.51, 4.4, 3.76, 2.32][tier] * _form.randf_range(.86, 1.08)
		var y = [-2.54, -.98, .83, 2.38][tier] + _form.randf_range(-.6, .6)
		var tint = [Color(.78,.69,.49), Color(.76,.91,.75), Color(.94,.99,.77), Color(1,1,.88)][tier]
		var width = (spread + UP * _form.randf_range(-.38, .38)) * _form.randf_range(.67, .9)
		_spray(previous, axis * length + UP * y, width, 0, tint, [6, 3, 2][lod], 1.08, axis)
		if lod == 0:
			# Follow the spray's curvature with a tapered rachis.
			var a = previous
			for step in 4:
				var t = (step + 1.) * .18
				var b = previous + t * (axis * length + UP * y) + UP * (1.08 * sin(t * PI))
				_wood(a, b, .056 - .013 * step, .043 - .013 * step, 3)
				a = b


func _cypress(lod: int):
	_wood(-UP * .26, UP * 2.35, .18, .086, [6, 4, 3][lod])
	var height = _form.randf_range(8.36, 10.68)
	var r = _form.randf_range(.81, 1.)
	var layers = [7, 5, 4][lod]
	var span = 2.65 / (layers + 1.65)
	for i in layers:
		var t = float(i) / (layers - 1)
		var width = (.80 + .28 * sin(t * PI) - .42 * t * t) * r
		var base = UP * (1.24 + height * t * (1. - span))
		for j in [7, 5, 4][lod]:
			var a = _radial(j * 2.4 + i * 1.15)
			var w = width * [1., 1.07, 1.18][lod]
			var growth = a * width * (.26 - .32 * t) + UP * (height * span * _form.randf_range(.87, 1.12))
			var tint = Color(.44, .7, .65).lerp(Color(.78, .95, .71), t)
			_spray(base + a * width * .42, growth, a.cross(UP) * w, 1, tint, 1, 0., a)


func _tree(pine: bool, lod: int):
	var height = _form.randf_range(.91, 1.08)
	var knot = _radial(_form.randf() * TAU) * .38 + UP * (4.85 if pine else 1.65) * height
	var tile = 1 if pine else 2
	var count = [9, 7, 5][lod]
	var radius = .42 if pine else .32
	_wood(-UP * .42, knot, radius, radius * .58, [8, 5, 3][lod])
	for j in count:
		var g = _radial(j * 2.4)
		var length = _form.randf_range(.72, 1.06)
		var reach = g * (2.59 if pine else 1.91) * length
		var rise = UP * (_form.randf_range(1.4, 2.93) if pine else _form.randf_range(.82, 2.08))
		var elbow = knot + reach * .58 + rise * .28
		var tip = knot + reach + rise
		if !lod:
			_wood(knot, elbow, .13, .094, 5)
			_wood(elbow, tip + UP * .16, .094, .035, 4)
		else:
			_wood(knot, tip, .13, .052, 3)
		_crown(tip - UP * .41, g, tile, lod)
	_crown(knot + UP * (2.2 if pine else 1.49), UP, tile, lod)


func _crown(base: Vector3, axis: Vector3, tile: int, lod: int):
	var size_factor = 1.18 if tile == 1 else .87
	var breadth = size_factor * [1., 1.07, 1.16][lod]
	for j in [10, 6, 3][lod]:
		var d = _radial(j * 2.4)
		var growth = (d * (1.63 if j % 2 == 0 else .68) + UP * (1.12 if j % 2 == 0 else 2.14)) * breadth
		var color = Color(.88,.91,.77) if j % 2 == 0 else Color.WHITE
		_spray(base - .22 * UP, growth, d.cross(UP) * breadth * 1.46, tile, color, 1, 0., d + axis)


func _bush(flowers: bool, lod: int):
	var tile = 4 if flowers else 1
	var count = [12, 7, 4][lod]
	for i in count:
		var axis = _radial(i * 2.4)
		var sprout = axis * _form.randf_range(.22, .64) + UP * _form.randf_range(.97, 1.58)
		var tint = Color(.95, .92, .84) if flowers else Color(.87, .95, .60)
		_spray(axis * .41 - .17 * UP, sprout, axis.cross(UP) * .85, tile, tint, 1, 0., axis)


func _grass(lod: int):
	for i in [10, 6, 3][lod]:
		var axis = _radial(i * 2.4)
		var length = _form.randf_range(.53, .86)
		_spray(axis * .82 - UP * .11, UP * length, axis.cross(UP) * .7, 3, Color.WHITE, 1, 0., axis)
