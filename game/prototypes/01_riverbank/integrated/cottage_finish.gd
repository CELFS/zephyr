extends RefCounted

const Surfaces := preload("surfaces.gd")
const Shapes := preload("shapes.gd")
const BEAM := Color("593629")
const EAVE := Color("85452e")
const MILK := Color("f1d7aa")
const BLUE := Color("39666a")
const MORTAR := Color("827366")


static func build(parent: Node3D) -> void:
	var house := Shapes.new()
	var tiles := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 601
	for side: int in [-1,1]:
		_tiles(tiles,side,rng)
		_gable(house,side,rng)
		_vine(house,side,rng)
		for k in 11:
			var x := -3.16+.63*k
			house.box(Vector3(x,3.34,side*2.22),Vector3(.116,.132,.59),BEAM)
			house.rod(Vector3(x,3.07,side*2.),Vector3(x,3.36,side*2.37),.069,EAVE,.81,4)
		house.box(Vector3(0,3.34,side*2.47),Vector3(7.19,.184,.14),BEAM)
		for row in 3:
			for j in 11:
				var x := -2.76+j*.54+(row%2)*.092
				house.box(Vector3(x,.12+row*.217,side*2.016),Vector3(.534,.21,.11),MORTAR.lightened(rng.randf_range(0.,.28)))
		house.box(Vector3(side*2.94,1.7,-2.014),Vector3(.17,3.4,.15),BEAM)
		house.box(Vector3(side*1.78,1.96,-2.05),Vector3(1.56,1.46,.14),BEAM)
		for k in 10:
			house.box(Vector3(side*1.78+(k-4.5)*.146,1.96,-2.14),Vector3(.14,1.37,.075),BLUE.lightened(rng.randf_range(0.,.08)))
		for j in [-1,1]:
			house.box(Vector3(side*1.78,1.96+j*.51,-2.19),Vector3(1.52,.085,.083),EAVE)
		house.box(Vector3(side*1.78,1.23,-2.15),Vector3(1.81,.123,.38),MILK)
	for j in 17:
		var a := Vector3(-3.59+j*.422,5.67,0)
		house.rod(a,a+Vector3.RIGHT*.431,.153,EAVE.lightened(.06*rng.randf()),.89,9)
	for row in 7:
		for side: int in [-1,1]:
			for j in 2:
				var base := Vector3(1.9,5.04+row*.166,-.5)
				var brick := Color("944e36").lightened(rng.randf_range(.0,.16))
				house.box(base+Vector3(side*.342,0,(j-.5)*.38),Vector3(.101,.154,.37),brick)
				house.box(base+Vector3((j-.5)*.358,0,side*.345),Vector3(.35,.154,.1),brick)
	# A recessed flue and stone cap above the last brick course.
	house.box(Vector3(1.9,6.26,-.5),Vector3(.61,.054,.61),Color("32231c"))
	for side: int in [-1,1]:
		house.box(Vector3(1.9+side*.356,6.32,-.5),Vector3(.15,.16,.86),MORTAR)
		house.box(Vector3(1.9,6.32,-.5+side*.356),Vector3(.56,.16,.15),MORTAR)
		var center := Vector3(side*1.78,1.96,-2.201)
		house.box(center,Vector3(.056,1.39,.055),BEAM)
		for leaf: int in [-1,1]:
			var brace := center+Vector3.RIGHT*leaf*.384
			house.box(brace,Vector3(.077,1.19,.038),EAVE,Basis(Vector3.BACK,-leaf*.53))
			for row: int in [-1,1]:
				var hinge := center+Vector3(leaf*.566,row*.51,-.042)
				house.box(hinge,Vector3(.32,.059,.028),Color("383531"))
				house.rod(hinge,hinge+Vector3.FORWARD*.036,.022,Color("b99359"),.85,6)
	tiles.place(parent,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TILE))
	house.place(parent,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))


static func _tiles(house: Shapes,side: int,rng: RandomNumberGenerator) -> void:
	var pose := Basis(Vector3.RIGHT,side*.732)
	for row in 11:
		var z := (row+.54)*.223
		for col in 24:
			var x := (col-11.5)*.299
			var top := Vector3(x,5.675-z*.898+rng.randf_range(.0,.018),z*side)
			var red := Color("a7472c").lerp(Color("de8753"),rng.randf_range(.04,.62))
			if side<0 and rng.randf()<.19:
				red = red.lerp(Color("747643"),.53)
			house.pantile(top,pose,side,.299,.334,red)


static func _gable(house: Shapes,side: int,rng: RandomNumberGenerator) -> void:
	var x := 3.018*side
	house.box(Vector3(x,3.29,0),Vector3(.19,.22,4.6),BEAM)
	for row in 10:
		var run := 2.38-.232*row
		house.box(Vector3(side*3.511,3.49+.204*row,0),Vector3(.05,.21,run*2.),MILK.darkened(.023*(row%3)))
	for end: int in [-1,1]:
		house.box(Vector3(side*3.568,4.45,end*1.26),Vector3(.16,.2,3.51),BEAM,Basis(Vector3.RIGHT,end*.732))
		house.box(Vector3(x,1.68,end*1.925),Vector3(.144,3.37,.143),BEAM)
		house.box(Vector3(x,2.82,end*1.47),Vector3(.142,.127,1.28),EAVE,Basis(Vector3.RIGHT,-end*.747))
	house.box(Vector3(side*3.561,3.428,0),Vector3(.14,.166,4.92),BEAM)
	var hub := Vector3(side*3.61,4.26,0)
	house.rod(hub,hub+Vector3.RIGHT*side*.042,.442,BEAM,1.,24)
	house.rod(hub,hub+Vector3.RIGHT*side*.064,.36,BLUE.darkened(.45),1.,24)
	for j in 4:
		house.box(hub+Vector3.RIGHT*side*.078,Vector3(.041,.036,.74),EAVE,Basis(Vector3.RIGHT,j*PI*.25))
	for row in 4:
		for j in 8:
			var p := Vector3(x,.11+row*.216,(j-3.5)*.49)
			house.box(p,Vector3(.146,.209,.478),MORTAR.lightened(rng.randf_range(.04,.32)))


static func _vine(house: Shapes,side: int,rng: RandomNumberGenerator) -> void:
	for stalk in 8:
		var base := Vector3(side*3.13,.11,-1.61+stalk*.22)
		var height := rng.randf_range(1.41,3.5)
		for j in 22:
			var end := base+Vector3(0,height/22.,.076*cos(j*.47+stalk)+.033)
			house.rod(base,end,.012,Color("515326"),.94,4)
			var axis := Vector3(.068*side,rng.randf_range(-.19,.12),.17 if j%2 else -.17)
			var mid := end+axis*.57
			var tilt := Vector3(.028*side,.082,.003)
			var green := Color("356346").lerp(Color("a9b443"),rng.randf_range(.05,.74))
			house.quad(end,mid+tilt,end+axis,mid-tilt,green)
			if j>13 and rng.randf()<.26:
				for k in 5:
					house.oval(end+axis+Vector3(.015*side,-.058*k,0),Vector3.ONE*(.07-.009*k),Color("9575ae").lightened(.065*k),0,5)
			base = end
