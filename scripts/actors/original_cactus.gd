extends StaticBody3D
# Cactus::MSG_BUMP keeps the original solid while BOOM animates the art.
var visual: OriginalCinematicActor
var elapsed = 0.0
var reacting = false
var clip = "stand1"
func on_ralph_run_impact(actor: RalphController,_point: Vector3,_normal: Vector3,_speed: float):
	if absf(actor.global_position.x-global_position.x)+absf(actor.global_position.z-global_position.z)>=4: return
	reacting = true; clip = "boom"; elapsed = 0; visual.sample_animation("boom",0)
func _process(delta: float):
	elapsed += delta; visual.sample_animation(clip,elapsed)
	if elapsed>=float(visual.rig.animations.boom.duration): reacting = false
