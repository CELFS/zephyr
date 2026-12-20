extends RefCounted

const HOURS := 48
const YEAR := HOURS*4
const NAMES := ["EARLY_LEAF","LONG_SUN","COPPER_LEAF","WHITE_NIGHT"]


static func quarter(hour: float) -> int:
	return posmod(floori(hour/HOURS),4)


# Crossfade either side of a boundary so sunset, snow and leaves change continuously.
static func weights(hour: float) -> Vector4:
	var u := hour/HOURS
	var from := quarter(hour)
	var phase := u-floorf(u)
	var result := Vector4.ZERO
	if phase<.5:
		var prev := .5*(1.-smoothstep(.0,.32,phase))
		result[from] = 1.-prev
		result[posmod(from-1,4)] = prev
	else:
		var after := .5*smoothstep(.68,1.,phase)
		result[from] = 1.-after
		result[(from+1)%4] = after
	return result


static func sun_angle(hour: float) -> float:
	var season := weights(hour)
	var h := fposmod(hour,24.)
	var half_day := 6.+1.45*(season.y-season.w)
	var d := h-12.
	if absf(d)<=half_day:
		return PI*.5*(1.+d/half_day)
	return (PI if d>0. else .0)+signf(d)*(absf(d)-half_day)*PI*.5/(12.-half_day)
