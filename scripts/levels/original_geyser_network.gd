extends Node
# Native GeyserIn, GeyserOut and WaterGeyser links and timed phases.
var player: RalphController
var entries: Array[Dictionary] = []
var outputs: Dictionary = {}
var passengers: Dictionary = {}
var jets: Dictionary = {}
var cooldown: Dictionary = {}
var sounds: Dictionary
const JET_RAMP_SECONDS = .45

func _ready():
	player = get_parent().player
	process_physics_priority = 200
	var base = get_parent().asset_directory
	sounds = JSON.parse_string(FileAccess.get_file_as_string(base+"/data/ai_audio.json"))
	var records = JSON.parse_string(FileAccess.get_file_as_string(base+"/data/geysers.json"))
	for source in records:
		var record: Dictionary = source.duplicate(true)
		record.node = get_parent().get_node("%s_%d"%[record.class_name,int(record.res)])
		record.node.idle_clip = ""
		record.clip = ""
		record.animation_time = 0.0
		record.audio = preload("res://scripts/audio/original_character_audio.gd").new()
		record.node.add_child(record.audio)
		record.audio.configure_native(true,-5)
		if int(record.class_id)==73:
			record.active = record.always
			record.remaining = 0.0
			record.corks = {}
			outputs[int(record.res)] = record
		else:
			record.phase = "idle"
			record.time = 0.0
			record.victim = null
			entries.append(record)
	for entry in entries:
		if int(entry.class_id)==72 and outputs[int(entry.output)].always: entry.phase = "active"
	player.respawned.connect(reset_network)
	add_to_group("geyser_networks")

func candidates() -> Array:
	return [player]+get_tree().get_nodes_in_group("sheep_targets")+get_tree().get_nodes_in_group("pushable_rocks")+get_tree().get_nodes_in_group("game_items")

func eligible(actor: Node3D) -> bool:
	if not is_instance_valid(actor) or actor.get_world_3d()!=player.get_world_3d() or not actor.is_visible_in_tree(): return false
	if passengers.has(actor) or jets.has(actor) or cooldown.has(actor): return false
	for river in get_tree().get_nodes_in_group("frozen_rivers"):
		if river.get_parent()==get_parent() and river.owns(actor): return false
	if actor==player: return not actor.cinematic_controls_locked and actor.current_state not in [player.WolfState.PIT_FALL,player.WolfState.BLAST_DEATH,player.WolfState.SAM_DEATH]
	if actor is OriginalSheep: return not actor.dead and not actor.carried_by and not is_instance_valid(actor.sam_recovery_owner)
	if actor is GameItem: return actor.available and not is_instance_valid(actor.holder)
	return true

func pose(record: Dictionary,clip: String,delta: float,loop: bool):
	if record.clip!=clip:
		record.clip = clip
		record.animation_time = 0.0
	else: record.animation_time += delta
	record.node.sample_animation(clip,record.animation_time,loop)

func cue(record: Dictionary,id: int,on: bool):
	var camera = get_viewport().get_camera_3d()
	if camera:
		var distance = record.node.global_position.distance_to(camera.global_position)
		if distance>27.5: on = false
		elif not record.audio.playing and distance>25: return
	if not on:
		record.audio.stop()
		return
	if record.audio.playing or not sounds.has(str(id)): return
	var stream: AudioStreamWAV = load(sounds[str(id)]).duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.mix_rate*stream.get_length())
	record.audio.stream = stream
	record.audio.play()

