"""Veloce V12 R. Run with blender -b -t 4 -P art/build_car.py [-- render]."""
import bpy, math, mathutils, os, sys
from math import sin,cos,pi,sqrt
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
mats={}
def mat(name,color,metal=0,rough=.35,emission=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    bs=m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*color,1)
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    if emission:
        bs.inputs['Emission Color'].default_value=(*color,1)
        bs.inputs['Emission Strength'].default_value=emission
    mats[name]=m
    return name
paint=mat('Paint',(1,.054,.005),.27,.185)
carbon=mat('Carbon',(.015,.022,.032),.24,.32)
black=mat('Void',(.003,.004,.007),0,.75)
steel=mat('Titanium',(.18,.215,.245),.8,.26)
alloy=mat('Alloy',(.55,.58,.625),.77,.18)
rubber=mat('Rubber',(.012,.014,.018),0,.65)
rim=mat('Forged',(.055,.067,.08),.74,.29)
glass=mat('Glass',(.009,.021,.037),.39,.115)
silver=mat('Decals',(.91,.92,.925),.17,.31)
red=mat('Lens',(.35,.003,.008),.15,.2)
led=mat('TailLED',(1,.006,.01),.12,.19,2.4)
head=mat('FrontLED',(.68,.91,1),0,.25,2)
brake=mat('Caliper',(1,.315,.012),.22,.28)
# Merge the metal finishes on the wheels to keep browser draw calls low.
wheel_metal=mat('WheelMetal',(1,1,1),.72,.255)
wheel_nodes=mats[wheel_metal].node_tree
wheel_color=wheel_nodes.nodes.new('ShaderNodeVertexColor')
wheel_color.layer_name='Finish'
wheel_nodes.links.new(wheel_color.outputs['Color'],wheel_nodes.nodes['Principled BSDF'].inputs['Base Color'])
def begin():
    global verts,faces,surfs,sm
    verts=[];faces=[];surfs=[];sm=[]
def done(name,origin=(0,0,0)):
    geo=bpy.data.meshes.new(name)
    geo.from_pydata([Vector(v)-Vector(origin) for v in verts],[],faces)
    geo.update()
    if name.startswith('Wheel'):
        color=geo.color_attributes.new(name='Finish',type='FLOAT_COLOR',domain='CORNER')
        for j,poly in enumerate(geo.polygons):
            m=surfs[j]
            if m==rubber:
                col=(1.,1.,1.,1.)
            else:
                col=mats[m].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value
                surfs[j]=wheel_metal
            for i in poly.loop_indices:color.data[i].color=col
        geo.update()
    used=list(dict.fromkeys(surfs))
    for k in used:geo.materials.append(mats[k])
    for f,m,s in zip(geo.polygons,surfs,sm):
        f.material_index=used.index(m)
        f.use_smooth=s
    ob=bpy.data.objects.new(name,geo)
    sc.collection.objects.link(ob)
    ob.location=origin
    return ob
def add(rows):
    i=len(verts)
    verts.extend(rows)
    return list(range(i,len(verts)))
def face(idx,m,s=False):
    faces.append(idx);surfs.append(m);sm.append(s)
def grid(rows,m,flip=False,smooth=True,closed=False):
    data=[add(r) for r in rows]
    for i,(a,b) in enumerate(zip(data,data[1:])):
        for j in range(len(a)-int(not closed)):
            k=(j+1)%len(a)
            q=[a[j],a[k],b[k],b[j]]
            face(q[::-1] if flip else q,m(i,j) if callable(m) else m,smooth)
def solid(a,b,m):
    # convex prism from polygon a to polygon b
    delta=Vector(b[0])-Vector(a[0])
    if mathutils.geometry.normal([Vector(v) for v in a]).dot(delta)>0:a=a[::-1];b=b[::-1]
    x=add(a);y=add(b)
    face(x,m);face(y[::-1],m)
    for i in range(len(x)):face([x[i],y[i],y[i-1],x[i-1]],m)
def box(c,size,m):
    x,y,z=c;w,d,h=[v*.5 for v in size]
    solid(*[[(x+u*w,y+v*d,z+s*h) for u,v in ((1,1),(1,-1),(-1,-1),(-1,1))] for s in [-1,1]],m)
