extends RefCounted

const Shapes := preload("shapes.gd")
const Parts := preload("../lightweight_objects/drifting_parts.gd")
const Resident := preload("resident.gd")
const Visit := preload("boat_visit.gd")
const Daylight := preload("daylight.gd")
const PAPER := Color("fff0bf")
const RUST := Color("b4452b")
const INK := Color("375a59")
const DESK := Vector3(1.21,1.094,.91)
const ROUTE := [Vector3(.09,.025,.19), Vector3(.03,.025,1.62), Vector3(1.55,.025,1.81)]
enum Stage { EMPTY, WALK, PICK, BACK, WRITE, READY, HOME }
signal writing
signal posted
signal on_porch
signal on_table
signal on_sill
var stage := Stage.EMPTY
var _index := 0
var _timer := 0.
var set_down := false
var _actor: Resident
var _card: Parts
var _clock: Daylight
var _visit: Visit
var _flower: Node3D
var _desk: Node3D
var _pen: MeshInstance3D
var _hand: MeshInstance3D
var picked := false


func setup(actor: Resident, cards: Parts, clock: Daylight, visit: Visit) -> void:
	_actor = actor
	_card = cards
	_clock = clock
	_visit = visit
	_desk = actor.get_parent() as Node3D
	var shape := Shapes.new()
	shape.box(Vector3.ZERO,Vector3(.49,.012,.31),PAPER)
	for side: int in [-1,1]:
		shape.box(Vector3(.222*side,.008,0),Vector3(.009,.003,.289),RUST)
	for j in 5:
		shape.box(Vector3(.077,.008,(j-2)*.037),Vector3(.147-.017*(j%3),.003,.006),INK)
	var blossom := Shapes.new()
	for k in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/11.)
		var side := axis.cross(Vector3.UP)*.021
		var p := Vector3(-.117,.011,0)
		var edge := p+axis*.053
		shape.quad(p,edge+side,p+axis*.093,edge-side,RUST)
		blossom.quad(Vector3.ZERO,axis*.053+side,axis*.093,axis*.053-side,Color("ffce61"))
	shape.oval(Vector3(-.117,.014,0),Vector3(.031,.007,.031),Color("e29b27"))
	_hand = blossom.place(actor.forearms[1],Vector3(0,-.31,-.046))
	_hand.rotation.x = -1.25
	var mesh := shape.finish()
	var rng := RandomNumberGenerator.new()
	rng.seed = 954
	_card.attach(_desk,Transform3D(Basis(Vector3.UP,-.21),DESK),Color.WHITE,rng)
	_card.prepare(mesh,clock.field.player)
	_visit.mailbox.card.mesh = mesh
	var nib := Shapes.new()
	nib.rod(Vector3.ZERO,Vector3(.012,.15,-.13),.012,INK,.5)
	nib.oval(Vector3(.012,.176,-.15),Vector3(.028,.097,.009),PAPER,-.52)
	_pen = nib.place(actor.forearms[1],Vector3(0,-.33,-.069))
	reset()


func reset() -> void:
	stage = Stage.EMPTY
	_index = 0
	_timer = 0.
	_card.reset_simulation()
	_card.parts[0].dormant = true
	_card.hide()
	set_down = false
	_pen.hide()
	_hand.hide()
	picked = false
	_actor.arms[1].rotation.z = 0.


func offer(flower: Node3D) -> void:
	if stage==Stage.EMPTY:
		_flower = flower
		if _clock.hour>=6. and _clock.hour<19.:
			stage = Stage.WALK


func carrying() -> bool:
	return stage==Stage.READY and _card.parts[0].current!=null and not _card.parts[0].current.anchored


func advance(t: float, delta: float) -> bool:
	if stage==Stage.READY:
		_card.advance(_clock.field,delta)
		var card := _card.parts[0]
		var local := _visit.yard.to_local(card.pose.origin)
		if card.state==Parts.State.RESTING:
			var table := absf(local.x+1.07)<.69 and absf(local.z-1.05)<.45 and absf(local.y-.99)<.19
			var sill := absf(absf(local.x)-1.85)<.78 and absf(local.z-1.83)<.22 and absf(local.y-1.16)<.093
			var porch := absf(local.x-1.7)<.92 and absf(local.z-4.4)<.47 and absf(local.y-_visit.Yard.DESK_TOP)<.14
			if card.placed and (table or sill or porch):
				card.age = 0.
				if not set_down:
					set_down = true
					if table:
						# Keep the paper above the open ledger, including the page edges.
						if absf(local.x+1.07)<.59 and absf(local.z-1.05)<.42:
							local.y = 1.071
							card.pose.origin = _visit.yard.to_global(local)
						on_table.emit()
					elif porch:
						on_porch.emit()
					else:
						on_sill.emit()
		elif card.state==Parts.State.AIRBORNE:
			set_down = false
			if _visit.mailbox.admit(card.pose.origin) or _visit.accept_card(card.pose.origin):
				card.regrow()
				card.dormant = true
				_card.hide()
				stage = Stage.HOME
	if stage in [Stage.EMPTY,Stage.READY,Stage.HOME]:
		return false
	var writing_now := stage==Stage.WRITE
	var spot: Vector3 = Vector3(1.19,.025,.233) if writing_now else ROUTE[_index]
	var focus := DESK if writing_now else _flower.position
	_actor.work(spot,focus,t,delta,false,false)
	if _actor.position.distance_to(spot)>.032:
		return true
	_timer += delta
	match stage:
		Stage.WALK:
			if _index<ROUTE.size()-1:
				_index += 1
			else:
				stage = Stage.PICK
				_timer = 0.
		Stage.PICK:
			_actor.chest.rotation.x = -.19-.54*sin(PI*_timer/1.7)
			_actor.arms[1].rotation.x = .74
			_actor.forearms[1].rotation.x = .17
			if _timer>.84 and not _hand.visible:
				_hand.show()
				picked = true
				_flower.hide()
			if _timer>1.7:
				stage = Stage.BACK
				_index -= 1
		Stage.BACK:
			if _index>0:
				_index -= 1
			else:
				stage = Stage.WRITE
				_timer = 0.
		Stage.WRITE:
			if not _pen.visible:
				writing.emit()
				_pen.show()
				_hand.hide()
				_card.show()
			_actor.chest.rotation.x = -.36
			_actor.arms[1].rotation.x = .73+.09*sin(t*6.)
			_actor.forearms[1].rotation.x = .76+.12*cos(t*9.)
			_actor.arms[1].rotation.z = -.21+.11*sin(t*4.)
			if _timer>3.8:
				_actor.arms[1].rotation.z = 0.
				_pen.hide()
				stage = Stage.READY
				_card.parts[0].dormant = false
				posted.emit()
	return true
