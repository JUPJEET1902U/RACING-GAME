extends Node2D
const BOLD=preload("res://fonts/barlow-Barlow-Bold.ttf")
const TALL=preload("res://fonts/display.ttf")
const YELLOW=Color("ffda17")
const INK=Color("071322")
const WHITE=Color("ffffff")
const ICE=Color("5de7ff")
const SILVER=Color("cdd8e3")
var logo=FontVariation.new()
var game
var hover=""
var selected=0
var items=[]
var zones={}
var width=1440.
var height=810.
var y0=0.
var left=0.
var fade
var bottom
var top

func _ready():
	logo.base_font=preload("res://fonts/logo.ttf")
	logo.variation_opentype={ 2003265652:900.0 }
	logo.spacing_glyph=-4
	fade=gradient([Color("040d1dfa"),Color("071122cd"),Color("04142c00")],[0.,.36,1.])
	bottom=gradient([Color("010a19e4"),Color("04112200")],[0.,1.],true)
	top=gradient([Color("08162dd7"),Color("09162900")],[0.,1.],true)

func gradient(colors,offsets,vertical=false):
	var t=GradientTexture2D.new()
	t.gradient=Gradient.new()
	t.gradient.offsets=PackedFloat32Array(offsets)
	t.gradient.colors=PackedColorArray(colors)
	t.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	return t

func pick(p):
	for key in zones:
		if zones[key].has_point(p): return key
	return ""