def tube(path,r,m,n=6,ax=None):
    path=list(map(Vector,path))
    rows=[]
    for i,p in enumerate(path):
        d=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        u=(d.cross(Vector(ax)).normalized() if ax else d.orthogonal().normalized())
        v=d.cross(u)
        rows.append([p+r*(u*cos(j*2*pi/n)+v*sin(j*2*pi/n)) for j in range(n)])
    grid(rows,m,closed=True)
    for c in [rows[0][::-1],rows[-1]]:face(add(c),m)
def mix(a,b,t):return a*(1-t)+b*t
def seq(a,b,n):return [mix(a,b,i/n) for i in range(n+1)]
def interp(knots,t):
    if t<=knots[0][0]:return knots[0][1:]
    for i,(a,b) in enumerate(zip(knots,knots[1:])):
        if a[0]<=t<=b[0]:
            p=knots[max(0,i-1)];q=knots[min(i+2,len(knots)-1)]
            v=(t-a[0])/(b[0]-a[0]);u=1-v
            return [mix(x,y,v*v*(3-2*v))+(b[0]-a[0])*u*v*((y-z)*u/(b[0]-p[0])-(w-x)*v/(q[0]-a[0])) for x,y,z,w in zip(a[1:],b[1:],p[1:],q[1:])]
    return knots[-1][1:]
def poly_y(points,y,depth,m):
    solid(*[[(x,d,z) for x,z in points] for d in [y,y+depth]],m)
def poly_z(points,z,depth,m):
    solid(*[[(x,y,d) for x,y in points] for d in [z,z+depth]],m)
def poly_x(points,x,depth,m):
    solid(*[[(d,y,z) for y,z in points] for d in [x,x+depth]],m)
# total length 4.62 m, wheelbase 2.84 m
shape=[
# Y width deck haunch outer
(-2.23,.925,.813,.805,.729),
(-2.05,1.006,.851,.861,.773),
(-1.65,1.05,.876,.93,.829),
(-1.27,1.046,.86,.936,.827),
(-.94,1.02,.835,.873,.78),
(-.42,.977,.77,.792,.737),
(.23,.958,.728,.747,.699),
(.66,.978,.726,.782,.726),
(1.09,.998,.667,.824,.77),
(1.46,1.006,.59,.857,.758),
(1.72,1.005,.559,.818,.722),
(2.04,.972,.505,.674,.56),
(2.26,.879,.454,.489,.418)]
def deck(y,x):
    w,c,h,d=interp(shape,y)
    return interp([(0,c),(.25,c-.003),(.45,c-.011),(.56,c-.012),(.72,mix(c,h,.64)),(.818,h-.007),(.89,h),(.94,mix(h,d,.15)),(.985,mix(h,d,.59)),(1,d)],min(1,abs(x/w)))[0]
def side(y,z):
    w,c,h,d=interp(shape,y)
    return w+interp([(.145,-.062),(.234,-.02),(.285,-.014),(.455,-.028),(.578,-.006),(d,0)],min(z,d))[0] if d>.63 else w-.055*max(0,d-z)/d
begin()
ys=[-2.23,-2.16,-2.05,-1.87,1.87,2.04,2.16,2.26]+seq(-.96,.96,20)
for a in [-1.42,1.42]:ys.extend([a+.407*cos(j*pi/22) for j in range(23)])
ys.sort()
def low(y):
    return max(.355+sqrt(max(0,.407**2-(abs(y)-1.42)**2)) if abs(abs(y)-1.42)<.40701 else .145,.145)
