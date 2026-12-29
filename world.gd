extends Node3D

var road
var sun:DirectionalLight3D
var rng = RandomNumberGenerator.new()
var props = {}
var meshes = {}
var cheap = {}
var flat = preload("res://simple.gdshader")
var fast_material = ShaderMaterial.new()
var sprint = ShaderMaterial.new()
var paint = StandardMaterial3D.new()
var maker = preload("res://scenery.gd").new()
var verts = PackedVector3Array()
var norms = PackedVector3Array()
var colors = PackedColorArray()
var uvs = PackedVector2Array()
const RED=Color("ef3826")
const DARK=Color("111d31")
const STRIPE=Color("ffca12")
const WHITE=Color("faf8e9")
const METAL=Color("abbac2")
const GRASS=Color("8ea54d")

func setup(track):
	road=track
	rng.seed=1973
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky.sky_material=shader("sky")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cfdeff")
	env.ambient_light_energy=0.39
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=24
	env.fog_depth_end=1140
	env.fog_depth_curve=0.95
	env.fog_density=.92
	env.fog_light_color=Color("abd5f1")
	env.fog_sky_affect=0
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(-.67,-.94,-.55))
	sun.light_color=Color("fff2db")
	sun.light_energy=1.10
	sun.shadow_enabled=true
	sun.shadow_bias=.045
	sun.shadow_normal_bias=1.4
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=53
	var ocean=PlaneMesh.new()
	ocean.size=Vector2(5000,5000)
	ocean.material=shader("sea")
	instance(ocean,false)
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.roughness=0.89
	mountains()
	track_mesh()
	decorate()
	maker.lite=true
	fast_material.shader=flat
	sprint.shader=preload("res://sprint.gdshader")
	for key in ["villa","palm","bush","hotel"]: cheap[key]=maker.make(key)

func set_detail(fast):
	for node in get_children():
		if node is MultiMeshInstance3D and node.has_meta("kind"):
			var kind=node.get_meta("kind")
			node.multimesh.mesh=cheap[kind] if fast and cheap.has(kind) else meshes[kind]
			node.material_override=fast_material if fast else paint
			node.visibility_range_end=(175 if fast else 540) if kind in ["hotel","villa","tower","boat","rock"] else (120 if fast else 305)
		elif node is MeshInstance3D and node.mesh is ArrayMesh:
			if node.mesh.surface_get_material(0)==paint:
				node.material_override=fast_material if fast else null
				node.visibility_range_end=330 if fast else 750
			elif node.mesh.surface_get_material(0).shader==preload("res://asphalt.gdshader"):
				node.material_override=sprint if fast else null
				node.visibility_range_end=330 if fast else 750

func shader(name_):
	var m=ShaderMaterial.new()
	m.shader=load("res://"+name_+".gdshader")
	return m

func instance(m,cast=true):
	var node=MeshInstance3D.new()
	node.mesh=m
	if !cast: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,n:Vector3=Vector3.ZERO):
	if n==Vector3.ZERO: n=(c-a).cross(b-a).normalized()
	verts.append(a)
	verts.append(b)
	verts.append(c)
	for i in 3:
		norms.append(n)
		colors.append(col)

func quad(a,b,c,d,col,n=Vector3.ZERO):
	tri(a,b,c,col,n)
	tri(a,c,d,col,n)

func finish(material=paint,cast=true):
	var ar=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=verts
	ar[Mesh.ARRAY_NORMAL]=norms
	ar[Mesh.ARRAY_COLOR]=colors
	if uvs.size()>0: ar[Mesh.ARRAY_TEX_UV]=uvs
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	m.surface_set_material(0,material)
	instance(m,cast)
	verts.clear()
	norms.clear()
	colors.clear()
	uvs.clear()

func box(t:Transform3D, center:Vector3, size:Vector3, col:Color):
	var o=t*center
	var axes=[t.basis.x,t.basis.y,t.basis.z]
	for j in 3:
		var u=axes[j-2]*size[(j+1)%3]*.5
		var v=axes[j-1]*size[(j+2)%3]*.5
		for sign_ in [-1,1]:
			var n=axes[j]*sign_
			var p=o+n*size[j]*.5
			quad(p+u+v,p+u-v,p-u-v,p-u+v,col,n)

