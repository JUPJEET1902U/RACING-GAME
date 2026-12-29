extends Node3D
## Only visual construction. Axes, distances, banking and offsets come from Course.
const Batch = preload("res://mesh_batch.gd")
const Pavement = preload("res://road_surface.gd")
const WHITE = Color("e2e0d6")
const GREY = Color("88939c")
const INK = Color("253246")
const RED = Color("c1301f")
const YELLOW = Color("ffbf0e")
const PANEL = Color("bdb9af")
const STEEL = Color("a2adb1")
const BLACK = Color("1c2734")
const APEXES = [239,420,491,633,805,941,1018,1155,1295,1398,1648,1754,1965,2099,2342,2558]
var road
var pavement=Pavement.new()
var high=pavement.make(false)
var fast=pavement.make(true)
var paint=ShaderMaterial.new()
var simple=ShaderMaterial.new()
var signs=ShaderMaterial.new()
var slab=Batch.new()
var hardware=Batch.new()
var trim=Batch.new()
var runs=[]
var rails=[]
var details=[]
var line=PackedColorArray()

func build(track):
	road=track
	paint.shader=preload("res://trackside.gdshader")
	paint.set_shader_parameter("weather",preload("res://coast/weather.jpg"))
	simple.shader=preload("res://simple.gdshader")
	signs.shader=preload("res://catch.gdshader")
	prepare_line()
	for first in range(0,road.length_m,96):
		var end=mini(first+96,road.length_m)
		make_road(first,end)
		for s in range(first,end,2):
			var stop=mini(s+2,end)
			verges(s,road.at(s),road.at(stop))
		rails.append(hardware.flush(self,paint,510.))
		details.append(trim.flush(self,paint,155.,true))
	grid()
	markers()
	fences()

func set_detail(low:bool):
	for node in runs:
		node.material_override=fast if low else null
		node.visibility_range_end=340 if low else 760
	for node in rails:
		node.material_override=simple if low else null
		node.visibility_range_end=248 if low else 480
	for node in details:
		if node: node.visible=!low

func prepare_line():
	# Smoothly fade the rubber toward the outside of the next turn at entry.
	for s in road.length_m:
		var bend=0.
		for k in range(-24,25,6):
			bend+=road.curve(s+k)/9.
		var offset=clampf(bend*290.-road.curve(s+59)*118.,-4.2,4.2)
		var braking=0.
		for apex in APEXES:
			var gap=apex-s
			if gap>0 and gap<65:
				braking=maxf(braking,smoothstep(1.,20.,gap)*(1.-smoothstep(31.,65.,gap)))
		line.append(Color(.5+offset*.1,braking,smoothstep(.002,.014,absf(bend))))

func make_road(first:int,end:int):
	var p=PackedVector3Array()
	var n=PackedVector3Array()
	var uv=PackedVector2Array()
	var t=PackedFloat32Array()
	var rubber=PackedColorArray()
	var index=PackedInt32Array()
	for s in range(first,end+1):
		var frame=road.at(s)
		var right=frame.basis.x
		for x in [-8.,-4.,0.,4.,8.]:
			var v=p.size()
			p.append(frame.origin+right*x)
			n.append(frame.basis.y)
			t.append_array([right.x,right.y,right.z,1.])
			uv.append(Vector2(x,s))
			rubber.append(line[s%road.length_m])
			if s>first and x>-8.:
				index.append_array([v-6,v-1,v,v-6,v,v-5])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=p
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TANGENT]=t
	arrays[Mesh.ARRAY_COLOR]=rubber
	arrays[Mesh.ARRAY_INDEX]=index
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,high)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	runs.append(node)

