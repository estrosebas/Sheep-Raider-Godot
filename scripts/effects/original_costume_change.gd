extends Node3D
# Wolf::Fx6_Start / Draw: native ACENSURE APPEAR then DAPPEAR,
# evaluated facing the active camera, independently of Ralph's heading.
var visual: OriginalCinematicActor

static func append_stages(stages: Array, actor: RalphController, change: Callable):
	var effect = [null]
	stages.append({"clip":"idle","duration":.85,"enter":func():
		effect[0] = load("res://scripts/effects/original_costume_change.gd").new()
		actor.add_child(effect[0]),
	"step":func(t: float,_duration: float):
		if is_instance_valid(effect[0]): effect[0].sample("appear",t),
	"exit":change})
	stages.append({"clip":"idle","duration":.35,"step":func(t: float,_duration: float):
		if is_instance_valid(effect[0]): effect[0].sample("dappear",t),
	"exit":func():
		if is_instance_valid(effect[0]): effect[0].queue_free()})

func _ready():
	process_priority = 120
	visual = load("res://assets/effects/censored/worn.tscn").instantiate()
	add_child(visual)
	visual.idle_clip = ""; visual.set_process(false)
	sample("appear",0)
func sample(clip: String,time: float):
	visual.sample_animation(clip,time)
func _process(_delta):
	if not get_parent().item_actions.busy:
		queue_free(); return
	var camera = get_viewport().get_camera_3d()
	if camera:
		global_basis = camera.global_basis
