extends Node3D

const Paths := preload("footpaths.gd")
const Trade := preload("river_trade.gd")
const Art := preload("garden_craft.gd")
const Shapes := preload("shapes.gd")
const Craft := preload("river_craft.gd")
const Stitches := preload("wind_stitches.gd")
const Surfaces := preload("surfaces.gd")

class Porch:
	var center: Vector3
	var at: float
	var seat: Vector3
	var along: Vector3
	var sheet: MeshInstance3D
	var fabric := ShaderMaterial.new()
	var cloth := PackedByteArray()
	var date := -1.
	var company: Dictionary[int,int] = {}
	var last_day := -1
	var care := 0
	var additions: Array[MeshInstance3D] = []
	var packet := PackedInt32Array()
	var donor := -1
	var parcel: MeshInstance3D

var stalls: Array[Porch] = []
var _trade: Trade
var _stitches: Stitches
var _note: Callable
var _delay := .0


func setup(paths: Paths,trade: Trade,stitches: Stitches,note: Callable) -> void:
	_trade = trade
	_stitches = stitches
	_note = note
	for i in paths.tracks.size():
		var track := paths.tracks[i]
		var site := Porch.new()
		stalls.append(site)
		site.at = minf(8.6,track.get_baked_length()*.14)
		var p := track.sample_baked(site.at)
		var along := (track.sample_baked(site.at+1.)-p).slide(Vector3.UP).normalized()
		var side := along.cross(Vector3.UP)
		var edge := p+side*2.54
		site.along = along
		var seat := p+side*1.57
		site.seat = paths.ground(Vector2(seat.x,seat.z))
		site.center = paths.ground(Vector2(edge.x,edge.z))
		var root := Node3D.new()
		add_child(root)
		root.transform = Transform3D(Basis(-along,Vector3.UP,-side),site.center)
		_build(root,i,site)
	for j in paths.passes.size():
		if j!=paths.footbridge: _lay_by(paths,paths.passes[j].lane,j)


func _build(root: Node3D,index: int,site: Porch) -> void:
	var wood := Shapes.new()
	var trim := Shapes.new()
	var dye: Color = Art.TONES[index%Art.TONES.size()]
	for side: int in [-1,1]:
		var foot := Vector3(side*1.38,0,0)
		wood.rod(foot-Vector3.UP*.67,foot+Vector3.UP*2.83,.07,Art.OAK,.83,7)
		wood.box(foot+Vector3.UP*.33,Vector3(.23,1.29,.77),Art.OAK)
		trim.rod(foot+Vector3.UP*2.49,foot+Vector3.UP*2.65,.083,dye)
	wood.rod(Vector3(-1.68,2.41,0),Vector3(1.68,2.41,0),.059,Art.REED)
	for k in 5:
		wood.box(Vector3(0,.81,(k-2)*.161),Vector3(3.12,.083,.153),Art.REED)
	for k in 8:
		var x := (k-4)*.411
		var a := Vector3(x,2.71,-.52)
		var b := Vector3(x,2.51,.68)
		var shift := Vector3.RIGHT*.411
		var tint := dye if k%2 else Art.LINEN
		trim.quad(a,a+shift,b+shift,b,tint)
		trim.triangle(b,b+shift,b+shift*.5-Vector3.UP*.19,tint)
	Craft.basket(trim,Vector3(-1.03,.86,.04),.206)
	var fruit := Shapes.new()
	for k in 9:
		fruit.oval(Vector3(.099*cos(k*2.4),.031*sin(k),.099*sin(k*2.4)),Vector3(.059,.064,.061),Art.TONES[k%3],.0,6)
	site.parcel = fruit.place(root,Vector3(-1.03,1.04,.04))
	site.parcel.visibility_range_end = 39.
	for j in 4:
		var p := Vector3(.71+.16*j,.85,.19*cos(j*2.))
		trim.rod(p,p+Vector3.UP*.26,.059,Art.OAK)
		trim.rod(p+Vector3.UP*.041,p+Vector3.UP*.21,.081,Art.TONES[(j+index)%6],1.,8)
	wood.support(root,Surfaces.paint(Surfaces.Kind.TIMBER))
	trim.place(root).visibility_range_end = 89.
	site.sheet = _trade._porch._story._home._cloth(root,Vector3(0,1.78,0),Vector2(1.87,1.14))
	site.fabric.shader = preload("loom_linen.gdshader")
	site.fabric.set_shader_parameter("fibres",preload("grain.tres"))
	site.fabric.set_shader_parameter("phase",index*2.4)
	site.sheet.material_override = site.fabric
	site.sheet.visibility_range_end = 80.
	site.sheet.hide()
	for stage in 3:
		var work := Shapes.new()
		for k in 5:
			var p := Vector3(-1.24+k*.59,.07,-.72)
			if stage==0:
				work.rod(p-Vector3.UP*.32,p+Vector3.UP*.22,.168,Art.CLAY,1.26,8)
				for j in 6:
					var stem := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
					work.triangle(p,p+stem*.22+Vector3.UP*.57,p+stem.cross(Vector3.UP)*.11+Vector3.UP*.21,Art.LEAF)
			elif stage==1:
				var bud := p+Vector3.UP*(.72+.14*sin(k))
				work.rod(p+Vector3.UP*.17,bud,.017,Art.LEAF)
				for j in 6:
					work.oval(bud+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)*.066,Vector3(.084,.062,.07),dye,.0,5)
			else:
				var drop := Vector3(p.x,2.42,.68)
				work.rod(drop,drop-Vector3.UP*.28,.011,Art.REED)
				work.oval(drop-Vector3.UP*.37,Vector3(.116,.155,.116),Art.LINEN if k%2 else dye,0,7)
				work.rod(drop-Vector3.UP*.52,drop-Vector3.UP*.68,.021,dye,1.6)
		var node := work.place(root)
		node.visibility_range_end = 48.
		site.additions.append(node)


