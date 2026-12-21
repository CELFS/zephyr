extends Node3D

const Year := preload("res://systems/wind/almanac.gd")
const Trade := preload("river_trade.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Paths := preload("footpaths.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Art := preload("seed_islands.gd")
const Shape := preload("shapes.gd")
const CLUMPS := 4

class Bed:
	var position: Vector3
	var at: float
	var variety: int
	var seeds: int
	var loam: float
	var litter: float
	var growth: float
	var fruit: float
	var damp: float
	var years := 0
	var heir := -1
	var origin := -1
	var generation := 0
	var next_line := PackedInt32Array()
	var parent := -1
	var visited := false
	var buds := .0
	var chill := .0
	var tree := MeshInstance3D.new()
	var floor_cover := MeshInstance3D.new()
	var wet := false

var plots: Array[Bed] = []
var flock := preload("flyway.gd").new()
var _paths: Paths
var _field: Wind
var _note: Callable
var _trees: Array[Mesh] = []
var _floor: Array[Mesh] = []
var _touch := .0
var _leaves: Parts
var _first := 0
var _cargo := PackedInt32Array()
const TWIGS := 4


func setup(paths: Paths,field: Wind,note: Callable) -> void:
	_paths = paths
	_field = field
	_note = note
	for k in 3:
		_trees.append(Art.tree(k,false))
		_trees.append(Art.tree(k,true))
		_trees.append(Art.tree(k,false,true))
		_trees.append(Art.tree(k,false,false,true))
		_floor.append(Art.patch(false,k))
	_floor.append(Art.patch(true,0))
	_floor.append(Art.mushrooms())
	for i in paths.tracks.size():
		var track := paths.tracks[i]
		for j in CLUMPS:
			var b := Bed.new()
			b.at = track.get_baked_length()*(.083+.232*j+.026*sin(i+j*5.2))
			var mid := track.sample_baked(b.at)
			var side := (track.sample_baked(b.at+1.)-mid).cross(Vector3.UP).normalized()
			var p := mid+side*(1.61 if j%2 else -1.76)
			b.position = _soil(mid,p)
			if b.position.distance_squared_to(mid)>9.:
				b.at = track.get_closest_offset(b.position)
			b.wet = paths.land.water_distance(b.position)<5. or (i==7 and j<2)
			for node in [b.tree,b.floor_cover]:
				add_child(node)
				node.position = b.position
				node.rotation.y = i*3.1+j*2.4
				node.visibility_range_end = 85. if node==b.tree else 38.
			plots.append(b)
		if i>=5: _verge(i,track)
	add_child(flock)
	flock.setup(paths,field,note)


# Preserve each plot index when moving a tree off a path or beach.
func _soil(mid: Vector3,preferred: Vector3) -> Vector3:
	var axis := (preferred-mid).slide(Vector3.UP).normalized()
	for distance: float in [mid.distance_to(preferred),2.4,3.2,4.1,5.5,7.,9.,12.,16.,20.,25.,32.]:
		for angle: float in [.0,PI,-.52,.52,PI-.52,PI+.52,-1.05,1.05,PI-1.05,PI+1.05]:
			var q := mid+axis.rotated(Vector3.UP,angle)*distance
			var point := _paths.ground(Vector2(q.x,q.z))
			if _paths.land.tree_blocked(point,.8) or _paths.overlaps_trail(point,.45): continue
			if _paths.land.water_distance(point)<.6 or _paths.land.cultivated(point,.5): continue
			return point
	push_error("No soil beside lane at %s"%mid)
	return preferred


func _verge(route: int,track: Curve3D) -> void:
	var wood := Shape.new()
	var wet := route==6 or route==7
	for k in 14:
		var step := track.get_baked_length()*(.03+.065*k)
		var mid := track.sample_baked(step)
		var axis := (track.sample_baked(step+.7)-mid).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var edge := mid+side*(2.83+sin(k*1.71))*(1 if k%2 else -1)
		var base := _paths.ground(Vector2(edge.x,edge.z))
		if wet and k<6:
			for j in 13:
				var root := base+axis*(j-6)*.14+side*.36*sin(j*5.)
				var top := root+Vector3.UP*(.92+.26*sin(j))+.16*axis
				wood.rod(root-Vector3.UP*.3,top,.019,Color("979543"),.43,4)
				wood.rod(top,top+Vector3.UP*.21,.041,Color("9c552a"),.78)
				wood.triangle(root-side*.048,root+side*.048,top+side*.42,Color("95ab53"))
		elif k%3==0:
			var end := base+axis*1.96
			wood.rod(base,end,.26,Color("75523f"),.86,9)
			wood.rod(end,end+axis*.021,.185,Color("e3af6f"),1.,9)
			for j in 6:
				wood.clump(base+axis*j*.26+Vector3.UP*.185,Vector3(.26,.1,.23),Color("769340"),j)
		else:
			for j in 7:
				var tip := base+side*.64*sin(j)+axis*.67*cos(j)+Vector3.UP*(.31+.16*sin(k+j))
				wood.triangle(base,base.lerp(tip,.64)+axis*.12+Vector3.UP*.14,tip,Color("6d973f"))
				wood.triangle(base,tip,base.lerp(tip,.64)-axis*.12+Vector3.UP*.14,Color("93aa4b"))
	wood.place(self).visibility_range_end = 95.


# Append only after the riverbank has planted its original numbered branches.
func leaf_out(leaves: Parts) -> void:
	if _leaves: return
	_leaves = leaves
	_first = leaves.parts.size()
	var random := RandomNumberGenerator.new()
	random.seed = 2153
	for b in plots:
		for j in TWIGS:
			leaves.attach(self,Transform3D(Basis.IDENTITY,b.position),Color.WHITE,random)
	leaves.prepare(leaves.multimesh.mesh,_field.player)
	_flush(_field.climate.season)


func _flush(s: Vector4) -> void:
	if not _leaves: return
	for i in plots.size():
		var bed := plots[i]
		for j in TWIGS:
			var index := _first+i*TWIGS+j
			var leaf := _leaves.parts[index]
			var angle := leaf.phase+j*2.4
			var axis := Vector3.RIGHT.rotated(Vector3.UP,angle)
			leaf.attachment.origin = bed.position+(axis*.72+Vector3.UP*(1.15+.36*sin(angle)))*bed.tree.scale.x
			leaf.attachment.basis = Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.34)
			if leaf.state==Parts.State.ATTACHED: leaf.pose = leaf.attachment
			var tint := Color("abcd45").lerp(Color("57973a"),s.y)
			tint = tint.lerp(Color("f7a32c") if j%2 else Color("d84b23"),s.z).lerp(Color("bc8958"),s.w)
			leaf.color = tint
			_leaves.multimesh.set_instance_color(index,tint)


