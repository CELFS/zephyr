extends RefCounted

const Parts := preload("res://systems/interaction/part_batch.gd")
const Trade := preload("river_trade.gd")
const Interaction := preload("res://systems/interaction/interaction_system.gd")
const Art := preload("garden_craft.gd")
var _until := .0
var _step := 0


func _touch(a: Parts.Part,b: Parts.Part,hour: float) -> bool:
	var donor := a.matter
	var to := b.matter
	if not donor or not to or a.pose.origin.distance_squared_to(b.pose.origin)>.49:
		return false
	var exchange := (donor.moisture-to.moisture)*.13*minf(donor.uptake,to.uptake)
	donor.moisture -= exchange
	to.moisture += exchange
	var heat := (donor.warmth-to.warmth)*.17
	donor.warmth -= heat
	to.warmth += heat
	if donor.pollen>=0 and to.pollen<0 and to.uptake>.31:
		to.pollen = donor.pollen
		to.add(&"POLLEN",b.pose.origin,hour)
	if donor.stain>=0 and to.stain!=donor.stain and to.uptake>.38 and to.moisture>.18 and hour>=to.last_contact:
		to.stain = donor.stain
		to.last_contact = hour+.12
		to.add(&"TRANSFER",b.pose.origin,hour)
		return true
	return false


func advance(delta: float,hour: float,control: Interaction,trade: Trade,note: Callable) -> void:
	_until -= delta
	if _until>0.:
		return
	_until = .32
	_step += 1
	for flow: Interaction.Current in control._groups:
		var group: Array = control._groups[flow]
		if group.size()<2:
			continue
		for j in group.size():
			var a: Parts.Part = group[j]
			var b: Parts.Part = group[(j+1+_step%(group.size()-1))%group.size()]
			if a.current!=flow or b.current!=flow:
				continue
			if _touch(a,b,hour) and flow.center.distance_squared_to(control.field.player.position)<81.:
				note.call("COLOUR_BLEED")
	for item in trade.goods:
		var part := item.piece
		if part.dormant or not part.matter:
			continue
		var m := part.matter
		if item.batch.name in Parts.Matter.FLOWERING and m.pollen<0 and m.last_contact<hour:
			m.pollen = item.index%Art.TONES.size()
		if m.pollen<0:
			continue
		if item.afloat and m.moisture>.52 and hour>m.last_contact:
			var point := part.pose.origin
			var lane := trade._river.nearest_channel(point)
			var sign_x := 1. if point.x>=lane.x else -1.
			if absf(point.x-lane.x)<lane.y-1.43:
				continue
			var bank := point+Vector3.RIGHT*sign_x*1.42
			if trade._sow.call(bank,0,1):
				m.last_contact = hour+6.
				m.pollen = -1
				m.add(&"ROOT",point,hour)
				if point.distance_squared_to(control.field.player.position)<100.:
					note.call("WET_BANK")
