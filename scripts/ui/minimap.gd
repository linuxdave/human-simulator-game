class_name HumanMinimap extends Control
## One shared, source-baked map texture, two independent HUD views.
## North is always negative world Z. No extra 3D viewport, no physics queries in draw.
const ORIGIN := Vector2(-830,-760)
const EXTENT := Vector2(1590,1060)
const OCEAN := Color("#263849")
const PANEL := Color("#101d2d")
const BORDER := Color("#aab9c1")
const TEXT := Color("#f4f4e8")
const AMBER := Color("#ffd771")
const BLUE := Color("#6de4ff")
const ORANGE := Color("#ffab68")
const RANGE := [160.0,440.0,1700.0]
const MODE := ["NEAR","REGION","WORLD"]
## The parts of New Nibbling, for the middle size of the map. In the near one the streets have their names, along the way they run.
const QUARTERS := [[Vector2(-520,-548),"CENTRAL SNACK"],[Vector2(-504,-690),"UNIVERSITY"],[Vector2(-505,-638),"SKYGLASS"],[Vector2(-716,-600),"HARBOUR"],[Vector2(-664,-500),"MIDTOWN"],[Vector2(-362,-590),"GARDENS"],[Vector2(-545,-452),"DOWNTOWN"],[Vector2(-342,-398),"MARKET"],[Vector2(-600,-352),"ARTS QUARTER"],[Vector2(-536,-286),"BEACH"],[Vector2(-318,-316),"THE DOUGHNUT"]]
const EVERY := 64.0			# metres from one name of a street to the next
var ui: GameUI
var who := 0
var mode := 0
var enabled := true
var atlas: Texture2D
var grid_rect := Rect2()
var map_world := Rect2()
var fixed_markers: Array[Dictionary] = []
var _streets: Array = []		# where, how the street runs there, what it is called, how wide that is
var _ready_markers := false
var _frame := 0.0
var _last_location := ""
var _hidden_interior := false
var _marker_count := 0
var _other_count := 0

func setup(owner_ui: GameUI, player: int) -> void:
	ui = owner_ui
	who = player
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = load("res://assets/map/world_atlas.png")
	mode = clampi(int(Save.state.settings.get("map_zoom_%d"%who,0)),0,RANGE.size()-1)
	enabled = bool(Save.state.settings.get("map_show_%d"%who,true))
	set_process(true)

func cycle() -> void:
	mode = (mode+1)%RANGE.size()
	enabled = true
	_store_preference()
	queue_redraw()

func toggle_map() -> void:
	enabled = not enabled
	_store_preference()
	queue_redraw()

func _store_preference() -> void:
	Save.state.settings["map_zoom_%d"%who] = mode
	Save.state.settings["map_show_%d"%who] = enabled
	Save.touch()

func _actor() -> Human:
	if not ui or not ui.main.ready_to_play: return null
	return ui.main.human if who == 0 else ui.main.duo.guest

func _process(dt: float) -> void:
	var h := _actor()
	var part := ui.part(who)
	var active := h != null and ui.main.playing and (who == 0 or ui.main.duo.on()) and part.y > part.x
	visible = active and enabled and ui.menu == null
	if not visible: return
	if not _ready_markers: _make_markers()
	# Position relative to each player view, including single-view cuts.
	var available := get_parent().size as Vector2
	var split := part.y-part.x < 0.99
	var w := clampf(available.x*(part.y-part.x)*0.27, 188.0, 315.0)
	var height := w*0.76
	size = Vector2(w,height+84.0)
	position = Vector2(available.x*part.x+18.0,available.y-size.y-24.0)
	if not split: position.y -= 8.0
	_frame += dt
	if _frame >= 0.05:
		_frame = 0.0
		queue_redraw()

func _p(v: Vector3) -> Vector2: return Vector2(v.x,v.z)

func _marker(pos: Vector2, kind: String, title: String) -> void:
	fixed_markers.append({"pos":pos,"kind":kind,"label":title})

