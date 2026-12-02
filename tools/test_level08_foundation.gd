extends SceneTree

var failures = 0

func _init():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		failures += 1
		push_error(message)

func run():
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://level08_test_%d" % Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help:
		help.automatic = false
	var level = load("res://scenes/levels/Level08.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for frame in range(100):
		await physics_frame
	check(level.entities.size() == 111, "All native level08 entities imported")
	check(level.manifest.collision_triangles == 7570, "Native collision imported")
	check(level.get_node("Flock").sheep.size() == 10, "Ten sheep connected")
	var cinematics = level.get_node("LevelCinematics")
	check(cinematics.movies.size() == 4 and cinematics.intro_id == 3, "Four movies with native entry trigger")
	if cinematics.active_movie:
		cinematics.active_movie.finish_sequence(true)
	for frame in range(100):
		await physics_frame
	check(level.player.is_on_floor(), "Player rests on original spawn ground")
	check(level.get_node("Checkpoints").entries.size() == 7, "Seven native checkpoints")
	check(get_nodes_in_group("ice_cubes").size() == 1, "Ice block uses shared controller")
	check(level.get_node("Mailbox_102").items.size() == 1, "Hairdryer mailbox connected")
	check(level.get_node("BGMPlayer").playing, "Music connected")
	for audio in level.find_children("*", "AudioStreamPlayer", true, false) + level.find_children("*", "AudioStreamPlayer3D", true, false):
		audio.stop()
		audio.stream = null
	level.queue_free()
	await process_frame
	print("Level08 foundation: %d failures" % failures)
	quit(failures)
