extends Node3D
## Environment only. All placement is driven by the immutable course frame.
const Batch=preload("res://mesh_batch.gd")
var sun:DirectionalLight3D
var road
var parts=[]
var ridge_material=ShaderMaterial.new()
var regatta=[]
var paint=StandardMaterial3D.new()

func setup(track):
	road=track
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.sky.sky_material=weather_material(preload("res://sky.gdshader"))
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9dfff")
	env.ambient_light_energy=.46
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=31
	env.fog_depth_end=890
	env.fog_depth_curve=.95
	env.fog_density=.90
	env.fog_light_color=Color("b3d2e4")
	env.fog_sky_affect=0
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(-.45,-.86,-.4))
	sun.light_color=Color("fff0d8")
	sun.light_energy=1.05
	sun.shadow_enabled=true
	sun.shadow_bias=.054
	sun.shadow_normal_bias=1.25
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=58
	var ocean=MeshInstance3D.new()
	ocean.mesh=PlaneMesh.new()
	ocean.mesh.size=Vector2(5300,5300)
	ocean.material_override=weather_material(preload("res://sea.gdshader"))
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	horizon()
	harbour()
	for component in [preload("res://coast/terrain.gd"),preload("res://circuit.gd"),
			preload("res://architecture.gd"),preload("res://foliage.gd"),preload("res://crossings.gd")]:
		var node=component.new()
		add_child(node)
		parts.append(node)
		node.build(track)

func weather_material(shader):
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("weather",preload("res://coast/weather.jpg"))
	return mat

func set_detail(fast):
	for component in parts:
		component.set_detail(fast)
	for group in regatta:
		group.visibility_range_end=325 if fast else 680

func horizon():
	# Two independent, receding ridgelines, with openings toward the sea.
	ridge_material=weather_material(preload("res://alps.gdshader"))
	var geology=FastNoiseLite.new()
	geology.seed=763
	geology.frequency=.00245
	geology.fractal_octaves=6
	var ridge=Batch.new()
	for layer in 2:
		for sector in 16:
			var last=[]
			for step in 25:
				var angle=TAU*(sector*24+step)/384.
				var direction=Vector3(sin(angle),0,cos(angle))
				var r=810.+layer*213.+geology.get_noise_2d(direction.x*526.,direction.z*526.)*96.
				var base=Vector3(350,0,-115)+direction*r
				var elevation=geology.get_noise_2d(base.x,base.z)+.22*sin(angle*5.+layer*3.)
				var height=clampf(133.+elevation*147.+layer*121.,18.,379.)
				height*=smoothstep(-.18,.38,-direction.z+.28*sin(angle*3.)+.11)+.14
				height-=30.
				var row=[]
				for j in 6:
					var f=j*.2
					var p=base+direction*f*185.
					var fold=geology.get_noise_2d(p.x*2.,p.z*2.)
					p.y=-14.+f*(height+14.)+sin(PI*f)*height*(fold*.27+.097)
					p+=direction*fold*17.
					row.append(p)
				if step>0:
					for j in range(1,6):
						ridge.quad(last[j-1],row[j-1],row[j],last[j],Color(.2+layer*.5,0,0))
				last=row
			if sector%4==3: ridge.flush(self,ridge_material,0.)

func harbour():
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	var maker=preload("res://scenery.gd").new()
	var yacht=maker.make("boat")
	var fleet=MultiMesh.new()
	fleet.transform_format=MultiMesh.TRANSFORM_3D
	fleet.mesh=yacht
	var moorings=[Vector2(-124,-178),Vector2(-85,-134),Vector2(-102,-208),Vector2(-159,-248),
		Vector2(-76,-185),Vector2(741,-416),Vector2(774,-471),Vector2(818,-124),Vector2(833,-71),
		Vector2(796,95),Vector2(828,135),Vector2(618,329),Vector2(657,277),Vector2(669,316),
		Vector2(603,252),Vector2(471,369),Vector2(513,410),Vector2(-59,258),Vector2(-72,295)]
	fleet.instance_count=moorings.size()
	var docks=Batch.new()
	for i in moorings.size():
		var p=moorings[i]
		var t=Transform3D(Basis(Vector3.UP,i*2.31).scaled(Vector3.ONE*(1.1+.44*sin(i))),Vector3(p.x,0,p.y))
		fleet.set_instance_transform(i,t)
		if i%3:
			docks.box(t,Vector3(0,8.4,.5),Vector3(.145,16,.14),Color("ece8de"))
			docks.quad(t*Vector3(0,3.2,.65),t*Vector3(0,16.2,.65),t*Vector3(0,4.6,6),t*Vector3(0,3.2,6.4),Color("fff2dc"))
	docks.flush(self,paint,780)
	var node=MultiMeshInstance3D.new()
	node.multimesh=fleet
	node.material_override=paint
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	regatta.append(node)
	var tower=MeshInstance3D.new()
	tower.mesh=maker.make("tower")
	tower.material_override=paint
	var cape=road.at(290,-65).origin
	cape.y=7.
	tower.position=cape
	tower.scale=Vector3.ONE*1.42
	add_child(tower)
	var ledges=Batch.new()
	var base=Transform3D(Basis.IDENTITY,cape)
	for j in 24:
		var a=j*TAU/24
		var b=(j+1)*TAU/24
		var u=Vector3(cos(a),0,sin(a))
		var v=Vector3(cos(b),0,sin(b))
		var p=cape+u*12.
		var q=cape+v*12.
		ledges.quad(cape+u*4.,cape+v*4.,q,p,Color("b49973"),Vector3.UP)
		ledges.quad(p,q,q+v*4.+Vector3.DOWN*9.,p+u*4.+Vector3.DOWN*9.,Color("867360"),u)
		ledges.beam(p,q,.64,Color("ccb899"))
		ledges.beam(p,p+Vector3.UP,.11,Color("364952"))
		ledges.beam(p+Vector3.UP,q+Vector3.UP,.069,Color("364952"))
	ledges.box(base,Vector3(0,-.5,0),Vector3(9.,1.,9.),Color("b49973"))
	ledges.flush(self,paint,676.)
