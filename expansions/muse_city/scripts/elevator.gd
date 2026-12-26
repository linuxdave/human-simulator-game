class_name MuseElevator extends Node3D
## Real exterior lift: visual/physical shaft, moving cabin, powered sliding doors,
## two landing call panels, real rooftop catwalk. Riders are moved continuously
## with the cabin while their controls are temporarily held; no roof teleport.
signal ride_requested(player,to_roof)
enum Phase { CLOSED, OPENING, OPEN, CLOSING, TRAVEL }
const MAX_SPEED := 10.5
const ACCEL := 10.0
const CABIN_SIZE := Vector3(3.3,2.8,3.1)
var roof_pos:=Vector3.ZERO
var lobby_pos:=Vector3.ZERO
var building_name:=""
var roof_end:=false
var controller:MuseElevator
var other:MuseElevator
var cabin:AnimatableBody3D
var phase:=Phase.CLOSED
var at_roof:=false
var goal_roof:=false
var call_pending:Variant=null
var passengers:Array[Human]=[]
var _board:Dictionary={}
var _slide:Dictionary={}
var _doors:Dictionary={}
var _door_amount:=0.0
var _timer:=0.0
var _speed:=0.0
var _panel:Label3D
var _inside_label:Label3D
var _ground:=Vector3.ZERO
var _top:=Vector3.ZERO
var _roof_exit:=Vector3.ZERO
var _street_exit:=Vector3.ZERO
var _called:=false
var _next_stop:=false

func setup(p_lobby:Vector3,p_roof:Vector3,bname:String)->void:
	lobby_pos=p_lobby;roof_pos=p_roof;building_name=bname;controller=self
	_ground=lobby_pos;_top=Vector3(lobby_pos.x,roof_pos.y+0.90,lobby_pos.z)
	_street_exit=_ground+Vector3(0,0.12,2.55)
	# Existing roof center is not teleported to: a genuine elevated catwalk reaches
	# the existing roof just beyond its low parapet.
	var run:=Vector2(roof_pos.x-lobby_pos.x,roof_pos.z-lobby_pos.z)
	var dir:=run.normalized() if run.length()>1.0 else Vector2(0,-1)
	_roof_exit=Vector3(_top.x+dir.x*3.1,_top.y+0.12,_top.z+dir.y*3.1)
	if run.length()>4.0:
		_roof_exit=Vector3(roof_pos.x-dir.x*5.0,_top.y+0.12,roof_pos.z-dir.y*5.0)
	else:
		_roof_exit=Vector3(roof_pos.x,_top.y+0.12,roof_pos.z)
	_build_shaft()
	_build_cabin()
	_build_walkway(dir)
	_mark()
	other=MuseElevator.new();other.controller=self;other.lobby_pos=p_lobby;other.roof_pos=p_roof;other.building_name=bname;other.roof_end=true
	other.position=get_parent().to_local(_roof_exit+Vector3.UP*1.2);get_parent().add_child(other);other._mark()
	# Initially street doors open: easy to discover an occupied or idle cabin.
	phase=Phase.OPEN;_door_amount=1.0;_timer=4.0;_apply_doors();_status()

func _local(p: Vector3)->Vector3:return to_local(p)
func _steel()->Material:return MuseMaterialFactory.metal(2)
func _glass()->Material:
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color(0.27,0.55,0.65,0.21);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.roughness=0.28;mat.metallic=0.15;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;return mat
func _box(parent:Node3D,size:Vector3,at:Vector3,mat:Material)->MeshInstance3D:
	var q:=MuseMeshFactory.box(size,mat);q.position=at;parent.add_child(q);return q
func _body_box(parent:Node3D,size:Vector3,at:Vector3,mat:Material)->StaticBody3D:
	return MuseMeshFactory.solid_box(parent,size,at,mat)
