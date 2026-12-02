extends Node
class_name TutorialProgress

const Space = preload("res://scripts/levels/game_space.gd")
signal checkpoint_reached(index: int)
var data: Dictionary
var player: CharacterBody3D
var reached: Dictionary = {}
var rocks: Dictionary = {}
var checkpoint_index = -1
var shake_remaining = 0.0
var shake_base = Vector2.ZERO

static func contains(box: Dictionary, point: Vector3) -> bool:
	var a = box["min"]
	var b = box["max"]
	var lo = Space.original_point(Vector3(a[0],b[1],b[2]))
	var hi = Space.original_point(Vector3(b[0],a[1],a[2]))
	return point.x >= lo.x and point.x <= hi.x and point.y >= lo.y and point.y <= hi.y and point.z >= lo.z and point.z <= hi.z

static func center(box: Dictionary) -> Vector3:
	var a = box["min"]
	var b = box["max"]
	return Space.original_point(Vector3((a[0]+b[0])/2.0,(a[1]+b[1])/2.0,(a[2]+b[2])/2.0))

static func contains_xz(box: Dictionary, point: Vector3) -> bool:
	var a = box["min"]
	var b = box["max"]
	return point.x >= float(a[0])*0.01 and point.x <= float(b[0])*0.01 and point.z >= -float(b[2])*0.01 and point.z <= -float(a[2])*0.01

func _ready() -> void:
	player = get_parent().get_node("Player")
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/lvl_00/data/tutorial_progress.json"))
	var solids = get_parent().get_node("OriginalObjectCollisions")
	var polish = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/lvl_00/data/early_polish.json"))
	for record in data["falling_rocks"]:
		var body: StaticBody3D = solids.get_node("FallingRock_%d" % int(record["res"]))
		var definition: Dictionary = polish.rocks.filter(func(e): return int(e.res)==int(record.res))[0]
		var visual = load(definition.directory+"/worn.tscn").instantiate()
		visual.name = "OriginalRockVisual"; body.add_child(visual); visual.set_process(false)
		visual.sample_animation("stand2",0)
		body.hide()
		for shape in body.get_children():
			if shape is CollisionShape3D:
				shape.disabled = true
		rocks[int(record["res"])] = {"body":body,"visual":visual,"home":body.position,"trigger":int(record["activation"]["export"]),"activation":definition.activation,"active":false,"ticks":0,"elapsed":0.0,"pose_time":0.0}

func _physics_process(delta: float) -> void:
	if shake_remaining>0:
		shake_remaining = maxf(0,shake_remaining-delta)
		var amplitude = .2*shake_remaining/(4000.0/4096)
		player.camera.h_offset = shake_base.x+randf_range(-amplitude,amplitude)
		player.camera.v_offset = shake_base.y+randf_range(-amplitude,amplitude)
		if shake_remaining==0: player.camera.h_offset = shake_base.x; player.camera.v_offset = shake_base.y
	if player.is_on_floor() and not player.cinematic_controls_locked and not player.tutorial_movement_locked:
		for checkpoint in data["checkpoints"]:
			if contains(checkpoint["trigger"],player.global_position) and checkpoint_index != int(checkpoint["index"]):
				activate_checkpoint(int(checkpoint["index"]))
	for rock in rocks.values():
		if not rock.active and not player.cinematic_controls_locked and not player.tutorial_movement_locked and OriginalSam.contains(player.global_position,rock.activation,false): start_rock(rock)
		if not rock["active"]: continue
		var before: float = rock.pose_time
		rock.pose_time += delta
		if rock.ticks<5:
			for cue in rock.visual.rig.animations.fall1.sound_cues:
				if float(cue.time)>before and float(cue.time)<=rock.pose_time:
					player.play_animation_sfx("res://assets/levels/lvl_00/polish/audio/%d.wav"%int(cue.sound_id))
		rock.visual.sample_animation("fall1" if rock.ticks<5 else "stand2",rock.pose_time)
		if rock.ticks>=5: continue
		rock["elapsed"] += delta
		while rock["elapsed"] >= 0.04 and rock["ticks"] < 5:
			rock["elapsed"] -= 0.04
			rock["ticks"] += 1
			rock["body"].position.y -= 4.0
			if rock["ticks"] == 5:
				rock["body"].position = rock["home"]
				rock.pose_time = 0.0; rock.visual.sample_animation("stand2",0)
				player.play_animation_sfx("res://assets/audio/sfx/falling_rock_impact.wav")
				if shake_remaining==0: shake_base = Vector2(player.camera.h_offset,player.camera.v_offset)
				shake_remaining = 4000.0/4096

func activate_checkpoint(index: int) -> void:
	for checkpoint in data["checkpoints"]:
		if int(checkpoint["index"]) != index:
			continue
		checkpoint_index = index
		reached[index] = true
		player.checkpoint_position = center(checkpoint["destination"])
		player.checkpoint_camera_rotation = Vector3(0,-deg_to_rad(float(checkpoint["yaw"]))+PI,0)
		player.inventory.state.commit_at_checkpoint()
		for rock in rocks.values():
			if rock["trigger"] == int(checkpoint["trigger"]["export"]) and not rock["active"]:
				start_rock(rock)
		checkpoint_reached.emit(index)
		return

func start_rock(rock: Dictionary):
	if rock.active: return
	rock.active = true; rock.body.position = rock.home+Vector3.UP*20
	rock.body.show(); rock.pose_time = 0; rock.visual.sample_animation("fall1",0)
	for shape in rock.body.get_children():
		if shape is CollisionShape3D: shape.set_deferred("disabled",false)

func _exit_tree():
	if shake_remaining>0 and is_instance_valid(player) and is_instance_valid(player.camera):
		player.camera.h_offset = shake_base.x; player.camera.v_offset = shake_base.y
