extends RefCounted

const Art := preload("herb_art.gd")
const Shape := preload("shapes.gd")
const Wild := preload("verge_art.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
enum Layer { LOAM, SHOOT, FLOWERS, CAP, TREE, DEW, SEED }
const LIMITS := [256,384,288,224,104,512,160]
var batches: Array[MultiMesh] = []
var counts := PackedInt32Array()


func _leaf(s: Shape,p: Vector3,d: Vector3,wide: float,tone: Color) -> void:
	var side := d.cross(Vector3.UP).normalized()*wide
	var fold := p+d*.41+Vector3.UP*wide*.62
	for sign_v in [-1.,1.]:
		var edge := p+d*.48+side*float(sign_v)
		s.triangle(p,edge,fold,tone)
		s.triangle(fold,edge,p+d,tone.lightened(.19))
	s.rod(p,fold,.003,Color("d3db83"),.29,3)


func _mesh(kind: int) -> Mesh:
	var s := Shape.new()
	match kind:
		Layer.LOAM:
			s.oval(Vector3.ZERO,Vector3(.17,.049,.12),Color("754c38"),.07,7)
			for j in 6:
				var p := Vector3(.12,.026,0).rotated(Vector3.UP,2.4*j)
				s.oval(p,Vector3(.055,.027,.05),Color("819546"),.12,4)
				s.rod(p,p*.76-Vector3.UP*(.09+.06*sin(j*4.)),.008,Color("bb8857"),.26,3)
		Layer.SHOOT:
			for j in 7:
				var d := Vector3(.13+.053*sin(j),.064+.021*j,0).rotated(Vector3.UP,2.4*j)
				_leaf(s,Vector3.ZERO,d,.053,Color("679942").lightened(.038*j))
		Layer.FLOWERS:
			for j in 3:
				var tip := Vector3(.083,.29+.067*sin(j*4.),0).rotated(Vector3.UP,2.4*j)
				s.rod(Vector3.ZERO,tip,.006,Color("82aa57"),.63,4)
				for k in 7:
					var d := Vector3(.07,.022+.015*cos(k),0).rotated(Vector3.UP,k*TAU/7.)
					var edge := d.cross(Vector3.UP)*.31
					s.quad(tip,tip+d*.68+edge,tip+d,tip+d*.68-edge,Color.WHITE)
				s.oval(tip+Vector3.UP*.013,Vector3(.026,.018,.026),Color("ffbc45"),0.,5)
		Layer.CAP:
			for j in 3:
				var p := Vector3(.079,0,0).rotated(Vector3.UP,j*2.4)
				var top := p+Vector3.UP*(.095+.043*j)
				s.rod(p,top,.021,Color("fff3da"),.62)
				s.oval(top,Vector3(.079,.049,.079),Color("c56639"),.14,6)
				s.oval(top+Vector3(.022,.044,.012),Vector3.ONE*.013,Color("ffe6a9"),0.,4)
		Layer.TREE:
			var fork := Vector3(.072,.72,0)
			s.rod(Vector3.ZERO,fork,.066,Color("805339"),.51)
			for j in 5:
				var p := fork+Vector3(.34-.04*j,.13*j-.11,0).rotated(Vector3.UP,j*2.4)
				s.rod(fork*(.47+.12*j),p,.029,Color("946543"),.39,4)
				s.clump(p,Vector3(.35,.27,.32),Color("74934b").lightened(j*.071),j*2.4)
		Layer.DEW:
			s.oval(Vector3.ZERO,Vector3(.016,.023,.016),Color("dbf9ff"),0.,4)
		Layer.SEED:
			s.oval(Vector3.ZERO,Vector3(.018,.044,.018),Color("b87a36"),.16,5)
			for j in 6:
				var d := Vector3(.044,.081,0).rotated(Vector3.UP,TAU*j/6.)
				s.rod(Vector3.UP*.021,d,.004,Color("fffad9"),.37,3)
	return s.finish(Wild.foliage())


func setup(parent: Node3D) -> void:
	for k in LIMITS.size():
		batches.append(Art.batch(parent,_mesh(k),LIMITS[k]))
		counts.append(0)


func begin() -> void:
	counts.fill(0)


func put(layer: Layer,p: Vector3,shape: Basis,size_m: float,tint := Color.WHITE) -> void:
	var n := counts[layer]
	if size_m<.012 or n>=batches[layer].instance_count: return
	batches[layer].set_instance_transform(n,Transform3D(shape.scaled_local(Vector3.ONE*size_m),p))
	batches[layer].set_instance_color(n,tint)
	counts[layer] += 1


func finish() -> void:
	for k in batches.size(): batches[k].visible_instance_count = counts[k]