func verges(s:int,a:Transform3D,b:Transform3D):
	var curve=road.curve(s)
	var town=s<470 or s>2530 or (s>1540 and s<2050)
	if s%12<4 and s>5 and s<road.length_m-60:
		hardware.strip(a,b,-.074,.017,.074,.017,Color("ddd9c9"))
	for side in [-1,1]:
		var edge=side*6.7
		hardware.strip(a,b,edge-.095,.021,edge+.095,.021,WHITE)
		var curb=curve*side>.0035 or (absf(curve)>.009) or s<66 or s>2670
		if curb:
			var stripe=RED if s%4 else WHITE
			hardware.strip(a,b,7.28*side-.42,.066,7.28*side+.42,.066,stripe)
			hardware.strip(a,b,6.86*side,.066,6.78*side,.006,stripe)
			if s%4==0:
				trim.strip(a,b,7.67*side-.035,.073,7.67*side+.035,.073,Color("a69886"))
		else:
			hardware.strip(a,b,7.55*side-.34,.017,7.55*side+.34,.017,Color("787875"))
			hardware.strip(a,b,7.29*side-.039,.026,7.29*side+.039,.026,Color("35383b"))
			if s%16==0:
				trim.box(a,Vector3(7.5*side,.025,0),Vector3(.37,.025,.96),BLACK)
				for j in 7:
					trim.box(a,Vector3(7.5*side,.044,j*.143-.43),Vector3(.35,.018,.052),GREY)
		hardware.strip(a,b,8.86*side-.95,-.012,8.86*side+.95,-.012,Color("b7a991") if !town else Color("aba8a2"))
	# W-beam steel follows the road. The sea remains visible over the top.
	hardware.strip(a,b,-8.62,.83,-8.47,.72,Color("c8ced2"))
	hardware.strip(a,b,-8.47,.72,-8.6,.55,GREY)
	hardware.strip(a,b,-8.6,.55,-8.47,.42,Color("b2bcc1"))
	hardware.strip(a,b,-8.47,.42,-8.6,.26,Color("697987"))
	if s%4==0:
		hardware.box(a,Vector3(-8.66,.39,0),Vector3(.18,.87,.15),GREY)
		trim.box(a,Vector3(-8.52,.73,0),Vector3(.11,.057,.065),INK)
	if s%16==0:
		trim.box(a,Vector3(-8.61,.935,0),Vector3(.14,.33,.13),WHITE)
		trim.box(a,Vector3(-8.61,1.,.07),Vector3(.14,.15,.04),RED)
	var accent=s%36<6 or absf(curve)>.009 and s%12<6
	var color=RED if accent else PANEL
	hardware.strip(a,b,8.4,-.02,8.64,.47,color.darkened(.15))
	hardware.strip(a,b,8.64,.47,8.66,1.,color)
	hardware.strip(a,b,8.66,1.,9.13,1.,WHITE)
	hardware.strip(a,b,9.13,1.,9.13,-.03,PANEL)
	if s%6==0:
		trim.box(a,Vector3(8.638,.725,0),Vector3(.04,.53,.041),Color("655f59"))
	if s%12==0:
		trim.box(a,Vector3(8.611,.78,0),Vector3(.063,.145,.2),YELLOW)
	if absf(curve)>.010 and s%10==0 and (s<790 or s>976): chevron(s,-signf(curve))
	if s%42==0 and town:
		lamp(s)
	if s%54==0 and s>2080 and s<2500:
		utility(s)

func chevron(s,side):
	var t=road.at(s,side*9.18)
	hardware.box(t,Vector3(0,1.15,0),Vector3(.1,2.3,.1),GREY)
	t=t.rotated_local(Vector3.UP,-side*.87)
	hardware.box(t,Vector3(0,2.,0),Vector3(1.65,1.53,.11),WHITE)
	hardware.box(t,Vector3(0,2.,.06),Vector3(1.55,1.43,.06),BLACK)
	for j in [-1,1]:
		var arm=t.translated_local(Vector3(0,2+j*.29,.102)).rotated_local(Vector3.BACK,j*side*.76)
		hardware.box(arm,Vector3.ZERO,Vector3(.998,.31,.025),YELLOW)

func lamp(s):
	var t=road.at(s,9.54)
	hardware.box(t,Vector3(0,4.42,0),Vector3(.13,8.96,.13),INK)
	hardware.box(t,Vector3(0,.95,0),Vector3(.24,2,.24),INK)
	hardware.beam(t*Vector3(0,8.85,0),t*Vector3(-2.31,9.47,0),.107,INK)
	hardware.box(t,Vector3(-2.5,9.46,0),Vector3(.98,.15,.32),INK)
	trim.box(t,Vector3(-2.5,9.37,0),Vector3(.8,.06,.25),WHITE)

func utility(s):
	var t=road.at(s,10.12)
	hardware.box(t,Vector3(0,5.56,0),Vector3(.225,11.5,.225),Color("745d44"))
	hardware.box(t,Vector3(0,10.6,0),Vector3(2.05,.16,.16),Color("625949"))
	if s+54>=2500: return
	for x in [-.8,.8]:
		var last=t*Vector3(x,10.73,0)
		for j in range(1,10):
			var point=road.at(s+j*6,10.12+x,10.73-sin(PI*j/9)*1.63).origin
			trim.beam(last,point,.028,BLACK)
			last=point

func label(t:Transform3D,caption:String,height:float,tint:Color):
	var sign=Label3D.new()
	sign.font=preload("res://fonts/display.ttf")
	sign.text=caption
	sign.font_size=96
	sign.pixel_size=height/96.
	sign.outline_size=0
	sign.modulate=tint
	sign.transform=t
	sign.visibility_range_end=145
	add_child(sign)

