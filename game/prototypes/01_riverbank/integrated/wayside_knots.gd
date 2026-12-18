extends RefCounted

const Days := preload("days_out.gd")
const Shapes := preload("shapes.gd")
const Herb := preload("herb_art.gd")
const Verge := preload("verge_art.gd")
const GOLD := Color("ffce79")
const CREAM := Color("ffedbb")

class Breath:
	var a: Vector3
	var b: Vector3
	var hue: Color
	var life := .0

var days: Days
var cups: MultiMesh
var knots: MultiMesh
var flecks: MultiMesh
var stalks: MultiMesh
var flowers: MultiMesh
var _sites: Array[PackedVector3Array] = []
var _clouds: Array[Breath] = []
var _eye: Vector3
var _clock := .0
var _count := 0
var _dust := 0
var _refresh := .0


func _tie() -> Mesh:
	var s := Shapes.new()
	for side: int in [-1,1]:
		var last := Vector3.ZERO
		for j in range(1,13):
			var a := TAU*j/12.
			var next := Vector3(side*.068*(1.-cos(a)),.054*sin(a)+.039*(1.-cos(a)),.021*sin(a*2.))
			s.rod(last,next,.011,Color.WHITE if j%3 else CREAM,.97,5)
			last = next
		var p := Vector3(.042*side,-.105,.034)
		s.rod(Vector3.ZERO,p,.009,Color.WHITE,.79)
		s.rod(p,p+Vector3(.018*side,-.083,.019),.008,CREAM,.27)
		for j in 5:
			var root := p+Vector3.DOWN*(j*.014)
			s.rod(root,root+Vector3(.028*side,-.041,.015),.009,GOLD,.22,4)
	s.oval(Vector3.ZERO,Vector3(.032,.027,.029),GOLD,0,7)
	return s.finish()


func setup(root: Node3D,outings: Days) -> void:
	days = outings
	var cup := Shapes.new()
	var saucer := Vector3.UP*.013
	cup.rod(Vector3.ZERO,saucer,.091,CREAM,1.09,12)
	Days.Hearths.Art.Supper.cup(cup,saucer,Color.WHITE,.87)
	cups = Herb.batch(root,cup.finish(),days.hearths.rooms.size())
	knots = Herb.batch(root,_tie(),100)
	flecks = Herb.batch(root,Herb.mote(),160)
	stalks = Herb.batch(root,Verge.plume(),96)
	flowers = Herb.batch(root,Verge.daisy(),96)
	for seat in days.walks.seats:
		var row := PackedVector3Array()
		for j in 22:
			var side := -1. if j%2 else 1.
			var p := seat*Vector3(side*(1.11+.46*sin(j*1.9)+.038*j),0,.59+.52*cos(j*2.4))
			row.append(days.paths.ground(Vector2(p.x,p.z)))
		_sites.append(row)


func scatter(a: Vector3,b: Vector3,hue: Color) -> void:
	if _clouds.size()>=8: return
	var cloud := Breath.new()
	cloud.a = a
	cloud.b = b
	cloud.hue = hue
	_clouds.append(cloud)


func clear() -> void:
	for mesh: MultiMesh in [knots,flecks,stalks,flowers,cups]: mesh.visible_instance_count = 0
	_clouds.clear()
	_refresh = .0


