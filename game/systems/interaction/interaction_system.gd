extends Node

const WindSystem := preload("res://systems/wind/wind_system.gd")
const Parts := preload("res://systems/interaction/part_batch.gd")
const CarryPath := preload("res://systems/interaction/carry_path.gd")

class Current extends "res://systems/wind/holding_current.gd":
	var material: Parts
	var height := 0.0

@export var field: WindSystem
@export var plants: Node3D
@export var camera: Camera3D
@export_range(1.0, 10.0) var reach := 5.0
@export_range(0.2, 3.0) var gather_radius := 1.15
@export_range(1, 128) var capacity := 24
@export_range(0.1, 1.0) var orbit_radius := 0.36
@export_range(1.0, 4.0) var carry_distance := 2.3
@export_range(0.1, 1.0) var pickup_seconds := 0.55
@export_range(0.2, 3.0) var release_seconds := 1.1

signal wind_choice(action: StringName)
signal wind_step(delta: float)
signal dispersing(flow: Current,drop: bool)
signal whale_fell
signal form_changed(index: int)
signal artwork(flow: Current)
signal feedback(key: String)
signal nothing_in_reach
signal scattered(part: Parts.Part)

var patterns: Array = []
var pattern_names: Dictionary = {}
var favourites: Dictionary = {}
var draft: Array = []
var draft_title := ""
var direct := false
var drawing_tool := false
var sowing := false
var focus: Parts.Part
var focus_kind := ""
var preferred_batches: Array[Parts] = []
var _focus_batch: Parts
var recall: Current
var _aim := Vector3.ZERO
var _scan := 0.
var active: Current
var carrying := false
var embodied := false
var _origin: Vector3
var _path := CarryPath.new()
var _groups: Dictionary[Current, Array] = {}
var _actions: Array[StringName] = []
var _gather_delay := 0.0
var _brushing := false
var _trace_time := 0.
var _previous_drop := Vector3.ZERO
var cursor: Vector2


func reset_simulation() -> void:
	patterns = []
	pattern_names.clear()
	favourites.clear()
	draft = []
	draft_title = ""
	if active != null:
		_let_go()
	_actions.clear()
	_groups.clear()
	focus = null
	_focus_batch = null
	recall = null
	_scan = 0.
	drawing_tool = false
	sowing = false
	_gather_delay = 0.0
	_brushing = false
	cursor = Vector2.ZERO
	_origin = Vector3.ZERO


func adjust_height(step: int) -> void:
	if active != null:
		active.height = clampf(active.height + step * 0.15, -1.5, 2.0)


func queue_action(action: StringName) -> void:
	_actions.append(action)


func _physics_process(delta: float) -> void:
	if direct:
		_scan -= delta
		if _scan<=0. or _aim.dot(-camera.global_basis.z)<.9986:
			_refresh_focus()
	# Selection uses the physics space only during a physics tick.
	for action in _actions:
		if action in [&"shape",&"fly_shape",&"send_shape",&"exhibit_shape"]:
			_make(action)
			continue
		if action==&"context" or action==&"single":
			if active:
				action = &"wrap"
				if carrying:
					action = &"drop" if active.form==Current.Form.FREE and active.design.is_empty() else &"release_parts"
			else:
				# Keep the marked petal while it drifts between the preview and the click.
				if not _marked_in_reach(): _refresh_focus()
				if recall:
					_reclaim(recall)
				else:
					var single := action==&"single"
					_take(focus,single)
					if active:
						if not single: _gather()
						_begin_carry()
				_scan = 0.
				continue
		match action:
			&"pick_part":
				_select(cursor, true)
			&"gather":
				var before := held_count()
				if active == null:
					_select(camera.get_viewport().get_visible_rect().size * 0.5, false)
				if active != null:
					_gather()
					if before==held_count(): feedback.emit("SELF_ROOM" if before>=capacity else "NO_MORE")
			&"wrap":
				if active == null:
					_select(camera.get_viewport().get_visible_rect().size * 0.5, false)
				if active != null and not carrying:
					_begin_carry()
				elif active: feedback.emit("ALREADY_HELD")
			&"anchor":
				if active != null:
					active.seasons = 0
					active.breath.finish(active.center)
					active.anchored = true
					_let_go()
				else:
					_reclaim()
			&"release_parts", &"drop":
				if active==null: feedback.emit("ROSE_NEED")
				if active != null:
					dispersing.emit(active,action==&"drop")
					active.releasing = true
					if action==&"release_parts" and active.form==Current.Form.WHALE:
						whale_fell.emit()
					if action == &"drop":
						active.support = 0.0
						for part: Parts.Part in _groups[active]:
							if part.current==active: part.velocity = Vector3.DOWN*.48
					_let_go()
			_:
				wind_choice.emit(action)
	_actions.clear()
	wind_step.emit(delta)
	_gather_delay -= delta
	if carrying and Input.is_action_pressed(&"gather") and _gather_delay <= 0.0:
		if _groups[active].size() < capacity:
			_gather()
		_gather_delay = 0.16

	if carrying and (sowing or Input.is_action_pressed(&"scatter_trail")):
		_scatter()
	else:
		_brushing = false

	if _groups.is_empty():
		return
	for current: Current in _groups.keys():
		if current.releasing:
			current.support = maxf(0.0, current.support - delta / release_seconds)
		if current == active:
			var destination := _origin + Vector3.UP * current.height
			if carrying and not embodied:
				destination = _path.follow(camera, carry_distance, current.height, delta)
			elif carrying:
				destination = field.player.global_position
			var next: Vector3 = current.next_center(destination, delta)
			var space := camera.get_world_3d().direct_space_state
			current.advance(_path.constrain(space, current.center, next, current.radius*minf(1.,current.breath.extent())), delta)
		if current == active and carrying:
			if current.breath.recording:
				current.breath.mark(current.center)
			if drawing_tool or Input.is_action_pressed(&"trace_current"):
				_trace_time += delta
				if _trace_time>=.20:
					current.trace()
			else:
				if _trace_time>0. and _trace_time<.20:
					current.change_form(camera.global_basis)
					form_changed.emit(current.form)
				_trace_time = 0.
				current.drawing = false
		current.reshape(delta)
		var members: Array = _groups[current]
		for i in range(members.size() - 1, -1, -1):
			var part: Parts.Part = members[i]
			if part.current != current:
				members.remove_at(i)
			elif current.support <= 0.0 or part.pose.origin.distance_to(current.spine(part.phase)) > (18. if current.breath.settle>0. or not current.design.is_empty() or current.layers.size()>0 or current._stroke.size()>1 else gather_radius + 1.5 + maxf(0.,current.magnification*current.breath.extent()-1.)*2.):
				part.current = null
				members.remove_at(i)
		if members.is_empty() and (not current.breath.alive or current.support<=0.):
			field.currents.erase(current)
			_groups.erase(current)
			if current == active:
				_let_go()


