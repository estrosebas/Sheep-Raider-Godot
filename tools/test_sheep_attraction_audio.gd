extends SceneTree
var failures = 0

func _init(): call_deferred("run")
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)

func run():
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://sheep_audio_%d" % Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	var level = load("res://scenes/levels/Level07.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for frame in range(45): await physics_frame
	var cine = level.get_node("LevelCinematics")
	if cine.active_movie: cine.active_movie.finish_sequence(true)
	cine.set_process(false)
	level.player.cinematic_controls_locked = false
	level.player.set_physics_process(false)
	level.get_node("Sam_48").set_physics_process(false)
	var sheep = level.get_node("Sheep_49")
	for member in get_nodes_in_group("sheep_targets"): member.set_physics_process(false)
	var sound = sheep.get_children().filter(func(child): return child.get_script()==preload("res://scripts/actors/sheep_animation_audio.gd"))[0]
	sound.set_process(false)
	check(sound.audio.get_parent()==sheep and sound.audio.global_position.is_equal_approx(sheep.global_position),"Hop emitter inherits the sheep world position")
	var camera = level.get_viewport().get_camera_3d()
	var camera_position = camera.global_position
	camera.global_position = sheep.global_position+Vector3.BACK*10
	sound.audio.update_gain()
	check(is_equal_approx(db_to_linear(sound.audio.volume_db),40.0/48.0),"Ten metres retain native 83 percent volume")
	camera.global_position = sheep.global_position+Vector3.BACK*20
	sound.audio.update_gain()
	check(is_equal_approx(db_to_linear(sound.audio.volume_db),30.0/48.0) and sound.audio.max_distance==0,"Twenty metres retain native 62 percent volume without Godot cutoff")
	camera.global_position = camera_position
	sheep.visual.idle("walk2")
	sheep.visual.idle_time = .19
	sound._process(0)
	check(not sound.audio.playing,"No hop before its animation event")
	sheep.visual.idle_time = .21
	sound._process(0)
	check(sound.audio.playing and sound.audio.stream.resource_path.ends_with("62.wav"),"WALK2 triggers native SMOJPMOV at .20")
	sound.audio.stop()
	sheep.visual.idle_time = .86
	sound._process(0)
	check(sound.audio.playing,"Second hop occurs at .85")
	sound.audio.stop()
	sheep.visual.idle_time = 1.51
	sound._process(0)
	check(sound.audio.playing,"Hop repeats at next animation cycle")
	sound.audio.stop()
	sheep.visual.idle("walk3")
	sheep.visual.idle_time = .3
	sound._process(0)
	check(not sound.audio.playing,"Ordinary WALK3 respects its silent native event list")
	var lettuce = LettuceItem.new()
	level.add_child(lettuce)
	lettuce.equip_to(level.player)
	check(lettuce.scent_strength()>0 and not lettuce.eat(3),"Held lettuce attracts but cannot be eaten")
	sheep.global_position = lettuce.scent_position()+Vector3(.5,0,0)
	sheep.forget_attraction()
	sheep.flock.reservations = {lettuce:sheep}
	sheep.flock_phase = "approach"
	sheep.flock_target = lettuce
	sheep._physics_process(.016)
	check(sheep.visual.idle_clip=="stand2" and not sheep.sheep_audio.playing,"Sheep waits at held lettuce without eating audio")
	lettuce.store()
	check(lettuce.scent_strength()==0,"Stored lettuce stops attracting")
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false):
		audio.stop()
		audio.stream = null
	level.queue_free()
	await process_frame
	print("Sheep native hop events / held lettuce: %d failures" % failures)
	quit(failures)
