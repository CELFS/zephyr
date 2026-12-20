extends "res://systems/water/water_system.gd"

const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const Parts := preload("res://systems/interaction/part_batch.gd")

@export var valley: Valley
@export var plants: Node3D

var _reaches: Array[ArrayMesh] = []
var _bed := ShaderMaterial.new()
var _floating: Array[Parts.Part] = []
var _on_board: Dictionary[Parts.Part, Transform3D] = {}
var _obstacle := PhysicsRayQueryParameters3D.new()
var _boat_start: Transform3D
var _outside_seconds := 0.0


func _ready() -> void:
	_boat_start = boat.global_transform
	var water := valley.get_node("Water") as StaticBody3D
	# Keep the flight floor and ray queries separate from hull contacts.
	water.collision_layer = 4
	water.collision_mask = 0
	field.player.collision_layer = 8
	field.player.set_collision_mask_value(3, true)
	var surface := water.get_node("Surface") as MeshInstance3D
	surface.layers = 2
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	configure(surface, valley.stream_x, Valley.STREAM_HALF_WIDTH, Valley.HALF_LENGTH, Valley.ROW_SPACING)
	if valley.braided:
		_flight_floor(water)
		_horizon(water)
		_material.set_shader_parameter("clear_stream", true)
		var cottage := valley.get_node("Cottage") as Node3D
		var walls := (cottage.get_node("Walls") as MeshInstance3D).get_aabb().size
		var roof := (cottage.get_node("Roof") as MeshInstance3D).get_aabb().size
		_material.set_shader_parameter("to_house",cottage.global_transform.affine_inverse())
		_material.set_shader_parameter("walls",walls)
		_material.set_shader_parameter("roof",Vector3(roof.z,roof.y,roof.x))
		_material.set_shader_parameter("riffles",preload("../integrated/grain.tres"))
		_bed.shader = preload("gravel.gdshader")
		_bed.set_shader_parameter("stones",preload("pebbles.png"))
		_material.set_shader_parameter("stones",preload("pebbles.png"))
		_reaches.append(surface.mesh)
		for section in _reaches:
			if section!=surface.mesh:
				var sheet := MeshInstance3D.new()
				sheet.mesh = section
				sheet.layers = surface.layers
				sheet.material_override = _material
				sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sheet.extra_cull_margin = .25
				water.add_child(sheet)
			# Beyond the shallows the water is opaque, even when viewed from a ridge.
			if section.get_aabb().position.z>185.: continue
			var gravel := MeshInstance3D.new()
			gravel.mesh = section
			gravel.material_override = _bed
			gravel.extra_cull_margin = 1.
			gravel.visibility_range_end = 78.+section.get_aabb().size.length()*.5
			gravel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			water.add_child(gravel)
		_reaches.clear()
	for stone: MeshInstance3D in valley.get_node("Shallows").get_children():
		_weather_stone(stone)
	_weather_stone($Backwater/ShelterStone)
	_obstacle.collision_mask = 1
	_obstacle.exclude = [field.player.get_rid()]
	for batch in plants.get_children():
		if batch is Parts:
			batch.settled.connect(_settled.bind(water))


# Cut the visible shoulders and the hull contact shape from the same rock.
func _weather_stone(stone: MeshInstance3D) -> void:
	if valley.braided:
		const Paint := preload("../integrated/surfaces.gd")
		var base := stone.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
		var shades := PackedColorArray()
		for i in vertices.size():
			var p := vertices[i]
			var flake := sin(p.x*11.+stone.position.x)*cos(p.z*8.+stone.position.z)
			var q := p*(1.+.13*flake+.05*sin(p.y*13.))
			q.y = minf(q.y,.369+.21*p.x-.12*p.z)
			vertices[i] = q
			shades.append(Color("7c766a").lightened(.078+.071*flake))
		base[Mesh.ARRAY_VERTEX] = vertices
		base[Mesh.ARRAY_COLOR] = shades
		var cut := ArrayMesh.new()
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base)
		stone.mesh = cut
		stone.material_override = Paint.paint(Paint.Kind.STONE)
	stone.create_convex_collision()


