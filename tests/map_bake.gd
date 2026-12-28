extends Node
## Offline world atlas bake from the actual terrain samples, district mesh extents,
## and New Nibbling's survey. No runtime rendering camera and no creature/spawn secrets.
const ORIGIN := HumanMinimap.ORIGIN
const EXTENT := HumanMinimap.EXTENT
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
	for w: Array in [[13.0,Color("#c7c5b5")],[11.0,Color("#555f67")]]: _line(_pixel(Vector2(Landfill.ROAD,-293)),_pixel(Vector2(Landfill.ROAD,-236)),w[1],roundi(w[0]*PPM))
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

const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
const STONE := Color("#cbc5b0")
const LINE := Color("#8f8c7c")
const ROAD := Color("#555f67")
const LAWN := Color("#7f9b6c")
const PATHS := Color("#d3c7a4")
# New Nibbling as it was surveyed and built: the coast, the streets as they are measured, every house in the colour of its walls, the towers from above, and what is green.
func _city() -> void:
	var plan := MuseCityPlan.read()
	for coast: Array in [plan.shore]+plan.isles: _polygon(_grown(_points(coast),1.2),Color("#e1d6af")); _polygon(_points(coast),STONE if coast==plan.shore else Color("#93a37c"),LINE)
	# Every spot of the ground: behind the line of the houses; then what is paved for people on foot, each lane and each square its own way; and over that the roads.
	_ground(MuseCityConfig.WALL,1.0,Color("#8d897b"))
	for road: Dictionary in plan.roads:
		if road.kind != "foot": continue
		for i in road.line.size()-1: _line(_pixel(_v(road.line[i])),_pixel(_v(road.line[i+1])),Color("#d6c4a2"),maxi(roundi(float(road.half)*1.5*PPM),4))
	for id: String in plan.places: _polygon(_points(plan.places[id]),LAWN if id=="park" else Color("#d6c4a2"),Color("#546d56") if id=="park" else Color("#b9a987"))
	_park(); _lawns(); _sand()
	_ground(MuseCityConfig.KERB,-1.0,ROAD)
	for q: Dictionary in plan.zebras:
		var t := Transform2D(-float(q.yaw),_v(q.at)); for k in range(-4,5): var x := float(q.half)*k/4.6; _polygon(t*PackedVector2Array([Vector2(-1.4,x-0.34),Vector2(1.4,x-0.34),Vector2(1.4,x+0.34),Vector2(-1.4,x+0.34)]),Color("#aeb1a8"))
	for i in range(MuseBridge.PATH.size()-1):
		var a := MuseBridge.PATH[i]; var b := MuseBridge.PATH[i+1]
		_line(_pixel(Vector2(a.x,a.z)),_pixel(Vector2(b.x,b.z)),Color("#c7c5b5"),roundi((MuseBridge.WIDTH+2)*PPM))
	for i in range(MuseBridge.PATH.size()-1):
		var a := MuseBridge.PATH[i]; var b := MuseBridge.PATH[i+1]
		_line(_pixel(Vector2(a.x,a.z)),_pixel(Vector2(b.x,b.z)),ROAD,roundi(MuseBridge.WIDTH*PPM))
	# Actual raised starter helipad platform.
	_rect(Vector2(44,-65),Vector2(37,24),Color("#b9b8a6"),Color("#e1d6af"))
	var heart := _v(plan.fountain); _disc(heart,10.3,Color("#c9b48f"),Color("#e6e0cd")); _disc(heart,4.2,Color("#5f97a5"),Color("#f0eada")); var ring: Array = plan.ring; _disc(Vector2(ring[0],ring[1]),float(ring[3]),LAWN,Color("#e6e0cd"))
	# Every house as it stands, and the towers over them, each tier on top of the one below.
	for b: MuseBlock in main.muse_city.gen.blocks:
		var t := Transform2D(-float(b.plan.yaw),_f(b.plan.at))
		for h: Dictionary in b.ring.houses:
			var high := clampf(float(h.roof)/40.0,0.0,1.0); _polygon(t*(h.poly as PackedVector2Array),(h.wall as Color).lerp(Color("#8b7c6c"),0.38).darkened(0.05+high*0.22),Color("#4a4842")); footprint_total+=1
		if not b.plan.tower: continue
		var tiers := MuseTowers.tiers(b.plan); tiers.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.y0 < q.y0)
		for q: Dictionary in tiers:
			var col := Color("#776e63").lerp(Color("#454b59"),clampf(float(q.y1)/110.0,0.0,1.0)); var m := Vector2(q.x,q.z); footprint_total+=1
			if q.has("r"): _disc(t*m,q.r,col,Color("#2f353e"))
			else: _polygon(t*PackedVector2Array([m+Vector2(-q.hw,-q.hd),m+Vector2(q.hw,-q.hd),m+Vector2(q.hw,q.hd),m+Vector2(-q.hw,q.hd)]),col,Color("#2f353e"))
	var hall := _v(plan.hall); _rect(hall,Vector2(18.4,13.4),Color("#a79d8a"),Color("#4a4842")); footprint_total+=1
	# The jetties with their landings, and the steps up from the water.
	for q: Dictionary in plan.piers: _line(_pixel(_v(q.from)),_pixel(_v(q.at)),Color("#b08d62"),7); _disc(_v(q.at),float(q.r),Color("#d6c4a2"),LINE); _disc(_v(q.at),7.0,ROAD,Color("#e6e0cd"))
	for f: Dictionary in plan.flights: var t := Transform2D(-float(f.yaw),_v(f.at)); var out: bool = f.kind=="out"; _polygon(t*PackedVector2Array([Vector2(-1.3,0),Vector2(1.3,0),Vector2(1.3,11.0),Vector2(-1.3,11.0)] if out else [Vector2(-10.8,0),Vector2(10.8,0),Vector2(10.8,2.4),Vector2(-10.8,2.4)]),Color("#ded8c4"),LINE)
	# What is green, from the smallest to the largest.
	var trees: Dictionary = main.muse_city.gen.cells.stands; for kind: String in trees: if kind.begins_with("trees/"): for p: Vector3 in trees[kind]: _disc(_f(p),1.5 if kind.contains("aspen") else 2.3,Color("#5f8451"),Color("#46693f"))

