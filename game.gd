extends Node3D

const Race=preload("res://race.gd")
const GT=preload("res://vehicle.gd")
var road=preload("res://course.gd").new()
var world=preload("res://world.gd").new()
var audio=preload("res://sound.gd").new()
var hud=preload("res://hud.gd").new()
var cam=Camera3D.new()
var cars=[]
var race
var state="home"
var previous=""
var subpage=""
var timer=0.
var count=0.
var follow_x=0.
var profile=ConfigFile.new()
var paint_id=0
var muted=false
var low=false
var close=false
var touches={}
var mobile=false
var skid=[]
var marks=[]
var smoke
var ghost
var rubber=StandardMaterial3D.new()
var automatic=false
var web=OS.has_feature("web")
var stopwatch=0.
var frame_count=0
var first_run=true
var stamp=0

func _ready():
	profile.load("user://profile.cfg")
	paint_id=profile.get_value("player","paint",0)
	muted=profile.get_value("player","mute",false)
	AudioServer.set_bus_mute(0,muted)
	add_child(audio)
	add_child(world)
	world.setup(road)
	add_child(cam)
	cam.far=1650
	cam.near=.12
	for i in 6:
		var car=GT.new(i)
		add_child(car)
		cars.append(car)
	cars[0].recolor(paint_id)
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(hud)
	hud.game=self
	create_smoke()
	rubber.albedo_color=Color("24232c")
	ghost=preload("res://rival.glb").instantiate()
	add_child(ghost)
	var spectral=ShaderMaterial.new()
	spectral.shader=preload("res://ghost.gdshader")
	ghost.get_node("Body").material_override=spectral
	ghost.get_node("Body").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mobile=DisplayServer.is_touchscreen_available()
	automatic=profile.get_value("player","auto",mobile)
	low=profile.get_value("player","performance",false)
	home()
	print("Veloce Riviera • ",road.length_m," m")

func quality():
	var fast=low and state not in ["home","garage","finish"] and !(state=="controls" and subpage=="home")
	world.sun.shadow_enabled=!fast
	get_viewport().scaling_3d_scale=minf(.73,900./get_window().size.x) if fast else minf(1.,1920./get_window().size.x)
	world.set_detail(fast)
	for car in cars:
		car.proxy.visible=fast
		car.body.visible=!fast
		for node in car.body.get_children():
			node.lod_bias=(.08 if car.id else .33) if fast else (.52 if car.id else 1.)

func save_setting(key,value):
	profile.set_value("player",key,value)
	profile.save("user://profile.cfg")

func home():
	state="home"
	quality()
	hud.selected=0
	hud.hover=""
	timer=0
	audio.silence()
	for c in cars:
		c.visible=!c.id
	var car=cars[0]
	car.meters=378.
	car.offset=2.36
	car.velocity=0.
	car.yaw=0.
	car.spin=0.
	car.render(road,1.)
	clear_tracks()
	showroom()

func showroom():
	var t=cars[0].transform
	var angle=.55+sin(timer*.23)*.028
	if state=="garage":
		angle+=timer*.36
		t=t.translated_local(Vector3(-.3,0,0))
	cam.fov=36
	cam.position=t*Vector3(7.25*sin(angle),1.48+sin(timer*.41)*.07,7.25*cos(angle))
	cam.look_at(t*Vector3(0,.91,0))
	cam.rotate_y(.231)

func start(trial):
	state="count"
	quality()
	hud.selected=0
	stamp=Time.get_ticks_msec()
	count=3.2
	audio.silence()
	audio.cue("start")
	race=Race.new(road,audio,cars)
	race.grid(trial)
	if trial: race.ghost_data=profile.get_value("player","ghost",PackedVector3Array())
	restore_paint()
	if !trial:
		for i in range(1,cars.size()):
			cars[i].recolor((paint_id+i)%GT.FINISHES.size())
	follow_x=race.player.offset
	cam.fov=54.
	timer=0.
	clear_tracks()
	chase(.01)

func restore_paint():
	cars[0].recolor(paint_id)

func result():
	state="finish"
	quality()
	clear_tracks()
	for car in cars:
		if car.id: car.hide()
	var winner=cars[0]
	winner.meters=378.
	winner.offset=1.5
	winner.yaw=0.
	winner.velocity=0.
	winner.render(road,1.)
	hud.selected=0
	timer=0.
	audio.silence()
	var record="trial" if race.trial else "race"
	if race.clock<profile.get_value("player",record,INF):
		race.best=true
		if race.trial: profile.set_value("player","ghost",race.replay)
		save_setting(record,race.clock)

