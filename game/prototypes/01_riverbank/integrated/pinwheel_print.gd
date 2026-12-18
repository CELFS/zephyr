extends RefCounted

const Stitches := preload("wind_stitches.gd")
const Shape := preload("shapes.gd")
const Art := preload("garden_craft.gd")
const LIMIT := 3
var lines: Array[PackedVector2Array] = []
var ink := PackedColorArray()
var date := -1.
var cloth := PackedByteArray()
var paper := MeshInstance3D.new()
var _radius := 1.


func setup(rotor: MeshInstance3D,radius: float) -> void:
	_radius = radius
	rotor.add_child(paper)
	paper.position.z = .28
	paper.visibility_range_end = 110.
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func add(line: Stitches.Stroke) -> void:
	if date>=line.born: return
	date = line.born
	var size := line.bounds.size
	var axes := [0,1,2]
	axes.sort_custom(func(a: int,b: int) -> bool: return size[a]>size[b])
	var points := PackedVector2Array()
	var span := maxf(.001,size[axes[0]])
	for p in line.points:
		var local := (p-line.bounds.get_center())/span
		points.append(Vector2(local[axes[0]],local[axes[1]]))
	if lines.size()>=LIMIT:
		lines.pop_front()
		ink.remove_at(0)
	lines.append(points)
	ink.append(line.tone(floori(line.points.size()*.5)))
	_build()


func _build() -> void:
	if lines.is_empty():
		paper.mesh = null
		cloth = PackedByteArray()
		return
	var image := Image.create(160,96,false,Image.FORMAT_RGB8)
	image.fill(Color("283d56"))
	var bundle := Shape.new()
	for j in lines.size():
		var line := lines[j]
		for side in 4:
			var angle := side*PI*.5+j*.26
			var prev := Vector2.ZERO
			for k in line.size():
				var next := (Vector2(.56,0)+line[k]*Vector2(.63,.76)).rotated(angle)
				if k>0 and next.distance_squared_to(prev)>.000001:
					var edge := (next-prev).orthogonal().normalized()*.018
					var z := .008*j
					bundle.quad(Vector3(prev.x-edge.x,prev.y-edge.y,z)*_radius,Vector3(prev.x+edge.x,prev.y+edge.y,z)*_radius,Vector3(next.x+edge.x,next.y+edge.y,z)*_radius,Vector3(next.x-edge.x,next.y-edge.y,z)*_radius,ink[j])
					var steps := maxi(1,ceili(prev.distance_to(next)*43.))
					for n in steps:
						var pixel := Vector2i(80,48)+Vector2i(prev.lerp(next,(n+1.)/steps)*43.)
						image.fill_rect(Rect2i(pixel-Vector2i.ONE,Vector2i(3,3)),ink[j])
				prev = next
	for x in [15,142]:
		for y in 12: image.fill_rect(Rect2i(x,4+y*8,3,4),Art.LINEN)
	paper.mesh = bundle.finish()
	cloth = image.get_data()


func snapshot() -> Array:
	return [date,lines,ink]


func restore(data: Array) -> void:
	lines.clear()
	ink = PackedColorArray()
	date = -1.
	if not data.is_empty():
		date = data[0]
		lines.assign(data[1])
		ink = data[2]
	_build()
