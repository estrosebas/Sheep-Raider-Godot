extends "res://scripts/items/imported_preview_item.gd"
class_name UmbrellaItem

var phase = "closed"
var phase_time = 0.0
var rise_origin = 0.0
var rise_height = 0.0
var rise_duration = 1.0

func _ready():
	super._ready()
	set_meta("prototype_only",false)

func use_item(actor: Node3D) -> Dictionary:
	if not is_instance_valid(holder): return {"success":false}
	if phase=="closed": change("opening",2 if actor.is_on_floor() else 6)
	else: change("closing",4 if actor.is_on_floor() else 7)
	return {"success":true,"consumed":false}

func equip_to(actor: Node3D):
	super.equip_to(actor)
	phase = "closed"
	active = false

func change(next: String,clip: int):
	phase = next
	phase_time = 0
	active = phase!="closed"
	holder.play_anim("umbrella_%d"%clip)
	original_visual.idle_clip = ""
	original_visual.sample_animation("umbrel%d"%clip,0)

func start_rise(height: float,duration: float,clip: int):
	rise_origin = holder.global_position.y
	rise_height = height
	rise_duration = duration
	change("rise",clip)

func step_umbrella(actor: RalphController,delta: float) -> bool:
	if phase=="closed" or holder!=actor: return false
	if actor.current_state in [actor.WolfState.PIT_FALL,actor.WolfState.BLAST_DEATH,actor.WolfState.SAM_DEATH]:
		deactivate()
		return false
	phase_time += delta
	var input = Input.get_vector("move_left","move_right","move_forward","move_backward")
	if actor.inventory_controls_locked or actor.tutorial_movement_locked: input = Vector2.ZERO
	var direction = actor.movement_camera_basis()*Vector3(input.x,0,input.y)
	if direction.length_squared()>.001:
		actor.skeleton.rotation.y = lerp_angle(actor.skeleton.rotation.y,atan2(direction.x,direction.z),minf(1,10*delta))
	actor.velocity.x = direction.x*2.5
	actor.velocity.z = direction.z*2.5
	var grounded = actor.is_on_floor()
	if phase in ["opening","closing"]:
		var clip = actor.animation_player.current_animation
		if phase_time>=actor.animation_player.get_animation(clip).length:
			if phase=="closing":
				phase = "closed"; active = false
				actor.set_state(actor.WolfState.IDLE if grounded else actor.WolfState.FALL)
				original_visual.sample_animation("link",0)
				return false
			change("open",3 if grounded else 5)
	elif phase=="jump_start":
		if phase_time>=actor.animation_player.get_animation("umbrella_10").length:
			start_rise(2.0,float(0x4fd)/4096,11)
	elif phase=="rise":
		# Native ground rise 200cm / 0x4fd ticks, air boost 100cm / 0x599.
		var t = minf(1,phase_time/rise_duration)
		actor.velocity.y = (rise_origin+rise_height*(2*t-t*t)-actor.global_position.y)/maxf(delta,.0001)
		if t>=1 or actor.is_on_ceiling(): change("open",5)
	elif not actor.inventory_controls_locked and not actor.tutorial_movement_locked and Input.is_action_just_pressed("jump"):
		if grounded: change("jump_start",10)
		else: start_rise(1.0,float(0x599)/4096,8)
	else:
		var clip = "umbrella_%d"%(9 if grounded and input.length()>.05 else (3 if grounded else 5))
		if actor.animation_player.current_animation!=clip: actor.play_anim(clip)
	if phase!="rise": actor.velocity.y = -.2 if grounded else maxf(-5,actor.velocity.y-7.25*delta)
	actor.current_state = actor.WolfState.WALK if grounded and input.length()>.05 else (actor.WolfState.IDLE if grounded else actor.WolfState.FALL)
	actor.move_and_slide()
	if grounded: actor.safe_position = actor.global_position
	var clip = actor.animation_player.current_animation.trim_prefix("umbrella_")
	if clip.is_valid_int(): original_visual.sample_animation("umbrel"+clip,actor.animation_player.current_animation_position,true)
	sync_held_pose()
	return true

func sync_held_pose():
	if is_instance_valid(holder): _update_held_position()

func deactivate():
	phase = "closed"
	phase_time = 0
	super.deactivate()
	if original_visual: original_visual.sample_animation("link" if is_instance_valid(holder) else "objet",0)