for s in [-1,1]:
    rows=[];flank=[]
    for y in ys:
        w,c,h,d=interp(shape,y)
        rows.append([(s*f*w,y,deck(y,w*f)) for f in [0,.25,.45,.56,.72,.818,.89,.94,.985,1]])
        flank.append([(s*side(y,z),y,z) for z in seq(d,low(y),7)])
    grid(rows,paint,s<0)
    grid(flank,paint,s<0)
    # wheel arches, wheel wells and painted flanges
    for a in [-1.42,1.42]:
        arc=[(a+.407,.145)]+[(a+.407*cos(t),.355+.407*sin(t)) for t in seq(0,pi,22)]+[(a-.407,.145)]
        grid([[(s*side(y,z),y,z),(s*.698,y,z)] for y,z in arc],black,s<0)
        tube([(s*side(y,z),y,z) for y,z in arc],.011,paint,6,(1,0,0))
        poly_x(arc,s*.685,s*.02,black)
        for d in [-1,1]:
            y=a+d*.407
            b=a+d*.46
            if y<-1.9:b=-1.87
            poly_x([(y,.15),(y,.36),(b,.5),(b,.15)],s*(side(y,.3)-.05),s*.051,paint)
    # rocker fins
    poly_z([(s*x,y) for x,y in [(.86,1.024),(1,1.024),(1.028,-.725),(1.055,-1.024),(.83,-1.024)]],.104,.047,carbon)
    poly_x([(-.99,.139),(-.942,.27),(-.57,.146),(.978,.134),(.964,.112)],.993*s,.018*s,carbon)
    poly_x([(-.935,.143),(-.898,.186),(-.432,.137),(.925,.126),(.925,.115)],1.012*s,.009*s,paint)
    # side air intake
    def flank_mesh(points,m,offset=.01):
        rows=[]
        for i,((a,b,c),(d,e,f)) in enumerate(zip(points,points[1:])):
            for t in seq(0,1,4)[(0 if i==0 else 1):]:
                y=mix(a,d,t);lo=mix(b,e,t);hi=mix(c,f,t)
                rows.append([(s*(side(y,z)+offset),y,z) for z in seq(lo,hi,4)])
        grid(rows,m,s>0)
    flank_mesh([(-1,.25,.576),(-.899,.205,.655),(-.706,.24,.635),(-.51,.31,.569),(-.211,.465,.475)],black,.019)
    flank_mesh([(-.912,.188,.249),(-.69,.221,.353),(-.46,.31,.376),(.38,.218,.249),(.962,.199,.231)],carbon,.034)
    flank_mesh([(-.852,.267,.3),(-.696,.321,.339),(-.455,.354,.369),(.25,.254,.258)],paint,.043)
    for y in [-.903,-.843,-.783]:
        tube([(s*(side(y,z)+.033),y,z) for z in seq(.33,.586,5)],.01,rim,5,(1,0,0))
    # rear corner extractors with paint flashes and carbon splitters
    flank_mesh([(-2.223,.146,.439),(-2.16,.156,.497),(-2.086,.149,.512),(-1.883,.201,.298)],carbon,.014)
    flank_mesh([(-2.221,.363,.392),(-2.16,.382,.404),(-2.057,.387,.394)],red,.023)
    for i in range(3):
        z=.188+.049*i
        flank_mesh([(-2.202,z,z+.01),(-2.11,z+.014,z+.027),(-1.981-i*.019,z+.04,z+.043)],rim,.027)
    poly_z([(s*.765,-2.301),(s*.932,-2.288),(s*1.016,-1.84),(s*.757,-1.84)],.104,.035,carbon)
    flank_mesh([(-2.216,.612,.722),(-2.105,.656,.723),(-1.979,.727,.729)],carbon,.011)
    flank_mesh([(-2.219,.682,.704),(-2.067,.715,.719)],led,.018)
    # corner dive planes
    for i in range(2):
        z=.187+i*.062
        solid(*[[(s*(side(y,h)+o),y,h+dz) for y,h,o in [(1.927,z+.109,.003),(1.991,z+.054,.059),(2.233,z,.029),(2.221,z,-.041),(1.92,z+.076,-.02)]] for dz in [0,.013]],carbon)
    # door seams & handle
    outline=[(-.51,.754),(-.47,.577),(-.209,.478),(-.34,.34),(-.18,.27),(.743,.254),(.846,.307),(.859,.526),(.786,.752)]
    pts=[]
    for a,b in zip(outline,outline[1:]):
        for u in [0,.2,.4,.6,.8]:
            y,z=[mix(i,j,u) for i,j in zip(a,b)]
            pts.append((s*(side(y,z)+.004),y,z))
    tube(pts,.0045,rim,4,(1,0,0))
    tube([(s*(side(y,.68)+.01),y,.68) for y in [-.372,-.23]],.016,carbon,6)
    # race number decal
    def decal(path,m=silver,width=.03):
        for a,b in zip(path,path[1:]):
            y,z=a;v,w=b
            if s==1 and m==silver:
                y=.567-y;v=.567-v
            delta=Vector((w-z,y-v)).normalized()*width*.5
            xy=[(mix(y,v,k)+delta.x*d,mix(z,w,k)+delta.y*d) for k,d in [(0,1),(0,-1),(1,-1),(1,1)]]
            solid(*[[(s*(side(u,t)+r),u,t) for u,t in xy] for r in [.006,.009]],m)
    decal([(.273,.613),(.404,.613),(.46,.4),(.34,.4),(.273,.613)],width=.041)
    decal([(.213,.613),(.082,.613),(.222,.387)],width=.042)
    for i in range(3):decal([(.7-i*.054,.397),(.65-i*.054,.51)],carbon,.031)
