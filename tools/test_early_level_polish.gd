extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failures += 1; push_error(message)
func close_level(level):
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
	level.queue_free(); await process_frame
func run():
	SaveFiles.startup_offered = true; SaveFiles.pending = {}; SaveFiles.directory = "user://polish_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	for index in [0,1]:
		var level = load("res://scenes/levels/Level%02d.tscn"%index).instantiate(); root.add_child(level); current_scene = level
		for frame in range(5): await physics_frame
		var player = level.player; player.set_physics_process(false)
		if index==0:
			var intro = level.get_node("TutorialIntro"); intro.set_process(false)
			var training = level.get_node("CameraTraining"); training.enabled = false; training.set_process(false); training.set_physics_process(false)
			check(get_nodes_in_group("ambient_butterflies").size()==3,"Tutorial has all three butterfly controllers")
			var cacti = level.get_node("OriginalObjectCollisions").get_children().filter(func(node): return str(node.name).begins_with("Cactus_"))
			check(cacti.size()==13 and cacti.all(func(c): return c.has_method("on_ralph_run_impact")),"All thirteen original cactus solids own their animated reaction")
			var cactus = cacti[0]; player.global_position = cactus.global_position+Vector3.FORWARD
			cactus.on_ralph_run_impact(player,Vector3.ZERO,Vector3.ZERO,12)
			check(cactus.reacting and cactus.visual.animation_player.current_animation=="boom","A real bump starts cactus BOOM")
			cactus._process(float(cactus.visual.rig.animations.boom.duration)+.01)
			check(not cactus.reacting,"Cactus reaction finishes without losing its collider")
			var progress = level.get_node("TutorialProgress"); progress.set_physics_process(false)
			progress.activate_checkpoint(2); var rock = progress.rocks[58]
			check(rock.visual.animation_player.current_animation=="fall1","Checkpoint starts the original rock FALL1")
			for frame in range(6): progress._physics_process(.04)
			check(rock.ticks==5 and rock.body.position.is_equal_approx(rock.home) and rock.visual.animation_player.current_animation=="stand2","Rock finishes its five movements with the native impact pose")
			var other: Dictionary = progress.rocks[59]; var activation: Dictionary = other.activation[0]
			player.global_position = GameSpace.original_point((Vector3(activation.min[0],activation.min[1],activation.min[2])+Vector3(activation.max[0],activation.max[1],activation.max[2]))*.5)+Vector3.UP*50
			player.cinematic_controls_locked = false; player.tutorial_movement_locked = false
			progress._physics_process(.016)
			check(other.active,"Rock trigger uses native XZ bounds even while Ralph is airborne")
			var watch = training.race_watch; watch.present(14.9,true); watch._process(.1)
			check(watch.numbers[0].texture.resource_path.ends_with("digit_1.png") and watch.numbers[1].texture.resource_path.ends_with("digit_4.png"),"Race uses native digit artwork instead of a Label")
			check(watch.visual.animation_player.current_animation=="on" and watch.ticking.playing,"Real 3D watch animates and ticks")
			watch.present(14.9,false); check(not watch.visible and not watch.ticking.playing,"Race end hides the watch and stops its ticking")
		var bird = get_nodes_in_group("ambient_birds")[0]; bird.set_process(false)
		check(get_nodes_in_group("ambient_butterflies").size()==3,"Three butterflies have real controllers in this map")
		var box: Dictionary = bird.definition.zones[0]
		player.global_position = GameSpace.original_point((Vector3(box.min[0],box.min[1],box.min[2])+Vector3(box.max[0],box.max[1],box.max[2]))*.5)
		bird._process(3)
		check(bird.state==bird.State.APPEAR_WAIT,"Bird appears only after entering a native area")
		bird.offscreen_ticks = 2; bird._process(.016)
		var origin: Vector3 = bird.global_position; bird._process(.15)
		check(bird.state==bird.State.CIRCLE and bird.global_position.distance_to(origin)>.1,"Bird flies its original four-metre orbit")
		bird.fly(true); var height = bird.global_position.y; bird._process(.5)
		check(bird.global_position.y>height+.4 and bird.visual.animation_player.current_animation=="speed","Bird climbs using SPEED")
		bird.fly(false); bird._process(.4)
		check(bird.visual.animation_player.current_animation=="slow","Bird descends using SLOW")
		check(get_nodes_in_group("ambient_sound_zones").size()==(2 if index==0 else 11),"Native ambient emitters installed for this map")
		var loop = get_nodes_in_group("ambient_sound_zones").filter(func(a): return int(a.definition.flags)&8)[0]
		check(loop.audio.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Ambient loop uses its actual WAV region")
		await close_level(level)
	print("Early levels: cactus / falling rocks / native race HUD / birds / butterflies / ambient sound: %d failures"%failures)
	quit(failures)
