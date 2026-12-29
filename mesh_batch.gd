extends RefCounted
## Collect solid trackside geometry in spatial batches. All dimensions are metres.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var coords := PackedVector2Array()
var indices := PackedInt32Array()

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color, normal:=Vector3.ZERO):
	var index := vertices.size()
	var facing := (b-a).cross(d-a)
	if normal.is_zero_approx():
		normal = facing.normalized()
	for p in [a,b,c,d]:
		vertices.append(p)
		normals.append(normal)
		colors.append(tint)
	if normal.dot(facing) >= 0:
		indices.append_array([index,index+2,index+1,index,index+3,index+2])
	else:
		indices.append_array([index,index+1,index+2,index,index+2,index+3])

func strip(a:Transform3D,b:Transform3D,x:float,h:float,y:float,k:float,tint:Color):
	var p=Vector3(x,h,0)
	var q=Vector3(y,k,0)
	quad(a*p,b*p,b*q,a*q,tint,(a.basis*Vector3(h-k,y-x,0)).normalized())

func box(t:Transform3D,center:Vector3,size:Vector3,tint:Color):
	var axes=[t.basis.x,t.basis.y,t.basis.z]
	for axis in 3:
		var j=(axis+1)%3
		var k=(axis+2)%3
		var u=axes[j]*size[j]*.5
		var v=axes[k]*size[k]*.5
		for side in [-1,1]:
			var n=axes[axis]*side
			var p=t*center+n*size[axis]*.5
			quad(p+u+v,p+u-v,p-u-v,p-u+v,tint,n)

func beam(a:Vector3,b:Vector3,width:float,tint:Color,depth:float=0.):
	var dir=(b-a).normalized()
	var ref=Vector3.UP if absf(dir.y)<.99 else Vector3.RIGHT
	var t=Transform3D(Basis.looking_at(dir,ref),(a+b)*.5)
	box(t,Vector3.ZERO,Vector3(width,depth if depth>0. else width,a.distance_to(b)),tint)

func flush(parent,material,reach=420.,shadow=false):
	if vertices.is_empty(): return null
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=indices
	if !coords.is_empty(): data[Mesh.ARRAY_TEX_UV]=coords
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,material)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.visibility_range_end=reach
	if !shadow: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	vertices.clear()
	normals.clear()
	colors.clear()
	indices.clear()
	coords.clear()
	return node