# A verge on one lane may be the middle of another at a junction.
func _clear_verge(paths: Paths,edge: Vector3,along: Vector3,span: float) -> bool:
	for offset: float in [-span,-span*.5,.0,span*.5,span]:
		var q := edge+along*offset
		var uv := Vector2i((Vector2(q.x,q.z)+Paths.EXTENT*.5)*Paths.SCALE)
		if not Rect2i(Vector2i.ZERO,paths.mask.get_size()).has_point(uv): return false
		if paths.mask.get_pixelv(uv).r>.09: return false
	return true


func _lay_by(paths: Paths,lane: Curve3D,j: int) -> void:
	var detail := Shapes.new()
	var length := lane.get_baked_length()
	var count := ceili(length/8.)
	for k in count:
		var d := length*(k+.5)/count
		var mid := lane.sample_baked(d)
		var along := (lane.sample_baked(d+.5)-mid).slide(Vector3.UP).normalized()
		var side := along.cross(Vector3.UP)
		var span := 1.25 if k==floori(count*.5) else .71
		var margin := side*(1.78+.26*sin(k))*(1. if k%3 else -1.)
		var edge := mid+margin
		if not _clear_verge(paths,edge,along,span):
			edge = mid-margin
			if not _clear_verge(paths,edge,along,span): continue
		var p := paths.ground(Vector2(edge.x,edge.z))
		if k==floori(count*.5):
			var face := Basis(along,Vector3.UP,side)
			for sign_x: int in [-1,1]:
				var leg := p+along*.86*sign_x
				detail.rod(leg-Vector3.UP*.58,leg+Vector3.UP*.47,.14,Art.OAK)
				detail.rod(leg+side*.28-Vector3.UP*.53,leg+side*.28+Vector3.UP*1.07,.054,Art.OAK)
			detail.box(p+Vector3.UP*.48,Vector3(2.44,.134,.62),Art.REED,face)
			detail.box(p+side*.28+Vector3.UP*.92,Vector3(2.28,.22,.067),Art.TONES[j%Art.TONES.size()],face)
			Craft.basket(detail,p+along*.66+Vector3.UP*.55,.16)
		elif k%4==0:
			detail.rod(p-Vector3.UP*.41,p+Vector3.UP*1.53,.072,Art.OAK)
			detail.box(p+Vector3.UP*1.34,Vector3(.97,.19,.077),Art.REED,Basis(along,Vector3.UP,side))
		else:
			for n in 7:
				var root := p+along*.22*(n-3)
				var top := root+Vector3.UP*(.36+.19*sin(n*2.4))+.11*side
				detail.rod(root-Vector3.UP*.16,top,.014,Art.LEAF,.78,4)
				detail.oval(top,Vector3(.068,.049,.063),Art.TONES[(j+k)%6],0,5)
	detail.place(self).visibility_range_end = 83.


func _show(site: Porch) -> void:
	site.parcel.visible = not site.packet.is_empty()
	site.sheet.visible = not site.cloth.is_empty()
	if site.sheet.visible:
		var image := Image.create_from_data(160,96,false,Image.FORMAT_RGB8,site.cloth)
		image.generate_mipmaps()
		site.fabric.set_shader_parameter("print_map",ImageTexture.create_from_image(image))
	else:
		site.fabric.set_shader_parameter("print_map",null)
	for j in site.additions.size(): site.additions[j].visible = site.care>=1+j*2


