extends RefCounted

# Single-surface meshes for repeated trackside props. Coordinates in metres.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const CREAM = Color("fff0d6")
const WHITE = Color("fffef6")
const TEAL = Color("1a5560")
const INK = Color("132c42")
const RED = Color("dc4831")
var lite=false
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var rng := RandomNumberGenerator.new()

func make(kind: String) -> ArrayMesh:
	rng.seed = kind.hash()
	verts.clear()
	norms.clear()
	cols.clear()
	match kind:
		"palm": _palm()
		"cypress": _cypress()
		"pine": _pine()
		"villa": _villa()
		"hotel": _villa(true)
		"bush": _bush()
		"boat": _boat()
		"tower": _tower()
		"rock": _rock()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# Enter points in mathematical positive order. Emit Godot's clockwise order.
func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color):
	var n := (b-a).cross(c-a).normalized()
	verts.append_array([a,c,b])
	norms.append_array([n,n,n])
	cols.append_array([color,color,color])

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color):
	_tri(a,b,c,color)
	_tri(a,c,d,color)

func _dir(t: float) -> Vector3:
	return Vector3(cos(t),0,sin(t))

func _box(p: Vector3, width: float, height: float, depth: float, color: Color):
	var x := X*width/2.0
	var y := U*height/2.0
	var z := Z*depth/2.0
	for s in [-1.0,1.0]:
		_quad(p-x*s-y+z*s,p+x*s-y+z*s,p+x*s+y+z*s,p-x*s+y+z*s,color)
		_quad(p+x*s-y+z*s,p+x*s-y-z*s,p+x*s+y-z*s,p+x*s+y+z*s,color)
		_quad(p-x+y*s+z*s,p+x+y*s+z*s,p+x+y*s-z*s,p-x+y*s-z*s,color)

func _tube(a: Vector3,b: Vector3,r: float,top: float,col: Color,n:=7,capped:=false):
	var d := (b-a).normalized()
	var x := d.cross(X if absf(d.x)<0.9 else Z).normalized()
	var z := x.cross(d)
	var v := x
	for i in range(1,n+1):
		var t := TAU*i/n
		var w := x*cos(t)+z*sin(t)
		_tri(a+v*r,b+v*top,a+w*r,col)
		if top>0:
			_tri(a+w*r,b+v*top,b+w*top,col)
			if capped: _tri(b,b+w*top,b+v*top,col)
		v = w

func _ring(p: Vector3, size: Vector3, n: int, jitter: float, phase:=0.0) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in n:
		ring.append(p+_dir(TAU*i/n+phase)*size*rng.randf_range(1.0-jitter,1.0+jitter)+U*size.y*rng.randf_range(-1,1))
	return ring

func _wall(a: PackedVector3Array,b: PackedVector3Array,col: Color,shade:=0.0):
	for i in a.size():
		_quad(a[i-1],b[i-1],b[i],a[i],col.darkened(rng.randf()*shade))

func _bud(p: Vector3,size: Vector3,col: Color,n:=6):
	var a := _ring(p-U*size.y*0.47,Vector3(size.x*.88,size.y*.18,size.z*.88),n,.17)
	var b := _ring(p+U*size.y*0.38,Vector3(size.x,size.y*.26,size.z),n,.16,.28)
	_wall(a,b,col,.15)
	for i in n:
		_tri(p+U*size.y,b[i],b[i-1],col.lightened(rng.randf()*.09))
		_tri(p-U*size.y,a[i-1],a[i],col.darkened(.24))

