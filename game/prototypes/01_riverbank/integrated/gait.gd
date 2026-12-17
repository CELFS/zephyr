extends RefCounted

const Shapes := preload("shapes.gd")


static func make(body: Node3D, side: int, hip: float, width: float, cloth: Color, shoe: Color) -> MeshInstance3D:
	var length := hip*.46
	var leg := Shapes.new()
	leg.rod(Vector3.ZERO,Vector3.DOWN*length,width,cloth,.81,9)
	leg.oval(Vector3.DOWN*length,Vector3.ONE*width*.81,cloth)
	var thigh := leg.place(body,Vector3(side*width,hip,0))
	var calf := Shapes.new()
	calf.rod(Vector3.ZERO,Vector3.DOWN*length,width*.79,cloth,.74,9)
	calf.rod(Vector3.DOWN*length*.76,Vector3.DOWN*length*.94,width*.69,cloth.lightened(.075),.97,9)
	var shin := calf.place(thigh,Vector3.DOWN*length)
	var boot := Shapes.new()
	boot.oval(Vector3(0,0,-.063)*hip,Vector3(.108,.079,.191)*hip,shoe)
	boot.oval(Vector3(0,-.054,-.063)*hip,Vector3(.112,.028,.195)*hip,shoe.darkened(.38))
	boot.place(shin,Vector3.DOWN*length)
	return thigh


# Solve the knee from a ground-relative ankle path. Stance covers half a stride.
static func pose(thigh: MeshInstance3D, phase: float, pace: float, hip: float, stride: float, sink: float) -> void:
	var shin := thigh.get_child(0) as MeshInstance3D
	var boot := shin.get_child(0) as MeshInstance3D
	var u := fposmod(phase/TAU+.25,1.)
	var swing := maxf(0.,2.*u-1.)
	var reach := (u-.25 if u<.5 else .25-.5*smoothstep(0.,1.,swing))*stride*pace
	var lift := sin(PI*swing)*hip*.157*pace
	var drop := hip*.92-sink-lift
	var half_angle := acos(clampf(Vector2(drop,reach).length()/(hip*.92),0.,1.))
	thigh.position.y = hip-sink
	thigh.rotation.x = atan2(-reach,drop)+half_angle
	shin.rotation.x = -2.*half_angle
	boot.rotation.x = -thigh.rotation.x-shin.rotation.x-.32*sin(TAU*swing)*pace