func _build_shaft()->void:
	var h:=maxf(3.0,_top.y-_ground.y+3.15)
	var mid:=_local(_ground+Vector3.UP*h*0.5)
	for x in [-1.82,1.82]:
		for z in [-1.72,1.72]:
			_box(self,Vector3(0.16,h,0.16),mid+Vector3(x,0,z),_steel())
	# Slim structural ring rails give a visible sense of vertical progress. Only
	# 12 rings per shaft at most; no expensive lights or per-frame render updates.
	var n:=clampi(ceili(h/14.0),2,12)
	for i in n:
		var y:float=h*float(i)/maxf(n-1,1)
		for x in [-1.82,1.82]:_box(self,Vector3(0.12,0.13,3.44),_local(_ground)+Vector3(x,y,0),_steel())
		for z in [-1.72,1.72]:_box(self,Vector3(3.64,0.13,0.12),_local(_ground)+Vector3(0,y,z),_steel())
	_box(self,Vector3(3.85,0.22,3.68),_local(_ground)+Vector3.UP*(h+0.1),_steel())

func _build_cabin()->void:
	cabin=AnimatableBody3D.new();cabin.name="MovingCabin";cabin.sync_to_physics=false;cabin.collision_layer=1|16;cabin.collision_mask=0;add_child(cabin);cabin.position=_local(_ground)
	var mat:=MuseMaterialFactory.mat("lift_floor",Color(0.22,0.27,0.29),0.58,0.25)
	_cabin_piece(Vector3(3.3,0.17,3.1),Vector3(0,-0.085,0),mat,true)
	_cabin_piece(Vector3(3.3,0.18,3.1),Vector3(0,2.78,0),_steel(),true)
	var glass:=_glass()
	for side in [-1.0,1.0]:
		_cabin_piece(Vector3(0.12,2.55,3.06),Vector3(side*1.59,1.30,0),glass,true)
		for y in [0.32,2.5]:_cabin_piece(Vector3(0.15,0.13,3.05),Vector3(side*1.59,y,0),_steel(),false)
		for z in [-1.48,1.48]:_cabin_piece(Vector3(0.16,2.7,0.15),Vector3(side*1.59,1.35,z),_steel(),false)
		# Front and rear doors allow street-side entry and roof-side exit.
		for sign_ in [-1,1]:
			var p:=Node3D.new();p.position=Vector3(side*0.61,1.30,sign_*1.5);cabin.add_child(p)
			_box(p,Vector3(1.20,2.56,0.08),Vector3.ZERO,glass)
			_box(p,Vector3(0.08,2.58,0.12),Vector3(side*0.56,0,0),_steel())
			_box(p,Vector3(1.2,0.14,0.12),Vector3(0,1.20,0),_steel())
			var key:="%d:%d"%[sign_,int(side)];_doors[key]=p
			var wall:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(1.52,2.55,0.13);wall.shape=sh;wall.position=Vector3(side*0.78,1.30,sign_*1.5);cabin.add_child(wall);_slide[key]=wall
	for z in [-1.48,1.48]:
		for x in [-1.41,1.41]:_cabin_piece(Vector3(0.38,2.55,0.12),Vector3(x,1.3,z),_steel(),true)
	var ceil:=MuseMaterialFactory.mat("lift_light",Color(0.84,0.93,0.84),0.34,0.0,0.9)
	_box(cabin,Vector3(1.1,0.035,1.4),Vector3(0,2.66,0),ceil)
	_inside_label=Label3D.new();_inside_label.text="STREET";_inside_label.position=Vector3(0,2.42,-1.36);_inside_label.font_size=56;_inside_label.pixel_size=0.0065;_inside_label.outline_size=8;cabin.add_child(_inside_label)

func _cabin_piece(size:Vector3,at:Vector3,mat:Material,solid:bool)->void:
	_box(cabin,size,at,mat)
	if solid:
		var sh:=BoxShape3D.new();sh.size=size;var col:=CollisionShape3D.new();col.shape=sh;col.position=at;cabin.add_child(col)

