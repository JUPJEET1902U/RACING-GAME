extends Node3D

const MODEL=preload("res://car.glb")
const FINISHES=["ff4009","ffe02d","01bdff","f5f5fb","713bff","17e0a1","ed1658","353c51"]
var body=MODEL.instantiate()
var wheels=[]
var paint
var proxy
var proxy_color
var leds
var flame=[]
var meters=0.
var offset=0.
var velocity=0.
var lane=0.
var swing=0.
var spin=0.
var delay=0.
var yaw=0.
var id:int

func _init(index:int):
	id=index
	add_child(body)
	var shell=body.get_node("Body")
	for j in shell.mesh.get_surface_count():
		var m=shell.mesh.surface_get_material(j)
		if m.resource_name=="Paint":
			paint=m.duplicate()
			shell.set_surface_override_material(j,paint)
		if m.resource_name=="TailLED":
			leds=m.duplicate()
			shell.set_surface_override_material(j,leds)
	for name_ in ["WheelFL","WheelFR","WheelRL","WheelRR"]:
		wheels.append(body.get_node(name_))
	proxy=preload("res://rival.glb").instantiate()
	add_child(proxy)
	var p=proxy.get_node("Body")
	proxy_color=ShaderMaterial.new()
	proxy_color.shader=preload("res://finish.gdshader")
	var trim=proxy_color.duplicate()
	trim.set_shader_parameter("trim",true)
	p.set_surface_override_material(1,trim)
	p.set_surface_override_material(2,leds)
	p.set_surface_override_material(0,proxy_color)
	proxy.visible=false
	recolor(id)
	var patch=MeshInstance3D.new()
	patch.mesh=PlaneMesh.new()
	patch.mesh.size=Vector2(3.46,5.96)
	patch.position.y=.022
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.material_override=ShaderMaterial.new()
	patch.material_override.shader=preload("res://contact.gdshader")
	add_child(patch)
	if id==0:
		for f in [-1,1]:
			for k in 2:
				var tail=MeshInstance3D.new()
				var cone=CylinderMesh.new()
				cone.top_radius=.01
				cone.bottom_radius=.118-k*.052
				cone.height=1.65-k*.67
				cone.radial_segments=10
				tail.mesh=cone
				tail.rotation.x=PI/2
				tail.position=Vector3(f*.64,.345,2.28+cone.height*.5)
				var mat=StandardMaterial3D.new()
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
				mat.albedo_color=Color(.03,.55,1,.82) if !k else Color(.93,1,1)
				tail.material_override=mat
				tail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tail.visible=false
				add_child(tail)
				flame.append(tail)

func recolor(idx):
	if paint:
		paint.albedo_color=Color(FINISHES[idx])
		paint.roughness=.24
		paint.metallic=.19
		proxy_color.set_shader_parameter("paint",paint.albedo_color)

func render(road,dt,steer=0.,brake=false,nitro=false):
	transform=road.at(meters,offset,.019).rotated_local(Vector3.UP,-yaw)
	body.rotation.z=lerpf(body.rotation.z,steer*.052,1-exp(-dt*8))
	body.rotation.x=lerpf(body.rotation.x,(-.026 if brake else .014 if nitro else 0.),1-exp(-dt*10))
	proxy.rotation=body.rotation
	spin=fmod(spin-velocity*dt/.355,TAU)
	for j in wheels.size():
		wheels[j].rotation=Vector3(spin,-steer*.22 if j<2 else 0.,0.)
	if leds:
		leds.emission_energy_multiplier=5. if brake else .85
	for fx in flame:
		fx.visible=nitro
		if nitro: fx.scale.x=randf_range(.65,1.1)