func _palm():
	# Ringed, leaning trunk and three tiers of pleated, split leaves.
	var root := -U*.2
	var segments:int=3 if lite else 17
	for i in segments:
		var t := (i+1.0)/segments
		var tip := U*t*10.4 + X*(1.6*t*t)
		var r := .29-.13*t
		_tube(root,tip,.35 if i==0 else r,r+.04,Color("91664c") if i<15 else Color("655129"))
		_tube(tip,tip+U*.075,r+.042,r-.01,Color("d19c68"))
		root=tip+U*.055
	_bud(root-U*.38, Vector3(.56,.85,.53),Color("654425"))
	for i in (10 if lite else 16):
		var d := _dir(i*2.4)
		var side := d.cross(U)
		var tier := float(i%3)
		var rise := tier*1.52-.44+rng.randf_range(-.45,.45)
		var length := (4.5-absf(tier-1.0)*1.0)*rng.randf_range(.94,1.05)
		var col: Color = [Color("267046"),Color("489637"),Color("8ab83d")][i%3]
		var center := root
		var prev_r := root
		var prev_l := root
		for j in range(1,6):
			var t := j/5.0
			var tip := root+d*(length*t)+U*(rise*t+sin(PI*t)*1.23-t*t*1.35)
			var width := sin(t*PI)*.53
			var edge := tip-U*width*.63
			var r := edge+side*width
			var l := edge-side*width
			if j>1:
				_tri(center,prev_r,tip,col)
				_tri(center,tip,prev_l,col.darkened(.13))
			if j<5:
				_tri(prev_r,r,tip,col)
				_tri(prev_l,tip,l,col.darkened(.13))
				if lite:
					center=tip
					prev_r=r
					prev_l=l
					continue
				for k in [-1,1]:
					var h: Vector3 = side*k
					var q := tip-U*.065
					var f := edge+h*width
					_tri(q,f,f+d*.56+h*.28-U*(.39+.43*t),col.darkened(.04))
			center=tip
			prev_r=r
			prev_l=l

func _cypress():
	_tube(-U*.15,U*1.82,.21,.14,Color("69412e"))
	var a := _ring(U*1,Vector3(.32,.1,.32),7,.3)
	for i in 6:
		var r: float = [.86,.98,.87,.72,.47,.21][i]
		var b := _ring(U*(1.62+i*1.3),Vector3(r,.34,r),7,.19,.33*(i%2))
		_wall(a,b,Color("175637").lightened(.027*i),.25)
		a=b
	for i in 7: _tri(a[i-1],U*9.05,a[i],Color("467a33"))

func _pine():
	var knot := U*4.7-X*.55
	_tube(-U*.3,knot,.43,.29,Color("805339"))
	for i in 8:
		var d := _dir(TAU*i/8)
		var joint := knot+d*1.54+U*rng.randf_range(.25,1.32)
		var end := joint+d*rng.randf_range(1.0,1.88)+U*1.8
		_tube(knot,joint,.195,.145,Color("704636"),5)
		_tube(joint,end,.15,.075,Color("82563c"),5)
		_bud(end,Vector3(2.28,1.44,2.15),Color("397632").darkened(rng.randf()*.21))
	_bud(knot+U*3.9,Vector3(3.6,1.82,3.5),Color("548632"),9)

func _bush():
	if lite:
		_bud(U*.58,Vector3(1.65,.96,.9),Color("2a783e"),6)
		_bud(U*1.25,Vector3(1.25,.68,.7),Color("ff4076"),5)
		return
	for i in 8:
		var p := _dir(TAU*i/8)*Vector3(.99,0,.6)+U*rng.randf_range(.38,1.28)
		_bud(p,Vector3(.73,.84,.65),Color("2a763e"),5)
		for j in 2:
			var k := p+U*rng.randf_range(.35,.74)+_dir(TAU*i/8+j-.47)*.47
			_bud(k,Vector3(.36,.32,.39),Color("ec2664") if j==0 else Color("ff6a9c"),4)

func _rock():
	var a := _ring(-U*2.5,Vector3(6,.55,5.8),10,.19)
	var b := _ring(U*3.7,Vector3(5.4,1.2,5.1),10,.24,.12)
	var c := _ring(U*6.2+X*.9,Vector3(5.1,.56,4.4),10,.14)
	var d := _ring(U*8.72+X*2,Vector3(3.7,.84,3.4),10,.19,.19)
	_wall(a,b,Color("948475"),.25)
	_wall(b,c,Color("cdb499"),.21)
	_wall(c,d,Color("ead0ad"),.18)
	for i in 10:
		_tri(U*9.9+X*2,d[i],d[i-1],Color("fce1b9").darkened(rng.randf()*.12))
		_tri(-U*3,a[i-1],a[i],Color("8c7968"))

