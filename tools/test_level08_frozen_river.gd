extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failures += 1; push_error(message)
func run():
	SaveFiles.startup_offered = true; SaveFiles.pending = {}
	SaveFiles.directory = "user://river_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	var level = load("res://scenes/levels/Level08.tscn").instantiate()
	root.add_child(level); current_scene = level
	for frame in range(50): await physics_frame
	var cine = level.get_node("LevelCinematics")
	if cine.active_movie: cine.active_movie.finish_sequence(true)
	cine.set_process(false)
	var p = level.player
	p.set_physics_process(false)
	p.restart_fade_remaining = 0; p.cinematic_controls_locked = false
	for sam in get_nodes_in_group("sam_guards"): sam.set_physics_process(false)
	var river = level.get_node("FrozenRiverController")
	var geysers = level.get_node("GeyserNetwork")
	river.set_physics_process(false); geysers.set_physics_process(false)
	var water = p.water_motion
	p.global_position = Vector3(-180,-1.8,40)
	p.velocity = Vector3.ZERO; p.set_state(p.WolfState.FALL)
	for frame in range(100):
		p._physics_process(1.0/60); geysers._physics_process(1.0/60)
		await physics_frame
		if water.frozen: break
	check(water.frozen and not river.owns(p) and not geysers.passengers.has(p),"Ordinary cold river freezes Ralph without a rescue handoff")
	check(water.frozen_visual.visible and p.animation_player.current_animation=="frozen_float","Death holds original FREEZE1 and its ice block")
	water.frozen_time = 20.99
	water.step_frozen(p,.02)
	check(not water.frozen and p.current_state!=p.WolfState.FROZEN_FLOAT,"Outside rescue river the original cold timeout restarts checkpoint")
	p.restart_fade_remaining = 0; p.cinematic_controls_locked = false
	river.reset_river()
	river.floe_timer = 10.01
	river._physics_process(.016)
	var floe = river.floes[0]
	check(floe.visible and river.cargo.has(floe),"Timed floe launches into the river")
	for frame in range(2500):
		river._physics_process(1.0/30)
		await physics_frame
		if river.crane_cargo==floe and river.hook_attached: break
	check(river.crane_cargo==floe and river.hook_attached,"Lucas catches the moving floe on original hook joint13")
	for frame in range(1000):
		river._physics_process(1.0/30)
		await physics_frame
		if river.crane_cargo==null: break
	check(not river.owns(floe) and floe.visible,"Crane drops floe onto native bank position")
	river.floe_timer = 10.01
	river._physics_process(.016)
	check(river.cargo.has(floe),"The native floe is recycled for consecutive deliveries")
	river.reset_river()
	p.set_physics_process(false)
	p.global_position = river.point(3)
	p.global_position.y = -1.76
	water.zone = level.get_node("LevelEnvironment").rules.water[0]
	water.begin_frozen(p)
	check(river.owns(p),"Freezing in Lucas's river registers Ralph as rescue cargo")
	for frame in range(2400):
		river._physics_process(1.0/30)
		await physics_frame
		if river.crane_cargo==null and not water.shore_phase.is_empty(): break
	check(water.shore_phase=="ground" and not p.cinematic_controls_locked,"Crane leaves Ralph on shore inside breakable ice")
	for press in range(11):
		Input.action_press("action")
		for frame in range(2): water.step_shore(p,1.0/60); await physics_frame
		Input.action_release("action")
		for frame in range(2): water.step_shore(p,1.0/60); await physics_frame
	check(water.mash_count==10,"Ten real action edges count toward breaking ice")
	for frame in range(1000):
		water.step_shore(p,1.0/60)
		await physics_frame
		if water.shore_phase.is_empty(): break
	check(water.shore_phase.is_empty() and not water.shore_visual.visible and p.current_state==p.WolfState.IDLE,"Shake, break and shiver return Ralph to playable state")
	river.reset_river()
	for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
	level.queue_free(); await process_frame
	print("Cold river death / native floe cycle / crane rescue / frozen escape: %d failures"%failures)
	quit(failures)
