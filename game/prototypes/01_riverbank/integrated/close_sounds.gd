extends RefCounted

# Short non-tonal contact sounds, generated once and shared by a small voice pool.
enum Kind { BEAD, EARTH, ROOF, LEAF, PAGE, FOOT, CLOTH, LAP, REEDS, FLUTTER, BOWL, FOLD, PAPER_WIND, EXHALE, GRASS_KNOT, EMBERS, POWDER, BOARD, WET_STEP }
const Walker := preload("resident.gd")
const RATE := 22050
var clips: Array[AudioStreamWAV] = []
var voices: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()
var _cursor := 0
var _rain := .0
var _quiet := .0
var _stride: Dictionary[int,int] = {}
var _bell: AudioStreamWAV


func setup(root: Node3D) -> void:
	_rng.seed = 3017
	for kind in Kind.size(): clips.append(_clip(kind))
	for j in 6:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 1.63
		voice.max_distance = 13.
		voice.max_db = -8.
		voice.bus = &"Contact"
		root.add_child(voice)
		voices.append(voice)


func reset() -> void:
	_quiet = .0
	_rain = .0
	_stride.clear()
	for v in voices: v.stop()


func _clip(kind: int) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	var duration: float = [.113,.091,.083,.146,.369,.193,.274,.51,.74,.32,.175,.29,.57,1.14,.61,.68,.34,.19,.23][kind]
	var smooth: float = [.74,.23,.33,.68,.83,.086,.21,.13,.53,.31,.41,.83,.62,.14,.56,.83,.31,.17,.46][kind]
	var count := int(duration*RATE)
	var bytes := PackedByteArray()
	bytes.resize(2*count)
	var low := .0
	var deep := .0
	var crackle := .0
	for j in count:
		var u := float(j)/count
		var noise := _rng.randf_range(-1.,1.)
		low += smooth*(noise-low)
		deep += .086*(low-deep)
		crackle = maxf(crackle*.94,pow(_rng.randf(),32.))
		var tail := exp(-6.*u)
		var sample := low*tail
		match kind:
			Kind.BEAD: sample = (low-deep)*tail*.52+deep*exp(-absf(u-.18)*22.)*2.4
			Kind.EARTH: sample = (low+deep)*tail*.88
			Kind.ROOF: sample = deep*tail*2.4+(low-deep)*exp(-absf(u-.08)*42.)
			Kind.LEAF: sample = (low-deep)*crackle*(tail+.44*exp(-absf(u-.31)*14.))
			Kind.PAGE: sample = (low-deep)*crackle*(.18+.46*sin(PI*u))+.47*deep*exp(-absf(u-.8)*36.)
			Kind.FOOT: sample = deep*2.8*tail+noise*crackle*.36*exp(-absf(u-.41)*12.)
			Kind.CLOTH: sample = (low-deep)*crackle*sin(PI*u)
			Kind.LAP:
				var wash := exp(-absf(u-.23)*9.)+.43*exp(-absf(u-.62)*12.)
				sample = (deep*2.7+(low-deep)*crackle)*wash
			Kind.REEDS:
				var sweep := smoothstep(.0,.31,u)*(1.-smoothstep(.32,1.,u))
				sample = (low-deep)*(.18+.56*crackle)*sweep
			Kind.BOWL:
				sample = deep*2.3*tail+(low-deep)*.53*exp(-absf(u-.17)*41.)
			Kind.FOLD:
				sample = (low-deep)*crackle*(.56*exp(-absf(u-.27)*11.)+.49*exp(-absf(u-.74)*17.))
			Kind.PAPER_WIND:
				sample = (low-deep)*crackle*(.24+.23*sin(u*18.))*sin(PI*u)
			Kind.EXHALE:
				sample = (low*.64+deep*.83)*smoothstep(.0,.29,u)*pow(1.-u,1.53)*(.71+.29*crackle)
			Kind.GRASS_KNOT:
				sample = (low-deep)*crackle*(exp(-absf(u-.22)*12.)+.58*exp(-absf(u-.63)*18.))
			Kind.EMBERS:
				var pop := exp(-absf(u-.13)*97.)+.58*exp(-absf(u-.61)*145.)
				sample = (low-deep)*crackle*(pop+.076)+deep*pop
			Kind.POWDER:
				sample = (deep*1.8+low*crackle*.46)*sin(PI*u)*exp(-2.7*u)
			Kind.BOARD:
				var sole := exp(-u*13.)+.45*exp(-absf(u-.31)*24.)
				sample = (deep*2.86+(low-deep)*.48)*sole
			Kind.WET_STEP:
				var splash := exp(-absf(u-.22)*7.)+.29*exp(-absf(u-.62)*17.)
				sample = deep*1.85*tail+(low-deep)*crackle*splash
			Kind.FLUTTER:
				var flap := exp(-absf(u-.18)*18.)+.76*exp(-absf(u-.53)*16.)+.32*exp(-absf(u-.82)*20.)
				sample = (low+deep)*flap*.76
		sample *= smoothstep(.0,.019,u)*(1.-smoothstep(.89,1.,u))
		bytes.encode_s16(j*2,roundi(clampf(sample,-.98,.98)*32767.))
	clip.data = bytes
	return clip


