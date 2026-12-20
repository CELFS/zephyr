extends RefCounted

# Ground samples are spaced in metres. Each step transports heat, vapour,
# condensed water and ground moisture from the previous field.
const Year := preload("almanac.gd")
const CLOUD_BASE := 48.
const CLOUD_TOP := 69.
const WIDTH := 33
const ROWS := 33
const SIZE := WIDTH*ROWS
const CELL := 25.
const HALF := Vector2(16.,16.)
var terrain := PackedVector4Array()
var slope := PackedVector2Array()
var state := PackedVector4Array()
var _next := PackedVector4Array()
var velocity := PackedVector3Array()
var season := Vector4(1,0,0,0)
var snow := PackedFloat32Array()
var frost := .0
var rain := PackedFloat32Array()
var cover := .0
var mist := .0
var shower := .0
var sun := .0
var clock := .0
var ready := false
var offshore_floor: Callable


func _init() -> void:
	terrain.resize(SIZE)
	snow.resize(SIZE)
	slope.resize(SIZE)
	state.resize(SIZE)
	_next.resize(SIZE)
	velocity.resize(SIZE)
	rain.resize(SIZE)


func position(i: int) -> Vector3:
	return Vector3((i%WIDTH-HALF.x)*CELL,terrain[i].x,(floori(float(i)/WIDTH)-HALF.y)*CELL)


# Cloud decks follow the regional relief. Round-to-cell heights jump along ridges.
func altitude(p: Vector3) -> float:
	if p.z>HALF.y*CELL and offshore_floor.is_valid():
		return p.y-float(offshore_floor.call(Vector2(p.x,p.z)))
	var x := clampf(p.x/CELL+HALF.x,0.,WIDTH-1.001)
	var z := clampf(p.z/CELL+HALF.y,0.,ROWS-1.001)
	var i := floori(z)*WIDTH+floori(x)
	var u := x-floorf(x)
	return p.y-lerpf(lerpf(terrain[i].x,terrain[i+1].x,u),lerpf(terrain[i+WIDTH].x,terrain[i+WIDTH+1].x,u),z-floorf(z))


func falling(p: Vector3) -> float:
	return rainfall(p)*(1.-smoothstep(CLOUD_BASE,CLOUD_TOP,altitude(p)))


func slot(p: Vector3) -> int:
	return clampi(roundi(p.z/CELL+HALF.y),0,ROWS-1)*WIDTH+clampi(roundi(p.x/CELL+HALF.x),0,WIDTH-1)


func reset(hour: float) -> void:
	clock = hour
	mist = 0.
	shower = 0.
	cover = 0.
	frost = 0.
	snow.fill(0.)
	for i in SIZE:
		var t := terrain[i]
		var p := position(i)
		var bank := .5+.25*sin(p.x*.034+p.z*.027+hour*.87)+.25*cos(p.z*.058-hour*.63)
		state[i] = Vector4(.38-.004*t.x,.32+.24*t.y+.29*bank,.19*bank*bank,.18+.33*bank)
	ready = true
	evolve(hour,.5)


func evolve(hour: float,dt: float) -> void:
	clock = hour
	season = Year.weights(hour)
	sun = maxf(0.,sin(Year.sun_angle(hour)))
	var bias := season.y*.17-season.z*.087-season.w*.41
	var tide := sin((hour-8.)*TAU/24.)
	var turn := sin(hour*.78)
	var front := .5+.5*cos(hour*.42)
	for i in SIZE:
		var p := position(i)
		var t := terrain[i]
		var a := state[i]
		var day_heat := sun*(1.-a.z*.6)
		var heat := lerpf(.13+day_heat*(.93-.28*t.z),.49+.13*sun,t.y)-t.x*.005
		heat += bias*(1.-.33*t.w)-day_heat*.29*season.w
		var angle := hour*1.36+p.z*.031+p.x*.019
		var crosswind := 1.42*turn+1.21*sin(angle)
		var coast := -tide*(.58+2.35*t.w)
		var valley := (1.-t.w)*(.88+1.12*cos(hour*.59+p.x*.013))
		var direction := Vector2(crosswind,coast+valley)
		var gradient := slope[i]
		var lift := maxf(0.,gradient.dot(direction))*1.37
		lift += maxf(0.,a.x-.48)*(1.-t.y)*(.93+.89*sin(angle))
		direction += gradient*(day_heat-.31)*2.7
		direction.x *= 1.-.68*t.y*(1.-t.w)
		direction *= (1.-t.z*.51)*(1.+season.z*.23+season.w*.11)
		direction.y += .79*(season.z-season.x)
		velocity[i] = Vector3(direction.x,lift-.24*a.z,direction.y)
		var prev := p-velocity[i]*dt
		var incoming := sample(prev)
		if absf(prev.x)>HALF.x*CELL or absf(prev.z)>400.:
			incoming.y = .44+.41*front
			incoming.z = .24*front
		var temp := lerpf(incoming.x,heat,1.-exp(-dt*.079))
		var wet := a.w
		var evaporate := minf(wet,dt*(.0008+.0038*sun)*(1.-t.y)*(1.-season.w*.8))
		var vapour := incoming.y+evaporate+dt*(.009*t.y*(.42+sun)+.0006*front)
		# Moist summer updrafts cool and condense over a moving front.
		var squall := season.y*day_heat*smoothstep(.54,.92,sin(angle*.37+hour*.68))*smoothstep(.38,.68,vapour)
		velocity[i].y += squall*1.8
		var limit := .37+.43*temp-.085*lift-.27*squall
		var condense := (vapour-limit)*(1.-exp(-dt*.27))
		condense = clampf(condense,-incoming.z,vapour)
		var cloud := incoming.z+condense
		var fall := maxf(.0,cloud-.235)*(.052+.03*lift+.09*squall)
		var drops := minf(cloud,fall*dt)
		var frozen := cold(temp)
		var condensed := cloud-drops
		var melt := minf(snow[i],dt*maxf(0.,temp-.28)*.029)
		snow[i] = clampf(snow[i]+drops*frozen*2.6-melt,0.,1.)
		wet += melt*.61
		drops *= 1.-frozen
		rain[i] = minf(1.,fall*79.)
		_next[i] = Vector4(temp,clampf(vapour-condense,.0,1.),minf(1.,condensed),clampf(wet+2.*drops-evaporate,0.,1.))
	var old := state
	state = _next
	_next = old