func grid():
	for i in range(-16,16):
		for j in 3:
			slab.box(road.at(-j*.4,i*.4+.2,.025),Vector3.ZERO,Vector3(.401,.012,.41),WHITE if (i+j)%2==0 else BLACK)
	for j in range(1,10):
		var t=road.at(-j*7,(1 if j%2 else -1)*2.85)
		slab.box(t,Vector3(0,.024,-2.66),Vector3(3.4,.02,.16),WHITE)
		for f in [-1,1]: slab.box(t,Vector3(1.65*f,.024,-2.22),Vector3(.11,.02,1),WHITE)
		slab.box(t,Vector3(0,.023,-1.46),Vector3(.86,.02,.12),YELLOW)
	slab.flush(self,paint,125.)
	for s in [0,1503]:
		var t=road.at(s)
		for side in [-1,1]:
			for i in [-1,1]:
				slab.box(t,Vector3(side*9.52,4,i*.59),Vector3(.36,8.2,.36),INK)
				slab.box(t,Vector3(side*9.52,2.,i*.59),Vector3(.41,4.,.41),RED)
			for j in 6:
				slab.beam(t*Vector3(side*9.52,j+1,(-1 if j%2 else 1)*.59),t*Vector3(side*9.52,j+2,(1 if j%2 else -1)*.59),.095,STEEL)
			for i in 3:
				var ribbon=t.translated_local(Vector3(side*(5.58+i*1.24),7,.765)).rotated_local(Vector3.BACK,-.38)
				slab.box(ribbon,Vector3.ZERO,Vector3(.69,1.7,.04),YELLOW)
		slab.box(t,Vector3(0,7,0),Vector3(20.1,2.13,1.45),Color("0b1629"))
		for j in [-1,1]:
			slab.box(t,Vector3(0,7+j*1.08,0),Vector3(20.1,.084,1.54),STEEL)
		label(t.translated_local(Vector3(0,7,.762)),"VELOCE    /    RIVIERA",1.39,WHITE)
		if !s:
			for j in range(-2,3):
				slab.box(t,Vector3(j*.59,5.59,.19),Vector3(.55,.75,.32),BLACK)
				for y in [5.45,5.76]:
					slab.box(t,Vector3(j*.59,y,.38),Vector3(.26,.23,.08),Color("9b1910"))
		slab.flush(self,paint,320.,true)

func markers():
	for s in [420,633,805,1018,1295,1648,1965,2342,2558]:
		var side=-signf(road.curve(s))
		for distance in [100,50]:
			var t=road.at(s-distance,side*9.58)
			slab.box(t,Vector3(0,1.,0),Vector3(.09,2.,.095),GREY)
			slab.box(t,Vector3(0,2.17,0),Vector3(1.58,1.03,.10),WHITE)
			slab.box(t,Vector3(0,1.72,.065),Vector3(1.58,.16,.025),Color("167786"))
			label(t.translated_local(Vector3(0,2.23,.064)),str(distance),.92,BLACK)
			slab.flush(self,paint,155.)
	for s in [105,508,759,1097,1498,1840,2080,2510]:
		var t=road.at(s,11.72)
		slab.box(t,Vector3(0,.73,0),Vector3(2.42,1.68,3.24),Color("c84924"))
		slab.box(t,Vector3(0,2.01,0),Vector3(2.32,.93,3.06),Color("233849"))
		for x in [-1.16,1.16]:
			for z in [-1.53,0,1.53]:
				slab.box(t,Vector3(x,2.14,z),Vector3(.12,1.24,.12),WHITE)
		slab.box(t,Vector3(0,2.74,0),Vector3(2.83,.19,3.63),WHITE)
		slab.box(t,Vector3(-.81,2.97,.84),Vector3(.21,.29,.23),YELLOW)
		label(t.translated_local(Vector3(0,1.23,1.65)),"MARSHAL",.46,WHITE)
		slab.flush(self,paint,178.,true)

func fences():
	for interval in [[-124,83],[224,294],[1570,1650],[1890,2000]]:
		var net=Batch.new()
		for i in range(interval[0],interval[1],4):
			var a=road.at(i,9.24)
			var b=road.at(i+4,9.24)
			slab.box(a,Vector3(0,1.85,0),Vector3(.086,3.8,.086),GREY)
			slab.beam(a*Vector3(0,3.71,0),a*Vector3(-.48,4.19,0),.08,GREY)
			slab.beam(a*Vector3(0,3.67,0),b*Vector3(0,3.67,0),.047,GREY)
			net.strip(a,b,0,1.,0,3.68,WHITE)
			net.coords.append_array([Vector2.ZERO,Vector2(4,0),Vector2(4,2.68),Vector2(0,2.68)])
		slab.flush(self,paint,248.)
		details.append(net.flush(self,signs,178.))
