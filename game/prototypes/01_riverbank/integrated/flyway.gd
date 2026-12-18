extends Node3D

const Year := preload("res://systems/wind/almanac.gd")
const Paths := preload("footpaths.gd")
const Wind := preload("res://systems/wind/wind_system.gd")
const Shape := preload("shapes.gd")
const INK := Color("384251")
const DOWN := Color("f6ecd1")
const BILL := Color("ef913a")
var nursery := 6
var eggs := 0
var young := 0
var adults := 5
var cargo := -1
var _cycle := -1
var _stop := -1
var _field: Wind
var _paths: Paths
var _note: Callable
var _birds: Array[Node3D] = []
var _eggs: Array[Node3D] = []
var _nests: Array[Vector3] = []
var _fright := .0
var lead := Vector3.ZERO
var wake := Vector3.ZERO


func setup(paths: Paths,field: Wind,note: Callable) -> void:
	_paths = paths
	_field = field
	_note = note
	var bird := Shape.new()
	bird.oval(Vector3.ZERO,Vector3(.164,.157,.35),Color("86877e"))
	bird.oval(Vector3(0,-.06,-.07),Vector3(.152,.118,.244),DOWN)
	bird.rod(Vector3(0,0,-.19),Vector3(0,.1,-.57),.091,INK,.63)
	bird.oval(Vector3(0,.105,-.56),Vector3(.09,.096,.124),INK)
	bird.rod(Vector3(0,.09,-.64),Vector3(0,.07,-.79),.048,BILL,.47)
	for side: int in [-1,1]:
		bird.oval(Vector3(.073*side,.091,-.54),Vector3(.022,.05,.066),DOWN)
		bird.oval(Vector3(.077*side,.135,-.598),Vector3.ONE*.013,Color.BLACK)
	bird.triangle(Vector3(-.14,0,.48),Vector3(.14,0,.48),Vector3(0,.11,.14),INK)
	var body := bird.finish()
	var wings: Array[Mesh] = []
	for side: int in [-1,1]:
		var wing := Shape.new()
		for j in 11:
			var root := Vector3(side*(.07+j*.057),.07,-.18+.015*j)
			var tip := root+Vector3(side*(.06+j*.017),-.036,.44-.024*j)
			var tint := Color("b4afa0").lerp(INK,j*.094)
			wing.quad(root,root+Vector3.RIGHT*.097*side,tip+Vector3.RIGHT*.065*side,tip,tint)
		wings.append(wing.finish())
	for i in 10:
		var goose := MeshInstance3D.new()
		goose.mesh = body
		add_child(goose)
		for mesh in wings:
			var wing := MeshInstance3D.new()
			wing.mesh = mesh
			goose.add_child(wing)
		_birds.append(goose)
	for route in [6,7]:
		var track := paths.tracks[route]
		var p := track.sample_baked(3.)
		var edge := p+(track.sample_baked(4.)-p).cross(Vector3.UP).normalized()*1.48
		var ground := paths.ground(Vector2(edge.x,edge.z))
		_nests.append(ground)
		var nest := Shape.new()
		for j in 36:
			var stick := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var a := stick*(.32+.043*sin(j))+Vector3.UP*(.06+.04*cos(j*1.58))
			nest.rod(a,a+stick.cross(Vector3.UP)*.28,.023,Color("b48349").lightened(.24*sin(j)),.67)
		nest.clump(Vector3.ZERO,Vector3(.37,.11,.37),Color("997554"),3.)
		nest.place(self,ground)
	for i in 3:
		var shell := Shape.new()
		shell.oval(Vector3.ZERO,Vector3(.061,.079,.061),DOWN,.26)
		_eggs.append(shell.place(self))


func reset() -> void:
	eggs = 0
	young = 0
	adults = 5
	cargo = -1
	nursery = 6
	_cycle = -1
	_stop = -1
	_fright = 0.


func pass_time(hour: float,food: float,lake: float,marsh: float) -> int:
	var year := floori(hour/Year.YEAR)
	var h := fposmod(hour,Year.YEAR)
	if year!=_cycle:
		if _cycle>=0: adults = clampi(adults-1+young,2,7)
		_cycle = year
		young = 0
		eggs = 0
		var air := _field.climate
		var lake_ice := air.snow[air.slot(_paths.water[6])]
		var marsh_ice := air.snow[air.slot(_paths.water[7])]
		nursery = 6 if lake+.24*cos(year*2.4)-lake_ice>marsh-marsh_ice else 7
		_stop = -1
	var stage := PackedFloat32Array([12.,19.,35.,62.,105.,122.,134.]).bsearch(h,false)
	if stage==_stop: return -1
	_stop = stage
	match stage:
		0: return 32
		1: return 0
		6: return 28
		2: return 24
		3:
			eggs = clampi(roundi(food*2.),0,3)
			return nursery*4
		4:
			var pond := _paths.water[nursery]
			var shelter := 1.-.36*_field.climate.rainfall(pond)
			young = mini(eggs,ceili(food*2.*shelter))
			eggs = 0
		5: return nursery*4
		7: return 16
	return -1


