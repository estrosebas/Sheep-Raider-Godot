extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failures += 1; printerr(message)
func run():
	SaveFiles.startup_offered = true; SaveFiles.pending = {}
	SaveFiles.directory = "user://ice_buttons_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	GameLocalization.camera_assists = false
	var level = load("res://scenes/levels/Level07.tscn").instantiate()
	root.add_child(level); current_scene = level
	for i in range(45): await physics_frame
	var movie = level.get_node("LevelCinematics").movies[0]
	if movie.playing: movie.finish_sequence(true)
	level.get_node("LevelCinematics").set_process(false)
	level.player.cinematic_controls_locked = false
	level.player.set_physics_process(false)
	level.player.global_position = Vector3(0,100,0)
	for npc in get_nodes_in_group("sam_guards")+get_nodes_in_group("sheep_targets"): npc.set_physics_process(false)
	var cube = level.get_node("SlidingIceCube_43")
	var buttons = {}
	for button in get_nodes_in_group("pressure_buttons"):
		buttons[int(button.get_meta("original_resource"))] = button
	for pair in [[Vector3.LEFT,37,64],[Vector3.RIGHT,36,66]]:
		cube.start_slide(pair[0])
		for i in range(180): await physics_frame
		var button = buttons[pair[1]]
		var centre = cube.box_at(cube.global_position).get_center()
		print("Cube43: ",cube.global_position," button ",pair[1],": ",button.global_position," centre error X: ",absf(centre.x-button.global_position.x))
		check(cube.speed==0 and cube.bounced,"Cube finishes one short rebound")
		check(absf(centre.x-button.global_position.x)<.06,"Native endpoint rebound centres cube on button along travel axis")
		check(button.pressed and cube in button.occupants,"Cube weight presses native button")
		var gate: Node
		for node in get_nodes_in_group("falling_gates"):
			if int(node.get_meta("original_resource",-1))==pair[2]: gate = node
		check(gate!=null and gate.opened,"Cube opens linked gate without Ralph or sheep")
		if pair[1]==36: check(not buttons[37].pressed,"Leaving first button releases it")
	cube.global_position = Vector3(0,100,0)
	for i in range(3): await physics_frame
	check(not buttons[36].pressed,"Removing cube releases button")
	for node in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): node.stop(); node.stream = null
	level.queue_free(); await process_frame
	print("Ice rebound alignment / native buttons / gate response: %d failures"%failures)
	quit(failures)