func _physics_process(delta: float):
	if player.current_state in [player.WolfState.PIT_FALL,player.WolfState.BLAST_DEATH,player.WolfState.SAM_DEATH]:
		if passengers.has(player) or jets.has(player): reset_network()
		return
	if player.cinematic_controls_locked and not passengers.has(player) and not jets.has(player): return
	for actor in cooldown.keys():
		cooldown[actor] -= delta
		if cooldown[actor]<=0 or not is_instance_valid(actor): cooldown.erase(actor)
	for record in outputs.values():
		if not record.always: record.remaining = maxf(0,record.remaining-delta)
		record.active = (record.always or record.remaining>0) and record.corks.is_empty()
		var clip = "stand0"
		if record.active:
			clip = "torna3" if record.clip not in ["torna3","tostand2"] else record.clip
			if clip=="torna3" and record.animation_time>=float(record.node.rig.animations.torna3.duration): clip = "tostand2"
		elif record.clip in ["torna3","tostand2"] or (record.clip=="torna4" and record.animation_time<float(record.node.rig.animations.torna4.duration)):
			clip = "torna4"
		pose(record,clip,delta,clip=="tostand2")
		cue(record,303,record.active)
	for record in entries: step_entry(record,delta)
	for actor in passengers.keys():
		if not is_instance_valid(actor): passengers.erase(actor); continue
		step_passenger(actor,passengers[actor],delta)
	for record in outputs.values():
		if not record.active: continue
		for actor in candidates():
			if eligible(actor) and OriginalSam.contains(actor.global_position,record.detect): start_jet(actor,record)
	for actor in jets.keys():
		if not is_instance_valid(actor): jets.erase(actor); continue
		step_jet(actor,jets[actor],delta)

func step_entry(record: Dictionary,delta: float):
	record.time += delta
	if int(record.class_id)==186:
		var clip = {"idle":"stand","water_wait":"stand","water_in":"whirl","suck":"whirl1","water_out":"whirl2","transit":"stand"}.get(record.phase,"stand")
		pose(record,clip,delta,clip in ["stand","whirl1"])
		cue(record,305,record.phase=="suck")
		if record.phase!="idle": return
		for actor in candidates():
			if not eligible(actor) or not (actor==player or actor is OriginalSheep): continue
			# The level08 cold-river failure is owned by WaterMotion. Only the
			# crane's river is a rescue zone for frozen Ralph in this port.
			if actor==player and get_parent().has_node("FrozenRiverController"): continue
			if OriginalSam.contains(actor.global_position,record.detect): capture(actor,record); break
		return
	var output: Dictionary = outputs[int(record.output)]
	if record.phase=="corked":
		cue(record,303,false)
		var rock_present = is_instance_valid(record.victim) and OriginalSam.contains(record.victim.global_position,record.detect)
		if rock_present:
			record.time = 0
			if record.get("cork_pull",0.0)>0:
				record.cork_pull = maxf(0,record.cork_pull-delta)
				var target: Vector3 = record.node.global_position
				target.y = record.victim.global_position.y
				record.victim.global_position = record.victim.global_position.move_toward(target,8*delta)
		elif record.time>=float(record.cork_seconds):
			output.corks.erase(int(record.res))
			record.phase = "active"; record.time = 0
		pose(record,"tostand1",delta,true)
		return
	if record.phase in ["suck","transit"]:
		pose(record,"torna4",delta,false)
		return
	if record.phase=="idle" and record.time>=float(record.idle_seconds): record.phase = "active"; record.time = 0
	if record.phase=="active" and not output.always and record.time>=float(record.active_seconds):
		record.phase = "idle"; record.time = 0
		output.remaining = float(record.active_seconds)
	if record.phase=="active":
		var clip = "torna3" if record.clip not in ["torna3","tostand1"] else record.clip
		if clip=="torna3" and record.animation_time>=float(record.node.rig.animations.torna3.duration): clip = "tostand1"
		pose(record,clip,delta,clip=="tostand1")
		for rock in get_tree().get_nodes_in_group("pushable_rocks"):
			if not eligible(rock) or not OriginalSam.contains(rock.global_position,record.detect): continue
			rock.stop_push(false)
			record.victim = rock
			record.phase = "corked"; record.time = 0
			record.cork_pull = .19
			output.corks[int(record.res)] = {"rock":rock,"detect":record.detect}
			break
		if record.phase=="active":
			for actor in candidates():
				if actor.is_in_group("pushable_rocks") or not eligible(actor): continue
				if OriginalSam.contains(actor.global_position,record.detect): capture(actor,record); break
	else:
		var closing = record.clip in ["torna3","tostand1"] or (record.clip=="torna4a" and record.animation_time<float(record.node.rig.animations.torna4a.duration))
		pose(record,"torna4a" if closing else "stand0",delta,false)
	cue(record,303,record.phase=="active")