func _panel(p: Vector3,x: Vector3,width: float,height: float,col: Color):
	var h := U*height*.5
	var w := x*width*.5
	_quad(p-w-h,p+w-h,p+w+h,p-w+h,col)

func _villa(distant:=false):
	if lite:
		_box(U*5.,14,10,11,Color("ffd7a1"))
		_box(U*10.5,15,1,12,Color("ba552f"))
		for j in 3:
			for i in 5:
				_panel(Vector3((i-2)*2.66,1.6+3.27*j,5.53),X,1.85,2.2,TEAL)
			_box(U*(.15+j*3.27)+Z*5.64,14.4,.31,1.15,CREAM)
		return
	# Stucco, shutters, continuous verandas, and a hipped roof.
	var plaster := Color("f6b191") if distant else Color("ffd9a0")
	_box(U*4.5,14,11,10,plaster)
	_box(U*.2,14.28,.9,10.28,CREAM)
	_box(U*.68,14.37,.13,10.37,WHITE)
	_box(U*3.5,14.24,.19,10.24,CREAM)
	_box(U*9.65,14.14,.1,10.14,CREAM)
	if distant:
		_box(U*6.69,14.24,.19,10.24,CREAM)
	for s in [-1,1]:
		for t in [-1,1]:
			_box(X*s*6.89+Z*t*4.89+U*5,.34,9.9,.34,CREAM)
	_box(U*10,14.5,.44,10.5,Color("b77852"))
	_box(U*10.24,14.94,.26,10.96,CREAM)
	for i in 4:
		var f := [Z,X,-Z,-X][i] as Vector3
		var x := U.cross(f)
		var n := 5 if i%2==0 else 3
		var wall := f*(5 if i%2==0 else 7)
		for j in n:
			for k in 3:
				var p := wall+x*(j-n/2.0+.5)*(2.62 if n==5 else 3.1)+U*(1.88+k*3.19)
				if distant:
					_panel(p+f*.075,x,1.82,2.48,CREAM)
					_panel(p+f*.15,x,1.38,2.13,TEAL)
					continue
				_panel(p+f*.025,x,1.62,2.51,CREAM)
				_panel(p+f*.055,x,1.28,2.22,INK)
				_panel(p+f*.08-U*.3,x,1.11,1.44,Color("345065"))
				_panel(p+f*.1,x,.08,2.2,TEAL)
				for s in [-1,1]:
					_panel(p+f*.12+x*.94*s,x,.46,2.17,TEAL)
				if k>0 and n==5 and j%2==0:
					_box(p-U*1.17+f*.49,2.48,.22,1.08,WHITE)
					_box(p-U*.32+f*1.02,2.38,.11,.14,CREAM)
					for s in [-1,1]:
						_box(p-U*.32+f*.51+x*1.1*s,.13,.11,1,CREAM)
						_panel(p-U*.72+f*.54+x*1.1*s,f,.12,.75,CREAM)
					for l in 6:
						_panel(p-U*.72+f*1.02+x*(l-2.5)*.436,x,.115,.75,CREAM)
				elif k==0 and n==5:
					_quad(p+U*.79+f*1.24-x*1.2,p+U*.79+f*1.24+x*1.2,p+U*1.34+x*1.2,p+U*1.34-x*1.2,RED)
					_panel(p+U*.67+f*1.24,x,2.4,.24,RED)
					for t in [-1,1]:
						_tri(p+U*.79+f*1.24+x*1.2*t,p+U*1.34+x*1.2*t,p+U*.79+x*1.2*t,RED.darkened(.1))
				elif k>0:
					_panel(p-U*1.18+f*.19,x,1.86,.17,WHITE)
		var a := U*10.37+f*(5.6 if n==5 else 7.6)
		var w := x*(7.6 if n==5 else 5.6)
		if n==5:
			_quad(a-w,a+w,U*12+x*2,U*12-x*2,Color("d65e35"))
		else:
			_tri(a-w,a+w,U*12+f*2,Color("ba452b"))
	for i in [-1,1]:
		_box(X*5*i+U*11,.74,2.25,.79,CREAM)
		_box(X*5*i+U*12.13,.95,.24,.93,RED)

