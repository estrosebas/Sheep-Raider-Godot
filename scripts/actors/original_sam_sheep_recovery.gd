extends RefCounted
# Sam::SnapshotSheepPositions / CollectMovedSheep / DetectWolf / PICKUP.
# This goal recovers sheep (including disguised Ralph); it is not a death.
var guard: OriginalSam
var phase = ""
var targets: Array[Node3D] = []
var carried: Array[Node3D] = []
var snapshots: Dictionary = {}
var frame = 0
var elapsed = 0.0
var player_was_locked = false
var saved_bases: Dictionary = {}
var saved_collision: Dictionary = {}

func _init(owner: OriginalSam): guard = owner
func supported() -> bool:
	return (int(guard.rules.mode)&0x2000)!=0 and not guard.rules.get("catchable",[]).is_empty()
func active() -> bool: return not phase.is_empty()
func reset():
	for actor in carried: release(actor,actor.global_position)
	carried.clear(); targets.clear(); phase = ""; snapshots.clear(); frame = 0
	saved_bases.clear()
	saved_collision.clear()
func eligible(actor: Node3D) -> bool:
	if not is_instance_valid(actor) or not actor.is_visible_in_tree(): return false
	if actor==guard.player: return guard.player.item_costume=="sheep" and not guard._player_unavailable()
	return actor is OriginalSheep and not actor.dead and not actor.carried_by and not is_instance_valid(actor.sam_recovery_owner) and actor.seesaw_arc.is_empty()
func can_fetch(actor: Node3D) -> bool:
	# Sam::UpdateState rechecks the live target in XYZ before pickup.
	return eligible(actor) and guard.inside_pursuit_zone(actor.global_position) and (guard.rules.authorized.is_empty() or OriginalSam.contains(actor.global_position,guard.rules.authorized))
func candidates() -> Array[Node3D]:
	var all: Array[Node3D] = [guard.player]
	for actor in guard.get_tree().get_nodes_in_group("sheep_targets"):
		if actor.get_world_3d()==guard.get_world_3d(): all.append(actor)
	return all
func observe() -> bool:
	if not supported(): return false
	var all = candidates()
	var chosen: Node3D
	# Native evaluator visits one of eight tracked slices per update.
	for i in range(all.size()):
		var actor = all[i]; var point = Vector2(actor.global_position.x,actor.global_position.z)
		if not snapshots.has(actor): snapshots[actor] = point; continue
		if i%8!=frame%8: continue
		var moved = point.distance_squared_to(snapshots[actor])>.000001
		snapshots[actor] = point
		if not moved or not can_fetch(actor): continue
		if not OriginalSam.contains(actor.global_position,guard.rules.catchable): continue
		if OriginalSam.contains(actor.global_position,guard.rules.get("no_catch",[]),false): continue
		var difference = actor.global_position-guard.global_position
		var angle = wrapf(guard.rotation.y-atan2(difference.x,difference.z)-guard.head_yaw,-PI,PI)
		# Native guard halfAngle0x71, sheep-fetch adds0x92.
		if absf(angle)>float(0x71+0x92)*TAU/4096: continue
		# Native sheep fetching uses authored catch/no-catch zones and the
		# head cone; the extra generic scenery ray wrongly hid valid exits.
		chosen = actor; break
	frame += 1
	if chosen==null: return false
	targets = [chosen]
	var nearest: Node3D
	var distance = 2.5
	for actor in all:
		if actor==chosen or not can_fetch(actor): continue
		var diff = actor.global_position-chosen.global_position
		if absf(diff.y)>1.5: continue
		var length = Vector2(diff.x,diff.z).length()
		if length<distance: nearest = actor; distance = length
	if nearest: targets.append(nearest)
	if targets.size()==2 and targets[1]==guard.player: targets.reverse()
	guard._enter(guard.State.INVESTIGATE,"walk1")
	change("fetch","run2")
	return true
func change(next: String,clip: String):
	phase = next; elapsed = 0; guard.clip = clip; guard.clip_time = -.001
	guard.path.clear(); guard.repath = 0
func travel(target: Vector3,delta: float,speed: float) -> bool:
	var diff = target-guard.global_position; diff.y = 0
	# Begin pickup before the two solid capsules touch (~80cm apart).
	if diff.length()<1.0: return true
	guard.repath -= delta
	if guard.repath<=0 or guard.path.is_empty(): guard._route(target)
	while guard.path.size()>1 and guard.global_position.distance_to(guard.path[0])<.4: guard.path.remove_at(0)
	if guard.path.is_empty(): return false
	var direction = guard.path[0]-guard.global_position; direction.y = 0
	if direction.length_squared()>.0001:
		guard.rotation.y = lerp_angle(guard.rotation.y,atan2(direction.x,direction.z),minf(1,8*delta))
		var motion = direction.normalized()*minf(speed,direction.length()/delta)
		if not guard.rules.authorized.is_empty() and not OriginalSam.contains(guard.global_position+motion*delta,guard.rules.authorized,false):
			guard.force_nodes = true
			guard.repath = 0
			return false
		guard.velocity.x = motion.x; guard.velocity.z = motion.z
	return false
