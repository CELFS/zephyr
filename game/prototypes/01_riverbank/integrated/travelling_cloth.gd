extends RefCounted

signal changed(key: String)
signal unfolded(point: Vector3,dyes: Array[Color],quarter: int)

const Days := preload("days_out.gd")
const Pen := preload("wind_stitches.gd")
const Lanes := preload("village_lanes.gd")
const Year := preload("res://systems/wind/almanac.gd")
const PLAYER := -1
const HANGER := Vector3(1.67,2.34,0)
const STITCHES := [
	["......xxx","xx...xxxx","xxx..xxx.",".xxxoxx..","..xxo....","....o....","....o...."],
	["....x....",".x..x..x.","..x.x.x..","xx.xox.xx","..x.x.x..",".x..x..x.","....x...."],
	["....x....","..x.oxx..","..xxox...","..x.oxx..","..xxox...","....o....","....o...."],
	[".........","ooooooooo","xxxxxxxxx",".xxxxxxx.","..xxxxx..","...ooo...","........."]
]
var panels := {}
var last := -1
var seasons := PackedInt32Array([0,0,0,0])
var journeys := 0
var pinned := -1
var request := -1
var freight := -1
var _calls := {}
var _serial := 0
var _loads := {}
var _waiting := {}
var _sheets: Dictionary[int,MeshInstance3D] = {}
var _days: Days
var _dyes: Array
var _charms: Dictionary


func setup(days: Days,charms: Dictionary,dyes: Array) -> void:
	_days = days
	_charms = charms
	_dyes = dyes
	days.stitches.completed.connect(_paint)
	days.tables.dispatched.connect(_dispatch)
	days.cloth_dye = pigment


func snapshot() -> Dictionary:
	return {"panels":panels.duplicate(true),"loads":_loads.duplicate(true),"waiting":_waiting.duplicate(true),
		"pin":pinned,"calls":_calls.duplicate(true),"request":request,"freight":freight,
		"last":last,"serial":_serial,"seasons":seasons.duplicate(),"journeys":journeys}


func restore(data: Dictionary) -> void:
	for route in _sheets:
		var sheet := _sheets[route]
		_days.tables.places[route].visiting_flag = null
		sheet.hide()
		sheet.queue_free()
	_sheets.clear()
	panels = data.get("panels",{}).duplicate(true)
	_loads = data.get("loads",{}).duplicate(true)
	_waiting = data.get("waiting",{}).duplicate(true)
	last = data.get("last",-1)
	_serial = data.get("serial",0)
	pinned = data.get("pin",-1)
	request = data.get("request",-1)
	freight = data.get("freight",-1)
	_calls = data.get("calls",{}).duplicate(true)
	seasons = data.get("seasons",PackedInt32Array([0,0,0,0])).duplicate()
	journeys = data.get("journeys",0)
	for route: int in panels: _show(route)


func _show(route: int) -> void:
	var home := _days._homes._trade._porch._story._home
	if not _sheets.has(route):
		var sheet := home._cloth(_days.tables.places[route].root,HANGER,Vector2(1.54,.924))
		sheet.rotation.y = PI*.5
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.visibility_range_end = 38.
		_sheets[route] = sheet
		_days.tables.places[route].visiting_flag = sheet
	home._show(_sheets[route],panels[route].image)


func target() -> Vector3:
	return _sheets[pinned].global_position


func destination(source: int,packed := false) -> int:
	var row: Dictionary = _loads.get(PLAYER,{}) if packed else panels.get(source,{})
	if row.is_empty(): return -1
	var best := INF
	var stop := -1
	for t in _days.tables.places:
		if t.route<Lanes.FIRST or row.seen&_bit(t.route): continue
		var stock := t.pantry[source-Lanes.FIRST]
		if stock>=_days.tables.TABLE_COST or stock>=best: continue
		best = stock
		stop = t.route
	return stop


func _road_available(source: int) -> bool:
	for road in _days.paths.passes:
		if road.a!=source and road.b!=source: continue
		var dest := road.other(source)
		if new_stop(source,dest) and _days.tables.places[dest].pantry[source-Lanes.FIRST]<_days.tables.TABLE_COST: return true
	return false


func advance(hour: float) -> bool:
	var wind := _days._wind
	if wind.count<=wind.swirl_count: return false
	for route in _sheets:
		if pinned>=0 and route!=pinned: continue
		var point := _sheets[route].global_position
		if point.distance_squared_to(wind.player.position)>36.: continue
		if wind.sample_at(point,false,true,true,true).length_squared()<.16: continue
		var following := pinned==route
		pinned = -1
		var q := Year.quarter(hour)
		var row: Dictionary = panels[route]
		var connected := _road_available(route)
		if row.seen==(1<<Lanes.PLACES.size())-1:
			changed.emit("FAIR_CLOTH_MAP")
		elif following and not connected and destination(route)>=0:
			_calls[route] = [row.id,hour]
			request = route
			changed.emit("FAIR_CLOTH_CROSS")
		elif connected and not calling(route,hour):
			_calls[route] = [row.id,hour]
			changed.emit("FAIR_CLOTH_CALL")
		elif following:
			changed.emit("FAIR_CLOTH_WAIT")
		var dyes: Array[Color] = [_dyes[q],Lanes.PLACES[route-Lanes.FIRST].paint,Lanes.PLACES[row.origin-Lanes.FIRST].paint]
		unfolded.emit(point,dyes,q)
		return true
	return false


