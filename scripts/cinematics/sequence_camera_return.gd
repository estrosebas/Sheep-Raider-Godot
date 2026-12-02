extends Camera3D
var target: Camera3D
var origin: Transform3D
var origin_fov: float
var elapsed = 0.0
var duration = 1.0

static func start(level: Node, source: Camera3D, destination: Camera3D,seconds: float):
	var blend = load("res://scripts/cinematics/sequence_camera_return.gd").new()
	blend.target = destination
	blend.duration = seconds
	level.add_child(blend)
	blend.global_transform = source.global_transform
	blend.fov = source.fov
	blend.origin = blend.global_transform
	blend.origin_fov = blend.fov
	blend.make_current()

func _process(delta: float):
	if not is_instance_valid(target): queue_free(); return
	if not is_current(): queue_free(); return
	elapsed += delta
	var t = smoothstep(0,1,minf(1,elapsed/duration))
	global_transform = origin.interpolate_with(target.global_transform,t)
	fov = lerpf(origin_fov,target.fov,t)
	if elapsed>=duration:
		target.make_current()
		queue_free()