func reset() -> void:
	for j in plots.size():
		var b := plots[j]
		b.origin = j
		b.generation = 0
		b.parent = -1
		b.next_line.clear()
		b.years = j%3
		b.heir = -1
		b.variety = j%3
		b.growth = .23+.18*(j%5)
		b.litter = .2+.11*(j%4)
		b.loam = .46
		b.seeds = 2
		b.fruit = .55 if j%2==0 else .1
		b.visited = false
		b.damp = .57
		b.buds = .68 if j%3!=1 else .22
		b.chill = .0
		_paint(b,_field.climate.season)
	_flush(_field.climate.season)
	_cargo.clear()
	flock.reset()


func _paint(b: Bed,s: Vector4) -> void:
	var stage := 3 if b.chill>.72 else (2 if b.buds>.36 else int(b.fruit>.31))
	b.tree.mesh = _trees[b.variety*4+stage]
	b.tree.scale = Vector3.ONE*(.19+1.22*b.growth)
	var fungus := b.litter>.36 and b.damp>.33 and s.z>.23
	b.floor_cover.mesh = _floor[4 if fungus else 3 if b.wet else b.variety]
	b.floor_cover.scale = Vector3.ONE*(.39+.96*b.damp)*(1.-s.w*.82)
	b.floor_cover.position = b.position+Vector3(.32,.0,-.21)


