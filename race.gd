extends RefCounted
# Arcade model in tangent / normal coordinates. Longitudinal speed and side
# slip are independent. A steering assist supplies part of the cornering force.
var road
var audio
var cars=[]
var player
var trial=false
var lap=1
var laps=2
var rank=6
var clock=0.
var last_split=0.
var splits=[]
var finishers=[]
var steer=0.
var side_speed=0.
var drift=0.
var drift_dir=0.
var boost=0.66
var nitro=false
var cooldown=0.
var shaking=0.
var drafting=false
var flash=""
var flash_time=0.
var done=false
var best=false
var opponent=0.
var replay=PackedVector3Array()
var ghost_data=PackedVector3Array()
var ghost_delta=0.
var brake=false
const GT=preload("res://vehicle.gd")
const RIVALS=["YOU","V. ROSSI","K. TANAKA","A. VEGA","L. DURAND","J. KIM"]

func _init(course,sfx,vehicles):
	road=course
	audio=sfx
	cars=vehicles
	player=cars[0]

func grid(solo):
	trial=solo
	laps=1 if solo else 2
	rank=1 if solo else cars.size()
	for c in cars:
		var i=c.id if c.id>0 else cars.size()
		c.meters=-i*7. if !trial else -7.
		c.lane=2.85 if i%2 else -2.85
		c.offset=c.lane if !trial else 0.
		c.velocity=0.
		c.yaw=0.
		c.swing=0.
		c.delay=.13+(.08*i)
		c.visible=!trial or c.id==0
		c.render(road,1.)

func message(label,t=1.2):
	flash=label
	flash_time=t

func hit(power):
	if cooldown<=0:
		audio.cue("crash")
		shaking=power
		cooldown=.43
		return true
	return false

func step(dt:float,gas:float,braking:bool,turn:float,handbrake:bool,boost_key:bool):
	if done: return
	brake=braking
	clock+=dt
	flash_time-=dt
	cooldown-=dt
	shaking=move_toward(shaking,0.,dt*2.3)
	var c=player
	var v=c.velocity
	var curve=road.curve(c.meters+v*.10)
	steer=move_toward(steer,turn,dt*(5.6 if turn!=0 else 7.2))
	var power_slide=handbrake and v>15 and (absf(steer)>.15 or absf(curve)>.002 or drift>.05)
	if power_slide and drift<.05:
		drift_dir=signf(steer if absf(steer)>.15 else curve)
	drift=move_toward(drift,1. if power_slide else 0.,dt*(3.8 if power_slide else 3.25))
	var can_boost=boost_key and boost>(0. if nitro else .085) and !braking
	if can_boost and !nitro: audio.cue("boost")
	nitro=can_boost
	if nitro: boost=maxf(0.,boost-dt*.29)
	else: boost=minf(1.,boost+dt*(drift*.27+(.14 if drafting else 0.)+v*.00027))
	var drive=gas*(15.4-9.3*pow(minf(v/70.,1.),1.42))
	var drag=1.35+.00106*v*v+drift*3.7
	if gas<.01 and !nitro: drag+=3.6
	if absf(c.offset)>6.55: drag+=10
	if braking: drive=-28.
	elif nitro: drive=27.
	elif v>70.: drive-=10.
	v=clampf(v+dt*(drive-drag),0,86.5)
	var cornering=clampf(curve*v*v,-79,79)
	var slide_factor=1.-drift*.59
	var aim=steer*minf(v*.49,12.+.064*v)*(1.-drift*.26)
	var slip=cornering*(.125+.04*v/70.)*slide_factor
	var grip=lerpf(6.7,4.7,drift)
	side_speed=lerpf(side_speed,aim-slip,1.-exp(-grip*dt))
	c.offset+=side_speed*dt
	var yaw=steer*minf(.16,v*.012)-.002*cornering+drift_dir*drift*.35
	c.yaw=lerpf(c.yaw,yaw,1.-exp(-dt*8.5))
	if absf(c.offset)>=7.27:
		if hit(.78):
			v*=.71
			side_speed=-signf(c.offset)*minf(6.,absf(side_speed)*.6)
		c.offset=signf(c.offset)*7.22
		v=maxf(0.,v-dt*12.)
	c.velocity=v
	c.meters+=v*dt*clampf(1.+curve*c.offset,.9,1.11)
	if !trial:
		opponents(dt)
	else:
		if replay.size()<=clock*20.:
			replay.append(Vector3(c.meters,c.offset,c.yaw))
		if !ghost_data.is_empty():
			var k=mini(floori(clock*20.),ghost_data.size()-1)
			ghost_delta=ghost_data[k].x-c.meters
	if c.meters>=lap*road.length_m:
		splits.append(clock-last_split)
		last_split=clock
		if lap==laps:
			done=true
			finishers.append(0)
			audio.cue("finish")
		else:
			lap+=1
			audio.cue("lap")
			message("FINAL LAP",1.65)

func opponents(dt):
	var c=player
	rank=1
	drafting=false
	opponent=0.
	for a in cars:
		if !a.id: continue
		var lead=a.meters-c.meters
		var diff=a.offset-c.offset
		if lead>0.: rank+=1
		var x=road.curve(a.meters+32.)
		var sharp=maxf(absf(x),absf(road.curve(a.meters+66.))*.85)
		var target=66.2-1.32*a.id-clampf(lead*.062,-7.,7.)-minf(19.,sharp*695.)
		var lane=a.lane*.70+1.32*sin(a.meters*.018+a.id)+clampf(x*143,-2.,2.)
		for b in cars:
			if a==b: continue
			var gap=b.meters-a.meters
			if gap>0 and gap<22 and absf(b.offset-a.offset)<2.58:
				var direction=1 if b.offset<a.offset else -1
				if absf(b.offset+direction*2.94)>5.95: direction=-direction
				lane=b.offset+direction*3.
				if gap<6. and absf(b.offset-a.offset)<2.05:
					target=minf(target,b.velocity*.91)
					a.velocity=minf(a.velocity,b.velocity)
					if gap<4.65: a.meters=b.meters-4.65
				break
		a.delay-=dt
		if a.delay>0: continue
		a.velocity=move_toward(a.velocity,target,dt*(22 if target<a.velocity else 13.8-.39*a.id))
		a.swing=lerpf(a.swing,clampf((lane-a.offset)*1.85,-4.2,4.2),1.-exp(-dt*5.))
		a.yaw=a.swing*.019
		a.offset=clampf(a.offset+dt*a.swing,-5.95,5.95)
		a.meters+=a.velocity*dt
		if a.meters>=laps*road.length_m and !finishers.has(a.id): finishers.append(a.id)
		opponent=maxf(opponent,clampf(1.-absf(lead)*.04,0.,1.)*minf(1.,a.velocity*.06))
		if lead>5 and lead<25 and absf(diff)<2. and c.velocity>21: drafting=true
		if absf(lead)<4.52 and absf(diff)<2.1:
			if lead>3.3 and c.velocity>a.velocity:
				if hit(.6):
					c.velocity=lerpf(c.velocity,a.velocity,.59)
					a.velocity+=2.6
				c.meters=a.meters-4.52
			else:
				var push=1 if diff>=0 else -1
				if absf(diff)<1.9: hit(.4)
				var overlap=2.12-absf(diff)
				c.offset=clampf(c.offset-push*overlap*.43,-7.22,7.22)
				a.offset=clampf(c.offset+push*2.12,-7.15,7.15)
				side_speed-=push*dt*21.