func strip(a,b,x,y,x2,y2,col):
	var p=Vector3(x,y,0)
	var q=Vector3(x2,y2,0)
	var normal=(a.basis*Vector3(y-y2,x2-x,0)).normalized()
	quad(a*p,b*p,b*q,a*q,col,normal)

func track_mesh():
	var mat=shader("asphalt")
	var length_m=road.length_m
	for start in range(0,length_m,90):
		var end=mini(start+90,length_m)
		for i in range(start,end,2):
			var a=road.at(i)
			var b=road.at(mini(i+2,end))
			strip(a,b,-8,0,8,0,WHITE)
			for v in [Vector2(-8,i),Vector2(-8,i+2),Vector2(8,i+2),Vector2(-8,i),Vector2(8,i+2),Vector2(8,i)]: uvs.append(v)
		finish(mat,false)
		for i in range(start,end,2):
			var a=road.at(i)
			var b=road.at(mini(i+2,end))
			if i%12<4:
				strip(a,b,-.085,.012,.085,.012,WHITE)
			for f in [-1,1]:
				strip(a,b,6.48*f-.09,.014,6.48*f+.09,.014,WHITE)
				strip(a,b,minf(6.78*f,7.6*f),.045,maxf(6.78*f,7.6*f),.045,RED if i%4==0 else WHITE)
				strip(a,b,minf(7.65*f,9.8*f),-.015,maxf(7.65*f,9.8*f),-.015,Color("d3be96"))
			strip(a,b,-13,-.48,-9.75,-.02,GRASS)
			strip(a,b,-17,-a.origin.y-3,-13,-.48,Color("90795b"))
			strip(a,b,9.75,-.02,24,.2,GRASS)
			strip(a,b,24,.2,48,9,Color("658345"))
			strip(a,b,48,9,88,22,Color("588148"))
			# Bevelled steel guard rail on the sea side
			for k in 2:
				var h=.22+k*.29
				strip(a,b,-8.49,h+.15,-8.58,h,METAL)
				strip(a,b,-8.58,h+.29,-8.49,h+.15,Color("e8e8df"))
			if i%4==0:
				box(a,Vector3(-8.68,.387,0),Vector3(.19,.87,.18),Color("6b828e"))
				if i%12==0: box(a,Vector3(-8.56,.87,0),Vector3(.17,.1,.1),RED)
			var wall=Color("e2dfce") if i%24<16 else RED
			strip(a,b,8.42,0,8.64,.57,wall)
			strip(a,b,8.64,.57,8.64,1.03,wall)
			strip(a,b,8.64,1.03,9.11,1.03,WHITE)
			strip(a,b,9.11,1.03,9.11,-.1,wall)
			if absf(road.curve(i))>.011 and i%8==0:
				var side=-signf(road.curve(i))
				var t=road.at(i,side*9)
				box(t,Vector3(0,1.0,0),Vector3(.14,2,.15),DARK)
				t=t.rotated_local(Vector3.UP,-side*.90)
				box(t,Vector3(0,2,0),Vector3(2.25,1.65,.14),DARK)
				for j in [-1,1]:
					var tb=t.translated_local(Vector3(0,2+j*.32,.09)).rotated_local(Vector3.BACK,j*side*.74)
					box(tb,Vector3.ZERO,Vector3(1.16,.32,.055),STRIPE)
		finish()

func place(kind:String,t:Transform3D,sz:Vector3,angle:float=0.0):
	if !props.has(kind): props[kind]=[]
	props[kind].append(Transform3D(Basis(Vector3.UP,angle).scaled_local(sz),t.origin))

func scatter():
	for kind in props:
		if !meshes.has(kind): meshes[kind]=maker.make(kind)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[kind]
		mm.instance_count=props[kind].size()
		for j in mm.instance_count: mm.set_instance_transform(j,props[kind][j])
		var node=MultiMeshInstance3D.new()
		node.set_meta("kind",kind)
		node.multimesh=mm
		node.material_override=paint
		node.visibility_range_end=690 if kind in ["hotel","villa","tower","rock","boat"] else 330
		add_child(node)
	props.clear()