# base and bumper bases
box((0,0,.159),(1.65,4.38,.086),black)
for side_y in [-2.23,2.26]:
    w,c,h,d=interp(shape,side_y)
    pts=[(x,deck(side_y,x)) for x in seq(-w,w,44)]+[(w-.055,.143),(-w+.055,.143)]
    poly_y(pts,side_y,-math.copysign(.04,side_y),paint)
# aerodynamic taper canopy
canopy=[
(-1.854,.586,.86,.851),
(-1.525,.625,.891,.942),
(-1.22,.683,.917,1.077),
(-.846,.714,.974,1.2),
(-.608,.69,1.112,1.255),
(-.323,.669,1.192,1.281),
(.088,.661,1.178,1.262),
(.321,.698,1.065,1.19),
(.611,.741,.923,1.048),
(.938,.774,.776,.872),
(1.184,.754,.664,.63)]
def roof(y,f):
    w,e,h=interp(canopy,y)
    return w*f,h-(h-e)*abs(f)**3-.009*f*f
for s in [-1,1]:
    cy=seq(-1.854,-.68,12)+seq(-.662,.189,10)+seq(.195,1.184,12)
    rows=[]
    for y in cy:
        row=[]
        for f in [0,.187,.4,.62,.806,.883,.945,1]:
            x,z=roof(y,f)
            row.append((s*x,y,z))
        rows.append(row)
    def shade(i,j):
        if j>=5:return paint
        if 12<i<=22:return carbon if j==0 else paint
        return glass
    grid(rows,shade,s<0)
    windows=[]
    for y in cy:
        x,z=roof(y,1)
        w=interp(shape,y)[0]*.911
        windows.append([(s*x,y,z),(s*mix(x,w,.35),y,mix(z,deck(y,w)-.021,.35)),(s*w,y,deck(y,w)-.021)])
    grid(windows,lambda i,j: glass if 12<=i<=30 else paint,s<0)
    tube([r[0] for r in windows[11:32]],.022,paint,8,(0,0,1))
    tube([r[-1] for r in windows[11:32]],.012,carbon,6,(0,0,1))
    tube(windows[16],.018,carbon,6,(0,1,0))
    tube(windows[13],.019,paint,6,(0,1,0))
    # rear quarter buttresses
    ridge=[]
    for y in cy[:16]:
        x,z=roof(y,1)
        w=interp(shape,y)[0]*.82
        ridge.append([(s*x,y,z),(s*w,y,deck(y,w)-.019)])
    grid(ridge,paint,s<0)
    # side mirrors
    tube([(.819*s,.591,.822),(.966*s,.555,.856),(1.037*s,.513,.871)],.025,carbon,7,(0,0,1))
    poly_x([(.404,.848),(.431,.925),(.54,.901),(.585,.867),(.51,.838)],.977*s,.16*s,carbon)
    poly_x([(.408,.892),(.43,.934),(.553,.913),(.589,.875)],.983*s,.156*s,paint)
    poly_x([(.397,.864),(.407,.903),(.415,.903),(.411,.864)],s*.997,.115*s,alloy)
    # longitudinal graphics
    for a,b,m in [(.009,.127,carbon),(.147,.165,silver)]:
        for ys2 in (seq(.99,2.26,18),seq(-2.23,-1.69,10)):
            grid([[(s*x,y,deck(y,x)+.004) for x in [a,b]] for y in ys2],m,s<0)
        for y in [-2.235,2.265]:
            poly_y([(s*a,deck(y,a)),(s*b,deck(y,b)),(s*b,deck(y,b)-.06),(s*a,deck(y,a)-.06)],y,.002*s,m)
    # hood vents
    for i in range(4):
        y=1.2+i*.075
        grid([[(s*x,v,deck(v,x)+.006) for x in seq(.264,.533,6)] for v in [y,y+.048]],carbon,s<0)
    # lamps and triple front fender vents
    for i in range(3):
        y=1.135+.075*i
        grid([[(s*x,v,deck(v,x)+.005) for x in seq(.745,.913,7)] for v in [y,y+.041]],carbon,s<0)
    for a,b,off,m in [(1.844,2.211,.008,carbon),(1.938,1.969,.014,head),(2.046,2.084,.014,head),(2.131,2.157,.014,head)]:
        rows=[]
        for y in seq(a,b,7):
            l=(y-1.844)/.367
            rows.append([(s*x,y,deck(y,x)+off) for x in seq(.831-.283*l,.929-.07*l,10)])
        grid(rows,m,s<0)
    tube([(s*x,y,deck(y,x)+.004) for x,y in [(.73,.954),(.645,1.235),(.628,1.59),(.542,1.931),(.434,2.246)]],.004,carbon,5,(0,0,1))
