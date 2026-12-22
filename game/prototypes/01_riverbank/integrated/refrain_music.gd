extends Node3D

# One struck bronze tube, a plucked string and an air column. Sample once,
# then let the mixer transpose the attack and the beating partials together.
const LAYERS := [
	[1.,.63,2.71,.19,5.38,.09,1.81],
	[1.,.51,2.01,.31,3.02,.11,2.64],
	[1.,.68,2.,.13,3.,.046,1.54]
]
const INTERVALS := [0,4,7,9,12,16,19]
static var timbres: Array[AudioStreamWAV] = []
var voices: Array[AudioStreamPlayer3D] = []
var cursor := 0
var phrase := PackedInt32Array()
var beat := .0
var interval := .44
var ringing := -1


func _ready() -> void:
	if timbres.is_empty():
		for i in LAYERS.size(): timbres.append(_voice(i))
	for i in 5:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Vegetation"
		voice.unit_size = 6.
		voice.max_distance = 36.
		voice.volume_db = -13.
		add_child(voice)
		voices.append(voice)


func _voice(i: int) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(97020)
	var layer: Array = LAYERS[i]
	for j in 48510:
		var t := float(j)/sample.mix_rate
		var phase := TAU*293.665*t+(.07*sin(t*28.) if i==2 else .0)
		var value := .0
		for n in 3:
			value += sin(phase*layer[n*2])*layer[n*2+1]*exp(-t*(layer[6]+n*n*.83))
		value += .077*sin(phase*1.008)*exp(-2.*t)
		var envelope := smoothstep(.0,.065 if i==2 else .006,t)*(1.-smoothstep(1.8,2.2,t))
		bytes.encode_s16(j*2,roundi(value*25900.*envelope))
	sample.data = bytes
	return sample


func sound(note: int,kind: int) -> void:
	ringing = note%3
	var voice := voices[cursor]
	cursor = (cursor+1)%voices.size()
	voice.stream = timbres[kind]
	voice.pitch_scale = pow(2.,INTERVALS[note]/12.)
	if DisplayServer.get_name()!="headless": voice.play()


func play(notes: PackedInt32Array,delay := .0,tempo := .44) -> void:
	phrase = notes.duplicate()
	beat = delay
	interval = tempo


func advance(dt: float,kind: int) -> int:
	ringing = -1
	if not phrase.is_empty():
		beat -= dt
		if beat<=.0:
			var note := phrase[0]
			phrase.remove_at(0)
			if note>=0: sound(note,kind)
			beat += interval
	return ringing


func clear() -> void:
	phrase.clear()
	for voice in voices: voice.stop()
