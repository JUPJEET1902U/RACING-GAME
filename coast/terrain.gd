extends Node3D
const Batch=preload("res://mesh_batch.gd")
const CLIFF=Color(0,0,1)
const SCREE=Color(0,1,0)
const SOIL=Color(0,.13,0)
const MASONRY=Color(1,0,0)
const TEXTURES={"stone":"marble_cliff_02","grass":"sparse_grass","wall":"rock_wall_06","soil":"gravel_ground_01"}
var road
var batches=[]
var modules=[]
var rock_meshes={}
var noise=FastNoiseLite.new()
var slopes=Batch.new()
var material=ShaderMaterial.new()
var fast_material=ShaderMaterial.new()
var crag
var fast_crag

func sample_course(track):
	road=track
	noise.seed=928
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.037

func build(track):
	sample_course(track)
	material.shader=preload("res://coast/terrain.gdshader")
	fast_material.shader=preload("res://coast/terrain_fast.gdshader")
	for key in TEXTURES:
		var path="res://coast/"+TEXTURES[key]
		var color=load(path+".jpg")
		material.set_shader_parameter(key,color)
		material.set_shader_parameter(key+"_nr",load(path+"_nr.jpg"))
		if key in ["stone","soil"]: fast_material.set_shader_parameter(key,color)
	material.set_shader_parameter("weather",preload("res://coast/weather.jpg"))
	crag=material.duplicate()
	fast_crag=fast_material.duplicate()
	crag.set_shader_parameter("is_crag",true)
	fast_crag.set_shader_parameter("is_crag",true)
	var library=preload("res://coast/headlands.glb").instantiate()
	for part in library.get_children(): rock_meshes[part.name]=part.mesh
	library.free()
	land()
	var hills=MeshInstance3D.new()
	hills.mesh=load("res://coast/foothills.res")
	hills.material_override=material
	hills.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)
	batches.append(hills)
	outcrops()
	set_detail(false)

func profile(s:int):
	var t=road.at(s)
	var p=t.origin
	var local=s%road.length_m
	var d=noise.get_noise_2d(p.x,p.z)
	var y=p.y
	var out=t.basis.x
	var town=local<=473 or local>=2527 or (local>=1537 and local<=2053)
	var foreshore=Vector3(p.x,0,p.z)-Vector3(out.x,0,out.z)*(20.+d*6.+y*.23)
	var cut=t*Vector3(-13.2-d*.68,-.31,0)
	var cliffs=[t*Vector3(-9.74,-.02,0),t*Vector3(-11.86,-.14,0),cut]
	for k in [.21,.47,.66,.86]:
		var v=cut.lerp(foreshore,k)
		v+=out*(noise.get_noise_2d(v.x+115.*k,v.z)*3.8)
		cliffs.append(v)
	cliffs.append(foreshore+Vector3.DOWN*2.7)
	var land=[t*Vector3(9.74,-.02,0),t*Vector3(10.68,0,0),t*Vector3(14.,0,0)]
	if town:
		land.append_array([t*Vector3(29.8,0,0),t*Vector3(30,7,0),t*Vector3(46,7,0)])
	elif s>1280 and s<1448:
		# A tidal inlet beneath the span. Only meet the deck at the abutments.
		var shore=smoothstep(0.,43.,minf(s-1280,1448-s))
		for i in 3: land[i].y=-4.
		for x in [21.,32.,46.]:
			var v=t*Vector3(x,.42*(x-14.),0)
			var waterline=lerpf(-5.,12.,smoothstep(22.+d*9.,52.,x))
			v.y=lerpf(v.y,waterline+d*12.,shore)
			land.append(v)
	else:
		land.append_array([t*Vector3(21,3.15,0),t*Vector3(32,8.1,0),t*Vector3(39,12.+d*9.,0)])
	return [cliffs,land]

func land():
	var last=profile(0)
	for s in range(0,road.length_m,4):
		var end=mini(s+4,road.length_m)
		var next=profile(end)
		if s==1280 or s==1448:
			# The coastal cut ends just under the deck, short of the tidal bank.
			var points=last[0].duplicate()
			points.push_front(last[1][0])
			for i in range(1,points.size()):
				var a=points[i-1]
				var b=points[i]
				slopes.quad(a,b,Vector3(b.x,-4,b.z),Vector3(a.x,-4,a.z),CLIFF)
				slopes.coords.append_array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		for side in 2:
			if side or s<1280 or s>=1448:
				var a=last[side]
				var b=next[side]
				for j in range(1,a.size()):
					var tint=SOIL
					if j==1: tint=SCREE
					if !side and j>2: tint=CLIFF
					if side and j==4 and a[4].y-a[3].y>6. and b[4].y-b[3].y>6.: tint=MASONRY
					var u=a[j]-a[j-1]
					var normal=u.cross(b[j-1]-a[j-1]).normalized()
					if !side: normal=-normal
					slopes.quad(a[j-1],b[j-1],b[j],a[j],tint,normal)
					slopes.coords.append_array([Vector2(s,0),Vector2(end,0),Vector2(end,7),Vector2(s,7)])
		last=next
		if end%96==0 or end==road.length_m:
			var node=slopes.flush(self,material,880.)
			if node: batches.append(node)

func outcrops():
	var rnd=RandomNumberGenerator.new()
	rnd.seed=9319
	for start in range(0,road.length_m,96):
		var instances=[]
		for s in range(start,mini(road.length_m,start+96),8):
			if s>=1270 and s<=1458: continue
			var axis=road.at(s).basis.get_euler().y
			var y=road.at(s).origin.y
			var place=road.at(s,-19.-y*.21)
			place.origin.y=-3.
			instances.append(Transform3D(Basis(Vector3.UP,axis+rnd.randf_range(-.38,.38)).scaled_local(Vector3(9.,y*rnd.randf_range(.44,.89)+2,12.)),place.origin))
			if (s>490 and s<1200) or (s>2100 and s<2490):
				var height=rnd.randf_range(10.,19.)+6.*sin(.021*s)
				var t=road.at(s,23.+rnd.randf_range(-1.,1.),-.5)
				instances.append(Transform3D(Basis(Vector3.UP,axis+rnd.randf_range(-.27,.27)).scaled_local(Vector3(11.,height,13.9)),t.origin))
		if instances.is_empty(): continue
		var variant=int(start/96)%3
		for lod in 3:
			make_group(instances,variant,lod)

func make_group(transforms,variant,lod):
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=rock_meshes["Slab%d_%d"%[variant,lod]]
	mesh.instance_count=transforms.size()
	for j in transforms.size(): mesh.set_instance_transform(j,transforms[j])
	var group=MultiMeshInstance3D.new()
	group.multimesh=mesh
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.set_meta("lod",lod)
	modules.append(group)
	add_child(group)

func set_detail(low):
	for node in batches:
		node.material_override=fast_material if low else material
		node.visibility_range_end=535 if low else 950
	for group in modules:
		var level=group.get_meta("lod")
		group.visible=!low or level==2
		group.material_override=fast_crag if low else crag
		group.visibility_range_begin=0 if low else [0,70,163][level]
		group.visibility_range_end=212 if low else [70,163,490][level]
