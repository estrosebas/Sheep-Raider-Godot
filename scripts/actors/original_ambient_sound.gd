extends Node3D
# AmbientSoundManager: native camera boxes, timer, linear gain and repeat loop.
var definition: Dictionary
var sound_path = ""
var audio: Node
var timer = 0.0
var gain = 0.0
func _ready():
	add_to_group("ambient_sound_zones")
	audio = AudioStreamPlayer3D.new() if int(definition.flags)&6 else AudioStreamPlayer.new()
	add_child(audio)
	if audio is AudioStreamPlayer3D: audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	var stream: AudioStreamWAV = load(sound_path).duplicate()
	if int(definition.flags)&8: stream.loop_mode = AudioStreamWAV.LOOP_FORWARD; stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
	audio.stream = stream; pick_delay()
func pick_delay(): timer = randf_range(minf(definition.delay_min,definition.delay_max),definition.delay_max)
func axis_gain(at: float,origin: float,lo: float,hi: float) -> float:
	return clampf(1-absf(at-origin)/maxf(.001,hi-origin if at>origin else origin-lo),0,1)
func gain_at(point: Vector3) -> float:
	if definition.boxes.is_empty():
		var distance = absf(point.x-global_position.x)+absf(point.z-global_position.z)
		if distance>=float(definition.max_distance): return 0
		var factor = 1.0
		if int(definition.flags)&16: factor = maxf(0,1-distance/float(definition.max_distance))
		elif int(definition.flags)&6:
			factor = preload("res://scripts/audio/original_character_audio.gd").distance_gain(distance if int(definition.flags)&4 else point.distance_to(global_position))
		return factor
	var box: Dictionary = definition.boxes[0]
	if not OriginalSam.contains(point,[box]): return 0
	var lo = GameSpace.original_point(Vector3(box.min[0],box.max[1],box.max[2]))
	var hi = GameSpace.original_point(Vector3(box.max[0],box.min[1],box.min[2]))
	var origin = global_position
	if not definition.full_volume.is_empty():
		var full: Dictionary = definition.full_volume[0]
		var a = GameSpace.original_point(Vector3(full.min[0],full.max[1],full.max[2])); var b = GameSpace.original_point(Vector3(full.max[0],full.min[1],full.min[2]))
		origin = point.clamp(a,b)
	return axis_gain(point.x,origin.x,lo.x,hi.x)*axis_gain(point.z,origin.z,lo.z,hi.z)*(1 if int(definition.flags)&4 else axis_gain(point.y,origin.y,lo.y,hi.y))
func _process(delta: float):
	var player = get_parent().get_node_or_null("Player")
	if player and player.cinematic_controls_locked and not int(definition.flags)&1: return
	var camera = get_viewport().get_camera_3d()
	if not camera: return
	gain = gain_at(camera.global_position)
	audio.volume_db = linear_to_db(maxf(.00001,gain*float(definition.volume)/255.0))
	if gain<=0: audio.stop(); return
	if int(definition.flags)&8:
		if not audio.playing: audio.play()
	else:
		timer -= delta
		if timer<0:
			if not audio.playing: audio.play()
			pick_delay()