func _stream_mesh(half_length: float, spacing: float) -> ArrayMesh:
	if not valley.braided:
		return super._stream_mesh(half_length,spacing)
	# A single cross-section spans the two channels. Dry islands occlude the middle.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CUTS := 120
	const CHANNEL_CUTS := 40
	var previous := 0
	var first := 0
	var row := 0
	var z := -half_length
	var start := z
	while z<=2600.:
		var mid := valley.stream_x(z)
		var half := valley.width_at(z)
		var left := mid-half-.24
		var right := mid+half+.24
		var fork := valley.fork_at(z)
		var arm := valley.channel(z,fork) if fork!=Vector4.ZERO else Vector2(mid,0.)
		left = minf(left,arm.x-arm.y-.87)
		right = maxf(right,arm.x+arm.y+.87)
		var base := valley.waterline(z)
		if z>=176.:
			left = -Valley.HALF_WIDTH-38.
			right = Valley.HALF_WIDTH+38.
		var grade := valley.waterline(z-.5)-valley.waterline(z+.5)
		var slope := valley.stream_x(z+.5)-valley.stream_x(z-.5)
		var side_slope := valley.channel(z+.5,fork).x-valley.channel(z-.5,fork).x if arm.y>.1 else slope
		var cuts := CUTS if z>=174. else CHANNEL_CUTS
		for col in cuts+1:
			var x := lerpf(left,right,float(col)/cuts)
			if z>=176.:
				x = lerpf(left,right,float(col-1)/(CUTS-2))
				if col==0 or col==CUTS:
					x = -3200. if col==0 else 3200.
			var distance := valley.shore_distance(x,absf(x-mid)-half,arm)
			if z>=176.:
				distance = valley.water_distance(Vector3(x,base,z))
			# Bake flow once along each cross-section, including the winding side channels.
			var side := arm.y>.1 and absf(x-arm.x)-arm.y<absf(x-mid)-half
			var tangent := side_slope if side else slope
			var rate := clampf(2.6/arm.y,.46,1.18) if side else 1.
			mesh.set_color(Color(clampf(.5+tangent*.15,0.,1.),rate*.8,.0))
			mesh.set_uv(Vector2((x-arm.x)/arm.y if side else (x-mid)/half,z))
			var shallows := 8. if z>Valley.HALF_LENGTH else 3.6
			mesh.set_uv2(Vector2(clampf(1.+distance/shallows,0.,1.),grade))
			mesh.set_normal(Vector3(0,1,grade).normalized())
			mesh.add_vertex(Vector3(x,base,z))
		# Join the narrow channel to the wider bay without a seam.
		if row>0:
			var ratio := cuts/previous
			for col in previous:
				var a := first-previous-1+col
				var b := first+col*ratio
				mesh.add_index(a)
				mesh.add_index(a+1)
				mesh.add_index(b+ratio)
				for k in ratio:
					mesh.add_index(a)
					mesh.add_index(b+k+1)
					mesh.add_index(b+k)
		# Repeat the boundary row exactly so the two reaches share wave phases.
		if z-start>=52. and z<Valley.Country.Isles.EDGE:
			_reaches.append(mesh.commit())
			mesh = SurfaceTool.new()
			mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
			row = 0
			first = 0
			start = z
			continue
		previous = cuts
		first += cuts+1
		row += 1
		if z>=Valley.HALF_LENGTH:
			z += 88. if z>=Valley.Country.Isles.EDGE else 4.
		else:
			z += .25 if absf(z)<33. else (.55 if absf(z)<112. else spacing)
	return mesh.commit()


func _flight_floor(water: StaticBody3D) -> void:
	# The invisible flight floor also catches spray and drifting seeds.
	var floor_shape := water.get_node("Collision") as CollisionShape3D
	var plane := SurfaceTool.new()
	plane.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in Valley.ROW_COUNT:
		var z := row*Valley.ROW_SPACING-Valley.HALF_LENGTH
		for side: int in [-1,1]:
			plane.add_vertex(Vector3(Valley.HALF_WIDTH*side,valley.waterline(z),z))
		if row:
			for j: int in [0,1,3,0,3,2]:
				plane.add_index(2*row-2+j)
	floor_shape.position = Vector3.ZERO
	floor_shape.shape = plane.commit().create_trimesh_shape()
	var sea_floor := CollisionShape3D.new()
	var boundary := WorldBoundaryShape3D.new()
	boundary.plane = Plane(Vector3.UP,Valley.Country.SEA)
	sea_floor.shape = boundary
	water.add_child(sea_floor)


