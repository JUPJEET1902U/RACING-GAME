extends Node3D
## Spline-following cliff gallery and cable-stayed bridge. All pieces are
## visual only. Section distances follow road arc length, in metres.

const LIMESTONE = Color(.80, .72, .62, 1.)
const CAP = Color(.83, .78, .68, .83)
const VAULT = Color(.55, .51, .45, .83)
const OCHRE = Color(.74, .42, .22, .81)
const INK = Color(.075, .12, .16, .57)
const IVORY = Color(.88, .86, .81, .69)
const RED = Color(.82, .18, .09, .47)
const LIGHT = Color(1., .79, .43, .0)
const MINT = Color(.13, .95, .72, .0)
var road
var material := ShaderMaterial.new()
var lite := ShaderMaterial.new()
var mesh = preload("res://mesh_batch.gd").new()

func build(track):
	road = track
	material.shader = preload("res://crossings.gdshader")
	material.set_shader_parameter("masonry", preload("res://coast/rock_wall_06.jpg"))
	material.set_shader_parameter("weather", preload("res://coast/weather.jpg"))
	lite.shader = preload("res://simple.gdshader")
	_gallery()
	_viaduct()

func set_detail(fast: bool):
	for child in get_children():
		child.material_override = lite if fast else material
		child.visible = !fast or !child.has_meta("trim")

func _flush(trim := false, cast := true):
	var node = mesh.flush(self, material, 120. if trim else 670., cast and !trim)
	if trim:
		node.set_meta("trim", true)

func _point(s: float, x: float, h: float) -> Vector3:
	return road.at(s, x, h).origin

# Masonry voids cut through the gallery's sea wall and the viaduct piers.
func _arc(s: float, span: float, outside: float, inside: float, spring: float, rise: float, top: float):
	var previous: Transform3D
	var height: float
	for i in 13:
		var angle = PI * i / 12.
		var t = road.at(s + span * (.5 - .5*cos(angle)))
		var y = spring + rise * sin(angle)
		if i:
			for x in [outside, inside]:
				var sign_x = 1 if x == inside else -1
				var a = previous * Vector3(x,height,0)
				var b = t * Vector3(x,y,0)
				var c = t * Vector3(x,top,0)
				var d = previous * Vector3(x,top,0)
				if sign_x == -1: mesh.quad(a,d,c,b,LIMESTONE)
				else: mesh.quad(a,b,c,d,LIMESTONE)
				# Projecting belt of cut voussoirs around the inner arch.
				var n = Vector3(sign_x*.055,0,0)
				var h = .47 if i in [6,7] else .32
				var e = previous * (Vector3(x,height,0)+n)
				var f = t * (Vector3(x,y,0)+n)
				var g = t * (Vector3(x,y+h,0)+n)
				var j = previous * (Vector3(x,height+h,0)+n)
				var tint = CAP if i%2 else VAULT.lightened(.36)
				if sign_x == -1: mesh.quad(e,j,g,f,tint)
				else: mesh.quad(e,f,g,j,tint)
			mesh.quad(previous*Vector3(outside,height,0),previous*Vector3(inside,height,0),
				t*Vector3(inside,y,0),t*Vector3(outside,y,0),VAULT)
		previous = t
		height = y

