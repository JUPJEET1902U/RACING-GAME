extends SceneTree
# Deterministic driving checks. Simulate controls at 10 Hz and dynamics at 100 Hz.
const Race=preload("res://race.gd")
const Car=preload("res://vehicle.gd")
var course=preload("res://course.gd").new()
var fleet=[]
var events=[]
var failures=[]

func cue(event):
	events.append(event)

func check(condition,label):
	if !condition: failures.append(label)

func simulate(trial,boost):
	var r=Race.new(course,self,fleet)
	r.grid(trial)
	var c=r.player
	var steering=0.
	for j in 14000:
		var turn=course.curve(c.meters+c.velocity*.16)
		if j%10==0:
			var target=turn*c.velocity*c.velocity*.155-c.offset*2-r.side_speed*.43
			steering=0. if absf(target)<1 else signf(target)
		var nitro=boost and r.boost>.11 and absf(turn)<.005 and c.velocity>45.
		r.step(.01,1.,false,steering,false,nitro)
		check(absf(c.offset)<7.28 and is_finite(c.velocity),"bounds")
		if r.done: break
	check(r.done and r.splits.size()==r.laps,"finish")
	check(r.rank==1,"clean run wins")
	check(r.finishers.has(0),"classified")
	check(r.clock>30*r.laps,"plausible time")
	var end=r.clock
	r.step(.01,1.,false,0.,false,false)
	check(end==r.clock,"finish lock")
	print("Trial" if trial else "Circuit"," ",end,"s, rank ",r.rank)
	return r

func _initialize():
	for i in 6: fleet.append(Car.new(i))
	check(course.at(-.1).origin.distance_to(course.at(.1).origin)<.25,"lap seam")
	var plain=simulate(false,false)
	var fast=simulate(false,true)
	check(fast.clock<plain.clock and events.has("boost"),"nitro advantage")
	var lap=simulate(true,false)
	check(absf(lap.replay.size()*.05-lap.clock)<.06,"ghost sampling")
	var r=Race.new(course,self,fleet)
	r.grid(false)
	var c=r.player
	for j in 400: r.step(.01,1.,false,0.,false,false)
	var before=c.velocity
	for j in 50: r.step(.01,0.,true,0.,false,false)
	check(c.velocity<before-10,"braking")
	before=r.boost
	for j in 30: r.step(.01,1.,false,1.,true,false)
	check(r.drift>.8 and r.boost>before,"drift recharge")
	c.offset=7.26
	r.side_speed=10.
	r.cooldown=0
	events.clear()
	r.step(.01,1.,false,1.,false,false)
	check(events.has("crash") and r.side_speed<0.,"barrier impact")
	r.grid(false)
	for other in fleet: other.free()
	if !failures.is_empty(): push_error(failures.slice(0,6))
	else: print("All race checks passed")
	quit(0 if failures.is_empty() else 1)