func _build_walkway(dir:Vector2)->void:
	# Actual roof-side walkway. Column/catwalk has collision, railings and a gentle
	# ramp over rooftop parapets. Street landing platform matches cabin threshold.
	_body_box(self,Vector3(3.3,0.14,2.1),_local(_ground+Vector3(0,-0.07,2.55)),_steel())
	var delta:=_roof_exit-_top;delta.y=0
	var toward:=Vector3(dir.x,0,dir.y)
	var dist:=delta.length()
	var start:=_top+toward*1.50;var end:=Vector3(_roof_exit.x,_top.y,_roof_exit.z)
	var span:=maxf(0.2,start.distance_to(end))
	if dist>1.7:
		var bridge:=Node3D.new();bridge.position=_local((start+end)*0.5);bridge.rotation.y=atan2(toward.x,toward.z);add_child(bridge)
		_body_box(bridge,Vector3(2.8,0.15,span+0.25),Vector3(0,-0.075,0),MuseMaterialFactory.quay())
		for x in [-1.38,1.38]:_body_box(bridge,Vector3(0.12,0.85,span),Vector3(x,0.42,0),_steel())
	# Step/ramp from roof walkway onto the existing roof, keeping the original
	# destination accessible rather than spawning in a parapet.
	var ramp_end:=Vector3(roof_pos.x,roof_pos.y+0.13,roof_pos.z) - toward*minf(4.2,dist*0.35)
	var diff:=ramp_end-end
	if diff.length()>0.6:
		var holder:=Node3D.new();holder.position=_local((end+ramp_end)*0.5);holder.rotation.y=atan2(diff.x,diff.z);holder.rotation.x=-atan2(diff.y,Vector2(diff.x,diff.z).length());add_child(holder)
		_body_box(holder,Vector3(2.5,0.14,diff.length()+0.20),Vector3(0,-0.07,0),MuseMaterialFactory.quay())
		for x in [-1.22,1.22]:_body_box(holder,Vector3(0.09,0.55,diff.length()),Vector3(x,0.28,0),_steel())

func _mark()->void:
	add_to_group("usable")
	_panel=Label3D.new();_panel.font_size=60;_panel.pixel_size=0.0075;_panel.outline_size=9;_panel.billboard=BaseMaterial3D.BILLBOARD_ENABLED;_panel.position.y=0.85;add_child(_panel)
	var q:=MuseMeshFactory.box(Vector3(0.29,0.60,0.14),MuseMaterialFactory.mat("lift_panel",Color(0.07,0.16,0.2),0.42));q.position=Vector3(0.15,0.0,0.0);add_child(q)

func can_use(h:Human)->bool:
	if not is_instance_valid(h) or h.state!=Human.WALK or not h.is_on_floor():return false
	var point:=controller._roof_exit if roof_end else controller._street_exit
	# Both panel and open cabin threshold usable, with actual nearby distance.
	return h.global_position.distance_to(point)<4.1
func use_text()->String:
	var lift:=controller
	if lift.at_roof==roof_end and lift.phase==Phase.OPEN:return "Board lift to street" if roof_end else "Board lift to roof"
	if lift.phase==Phase.TRAVEL:return "Call lift (in transit)"
	if lift.at_roof==roof_end:return "Open lift doors"
	return "Call lift to roof" if roof_end else "Call lift to street"
func use(h:Human)->void:
	if not can_use(h):return
	controller._request(h,roof_end)

func _request(h:Human,from_roof:bool)->void:
	if from_roof!=at_roof or phase!=Phase.OPEN:
		call_pending=from_roof;_called=true
		if phase==Phase.CLOSED or phase==Phase.OPEN: _timer=0.0
		_status();return
	if passengers.size()>=2:return
	passengers.append(h);h.tongue.let_go();h.city_lift=self;h.state=Human.CITY_LIFT;h.collision_layer=0;h.collision_mask=0;h.aboard=null;h.last_safe=h.global_position
	_board[h]={"from":h.global_position,"t":0.0,"seat":-0.62 if passengers.size()==1 else 0.62}
	_next_stop=not at_roof
	_timer=2.4
	_called=false;call_pending=null
	emit_signal("ride_requested",h.player,_next_stop)
	_status()

func _apply_doors()->void:
	var sign_:int=-1 if at_roof else 1
	for key in _doors:
		var parts:Array=String(key).split(":");var end:int=int(parts[0]);var side:int=int(parts[1])
		var open:float=_door_amount if end==sign_ else 0.0
		var node:Node3D=_doors[key];node.position.x=float(side)*(0.61+0.61*open)
		var sh:CollisionShape3D=_slide[key]
		if sh.disabled!=(open>0.86):sh.set_deferred("disabled",open>0.86)

