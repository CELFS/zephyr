extends RefCounted

const SKY := Color("486980")
const LIGHT := Color("ffdf9e")
const DEEP := Color("102e3a")
const PAPER := Color("fff1cb")
var _sky := GradientTexture2D.new()
var _water := GradientTexture2D.new()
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
	_wash(_sky,[SKY,Color("efab89")],Vector2.DOWN)
	_wash(_water,[Color("c89178"),Color("1c4554")],Vector2.DOWN)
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


func _bank(c: Control,points: PackedVector2Array,base: float,tint: Color) -> void:
	var path := PackedVector2Array()
	for j in range(points.size()-1):
		var a := points[j]
		var b := points[j+1]
		for k in 18:
			var p := a.cubic_interpolate(b,points[maxi(0,j-1)],points[mini(j+2,points.size()-1)],k/18.)
			p.y += sin(p.x*.24)*.54+sin(p.x*.081)*1.2
			path.append(p)
	path.append(points[-1])
	path.append(Vector2(points[-1].x,base))
	path.append(Vector2(points[0].x,base))
	c.draw_colored_polygon(path,tint)


func _boat(c: Control,p: Vector2,t: float,z: float,offset: float,top: float) -> void:
	for i in 4:
		var r := fmod(.36*t+i*.25,1.)
		var start := p+Vector2(-22.-r*98.,16.+r*12.)
		c.draw_line(start,start+Vector2(44.*r,0),Color(PAPER,.61*(1.-r)),1.6,true)
	c.draw_set_transform(Vector2(offset,top)+p*z,.035*sin(t*1.6),Vector2.ONE*z)
	c.draw_colored_polygon([Vector2(-55,-12),Vector2(-29,14),Vector2(27,14),Vector2(58,-13),Vector2(2,0)],Color("e6ac78"))
	c.draw_colored_polygon([Vector2(-25,-5),Vector2(3,-36),Vector2(24,-6),Vector2(1,3)],PAPER)
	c.draw_colored_polygon([Vector2(-55,-12),Vector2(26,14),Vector2(-29,14)],Color("f9dba5"))
	c.draw_colored_polygon([Vector2(-29,14),Vector2(58,-13),Vector2(27,14)],PAPER)
	c.draw_line(Vector2(-23,17),Vector2(32,17),Color(DEEP,.63),3.,true)
	c.draw_set_transform(Vector2.ZERO)


func paint(c: Control,t: float,opening: float) -> void:
	var w := c.size.x
	var h := c.size.y
	var z := minf(h/720.,w/1050.)
	var top := h-720.*z
	var x := w*.73
	c.draw_texture_rect(_sky,Rect2(0,0,w,top+425.*z),false)
	c.draw_texture_rect(_water,Rect2(0,top+418.*z,w,302.*z),false)
	c.draw_set_transform(Vector2(x,top),0.,Vector2.ONE*z)
	var l := -x/z-20.
	var r := (w-x)/z+20.
	for j in 33:
		c.draw_circle(Vector2(0,280),60.+j*4.,Color(LIGHT,.012))
	c.draw_circle(Vector2(0,280),61.,LIGHT,true,-1.,true)
	for j in 16:
		var y := 97.+j*16.
		var a := 287.*sin(j*13.7)+sin(t*.06+j)*38.
		c.draw_line(Vector2(a,y),Vector2(a+44.+79.*sin(j),y),Color(PAPER,.16),1.+j%4,true)
	_bank(c,[Vector2(l,231),Vector2(l*.62,157),Vector2(l*.33,304),Vector2(-149,277),Vector2(44,366),Vector2(r*.79,248),Vector2(r,264)],421.,Color("ae827d"))
	_bank(c,[Vector2(l,219),Vector2(l*.71,288),Vector2(l*.52,228),Vector2(-163,343),Vector2(21,403),Vector2(r*.8,321),Vector2(r,338)],424.,Color("716678"))
	_bank(c,[Vector2(l,286),Vector2(l*.64,293),Vector2(l*.41,366),Vector2(-147,427),Vector2(-92,440)],443.,Color("384e60"))
	_bank(c,[Vector2(43,451),Vector2(96,414),Vector2(169,400),Vector2(234,411),Vector2(r,370)],454.,Color("294552"))
	for j in 40:
		var a := 198.+j*4.
		var y := 409.-maxf(0.,a-234.)*.33
		var height := 19.+sin(j*82.)*12.
		c.draw_colored_polygon([Vector2(a-7.,y+6.),Vector2(a,y-height),Vector2(a+8.,y+6.)],Color("294552"))
	c.draw_colored_polygon([Vector2(129,409),Vector2(139,322),Vector2(154,322),Vector2(162,409)],DEEP)
	c.draw_rect(Rect2(133,319,27,5),DEEP)
	c.draw_rect(Rect2(138,301,17,17),LIGHT)
	c.draw_colored_polygon([Vector2(131,302),Vector2(146,290),Vector2(162,302)],DEEP)
	c.draw_circle(Vector2(146,310),20.,Color(LIGHT,.13+.09*sin(t)))
	for j in 240:
		var u := j/240.
		var y := 424.+u*296.
		var a := lerpf(l,r,fposmod(j*.618034,1.))+sin(j+t*.53)*7.
		var span := (8.+34.*u)*(1.+cos(j*2.36+t*.32)*.67)
		if y>456. or absf(a)<37.:
			c.draw_line(Vector2(a,y),Vector2(a+span,y),Color(PAPER,.057+.05*sin(j)),.87+u,true)
		if j<95:
			var inset := 143.+u*1477.+sin(u*94.)*19.
			for side: int in [-1,1]:
				var base := 445. if side<0 else 456.
				var edge := Vector2(side*(inset+29.*sin(j*32.3+t*.36)),base+u*367.)
				c.draw_line(edge,edge+Vector2(side*(455.+118.*sin(j*.91)),0),Color(DEEP,.36-u*.84),1.+3.*sin(j)*sin(j),true)
		if j<42:
			var tip := Vector2(146.+sin(j*41.+t)*j*.37,455.+j*1.75)
			c.draw_line(tip,tip+Vector2(8.*sin(j*18.+t),0),Color(DEEP,.42-j*.009),1.5,true)
	for j in 138:
		var u := j/138.
		var a := (19.+u*108.)*sin(j*37.27+t*.47)+sin(j+t)*5.
		var y := 422.+u*282.
		c.draw_line(Vector2(a,y),Vector2(a+(5.+u*24.)*cos(j*7.4+t),y),Color(LIGHT,.8-.6*u),1.+u,true)
	for j in 6:
		var at := Vector2(274.-fposmod(t*17.+j*29.,1200.),167.+sin(t*.27+j)*13.+j*9.)
		var wing := Vector2(9.,-4.+sin(t*3.+j)*4.)
		c.draw_polyline([at+wing*Vector2(-1,1),at,at+wing],DEEP,1.8,true)
	_boat(c,Vector2(-201.+160.*opening+33.*sin(t*.14),523.+2.*sin(t*1.6)),t,z,x,top)
	c.draw_texture_rect(_shade,Rect2(0,0,w*.71,h),false)
