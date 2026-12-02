extends SceneTree
# Read-only scene inventory. Does not complete levels or touch the user's saves.
var report = {}
func _init(): call_deferred("run")
func walk(node: Node,rows: Array,base: Node):
	var script = node.get_script()
	var row = {"path":str(base.get_path_to(node)),"type":node.get_class(),"script":script.resource_path if script else ""}
	if node is AnimationPlayer: row.animations = Array(node.get_animation_list())
	if node is OriginalCinematicActor:
		row.resource = node.asset_directory
		row.idle = node.idle_clip
		row.animations = node.rig.get("animations",{}).keys()
	rows.append(row)
	for child in node.get_children(): walk(child,rows,base)
func run():
	SaveFiles.startup_offered = true; SaveFiles.pending = {}
	SaveFiles.directory = "user://runtime_audit_%d"%Time.get_ticks_usec()
	var help = get_first_node_in_group("first_run_help")
	if help: help.automatic = false
	for index in range(9):
		var scene = load("res://scenes/levels/Level%02d.tscn"%index).instantiate()
		root.add_child(scene); current_scene = scene
		for frame in range(3): await physics_frame
		var rows: Array = []
		walk(scene,rows,scene)
		report["lvl_%02d"%index] = rows
		for node in scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer3D",true,false): node.stop(); node.stream = null
		scene.queue_free()
		await process_frame
	var output = FileAccess.open("res://validation/level_runtime_inventory.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"\t")+"\n"); output.close()
	print("Runtime inventory: ",report.size()," levels")
	quit()
