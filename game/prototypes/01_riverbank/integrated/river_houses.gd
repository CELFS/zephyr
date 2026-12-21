extends RefCounted

const Shapes := preload("shapes.gd")
const Surfaces := preload("surfaces.gd")
const BEAM := Color("624233")
const LIME := Color("e1caa2")
const TEAK := Color("996039")
const INDIGO := Color("365663")
const LINEN := Color("f3dda2")
const DYES := [Color("bc4936"),Color("325d83"),Color("e6a547"),Color("6e8644")]
const PRESS := Vector3(1.23,.94,2.69)
const RACK := Vector3(-1.61,1.78,2.29)
const BELL := Vector3(-1.68,2.09,2.01)


static func build(site: Node3D, quay: bool) -> void:
	var shell := Shapes.new()
	var render := Shapes.new()
	var tiles := Shapes.new() if not quay else null
	var pieces := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 72 if quay else 77
	var w := 2.58 if quay else 3.19
	var h := 2.67 if quay else 3.32
	var eave := 1.73 if quay else 2.18
	var ridge := .96 if quay else 1.69
	var front := 3.02 if quay else 3.76
	var wall := INDIGO if quay else LIME
	preload("joinery.gd").fittings(site,w,eave,h,ridge,quay)
	shell.box(Vector3(0,-.115,(front-eave)*.5),Vector3(w*2+.26,.22,front+eave),BEAM)
	for k in 26:
		var x := (k-12.5)*w/13.
		pieces.box(Vector3(x,.004,(front-eave)*.5),Vector3(w/13.-.009,.017,front+eave),TEAK.darkened(rng.randf_range(.0,.22)))
	render.box(Vector3(0,h*.5,-eave),Vector3(w*2,h,.14),wall)
	for side: int in [-1,1]:
		for k in 4:
			var z := lerpf(-eave,front-.16,k/3.)
			shell.rod(Vector3(side*(w-.1),-1.46,z),Vector3(side*(w-.1),.07,z),.126,BEAM,1.,8)
		render.box(Vector3(side*w,h*.5,0),Vector3(.15,h,2*eave),wall)
		for z: float in [-eave,eave]:
			render.box(Vector3(side*w,h*.5,z),Vector3(.18,h+.05,.18),BEAM)
			pieces.rod(Vector3(side*w,h-.73,z),Vector3(side*(w-.76),h,z),.079,BEAM,1.,4)
		render.triangle(Vector3(side*w,h,-eave),Vector3(side*w,h,eave),Vector3(side*w,h+ridge,0),wall)
		if not quay:
			for j in 12:
				var u := (j+.5)/12.
				var tile := Vector3(0,h+ridge-u*(ridge+.23),side*u*(eave+.47))
				var tilt := Basis(Vector3.RIGHT,side*atan2(ridge+.23,eave+.47))
				for k in 15:
					var width := (2*w+.84)/15.
					var tone := Color("ac5131")
					var cap := tile+Vector3.RIGHT*(k-7)*width+Vector3.UP*.008*sin(k*7.+j*11.)
					var reach := Vector2(ridge+.23,eave+.47).length()/12.
					tiles.pantile(cap,tilt,side,width,reach+.038,tone.lightened(rng.randf_range(.0,.11)))
		var along := Vector3(0,h,side*(eave+.09))
		shell.box(along,Vector3(2.*w+.76,.19,.19),BEAM)
		shell.quad(Vector3(-w,h,side*eave),Vector3(w,h,side*eave),Vector3(w,h+ridge,0),Vector3(-w,h+ridge,0),TEAK)
		for j in 4:
			var shelf := Vector3(side*(w-.31),.46+.57*j,-.46)
			shell.box(shelf,Vector3(.56,.065,2.),TEAK)
			for k in 6:
				var base := shelf+Vector3.UP*.04+Vector3.BACK*(k-2.5)*.29
				if quay:
					pieces.box(base+Vector3.UP*.14,Vector3(.39,.28,.234),LIME.darkened(.08*(k%4)))
					pieces.box(base+Vector3.UP*.14,Vector3(.396,.287,.024),BEAM)
				else:
					pieces.rod(base,base+Vector3.UP*.36,.108,DYES[(k+j)%4],1.,12)
					pieces.rod(base+Vector3.UP*.36,base+Vector3.UP*.407,.046,BEAM)
	if quay:
		var exterior := preload("quay.glb").instantiate()
		site.add_child(exterior)
		(exterior.get_node("Oak") as MeshInstance3D).material_override = Surfaces.paint(Surfaces.Kind.TIMBER,true)
		(exterior.get_node("Slate") as MeshInstance3D).material_override = Surfaces.paint(Surfaces.Kind.TILE,true)
		_station(shell,pieces)
	else:
		_dye_house(shell,pieces)
		tiles.place(site,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TILE))
	render.place(site,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER if quay else Surfaces.Kind.LIME)).create_trimesh_collision()
	shell.support(site,Surfaces.paint(Surfaces.Kind.TIMBER))
	pieces.place(site,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.TIMBER))


