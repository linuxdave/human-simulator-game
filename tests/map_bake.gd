extends Node
## Offline world atlas bake from the actual terrain samples, district mesh extents,
## and Muse City collision. No runtime rendering camera and no creature/spawn secrets.
const ORIGIN := Vector2(-800, -740)
const EXTENT := Vector2(1560, 1040)
const PPM := 2.0
const OCEAN := Color("#263849")
var image: Image
var main: Main
var footprint_total := 0
var surface_total := 0

func _ready() -> void:
	main = Main.new()
	add_child(main)
	while not main.ready_to_play:
		await get_tree().process_frame
	image = Image.create(int(EXTENT.x*PPM), int(EXTENT.y*PPM), false, Image.FORMAT_RGB8)
	image.fill(OCEAN)
	for land in main.world.terrain.lands:
		if land != main.world.terrain.lands.back(): _land(land)
	_dump_land(main.world.terrain.lands.back())
	# Buildings and roads from actual asset bounds, excluding underground, trees,
	# small props and LOD duplicates.
	for id: String in main.world.districts:
		if id == "drains": continue
		var district: District = main.world.districts[id]
		for g in district.get_children():
			if g is MeshInstance3D and g.has_meta("asset") and String(g.get_meta("asset")) in ["road_1","promenade","pier"]:
				_surface(g)
		for g in district.get_children():
			if not g is MeshInstance3D or not g.has_meta("asset"): continue
			var name_: String = g.get_meta("asset")
			if name_.contains("__"): continue
			var a: AABB = g.mesh.get_aabb()
			var q: AABB = g.global_transform * a
			if q.size.y > 2.5 and q.size.x > 2.0 and q.size.z > 2.0 and _building(name_):
				_polygon(_corners(g.global_transform, a), Color("#625e55"), Color("#44473d"))
				footprint_total += 1
			elif q.size.y < 2.0 and (name_.contains("road") or name_.contains("street") or name_.contains("pavement")) and q.size.x*q.size.z > 12:
				_polygon(_corners(g.global_transform,a), Color("#aaa99b"), Color("#777d70"))
	_city()
	_dump()
	var path := "res://assets/map/world_atlas.png"
	var error := image.save_png(path)
	print("MAP_SURFACES ",surface_total)
	print("MAP_BAKE earth=%d footprints=%d city_buildings=%d size=%s code=%d" % [main.world.terrain.lands.size(), footprint_total, main.muse_city.gen.stats.buildings,image.get_size(),error])
	get_tree().quit(error)

# Render actual triangulated streets/promenade rather than their bounding box.
func _surface(g: MeshInstance3D) -> void:
	for i in g.mesh.get_surface_count():
		var data: Array = g.mesh.surface_get_arrays(i)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ids = data[Mesh.ARRAY_INDEX]
		var n: int = ids.size() if ids != null and ids.size()>0 else verts.size()
		for j in range(0,n-2,3):
			var q := PackedVector2Array()
			for k in 3:
				var v: Vector3 = g.global_transform * verts[ids[j+k] if ids != null and ids.size()>0 else j+k]
				q.append(Vector2(v.x,v.z))
			if absf((q[1]-q[0]).cross(q[2]-q[0])) > 0.02:
				_polygon(q,Color("#929991"))
				surface_total+=1

func _building(id: String) -> bool:
	for token in ["building", "house", "barn", "roof", "shed", "lighthouse", "windmill", "cottage", "wall", "hangar", "warehouse", "dock", "tower"]:
		if token in id: return true
	return false

