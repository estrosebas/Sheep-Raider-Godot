extends SceneTree
# Directed recordings of real gameplay controllers; never uses player saves.
const FPS = 30
const DURATIONS = {"frozen":3.0,"bomb":9.5,"thaw":8.0,"detector":5.0,"ice":5.0,"outro":3.5}
var shot = "frozen"
var still = false
var scene
var player: RalphController
var camera: Camera3D
var target = Vector3.ZERO
var eye = Vector3.ZERO
var mine: OriginalDefusableMine
var dryer: HairDryerItem
var detector: MineDetectorItem
var cube: OriginalSlidingIce
var lessons
var started = false
var exclusions: Array[RID] = []
func _init():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--shot="): shot = arg.trim_prefix("--shot=")
  if arg == "--still": still = true
 root.size = Vector2i(720,1280); root.content_scale_size = root.size
 call_deferred("run")
func place(point: Vector3):
 var ray = PhysicsRayQueryParameters3D.create(point+Vector3.UP,point+Vector3.DOWN*5,1)
 ray.exclude = [player.get_rid()]
 var hit = scene.get_world_3d().direct_space_state.intersect_ray(ray)
 player.global_position = hit.position+Vector3.UP*.015 if not hit.is_empty() else point
 player.velocity = Vector3.DOWN; player.move_and_slide()
 player.ground_distance = 0; player.last_ground_y = player.global_position.y; player.jump_origin_y = null
func equip(item):
 var entry = {"id":item.item_id,"class_id":item.class_id,"label":item.item_label,"icon":item.icon_path,"kept":true}
 player.inventory.add_item(entry,item,false); player.inventory.equipped_id = item.item_id
 player.inventory._equip_world_item(entry)