func _tower():
	var stone := Color("fae5c4")
	_tube(-U,U*2,3.4,3.22,stone,12,true)
	_tube(U*2,U*6.9,2.8,2.41,WHITE,12)
	_tube(U*6.9,U*10,2.41,2.16,RED,12)
	_tube(U*10,U*14.7,2.16,1.83,WHITE,12)
	_tube(U*14.7,U*15.5,1.87,2.86,stone,12)
	_tube(U*15.5,U*15.83,2.86,2.86,RED,12,true)
	_tube(U*15.83,U*16.67,1.74,1.67,INK,12,true)
	_tube(U*16.67,U*18.88,1.5,1.5,Color("ffcc59"),12)
	_tube(U*18.88,U*19.12,2,2,INK,12)
	_tube(U*19.12,U*20.41,2,0,RED,12)
	_tube(U*20.14,U*21.94,.094,.044,INK,6)
	for i in 12:
		var p := _dir(TAU*i/12)
		var q := _dir(TAU*(i+1)/12)
		_tube(p*1.5+U*16.44,p*1.5+U*18.92,.092,.092,INK,4)
		_tube(p*2.69+U*15.66,p*2.69+U*16.78,.061,.061,INK,4)
		_tube(p*2.69+U*16.78,q*2.69+U*16.78,.062,.062,INK,4)
		if i%3==0:
			_panel(p*2.66+U*5.36,U.cross(p),.76,1.55,INK)
			_panel(p*2.09+U*12.36,U.cross(p),.76,1.55,INK)

func _hull(y: float,w: float,length: float,z: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for p in [Vector2(-.87,-1),Vector2(.87,-1),Vector2(1,-.84),Vector2(.96,.28),Vector2(.71,.72),Vector2(0,1),Vector2(-.71,.72),Vector2(-.96,.28),Vector2(-1,-.84)]:
		result.append(Vector3(p.x*w,y,p.y*length+z))
	return result

func _boat():
	var a := _hull(-.65,1.65,6,0)
	var b := _hull(.53,2.04,6.51,.3)
	var c := _hull(.7,2.1,6.61,.39)
	var d := _hull(1.49,2.25,6.88,.57)
	_wall(a,b,WHITE)
	_wall(b,c,INK)
	_wall(c,d,WHITE)
	for i in d.size():
		_tri(d[i-1],U*1.49,d[i],Color("d49260"))
		_tube(d[i],d[i]+U*.51,.039,.039,WHITE,4)
		_tube(d[i]+U*.51,d[i-1]+U*.51,.042,.042,WHITE,4)
	var e := _hull(1.49,1.92,4.31,-.18)
	var f := _hull(2.16,1.92,3.93,-.44)
	var g := _hull(3.22,1.74,2.72,-.92)
	var h := _hull(3.22,1.82,3.09,-1.01)
	var j := _hull(3.46,1.67,2.94,-1.01)
	_wall(e,f,WHITE)
	_wall(f,g,INK)
	_wall(g,h,WHITE)
	_wall(h,j,WHITE)
	for i in j.size():
		_tri(j[i-1],U*3.46,j[i],WHITE)
	_box(U*3.88-Z*1.07,1.08,.87,.56,WHITE)
	_tube(U*4-Z*1.07,U*6.1-Z*1.51,.12,.043,INK,6)
	_tube(U*4.7-Z*1.22,U*4.93-Z*1.22,.48,.48,WHITE,8,true)