func travel_speed() -> float:
	# Sam::SetGoalFetch/SetGoalCarry=1100u/s for this guard mode.
	return 2.0 if int(guard.rules.mode)&(0x8000|0x20000) else 11.0
func travel_clip() -> String:
	return ("walk4" if carried.size()==1 else "walk5") if not carried.is_empty() else ("run2" if travel_speed()>2 else "walk1")
func animation_speed() -> float:
	return 4.0 if guard.clip in ["walk4","walk5"] and travel_speed()>2 else 1.0
func step(delta: float) -> bool:
	if not active(): return false
	if guard.state in [guard.State.STUNNED,guard.State.CATCH,guard.State.HYPNOTIZED]: reset(); return false
	elapsed += delta
	guard.velocity.x = 0; guard.velocity.z = 0
	if phase=="fetch":
		while not targets.is_empty() and not can_fetch(targets[0]): targets.pop_front()
		if targets.is_empty():
			if carried.is_empty(): finish(); return false
			change("return",travel_clip())
		elif travel(targets[0].global_position,delta,travel_speed()):
			change("pickup","carry1a" if carried.is_empty() else "carry3a")
	elif phase=="pickup":
		if targets.is_empty() or not can_fetch(targets[0]) or targets[0].global_position.distance_to(guard.global_position)>1.5:
			change("fetch",travel_clip())
		elif elapsed>=clip_duration():
			var actor = targets.pop_front(); attach(actor); carried.append(actor)
			change("lift","carry1b")
	elif phase=="lift" and elapsed>=clip_duration():
		change("fetch" if not targets.is_empty() else "return",travel_clip())
	elif phase=="return":
		var point = drop_point()
		if travel(point,delta,travel_speed()): change("putdown","carry2a")
	elif phase=="putdown" and elapsed>=clip_duration():
		for i in range(carried.size()): release(carried[i],drop_point()+Vector3((i-.5)*1.1,0,.7))
		carried.clear(); change("after","carry2b")
	elif phase=="after" and elapsed>=clip_duration(): finish()
	return active()
func clip_duration() -> float: return float(guard.visual.rig.animations[guard.clip].duration)
func drop_point() -> Vector3:
	var boxes: Array = guard.rules.get("put_sheep",[])
	if boxes.is_empty(): return guard.home
	var box = boxes[0]
	return GameSpace.original_point((Vector3(box.min[0],box.min[1],box.min[2])+Vector3(box.max[0],box.max[1],box.max[2]))*.5)
func attach(actor: Node3D):
	saved_bases[actor] = actor.global_basis
	saved_collision[actor] = [actor.collision_layer,actor.collision_mask]
	actor.collision_layer = 0; actor.collision_mask = 0
	guard.add_collision_exception_with(actor)
	if actor==guard.player:
		player_was_locked = actor.cinematic_controls_locked
		actor.interrupt_actions(); actor.cinematic_controls_locked = true; actor.velocity = Vector3.ZERO
		if actor.costume_visual: actor.costume_visual.set_sam_carried(true)
	else:
		actor.forget_attraction(); actor.sam_recovery_owner = guard
		actor.visual.idle("carry1b")
func release(actor: Node3D,point: Vector3):
	if not is_instance_valid(actor): return
	guard.remove_collision_exception_with(actor)
	var ray = PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point+Vector3.DOWN*6,1)
	ray.exclude = [guard.get_rid(),actor.get_rid()]
	var hit = guard.get_world_3d().direct_space_state.intersect_ray(ray)
	actor.global_position = hit.position+Vector3.UP*.02 if not hit.is_empty() else point
	if saved_bases.has(actor): actor.global_basis = saved_bases[actor]; saved_bases.erase(actor)
	if saved_collision.has(actor):
		actor.collision_layer = saved_collision[actor][0]; actor.collision_mask = saved_collision[actor][1]
		saved_collision.erase(actor)
	actor.velocity = Vector3.ZERO
	if actor==guard.player:
		actor.cinematic_controls_locked = player_was_locked
		if actor.costume_visual: actor.costume_visual.set_sam_carried(false)
		actor.ground_distance = 0; actor.last_ground_y = actor.global_position.y; actor.jump_origin_y = null
		actor.set_state(actor.WolfState.IDLE)
	else:
		actor.sam_recovery_owner = null; actor.last_floor_y = actor.global_position.y
		actor.begin_random_idle(true)
func update_attachments():
	for i in range(carried.size()):
		var actor = carried[i]
		if not is_instance_valid(actor): continue
		var matrices = guard.visual.legacy_skin.last_matrices
		var joint = 14 if i==0 else 20
		if joint>=matrices.size(): continue
		actor.global_transform = guard.visual.skeleton.global_transform*matrices[joint]
		actor.global_basis *= GameSpace.EXPORT_TO_GODOT
func finish():
	phase = ""; targets.clear()
	guard._enter(guard.State.RETURN_HOME,"walk1")
