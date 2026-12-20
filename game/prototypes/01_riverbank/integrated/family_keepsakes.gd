extends RefCounted

const Days := preload("days_out.gd")
const Room := preload("home_life.gd").Room
const Art := preload("play_art.gd")
const Shape := preload("shapes.gd")
const Walk := preload("family_walk.gd")
const Grain := Days.Hills.Craft.MILL

var visits: Dictionary[int,int] = {}
var last_visit := -1
var friend := -1
var pet_days: Dictionary[int,int] = {}
var feeder := -1
var fed := -1000.
var served := -1000.
var eating := .0
var last_table := -1000.
var adult := -1
var solo := .0
var last_game := -1000.
var guest: Node3D
var panel: Node3D
var pieces: Array[Node3D] = []
var dishes: Node3D
var dog_food: Node3D
var guest_at := -1
var drawing := false
var sketch: Node3D
var pending := -1
var pinned := 0
var best_friend := -1


func setup(room: Room,deck: Node3D) -> void:
	guest = Art.child(true,true)
	deck.add_child(guest)
	guest.hide()
	panel = Node3D.new()
	room.root.add_child(panel)
	panel.position = Vector3(-room.width+.11,1.5,.07)
	panel.rotation.y = PI*.5
	var paper := Shape.new()
	paper.box(Vector3.ZERO,Vector3(.66,.46,.016),Art.Cream)
	for side: int in [-1,1]:
		paper.rod(Vector3(-.37,.238*side,0),Vector3(.37,.238*side,0),.021,Art.Wood)
	paper.place(panel)
	for i in 3:
		var print_shape := Shape.new()
		var p := Vector3((i-1)*.19,.07*cos(i*3.),.021)
		print_shape.rod(p,Vector3(p.x-.038,-.21,.021),.008,Art.Teal)
		for j in 6:
			var ray := Vector3.UP.rotated(Vector3.BACK,j*TAU/6.)
			print_shape.oval(p+ray*.057,Vector3(.03,.031,.008),[Art.Red,Art.Teal,Art.Honey][i],0,6)
		print_shape.oval(p,Vector3(.036,.036,.012),Art.Honey,0,6)
		pieces.append(print_shape.place(panel))
	panel.hide()
	sketch = panel.duplicate()
	deck.add_child(sketch)
	sketch.hide()
	var meal := Shape.new()
	for i in 3:
		var p := Vector3((i-1)*.168,0,.072 if i==1 else -.058)
		meal.rod(p,p+Vector3.UP*.046,.048,Art.Teal if i==1 else Art.Red,1.58,9)
		meal.oval(p+Vector3.UP*.048,Vector3(.072,.026,.072),Art.Cream,0,8)
		for j in 4:
			meal.oval(p+Vector3(.032*cos(j*2.),.067,.031*sin(j*2.)),Vector3.ONE*.008,Art.Honey,0,4)
	dishes = meal.place(room.root,room.root.to_local(room.board())+Vector3.UP*.045)
	dishes.hide()
	var bowl := Shape.new()
	bowl.rod(Vector3.ZERO,Vector3.UP*.067,.098,Art.Red,1.29,10)
	for j in 12:
		bowl.oval(Vector3(.071*cos(j*2.4),.071+.014*sin(j),.068*sin(j*2.4)),Vector3.ONE*.028,Art.Honey,0,6)
	dog_food = bowl.place(room.root,Vector3(.39,.023,2.34))
	dog_food.hide()


func save() -> Array:
	return [visits.duplicate(),last_visit,friend,pet_days.duplicate(),feeder,fed,served,eating,last_table,adult,solo,last_game,guest_at,drawing,pending,pinned,best_friend]


func restore(row: Array,room: Room) -> void:
	visits.clear()
	pet_days.clear()
	last_visit = -1
	friend = -1
	feeder = -1
	fed = -1000.
	served = -1000.
	eating = .0
	last_table = -1000.
	adult = -1
	solo = .0
	last_game = -1000.
	guest_at = -1
	drawing = false
	pending = -1
	pinned = 0
	best_friend = -1
	sketch.hide()
	if row.size()>=17:
		visits.assign(row[0])
		last_visit = row[1]
		friend = row[2]
		pet_days.assign(row[3])
		feeder = row[4]
		fed = row[5]
		served = row[6]
		eating = row[7]
		last_table = row[8]
		adult = row[9]
		solo = row[10]
		last_game = row[11]
		guest_at = row[12]
		drawing = row[13]
		pending = row[14]
		pinned = row[15]
		best_friend = row[16]
	room.supper_guest = adult
	dishes.visible = adult>=0
	guest.hide()
	dog_food.visible = served>fed
	_show_art()