func _scatter() -> void:
	# Space the marks by distance so hovering does not empty the current.
	if _brushing and _previous_drop.distance_squared_to(active.center) < 0.24:
		return
	var members: Array = _groups[active]
	for part: Parts.Part in members:
		if part.current != active:
			continue
		_previous_drop = active.center
		_brushing = true
		part.current = null
		part.velocity = Vector3.DOWN * 1.6
		scattered.emit(part)
		break


func _begin_carry() -> void:
	focus = null
	recall = null
	_path.begin(active.center, pickup_seconds)
	carrying = true


func _let_go() -> void:
	_scan = 0.
	embodied = false
	drawing_tool = false
	sowing = false
	_trace_time = 0.
	active.drawing = false
	active.velocity = Vector3.ZERO
	active = null
	carrying = false


func _reclaim(chosen: Current = null) -> void:
	active = chosen if chosen else nearby_current()
	if not active: feedback.emit("NO_CURRENT")
	if active != null:
		active.anchored = false
		active.breath.roaming = false
		_begin_carry()


func _marked_in_reach() -> bool:
	if not focus or focus.current or focus.dormant or focus.state==Parts.State.REGROWING: return false
	var offset := focus.pose.origin-camera.global_position
	if offset.length_squared()>reach*reach or _aim.dot(-camera.global_basis.z)<.9986: return false
	return -camera.global_basis.z.dot(offset.normalized())>.95 and _visible(focus.pose.origin)


func _refresh_focus() -> void:
	_scan = .09
	_aim = -camera.global_basis.z
	focus_kind = ""
	_focus_batch = null
	focus = null
	recall = null
	if active: return
	focus = _target(camera.get_viewport().get_visible_rect().size*.5,false,false,true)
	if not focus:
		recall = nearby_current(true)
		return
	focus_kind = _focus_batch.name


func nearby_current(aimed := false) -> Current:
	var nearest: Current
	var best := reach
	for current: Current in _groups:
		if aimed and _aim.dot(camera.global_position.direction_to(current.center))<.966: continue
		var distance := camera.global_position.distance_to(current.center)
		if not current.releasing and distance <= best and _visible(current.center):
			nearest = current
			best = distance
	return nearest


func _visible(point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, point, CarryPath.WORLD_MASK)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func held_count() -> int:
	return _groups[active].size() if active else 0


func can_gather() -> bool:
	if active or field.currents.size() >= WindSystem.CAPACITY - 1:
		return false
	return _target(camera.get_viewport().get_visible_rect().size * 0.5, false) != null