func height_at(point: Vector3) -> float:
	return valley.waterline(point.z)+super.height_at(point)


func set_canopy(mask: Texture2D,span: float) -> void:
	_material.set_shader_parameter("bank_cover",mask)
	_material.set_shader_parameter("cover_span",span)


func set_night(value: float) -> void:
	_bed.set_shader_parameter("elapsed",field.elapsed)
	_bed.set_shader_parameter("sunlight",field.climate.sun*(1.-field.climate.cover))
	_material.set_shader_parameter("night",value)
	_material.set_shader_parameter("rainfall",field.climate.shower*(1.-field.climate.frost))
	_material.set_shader_parameter("winter",field.climate.season.w)


func nearest_channel(point: Vector3) -> Vector2:
	var main := Vector2(valley.stream_x(point.z), valley.width_at(point.z))
	var fork := valley.fork_at(point.z)
	if fork != Vector4.ZERO:
		var arm := valley.channel(point.z, fork)
		if arm.y > 0.1 and absf(point.x - arm.x) - arm.y < absf(point.x - main.x) - main.y:
			return arm
	return main


func across_at(point: Vector3) -> float:
	var route := nearest_channel(point)
	return (point.x - route.x) / route.y


func current_at(point: Vector3) -> Vector3:
	if valley.braided and point.z>181.:
		var sea := Vector3(-.32+.17*cos(point.z*.06),0,.25+.13*sin(point.x*.1))
		var centre := Valley.Country.LIGHT
		if point.z>Valley.HALF_LENGTH:
			var i := Valley.Country.Isles.at(Vector2(point.x,point.z))
			if i>=0:
				var p: Vector2 = Valley.Country.Isles.CENTRES[i]
				centre = Vector3(p.x,Valley.Country.SEA,p.y)
		var offshore := point-centre
		offshore.y = .0
		var shoal := 1.-smoothstep(26.,57.,offshore.length())
		if shoal>.0:
			var radial := offshore.normalized()
			var tangent := radial.cross(Vector3.UP)
			var tide := sin(field.climate.clock*TAU/12.4)
			sea = sea.lerp(sea.slide(radial)+tangent*(.18+.29*tide)+radial*.09,shoal)
		return Vector3.BACK.lerp(sea,smoothstep(181.,244.,point.z))
	var fork := valley.fork_at(point.z)
	if fork != Vector4.ZERO:
		var arm := valley.channel(point.z, fork)
		if arm.y > 0.1 and nearest_channel(point) == arm:
			var tangent := valley.channel(point.z + 0.5, fork).x - valley.channel(point.z - 0.5, fork).x
			var drift := Vector3(tangent, 0, 1) * current_speed * clampf(2.6 / arm.y, 0.46, 1.18)
			var coast := absf(point.x - valley.stream_x(point.z)) - Valley.STREAM_HALF_WIDTH
			return super.current_at(point).lerp(drift, smoothstep(-1.5, 0.15, coast))
	return super.current_at(point)


func set_post_lights(boat_point: Vector3, lamp: Vector3, afloat: bool, lit: bool) -> void:
	_material.set_shader_parameter("mail_boat", Vector3(boat_point.x, boat_point.z, float(afloat)))
	_material.set_shader_parameter("landing_light", Vector3(lamp.x, lamp.z, float(lit)))


var sail_wake := Vector4.ZERO
var punts := PackedVector4Array()


func set_waterfowl(points: PackedVector4Array) -> void:
	if not punts.is_empty():
		points = points+punts
	if sail_wake.w>0.:
		points = points.duplicate()
		points.append(sail_wake)
	_material.set_shader_parameter("fowl", points)
	_material.set_shader_parameter("bird_count", points.size())


func set_shoals(points: PackedVector4Array) -> void:
	_material.set_shader_parameter("shoals", points)
	_material.set_shader_parameter("shoal_count", points.size())


func reset_simulation() -> void:
	_floating.clear()
	_on_board.clear()
	_return_boat()


func _settled(part: Parts.Part, support: CollisionObject3D, water: StaticBody3D) -> void:
	if part.dormant:
		return
	if support == water and part not in _floating:
		_floating.append(part)
	elif support == boat:
		_on_board[part] = boat.global_transform.affine_inverse() * part.pose


