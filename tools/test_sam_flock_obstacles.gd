extends SceneTree

func _init():
	call_deferred("run")

func run():
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://sam_flock_%d" % Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help:
		help.automatic = false
	var level = load("res://scenes/levels/Level07.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for frame in range(45):
		await physics_frame
	var cinematics = level.get_node("LevelCinematics")
	if cinematics.active_movie:
		cinematics.active_movie.finish_sequence(true)
	cinematics.set_process(false)
	var player = level.player
	player.set_physics_process(false)
	player.cinematic_controls_locked = false
	player.item_costume = "sheep"
	player.restart_fade_remaining = 0
	player.global_position = Vector3(240,254.36,-278)
	var sam = level.get_node("Sam_48")
	sam.set_physics_process(false)
	sam.initialized = true
	sam.global_position = Vector3(240,254.36,-286)
	var sheep = get_nodes_in_group("sheep_targets")
	for index in range(sheep.size()):
		sheep[index].set_physics_process(false)
		sheep[index].global_position = Vector3(240+(index-1)*.85,254.36,-282) if index<3 else Vector3(250,254,-300-index)
	# Force the normal fetch entry, keeping the intervening sheep solid.
	var recovery = sam.sheep_recovery
	sam._enter(sam.State.INVESTIGATE,"walk1")
	recovery.targets.assign([player])
	recovery.change("fetch","run2")
	var reached = false
	var sideways = 0.0
	for frame in range(600):
		sam._physics_process(1.0/60)
		sideways = maxf(sideways,absf(sam.global_position.x-240))
		if recovery.phase=="pickup":
			reached = true
			break
		await physics_frame
	var success = reached and sideways>1.0
	print("Sam solid flock detour: reached=",reached," lateral=",sideways," position=",sam.global_position)
	if not success:
		push_error("Sam must go around three solid sheep and reach Ralph")
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false):
		audio.stop()
		audio.stream = null
	level.queue_free()
	await process_frame
	quit(0 if success else 1)
