extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failures += 1; push_error(message)
func tick(player,frames: int = 1):
	for frame in range(frames):
		await physics_frame
		player._physics_process(1.0/60)
		player.animation_player.advance(1.0/60)
		player.apply_legacy_reaction_pose()
func run():
	var world = Node3D.new(); root.add_child(world); current_scene = world
	var body = StaticBody3D.new(); world.add_child(body)
	var shape = CollisionShape3D.new(); shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(100,1,100); body.add_child(shape); body.position.y = -.5
	var player = load("res://scenes/characters/Ralph.tscn").instantiate(); world.add_child(player)
	player.set_physics_process(false); player.set_process(false)
	player.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.capture_mouse(false); player.position.y = .01
	check(player.run_data.animations.jump.original_name=="jump1" and player.run_data.animations.jump_apex.original_name=="jump2","The active library uses the original ascent and apex sources")
	await tick(player,5)
	var baseline = player.position.y
	Input.action_press("jump"); await tick(player); Input.action_release("jump")
	check(player.animation_player.current_animation=="jump_start","Simple jump begins with native JUMP0")
	var observed: Array = []
	var peak = player.position.y
	for frame in range(65):
		await tick(player)
		peak = maxf(peak,player.position.y)
		if not observed.has(player.animation_player.current_animation): observed.append(player.animation_player.current_animation)
	print("Observed jump clips: ",observed)
	check(observed.has("jump") and observed.has("jump_apex") and observed.has("fall") and observed.has("land"),"Simple jump traverses JUMP1, JUMP2, FALL1 and idle RECEPT2")
	check(peak-baseline>1.65 and peak-baseline<1.95 and player.is_on_floor(),"Native animation phases preserve the existing jump arc and landing")
	Input.action_press("jump"); await tick(player); Input.action_release("jump")
	await tick(player,8)
	var second_height = player.position.y
	Input.action_press("jump"); await tick(player); Input.action_release("jump")
	check(player.animation_player.current_animation=="double_jump" and not player.can_double_jump,"Second press uses native JUMP3 rather than restarting the first jump")
	await tick(player,10)
	check(player.position.y>second_height+.5 and player.current_state==player.WolfState.JUMP,"Double jump still adds height")
	await tick(player,90)
	player.global_position.y = 5; player.velocity = Vector3.ZERO; player.set_state(player.WolfState.WALK)
	await tick(player,3)
	check(player.current_state==player.WolfState.FALL and player.animation_player.current_animation=="fall","Walking off a ledge uses FALL1 immediately")
	await tick(player,60)
	player.set_state(player.WolfState.WALK)
	Input.action_press("move_forward"); player.set_state(player.WolfState.LAND)
	check(player.animation_player.current_animation=="land_move","Moving landing selects native RECEPT1")
	Input.action_release("move_forward")
	print("Shared native jump phases / double jump / ledge fall / landings: %d failures"%failures)
	for audio in world.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
	world.queue_free(); await process_frame; quit(failures)
