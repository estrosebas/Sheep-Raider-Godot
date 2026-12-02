extends SceneTree
var failures = 0
var capture = "--capture" in OS.get_cmdline_user_args()
func picture(level,point: Vector3,label: String):
 if not capture: return
 var camera = Camera3D.new(); level.add_child(camera); camera.fov = 52
 camera.global_position = point+Vector3(3,2.2,4); camera.look_at(point+Vector3.UP*.9); camera.current = true
 await process_frame; await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://validation/"+label+".png")
 camera.queue_free()
func _init(): call_deferred("run")
func check(ok: bool,label: String):
 if not ok: failures += 1; push_error(label)
func run():
 SaveFiles.startup_offered = true; SaveFiles.pending = {}; SaveFiles.directory = "user://costume_test_%d"%Time.get_ticks_usec()
 GameLocalization.config_path = SaveFiles.directory+"/language.cfg"; GameLocalization.select("es",false)
 var help = get_first_node_in_group("first_run_help")
 if help: help.automatic = false
 var level = load("res://scenes/levels/Level07.tscn").instantiate(); root.add_child(level); current_scene = level
 for i in range(40): await physics_frame
 var director = level.get_node("LevelCinematics")
 if director.active_movie: director.active_movie.finish_sequence(true)
 director.set_process(false)
 var player = level.player; player.set_physics_process(false)
 player.restart_fade_remaining = 0; player.restart_fade.set_amount(0); player.cinematic_controls_locked = false
 var sam = level.get_node("Sam_48"); sam.set_physics_process(false); sam.initialized = true
 for sheep in get_nodes_in_group("sheep_targets"): sheep.set_physics_process(false)
 var costume = level.get_node("SheepCostume_71")
 player.global_position = Vector3(240,254.36,-278)
 costume.equip_to(player)
 check(player.item_actions.busy and player.item_costume.is_empty(),"Costume starts with native dressing instead of appearing instantly")
 await process_frame
 var effect = player.get_children().filter(func(n):return n.get_script()==preload("res://scripts/effects/original_costume_change.gd"))[0]
 var camera = player.get_viewport().get_camera_3d()
 camera.rotation.y += .8; effect._process(0)
 if capture:
  await create_timer(.25).timeout
  await picture(level,player.global_position,"costume_censored")
 effect._process(0)
 check(effect.global_basis.is_equal_approx(player.get_viewport().get_camera_3d().global_basis),"Censored follows current camera basis")
 await create_timer(1.5).timeout
 check(player.item_costume=="sheep" and not player.item_actions.busy,"Native appear/dappear finishes and releases control")
 check(player.costume_visual.animation_player.has_animation("sam_carried"),"Native costume carry pose imported")
 var recovery = sam.sheep_recovery
 check(recovery.supported(),"Native Sam guard mode and catch/no-catch/drop boxes imported")
 var sheep = level.get_node("Sheep_49")
 var second = level.get_node("Sheep_50")
 var third = level.get_node("Sheep_51")
 player.global_position = Vector3(240,254.36,-278)
 sheep.global_position = player.global_position+Vector3.RIGHT*.8
 second.global_position = player.global_position+Vector3.RIGHT*1.7
 third.global_position = player.global_position+Vector3.RIGHT*3
 for other in get_nodes_in_group("sheep_targets"):
  if other not in [sheep,second,third]: other.global_position = Vector3(270,254,-295)
 costume.use_item(player)
 check(sheep.call_actor==player and second.call_actor==null and third.call_actor==null,"Bleating reserves only the closest sheep")
 player.global_position.z += 3
 sheep.call_phase = "ready"
 for i in range(360): sheep._physics_process(1.0/60)
 check(sheep.call_actor==player and sheep.call_time>0,"Follower keeps leader after six seconds instead of timing out at four")
 sheep.global_position = player.global_position+Vector3.RIGHT*1.4; sheep.call_following = false
 sheep.update_sheep_call(); check(not sheep.call_following,"Waiting follower stays put inside two metre start radius")
 sheep.global_position.x += 1; sheep.update_sheep_call(); check(sheep.call_following,"Follower starts when leader reaches two metres")
 sheep.global_position = player.global_position+Vector3.RIGHT*.8; sheep.update_sheep_call(); check(not sheep.call_following,"Follower stops within one metre")
 second.global_position = player.global_position+Vector3.RIGHT*.4
 costume.use_item(player)
 check(second.call_actor==player and sheep.call_actor==null and third.call_actor==null,"A new bleat can transfer to the closest sheep without creating a second follower")
 check(sheep.flock_phase=="idle","Previous follower stops in place when its reservation is released")
 second.clear_sheep_call()
 sheep.clear_sheep_call(); sheep.global_position = Vector3(240,254.36,-277)
 var escaped = sheep.global_position
 sheep._physics_process(5)
 check(Vector2(sheep.velocity.x,sheep.velocity.z).length()<.001 and Vector2(sheep.global_position.x-escaped.x,sheep.global_position.z-escaped.z).length()<.05,"Without a leader the escaped sheep waits instead of walking home")
 sheep.global_position = player.global_position+Vector3.RIGHT*8.1; sheep.on_sheep_call(player); sheep.update_sheep_call()
 check(sheep.call_actor==null,"Leader reservation ends beyond native eight metre limit")
 check(is_equal_approx(recovery.travel_speed(),11.0),"Sam uses native1100u/s for fetch and carry in this level")
 var snow = level.get_node("SnowEffects")
 for facing in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
  snow.stamp(Vector3(240,254.36,-278),facing)
  check(snow.prints.back().global_basis.y.dot(facing)>.999,"Footprint toes align with movement in each cardinal direction")
 # Exclude the other flock members from this controlled, real-zone scenario.
 for other in get_nodes_in_group("sheep_targets"):
  if other!=sheep: other.global_position = Vector3(270,254,-295)
 player.global_position = Vector3(240,254.36,-278)
 sam.global_position = Vector3(240,254.36,-282); sam.rotation.y = 0; sam.head_yaw = 0
 sheep.global_position = Vector3(240.7,254.36,-278)
 recovery.observe(); player.global_position.z += .1; sheep.global_position.z += .1
 sam.rotation.y = PI
 for i in range(16): recovery.observe()
 check(not recovery.active(),"Escaping behind Sam does not trigger fetch")
 sam.rotation.y = 0
 for i in range(16):
  player.global_position.z += .002; sheep.global_position.z += .002
  if recovery.observe(): break
 check(recovery.active() and player in recovery.targets and sheep in recovery.targets,"Moving pair in native cone schedules disguised Ralph and sheep")
 # Move Sam close through the actual fetch state, then finish native pickup clips.
 sam.global_position = player.global_position+Vector3(0,0,-.3)
 recovery.step(.016); check(recovery.phase=="pickup","Sam reaches target and plays native pickup")
 recovery.step(5)
 check(player in recovery.carried and player.cinematic_controls_locked and player.item_costume=="sheep","Sam lifts disguised Ralph without killing or stripping costume")
 recovery.step(5)
 sam.global_position = sheep.global_position+Vector3(0,0,-.3)
 recovery.step(.016); recovery.step(5); recovery.step(5)
 check(recovery.carried.size()==2,"Sam can recover the neighbouring real sheep too")
 sam._process(.016)
 if capture: await picture(level,sam.global_position,"sam_carrying_costume_and_sheep")
 check(player.global_position.distance_to(sam.global_position)<5 and sheep.sam_recovery_owner==sam,"Both riders attach to native hand joints")
 sam.global_position = recovery.drop_point()
 recovery.step(.016); recovery.step(5); recovery.step(5)
 check(not recovery.active() and not player.cinematic_controls_locked and sheep.sam_recovery_owner==null,"Return releases both actors and restores player controls")
 check(player.item_costume=="sheep" and player.current_state!=player.WolfState.SAM_DEATH,"Returning Ralph keeps his disguise and does not trigger death")
 # Safe flock interior is excluded even in front of Sam.
 recovery.reset(); sam._enter(sam.State.GUARD,"head2")
 player.global_position = Vector3(240,254.36,-289); sheep.global_position = player.global_position+Vector3.RIGHT
 sam.global_position = Vector3(240,254.36,-292); sam.rotation.y = 0
 recovery.observe()
 for i in range(16): player.global_position.x += .002; recovery.observe()
 check(not recovery.active(),"Native no-catch flock box permits moving disguised among sheep")
 # On the exit towards the mines, Z=-267.01 is the native authorized edge.
 # Pursuit ends earlier, at the native sheep-capture edge Z=-275.14.
 var pursuit_inside = Vector3(240,254.36,-275.20)
 var pursuit_outside = Vector3(240,254.36,-275.08)
 check(sam.inside_pursuit_zone(pursuit_inside) and not sam.inside_pursuit_zone(pursuit_outside),"Pursuit boundary matches native capture volume")
 check(OriginalSam.contains(pursuit_outside,sam.rules.authorized),"Escape fixture is still inside the larger navigation zone")
 player.global_position = pursuit_outside
 sheep.global_position = pursuit_outside+Vector3.RIGHT*.7
 recovery.targets.assign([player,sheep])
 recovery.change("fetch","run2")
 recovery.step(1.0/60)
 check(not recovery.active(),"Both escaped targets cancel recovery before the bomb section")
 sam.global_position = pursuit_inside-Vector3.BACK*2
 sam._enter(sam.State.CHASE,"start")
 sam._physics_process(1.0/60)
 check(sam.state==sam.State.RETURN_HOME,"Sam drops normal chase at capture edge instead of navigation edge")
 sam.forced_alert = true
 check(not sam.can_detect_player(),"Forced alert cannot reacquire escaped Ralph")
 sam.forced_alert = false
 var inside_exit = Vector3(240,254.36,-267.10)
 var outside_exit = Vector3(240,254.36,-266.90)
 check(OriginalSam.contains(inside_exit,sam.rules.authorized) and not OriginalSam.contains(outside_exit,sam.rules.authorized),"Test points bracket the actual native exit")
 sam.global_position = inside_exit-Vector3.BACK*3
 player.global_position = outside_exit
 recovery.targets.assign([player])
 recovery.change("fetch","run2")
 recovery.step(1.0/60)
 check(not recovery.active() and sam.state==sam.State.RETURN_HOME,"Sam abandons fetch at the exit toward the mines")
 player.global_position = inside_exit+Vector3.UP*12
 recovery.targets.assign([player])
 recovery.change("fetch","run2")
 recovery.step(1.0/60)
 check(not recovery.active(),"Fetch also rejects a target above the authorized volume")
 sam._enter(sam.State.CHASE,"start")
 player.global_position = outside_exit
 sam._physics_process(1.0/60)
 check(sam.state==sam.State.RETURN_HOME,"Normal chase drops its goal while Sam is still inside the exit edge")
 # Real navigation and gravity, starting outside the safe flock box.
 recovery.reset(); sam._enter(sam.State.GUARD,"head2")
 sam.global_position = Vector3(240,254.36,-282); sam.rotation.y = 0; sam.head_yaw = 0
 player.global_position = Vector3(240,254.36,-278); sheep.global_position = Vector3(240.7,254.36,-278)
 recovery.observe()
 var fetch_started = false; var fetch_finished = false
 for i in range(1600):
  if not fetch_started: player.global_position.z += .002; sheep.global_position.z += .002
  sam._physics_process(1.0/60)
  if recovery.active(): fetch_started = true
  if fetch_started and not recovery.active(): fetch_finished = true; break
  await physics_frame
 print("NAV: started=",fetch_started," finished=",fetch_finished," phase=",recovery.phase," sam=",sam.global_position," player=",player.global_position," sheep=",sheep.global_position," targets=",recovery.targets," path=",sam.path)
 check(fetch_started and fetch_finished,"Actual Sam navigation completes the fetch and return path")
 check(not player.cinematic_controls_locked and sheep.sam_recovery_owner==null and player.collision_layer!=0,"Real path restores controls and actor collision")
 for audio in level.find_children("*","AudioStreamPlayer",true,false)+level.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
 level.queue_free(); await process_frame
 print("Costume / native billboard / Sam fetch pair / return / timing: %d failures"%failures)
 quit(failures)
