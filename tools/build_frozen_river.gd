extends "res://tools/build_shared_items.gd"
func _init():
	var base = "res://assets/levels/lvl_08/effects/frozen_shore"
	var definition = JSON.parse_string(FileAccess.get_file_as_string(base+"/definition.json"))
	build_costume(base,definition)
	var file = FileAccess.open(base+"/worn.tscn",FileAccess.WRITE)
	file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="FrozenShoreBlock" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+base+'"\n')
	base = "res://assets/levels/lvl_08/models/3"
	definition = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/lvl_08/data/manifest.json"))
	definition.loop_animations = ["stand"]
	build_costume(base,definition)
	file = FileAccess.open(base+"/worn.tscn",FileAccess.WRITE)
	file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="Crane" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+base+'"\n')
	quit()