func reset() -> void:
	for site in stalls:
		site.cloth = PackedByteArray()
		site.date = -1.
		site.company.clear()
		site.care = 0
		site.last_day = -1
		site.packet = PackedInt32Array()
		site.donor = -1
		_show(site)


# Cloth made locally has lower priority than a pattern brought by a traveller.
func _sampler(site: Porch,id: int) -> PackedByteArray:
	var cloth := Image.create(160,96,false,Image.FORMAT_RGB8)
	var base: Color = Art.TONES[id%6]
	cloth.fill(Art.INK.lerp(base,.26))
	var petals := 3+id%5
	var step := 0
	for guest in site.company:
		var ink: Color = Art.TONES[guest%6]
		var center := Vector2(80,48) if step==0 else Vector2(31 if step%2 else 129,48)
		for i in 144:
			var angle := TAU*i/144.
			var radius := (23. if step==0 else 13.)*(1.+.36*cos(petals*angle))
			var p := Vector2i(center+Vector2.from_angle(angle)*radius)
			cloth.fill_rect(Rect2i(p-Vector2i.ONE,Vector2i(3,3)),ink if i%9 else Art.LINEN)
		step += 1
		if step>=3: break
	for k in 23:
		var y := 6+k%2*3
		for row in [y,93-y]: cloth.fill_rect(Rect2i(3+7*k,row,4,2),Art.LINEN)
	return cloth.get_data()


func visit(site: Porch,id: int,hour: float,pattern: PackedByteArray,date: float) -> void:
	var day := floori(hour/24.)
	if site.company.get(id,-1)!=day:
		site.company[id] = day
		site.last_day = day
		site.care = mini(7,site.care+1)
		for j in site.additions.size(): site.additions[j].visible = site.care>=1+j*2
		if site.date<0. and date<0. and site.company.size()<=3 and pattern.is_empty():
			site.cloth = _sampler(site,id)
			site.date = -.9+.13*site.company.size()
			_show(site)
	if date>site.date and not pattern.is_empty():
		site.cloth = pattern
		site.date = date
		_show(site)


func pass_time(hour: float) -> void:
	for site in stalls:
		if site.care>0 and floori(hour/24.)>site.last_day+1 and fposmod(hour,24.)<3.:
			site.care -= 1
			for j in site.additions.size(): site.additions[j].visible = site.care>=1+j*2


func advance(dt: float,hour: float) -> void:
	_delay -= dt
	if _delay>0.: return
	_delay = .34
	for site in stalls:
		var p := site.center+Vector3.UP*1.38
		var eye := p.distance_squared_to(_trade._wind.player.position)
		if eye<8100.:
			var v := _trade._wind.sample_at(p)
			site.fabric.set_shader_parameter("gust",clampf(v.dot(site.sheet.global_basis.y),-2.,2.))
		var line := _stitches.nearest(p,4.4)
		if line and line.born>site.date:
			site.date = line.born
			site.cloth = line.print_data
			_show(site)
			if eye<100.: _note.call("DYER_LINE")
		for item in _trade.goods:
			if not item.inset or item.piece.dormant or item.piece.pose.origin.distance_squared_to(p)>4.: continue
			if item.design.is_empty() and not site.cloth.is_empty():
				_trade.print_on(item,site.cloth,hour)
			elif not item.design.is_empty() and site.cloth!=item.design and item.since>site.date and not item.piece.current:
				site.cloth = item.design
				site.date = hour
				_show(site)
				if eye<100.: _note.call("DYER_LINE")


# Many kites and stalls can share one design. Store each source image just once.
func remember(data: PackedByteArray,album: Array[PackedByteArray]) -> int:
	if data.is_empty(): return -1
	var id := album.find(data)
	if id>=0: return id
	album.append(data)
	return album.size()-1


func picture(id: int,album: Array) -> PackedByteArray:
	return album[id] if id>=0 and id<album.size() else PackedByteArray()


func snapshot(album: Array[PackedByteArray]) -> Array:
	var rows: Array = []
	for s in stalls: rows.append([remember(s.cloth,album),s.date,s.company,s.care,s.last_day,s.packet,s.donor])
	return rows


func restore(rows: Array,album: Array) -> void:
	for i in mini(rows.size(),stalls.size()):
		var s := stalls[i]
		s.cloth = picture(rows[i][0],album)
		s.date = rows[i][1]
		s.company.assign(rows[i][2])
		s.care = rows[i][3]
		s.last_day = rows[i][4]
		if rows[i].size()>6:
			s.packet = rows[i][5]
			s.donor = rows[i][6]
		_show(s)