func _bank() -> void:
	var n := 0
	var m := 0
	for i in _sites.size():
		var seat := days.walks.seats[i]
		if seat.origin.distance_squared_to(_eye)>784.: continue
		var air := days._wind.sample_at(seat.origin+Vector3.UP*.51)
		for j in _sites[i].size():
			var p := _sites[i][j]
			var sway := .079*sin(_clock*2.4+j*1.33)
			var bend := (Vector3.UP+air.slide(Vector3.UP)*.19+Vector3.RIGHT*sway).normalized()
			var frame := Basis(Quaternion(Vector3.UP,bend))*Basis(Vector3.UP,j*2.41)
			var size_m := .81+.23*cos(j*4.3+i)
			var light := .5+.5*sin(j*1.26+.67*_clock)
			var tint := Color("bcba92").lerp(CREAM,light).lerp(Color("a15c37"),days._season.z*.46)
			if j%3==1 and m<flowers.instance_count:
				flowers.set_instance_transform(m,Transform3D(frame.scaled_local(Vector3.ONE*size_m),p))
				flowers.set_instance_color(m,tint.lightened(.32))
				m += 1
			elif n<stalks.instance_count:
				stalks.set_instance_transform(n,Transform3D(frame.scaled_local(Vector3.ONE*size_m),p))
				stalks.set_instance_color(n,tint)
				n += 1
	stalks.visible_instance_count = n
	flowers.visible_instance_count = m


func begin(dt: float,eye: Vector3) -> void:
	_eye = eye
	_clock = days._wind.elapsed
	_count = 0
	_dust = 0
	_refresh -= dt
	if _refresh<=.0:
		_refresh = .074
		_bank()
	for i in range(_clouds.size()-1,-1,-1):
		var c := _clouds[i]
		c.life += dt*.43
		if c.life>=1.:
			_clouds.remove_at(i)
			continue
		var drift := days._wind.sample_at(c.a).limit_length(2.)*c.life*.45
		for j in 18:
			var u := float(j)/17.
			var phase := j*2.39+_clock*2.7
			var p := c.a.lerp(c.b,u)+drift+Vector3(sin(phase)*.094,.27*sin(u*PI)+.28*c.life+.09*cos(phase),cos(phase)*.086)
			var glint := sin(PI*c.life)*(.69+.27*sin(phase))
			var hue := c.hue.lerp(CREAM,.63)
			hue.a = glint
			var frame := Basis(Vector3.UP,phase)*Basis(Vector3.RIGHT,.81)
			flecks.set_instance_transform(_dust,Transform3D(frame.scaled_local(Vector3.ONE*.048*glint),p))
			flecks.set_instance_color(_dust,hue)
			_dust += 1


func knot(p: Vector3,tint: Color,air: float,base := Basis.IDENTITY) -> void:
	if p.distance_squared_to(_eye)>676.: return
	var spin := _clock*2.21 if air>=.0 else .13*sin(_clock*2.51)
	var size_m := .47 if air<-1. else 1.17
	var frame := base*Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,.21*sin(_clock*3.1))
	knots.set_instance_transform(_count,Transform3D(frame.scaled_local(Vector3.ONE*size_m),p))
	knots.set_instance_color(_count,tint.lightened(.21))
	_count += 1


func finish() -> void:
	var n := 0
	for r in days.hearths.rooms:
		if r.tea_for<0 or r.root.global_position.distance_squared_to(_eye)>256.: continue
		var p := r.root.to_global(Vector3(r.width-.48,.702,.812))
		cups.set_instance_transform(n,Transform3D(r.root.global_basis,p))
		cups.set_instance_color(n,days.people[r.tea_for].colour.lightened(.36))
		n += 1
		var warmth := 1.-smoothstep(.0,2.4,days._clock-r.poured)
		if warmth<=.0 or _eye.distance_squared_to(p)>36.: continue
		for j in 7:
			if _dust>=flecks.instance_count: break
			var u := fposmod(_clock*.51+float(j)/7.,1.)
			var offset := Vector3(.021*sin(_clock*2.6+u*7.),.126+u*.21,.016*cos(u*7.))
			var center := p+offset+days._wind.sample_at(p).limit_length(2.)*.09*u*u
			var stretch := Vector3(.013,.021,.048)
			flecks.set_instance_transform(_dust,Transform3D(Basis(Vector3.RIGHT,1.54).scaled_local(stretch),center))
			flecks.set_instance_color(_dust,Color(CREAM,warmth*.48*sin(u*PI)))
			_dust += 1
	cups.visible_instance_count = n
	knots.visible_instance_count = _count
	flecks.visible_instance_count = _dust