func signboard(t,txt,size_,col):
	var label=Label3D.new()
	label.text=txt
	label.font=preload("res://fonts/display.ttf")
	label.visibility_range_end=191
	label.font_size=110
	label.pixel_size=size_/110.
	label.outline_size=0
	label.modulate=col
	label.transform=t
	add_child(label)

func gantry(s):
	var t=road.at(s)
	for f in [-1,1]:
		box(t,Vector3(f*9.6,4,0),Vector3(.7,8,.9),DARK)
		box(t,Vector3(f*9.6,2,.5),Vector3(.72,4,.11),STRIPE)
		for i in 3:
			box(t,Vector3(f*(5.2+i*1.36),7,.69),Vector3(.8,1.82,.05),STRIPE)
	box(t,Vector3(0,7,0),Vector3(20.1,2.12,1.3),DARK)
	box(t,Vector3(0,5.93,0),Vector3(20.1,.12,1.31),RED)
	signboard(t.translated_local(Vector3(0,7,.68)),"VELOCE   /   RIVIERA",1.32,WHITE)

func decorate():
	gantry(0)
	finish()
	gantry(road.length_m*.55)
	finish()
	for i in range(-16,16):
		for j in 3:
			box(road.at(-j*.4,i*.4+.2,.018),Vector3.ZERO,Vector3(.401,.012,.41),WHITE if (i+j)%2==0 else DARK)
	for j in range(1,10):
		var t=road.at(-j*7,(1 if j%2 else -1)*2.85)
		box(t,Vector3(0,.02,-2.66),Vector3(3.4,.02,.16),WHITE)
		for f in [-1,1]: box(t,Vector3(1.65*f,.02,-2.22),Vector3(.11,.02,1),WHITE)
	for i in range(0,road.length_m,10):
		var yaw=road.at(i).basis.get_euler().y
		var village=i<470 or i>road.length_m-180 or (i>1550 and i<2050)
		var tunnel=i>=800 and i<970
		if tunnel:
			var t=road.at(i)
			for f in [-1,1]:
				box(t,Vector3(f*9.7,4,0),Vector3(1.16,8.6,1.55),Color("e7d8c0"))
				box(t,Vector3(f*6.8,7.95,0),Vector3(.34,.14,10.8),STRIPE)
			box(t,Vector3(0,8.55,0),Vector3(21,1.05,11.7),Color("9c968a"))
			box(t,Vector3(0,7.94,0),Vector3(20,.4,1.62),Color("ede4d2"))
		if i%20==0:
			var slope=road.at(i,-17,-road.at(i).origin.y*.83)
			place("rock",slope,Vector3(1.22,road.at(i).origin.y*.066,2.02),yaw)
			if !tunnel and (village or i%60==0):
				place("palm",road.at(i,-10.1,-.32),Vector3.ONE*rng.randf_range(.76,1.25),rng.randf()*TAU)
			if i%80==0:
				var p=road.at(i,-rng.randf_range(60,240))
				p.origin.y=0
				place("boat",p,Vector3.ONE*rng.randf_range(.75,1.85),rng.randf()*TAU)
		if village:
			place("palm" if i%30==0 else "cypress",road.at(i,11.5,-.4),Vector3.ONE*rng.randf_range(.69,1.19),rng.randf()*TAU)
			if i%20==0:
				var t=road.at(i,20,-1.3)
				place("villa",t,Vector3(1,rng.randf_range(.85,1.64),1),yaw-PI/2)
				place("hotel",road.at(i,42,4),Vector3(1.3,rng.randf_range(.9,2.2),1.3),yaw-PI/2)
			place("bush",road.at(i+4,10.58,-.28),Vector3.ONE*rng.randf_range(.86,1.46),yaw)
		else:
			place("rock",road.at(i,21,-3),Vector3(1.48,rng.randf_range(1.0,3.35),1.42),rng.randf()*TAU)
			place("pine",road.at(i,28,1),Vector3.ONE*rng.randf_range(1.15,2.5),rng.randf()*TAU)
			if !tunnel:
				place("pine" if i%40==0 else "cypress",road.at(i,12,-.5),Vector3.ONE*rng.randf_range(.85,1.5),rng.randf()*TAU)
		if (i<110 or i>road.length_m-145 or (i>418 and i<464) or i%500<60) and !tunnel:
			for f in [-1,1]:
				var t=road.at(i+4,9.7*f)
				box(t,Vector3(0,3,0),Vector3(.075,6,.075),DARK)
				t=t.rotated_local(Vector3.UP,-f*1.25)
				var flag=RED if i%20==0 else DARK
				quad(t*Vector3(0,1,0),t*Vector3(f*1.02,1.7,0),t*Vector3(f*1.02,5.64,0),t*Vector3(0,6,0),flag,t.basis.z)
				for x in [2.1,2.49,2.88]:
					quad(t*Vector3(0,x,.02),t*Vector3(f,x+.61,.02),t*Vector3(f,x+.79,.02),t*Vector3(0,x+.18,.02),WHITE,t.basis.z)
		if i%60==50:
			scatter()
			if verts.size()>0: finish()
	var cape=road.at(290,-62)
	cape.origin.y=-6
	place("rock",cape,Vector3(5,2.3,4))
	cape.origin.y=12
	place("tower",cape,Vector3.ONE*1.4)
	scatter()
	if verts.size()>0: finish()

