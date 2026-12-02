extends RefCounted
# Wolf's normal jump is JUMP0 -> JUMP1 -> JUMP2 -> FALL1.
# Double jump replaces ascent with JUMP3. This adapter owns presentation only;
# the shared controller retains its established height, steering and timing.
var phase = ""
var time = 0.0
var double_jump = false

func begin(actor,second: bool = false):
	double_jump = second
	play(actor,"ascent" if second else "start")

func clip() -> String:
	return {"start":"jump_start","ascent":"double_jump" if double_jump else "jump","apex":"jump_apex"}.get(phase,"")

func play(actor,next: String):
	phase = next; time = 0
	actor.play_anim(clip())
	actor.animation_player.advance(0)
	cues(actor,-.001,0)

func descend(actor):
	if phase.is_empty(): actor.play_anim("fall")
	else: play(actor,"apex")

func step(actor,delta: float):
	if phase.is_empty(): return
	if actor.current_state not in [actor.WolfState.JUMP,actor.WolfState.FALL]:
		phase = ""; return
	if not actor.animation_player.assigned_animation in ["jump_start","jump","double_jump","jump_apex"]:
		phase = ""; return # A launch, held prop or another controller owns this pose.
	var previous = time
	time += delta
	cues(actor,previous,time)
	var duration = float(actor.run_data.animations[clip()].duration)
	if time<duration: return
	if phase=="start": play(actor,"ascent")
	elif phase=="apex":
		phase = ""
		actor.play_anim("fall")

func cues(actor,previous: float,current: float):
	for cue in actor.run_data.animations[clip()].sound_cues:
		if float(cue.time)>previous and float(cue.time)<=current:
			var sound: Dictionary = actor.run_data.sounds.get(str(int(cue.sound_id)),{})
			if not sound.is_empty(): actor.play_animation_sfx(sound.path)
