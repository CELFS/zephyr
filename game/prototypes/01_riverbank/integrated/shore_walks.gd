extends Node3D

const Houses := preload("headlands.gd")
const Paths := preload("footpaths.gd")
const Shapes := preload("shapes.gd")
const Country := preload("../flight/hill_country.gd")
const RiverArt := preload("river_craft.gd")
const Garden := preload("garden_craft.gd")
const Surfaces := preload("surfaces.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const REED := Color("ccaa6a")
const ROPE := Color("ffe1a0")
const OAK := Color("83513a")
const TEAL := Color("257f78")
const POPPY := Color("db5830")
var paths: Paths
var rests := PackedVector3Array()
var seats: Array[Transform3D] = []
var sheltered := PackedByteArray()
var hooks: Array[Node3D] = []
var windows: Dictionary[int,MeshInstance3D] = {}
var _flags: Array[Node3D] = []
var _crabs: Array[Node3D] = []
var _burrows := PackedVector3Array()
var _rush := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func setup(routes: Paths) -> void:
	paths = routes
	sheltered.resize(paths.tracks.size())
	_rng.seed = 2036
	for i in paths.tracks.size():
		_wayside(i)
	for j in 9:
		_shore(j)
	_net()
	_doorsteps()
	_banks()


# Thin seams of stone where the lane cuts into a slope. Leave gaps at gates.
func _banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3803
	var roots := PackedVector3Array()
	for i in paths.tracks.size():
		var lane := paths.tracks[i]
		var rock := Shapes.new()
		var stones := 0
		for j in range(3,floori(lane.get_baked_length())-2):
			var p := lane.sample_baked(j)
			if p.length_squared()<324.: continue
			var along := (lane.sample_baked(j+.5)-p).slide(Vector3.UP).normalized()
			var normal := along.cross(Vector3.UP)
			for side: float in [-1.,1.]:
				var edge := normal*side
				var probe := p+edge*5.7
				var bank := paths.ground(Vector2(probe.x,probe.z)).y-p.y
				var patch := sin(p.z*.49+p.x*.26)+.63*cos(p.x*.67-p.z*.18)
				if absf(bank)>.67 and patch>-.84:
					var base := p+edge*(1.43+.13*patch)
					if (base-seats[i].origin).slide(Vector3.UP).length_squared()<2.72: continue
					if paths.overlaps_trail(base+edge*.51,.42): continue
					var height := minf(.54,.16+absf(bank)*.13)
					var hue := Color("575950").lerp(Color("b0a486"),rng.randf())
					for k in 2:
						var offset := along*(k*.49-.26)+edge*.13*sin(j*3.92+k)
						var site := paths.ground(Vector2(base.x+offset.x,base.z+offset.z))
						var rise := height*rng.randf_range(.68,1.12)
						var depth := .33+.089*sin(j*2.7+k*3.)
						site.y -= .23*rise
						rock.clump(site,Vector3(depth,rise,depth*.93),hue,j+k)
						if bank>.0 and k==1:
							rock.clump(site+Vector3.UP*rise*.71,Vector3(.76*depth,.063,.71*depth),Color("71813d"),j)
					stones += 1
				var density := clampi(int(15.+patch*9.+bank*2.),2,31)
				for k in density:
					var q := p+edge*rng.randf_range(.87,3.9+.83*patch)+along*rng.randf_range(-.56,.56)
					if (q-seats[i].origin).slide(Vector3.UP).length_squared()<1.15: continue
					if paths.on_tread(q): continue
					var root := paths.ground(Vector2(q.x,q.z))
					if root.y>paths.land.waterline(q.z)+.14: roots.append(root)
		if stones>0:
			var ledge := rock.place(self,Vector3.ZERO,Surfaces.paint(Surfaces.Kind.STONE))
			ledge.visibility_range_end = 87.
			ledge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grass := paths.land.get_node("../Meadow") as Paths.Meadow
	grass.border(roots)


func _wayside(i: int) -> void:
	var track := paths.tracks[i]
	var length := track.get_baked_length()
	var wood := Shapes.new()
	var details := Shapes.new()
	var d := length*(.54 if i==3 else .64)
	var along := track.sample_baked(d+1.)-track.sample_baked(d-1.)
	var axis := Vector3(along.x,0,along.z).normalized()
	var crosswise := axis.cross(Vector3.UP)
	var site := track.sample_baked(d)+crosswise*1.86
	var p := paths.ground(Vector2(site.x,site.z))
	rests.append(track.sample_baked(d))
	var face := Basis(axis,Vector3.UP,crosswise)
	seats.append(Transform3D(face,p))
	# Support the front of the seat where the bank drops away under a walker's feet.
	var rail := p-crosswise*.58
	var tread := paths.ground(Vector2(rail.x,rail.z))
	if tread.y<p.y-.035:
		for j in 3:
			wood.box(rail+crosswise*(j-1)*.14-Vector3.UP*.018,Vector3(1.83,.06,.13),REED.darkened(.13*j),face)
		for side: float in [-.73,.73]:
			var edge := rail+axis*side
			var base := paths.ground(Vector2(edge.x,edge.z))
			wood.rod(base-Vector3.UP*.12,edge,.054,OAK)
			wood.rod(edge,edge+crosswise*.58,.044,OAK)
	for j in 4:
		wood.box(p+Vector3.UP*.46+crosswise*(j-1.5)*.135,Vector3(1.91,.067,.123),REED.lightened(.034*j),face)
	for sign_x: int in [-1,1]:
		var end := p+axis*.71*sign_x
		var foot := paths.ground(Vector2(end.x,end.z))
		var bottom := minf(foot.y-.12,p.y-.08)
		wood.box(end+Vector3.UP*((bottom-p.y+.44)*.5),Vector3(.115,p.y+.44-bottom,.53),OAK,face)
		wood.rod(end+crosswise*.24,end+crosswise*.31+Vector3.UP*.96,.045,OAK)
	wood.box(p+crosswise*.3+Vector3.UP*.821,Vector3(1.93,.178,.051),TEAL if i%2 else POPPY,face)
	# Keep parcels and the basket off the two places where people sit.
	for side: int in [-1,1]:
		var end := p+axis*1.12*side
		var ground := paths.ground(Vector2(end.x,end.z))
		wood.box(end+Vector3.UP*.46,Vector3(.37,.058,.46),REED,face)
		wood.rod(ground-Vector3.UP*.13,end+Vector3.UP*.45,.063,OAK)
		wood.rod(p+axis*.71*side+Vector3.UP*.21,end+Vector3.UP*.43,.035,OAK)
	RiverArt.basket(details,p+Vector3.UP*.49-axis*1.12,.139)
	var shelf := Marker3D.new()
	add_child(shelf)
	shelf.position = p+Vector3.UP*.523+axis*1.12
	hooks.append(shelf)
	var post := p+axis*1.61
	wood.rod(post-Vector3.UP*.43,post+Vector3.UP*2.21,.064,OAK,.82)
	for side: int in [-1,1]:
		var board := post+axis*.34*side+Vector3.UP*(1.65+.134*side)
		details.box(board,Vector3(.74,.143,.059),ROPE,face)
		for k: int in [-1,1]:
			details.rod(board+axis*.19*side-crosswise*.035,board+axis*.115*side+Vector3.UP*.053*k-crosswise*.035,.014,TEAL)
	var flag := Shapes.new()
	for k in 3:
		var v := Vector3.RIGHT*.19*k
		flag.triangle(v,v+Vector3.RIGHT*.19,v+Vector3(.095,-.25,0),[TEAL,POPPY,ROPE][k])
	_flags.append(flag.place(self,post+Vector3.UP*2.12))
	var before := Vector3.INF
	for k in 12:
		var u := (.17+.022*k)*length
		var knot := track.sample_baked(u)
		var out := (track.sample_baked(u+.55)-knot).cross(Vector3.UP).normalized()
		var q := paths.ground(Vector2(knot.x+out.x*1.67,knot.z+out.z*1.67))
		var top := q+Vector3.UP*(.69+.078*sin(k*2.8))
		details.rod(q-Vector3.UP*.19,top,.048,OAK,.81)
		if before.is_finite():
			var low := top.lerp(before,.5)-Vector3.UP*.13
			details.rod(before,low,.018,REED)
			details.rod(low,top,.018,REED)
		before = top
	for j in 72:
		var v := _rng.randf_range(2.,length-1.)
		var knot := track.sample_baked(v)
		var out := (track.sample_baked(v+.4)-knot).cross(Vector3.UP).normalized()
		var side := _rng.randf_range(.89,2.4)*(1. if j%2 else -1.)
		var q := paths.ground(Vector2(knot.x+out.x*side,knot.z+out.z*side))
		_tuft(details,q,j)
	wood.support(self,Surfaces.paint(Surfaces.Kind.TIMBER))
	details.place(self).visibility_range_end = 126.


func _tuft(mesh: Shapes,p: Vector3,j: int) -> void:
	for k in 7:
		var d := Vector3.RIGHT.rotated(Vector3.UP,2.4*k+j)
		var tip := p+d*(.105+.083*cos(k+j))+Vector3.UP*(.26+.15*sin(k*4.+j))
		var width := d.cross(Vector3.UP)*.041
		mesh.triangle(p-width-Vector3.UP*.041,p+width-Vector3.UP*.041,tip,Color("7c9239").lerp(Color("dbbd53"),.43+.4*cos(j+k)))
		if k==2 and j%3==0:
			mesh.oval(tip,Vector3(.054,.041,.054),[POPPY,ROPE,Color("fff3b5")][j%5%3],0,5)


func _strand(j: int,u: float) -> Vector2:
	if j<5:
		var angle := (j+u)*TAU/5.
		var ray := Vector2(cos(angle),sin(angle)).rotated(-.42)
		var c := Vector2(Country.LIGHT.x,Country.LIGHT.z)
		var lo := 17.
		var hi := 41.
		for k in 8:
			var mid := (lo+hi)*.5
			if Country.island(c+ray*mid)>.0:
				lo = mid
			else:
				hi = mid
		return c+ray*lo
	var x: float = [-168.,-110.,84.,141.][j-5]
	x += 54.*u
	return Vector2(x,Country.shore(x))


func _shore(j: int) -> void:
	var mesh := Shapes.new()
	var stone := Shapes.new()
	for k in 88:
		var xy := _strand(j,_rng.randf())
		var inland := (Vector2(-73.,353.)-xy).normalized() if j<5 else Vector2.UP
		var sand := xy+inland*_rng.randf_range(.4,5.8)
		var p := paths.ground(sand)
		if k<19:
			var rock := paths.ground(xy-inland*_rng.randf_range(-.6,3.6))
			rock.y = maxf(rock.y,Country.SEA-.36)
			var scale_at := .28+1.51*pow(_rng.randf(),3.)
			var size := Vector3(1.32,.44+.39*_rng.randf(),.91)*scale_at
			var tint := Color("415961").lerp(Color("a89d83"),_rng.randf())
			stone.clump(rock,size,tint,k)
			if k%3==0:
				stone.clump(rock+Vector3.UP*size.y*.53,size*Vector3(.7,.61,.63),tint.lightened(.13),k)
		if p.y<Country.SEA-.05:
			continue
		if k%4==0:
			_tuft(mesh,p,k)
		elif k%11==0:
			var end := paths.ground(sand+Vector2(.97,.33).rotated(k))
			mesh.rod(p,end,.066,OAK,.43)
			mesh.rod(end.lerp(p,.46),end+Vector3(.13,.16,.15),.028,REED,.48)
		else:
			var r := .047+.053*_rng.randf()
			mesh.oval(p,Vector3(r,.57*r,.76*r),[Color("f1c399"),Color("eee1b7"),Color("997560")][k%3],0,5)
			if k%5==1:
				for n in 5:
					var ray := Vector3.RIGHT.rotated(Vector3.UP,n*TAU/5.+.4)
					mesh.rod(p+Vector3.UP*.04,p+ray*.21+Vector3.UP*.026,.044,POPPY,.13)
		if k%17==1 and p.y<Country.SEA+1.24:
			var crab := Shapes.new()
			crab.oval(Vector3.UP*.062,Vector3(.104,.061,.071),POPPY,0,7)
			for side: int in [-1,1]:
				for leg in 4:
					var toe := Vector3(side*.177,.012,.053*leg-.08)
					crab.rod(Vector3.UP*.058,toe,.014,POPPY,.48)
				crab.oval(Vector3(side*.113,.089,-.089),Vector3(.044,.039,.04),REED,0,5)
			var animal := crab.place(self,p)
			animal.visibility_range_end = 26.
			_crabs.append(animal)
			_burrows.append(p)
			_rush.append(0.)
	stone.place(self).visibility_range_end = 175.
	mesh.place(self).visibility_range_end = 58.


func _net() -> void:
	var wood := Shapes.new()
	var lines := Shapes.new()
	var start := paths.tracks[3].sample_baked(3.)
	var a := start+Vector3(1.12,.0,1.94)
	var b := start+Vector3(4.,.0,1.15)
	a = paths.ground(Vector2(a.x,a.z))
	b = paths.ground(Vector2(b.x,b.z))
	for p: Vector3 in [a,b]:
		wood.rod(p-Vector3.UP*.63,p+Vector3.UP*2.06,.074,OAK)
		RiverArt.basket(lines,p+Vector3.LEFT*.35,.24)
	for j in 19:
		var u := float(j)/18.
		var drop := a.lerp(b,u)+Vector3.UP*(1.77-.29*sin(PI*u))
		lines.rod(drop,drop-Vector3.UP*1.21,.009,TEAL)
		if j%3==0:
			lines.oval(drop,Vector3(.076,.087,.076),POPPY if j%2 else ROPE,0,6)
		if j==0: continue
		var prev := a.lerp(b,u-1./18.)+Vector3.UP*(1.77-.29*sin(PI*(u-1./18.)))
		for k in 8:
			lines.rod(prev-Vector3.UP*k*.163,drop-Vector3.UP*k*.163,.009,TEAL)
	wood.support(self,Surfaces.paint(Surfaces.Kind.TIMBER))
	lines.place(self).visibility_range_end = 60.


func advance(field: Wind,dt: float) -> void:
	var eye := field.player.position
	for flag in _flags:
		var v := field.sample_at(flag.position)
		flag.rotation.y = lerp_angle(flag.rotation.y,atan2(-v.z,v.x),minf(1.,dt*4.))
		flag.rotation.x = .42*sin(field.elapsed*6.+flag.position.x)*minf(v.length(),1.7)
	for i in _crabs.size():
		var crab := _crabs[i]
		var p := _burrows[i]
		if eye.distance_squared_to(p)>900.: continue
		var gust := field.disturbance(crab.position)
		_rush[i] = maxf(_rush[i]-dt,clampf(gust.length()*.54,.0,1.))
		var next := Vector2(p.x+.21*sin(field.elapsed+i)+_rush[i]*.57,p.z+.16*cos(i*2.1+field.elapsed*.83))
		crab.position = paths.ground(next)
		crab.rotation.y = i*.58+.2*sin(field.elapsed)


func _doorsteps() -> void:
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.emission_enabled = true
	glow.emission = Color("ff9939")
	glow.emission_energy_multiplier = .72
	for i in paths.tracks.size():
		var track := paths.tracks[i]
		var end := track.sample_baked(track.get_baked_length())
		var outward := track.sample_baked(track.get_baked_length()-1.5)-end
		if i==4:
			continue
		var root := Node3D.new()
		add_child(root)
		root.position = end
		root.rotation.y = atan2(outward.x,outward.z)
		var walls := Shapes.new()
		var trim := Shapes.new()
		var width := 1.86 if i==3 else 2.5+.24*cos(i*1.3)
		var color: Color = [POPPY,TEAL,Color("b97a49"),Color("546779")][i%4]
		var level := paths.floor_height(root,width)
		root.set_meta(&"floor",Vector2(width,level))
		root.set_meta(&"height",2.56 if i>1 else 3.21)
		var base := Vector3(0,level,-2.62)
		Houses._house(root,walls,trim,base,color,width,2.56 if i>1 else 3.21,true,paths.occupants.get(Vector2i(i,-1),1))
		var panes := Shapes.new()
		panes.oval(Vector3.ZERO,Vector3(.115,.19,.115),Color("ffdb7c"))
		var light := panes.place(root,base+Vector3(.73,1.92,2.32),glow)
		light.visibility_range_end = 117.
		light.hide()
		windows[i] = light
		var depth := paths.foundation(root,base,width,2.15,3.1)
		walls.box(base-Vector3.UP*(depth*.5),Vector3(width*2.,depth,4.3),Color("817564"))
		for k in 4:
			var p := Vector3(-width+.4*k,.0,.22)
			trim.rod(p-Vector3.UP*.48,p+Vector3.UP*.86,.041,OAK)
		trim.box(Vector3(-width+.6,.68,.22),Vector3(1.34,.13,.053),color)
		for k in 3:
			var pot := Vector3(width-.36*k,.025,-.03)
			trim.rod(pot-Vector3.UP*.19,pot+Vector3.UP*.26,.142,Garden.CLAY,1.12,9)
			_tuft(trim,pot+Vector3.UP*.246,3*k)
		walls.support(root,Surfaces.paint(Surfaces.Kind.LIME))
		trim.place(root).visibility_range_end = 103.
