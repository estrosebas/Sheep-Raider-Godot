extends Node
# Sheep's native animation events, independent from eating/sleeping loops.
var actor: OriginalSheep
var audio: AudioStreamPlayer3D
var previous_clip = ""
var previous_time = 0.0

func _ready():
	actor = get_parent()
	process_priority = 120
	audio = preload("res://scripts/audio/original_character_audio.gd").new()
	# A Node between the sheep and its 3D emitter breaks transform inheritance.
	# Attach directly to the sheep, then apply the original 2..50m linear gain.
	actor.add_child(audio)
	audio.configure_native(true)

func _process(_delta: float):
	var clip = actor.visual.idle_clip
	var time = actor.visual.idle_time
	var start = previous_time if clip == previous_clip and time >= previous_time else 0.0
	previous_clip = clip
	previous_time = time
	if actor.dead or actor.sleepy or is_instance_valid(actor.carried_by) or is_instance_valid(actor.sam_recovery_owner) or not actor.visual.is_visible_in_tree():
		audio.stop()
		return
	var animation: Dictionary = actor.visual.rig.animations.get(clip,{})
	var duration = float(animation.get("duration",0))
	if duration <= 0: return
	for cue in animation.get("sound_cues",[]):
		if int(cue.sound_id) != 62: continue
		var event = float(cue.time)
		var cycle = floorf((time-event)/duration)
		var event_time = event+cycle*duration
		if event_time > start and event_time <= time and event_time >= 0:
			play_jump()

func play_jump():
	var path = "res://assets/levels/lvl_03/audio/62.wav"
	if actor.flock and actor.flock.guard:
		path = actor.flock.guard.sounds.get("62",path)
	if not audio.stream or audio.stream.resource_path != path:
		audio.stream = load(path)
	if not audio.playing:
		audio.update_gain()
		audio.play()
