extends RefCounted

const Hours := preload("res://ui/guide/river_hours.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Parts := preload("res://systems/interaction/part_batch.gd")
const Garden := preload("ferry_garden.gd")
const Post := preload("flower_post.gd")
const Box := preload("letter_box.gd")
const Village := preload("village.gd")
const FORMAT := 1
const Chart := preload("res://ui/guide/pocket_map.gd")
var chart: Chart
var flowers := preload("butterfly_path.gd").new()
var song := preload("refrain.gd").new()
var corner := preload("wind_corner.gd").new()
var life := preload("succession.gd").new()
var path := "user://riverbank-v1.save"
var book: Hours
var control: Interaction
var garden: Garden


func setup(hours: Hours, system: Interaction) -> void:
	book = hours
	control = system
	garden = control.get_node("../FerryGarden") as Garden
	control.get_parent().add_child(life)
	life.setup(book.remember)
	control.get_parent().add_child(song)
	song.setup(life.outings.paths,control.get_node("../../Player/WindInput"),life.highlands.stops[3].root)
	song.memory.connect(book.remember)
	control.get_parent().add_child(flowers)
	flowers.setup(life.outings.paths,life.outings.grove,song._wind)
	flowers.memory.connect(book.remember)
	book.threads.setup(life,book.village.child,book.remember)
	corner.setup(life,book.remember)
	corner.displayed.connect(book.threads.letters.exhibit)
	corner.replayed.connect(book.threads.letters.sing)


func _picture(image: Image) -> PackedByteArray:
	return image.get_data()


func _canvas(data: PackedByteArray) -> Image:
	return Image.create_from_data(Village.SIZE.x,Village.SIZE.y,false,Image.FORMAT_RGB8,data)


func _snapshot() -> Dictionary:
	var village := book.village
	var plants := village.plants
	var flowers: Array = []
	for flower in plants.sprouts:
		flowers.append([flower.stem.pivot.position,flower.watered,flower.luminous])
	var sheets: Array = []
	for sheet in village.route._sheets:
		if sheet.visible:
			var mat := sheet.material_override as ShaderMaterial
			var textile := mat.get_shader_parameter("textile") as ImageTexture
			sheets.append(_picture(textile.get_image()))
	var pending: Array[PackedByteArray] = []
	for cloth: ImageTexture in [village.route._carried]+village.route._saved+[village.route._queue]:
		if cloth:
			pending.append(_picture(cloth.get_image()))
	if village._dirty and village.ink>0:
		pending.append(_picture(village._cloth))
	var objects: Array = []
	var currents: Array = []
	var slots: Dictionary = {}
	for flow: Interaction.Current in control._groups:
		if flow.anchored:
			slots[flow] = currents.size()
			currents.append([flow.center,flow.radius,flow.form,flow._orientation,flow._stroke,flow._tip,flow.layers,flow.turn,flow.magnification,flow.drift,flow.height,flow.material.name if flow.material else &"",flow.seasons,flow.family,flow.breath.snapshot(),flow._pulse,flow.design])
	for batch in plants.get_children():
		if not batch is Parts:
			continue
		for j in batch.parts.size():
			var part: Parts.Part = batch.parts[j]
			if part.dormant:
				continue
			var slot: int = slots.get(part.current,-1)
			if part.placed or slot>=0:
				objects.append([batch.name,j,part.pose,slot,part.phase])
	return {
		"format":FORMAT,"day":book.sky.day,"hour":book.sky.hour,
		"notes":book.notes,"times":book.times,"flowers":flowers,
		"pending":pending,"sheets":sheets,"slot":village.route._slot,"cloth":_picture(village._cloth),"ink":village.ink,
		"planter":garden._count,"post":village.correspondence.stage,"mailbox":village.child.mailbox.state,
		"pressed":book.house.pressed,"dial":book.watch._charged,"chime":village.child.chime.replied,
		"objects":objects,"currents":currents
	}


const SLOT_BYTES := 8388608


func save() -> bool:
	if not book.village.plants._planted:
		return false
	var snapshot := _snapshot()
	snapshot["life"] = life.snapshot()
	snapshot["song"] = song.snapshot()
	snapshot["butterfly_path"] = flowers.snapshot()
	snapshot["patterns"] = control.patterns
	snapshot["pattern_names"] = control.pattern_names
	snapshot["favourites"] = control.favourites
	snapshot["keepsake"] = book.keepsake
	snapshot["threads"] = book.threads.snapshot()
	snapshot["corner"] = corner.snapshot()
	snapshot["sightings"] = book.sightings
	if chart:
		snapshot["visited"] = chart._visited.get_data()
		snapshot["map_mode"] = chart.preference
		snapshot["map_distance"] = chart.flown
	var data := var_to_bytes(snapshot)
	if data.size()+4>SLOT_BYTES:
		return false
	var temp := path+".new"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return false
	file.store_32(data.size())
	file.store_buffer(data)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(temp,path)==OK


static func read_slot(file_path: String) -> Dictionary:
	var file := FileAccess.open(file_path,FileAccess.READ)
	if not file or file.get_length()<5 or file.get_length()>SLOT_BYTES:
		return {}
	var length := file.get_32()
	if length!=file.get_length()-4:
		return {}
	var data: Variant = bytes_to_var(file.get_buffer(length))
	if not data is Dictionary or data.get("format")!=FORMAT or not data.get("day") is int:
		return {}
	return data


func restore() -> bool:
	var data := read_slot(path)
	for key: String in _snapshot():
		if not data.has(key):
			return false
	if not song.valid(data.get("song",{})) or not flowers.valid(data.get("butterfly_path",{})): return false
	if data.notes.size()!=data.times.size() or data.notes.is_empty():
		return false
	var village := book.village
	var plants := village.plants
	var total := Village.SIZE.x*Village.SIZE.y*3
	if data.cloth.size()!=total or data.slot<0 or data.slot>=3:
		return false
	for picture: PackedByteArray in data.sheets+data.pending:
		if picture.size()!=total:
			return false
	if data.flowers.size()>plants._reserve.size() or data.currents.size()>23 or data.sheets.size()>3:
		return false
	# The saved flowers replace every occupied growth slot, even on a warm load.
	if not plants.sprouts.is_empty(): plants.reset_simulation()
	book.sky._skipped = (int(data.day)-1)*24.+float(data.hour)-book.sky.start_hour
	book.sky._update_time()
	for item: Array in data.flowers:
		plants._germinate(item[0],item[1],item[2])
		plants.sprouts.back().age = 3.19
	control.patterns = data.get("patterns",[])
	control.pattern_names = data.get("pattern_names",{})
	control.favourites = data.get("favourites",{})
	book.keepsake = data.get("keepsake",[])
	book.notes.assign(data.notes)
	book.times.assign(data.times)
	book.sightings.assign(data.get("sightings",{}))
	book.page = book.notes.size()-1
	book._toast = 0.
	village._cloth = _canvas(data.cloth)
	village.ink = data.ink
	village._print.update(village._cloth)
	village._dirty = false
	village._fresh = village.ink>0
	var route := village.route
	route._count = data.sheets.size()
	route._slot = data.slot
	for j in route._count:
		var sheet := route._sheets[j]
		var mat := sheet.material_override as ShaderMaterial
		mat.set_shader_parameter("textile",ImageTexture.create_from_image(_canvas(data.sheets[j])))
		sheet.show()
	for image: PackedByteArray in data.pending:
		route.resume_print(_canvas(image))
	book.house.pressed = data.pressed
	book.house.turned = book.house.pressed
	book.house._pressed.visible = book.house.pressed
	village.child.chime.replied = data.chime
	if data.dial:
		book.watch._charged = true
		book.watch._sphere.show()
		book.watch.whale.invite(book.watch.observatory.position)
	garden._count = clampi(data.planter,0,garden.COUNT)
	for j in garden._count:
		garden._ages[j] = 5.
		garden._roots[j].show()
	var post := village.correspondence
	var box := village.child.mailbox
	if data.post==Post.Stage.HOME:
		post.stage = Post.Stage.HOME
		if data.mailbox in [Box.State.INSERT,Box.State.FULL]:
			box.state = Box.State.FULL
			box._flag.rotation.x = 0.
		else:
			box.card.show()
			box.shelve(2.,Vector3.ZERO)
	elif data.post==Post.Stage.READY:
		post.stage = Post.Stage.READY
		post._card.show()
		post._card.parts[0].dormant = false
	life.restore(data.get("life",{}))
	song.restore(data.get("song",{}))
	flowers.restore(data.get("butterfly_path",{}))
	book.threads.restore(data.get("threads",{}),book.notes)
	corner.restore(data.get("corner",{}))
	if chart: chart.restore(data.get("visited",PackedByteArray()),data.get("map_mode",Chart.Display.AUTO),data.get("map_distance",.0))
	_restore_objects(data)
	return true


func _restore_objects(data: Dictionary) -> void:
	var flows: Array[Interaction.Current] = []
	for item: Array in data.currents:
		var flow := Interaction.Current.new(item[0],item[1])
		flow.anchored = true
		if item.size()>16: flow.design = item[16]
		if item.size()>=16:
			flow.breath.restore(item[14])
			flow._pulse = item[15]
		if item.size()>=14:
			flow.seasons = item[12]
			flow.family = item[13]
		flow.form = item[2]
		flow._orientation = item[3]
		flow._stroke = item[4]
		flow._tip = item[5]
		flow.layers.assign(item[6])
		flow.turn = item[7]
		flow.magnification = item[8]
		flow.drift = item[9]
		flow.height = item[10]
		if item[11]!=&"":
			flow.material = control.plants.get_node_or_null(NodePath(item[11])) as Parts
		flows.append(flow)
		control.field.currents.append(flow)
		control._groups[flow] = []
	for obj: Array in data.objects:
		var batch := control.plants.get_node_or_null(NodePath(obj[0])) as Parts
		if not batch or obj[1]<0 or obj[1]>=batch.parts.size() or obj[3]>=flows.size():
			continue
		var part := batch.parts[int(obj[1])]
		part.dormant = false
		part.phase = obj[4]
		part.pose = obj[2]
		if batch==book.watch.plumes:
			book.watch._offered = true
		if batch==book.watch.stars:
			book.watch._lit = true
		if obj[3]>=0:
			var flow := flows[int(obj[3])]
			part.lift(flow)
			control._groups[flow].append(part)
		else:
			part.state = Parts.State.RESTING
			part.placed = true
		batch.multimesh.set_instance_transform(obj[1],batch.global_transform.affine_inverse()*part.pose)