func save_actor(actor: Node3D) -> Dictionary:
	var saved = {"physics":actor.is_physics_processing(),"basis":actor.global_basis}
	if actor is CharacterBody3D: saved.velocity = actor.velocity
	if actor is CollisionObject3D:
		saved.layer = actor.collision_layer
		saved.mask = actor.collision_mask
	if actor==player:
		player.interrupt_actions()
		if is_instance_valid(player.inventory.equipped_node): player.inventory.equipped_node.deactivate()
		saved.lock = player.cinematic_controls_locked
		player.cinematic_controls_locked = true
		player.velocity = Vector3.ZERO
	else: actor.set_physics_process(false)
	if actor is OriginalSheep: actor.forget_attraction()
	return saved

func capture(actor: Node3D,record: Dictionary):
	var saved = save_actor(actor)
	saved.entry = record
	saved.origin = actor.global_position
	saved.time = 0.0
	saved.phase = "suck"
	saved.duration = float(player.run_data.animations.geyser_in.duration) if actor==player else 1.3
	if actor is CollisionObject3D:
		actor.collision_layer = 0; actor.collision_mask = 0
	record.phase = "suck"; record.time = 0
	if int(record.class_id)==186:
		saved.phase = "water_wait"
		record.phase = "water_wait"
		record.node.global_position = actor.global_position
		record.node.global_position.y = -float(record.detect[0].min[1])*.01-2
	passengers[actor] = saved
	if actor==player and saved.phase=="suck": player.play_anim("geyser_in")
	elif actor is OriginalSheep: actor.visual.idle("torna4" if actor.visual.rig.animations.has("torna4") else "walk2")

func step_passenger(actor: Node3D,saved: Dictionary,delta: float):
	saved.time += delta
	var entry: Dictionary = saved.entry
	if saved.phase=="water_wait":
		if saved.time>=1.5:
			saved.phase = "water_in"; saved.time = 0
			entry.phase = "water_in"
	elif saved.phase=="water_in":
		if saved.time>=float(entry.node.rig.animations.whirl.duration):
			saved.phase = "suck"; saved.time = 0
			entry.phase = "suck"
			if actor==player: player.play_anim("geyser_in")
	elif saved.phase=="water_out":
		if saved.time>=float(entry.node.rig.animations.whirl2.duration):
			saved.phase = "transit"; saved.time = float(entry.transit_seconds)
	elif saved.phase=="suck":
		actor.global_position = saved.origin.lerp(entry.node.global_position,minf(1,saved.time/.84))
		if saved.time>=float(saved.duration):
			saved.phase = "water_out" if int(entry.class_id)==186 else "transit"
			saved.time = 0
			actor.hide()
			entry.phase = saved.phase
	elif saved.time>=float(entry.transit_seconds):
		actor.show()
		var output: Dictionary = outputs[int(entry.output)]
		output.remaining = float(entry.get("active_seconds",5))
		actor.global_position = GameSpace.original_point(Vector3(output.wolf_trajectory[0][0],output.wolf_trajectory[0][1],output.wolf_trajectory[0][2])) if actor==player else output.node.global_position
		if actor is CollisionObject3D:
			actor.collision_layer = saved.layer; actor.collision_mask = saved.mask
		passengers.erase(actor)
		entry.phase = "idle"; entry.time = 0
		start_jet(actor,output,saved)

func start_jet(actor: Node3D,output: Dictionary,saved: Dictionary = {}):
	if saved.is_empty(): saved = save_actor(actor)
	saved.output = output
	saved.time = 0.0
	saved.emerging = actor==player and saved.has("entry")
	saved.emergence_delay = emergence_delay() if saved.emerging else 0.0
	jets[actor] = saved
	actor.show()
	if actor==player:
		# MSG_GEYSER_OUT(arg=1) plays TORNA5 only for a transported passenger.
		# Entering an existing jet sends arg=0 and retains ordinary fall motion.
		player.set_state(player.WolfState.FALL)
		player.play_anim("geyser_out" if saved.emerging else "fall")
		if saved.emerging:
			# step_jet owns this pose's clock. Automatic playback would advance
			# it again between physics ticks and finish TORNA5 a frame early.
			saved.animation_callback = player.animation_player.callback_mode_process
			player.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func emergence_delay() -> float:
	# Use the built clip's key times: imported source segments and Godot
	# animation keys need not share the same boundary convention.
	var animation = player.animation_player.get_animation("geyser_out")
	var track = animation.find_track(NodePath("Skeleton3D:joint_01"),Animation.TYPE_SCALE_3D)
	if track<0: return 0.0
	for index in range(animation.track_get_key_count(track)):
		var scale: Vector3 = animation.track_get_key_value(track,index)
		if minf(scale.x,minf(scale.y,scale.z))>=.5:
			return animation.track_get_key_time(track,index)
	return 0.0

