class_name MuseCityDetail extends Node3D
## Street-level detail from licensed meshes already bundled in V17. Shared MultiMeshes,
## limited physics props, collision only for furniture in reserved plaza and park plots.
var main: Main
var _count := 0
func setup(m: Main) -> void:
	main=m
	# Two cafe terraces on the central plaza, leaving the fountain, board and streets clear.
	for i in 2:
		var c := Vector3(-508.0 + i*36.0,3.47,-465.0)
		_cafe(c)
	# Real mature trees and flowering planters from the existing licensed packs, in the two park lots.
	for c: Vector3 in [Vector3(-670.0,3.47,-365.0),Vector3(-370.0,3.47,-615.0)]:
		_batch("trees","ash_a", [Transform3D(Basis(Vector3.UP,0.65).scaled(Vector3.ONE*0.68),c+Vector3(-16.0,0,9.0)),Transform3D(Basis(Vector3.UP,2.7).scaled(Vector3.ONE*0.7),c+Vector3(16.0,0,-10.0))], 220.0)
		_batch("trees","aspen_a", [Transform3D(Basis(Vector3.UP,1.2).scaled(Vector3.ONE*0.68),c+Vector3(13.0,0,8.0)),Transform3D(Basis(Vector3.UP,0.2).scaled(Vector3.ONE*0.75),c+Vector3(-14.0,0,-11.0))], 210.0)
		for x in [-11.0,11.0]:
			_batch("town","paris_plant_pot_1",[Transform3D(Basis().scaled(Vector3.ONE*1.3),c+Vector3(x,0,-14.0))],120.0)
			_batch("town","paris_streetlight_01b_1",[Transform3D(Basis(),c+Vector3(x,0,14.0))],160.0)
	# Detailed illuminated street lamps and planters along streets visible from the main plaza.
	var lamps: Array[Transform3D]=[];var flowers: Array[Transform3D]=[]
	for x in [-593.0,-557.0,-533.0,-478.0,-418.0]:
		for z in [-505.5,-455.5]:
			var q:=Vector3(x,3.36,z)
			lamps.append(Transform3D(Basis(Vector3.UP,PI),q))
			flowers.append(Transform3D(Basis(Vector3.UP,PI),q))
	_batch("town","paris_streetlight_01b_1",lamps,220.0)
	_batch("town","streetlight_flowers_group_1",flowers,170.0)
	# Real decorative street furniture. Lickable props can be taken home!
	for p: Vector3 in [Vector3(-506,3.50,-454),Vector3(-474,3.50,-454),Vector3(-670,3.50,-350),Vector3(-370,3.50,-600)]:
		_prop("bin_b",p,0.0)
	# Storefronts readable from walking-level, readable destinations instead of repeated anonymous boxes.
	for s: Array in [["SKYGLASS CAFÉ",Vector3(-550.0,7.0,-452.8)],["THE ROOFTOP BAKERY",Vector3(-490.0,7.0,-402.8)],["CITY AIR MAIL",Vector3(-430.0,7.0,-452.8)],["PARKSIDE MARKET",Vector3(-610.0,7.0,-352.8)]]:
		var l:=Label3D.new();l.text=s[0];l.position=s[1];l.font_size=80;l.pixel_size=0.014;l.modulate=Color(1.0,0.91,0.68);l.outline_size=8; l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(l)
	# A rideable city scooter speeds the long trip once the bridge has been discovered.
	var sc:=Scooter.park(Vector3(-298.0,3.45,-304.0),PI,Vector3.UP);sc.name="MuseCityScooter";main.world.props.add_child(sc)

func _cafe(c: Vector3) -> void:
	var tables: Array[Transform3D]=[]
	for z in [-3.5,3.5]:
		var at:=c+Vector3(0,0,z)
		tables.append(Transform3D(Basis(),at))
		MuseMeshFactory.add_collision(self,Vector3(1.08,0.85,1.08),at+Vector3.UP*0.425)
		_prop("chair",at+Vector3(-1.15,0,0),PI/2.0)
		_prop("chair",at+Vector3(1.15,0,0),-PI/2.0)
		_batch("town","flowers_bistro_1",[Transform3D(Basis(),at+Vector3.UP*0.85)],100.0)
	_batch("town","paris_table_1",tables,140.0)

func _prop(kind:String,p:Vector3,yaw:float)->void:
	var q:=Prop.make(kind,Transform3D(Basis(Vector3.UP,yaw),p));q.uid="city_detail:%d"%_count;_count+=1;main.world.props.add_child(q)

func _batch(pack:String,asset:String,at:Array[Transform3D],end:float)->void:
	var mesh:=Packs.mesh(pack,asset)
	if mesh==null:return
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=at.size()
	for i in at.size():mm.set_instance_transform(i,at[i])
	var mi:=MultiMeshInstance3D.new();mi.multimesh=mm;mi.visibility_range_end=end;mi.visibility_range_end_margin=24.0;mi.gi_mode=GeometryInstance3D.GI_MODE_STATIC;add_child(mi)
