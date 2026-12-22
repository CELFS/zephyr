extends RefCounted

const LIGHT := Color("ffdf9e")
const DEEP := Color("102e3a")
const PAPER := Color("fff1cb")
var _dusk := GradientTexture2D.new()
var _mist := GradientTexture2D.new()
var _shade := GradientTexture2D.new()


func _wash(tex: GradientTexture2D,colors: PackedColorArray,axis: Vector2) -> void:
	var grad := Gradient.new()
	grad.colors = colors
	tex.gradient = grad
	tex.fill_to = axis
	tex.width = 256
	tex.height = 256


func _init() -> void:
	_wash(_dusk,[Color("081d30"),Color("143848"),Color("28585b"),Color("608581"),Color("224e58"),Color("0c2938")],Vector2.DOWN)
	_dusk.gradient.offsets = PackedFloat32Array([.0,.31,.52,.68,.78,1.])
	_wash(_mist,[Color("ffc98993"),Color("f8ce9b00")],Vector2(.98,.5))
	_mist.fill = GradientTexture2D.FILL_RADIAL
	_mist.fill_from = Vector2(.5,.5)
	_wash(_shade,[Color("082532f5"),Color("072b3b00")],Vector2.RIGHT)


func ripples(c: Control,center: Vector2,t: float,opacity: float) -> void:
	for j in 3:
		var u := fposmod(t*.32+j/3.,1.)
		var alpha := sin(u*PI)*opacity
		var radius := 9.+74.*u
		var points := PackedVector2Array()
		for k in 57:
			var angle := TAU*k/56.
			points.append(center+Vector2(cos(angle),.116*sin(angle))*radius)
		c.draw_polyline(points,Color(LIGHT,alpha*.63),1.2,true)
	c.draw_circle(center,2.4+sin(t*2.)*.55,Color(PAPER,opacity))


func prologue(c: Control,rect: Rect2,t: float,answer: float,veil: float) -> void:
	c.draw_texture_rect(_dusk,rect,false,Color(Color.WHITE,veil))
	var center := rect.get_center()
	var horizon := center+Vector2(rect.size.x*(.19+.027*sin(t*.32)),rect.size.y*.18)
	var glow := rect.size*Vector2(1.13,.39)
	c.draw_texture_rect(_mist,Rect2(horizon-glow*.5,glow),false,Color(Color.WHITE,veil))
	for j in 46:
		var seed := float(j)*7.31
		var p := horizon+Vector2(sin(seed)*rect.size.x*.39+sin(t*.38+seed)*13.,cos(seed*2.74)*16.+j*1.6)
		var glint := .5+.5*sin(t*.91+seed)
		c.draw_line(p,p+Vector2(6.+24.*glint,0),Color(LIGHT,veil*glint*.28),1.2,true)
	ripples(c,center+Vector2(0.,46.+answer*76.),t,veil*smoothstep(.55,1.22,t)*(1.-.68*answer))

const RIVER := preload("river_light.png")


func paint(c: Control,t: float,opening: float) -> void:
	var frame := c.size
	var art := RIVER.get_size()
	var extent := art*maxf(frame.x/art.x,frame.y/art.y)
	c.draw_texture_rect(RIVER,Rect2((frame-extent)*Vector2(.68,.55),extent),false)
	c.draw_texture_rect(_shade,Rect2(0,0,frame.x*.76,frame.y),false)
	for i in 44:
		var phase := i*5.51
		var u := fposmod(t*(.013+.004*sin(phase))+phase,1.)
		var y := .55+.33*cos(phase*3.6)+.038*sin(phase+t*.56)
		var light := sin(u*PI)*(.47+.44*sin(t*1.2+phase))
		var at := frame*Vector2(u,y)
		c.draw_circle(at,1.1+light,Color(PAPER,light*.82))
		c.draw_circle(at,4.3,Color(LIGHT,light*.09))
	if opening<1.: c.draw_rect(Rect2(Vector2.ZERO,frame),Color(DEEP,1.-opening))