# The park by its own survey: its hills in the light of the morning, the pond, every path as wide as it is, the places along them, and the bridge over the neck of the pond.
func _park() -> void:
	var park := DressPark.plan(); var box := Rect2(_v(MuseCityPlan.read().places.park[0]),Vector2.ZERO); for q: Array in MuseCityPlan.read().places.park: box=box.expand(_v(q))
	_each(box,func(p: Vector2) -> Color:
		if DressPark.inside(p.x,p.y)<=0.0: return Color.TRANSPARENT
		var deep := DressPark.water(p.x,p.y); if deep>0.0: return Color("#6fa3a8").lerp(Color("#4d8391"),clampf(deep/0.7,0.0,1.0))
		var lit := clampf((DressPark.height(p.x+1.0,p.y+1.0)-DressPark.height(p.x-1.0,p.y-1.0))*0.30,-0.22,0.22); var col := LAWN.lerp(Color("#93a877"),clampf((DressPark.height(p.x,p.y)-3.4)/8.0,0.0,1.0)); return col.lightened(lit) if lit>0.0 else col.darkened(-lit))
	for w: Dictionary in park.ways:
		var c: int = w.line.size(); for i in c if w.closed else c-1: var a: Array=w.line[i]; var b: Array=w.line[(i+1)%c]; _line(_pixel(Vector2(a[0],a[2])),_pixel(Vector2(b[0],b[2])),Color("#b39a76") if w.kind=="wood" else PATHS,maxi(roundi(float(w.wide)*PPM),3))
	for id: String in park.pads: var q: Array=park.pads[id]; _disc(Vector2(q[0],q[2]),float(q[3]),{"playground":Color("#d9b98a"),"rose":Color("#c79a97")}.get(id,PATHS),Color("#8d8a72"))
	var over: Array=park.bridge; _line(_pixel(Vector2(over[0][0],over[0][2])),_pixel(Vector2(over[1][0],over[1][2])),Color("#a27f57"),6)
