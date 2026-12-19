extends RefCounted

# The same afternoon can feel quite different to the two people who lived it.
var missing := -1
var longing := .0
var thought := -48.
var waiting := -1
var arrived := -1.
var hurt := -1
var doubt := .0
var since := -48.
var regret := -1
var offered := -48.
var sender := -1
var recipient := -1
var folded := -48.
var smile := .0
var attention := -1
var seen := -48.
var ease := .0
var quiet := .0
var noticed := -48.
var last_line := -48.
var shared := -1
var shared_at := -48.
var last_care := -48.
var posture := .0
var expression := Vector3.ZERO
var waiting_for := -1
var back_at := -48.
# A conversation pose only lasts while both participants remain together.
var listener := -1
var turn_at := -48.
var answering := false
var speech := .0
var nod := .0


func converse(id: int,hour: float,reply: bool) -> void:
	listener = id
	turn_at = hour
	answering = reply


func regard(id: int,hour: float,joy: float) -> void:
	attention = id
	seen = hour
	smile = joy
	if missing==id:
		missing = -1
		longing = .0


func pull(id: int) -> float:
	var desire := longing if missing==id else .0
	if regret==id: desire += .64
	if recipient==id: desire += 1.16
	if hurt==id: desire -= doubt*.81
	return desire


func snapshot() -> Array:
	return [missing,longing,thought,waiting,arrived,hurt,doubt,since,regret,offered,
		sender,recipient,folded,smile,attention,seen,ease,noticed,last_line,shared,shared_at,
		last_care,waiting_for,back_at]


func restore(row: Array) -> void:
	listener = -1
	turn_at = -48.
	answering = false
	speech = .0
	nod = .0
	missing = row[0]
	longing = row[1]
	thought = row[2]
	waiting = row[3]
	arrived = row[4]
	hurt = row[5]
	doubt = row[6]
	since = row[7]
	regret = row[8]
	offered = row[9]
	sender = row[10]
	recipient = row[11]
	folded = row[12]
	smile = row[13]
	attention = row[14]
	seen = row[15]
	ease = row[16]
	noticed = row[17]
	last_line = row[18]
	shared = row[19]
	shared_at = row[20]
	last_care = row[21]
	waiting_for = row[22]
	back_at = row[23]
