extends SceneTree
var view: Camera3D
func _init(): call_deferred("run")
func shot(path: String):
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/"+path+".png")
func aim(level,point: Vector3,offset: Vector3):
	if is_instance_valid(view): view.queue_free()
	view = Camera3D.new(); level.add_child(view)
	var excluded: Array[RID] = []
	for body in level.find_children("*","CollisionObject3D",true,false):
		if body.name!="Collision": excluded.append(body.get_rid())
	var eye = point+offset
	for turn in range(16):
		var candidate = point+offset.rotated(Vector3.UP,turn*TAU/16)
		var query = PhysicsRayQueryParameters3D.create(candidate,point,1); query.exclude = excluded; query.hit_back_faces = true
		if level.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): eye = candidate; break
	view.global_position = eye; view.look_at(point); view.fov = 50; view.make_current()
	print("Capture camera ",eye," target ",point)
func prepare(index: int):
	var level = load("res://scenes/levels/Level%02d.tscn"%index).instantiate(); root.add_child(level); current_scene = level
	for frame in range(5): await physics_frame
	level.player.set_physics_process(false); level.player.cinematic_controls_locked = false; level.player.capture_mouse(false)
	if index==0:
		level.get_node("TutorialIntro").set_process(false)
		var training = level.get_node("CameraTraining"); training.enabled = false; training.set_process(false); training.set_physics_process(false)
		training.card.hide(); training.letterbox.hide()
		level.get_node("TutorialProgress").set_physics_process(false)
	else:
		var lessons = level.get_node("DaffyLessons"); lessons.set_process(false); lessons.set_physics_process(false)
	for sam in get_nodes_in_group("sam_guards"): sam.set_physics_process(false)
	return level
func dispose(level):
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
	level.queue_free(); await process_frame
func run():
	SaveFiles.startup_offered = true; SaveFiles.pending = {}; SaveFiles.directory = "user://polish_capture_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	root.size = Vector2i(1280,720)
	var level = await prepare(0)
	var progress = level.get_node("TutorialProgress"); var rock: Dictionary = progress.rocks[58]
	level.player.global_position = rock.home+Vector3(3,0,1)
	level.player.play_anim("idle"); level.get_node("CameraTraining").race_watch.present(32,true)
	progress.activate_checkpoint(2)
	progress._physics_process(.08)
	aim(level,rock.body.position+Vector3.UP*3,Vector3(12,7,-15))
	await shot("level00_rock_falling_watch")
	for frame in range(6): progress._physics_process(.04)
	aim(level,rock.home+Vector3.UP*3,Vector3(0,5,-12))
	await shot("level00_rock_impact_watch")
	var cactus = level.get_node("OriginalObjectCollisions/Cactus_64")
	level.player.global_position = cactus.global_position+Vector3(1.4,0,1)
	level.player.play_anim("run_crash"); level.player.animation_player.seek(.12,true)
	cactus.on_ralph_run_impact(level.player,Vector3.ZERO,Vector3.ZERO,12); cactus.set_process(false); cactus._process(.15)
	aim(level,cactus.global_position+Vector3.UP*1.5,Vector3(0,8,-7))
	await shot("level00_cactus_reaction")
	level.player.global_position = Vector3(-78,.5,43)
	aim(level,level.player.global_position+Vector3.UP,Vector3(5,3,-8))
	await shot("level00_original_race_watch")
	await dispose(level)
	level = await prepare(1)
	var bird = get_nodes_in_group("ambient_birds")[0]; bird.set_process(false); bird.appear(0); bird.circle(); bird._process(.3)
	level.player.global_position = bird.global_position+Vector3(-3,-2,1)
	aim(level,bird.global_position,Vector3(1,.4,1.8))
	await shot("level01_ambient_bird")
	await dispose(level)
	quit()
