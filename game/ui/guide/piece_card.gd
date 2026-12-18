extends Control

const Trade := preload("res://prototypes/01_riverbank/integrated/river_trade.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Clock := preload("res://prototypes/01_riverbank/integrated/daylight.gd")
const Scent := preload("res://systems/wind/fragrance.gd")
var _control: Interaction
var _trade: Trade
var _font: Font
var _item: Trade.Belonging
var _tick := .0


func setup(system: Interaction,trade: Trade,font: Font) -> void:
	_control = system
	_trade = trade
	_font = font
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(380,326)
	hide()


func inspect() -> bool:
	var pieces: Array[Trade.Belonging] = []
	if _control.active:
		for p: Trade.Parts.Part in _control._groups[_control.active]:
			if _trade.registry.has(p):
				pieces.append(_trade.registry[p])
	elif _control.focus and _trade.registry.has(_control.focus):
		pieces.append(_trade.registry[_control.focus])
	var index := pieces.find(_item)+1 if visible else 0
	if index>=pieces.size():
		hide()
		return not pieces.is_empty()
	_item = pieces[index]
	show()
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if not visible:
		return
	_tick -= delta
	if _tick<=0.:
		_tick = .28
		if _item.piece.dormant or _item.piece.pose.origin.distance_squared_to(_trade._wind.player.position)>225.:
			hide()
		else:
			queue_redraw()


func _line(value: String,y: float,px: int,ink: Color) -> void:
	var width := _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var fit := mini(px,floori(px*348./maxf(width,1.)))
	draw_string(_font,Vector2(16,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,fit,ink)


func _who(id: int) -> String:
	return tr("HAND_"+str(id)) if id>=0 else tr("HAND_NONE")


func _draw() -> void:
	if not _item:
		return
	var m := _item.piece.matter
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("102e32ed")
	paper.set_corner_radius_all(16)
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	var milk := Color("f7f1d9")
	var gold := Color("ffda88")
	var jade := Color("9cdeca")
	_line(tr("MAT_"+str(_item.batch.name))+"   ·   "+tr("STOCK_"+m.kind)+"   № "+str(_item.index+1),32,20,gold)
	_line(tr("ROOT_HAND")%[_who(_item.first_owner),_who(_item.owner)],60,15,milk)
	_line(tr("ROOT_PLACE")%[tr("ZONE_"+str(m.zone(_item.start.origin))),tr("ZONE_"+str(m.zone(_item.piece.pose.origin)))],84,15,jade)
	var marks := PackedStringArray()
	marks.append(tr("WET_TOUCH" if _item.wet>.4 else ("DAMP_TOUCH" if _item.wet>.12 else "DRY_TOUCH")))
	marks.append(tr("WARM_TOUCH" if m.warmth>.56 else "COOL_TOUCH"))
	if m.spores>.04: marks.append(tr("SPORE_TOUCH"))
	if m.silt>.04: marks.append(tr("SILT_TOUCH"))
	if m.salt>.12: marks.append(tr("SALT_TOUCH"))
	if m.stain>=0: marks.append(tr("DYE_TOUCH"))
	if m.pollen>=0: marks.append(tr("GOLD_TOUCH"))
	if m.provision>=0: marks.append(tr("GIFT_"+str(m.provision)))
	if not m.burr.is_empty(): marks.append(tr("BURR_TOUCH"))
	if m.repaired: marks.append(tr("MEND_TOUCH"))
	_line(" · ".join(marks),109,14,milk)
	draw_line(Vector2(16,123),Vector2(364,123),Color("87bba858"))
	for i in mini(6,m.record.size()):
		var event: Array = m.record[m.record.size()-1-i]
		var when := tr("HAND_DAY")%(floori(event[2]/24.)+1)+" "+Clock.stamp(fposmod(event[2],24.))
		var line := when+"   "+tr("ZONE_"+str(event[1]))+" · "+tr("TRACE_"+str(event[0]))
		if event[3]>=0:
			line += " · "+_who(event[3])
		_line(line,148+i*25,14,jade if i==0 else milk)
	_line(tr("HAND_NEXT"),309,13,gold)
	for j in 4:
		if m.scent[j]<.012: continue
		var at := Vector2(23+j*14,286)
		var r := 1.5+3.6*sqrt(m.scent[j])
		for k in 5:
			draw_circle(at+Vector2.UP.rotated(TAU*k/5.)*r,.63*r,Scent.TONES[j])
		draw_circle(at,.53*r,milk)