func _land(l: Terrain.Land) -> void:
	var bounds := Rect2i(Vector2i((l.rect.position-ORIGIN)*PPM),Vector2i(l.rect.size*PPM)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	for py in range(bounds.position.y,bounds.end.y):
		var z := ORIGIN.y + (py + 0.5)/PPM
		for px in range(bounds.position.x,bounds.end.x):
			var x := ORIGIN.x + (px + 0.5)/PPM
			var h := l.height(x,z)
			if h < main.world.terrain.sea - 0.65: continue
			var c := l.cover(x,z)
			var light := clampf((h+2.0)/80,0.0,0.17)
			var colour := Color("#75896a").lerp(Color("#c2c6a1"),light)
			colour = colour.lerp(Color("#445f50"), c.a*0.85)
			colour = colour.lerp(Color("#c8bca0"), c.g*0.94)
			colour = colour.lerp(Color("#bcb69c"), c.b*0.86)
			if h < main.world.terrain.sea: colour = Color("#54777a")
			elif h < main.world.terrain.sea+0.6: colour = colour.lerp(Color("#e1d6af"),0.8)
			# Fine topography only, not decorative invented routes.
			if h > 3.0 and fposmod(h,6.0) < 0.23: colour = colour.darkened(0.095)
			image.set_pixel(px,py,colour)

# The landfill coast has a ground picture of its own: its channels mean green, gravel, mud and rubbish (in the woods: the forest floor).
func _dump_land(l: Terrain.Land) -> void:
	var bounds := Rect2i(Vector2i((l.rect.position-ORIGIN)*PPM),Vector2i(l.rect.size*PPM)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	for py in range(bounds.position.y,bounds.end.y):
		var z := ORIGIN.y + (py + 0.5)/PPM
		for px in range(bounds.position.x,bounds.end.x):
			var x := ORIGIN.x + (px + 0.5)/PPM
			var h := l.height(x,z)
			if h < main.world.terrain.sea - 0.65: continue
			var c := l.cover(x,z); var slope := (l.height(x+1.5,z+1.5)-l.height(x-1.5,z-1.5))/4.2; var wild := smoothstep(-268.0,-240.0,x)
			var colour := Color("#94876b").lerp(Color("#a7a08f"),c.g*0.8).lerp(Color("#7d684c"),c.b*0.7).lerp(Color("#9d8a72"),c.a*0.9).lerp(Color("#7d8a62"),c.r*0.75)
			colour = colour.lerp(Color("#cdbd97"),clampf((h-4.0)/36.0,0.0,0.40)*(1.0-c.r)).darkened(clampf(slope*0.42,-0.14,0.24)).lerp(Color("#677e60").lerp(Color("#445f50"),c.a*0.85).lerp(Color("#4b6453"),smoothstep(-240.0,-201.0,x)*0.85),wild)
			if h < main.world.terrain.sea: colour = Color("#54777a")
			elif h < main.world.terrain.sea+0.6: colour = colour.lerp(Color("#e1d6af"),0.6)
			if h > 5.0 and fposmod(h,6.0) < 0.23: colour = colour.darkened(0.12)
			image.set_pixel(px,py,colour)

# Truck roads, yards, tanks, buildings and the bridge, from the plan they were built from.
func _dump() -> void:
	var d: Landfill = main.landfill; var plan: Dictionary = d.plan
	for q: Array in plan.paved: _rect(Vector2(q[0]+q[1],q[2]+q[3])*0.5,Vector2(q[1]-q[0],q[3]-q[2]),Color("#a7a497"))
	for edge in [true,false]:
		for id: String in plan.roads:
			var way: Array = plan.roads[id].way
			for i in range(way.size()-1): _line(_pixel(Vector2(way[i][0],way[i][1])),_pixel(Vector2(way[i+1][0],way[i+1][1])),Color("#c9bea3") if edge else Color("#6a665e"),roundi((float(plan.roads[id].half)*2.0+(1.6 if edge else 0.0))*PPM))
	for w: Array in [[13.0,Color("#c7c5b5")],[11.0,Color("#555f67")]]: _line(_pixel(Vector2(Landfill.ROAD,-298)),_pixel(Vector2(Landfill.ROAD,-236)),w[1],roundi(w[0]*PPM))
	for q in d.goo.pools:
		var ring := PackedVector2Array(); for k in 32: ring.append(q.at+Vector2.from_angle(k*TAU/32)*q.half if q.round else q.at+Vector2([-1,1,1,-1][k/8],[-1,-1,1,1][k/8])*q.half)
		_polygon(ring,{"brown":Color("#6d4522"),"green":Color("#6f8a26"),"tan":Color("#cdb184")}[q.kind],Color("#4a463d"))
	for s in d.works.find_children("*","CollisionShape3D",true,false):
		if not s.shape is BoxShape3D or s.disabled: continue
		var a := AABB(-s.shape.size*0.5,s.shape.size); var q: AABB = s.global_transform*a
		if q.size.x > 4.0 and q.size.z > 4.0 and q.end.y > 6.0 and q.end.y < 30.0 and q.position.z > -240.0: _polygon(_corners(s.global_transform,a),Color("#5f7a74"),Color("#33443f")); footprint_total+=1

func _corners(t: Transform3D, a: AABB) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in [Vector3(a.position.x,0,a.position.z),Vector3(a.end.x,0,a.position.z),Vector3(a.end.x,0,a.end.z),Vector3(a.position.x,0,a.end.z)]:
		var q: Vector3 = t * p
		points.append(Vector2(q.x,q.z))
	return points

func _pixel(p: Vector2) -> Vector2:
	return (p-ORIGIN)*PPM

func _polygon(points: PackedVector2Array, fill: Color, edge:=Color.TRANSPARENT) -> void:
	var q := PackedVector2Array()
	for p in points: q.append(_pixel(p))
	var min_y := image.get_height()
	var max_y := 0
	for p in q:
		min_y = mini(min_y, floori(p.y)); max_y = maxi(max_y, ceili(p.y))
	for y in range(maxi(0,min_y),mini(image.get_height(),max_y+1)):
		var intersections := PackedFloat32Array()
		for i in q.size():
			var a := q[i]; var b := q[(i+1)%q.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y): intersections.append(lerpf(a.x,b.x,(y-a.y)/(b.y-a.y)))
		intersections.sort()
		for i in range(0,intersections.size()-1,2):
			var left := maxi(0,ceili(intersections[i])); var right := mini(image.get_width()-1,floori(intersections[i+1]))
			if right >= left: image.fill_rect(Rect2i(left,y,right-left+1,1),fill)
	if edge.a > 0:
		for i in q.size(): _line(q[i],q[(i+1)%q.size()],edge,1)

func _line(a: Vector2,b: Vector2,col: Color,width: int) -> void:
	var steps := maxi(1,ceili(a.distance_to(b)))
	for i in steps+1:
		var p := Vector2i(a.lerp(b,float(i)/steps)) - Vector2i.ONE*(width/2)
		var r := Rect2i(p,Vector2i.ONE*width).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
		if r.has_area(): image.fill_rect(r,col)

func _rect(c: Vector2,s: Vector2,col: Color,edge:=Color.TRANSPARENT) -> void:
	var a := c-s*0.5; var b := c+s*0.5
	_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),col,edge)

