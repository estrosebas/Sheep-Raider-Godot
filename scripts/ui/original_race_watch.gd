extends Control
# Watch::RenderEx plus ITICPTR digits and IGLCRAI2 at native screen coordinates.
var viewport: SubViewport
var visual: OriginalCinematicActor
var ticking: AudioStreamPlayer
var remaining = 0.0
var running = false
var animation_time = 0.0
var artwork: Control
var numbers: Array[TextureRect] = []
func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artwork = Control.new(); add_child(artwork); artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel = TextureRect.new(); panel.texture = load("res://assets/ui/race_watch/frame_0.png")
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; panel.position = Vector2(8,16); panel.size = Vector2(99,32); artwork.add_child(panel)
	viewport = SubViewport.new(); viewport.size = Vector2i(128,128); viewport.transparent_bg = true
	viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(viewport)
	var camera = Camera3D.new(); viewport.add_child(camera); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = .52; camera.position = Vector3(0,0,4.5); camera.make_current()
	visual = load("res://assets/levels/lvl_00/polish/40/worn.tscn").instantiate(); viewport.add_child(visual); visual.set_process(false)
	var watch = TextureRect.new(); watch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; watch.texture = viewport.get_texture(); watch.position = Vector2(19,16); watch.size = Vector2(32,32)
	artwork.add_child(watch)
	for index in range(2):
		var digit = TextureRect.new(); digit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; digit.position = Vector2(63+18*index,24); digit.size = Vector2(16,16)
		artwork.add_child(digit); numbers.append(digit)
	artwork.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ticking = AudioStreamPlayer.new(); add_child(ticking)
	var stream: AudioStreamWAV = load("res://assets/levels/lvl_00/polish/audio/63.wav").duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD; stream.loop_end = roundi(stream.mix_rate*stream.get_length()); ticking.stream = stream
	hide()
func present(seconds: float,active: bool):
	remaining = maxf(0,seconds); running = active
	visible = active
	if active:
		if not ticking.playing: ticking.play()
		var value = int(remaining)
		for index in range(2): numbers[index].texture = load("res://assets/ui/race_watch/digit_%d.png"%((value/10 if index==0 else value)%10))
		ticking.volume_db = linear_to_db(maxf(.00001,1-remaining/50.0))
	else: ticking.stop()
func _process(delta: float):
	if not running: return
	animation_time += delta
	visual.sample_animation("on",animation_time,true)
	var factor = get_viewport_rect().size.y/384.0
	artwork.scale = Vector2.ONE*factor
	var mobile = get_node_or_null("/root/MobileControls")
	artwork.position.y = 80*minf(get_viewport_rect().size.x/1280.0,get_viewport_rect().size.y/720.0) if mobile and mobile.enabled else 0
func _exit_tree():
	if is_instance_valid(ticking): ticking.stop(); ticking.stream = null
