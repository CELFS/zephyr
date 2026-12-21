extends RefCounted

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const OAK := Color("6c402a")
const SHADE := Color("422c26")
const LINEN := Color("e5c998")
const PATINA := Color("43675e")
const TILE := Color("9b4930")


static func fittings(site: Node3D, width: float, eave: float, h: float, ridge: float, quay: bool) -> void:
	var timber := Shapes.new()
	var metal := Shapes.new()
	for side: int in [-1,1]:
		var x := side*(width+.086)
		var pitch := atan2(ridge+.23,eave+.47)
		for end: int in [-1,1]:
			if not quay:
				var corner := Vector3(side*(width+.36),h-.18,end*(eave+.44))
				timber.rod(corner,Vector3(corner.x,h+ridge,0),.095,SHADE,1.,6)
			timber.box(Vector3(x*.981,h*.49,end*(eave-.046)),Vector3(.167,h,.132),OAK)
			var root := Vector3(side*(width-.02),h-.6,end*eave)
			timber.rod(root,root+Vector3(.0,.54,end*.39),.084,OAK,.78,6)
			if not quay:
				for k in 9:
					var beam := Vector3((k-4)*width*.23,h-.191,end*(eave+.24))
					if side<0:
						timber.box(beam,Vector3(.104,.134,.48),SHADE,Basis(Vector3.RIGHT,pitch*end))
		timber.box(Vector3(x,h-.04,0),Vector3(.15,.186,eave*2.1),SHADE)
		if not quay:
			var center := Vector3(x,h*.567,0.)
			timber.box(center,Vector3(.109,1.43,1.57),SHADE)
			for j in 12:
				var edge := center+Vector3(side*.071,0,(j-5.5)*.121)
				timber.box(edge,Vector3(.086,1.28,.116),PATINA.darkened(.06*(j%3)))
			for k: int in [-1,1]:
				timber.box(center+Vector3(side*.189,.492*k,0),Vector3(.076,.082,1.47),OAK)
				timber.box(center+Vector3(side*.198,0,.344*k),Vector3(.071,1.27,.069),OAK)
				timber.box(center+Vector3(side*.104,.715*k,0),Vector3(.284,.091,1.788),LINEN)
			for k in 6:
				var base := Vector3(x,h+.099,(k-2.5)*.171)
				timber.box(base,Vector3(.092,ridge*.72*(1.-absf(k-2.5)*.172),.081),SHADE)
			for j in 15:
				var base := Vector3((2.*width+.84)*(j/15.-.5),h+ridge+.035,0)
				if side<0:
					timber.rod(base,base+Vector3.RIGHT*((2.*width+.84)/15.+.016),.129,TILE,.88,10)
				var seam := Vector3(base.x,h+ridge+.043,0.)
				timber.rod(seam,seam+Vector3(0,-ridge-.23,side*(eave+.47)),.042,TILE.lightened(.095),.97,6)
		var bracket := Vector3(side*(width-.38),h-.24,eave+.23)
		timber.rod(bracket,bracket+Vector3.DOWN*.43,.015,SHADE)
		metal.rod(bracket+Vector3.DOWN*.4,bracket+Vector3.DOWN*.65,.117,Color("efb458"),.82,9)
		for j in 6:
			var spoke := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)*.117
			metal.rod(bracket+spoke+Vector3.DOWN*.397,bracket+spoke*.81+Vector3.DOWN*.66,.009,SHADE)
		if not quay:
			for k in 5:
				var foot := Vector3(x,.131,(k-2)*.82)
				timber.box(foot,Vector3(.23,.287,.795),Color("8b816c").lightened(k*.023))
	for j in 29:
		var slot := Vector3((j-14)*width/14.5,h*.5,-eave-.079)
		timber.box(slot,Vector3(width/14.5*1.95,h,.054),OAK.lightened(.056*(j%3)))
	for level in 3:
		timber.box(Vector3(0,.18+level*(h-.31)/2.,-eave-.15),Vector3(width*2,.126,.126),SHADE)
	if quay:
		_coils(timber)
	else:
		_spools(timber)
	timber.place(site,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))
	metal.place(site)


static func _coils(timber: Shapes) -> void:
	for row in 4:
		for j in 24:
			var angle := j*TAU/24.
			var p := Vector3(-2.01,.045+row*.048,2.29)
			var offset := Vector3.RIGHT.rotated(Vector3.UP,angle)*(.267+.013*sin(row+angle))
			timber.rod(p+offset,p+offset.rotated(Vector3.UP,TAU/24.),.023,LINEN,1.,4)
	for j in 5:
		var c := Vector3(-1.31+.66*j,1.42,-1.49)
		timber.box(c,Vector3(.638,.43,.189),SHADE)
		for k in 4:
			timber.box(c+Vector3(0.,.09*k-.158,.114),Vector3(.567,.062,.102),LINEN.darkened(.056*((j+k)%3)))


static func _spools(timber: Shapes) -> void:
	for j in 3:
		var c := Vector3(2.57,.01,.66+j*.34)
		var dye: Color = [Color("697949"),TILE,PATINA][j]
		timber.rod(c,c+Vector3.UP*.56,.136,dye,1.,12)
		for k in 9:
			var band := c+Vector3.UP*(.061*k)
			timber.rod(band,band+Vector3.UP*.011,.141,dye.lightened(.13),1.,12)
		timber.rod(c+Vector3.UP*.56,c+Vector3.UP*.662,.059,LINEN,.98,8)