func _status()->void:
	if controller!=self:return
	var floor_name:="ROOF" if at_roof else "STREET"
	var t:="%s  ·  %s"%[floor_name, "OPEN" if phase==Phase.OPEN else "MOVING" if phase==Phase.TRAVEL else "WAIT"]
	if _panel and _panel.text!="LIFT ↑\n"+t:_panel.text="LIFT ↑\n"+t
	if other and other._panel and other._panel.text!="LIFT ↓\n"+t:other._panel.text="LIFT ↓\n"+t
	var inside:="%s  %dm" % ["ROOF" if goal_roof else "STREET", roundi(cabin.global_position.y-_ground.y)]
	if _inside_label and _inside_label.text!=inside:_inside_label.text=inside

func _physics_process(dt:float)->void:
	if controller!=self or not is_instance_valid(cabin):return
	match phase:
		Phase.CLOSED:
			if call_pending!=null:
				goal_roof=bool(call_pending);call_pending=null
				if goal_roof==at_roof:phase=Phase.OPENING
				else:phase=Phase.TRAVEL;_speed=0.0
		Phase.OPENING:
			_door_amount=minf(1.0,_door_amount+dt*1.8);_apply_doors()
			if _door_amount>=1.0:
				phase=Phase.OPEN;_timer=3.0
				if not passengers.is_empty():_disembark_begin()
		Phase.OPEN:
			_timer-=dt
			if passengers.size()>0 and _board.values().any(func(e:Dictionary)->bool:return e.get("exit",false)):
				_timer=maxf(_timer,0.3)
			if _timer<=0.0:
				if not passengers.is_empty():
					goal_roof=_next_stop;phase=Phase.CLOSING
				elif call_pending!=null:
					if bool(call_pending)==at_roof:call_pending=null;_timer=3.0
					else:goal_roof=bool(call_pending);call_pending=null;phase=Phase.CLOSING
				else:phase=Phase.CLOSING;goal_roof=at_roof
		Phase.CLOSING:
			_door_amount=maxf(0.0,_door_amount-dt*1.8);_apply_doors()
			if _door_amount<=0:
				if goal_roof==at_roof:phase=Phase.CLOSED
				else:phase=Phase.TRAVEL;_speed=0.0
		Phase.TRAVEL:
			var target_y:float=_top.y if goal_roof else _ground.y
			var gap:=target_y-cabin.global_position.y
			var desired:=minf(MAX_SPEED,sqrt(2.0*ACCEL*absf(gap)))
			_speed=move_toward(_speed,desired,ACCEL*dt)
			var step:=minf(absf(gap),_speed*dt)
			cabin.global_position.y+=signf(gap)*step
			if absf(gap)<=0.025:
				cabin.global_position.y=target_y;_speed=0.0;at_roof=goal_roof;phase=Phase.OPENING
	for h in passengers.duplicate():
		if not is_instance_valid(h):passengers.erase(h);_board.erase(h);continue
		_carry(h,dt)
	_status()

func _carry(h:Human,dt:float)->void:
	if not _board.has(h):return
	var e:Dictionary=_board[h]
	var seat:=cabin.global_transform*Vector3(float(e.seat),0.04,0.0)
	if e.get("exit",false):
		e.t=minf(1.0,float(e.t)+dt/0.9)
		var before:=h.global_position
		h.global_position=(e.from as Vector3).lerp(e.to,smoothstep(0.0,1.0,e.t))
		h.velocity=(h.global_position-before)/maxf(dt,0.001)
		if e.t>=1.0:
			detach(h);h.last_safe=h.global_position;h.reset_physics_interpolation()
		return
	e.t=minf(1.0,float(e.t)+dt/0.85)
	var before:=h.global_position
	h.global_position=(e.from as Vector3).lerp(seat,smoothstep(0.0,1.0,e.t)) if e.t<1.0 else seat
	h.velocity=(h.global_position-before)/maxf(dt,0.001) if e.t<1.0 else Vector3.ZERO
	h.pull=Vector3.ZERO

func _disembark_begin()->void:
	for i in passengers.size():
		var h:=passengers[i]
		if not is_instance_valid(h):continue
		var to:=_roof_exit if at_roof else _street_exit
		to.x+=-0.60 if i==0 else 0.60
		_board[h]={"from":h.global_position,"to":to,"t":0.0,"seat":0.0,"exit":true}

func detach(h:Human)->void:
	passengers.erase(h);_board.erase(h)
	if is_instance_valid(h):
		h.city_lift=null;h.state=Human.WALK;h.collision_layer=2|8;h.collision_mask=1|4|16;h.velocity=Vector3.ZERO
