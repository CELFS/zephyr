extends "../lightweight_objects/drifting_parts.gd"

const River := preload("riverbank_water.gd")
const Plants := preload("../lightweight_objects/riverbank_plants.gd")
@onready var garden: Plants = get_parent() as Plants
signal landed(point: Vector3)
const POOL := 288

@export var river: River
var _rng := RandomNumberGenerator.new()
var _next := 0
var _delay := 0.0


func _ready() -> void:
	_rng.seed = 206
	response = Response.new()
	response.drag = 3.5
	response.fall_speed = 3.4
	response.flutter = 0.07
	response.clearance = 0.015
	response.tumble = 0.55
	var bead := SphereMesh.new()
	bead.radius = 0.036
	bead.height = 0.086
	bead.radial_segments = 6
	bead.rings = 3
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("80dce9")
	glass.roughness = 0.13
	glass.metallic_specular = .29
	bead.material = glass
	for i in POOL:
		attach(self, Transform3D(Basis.IDENTITY, Vector3.DOWN * 6), Color.WHITE, _rng)
		parts[i].dormant = true
	prepare(bead, river.field.player)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	settled.connect(_splash)
	recovered.connect(_splash.bind(null))
	_rng.seed = 207


func reset_simulation() -> void:
	super.reset_simulation()
	for part in parts:
		part.dormant = true
	_next = 0
	_delay = 0.0
	_rng.seed = 207


func _splash(part: Part, support: CollisionObject3D) -> void:
	if support:
		landed.emit(part.pose.origin)
	if support == river.valley.get_node("Terrain"):
		garden.water_soil(part.pose.origin)
	part.dormant = true
	part.regrow()


func _physics_process(delta: float) -> void:
	var field := river.field
	_delay -= delta
	if _delay <= 0.0:
		_delay = 0.055
		for i in range(field.swirl_count, field.count):
			var region := field.regions[i]
			var base := river.valley.waterline(region.z)
			if absf(region.y-base) >= region.w:
				continue
			var point := Vector3(region.x,base+.05,region.z)
			if point.z>Valley.HALF_LENGTH and river.valley.braided:
				if point.z>Valley.Country.Isles.EDGE or river.valley.water_distance(point)>-.3: continue
			elif absf(river.across_at(point)) > 0.97 or absf(point.z) > Valley.HALF_LENGTH:
				continue
			var air := field.sample_at(point, false)
			if air.length_squared() > 5.0:
				_scatter(point, air)
				break
	advance(field, delta)


func _scatter(point: Vector3, air: Vector3) -> void:
	var emitted := 0
	for i in POOL:
		var part := parts[_next]
		_next = (_next + 1) % POOL
		if not part.dormant:
			continue
		var outward := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		var origin := point + outward * _rng.randf_range(0.08, 0.58)
		if origin.z>Valley.HALF_LENGTH and river.valley.braided:
			if river.valley.water_distance(origin)>=.0: continue
		elif absf(river.across_at(origin)) >= 0.98:
			continue
		part.dormant = false
		part.lift(null)
		part.pose = Transform3D(Basis.IDENTITY, origin)
		part.velocity = air.limit_length(6.0) * 0.39 + outward * _rng.randf_range(0.6, 2.2)
		part.velocity.y = _rng.randf_range(2.3, 4.6) + minf(air.length() * 0.32, 2.0)
		emitted += 1
		if emitted >= 12:
			break