func hit(point: Vector3,kind: Kind,gain: float) -> void:
	var v := voices[_cursor]
	_cursor = (_cursor+1)%voices.size()
	v.global_position = point
	v.stream = clips[kind]
	v.pitch_scale = _rng.randf_range(.82,1.13)
	v.volume_db = linear_to_db(maxf(.001,gain))
	if DisplayServer.get_name()!="headless": v.play()


func chime(point: Vector3,note: int) -> void:
	if not _bell:
		_bell = AudioStreamWAV.new()
		_bell.format = AudioStreamWAV.FORMAT_16_BITS
		_bell.mix_rate = RATE
		var wave := PackedByteArray()
		wave.resize(RATE*2)
		for i in RATE:
			var t := float(i)/RATE
			var phase := t*TAU*523.25
			var tone := sin(phase)+.31*sin(phase*2.007)+.16*sin(phase*4.17)
			wave.encode_s16(i*2,roundi(tone*16900.*smoothstep(.0,.012,t)*exp(-5.6*t)*(1.-smoothstep(.94,1.,t))))
		_bell.data = wave
	var voice := voices[_cursor]
	_cursor = (_cursor+1)%voices.size()
	voice.global_position = point
	voice.stream = _bell
	voice.pitch_scale = pow(2.,[0.,2.,4.,7.,9.][note]/12.)
	voice.volume_db = -6.
	if DisplayServer.get_name()!="headless": voice.play()


func bead(point: Vector3,water: bool,amount: float) -> void:
	if _quiet>.0: return
	_quiet = .083
	hit(point,Kind.BEAD if water else Kind.EARTH,.14+amount*.93)


func page(point: Vector3) -> void:
	hit(point,Kind.PAGE,.38)


func advance(dt: float,ear: Vector3,rain: float,inside: bool,ground: float) -> void:
	_quiet -= dt
	_rain -= dt
	if rain<.025 or _rain>.0: return
	_rain = _rng.randf_range(.042,.13)/maxf(.18,rain)
	var offset := Vector3.RIGHT.rotated(Vector3.UP,_rng.randf()*TAU)*_rng.randf_range(.6,3.7)
	if inside:
		hit(ear+offset+Vector3.UP*1.46,Kind.ROOF,.22+.31*rain)
	elif absf(ear.y-ground)<4.:
		var p := Vector3(ear.x,ground,ear.z)+offset
		hit(p,Kind.EARTH if _rng.randf()<.42 else Kind.LEAF,.17+.21*rain)


func foot(body: Walker,stride: float,pace: float,snow := .0,inside := false,wet := false,muffled := false) -> void:
	var id := body.get_instance_id()
	var step := floori(stride/PI+.5)%2
	if pace>.4 and _stride.get(id,step)!=step:
		var kind := Kind.BOARD if inside else (Kind.POWDER if snow>.17 else (Kind.WET_STEP if wet else Kind.FOOT))
		var shoe := body.legs[step].get_child(0).get_child(0) as Node3D
		hit(shoe.global_position,kind,(.08 if muffled else .31)*pace)
	_stride[id] = step
