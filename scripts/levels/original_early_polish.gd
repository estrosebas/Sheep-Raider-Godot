extends RefCounted
# Install only where original records have been extracted. Shared by00 and01.
static func install(level: Node3D,base: String):
	var path = base+"/data/early_polish.json"
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	for definition in data.birds:
		var bird = preload("res://scripts/actors/original_ambient_bird.gd").new()
		bird.name = "Bird_%d"%int(definition.res); bird.definition = definition; bird.player = level.player; level.add_child(bird)
	for definition in data.ambient:
		var ambient = preload("res://scripts/actors/original_ambient_sound.gd").new()
		ambient.name = "AmbientSound_%d"%int(definition.res); ambient.definition = definition
		ambient.sound_path = data.sounds.get(str(int(definition.sound_id)),"")
		level.add_child(ambient)
		ambient.position = GameSpace.from_export(Vector3(definition.pos[0],definition.pos[1],definition.pos[2]))
	if data.cacti.is_empty(): return
	for definition in data.cacti:
		var body = level.get_node("OriginalObjectCollisions/Cactus_%d"%int(definition.res))
		body.set_script(preload("res://scripts/actors/original_cactus.gd"))
		var visual = load(definition.directory+"/worn.tscn").instantiate(); body.add_child(visual); visual.set_process(false)
		var rotation: Array = definition.rot_deg
		visual.rotation = Vector3(rotation[0],-rotation[1],-rotation[2])*PI/180
		body.visual = visual; visual.sample_animation("stand1",0)
		body.set_process(true)
