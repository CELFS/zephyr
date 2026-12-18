extends RefCounted

const Art := preload("herb_art.gd")
const Pen := preload("wind_stitches.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
const Paths := preload("footpaths.gd")
const Path := preload("res://systems/interaction/carry_path.gd")
const LIMIT := 80
const STRANDS := 8

class Wisp:
	var p: Vector3
	var start: Vector3
	var trail := PackedVector3Array()
	var mix: Vector4
	var velocity: Vector3
	var age := .0
	var path: Pen.Stroke
	var cursor := .0
	var spin := 1.

var wisps: Array[Wisp] = []
var _motes: MultiMesh
var _garlands: MultiMesh
var _pen: Pen
var _field: Wind
var _paths: Paths
var _used := 0
var _serial := 0
var _time := .0


func setup(parent: Node3D,pen: Pen,field: Wind,paths: Paths) -> void:
	_pen = pen
	_field = field
	_paths = paths
	_motes = Art.batch(parent,Art.mote(),LIMIT*STRANDS+128)
	_garlands = Art.batch(parent,Art.posy(),Pen.LIMIT*10)


func reset() -> void:
	wisps.clear()
	_motes.visible_instance_count = 0
	_garlands.visible_instance_count = 0
	_serial = 0
	_time = .0


func emit(p: Vector3,mix: Vector4,axis: Vector3,line: Pen.Stroke = null) -> void:
	if mix.length_squared()<.0001: return
	if wisps.size()>=LIMIT: wisps.pop_front()
	var w := Wisp.new()
	w.p = p
	w.start = p
	w.trail.append(p)
	w.velocity = axis
	w.mix = mix
	w.path = line
	w.spin = 1. if _serial%2 else -1.
	_serial += 1
	wisps.append(w)


func sample(p: Vector3,radius: float) -> Vector4:
	var result := Vector4.ZERO
	for w in wisps:
		var d := p.distance_squared_to(w.p)
		if d<radius*radius: result += w.mix*(1.-d/(radius*radius))
	return result/maxf(1.,Scent.amount(result))


func _move(w: Wisp,dt: float,check: bool) -> void:
	var gust := _field.disturbance(w.p)
	var axis := _field.sample_at(w.p)
	if w.path and (_pen.lines.has(w.path) and gust.length_squared()<6.25):
		var points := w.path.points
		var n := points.size()
		var j := mini(floori(w.cursor),n-2)
		var span := maxf(.08,points[j].distance_to(points[j+1]))
		w.cursor += dt*(2.4+.34*axis.length())/span
		if w.cursor>=n-1:
			w.path = null
		else:
			j = mini(floori(w.cursor),n-2)
			var guide := points[j].lerp(points[j+1],w.cursor-j)
			axis = (guide-w.p)*6.+Vector3.UP*.14
	else:
		w.path = null
		axis.y += .12+.18*sin(_time*1.17+w.p.z)
		axis += Vector3(-axis.z,0,axis.x)*(.19*w.spin*sin(_time*1.8))
	w.velocity = w.velocity.lerp(axis.limit_length(7.),1.-exp(-dt*5.6))
	var next := w.p+w.velocity*dt
	if check:
		var floor_p := _paths.ground(Vector2(next.x,next.z))
		next.y = maxf(next.y,floor_p.y+.14)
		if not w.path and next.distance_squared_to(w.trail[-1])>.0001:
			var query := PhysicsRayQueryParameters3D.create(w.trail[-1],next,Path.WORLD_MASK)
			if not _field.player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				w.age = 12.
				return
		w.trail.append(next)
		if w.trail.size()>STRANDS: w.trail.remove_at(0)
	w.p = next
	w.age += dt
	w.mix *= exp(-dt*(.13+.48*_field.climate.shower))


func _petal(p: Vector3,dir: Vector3,scale_m: float,tone: Color) -> void:
	if _used>=_motes.instance_count: return
	var frame := Basis(Quaternion(Vector3.FORWARD,dir.normalized() if dir.length_squared()>.00001 else Vector3.UP))
	_motes.set_instance_transform(_used,Transform3D(frame.scaled_local(Vector3.ONE*scale_m),p))
	_motes.set_instance_color(_used,tone)
	_used += 1


func advance(dt: float,check: bool,eye: Vector3) -> void:
	_time += dt
	_used = 0
	for j in range(wisps.size()-1,-1,-1):
		var w := wisps[j]
		_move(w,dt,check)
		if w.age>11. or w.mix.length_squared()<.00032 or w.p.distance_squared_to(eye)>2500.:
			wisps.remove_at(j)
			continue
		if w.p.distance_squared_to(eye)>784.: continue
		var shade := Scent.tint(w.mix)
		var fade := smoothstep(.0,.18,w.age)*(1.-smoothstep(7.,11.,w.age))*minf(.92,4.*Scent.amount(w.mix))
		var tip := w.p
		for k in w.trail.size():
			var u := 1.-float(k)/STRANDS
			var phase := _time*1.8+w.spin*k*.76+w.start.z
			var end := w.trail[-1-k]+Vector3(.061*cos(phase),.068*sin(phase),.048*sin(phase*.6))
			_petal(tip.lerp(end,.5),end-tip,.046+.092*u,Color(shade,fade*u))
			tip = end
	var flowers := 0
	for line in _pen.lines:
		var weight := Scent.amount(line.perfume)
		if weight<.038 or not line.bounds.grow(26.).has_point(eye): continue
		var tint := Scent.tint(line.perfume)
		var n := line.points.size()
		if line.looped():
			var opening := Scent.opening(Scent.dominant(line.perfume),_field.climate.clock)
			var count := mini(10,n-1)
			for j in count:
				var index := floori(float(j)*(n-1)/count)
				var point := line.points[index]
				var sway := sin(_time*1.8+j)*.14
				var stem := (Vector3.UP+_field.sample_at(point).limit_length(2.)*.23+Vector3.RIGHT*sway).normalized()
				var turn := Basis(Quaternion(Vector3.UP,stem))*Basis(Vector3.UP,j*2.4)
				var size_m := minf(1.,sqrt(weight)*1.43)*(.46+.41*opening+.09*sway)
				_garlands.set_instance_transform(flowers,Transform3D(turn.scaled_local(Vector3.ONE*size_m),point))
				_garlands.set_instance_color(flowers,tint)
				flowers += 1
		for j in mini(10,n):
			var u := fposmod(_time*.16+j*.1,1.)*(n-1)
			var k := mini(n-2,floori(u))
			var p := line.points[k].lerp(line.points[k+1],u-k)
			var a := _time*2.+j*2.4
			var curl := Vector3(.16*cos(a),.21+.13*sin(a),.14*sin(a))
			_petal(p+curl,line.points[k+1]-p,.18,Color(tint,minf(.86,weight*2.)))
	_motes.visible_instance_count = _used
	_garlands.visible_instance_count = flowers