func _make_markers() -> void:
	var m := ui.main
	var home: Array = m.world.plan.home.at
	_marker(Vector2(home[0],home[2]),"home","Home")
	for pad: Dictionary in m.muse_city.gen.helipads:
		_marker(_p(pad.pos),"helipad",pad.name)
	# These are actual public landmarks, not pet/monster encounter or hidden quest coordinates.
	if m.farm:
		var p: Dictionary = m.farm.plan
		_marker(Vector2(p.yard[0],p.yard[2]),"landmark","Farm")
		_marker(Vector2(p.mill.at[0],p.mill.at[2]),"landmark","Windmill")
	if m.jungle:
		var p: Dictionary = m.jungle.plan
		_marker(Vector2(p.lighthouse[0],p.lighthouse[2]),"landmark","Lighthouse")
		_marker(Vector2(p.camp[0],p.camp[2]),"landmark","Camp")
	if m.post: _marker(_p(m.post.at),"mission","Morning post")
	if m.race and not m.race.spots.is_empty(): _marker(_p(m.race.spots[0]),"mission","Street race")
	if m.jungle and m.jungle.regatta and not m.jungle.regatta.spots.is_empty(): _marker(_p(m.jungle.regatta.spots[0]),"mission","Regatta")
	_marker(MuseCityAdapter.BOARDS + Vector2(4.0, 0.0),"mission","City missions")
	_marker(Vector2(35,-59),"mission","Flight school")
	if m.landfill:
		for q: Array in [["hopper","mission","The Muncher"],["skip_green","mission","Sorting hall"],["throne","landmark","Mount Stinkmore"],["bridge","landmark","Truck bridge"]]: _marker(_p(m.landfill.works.spot(q[0]).origin),q[1],q[2])
	# Zipline endpoints and the bridge to the city are actual geometry.
	var z: Dictionary = m.world.plan.zipline
	_marker(Vector2(z.a[0],z.a[2]),"landmark","Zipline")
	for end: Vector3 in [MuseBridge.PATH[0],MuseBridge.PATH[-1]]: _marker(_p(end),"landmark","New Nibbling bridge")
	for lift: MuseElevator in m.muse_city.gen.elevators: _marker(_p(lift._street_exit),"lift","Lift")
	if FriendShops.now: fixed_markers.append_array(FriendShops.now.marks())		# (shops) Otto's friends, with their faces
	_name_streets()
	_ready_markers = true

