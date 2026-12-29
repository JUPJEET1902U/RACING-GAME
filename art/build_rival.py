"""Generate the lightweight Veloce racing opponents. Run blender -b -P art/build_rival.py."""
from pathlib import Path
# Use the same hull definitions, color palette and modeling primitives as the hero.
# Only load definitions here, so the high-detail vehicle is never rebuilt.
src=Path(__file__).with_name('build_car.py').read_text()
exec(src[:src.index('\nbegin()')])
exec(src[src.index('canopy=['):src.index('for s in [-1,1]:',src.index('canopy=['))])
exec(src[src.index('def low('):src.index('for s in [-1,1]:',src.index('def low('))])
begin()

def panel(path,m):
    face(add(path),m)

def cap(path,m,direction):
    if mathutils.geometry.normal([Vector(v) for v in path]).dot(Vector(direction))<0:
        path.reverse()
    panel(path,m)

ys=[-2.23,-2.05,-1.84,-1.,-.75,-.35,0,.48,.82,1.,1.84,2.04,2.26]
for a in [-1.42,1.42]:
    ys.extend([a+.407*cos(t) for t in seq(0,pi,8)])
ys.sort()
for s in [-1,1]:
    rows=[];flank=[]
    for y in ys:
        w,c,h,d=interp(shape,y)
        rows.append([(s*f*w,y,deck(y,w*f)) for f in [0,.55,.86,.963,1]])
        flank.append([(s*side(y,z),y,z) for z in seq(d,low(y),2)])
    grid(rows,paint,s<0)
    grid(flank,paint,s<0)
    # wheel wells
    for a in [-1.42,1.42]:
        arc=[(a+.407,.145)]+[(a+.407*cos(t),.355+.407*sin(t)) for t in seq(0,pi,8)]+[(a-.407,.145)]
        grid([[(s*side(y,z),y,z),(s*.774,y,z)] for y,z in arc],black,s<0)
        cap([(s*.774,y,z) for y,z in arc],black,(s,0,0))
        def ring(x,r,n=16):
            return [(s*x,a+r*cos(t),.355+r*sin(t)) for t in seq(0,2*pi,n)[:-1]]
        grid([ring(.778,.343),ring(.995,.355),ring(1.027,.315),ring(1.026,.263)],rubber,s<0,closed=True)
        grid([ring(1.026,.263),ring(1.031,.244)],alloy,s<0,closed=True)
        cap(ring(1.03,.245),carbon,(s,0,0))
        for angle in seq(0,2*pi,10)[:-1]:
            cap([(s*1.035,a+r*cos(angle+t),.355+r*sin(angle+t)) for r,t in [(.045,-.24),(.245,.003),(.245,.13),(.045,.32)]],steel,(s,0,0))
        cap(ring(1.039,.049,8),alloy,(s,0,0))
    # intake and sill
    def door(pts,m):
        cap([(s*(side(y,z)+.038),y,z) for y,z in pts],m,(s,0,0))
    door([(-.976,.214),(-.937,.627),(-.733,.672),(-.217,.461),(-.709,.299)],black)
    door([(-.99,.142),(-.961,.252),(-.762,.324),(.948,.184),(.984,.135)],carbon)
    door([(-2.219,.15),(-2.213,.486),(-2.121,.512),(-1.894,.285),(-1.9,.162)],carbon)
    door([(-2.21,.62),(-2.213,.707),(-1.96,.726)],carbon)
    door([(-2.219,.682),(-2.219,.705),(-2.04,.724)],led)
    poly_z([(s*.85,.998),(s*1,.998),(s*1.043,-1.018),(s*.84,-1.018)],.105,.04,carbon)
    for y in [.34,.478,.616]:
        door([(y,.394),(y-.11,.616),(y-.192,.616),(y-.082,.394)],silver)
    door([(-.371,.66),(-.375,.702),(-.23,.698),(-.233,.662)],carbon)
    for i in range(3):
        z=.201+i*.056
        door([(-2.174,z),(-2.174,z+.017),(-1.99-.03*i,z+.018)],rim)
    # canopy, mirrors
    cy=[-1.854,-1.42,-1.13,-.84,-.6,-.31,.11,.29,.62,.939,1.184]
    rows=[];window=[]
    for y in cy:
        pts=[]
        for f in [0,.2,.66,.89,1]:
            x,z=roof(y,f)
            pts.append((s*x,y,z))
        rows.append(pts)
        w=interp(shape,y)[0]*.91
        window.append([pts[-1],(w*s,y,deck(y,w)-.02)])
    grid(rows,lambda i,j:paint if j==3 or (4<=i<=6 and j>0) else carbon if 4<=i<=6 else glass,s<0)
    grid(window,lambda i,j:glass if 4<=i<=8 else paint,s<0)
    tube(window[5],.017,carbon,4,(0,1,0))
    tube([(s*.83,.63,.82),(s*1.034,.5,.87)],.026,carbon,4,(0,0,1))
    poly_x([(.402,.855),(.43,.932),(.578,.889),(.542,.848)],s*.97,s*.17,paint)
    # stripes
    for y1,y2 in [(-2.23,-1.73),(1,2.26)]:
        grid([[(s*x,y,deck(y,x)+.012) for x in [.014,.144]] for y in seq(y1,y2,5)],carbon,s<0)
    for y in [1.164,1.36]:
        grid([[(s*x,v,deck(v,x)+.016) for x in [.697,.875,.933]] for v in [y,y+.089]],carbon,s<0)
    for u,v,m,h in [(1.85,2.218,carbon,.018),(1.941,2.014,head,.035),(2.086,2.146,head,.035)]:
        rows=[]
        for y in seq(u,v,3):
            l=(y-1.844)/.367
            rows.append([(s*x,y,deck(y,x)+h) for x in seq(.838-.283*l,.929-.07*l,4)])
        grid(rows,m,s<0)
