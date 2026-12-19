extends RefCounted

# Temperament is stable. Inclinations and unfinished plans belong to this journey.
var care: float
var curiosity: float
var patience: float
var early: float
var stride: float
var leaning := PackedFloat32Array()
var last := PackedFloat64Array()
var since := .0
var unfinished := -1
var until := -1.
var weather_delay := -1.
var resumed := 0
var tried := 0
var old_friend := -1
var remembered := -48.
var expected := -1
var rendezvous := -1.
var part_at := -1.
var meetings := 0
var missed := 0
var offered := -48.
var gesture := .0
var gesture_age := .0
var thanked_at := -48.
var task := 0
var alone := .0
var last_pause := -12.
var pause_count := 0
var keepsake := -1
var given_by := -1
var received := -24.
var exchanges := 0
var palette := Color.WHITE
var shape := PackedVector2Array()
var fold_time := -48.
var carried := false
var habit := 0
var pace := 1.
var sharing_with := -1
var bundle := -1
var packed_at := -48.
var brought_home := 0
var harvest := 0


func _init(id: int,count: int,clock: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3409+id*103
	care = rng.randf_range(.16,.96)
	curiosity = rng.randf_range(.17,.95)
	patience = rng.randf_range(.12,.93)
	early = rng.randf_range(-.68,.68)
	stride = rng.randf_range(.86,1.15)
	habit = rng.randi_range(0,3)
	pace = rng.randf_range(.79,1.24)
	since = clock
	leaning.resize(count)
	last.resize(count)
	last.fill(-48.)
	for k in count: leaning[k] = rng.randf_range(-.13,.16)


func start(previous: int,next: int,hour: float) -> void:
	var duration := hour-since
	if duration>.18:
		last[previous] = hour
		tried |= 1<<previous
		leaning[previous] = clampf(leaning[previous]+.032*minf(1.,duration),-.32,.46)
	if next==unfinished and hour<=until:
		resumed += 1
		unfinished = -1
	since = hour


func postpone(action: int,hour: float) -> void:
	if hour<weather_delay: return
	unfinished = action
	until = hour+9.+patience*18.
	weather_delay = hour+.38


func weight(k: int,hour: float) -> float:
	var bias := leaning[k]
	if last[k]<.0: bias += curiosity*.19
	else: bias -= .49*exp(-maxf(.0,hour-last[k])*.56)
	if k==unfinished and hour<until and hour>=weather_delay: bias += 1.07+.43*patience
	return bias


func remember(id: int,hour: float) -> void:
	old_friend = id
	remembered = hour


func snapshot() -> Array:
	return [leaning,last,since,unfinished,until,weather_delay,resumed,tried,old_friend,remembered,
		expected,rendezvous,part_at,meetings,missed,offered,alone,last_pause,pause_count,
		keepsake,given_by,received,exchanges,palette,shape,fold_time,carried,bundle,packed_at,brought_home,harvest,task,gesture,sharing_with,thanked_at,gesture_age]


func restore(row: Array) -> void:
	if row.size()<27: return
	leaning = row[0]
	last = row[1]
	since = row[2]
	unfinished = row[3]
	until = row[4]
	weather_delay = row[5]
	resumed = row[6]
	tried = row[7]
	old_friend = row[8]
	remembered = row[9]
	expected = row[10]
	rendezvous = row[11]
	part_at = row[12]
	meetings = row[13]
	missed = row[14]
	offered = row[15]
	alone = row[16]
	last_pause = row[17]
	pause_count = row[18]
	keepsake = row[19]
	given_by = row[20]
	received = row[21]
	exchanges = row[22]
	palette = row[23]
	shape = row[24]
	fold_time = row[25]
	carried = row[26]
	if row.size()>29:
		bundle = row[27]
		packed_at = row[28]
		brought_home = row[29]
	harvest = row[30] if row.size()>30 else 0
	task = row[31] if row.size()>32 else 0
	sharing_with = row[33] if row.size()>33 else -1
	gesture_age = row[35] if row.size()>35 else .0
	thanked_at = row[34] if row.size()>34 else -48.
	gesture = row[32] if row.size()>32 else .0