func calling(route: int,hour: float) -> bool:
	if not _calls.has(route) or not panels.has(route): return false
	var entry: Array = _calls[route]
	return entry[0]==panels[route].id and hour>=entry[1] and hour-entry[1]<Year.HOURS


func pigment(point: Vector3) -> Color:
	for key: Vector2i in _charms:
		var offset: Vector3 = point-_charms[key].global_position+Vector3.UP*.34
		if offset.length_squared()<.64:
			return _dyes[key.y].lerp(Lanes.PLACES[key.x-Lanes.FIRST].paint,smoothstep(-.42,.42,offset.y))
	return Color.TRANSPARENT


func _paint(line: Pen.Stroke) -> void:
	if line.points.size()<3 or line.print_data.is_empty(): return
	var route := -1
	var best := .64
	for key: Vector2i in _charms:
		var hub: Vector3 = _charms[key].global_position-Vector3.UP*.34
		if not line.bounds.grow(.81).has_point(hub): continue
		for point in line.points:
			var d := hub.distance_squared_to(point)
			if d<best:
				best = d
				route = key.x
	if route<0: return
	_serial += 1
	if request==route: request = -1
	panels[route] = {"id":_serial,"origin":route,"image":line.print_data,"seen":_bit(route),"stamps":0}
	_waiting.erase(route)
	last = route
	_show(route)
	changed.emit("FAIR_CLOTH")


func _bit(route: int) -> int:
	return 1<<(route-Lanes.FIRST)


func new_stop(source: int,dest: int) -> bool:
	return panels.has(source) and dest>=Lanes.FIRST and (panels[source].seen&_bit(dest))==0


func _dispatch(source: int,dest: int,carrier: int,hour: float) -> void:
	_loads.erase(source)
	if not new_stop(source,dest): return
	_loads[source] = panels[source].duplicate()
	_days._learn(_days.people[carrier],panels[source].image,hour)


func pack(source: int) -> void:
	_loads.erase(PLAYER)
	if panels.has(source): _loads[PLAYER] = panels[source].duplicate()


func receive(source: int,dest: int,hour: float,by_player := false) -> void:
	var slot := PLAYER if by_player else source
	if not _loads.has(slot): return
	var row: Dictionary = _loads[slot]
	_loads.erase(slot)
	if dest<Lanes.FIRST or source==dest: return
	# A pattern already on the road keeps its original drawing, even after a repaint.
	for other: Dictionary in panels.values():
		if other.id==row.id:
			row.seen |= other.seen
			row.stamps |= other.stamps
	if row.seen&_bit(dest): return
	if _calls.has(source) and _calls[source][0]==row.id: _calls.erase(source)
	row.seen |= _bit(dest)
	panels[dest] = row
	for other: Dictionary in panels.values():
		if other.id==row.id: other.seen = row.seen
	for load_row: Dictionary in _loads.values():
		if load_row.id==row.id: load_row.seen = row.seen
	_waiting[dest] = [source-Lanes.FIRST,hour,_days.tables.places[dest].donors[source-Lanes.FIRST]]
	last = dest
	journeys += 1
	_show(dest)
	changed.emit("FAIR_CLOTH_TRAVEL")
	if row.seen==(1<<Lanes.PLACES.size())-1: changed.emit("FAIR_CLOTH_MAP")


func dish(route: int,hour: float) -> int:
	if not _waiting.has(route): return -1
	var order: Array = _waiting[route]
	if hour<order[1] or hour-order[1]>=Year.HOURS or _days.tables.places[route].donors[order[0]]!=order[2]:
		_waiting.erase(route)
		return -1
	return order[0]


func meal(a: Days.Local,hour: float,clay: bool,timely: bool) -> bool:
	var kind := dish(a.route,hour)
	if kind<0 or (kind!=a.dish and not (kind==Lanes.Craft.CLAY and clay)): return false
	_waiting.erase(a.route)
	var row: Dictionary = panels[a.route]
	var q := Year.quarter(hour)
	if not timely or row.stamps&(1<<q):
		_days._learn(a,row.image,hour)
		return false
	seasons[q] += 1
	last = a.route
	for route: int in panels:
		if panels[route].id==row.id: panels[route].stamps |= 1<<q
	var linen := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,row.image)
	var motif: Array = STITCHES[q]
	for side in [6,87]:
		for y in motif.size():
			for x in motif[y].length():
				var stitch: String = motif[y][x]
				if stitch==".": continue
				linen.fill_rect(Rect2i(12+q*40+x*2,side+y-3,2,1),_dyes[q] if stitch=="x" else Color("fff0bb"))
	row.image = linen.get_data()
	_show(a.route)
	_days._learn(a,row.image,hour)
	a.heart.smile = .94
	return true


func texture() -> Texture2D:
	if not _sheets.has(last): return null
	return (_sheets[last].material_override as StandardMaterial3D).albedo_texture
