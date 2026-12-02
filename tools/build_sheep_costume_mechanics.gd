extends "res://tools/build_shared_items.gd"
func _init():
 var base = "res://assets/effects/censored"
 build_costume(base,JSON.parse_string(FileAccess.get_file_as_string(base+"/source.json")))
 var file = FileAccess.open(base+"/worn.tscn",FileAccess.WRITE)
 file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="Censored" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+base+'"\n')
 var definitions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/definitions.json"))
 build_costume("res://assets/items/sheep_costume",definitions["80"])
 base = "res://assets/levels/lvl_07/models/2"
 # Sam's native resource is read from the entity record, not assumed.
 var entities = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/lvl_07/data/entities.json"))
 for entry in entities:
  if int(entry.class_id)==1: base = "res://assets/levels/lvl_07/models/%d"%int(entry.model_res)
 var definition = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/lvl_07/data/manifest.json"))
 build_costume(base,definition)
 file = FileAccess.open(base+"/worn.tscn",FileAccess.WRITE)
 file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="OriginalActor" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+base+'"\n')
 quit()
