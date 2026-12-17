extends Node3D

const Shapes := preload("shapes.gd")
const BOOT := Color("362923")
const SKIN := Color("b97a55")
const SHIRT := Color("e8d6b3")
var chest: MeshInstance3D
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var parcel: MeshInstance3D
var stride := 0.


func dress(keeper: bool) -> void:
	var coat := Color("375262") if keeper else Color("885039")
	var hair := Color("87766a") if keeper else Color("3f3027")
	var vest := Shapes.new()
	vest.rod(Vector3.DOWN*.16,Vector3.UP*.44,.241,coat,.83,14)
	vest.rod(Vector3.UP*.049,Vector3.UP*.108,.246,BOOT,.94,14)
	vest.rod(Vector3.UP*.405,Vector3.UP*.556,.104,SKIN,1.,10)
	vest.rod(Vector3.UP*.411,Vector3.UP*.48,.175,SHIRT,.79,12)
	vest.oval(Vector3(0,.666,-.018),Vector3(.139,.189,.143),SKIN,.07,16)
	vest.oval(Vector3(0,.739,.028),Vector3(.153,.158,.148),hair,.18,16)
	vest.oval(Vector3(0,.642,-.156),Vector3(.023,.035,.029),SKIN)
	if keeper:
		vest.oval(Vector3(0,.816,0),Vector3(.168,.095,.177),coat)
		vest.oval(Vector3(0,.784,-.141),Vector3(.139,.022,.116),BOOT)
		vest.oval(Vector3(0,.573,-.093),Vector3(.103,.088,.076),hair)
	else:
		vest.oval(Vector3(0,.83,.132),Vector3(.105,.097,.101),hair)
		vest.box(Vector3(0,.105,-.229),Vector3(.295,.594,.032),Color("476e71"))
		for j in 3:
			vest.box(Vector3(0,-.132+.044*j,-.247),Vector3(.29,.013,.012),SHIRT)
	for side: int in [-1,1]:
		vest.oval(Vector3(side*.057,.681,-.147),Vector3(.016,.011,.009),BOOT)
		vest.oval(Vector3(side*.133,.657,0),Vector3(.032,.047,.029),SKIN)
		var arm := Shapes.new()
		arm.rod(Vector3.ZERO,Vector3(0,-.307,.031),.096,SHIRT,.76,8)
		arm.rod(Vector3(0,-.295,.031),Vector3(0,-.538,-.14),.073,SKIN,.64,9)
		arm.oval(Vector3(0,-.548,-.14),Vector3(.059,.088,.053),SKIN,.45)
		arm.oval(Vector3(0,-.256,.026),Vector3(.088,.069,.09),SHIRT)
		arms.append(arm.place(self,Vector3(side*.201,1.22,0)))
		var leg := Shapes.new()
		leg.rod(Vector3.ZERO,Vector3.DOWN*.718,.113,Color("454044"),.62,9)
		leg.oval(Vector3(0,-.707,-.034),Vector3(.084,.072,.152),BOOT)
		legs.append(leg.place(self,Vector3(side*.108,.79,0)))
	chest = vest.place(self,Vector3.UP*.83)
	var bundle := Shapes.new()
	bundle.box(Vector3.ZERO,Vector3(.43,.168,.291),Color("bd8052") if keeper else Color("376b9d"))
	bundle.box(Vector3.ZERO,Vector3(.036,.174,.303),SHIRT)
	parcel = bundle.place(self,Vector3(0,1.01,-.404))


func work(point: Vector3, aim: Vector3, t: float, delta: float, waving: bool, loaded: bool) -> void:
	var walking := position.distance_to(point)>.03
	var direction := (point if walking else aim)-position
	if direction.length_squared()>.001:
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),minf(1.,delta*6.))
	position = position.move_toward(point,delta*.92)
	if walking:
		stride += delta*6.9
	var step := sin(stride) if walking else 0.
	chest.position.y = .83+.026*absf(step)+.006*sin(t*2.)
	chest.rotation.x = -.08 if walking else -.123-.073*sin(t*2.4)
	for i in 2:
		legs[i].rotation.x = step*(.38 if i else -.38)
		arms[i].rotation.x = 1.02 if loaded else (.48 if i else -.48)*step
		if not walking and not loaded:
			arms[i].rotation.x = .73+.29*sin(t*3.+i)
	if waving:
		arms[1].rotation.x = 2.53+.32*sin(t*6.)
	parcel.visible = loaded and not waving
