"""Original Ligurian street kit, in metres. Blender -b -P art/build_riviera.py."""
import math
import random
from pathlib import Path
import bpy
from mathutils import Vector
import numpy as np

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
root = Path(__file__).resolve().parents[1]
out = root / 'riviera'
out.mkdir(exist_ok=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
rng = random.Random(718)
PLASTER, TILE, MASONRY, TRIM = range(4)

# The atlas packs height derivatives in RG, roughness in B and albedo variation in A.
def make_atlas():
    n = 256
    gen = np.random.default_rng(1844)
    def noise(size):
        data = gen.standard_normal((size,size))
        p = np.arange(n)*size/n
        i = p.astype(int)
        f = p-i
        data = data[:,i]*(1-f)+data[:,(i+1)%size]*f
        return data[i]*(1-f[:,None])+data[(i+1)%size]*f[:,None]
    fine = noise(n)
    grain = noise(64)*.35 + fine*.4 + noise(36)*.2 + noise(6)*.25
    y,x = np.indices((n,n))*2
    brick = np.floor(y/32)
    bx = (x+brick*32)%64
    by = y%32
    joints = np.minimum(np.minimum(64-bx,bx),np.minimum(by,32-by))
    stone = np.clip((joints + grain - .25)/2,0,1)
    u,v = x%32,y%48
    barrel = .5+.5*np.cos(2*np.pi*u/32)
    edge = np.clip((y%64)/5,0,1)
    panel = gen.normal(0,.055,(8,16))[y//64,x//32]
    atlas = np.ones((n*2,n*2,4),np.float32)
    def pack(slot,h,rough,tint):
        tx,ty = slot%2,1-slot//2
        dx = np.roll(h,1,1)-np.roll(h,-1,1)
        dy = np.roll(h,1,0)-np.roll(h,-1,0)
        vec = np.sqrt(1+dx*dx+dy*dy)
        atlas[ty*n:ty*n+n,tx*n:tx*n+n]=np.stack([.5+.5*dx/vec,.5+.5*dy/vec,rough,tint],axis=2)
    pack(PLASTER,.12*grain,.82+.055*grain,.87+.045*grain+.027*noise(6))
    pack(TILE,2.65*barrel+.55*edge+.07*grain,.72+.11*grain,.64+.18*barrel+.11*edge+panel)
    pack(MASONRY,.42*stone+.14*grain,.86+.07*grain,.59+.27*stone+.06*grain+.04*noise(14))
    pack(TRIM,.045*grain,.42+.03*grain,.89+.015*grain)
    image=bpy.data.images.new("Ligure",width=n*2,height=n*2,alpha=True,float_buffer=False)
    image.colorspace_settings.name='Non-Color'
    image.alpha_mode='CHANNEL_PACKED'
    image.pixels.foreach_set(np.clip(atlas,0,1).reshape(-1))
    image.filepath_raw=str(out/'masonry.png')
    image.file_format='PNG'
    image.save()
make_atlas()
material=bpy.data.materials.new('Ligure')
material.use_nodes=True
nodes=material.node_tree.nodes
color_attr=nodes.new('ShaderNodeVertexColor')
color_attr.layer_name='Pigment'
material.node_tree.links.new(color_attr.outputs['Color'],nodes['Principled BSDF'].inputs['Base Color'])
nodes['Principled BSDF'].inputs['Roughness'].default_value=.72

def paint(hexcode,strength=1):
    rgb = bytes.fromhex(hexcode)
    return tuple((x*strength/255.)**2.2 for x in rgb)+(1.,)

white='f9e7c8'
stone='bd9b77'
dark='263337'
glazing='304857'
frame='ffecc9'
metal='2b393c'
roof='ce673e'
def local(x,d,z):
    return Vector((x,d,z))
def start():
    global verts,faces,colors,uvs,types,side
    verts,faces,colors,uvs,types=[],[],[],[],[]
    side=0

def face(points,color,kind=TRIM,brightness=1):
    if len(points)>4:
        for i in range(1,len(points)-1):
            face([points[0], points[i], points[i+1]],color,kind,brightness)
        return
    points=[Vector(p) for p in points]
    normal=(points[1]-points[0]).cross(points[2]-points[0]).normalized()
    basis=Vector((0,1,0)) if abs(normal.x)>.75 else Vector((1,0,0))
    vertical=basis.cross(normal).normalized()
    if vertical.z<0: vertical=-vertical
    if kind==TILE:
        # Roof tiles follow the pitch rather than world axes.
        basis=Vector((-normal.y,normal.x,0)).normalized()
        vertical=normal.cross(basis).normalized()
    scale=[3.6,3.18,3.65,3.0][kind]
    idx=[]
    coords=[]
    for p in reversed(points):
        coords.append((p.dot(basis)/scale,p.dot(vertical)/scale))
        x,d,z=p
        x,y=[(x,-d),(d,x),(-x,d),(-d,-x)][side]
        idx.append(len(verts))
        verts.append((x,y,z))
    faces.append(idx)
    uvs.append(coords)
    colors.append(paint(color,brightness))
    types.append(kind)

def box(x,d,z,w,b,h,col,kind=TRIM):
    a=x-w/2
    c=x+w/2
    e=d-b/2
    f=d+b/2
    l=z-h/2
    u=z+h/2
    face([(a,e,u),(c,e,u),(c,f,u),(a,f,u)],col,kind)
    face([(a,f,l),(c,f,l),(c,e,l),(a,e,l)],col,kind,.62)
    face([(c,e,l),(c,f,l),(c,f,u),(c,e,u)],col,kind,.94)
    face([(a,e,l),(a,e,u),(a,f,u),(a,f,l)],col,kind,.94)
    face([(a,f,l),(a,f,u),(c,f,u),(c,f,l)],col,kind)
    face([(a,e,l),(c,e,l),(c,e,u),(a,e,u)],col,kind)

def panel(x,d,z,w,h,col,kind=TRIM,shade=1):
    face([(x-w/2,d,z-h/2),(x-w/2,d,z+h/2),(x+w/2,d,z+h/2),(x+w/2,d,z-h/2)],col,kind,shade)

def shelf(x,d,z,w,b,h,c):
    # Front cornice with open back against masonry.
    panel(x,d+b,z,w,h,c)
    for sign in [-1,1]:
        y=z+h*sign*.5
        p=x+sign*w*.5
        face([(x-sign*w*.5,d,y),(p,d,y),(p,d+b,y),(x-sign*w*.5,d+b,y)],c,TRIM,1 if sign==1 else .61)
        face([(p,d,z-.5*sign*h),(p,d+b,z-.5*sign*h),(p,d+b,z+.5*sign*h),(p,d,z+.5*sign*h)],c,TRIM,.90)

def window(x,d,z,shutter,level,balcony):
    h=2.35 if balcony else 1.82
    y=z+2.59-h*.5
    if level==2:
        panel(x,d+.045,y,1.86,h,shutter)
        panel(x,d+.06,y,1.22,h,glazing)
        return
    if level:
        panel(x,d+.018,y,1.66,h+.32,white)
    else:
        # Masonry jambs, sill and head around the recessed window.
        for sign in (-1,1):
            shelf(x+.738*sign,d,y,.19,.17,h+.29,white)
            shelf(x,d,y+sign*(h/2+.083),1.29,.17,.16,white)
    panel(x,d+.025,y,1.36,h+.08,dark)
    panel(x,d+.033,y,1.12,h-.1,glazing)
    panel(x,d+.044,y, .052,h,frame)
    panel(x,d+.049,y+.43,1.18,.055,frame)
    for s in [-1,1]:
        sx=x+s*.98
        if level:
            panel(sx,d+.079,y,.57,h,shutter)
        else:
            shelf(sx,d,y,.55,.22,h,shutter)
            for j in range(4):
                panel(sx,d+.225,y-h*.38+j*h*.238,.46,.048,dark)
    if not level:
        shelf(x,d,z+2.78,1.79,.29,.135,white)
        if not balcony: shelf(x,d,y-h*.5-.08,1.60,.23,.138,white)

def loggia(x,d,z,w,detail):
    if detail==2:
        panel(x,d+.12,z+.7,w,.47,metal)
        panel(x,d+.13,z+.16,w,.22,white)
        return
    shelf(x,d,z+.13,w,1.04,.22,white)
    shelf(x,d+.84,z+1.18,w,.16,.065,metal)
    panel(x,d+1.,z+.39,w,.075,metal)
    n=round(w/(.24 if not detail else .51))
    for j in range(n+1):
        panel(x+(j/n-.5)*w,d+1.01,z+.75,.038 if not detail else .073,.92,metal)
    for s in [-1,1]:
        if not detail:
            box(x+s*w*.5,d+.52,z+1.18,.054,1.05,.055,metal)
    if not detail:
        shelf(x,d+.44,z+.38,w*.62,.43,.36,'a45436')
        for j in range(21):
            sx=x+(rng.random()-.5)*w*.61
            sy=z+.54+rng.random()*.33
            offset=d+.88+rng.random()*.08
            radius=.12+rng.random()*.23
            pts=[(sx+radius*math.cos(a),offset+.06*math.sin(a),sy+radius*math.sin(a)) for a in (0,1.26,2.51,3.77,5.03)]
            face(pts[::-1],rng.choice(['577532','889532','526738','b03f44','b93250']))

def shops(x,d,col,lod):
    panel(x,d+.04,1.6,2.54,3.66,stone)
    panel(x,d+.06,1.55,2.26,3.58,glazing)
    panel(x,d+.075,1.52,.095,3.65,frame)
    if not lod:
        panel(x,d+.093,1.97,2.3,.088,frame)
        panel(x,d+.11,1.6,.085,.54,stone)
        panel(x,d+.089,.60,2.3,.18,stone)
        for sign in [-1,1]:
            panel(x+.59*sign,d+.077,1.22,.85,1.23,'405358')
    n=9 if lod==0 else 1
    for j in range(n):
        left=x-1.48+j*2.96/n
        right=left+2.96/n
        cloth=col if j%2==0 else 'fff2d5'
        face([(left,d+1.78,2.74),(left,d+.06,3.62),(right,d+.06,3.62),(right,d+1.78,2.74)][::-1],cloth)
        panel((left+right)/2,d+1.78,2.615,right-left,.25,cloth)
    for sign in [-1,1]:
        a=x+1.48*sign
        pts=[(a,d,3.62),(a,d,2.74),(a,d+1.78,2.74)]
        face(pts if sign>0 else pts[::-1],col,TRIM,.78)

def entrance(x,d,lod):
    panel(x,d+.06,1.52,1.92,3.85,white)
    panel(x,d+.07,1.52,1.66,3.56,'44302a')
    if lod==0:
        shelf(x,d,3.47,2.25,.24,.15,frame)
        for s in [-1,1]:
            px=x+s*.41
            panel(px,d+.08,1.88,.72,2.4,'8a5943')
            panel(px,d+.10,2.28,.6,1.45,glazing)
            panel(px,d+.13,2.28,.62,.07,stone)
            panel(x+s*.11,d+.14,1.28,.08,.41,'df9c3f')

def campanile(lod):
    global side
    start()
    lime='e5ad70'
    copper='48776b'
    box(0,0,7.8,6.85,6.85,21.6,lime,PLASTER)
    box(0,0,1.1,7.3,7.3,8.1,'ccab87',MASONRY)
    for height in [5.35,12.4,18.6]:
        box(0,0,height,7.22,7.22,.45,white)
    for side in range(4):
        for x in [-3.1,3.1]:
            shelf(x,3.41,11.7,.55,.11,13.8,white)
        panel(0,3.52,9.3,1.08,2.44,glazing)
        for radius,d,c in [(2.34,3.44,stone),(2.14,3.49,white)]:
            circle=[(radius*math.cos(i*math.pi/10),d,15.38+radius*math.sin(i*math.pi/10)) for i in range(20)]
            face(circle[::-1],c)
        if lod<2:
            for i in range(12):
                a=i*math.pi/6
                panel(1.88*math.cos(a),3.53,15.38+1.88*math.sin(a),.135,.18,metal)
        for a,b in [(2.69,1.3),(.75,1.74)]:
            face([(0,3.58,15.21),(-.1,3.58,15.43),(b*math.cos(a),3.58,15.38+b*math.sin(a)),(.1,3.58,15.43)],metal)
        box(2.68,2.68,21.17,.88,.88,5.,lime,PLASTER)
        if lod<2:
            for sign in [-1,1]:
                for j in range(4):
                    a=j*math.pi/8
                    b=(j+1)*math.pi/8
                    face([(sign*2.28*math.cos(a),3.1,21.13+2.10*math.sin(a)),(sign*2.28*math.cos(b),3.1,21.13+2.10*math.sin(b)),(sign*2.28*math.cos(b),3.1,23.77),(sign*2.28*math.cos(a),3.1,23.77)],white)
    side=0
    box(0,0,23.87,7.3,7.3,.5,white)
    box(0,0,23.42,6.68,6.68,.42,stone)
    box(0,0,21.5,1.36,1.36,3.44,'6b5539')
    box(0,0,20.,2.,2.,.67,'423629')
    def turret(angle,z,r):
        return (r*math.cos(angle),r*math.sin(angle),z)
    section=[(24.,3.62),(25.,3.55),(25.62,3.38),(27.62,1.17),(28.82,.58),(29.28,.07)]
    for i in range(12):
        a=i*math.pi/6
        b=(i+1)*math.pi/6
        for j in range(len(section)-1):
            q=section[j];r=section[j+1]
            face([turret(a,*q),turret(b,*q),turret(b,*r),turret(a,*r)],copper,TRIM,1 if i%2 else .91)
    box(0,0,29.76,.14,.14,1.52,metal)
    box(0,0,30.47,.35,.35,.37,'db9328')
    finish(f'Casa4_{lod}')

def build_house(style,lod):
    global side
    start()
    levels=[3,2,4,3][style]
    facade=['e59868','fbce8c','ecd9b0','e4ad97'][style]
    shutters=['2b6256','396154','32616b','3c6150'][style]
    awning=['b53331','237064','cd7334','316692'][style]
    he=4+3.18*levels
    hx,hd=6.62,4.8
    box(0,0,(he-2.6)/2,hx*2,hd*2,he+2.6,facade,PLASTER)
    box(0,0,.6,hx*2+.04,hd*2+.04,6.6,'dac5a7',MASONRY)
    if lod<2:
        box(0,0,4.,hx*2+.5,hd*2+.5,.26,white)
        box(0,0,he-.45,hx*2+.16,hd*2+.16,.24,'b78361')
    for side in range(4):
        if side>=2 and lod==2: continue
        detail=min(2,lod+int(side>=2))
        depth=hd if side%2==0 else hx
        width=hx if side%2==0 else hd
        count=4 if side%2==0 else 3
        if detail<2:
            for s in [-1,1]:
                panel((width-.18)*s,depth+.04,he/2,.36,he,white)
        for i in range(count):
            x=(i-(count-1)*.5)*3.05
            if side<=1 and style!=1 and lod<2:
                shops(x,depth,awning,lod)
            else:
                entrance(x,depth,detail)
            for floor in range(levels):
                z=4.05+3.18*floor
                balcony=i in (1,2) and floor%2==style%2 and side==0
                balcony=balcony or (side==1 and i==1 and floor==0)
                window(x,depth,z,shutters,detail,balcony)
                if balcony and (side>0 or i==1):
                    loggia(x if side else 0,depth,z,2.52 if side else 5.87,detail)
    side=0
    box(0,0,he-.16,14.02,10.47,.31,white)
    x,y=7.22,5.41
    top=he+1.91
    for s in [-1,1]:
        a=(s*x,s*y,he)
        b=(-s*x,s*y,he)
        c=(-s*(x-y),0,top)
        e=(s*(x-y),0,top)
        face([a,b,c,e],roof,TILE)
        face([(s*x,-s*y,he),a,e],roof,TILE)
        if lod<2:
            box(0,s*5.35,he-.085,14.52,.19,.17,'a7472e')
            box(s*7.18,0,he-.085,.19,10.67,.17,'a7472e')
        if lod==0:
            # Individual channel tile lips along the projecting eaves.
            for j in range(43):
                q=s*(j-21)*.331
                face([(q+.119*s,5.48*s,he-.08),(q,5.48*s,he+.055),(q-.119*s,5.48*s,he-.08)],'9a432b')
    box(0,0,top,3.9,.29,.22,'b04f2f')
    if style==1:
        # A limestone pediment and round attic vent break up the villa roofline.
        for d,c,z in [(5.42,'dab880',he+2.76),(5.455,white,he+2.35)]:
            face([(-3.19,d,he-.12),(0,d,z),(3.19,d,he-.12)],c)
        circle=[(.51*math.cos(i*math.pi/8),5.50,he+.89+.51*math.sin(i*math.pi/8)) for i in range(16)]
        face(circle[::-1],shutters)
        for sign in [-1,1]:
            face([(0,5.415,he+2.76),(3.19*sign,5.415,he-.12),(2.23*sign,0,he+1.66),(0,0,he+2.04)],roof,TILE)
    if lod<2:
        for x in [-4.4,3.46]:
            box(x,.7,he+1.34,.81,.78,2.65,facade,PLASTER)
            box(x,.7,he+2.72,.98,.95,.19,white)
            box(x,.7,he+2.99,.45,.45,.4,'a55036')
    finish(f'Casa{style}_{lod}')

def finish(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.validate()
    mesh.update()
    mesh.materials.append(material)
    uv=mesh.uv_layers.new(name='Scale')
    slot=mesh.uv_layers.new(name='Zone')
    attr=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
    uv,slot=mesh.uv_layers['Scale'],mesh.uv_layers['Zone']
    for p in mesh.polygons:
        for i,li in enumerate(p.loop_indices):
            uv.data[li].uv=uvs[p.index][i]
            slot.data[li].uv=((types[p.index]+.5)/4,.5)
            attr.data[li].color=colors[p.index]
    mesh.uv_layers.active_index=0
    mesh.calc_tangents(uvmap='Scale')
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    print(name,sum(len(p.vertices)-2 for p in mesh.polygons),'triangles')

for style in range(4):
    for lod in range(3):
        build_house(style,lod)
for lod in (1,2):
    campanile(lod)
target=str(out/'Ligure.glb')
bpy.ops.export_scene.gltf(filepath=target,export_format='GLB',export_yup=True,export_tangents=True)
for i,obj in enumerate(scene.objects):
    obj.location.x=18*(i//3)
    obj.location.y=17*(i%3)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/'Ligure.blend'),compress=True)
