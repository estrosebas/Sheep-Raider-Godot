extends SceneTree
# Cold-load a signed exported ZIP through the real bootstrap, using an
# isolated --updates-test-config and --release-sequence/--release-version.
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool, message: String):
	if not ok: failures += 1; push_error(message)
func run():
	var expected_sequence = 0
	var expected_version = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--release-sequence="): expected_sequence = int(argument.get_slice("=",1))
		if argument.begins_with("--release-version="): expected_version = argument.get_slice("=",1)
	var client = root.get_node("ContentUpdates")
	check(expected_sequence>0 and not expected_version.is_empty(),"Explicit release identity supplied")
	check(client.mounted and client.current_sequence()==expected_sequence,"Signed content mounted before gameplay autoloads")
	check(client.active.get("content_version","")==expected_version,"Mounted manifest identifies the intended version")
	check(FileAccess.file_exists("res://scripts/player/ralph_controller.gd.remap"),"Gameplay comes from exported compiled scripts")
	var identity = str(Time.get_ticks_usec())
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://release_pack_"+identity
	GameLocalization.config_path = "user://release_pack_language_"+identity+".cfg"
	GameLocalization.select("es",false)
	OriginalProgress.restore({})
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	for number in [0,1,7,8]:
		var level = load("res://scenes/levels/Level%02d.tscn"%number).instantiate()
		root.add_child(level)
		current_scene = level
		for frame in range(5): await physics_frame
		var player = level.get_node("Player")
		check(player.animation_player.has_animation("jump_start"),"Packed native jump in level %02d"%number)
		check(level.get_node("BGMPlayer").playing,"Packed music in level %02d"%number)
		if number==0:
			check(level.get_node("CameraTraining").race_watch!=null,"Packed original race watch")
		elif number==1:
			check(not get_nodes_in_group("ambient_birds").is_empty(),"Packed ambient bird controller")
		elif number==7:
			check(not get_nodes_in_group("ice_cubes").is_empty(),"Packed sliding ice controller")
		else:
			check(level.get_node("GeyserNetwork").entries.size()==27,"Packed linked geyser network")
			check(level.get_node("FrozenRiverController")!=null,"Packed frozen river rescue controller")
			check(player.animation_player.has_animation("geyser_out"),"Packed geyser emergence animation")
		print("Compiled release loaded Level%02d"%number)
		for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false):
			audio.stop(); audio.stream = null
		level.queue_free()
		await process_frame
		await process_frame
	client.confirm_boot()
	print("Signed release ",expected_version," / ",client.platform_id," / compiled gameplay: ",failures," failures")
	quit(failures)
