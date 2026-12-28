class_name MuseCityDetail extends Node3D
## What the city needs on top of what DressCells has put there: the two café terraces on the plaza with chairs one can take home, the arms with the pictures of the four shops that are on the map, and the scooter at the bridge.
var main: Main
var _count := 0
var fun: NibbleFun
func setup(m: Main, gen: MuseCityGenerator) -> void:
	main=m;var heart:=MuseCityPlan.world(MuseCityPlan.read().fountain,MuseCityConfig.WALK_Y)
	# Two terraces on the plaza, leaving the fountain, the boards and the ways clear.
	for i in 2:_cafe(heart+Vector3(-18.0+i*36.0,0,0))
	for p:Vector3 in [Vector3(-16,0,11),Vector3(16,0,11)]:_prop("bin_b",heart+p,0.0)
	for b in gen.blocks:
		for h:Dictionary in b.ring.houses:if MuseCityPlan.NAMED.has(MuseTrades.ALL[h.trade][MuseTrades.ID]):_shop(MuseTrades.ALL[h.trade][MuseTrades.ID],b,h)
	# A rideable scooter where the bridge arrives.
	var sc:=Scooter.park(Vector3(-298.0,MuseCityConfig.WALK_Y+0.06,-304.0),PI,Vector3.UP);sc.name="MuseCityScooter";main.world.props.add_child(sc)
	fun=NibbleFun.new();fun.name="Fun";add_child(fun);fun.setup(main,gen)


## The four shops that are on the map have a second sign, for whoever looks for them from the end of the street: their picture on an arm high over the pavement.
func _shop(id:String,b:MuseBlock,h:Dictionary)->void:
	var f:Dictionary=h.fronts[0];Signs.on_arm(self,id+"_round",b.transform*(f.at as Transform3D)*Transform3D(Basis(),Vector3((1.0 if f.door>0 else -1.0)*(f.real*0.5-0.32),MuseFronts.HALL+1.35,0.0)),0.42)


func _cafe(c:Vector3)->void:
	for z:float in [-3.5,3.5]:
		var at:=c+Vector3(0,0,z);var t:Array[Transform3D]=[Transform3D(Basis(),at)];_batch("paris_table_1",t,140.0);var f:Array[Transform3D]=[Transform3D(Basis(),at+Vector3.UP*0.85)];_batch("flowers_bistro_1",f,100.0)
		MuseMeshFactory.add_collision(self,Vector3(1.08,0.85,1.08),at+Vector3.UP*0.425)
		_prop("chair",at+Vector3(-1.15,0,0),PI/2.0);_prop("chair",at+Vector3(1.15,0,0),-PI/2.0)


func _prop(kind:String,p:Vector3,yaw:float)->void:
	var q:=Prop.make(kind,Transform3D(Basis(Vector3.UP,yaw),p));q.uid="city_detail:%d"%_count;_count+=1;main.world.props.add_child(q)


func _batch(asset:String,at:Array[Transform3D],end:float)->void:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=Packs.mesh("town",asset);mm.instance_count=at.size();for i in at.size():mm.set_instance_transform(i,at[i])
	var mi:=MultiMeshInstance3D.new();mi.multimesh=mm;mi.visibility_range_end=end;mi.visibility_range_end_margin=24.0;mi.gi_mode=GeometryInstance3D.GI_MODE_STATIC;add_child(mi)