func nearby(route: int,at: float) -> int:
	for j in CLUMPS:
		var index := route*CLUMPS+j
		if absf(plots[index].at-at)>=1.75: continue
		if _paths.tracks[route].sample_baked(at).distance_squared_to(plots[index].position)<9.: return index
	return -1


func interest(route: int,seed: int) -> float:
	if seed>=0: return .82
	for j in CLUMPS:
		if plots[route*CLUMPS+j].fruit>.31: return .51
	return -.47


# A seed keeps its parent even when the old shrub has since been replaced.
func packet(index: int) -> PackedInt32Array:
	var b := plots[index]
	return PackedInt32Array([index,b.variety,b.origin,b.generation+1])


func exchange(index: int,source: int,s: Vector4,line := PackedInt32Array()) -> bool:
	var b := plots[index]
	if source<0:
		if b.fruit<.31: return false
		b.fruit -= .31
	else:
		if source==index or b.seeds>=6: return false
		b.seeds += 1
		b.next_line = packet(source) if line.is_empty() else line.duplicate()
		b.heir = b.next_line[1]
		b.loam = minf(1.,b.loam+.08)
	_paint(b,s)
	return true


func fallen(part: Parts.Part,support: CollisionObject3D) -> void:
	if not part.matter or support!=_paths.land.terrain.get_parent(): return
	for b in plots:
		if b.position.distance_squared_to(part.pose.origin)>19.: continue
		if part.matter.kind==&"SEED":
			b.seeds = mini(6,b.seeds+1)
		else:
			b.litter = minf(1.,b.litter+.22)
		return


func brush_goods(trade: Trade,hour: float) -> void:
	for item in trade.goods:
		var p := item.piece
		if p.dormant or not p.matter or p.matter.kind not in [&"LINEN",&"SILK",&"PAPER",&"STRAW"]: continue
		var m := p.matter
		if m.burr.is_empty() and not p.current and p.state!=Parts.State.AIRBORNE: continue
		for i in plots.size():
			var b := plots[i]
			if b.position.distance_squared_to(p.pose.origin)>5.76: continue
			if m.burr.is_empty():
				if b.fruit<.48 or not exchange(i,-1,_field.climate.season): continue
				m.burr = packet(i)
				m.add(&"CLING",p.pose.origin,hour)
				if p.pose.origin.distance_squared_to(_field.player.position)<100.: _note.call("CLOTH_SEED")
			elif not p.current and p.state==Parts.State.RESTING and exchange(i,m.burr[0],_field.climate.season,m.burr):
				m.burr = PackedInt32Array()
				m.add(&"SOWN",p.pose.origin,hour)
				if p.pose.origin.distance_squared_to(_field.player.position)<100.: _note.call("SEED_UNFOLDS")
			break