func mountains():
	for i in 48:
		if i%6==0 and !verts.is_empty(): finish(shader("alps"),false)
		var angle=i*TAU/48
		var radius=rng.randf_range(850,1350)
		var base=Vector3(350+sin(angle)*radius,-15,-90+cos(angle)*radius)
		if (base.x<0 and base.z>-650 and base.z<460) or i%5==0: continue
		peak(base,rng.randf_range(210,455),rng.randf_range(110,275))
	for c in [Vector3(269,-20,-125),Vector3(373,-24,-339),Vector3(341,-22,35),Vector3(475,-16,-42)]:
		peak(c,165,166)
	for i in 5:
		peak(Vector3(-355-i*54,-14,-555-i*86),rng.randf_range(95,185),rng.randf_range(65,153))
	finish(shader("alps"),false)
	clouds()

func clouds():
	var node=MultiMeshInstance3D.new()
	var mesh=SphereMesh.new()
	mesh.radial_segments=7
	mesh.rings=3
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("fafbff")
	mesh.material=mat
	var mm=MultiMesh.new()
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.mesh=mesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.instance_count=154
	var gen=RandomNumberGenerator.new()
	gen.seed=88
	for i in 22:
		var a=i*TAU/22
		var basis=Basis(Vector3.UP,a)
		var center=Vector3(350,gen.randf_range(191,334),-120)+basis.z*1110.
		for j in 7:
			var p=center+basis.x*(j-4)*28.+basis.z*gen.randf_range(-35,35)
			var h=gen.randf_range(24,59)*(.37+sin(j*PI/8))
			p.y+=.33*h
			mm.set_instance_transform(i*7+j,Transform3D(basis.scaled_local(Vector3(119,h,85)),p))
	add_child(node)

func peak(center:Vector3,r:float,h:float):
	var clearance=INF
	for i in range(0,road.length_m,8):
		var delta=road.points[i]-center
		clearance=minf(clearance,Vector2(delta.x,delta.z).length())
	r=minf(r,(clearance-20.)*.71)
	var ring=[]
	var n=14
	var ridges=[]
	for i in n: ridges.append(rng.randf_range(.73,1.18))
	for j in 7:
		var row=[]
		var k=j/6.
		for i in n:
			var a=i*TAU/n
			var radius=r*(1.-pow(k,1.5))*ridges[i]*rng.randf_range(.85,1.09)
			var p=center+Vector3(sin(a)*radius+r*.19*k,h*(k+rng.randf_range(-.046,.046)*(1.-k)),cos(a)*radius)
			row.append(p)
		if j>0:
			for i in n:
				var c=Color("477858").lerp(Color("908689"),smoothstep(.15,.82,k))
				if rng.randf()>.76: c=c.lerp(Color("c2ad96"),.38)
				quad(ring[i-1],row[i-1],row[i],ring[i],c)
		ring=row