func _name_streets() -> void:
	var f := get_theme_default_font()
	for road: Dictionary in MuseCityPlan.read().roads:
		var line := PackedVector2Array(); var long := 0.0
		for q: Array in road.line: line.append(Vector2(q[0],q[1]))
		if road.closed: line.append(line[0])
		for i in line.size()-1: long += line[i].distance_to(line[i+1])
		var count := maxi(1,roundi(long/EVERY)); var next := 0; var gone := 0.0
		for i in line.size()-1:
			var step := line[i].distance_to(line[i+1])
			while next < count and (next+0.5)*long/count <= gone+step:
				var d := line[i].direction_to(line[i+1]); var turn := d.angle(); if absf(turn) > PI*0.5: turn -= signf(turn)*PI
				_streets.append([line[i].lerp(line[i+1],((next+0.5)*long/count-gone)/maxf(step,0.01)),turn,road.name,f.get_string_size(road.name,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x])
				next += 1
			gone += step

func _draw_streets() -> void:
	var f := get_theme_default_font(); var used: Array = [[grid_rect.get_center(),"",Vector2(9,0)],[grid_rect.end-Vector2(34,16),"",Vector2(28,0)],[grid_rect.position+Vector2(grid_rect.size.x-17,18),"",Vector2(8,0)]]; var inner := grid_rect.grow(-5.0)
	for n: Array in _streets:
		var q := _map_to_screen(n[0])
		if not inner.has_point(q): continue
		var along := Vector2.from_angle(n[1])*(float(n[3])*0.5+2.0)
		if not (inner.has_point(q-along) and inner.has_point(q+along)): continue
		var free := true
		for u: Array in used:
			if u[1] == n[2] and q.distance_to(u[0]) < 120.0: free = false
			for a in [-1.0,-0.5,0.0,0.5,1.0]:		# neither lies across the other
				for b in [-1.0,-0.5,0.0,0.5,1.0]: if (q+along*a).distance_to((u[0] as Vector2)+(u[2] as Vector2)*b) < 15.0: free = false
		if not free: continue
		used.append([q,n[2],along]); draw_set_transform(q,n[1]); var at := Vector2(-float(n[3])*0.5,3.5)
		draw_string_outline(f,at,n[2],HORIZONTAL_ALIGNMENT_LEFT,-1,10,4,PANEL); draw_string(f,at,n[2],HORIZONTAL_ALIGNMENT_LEFT,-1,10,TEXT)
	draw_set_transform(Vector2.ZERO)

func _map_to_screen(v: Vector2) -> Vector2:
	return grid_rect.position+(v-map_world.position)/map_world.size*grid_rect.size

func _screen_to_map(v: Vector2) -> Vector2:
	return map_world.position+(v-grid_rect.position)/grid_rect.size*map_world.size

func _clamp_marker(v: Vector2) -> Vector2:
	var c := grid_rect.get_center()
	var e := grid_rect.size*0.5-Vector2.ONE*13
	var d := v-c
	var f := maxf(absf(d.x)/e.x,absf(d.y)/e.y)
	return c+d/maxf(1.0,f)

## At the edge, but not under the compass or the scale.
func _edge(q: Vector2) -> Vector2:
	var edge := _clamp_marker(q)
	var compass := grid_rect.position+Vector2(grid_rect.size.x-17,18)
	var scale_meter: float = [25,100,500][mode]
	var scale_width := scale_meter/map_world.size.x*grid_rect.size.x
	var scale_zone := Rect2(grid_rect.end-Vector2(scale_width+32,30),Vector2(scale_width+32,30))
	if edge.distance_to(compass)<27: edge.x = compass.x-30
	if scale_zone.has_point(edge): edge.y = scale_zone.position.y-12
	return edge

## What does not always stand in the same place: helicopters nobody sits in, cars one can get into, and for a swimmer the nearest steps up.
func _live_markers(h: Human, mission: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var city := ui.main.muse_city; var near: Dictionary = {}
	for craft in city.helis:
		if craft.pilot_actor != null or craft.phase not in [MuseHelicopter.Phase.PARKED,MuseHelicopter.Phase.TOUCHDOWN]: continue
		var m := {"pos":_p(craft.global_position),"kind":"heli","label":"Helicopter"}; out.append(m)
		if near.is_empty() or _p(h.global_position).distance_to(m.pos) < _p(h.global_position).distance_to(near.pos): near = m
	if mission.get("fly",false) and h.helicopter == null and not near.is_empty(): near.edge = true
	for car in city.traffic.cars: if not car.ai and car.driver == null: out.append({"pos":_p(car.global_position),"kind":"car","label":"Car"})
	if h.state == Human.WALK and MuseCityConfig.in_bounds(h.global_position,0.0):		# and the nearest few of all those that stand along the kerbs
		var standing := []
		for s in city.traffic.kerb.spaces: if s.car == null and s.at.origin.distance_squared_to(h.global_position) < 6400.0: standing.append(s.at.origin)
		standing.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.distance_squared_to(h.global_position) < b.distance_squared_to(h.global_position))
		for p: Vector3 in standing.slice(0,5): out.append({"pos":_p(p),"kind":"car","label":"Car"})
	if h.state == Human.SWIM:
		var ring: Vector3 = MuseCityAdapter.Quay.nearest(h.global_position).ring
		if _p(ring).distance_to(_p(h.global_position)) < 150.0: out.append({"pos":_p(ring),"kind":"steps","label":"Steps","edge":true})
	return out

func _visible_position(v: Vector2) -> bool:
	return grid_rect.grow(-10).has_point(v)

func _text(s: String,p: Vector2,fs:=14,c:=TEXT) -> void:
	var f := get_theme_default_font()
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func _draw() -> void:
	var h := _actor()
	if not h or not visible or not atlas: return
	var w := size.x
	grid_rect = Rect2(6,29,w-12,size.y-88)
	var interior: bool = (ui.main.deep and ui.main.deep.holds(h.global_position)) or (ui.main.drains and ui.main.drains.holds(h.global_position)) or Unplace.holds(h.global_position)
	_hidden_interior=interior
	var pos := _p(h.global_position)
	var range_x: float = RANGE[mode]
	var range_v := Vector2(range_x,range_x*grid_rect.size.y/grid_rect.size.x)
	map_world = Rect2(pos-range_v*0.5,range_v)
	if mode == 2:
		map_world = Rect2(ORIGIN+EXTENT*0.5-range_v*0.5,range_v)
	draw_style_box(GameUI.box(PANEL,13,0,BORDER.darkened(0.35)),Rect2(Vector2.ZERO,size))
	draw_rect(grid_rect,Color("#202a34"))
	if interior:
		var odd := Unplace.holds(h.global_position)		# whoever draws a map of that has to start again as soon as it is done
		if odd: draw_multiline_string(get_theme_default_font(),Vector2(15,50),"YOU ARE HERE · more or less\nThis place is not on any map.",HORIZONTAL_ALIGNMENT_LEFT,grid_rect.size.x-18,13,-1,TEXT)
		else:
			_text("INDOORS · surface map paused",Vector2(15,50),13)
			_text("Explore. Find your way back.",Vector2(15,71),13)
	else:
		var overlap := map_world.intersection(Rect2(ORIGIN,EXTENT))
		if overlap.has_area():
			var dest := Rect2(_map_to_screen(overlap.position),overlap.size/map_world.size*grid_rect.size)
			var src := Rect2((overlap.position-ORIGIN)/EXTENT*Vector2(atlas.get_size()),overlap.size/EXTENT*Vector2(atlas.get_size()))
			draw_texture_rect_region(atlas,dest,src)
		_draw_labels()
		_draw_markers(h)
		# North symbol and scale ruler always present, independent of map zoom.
		var compass := grid_rect.position+Vector2(grid_rect.size.x-17,18)
		draw_circle(compass,12,PANEL)
		_text("N",compass+Vector2(-5,4),12,TEXT)
		var meters: int = [25,100,500][mode]
		var width := meters/map_world.size.x*grid_rect.size.x
		var a := grid_rect.end-Vector2(width+11,12)
		draw_line(a-Vector2(0,3),a+Vector2(0,3),TEXT,2)
		draw_line(a,a+Vector2(width,0),TEXT,2)
		draw_line(a+Vector2(width,-3),a+Vector2(width,3),TEXT,2)
		_text("%dm"%meters,a-Vector2(0,5),11)
	draw_rect(grid_rect,BORDER.darkened(0.15),false,1.2)
	var player_name := "P%d" % (who+1) if ui.main.duo.on() else ""
	_text("MAP  %s  %s" % [MODE[mode],player_name],Vector2(12,20),16,BLUE if who==0 else ORANGE)
	# Abbreviated and legible at reduced split-screen size.
	var key := "%s Zoom  %s Hide" % [Controls.label("map_zoom",who),Controls.label("map_toggle",who)]
	for i in 6:
		var at := Vector2(15+58*(i%3),size.y-41+16*(i/3)); _pin(at-Vector2(0,4),["home","helipad","mission","lift","heli","car"][i]); _text(["Home","Pad","Quest","Lift","Heli","Car"][i],at+Vector2(10,0),11)
	_text(key,Vector2(12,size.y-10),12,TEXT)
	_last_location = ui.main.area if who==0 else ""

func _draw_labels() -> void:
	if mode == 0: _draw_streets(); return
	var data: Array = QUARTERS if mode == 1 else [
		[Vector2(-520,-550),"NEW NIBBLING"],[Vector2(-84,-250),"NEW NIBBLING BRIDGE"],
		[Vector2(15,130),"NIBBLING"],[Vector2(594,-80),"FARM ISLAND"],[Vector2(330,-485),"JUNGLE ISLAND"],[Vector2(-330,20),"MOUNT STINKMORE"],[Vector2(-520,-170),"NUMBER TWO WORKS"]]
	for item in data:
		var p := _map_to_screen(item[0])
		if not grid_rect.grow(-30 if mode == 2 else -14).has_point(p): continue
		var t: String = item[1]
		var f := get_theme_default_font()
		var width := f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		var q := p-Vector2(width*0.5,0)
		q.x = clampf(q.x,grid_rect.position.x+5,grid_rect.end.x-width-5)
		draw_rect(Rect2(q-Vector2(4,12),Vector2(width+8,17)),Color(0.07,0.12,0.18,0.82))
		_text(t,q,11,TEXT)

func _draw_markers(h: Human) -> void:
	_marker_count=0
	_other_count=0
	var occupied: Array[Vector2] = [grid_rect.position+Vector2(grid_rect.size.x-17,18),grid_rect.end-Vector2(15,12)]
	var ordered := fixed_markers.duplicate()
	# Mission target for THIS player, never another player's target or unrevealed secrets.
	var mission: Dictionary = ui.main.muse_city.missions.current_target.get(who,{})
	if not mission.is_empty():
		ordered.push_front({"pos":_p(mission.pos),"kind":"target","label":mission.get("label","Target")})
	var chore: Dictionary = ui.main.landfill.jobs.target(who) if ui.main.landfill else {}
	if not chore.is_empty(): ordered.push_front({"pos":_p(chore.pos),"kind":"target","label":chore.label})
	var game: Dictionary = ui.main.muse_city.fun.jobs.target(who) if ui.main.muse_city and ui.main.muse_city.fun else {}
	if not game.is_empty(): ordered.push_front({"pos":_p(game.pos),"kind":"target","label":game.label})
	var friend: Dictionary = FriendShops.now.target(who) if FriendShops.now else {}		# (shops) what one of them has asked for
	if not friend.is_empty(): ordered.push_front({"pos":_p(friend.pos),"kind":"target","label":friend.label})
	if who == 0:
		for race in [ui.main.race, ui.main.jungle.regatta if ui.main.jungle else null]:
			if race and race.next>0 and race.next<race.spots.size():
				ordered.push_front({"pos":_p(race.spots[race.next]),"kind":"target","label":"Next ring"})
	var post := ui.main.post
	if post and post.running and post.who == h and not post.people.is_empty():
		ordered.push_front({"pos":_p(post.people[0].global_position),"kind":"target","label":"Next delivery"})
	ordered.append_array(_live_markers(h,mission))
	# Nearest useful icons first, with visible mission/home prioritised. A helicopter hides the pad it stands on.
	var own := _p(h.global_position); var first := {"target":-1000000.0,"home":-500000.0,"steps":-400000.0,"heli":-300000.0,"friend":-350000.0}
	ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(first.get(a.kind,0.0))+own.distance_squared_to(a.pos)*0.01 < float(first.get(b.kind,0.0))+own.distance_squared_to(b.pos)*0.01)
	for m: Dictionary in ordered:
		var q := _map_to_screen(m.pos)
		if m.kind=="target":
			# Active target is never dropped by icon decluttering, even out of
			# view or under the compass/scale. Preserve bearing from its real point.
			var edge := _edge(q)
			_pin(edge,"target")
			if edge.distance_to(q)>1.0: draw_line(edge,edge+(q-edge).normalized()*10,AMBER,2.5,true)
			occupied.append(edge)
			_marker_count+=1
			if edge.x<grid_rect.end.x-50 and edge.y>grid_rect.position.y+22: _text("TARGET",edge+Vector2(11,-8),11,AMBER)
			continue
		if m.kind == "friend": _face(m,q,occupied); continue
		if not _visible_position(q):
			if (m.kind=="home" or m.get("edge",false)) and mode!=2:
				var edge := _edge(q)
				if not occupied.any(func(p: Vector2)->bool:return p.distance_to(edge)<19):
					_pin(edge,m.kind)
					draw_line(edge,edge+(q-edge).normalized()*10,TEXT,2,true)
					occupied.append(edge)
			continue
		if mode == 2 and m.kind not in ["home","heli"]: continue
		if mode == 1 and m.kind == "lift": continue
		if occupied.any(func(p: Vector2)->bool:return p.distance_to(q)<18): continue
		_pin(q,m.kind)
		occupied.append(q)
		_marker_count+=1
	for other in Human.all:
		if other == h or not is_instance_valid(other): continue
		if (ui.main.drains and ui.main.drains.holds(other.global_position)) or (ui.main.deep and ui.main.deep.holds(other.global_position)) or Unplace.holds(other.global_position): continue
		var p := _map_to_screen(_p(other.global_position))
		var out := not _visible_position(p)
		var q := _clamp_marker(p)
		var col := BLUE if other.player==0 else ORANGE
		draw_circle(q,8,PANEL)
		draw_circle(q,6,col)
		if out:
			draw_line(q,q+(p-q).normalized()*10,col,2.5,true)
		_text("P%d"%(other.player+1),q+Vector2(-21,-8) if q.x>grid_rect.end.x-30 else q+Vector2(9,-7),11,col)
		_other_count+=1
	var p := _map_to_screen(own)
	var q := _clamp_marker(p)
	var d := Vector2(h.facing().x,h.facing().z).normalized()
	var side := d.orthogonal()
	var tri := PackedVector2Array([q+d*12,q-d*7+side*7,q-d*4,q-d*7-side*7])
	draw_circle(q,13,PANEL)
	draw_colored_polygon(tri,BLUE if who==0 else ORANGE)
	var outline := tri.duplicate()
	outline.append(tri[0])
	draw_polyline(outline,TEXT,1.5,true)