func _physics_process(delta: float) -> void:
	_outside_seconds = _outside_seconds + delta if Valley.outside(boat.global_position) else 0.0
	if _outside_seconds >= Valley.RECOVERY_DELAY:
		_return_boat()

	if not _on_board.is_empty():
		_move_cargo()
	if not _floating.is_empty():
		_drift(delta)


func _move_cargo() -> void:
	for part: Parts.Part in _on_board.keys():
		if part.state == Parts.State.RESTING:
			part.pose = boat.global_transform * _on_board[part]
		else:
			_on_board.erase(part)


func floating_parts() -> Array[Parts.Part]:
	return _floating


func _drift(delta: float) -> void:
	for i in range(_floating.size() - 1, -1, -1):
		var part := _floating[i]
		if part.state != Parts.State.RESTING:
			_floating.remove_at(i)
			continue
		if not drift_piece(part,delta):
			_floating.remove_at(i)


func drift_piece(part: Parts.Part,delta: float,waiting := false) -> bool:
	var point := part.pose.origin
	var velocity := current_at(point)
	if part.lasting:
		# The flood runs along the eastern channel. An ebb can miss the harbour entirely.
		if point.z>184. and point.z<289.:
			var tide := .5+.5*sin(_tide_hour*TAU/12.42)
			var track := trade_lane(point.z)
			var tangent := trade_lane(point.z+.5)-trade_lane(point.z-.5)
			var flood := tangent*.87+Vector3.RIGHT*clampf((track.x-point.x)*.14,-.48,.48)
			velocity = velocity.lerp(flood,smoothstep(184.,217.,point.z)*smoothstep(.16,.71,tide))
		if not waiting:
			velocity += field.disturbance(point)*Vector3(.19,0,.19)
	if part.matter:
		var fabric := part.matter
		var lift := clampf(fabric.buoyancy-.38*fabric.load_mass(),.12,1.)
		velocity *= .43+.61*lift
		if not waiting:
			var cross := field.climate.flow(point)
			velocity += Vector3(cross.x,0,cross.z)*(.065*lift*fabric.area)
	var target := point+velocity*delta
	target.y = height_at(target)+.018
	if part.matter:
		target.y += clampf((part.matter.buoyancy-.74)*.057-part.matter.moisture*.024,-.046,.032)
	_obstacle.from = point
	_obstacle.to = target
	if target.z>Valley.HALF_LENGTH and valley.braided and valley.water_distance(target)>=.0: return false
	if absf(across_at(target))>=1. or not get_world_3d().direct_space_state.intersect_ray(_obstacle).is_empty():
		return false
	part.pose.origin = target
	return true


var _tide_hour := 0.


func trade_lane(z: float) -> Vector3:
	return Vector3(lerpf(valley.stream_x(z),41.7,smoothstep(220.,280.,z)),valley.waterline(z),z)


func _return_boat() -> void:
	# Clear only cargo still resting on the hull. A gust may have lifted it away.
	for part: Parts.Part in _on_board:
		if part.state == Parts.State.RESTING:
			part.regrow()
	_on_board.clear()
	boat.global_transform = _boat_start
	boat.linear_velocity = Vector3.ZERO
	boat.angular_velocity = Vector3.ZERO
	boat.reset_physics_interpolation()
	clear_wake()
	_outside_seconds = 0.0



func _horizon(water: Node3D) -> void:
	# Continue the sea behind the headlands without drawing a second surface in the river.
	var sea := SurfaceTool.new()
	sea.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bounds: Rect2 in [Rect2(-3200,-3200,6400,2800),Rect2(-3200,-400,2800,576),Rect2(400,-400,2800,576)]:
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var p := bounds.position+bounds.size*uv
			sea.set_normal(Vector3.UP)
			sea.set_uv(Vector2(0,p.y))
			sea.set_uv2(Vector2.ZERO)
			sea.add_vertex(Vector3(p.x,Valley.Country.SEA,p.y))
	var waterline := MeshInstance3D.new()
	waterline.mesh = sea.commit()
	waterline.material_override = _material
	waterline.layers = 2
	waterline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_child(waterline)
