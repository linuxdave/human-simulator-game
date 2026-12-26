class_name MuseVehicles
extends RefCounted
## Original stylized compact car. Sculpted tapered body, sloped windscreen,
## detailed rims, hood/taillights and trim; all ride the real collision body.
static func _shell(parent:Node3D,loops:Array[PackedVector3Array],mat:Material)->MeshInstance3D:
	var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(loops.size()-1):
		var a:=loops[k];var b:=loops[k+1]
		for i in a.size():
			var j:=(i+1)%a.size()
			for p in [a[i],a[j],b[i],a[j],b[j],b[i]]:s.add_vertex(p)
	var bottom:=loops[0];var top:=loops[-1]
	for i in range(1,bottom.size()-1):
		for p in [bottom[0],bottom[i+1],bottom[i],top[0],top[i],top[i+1]]:s.add_vertex(p)
	s.generate_normals();var mesh:=s.commit();mesh.surface_set_material(0,mat)
	var g:=MeshInstance3D.new();g.mesh=mesh;parent.add_child(g);return g
static func _ring(w:float,l:float,y:float,center:=0.0,cut:=0.20)->PackedVector3Array:
	return PackedVector3Array([
		Vector3(-w+cut,y,-l+center),Vector3(w-cut,y,-l+center),Vector3(w,y,-l+cut+center),
		Vector3(w,y,l-cut+center),Vector3(w-cut,y,l+center),Vector3(-w+cut,y,l+center),
		Vector3(-w,y,l-cut+center),Vector3(-w,y,-l+cut+center)])
static func _part(g:Node3D,size:Vector3,p:Vector3,mat:Material)->MeshInstance3D:
	var q:=MuseMeshFactory.box(size,mat);q.position=p;g.add_child(q);return q
static func _batch(root:Node3D,skip_cylinders:=false)->void:
	var groups:Dictionary={}
	for n in root.get_children():
		if not n is MeshInstance3D or n.get_child_count()>0 or n.mesh==null or (skip_cylinders and (n.mesh is CylinderMesh or n.mesh is ArrayMesh)):continue
		var mat:Material=n.mesh.surface_get_material(0)
		if mat==null:continue
		var key:int=mat.get_instance_id()
		if not groups.has(key):groups[key]=[]
		groups[key].append(n)
	for key in groups:
		var members:Array=groups[key]
		if members.size()<2:continue
		var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in members:s.append_from(n.mesh,0,n.transform)
		var mesh:=s.commit();mesh.surface_set_material(0,members[0].mesh.surface_get_material(0))
		var b:=MeshInstance3D.new();b.mesh=mesh;root.add_child(b)
		for n in members:n.queue_free()

static func car(parent: Node3D, pos: Vector3, rot_y: float, hue: float) -> Node3D:
	var g:=Node3D.new();g.position=pos;g.rotation.y=rot_y;parent.add_child(g)
	var paint:Material=MuseMaterialFactory.mat("carpaint%d"%int(hue*100.0),Color.from_hsv(hue,0.56,0.78),0.27,0.52)
	var dark:Material=MuseMaterialFactory.mat("car_trim",Color(0.048,0.058,0.069),0.61,0.18)
	var glass:Material=MuseMaterialFactory.mat("car_glass",Color(0.12,0.23,0.30),0.18,0.65)
	var rim:Material=MuseMaterialFactory.mat("alloy_rim",Color(0.62,0.66,0.69),0.25,0.7)
	# Double-sided only on our very small original shell meshes; guaranteed
	# enclosed opaque inner body and roof prevent any visible holes.
	(paint as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED
	(glass as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED
	_part(g,Vector3(1.51,0.50,3.75),Vector3(0,0.53,0),paint)
	_part(g,Vector3(1.19,0.06,1.61),Vector3(0,1.44,0.12),paint)
	_shell(g,[_ring(0.79,2.03,0.23),_ring(0.91,2.15,0.42),_ring(0.90,2.07,0.78),_ring(0.74,1.92,0.88)],paint)
	_shell(g,[_ring(0.75,1.36,0.86,0.12,0.14),_ring(0.66,0.91,1.42,0.12,0.14)],glass)
	_shell(g,[_ring(0.67,0.94,1.41,0.12,0.12),_ring(0.63,0.87,1.47,0.12,0.10)],paint)
	_part(g,Vector3(1.60,0.16,0.16),Vector3(0,0.37,-2.10),dark)
	_part(g,Vector3(1.60,0.15,0.16),Vector3(0,0.36,2.10),dark)
	_part(g,Vector3(1.07,0.22,0.055),Vector3(0,0.59,-2.09),dark)
	for x in [-0.88,0.88]:
		_part(g,Vector3(0.12,0.14,0.22),Vector3(x,1.04,-0.64),paint)
		_part(g,Vector3(0.035,0.53,0.12),Vector3(x*0.8,1.16,0.30),dark)
		_part(g,Vector3(0.035,0.075,2.2),Vector3(x,0.74,0.17),dark)
	var tyre:=MuseMaterialFactory.mat("tyre",Color(0.045,0.052,0.060),0.96)
	for wx in [-0.89,0.89]:
		for wz in [-1.43,1.43]:
			var wheel:=MuseMeshFactory.cyl(0.34,0.24,tyre,20)
			wheel.rotation.z=PI*0.5;wheel.position=Vector3(wx,0.34,wz);g.add_child(wheel)
			var hub:=MuseMeshFactory.cyl(0.23,0.04,rim,16);hub.position.y=-signf(wx)*0.135;wheel.add_child(hub)
			var cap:=MuseMeshFactory.cyl(0.095,0.05,dark,12);cap.position.y=-signf(wx)*0.165;wheel.add_child(cap)
			for i in 5:
				var a:=TAU*float(i)/5.0;var spoke:=MuseMeshFactory.box(Vector3(0.065,0.025,0.30),dark);spoke.rotation.y=a;spoke.position.y=-signf(wx)*0.17;wheel.add_child(spoke)
			_batch(wheel)
	for lx in [-0.63,0.63]:
		_part(g,Vector3(0.38,0.15,0.065),Vector3(lx,0.68,-2.085),MuseMaterialFactory.mat("headlamp",Color(1,0.97,0.86),0.21,0.12,0.5))
		_part(g,Vector3(0.38,0.15,0.07),Vector3(lx,0.68,2.085),MuseMaterialFactory.mat("taillamp",Color(0.87,0.08,0.10),0.27,0.1,0.4))
	_part(g,Vector3(0.40,0.13,0.06),Vector3(0,0.49,2.18),MuseMaterialFactory.mat("plate",Color(0.84,0.86,0.74),0.8))
	_batch(g,true)
	return g