# engine cover louvers
for y in seq(-1.696,-.927,7):
    grid([[(x,y+v,roof(y+v,x/.68)[1]+.022+.15*v) for x in seq(-.513,.513,16)] for v in [-.043,.036]],carbon)
# nose
poly_y([(-.494,.138),(-.389,.393),(.389,.393),(.494,.138)],2.26,.014,black)
for s in [-1,1]:
    poly_y([(s*.47,.384),(s*.861,.389),(s*.818,.157),(s*.558,.154)],2.261,.016,carbon)
    for z in [.201,.254,.309]:
        box((s*.677,2.283,z),(.247,.012,.013),rim)
    for x in [.064,.127,.19,.253,.316,.379]:box((s*x,2.281,.258),(.01,.01,.207),carbon)
poly_z([(-.989,1.918),(-.923,2.263),(-.662,2.333),(.662,2.333),(.923,2.263),(.989,1.918)],.094,.05,carbon)
# tail fascia
poly_y([(-.903,.733),(.903,.733),(.872,.631),(.717,.559),(-.717,.559),(-.872,.631)],-2.23,-.03,carbon)
poly_y([(-.814,.48),(.814,.48),(.764,.246),(.558,.132),(-.558,.132),(-.764,.246)],-2.23,-.035,black)
poly_y([(-.53,.145),(-.399,.278),(.399,.278),(.53,.145),(.66,.109),(-.66,.109)],-2.264,-.028,carbon)
for s in [-1,1]:
    def tail_shape(path,m,y=-2.26,d=-.01):
        poly_y([(s*x,z) for x,z in path],y,d,m)
    tail_shape([(.146,.689),(.894,.714),(.839,.619),(.679,.578),(.235,.591)],black)
    tail_shape([(.171,.679),(.883,.705),(.818,.631),(.682,.592),(.267,.599)],red,-2.273)
    tail_shape([(.208,.65),(.853,.685),(.798,.64),(.66,.604),(.28,.609)],black,-2.284)
    tail_shape([(.164,.676),(.887,.714),(.862,.681),(.218,.655)],led,-2.297)
    tail_shape([(.26,.622),(.793,.648),(.745,.62),(.34,.606)],led,-2.297)
    for j in range(3):
        x=.794-j*.076
        tail_shape([(x,.62),(x+.041,.685),(x+.06,.684),(x+.022,.629)],led,-2.301)
    tail_shape([(.77,.442),(.887,.478),(.868,.147),(.718,.129),(.548,.173),(.754,.238)],carbon,-2.248,-.042)
    tail_shape([(.807,.415),(.872,.438),(.861,.342),(.807,.313)],black,-2.291)
    tail_shape([(.824,.412),(.859,.423),(.851,.347),(.824,.333)],red,-2.295)
    for x in [.071,.236,.385,.513]:
        h=.237 if x<.36 else .173
        poly_x([(-2.36,.091),(-2.338,h),(-2.175,.156),(-2.01,.066)],s*x,s*.02,carbon)
    for x in [.315,.35,.385,.42,.455,.49]:
        poly_x([(-2.267,.45),(-2.268,.266),(-2.273,.29),(-2.292,.44)],s*x,s*.012,rim)
    # titanium exhausts
    def pipe(profile,m):
        grid([[((s*.64)+r*cos(a),y,.345+r*sin(a)) for a in seq(0,2*pi,24)[:-1]] for y,r in profile],m,closed=True)
    pipe([(-2.26,.107),(-2.3,.107),(-2.327,.096),(-2.328,.087),(-2.318,.079)],alloy)
    pipe([(-2.318,.079),(-2.29,.078),(-2.289,.034),(-2.288,.001)],black)
    pipe([(-2.27,.112),(-2.299,.11)],steel)
    # calipers belong on the chassis, separate from rotating discs
    for axle in [-1,1]:
        poly_x([(axle*1.42+y,.355+z) for y,z in [(-.202,-.113),(-.138,-.093),(-.131,.096),(-.203,.112),(-.221,.05),(-.22,-.06)]],s*.974,s*.022,brake)
    # high mount rear wing
    poly_x([(-2.081,.778),(-2.014,.787),(-2.104,1.058),(-2.284,1.051)],s*.391,s*.045,carbon)
    poly_x([(-2.144,.934),(-2.078,.839),(-2.111,.873)],s*.438,s*.006,alloy)
    poly_x([(-2.286,.743),(-2.016,.817),(-2.116,.887),(-2.24,.853)],s*.353,s*.127,carbon)
    poly_x([(-2.351,1.114),(-2.354,1.011),(-2.021,.971),(-1.97,1.044),(-2.111,1.127)],s*1.002,s*.029,carbon)
    poly_x([(-2.351,1.123),(-2.352,1.095),(-2.016,1.032),(-1.973,1.048),(-2.091,1.127)],s*1.032,s*.008,paint)
    for j in range(3):
        y=-2.29+.061*j
        poly_x([(y,1.067),(y+.028,1.068),(y+.049,1.031),(y+.02,1.031)],s*1.033,s*.009,silver)