func step_jet(actor: Node3D,saved: Dictionary,delta: float):
	saved.time += delta
	var output: Dictionary = saved.output
	var points: Array = output.wolf_trajectory if actor==player else output.trajectory
	var a = GameSpace.original_point(Vector3(points[0][0],points[0][1],points[0][2]))
	var b = GameSpace.original_point(Vector3(points[1][0],points[1][1],points[1][2]))
	# Native speedPerUnit is an integer ratio in centimetres, capped at2000u/s.
	var speed_per_unit = floorf(4000.0/maxf(1,a.distance_to(b)*100))
	var speed = clampf((40.0 if actor==player else 25.0)-speed_per_unit*actor.global_position.distance_to(a),0,20)
	if actor==player:
		var ramp = clampf((saved.time-float(saved.emergence_delay))/JET_RAMP_SECONDS,0,1)
		speed *= smoothstep(0,1,ramp)
		if saved.emerging:
			var duration = player.animation_player.get_animation("geyser_out").length
			if saved.time<duration:
				# One physics clock drives the reveal and the physical ascent.
				player.animation_player.seek(saved.time,true)
				player.animation_player.advance(0)
				player.apply_legacy_reaction_pose()
			else:
				saved.emerging = false
				player.animation_player.callback_mode_process = saved.animation_callback
				player.play_anim("fall")
	var velocity = (b-a).normalized()*speed
	if actor==player:
		var input = Input.get_vector("move_left","move_right","move_forward","move_backward")
		velocity += player.movement_camera_basis()*Vector3(input.x,0,input.y)*2.5
	if actor is CharacterBody3D:
		actor.velocity = velocity
		actor.move_and_slide()
	else: actor.global_position += velocity*delta
	if not OriginalSam.contains(actor.global_position,output.detect) or not output.active:
		release_actor(actor,saved)
		jets.erase(actor)
		cooldown[actor] = .4

func release_actor(actor: Node3D,saved: Dictionary):
	actor.show()
	actor.global_basis = saved.basis
	if actor is CollisionObject3D:
		actor.collision_layer = saved.layer; actor.collision_mask = saved.mask
	actor.set_physics_process(saved.physics)
	if actor==player:
		if saved.has("animation_callback"):
			player.animation_player.callback_mode_process = saved.animation_callback
		player.cinematic_controls_locked = saved.lock
		if player.current_state not in [player.WolfState.PIT_FALL,player.WolfState.BLAST_DEATH,player.WolfState.SAM_DEATH]:
			# The source jet translates Ralph externally. Its force is not stored
			# in Wolf's own velocity and must not turn into a second launch here.
			var previous_velocity: Vector3 = saved.get("velocity",Vector3.ZERO)
			player.velocity.y = minf(0,previous_velocity.y)
			player.set_state(player.WolfState.FALL)
			player.play_anim("fall")
			player.animation_player.advance(0)
			player.apply_legacy_reaction_pose()
		player.jump_origin_y = player.global_position.y
		player.last_ground_y = player.global_position.y
	elif actor is OriginalSheep: actor.begin_random_idle(true)
	elif actor is GameItem: actor.home_position = actor.global_position

func reset_network():
	for collection in [passengers,jets]:
		for actor in collection:
			if is_instance_valid(actor): release_actor(actor,collection[actor])
		collection.clear()
	cooldown.clear()
	for output in outputs.values(): output.corks.clear()
	for entry in entries: entry.phase = "idle"; entry.time = 0; entry.victim = null

func _exit_tree():
	reset_network()