func _gallery():
	for start in range(800,970,10):
		_arc(start+.71,8.58,-10.85,-9.62,3.1,3.77,7.55)
		for s in range(start,start+10,2):
			var a = road.at(s)
			var b = road.at(s+2)
			mesh.strip(a,b,9.53,-.5,9.53,7.5,LIMESTONE)
			mesh.strip(a,b,9.48,2.17,9.48,2.49,OCHRE)
			mesh.strip(a,b,-11.22,8.86,11.22,8.86,CAP)
			mesh.strip(a,b,-11.22,7.17,-11.22,8.86,LIMESTONE)
			mesh.strip(a,b,11.22,8.86,11.22,7.17,LIMESTONE)
			mesh.strip(a,b,11.22,7.17,8.22,7.17,VAULT)
			mesh.strip(a,b,8.22,7.17,6.91,7.89,VAULT)
			mesh.strip(a,b,6.91,7.89,-6.91,7.89,VAULT)
			mesh.strip(a,b,-6.91,7.89,-8.22,7.17,VAULT)
			mesh.strip(a,b,-8.22,7.17,-11.22,7.17,VAULT)
		var t = road.at(start)
		mesh.box(t,Vector3(-10.24,3.44,0),Vector3(1.26,7.55,1.53),LIMESTONE)
		mesh.box(t,Vector3(-10.24,3.01,0),Vector3(1.52,.37,1.85),CAP)
		mesh.box(t,Vector3(9.63,3.37,0),Vector3(.74,7.6,.79),VAULT)
		mesh.box(t,Vector3(0,7.85,0),Vector3(18,.64,.49),CAP)
		if start%40 == 30 or start == 960: _flush()
	for s in [800,970]:
		var portal = road.at(s)
		for side in [-1,1]:
			mesh.box(portal, Vector3(side*10.2,4.1,0), Vector3(2.13,9.3,2.12),LIMESTONE)
			mesh.box(portal, Vector3(side*10.2,6.5,0), Vector3(2.42,.46,2.38), CAP)
			mesh.box(portal, Vector3(side*10.2,1.24,0), Vector3(2.23,2.56,2.22),CAP)
			for k in 4:
				var rib = portal.translated_local(Vector3(side*(7.99+k*.35),6.65+k*.26,0))
				mesh.box(rib,Vector3(0,.8,0),Vector3(.46,1.6,1.73),CAP)
		mesh.box(portal, Vector3(0,8.19,0), Vector3(22.74,2.31,1.91),LIMESTONE)
		mesh.box(portal, Vector3(0,9.32,0), Vector3(23.19,.38,2.44), CAP)
		mesh.box(portal, Vector3(0,7.1,0), Vector3(18.5,.32,2.13), CAP)
		for x in [-3.6,3.6]:
			mesh.box(portal, Vector3(x,7.8,1.), Vector3(1.2,.99,.22), INK)
			mesh.box(portal, Vector3(x,7.89,1.12), Vector3(.1,.43,.04), MINT)
			for f in [-1,1]:
				var arrow = portal.translated_local(Vector3(x+.14*f,7.69,1.12))
				mesh.box(arrow.rotated_local(Vector3.BACK,f*.76),Vector3.ZERO,Vector3(.43,.12,.04),MINT)
	_flush()
	for s in range(800,970,10):
		for f in [-1,1]:
			mesh.beam(_point(s+1,f*5.66,7.54),_point(s+9,f*5.66,7.54),.34,INK,.2)
			mesh.beam(_point(s+1.22,f*5.66,7.42),_point(s+8.78,f*5.66,7.42),.26,LIGHT,.07)
			for mount in [s+2,s+8]:
				mesh.box(road.at(mount,f*5.66,7.71),Vector3.ZERO,Vector3(.1,.42,.1),INK)
			var pier_face = 9.24 if f>0 else -9.58
			mesh.box(road.at(s,pier_face,1.91),Vector3.ZERO,Vector3(.12,.65,.24),LIGHT)
		if s%50 == 40 or s==960: _flush(true)

func _viaduct():
	for s in range(1280,1450,2):
		var a = road.at(s)
		var b = road.at(s+2)
		mesh.strip(a,b,-11.3,-.18,11.3,-.18,CAP)
		mesh.strip(a,b,11.3,-2.4,-11.3,-2.4,VAULT)
		for f in [-1,1]:
			mesh.strip(a,b,11.3*f,-2.4,11.3*f,-.18,VAULT)
			mesh.strip(a,b,11.34*f,-.83,11.34*f,-.23,IVORY)
			mesh.strip(a,b,11.34*f,-2.32,11.34*f,-2.01,OCHRE)
	_flush(false,false)
	for j in 5:
		var s = 1280 + j*42.5
		var t = road.at(s)
		mesh.box(t,Vector3(0,-22.,0),Vector3(20.4,40.,4.18),LIMESTONE)
		mesh.box(t,Vector3(0,-3.,0),Vector3(22.14,1.2,5.2),CAP)
		if j<4: _arc(s+1.8,38.9,-10.,10.,-18.,12.62,-2.29)
	_flush(false,false)
	for s in [1322.5,1407.5]:
		var t = road.at(s)
		for f in [-1,1]:
			var foot = _point(s,11.58*f,-1.91)
			var mast = _point(s,4.91*f,34.82)
			mesh.beam(foot,mast,2.25,IVORY,1.71)
			mesh.beam(foot.lerp(mast,.21),foot.lerp(mast,.8),1.22,OCHRE,1.86)
			mesh.box(t,Vector3(f*11.45,-1.,0),Vector3(3.9,6.1,5.56),CAP)
			mesh.box(t,Vector3(f*4.91,34.84,0),Vector3(2.52,1.,2.06),RED)
			for direction in [-1,1]:
				for n in 7:
					var anchor = road.at(s+direction*(10.+n*4.37), f*10.63, .24)
					var target = foot.lerp(mast,.54+n*.068)
					mesh.beam(anchor.origin,target,.124,IVORY)
					mesh.box(anchor,Vector3(0,-.06,0),Vector3(.84,1.01,1.27),INK)
		mesh.box(t,Vector3(0,30.8,0),Vector3(10.8,1.57,1.4),IVORY)
		mesh.box(t,Vector3(0,30.65,.72),Vector3(8.84,.43,.11),OCHRE)
		_flush()
