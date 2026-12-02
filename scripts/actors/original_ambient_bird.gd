extends Node3D
# Bird::Update/SetState: 4m quarter circles, then 1s ascent and 1.5s descent.
enum State { LEAVE, APPEAR_WAIT, CIRCLE, TAKEOFF, DESCEND }
var definition: Dictionary
var player: RalphController
var visual: OriginalCinematicActor
var state = State.LEAVE
var elapsed = 0.0
var offscreen_ticks = 0
var zone_index = 0
var centre = Vector3.ZERO
var radius = Vector3.ZERO
var takeoff = Vector3.ZERO
var angle = 0.0
var direction = 1
var velocity = Vector3.ZERO
var notifier: VisibleOnScreenNotifier3D
var rng = RandomNumberGenerator.new()
func _ready():
	rng.randomize(); add_to_group("ambient_birds")
	visual = load(definition.directory+"/worn.tscn").instantiate(); add_child(visual)
	visual.set_process(false)
	notifier = VisibleOnScreenNotifier3D.new(); notifier.aabb = AABB(Vector3(-.5,-.5,-.5),Vector3.ONE); add_child(notifier)
	rotation.x = PI/2
	leave()
	visual.hide()
	player.respawned.connect(leave)
func contains(point: Vector3) -> bool:
	return OriginalSam.contains(point,[definition.zones[zone_index]],false)
func leave():
	state = State.LEAVE; elapsed = 0
	visual.sample_animation("fly2",0)
func appear(index: int):
	zone_index = index
	var box: Dictionary = definition.zones[index]
	global_position = GameSpace.original_point((Vector3(box.min[0],box.min[1],box.min[2])+Vector3(box.max[0],box.max[1],box.max[2]))*.5)
	centre = global_position+Vector3.RIGHT*4
	direction = 1; rotation.y = PI; offscreen_ticks = 0
	state = State.APPEAR_WAIT; elapsed = 0; visual.show()
func circle(reverse: bool = false):
	if not contains(global_position): leave(); return
	if reverse: centre = global_position*2-centre; direction *= -1
	radius = global_position-centre; angle = 0; elapsed = 0; state = State.CIRCLE
	visual.sample_animation("fly",0,true)
func fly(up: bool):
	if not contains(global_position): leave(); return
	var heading = fposmod(-rotation.y,TAU)
	var planar = Vector3(0,0,1)
	if heading>=PI/4 and heading<3*PI/4: planar = Vector3.LEFT
	elif heading>=3*PI/4 and heading<5*PI/4: planar = Vector3(0,0,-1)
	elif heading>=5*PI/4 and heading<7*PI/4: planar = Vector3.RIGHT
	velocity = planar*(5 if up else 4)+Vector3.UP*(1 if up else -.66)
	state = State.TAKEOFF if up else State.DESCEND; elapsed = 0
	if up: takeoff = global_position
func _process(delta: float):
	elapsed += delta
	match state:
		State.LEAVE:
			visual.sample_animation("fly2",elapsed)
			if elapsed>=float(visual.rig.animations.fly2.duration):
				visual.hide()
				for index in range(definition.zones.size()):
					zone_index = index
					if contains(player.global_position): appear(index); break
		State.APPEAR_WAIT:
			if offscreen_ticks>=2: circle()
			elif not notifier.is_on_screen(): offscreen_ticks += 1
		State.CIRCLE:
			var step = direction*550.0*TAU/4096*delta
			angle += step; rotation.y -= step
			var offset = radius.rotated(Vector3.UP,-angle)
			global_position = Vector3(centre.x+offset.x,global_position.y,centre.z+offset.z)
			visual.sample_animation("fly",elapsed,true)
			if absf(angle)>=1023*TAU/4096:
				if rng.randi_range(0,1)==1: circle(rng.randi_range(0,1)==1)
				else: fly(true)
		State.TAKEOFF,State.DESCEND:
			global_position += velocity*delta
			visual.sample_animation("speed" if state==State.TAKEOFF else "slow",elapsed,true)
			if state==State.TAKEOFF and elapsed>=1: fly(false)
			elif state==State.DESCEND and elapsed>=1.5:
				centre += global_position-takeoff; circle(rng.randi_range(0,1)==1)
