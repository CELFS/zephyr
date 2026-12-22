extends Control

const Paths := preload("res://prototypes/01_riverbank/integrated/footpaths.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Flight := preload("res://player/flight_player.gd")
const Country := preload("res://prototypes/01_riverbank/flight/hill_country.gd")
const INK := Color("153c40")
const PAPER := Color("ffedc5")
const MID := Vector2(100,100)
const Isles := Country.Isles
const SIZE := Vector2i(400,(400+Isles.EDGE)/2)
const CELLS := Vector2i(160,(400+Isles.EDGE)/5)
var roots := PackedVector4Array()
var _sheet := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
var _paper := TextureRect.new()
var _ink := ShaderMaterial.new()
var _paths: Paths
var _wind: Wind
var _pilot: Flight
var _font: Font
var _row := 0
var _start_row := 0
var _column := 0
var _preview := ImageTexture.new()
var _visited := Image.create(CELLS.x,CELLS.y,false,Image.FORMAT_R8)
var _veil := ImageTexture.new()
var _last := Vector2i(-99,-99)
var _tick := .0
var radius := 43.
const REVEAL_DISTANCE := 20.
enum Display { AUTO, OPEN, CLOSED }
var preference := Display.AUTO
var flown := .0
var enabled := false:
	set(value):
		if value and not enabled: _veil.update(_visited)
		enabled = value
var destination := Vector3.INF
var home := Vector3.INF
const Surprises := preload("res://prototypes/01_riverbank/integrated/unexpected.gd")
var surprises: Surprises


func setup(paths: Paths,wind: Wind,font: Font) -> void:
	_paths = paths
	_wind = wind
	_pilot = wind.player as Flight
	_font = font
	size = MID*2.
	mouse_filter = MOUSE_FILTER_IGNORE
	_ink.shader = preload("map_paper.gdshader")
	_veil = ImageTexture.create_from_image(_visited)
	_ink.set_shader_parameter("encounters",_veil)
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.material = _ink
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.size = size
	_paper.show_behind_parent = true
	add_child(_paper)
	hide()


func set_open(value: bool) -> void:
	preference = Display.OPEN if value else Display.CLOSED
	enabled = value


func follow(active: bool) -> void:
	enabled = preference==Display.OPEN or (preference==Display.AUTO and active)


func travel(metres: float) -> void:
	if preference!=Display.AUTO: return
	flown += metres
	if flown>=REVEAL_DISTANCE: set_open(true)


func restore(bytes: PackedByteArray,mode := Display.AUTO,distance := .0) -> void:
	preference = mode
	flown = clampf(distance,.0,REVEAL_DISTANCE)
	enabled = preference==Display.OPEN
	if bytes.size()==CELLS.x*CELLS.y:
		_visited.set_data(CELLS.x,CELLS.y,false,Image.FORMAT_R8,bytes)
	elif bytes.size() in [16000,25600]:
		_visited.fill(Color.BLACK)
		var columns := 100 if bytes.size()==16000 else 160
		var old := Image.create_from_data(columns,160,false,Image.FORMAT_R8,bytes)
		_visited.blit_rect(old,Rect2i(0,0,columns,160),Vector2i((CELLS.x-columns)/2,0))
	else:
		_visited.fill(Color.BLACK)
	_veil.update(_visited)
	_last = Vector2i(-99,-99)


func _mark() -> void:
	var p := _pilot.position
	var cell := Vector2i(Vector2(p.x,p.z)/5.+Vector2(80,80))
	if _last==cell: return
	_last = cell
	for x in range(-9,10):
		for y in range(-9,10):
			var at := cell+Vector2i(x,y)
			if at.x<0 or at.y<0 or at.x>=CELLS.x or at.y>=CELLS.y: continue
			var weight := 1.-smoothstep(4.,9.,Vector2(x,y).length())
			if weight>_visited.get_pixelv(at).r:
				_visited.set_pixelv(at,Color(weight,0,0))
	if visible: _veil.update(_visited)


func _paint() -> void:
	var land := _paths.land
	# Paint the nearby strip first. Distant geography can fill in while flying.
	if _row==0 and _column==0:
		_start_row = clampi(roundi((_pilot.position.z+399.)*.5)-32,0,SIZE.y-64)
		_sheet.fill(Color("95ad90"))
		_ink.set_shader_parameter("paths",_paths.map_paths)
	var deadline := Time.get_ticks_usec()+950
	var stop := mini(SIZE.y,_row+8)
	var sky := _wind.climate
	for row in range(_row,stop):
		var y := (_start_row+row)%SIZE.y
		var z := y*2.-399.
		var river_x := land.stream_x(z)
		var surface := land.waterline(z)
		var grid_y := z/sky.CELL+sky.HALF.y
		var first := floori(grid_y)*sky.WIDTH
		var v := grid_y-floorf(grid_y)
		var phase := sin(y*71.61)*48.
		for x in range(_column,SIZE.x):
			var px := x*2.-399.
			var d: float
			if z>400.:
				d = Isles.shore(Vector2(px,z))
			elif z>156. and absf(px-river_x)>4. and absf(px)<374.:
				d = (_paths.ground(Vector2(px,z)).y-surface)*4.
			else:
				d = land.water_distance(Vector3(px,0,z))
			var tone: Color
			if d<0.:
				tone = Color("72bfb3").lerp(Color("367e92"),smoothstep(.0,32.,-d))
			elif d<2.7:
				tone = Color("e3c98e")
			elif z>400.:
				tone = [Color("61757b"),Color("dfc780"),Color("c3724d")][Isles.at(Vector2(px,z))].lightened(.17*smoothstep(3.,22.,d))
			else:
				var gx := px/sky.CELL+sky.HALF.x
				var i := first+floori(gx)
				var u := gx-floorf(gx)
				var cell := sky.terrain[i].lerp(sky.terrain[i+1],u).lerp(sky.terrain[i+sky.WIDTH].lerp(sky.terrain[i+sky.WIDTH+1],u),v)
				tone = Color("a7ba78").lerp(Color("63865e"),cell.z).lerp(Color("b59369"),smoothstep(13.,66.,cell.x))
			var grain := .037*sin(x*62.6+phase)+.023*cos(x*.43+y*.37)
			_sheet.set_pixel(x,y,tone.lightened(grain))
			if x%64==63 and Time.get_ticks_usec()>=deadline:
				_column = x+1
				return
		_column = 0
		_row = row+1
		if _row==64:
			_preview = ImageTexture.create_from_image(_sheet)
			_paper.texture = _preview
		elif _row%96==0 or _row==SIZE.y:
			_preview.update(_sheet)
		if Time.get_ticks_usec()>=deadline: break


func _process(delta: float) -> void:
	if not get_tree().paused: _mark()
	if visible and enabled and _row<SIZE.y:
		_paint()
	if not visible:
		return
	_tick -= delta
	if _tick>0.:
		return
	_tick = .08
	var p := _pilot.position
	var altitude := maxf(.0,_wind.climate.altitude(p))
	radius = clampf(42.+altitude*2.35,42.,400.)
	_ink.set_shader_parameter("eye",Vector2(p.x,p.z))
	_ink.set_shader_parameter("span",radius)
	queue_redraw()


func _spot(p: Vector3) -> Vector2:
	var d := p-_pilot.position
	return MID+Vector2(d.x,d.z)*90./radius


func _draw() -> void:
	var hint := tr("MAP_CLOSE")
	var hint_width := _font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+26.
	draw_line(Vector2(100.-hint_width*.5,-14),Vector2(100.+hint_width*.5,-14),INK,24.)
	draw_circle(Vector2(100.-hint_width*.5,-14),12.,INK)
	draw_circle(Vector2(100.+hint_width*.5,-14),12.,INK)
	draw_string(_font,Vector2(0,-9),hint,HORIZONTAL_ALIGNMENT_CENTER,200.,14,PAPER)
	if _row<64:
		draw_circle(MID,92.,Color("95ad90"))
		draw_arc(MID,82.,0,TAU*_row/64.,48,PAPER,1.5,true)
	draw_arc(MID,93.,0,TAU,96,INK,6.,true)
	draw_arc(MID,92.,0,TAU,96,PAPER,2.,true)
	draw_string(_font,Vector2(91,19),tr("MAP_NORTH"),HORIZONTAL_ALIGNMENT_CENTER,18,13,INK)
	var places: Array[Vector3] = [Country.LIGHT,Country.PORT,Country.LOOM,Country.RIDGE,_paths.land.porch(),_paths.land.quay()]
	for village in _paths.hamlets: places.append(village)
	var passes: Dictionary[Vector3,String] = {}
	for i in Isles.CENTRES.size():
		var p := _paths.ground(Isles.CENTRES[i])
		passes[p] = Isles.NAMES[i]
		places.append(p)
	for spec: Dictionary in Country.FOLDS:
		var p := _paths.ground(spec.at)
		passes[p] = spec.key
		places.append(p)
	for place in places:
		var at := _spot(place)
		var uv := Vector2i(Vector2(place.x,place.z)/5.+Vector2(80,80))
		if at.distance_to(MID)<83. and _visited.get_pixelv(uv).r>.32:
			var village := _paths.hamlets.find(place)
			if (village>=0 or passes.has(place)) and at.distance_to(MID)<57. and radius<195.:
				var label := tr("TITLE_"+(str(Paths.Villages.PLACES[village].key) if village>=0 else passes[place]))
				var pad := _font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
				var left := clampf(at.x-pad*.5,28.,172.-pad)
				draw_string(_font,Vector2(left+1,at.y-8),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)
				draw_string(_font,Vector2(left,at.y-9),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
			if place.z>400.:
				draw_circle(at,5.,PAPER)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-4,2),at+Vector2(0,-4),at+Vector2(4,2)]),INK)
				continue
			draw_rect(Rect2(at-Vector2(3,2),Vector2(6,5)),PAPER)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-5,-1),at+Vector2(0,-6),at+Vector2(5,-1)]),Color("9b452e"))
	if surprises:
		for i in surprises.Keys.size():
			var key: String = surprises.Keys[i]
			if not surprises.found.has(key): continue
			var at := _spot(surprises.homes[i].global_position)
			if at.distance_to(MID)>=83.: continue
			draw_circle(at,5.,INK)
			draw_arc(at,3.,.0,TAU,16,PAPER,1.5,true)
			if at.distance_to(MID)<54. and radius<115.:
				var label := tr("TITLE_"+key)
				var width := _font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
				draw_string(_font,Vector2(clampf(at.x-width*.5,26.,174.-width),at.y+18.),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
	for root in roots:
		var at := _spot(Vector3(root.x,root.y,root.z))
		if at.distance_to(MID)<84.:
			draw_circle(at,2.4,INK)
			draw_circle(at,1.7,preload("res://prototypes/01_riverbank/integrated/butterfly_path.gd").PALETTE[int(root.w)])
	for flow in _wind.currents:
		if flow.anchored and not flow.releasing:
			var at := _spot(flow.center)
			if at.distance_to(MID)<86.:
				draw_arc(at,4.,.2,5.7,16,INK,2.,true)
				draw_circle(at,2.,Color("fffce2"))
	if destination.is_finite():
		var offset := _spot(destination)-MID
		var at := MID+offset.limit_length(76.)
		var gold := Color("ffcb62")
		if offset.length()>18.:
			draw_dashed_line(MID+offset.normalized()*13.,at,INK,2.,4.)
		draw_circle(at,7.,INK)
		draw_circle(at,4.5,gold)
		draw_arc(at,10.,0.,TAU,24,PAPER,1.5,true)
		var metres := roundi(destination.distance_to(_pilot.position))
		draw_line(Vector2(72,182),Vector2(128,182),INK,22.)
		draw_circle(Vector2(72,182),11.,INK)
		draw_circle(Vector2(128,182),11.,INK)
		draw_string(_font,Vector2(2,187),tr("THREAD_DISTANCE")%metres,HORIZONTAL_ALIGNMENT_CENTER,196,14,PAPER)
	if home.is_finite():
		var hut := MID+(_spot(home)-MID).limit_length(86.)
		draw_circle(hut,9.,INK)
		draw_rect(Rect2(hut+Vector2(-4,-1),Vector2(8,6)),PAPER)
		draw_colored_polygon(PackedVector2Array([hut+Vector2(-7,0),hut+Vector2(0,-6),hut+Vector2(7,0)]),Color("ff9a61"))
	var forward := -_pilot.camera.global_basis.z
	var f := Vector2(forward.x,forward.z).normalized()
	if f.is_zero_approx(): f = Vector2.UP
	var side := f.orthogonal()
	draw_circle(MID,7.,INK)
	draw_colored_polygon(PackedVector2Array([MID+f*14.,MID-f*6.+side*5.,MID-f*3.,MID-f*6.-side*5.]),Color("fff6cf"))