func _route(h: float) -> Vector3:
	var sea := _paths.water[4]
	var lake := _paths.water[6]
	var marsh := _paths.water[7]
	var home := _paths.water[nursery]
	var start := _paths.water[0]
	var lower := _paths.water[8]
	if h<5.: return sea
	if h<12.: return sea.lerp(lower,(h-5.)/7.)
	if h<15.5: return lower.lerp(start,(h-12.)/3.5)
	if h<26.: return start.lerp(lake,(h-15.5)/10.5)
	if h<29.: return lake
	if h<35.: return lake.lerp(home,(h-29.)/6.)
	if h<105.: return home
	if h<119.: return home.lerp(start,(h-105.)/14.)
	if h<125.: return start.lerp(marsh,(h-119.)/6.)
	if h<129.: return marsh
	if h<142.: return marsh.lerp(sea,(h-129.)/13.)
	return sea


func advance(dt: float,hour: float) -> void:
	var h := fposmod(hour,Year.YEAR)
	var p := _route(h)
	var travel := (_route(h+.006)-p)/.36
	var flying := travel.length_squared()>.001
	var rise := smoothstep(5.,6.,h)*(1.-smoothstep(25.,26.,h))+smoothstep(105.,106.,h)*(1.-smoothstep(124.,125.,h))+smoothstep(129.,130.,h)*(1.-smoothstep(141.,142.,h))
	if nursery==7: rise += smoothstep(29.,30.,h)*(1.-smoothstep(34.,35.,h))
	var t := _field.elapsed
	for i in _eggs.size():
		_eggs[i].visible = i<eggs
		_eggs[i].position = _nests[nursery-6]+Vector3(.112*cos(2.1*i),.145,.112*sin(2.1*i))
	_fright = move_toward(_fright,.0,dt*.32)
	if _field.player.position.distance_squared_to(p)<196.:
		_fright = maxf(_fright,smoothstep(.9,3.8,_field.disturbance(p+Vector3.UP).length()))
	var air := _field.climate.flow(p)
	if flying:
		var ground := _paths.ground(Vector2(p.x,p.z))
		p.y = maxf(p.y,ground.y*rise+p.y*(1.-rise))
	lead = p+Vector3.UP*(.18+rise*(8.3+1.24*sin(t*.64))+_fright*3.6)+air*.38*rise
	if h>14. and h<17.: lead.x += 3.*sin((h-15.5)*2.)
	wake = travel.limit_length(1.)*5.2 if flying else Vector3.ZERO
	var near := lead.distance_squared_to(_field.player.position)
	visible = near<155.*155. or (eggs>0 and _nests[nursery-6].distance_squared_to(_field.player.position)<900.)
	if not visible: return
	if near<324. and flying: _note.call("SKY_LETTER")
	if near<91. and young>0: _note.call("FIRST_WINGS")
	var angle := atan2(-travel.x,-travel.z) if flying else sin(t*.31)*.49
	for i in _birds.size():
		var b := _birds[i]
		b.visible = i<adults+young
		if not b.visible: continue
		var row := ceili(i*.5)
		var side := 1 if i%2 else -1
		var size_now := 1. if i<adults else .42+.56*smoothstep(62.,126.,h)
		b.scale = Vector3.ONE*size_now
		var v := Vector3(row*side*1.39,.13*sin(i+t*1.51),row*1.17)
		var shoal := Vector3(.62*side*sin(i*2.5+t*.29),.032*cos(i+t),i*.43)
		b.position = lead+shoal.lerp(v,rise).rotated(Vector3.UP,angle)
		b.rotation.y = angle
		for j in 2:
			var wing := b.get_child(j) as Node3D
			wing.rotation.z = (1 if j else -1)*lerpf(1.38,.18+.57*sin(t*7.9+i),maxf(_fright,rise))
			wing.scale.x = .19+.81*maxf(rise,_fright)


func snapshot() -> Array:
	return [nursery,eggs,young,adults,cargo,_cycle,_stop]


func restore(row: Array) -> void:
	nursery = row[0]
	eggs = row[1]
	young = row[2]
	adults = row[3]
	cargo = row[4]
	_cycle = row[5]
	_stop = row[6]