func text(s,x,y,size_,col=WHITE,font=BOLD,align=0,slant=0.,scale_x=1.):
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x
	draw_set_transform_matrix(Transform2D(Vector2(scale_x,0),Vector2(slant,1),Vector2(x,y)))
	draw_string(font,Vector2(-w*align,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,col)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func spaced(s,x,y,size_,gap,col):
	for letter in s:
		text(letter,x,y,size_,col)
		x+=BOLD.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x+gap

func poly(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func slab(x,y,w,h,c,skew=.19):
	var d=h*skew
	poly([Vector2(x+d,y),Vector2(x+w+d,y),Vector2(x+w,y+h),Vector2(x,y+h)],c)

func line(x,y,u,v,c,w=2.):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func icon(symbol,x,y,c,s=1.):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	match symbol:
		"race":
			line(-15,14,-10,-14,c,2.6)
			for i in 4:
				for j in 3:
					if (i+j)%2==0: slab(-9+i*6-j*1.14,-14+j*6,6.2,6,c)
		"trial":
			draw_arc(Vector2(0,2),11,0,TAU,32,c,2.5,true)
			line(-4,-14,4,-14,c,2.8)
			line(8,-6,11,-10,c,3)
			line(0,2,4,-5,c,2.2)
		"garage":
			for f in [-1,1]:
				line(f*13,11,f*13,-5,c,2.5)
				line(f*13,-5,0,-13,c,2.5)
				line(f*8,11,f*8,0,c,2.5)
			for i in 3: line(-8,i*4,8,i*4,c,2.5)
		"controls":
			draw_polyline(PackedVector2Array([Vector2(-9,-8),Vector2(9,-8),Vector2(13,-5),Vector2(16,7),Vector2(14,10),Vector2(11,10),Vector2(6,5),Vector2(-6,5),Vector2(-11,10),Vector2(-14,10),Vector2(-16,7),Vector2(-13,-5),Vector2(-9,-8)]),c,2.3,true)
			line(-11,-1,-4,-1,c,2)
			line(-7.5,-4,-7.5,2,c,2)
			draw_circle(Vector2(6,0),1.55,c)
			draw_circle(Vector2(10,-3),1.55,c)
		"sound":
			poly([Vector2(-13,-4),Vector2(-8,-4),Vector2(-1,-10),Vector2(-1,10),Vector2(-8,4),Vector2(-13,4)],c)
			if game.muted:
				line(4,-4,12,4,c)
				line(12,-4,4,4,c)
			else:
				for r in [7,12]: draw_arc(Vector2.ZERO,r,-.75,.75,16,c,2.4,true)
		"fullscreen":
			for f in [-1,1]:
				for j in [-1,1]:
					line(f*11,j*10,f*4,j*10,c,2.4)
					line(f*11,j*10,f*11,j*3,c,2.4)
		"pause":
			for i in [-1,1]: line(i*5,-10,i*5,10,c,5)
		"home","back":
			line(-12,0,13,0,c,2.8)
			for f in [-1,1]: line(-12,0,-2,10*f,c,2.8)
		"again":
			draw_arc(Vector2.ZERO,11,-2.8,2.62,40,c,2.8,true)
			poly([Vector2(-14,-12),Vector2(-14,-1),Vector2(-3,-3)],c)
		"resume": poly([Vector2(-7,-12),Vector2(11,0),Vector2(-7,12)],c)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func button(tag,caption,x,y,w=326.,h=62.):
	var hot=tag==hover if items.has(hover) or hover==tag else selected==items.size()
	if hover!="" and hover in ["race","trial","garage","controls","home","again","resume","back","quality","auto"]: hot=tag==hover
	items.append(tag)
	zones[tag]=Rect2(x,y,w+h*.19,h)
	var ink=INK if hot else WHITE
	slab(x,y,w,h,YELLOW if hot else Color("07152ae6"))
	if !hot: slab(x,y,3,h,Color("ffffff57"))
	var has_icon=tag not in ["quality","auto"]
	if has_icon: icon(tag,x+41,y+h*.50,ink,.98)
	text(caption,x+(74 if has_icon else 23),y+h*.5+10,30,ink,TALL)
	if hot:
		for i in 2:
			var px=x+w-36+i*9
			line(px,y+h*.5-8,px+6,y+h*.5,ink,3)
			line(px+6,y+h*.5,px,y+h*.5+8,ink,3)

func small(tag,x,y):
	zones[tag]=Rect2(x-27,y-27,54,54)
	draw_circle(Vector2(x,y),25,YELLOW if tag==hover else Color("051326a8"),true,-1,true)
	icon(tag,x,y,INK if tag==hover else WHITE,.92)

func _draw():
	if !game:return
	var size_=get_viewport_rect().size
	width=size_.x
	height=size_.y
	y0=(height-810)*.5
	left=width*.068
	zones.clear()
	items.clear()
	if game.state in ["race","count"]:
		dashboard()
	else:
		draw_texture_rect(fade,Rect2(0,0,width*.60,height),false)
		draw_set_transform(Vector2(0,height),0,Vector2(1,-1))
		draw_texture_rect(bottom,Rect2(0,0,width,224),false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if game.state in ["pause","controls","finish"]: draw_rect(Rect2(0,0,width,height),Color("010a1b61"))
		small("fullscreen",width-66,62)
		small("sound",width-128,62)
		match game.state:
			"home": main_menu()
			"garage": garage()
			"pause":
				header("PAUSED")
				button("resume","RESUME",left,y0+315)
				button("again","RESTART",left,y0+389)
				button("controls","CONTROLS",left,y0+463)
				button("home","MAIN MENU",left,y0+537)
			"finish": results()
			"controls": controls()
	if height>width*1.15:
		draw_rect(Rect2(0,0,width,height),Color("031122ed"))
		text("ROTATE TO LANDSCAPE",width/2,height/2,72,WHITE,TALL,.5)

func header(title):
	slab(left,y0+163,50,7,YELLOW)
	text(title,left-3,y0+266,95,WHITE,TALL)

func main_menu():
	var x=left
	var y=y0+225
	var size_=106
	var w=logo.get_string_size("VELOCE",HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x
	var sx=519./w
	text("VELOCE",x-7,y+6,size_,Color("030e245c"),logo,0,-.245,sx)
	text("VELOCE",x-7,y,size_,WHITE,logo,0,-.245,sx)
	for i in 3: slab(x+1+i*23,y+22,15,24,YELLOW,.38)
	spaced("RIVIERA",x+88,y+46,34,16,YELLOW)
	slab(x+339,y+31,157,4,YELLOW)
	button("race","START RACE",x,y+115,340,67)
	button("trial","TIME TRIAL",x,y+192,340,62)
	button("garage","GARAGE",x,y+264,340,62)
	button("controls","CONTROLS",x,y+336,340,62)
	var solo=hover=="trial" or (hover=="" and selected==1)
	var px=width-206
	var py=height-81
	for i in 3: slab(px-243+i*10,py-23,10,19,[Color("24ce86"),WHITE,Color("ff4631")][i])
	text("COSTA LIGURE",px,py,34,WHITE,TALL,1.)
	text("2.73 KM    /    "+("1 LAP    /    SOLO" if solo else "2 LAPS    /    6 CARS"),px,py+29,17,SILVER,BOLD,1.)
	minimap(Vector2(width-122,py-6),.123,false)
	var record=game.profile.get_value("player","trial" if solo else "race",0.)
	if record>0: text("BEST    "+time_string(record),x,height-68,22,YELLOW)

func garage():
	header("GARAGE")
	text("V12   /   GT",left,y0+334,38,WHITE,TALL)
	var names=["Rosso Fuoco","Giallo Sole","Blu Corsa","Bianco","Viola","Verde","Rosa","Grafite"]
	text(names[game.paint_id].to_upper(),left,y0+372,19,YELLOW)
	for i in 8:
		var x=left+(i%4)*76
		var y=y0+405+floorf(i/4.)*72
		if i==game.paint_id or hover=="color"+str(i): slab(x-4,y-4,67,65,WHITE)
		slab(x,y,59,57,Color(game.GT.FINISHES[i]))
		zones["color"+str(i)]=Rect2(x,y,68,57)
	button("back","BACK",left,y0+597,302)

func controls():
	var x=left
	text("CONTROLS",x,y0+129,72,WHITE,TALL)
	var rows=[["Accelerate","W  /  ↑","RT"],["Brake","S  /  ↓","LT"],["Steer","A  D  /  ←  →","L STICK"],["Drift","SPACE","X"],["Nitro","SHIFT","A"],["Camera","C","Y"],["Pause","P  /  ESC","START"]]
	for j in rows.size():
		var y=y0+194+j*48
		text(rows[j][0].to_upper(),x,y,20,WHITE)
		text(rows[j][1],x+200,y,20,YELLOW)
		text(rows[j][2],x+378,y,20,ICE)
		line(x,y+13,x+485,y+13,Color("ffffff3c"),1.)
	text("Drift or follow a rival closely to recharge nitro.",x,y0+559,21,WHITE)
	button("auto","AUTO GAS   "+("ON" if game.automatic else "OFF"),x,y0+602,232,56)
	button("quality","GRAPHICS   "+("FAST" if game.low else "HIGH"),x+250,y0+602,248,56)
	button("back","BACK",x,y0+677,232,56)

func results():
	var r=game.race
	var title="TIME TRIAL" if r.trial else ("VICTORY" if r.rank==1 else str(r.rank)+["","","ND","RD","TH","TH","TH"][r.rank]+" PLACE")
	header(title)
	text(time_string(r.clock),left,y0+364,80,YELLOW,TALL)
	if r.best: text("PERSONAL BEST",left+315,y0+355,20,ICE)
	for i in r.splits.size():
		text("LAP  "+str(i+1),left,y0+420+i*44,23,WHITE)
		text(time_string(r.splits[i]),left+150,y0+420+i*44,23,WHITE)
	button("again","RACE AGAIN",left,y0+524)
	button("home","MAIN MENU",left,y0+597)

func time_string(seconds):
	var ms=int(seconds*1000.)
	return "%02d:%02d.%03d"%[ms/60000,(ms/1000)%60,ms%1000]

func map_point(s):
	var p=game.road.points[posmod(int(s),game.road.length_m)]
	return Vector2(p.x-355,p.z+128)

func minimap(origin,scale_,race):
	var path=PackedVector2Array()
	for s in range(0,game.road.length_m,14): path.append(origin+map_point(s)*scale_)
	path.append(path[0])
	draw_polyline(path,Color("061427be"),9 if race else 6,true)
	draw_polyline(path,Color("ffffffdf"),4 if race else 3,true)
	draw_circle(path[0],5,YELLOW)
	if race:
		for i in range(game.cars.size()-1,-1,-1):
			if game.race.trial and i>0:continue
			var c=game.cars[i]
			var p=origin+map_point(c.meters)*scale_
			draw_circle(p,10 if !i else 6,INK,true,-1,true)
			draw_circle(p,7 if !i else 4,YELLOW if !i else WHITE,true,-1,true)
		if game.race.trial and !game.race.ghost_data.is_empty():
			var ghost=game.race.ghost_data[mini(floori(game.race.clock*20),game.race.ghost_data.size()-1)]
			draw_circle(origin+map_point(ghost.x)*scale_,5,ICE)

func dashboard():
	var r=game.race
	var speed=roundi(r.player.velocity*3.6)
	var touch=game.mobile
	draw_texture_rect(top,Rect2(0,0,width,208),false)
	draw_set_transform(Vector2(0,height),0,Vector2(1,-1))
	draw_texture_rect(bottom,Rect2(0,0,width,231),false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	small("pause",width-60,59)
	var l=47.
	if !r.trial:
		text("POSITION",l+6,53,18,YELLOW)
		text(str(r.rank),l,120,78,WHITE,TALL)
		text("/ 6",l+49,118,37,SILVER,TALL)
		l+=126
	text("LAP",l+6,53,18,YELLOW)
	text(str(r.lap),l,120,78,WHITE,TALL)
	text("/ "+str(r.laps),l+47,118,37,SILVER,TALL)
	text(time_string(r.clock),width-117,82,55,WHITE,TALL,1.)
	if r.trial and !r.ghost_data.is_empty():
		text(("BEHIND   " if r.ghost_delta>0 else "AHEAD   ")+"%.1f M"%absf(r.ghost_delta),width-118,116,20,ICE,BOLD,1.)
	elif r.lap>1: text("LAP 1     "+time_string(r.splits[0]),width-118,116,20,YELLOW,BOLD,1.)
	var y=height-(210 if touch else 71)
	var x=width-62
	minimap(Vector2(144,y-53),.193,true)
	var color=ICE if r.nitro else WHITE
	text("%03d"%speed,x-91,y,100,color,TALL,1.)
	text("KM/H",x,y,22,WHITE,BOLD,1.)
	slab(x-66,y-68,53,39,YELLOW)
	text(str(game.audio.gear+1),x-37,y-38,31,INK,TALL,.5)
	for i in 23:
		slab(x-240+i*10.4,y-91,8,9,((Color("ff4e35") if i>18 else WHITE) if i<game.audio.rpm*.00295 else Color("ffffff4f")))
	text("NITRO",x-250,y+32,17,ICE)
	slab(x-183,y+18,176,12,Color("ffffff42"))
	if r.boost>.002: slab(x-183,y+18,176*r.boost,12,ICE)
	if r.flash_time>0. or game.state=="count":
		var tag=str(clampi(ceili(game.count),1,3)) if game.state=="count" else r.flash
		var sz=114 if tag.length()<4 else 72
		text(tag,width*.5+3,height*.32+4,sz,Color("06132298"),TALL,.5)
		text(tag,width*.5,height*.32,sz,YELLOW,TALL,.5)
	elif r.drift>.2 or r.drafting or r.nitro:
		text("NITRO" if r.nitro else ("DRIFT  +" if r.drift>.2 else "SLIPSTREAM  +"),width*.5,height*.79,36,ICE,TALL,.5)
	if !touch and (game.state=="count" or (r.clock<5 and speed<12)):
		var s="WASD   DRIVE       SPACE   DRIFT       SHIFT   NITRO"
		text(s,width*.5,height-32,20,WHITE,BOLD,.5)
	if touch:
		var keys=["left","right","brake","drift","boost"] if game.automatic else ["left","right","brake","drift","boost","gas"]
		for i in keys.size():
			var px=36+i*142 if i<2 else width-42-(keys.size()-i)*142
			var tag=keys[i]
			var pressed=game.touches.values().has(tag)
			zones[tag]=Rect2(px,height-139,138,128)
			slab(px,height-129,112,99,YELLOW if pressed else Color("08162bcc"))
			text({"left":"<","right":">"}.get(tag,tag.to_upper()),px+65,height-69,34,INK if pressed else WHITE,TALL,.5)
