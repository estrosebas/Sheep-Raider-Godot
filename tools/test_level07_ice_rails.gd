extends SceneTree
var failures = 0
func _init(): call_deferred("run")
func check(ok: bool,label: String):
 if not ok: failures+=1; push_error(label)
func run():
 SaveFiles.startup_offered = true; SaveFiles.pending = {}; SaveFiles.directory = "user://ice_rails_%d"%Time.get_ticks_usec()
 var help = get_first_node_in_group("first_run_help")
 if help: help.automatic = false
 GameLocalization.camera_assists = false
 var level = load("res://scenes/levels/Level07.tscn").instantiate(); root.add_child(level); current_scene = level
 for i in range(45): await physics_frame
 var cine = level.get_node("LevelCinematics")
 if cine.active_movie: cine.active_movie.finish_sequence(true)
 cine.set_process(false)
 var player = level.player; player.set_physics_process(false); player.cinematic_controls_locked = false
 player.global_position = Vector3(0,100,0)
 for actor in get_nodes_in_group("sam_guards")+get_nodes_in_group("sheep_targets"): actor.set_physics_process(false)
 var sheep = level.get_node("Sheep_49")
 var hold = Node.new(); level.add_child(hold)
 for identity in [64,66]: level.get_node("FallingGate_%d"%identity).set_switch(hold,true)
 for i in range(3): await physics_frame
 var a = level.get_node("SlidingIceCube_40"); var b = level.get_node("SlidingIceCube_45")
 check(is_equal_approx(a.home.x,b.home.x),"Native bridge cubes start on the same authored rail")
 for identity in [40,45,43,46]:
  var cube = level.get_node("SlidingIceCube_%d"%identity)
  var z_axis = not bool(cube.definition.props["0x4"])
  var axis = Vector3.BACK if z_axis else Vector3.LEFT
  if identity==45: axis = Vector3.FORWARD
  check(cube.fixed_rail() and not cube.start_slide(Vector3(1,0,1)),"Rail cube rejects diagonal motion")
  sheep.global_position = cube.global_position+Vector3(0,cube.bounds.end.y+.01,0)
  var lateral = sheep.global_position-cube.global_position
  var height = cube.global_position.y
  check(cube.start_slide(axis),"Native rail direction accepted")
  for i in range(360):
   await physics_frame
   check(absf(cube.global_position.y-height)<.001,"Cube never descends off its rail")
   check(absf((cube.global_position.x-cube.rail_origin.x) if z_axis else (cube.global_position.z-cube.rail_origin.z))<.001,"Cube never drifts sideways off the narrow bridge")
  print("Rail",identity," from ",cube.home," to ",cube.global_position)
  # Each side ends at an authored wall near Z=-172; the shared push zone
  # does not imply that either cube can cross that physical divider.
  if identity in [40,45]: check(absf(cube.global_position.z-cube.home.z)>10,"Cube and sheep traverse their bridge up to the physical wall")
  check(cube.allowed(cube.global_position),"Final rail position stays inside full native XYZ bounds")
  check(sheep.global_position.distance_to(cube.global_position+lateral)<.04,"Sheep passenger follows entire bridge crossing")
  check(sheep.moving_anchor==cube,"Cube keeps native sheep anchor while stationary")
  var stopped = cube.global_position
  for i in range(20): await physics_frame
  check(cube.global_position.distance_to(stopped)<.001,"Idle cube is fixed in place without gravity")
  cube.reset_cube()
 # Repeat with live sheep gravity/AI, not just a frozen passenger fixture.
 sheep.global_position = a.global_position+Vector3(0,a.bounds.end.y+.01,0)
 sheep.forget_attraction(); sheep.clear_sheep_call(); sheep.velocity = Vector3.ZERO
 sheep.set_physics_process(true)
 check(a.start_slide(Vector3.BACK),"Live sheep bridge traversal starts")
 for i in range(240):
  await physics_frame
  check(not sheep.dead and absf(sheep.global_position.y-(a.global_position.y+a.bounds.end.y))<.22,"Live sheep remains supported above the void")
 check(a.is_rider(sheep),"Live sheep stays on its moving ice block")
 sheep.set_physics_process(false); a.reset_cube()
 # The late gate is AGRILL05, not a rotated copy of AGRILL01.
 var gate = level.get_node("FallingGate_67")
 check(gate.definition.original_gate_variant==5,"Final gate uses its native AGRILL05 resource")
 var collider = gate.find_children("*","CollisionShape3D",true,false)[0]
 check(collider.global_basis.is_equal_approx(Basis.IDENTITY),"Gate box stays world aligned despite rotated art")
 check(collider.shape.size.z>3.7 and collider.shape.size.x<1.1,"AGRILL05 collision spans the authored final corridor")
 var button = level.get_node("SensibleButton_42")
 player.global_position = button.global_position; player.cinematic_controls_locked = false
 for i in range(4): await physics_frame
 check(button.pressed and gate.opened and collider.disabled,"Final button opens gate and removes blocking collision")
 player.global_position = Vector3(0,100,0)
 for i in range(4): await physics_frame
 check(not gate.opened and not collider.disabled,"Final gate closes again after leaving its button")
 # A corrupted older save must rejoin the authored lane, including its height.
 a.restore_world_state({"position":[a.home.x+2,a.home.y-30,a.home.z+1]})
 check(a.global_position.distance_to(Vector3(a.home.x,a.home.y,a.home.z+1))<.001,"Old off-rail save restores onto its rail")
 for actor in get_nodes_in_group("ice_cubes"): actor.set_physics_process(false)
 for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
 level.queue_free(); await process_frame
 print("Native ice rails / sheep cargo / final gate: %d failures"%failures)
 quit(failures)