func _city() -> void:
	var c := Vector2(MuseCityConfig.CENTER.x,MuseCityConfig.CENTER.z)
	var e := MuseCityConfig.SIZE
	_rect(c,e,Color("#b9b8a6"),Color("#d8d1b6"))
	for i in range(-3,4):
		_rect(c+Vector2(i*60,0),Vector2(14,e.y-16),Color("#555f67"))
		_rect(c+Vector2(0,i*50),Vector2(e.x-16,12),Color("#555f67"))
		for j in range(-3,4): _rect(c+Vector2(i*60,j*50),Vector2(14,12)+Vector2.ONE*MuseBlock.ROUND*2.0,Color("#555f67"))		# as far as the round corners of the pavements
	# The way from the end of the bridge along the south quay and the east quay to the nearest streets (MuseBridge._link).
	var east := c.x+e.x*0.5; var south := c.y+e.y*0.5; var from := c.x+173.0; _rect(Vector2((from+east)*0.5,south-4.0),Vector2(east-from,8.0),Color("#555f67")); _rect(Vector2(east-4.0,(c.y+144.0+south)*0.5),Vector2(8.0,south-c.y-144.0),Color("#555f67"))
	for i in range(MuseBridge.PATH.size()-1):
		var a := MuseBridge.PATH[i]; var b := MuseBridge.PATH[i+1]
		_line(_pixel(Vector2(a.x,a.z)),_pixel(Vector2(b.x,b.z)),Color("#c7c5b5"),roundi((MuseBridge.WIDTH+2)*PPM))
	for i in range(MuseBridge.PATH.size()-1):
		var a := MuseBridge.PATH[i]; var b := MuseBridge.PATH[i+1]
		_line(_pixel(Vector2(a.x,a.z)),_pixel(Vector2(b.x,b.z)),Color("#555f67"),roundi(MuseBridge.WIDTH*PPM))
	# Actual raised starter helipad platform.
	_rect(Vector2(44,-65),Vector2(37,24),Color("#b9b8a6"),Color("#e1d6af"))
	# Every block as it has been built: its pavement, the houses round it in the colours of their walls, the yard behind them, the tower with its steps, and the trees along the kerb.
	for b: MuseBlock in main.muse_city.gen.blocks:
		var o := Vector2(b.position.x,b.position.z); var plan: Dictionary = b.plan; _polygon(_flat(MuseBlock._round(0.0,plan.cut,plan.bay),o),Color("#cbc5b0"),Color("#8f8c7c"))
		_rect(o,Vector2(MuseCityPlan.LINE.x,MuseCityPlan.LINE.y)*2.0-Vector2.ONE*2.0,Color("#8d897b"))
		for h: Dictionary in b.ring.houses:
			var t := MuseCityPlan.stand(h.side,h.x); var w: float = h.w*0.5; var high := clampf(float(h.roof)/40.0,0.0,1.0); var wall: Color = h.wall
			_polygon(_flat(PackedVector3Array([t*Vector3(-w,0,0),t*Vector3(w,0,0),t*Vector3(w,0,-h.depth),t*Vector3(-w,0,-h.depth)]),o),wall.lerp(Color("#8b7c6c"),0.38).darkened(0.05+high*0.22),Color("#4a4842")); footprint_total+=1
		var tiers := MuseTowers.tiers(plan); tiers.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.y0 < q.y0)		# a tower is seen on top of its base
		for t: Dictionary in tiers:
			var col := Color("#776e63").lerp(Color("#454b59"),clampf(float(t.y1)/110.0,0.0,1.0)); var m := o+Vector2(t.x,t.z); footprint_total+=1
			if t.has("r"): _disc(m,t.r,col,Color("#2f353e"))
			else: _polygon(PackedVector2Array([m+Vector2(-t.hw,-t.hd),m+Vector2(t.hw,-t.hd),m+Vector2(t.hw,t.hd),m+Vector2(-t.hw,t.hd)]),col,Color("#2f353e"))
		for q: Vector3 in plan.stands.get("tree",[]): _disc(o+Vector2(q.x,q.z),1.1,Color("#6f8c5e"))
	# The plaza with its fountain, and the two parks: ways, pond, bandstand and playground.
	for m in main.muse_city.gen.get_children():
		if not m is MuseSquare or m.name=="Gate" or String(m.name).begins_with("Shore"): continue
		var o := Vector2(m.position.x,m.position.z)
		if String(m.name).begins_with("Field"):		# a lawn with a landing pad, or with the Skyglass hall
			_polygon(_flat(MuseBlock._round(0.0),o),Color("#cbc5b0"),Color("#8f8c7c")); _rect(o,MuseCityPlan.LINE*2.0,Color("#7f9b6c"),Color("#546d56"))
			if m.name=="FieldHall": _rect(o+Vector2(0,11.2),Vector2(20.8,7.4),Color("#d3c7a4")); _rect(o+Vector2(0,-11.4),Vector2(30,4.6),Color("#d3c7a4")); _rect(o+Vector2(0,1),Vector2(18.4,13.4),Color("#a79d8a"),Color("#4a4842")); footprint_total+=1
			for pad: Dictionary in main.muse_city.gen.helipads:
				var p := Vector2(pad.pos.x,pad.pos.z); if absf(p.x-o.x)>15.0 or absf(p.y-o.y)>12.0 or pad.pos.y>6.0: continue
				var way := 1.0 if m.position.z<MuseCityConfig.CENTER.z else -1.0; _rect(Vector2(p.x,(p.y+o.y+way*15.0)*0.5),Vector2(2.7,absf(o.y+way*15.0-p.y)),Color("#d3c7a4")); _rect(Vector2((p.x+o.x+19.0)*0.5,p.y),Vector2(o.x+19.0-p.x,2.7),Color("#d3c7a4")); _disc(p,10.0,Color("#d6c4a2")); _disc(p,7.0,Color("#555f67"),Color("#e6e0cd"))
			for q: Vector3 in m.trees: _disc(o+Vector2(q.x,q.z),2.3,Color("#567a4b"),Color("#3f5f3a"))
			continue
		var park: bool = m.name!="Plaza"; _rect(o,Vector2(46,38),Color("#cbc5b0"),Color("#8f8c7c"))
		if park:
			_rect(o,Vector2(40.8,32.8),Color("#7f9b6c"),Color("#546d56")); _rect(o,Vector2(40.8,2.7),Color("#d3c7a4")); _rect(o,Vector2(2.7,32.8),Color("#d3c7a4")); _disc(o,6.1,Color("#d3c7a4"))
			if m.name=="ParkPond": _disc(o,4.2,Color("#5f97a5"),Color("#e6e0cd")); _rect(o+Vector2(12.6,9.9),Vector2(13.2,8.6),Color("#dcc288"),Color("#8a6d49"))
			else: _disc(o,4.1,Color("#3f7568"),Color("#e6e0cd"))
		else: _rect(o,Vector2(43,35),Color("#d6c4a2")); _disc(o,10.3,Color("#c9b48f"),Color("#e6e0cd")); _disc(o,4.2,Color("#5f97a5"),Color("#f0eada"))
		for q: Vector3 in m.trees: _disc(o+Vector2(q.x,q.z),2.3,Color("#567a4b"),Color("#3f5f3a"))

func _flat(points: PackedVector3Array, o: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array(); for p in points: q.append(o+Vector2(p.x,p.z))
	return q
func _disc(m: Vector2, r: float, fill: Color, edge:=Color.TRANSPARENT) -> void:
	var q := PackedVector2Array(); for k in 28: q.append(m+Vector2.from_angle(k*TAU/28)*r)
	_polygon(q,fill,edge)
