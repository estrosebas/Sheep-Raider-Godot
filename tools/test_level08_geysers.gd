extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failures += 1; push_error(message)
func center(box: Dictionary) -> Vector3:
	return GameSpace.original_point((Vector3(box.min[0],box.min[1],box.min[2])+Vector3(box.max[0],box.max[1],box.max[2]))*.5)
func run():
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://geysers_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	var level = load("res://scenes/levels/Level08.tscn").instantiate()
	root.add_child(level); current_scene = level
	for frame in range(60): await physics_frame
	var cine = level.get_node("LevelCinematics")
	cine.set_process(false)
	if cine.active_movie: cine.active_movie.finish_sequence(false)
	check(root.get_camera_3d()!=level.player.camera,"Intro returns through a blending camera")
	await create_timer(1.1).timeout
	check(root.get_camera_3d()==level.player.camera,"Blend completes at Ralph's camera")
	var player = level.player
	var original_animation_callback = player.animation_player.callback_mode_process
	player.set_physics_process(false)
	player.restart_fade_remaining = 0
	player.cinematic_controls_locked = false
	for sam in get_nodes_in_group("sam_guards"): sam.set_physics_process(false)
	var network = level.get_node("GeyserNetwork")
	network.set_physics_process(false)
	check(network.entries.size()==27 and network.outputs.size()==31,"All native mouths and output links imported")
	for entry in network.entries: check(network.outputs.has(int(entry.output)),"Every entrance has an actual output")
	for pair in [[level.get_node("GeyserIn_35"),"tostand1"],[level.get_node("GeyserOut_33"),"tostand2"],[level.get_node("WaterGeyser_138"),"whirl1"]]:
		var visual = pair[0]
		var clip: String = pair[1]
		var duration = float(visual.rig.animations[clip].duration)
		visual.sample_animation(clip,0,true)
		var first: Array = visual.legacy_skin.last_matrices.duplicate()
		visual.sample_animation(clip,duration-.00001,true)
		var max_error = 0.0
		for index in range(first.size()):
			max_error = maxf(max_error,first[index].origin.distance_to(visual.legacy_skin.last_matrices[index].origin))
		check(max_error<.01,"Vortex loop position remains continuous at seam")
	var entry: Dictionary = network.entries.filter(func(record): return int(record.res)==35)[0]
	entry.phase = "active"; entry.time = 0
	player.global_position = center(entry.detect[0])
	network._physics_process(.016)
	check(network.passengers.has(player) and player.animation_player.current_animation=="geyser_in","Mouth captures Ralph with TORNA4")
	var saw_emergence = false
	var saw_revealed = false
	var saw_fall = false
	for frame in range(300):
		network._physics_process(1.0/60)
		if network.jets.has(player):
			var ride: Dictionary = network.jets[player]
			if ride.emerging:
				saw_emergence = true
				check(player.animation_player.current_animation=="geyser_out","Transported passenger uses TORNA5")
				if ride.time<ride.emergence_delay:
					check(player.velocity.length()<.001,"Passenger waits at outlet during the hidden reveal frames")
				elif ride.time>ride.emergence_delay+.02:
					saw_revealed = true
					check(player.skeleton.get_bone_pose_scale(1).length()>.8,"Ralph is full size once ascent begins")
			else:
				saw_fall = true
				check(player.animation_player.current_animation=="fall","Ejection finishes in ordinary fall instead of holding its final pose")
		await physics_frame
		if not network.passengers.has(player) and not network.jets.has(player): break
	check(not network.passengers.has(player) and not network.jets.has(player) and not player.cinematic_controls_locked,"Linked output ejects Ralph and restores control")
	check(player.animation_player.callback_mode_process==original_animation_callback,"Ejection restores the ordinary animation clock")
	check(saw_emergence and saw_revealed and saw_fall,"Transit exercises hidden reveal, visible ascent and fall phases")
	check(player.velocity.y<=0 and player.skeleton.get_bone_pose_scale(1).length()>.8,"Release removes the jet impulse and restores normal body scale")
	check(player.global_position.distance_to(entry.node.global_position)>5,"Transit actually reaches a different part of the native map")
	print("Ralph output position ",player.global_position)
	var water_entry: Dictionary = network.entries.filter(func(record): return int(record.class_id)==186)[0]
	network.cooldown.erase(player)
	player.global_position = center(water_entry.detect[0])
	network._physics_process(.016)
	check(not network.passengers.has(player),"The level08 cold-river failure is reserved for its death controller")
	# Exercise this mouth's original link independently of the level08 death rule.
	network.capture(player,water_entry)
	check(network.passengers.has(player) and water_entry.phase=="water_wait","Water vortex starts its native swallow delay")
	for frame in range(480):
		network._physics_process(1.0/60)
		await physics_frame
		if not network.passengers.has(player) and not network.jets.has(player): break
	check(not network.passengers.has(player) and not network.jets.has(player) and not player.cinematic_controls_locked,"Water whirl phases reach their linked output and release Ralph")
	check(player.global_position.distance_to(water_entry.node.global_position)>5,"Water whirl moves Ralph to its actual linked outlet")
	var jet: Dictionary = network.outputs[33]
	player.global_position = center(jet.detect[0])
	network.cooldown.erase(player)
	var jet_height = player.global_position.y
	for frame in range(4): network._physics_process(1.0/60); await physics_frame
	check(network.jets.has(player) and player.global_position.y>jet_height and player.global_position.y<jet_height+.15,"Direct jet starts with a gradual upward push")
	check(player.animation_player.current_animation=="fall" and player.skeleton.get_bone_pose_scale(1).length()>.8,"Entering an existing jet does not shrink Ralph with TORNA5")
	var peak_speed = player.velocity.y
	var max_step = 0.0
	for frame in range(120):
		var previous: Vector3 = player.global_position
		network._physics_process(1.0/60)
		max_step = maxf(max_step,previous.distance_to(player.global_position))
		peak_speed = maxf(peak_speed,player.velocity.y)
		await physics_frame
		if not network.jets.has(player): break
	check(peak_speed>10 and max_step<.4,"Jet ramps into its native push without position jumps")
	check(not network.jets.has(player) and not player.cinematic_controls_locked and player.velocity.y<=0,"Leaving the jet restores controls without a second upward launch")
	network.reset_network()
	player.cinematic_controls_locked = false
	player.global_position = Vector3(0,100,0)
	var rock = get_nodes_in_group("pushable_rocks")[0]
	rock.set_physics_process(false)
	var rock_home = rock.global_position
	rock.global_position = center(entry.detect[0])
	entry.phase = "active"; entry.time = 0
	network._physics_process(.016)
	check(entry.phase=="corked","Rock plugs an entrance instead of being teleported")
	network._physics_process(.016)
	check(not network.outputs[int(entry.output)].active,"Rock stops its linked output")
	rock.global_position = rock_home
	for frame in range(260): network._physics_process(1.0/60)
	check(entry.phase!="corked","Removing rock releases the native cork delay")
	var umbrella = level.get_node("Umbrella_113")
	check(level.get_node("Mailbox_103").items.has(umbrella),"Mailbox delivers functional umbrella")
	player.global_position = GameSpace.from_export(Vector3(level.manifest.spawn.pos[0],level.manifest.spawn.pos[1],level.manifest.spawn.pos[2]))
	player.cinematic_controls_locked = false
	player.velocity = Vector3.ZERO
	player.set_state(player.WolfState.IDLE)
	for frame in range(30): player._physics_process(1.0/60); await physics_frame
	check(player.is_on_floor(),"Umbrella input fixture begins on native ground")
	umbrella.equip_to(player)
	player.inventory.equipped_node = umbrella
	umbrella.use_item(player)
	check(umbrella.active and player.animation_player.current_animation in ["umbrella_2","umbrella_6"],"Umbrella opens with matching hand and body animations")
	for frame in range(130): umbrella.step_umbrella(player,1.0/60); await physics_frame
	check(umbrella.phase=="open","Umbrella reaches its open state")
	var start_y = player.global_position.y
	Input.action_press("jump")
	for frame in range(2): umbrella.step_umbrella(player,1.0/60); await physics_frame
	Input.action_release("jump")
	check(umbrella.phase=="jump_start","Ordinary jump input enters umbrella ground jump")
	for frame in range(25): umbrella.step_umbrella(player,1.0/60); await physics_frame
	check(player.global_position.y>start_y+1.5,"Ground jump uses the native two metre rise")
	start_y = player.global_position.y
	Input.action_press("jump")
	for frame in range(2): umbrella.step_umbrella(player,1.0/60); await physics_frame
	Input.action_release("jump")
	check(umbrella.phase=="rise","Airborne jump input starts umbrella air hop")
	for frame in range(21): umbrella.step_umbrella(player,1.0/60); await physics_frame
	check(player.global_position.y>start_y+.8,"Air hop raises Ralph by the native metre")
	umbrella.use_item(player)
	for frame in range(130): umbrella.step_umbrella(player,1.0/60); await physics_frame
	check(umbrella.phase=="closed" and not umbrella.active,"Umbrella closes and releases ordinary movement")
	network.reset_network()
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
	level.queue_free(); await process_frame
	print("Level08 geysers / links / rock cork / umbrella / smooth camera: %d failures"%failures)
	quit(failures)
