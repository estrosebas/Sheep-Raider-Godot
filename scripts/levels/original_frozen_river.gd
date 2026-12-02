extends Node
# FrozenRiver and Crane share a queue of cargo, with native route and hook joint13.
var data: Dictionary
var player: RalphController
var crane: OriginalCinematicActor
var cargo: Dictionary = {}
var floes: Array = []
var floe_timer = 0.0
var crane_cargo: Node3D
var crane_stage = 0
var crane_time = 0.0
var crane_clips: Array[String] = []
var hook_attached = false
var saved_lock = false
var saved_collision: Dictionary = {}
var sounds: Dictionary
var audio: AudioStreamPlayer3D
var idle_audio: AudioStreamPlayer3D
var shot: Camera3D
var previous_camera: Camera3D

func _ready():
	var level = get_parent()
	player = level.player
	process_physics_priority = 150
	data = JSON.parse_string(FileAccess.get_file_as_string(level.asset_directory+"/data/frozen_river.json"))
	sounds = JSON.parse_string(FileAccess.get_file_as_string(level.asset_directory+"/data/ai_audio.json"))
	crane = level.get_node("Crane_%d"%int(data.crane.res))
	crane.idle_clip = ""
	var dummy = level.get_node_or_null("FrozenRiver_%d"%int(data.river.res))
	if dummy: dummy.hide()
	for id in data.floes:
		var floe = level.get_node("SlidingIceCube_%d"%int(id))
		floes.append(floe)
		hide_floe(floe)
	audio = preload("res://scripts/audio/original_character_audio.gd").new()
	crane.add_child(audio); audio.configure_native(true)
	idle_audio = preload("res://scripts/audio/original_character_audio.gd").new()
	crane.add_child(idle_audio); idle_audio.configure_native(true,-5)
	player.respawned.connect(reset_river)
	add_to_group("frozen_rivers")

func contains(point: Vector3) -> bool:
	return OriginalSam.contains(point,data.water,false)

func owns(actor: Node3D) -> bool:
	return cargo.has(actor) or crane_cargo==actor

func point(index: int) -> Vector3:
	var p: Array = data.trajectory[index]
	return GameSpace.original_point(Vector3(p[0],p[1],p[2]))

func next_node(position: Vector3) -> int:
	var nearest = 0
	var best = INF
	for index in range(data.trajectory.size()):
		var target = point(index); target.y = position.y
		var distance = position.distance_squared_to(target)
		if distance<best: best = distance; nearest = index
	return mini(nearest+1,data.trajectory.size()-1)

func register_actor(actor: Node3D) -> bool:
	if owns(actor) or not contains(actor.global_position): return false
	if actor==player and cargo.keys().has(player): return false
	if actor is OriginalSheep:
		for other in cargo: if other is OriginalSheep: return false
		actor.forget_attraction()
	cargo[actor] = {"node":next_node(actor.global_position),"physics":actor.is_physics_processing(),"waiting":false}
	if actor!=player: actor.set_physics_process(false)
	return true

func hide_floe(floe):
	floe.set_physics_process(false)
	floe.hide()
	floe.shape.set_deferred("disabled",true)

func _physics_process(delta: float):
	if player.cinematic_controls_locked and crane_cargo!=player: return
	floe_timer += delta
	if floe_timer>10 and crane_cargo==null:
		for floe in floes:
			if not owns(floe):
				floe_timer = 0
				floe.reset_cube()
				floe.global_position = point(0)
				floe.global_position.y = -float(data.water[0].min[1])*.01-1.1
				floe.shape.set_deferred("disabled",false)
				floe.show()
				floe.visual.idle("stand1")
				register_actor(floe)
				break
	var ordered = cargo.keys()
	ordered.sort_custom(func(a,b): return priority(a)<priority(b))
	for actor in ordered:
		if not is_instance_valid(actor): cargo.erase(actor); continue
		move_cargo(actor,cargo[actor],delta)
	if crane_cargo: step_crane(delta)
	else:
		crane.sample_animation("stand",fmod(floe_timer,float(crane.rig.animations.stand.duration)),true)
		if not idle_audio.playing and sounds.has("292"):
			var stream: AudioStreamWAV = load(sounds["292"]).duplicate()
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD; stream.loop_end = roundi(stream.mix_rate*stream.get_length())
			idle_audio.stream = stream; idle_audio.play()

func move_cargo(actor: Node3D,record: Dictionary,delta: float):
	if record.waiting: return
	var target = point(int(record.node)); target.y = actor.global_position.y
	if actor==player: player.skeleton.rotation.y += TAU*8.0/4096*60*delta
	else: actor.rotation.y += TAU*8.0/4096*60*delta
	if actor.global_position.distance_to(target)<.5:
		if int(record.node)==data.trajectory.size()-1:
			if not crane_cargo: begin_crane(actor)
			return
		for other in cargo:
			if other!=actor and int(cargo[other].node)==int(record.node)+1: return
		record.node += 1
		return
	var before = actor.global_position
	var riders = actor.riders() if actor is OriginalSlidingIce else []
	if actor is OriginalSlidingIce: actor._physics_process(0)
	actor.global_position = before.move_toward(target,1.5*delta)
	for rider in riders: rider.global_position += actor.global_position-before