func run():
 seed(1103)
 SaveFiles.startup_offered = true; SaveFiles.pending = {}
 SaveFiles.directory = "user://ice_video_%d"%Time.get_ticks_usec()
 GameLocalization.config_path = SaveFiles.directory+"/language.cfg"
 GameLocalization.select("es",false); GameLocalization.camera_assists = false
 var help = get_first_node_in_group("first_run_help")
 if help: help.automatic = false
 var number = 6 if shot in ["frozen","bomb","thaw"] else 7
 scene = load("res://scenes/levels/Level%02d.tscn"%number).instantiate()
 root.add_child(scene); current_scene = scene
 player = scene.player
 for name in ["LevelCinematics","DaffyLessons"]:
  var director = scene.get_node_or_null(name)
  if not director: continue
  director.set_process(false); director.set_physics_process(false)
  if "movies" in director:
   for movie in director.movies.values():
    movie.set_process(false)
    if movie.playing: movie.finish_sequence(true)
 for i in range(30): await physics_frame
 root.size = Vector2i(720,1280); root.content_scale_size = root.size
 for body in scene.find_children("*","CharacterBody3D",true,false): body.set_physics_process(false)
 for item in get_nodes_in_group("game_items"): item.set_physics_process(false)
 for group in ["buried_minefields","original_camera_zones"]:
  for node in get_nodes_in_group(group): node.set_physics_process(false)
 player.set_process(false); player.item_actions.set_process(false)
 player.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 player.cinematic_controls_locked = false; player.restart_fade_remaining = 0; player.restart_fade.set_amount(0)
 for canvas in scene.find_children("*","CanvasLayer",true,false): canvas.hide()
 for audio in scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer3D",true,false): audio.stop()
 for audio in scene.find_children("*","OriginalMusicSegment",true,false): audio.set_process(false)
 var bgm = scene.get_node_or_null("BGMPlayer")
 if bgm: bgm.stop(); bgm.set_process(false)
 camera = Camera3D.new(); scene.add_child(camera); camera.fov = 54; camera.near = .05; camera.far = 500
 for body in scene.find_children("*","CollisionObject3D",true,false):
  if not body is StaticBody3D: exclusions.append(body.get_rid())
 if number == 6: lessons = scene.get_node("DaffyLessons")
 match shot:
  "frozen","thaw":
   target = lessons.ice.global_position+Vector3.UP*.8
   eye = Vector3(-3.8,2.0,-6.2)
   place(lessons.ice.global_position+Vector3(0,0,-2))
   player.skeleton.rotation.y = 0
   if shot == "frozen": player.hide()
   else:
    dryer = scene.get_node("HairDryer_74"); equip(dryer)
    player.play_anim("fan_blow_idle")
  "bomb":
   mine = scene.get_node("DefusableMine_66"); mine.reset_mine()
   place(mine.global_position+Vector3(.65,0,.45)); player.skeleton.rotation.y = -2.1
   target = (mine.global_position+player.global_position)*.5+Vector3.UP*.6; eye = Vector3(0,5,1.6)
   mine.panel.show(); mine.panel.surface.pivot_offset = Vector2(360,409.6); mine.panel.surface.scale = Vector2(1.8,1.8)
  "detector":
   mine = scene.get_node("DefusableMine_75")
   place(mine.global_position+Vector3(0,0,1.6)); player.skeleton.rotation.y = PI
   detector = scene.get_node("MineDetector_72"); equip(detector)
   target = player.global_position+Vector3.UP*.75; eye = Vector3(-3.0,1.8,-4.8)
   detector.gauge.show()
  "ice":
   cube = scene.get_node("SlidingIceCube_43")
   place(cube.global_position+Vector3(-1.65,0,0)); player.skeleton.rotation.y = PI/2
   target = cube.global_position+Vector3(0,.85,0); eye = Vector3(-5,.3,0)
   camera.fov = 72
  "outro":
   player.hide(); target = Vector3(257,252,-229); eye = Vector3(-10,7,17); camera.fov = 62
 if shot != "thaw": player.play_anim("idle")
 camera.current = true; root.audio_listener_enable_3d = true
 Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
 for i in range(8):
  update_camera(0); await process_frame; await RenderingServer.frame_post_draw
 var directory = "res://videos/ralph-wolf-ice-update/raw/"+shot
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
 print("ICE_CAPTURE_START ",shot," frame=",Engine.get_process_frames())
 var count = roundi(DURATIONS[shot]*FPS)
 if still: count = 100
 for frame in range(count):
  step(float(frame)/FPS)
  await process_frame; await RenderingServer.frame_post_draw
  if not still: root.get_texture().get_image().save_png(directory+"/frame_%04d.png"%frame)
  if frame in [0,45,90,count-1]: root.get_texture().get_image().save_png(directory+"_%03d.png"%frame)
 print("ICE_CAPTURE_END ",shot," started=",started)
 if mine and shot=="bomb": print("MINE_SAFE=",mine.state==mine.State.SAFE)
 if lessons and shot=="thaw": print("LUCAS_THAWED=",lessons.ice.melted," movie=",lessons.movie.playing)
 if cube: print("ICE_BUTTON=",get_nodes_in_group("pressure_buttons").any(func(b):return b.pressed and cube in b.occupants))
 for audio in scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer3D",true,false): audio.stop(); audio.stream = null
 scene.queue_free(); await process_frame; quit()
func step(time: float):
 var delta = 1.0/FPS
 if time>=.45 and not started:
  started = true
  match shot:
   "bomb": mine.begin_defuse(player)
   "thaw": dryer.use_item(player)
   "detector": detector.use_item(player)
   "ice": cube.interact(player)
 match shot:
  "bomb":
   if started:
    mine.item_step(delta)
    if mine.state==mine.State.INPUT and not mine.hit and absf(mine.clock-mine.step_start-1)<.04: mine.press_direction(int(mine.mine_definition.pattern[mine.seq_index]))
  "thaw":
   if started: dryer.item_step(delta); lessons._process(delta)
   if lessons.movie.playing:
    var actor = lessons.movie.actors["2:55"]
    target = actor.global_position+Vector3.UP*.95
    lessons.movie.framing.hide(); lessons.movie.dialogue.hide()
    lessons.movie._process(delta)
  "detector":
   if started: detector.step_player(player,delta); detector.item_step(delta)
  "ice":
   player.item_actions._process(delta)
   cube._physics_process(delta)
   target = cube.global_position+Vector3(0,.85,0)
 if not player.item_actions.busy: player.animation_player.advance(delta)
 player.apply_legacy_reaction_pose()
 update_camera(time)
func update_camera(time: float):
 var desired = target+eye.rotated(Vector3.UP,lerpf(-.04,.04,clampf(time/DURATIONS[shot],0,1)))
 var ray = PhysicsRayQueryParameters3D.create(target,desired,1); ray.exclude = exclusions; ray.hit_back_faces = true
 var hit = scene.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty(): desired = hit.position+hit.normal*.18
 camera.global_position = desired; camera.look_at(target); camera.current = true