func pause_game():
	if state in ["race","count"]:
		previous=state
		state="pause"
		hud.selected=0
		touches.clear()
		audio.silence()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: pause_game()

func choose(cmd):
	if cmd in ["","left","right","brake","gas","boost","drift"]: return
	audio.cue("select")
	match cmd:
		"race": start(false)
		"trial": start(true)
		"garage":
			state=cmd
			hud.selected=paint_id
			timer=0.
		"controls":
			subpage=state
			state=cmd
			hud.selected=0
		"back":
			if state=="controls":
				state=subpage
				hud.selected=0
			else: home()
		"resume":
			stamp=Time.get_ticks_msec()
			state=previous
		"again": start(race.trial)
		"home": home()
		"pause": pause_game()
		"sound":
			muted=!muted
			AudioServer.set_bus_mute(0,muted)
			save_setting("mute",muted)
		"fullscreen":
			if web: JavaScriptBridge.eval("document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()")
			else:
				var w=get_window()
				w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"quality":
			low=!low
			quality()
			save_setting("performance",low)
		"auto":
			automatic=!automatic
			save_setting("auto",automatic)
		"cam": close=!close
		_:
			if cmd.begins_with("color"):
				paint_id=cmd.right(1).to_int()
				hud.selected=paint_id
				restore_paint()
				save_setting("paint",paint_id)
	hud.hover=""
	hud.queue_redraw()

func _input(ev):
	if state not in ["race","count"]: hud.queue_redraw()
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		mobile=true
		if ev is InputEventScreenTouch and !ev.pressed:
			touches.erase(ev.index)
		else:
			var command=hud.pick(ev.position)
			touches[ev.index]=command
			if ev is InputEventScreenTouch: choose(command)
		return
	if ev is InputEventMouse and ev.device==InputEvent.DEVICE_ID_EMULATION: return
	if ev is InputEventMouseMotion:
		hud.hover=hud.pick(ev.position)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hud.hover!="" else Input.CURSOR_ARROW)
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed:
		choose(hud.pick(ev.position))
	if !(ev is InputEventKey or ev is InputEventJoypadButton) or !ev.pressed or ev.is_echo(): return
	var key=ev.keycode if ev is InputEventKey else {JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_START:KEY_P,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_Y:KEY_C}.get(ev.button_index,0)
	if key==KEY_M: choose("sound")
	if key==KEY_F: choose("fullscreen")
	if key==KEY_C: choose("cam")
	if key in [KEY_ESCAPE,KEY_P,KEY_BACKSPACE]:
		match state:
			"race","count": choose("pause")
			"pause": choose("resume")
			"garage","controls": choose("back")
			"finish": choose("home")
		return
	if state in ["race","count"]: return
	if key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
		if state=="garage": choose("back")
		elif hud.selected<hud.items.size(): choose(hud.items[hud.selected])
	if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		var diff=1 if key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D] else -1
		if state=="garage": choose("color"+str(posmod(paint_id+diff,GT.FINISHES.size())))
		elif !hud.items.is_empty():
			hud.selected=posmod(hud.selected+diff,hud.items.size())
			hud.hover=""
			audio.cue("select")

func _process(dt):
	if first_run and state!="pause":
		stopwatch+=dt if frame_count>1 else 0.
		frame_count+=1
		if stopwatch>.92 or (frame_count>=4 and stopwatch>.415):
			first_run=false
			if frame_count/stopwatch<21 and !profile.has_section_key("player","performance"):
				low=true
				quality()
	if state=="pause" or state=="controls": return
	dt=minf(dt,.15)
	timer+=dt
	match state:
		"home","garage": showroom()
		"count":
			var old=ceil(count)
			var now=Time.get_ticks_msec()
			count-=minf(1.0,(now-stamp)*.001)
			stamp=now
			if ceil(count)<old:
				if count<=0:
					audio.cue("go")
					state="race"
					race.message("GO!",.88)
				else: audio.cue("count")
			audio.drive(dt,0.,float(held(KEY_W,KEY_UP,"gas")),0.,false,0.)
			chase(dt)
		"race": drive(dt)
		"finish":
			var car=cars[0]
			var t=car.transform
			var a=.84+sin(timer*.37)*.39
			cam.fov=39.
			cam.position=t*Vector3(7.2*sin(a),1.55,7.2*cos(a))
			cam.look_at(t*Vector3(0,.97,0))
			cam.rotate_y(.235)
	hud.queue_redraw()

func held(primary,alt,touch):
	return Input.is_key_pressed(primary) or Input.is_key_pressed(alt) or touches.values().has(touch)