# The lawns along the shore and on the squares, with the path that winds through them and the flowers in their beds.
func _lawns() -> void:
	DressGreens.height(0.0,0.0); var r: Resource = load(DressGreens.AT+"greens.res"); var soft: Image = r.get_meta("soft"); var kind: Image = r.get_meta("kind"); var from: Vector2 = r.get_meta("from"); var step: float = r.get_meta("step"); var size := Vector2(kind.get_size())*step
	_each(Rect2(from,size-Vector2.ONE),func(p: Vector2) -> Color:
		var i := Vector2i(((p-from)/step).round()); if kind.get_pixelv(i).a<=0.0: return Color.TRANSPARENT
		if kind.get_pixelv(i).g>0.5: return Color("#c08a8f")
		if soft.get_pixelv(i).r<0.5: return PATHS
		var lit := clampf((DressGreens.height(p.x+1.0,p.y+1.0)-DressGreens.height(p.x-1.0,p.y-1.0))*0.30,-0.15,0.15); return LAWN.lightened(lit) if lit>0.0 else LAWN.darkened(-lit))
# The sand of the bay, wet at its edge.
func _sand() -> void: _each(Rect2(Quay.BAY.x-20.0,-326.0,Quay.BAY.y-Quay.BAY.x+40.0,60.0),func(p: Vector2) -> Color:
	var y := Quay.sand(p.x,p.y); return Color.TRANSPARENT if y<MuseCityConfig.SEA_LEVEL-0.5 or MuseCityConfig.field(MuseCityConfig.SHORE,p.x,p.y)>0.0 else Color("#e6d8ae") if y>MuseCityConfig.SEA_LEVEL+0.25 else Color("#c9bd97"))
func _each(box: Rect2, what: Callable) -> void:
	var from := _pixel(box.position); var to := _pixel(box.end)
	for py in range(maxi(int(from.y),0),mini(int(to.y)+1,image.get_height())):
		for px in range(maxi(int(from.x),0),mini(int(to.x)+1,image.get_width())):
			var col: Color=what.call(ORIGIN+(Vector2(px,py)+Vector2.ONE*0.5)/PPM); if col.a>0.0: image.set_pixel(px,py,col)

func _ground(which: int, sign_: float, colour: Color) -> void:
	var from := _pixel(MuseCityConfig.FROM); var span := Vector2i(MuseCityConfig.SIZE*PPM)
	for py in range(maxi(int(from.y),0),mini(int(from.y)+span.y,image.get_height())):
		for px in range(maxi(int(from.x),0),mini(int(from.x)+span.x,image.get_width())):
			var p := ORIGIN+(Vector2(px,py)+Vector2.ONE*0.5)/PPM
			if MuseCityConfig.field(which,p.x,p.y)*sign_ > 0.0 and MuseCityConfig.field(MuseCityConfig.SHORE,p.x,p.y) > 0.0: image.set_pixel(px,py,colour)

static func _v(q: Array) -> Vector2: return Vector2(q[0],q[1])
static func _f(p: Vector3) -> Vector2: return Vector2(p.x,p.z)
static func _points(q: Array) -> PackedVector2Array:
	var out := PackedVector2Array(); for v: Array in q: out.append(_v(v))
	return out
static func _grown(p: PackedVector2Array, by: float) -> PackedVector2Array:
	var all := Geometry2D.offset_polygon(p,by); var best := p; for q in all: if q.size()>best.size()/2: best=q; break
	return best

func _disc(m: Vector2, r: float, fill: Color, edge:=Color.TRANSPARENT) -> void:
	var q := PackedVector2Array(); for k in 28: q.append(m+Vector2.from_angle(k*TAU/28)*r)
	_polygon(q,fill,edge)