## (shops) One of Otto's friends: the face, a golden ring as long as one has not been there, and near by the name and the shop. Whoever is still missing and is nearest looks in from the edge of the map.
func _face(m: Dictionary, q: Vector2, occupied: Array[Vector2]) -> void:
	if mode == 2: return
	var new := not FriendShops.now.met.has(m.id); var out := not _visible_position(q); if out and not (new and m.id == FriendShops.now.nearest(_actor())): return
	var p := _edge(q) if out else q; var r := 12.0 if mode == 0 else 9.5; if occupied.any(func(o: Vector2)->bool:return o.distance_to(p)<r+7.0): return
	if out: draw_line(p,p+(q-p).normalized()*(r+7.0),AMBER,3.0,true)
	draw_circle(p,r+2.0,AMBER if new else BORDER); draw_texture_rect(FriendShops.face_small(m.id),Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.0),false); occupied.append(p); _marker_count+=1
	if out or mode != 0: return
	var f := get_theme_default_font(); var y := p.y+r+13.0
	for t: Array in [[m.label,12],[m.shop,9]]:
		var w := f.get_string_size(t[0],HORIZONTAL_ALIGNMENT_LEFT,-1,t[1]).x; var at := Vector2(clampf(p.x-w*0.5,grid_rect.position.x+3,grid_rect.end.x-w-3),y); if y > grid_rect.end.y-3: return
		draw_rect(Rect2(at-Vector2(3,t[1]-1),Vector2(w+6,t[1]+2)),Color(0.07,0.12,0.18,0.82)); _text(t[0],at,t[1],AMBER if new and t[1]==12 else TEXT); y += 12.0