# rear wing blade
profile=[(-2.336,1.096),(-2.334,1.077),(-2.203,1.03),(-2.099,1.013),(-1.99,1.024),(-2.012,1.047),(-2.198,1.073)]
poly_x(profile,-1.009,2.018,carbon)
box((0,-2.334,1.083),(1.97,.006,.008),rim)
box((0,-2.344,1.084),(.433,.013,.016),led)
box((0,-2.234,.824),(1.513,.056,.031),carbon)
# numberplate
box((0,-2.285,.377),(.565,.046,.18),carbon)
box((0,-2.311,.377),(.515,.009,.137),alloy)
box((0,-2.317,.377),(.503,.008,.123),black)
for s in [-1,1]:
    box((s*.24,-2.323,.377),(.014,.005,.013),silver)
# custom Veloce badge
for s in [-1,1]:
    poly_y([(0,.575),(.071*s,.697),(.105*s,.702),(.016*s,.578)],-2.27,-.023,alloy)
    poly_y([(.005*s,.629),(.041*s,.687),(.02*s,.686),(.001*s,.649)],-2.27,-.02,paint)
def put_text(content,pos,scale,m,italics=0):
    data=bpy.data.curves.new('Plate lettering','FONT')
    data.body=content
    data.align_x='CENTER';data.align_y='CENTER'
    data.size=scale;data.shear=italics
    data.resolution_u=3
    data.extrude=.001;data.offset=.0015
    data.space_character=1.22
    o=bpy.data.objects.new('temporary',data);sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    ob=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me=ob.to_mesh()
    ii=add([(pos[0]+v.co.x,pos[1]-v.co.z,pos[2]+v.co.y) for v in me.vertices])
    for p in me.polygons:face([ii[i] for i in p.vertices],m)
    ob.to_mesh_clear();bpy.data.objects.remove(o,do_unlink=True)
