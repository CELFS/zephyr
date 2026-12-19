extends "res://systems/interaction/part_batch.gd"

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Valley := preload("res://prototypes/01_riverbank/flight/valley.gd")
const Response := preload("res://prototypes/01_riverbank/lightweight_objects/wind_response.gd")

@export var response: Response
@export_range(1.0, 60.0) var rest_seconds: float = 9.0

signal recovered(part: Part)

var _frame := 0
var _ray := PhysicsRayQueryParameters3D.new()


func attach(carrier: Node3D, local_pose: Transform3D, color: Color, rng: RandomNumberGenerator) -> void:
	var part := Part.new()
	if Matter.CATALOG.has(name):
		part.matter = Matter.new(Matter.CATALOG[name])
	part.carrier = carrier
	part.attachment = local_pose
	part.pose = carrier.global_transform * local_pose
	part.color = color
	part.phase = rng.randf() * TAU
	part.sensitivity = rng.randf_range(0.65, 1.48)
	parts.append(part)


func prepare(mesh: Mesh, player: CollisionObject3D) -> void:
	_ray.exclude = [player.get_rid()]
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = parts.size()
	var inverse := global_transform.affine_inverse()
	for i in parts.size():
		batch.set_instance_color(i, parts[i].color)
		batch.set_instance_transform(i, inverse * parts[i].pose)
	multimesh = batch


func advance(field: WindSystem, delta: float) -> void:
	_frame += 1
	var eye := field.player.global_position
	var inverse := global_transform.affine_inverse()
	for i in parts.size():
		var part := parts[i]
		if part.dormant:
			continue
		# Distant attached heads can sleep until a moving source approaches.
		if part.state == State.ATTACHED and not part.lasting:
			var distance := eye.distance_squared_to(part.pose.origin)
			if distance > 625.0 or (distance > 144.0 and (i + _frame) % 5 != 0) or (distance>49. and field.count==0 and (i+_frame)%2!=0):
				continue
		part.age += delta
		if part.state == State.AIRBORNE or part.state == State.RESTING:
			# A carried or parked piece belongs to its current until released.
			if part.current == null and Valley.outside(part.pose.origin):
				part.outside_seconds += delta
				if part.outside_seconds >= Valley.RECOVERY_DELAY:
					part.regrow()
					recovered.emit(part)
			else:
				part.outside_seconds = 0.0
		var scale_factor := 1.0
		if part.state == State.ATTACHED or part.state == State.REGROWING:
			part.pose = part.carrier.global_transform * part.attachment
			if part.state == State.REGROWING:
				scale_factor = smoothstep(0.0, 1.4, part.age)
				if part.age >= 1.4:
					part.state = State.ATTACHED
		var wind := field.sample_at(part.pose.origin)
		if part.matter and not part.lasting and field.climate.ready and (part.current or part.state==State.AIRBORNE or part.state==State.RESTING):
			var air := field.climate
			var cell := air.slot(part.pose.origin)
			part.matter.advance(delta,air.state[cell].x,air.sun,wind.length(),false,air.rain[cell],false,air.cold(air.state[cell].x))
		var phase := field.elapsed * 5.0 + part.phase
		match part.state:
			State.ATTACHED, State.RESTING:
				var threshold := response.release_speed * part.sensitivity
				if name==&"Leaves" and part.state==State.ATTACHED:
					threshold *= 1.-.61*field.climate.season.z
				if part.matter and not part.lasting:
					threshold *= 1.+part.matter.moisture*part.matter.uptake*.66+part.matter.ice*.81
				if part.state == State.ATTACHED:
					var tremor := minf(wind.length() / threshold, 1.0)
					part.pose.basis = part.pose.basis.rotated(Vector3.RIGHT, sin(phase * 3.0) * tremor * 0.19)
				if part.state==State.RESTING and part.matter:
					threshold *= part.matter.resistance()
				# Check cover only when a resting piece would actually lift.
				if wind.length() > threshold:
					wind = field.sample_at(part.pose.origin,true,false,true)
				if wind.length() > threshold:
					part.placed = false
					part.travelled = false
					part.state = State.AIRBORNE
					part.age = 0.0
					part.velocity = wind.limit_length(7.0) * 0.46 + Vector3.UP * response.lift_speed / part.sensitivity
					part.velocity += Vector3(cos(part.phase), 0.0, sin(part.phase)) * response.scatter_speed
				elif part.state == State.RESTING and not part.placed and not part.lasting:
					var delay := rest_seconds + part.phase
					scale_factor = 1.0 - smoothstep(delay, delay + 1.0, part.age)
					if part.age >= delay + 1.0:
						part.regrow()
			State.AIRBORNE:
				_drift(part, wind, phase, field.elapsed, delta)
		var pose := part.pose
		pose.basis = pose.basis.scaled(Vector3.ONE * maxf(scale_factor, 0.001))
		multimesh.set_instance_transform(i, inverse * pose)


func _drift(part: Part, wind: Vector3, phase: float, elapsed: float, delta: float) -> void:
	var air := wind.limit_length(8.0)
	var flutter := Vector3(sin(phase), 0.25 * cos(phase), cos(phase * 0.7)) * response.flutter
	var target := air + flutter * (1.0 + air.length() * 0.22) - Vector3.UP * response.fall_speed * part.sensitivity
	target.y += minf(air.length() * 0.23, 1.6)
	var drag := response.drag
	if part.matter:
		var fabric := part.matter
		drag *= clampf(fabric.area/(.84+fabric.load_mass()),.55,1.45)
		target += flutter*fabric.flex*(.42-fabric.moisture)
		if not part.lasting:
			target.y -= fabric.moisture*fabric.uptake*.83
	if not part.draft.is_zero_approx() and part.current==null:
		target = part.draft+air*.16
		drag += 9.
	if part.current != null:
		var flow := part.current.sample(part.pose.origin, part.phase, elapsed)
		var grip := part.current.grip(part.phase)
		target = target.lerp(flow + flutter * 0.45 + air * 0.14, grip)
		drag += 10.0 * grip
	part.velocity = part.velocity.lerp(target, 1.0 - exp(-drag * delta))
	var spin := part.age * response.tumble * part.sensitivity
	var attitude := Basis(Vector3.UP, part.phase + spin) * Basis(Vector3.RIGHT, sin(phase) * response.tumble * 0.36)
	# A shrinking flower head passes its scale to the petal until it comes loose.
	part.pose.basis = part.pose.basis.orthonormalized().slerp(attitude, 1.0 - exp(-7.0 * delta))

	# Sweep only moving pieces against the world and passing bodies.
	_ray.from = part.pose.origin
	_ray.to = _ray.from + part.velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		part.pose.origin = _ray.to
		return
	var normal: Vector3 = hit.normal
	part.pose.origin = hit.position + normal * response.clearance
	if normal.y > 0.5:
		part.current = null
		part.state = State.RESTING
		part.age = 0.0
		part.velocity = Vector3.ZERO
		part.pose.basis = Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, part.phase)
		part.placed = normal.y>.85 and hit.collider.is_in_group(&"rest_surface")
		settled.emit(part, hit.collider)
	else:
		var tangent := part.velocity.slide(normal)
		if part.matter and not part.current:
			var softness := part.matter.flex
			var grip := clampf(.12+.42*softness+.31*part.matter.moisture,.0,.85)
			var rebound := maxf(.0,-part.velocity.dot(normal)-.4)*(.32-.29*softness)
			part.velocity = tangent*(1.-grip)+normal*rebound
		else:
			part.velocity = tangent