for y in seq(-1.62,-.991,4):
    grid([[(x,y+v,roof(y+v,x/.68)[1]+.03+.15*v) for x in seq(-.497,.497,4)] for v in [-.04,.04]],carbon)
box((0,0,.149),(1.724,4.392,.077),black)
for y in [-2.23,2.26]:
    w,c,h,d=interp(shape,y)
    pts=[(x,y,deck(y,x)) for x in seq(-w,w,12)]+[(w-.055,y,.143),(-w+.055,y,.143)]
    cap(pts,paint,(0,y,0))
def rear(points,depth,m):
    cap([(x,-depth,z) for x,z in points],m,(0,-1,0))
def front(points,m):
    cap([(x,2.269,z) for x,z in points],m,(0,1,0))
front([(-.494,.128),(-.389,.393),(.389,.393),(.494,.128)],black)
poly_z([(-.989,1.918),(-.923,2.263),(-.662,2.333),(.662,2.333),(.923,2.263),(.989,1.918)],.094,.05,carbon)
rear([(-.899,.733),(.899,.733),(.872,.631),(.717,.559),(-.717,.559),(-.872,.631)],2.25,carbon)
rear([(-.869,.494),(.869,.494),(.859,.136),(.558,.112),(-.558,.112),(-.859,.136)],2.259,black)
rear([(-.276,.467),(.276,.467),(.276,.293),(-.276,.293)],2.27,alloy)
rear([(-.251,.446),(.251,.446),(.251,.31),(-.251,.31)],2.29,carbon)
# Modeled block lettering on the plate.
glyphs=[
 [(0,1),(.24,1),(.5,.27),(.76,1),(1,1),(.64,0),(.36,0)],
 [(0,0),(0,1),(1,1),(1,.813),(.22,.813),(.22,.598),(.867,.598),(.867,.427),(.22,.427),(.22,.18),(1,.18),(1,0)],
 [(0,1),(.238,1),(.238,.192),(1,.192),(1,0),(0,0)],
 [(0,0),(0,1),(1,1),(1,0)],
 [(0,0),(0,1),(1,1),(1,.81),(.26,.81),(.26,.19),(1,.19),(1,0)]
]
for j,i in enumerate([0,1,2,3,4,1]):
    rear([(-.204+.068*j+.055*x+.014*y,.336+.084*y) for x,y in glyphs[i]],2.299,silver)