static func _station(shell: Shapes, pieces: Shapes) -> void:
	for i in 3:
		var post := Vector3(i*1.29-1.29,0,2.89)
		shell.rod(post-Vector3.UP*1.18,post+Vector3.UP*.29,.093,BEAM)
		for j in 4:
			var knot := post+Vector3.UP*(.07+j*.042)
			pieces.rod(knot,knot+Vector3.UP*.032,.108,LINEN)
	shell.box(Vector3(1.19,.46,.87),Vector3(1.52,.92,.72),TEAK)
	for k in 8:
		pieces.box(Vector3(.86,.935+k*.016,.82),Vector3(.47,.014,.38),LINEN,Basis(Vector3.UP,.16*sin(k)))
	for j in 4:
		pieces.box(Vector3(0,1.62+j*.156,-1.626),Vector3(2.54,.134,.026),TEAK)
		for k in 6:
			pieces.box(Vector3(-1.04+k*.41,1.62+j*.156,-1.601),Vector3(.24,.018,.028),LINEN)
	pieces.rod(BELL+Vector3.UP*.59,BELL,.017,BEAM)
	for j in 2:
		var start := Vector3(-2.26+j*.21,.02,.49)
		pieces.rod(start,start+Vector3(.26,2.36,-.7),.035,TEAK)
		pieces.oval(start+Vector3(.029,.31,-.089),Vector3(.086,.326,.03),BEAM,-.26)


static func _dye_house(shell: Shapes,pieces: Shapes) -> void:
	shell.box(PRESS-Vector3.UP*.064,Vector3(2.49,.115,1.58),BEAM)
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			shell.box(PRESS+Vector3(side*1.09,-.49,end*.65),Vector3(.104,.98,.104),TEAK)
		pieces.rod(RACK+Vector3(side*1.36,1.35,0),RACK+Vector3(side*1.36,-1.77,0),.056,BEAM)
	for side: int in [-1,1]:
		var peg := RACK+Vector3(side*.96,1.15,0)
		pieces.rod(peg,peg-Vector3.UP*.42,.016,BEAM)
		pieces.box(peg-Vector3.UP*.39,Vector3(.063,.122,.081),TEAK)
	pieces.rod(RACK+Vector3(-1.42,1.15,0),RACK+Vector3(1.42,1.15,0),.038,BEAM)
	for j in 4:
		var vat := Vector3((j-1.5)*1.12,.01,-.87)
		shell.rod(vat,vat+Vector3.UP*.8,.42,TEAK,.89,14)
		pieces.rod(vat+Vector3.UP*.801,vat+Vector3.UP*.81,.34,DYES[j],1.,16)
		for k in 2:
			var hoop := vat+Vector3.UP*(.14+.45*k)
			pieces.rod(hoop,hoop+Vector3.UP*.055,.421-.026*k,BEAM,1.,14)
		var bolt := Vector3(vat.x,2.86,-1.89)
		pieces.box(bolt-Vector3.UP*.77,Vector3(.96,1.54,.034),DYES[j])
		for k in 3:
			pieces.box(bolt-Vector3.UP*(1.22+.089*k),Vector3(.96,.028,.048),LINEN)