func _target(screen: Vector2, single: bool, loose := false, preview := false) -> Parts.Part:
	var direction := camera.project_ray_normal(screen)
	var best := 0.998 if single else (0.965 if direct else 0.85)
	var selected: Parts.Part
	for batch in plants.get_children():
		if not batch is Parts:
			continue
		var preferred := preview and batch in preferred_batches
		for part: Parts.Part in batch.parts:
			if part.current != (null if loose else active) or part.state == Parts.State.REGROWING or part.dormant:
				continue
			var offset := part.pose.origin - camera.global_position
			if offset.length_squared() > reach * reach:
				continue
			var score := direction.dot(offset.normalized())
			# Resolve close calls in favour of the material the player is looking for.
			if preferred and score>.988: score += .014
			if not single and batch.gather_separately and score > (0.98 if direct else 0.93):
				score += .002 if direct else .09
			if score > best and _visible(part.pose.origin):
				best = score
				selected = part
				if preview: _focus_batch = batch
	return selected


func _select(screen: Vector2, single: bool) -> void:
	_take(_target(screen, single),single)


func _take(selected: Parts.Part,single: bool) -> void:
	if selected == null:
		nothing_in_reach.emit()
		return
	if active != null:
		selected.current = null
		return
	# Leave at least one field slot for passing gusts.
	if field.currents.size()>=WindSystem.CAPACITY-1:
		feedback.emit("SELF_FULL")
		return
	_origin = selected.pose.origin + Vector3.UP * 0.48
	active = Current.new(_origin, orbit_radius)
	if selected==focus and _focus_batch:
		if single or _focus_batch.gather_separately: active.material = _focus_batch
	else:
		for batch in plants.get_children():
			if batch is Parts and (single or batch.gather_separately) and batch.parts.has(selected):
				active.material = batch
				break
	field.currents.append(active)
	_groups[active] = []
	_lift(selected)


func _gather() -> void:
	var candidates: Array[Parts.Part] = []
	for batch in plants.get_children():
		if not batch is Parts or ((active.material != null or batch.gather_separately) and batch != active.material):
			continue
		for part: Parts.Part in batch.parts:
			if part.current != null or part.state == Parts.State.REGROWING or part.dormant:
				continue
			if part.pose.origin.distance_to(active.center) <= gather_radius:
				candidates.append(part)
	candidates.sort_custom(_nearer)
	for part in candidates:
		if _groups[active].size() >= capacity:
			break
		if _visible(part.pose.origin):
			_lift(part)


func _nearer(a: Parts.Part, b: Parts.Part) -> bool:
	return a.pose.origin.distance_squared_to(active.center) < b.pose.origin.distance_squared_to(active.center)


func _lift(part: Parts.Part) -> void:
	part.lift(active)
	_groups[active].append(part)


func materials() -> Dictionary:
	var stock := {}
	if not active: return stock
	for batch in plants.get_children():
		if not batch is Parts: continue
		for piece: Parts.Part in _groups[active]:
			if batch.parts.has(piece):
				if not stock.has(batch.name): stock[batch.name] = []
				stock[batch.name].append(piece)
	return stock


func _make(action: StringName) -> void:
	if draft.is_empty(): return
	if not active: wind_choice.emit(&"awaken")
	if not active: return
	if not carrying: _begin_carry()
	wind_choice.emit(&"awaken_form")
	active.choose(Current.Form.FREE,camera.global_basis)
	active.design = draft.duplicate(true)
	active.breath.companion.title = draft_title
	draft_title = ""
	active.breath.weave = 0
	active.breath.mirror = false
	active.breath.settle = 1.2
	active.turn = 0.
	active.drift = false
	active.material = null
	drawing_tool = false
	sowing = false
	_trace_time = 0.
	var stock := materials()
	var count := draft.size()
	for kind: StringName in stock:
		var slots: Array[int] = []
		var mixed: Array[int] = []
		for j in count:
			if draft[j][2]==kind: slots.append(j)
			elif draft[j][2]==&"": mixed.append(j)
		if slots.is_empty(): slots = mixed
		if slots.is_empty():
			for j in count: slots.append(j)
		var group: Array = stock[kind]
		for slot in slots:
			var line: Array = active.design[slot]
			if line[2]==kind:
				var colour := Color(0,0,0,0)
				for piece: Parts.Part in group: colour += piece.color
				line[Current.Rig.TINT] = colour/float(group.size())
		for i in group.size():
			var t := (i+.5)*slots.size()/group.size()
			group[i].phase = (slots[floori(t)]+fposmod(t,1.))*TAU/count
	artwork.emit(active)
	draft = []
	if embodied:
		embodied = false
		(field.player as FlightPlayer).leave_body()
	if action==&"fly_shape":
		wind_choice.emit(&"inhabit")
		wind_choice.emit(&"inhabit")
	elif action==&"send_shape":
		wind_choice.emit(&"send")
	elif action==&"exhibit_shape":
		var eye := camera.global_position
		var front := eye-camera.global_basis.z*carry_distance
		active.center = _path.constrain(camera.get_world_3d().direct_space_state,eye,front,active.radius)
		active.breath.finish(active.center)
		active.breath.roaming = false
		active.breath.path.clear()
		active.seasons = 0
		active.anchored = true
		active.flourish = 1.
		active.next_move = field.elapsed+.36
		_let_go()
		feedback.emit("SH_EXHIBITED")
	else: feedback.emit("SHAPED")