rear([(.016,.354),(.024,.402),(.05,.402),(.042,.354)],2.305,carbon)
for s in [-1,1]:
    front([(s*.47,.384),(s*.861,.389),(s*.818,.157),(s*.558,.154)],carbon)
    def lamp(pts,d,m):
        rear([(s*x,z) for x,z in pts],d,m)
    lamp([(.146,.689),(.894,.714),(.839,.619),(.679,.578),(.235,.591)],2.264,black)
    lamp([(.164,.676),(.887,.714),(.862,.677),(.218,.649)],2.289,led)
    lamp([(.261,.622),(.793,.648),(.745,.618),(.34,.596)],2.29,led)
    for x in [.712,.798]:
        lamp([(x,.62),(x+.041,.685),(x+.068,.684),(x+.028,.629)],2.297,led)
    lamp([(0,.575),(.071,.697),(.105,.702),(.016,.578)],2.29,alloy)
    for x in [.084,.281,.442]:
        poly_x([(-2.36,.086),(-2.338,.223),(-2.072,.094)],s*x,s*.023,carbon)
    def pipe(y,r):
        return [(s*.64+r*cos(t),y,.345+r*sin(t)) for t in seq(0,2*pi,12)[:-1]]
    grid([pipe(-2.262,.106),pipe(-2.312,.107),pipe(-2.316,.078)],alloy,closed=True)
    cap(pipe(-2.29,.079),black,(0,-1,0))
    poly_x([(-2.081,.778),(-2.014,.787),(-2.104,1.058),(-2.284,1.051)],s*.391,s*.045,carbon)
    poly_x([(-2.351,1.114),(-2.354,1.011),(-2.021,.971),(-1.97,1.044),(-2.111,1.127)],s*1.002,s*.029,carbon)
    poly_x([(-2.351,1.123),(-2.352,1.071),(-2.016,1.032),(-1.973,1.048),(-2.091,1.127)],s*1.032,s*.008,paint)
poly_x([(-2.336,1.096),(-2.334,1.062),(-1.99,1.017),(-2.012,1.053)],-1.009,2.018,carbon)
box((0,-2.344,1.084),(.433,.013,.022),led)
box((0,-2.234,.824),(1.513,.056,.031),carbon)

# Bake trim colors while preserving recolorable paint and emissive LEDs.
geo=bpy.data.meshes.new('Body')
geo.from_pydata(verts,[],faces)
geo.update()
trim=mats[wheel_metal]
trim.name='Trim'
bs=trim.node_tree.nodes['Principled BSDF']
bs.inputs['Metallic'].default_value=.24
bs.inputs['Roughness'].default_value=.34
for m in [mats[paint],trim,mats[led]]:geo.materials.append(m)
color=geo.color_attributes.new(name='Finish',type='FLOAT_COLOR',domain='CORNER')
for f,m,s in zip(geo.polygons,surfs,sm):
    f.material_index=0 if m==paint else 2 if m==led else 1
    f.use_smooth=s
    col=mats[m].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value if f.material_index==1 else (1,1,1,1)
    for i in f.loop_indices:color.data[i].color=col
geo.update()
ob=bpy.data.objects.new('Body',geo)
sc.collection.objects.link(ob)
print('TRIANGLES:',sum(len(p.vertices)-2 for p in geo.polygons))
target=Path(__file__).resolve().parents[1]/'rival.glb'
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_yup=True,export_materials='EXPORT')