put_text('VELOCE',(0,-2.324,.375),.099,silver,.216)
done('Body')
# forged center-lock racing wheels
for s in [-1,1]:
    for axle in [-1,1]:
        begin()
        center=(.9*s,1.42*axle,.355)
        def coord(x,r,a):return (center[0]+s*x,center[1]+r*cos(a),center[2]+r*sin(a))
        def radial(profile,m,n=40):
            grid([[coord(x,r,a) for a in seq(0,2*pi,n)[:-1]] for x,r in profile],m,s<0,closed=True)
        radial([(-.129,.245),(-.139,.276),(-.138,.307),(-.127,.341),(-.109,.355),(.109,.355),(.127,.341),(.138,.307),(.139,.277),(.128,.254)],rubber)
        radial([(.137,.306),(.14,.304),(.141,.302)],carbon)
        radial([(.128,.271),(.14,.261),(.14,.251),(.131,.249)],alloy)
        radial([(.13,.253),(.11,.248),(-.115,.248),(-.12,.27)],rim)
        radial([(-.12,.24),(-.118,.001)],black,20)
        radial([(.058,.205),(.062,.209),(.068,.204),(.069,.071),(.062,.065)],steel,32)
        radial([(.07,.104),(.087,.102),(.087,.005)],carbon,24)
        radial([(.119,.061),(.127,.055),(.128,.021)],rim,20)
        radial([(.13,.039),(.142,.034),(.142,.02)],alloy,10)
        radial([(.141,.028),(.147,.023),(.148,.001)],paint,12)
        for a in seq(0,2*pi,5)[:-1]:
            for d in [-1,1]:
                def spoke(points,m,thickness):
                    solid(*[[coord(x-i,r,a+d*f) for x,r,f in points] for i in [0,thickness]],m)
                spoke([(.126,.048,0),(.132,.048,.407),(.158,.262,.356),(.144,.262,.244)],rim,.036)
                spoke([(.134,.081,.117),(.14,.081,.256),(.161,.255,.315),(.16,.253,.253)],alloy,.004)
            for u in [a-.38,a-.16,a+.05,a+.258,a+.462]:
                solid(*[[coord(x,.18+.006*cos(v),u+.034*sin(v)) for v in seq(0,2*pi,5)[:-1]] for x in [.067,.071]],black)
        done('Wheel'+('F' if axle>0 else 'R')+('R' if s>0 else 'L'),center)
print('TRIANGLES:',sum(sum(len(p.vertices)-2 for p in ob.data.polygons) for ob in sc.objects))
target=Path("/tmp/prerelease.glb") if "preview" in sys.argv else Path(__file__).resolve().parents[1]/"car.glb"
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_yup=True,export_materials='EXPORT')
if 'blend' in sys.argv:
    # The .blend is optional and doesn't participate in Godot import.
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'Veloce.blend'),compress=True)
if 'render' in sys.argv:
    sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.max_bounces=3
    sc.cycles.use_denoising=False
    world=sc.world=bpy.data.worlds.new('Studio')
    world.use_nodes=True
    world.node_tree.nodes['Background'].inputs[0].default_value=(.66,.77,.98,1)
    bpy.ops.mesh.primitive_plane_add(size=100)
    ground=bpy.context.object
    ground.data.materials.append(mats[mat('asphalt',(.065,.077,.085),0,.81)])
    def point(o,p):
        o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    for pos,power,scale in [((4,-3,8),1300,6),((-2,3,5),1000,4)]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        light=bpy.context.object;light.data.energy=power
        light.data.size=scale;point(light,(0,0,0))
    bpy.ops.object.camera_add(location=(5,-7,2.66))
    cam=sc.camera=bpy.context.object;cam.data.lens=44
    sc.render.resolution_x=1152;sc.render.resolution_y=664
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    for n,location in enumerate([(4.55,-5.2,1.63),(0,-7.03,2.74),(5.52,6.13,2.41)]):
        cam.location=location
        if n==1:cam.data.lens=49
        if n==2:cam.data.lens=54
        point(cam,(0,-.36 if n!=2 else .33,.54))
        sc.render.filepath='/tmp/car%d.png'%n
        bpy.ops.render.render(write_still=True)
