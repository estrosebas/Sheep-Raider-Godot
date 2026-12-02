extends "res://tools/capture_early_level_polish.gd"

# Photo fixture only: the gameplay resource and carry controller stay untouched.
func run():
	SaveFiles.startup_offered = true
	SaveFiles.pending = {}
	SaveFiles.directory = "user://promo_capture_%d"%Time.get_ticks_usec()
	root.size = Vector2i(1600,1200)
	var level = await prepare(1)
	var player = level.player
	level.get_node("Flock").set_physics_process(false)
	for other in get_nodes_in_group("sheep_targets"):
		other.set_physics_process(false)
	player.global_position = Vector3(8.91,.11,12.73)
	player.velocity = Vector3.ZERO
	player.cinematic_controls_locked = false
	player.tutorial_movement_locked = false
	player.skeleton.rotation.y = 0
	player.set_state(player.WolfState.IDLE)
	# Settle on the real level floor before using the normal pickup interaction.
	player.set_physics_process(true)
	for frame in range(8): await physics_frame
	player.set_physics_process(false)
	var sheep: OriginalSheep = level.get_node("Sheep_52")
	sheep.global_position = player.global_position+player.item_facing()*.85
	player.item_actions.set_process(false)
	assert(sheep.interact(player),"Photo pickup must use the real interaction")
	for stage in range(3):
		if player.item_actions.busy: player.item_actions._process(10)
	assert(player.carried_sheep==sheep)
	player.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play_anim("sheep_carry_idle")
	player.animation_player.seek(.15,true)
	player.animation_player.advance(0)
	player.legacy_skin.update_pose()
	sheep.visual.idle("stand8")
	sheep.visual.set_process(false)
	sheep.visual.sample_animation("stand8",.15,true)
	player.restart_fade_remaining = 0
	player.restart_fade.set_amount(0)
	# Hide interface in the photo without modifying its gameplay settings.
	for layer in level.find_children("*","CanvasLayer",true,false): layer.hide()
	for label in level.find_children("*","Label3D",true,false): label.hide()
	# Clean model-reference photo: the combined scenery contains nearby tree
	# crowns that otherwise occlude the frontal portrait camera.
	# Keep the real ground and scenery in the reference; the closer camera
	# now sits below the crown that obstructed the first wide shot.
	var target = player.global_position+Vector3.UP*1.25
	view = Camera3D.new()
	level.add_child(view)
	view.global_position = target+Vector3(.8,.3,3.8)
	view.look_at(target)
	view.fov = 40
	view.make_current()
	var original_heading = sheep.carry_heading
	sheep._process(0)
	await shot("promo_sheep_original_heading")
	# Three-quarter forward heading exposes the sheep's face without covering
	# Ralph's eyes; it is restored immediately after the photo.
	sheep.carry_heading = original_heading+PI*.75
	sheep._process(0)
	await shot("promo_sheep_front_heading")
	sheep.carry_heading = original_heading-PI/2
	sheep._process(0)
	await shot("promo_sheep_reverse_heading")
	sheep.carry_heading = original_heading
	sheep._process(0)
	assert(is_equal_approx(sheep.carry_heading,original_heading))
	print("RESTORED: original sheep carry heading; no gameplay resources changed.")
	await dispose(level)
	quit()
