extends Node3D

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const SITE := Vector3(2.06,1.07,5.99)
const SLOT := Vector3(0,.104,.261)
const ENAMEL := Color("245b56")
const RED := Color("cb4026")
const BRASS := Color("dba85e")
const CREAM := Color("fff3c4")
enum State { EMPTY, INSERT, FULL, READ, STORED }

signal delivered
signal read
signal handed
var state := State.EMPTY
var card := MeshInstance3D.new()
var _flag: MeshInstance3D
var _hatch: MeshInstance3D
var _start := Vector3.ZERO
var _clock := 0.
var by_hand := false


func _ready() -> void:
	position = SITE
	var post := Shapes.new()
	post.box(Vector3(0,-.83,0),Vector3(.147,1.16,.136),Color("724832"))
	post.box(Vector3(0,-.261,0),Vector3(.839,.081,.568),Color("936344"))
	for side: int in [-1,1]:
		post.rod(Vector3(0,-.57,0),Vector3(.32*side,-.293,0),.056,Color("784531"),.86,4)
	post.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))
	var case := Shapes.new()
	case.box(Vector3(0,-.208,0),Vector3(.73,.043,.48),ENAMEL)
	case.box(Vector3(0,-.063,.232),Vector3(.72,.277,.032),ENAMEL)
	case.box(Vector3(0,.166,.232),Vector3(.722,.068,.034),ENAMEL)
	case.box(Vector3(0,.1,.175),Vector3(.64,.078,.014),Color("1d201f"))
	case.box(Vector3(0,.135,.274),Vector3(.646,.017,.066),BRASS,Basis(Vector3.RIGHT,.22))
	for side: int in [-1,1]:
		case.box(Vector3(side*.346,0,0),Vector3(.048,.421,.481),ENAMEL)
		case.box(Vector3(side*.195,.236,0),Vector3(.442,.043,.59),RED,Basis(Vector3.BACK,-.29*side))
		case.box(Vector3(side*.329,.1,.229),Vector3(.065,.092,.036),ENAMEL)
		var corner := Vector3(side*.159,-.01,.258)
		case.rod(corner,Vector3(0,-.089,.258),.009,BRASS)
		case.rod(Vector3(side*.159,-.124,.258),corner,.008,CREAM)
		case.rod(Vector3(side*.159,-.124,.258),Vector3(0,-.124,.258),.008,CREAM)
		case.rod(corner,Vector3(0,-.01,.258),.008,CREAM)
	case.rod(Vector3(0,.302,-.3),Vector3(0,.302,.301),.031,RED.lightened(.2),1.,9)
	case.rod(Vector3(.36,.015,0),Vector3(.433,.015,0),.047,BRASS,1.,10)
	case.place(self)
	var flag := Shapes.new()
	flag.box(Vector3(0,.221,0),Vector3(.029,.492,.047),BRASS)
	flag.box(Vector3(0,.407,.085),Vector3(.037,.163,.194),RED)
	flag.box(Vector3(.006,.426,.166),Vector3(.044,.117,.042),CREAM)
	_flag = flag.place(self,Vector3(.41,.015,0))
	var door := Shapes.new()
	door.box(Vector3(0,.191,0),Vector3(.663,.388,.029),ENAMEL)
	door.rod(Vector3(0,.302,0),Vector3(0,.302,-.068),.026,BRASS,1.4,9)
	_hatch = door.place(self,Vector3(0,-.19,-.238))
	reset()


func reset() -> void:
	state = State.EMPTY
	by_hand = false
	_clock = 0.
	_flag.rotation.x = PI*.5
	_hatch.rotation.x = 0.
	card.hide()


func admit(point: Vector3) -> bool:
	var gap := to_local(point)-SLOT
	if state!=State.EMPTY or gap.z<-.15 or gap.length()>.87:
		return false
	state = State.INSERT
	_start = to_local(point)
	_clock = 0.
	card.position = position+_start
	card.rotation = Vector3.ZERO
	card.show()
	return true


func advance(delta: float) -> void:
	_clock += delta
	if state==State.INSERT:
		var approach := smoothstep(0.,.46,_clock)
		var feed := smoothstep(.46,1.12,_clock)
		card.position = position+_start.lerp(SLOT+Vector3.BACK*.211,approach)-Vector3.BACK*.52*feed
		card.rotation.z = .15*sin(PI*approach)
		_flag.rotation.x = PI*.5*(1.-feed)
		if feed>=1.:
			card.hide()
			state = State.FULL
			_clock = 0.
			delivered.emit()


func waiting() -> bool:
	return state==State.FULL and _clock>2.6


func hand_over(local: Vector3) -> void:
	by_hand = true
	state = State.READ
	card.position = local
	card.rotation = Vector3.ZERO
	card.show()
	handed.emit()


func collect(seconds: float) -> void:
	var opening := smoothstep(.0,.46,seconds)
	var take := smoothstep(.48,1.02,seconds)
	var shut := smoothstep(1.03,1.41,seconds)
	_hatch.rotation.x = -1.47*opening*(1.-shut)
	_flag.rotation.x = PI*.5*take
	if opening>=1. and state==State.FULL:
		card.show()
		card.position = position+Vector3(0,-.054,-.24-.246*take)
		if take>=1.:
			state = State.READ
			read.emit()


func shelve(seconds: float,hand: Vector3) -> void:
	var u := smoothstep(.0,1.08,seconds)
	card.position = hand.lerp(Vector3(1.85,1.167,1.713),u)+Vector3.UP*.32*sin(u*PI)
	card.rotation = Vector3(-.53*(1.-u),.07*u,0.)
	if u>=1.:
		state = State.STORED
