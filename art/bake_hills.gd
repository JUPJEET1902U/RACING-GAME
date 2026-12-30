extends SceneTree
## Rebuild with godot --headless --script art/bake_hills.gd
## Keep the exact last ring of the live road loft as a shared boundary.
func _initialize():
	var road=preload("res://course.gd").new()
	var terrain=preload("res://coast/terrain.gd").new()
	terrain.sample_course(road)
	var boundary=PackedVector2Array()
	var verts=PackedVector3Array()
	for s in range(0,road.length_m,4):
		var p=terrain.profile(s)[1][-1]
		boundary.append(Vector2(p.x,p.z))
		verts.append(p)
	var points=boundary.duplicate()
	var random=RandomNumberGenerator.new()
	random.seed=32582
	var geology=FastNoiseLite.new()
	geology.seed=963
	geology.frequency=.015
	geology.fractal_octaves=5
	for x in range(0,760,9):
		for z in range(-560,300,9):
			var q=Vector2(x+random.randf_range(-3.,3.),z+random.randf_range(-3.,3.))
			if not Geometry2D.is_point_in_polygon(q,boundary): continue
			var closest=INF
			var w=0.
			var h=0.
			for j in boundary.size():
				var d=q.distance_squared_to(boundary[j])
				var influence=1./pow(128.+d,2.)
				closest=minf(closest,d)
				w+=influence
				h+=verts[j].y*influence
			var distance=sqrt(closest)
			if distance<6.: continue
			var ridges=geology.get_noise_2d(q.x,q.y)
			var west=smoothstep(22.,105.,distance)
			var height=h/w+distance*.44+(.11+.89*west)*(ridges*93.+.2*distance)
			verts.append(Vector3(q.x,height,q.y))
			points.append(q)
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		mesh.set_color(Color(0,.11,0))
		mesh.add_vertex(v)
	# Recentre for precision on the tightest hairpin.
	var faces=Geometry2D.triangulate_delaunay(Transform2D(0.,Vector2(-530,502))*points)
	var uses={}
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		if (verts[b]-verts[a]).cross(verts[c]-verts[a]).y>0:
			var t=b
			b=c
			c=t
		# Fit triangles along a curved boundary by winding. A centroid alone
		# can lie within floating-point tolerance of the wrong side of an edge.
		var rim=boundary.size()
		if maxi(a,maxi(b,c))<rim:
			if (a+1)%rim==c or (b+1)%rim==a or (c+1)%rim==b: continue
			if (a+1)%rim!=b and (b+1)%rim!=c and (c+1)%rim!=a and not Geometry2D.is_point_in_polygon((points[a]+points[b]+points[c])/3.,boundary): continue
		mesh.add_index(a)
		mesh.add_index(b)
		mesh.add_index(c)
		for edge in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
			var pair=Vector2i(mini(edge.x,edge.y),maxi(edge.x,edge.y))
			uses[pair]=uses.get(pair,0)+1
	for edge in uses:
		if uses[edge]==1 and edge.y-edge.x!=1 and edge!=Vector2i(0,boundary.size()-1):
			printerr("Open triangle ",edge)
			quit(1)
			return
	for i in boundary.size():
		var j=(i+1)%boundary.size()
		if uses.get(Vector2i(mini(i,j),maxi(i,j)),0)!=1:
			printerr("Unstitched edge ",i)
			quit(1)
			return
	mesh.generate_normals()
	mesh.index()
	var result=mesh.commit()
	var status=ResourceSaver.save(result,"res://coast/foothills.res",ResourceSaver.FLAG_COMPRESS)
	print("Stitched all ",boundary.size()," edges, ",result.get_faces().size()/3," triangles.")
	terrain.free()
	quit(status)