func _pin(p: Vector2, kind: String) -> void:
	var c := AMBER if kind in ["mission","target"] else ORANGE if kind=="heli" else Color("#eef4de")
	draw_circle(p,8,PANEL)
	match kind:
		"home":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-1),p+Vector2(0,-6),p+Vector2(6,-1),p+Vector2(4,-1),p+Vector2(4,5),p+Vector2(-4,5),p+Vector2(-4,-1)]),c)
		"helipad":
			draw_circle(p,6,c,false,1.5,true)
			draw_line(p+Vector2(-3,-3),p+Vector2(-3,3),c,1.5)
			draw_line(p+Vector2(3,-3),p+Vector2(3,3),c,1.5)
			draw_line(p+Vector2(-3,0),p+Vector2(3,0),c,1.5)
		"heli":
			draw_circle(p,7,c)
			for bar: Array in [[-3,-4,-3,4],[3,-4,3,4],[-3,0,3,0]]: draw_line(p+Vector2(bar[0],bar[1]),p+Vector2(bar[2],bar[3]),PANEL,2.0)
		"lift":
			draw_rect(Rect2(p-Vector2(5,6),Vector2(10,12)),c,false,1.5)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(3,-1),p+Vector2(-3,-1)]),c); draw_colored_polygon(PackedVector2Array([p+Vector2(0,4),p+Vector2(-3,1),p+Vector2(3,1)]),c)
		"car":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,3),p+Vector2(-7,0),p+Vector2(-4,-1),p+Vector2(-2,-4),p+Vector2(3,-4),p+Vector2(5,-1),p+Vector2(7,0),p+Vector2(7,3)]),c); draw_circle(p+Vector2(-4,3),2,PANEL); draw_circle(p+Vector2(4,3),2,PANEL)
		"steps":
			draw_circle(p,5,Color("#e8402f"),false,3.5,true)
			for i in 4: draw_arc(p,5,TAU*i/4.0,TAU*i/4.0+0.7,5,Color.WHITE,3.5,true)
		"mission","target":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(6,0),p+Vector2(0,6),p+Vector2(-6,0)]),c)
			if kind=="target": draw_circle(p,10,c,false,1.5,true)
		_:
			draw_circle(p,4,c,false,2.0,true)