func drive(dt):
	var gas=maxf(float(automatic or held(KEY_UP,KEY_W,"gas")),Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT))
	var braking=held(KEY_DOWN,KEY_S,"brake") or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)>.3
	var steer=float(held(KEY_D,KEY_RIGHT,"right"))-float(held(KEY_A,KEY_LEFT,"left"))
	var joy=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	if absf(joy)>.13: steer=joy
	var slide=held(KEY_SPACE,KEY_CTRL,"drift") or Input.is_joy_button_pressed(0,JOY_BUTTON_X)
	var boost=held(KEY_SHIFT,KEY_N,"boost") or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
	var steps=ceili(dt*90.)
	for j in steps: race.step(dt/steps,gas,braking,steer,slide,boost)
	var c=cars[0]
	audio.drive(dt,c.velocity,gas if !braking else 0.,maxf(race.drift, .55 if braking and c.velocity>23 else 0.),race.nitro,race.opponent)
	c.render(road,dt,race.steer,braking,race.nitro)
	for other in cars:
		if other.id>0 and !race.trial:
			other.visible=other.meters-c.meters>-16 and other.meters-c.meters<(95 if low else 235)
			if other.visible: other.render(road,dt)
	if race.trial and !race.ghost_data.is_empty():
		var j=race.clock*20.
		var k=floori(j)
		if k+1<race.ghost_data.size():
			var pose=race.ghost_data[k].lerp(race.ghost_data[k+1],j-k)
			ghost.visible=pose.x>c.meters+3.2 and pose.x<c.meters+160
			ghost.transform=road.at(pose.x,pose.y,.028).rotated_local(Vector3.UP,-pose.z)
		else: ghost.hide()
	update_tracks()
	chase(dt)
	if race.done: result()

func chase(dt):
	var c=cars[0]
	var boost=float(race.nitro)
	var v=c.velocity
	var t=road.at(c.meters)
	follow_x=lerpf(follow_x,c.offset,1-exp(-dt*8.))
	var launch=pow(maxf(count,0.)/3.2,3.) if state=="count" else 0.
	var distance=(5.55 if close else 7.42)+boost*.43+launch*2.8
	var height=(1.87 if close else 2.92)+launch*1.75+boost*.14
	var frame=road.at(c.meters-distance,clampf(follow_x,-7.25,7.25),height)
	var wobble=race.shaking*.12+boost*.022
	cam.position=frame.origin+Vector3(randf_range(-wobble,wobble),randf_range(-wobble,wobble),0)
	var aim=road.at(c.meters+10,c.offset*.75,0.68 if close else .67).origin
	cam.look_at(aim,t.basis.y.lerp(Vector3.UP,.54))
	cam.rotate_object_local(Vector3.BACK,race.steer*-.018-race.drift_dir*race.drift*.025)
	cam.fov=lerpf(cam.fov,53.+v*.095+boost*6.,1.-exp(-dt*6.))

func create_smoke():
	smoke=CPUParticles3D.new()
	smoke.amount=42
	smoke.lifetime=.68
	smoke.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents=Vector3(.95,.1,.12)
	smoke.gravity=Vector3(0,1.6,0)
	smoke.direction=Vector3.BACK
	smoke.spread=55
	smoke.initial_velocity_max=2.
	smoke.scale_amount_min=.16
	smoke.scale_amount_max=.58
	var m=SphereMesh.new()
	m.radial_segments=6
	m.rings=3
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material=mat
	smoke.mesh=m
	smoke.color_ramp=Gradient.new()
	smoke.color_ramp.colors=PackedColorArray([Color(.85,.87,.91,.4),Color(1,1,1,0)])
	smoke.emitting=false
	add_child(smoke)

func clear_tracks():
	ghost.hide()
	smoke.emitting=false
	for mark in marks: mark.queue_free()
	marks.clear()
	skid.clear()

func update_tracks():
	var car=cars[0]
	var active=race.drift>.28 or (race.brake and car.velocity>32)
	smoke.transform=car.transform.translated_local(Vector3(0,.23,1.63))
	smoke.emitting=active
	if !active:
		skid.clear()
		return
	var next=[]
	for i in 2:
		var pt=car.transform*Vector3(-.91+i*1.82,.017,1.52)
		next.append(pt)
		if skid.size()==2 and pt.distance_to(skid[i])>.01:
			var trail=MeshInstance3D.new()
			trail.mesh=BoxMesh.new()
			trail.mesh.size=Vector3(.23,.005,pt.distance_to(skid[i])+.05)
			trail.material_override=rubber
			trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(trail)
			trail.position=(pt+skid[i])*.5
			trail.look_at(pt)
			marks.append(trail)
			if marks.size()>100: marks.pop_front().queue_free()
	skid=next
