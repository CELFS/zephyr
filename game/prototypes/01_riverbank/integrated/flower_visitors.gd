extends Node3D

const Shapes := preload("shapes.gd")
const Garden := preload("pear_garden.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const EDGE := Color("352e32")
const LIGHT := Color("fff3cb")
const COLORS := [Color("ff963c"),Color("70bcda"),Color("ffd75b")]

class Visitor:
	var body := Node3D.new()
	var wings: Array[MeshInstance3D] = []
	var home: Parts.Part
	var target := -1
	var rest := 0.
	var loaded := false
	var next := 0.

var _visitors: Array[Visitor] = []
var _garden: Garden


func setup(garden: Garden,flowers: Parts) -> void:
	_garden = garden
	for i in flowers.parts.size()*2:
		var insect := Visitor.new()
		insect.home = flowers.parts[i%flowers.parts.size()]
		add_child(insect.body)
		var thorax := Shapes.new()
		thorax.rod(Vector3.BACK*.034,Vector3.FORWARD*.037,.007,EDGE,.61,5)
		for side: int in [-1,1]:
			var tips := Vector3(.026*side,.026,-.064)
			thorax.rod(Vector3.FORWARD*.034,tips,.0016,EDGE)
			var wing := Shapes.new()
			var color: Color = COLORS[i%3]
			for j in 8:
				var start := Vector3(0,.0,-.024+j*.006)
				var end := Vector3(side*(.077+.027*cos(j*.61)),0,-.084+j*.019)
				var other := Vector3(side*(.077+.027*cos((j+1)*.61)),0,-.065+j*.019)
				wing.triangle(start,end,other,color.darkened(.064*(j%3)))
				wing.rod(end,other,.004,EDGE,1.,4)
				wing.rod(start,end,.0017,EDGE,.38,3)
				wing.oval(end*.82,Vector3(.006,.002,.005),LIGHT,0,5)
			insect.wings.append(wing.place(insect.body))
		thorax.place(insect.body)
		_visitors.append(insect)
	reset()


func reset() -> void:
	for bug in _visitors:
		bug.body.hide()
		bug.target = -1
		bug.rest = 0.
		bug.next = 0.
		bug.loaded = false


func _choose(bug: Visitor) -> void:
	var best := 10.*10.
	for i in _garden._roots.size():
		var distance := bug.body.position.distance_squared_to(_garden._roots[i])
		if distance<best and _garden._trees[i].get_child(0).visible:
			best = distance
			bug.target = i


func advance(delta: float) -> void:
	var wind := _garden.home.system.field
	var eye := wind.player.global_position
	for i in _visitors.size():
		var bug := _visitors[i]
		var flower := bug.home.pose.origin+Vector3.UP*.176
		if _garden.home.village.sky.night>.28 or flower.distance_squared_to(eye)>32.*32.:
			bug.body.hide()
			continue
		var t := wind.elapsed+i*2.4
		if not bug.body.visible:
			bug.body.position = flower+Vector3(.6*sin(t),.76,.41*cos(t))
			bug.body.show()
			bug.loaded = false
			bug.target = -1
		bug.next -= delta
		bug.rest = maxf(0.,bug.rest-delta)
		if bug.loaded and bug.target<0 and bug.next<=0.:
			_choose(bug)
			bug.next = 1.3
		var goal := flower
		if bug.target>=0:
			var tree := _garden._trees[bug.target]
			if tree.get_child(0).visible:
				goal = tree.to_global(Vector3(.68,1.62,0))
			else:
				bug.target = -1
		var flight := goal-bug.body.position
		var air := wind.sample_at(bug.body.position,false)
		if air.length_squared()>3.:
			bug.rest = 0.
		var sway := Vector3(.52*sin(t*2.8),.38+.31*sin(t*3.7),.47*cos(t*2.34))
		var arc := sway*smoothstep(.0,.92,flight.length())
		if bug.loaded and bug.target<0:
			arc += sway
		var next := bug.body.position.move_toward(goal+arc,delta*(1.65+.23*cos(t)))
		if bug.rest>0.:
			next = bug.body.position
		elif flight.length()<.11 and air.length_squared()<.66:
			if bug.target>=0:
				_garden.receive_pollen(bug.target)
				bug.target = -1
				bug.loaded = false
				bug.rest = 1.4
			elif not bug.loaded:
				bug.loaded = true
				bug.rest = .73
		next += air.limit_length(4.)*delta*.72
		var direction := next-bug.body.position
		if direction.length_squared()>.00001:
			bug.body.rotation.y = lerp_angle(bug.body.rotation.y,atan2(-direction.x,-direction.z),delta*9.)
		bug.body.position = next
		var beat := .96+.15*sin(t*5.) if bug.rest>0. else .43+.79*sin(t*28.)
		bug.wings[0].rotation.z = -beat
		bug.wings[1].rotation.z = beat
