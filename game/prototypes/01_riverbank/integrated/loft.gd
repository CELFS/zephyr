extends Node3D

const Trade := preload("river_trade.gd")
const Art := preload("garden_craft.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
signal delivered(sender: int,recipient: int,item: Trade.Belonging)

class Crossing:
	var bird: Node3D
	var item: Trade.Belonging
	var sender: int
	var recipient: int
	var start: Vector3
	var end: Vector3
	var departure: float
	var duration: float
	var drift := Vector3.ZERO
	var last := Vector3.ZERO
	var lifting := 0.

var flights: Array[Crossing] = []
var _trade: Trade


func setup(trade: Trade,count: int) -> void:
	_trade = trade
	for i in count:
		var flight := Crossing.new()
		flight.bird = Art.bird(self,Art.TONES[i%Art.TONES.size()])
		flight.sender = i
		flights.append(flight)


func reset() -> void:
	for f in flights:
		f.bird.hide()
		f.lifting = 0.
		f.item = null


func available(point: Vector3,except: Trade.Belonging) -> bool:
	for flight in flights:
		if flight.item and flight.item!=except and point.distance_squared_to(flight.end)<.112:
			return false
	for other in _trade.goods:
		if other!=except and not other.piece.dormant and other.piece.pose.origin.distance_squared_to(point)<.112:
			return false
	return true


func launch(sender: int,to: int,item: Trade.Belonging,destination: Vector3,hour: float) -> void:
	var f := flights[sender]
	f.item = item
	f.recipient = to
	f.start = item.piece.pose.origin
	item.piece.matter.add(&"BIRD",f.start,hour)
	f.end = destination
	f.departure = hour
	f.drift = Vector3.ZERO
	var seconds := _trade._porch._story._home.village.sky.day_seconds/24.
	f.duration = (4.+destination.distance_to(f.start)/8.6)/seconds
	f.last = f.start
	_attach(f)


func _attach(f: Crossing) -> void:
	var p := f.item.piece
	f.lifting = 0.
	p.carrier = f.bird
	p.attachment = Transform3D(Basis.IDENTITY,Vector3.DOWN*.158)
	p.state = Parts.State.ATTACHED
	p.placed = false
	p.velocity = Vector3.ZERO
	f.bird.position = f.last+Vector3.UP*.158
	f.bird.scale = Vector3.ONE
	f.bird.show()


func _finish(f: Crossing,away: bool) -> void:
	f.item = null
	f.lifting = .0 if away else 1.86
	if away:
		f.bird.hide()


func _leave(f: Crossing,dt: float) -> void:
	f.lifting = maxf(0.,f.lifting-dt)
	f.bird.position += (Vector3.UP*3.6-f.bird.basis.z*2.3)*dt
	f.bird.scale = Vector3.ONE*maxf(.01,smoothstep(.0,.84,f.lifting))
	for side in 2:
		var wing := f.bird.get_child(side) as MeshInstance3D
		wing.rotation.z = .91*sin(f.lifting*18.)*(1. if side else -1.)
	if f.lifting<=0.:
		f.bird.hide()


func advance(dt: float,hour: float,away: bool) -> void:
	var wind := _trade._wind
	for f in flights:
		if not f.item:
			if f.lifting>0.:
				_leave(f,dt)
			continue
		var p := f.item.piece
		if p.current or p.state!=Parts.State.ATTACHED or p.carrier!=f.bird:
			if not away and p.pose.origin.distance_squared_to(wind.player.position)<100.:
				_trade._porch._story.remember("CROSSWIND")
			_finish(f,away)
			continue
		var u := clampf((hour-f.departure)/f.duration,0.,1.)
		var span := f.start.distance_to(f.end)
		var rise := clampf(span*.22,5.,67.)
		var lane := smoothstep(.056,.944,u)
		var point := f.start.lerp(f.end,lane)
		point.y += rise*pow(maxf(0.,sin(PI*u)),.82)
		var t := wind.elapsed+f.sender*1.7
		if not away:
			var air := wind.disturbance(f.bird.position)
			f.drift = (f.drift+air*dt*1.37).limit_length(3.6)*exp(-dt*.46)
			point += (f.drift+Vector3(.37*sin(t*1.27),.08*sin(t*9.),.29*cos(t)))*sin(PI*u)
		var d := point-f.last
		if d.length_squared()>.000001:
			f.bird.rotation.y = atan2(-d.x,-d.z)
			f.bird.rotation.x = clampf(d.normalized().y*.42,-.37,.37)
		f.bird.position = point+Vector3.UP*.158
		f.last = point
		p.pose = f.bird.global_transform*p.attachment
		if not away:
			var flap := .15+.86*sin(t*16.)*(1.-.81*smoothstep(.37,.79,sin(t*1.34)))
			for side in 2:
				var wing := f.bird.get_child(side) as MeshInstance3D
				wing.rotation.z = flap*(1. if side else -1.)
		if u>=1.:
			p.pose = Transform3D(Basis(Vector3.UP,p.phase),f.end)
			p.state = Parts.State.RESTING
			p.placed = true
			p.age = 0.
			f.item.since = hour
			p.matter.add(&"ARRIVE",f.end,hour,Trade.CHILD+1+f.recipient if f.recipient<flights.size()-_trade._stalls.size() else -1)
			delivered.emit(f.sender,f.recipient,f.item)
			_finish(f,away)


func snapshot() -> Array:
	var rows: Array = []
	for f in flights:
		if f.item and f.item.piece.state==Parts.State.ATTACHED and f.item.piece.carrier==f.bird:
			rows.append([f.sender,f.recipient,f.item.batch.name,f.item.index,f.start,f.end,f.departure,f.duration,f.last,f.drift])
	return rows


func restore(rows: Array) -> void:
	for row: Array in rows:
		for item in _trade.goods:
			if item.batch.name!=row[2] or item.index!=row[3]:
				continue
			var f := flights[row[0]]
			f.item = item
			f.recipient = row[1]
			f.start = row[4]
			f.end = row[5]
			f.departure = row[6]
			f.duration = row[7]
			f.last = row[8]
			f.drift = row[9]
			_attach(f)
			break
