extends RefCounted

# Latitudinal road frame, sampled at one metre intervals around a closed spline.
var points := PackedVector3Array()
var axes : Array[Basis] = []
var length_m : int
var turns := PackedFloat32Array()

func _init():
	var knots = [
		Vector3(0,15,0), Vector3(-14,12,-133), Vector3(12,17,-245),
		Vector3(132,26,-340), Vector3(155,35,-441), Vector3(246,40,-521),
		Vector3(405,46,-489), Vector3(528,53,-544), Vector3(612,50,-499),
		Vector3(595,38,-385), Vector3(504,33,-275), Vector3(534,29,-188),
		Vector3(655,23,-122), Vector3(724,14,-26), Vector3(700,11,89),
		Vector3(555,15,174), Vector3(406,24,166), Vector3(279,32,260),
		Vector3(171,29,289), Vector3(56,22,205), Vector3(10,19,112)]
	var path = Curve3D.new()
	path.bake_interval = 0.75
	for i in knots.size():
		var t = (knots[(i+1)%knots.size()] - knots[i-1])*0.166667
		path.add_point(knots[i],-t,t)
	path.add_point(knots[0],path.get_point_in(0))
	length_m = roundi(path.get_baked_length())
	for i in length_m:
		points.append(path.sample_baked(i*path.get_baked_length()/length_m,true))
	for i in length_m:
		var dir = (points[(i+4)%length_m]-points[i-4]).normalized()
		axes.append(Basis.looking_at(dir,Vector3.UP))
	for i in length_m:
		turns.append(axes[i-6].x.dot(-axes[(i+6)%length_m].z)/12.0)
	for i in length_m:
		axes[i] = axes[i].rotated(axes[i].z,clampf(-turns[i]*3.5,-0.075,0.075))

func at(s:float, x:float=0.0, h:float=0.0)->Transform3D:
	var a = posmod(floori(s),length_m)
	var b = (a+1)%length_m
	var t = s-floor(s)
	var base = axes[a].slerp(axes[b],t)
	return Transform3D(base,points[a].lerp(points[b],t)+base.x*x+base.y*h)

func curve(s:float)->float:
	return turns[posmod(roundi(s),length_m)]
