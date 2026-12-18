extends RefCounted

# Meadow, mint, night flowers and tea. Components can coexist in the same carrier.
const TONES := [Color("ffd56e"),Color("7de0ad"),Color("d0aaed"),Color("ff9674")]
const HOURS := [10.,6.,21.,16.]
const SPREAD := [7.,5.,4.,6.]


static func amount(mix: Vector4) -> float:
	return mix.x+mix.y+mix.z+mix.w


static func tint(mix: Vector4) -> Color:
	var colour := Color.BLACK
	for j in 4: colour += TONES[j]*mix[j]
	colour /= maxf(.001,amount(mix))
	colour.a = 1.
	return colour


static func opening(kind: int,hour: float) -> float:
	var distance := absf(fposmod(hour-HOURS[kind]+12.,24.)-12.)
	return 1.-smoothstep(1.,SPREAD[kind],distance)


static func dose(kind: int,value: float) -> Vector4:
	var mix := Vector4.ZERO
	mix[kind] = value
	return mix


static func dominant(mix: Vector4) -> int:
	return mix.max_axis_index() if amount(mix)>.015 else -1


static func absorb(store: Vector4,incoming: Vector4) -> Vector4:
	return incoming*clampf((1.-amount(store))/maxf(.00001,amount(incoming)),.0,1.)