func begin_crane(actor: Node3D):
	crane_cargo = actor
	cargo[actor].waiting = true
	var suffix = "3" if actor==player else "2" if actor is OriginalSheep else ""
	crane_clips.assign(["catch","catch1","move"+suffix,"put"+suffix,"put3a" if actor==player else "put2a" if actor is OriginalSheep else "put1","back"+suffix])
	crane_stage = 0; crane_time = 0; hook_attached = false
	idle_audio.stop()
	if actor==player:
		saved_lock = player.cinematic_controls_locked
		player.cinematic_controls_locked = true
		start_camera()

func step_crane(delta: float):
	var clip: String = crane_clips[crane_stage]
	var previous = crane_time
	crane_time += delta
	crane.sample_animation(clip,crane_time)
	for cue in crane.rig.animations[clip].sound_cues:
		if float(cue.time)>=previous and float(cue.time)<crane_time and sounds.has(str(int(cue.sound_id))):
			audio.stream = load(sounds[str(int(cue.sound_id))]); audio.play()
	if hook_attached:
		var target: Transform3D = crane.skeleton.global_transform*crane.legacy_skin.last_matrices[13]
		crane_cargo.global_position = target.origin
		if crane_cargo==player: player.water_motion.update_frozen_attachment(player)
	if crane_time>=float(crane.rig.animations[clip].duration):
		crane_time = 0; crane_stage += 1
		if crane_stage==1:
			hook_attached = true
			if crane_cargo is OriginalSlidingIce: floe_timer = 0
			if crane_cargo is OriginalSlidingIce: crane_cargo.rotation.y = -0x155*TAU/4096
			if crane_cargo is CollisionObject3D:
				saved_collision = {"layer":crane_cargo.collision_layer,"mask":crane_cargo.collision_mask}
				crane_cargo.collision_layer = 0; crane_cargo.collision_mask = 0
		elif crane_stage==4: drop_cargo()
		elif crane_stage>=crane_clips.size():
			if crane_cargo==player: player.cinematic_controls_locked = saved_lock
			cargo.erase(crane_cargo)
			crane_cargo = null
			end_camera()

func drop_cargo():
	hook_attached = false
	var offset = Vector3(1.4,0,-3.16) if crane_cargo==player else Vector3(3.14,0,-1.45) if crane_cargo is OriginalSheep else Vector3(-2.79,0,-2.06)
	crane_cargo.global_position = crane.global_position+offset
	if crane_cargo is CollisionObject3D and not saved_collision.is_empty():
		crane_cargo.collision_layer = saved_collision.layer; crane_cargo.collision_mask = saved_collision.mask
		saved_collision.clear()
	if crane_cargo==player:
		player.water_motion.begin_shore(player)
	elif crane_cargo is OriginalSlidingIce:
		crane_cargo.visual.idle("stand2")
		crane_cargo.remember_home()
		crane_cargo.set_physics_process(true)
	else: crane_cargo.set_physics_process(cargo[crane_cargo].physics)

func start_camera():
	if not GameLocalization.camera_assists_enabled(): return
	var definition: Dictionary = data.crane_camera
	previous_camera = get_viewport().get_camera_3d()
	shot = Camera3D.new(); add_child(shot)
	shot.global_position = GameSpace.original_point(Vector3(definition.eye[0],definition.eye[1],definition.eye[2]))
	shot.global_rotation = Vector3(-definition.rotation[0],definition.rotation[1],-definition.rotation[2])*TAU/4096
	shot.fov = rad_to_deg(2*atan(384.0/float(definition.focal)))
	preload("res://scripts/cinematics/sequence_camera_return.gd").start(get_parent(),previous_camera,shot,.8)

func end_camera():
	if is_instance_valid(shot):
		preload("res://scripts/cinematics/sequence_camera_return.gd").start(get_parent(),shot,player.camera,.9)
		shot.queue_free(); shot = null

func reset_river():
	if is_instance_valid(crane_cargo) and crane_cargo is CollisionObject3D and not saved_collision.is_empty():
		crane_cargo.collision_layer = saved_collision.layer; crane_cargo.collision_mask = saved_collision.mask
	if crane_cargo==player: player.cinematic_controls_locked = saved_lock
	crane_cargo = null; hook_attached = false; saved_collision.clear()
	for actor in cargo:
		if is_instance_valid(actor) and actor!=player: actor.set_physics_process(cargo[actor].physics)
	cargo.clear()
	for floe in floes: if is_instance_valid(floe): hide_floe(floe)
	floe_timer = 10
	end_camera()

func priority(actor: Node3D) -> int:
	return 0 if actor==player else 1 if actor is OriginalSheep else 2
