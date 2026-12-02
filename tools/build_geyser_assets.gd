extends "res://tools/build_shared_items.gd"
func _init():
	var base = "res://assets/levels/lvl_08"
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(base+"/data/manifest.json"))
	for model in [8,9,28]:
		var definition = manifest.duplicate(true)
		definition.loop_animations = ["tostand1","tostand2","tostand","whirl1","stand"]
		var directory = base+"/models/%d"%model
		build_costume(directory,definition)
		var file = FileAccess.open(directory+"/worn.tscn",FileAccess.WRITE)
		file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="Geyser" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+directory+'"\n')
	quit()