func pass_time(hour: float) -> void:
	for b in plots:
		var s := _field.climate.growing_season(b.position,hour)
		if fposmod(hour,Year.YEAR)<3.:
			b.years += 1
			if b.years>=3 or b.growth<.12:
				b.litter = minf(1.,b.litter+b.growth*.68)
				b.growth = .05
				b.fruit = .0
				b.years = 0
		var soil := _field.climate.sample(b.position)
		b.damp = clampf(.19+soil.w*.57+s.x*.21-s.y*.13+(.27 if b.wet else .0),.06,1.)
		var snow := _field.climate.snow[_field.climate.slot(b.position)]
		b.chill = move_toward(b.chill,minf(1.,s.w+.28*snow),.19)
		var opening := s.x*smoothstep(.13,.51,b.growth)*(.49+.51*b.damp)*(1.-b.chill)
		b.buds = move_toward(b.buds,opening,.11+.082*b.damp)
		var mulch := minf(b.litter,.098*b.damp*(1.-s.w))
		b.litter = minf(1.,b.litter-mulch+s.z*.082*b.growth)
		b.loam = minf(1.,b.loam+mulch+.012)
		var sprout := b.growth<.44 and b.seeds>0 and s.x>.32
		if sprout:
			b.seeds -= 1
			if b.heir>=0:
				b.variety = b.heir
				if not b.next_line.is_empty():
					b.parent = b.next_line[0]
					b.origin = b.next_line[2]
					b.generation = b.next_line[3]
					b.next_line.clear()
					if b.position.distance_squared_to(_field.player.position)<100.: _note.call("FAMILY_TREE")
				b.heir = -1
			b.growth += .11
		var gain := minf(b.loam,.119*b.damp*(s.x+s.y))
		b.growth = clampf(b.growth+gain-.026*s.w-.012*s.z,.035,1.)
		b.loam -= gain*.54
		var yield_rate := b.growth*(s.y+s.z*.47)*b.damp*(1.-b.chill)
		b.fruit = clampf(b.fruit+yield_rate*(.22 if b.visited else .077)-s.w*.12,0.,1.)
		if b.fruit>.72 and s.z>.31:
			b.seeds = mini(6,b.seeds+1)
			b.fruit -= .26
			b.litter = minf(1.,b.litter+.15)
		if s.w>.7: b.visited = false
		_paint(b,s)
	var s := Year.weights(hour)
	_flush(s)
	var nest := plots[flock.nursery*CLUMPS]
	var food := .74*nest.fruit+.54*nest.damp+.092*nest.seeds
	var arrival := flock.pass_time(hour,food,plots[24].damp+plots[24].growth+plots[24].fruit,plots[28].damp+plots[28].growth+plots[28].fruit)
	if arrival>=0:
		if flock.cargo>=0: exchange(arrival,flock.cargo,s,_cargo)
		flock.cargo = arrival if exchange(arrival,-1,s) else -1
		_cargo = packet(arrival) if flock.cargo>=0 else PackedInt32Array()
		plots[arrival].loam = minf(1.,plots[arrival].loam+.16)
	if flock.eggs>0: nest.fruit = maxf(0.,nest.fruit-.021)


func advance(dt: float,hour: float) -> void:
	flock.advance(dt,hour)
	_touch -= dt
	if _touch>0.: return
	_touch = .38
	for flow in _field.currents:
		if not flow.breath.alive or flow.releasing: continue
		for b in plots:
			if b.position.distance_squared_to(flow.center)>9.: continue
			var air := flow.breath
			if air.water>.35 and b.damp<.73:
				air.water -= .16
				b.damp = minf(1.,b.damp+.21)
				var slot := _field.climate.slot(b.position)
				_field.climate.state[slot].w = minf(1.,_field.climate.state[slot].w+.09)
				_paint(b,_field.climate.season)
			if air.pollen>=0 and air.pollen!=b.variety and not b.visited and b.buds>.21:
				b.visited = true
				b.fruit = minf(1.,b.fruit+.22)
				air.pollen = -1
				_paint(b,_field.climate.season)
				if b.position.distance_squared_to(_field.player.position)<64.: _note.call("BERRY_WIND")
			elif air.pollen<0 and b.growth>.39 and b.buds>.32:
				air.pollen = b.variety
			break


func snapshot() -> Dictionary:
	var rows: Array = []
	for b in plots:
		rows.append([b.variety,b.seeds,b.loam,b.litter,b.growth,b.fruit,b.damp,b.visited,b.years,b.heir,b.origin,b.generation,b.next_line,b.parent,b.buds,b.chill])
	return {"cargo":_cargo,"beds":rows,"flight":flock.snapshot()}


func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	_cargo = data.get("cargo",PackedInt32Array())
	for j in mini(data.beds.size(),plots.size()):
		var row: Array = data.beds[j]
		var b := plots[j]
		b.variety = row[0]
		b.seeds = row[1]
		b.loam = row[2]
		b.litter = row[3]
		b.growth = row[4]
		b.fruit = row[5]
		b.damp = row[6]
		b.visited = row[7]
		if row.size()>9:
			b.years = row[8]
			b.heir = row[9]
		if row.size()>13:
			b.origin = row[10]
			b.generation = row[11]
			b.next_line = row[12]
			b.parent = row[13]
		b.buds = row[14] if row.size()>15 else _field.climate.season.x*b.growth
		b.chill = row[15] if row.size()>15 else _field.climate.season.w
		_paint(b,_field.climate.season)
	_flush(_field.climate.season)
	flock.restore(data.flight)