func _show_art() -> void:
	panel.visible = pinned>0
	for i in pieces.size(): pieces[i].visible = pinned>i


func hang_print() -> void:
	if pending<0: return
	pinned = visits[pending]
	pending = -1
	_show_art()


func draw_together(days: Days,w: Walk,hour: float) -> String:
	if w.stage!=Walk.Stage.CALL:
		if guest.visible: guest.hide()
		sketch.hide()
		guest_at = -1
		drawing = false
		return ""
	var home := days.people[w.host].room
	var t := w.timer
	guest.show()
	guest.global_transform = home.root.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(.34,.03,1.23+.77*smoothstep(.0,1.,t)))
	sketch.visible = t>.72
	sketch.global_transform = home.root.global_transform*Transform3D(Basis(Vector3.RIGHT,-.94),Vector3(.15,.74,2.26))
	for j in 3:
		sketch.get_child(j+1).visible = visits.get(home.door,0)>j or (visits.get(home.door,0)==j and t>2.45)
	var coat := guest.get_child(0) as Node3D
	coat.rotation.x = -.22+.08*sin(t*4.)
	for j in 2:
		var hand := coat.get_child(j) as Node3D
		hand.rotation.x = 1.08+.42*sin(t*4.+PI*j)
		(hand.get_child(0) as Node3D).rotation.x = .51+.23*cos(t*4.+PI*j)
		Art.Gait.pose(guest.get_child(j+1),t*8.+j*PI,1.-smoothstep(.54,1.,t),.51,.36,.0)
	Art.attention(guest,sketch.global_position,t,.033)
	if guest_at<0:
		guest_at = home.door
		return "DRAW_AGAIN" if visits.has(guest_at) else "DRAW_HELLO"
	if not drawing and t>=3. and last_visit!=floori(hour/24.):
		drawing = true
		last_visit = floori(hour/24.)
		friend = guest_at
		visits[friend] = mini(3,visits.get(friend,0)+1)
		pending = friend
		return "DRAW_KEEP"
	return ""


func serve_pet(days: Days,a: Days.Local,hour: float) -> bool:
	var r := a.room
	if hour-served<10. or served>fed or r.pantry[Grain]<.52 or a.hunger>.78: return false
	r.pantry[Grain] -= .09
	days.tables._show(r)
	feeder = a.id
	served = hour
	dog_food.show()
	return true


func feed(dt: float,hour: float,at_door: bool) -> void:
	if served<=fed: return
	if hour-served>5.:
		fed = hour
		dog_food.hide()
		eating = .0
		return
	if not at_door: return
	eating += dt
	if eating<2.6: return
	if floori(fed/24.)!=floori(hour/24.):
		pet_days[feeder] = mini(12,pet_days.get(feeder,0)+1)
		if best_friend<0 or pet_days[feeder]>pet_days.get(best_friend,0): best_friend = feeder
	fed = hour
	dog_food.hide()
	eating = .0


func close_table(r: Room) -> void:
	adult = -1
	r.supper_guest = -1
	dishes.hide()


func table(days: Days,r: Room,hour: float,home: bool) -> void:
	if adult>=0:
		if not home or hour-last_table>.21 or days.people[adult].heading_out or not r.company.has(adult) or r.at_board>=0 or r.answering>=0:
			close_table(r)
		return
	if not home or hour-last_table<4. or r.at_board>=0 or r.answering>=0 or r.pantry[Grain]<.73: return
	var time := fposmod(hour,24.)
	if not (time>=12. and time<13.65 or time>=18.65 and time<19.65): return
	for id in r.company:
		var a := days.people[id]
		if a.room!=r or a.heading_out or a.freight or a.unpacking or a.dish>=0 or a.bed_step>0 or days._bedtime(a): continue
		if hour-a.last_meal<2.1 or a.hunger<.24 or r.saved_for==id or a.rhythm.expected>=0: continue
		r.pantry[Grain] -= .36
		a.dish = days.tables.eat(r,Grain,hour)
		a.meals += 1
		a.last_meal = hour
		a.hunger *= .14
		a.stop = maxf(a.stop,hour+.25)
		a.heart.smile = .85
		a.lonely = maxf(.0,a.lonely-.24)
		a.glance = r.board()
		adult = id
		last_table = hour
		r.supper_guest = id
		dishes.show()
		days._say(a,"TABLE_STORY" if pinned>0 else "TABLE_SHARE")
		return
