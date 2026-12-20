extends RefCounted

const S := preload("shapes.gd")
const Paint := preload("surfaces.gd")
const Art := preload("wind_game_art.gd")
const Bark := Color("725140")
const Moss := Color("7f9f44")
const Shell := Color("f2a078")
const Foam := Color("8adace")
const Stone := Color("526872")
const Bloom := Color("ffe2b2")


static func glow(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = .64
	return mat


static func paper(parent: Node3D) -> Node3D:
	var bird := Node3D.new()
	parent.add_child(bird)
	for side: int in [-1,1]:
		var wing := S.new()
		var tip := Vector3(.49*side,.14,.13)
		var fold := Vector3(.27*side,.02,.15)
		wing.triangle(Vector3.FORWARD*.13,tip,fold,Art.Red)
		wing.triangle(Vector3.FORWARD*.13,fold,Vector3.BACK*.18,Art.Silk)
		wing.triangle(tip,fold,Vector3(.36*side,.01,.27),Art.Gold)
		Art.painted(wing,bird,Vector3.ZERO)
	var s := S.new()
	for side: int in [-1,1]:
		var mid := Vector3(.065*side,.015,0)
		s.triangle(mid,Vector3(0,-.092,.05),Vector3(0,.18,-.22),Art.Silk)
		s.triangle(mid,Vector3(0,-.092,.05),Vector3(0,.12,.42),Art.Red)
	s.triangle(Vector3(0,.18,-.22),Vector3(0,.118,-.35),Vector3(0,.081,-.162),Art.Gold)
	Art.painted(s,bird,Vector3.ZERO)
	return bird


static func post(root: Node3D) -> Node3D:
	var bark := S.new()
	var moss := S.new()
	for j in 5:
		var z := (j-2)*.89
		var height := 2.5+.23*cos(j*3.)
		for side: int in [-1,1]:
			var foot := Vector3(side*2.1,-1.,z)
			var crown := Vector3(.0,height,z+.16)
			bark.bough([foot,foot+Vector3(-.24*side,2.,.22),Vector3(1.19*side,height-.18,z),crown],[.63,.44,.52,.49],Bark.lightened(.043*j))
			if j%2==0:
				bark.bough([foot+Vector3(2.*side,.47,.38),foot+Vector3(side*.8,1.23,.39),foot+Vector3(-.23*side,1.65,0)],[.12,.29,.35],Bark)
			for k in 5:
				var p := crown+Vector3(side*(.14+k*.25),.47-.037*k,z*.12)
				moss.oval(p,Vector3(.34,.2,.53),Moss.lightened(.041*k),.0,6)
				if absf(z)>1. and k>=2:
					var tip := p+Vector3(.08,-.94-.44*sin(k*8.+j),signf(z)*.57)
					moss.rod(p,tip,.016,Moss)
					for l in 5:
						var a := p.lerp(tip,.54+l*.11)
						moss.triangle(a,a+Vector3(.13,.04,.06),a+Vector3(.11,-.14,0),Moss.lightened(.14))
	bark.support(root,Paint.paint(Paint.Kind.BARK))
	Art.painted(moss,root,Vector3.ZERO)
	var box := S.new()
	box.rod(Vector3.DOWN*.61,Vector3.UP*.85,.127,Bark,1.,7)
	box.box(Vector3.UP*.91,Vector3(.91,.54,.58),Art.Red)
	box.box(Vector3.UP*1.22,Vector3(1.04,.09,.71),Bark)
	box.box(Vector3(0,.98,.298),Vector3(.68,.073,.027),Art.Ink)
	box.quad(Vector3(-.275,.98,.314),Vector3(.275,.98,.314),Vector3(.275,.87,.49),Vector3(-.275,.87,.49),Art.Silk)
	box.oval(Vector3(0,.91,.431),Vector3.ONE*.046,Art.Gold,0,6)
	Art.painted(box,root,Vector3.ZERO)
	var letters := S.new()
	for j in 11:
		var a := Vector3(cos(j*2.4)*1.31,1.29+.51*sin(j*1.24),sin(j*2.4)*1.53)
		var side := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*.16
		letters.rod(a,Vector3(a.x,2.54,a.z),.008,Art.Reed)
		letters.quad(a-side,a+side,a+side+Vector3.UP*.22,a-side+Vector3.UP*.22,Art.Silk)
		letters.triangle(a-side+Vector3.UP*.22,a+side+Vector3.UP*.22,a+Vector3.UP*.09,Shell)
	return Art.painted(letters,root,Vector3.ZERO)


static func pool(root: Node3D) -> Node3D:
	var reeds := S.new()
	for j in 66:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/66.)
		if absf(axis.x)<.33: continue
		var p := axis*(2.74+.33*sin(j*5.))-Vector3.UP*.88
		var tip := p+Vector3.UP*(3.44+.61*cos(j*3.1))-axis*.6
		reeds.rod(p,tip,.043,Color("aab45d"),.35,4)
		reeds.rod(tip,tip+Vector3.UP*.34,.058,Bark,.89,6)
		for k in 4:
			var start := p.lerp(tip,.22+k*.11)
			var end := start+Vector3.UP*.95+axis*(.61 if k%2 else -.61)
			reeds.triangle(start,start+axis.cross(Vector3.UP)*.16,end,Moss.lightened(.045*k))
	for j in 12:
		var p := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(.94+.79*absf(sin(j*5.3)))+Vector3.UP*.046
		reeds.oval(p,Vector3(.39,.036,.31),Color("498356"),.0,8)
	Art.painted(reeds,root,Vector3.ZERO)
	var bud := S.new()
	bud.oval(Vector3.UP*.14,Vector3(.19,.22,.19),Bloom)
	Art.painted(bud,root,Vector3.ZERO)
	var flowers := Node3D.new()
	root.add_child(flowers)
	for i in 6:
		var at := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(1.47 if i else .0)
		var flower := Art.bloom(flowers,at+Vector3.UP*.06,Bloom if i%2 else Shell)
		if i: flower.scale = Vector3.ONE*.42
	return flowers


