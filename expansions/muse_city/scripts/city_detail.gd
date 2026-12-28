class_name MuseCityDetail extends Node3D
## Street-level detail from licensed meshes already bundled in V17. Shared MultiMeshes,
## limited physics props. What one would bump into has the same collision as in the old town.
var main: Main
var _count := 0
var _solid: StaticBody3D
func setup(m: Main, gen: MuseCityGenerator) -> void:
	main=m
	_solid=StaticBody3D.new();_solid.name="Solid";_solid.collision_layer=1;_solid.collision_mask=0;add_child(_solid)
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
			if gen.blocks.any(func(b:MuseBlock)->bool:return absf(q.x-b.position.x)<23.0 and absf(q.z-b.position.z)<19.0):continue		# lamps of its own
			lamps.append(Transform3D(Basis(Vector3.UP,PI),q))
			flowers.append(Transform3D(Basis(Vector3.UP,PI),q))
	_batch("town","paris_streetlight_01b_1",lamps,220.0)
	_batch("town","streetlight_flowers_group_1",flowers,170.0)
	# Real decorative street furniture. Lickable props can be taken home!
	for p: Vector3 in [Vector3(-506,3.50,-454),Vector3(-474,3.50,-454),Vector3(-667.2,3.50,-350),Vector3(-367.2,3.50,-600)]:
		_prop("bin_b",p,0.0)
	# Four places to find again, by plot of the generator.
	for b in gen.blocks:if MuseCityPlan.NAMED.has(b.plan.id):_shop(MuseCityPlan.NAMED[b.plan.id],b)
	# A rideable city scooter speeds the long trip once the bridge has been discovered.
	var sc:=Scooter.park(Vector3(-298.0,3.45,-304.0),PI,Vector3.UP);sc.name="MuseCityScooter";main.world.props.add_child(sc)

## The four shops that are on the map have a second sign, for whoever looks for them from the end of the street: their picture on an arm high over the pavement.
func _shop(id:String,b:MuseBlock)->void:
	var h:Dictionary=b.ring.houses.filter(func(q:Dictionary)->bool:return MuseTrades.ALL[q.trade][MuseTrades.ID]==id and q.side==MuseCityPlan.SOUTH)[0]
	Signs.on_arm(self,id+"_round",b.transform*MuseCityPlan.stand(h.side,h.x)*Transform3D(Basis(),Vector3((1.0 if h.door>0 else -1.0)*(h.w*0.5-0.32),MuseFronts.HALL+1.35,0.0)),0.42)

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
	for i in at.size():
		mm.set_instance_transform(i,at[i])
		if pack=="trees":Solid.trunk(_solid,at[i].origin,0.33*at[i].basis.get_scale().x)
		elif asset!="paris_table_1":Solid.add(_solid,pack,asset,at[i],mesh)		# the tables have a box of their own
	var mi:=MultiMeshInstance3D.new();mi.multimesh=mm;mi.visibility_range_end=end;mi.visibility_range_end_margin=24.0;mi.gi_mode=GeometryInstance3D.GI_MODE_STATIC;add_child(mi)