# Coastal water buffers the daily swing. Exposed slopes flower later.
func growing_season(p: Vector3,hour: float) -> Vector4:
	var site := terrain[slot(p)]
	var lag := clampf(.21*p.y+3.6*site.z-3.2*site.w+2.1*site.y,-4.,13.)
	return Year.weights(hour-lag)


func cold(temp: float) -> float:
	return season.w*(1.-smoothstep(.19,.4,temp))


func sample(p: Vector3) -> Vector4:
	var x := clampf(p.x/CELL+HALF.x,0.,WIDTH-1.001)
	var z := clampf(p.z/CELL+HALF.y,0.,ROWS-1.001)
	var i := floori(z)*WIDTH+floori(x)
	var u := x-floorf(x)
	return state[i].lerp(state[i+1],u).lerp(state[i+WIDTH].lerp(state[i+WIDTH+1],u),z-floorf(z))


func flow(p: Vector3) -> Vector3:
	var x := clampf(p.x/CELL+HALF.x,0.,WIDTH-1.001)
	var z := clampf(p.z/CELL+HALF.y,0.,ROWS-1.001)
	var i := floori(z)*WIDTH+floori(x)
	var u := x-floorf(x)
	var v := velocity[i].lerp(velocity[i+1],u).lerp(velocity[i+WIDTH].lerp(velocity[i+WIDTH+1],u),z-floorf(z))
	return v


func rainfall(p: Vector3) -> float:
	var x := clampf(p.x/CELL+HALF.x,0.,WIDTH-1.001)
	var z := clampf(p.z/CELL+HALF.y,0.,ROWS-1.001)
	var i := floori(z)*WIDTH+floori(x)
	var u := x-floorf(x)
	return lerpf(lerpf(rain[i],rain[i+1],u),lerpf(rain[i+WIDTH],rain[i+WIDTH+1],u),z-floorf(z))


func observe(p: Vector3,delta: float) -> void:
	var air := sample(p)
	var height := altitude(p)
	frost = cold(air.x)
	var blend := 1.-exp(-delta*2.)
	cover = lerpf(cover,smoothstep(.12,.53,air.z),blend)
	var veil := smoothstep(.43,.72,air.y)*(1.-smoothstep(.21,.45,air.x))*(1.-smoothstep(1.,8.,height))
	veil += cover*smoothstep(CLOUD_BASE,CLOUD_BASE+9.,height)*(1.-smoothstep(CLOUD_TOP-8.,CLOUD_TOP,height))
	mist = lerpf(mist,veil,blend)
	shower = lerpf(shower,rainfall(p)*(1.-smoothstep(CLOUD_BASE,CLOUD_TOP,height)),blend)


func snapshot() -> Dictionary:
	return {"state":state,"clock":clock,"snow":snow}


func restore(data: Dictionary) -> void:
	if data.has("state") and data.state.size()==SIZE:
		state = data.state
		if data.has("snow") and data.snow.size()==SIZE:
			snow = data.snow
		evolve(data.clock,.001)
	elif data.has("state") and data.state.size()==21*ROWS:
		# The earlier weather strip spans the same world coordinates.
		reset(data.clock)
		for row in ROWS:
			for col in 21:
				var old := row*21+col
				var at := row*WIDTH+col+6
				state[at] = data.state[old]
				if data.has("snow") and data.snow.size()==21*ROWS: snow[at] = data.snow[old]
		evolve(data.clock,.001)