static func cave(root: Node3D) -> Node3D:
	var rock := S.new()
	var shells := S.new()
	for j in 4:
		var z := (j-1.5)*1.36
		for side: int in [-1,1]:
			var p := Vector3(side*2.93,.13,z)
			rock.clump(p,Vector3(1.32,3.35,1.68),Stone.lightened(.026*j),j+side)
			rock.clump(p*.82+Vector3.UP*2.05,Vector3(1.49,1.4,1.86),Stone,j)
		rock.clump(Vector3(0,3.21,z),Vector3(2.96,1.29,1.58),Stone.lightened(.075),j*.3)
	rock.support(root,Paint.paint(Paint.Kind.STONE))
	for j in 33:
		var p := Vector3((1.78+.21*sin(j))*(1 if j%2 else -1),.26+.24*sin(j*1.8),sin(j*2.4)*2.38)
		shells.oval(p,Vector3(.18,.24,.27),Shell if j%3 else Bloom,.14,6)
	Art.painted(shells,root,Vector3.ZERO)
	var pearls := S.new()
	# A small folded bird hangs above the tide line.
	var bird := Vector3(1.43,1.44,-.07)
	pearls.rod(bird,bird+Vector3.UP*.94,.009,Art.Reed)
	for side: int in [-1,1]:
		var tip := bird+Vector3(-.08,.32,.33*side)
		pearls.triangle(bird,tip,bird+Vector3(0,.02,-.26),Art.Red)
	pearls.triangle(bird,bird+Vector3(0,.27,-.17),bird+Vector3(0,.17,-.34),Art.Silk)
	pearls.box(bird+Vector3(.0,-.06,.0),Vector3(.032,.16,.23),Art.Silk)
	for j in 36:
		var t := TAU*j/36.
		var p := Vector3(1.36*cos(t),.22+.14*sin(5.*t),1.78*sin(t))
		pearls.oval(p,Vector3.ONE*(.048+.022*cos(j)),Foam,0,5)
	return pearls.place(root,Vector3.ZERO,glow(Foam))


static func crab(parent: Node3D) -> Node3D:
	var s := S.new()
	s.oval(Vector3(0,.15,0),Vector3(.23,.14,.23),Art.Red)
	for j in 13:
		var p := Vector3(.0,.376,.0)+Vector3(.0,.28,.0).rotated(Vector3.RIGHT,j*.65)*(1.-j*.064)
		s.oval(p,Vector3(.23,.13,.13)*(1.-.042*j),Bloom if j%3 else Shell,.0,7)
	var crab := Art.painted(s,parent,Vector3.ZERO)
	for side: int in [-1,1]:
		var legs := S.new()
		for j in 3:
			var knee := Vector3(side*.23,.075,j*.163-.17)
			legs.rod(Vector3.ZERO,knee,.034,Shell)
			legs.rod(knee,knee+Vector3(side*.064,-.198,.035),.032,Art.Red,.35)
		legs.oval(Vector3(side*.18,.04,-.308),Vector3(.11,.109,.13),Art.Red)
		legs.rod(Vector3.FORWARD*.15,Vector3(side*.062,.18,-.26),.025,Shell)
		legs.oval(Vector3(side*.062,.18,-.26),Vector3.ONE*.04,Art.Ink,0,6)
		Art.painted(legs,crab,Vector3(side*.119,.135,0))
	return crab


static func spiral(parent: Node3D,count: int,tint: Color) -> MeshInstance3D:
	var s := S.new()
	for j in count:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,2.4*j)
		var p := ray*(.46+.24*sin(j*1.71))+Vector3.UP*(j*1.26/count-.63)
		s.oval(p,Vector3(.06,.025,.077),tint,.64*j,5)
		s.triangle(p,p+Vector3.UP*.089,p+ray*.164,Art.Silk)
	return s.place(parent,Vector3.ZERO,glow(tint))
